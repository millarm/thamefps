import Cocoa
import MetalKit
import SceneKit
import simd

/// Five outward faces at each waterline station. The player sees only
/// the upper hemisphere. Position and direction are in local survey metres.
final class Water {
    private let size=96, columns=12
    private var stations=[V]()
    private(set) var audioSegments=[(P,P)]()
    private var sections=[PKey:[Vertex]]()
    private(set) var triangles=0
    private(set) var nodes=[SCNNode]()

    func reach(_ a:V,_ b:V,spacing:Double,flowing:Bool=true,guide:((Double)->V)?=nil)->(V,V,V)->Void {
        let start=P(a.x,a.z), delta=P(b.x-a.x,b.z-a.z)
        let count=max(1,Int(ceil(length(delta)/spacing)))
        var previous=start
        let shared=stations.last==a+V(0,0.19,0)
        let first=stations.count-(shared ? 1:0)
        precondition(count<256)
        for i in (shared ? 1:0)...count {
            let t=Double(i)/Double(count)
            let p=guide?(t) ?? (a+(b-a)*t)
            let next=P(p.x,p.z)
            if flowing && i>0 {audioSegments.append((previous,next))}
            previous=next
            stations.append(p+V(0,0.19,0))
        }
        let axis=delta/dot(delta,delta)
        let key=PKey(floor((start+delta*0.5)/64))
        let origin=v(P(key)*64+32,0)
        return {p,q,r in
            for point in [p,q,r] {
                let t=min(1,max(0,dot(P(point.x,point.z)-start,axis)))
                let uv=SIMD2<Float>(Float(first)+Float(count)/256,Float(t*Double(count)))
                let local=point-origin+V(0,0.006,0)
                self.sections[key,default:[]].append(Vertex(pos:SIMD3<Float>(local),normal:[0,1,0],
                    rgb:SIMD3<Float>(repeating:1),uv:uv))
            }
            self.triangles+=1
        }
    }

    private var rows:Int {(stations.count+columns-1)/columns}
    func bake(_ scene:SCNScene,_ sun:Sunlight) throws {
        let camera=SCNNode()
        camera.camera=SCNCamera()
        camera.camera!.fieldOfView=90
        camera.camera!.zNear=0.045
        camera.camera!.zFar=World.farPlane
        scene.rootNode.addChildNode(camera)
        defer {camera.removeFromParentNode()}
        let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
        renderer.scene=scene
        renderer.pointOfView=camera
        let image=CGContext(data:nil,width:columns*5*size,height:rows*size,bitsPerComponent:8,bytesPerRow:0,
            space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
        for (i,p) in stations.enumerated() {
            camera.position=sc(p)
            sun.prepare(camera.position)
            for face in 0..<5 {
                autoreleasepool {
                    camera.eulerAngles=sc(face==4 ? V(Double.pi/2,0,0):V(0,-Double(face)*Double.pi/2,0))
                    let shot=renderer.snapshot(atTime:0,with:CGSize(width:size,height:size),antialiasingMode:.multisampling2X)
                    let dest=CGRect(x:(i%columns*5+face)*size,y:(rows-1-i/columns)*size,width:size,height:size)
                    image.draw(shot.cgImage(forProposedRect:nil,context:nil,hints:nil)!,in:dest)
                }
            }
            if i%100==99 {print("Waterline station \(i+1) of \(stations.count)")}
        }
        try ReflectionAtlas.validate(image,"Water.jpg")
        let data=NSBitmapImageRep(cgImage:image.makeImage()!).representation(using:.jpeg,properties:[.compressionFactor:0.94])!
        try data.write(to:URL(fileURLWithPath:"Water.jpg"),options:.atomic)
        try JSONEncoder().encode(stations).write(to:URL(fileURLWithPath:"Water.json"),options:.atomic)
        print("Baked \(stations.count*5) waterline views")
    }

    func install(_ scene:SCNScene,_ url:URL,_ sun:Sunlight) throws {
        let manifest=try Data(contentsOf:url.deletingPathExtension().appendingPathExtension("json"))
        let points=try JSONDecoder().decode([V].self,from:manifest)
        precondition(points.count==stations.count && zip(points,stations).allSatisfy{distance($0,$1)<0.00001},
                     "Rebuild water reflections with bash build.sh --bake-water")
        let gpu=MTLCreateSystemDefaultDevice()!
        let atlas=try ReflectionAtlas.load(url)
        precondition(atlas.width==columns*5*size && atlas.height==rows*size)
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba32Float,width:points.count,height:1,mipmapped:false)
        d.usage = .shaderRead
        let locations=gpu.makeTexture(descriptor:d)!
        let data=points.map{SIMD4<Float>(SIMD3<Float>($0),1)}
        locations.replace(region:MTLRegionMake2D(0,0,points.count,1),mipmapLevel:0,withBytes:data,bytesPerRow:points.count*16)
        let material=SCNMaterial()
        material.isDoubleSided=true
        material.lightingModel = .constant
        material.setValue(SCNMaterialProperty(contents:atlas),forKey:"banks")
        material.setValue(SCNMaterialProperty(contents:locations),forKey:"locations")
        material.setValue(SCNMaterialProperty(contents:sun.fine),forKey:"brookSun")
        LiveMirror.attach(material)
        material.shaderModifiers=[.surface:Self.shader]
        for (key,vertices) in sections {
            let g=StaticMesh.geometry(vertices)
            g.materials=[material]
            let node=SCNNode(geometry:g)
            node.position=sc(v(P(key)*64+32,0))
            node.castsShadow=false
            scene.rootNode.addChildNode(node)
            nodes.append(node)
        }
        sections.removeAll()
        print("Water: \(points.count) stations, \(triangles) triangles in \(nodes.count) cells")
    }
    static let shader="""
    #pragma arguments
    texture2d<float> banks;
    texture2d<float> locations;
    texture2d<float> brookSun;
    \(LiveMirror.arguments)
    #pragma declaration
    \(LiveMirror.declaration)
    float3 brookView(texture2d<float> atlas, float3 direction, float id, float lod) {
        float3 a=abs(direction);
        float face;
        float2 uv;
        if (direction.y>max(a.x,a.z)) {
            face=4.0;
            uv=direction.xz/a.y;
        } else if (a.x>a.z) {
            face=direction.x>0.0 ? 1.0:3.0;
            uv=float2(sign(direction.x)*direction.z,direction.y)/a.x;
        } else {
            face=direction.z>0.0 ? 2.0:0.0;
            uv=float2(-sign(direction.z)*direction.x,direction.y)/max(a.z,0.001);
        }
        float pad=exp2(ceil(lod))*0.006;
        float2 cell=float2(fmod(id,12.0)*5.0+face,floor(id/12.0));
        float2 dims=float2(60.0,float(atlas.get_height())/96.0);
        float2 st=clamp(uv*float2(0.5,-0.5)+0.5,float2(pad),float2(1.0-pad));
        constexpr sampler s(coord::normalized,filter::linear,mip_filter::linear);
        return atlas.sample(s,(cell+st)/dims,level(lod)).rgb;
    }
    #pragma body
    float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
    float3 eye=scn_frame.inverseViewTransform[3].xyz;
    float3 ray=normalize(p-eye);
    float2 station=_surface.diffuseTexcoord;
    float base=floor(station.x+0.0005);
    float count=round((station.x-base)*256.0);
    float segment=clamp(floor(station.y),0.0,count-1.0);
    float idx=base+segment;
    float fraction=saturate(station.y-segment);
    float3 a=locations.read(uint2(uint(idx),0)).xyz;
    float3 b=locations.read(uint2(min(uint(idx)+1,locations.get_width()-1),0)).xyz;
    float2 u=normalize(b.xz-a.xz);
    float2 v=float2(-u.y,u.x);
    float2 q=p.xz-float2(-483.0,380.0);
    float t=scn_frame.time;
    float footprint=max(length(dfdx(p.xz)),length(dfdy(p.xz)));
    // Several wavelengths moving at different phase velocities. Suppress
    // subpixel capillary waves before they sparkle in the distance.
    float2 drift=q-float2(0.068,-0.145)*t;
    float phase=sin(dot(q,float2(2.6,1.3))+t*0.78);
    float2 tilt=float2(0.010,0.004)*sin(dot(drift,float2(5.1,2.1))+phase+1.25*sin(q.x*0.8+q.y*2.7-t));
    tilt+=float2(0.008,-0.005)*cos(dot(q,float2(4.5,-3.3))+t*1.6+sin(q.y*3.1+t));
    tilt+=float2(-0.006,0.011)*sin(dot(q,float2(-6.3,11.8))+t*2.7+phase);
    tilt*=1.0-smoothstep(0.12,0.70,footprint);
    tilt+=(1.0-smoothstep(0.025,0.15,footprint))*(
        float2(0.012,-0.008)*cos(dot(drift,float2(24.2,-16.2))+t*1.6+2.7*phase)
       +float2(0.005,0.012)*sin(dot(q,float2(14.3,35.6))+t*4.3+sin(q.y*13.0-t)));
    tilt+=(1.0-smoothstep(0.008,0.055,footprint))*float2(0.009,0.005)*
        cos(dot(q,float2(83.1,42.4))-t*6.2+sin(q.x*20.0+t));
    float3 n=normalize(float3(tilt.x,1,tilt.y));
    float3 reflected=reflect(ray,n);
    reflected.y=max(0.012,reflected.y);
    float dist=length(_surface.position);
    float lod=clamp(log2(1.0+footprint*4.0),0.0,2.0);
    float depth=clamp(4.0/max(abs(dot(reflected.xz,v)),reflected.y*0.73),4.0,16.0);
    float3 hit=p+reflected*depth;
    float3 view=mix(brookView(banks,hit-a,idx,lod),brookView(banks,hit-b,idx+1.0,lod),smoothstep(0.0,1.0,fraction));
    \(LiveMirror.sample("view","p","reflected","-dot(ray,n)"))
    float2 coords=p.xz+float2(1.38,-0.77)*p.y;
    constexpr sampler light(coord::normalized,filter::linear,address::repeat);
    float2 st=coords/128.0+0.5;
    float2 d=float2(0.00037,0.00014);
    float4 h=float4(brookSun.sample(light,st+d).r,brookSun.sample(light,st-d).r,
                    brookSun.sample(light,st+float2(-d.y,d.x)).r,brookSun.sample(light,st+float2(d.y,-d.x)).r);
    float sun=1.0-dot(float4(0.25),smoothstep(0.055,0.175,h-p.y));
    sun=mix(sun,0.52,smoothstep(35.0,46.0,dist));
    float fresnel=0.073+0.84*pow(1.0-saturate(-dot(ray,n)),4.7);
    float3 bed=float3(0.026,0.042,0.031)*(0.50+0.49*sun+0.075*phase+3.4*tilt.x-2.7*tilt.y);
    float shine=pow(saturate(dot(reflected,normalize(float3(-1.38,1.0,0.77)))),460.0);
    _surface.diffuse.rgb=mix(bed,view*float3(1.02,1.09,1.06),fresnel)+sun*shine*float3(1.55,1.33,1.05);
    """
}

/// OSM way 40467392. The return paths turn at either end of this span.
enum Watkins {
    static let a=P(-488.35,377.83), b=P(-479.12,382.29)
    static let span=distance(a,b), u=(b-a)/span, n=P(-u.y,u.x)
    static let bays=9, pitch=span/Double(bays)
    static func point(_ x:Double,_ z:Double)->P {a+u*x+n*z}
    static func level(_ x:Double)->Double {
        let t=x/span
        return 62.90+0.16*t+0.19*4*t*(1-t)
    }
    static func deck(_ p:P)->Double? {
        let q=p-a, x=dot(q,u)
        guard x>=0,x<=span,abs(dot(q,n))<=0.96 else {return nil}
        return level(x)
    }
}

extension World {
    func watkinsBridge() {
        let length=Watkins.span, pitch=Watkins.pitch
        parkMesh(Watkins.a,Watkins.u) { f in
            let m=f.m
            m.offset = -survey.datum
            let timber=0x6a6250, faded=0x88816f, dark=0x484534
            // Plank and beam ends follow the camber, including the mitred
            // joint of the two rails at each post.
            func beam(_ x:Double,_ y:Double,_ end:Double,_ high:Double,_ z:Double,_ width:Double,_ depth:Double,_ tint:Int) {
                let a=P(x,Watkins.level(x)+y), b=P(end,Watkins.level(end)+high)
                let offset=normalize(P(a.y-b.y,b.x-a.x))*width*0.5
                let rim=[a-offset,b-offset,b+offset,a+offset]
                let grain=depth>1 ? v(f.n,0):normalize(v(f.u*(end-x),b.y-a.y))
                m.timber=(v(f.origin,63),grain)
                defer {m.timber=nil}
                func corner(_ j:Int,_ side:Double)->V {
                    let p=rim[j%4]
                    return v(f.point(p.x,z+side*depth/2),p.y)
                }
                for j in 0..<4 {m.quad(corner(j,-1),corner(j+1,-1),corner(j+1,1),corner(j,1),tint)}
                for s in [-1.0,1.0] {m.quad(corner(0,s),corner(1,s),corner(2,s),corner(3,s),tint)}
            }
            let step=length/76
            for i in 0..<76 {
                let x=Double(i)*step
                beam(x,-0.032,x+step-0.004,-0.032,0,0.064,1.87,[0x77705e,0x787462,0x706955,0x746e5f][(i*7+i/5)%4])
            }
            for s in [-1.0,1.0] {
                let z=s*0.975
                barrier(f.point(0,z),f.point(length,z),0.075)
                for i in 0...Watkins.bays {
                    let x=Double(i)*pitch, y=Watkins.level(x)
                    m.timber=(v(f.origin,63),V(0,1,0))
                    f.box(x,z,0.117,0.104,y-0.206,y+1.064,timber)
                    m.timber=nil
                    for h in [0.105,0.539,0.99] {
                        f.circle(x,z-s*0.054,y+h,0.028,0x383836)
                        f.circle(x,z-s*0.057,y+h,0.016,0x99978c)
                    }
                    guard i<Watkins.bays else {continue}
                    let r=x+pitch
                    beam(x,-0.146,r,-0.146,z*0.78,0.19,0.18,dark)
                    beam(x,0.032,r,0.032,z*0.911,0.073,0.061,timber)
                    beam(x,0.539,r,0.539,z-s*0.071,0.072,0.045,timber)
                    beam(x-0.008,1.088,r+0.008,1.088,z,0.072,0.162,faded)
                    let centre=Watkins.bays/2
                    if i<=centre {beam(x,-0.104,r,1.037,z+s*0.085,0.116,0.061,timber)}
                    if i>=centre {beam(x,1.037,r,-0.104,z+s*(i==centre ? 0.151:0.085),0.116,0.061,timber)}
                }
                let y=Watkins.level(length/2)
                f.box(length/2,z-s*0.109,1.07,0.039,y+0.471,y+0.609,0x51402c)
                let sign=Front(m,f.point(length/2,z-s*0.133),-s*Watkins.u)
                sign.sign("WATKINS BRIDGE",0.968,0.086,0,y+0.54,0xc3b794)
            }
        }
    }
}

func checkWatkins() {
    let point=Watkins.point
    for direction in [-1.0,1.0] {
        var walk=Run(exploring:true)
        walk.position=direction>0 ? Watkins.a:Watkins.b
        walk.yaw=atan2(-direction*Watkins.u.x,-direction*Watkins.u.y)
        var old=world.walkingHeight(walk.position)
        for _ in 0..<278 {
            _=walk.advance(Run.step,Controls(move:P(0,1)))
            let y=world.walkingHeight(walk.position)
            precondition(abs(y-old)<0.12 && world.clear(walk.position))
            old=y
        }
        precondition(distance(walk.position,direction>0 ? Watkins.b:Watkins.a)<0.45)
    }
    let x=Watkins.pitch*2.5
    func ray(_ h:Double,_ z:Double)->V {v(point(x,z),Watkins.level(x)-world.survey.datum+h)}
    for side in [-1.0,1.0] {
        precondition(!world.clear(point(x,side*0.85)))
        precondition(world.contact(ray(0.54,0),ray(0.54,side*1.4)) != nil)
        precondition(world.contact(ray(0.466,0),ray(0.466,side*1.4)) != nil)
        precondition(world.unobstructed(ray(0.81,0),ray(0.81,side*1.4)))
    }
    print("Validated Watkins Bridge deck in both directions, rail impacts, brace and clear openings")
}
