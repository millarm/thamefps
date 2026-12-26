import SceneKit
import MetalKit
import simd

/// Two fixed-resolution, world-aligned projections of static scenery. R holds
/// the highest point looking up the sunlight ray, G the highest point directly
/// above each texel. Both are in metres relative to the terrain datum.
final class Sunlight {
    static let ray=P(1.38,-0.77)
    static let side=4096
    private let device:MTLDevice, queue:MTLCommandQueue, pipeline:MTLRenderPipelineState
    private let patch:MTLTexture
    private let reuse = !CommandLine.arguments.contains("--full-sunlight")
    private struct Key:Hashable {
        let scale,x,z:Int
    }
    private var staging=[MTLTexture]()
    private var previewCapacity=9
    private var resumedAt:P?
    private let expanded=CommandLine.arguments.contains("--expanded-preview-cache")
    private var staged=[Key:Int]()
    private var lastEye:P?
    private typealias Job=(key:Key,slot:Int)
    private var pending=[Job]()
    private var nextSlot=0
    private var writing:MTLCommandBuffer?
    private var lastRead=[Int:MTLCommandBuffer]()
    private var inflight=[Job]()
    private(set) var prefetchGPU=0.0, prefetchErrors=0
    private(set) var prepared=0, hits=0, immediate=0
    private let leafPipeline:MTLRenderPipelineState
    private var leafTexture:MTLTexture?
    private var foliage=[Casters]()
    let fine,wide,sky:MTLTexture
    let ground:Ground
    let moving:DroneShadow, debris:DroneShadow
    let mirror:DroneMirror
    let flags:WindFlags
    private var centres=[P?](repeating:nil,count:2)
    private struct Casters {
        let vertices, indices:MTLBuffer
        let start,count:Int, type:MTLIndexType, origin:SIMD3<Float>
        let minPt,maxPt:P
    }
    private var cells=[Casters]()
    // Index projected bounds once. Keep references into the existing
    // geometry arrays so a large mesh spanning many squares is shared.
    // Spans refer to adjacent index ranges in a single mesh. A hole in
    // the projected coverage or a change of buffer always starts a new draw.
    private struct Span {
        let first:Int
        var count:Int
    }
    private struct DrawList {
        var opaque=[Span]()
        var leaves=[Span]()
    }
    private var references=0
    private let merge = !CommandLine.arguments.contains("--separate-casters")
    private var drawLists=[Key:DrawList]()
    private let baseline=CommandLine.arguments.contains("--reference-sunlight")
    private var comparing=false
    private(set) var updates=0, slides=0
    init() {
        let gpu=MTLCreateSystemDefaultDevice()!
        ground=Ground(gpu)
        moving=DroneShadow(gpu)
        debris=DroneShadow(gpu,extent:16)
        mirror=DroneMirror(gpu)
        flags=WindFlags(gpu)
        device=gpu;queue=gpu.makeCommandQueue()!
        let shader="""
        #include <metal_stdlib>
        using namespace metal;
        // Layout shared with StaticMesh.Vertex, 44 bytes per point.
        struct Point { packed_float3 p, normal, rgb; packed_float2 uv; };
        struct Out {float4 position [[position]]; float2 height;};
        vertex Out project(uint i [[vertex_id]],uint view [[instance_id]],
                           const device Point *vertices [[buffer(0)]],
                           constant float3 &origin [[buffer(2)]],
                           constant float4 &grid [[buffer(1)]]) {
            float3 p=float3(vertices[i].p)+origin;
            float2 q=p.xz-grid.xy;
            if (view==0) q+=float2(1.38,-0.77)*p.y;
            Out v;
            v.position=float4(q*float2(grid.z,-grid.z),0.5,1.0);
            v.height=view==0 ? float2(p.y,-100):float2(-100,p.y);
            return v;
        }
        fragment float2 elevation(Out v [[stage_in]]) { return v.height; }
        struct LeafOut { float4 position [[position]]; float2 uv; float height; };
        vertex LeafOut projectLeaf(uint i [[vertex_id]],const device Point *points [[buffer(0)]],
                                   constant float3 &origin [[buffer(2)]],
                                   constant float4 &grid [[buffer(1)]]) {
            float3 p=float3(points[i].p)+origin;
            float2 q=p.xz-grid.xy+float2(1.38,-0.77)*p.y;
            return {float4(q*float2(grid.z,-grid.z),0.5,1.0),float2(points[i].uv),p.y};
        }
        fragment float2 canopy(LeafOut v [[stage_in]],texture2d<float> spray [[texture(0)]]) {
            constexpr sampler filtering(filter::linear,mip_filter::linear);
            if (spray.sample(filtering,v.uv).a<0.43) discard_fragment();
            return float2(v.height,-100);
        }
        """
        let functions=try! gpu.makeLibrary(source:shader,options:nil)
        let desc=MTLRenderPipelineDescriptor()
        desc.fragmentFunction=functions.makeFunction(name:"elevation")
        let attachment=desc.colorAttachments[0]!
        attachment.pixelFormat = .rg16Float
        desc.vertexFunction=functions.makeFunction(name:"project")
        attachment.isBlendingEnabled=true
        attachment.rgbBlendOperation = .max
        attachment.sourceRGBBlendFactor = .one
        attachment.destinationRGBBlendFactor = .one
        pipeline=try! gpu.makeRenderPipelineState(descriptor:desc)
        desc.vertexFunction=functions.makeFunction(name:"projectLeaf")
        desc.fragmentFunction=functions.makeFunction(name:"canopy")
        leafPipeline=try! gpu.makeRenderPipelineState(descriptor:desc)
        let tex=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rg16Float,width:Self.side,height:Self.side,mipmapped:false)
        tex.usage=[.shaderRead];tex.storageMode = .private
        fine=gpu.makeTexture(descriptor:tex)!;wide=gpu.makeTexture(descriptor:tex)!
        tex.usage=[.renderTarget]
        tex.width=Self.side/4;tex.height=Self.side/4
        patch=gpu.makeTexture(descriptor:tex)!
        let skyDesc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:3200,height:4608,mipmapped:false)
        skyDesc.storageMode = .private
        skyDesc.usage=[.shaderRead,.shaderWrite]
        sky=gpu.makeTexture(descriptor:skyDesc)!
        StaticMesh.register(sky)
        // Four tiles along either axis and one diagonal corner. Bound the
        // working set even on a turn, sprint or fast travel between sites.
        let args=CommandLine.arguments
        if reuse && !args.contains("--no-sunlight-prefetch") &&
            (!args.contains("--test") || args.contains("--check-sunlight")) &&
            !args.contains(where:{$0.hasPrefix("--bake-")}) {
            for _ in 0..<9 {
                guard let tile=gpu.makeTexture(descriptor:tex) else {break}
                staging.append(tile)
            }
        }
        // Walking only needs two strips and one corner. A destination can
        // change both complete maps. Allocate the extra slots on demand.
        if staging.count==9 && expanded && gpu.recommendedMaxWorkingSetSize>=8*1024*1024*1024 {
            previewCapacity=32
        }
        for map in [fine,wide,patch]+staging {StaticMesh.register(map)}
    }
    /// Reuse the colour pass vertices. Group dense meshes by neighbourhood
    /// so a single narrow strip does not submit an entire town-centre tile.
    private struct Bucket<I> {
        var indices=[I]()
        var lo=P(repeating:1e6),hi=P(repeating:-1e6)
    }
    func include<I:FixedWidthInteger & UnsignedInteger>(_ source:[Vertex],_ buffer:MTLBuffer,_ indices:MTLBuffer,
                                                       _ type:I.Type,_ offset:V,_ leaves:Bool) {
        let local=SIMD3<Float>(offset)
        let raw=indices.contents().assumingMemoryBound(to:I.self)
        let dense=source.count>12288
        let separate=dense || (!leaves && source.contains{$0.isPaving})
        var bins=[SIMD2<Int>:Bucket<I>]()
        for i in stride(from:0,to:source.count,by:3) {
            // Ribbons receive light but must never shade the ground.
            if !leaves && source[i].isPaving {continue}
            var lo=P(repeating:1e6), hi = -lo
            for j in i..<i+3 {
                let v=source[j].pos+local
                let p=P(Double(v.x),Double(v.z)), q=p+Self.ray*Double(v.y)
                lo=simd_min(lo,leaves ? q:simd_min(p,q))
                hi=simd_max(hi,leaves ? q:simd_max(p,q))
            }
            // Only the bucket assignment uses the midpoint. Keep exact
            // extents for overhanging roofs, projected shadows and trees.
            let key=dense ? SIMD2<Int>(floor((lo+hi)/32)):.zero
            func insert(_ bin:inout Bucket<I>) {
                bin.lo=simd_min(bin.lo,lo);bin.hi=simd_max(bin.hi,hi)
                if separate {for j in i..<i+3 {bin.indices.append(raw[j])}}
            }
            insert(&bins[key,default:Bucket<I>()])
        }
        guard !bins.isEmpty else {return}
        let width=MemoryLayout<I>.stride
        var packed=[I](), ranges=[(Int,Int,P,P)]()
        // Keep nearby bins contiguous. Group by 128 m squares, then 32 m
        // squares, then by row inside each group. Arithmetic shifts floor
        // negative coordinates on the west and north sides of town.
        let order=bins.keys.sorted { a,b in
            for shift in [3,1,0] {
                let az=a.y>>shift,bz=b.y>>shift
                if az != bz {return az<bz}
                let ax=a.x>>shift,bx=b.x>>shift
                if ax != bx {return ax<bx}
            }
            return false
        }
        for key in order {
            let bin=bins[key]!
            if packed.count*width%4 != 0 {packed.append(0)}
            ranges.append((packed.count*width,separate ? bin.indices.count:source.count,bin.lo,bin.hi))
            packed.append(contentsOf:bin.indices)
        }
        let list=separate ? packed.withUnsafeBytes {device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}:indices
        if separate {StaticMesh.register(list)}
        let firstIndex=leaves ? foliage.count:cells.count
        for (start,count,lo,hi) in ranges {
            let cell=Casters(vertices:buffer,indices:list,start:start,count:count,
                             type:width==2 ? .uint16:.uint32,origin:local,minPt:lo,maxPt:hi)
            let index=leaves ? foliage.count:cells.count
            if leaves {foliage.append(cell)} else {cells.append(cell)}
            if baseline {continue}
            func append(_ spans:inout [Span]) {
                references+=1
                if merge, let last=spans.last, last.first>=firstIndex {
                    let prior=leaves ? foliage[last.first]:cells[last.first]
                    // Offsets are bytes. Never draw the UInt16 alignment pad.
                    if prior.start+last.count*width==start {
                        spans[spans.count-1].count+=count
                        return
                    }
                }
                spans.append(Span(first:index,count:count))
            }
            // Bounds are inclusive in the reference intersection test.
            for scale in 0...1 {
                let step=scale==0 ? 32.0:128.0
                let low=SIMD2<Int>(ceil(lo/step)) &- SIMD2<Int>(repeating:1)
                let high=SIMD2<Int>(floor(hi/step))
                for z in low.y...high.y {for x in low.x...high.x {
                    let key=Key(scale:scale,x:x,z:z)
                    if leaves {append(&drawLists[key,default:DrawList()].leaves)}
                    else {append(&drawLists[key,default:DrawList()].opaque)}
                }}
            }
        }
    }
    func setSpray(_ image:CGImage) {
        leafTexture=try! MTKTextureLoader(device:device).newTexture(cgImage:image,options:[.generateMipmaps:true,.SRGB:false])
    }
    func bind(_ m:SCNMaterial) {
        m.setValue(SCNMaterialProperty(contents:fine),forKey:"sunNear")
        m.setValue(SCNMaterialProperty(contents:wide),forKey:"sunFar")
    }
    // Retain a common local raster origin for all tile positions.
    private func render(_ work:MTLCommandBuffer,_ target:MTLTexture,_ key:Key) {
        let pass=MTLRenderPassDescriptor()
        let color=pass.colorAttachments[0]!
        color.texture=target
        color.loadAction = .clear; color.storeAction = .store
        color.clearColor=MTLClearColorMake(-100,-100,0,1)
        let encoder=work.makeRenderCommandEncoder(descriptor:pass)!
        encoder.label=key.scale==0 ? "Street sunlight":"Distant sunlight"
        let cell=key.scale==0 ? 32.0:128.0
        let lo=P(Double(key.x),Double(key.z))*cell, hi=lo+cell
        var grid=SIMD4<Float>(Float(lo.x+cell/2),Float(lo.y+cell/2),Float(2/cell),0)
        encoder.setVertexBytes(&grid,length:16,index:1)
        func draw(_ tile:Casters,_ instances:Int,_ count:Int?=nil) {
            encoder.setVertexBuffer(tile.vertices,offset:0,index:0)
            var origin=tile.origin
            encoder.setVertexBytes(&origin,length:16,index:2)
            encoder.drawIndexedPrimitives(type:.triangle,indexCount:count ?? tile.count,indexType:tile.type,
                                          indexBuffer:tile.indices,indexBufferOffset:tile.start,instanceCount:instances)
        }
        let list=drawLists[key]
        func intersects(_ c:Casters)->Bool {
            c.minPt.x<=hi.x && c.minPt.y<=hi.y && c.maxPt.x>=lo.x && c.maxPt.y>=lo.y
        }
        encoder.setRenderPipelineState(pipeline)
        if baseline || comparing {
            for tile in cells where intersects(tile) {draw(tile,2)}
        } else if let list {
            for span in list.opaque {draw(cells[span.first],2,span.count)}
        }
        encoder.setRenderPipelineState(leafPipeline)
        encoder.setFragmentTexture(leafTexture,index:0)
        if baseline || comparing {
            for tile in foliage where intersects(tile) {draw(tile,1)}
        } else if let list {
            for span in list.leaves {draw(foliage[span.first],1,span.count)}
        }
        encoder.endEncoding()
    }
    private func install(_ work:MTLCommandBuffer,_ source:MTLTexture,_ map:MTLTexture,_ x:Int,_ z:Int) {
        let copy=work.makeBlitCommandEncoder()!
        transfer(copy,source,map,x,z)
        copy.endEncoding()
    }
    private func transfer(_ copy:MTLBlitCommandEncoder,_ source:MTLTexture,_ map:MTLTexture,_ x:Int,_ z:Int) {
        let k=Self.side/4
        copy.copy(from:source,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(x:0,y:0,z:0),
                  sourceSize:MTLSize(width:k,height:k,depth:1),
                  to:map,destinationSlice:0,destinationLevel:0,
                  destinationOrigin:MTLOrigin(x:((x+2)&3)*k,y:((z+2)&3)*k,z:0))
    }
    // Approach a grid edge over many frames. Rasterise at most one
    // entering tile per frame into separate storage. The active toroidal
    // maps retain every outgoing tile until the camera crosses the edge.
    private func anticipate(_ p:P,_ delta:P) {
        guard !staging.isEmpty, length_squared(delta)>0.00000001 else {return}
        var wanted=[Key]()
        for i in 0..<2 {
            let cell=i==0 ? 32.0:128.0
            let centre=centres[i]!, base=SIMD2<Int>(centre/cell)
            let offset=p-centre
            func incoming(_ axis:Int)->Int? {
                guard abs(offset[axis])>cell*0.5-4,offset[axis]*delta[axis]>0 else {return nil}
                return base[axis]+(offset[axis]>0 ? 2:-3)
            }
            let x=incoming(0), z=incoming(1)
            for k in -2...1 {
                if let x {wanted.append(Key(scale:i,x:x,z:base.y+k))}
                if let z {wanted.append(Key(scale:i,x:base.x+k,z:z))}
            }
            if let x,let z {wanted.append(Key(scale:i,x:x,z:z))}
        }
        schedule(wanted)
    }

    // Reuse the walking cache while a destination preview is stationary.
    // Rank missing squares by submitted indices, including the two opaque
    // projections. Never let a long candidate list evict its own best tiles.
    private let previewEnabled = !CommandLine.arguments.contains("--no-preview-prefetch")
    private let previewBatch=CommandLine.arguments.contains("--single-preview-tile") ? 1:2
    private var prediction:P?
    private var candidates=[Key]()
    private func preview(_ point:P) {
        guard previewEnabled, !staging.isEmpty, !baseline else {return}
        if prediction != point {
            prediction=point
            var ranked=[(Key,Int)]()
            for scale in 0...1 {
                let step=scale==0 ? 32.0:128.0
                let base=PKey(floor(point/step+0.5))
                let old=PKey(centres[scale]!/step)
                for z in base.y-2..<base.y+2 {
                    for x in base.x-2..<base.x+2 {
                        if x>=old.x-2 && x<old.x+2 && z>=old.y-2 && z<old.y+2 {continue}
                        let key=Key(scale:scale,x:x,z:z)
                        guard let list=drawLists[key] else {continue}
                        let triangles=list.opaque.reduce(0){$0+2*$1.count}+list.leaves.reduce(0){$0+$1.count}
                        ranked.append((key,triangles))
                    }
                }
            }
            candidates=ranked.sorted{$0.1>$1.1}.prefix(previewCapacity).map{$0.0}
        }
        if candidates.count<=staging.count {schedule(candidates,limit:previewBatch);return}
        // Only grow once there is a real miss beyond the current slots.
        // On memory pressure keep using the completed prefix.
        let needed=min(candidates.count,staging.count+previewBatch)
        if needed>staging.count {
            let side=Self.side/4
            let desc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rg16Float,width:side,height:side,mipmapped:false)
            desc.usage=[.renderTarget];desc.storageMode = .private
            while staging.count<needed {
                guard device.currentAllocatedSize+128*1024*1024<device.recommendedMaxWorkingSetSize,
                      let tile=device.makeTexture(descriptor:desc) else {
                    previewCapacity=staging.count
                    candidates=Array(candidates.prefix(previewCapacity))
                    break
                }
                staging.append(tile)
            }
        }
        schedule(Array(candidates.prefix(staging.count)),limit:previewBatch)
    }

    private func schedule(_ wanted:[Key],limit:Int=1) {
        let missing=wanted.filter{staged[$0]==nil}
        guard !missing.isEmpty else {return}
        // Visit each slot at most once. Protect completed tiles still
        // wanted and any slot the display queue has not finished reading.
        for _ in staging.indices {
            let slot=nextSlot
            nextSlot=(nextSlot+1)%staging.count
            let status=lastRead[slot]?.status
            if (status==nil || status == .completed || status == .error) &&
                !wanted.contains(where:{staged[$0]==slot}) {
                pending.append((missing[pending.count],slot))
                if pending.count==min(limit,missing.count) {return}
            }
        }
    }
    // Only publish completed work to the display queue. A missed deadline
    // uses the ordinary redraw path without waiting for the producer.
    private func collect() {
        guard let work=writing else {return}
        switch work.status {
        case .completed:
            for job in inflight {staged[job.key]=job.slot}
            prefetchGPU+=work.gpuEndTime-work.gpuStartTime
        case .error: prefetchErrors+=1
        default: return
        }
        writing=nil
        inflight.removeAll(keepingCapacity:true)
    }
    @discardableResult func prefetch()->MTLCommandBuffer? {
        guard !pending.isEmpty,writing==nil,let work=queue.makeCommandBuffer() else {return nil}
        work.label="Upcoming sunlight tiles"
        for job in pending {
            render(work,staging[job.slot],job.key)
            if let victim=staged.first(where:{$0.value==job.slot}) {staged.removeValue(forKey:victim.key)}
        }
        work.commit()
        writing=work
        swap(&inflight,&pending)
        prepared+=inflight.count
        return work
    }
    func prepare(_ eye:SCNVector3,into live:MTLCommandBuffer?=nil,previewHint:P?=nil,time:Double=0) {
        let xz=P(Double(eye.x),Double(eye.z))
        TileOrder.update(xz)
        collect()
        let before=updates
        var work:MTLCommandBuffer?
        if flags.needsUpdate(xz,time) {
            work=live ?? queue.makeCommandBuffer()!
            flags.encode(work!,xz,time)
        }
        // During combat, clear the fragment map even between hits. Leaving
        // it read-only for seconds caused a GPU stall on the first write.
        // Once both maps are clear in Explore, neither needs another pass.
        if debris.needsPass || moving.needsPass {
            if work==nil {work=live ?? queue.makeCommandBuffer()!}
            debris.encode(work!)
        }
        if moving.needsPass {
            if work==nil {work=live ?? queue.makeCommandBuffer()!}
            moving.encode(work!)
            mirror.encode(work!,V(eye.x,eye.y,eye.z),moving)
        }
        // Group completed copies. The shared scratch tile must still be
        // installed immediately before it is reused for another draw.
        var copies=[Job]()
        for i in 0..<2 {
            let span=i==0 ? 128.0:512.0
            let cell=span/4, centre=floor(xz/cell+0.5)*cell
            if centres[i]==centre {continue}
            if work==nil {work=live ?? queue.makeCommandBuffer()!}
            let previous=centres[i].map {SIMD2<Int>($0/cell)}
            let base=SIMD2<Int>(centre/cell)
            var painted=0
            for z in base.y-2..<base.y+2 {
                for x in base.x-2..<base.x+2 {
                    if reuse,let old=previous,x>=old.x-2,x<old.x+2,z>=old.y-2,z<old.y+2 {continue}
                    let map=i==0 ? fine:wide
                    if previous != nil,let slot=staged[Key(scale:i,x:x,z:z)] {
                        if !expanded {install(work!,staging[slot],map,x,z)}
                        else {copies.append((Key(scale:i,x:x,z:z),slot))}
                        lastRead[slot]=work!
                        hits+=1
                    } else {
                        render(work!,patch,Key(scale:i,x:x,z:z))
                        install(work!,patch,map,x,z)
                        immediate+=1
                    }
                    painted+=1
                }
            }
            if painted<16 {slides+=1}
            centres[i]=centre;updates+=1
        }
        if !copies.isEmpty {
            let blit=work!.makeBlitCommandEncoder()!
            for (key,slot) in copies {
                transfer(blit,staging[slot],key.scale==0 ? fine:wide,key.x,key.z)
            }
            blit.endEncoding()
        }
        pending.removeAll(keepingCapacity:true)
        if previewHint != nil {resumedAt=nil}
        else if staging.count>9 && resumedAt==nil {resumedAt=xz}
        else if let resumedAt,distance_squared(resumedAt,xz)>64,writing==nil,staging.count>9 {
            // Live command buffers retain their source textures. Keep the
            // original nine registered slots for upcoming walking crossings.
            staged=staged.filter{$0.value<9}
            lastRead=lastRead.filter{$0.key<9}
            staging.removeLast(staging.count-9)
            nextSlot%=9
            self.resumedAt=nil
        }
        if updates != before || previewHint==nil {prediction=nil}
        if writing==nil,live != nil,updates==before,let prior=lastEye {
            if let hint=previewHint {preview(hint)}
            else {anticipate(xz,xz-prior)}
        }
        lastEye=live==nil ? nil:xz
        if live==nil,let work {work.commit();work.waitUntilCompleted();precondition(work.status == .completed)}
    }
}

extension SCNRenderer {
    func daylightShot(atTime time:TimeInterval,with size:CGSize,antialiasingMode:SCNAntialiasingMode)->NSImage {
        world.sunlight.prepare(pointOfView!.position,time:time)
        // A single capture has no earlier frame to choose nearby car detail.
        world.vehicles.orderGlass(P(Double(pointOfView!.position.x),Double(pointOfView!.position.z)))
        SCNTransaction.flush()
        return ContactLight.capture.shot(self,time,size,antialiasingMode)
    }
}

extension Sunlight {
    /// Read actual GPU output across both grid boundaries at the Town Hall.
    func checkRegistration() {
        func sample(_ p:P,_ index:Int,_ channel:Int)->Float {
            let pixel=floor(p*(index==0 ? 32.0:8.0))+2048
            let buffer=device.makeBuffer(length:256,options:.storageModeShared)!
            let work=queue.makeCommandBuffer()!
            let copy=work.makeBlitCommandEncoder()!
            copy.copy(from:index==0 ? fine:wide,sourceSlice:0,sourceLevel:0,
                      sourceOrigin:MTLOrigin(x:Int(pixel.x)&4095,y:Int(pixel.y)&4095,z:0),
                      sourceSize:MTLSize(width:1,height:1,depth:1),to:buffer,
                      destinationOffset:0,destinationBytesPerRow:256,destinationBytesPerImage:256)
            copy.endEncoding();work.commit();work.waitUntilCompleted()
            precondition(work.status == .completed)
            return Float(buffer.contents().assumingMemoryBound(to:Float16.self)[channel])
        }
        let turret=P(-1.99,-1.94)-normalize(P(16.06,15.66))*9.6+Self.ray*14.12
        prepare(SCNVector3(15.99,2,0))
        let count=updates
        let roof=sample(.zero,0,1),clock=sample(turret,0,0),distant=sample(turret,1,0)
        print("Sunlight heights (m), ridge \(roof), turret \(clock), distant turret \(distant)")
        precondition(roof>11 && clock>13 && distant>13)
        prepare(SCNVector3(15.98,2,0))
        precondition(updates==count)
        prepare(SCNVector3(16.01,2,0))
        precondition(updates==count+1 && abs(sample(.zero,0,1)-roof)<0.05 && abs(sample(turret,0,0)-clock)<0.05)
        prepare(SCNVector3(63.99,2,0))
        let before=updates
        prepare(SCNVector3(64.01,2,0))
        precondition(updates==before+1 && abs(sample(turret,1,0)-distant)<0.05)
    }

    // Check every indexed square, including parts of town beyond the tour.
    // Reconstruct the original sequence of draws from the full caster scan.
    private func checkSpans() {
        var checked=0
        for (key,list) in drawLists {
            let step=key.scale==0 ? 32.0:128.0
            let lo=P(Double(key.x),Double(key.z))*step, hi=lo+step
            func check(_ groups:[Casters],_ spans:[Span]) {
                var current=0, consumed=0
                for (i,tile) in groups.enumerated() {
                    guard tile.minPt.x<=hi.x && tile.minPt.y<=hi.y &&
                          tile.maxPt.x>=lo.x && tile.maxPt.y>=lo.y else {continue}
                    let span=spans[current], head=groups[span.first]
                    if consumed==0 {precondition(i==span.first)}
                    precondition(tile.vertices === head.vertices && tile.indices === head.indices)
                    precondition(tile.origin==head.origin && tile.type==head.type)
                    precondition(tile.start==head.start+consumed*(tile.type == .uint16 ? 2:4))
                    consumed+=tile.count
                    precondition(consumed<=span.count)
                    if consumed==span.count {current+=1;consumed=0}
                    checked+=1
                }
                precondition(current==spans.count && consumed==0)
            }
            check(cells,list.opaque)
            check(foliage,list.leaves)
        }
        precondition(checked==references)
        print("Verified \(checked) caster ranges against full scans in \(drawLists.count) occupied sunlight squares")
    }

    // Reuse the two travel readback buffers. Pack 16 independent 1024²
    // tiles into each so the full-town audit needs no additional textures.
    private func checkAllTiles(_ actual:MTLBuffer,_ reference:MTLBuffer) {
        let width=Self.side/4,bytes=width*width*4
        let keys=Array(drawLists.keys)
        for start in stride(from:0,to:keys.count,by:16) {
            let group=keys[start..<min(start+16,keys.count)]
            let work=queue.makeCommandBuffer()!
            for target in [actual,reference] {
                comparing=target === reference
                for (i,key) in group.enumerated() {
                    render(work,patch,key)
                    let blit=work.makeBlitCommandEncoder()!
                    blit.copy(from:patch,sourceSlice:0,sourceLevel:0,
                              sourceOrigin:MTLOrigin(x:0,y:0,z:0),sourceSize:MTLSize(width:width,height:width,depth:1),
                              to:target,destinationOffset:i*bytes,destinationBytesPerRow:width*4,destinationBytesPerImage:bytes)
                    blit.endEncoding()
                }
            }
            comparing=false
            work.commit();work.waitUntilCompleted()
            precondition(work.status == .completed)
            for (i,key) in group.enumerated() {
                let a=actual.contents().advanced(by:i*bytes),b=reference.contents().advanced(by:i*bytes)
                precondition(memcmp(a,b,bytes)==0,"Sunlight differs from full scan at \(key)")
            }
        }
        print("Verified both channels of every texel in \(keys.count) indexed sunlight tiles")
    }

    /// Compare a closed walk to freshly rasterised height fields, including
    /// the exposed strips, their seams and both projections. Test-only buffers.
    func checkScroll() {
        precondition(reuse)
        let n=Self.side, bytes=n*n*4
        let actual=device.makeBuffer(length:bytes,options:.storageModeShared)!
        let reference=device.makeBuffer(length:bytes,options:.storageModeShared)!
        func capture(_ texture:MTLTexture,_ buffer:MTLBuffer) {
            let work=queue.makeCommandBuffer()!
            let blit=work.makeBlitCommandEncoder()!
            blit.copy(from:texture,sourceSlice:0,sourceLevel:0,
                      sourceOrigin:MTLOrigin(x:0,y:0,z:0),sourceSize:MTLSize(width:n,height:n,depth:1),
                      to:buffer,destinationOffset:0,destinationBytesPerRow:n*4,destinationBytesPerImage:bytes)
            blit.endEncoding();work.commit();work.waitUntilCompleted()
            precondition(work.status == .completed)
        }
        // Exercise the same command-buffer path used during live play.
        // Include reverse travel, corners, eviction, and an abrupt jump.
        let display=device.makeCommandQueue()!
        func frame(_ p:P,_ hint:P?=nil) {
            let work=display.makeCommandBuffer()!
            prepare(sc(v(p,2)),into:work,previewHint:hint)
            work.commit()
            if let next=prefetch() {
                next.waitUntilCompleted()
                precondition(next.status == .completed)
            }
            work.waitUntilCompleted()
            precondition(work.status == .completed)
        }
        if !baseline {
            checkSpans()
            checkAllTiles(actual,reference)
            let entries=drawLists.values.reduce(0){$0+$1.opaque.count+$1.leaves.count}
            print("Sunlight index: \(drawLists.count) squares, \(entries) draws from \(references) group references for \(cells.count+foliage.count) geometry groups")
        }
        for stop in LiveProfile.tourStops where !baseline {
            let eye=sc(v(stop.p,2))
            centres=[nil,nil]
            prepare(eye)
            for (i,map) in [fine,wide].enumerated() {
                capture(map,actual)
                centres[i]=nil
                comparing=true
                prepare(eye)
                comparing=false
                capture(map,reference)
                precondition(memcmp(actual.contents(),reference.contents(),bytes)==0,
                             "Travel sunlight differs at \(stop.name) scale \(i)")
            }
        }
        if !baseline {print("Verified both sunlight maps against the full caster scan at \(LiveProfile.tourStops.count) tour stops")}
        if staging.count==9 {
            for (i,map) in [fine,wide].enumerated() {
                let half=i==0 ? 16.0:64.0
                for direction in [P(1,0),P(-1,0),P(0,1),P(0,-1),P(1,-1),P(-1,1)] {
                    for j in 0...12 {frame(direction*(half-3.5+Double(j)*0.25))}
                    // The jump to the approach can itself reuse prior tiles.
                    let count=hits
                    frame(direction*(half+0.1))
                    precondition(hits-count==(direction.x*direction.y==0 ? 4:7))
                    capture(map,actual)
                    centres[i]=nil
                    prepare(sc(v(direction*(half+0.1),2)))
                    capture(map,reference)
                    precondition(memcmp(actual.contents(),reference.contents(),bytes)==0)
                }
                print("Verified six prefetched sunlight crossings at \(2*half) m spacing")
            }
            frame(P(722,1010))
            for (i,map) in [fine,wide].enumerated() {
                capture(map,actual)
                centres[i]=nil
                prepare(sc(v(P(722,1010),2)))
                capture(map,reference)
                precondition(memcmp(actual.contents(),reference.contents(),bytes)==0)
            }
            if previewEnabled && !baseline {
                // A wrong prediction, a reversal and a non-adjacent click
                // all have to produce both complete maps on the first frame.
                var used=0
                for (from,hint,to,frames) in [(0,1,1,6),(1,0,0,12),(1,2,6,3),(6,3,3,12),(3,4,0,0),(6,2,2,34)] {
                    staged.removeAll()
                    frame(viewpoints[from].p)
                    for _ in 0..<frames {frame(viewpoints[from].p,viewpoints[hint].p)}
                    let prior=hits, slots=staging.count
                    frame(viewpoints[to].p)
                    print("Preview transfer",from,hint,to,frames,slots,hits-prior,"copied")
                    if frames>0 {precondition(staging.count==slots)}
                    else {precondition(staging.count==9)}
                    if from==0 && hint==1 && to==1 {
                        precondition(hits-prior==min(staging.count,previewBatch*frames))
                    }
                    if frames==34 {
                        precondition(hits-prior==candidates.count)
                        print("Verified complete preview cache",hits-prior,"squares in",staging.count,"slots")
                    }
                    if hint==to {
                        precondition(hits>prior)
                        used+=hits-prior
                    }
                    for (i,map) in [fine,wide].enumerated() {
                        capture(map,actual)
                        centres[i]=nil
                        comparing=true
                        staged.removeAll()
                        prepare(sc(v(viewpoints[to].p,2)))
                        comparing=false
                        capture(map,reference)
                        precondition(memcmp(actual.contents(),reference.contents(),bytes)==0)
                    }
                }
                frame(viewpoints[2].p+P(9,0))
                precondition(staging.count==9 && staged.values.allSatisfy{$0<9} && lastRead.keys.allSatisfy{$0<9})
                print("Verified predicted, reversed and unpredicted preview lighting with \(used) cached tiles")
            }
            staged.removeAll()
        }
        for (i,map) in [fine,wide].enumerated() {
            let cell=i==0 ? 32.0:128.0
            centres[i]=nil
            prepare(SCNVector3Zero)
            for p in [P(1,0),P(1,-1),P(0,-1),P.zero,P(-1,0),P(-1,1),P(0,1),P.zero] {
                let eye=sc(v(p*cell,2))
                let before=slides
                prepare(eye)
                precondition(slides==before+1)
                capture(map,actual)
                centres[i]=nil
                prepare(eye)
                capture(map,reference)
                precondition(memcmp(actual.contents(),reference.contents(),bytes)==0,
                             "Incremental sunlight differs from a full redraw at \(p), step \(cell) m")
            }
            print("Validated eight bit-identical sunlight updates at \(cell) m spacing")
        }
    }
}

extension Sunlight {
    /// A fixed, town-wide horizon estimate. Reuse the vertical projection of
    /// the shadow casters, without the sun-ray projection or cutout foliage.
    func bakeSky(_ survey:Survey) {
        let start=CFAbsoluteTimeGetCurrent()
        let desc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rg16Float,width:3200,height:3200,mipmapped:false)
        desc.storageMode = .private
        desc.usage=[.renderTarget,.shaderRead]
        let top=device.makeTexture(descriptor:desc)!
        let work=queue.makeCommandBuffer()!
        let pass=MTLRenderPassDescriptor()
        let color=pass.colorAttachments[0]!
        color.texture=top
        color.loadAction = .clear
        color.storeAction = .store
        color.clearColor=MTLClearColorMake(-100,-100,0,1)
        let draw=work.makeRenderCommandEncoder(descriptor:pass)!
        draw.label="Skyline elevation"
        draw.setRenderPipelineState(pipeline)
        var grid=SIMD4<Float>(0,0,2.0/3200,0)
        draw.setVertexBytes(&grid,length:16,index:1)
        for group in cells {
            draw.setVertexBuffer(group.vertices,offset:0,index:0)
            var origin=group.origin
            draw.setVertexBytes(&origin,length:16,index:2)
            draw.drawIndexedPrimitives(type:.triangle,indexCount:group.count,indexType:group.type,
                                       indexBuffer:group.indices,indexBufferOffset:group.start,
                                       instanceCount:1,baseVertex:0,baseInstance:1)
        }
        draw.endEncoding()
        let source="""
        #include <metal_stdlib>
        using namespace metal;
        kernel void horizons(texture2d<float,access::read> top [[texture(0)]],
                              texture2d<float,access::write> sky [[texture(1)]],
                              const device float *terrain [[buffer(0)]],
                              uint2 id [[thread_position_in_grid]]) {
            int2 cell=int2(id)+int2(0,448);
            float2 q=clamp((float2(cell)+.5-1600.0)*.1+float2(155,110),0.0,float2(310,224));
            int2 ij=min(int2(q),int2(309,223));
            float2 uv=q-float2(ij);
            int k=ij.y*311+ij.x;
            float ground=uv.x+uv.y<=1 ?
                (1-uv.x-uv.y)*terrain[k]+uv.x*terrain[k+1]+uv.y*terrain[k+311] :
                (uv.x+uv.y-1)*terrain[k+312]+(1-uv.x)*terrain[k+311]+(1-uv.y)*terrain[k+1];
            float2 levels=ground+float2(1.0,5.0);
            float3 low=0, high=0;
            // Keep the zeroth and first angular moments. These approximate
            // the cosine-weighted half of the sky seen by a vertical wall.
            for (int i=0;i<16;i++) {
                float a=float(i)*0.392699082;
                float2 ray=float2(cos(a),sin(a));
                float2 slope=0;
                const float steps[12]={1,2,3,4,5,6,8,10,13,16,21,27};
                for (int j=0;j<12;j++) {
                    int2 offset=int2(round(ray*steps[j]));
                    int2 pixel=clamp(cell+offset,int2(0),int2(3199));
                    float h=top.read(uint2(pixel)).g;
                    float2 d=float2(offset);
                    slope=max(slope,(h-levels)*rsqrt(dot(d,d)));
                }
                float2 loss=slope*rsqrt(1.0+slope*slope);
                float3 weight=float3(1,ray)/16.0;
                low+=weight*loss.x;
                high+=weight*loss.y;
            }
            float4 bias=float4(0,.5,.5,(ground+16.0)/32.0);
            sky.write(float4(low,0)+bias,id);
            sky.write(float4(high,0)+bias,id+uint2(0,2304));
        }
        """
        let functions=try! device.makeLibrary(source:source,options:nil)
        let state=try! device.makeComputePipelineState(function:functions.makeFunction(name:"horizons")!)
        let heights=survey.elevation.map{Float(Double($0)/100-survey.datum)}
        precondition(heights.count==311*225)
        let buffer=device.makeBuffer(bytes:heights,length:heights.count*4)!
        let compute=work.makeComputeCommandEncoder()!
        compute.label="Directional skylight"
        compute.setComputePipelineState(state)
        compute.setTexture(top,index:0)
        compute.setTexture(sky,index:1)
        compute.setBuffer(buffer,offset:0,index:0)
        compute.dispatchThreadgroups(MTLSize(width:200,height:144,depth:1),
                                     threadsPerThreadgroup:MTLSize(width:16,height:16,depth:1))
        compute.endEncoding()
        let export=CommandLine.arguments.contains("--render")
        let bytes=3200*4608*4
        var output:MTLBuffer?
        if export {
            output=device.makeBuffer(length:bytes,options:.storageModeShared)!
            let copy=work.makeBlitCommandEncoder()!
            copy.copy(from:sky,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(x:0,y:0,z:0),
                      sourceSize:MTLSize(width:3200,height:4608,depth:1),to:output!,
                      destinationOffset:0,destinationBytesPerRow:12800,destinationBytesPerImage:bytes)
            copy.endEncoding()
        }
        work.commit()
        work.waitUntilCompleted()
        precondition(work.status == .completed)
        print("Directional skylight",sky.allocatedSize,"bytes, GPU ms",(work.gpuEndTime-work.gpuStartTime)*1000,
              "setup ms",(CFAbsoluteTimeGetCurrent()-start)*1000)
        if let output {
            try! Data(bytesNoCopy:output.contents(),count:bytes,deallocator:.none).write(to:URL(fileURLWithPath:"build/skyfield.bin"))
        }
    }
}
