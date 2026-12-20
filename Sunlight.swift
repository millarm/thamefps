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
        let vertices:MTLBuffer, count:Int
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
        struct Out {float4 position [[position]]; float2 height;};
        vertex Out project(uint i [[vertex_id]],uint view [[instance_id]],
                           const device float3 *vertices [[buffer(0)]],
                           constant float4 &grid [[buffer(1)]]) {
            float3 p=vertices[i];
            float2 q=p.xz-grid.xy;
            if (view==0) q+=float2(1.38,-0.77)*p.y;
            Out v;
            v.position=float4(q*float2(grid.z,-grid.z),0.5,1.0);
            v.height=view==0 ? float2(p.y,-100):float2(-100,p.y);
            return v;
        }
        fragment float2 elevation(Out v [[stage_in]]) { return v.height; }
        struct LeafPoint { float3 p; float2 uv; };
        struct LeafOut { float4 position [[position]]; float2 uv; float height; };
        vertex LeafOut projectLeaf(uint i [[vertex_id]],const device LeafPoint *points [[buffer(0)]],
                                   constant float4 &grid [[buffer(1)]]) {
            float3 p=points[i].p;
            float2 q=p.xz-grid.xy+float2(1.38,-0.77)*p.y;
            return {float4(q*float2(grid.z,-grid.z),0.5,1.0),points[i].uv,p.y};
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
    }
    func include(_ batch:Batch,offset:V = .zero) {
        var pts=[SIMD3<Float>]()
        var lo=P(repeating:1e6),hi = -lo
        for i in stride(from:0,to:batch.vert.count,by:3) {
            // Ground ribbons receive shade. Excluding them prevents self-shadowing
            // and keeps the depth atlas free of overlapping pavement layers.
            if batch.vert[i].uv != .zero {continue}
            for j in i..<i+3 {
                let v=batch.vert[j].pos+SIMD3<Float>(offset)
                pts.append(v)
                let p=P(Double(v.x),Double(v.z)), q=p+Self.ray*Double(v.y)
                lo=simd_min(lo,simd_min(p,q));hi=simd_max(hi,simd_max(p,q))
            }
        }
        guard !pts.isEmpty else {return}
        let buffer=pts.withUnsafeBytes {device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}
        cells.append(Casters(vertices:buffer,count:pts.count,minPt:lo,maxPt:hi))
    }
    func setSpray(_ image:CGImage) {
        leafTexture=try! MTKTextureLoader(device:device).newTexture(cgImage:image,options:[.generateMipmaps:true,.SRGB:false])
    }
    func includeLeaves(_ vertices:[Vertex]) {
        struct LeafPoint { let p:SIMD3<Float>,uv:SIMD2<Float> }
        guard !vertices.isEmpty else {return}
        var lo=P(repeating:1e6),hi = -lo
        let pts=vertices.map { v in
            let q=P(Double(v.pos.x),Double(v.pos.z))+Self.ray*Double(v.pos.y)
            lo=simd_min(lo,q);hi=simd_max(hi,q)
            return LeafPoint(p:v.pos,uv:v.uv)
        }
        let buffer=pts.withUnsafeBytes {device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}
        foliage.append(Casters(vertices:buffer,count:pts.count,minPt:lo,maxPt:hi))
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
                encoder.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:cell.count,instanceCount:instances)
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
