import SceneKit
import MetalKit
import simd

/// Reflect the eye in the pane, then rasterise just the drone from that
/// viewpoint. Four 256 px views share a depth pass. The last sixteen lines
/// carry the direction and slot for each active frontage, cleared every pass.
final class DroneMirror {
    struct Pane {
        let centre:V, n:V, half:P, key:Int
    }
    weak var owner:World?
    private var grid=[PKey:[Pane]]()
    private let pipeline:MTLRenderPipelineState, depth:MTLDepthStencilState
    let texture:MTLTexture
    private let zBuffer:MTLTexture
    private(set) var keys=[Int]()
    private let alwaysClear=CommandLine.arguments.contains("--always-clear-mirror")
    private var empty=false
    private(set) var passes=0, reused=0, populated=0
    func report() {
        print("Drone mirror: \(passes) passes, \(populated) populated, \(reused) repeated clears avoided, depth storage \(zBuffer.allocatedSize) bytes")
    }
    func add(_ p:V,_ n:P,_ w:Double,_ h:Double,_ key:Int) {
        // Lookup rows follow the four 256-square views. Both the encoder
        // and the sampling shader address one texel per frontage.
        precondition(key>=0 && key/texture.width < texture.height-256)
        let cell=PKey(floor(P(p.x,p.z)/24))
        grid[cell,default:[]].append(Pane(centre:p,n:v(n,0),half:P(w,h)*0.5,key:key))
    }
    init(_ gpu:MTLDevice) {
        let code="""
        #include <metal_stdlib>
        using namespace metal;
        struct Out {float4 p [[position]]; float4 tint; float3 local;};
        vertex Out mirror(uint i [[vertex_id]],constant float4x4 &model [[buffer(0)]],
                          constant float4 &view [[buffer(1)]],constant float4 &eye [[buffer(2)]],
                          const device float3 *mesh [[buffer(3)]],const device float4 *colour [[buffer(4)]]) {
            if (eye.w<0) {
                // A single oversized triangle clipped to the lookup texel.
                float2 corner=float2(i==1?2:0,i==2?2:0);
                return {float4(corner*2-1,0,1),view,float3(0)};
            }
            float3 forward=normalize(view.xyz);
            float3 right=normalize(cross(forward,float3(0,1,0)));
            float3 up=cross(right,forward);
            float3 p=(model*float4(mesh[i],1)).xyz-eye.xyz;
            float z=dot(p,forward);
            float2 xy=float2(dot(p,right),dot(p,up))*length(view.xyz)/1.4;
            return {float4(xy,z-0.1,z),colour[i],p};
        }
        fragment float4 finish(Out in [[stage_in]]) {
            if (in.p.y>=256) return in.tint;
            float3 n=normalize(cross(dfdx(in.local),dfdy(in.local)));
            if (dot(n,in.local)>0) n = -n;
            float daylight=0.46+0.74*saturate(dot(n,normalize(float3(-1.38,1,0.77))));
            return float4(in.tint.rgb*(in.tint.a>0.5?1.8:daylight),1);
        }
        """
        let lib=try! gpu.makeLibrary(source:code,options:nil)
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=lib.makeFunction(name:"mirror")
        d.fragmentFunction=lib.makeFunction(name:"finish")
        d.colorAttachments[0].pixelFormat = .rgba16Float
        d.depthAttachmentPixelFormat = .depth32Float
        pipeline=try! gpu.makeRenderPipelineState(descriptor:d)
        let z=MTLDepthStencilDescriptor()
        z.depthCompareFunction = .less
        z.isDepthWriteEnabled=true
        depth=gpu.makeDepthStencilState(descriptor:z)!
        let spec=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba16Float,width:1024,height:272,mipmapped:false)
        spec.usage=[.shaderRead,.renderTarget]; spec.storageMode = .private
        texture=gpu.makeTexture(descriptor:spec)!
        texture.label="Reflected drone"
        spec.pixelFormat = .depth32Float
        spec.usage = .renderTarget
        // The four views only share depth within this render pass.
        if gpu.supportsFamily(.apple1) && !alwaysClear {spec.storageMode = .memoryless}
        if let depth=gpu.makeTexture(descriptor:spec) {zBuffer=depth}
        else {
            spec.storageMode = .private
            zBuffer=gpu.makeTexture(descriptor:spec)!
        }
    }

    private struct View {
        let eye:V, delta:V, point:V, score:Double
    }
    private func visible(_ eye:V,_ target:V)->[(Int,View)] {
        let cell=PKey(floor(P(eye.x,eye.z)/24))
        var best=[Int:View]()
        for x in -1...1 {for z in -1...1 {
            guard let panes=grid[cell &+ PKey(x,z)] else {continue}
            for p in panes {
                let a=dot(eye-p.centre,p.n), b=dot(target-p.centre,p.n)
                if a<0.08 || b<0.52 || a+b>21 {continue}
                let virtual=eye-p.n*(2*a), delta=target-virtual
                let d2=length_squared(delta)
                if d2>441 || d2<4 || (a+b)*(a+b)<0.04*d2 {continue}
                let point=virtual+delta*(a/(a+b))
                let local=point-p.centre
                let outside=simd_max(.zero,P(abs(local.x*p.n.z-local.z*p.n.x),abs(local.y))-p.half)
                // Include panes clipped by a rotor even if the body misses.
                let margin=1.3*a*sqrt(d2)/((a+b)*(a+b))
                if length_squared(outside)>margin*margin {continue}
                let score=d2+length_squared(outside)*64
                if let old=best[p.key],old.score<=score {continue}
                best[p.key]=View(eye:virtual,delta:delta,point:point,score:score)
            }
        }}
        var selected=[(Int,View)]()
        for (key,v) in best.sorted(by:{$0.value.score==$1.value.score ? $0.key<$1.key:$0.value.score<$1.value.score}) {
            let from=v.point+normalize(v.delta)*0.09
            guard owner?.unobstructed(from,target)==true else {continue}
            selected.append((key,v))
            if selected.count==4 {break}
        }
        return selected
    }

    func encode(_ work:MTLCommandBuffer,_ eye:V,_ drone:DroneShadow) {
        let views=drone.mirrorCentre.map{visible(eye,$0)} ?? []
        // Recheck the panes every frame. Always clear on first use and
        // after any populated pass, including the last frame of combat.
        if empty && views.isEmpty && !alwaysClear {reused+=1;return}
        keys=views.map{$0.0}
        let pass=MTLRenderPassDescriptor()
        let c=pass.colorAttachments[0]!
        c.texture=texture; c.loadAction = .clear; c.storeAction = .store
        c.clearColor=MTLClearColorMake(0,0,0,0)
        pass.depthAttachment.texture=zBuffer
        pass.depthAttachment.loadAction = .clear
        pass.depthAttachment.storeAction = .dontCare
        pass.depthAttachment.clearDepth=1
        let e=work.makeRenderCommandEncoder(descriptor:pass)!
        e.label="Drone in glazing"
        e.setRenderPipelineState(pipeline)
        e.setDepthStencilState(depth)
        for (slot,item) in views.enumerated() {
            let (key,v)=item
            var ray=SIMD4<Float>(SIMD3<Float>(v.delta),Float(slot+1))
            var origin=SIMD4<Float>(SIMD3<Float>(v.eye),1)
            func region(_ x:Int,_ y:Int,_ side:Int) {
                e.setViewport(MTLViewport(originX:Double(x),originY:Double(y),width:Double(side),height:Double(side),znear:0,zfar:1))
                e.setScissorRect(MTLScissorRect(x:x,y:y,width:side,height:side))
            }
            region(256*slot,0,256)
            e.setVertexBytes(&ray,length:16,index:1)
            e.setVertexBytes(&origin,length:16,index:2)
            drone.drawMirror(e)
            region(key%1024,256+key/1024,1)
            origin.w = -1
            e.setVertexBytes(&origin,length:16,index:2)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        }
        e.endEncoding()
        empty=views.isEmpty
        passes+=1
        if !empty {populated+=1}
    }

    static let sample="""
    uint mirrorKey=uint(index)+mirrorBase;
    float4 viewInfo=droneGlass.read(uint2(mirrorKey%1024,256+mirrorKey/1024));
    if (viewInfo.w>0.5) {
        float3 forward=normalize(viewInfo.xyz);
        float3 right=normalize(cross(forward,float3(0,1,0)));
        float3 up=cross(right,forward);
        float axis=dot(mirrorRay,forward);
        float range=length(viewInfo.xyz);
        float2 q=float2(dot(mirrorRay,right),-dot(mirrorRay,up))*range/max(axis*1.4,0.001);
        if (axis>0 && all(abs(q)<0.99)) {
            constexpr sampler linearMirror(coord::pixel,filter::linear);
            float2 pixel=float2(256.0*(viewInfo.w-0.5),128)+128.0*q;
            float4 moving=droneGlass.sample(linearMirror,pixel);
            float fade=smoothstep(2.0,3.8,range)*(1.0-smoothstep(16.0,21.0,range));
            street=street*(1.0-moving.a*fade)+moving.rgb*fade;
        }
    }
    """
}
