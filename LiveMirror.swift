import SceneKit
import MetalKit
import simd

/// Lets glass, cars and water reflect what is really on screen. The combined
/// picture of the last frame is kept at a smaller size with the distance of each
/// pixel. A reflected ray is followed through it, so moving things, awnings and
/// neighbouring fronts appear in the right place. Where the ray leaves the
/// picture or passes behind something, the baked view of the street remains.
///
/// Only the live game has it. Tests, bakes and plain pictures do not.
final class LiveMirror {
    static let on=Daylight.late && SteadyPicture.on && !CommandLine.arguments.contains("--no-live-mirror")
    static let shared=LiveMirror(MTLCreateSystemDefaultDevice()!)
    static let size=(width:800,height:450)
    let picture,place:MTLTexture
    private let copy,note:MTLRenderPipelineState
    private struct View {
        var turn:simd_float4x4     // world to eye space of the stored picture
        var lens:SIMD4<Float>      // focal length over height, height over width, in use
        var out:SIMD4<Float>       // size of the finished picture
    }

    private init(_ gpu:MTLDevice) {
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba16Float,width:Self.size.width,height:Self.size.height,mipmapped:false)
        d.storageMode = .private;d.usage=[.renderTarget,.shaderRead]
        picture=gpu.makeTexture(descriptor:d)!
        picture.label="Last picture for reflections"
        // Five texels carry the eye. The shaders read them with the picture, so
        // the two always belong to the same frame.
        let s=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba32Float,width:5,height:1,mipmapped:false)
        s.storageMode = .shared;s.usage=[.renderTarget,.shaderRead]
        place=gpu.makeTexture(descriptor:s)!
        place.label="Eye of the last picture"
        let zero=[Float](repeating:0,count:20)
        place.replace(region:MTLRegionMake2D(0,0,5,1),mipmapLevel:0,withBytes:zero,bytesPerRow:80)
        let library=try! gpu.makeLibrary(source:Self.source,options:nil)
        func state(_ name:String,_ format:MTLPixelFormat)->MTLRenderPipelineState {
            let d=MTLRenderPipelineDescriptor()
            d.label="Live mirror "+name
            d.vertexFunction=library.makeFunction(name:"mirrorVertex")
            d.fragmentFunction=library.makeFunction(name:name)
            d.colorAttachments[0].pixelFormat=format
            return try! gpu.makeRenderPipelineState(descriptor:d)
        }
        copy=state("mirrorPicture",.rgba16Float);note=state("mirrorPlace",.rgba32Float)
    }

    /// Keeps a finished frame. Its alpha is the distance of each pixel.
    func keep(_ shown:MTLTexture,_ size:CGSize,_ eye:SCNNode,_ buffer:MTLCommandBuffer) {
        let lens=eye.camera!
        var view=View(turn:eye.simdWorldTransform.inverse,
                      lens:SIMD4(0.5/tan(Float(lens.fieldOfView) * .pi/360),Float(size.height/size.width),1,0),
                      out:SIMD4(Float(size.width),Float(size.height),0,0))
        for (state,target,name) in [(copy,picture,"Keep picture"),(note,place,"Keep eye")] {
            let p=MTLRenderPassDescriptor()
            p.colorAttachments[0].texture=target
            p.colorAttachments[0].loadAction = .dontCare
            p.colorAttachments[0].storeAction = .store
            let e=buffer.makeRenderCommandEncoder(descriptor:p)!
            e.label=name
            e.setRenderPipelineState(state)
            e.setFragmentBytes(&view,length:MemoryLayout<View>.stride,index:0)
            e.setFragmentTexture(shown,index:0)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
            e.endEncoding()
        }
    }

    static func attach(_ m:SCNMaterial) {
        guard on else {return}
        m.setValue(SCNMaterialProperty(contents:shared.picture),forKey:"livePicture")
        m.setValue(SCNMaterialProperty(contents:shared.place),forKey:"livePlace")
    }
    static let arguments=on ? "texture2d<float> livePicture;\ntexture2d<float> livePlace;":""
    /// Returns colour, and how far to trust it.
    static let declaration=on ? """
        float4 thameLive(texture2d<float> picture,texture2d<float> place,float3 p,float3 ray,float turn) {
            float4 lens=place.read(uint2(4,0));
            if (lens.z<0.5) return float4(0);
            float4x4 m=float4x4(place.read(uint2(0,0)),place.read(uint2(1,0)),place.read(uint2(2,0)),place.read(uint2(3,0)));
            float3 a=(m*float4(p+ray*0.12,1)).xyz, d=(m*float4(ray,0)).xyz;
            if (a.z>-0.5) return float4(0);
            float reach=45.0;
            if (d.z>0.0) reach=min(reach,(-0.5-a.z)/d.z);
            float3 b=a+d*reach;
            // Straight lines stay straight on screen, where one over the
            // distance changes evenly.
            float2 scale=lens.x*float2(lens.y,-1.0);
            float3 from=float3(0.5+a.xy*scale/-a.z,1.0/-a.z), to=float3(0.5+b.xy*scale/-b.z,1.0/-b.z), way=to-from;
            // Stop at the edge of the picture instead of wasting steps outside.
            float2 room=(step(0.0,way.xy)-from.xy)/(way.xy+select(float2(-1e-5),float2(1e-5),way.xy>=0.0));
            float last=min(1.0,min(room.x,room.y));
            if (last<=0.0 || any(from.xy<=0.0) || any(from.xy>=1.0)) return float4(0);
            constexpr sampler dots(coord::normalized,filter::nearest,address::clamp_to_edge);
            constexpr sampler smooth_(coord::normalized,filter::linear,address::clamp_to_edge);
            float before=0.0, step_=last/12.0;
            for (int i=0;i<12;i++) {
                float t=(float(i)+turn)*step_;
                float3 q=from+way*t;
                float z=1.0/q.z, seen=picture.sample(dots,q.xy,level(0)).a;
                if (z>seen+0.02*z) {
                    // Close in on the surface between the last two steps.
                    float low=before, high=t;
                    for (int j=0;j<4;j++) {
                        float half_=0.5*(low+high);
                        q=from+way*half_;
                        if (1.0/q.z>picture.sample(dots,q.xy,level(0)).a) high=half_; else low=half_;
                    }
                    q=from+way*high;
                    z=1.0/q.z;
                    float4 hit=picture.sample(dots,q.xy,level(0));
                    // Behind a nearer thing, not on it.
                    float miss=(z-hit.a)/z;
                    if (miss>0.06 || miss<-0.02) return float4(0);
                    float2 rim=min(q.xy,1.0-q.xy);
                    float trust=smoothstep(0.0,0.06,min(rim.x,rim.y))*(1.0-smoothstep(0.03,0.06,miss));
                    return float4(min(picture.sample(smooth_,q.xy,level(0)).rgb,float3(6.0)),trust);
                }
                before=t;
            }
            return float4(0);
        }
        """:""
    /// Replaces `into` with the live reflection from `p` where one is found.
    /// Glass that faces the eye reflects what is behind it, so it is skipped.
    static func sample(_ into:String,_ p:String,_ ray:String,_ facing:String,_ gain:String="1.0")->String {on ? """
        if (\(facing)<0.72 && dot(_surface.position,_surface.position)<4900.0) {
            float liveTurn=fract(sin(dot(\(p).xz+\(p).y,float2(127.1,311.7)))*4375.5+scn_frame.time*37.3);
            float4 live=thameLive(livePicture,livePlace,\(p),\(ray),liveTurn);
            \(into)=mix(\(into),live.rgb*(\(gain)),live.a*(1.0-smoothstep(0.60,0.72,\(facing))));
        }
        """:""}

    private static let source="""
    #include <metal_stdlib>
    using namespace metal;
    struct View {float4x4 turn; float4 lens,out;};
    vertex float4 mirrorVertex(uint i [[vertex_id]]) {return float4(i==1 ? 3:-1,i==2 ? 3:-1,0,1);}
    fragment float4 mirrorPicture(float4 at [[position]],constant View &v [[buffer(0)]],texture2d<float> shown [[texture(0)]]) {
        constexpr sampler s(coord::pixel,filter::linear,address::clamp_to_edge);
        float2 p=at.xy/float2(\(size.width),\(size.height))*v.out.xy;
        return float4(shown.sample(s,p).rgb,shown.read(uint2(p)).a);
    }
    fragment float4 mirrorPlace(float4 at [[position]],constant View &v [[buffer(0)]]) {
        int i=int(at.x);
        return i<4 ? v.turn[i]:v.lens;
    }
    """
}
