import SceneKit
import MetalKit

/// Sun and sky strengths written into the surface shaders. The live game has a
/// lower, warmer sun against cooler shade. Tests, bakes and plain pictures keep
/// the even light that was matched to photographs.
enum Daylight {
    static let late:Bool={
        let args=CommandLine.arguments
        if args.contains("--finish") || args.contains("--late") {return true}
        let offline=["--test","--render","--look","--walk-test","--export-outlines","--compare-motion","--cost-study","--plain-picture"]
        return !args.contains{offline.contains($0) || $0.hasPrefix("--bake")}
    }()
    private static func text(_ c:SIMD3<Double>)->String {"float3(\(c.x),\(c.y),\(c.z))"}
    static func sun(_ r:Double,_ g:Double,_ b:Double)->String {text(SIMD3(r,g,b)*(late ? SIMD3(1.46,1.20,0.90):SIMD3(repeating:1)))}
    static func sky(_ r:Double,_ g:Double,_ b:Double)->String {text(SIMD3(r,g,b)*(late ? SIMD3(0.70,0.79,0.98):SIMD3(repeating:1)))}
    /// Sun fades with depth in a crown, so clumps darken gradually instead of
    /// switching to full shade. Deep shade, as from a building, is unchanged.
    static func leafShade(_ depth:String,_ edges:String)->String {
        late ? "(1.0-exp2(-0.85*max(0.0,\(depth)-0.15)))":"smoothstep(\(edges),\(depth))"
    }
    /// Small groups of leaves look up the sun at slightly different points,
    /// which breaks straight shadow lines into dapples.
    static let dapple=late ? """
        {
            float2 tuft=floor(_surface.diffuseTexcoord*22.0);
            float2 h=fract(float2(dot(tuft,float2(0.7549,0.5698)),dot(tuft,float2(0.3247,0.8191)))*float2(17.0,23.0));
            coord+=(h-0.5)*0.9;
        }
        """:""
    /// A shadow edge widens with the distance to whatever casts it, by the real
    /// width of the sun's disc. Points wholly in sun or shade stop early.
    /// The turned samples need several frames to settle, so single pictures and
    /// `--no-steady` keep the fixed filter.
    static let softens:Bool={
        let args=CommandLine.arguments
        return late && SteadyPicture.on && (!args.contains("--look") || args.contains{$0.hasPrefix("steady:")})
    }()
    static let softShadow=softens ? """
        float thameTap(texture2d<float> tex,float2 texel,float reference) {
            constexpr sampler sm(coord::normalized,filter::nearest,address::repeat);
            float2 f=fract(texel-0.5);
            float4 hit=step(float4(reference),tex.gather(sm,texel/4096.0));
            return mix(mix(hit.w,hit.z,f.x),mix(hit.x,hit.y,f.x),f.y);
        }
        // Two turned samples a frame add up to the fixed filter of eight.
        float thamePair(texture2d<float> tex,float2 texel,float reference,float turn) {
            float2 o=float2(cos(turn),sin(turn))*0.8;
            return 0.5*(thameTap(tex,texel+o,reference)+thameTap(tex,texel-o,reference));
        }
        float thameSoft(texture2d<float> tex,texture2d<float> wide,float2 texel,float reference,float turn) {
            constexpr sampler sm(coord::normalized,filter::nearest,address::repeat);
            // The coarse map says whether an edge is near and how high it is.
            float2 middle=((texel-2048.0)*0.25+2048.0)/4096.0, along=float2(0.873,-0.487)/4096.0;
            float4 a=wide.gather(sm,middle-along)-reference-0.1, b=wide.gather(sm,middle+along)-reference-0.1;
            float far=max(max(max(a.x,a.y),max(a.z,a.w)),max(max(b.x,b.y),max(b.z,b.w)));
            float close=min(min(min(a.x,a.y),min(a.z,a.w)),min(min(b.x,b.y),min(b.z,b.w)));
            // Texels per metre of height: 1.87 m of ray, half the sun's disc.
            float reach=min(far*0.278,6.0);
            if (reach<1.0 || close>0.0) return thamePair(tex,texel,reference,turn);
            float sum=0.0;
            for (int i=0;i<4;i++) {
                float t=turn+float(i)*2.399963, r=sqrt((float(i)+0.5)/4.0)*reach;
                float2 o=float2(cos(t),sin(t))*r;
                // The disc lands on level ground as an ellipse along the ray.
                float2 q=texel+float2(0.487,0.873)*o.x+float2(0.873,-0.487)*(1.87*o.y);
                sum+=thameTap(tex,q,reference);
            }
            return sum*0.25;
        }
        """:""
    /// Neighbouring pixels and frames turn the samples differently, and
    /// combining frames averages them.
    static func shadow(_ map:String,_ texel:String,_ height:String)->String {
        guard softens else {return "thameShade(\(map),\(texel),\(height))"}
        let turn="6.2832*fract(sin(dot(p.xz+p.y,float2(127.1,311.7)))*4375.5+scn_frame.time*37.3)"
        return map=="sunFar" ? "thamePair(sunFar,\(texel),\(height),\(turn))"
                             : "thameSoft(\(map),sunFar,\(texel),\(height),\(turn))"
    }
    /// Light passing through a leaf towards the camera.
    static let leafGlow=late ? "1.0":"0.0"
    /// Sunlight reflected by the ground and by roofs. Uses the shadow and the
    /// relief that World.swift has already worked out for the pixel. The gloss
    /// of each material is a judgement by eye.
    static let sheen=late ? """
        if (cosSun>0.0 && occlusion<1.0) {
            // Most sunlit pixels do not face halfway between the sun and the
            // eye, so leave before working out their material.
            float3 between=L-viewRay;
            float along=dot(sunNormal,between), size2=dot(between,between);
            if (along>0.0 && along*along>0.60*size2) {
                half2 polish=road || channel ? half2(16.0,1.15):(stripe ? half2(18.0,0.70):
                    (flags || setts || kerb ? half2(15.0,0.62):(slate ? half2(26.0,1.0):
                    (clay ? half2(12.0,0.55):(bitumen ? half2(12.0,0.36):half2(0.0))))));
                if (polish.y>0.0h) {
                    float scale=rsqrt(size2);
                    // Half the squared length is one plus the cosine of the turn.
                    half bend=half(0.5*size2*scale), away=1.0h-saturate(bend), away2=away*away;
                    half fresnel=0.04h+0.96h*away2*away2*away;
                    half lobe=exp2(polish.x*1.4427h*half(along*scale-1.0));
                    half3 tone=half3(0.3h,0.6h,0.1h);
                    half grain=clamp(dot(half3(col),tone)/max(0.02h,dot(half3(_surface.diffuse.rgb),tone)),0.25h,1.6h);
                    lit+=direct*float(polish.y*(polish.x+8.0h)*0.125h*fresnel*lobe*grain/max(0.45h,bend));
                }
            }
        }
        """:""
    /// Sunlit ground in front of a wall lights the wall. Three strips are tested
    /// against the sun map. Each counts by how much of the wall's view it fills.
    /// Fronts across the street do the same. One warm grey stands for all paving
    /// and one brick tone for all fronts, which are estimates.
    /// Walls in full sun skip it, because it would hardly show there.
    static let bounce=late ? """
        float need=1.0-smoothstep(0.25,0.6,cosSun*(1.0-occlusion));
        if (need>0.0 && dot(_surface.position,_surface.position)<9025.0) {
            float base=low.w*32.0-16.0, rise=max(0.15,height), edge=1.0;
            float2 along=float2(-look.y,look.x);
            float3 depth=float3(1.1,3.6,9.5), end=float3(2.2,6.0,16.0);
            float glow=0.0;
            for (int i=0;i<3;i++) {
                float next=rise*rsqrt(rise*rise+end[i]*end[i]);
                float2 middle=p.xz+look*depth[i]+along*((i==1 ? -0.3:0.2)*depth[i]);
                glow+=2.0*(edge-next)*thameOpen(sunFar,middle,base);
                edge=next;
            }
            float fadeGlow=need*(1.0-smoothstep(65.0,95.0,length(_surface.position)));
            // Buildings that hide the sky return light instead, if sun reaches
            // the street between and their fronts are turned towards it.
            float facing=0.15+0.85*saturate(dot(look,float2(0.873,-0.487)));
            float air=thameOpen(sunFar,p.xz+look*7.0,base+3.5);
            skyLight+=\(sun(1.48,1.306,1.073))*float3(0.30,0.245,0.19)*(facing*air*loss*fadeSky*fadeGlow);
            skyLight+=\(sun(1.48,1.306,1.073))*float3(0.150,0.137,0.118)*(0.25*glow*fadeGlow);
        }
        """:""
    /// The sun in a window, only where the baked view shows open sky.
    static func glint(_ ray:String,_ strength:Double)->String {late ? """
        {
            float towards=saturate(dot(\(ray),float3(-0.7380,0.5348,0.4118)));
            float open=smoothstep(0.30,0.52,street.b)*smoothstep(-0.02,0.10,street.b-street.r);
            float wide=towards*towards;wide*=wide;wide*=wide;
            float tight=wide*wide;tight*=tight;tight*=tight;
            float core=tight*tight;core*=core;core*=core;
            street+=open*\(strength)*(float3(0.34,0.20,0.07)*wide+float3(1.5,1.02,0.55)*tight+float3(22.0,17.0,10.0)*core);
        }
        """:""}
    /// Highlights on car paint and glass, above white in the live picture.
    static let sparkle=late ? "float3(5.2,4.1,2.8)":"float3(1.6,1.39,1.15)"
    static let panorama=late ? "Afternoon.jpg":"Daylight.png"
}

/// The last step of the live picture. The scene arrives in linear light with
/// highlights above 1. This adds glow from bright surfaces, light shafts and a
/// warm haze towards the sun, then a filmic tone curve, a colour grade, a
/// slight vignette and dithering. All of it is an artistic choice.
///
/// Captures that are compared with photographs leave it out, so they still
/// show the colours of the model itself.
final class Finish {
    static let format=MTLPixelFormat.rg11b10Float
    /// Turned off by --plain-picture.
    static let live = !CommandLine.arguments.contains("--plain-picture")
    /// Direction towards the sun, matching the shadows.
    static let sun=normalize(SIMD3<Float>(Float(-Sunlight.ray.x),1,Float(-Sunlight.ray.y)))
    private struct View {
        var map:SIMD4<Float>       // output origin, and scene pixels per output pixel
        var size:SIMD2<Float>      // scene pixels in use
        var texel:SIMD2<Float>     // one over the scene texture size
        var lens:SIMD4<Float>      // near, far, focal length in scene pixels, reverse depth
        var sun:SIMD4<Float>       // direction in eye space, and strength of the shafts
        var up:SIMD4<Float>        // world up in eye space, eye height above sea level
        var resample:Float, hurt:Float
        var zoom:SIMD2<Float>      // finished pixels per scene pixel when frames are combined
    }
    private let bright,shafts,down,up,final,bare:MTLRenderPipelineState
    private var glow=[MTLTexture](), rays:MTLTexture?
    private var frame:UInt32=0

    init(_ device:MTLDevice) {
        let library=try! device.makeLibrary(source:Self.source,options:nil)
        func state(_ name:String,_ format:MTLPixelFormat,add:Bool=false,shaded:Bool=false)->MTLRenderPipelineState {
            let d=MTLRenderPipelineDescriptor()
            d.label="Finish "+name
            d.vertexFunction=library.makeFunction(name:"finishVertex")
            let choice=MTLFunctionConstantValues()
            var shaded=shaded
            choice.setConstantValue(&shaded,type:.bool,index:0)
            d.fragmentFunction=try! library.makeFunction(name:name,constantValues:choice)
            let c=d.colorAttachments[0]!
            c.pixelFormat=format
            if add {
                c.isBlendingEnabled=true
                c.sourceRGBBlendFactor = .one;c.destinationRGBBlendFactor = .one
            }
            return try! device.makeRenderPipelineState(descriptor:d)
        }
        bright=state("glowSource",Self.format)
        shafts=state("sunShafts",.r8Unorm)
        down=state("glowDown",Self.format)
        up=state("glowUp",Self.format,add:true)
        final=state("finishPicture",.bgra8Unorm_srgb,shaded:true)
        bare=state("finishPicture",.bgra8Unorm_srgb)
    }

    private func allocate(_ scene:MTLTexture) {
        let w=max(1,scene.width/4), h=max(1,scene.height/4)
        if glow.first?.width==w && glow.first?.height==h {return}
        func texture(_ format:MTLPixelFormat,_ w:Int,_ h:Int)->MTLTexture {
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:max(1,w),height:max(1,h),mipmapped:false)
            d.storageMode = .private;d.usage=[.renderTarget,.shaderRead]
            return scene.device.makeTexture(descriptor:d)!
        }
        glow=(0..<4).map{texture(Self.format,w>>$0,h>>$0)}
        rays=texture(.r8Unorm,w/2,h/2)
    }

    func draw(_ scene:MTLTexture,_ depth:MTLTexture,_ contact:MTLTexture?,_ part:CGRect,_ full:CGRect,_ eye:SCNNode,_ reverse:Bool,
              _ buffer:MTLCommandBuffer,_ output:MTLTexture,_ hurt:Float=0,steady:MTLTexture?=nil) {
        allocate(scene)
        let lens=eye.camera!, w=Float(part.width), h=Float(part.height)
        let focal=0.5*h/tan(Float(lens.fieldOfView) * .pi/360)
        let turn=eye.simdWorldTransform.inverse
        let s=turn*SIMD4<Float>(Self.sun,0), u=turn*SIMD4<Float>(0,1,0,0)
        // Fade the shafts out as the sun passes well outside the picture.
        let ahead = -s.z, at=SIMD2(s.x,s.y)/max(0.05,ahead)*focal/h
        let strength=ahead>0.08 ? max(0,min(1,(1.5-length(at))/0.8)):0
        frame &+= 1
        var view=View(map:SIMD4(Float(full.minX),Float(full.minY),w/Float(full.width),h/Float(full.height)),
                      size:SIMD2(w,h),texel:SIMD2(1/Float(scene.width),1/Float(scene.height)),
                      lens:SIMD4(Float(lens.zNear),Float(lens.zFar),focal,reverse ? 1:0),
                      sun:SIMD4(s.x,s.y,s.z,strength),up:SIMD4(u.x,u.y,u.z,eye.simdWorldPosition.y),
                      resample:part.width<full.width-0.5 ? 1:0,hurt:hurt,
                      zoom:steady==nil ? .zero:SIMD2(Float(full.width)/w,Float(full.height)/h))
        let scene=steady ?? scene
        func pass(_ name:String,_ state:MTLRenderPipelineState,_ target:MTLTexture,_ inputs:[MTLTexture],_ load:MTLLoadAction,_ box:CGRect?=nil) {
            let p=MTLRenderPassDescriptor()
            p.colorAttachments[0].texture=target
            p.colorAttachments[0].loadAction=load
            p.colorAttachments[0].storeAction = .store
            let e=buffer.makeRenderCommandEncoder(descriptor:p)!
            e.label=name
            e.setRenderPipelineState(state)
            if let box {e.setScissorRect(MTLScissorRect(x:Int(box.minX),y:Int(box.minY),width:Int(box.width),height:Int(box.height)))}
            e.setFragmentBytes(&view,length:MemoryLayout<View>.stride,index:0)
            for (i,t) in inputs.enumerated() {e.setFragmentTexture(t,index:i)}
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
            e.endEncoding()
        }
        pass("Glow source",bright,glow[0],[scene,depth],.dontCare)
        if strength>0 {pass("Sun shafts",shafts,rays!,[depth],.dontCare)}
        for i in 1..<4 {pass("Glow down",down,glow[i],[glow[i-1]],.dontCare)}
        for i in (0..<3).reversed() {pass("Glow up",up,glow[i],[glow[i+1]],.load)}
        pass("Finish picture",contact==nil ? bare:final,output,[scene,depth,glow[0],rays!]+(contact.map{[$0]} ?? []),.clear,full)
    }

    private static let source="""
    #include <metal_stdlib>
    using namespace metal;
    struct View {float4 map; float2 size,texel; float4 lens,sun,up; float resample,hurt; float2 zoom;};
    vertex float4 finishVertex(uint i [[vertex_id]]) {return float4(i==1 ? 3:-1,i==2 ? 3:-1,0,1);}
    constexpr sampler pixels(coord::pixel,filter::linear,address::clamp_to_edge);
    constexpr sampler unit(filter::linear,address::clamp_to_edge);

    inline float distanceAt(depth2d<float> z,float2 p,constant View &v) {
        float d=z.read(uint2(clamp(p,float2(0),v.size-1)));
        float a=v.lens.w>0.5 ? d:1.0-d;
        return v.lens.x/(a+(1.0-a)*v.lens.x/v.lens.y);
    }
    inline float luma(float3 c) {return dot(c,float3(0.2126,0.7152,0.0722));}

    // Four samples average a 4 x 4 block. Weighting by brightness keeps a
    // single hot pixel from flickering as it moves.
    fragment float4 glowSource(float4 at [[position]],constant View &v [[buffer(0)]],
                               texture2d<float> scene [[texture(0)]],depth2d<float> z [[texture(1)]]) {
        float2 p=at.xy*4, limit=v.size-1;
        float3 sum=0;float weight=0;
        float2 zoom=v.zoom.x>0 ? v.zoom:1;
        for (int i=0;i<4;i++) {
            float2 q=min(p+float2(i&1 ? 1:-1,i&2 ? 1:-1),limit);
            float3 c=min(scene.sample(pixels,q*zoom).rgb,float3(8));
            float w=1/(1+luma(c));
            sum+=c*w;weight+=w;
        }
        float3 c=sum/weight;
        float l=luma(c), knee=smoothstep(0.62,1.25,l);
        // Clouds glow less than sunlit walls and lamps.
        float sky=step(v.lens.y*0.96,distanceAt(z,p,v));
        return float4(c*knee*(1-0.72*sky),1);
    }
    fragment float4 glowDown(float4 at [[position]],texture2d<float> t [[texture(0)]]) {
        float2 p=at.xy*2;
        float3 c=t.sample(pixels,p).rgb*4;
        for (int i=0;i<4;i++) c+=t.sample(pixels,p+float2(i&1 ? 1.5:-1.5,i&2 ? 1.5:-1.5)).rgb;
        return float4(c/8,1);
    }
    fragment float4 glowUp(float4 at [[position]],texture2d<float> t [[texture(0)]]) {
        float2 p=at.xy*0.5;
        float3 c=0;
        for (int i=0;i<4;i++) c+=t.sample(pixels,p+float2(i&1 ? 0.75:-0.75,i&2 ? 0.75:-0.75)).rgb;
        return float4(c*0.25*0.82,1);
    }
    // March towards the sun and measure how much open sky lies on the way.
    fragment float sunShafts(float4 at [[position]],constant View &v [[buffer(0)]],depth2d<float> z [[texture(0)]]) {
        float2 p=at.xy*8;
        float2 sun=0.5*v.size+float2(v.sun.x,-v.sun.y)/max(0.05,-v.sun.z)*v.lens.z;
        float2 way=sun-p;
        float reach=min(length(way),0.62*v.size.y);
        float2 step=normalize(way+1e-4)*reach/14;
        float jitter=fract(52.982*fract(dot(at.xy,float2(.06711056,.00583715))));
        float sum=0,weight=0;
        for (int i=0;i<14;i++) {
            float2 q=p+step*(float(i)+jitter);
            float w=1-float(i)/18;
            if (all(q>=0) && all(q<v.size)) sum+=w*smoothstep(0.80*v.lens.y,0.97*v.lens.y,distanceAt(z,q,v));
            // Beyond the picture the sky above roofs counts as open.
            else sum+=w*(q.y<0 ? 0.7:0.0);
            weight+=w;
        }
        return sum/weight;
    }

    constant bool shaded [[function_constant(0)]];
    // The contact shade of the scene pixel, without spreading it over an edge.
    inline float contactAt(depth2d<float> z,texture2d<float> shade,int2 p,float centre,constant View &v) {
        if (centre<.72 || centre>37.0) return 1;
        // The shade has one sample per 2 x 2 pixels, taken at the first.
        float tolerance=1/(.012+centre*4.6/v.lens.z), sum=0, weights=1e-4;
        int2 middle=(p+1)/2, last=int2(v.size-1)/2;
        for (int j=-1;j<=1;j++) for (int i=-1;i<=1;i++) {
            int2 q=clamp(middle+int2(i,j),int2(0),last);
            float2 away=float2(q*2-p)*0.34;
            float dz=(distanceAt(z,float2(q*2),v)-centre)*tolerance;
            float w=max(0.0,1-0.25*dot(away,away))/(1+dz*dz);
            weights+=w;sum+=w*shade.read(uint2(q)).r;
        }
        return (sum+1e-4)/weights;
    }
    inline float3 enlarged(texture2d<float> scene,float2 p,float2 size) {
        float2 c=floor(p-0.5)+0.5, f=p-c;
        float2 w0=f*(-0.5+f*(1-0.5*f)), w1=1+f*f*(-2.5+1.5*f), w2=f*(0.5+f*(2-1.5*f)), w3=f*f*(-0.5+0.5*f);
        float2 w12=w1+w2, limit=size-0.5;
        float2 a=clamp(c-1,0.5,limit), b=clamp(c+w2/w12,0.5,limit), d=clamp(c+2,0.5,limit);
        float3 mid=scene.sample(pixels,b).rgb;
        float3 sum=scene.sample(pixels,float2(b.x,a.y)).rgb*(w12.x*w0.y)+scene.sample(pixels,float2(a.x,b.y)).rgb*(w0.x*w12.y)
            +mid*(w12.x*w12.y)+scene.sample(pixels,float2(d.x,b.y)).rgb*(w3.x*w12.y)
            +scene.sample(pixels,float2(b.x,d.y)).rgb*(w12.x*w3.y);
        float weight=w12.x*w0.y+w0.x*w12.y+w12.x*w12.y+w3.x*w12.y+w12.x*w3.y;
        // Highlights above 1 would ring, so stay near the middle sample.
        return clamp(sum/weight,mid*0.5,mid*1.5+0.02);
    }
    // Combining frames softens fine detail a little. Put it back without
    // going past the brightest and darkest neighbours.
    inline float3 crisp(texture2d<float> t,int2 p,int2 last) {
        float3 c=t.read(uint2(p)).rgb, sum=0, low=c, high=c;
        for (int i=0;i<4;i++) {
            float3 n=t.read(uint2(clamp(p+int2(i<2 ? i*2-1:0,i<2 ? 0:i*2-5),int2(0),last))).rgb;
            sum+=n;low=min(low,n);high=max(high,n);
        }
        return clamp(c+(c-sum*0.25)*0.45,low,high);
    }
    // Filmic curve: a soft toe, a nearly straight middle and a long shoulder.
    inline float3 film(float3 x) {
        x=max(x,0);
        return x*(2.51*x+0.03)/(x*(2.43*x+0.59)+0.14);
    }
    fragment float4 finishPicture(float4 at [[position]],constant View &v [[buffer(0)]],
                                  texture2d<float> scene [[texture(0)]],depth2d<float> z [[texture(1)]],
                                  texture2d<float> glow [[texture(2)]],texture2d<float> rays [[texture(3)]],
                                  texture2d<float> shade [[texture(4),function_constant(shaded)]]) {
        float2 p=(at.xy-v.map.xy)*v.map.zw;
        float3 c=v.zoom.x>0 ? crisp(scene,int2(at.xy-v.map.xy),int2(v.size*v.zoom+0.5)-1):(v.resample>0.5 ? enlarged(scene,p,v.size):scene.read(uint2(p)).rgb);
        float far=distanceAt(z,p,v);
        if (shaded) c*=contactAt(z,shade,int2(p),far,v);
        float2 offset=p-0.5*v.size;
        float3 view=normalize(float3(offset.x,-offset.y,-v.lens.z));
        float toward=dot(view,v.sun.xyz), sky=smoothstep(0.93*v.lens.y,0.985*v.lens.y,far);
        float rise=dot(view,v.up.xyz);

        // Air between the eye and the scene: blue away from the sun, gold
        // towards it, thicker near the ground.
        float near=saturate(0.5+0.5*toward), near3=near*near*near, glare=near3*near3*near;
        float air=(1-exp(-far*0.0042))*(1-sky)*saturate(1.15-1.6*max(0.0,rise));
        float3 haze=mix(float3(0.50,0.62,0.76),float3(1.08,0.80,0.50),glare);
        c=mix(c,haze*(0.72+0.5*glare),air*(0.20+0.36*glare));

        // The sun itself, its halo and a warm horizon, behind thin cloud.
        if (sky>0) {
            float disc=smoothstep(0.99955,0.99985,toward), t2=saturate(toward), t4=t2*t2;
            t4*=t4;
            float t12=t4*t4*t4, t60=t12*t12;t60*=t60*t12;
            float t420=t60*t60*t60;t420*=t420*t60;
            float halo=1.5*t420+0.55*t60+0.16*t12;
            c+=sky*(float3(1.0,0.78,0.46)*halo+float3(14,12,9)*disc);
            c=mix(c,c*float3(1.10,0.99,0.86)+float3(0.05,0.025,0),sky*exp(-7*max(0.0,rise))*(0.35+0.65*glare));
        }

        float2 uv=p*0.25/float2(glow.get_width(),glow.get_height());
        c+=glow.sample(unit,uv).rgb*float3(0.34,0.31,0.27);
        if (v.sun.w>0) {
            float shaft=rays.sample(unit,uv).r;
            c+=float3(1.0,0.80,0.52)*(shaft*shaft*0.20*v.sun.w*near3*near3);
        }

        // Leaves and grass lean from lime towards olive.
        float green=saturate((c.g-max(c.r,c.b))/max(c.g,1e-3)*2.4)*(1-sky);
        float leaf=luma(c);
        c=mix(c,mix(float3(leaf),c,0.66)*float3(1.06,0.92,0.92),green);

        float3 t=film(c*0.80);
        float l=luma(t);
        // Cool shade, warm light, and a little more colour in the middle.
        t*=mix(float3(0.93,0.985,1.10),float3(1.045,1.0,0.925),smoothstep(0.04,0.62,l));
        t=mix(float3(l),t,1.10);
        float2 edge=(offset/v.size)*float2(1.0,0.92);
        t*=1-(0.34-0.20*sky)*smoothstep(0.18,0.62,dot(edge,edge)*1.55);
        // A hit drains the colour for a moment. The HUD adds the red edges.
        if (v.hurt>0) {
            t=mix(t,float3(luma(t)),0.55*v.hurt);
        }
        // Break up banding in the sky. The pattern stays still.
        float noise=fract(52.982*fract(dot(at.xy,float2(.06711056,.00583715))))-0.5;
        t=saturate(t);
        t+=noise/255*max(sqrt(t),0.08)*2.0;
        return float4(saturate(t),1);
    }
    """
}
