import SceneKit
import MetalKit
import simd

/// Builds each live frame from the current one and those before it. The scene
/// is drawn with a shift of less than a pixel that changes every frame. The
/// depth of each pixel then says where that point was in the last picture, so
/// the two can be combined. Edges and leaves become smooth and still, and a
/// scene drawn at reduced size regains the detail of the full one.
///
/// Old colour is limited to the range around the pixel now, which removes
/// trails. Sparks, flashes and marks are drawn afterwards and never blended.
/// Checks and plain pictures leave this out.
final class SteadyPicture {
    static let on = !CommandLine.arguments.contains("--no-steady")
    private struct View {
        var turn:simd_float4x4     // eye space now to eye space in the last frame
        var part,shift:SIMD2<Float>    // scene pixels in use, and where they moved this frame
        var out:SIMD2<Float>       // size of the finished picture
        var focal:SIMD2<Float>     // focal length over height, now and before
        var lens:SIMD4<Float>      // near, far, focal length in scene pixels, reverse depth
        var drone,motion:SIMD4<Float>  // centre and radius now, and the way back to the last frame
        var fresh:Float, quick:Float
    }
    private let device:MTLDevice
    private let state,both:MTLRenderPipelineState
    private var past=[MTLTexture](), shown:MTLTexture?
    private var turn=0, count=0, started=false, last=CGSize.zero
    private var eye=simd_float4x4(1), focal:Float=1, target=SIMD3<Float>.zero

    init(_ device:MTLDevice) {
        self.device=device
        let library=try! device.makeLibrary(source:Self.source,options:nil)
        func make(_ copies:Int)->MTLRenderPipelineState {
            let d=MTLRenderPipelineDescriptor()
            d.label="Steady picture"
            d.vertexFunction=library.makeFunction(name:"steadyVertex")
            d.fragmentFunction=library.makeFunction(name:copies==1 ? "steady":"steadyBoth")
            for i in 0..<copies {d.colorAttachments[i].pixelFormat=i==0 ? .rgba16Float:Finish.format}
            return try! device.makeRenderPipelineState(descriptor:d)
        }
        state=make(1);both=make(2)
    }
    func forget() {started=false}

    /// The shift for the coming frame in scene pixels, spread evenly in time.
    func next()->SIMD2<Float> {
        func radical(_ i:Int,_ b:Int)->Float {
            var i=i, f:Float=1, r:Float=0
            while i>0 {f/=Float(b);r+=f*Float(i%b);i/=b}
            return r
        }
        count=(count+1)%16
        return SIMD2(radical(count+1,2)-0.5,radical(count+1,3)-0.5)
    }

    /// Returns the combined picture. `copy` asks for one that can be drawn on.
    func draw(_ scene:MTLTexture,_ depth:MTLTexture,_ contact:MTLTexture?,_ part:CGRect,_ size:CGSize,_ shift:SIMD2<Float>,_ camera:SCNNode,
              _ reverse:Bool,_ drone:SCNNode?,_ quick:Bool,_ copy:Bool,_ buffer:MTLCommandBuffer)->MTLTexture {
        if past.first?.width != scene.width || past.first?.height != scene.height {
            func texture(_ format:MTLPixelFormat)->MTLTexture {
                let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:scene.width,height:scene.height,mipmapped:false)
                d.storageMode = .private;d.usage=[.renderTarget,.shaderRead]
                return device.makeTexture(descriptor:d)!
            }
            past=[texture(.rgba16Float),texture(.rgba16Float)];shown=texture(Finish.format);started=false
        }
        let lens=camera.camera!, now=camera.simdWorldTransform
        let length=0.5/tan(Float(lens.fieldOfView) * .pi/360)
        let moved=simd_length(now.columns.3-eye.columns.3)
        if moved>2.5 || size != last {started=false}
        last=size
        let inverse=now.inverse, place=drone?.simdWorldPosition ?? SIMD3(0,-1000,0)
        let centre=inverse*SIMD4(place,1), back=inverse*SIMD4(target-place,0)
        let flying=drone != nil && !drone!.isHidden && simd_length(target-place)<2
        var view=View(turn:eye.inverse*now,part:SIMD2(Float(part.width),Float(part.height)),shift:shift,
                      out:SIMD2(Float(size.width),Float(size.height)),focal:SIMD2(length,focal),
                      lens:SIMD4(Float(lens.zNear),Float(lens.zFar),length*Float(part.height),reverse ? 1:0),
                      drone:SIMD4(centre.x,centre.y,centre.z,flying ? 0.85:0),motion:back,
                      fresh:started ? 0:1,quick:quick || copy ? 1:0)
        let old=past[turn], new=past[1-turn]
        turn=1-turn;eye=now;focal=length;target=place;started=true
        let p=MTLRenderPassDescriptor()
        for (i,t) in (copy ? [new,shown!]:[new]).enumerated() {
            p.colorAttachments[i].texture=t
            p.colorAttachments[i].loadAction = .dontCare
            p.colorAttachments[i].storeAction = .store
        }
        let e=buffer.makeRenderCommandEncoder(descriptor:p)!
        e.label="Steady picture"
        e.setRenderPipelineState(copy ? both:state)
        // The picture sits in the corner of its texture when the map is open.
        e.setScissorRect(MTLScissorRect(x:0,y:0,width:min(scene.width,Int(size.width)),height:min(scene.height,Int(size.height))))
        e.setFragmentBytes(&view,length:MemoryLayout<View>.stride,index:0)
        e.setFragmentTexture(scene,index:0);e.setFragmentTexture(depth,index:1)
        e.setFragmentTexture(old,index:2);e.setFragmentTexture(contact ?? scene,index:3)
        var shaded:Int32=contact==nil ? 0:1
        e.setFragmentBytes(&shaded,length:4,index:1)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        e.endEncoding()
        return copy ? shown!:new
    }

    private static let source="""
    #include <metal_stdlib>
    using namespace metal;
    struct View {float4x4 turn; float2 part,shift,out,focal; float4 lens,drone,motion; float fresh,quick;};
    vertex float4 steadyVertex(uint i [[vertex_id]]) {return float4(i==1 ? 3:-1,i==2 ? 3:-1,0,1);}
    constexpr sampler pixels(coord::pixel,filter::linear,address::clamp_to_edge);
    inline float distanceAt(depth2d<float> z,int2 p,constant View &v) {
        float d=z.read(uint2(clamp(p,int2(0),int2(v.part)-1)));
        float a=v.lens.w>0.5 ? d:1.0-d;
        return v.lens.x/(a+(1.0-a)*v.lens.x/v.lens.y);
    }
    // Light and two colour differences. Bright pixels are squeezed first, so
    // that one of them cannot outweigh all its neighbours.
    inline float3 pack(float3 c) {
        c/=1+max(c.r,max(c.g,c.b));
        return float3(dot(c,float3(0.25,0.5,0.25)),0.5*(c.r-c.b),dot(c,float3(-0.25,0.5,-0.25)));
    }
    inline float3 unpack(float3 y) {
        float3 c=max(float3(y.x+y.y-y.z,y.x+y.z,y.x-y.y-y.z),0);
        return c/max(1-max(c.r,max(c.g,c.b)),0.004);
    }
    inline float contactAt(depth2d<float> z,texture2d<float> shade,int2 p,float centre,constant View &v) {
        if (centre<.72 || centre>37.0) return 1;
        // The shade has one sample per 2 x 2 pixels, taken at the first.
        float tolerance=1/(.012+centre*4.6/v.lens.z), sum=0, weights=1e-4;
        int2 middle=(p+1)/2, last=int2(v.part-1)/2;
        // Most of the picture has no contact shade, and one look shows it.
        constexpr sampler open(coord::pixel,filter::nearest,address::clamp_to_edge);
        float4 around=shade.gather(open,float2(clamp(middle,int2(1),last)));
        if (min(min(around.x,around.y),min(around.z,around.w))>0.995) return 1;
        // Five of nine samples are enough, because later frames add the rest.
        for (int j=-1;j<=1;j++) for (int i=-1;i<=1;i++) {
            if (((i+j)&1)!=0) continue;
            int2 q=clamp(middle+int2(i,j),int2(0),last);
            float2 away=float2(q*2-p)*0.34;
            float dz=(distanceAt(z,q*2,v)-centre)*tolerance;
            float w=max(0.0,1-0.25*dot(away,away))/(1+dz*dz);
            weights+=w;sum+=w*shade.read(uint2(q)).r;
        }
        return (sum+1e-4)/weights;
    }
    inline float3 before(texture2d<float> t,float2 p,float2 size) {
        float2 c=floor(p-0.5)+0.5, f=p-c;
        float2 w0=f*(-0.5+f*(1-0.5*f)), w1=1+f*f*(-2.5+1.5*f), w2=f*(0.5+f*(2-1.5*f)), w3=f*f*(-0.5+0.5*f);
        float2 w12=w1+w2, limit=size-0.5;
        float2 a=clamp(c-1,0.5,limit), b=clamp(c+w2/w12,0.5,limit), d=clamp(c+2,0.5,limit);
        float3 sum=t.sample(pixels,float2(b.x,a.y)).rgb*(w12.x*w0.y)+t.sample(pixels,float2(a.x,b.y)).rgb*(w0.x*w12.y)
            +t.sample(pixels,b).rgb*(w12.x*w12.y)+t.sample(pixels,float2(d.x,b.y)).rgb*(w3.x*w12.y)
            +t.sample(pixels,float2(b.x,d.y)).rgb*(w12.x*w3.y);
        return max(sum/(w12.x*w0.y+w0.x*w12.y+w12.x*w12.y+w3.x*w12.y+w12.x*w3.y),0);
    }
    inline float4 combine(float2 at,constant View &v,texture2d<float> scene,depth2d<float> z,texture2d<float> past,
                          texture2d<float> shade,int shaded) {
        float2 uv=at/v.out, p=uv*v.part, q=p+v.shift, ratio=v.out/v.part;
        int2 middle=int2(floor(q)), last=int2(v.part)-1;
        float3 sum=0,first=0,second=0,low=1e3,high=-1e3;
        float weight=0,nearest=1e9,best=0;
        for (int j=-1;j<=1;j++) for (int i=-1;i<=1;i++) {
            int2 s=clamp(middle+int2(i,j),int2(1),last-1);
            float3 c=pack(scene.read(uint2(s)).rgb);
            float2 away=(float2(middle+int2(i,j))+0.5-q)*ratio;
            float w=exp(-2.0*dot(away,away));
            sum+=c*w;weight+=w;best=max(best,w);
            first+=c;second+=c*c;low=min(low,c);high=max(high,c);
            // The closest surface decides the motion, so outlines stay whole.
            if (((i+j)&1)==0) nearest=min(nearest,distanceAt(z,s,v));
        }
        float3 now=sum/max(weight,1e-5);
        float own=distanceAt(z,middle,v);
        float3 dim=1;
        if (shaded) {
            // Contact shade joins here, so it is steadied with the rest.
            float k=contactAt(z,shade,middle,own,v);
            dim=k;
        }
        if (v.fresh>0.5) return float4(unpack(now)*dim,nearest);
        float2 from=uv;
        float expected=nearest;
        // The weapon moves with the eye.
        bool drone=false;
        if (nearest>0.72) {
            float2 o=p-0.5*v.part;
            float3 place=float3(o.x,-o.y,-v.lens.z)*(nearest/v.lens.z);
            if (v.drone.w>0) {float3 d=place-v.drone.xyz;drone=dot(d,d)<v.drone.w*v.drone.w;if (drone) place+=v.motion.xyz;}
            float3 old=(v.turn*float4(place,1)).xyz;
            if (old.z>-0.05) return float4(unpack(now)*dim,nearest);
            expected=-old.z;
            float2 ndc=float2(old.x,-old.y)/-old.z*v.focal.y;
            from=0.5+ndc*float2(v.part.y/v.part.x,1);
        }
        if (any(from<=0) || any(from>=1)) return float4(unpack(now)*dim,nearest);
        float3 history=pack(before(past,from*v.out,v.out));
        // The stored picture includes contact shade, so compare like with like.
        float3 d3=pack(unpack(now)*dim);
        float3 change=d3-now;
        first/=9;second/=9;
        float3 spread=sqrt(max(second-first*first,0));
        float speed=length((from-uv)*v.out);
        float reach=mix(1.5,1.0,saturate(speed*0.05));
        float3 a=max(low,first-reach*spread)+change, b=min(high,first+reach*spread)+change;
        float3 centre=0.5*(a+b), half_=0.5*(b-a)+1e-4, away=history-centre;
        float3 unit=abs(away/half_);
        float most=max(unit.x,max(unit.y,unit.z));
        if (most>1) {
            // Thin lines and lettering are missed by some frames. Where the last
            // picture shows the same surface, keep most of what it had.
            float stored=past.read(uint2(clamp(from*v.out,float2(0),v.out-1))).a;
            float same=1-smoothstep(0.02,0.06,abs(stored-expected)/expected);
            float keep=nearest>0.72 && !drone ? (1-v.quick)*0.85*same*(1-smoothstep(4.0,30.0,speed)):0;
            history=mix(centre+away/most,history,keep);
        }
        // A pixel that lies between samples this frame learns less from it.
        float share=mix(0.045,0.12,best);
        share=mix(share,0.20,saturate(speed*0.02));
        if (nearest<=0.72) share=max(share,0.35);
        // Beams last a few frames, so show them at once.
        if (v.quick>0.5) share=max(share,0.85*smoothstep(0.10,0.30,d3.x-history.x));
        return float4(unpack(mix(history,d3,share)),nearest);
    }
    fragment float4 steady(float4 at [[position]],constant View &v [[buffer(0)]],constant int &shaded [[buffer(1)]],
                           texture2d<float> scene [[texture(0)]],depth2d<float> z [[texture(1)]],
                           texture2d<float> past [[texture(2)]],texture2d<float> shade [[texture(3)]]) {
        return combine(at.xy,v,scene,z,past,shade,shaded);
    }
    struct Pair {float4 past [[color(0)]]; float4 shown [[color(1)]];};
    fragment Pair steadyBoth(float4 at [[position]],constant View &v [[buffer(0)]],constant int &shaded [[buffer(1)]],
                             texture2d<float> scene [[texture(0)]],depth2d<float> z [[texture(1)]],
                             texture2d<float> past [[texture(2)]],texture2d<float> shade [[texture(3)]]) {
        float4 c=combine(at.xy,v,scene,z,past,shade,shaded);
        return {c,c};
    }
    """
}
