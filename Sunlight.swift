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
    private let leafPipeline:MTLRenderPipelineState
    private var leafTexture:MTLTexture?
    private var foliage=[Casters]()
    let fine,wide:MTLTexture
    let ground:Ground
    let moving:DroneShadow
    private var centres=[P?](repeating:nil,count:2)
    private struct Casters {
        let vertices, indices:MTLBuffer
        let count:Int, type:MTLIndexType, origin:SIMD3<Float>
        let minPt,maxPt:P
    }
    private var cells=[Casters]()
    private(set) var updates=0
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
        desc.vertexFunction=functions.makeFunction(name:"project")
        desc.fragmentFunction=functions.makeFunction(name:"elevation")
        let attachment=desc.colorAttachments[0]!
        attachment.pixelFormat = .rg16Float
        attachment.isBlendingEnabled=true
        attachment.rgbBlendOperation = .max
        attachment.sourceRGBBlendFactor = .one
        attachment.destinationRGBBlendFactor = .one
        pipeline=try! gpu.makeRenderPipelineState(descriptor:desc)
        desc.vertexFunction=functions.makeFunction(name:"projectLeaf")
        desc.fragmentFunction=functions.makeFunction(name:"canopy")
        leafPipeline=try! gpu.makeRenderPipelineState(descriptor:desc)
        let tex=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rg16Float,width:Self.side,height:Self.side,mipmapped:false)
        tex.usage=[.shaderRead,.renderTarget];tex.storageMode = .private
        fine=gpu.makeTexture(descriptor:tex)!;wide=gpu.makeTexture(descriptor:tex)!
        StaticMesh.register(fine); StaticMesh.register(wide)
    }
    /// Reuse the colour pass buffers for both sunlight projections. Only
    /// tiles with mixed pavement and solid geometry need a second index list.
    func include<I:FixedWidthInteger & UnsignedInteger>(_ source:[Vertex],_ buffer:MTLBuffer,_ indices:MTLBuffer,
                                                       _ type:I.Type,_ offset:V,_ leaves:Bool) {
        let local=SIMD3<Float>(offset)
        var lo=P(repeating:1e6),hi = -lo
        let raw=indices.contents().assumingMemoryBound(to:I.self)
        var filtered=[I]()
        let mixed = !leaves && source.contains{$0.isPaving}
        for i in stride(from:0,to:source.count,by:3) {
            // Ribbons receive light but must never shade the ground.
            if mixed && source[i].isPaving {continue}
            for j in i..<i+3 {
                if mixed {filtered.append(raw[j])}
                let v=source[j].pos+local
                let p=P(Double(v.x),Double(v.z)), q=p+Self.ray*Double(v.y)
                lo=simd_min(lo,leaves ? q:simd_min(p,q))
                hi=simd_max(hi,leaves ? q:simd_max(p,q))
            }
        }
        if mixed && filtered.isEmpty {return}
        let list=mixed ? filtered.withUnsafeBytes {device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}:indices
        if mixed {StaticMesh.register(list)}
        let cell=Casters(vertices:buffer,indices:list,count:mixed ? filtered.count:source.count,
                         type:MemoryLayout<I>.stride==2 ? .uint16:.uint32,origin:local,minPt:lo,maxPt:hi)
        if leaves {foliage.append(cell)} else {cells.append(cell)}
    }
    func setSpray(_ image:CGImage) {
        leafTexture=try! MTKTextureLoader(device:device).newTexture(cgImage:image,options:[.generateMipmaps:true,.SRGB:false])
    }
    func bind(_ m:SCNMaterial) {
        m.setValue(SCNMaterialProperty(contents:fine),forKey:"sunNear")
        m.setValue(SCNMaterialProperty(contents:wide),forKey:"sunFar")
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
            let pass=MTLRenderPassDescriptor()
            let color=pass.colorAttachments[0]!
            color.texture=i==0 ? fine:wide
            color.loadAction = .clear; color.storeAction = .store
            color.clearColor=MTLClearColorMake(-100,-100,0,1)
            let encoder=work!.makeRenderCommandEncoder(descriptor:pass)!
            encoder.label=i==0 ? "Street sunlight":"Distant sunlight"
            encoder.setRenderPipelineState(pipeline)
            var grid=SIMD4<Float>(Float(centre.x),Float(centre.y),Float(2/span),0)
            encoder.setVertexBytes(&grid,length:16,index:1)
            func draw(_ group:[Casters],instances:Int) {
              for cell in group {
                let a=cell.minPt-centre, b=cell.maxPt-centre
                if max(a.x,a.y)>span/2 || min(b.x,b.y) < -span/2 {continue}
                encoder.setVertexBuffer(cell.vertices,offset:0,index:0)
                var origin=cell.origin
                encoder.setVertexBytes(&origin,length:16,index:2)
                encoder.drawIndexedPrimitives(type:.triangle,indexCount:cell.count,indexType:cell.type,
                                               indexBuffer:cell.indices,indexBufferOffset:0,instanceCount:instances)
              }
            }
            draw(cells,instances:2)
            encoder.setRenderPipelineState(leafPipeline)
            encoder.setFragmentTexture(leafTexture,index:0)
            draw(foliage,instances:1)
            encoder.endEncoding()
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
            let origin=centres[index]!
            let pixel=floor((p-origin)*(index==0 ? 32.0:8.0))+2048
            let buffer=device.makeBuffer(length:256,options:.storageModeShared)!
            let work=queue.makeCommandBuffer()!
            let copy=work.makeBlitCommandEncoder()!
            copy.copy(from:index==0 ? fine:wide,sourceSlice:0,sourceLevel:0,
                      sourceOrigin:MTLOrigin(x:Int(pixel.x),y:Int(pixel.y),z:0),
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
}
