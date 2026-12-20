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
    private let leafPipeline:MTLRenderPipelineState
    private var leafTexture:MTLTexture?
    private var foliage=[Casters]()
    let fine,wide:MTLTexture
    let ground:Ground
    let moving:DroneShadow
    private var centres=[P?](repeating:nil,count:2)
    private struct Casters {
        let vertices, indices:MTLBuffer
        let start,count:Int, type:MTLIndexType, origin:SIMD3<Float>
        let minPt,maxPt:P
    }
    private var cells=[Casters]()
    private(set) var updates=0, slides=0
    init() {
        let gpu=MTLCreateSystemDefaultDevice()!
        ground=Ground(gpu)
        moving=DroneShadow(gpu)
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
        for map in [fine,wide,patch] {StaticMesh.register(map)}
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
        for bin in bins.values {
            if packed.count*width%4 != 0 {packed.append(0)}
            ranges.append((packed.count*width,separate ? bin.indices.count:source.count,bin.lo,bin.hi))
            packed.append(contentsOf:bin.indices)
        }
        let list=separate ? packed.withUnsafeBytes {device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}:indices
        if separate {StaticMesh.register(list)}
        for (start,count,lo,hi) in ranges {
            let cell=Casters(vertices:buffer,indices:list,start:start,count:count,
                             type:width==2 ? .uint16:.uint32,origin:local,minPt:lo,maxPt:hi)
            if leaves {foliage.append(cell)} else {cells.append(cell)}
        }
    }
    func setSpray(_ image:CGImage) {
        leafTexture=try! MTKTextureLoader(device:device).newTexture(cgImage:image,options:[.generateMipmaps:true,.SRGB:false])
    }
    func bind(_ m:SCNMaterial) {
        m.setValue(SCNMaterialProperty(contents:fine),forKey:"sunNear")
        m.setValue(SCNMaterialProperty(contents:wide),forKey:"sunFar")
    }
    // Fixed world squares always rasterise at the same local origin.
    // Reuse a single 4 MiB target, copying each finished square into the
    // wrapped map. This avoids loading both channels of a 64 MiB map.
    private func render(_ work:MTLCommandBuffer,_ map:MTLTexture,_ x:Int,_ z:Int,_ cell:Double) {
        let lo=P(Double(x),Double(z))*cell, hi=lo+cell
        let pass=MTLRenderPassDescriptor()
        let color=pass.colorAttachments[0]!
        color.texture=patch
        color.loadAction = .clear; color.storeAction = .store
        color.clearColor=MTLClearColorMake(-100,-100,0,1)
        let encoder=work.makeRenderCommandEncoder(descriptor:pass)!
        encoder.label=map === fine ? "Street sunlight":"Distant sunlight"
        var grid=SIMD4<Float>(Float(lo.x+cell/2),Float(lo.y+cell/2),Float(2/cell),0)
        encoder.setVertexBytes(&grid,length:16,index:1)
        func draw(_ group:[Casters],instances:Int) {
            for tile in group {
                if tile.minPt.x>hi.x || tile.minPt.y>hi.y || tile.maxPt.x<lo.x || tile.maxPt.y<lo.y {continue}
                encoder.setVertexBuffer(tile.vertices,offset:0,index:0)
                var origin=tile.origin
                encoder.setVertexBytes(&origin,length:16,index:2)
                encoder.drawIndexedPrimitives(type:.triangle,indexCount:tile.count,indexType:tile.type,
                                              indexBuffer:tile.indices,indexBufferOffset:tile.start,instanceCount:instances)
            }
        }
        encoder.setRenderPipelineState(pipeline)
        draw(cells,instances:2)
        encoder.setRenderPipelineState(leafPipeline)
        encoder.setFragmentTexture(leafTexture,index:0)
        draw(foliage,instances:1)
        encoder.endEncoding()
        let copy=work.makeBlitCommandEncoder()!
        let k=Self.side/4
        copy.copy(from:patch,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(x:0,y:0,z:0),
                  sourceSize:MTLSize(width:k,height:k,depth:1),
                  to:map,destinationSlice:0,destinationLevel:0,
                  destinationOrigin:MTLOrigin(x:((x+2)&3)*k,y:((z+2)&3)*k,z:0))
        copy.endEncoding()
    }
    func prepare(_ eye:SCNVector3,into live:MTLCommandBuffer?=nil) {
        let xz=P(Double(eye.x),Double(eye.z))
        var work:MTLCommandBuffer?
        if moving.needsPass {
            work=live ?? queue.makeCommandBuffer()!
            moving.encode(work!)
        }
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
                    render(work!,i==0 ? fine:wide,x,z,cell)
                    painted+=1
                }
            }
            if painted<16 {slides+=1}
            centres[i]=centre;updates+=1
        }
        if live==nil,let work {work.commit();work.waitUntilCompleted();precondition(work.status == .completed)}
    }
}

extension SCNRenderer {
    func daylightShot(atTime time:TimeInterval,with size:CGSize,antialiasingMode:SCNAntialiasingMode)->NSImage {
        world.sunlight.prepare(pointOfView!.position)
        return snapshot(atTime:time,with:size,antialiasingMode:antialiasingMode)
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
