import Cocoa
import MetalKit
import SceneKit
import simd

/// Local x points towards the bonnet, z across the car. All dimensions in metres.
final class MotorCar {
    let p,u,n:P, id:Int, paint:Int, base:Double, grade:P
    var vertices=[Vertex]()
    var hull=[(V,V,V)]()
    private var solid=true
    var probe:V {v(p,base+1.24)}
    init(_ p:P,_ u:P,_ paint:Int,_ id:Int,_ survey:Survey,_ surface:Double) {
        self.p=p;self.u=u;self.n=P(-u.y,u.x);self.id=id;self.paint=paint
        let a=u*1.31,b=P(-u.y,u.x)*0.768
        let y=[p-a-b,p-a+b,p+a-b,p+a+b].map{survey.height($0)+surface}
        base=y.reduce(0,+)/4-0.007
        grade=P((y[2]+y[3]-y[0]-y[1])/5.24,(y[1]+y[3]-y[0]-y[2])/3.072)
        build()
    }
    func world(_ pt:V)->V {v(p+u*pt.x+n*pt.z,base+pt.y+dot(grade,P(pt.x,pt.z)))}
    private func quad(_ a:V,_ b:V,_ c:V,_ d:V,_ tint:Int,_ finish:Int=0,_ smooth:[V]?=nil) {
        let color=SIMD3<Float>(Float(tint>>16),Float((tint>>8)&255),Float(tint&255))/255
        let points=[a,b,c,d].map(world)
        for start in [0,2] {
            let i=start,j=start+1,k=(start+2)%4
            let normal=cross(points[j]-points[i],points[k]-points[i])
            if length_squared(normal)<1e-14 {continue}
            if solid {hull.append((points[i],points[j],points[k]))}
            for h in [i,j,k] {
                var out=normal
                if let smooth {
                    let s=smooth[h]
                    out=v(u*(s.x-grade.x*s.y)+n*(s.z-grade.y*s.y),s.y)
                }
                var uv=SIMD2<Float>(-Float(finish+1),Float(id))
                if finish==5 {
                    let local=[a,b,c,d][h]
                    // Preserve the probe and material in the integer part.
                    // Local coordinates keep the lettering level on sloping bays.
                    let sign=local.x>0 ? -1.0:1.0
                    uv+=SIMD2<Float>(Float(sign*local.z),Float(0.43-local.y))
                }
                vertices.append(Vertex(pos:SIMD3<Float>(points[h]),normal:SIMD3<Float>(normalize(out)),
                    rgb:color*color,uv:uv))
            }
        }
    }
    private func box(_ centre:V,_ size:V,_ tint:Int,_ finish:Int=0) {
        let a=centre-size/2,b=centre+size/2
        for i in 0..<3 {
            let j=(i+1)%3,k=(i+2)%3
            for x in [a[i],b[i]] {
                var q=a;q[i]=x
                var r=q;r[j]=b[j]
                var s=r;s[k]=b[k]
                var t=q;t[k]=b[k]
                quad(q,r,s,t,tint,finish)
            }
        }
    }
    private let trim=0x171b20, glass=0x182732, alloy=0xb3b6ba
    private func build() {
        let estate=id%3==1, sport=id%3==2
        let roof=estate ? 1.57:(sport ? 1.39:1.48)
        let rear=estate ? -1.61:(sport ? -1.04:-1.35)
        let pillar=sport ? -0.65:-0.37
        func width(_ x:Double)->Double {
            let t=max(0,(abs(x)-1.65)/0.46)
            return 0.878-0.169*t*t
        }
        // Curved shoulder, sills and semicircular wheel well cutouts.
        var cuts=[-2.09,-2.05,-1.98,-1.88,-1.74,-0.75,pillar,0.12,0.64,1.74,1.88,1.98,2.05,2.09]
        for x in [-1.31,1.31] {
            cuts += [x-0.382,x+0.382]
            for j in 0...16 {cuts.append(x+0.375*cos(Double(j)*Double.pi/16))}
        }
        cuts.sort()
        func crest(_ x:Double)->Double {0.922-0.052*x-0.042*pow(max(0,x-1.4),2)}
        func ring(_ x:Double,_ side:Double)->[V] {
            let inside=abs(abs(x)-1.31)
            let bottom=inside<0.378 ? 0.32+sqrt(max(0,0.375*0.375-inside*inside)):0.185+max(0,abs(x)-1.72)*0.22
            let top=crest(x), w=width(x)
            let flare=0.024*exp(-inside*inside*5)
            return [V(x,bottom,side*(w-0.043+flare)),V(x,bottom+0.035,side*(w-0.009+flare)),
                    V(x,bottom+(top-bottom)*0.57,side*(w+flare)),
                    V(x,top-0.072,side*(w+0.002)),V(x,top-0.024,side*(w-0.024)),V(x,top,side*(w-0.067))]
        }
        for (x,y) in zip(cuts,cuts.dropFirst()) {
            for s in [-1.0,1.0] {
                let a=ring(x,s), b=ring(y,s)
                for j in 0..<5 {
                    let black=j==0 && (abs(x)<0.93 || estate)
                    func bodyNormal(_ t:Double,_ row:Int)->V {
                        let corner=max(abs(t)-1.65,0)*1.6
                        let rise=[-0.7,-0.23,0.015,0.21,0.8,2.1][row]
                        return normalize(V(t<0 ? -corner:corner,rise,s))
                    }
                    quad(a[j],b[j],b[j+1],a[j+1],black ? trim:paint,black ? 0:1,
                         [bodyNormal(x,j),bodyNormal(y,j),bodyNormal(y,j+1),bodyNormal(x,j+1)])
                }
                quad(a[0],b[0],V(y,b[0].y,s*0.638),V(x,a[0].y,s*0.638),trim)
            }
            quad(ring(x,-1)[5],ring(x,1)[5],ring(y,1)[5],ring(y,-1)[5],paint,1)
        }
        box(V(0,0.46,0),V(3.96,0.55,1.29),trim)
        // The greenhouse narrows towards a crowned roof. Use the same
        // parameterisation for the pillars, side glass and rubber seals.
        let back = -2.01, front=1.17
        func cabin(_ x:Double,_ t:Double,_ z:Double)->V {
            let rise=crest(x)+(roof-0.054-crest(x))*t
            let w=(width(x)-0.055)*(1-t)+(0.666-0.021*x*x)*t
            return V(x,rise+0.048*(1-z*z)*t,z*w)
        }
        for s in [-1.0,1.0] {
            func side(_ t:Double,_ r:Double)->V {
                let l=back+(rear-back)*t, h=front+(0.29-front)*t
                let x=r<0 ? pillar+(pillar-l)*r:pillar+(h-pillar)*r
                return cabin(x,t,s)
            }
            let spans=[-1.0,-0.89,-0.65,-0.38,-0.052,0.053,0.44,0.74,0.936,1.0]
            let levels=[0.0,0.027,0.079,0.42,0.76,0.916,0.956,1]
            for i in 0..<spans.count-1 {for j in 0..<levels.count-1 {
                let a=spans[i],b=spans[i+1],t=levels[j],h=levels[j+1]
                let edge=i==0 || i==8 || j==6
                let rubber=i==4 || j==1 || j==5
                let tint=edge ? paint:(j==0 ? alloy:(rubber ? trim:glass))
                func paneNormal(_ t:Double,_ r:Double)->V {
                    let x=side(t,r).x
                    return normalize(V(x*0.095,0.22+0.21*t-0.064*x,s))
                }
                quad(side(t,a),side(t,b),side(h,b),side(h,a),tint,edge ? 1:(j==0 ? 3:(rubber ? 0:2)),
                     [paneNormal(t,a),paneNormal(t,b),paneNormal(h,b),paneNormal(h,a)])
            }}
        }
        for end in [0,1,2] {
            let xs=[-1.0,-0.95,-0.88,-0.66,-0.33,0,0.33,0.66,0.88,0.95,1]
            let ts=[0.0,0.064,0.30,0.54,0.80,0.94,1.0]
            func pane(_ t:Double,_ z:Double)->V {
                if end==1 {
                    return cabin(rear+(0.29-rear)*t,1,z)+V(0,0.034*sin(t*Double.pi),0)
                }
                let x=end==0 ? back+(rear-back)*t:front+(0.29-front)*t
                var p=cabin(x,t,z)
                p.x += (end==0 ? -0.055:0.096)*(1-z*z)*sin(t*Double.pi)
                return p
            }
            func normal(_ t:Double,_ z:Double)->V {
                normalize(cross(pane(t+0.001,z)-pane(t-0.001,z),pane(t,z+0.001)-pane(t,z-0.001)))
            }
            for i in 0..<xs.count-1 {for j in 0..<ts.count-1 {
                let a=xs[i],b=xs[i+1],t=ts[j],h=ts[j+1]
                let edge=end==1 || i==0 || i==9
                let rubber=i==1 || i==8 || j==0 || j==5
                quad(pane(t,a),pane(t,b),pane(h,b),pane(h,a),edge ? paint:(rubber ? trim:glass),
                     edge ? 1:(rubber ? 0:2),[normal(t,a),normal(t,b),normal(h,b),normal(h,a)])
            }}
        }
        for s in [-1.0,1.0] {
            let a=ring(s*2.09,-1), b=ring(s*2.09,1)
            for i in 0..<5 {quad(a[i],a[i+1],b[i+1],b[i],i==0 ? trim:paint,i==0 ? 0:1)}
            box(V(0.82,0.967,s*0.872),V(0.113,0.055,0.20),trim)
            box(V(0.8,1.023,s*0.993),V(0.135,0.108,0.183),paint,1)
            box(V(0.728,1.02,s*0.993),V(0.012,0.084,0.154),alloy,3)
            for x in [-1.31,1.31] {wheel(x,s)}
        }
        solid=false
        details(pillar,roof,rear)
    }
    private func wheel(_ x:Double,_ side:Double) {
        let slices=28
        func rim(_ t:Double,_ radius:Double,_ depth:Double)->V {
            V(x+radius*cos(t),0.326+radius*sin(t),side*depth)
        }
        let profile=[(0.0,0.65),(0.295,0.65),(0.326,0.68),(0.326,0.842),
                     (0.306,0.867),(0.253,0.879),(0.229,0.87),(0.218,0.88),(0.20,0.88),(0.199,0.845),(0,0.845)]
        for j in 0..<slices {
            let a=Double(j)*2*Double.pi/Double(slices), b=Double(j+1)*2*Double.pi/Double(slices)
            for k in 0..<profile.count-1 {
                let (r,z)=profile[k], (h,w)=profile[k+1]
                let metal=k>=6 && k<9
                quad(rim(a,r,z),rim(a,h,w),rim(b,h,w),rim(b,r,z),metal ? alloy:(k==9 ? 0x383a3f:0x1c1d20),metal ? 3:0)
            }
        }
        solid=false
        let count=id%2==0 ? 10:7
        for j in 0..<count {
            let a=Double(j)*2*Double.pi/Double(count)
            let width=count==7 ? 0.19:0.105
            quad(rim(a-0.21,0.047,0.889),rim(a+0.21,0.047,0.889),rim(a+width+0.09,0.208,0.881),
                 rim(a-width+0.09,0.208,0.881),alloy,3)
            let b=a+2*Double.pi/Double(count)
            quad(rim(a,0.061,0.895),rim(b,0.061,0.895),rim(b,0.036,0.9),rim(a,0.036,0.9),alloy,3)
            quad(rim(a,0.036,0.9),rim(b,0.036,0.9),rim(b,0,0.9),rim(a,0,0.9),trim)
        }
        for j in 0..<5 {
            let t=Double(j)*2*Double.pi/5
            let bolt=rim(t,0.049,0.903)
            for k in 0..<6 {
                func edge(_ i:Int)->V {
                    let a=Double(i)*Double.pi/3
                    return bolt+V(cos(a),sin(a),0)*0.008
                }
                quad(bolt,edge(k),edge(k+1),bolt,trim)
            }
        }
        solid=true
    }
    private func details(_ pillar:Double,_ roof:Double,_ rear:Double) {
        for s in [-1.0,1.0] {
            for x in [pillar+0.179,-1.05] {
                box(V(x,0.805-0.052*x,0.893*s),V(0.171,0.042,0.026),trim)
                box(V(x,0.812-0.052*x,0.912*s),V(0.163,0.026,0.039),paint,1)
            }
            for x in [pillar,0.94,-0.934] {
                let z=(abs(x)>0.88 ? 0.897:0.882)*s
                let top=0.885-0.052*x
                box(V(x,(top+0.265)/2,z),V(0.006,top-0.265,0.004),0x212228)
            }
            box(V(0,0.222,s*0.866),V(1.86,0.061,0.055),trim)
            // Lamps wrap the corners. Light guides sit in recessed dark bezels.
            let tint=s>0 ? 0xd2dce0:0xba1016
            box(V(s*2.096,0.43,0),V(0.021,0.148,0.56),trim)
            box(V(s*2.11,0.43,0),V(0.01,0.111,0.52),s>0 ? 0xefeee6:0xf9bd29,5)
            for z in [-1.0,1.0] {
                let y=s>0 ? 0.69:0.814
                box(V(2.101*s,y,0.536*z),V(0.034,0.143,0.362),trim)
                box(V(2.121*s,y,0.536*z),V(0.018,0.108,0.339),tint,4)
                box(V(2.133*s,y+0.027,0.536*z),V(0.012,0.024,0.311),s>0 ? 0xffffff:0xff3122,4)
                box(V(2.133*s,y-0.023,0.635*z),V(0.012,0.032,0.11),s>0 ? 0xe7a421:0xf3dbba,4)
                box(V(2.095*s,0.389,z*0.563),V(0.023,0.082,0.21),s>0 ? trim:0xb62421)
                func corner(_ t:Double,_ h:Double)->V {
                    let r=2.09-0.245*t
                    return V(s*(r+0.007),y+h+t*0.033,z*(0.891-0.169*pow((r-1.65)/0.46,2)))
                }
                for k in 0..<4 {
                    let a=Double(k)/4,b=a+0.25
                    quad(corner(a,-0.057+a*0.068),corner(b,-0.057+b*0.068),corner(b,0.052),corner(a,0.052),tint,4)
                }
            }
        }
        for y in [0.289,0.323,0.553,0.589,0.625,0.661,0.697] {
            box(V(2.102,y,0),V(0.022,0.032,y<0.4 ? 1.05:0.69),0x11151a)
        }
        for y in [0.554,0.59,0.659,0.695] {
            box(V(2.116,y,0),V(0.007,0.006,0.68),0x4e5154,3)
        }
        for s in [-1.0,1.0] {
            box(V(s*2.098,0.28,0),V(0.023,0.036,1.36),trim)
            box(V(s*2.105,0.299,0),V(0.02,0.008,1.33),0x85888c,3)
        }
        box(V(2.118,0.619,0),V(0.018,0.017,0.7),alloy,3)
        box(V(-2.103,0.618,0),V(0.03,0.109,0.525),trim)
        box(V(-2.12,0.628,0),V(0.012,0.042,0.17),alloy,3)
        box(V(rear-0.066,roof-0.067,0),V(0.195,0.043,1.275),paint,1)
        box(V(rear-0.166,roof-0.075,0),V(0.012,0.025,0.385),0xae1322,4)
    }
}

final class Vehicles {
    var cars=[MotorCar]()
    var index=[PKey:[MotorCar]]()
    private let size=128,columns=6
    private var rows:Int {(cars.count+columns-1)/columns}
    func install(_ scene:SCNScene,_ sun:Sunlight,_ url:URL) throws -> Int {
        let baking=CommandLine.arguments.contains("--bake-cars")
        let m=SCNMaterial()
        m.isDoubleSided=true
        var nodes=[SCNNode](),count=0
        for car in cars {
            let g=StaticMesh.geometry(car.vertices,sunlight:sun)
            g.materials=[m]
            let node=SCNNode(geometry:g)
            node.castsShadow=false
            scene.rootNode.addChildNode(node)
            nodes.append(node)
            count+=car.vertices.count/3
            car.vertices.removeAll()
        }
        let probes=cars.map{$0.probe}
        print("Parked cars: \(cars.count), \(count) triangles")
        if baking {
            m.lightingModel = .lambert
            let camera=SCNNode()
            camera.camera=SCNCamera()
            camera.camera!.fieldOfView=90
            camera.camera!.zNear=0.045
            camera.camera!.zFar=320
            scene.rootNode.addChildNode(camera)
            defer {camera.removeFromParentNode()}
            let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
            renderer.scene=scene;renderer.pointOfView=camera
            let ctx=CGContext(data:nil,width:columns*6*size,height:rows*size,bitsPerComponent:8,bytesPerRow:0,
                space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
            for (i,p) in probes.enumerated() {
                nodes[i].isHidden=true
                camera.position=sc(p)
                sun.prepare(camera.position)
                for face in 0..<6 {
                    autoreleasepool {
                        camera.eulerAngles=sc(face<4 ? V(0,-Double(face)*Double.pi/2,0):V(face==4 ? Double.pi/2 : -Double.pi/2,0,0))
                        let shot=renderer.snapshot(atTime:0,with:CGSize(width:size,height:size),antialiasingMode:.multisampling2X)
                        let rect=CGRect(x:(i%columns*6+face)*size,y:(rows-1-i/columns)*size,width:size,height:size)
                        ctx.draw(shot.cgImage(forProposedRect:nil,context:nil,hints:nil)!,in:rect)
                    }
                }
                nodes[i].isHidden=false
            }
            let jpg=NSBitmapImageRep(cgImage:ctx.makeImage()!).representation(using:.jpeg,properties:[.compressionFactor:0.94])!
            try jpg.write(to:URL(fileURLWithPath:"Vehicles.jpg"),options:.atomic)
            try JSONEncoder().encode(probes).write(to:URL(fileURLWithPath:"Vehicles.json"),options:.atomic)
            return count
        }
        let data=try Data(contentsOf:url.deletingPathExtension().appendingPathExtension("json"))
        precondition((try? JSONDecoder().decode([V].self,from:data))==probes,"Rebuild vehicle reflections with bash build.sh --bake-cars")
        let gpu=MTLCreateSystemDefaultDevice()!
        let atlas=try MTKTextureLoader(device:gpu).newTexture(URL:url,options:[.SRGB:true,.generateMipmaps:true])
        precondition(atlas.width==columns*6*size && atlas.height==rows*size)
        StaticMesh.register(atlas)
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba32Float,width:probes.count,height:1,mipmapped:false)
        d.usage = .shaderRead
        let origins=gpu.makeTexture(descriptor:d)!
        let coords=probes.map{SIMD4<Float>(SIMD3<Float>($0),1)}
        origins.replace(region:MTLRegionMake2D(0,0,probes.count,1),mipmapLevel:0,withBytes:coords,bytesPerRow:probes.count*16)
        m.lightingModel = .constant
        m.setValue(SCNMaterialProperty(contents:atlas),forKey:"street")
        m.setValue(SCNMaterialProperty(contents:origins),forKey:"origins")
        sun.bind(m)
        m.shaderModifiers=[.surface:Self.shader]
        return count
    }
    static let shader="""
    #pragma arguments
    texture2d<float> street;
    texture2d<float> origins;
    texture2d<float> sunNear;
    texture2d<float> sunFar;
    #pragma declaration
    float carShade(texture2d<float> tex,float2 q,float y,float scale) {
        constexpr sampler s(coord::normalized,filter::nearest,address::clamp_to_edge);
        float4 shadow=tex.gather(s,q,int2(0),component::x);
        return dot(smoothstep(0.02*scale,0.07*scale,shadow-y),float4(0.25));
    }
    // Tiny fictional fleet marks. Three columns of five dots per glyph.
    float glyph(int digit,float2 xy) {
        if(any(xy<0.0) || xy.x>=3.0 || xy.y>=5.0) return 0.0;
        const int bits[12]={0x7b6f,0x749a,0x73e7,0x79e7,0x49ed,0x79cf,0x7bcf,0x4927,0x7bef,0x79ef,0x2497,0x5bed};
        int bit=int(xy.x)+3*int(xy.y);
        return float((bits[digit]>>bit)&1);
    }
    #pragma body
    float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
    float3 eye=scn_frame.inverseViewTransform[3].xyz;
    float3 ray=normalize(p-eye);
    float3 N=normalize((scn_frame.inverseViewTransform*float4(_surface.normal,0)).xyz);
    if(dot(N,ray)>0.0) N=-N;
    float3 L=normalize(float3(-1.38,1.0,0.77));
    float2 station=round(_surface.diffuseTexcoord);
    float kind=-station.x-1.0;
    float3 probe=origins.read(uint2(uint(station.y),0)).xyz;
    float2 q=p.xz+float2(1.38,-0.77)*p.y;
    float2 delta=abs(q-eye.xz);
    float dist=max(delta.x,delta.y);
    float visibility=1.0;
    if(dist<46.0) visibility-=carShade(sunNear,(q-floor(eye.xz/32.0+0.5)*32.0)/128.0+0.5,p.y,1.0);
    if(dist>36.0) {
        float shade=carShade(sunFar,(q-floor(eye.xz/128.0+0.5)*128.0)/512.0+0.5,p.y,4.0);
        visibility=mix(visibility,1.0-shade*(1.0-smoothstep(165.0,189.0,dist)),smoothstep(36.0,46.0,dist));
    }
    float light=saturate(dot(L,N))*visibility;
    float3 rgb=_surface.diffuse.rgb;
    float3 col=rgb*(float3(0.32,0.35,0.41)+N.y*0.17+light*float3(1.25,1.14,0.99));
    if(kind==5.0) {
        float2 pos=(_surface.diffuseTexcoord-station)/float2(0.019,0.015)+float2(9.5,2.5);
        int i=int(floor(pos.x/4.0));
        int code=int(station.y)+101;
        int digit=i==0 ? 10:(i==1 ? 11:(i==2 ? 1:(i==3 ? (code/10)%10:code%10)));
        float mark=i>=0 && i<5 ? glyph(digit,float2(pos.x-4.0*float(i),pos.y)):0.0;
        col=mix(col,float3(0.009),mark);
    } else if(kind>0.5) {
        float3 r=reflect(ray,N);
        float3 dir=p-probe+r*clamp(1.12/max(-r.y,0.05),1.2,14.0);
        float3 a=abs(dir);
        float face;
        float2 uv;
        if(a.y>max(a.x,a.z)) {
            face=dir.y>0.0 ? 4.0:5.0;
            uv=float2(dir.x,sign(dir.y)*dir.z)/a.y;
        } else if(a.x>a.z) {
            face=dir.x>0.0 ? 1.0:3.0;
            uv=float2(sign(dir.x)*dir.z,dir.y)/a.x;
        } else {
            face=dir.z>0.0 ? 2.0:0.0;
            uv=float2(-sign(dir.z)*dir.x,dir.y)/max(a.z,0.001);
        }
        float2 tile=float2(fmod(station.y,6.0)*6+face,floor(station.y/6));
        float2 dims=float2(36,street.get_height()/128);
        float lod=clamp((kind==1.0 ? 1.4:0.0)+log2(1.0+length(p-eye)*0.043),0.0,3.0);
        float pad=exp2(ceil(lod))*0.0045;
        float2 st=clamp(uv*float2(0.5,-0.5)+0.5,float2(pad),float2(1.0-pad));
        constexpr sampler s(coord::normalized,filter::linear,mip_filter::linear);
        float3 env=street.sample(s,(tile+st)/dims,level(lod)).rgb;
        float grazing=pow(1.0-saturate(-dot(ray,N)),4.0);
        float sparkle=pow(saturate(dot(r,L)),kind==1.0 ? 126.0:380.0)*visibility;
        if(kind==2.0) col=rgb*0.5+env*float3(0.48,0.60,0.66)*(0.58+grazing*0.77);
        else if(kind==3.0) col=col*0.47+env*0.54;
        else col=col*(1.0-0.42*grazing)+env*(0.092+0.58*grazing);
        col+=sparkle*float3(1.6,1.39,1.15);
    }
    _surface.diffuse.rgb=col*(0.54+0.46*smoothstep(-1.24,-0.95,p.y-probe.y));
    """
}

func checkCars() {
    let cars=world.vehicles.cars
    precondition(cars.count==78)
    for car in cars {
        func point(_ x:Double,_ y:Double,_ z:Double)->V {car.world(V(x,y,z))}
        precondition(length(car.grade)<0.06)
        precondition(!world.clear(car.p))
        let top=world.contact(point(0,2.1,0),point(0,0.4,0))!
        precondition(abs(top.point.y-car.base-1.48)<0.14)
        precondition(world.unobstructed(point(0,0.113,-1.02),point(0,0.113,1.02)))
        for s in [-1.0,1.0] {
            let tyre=world.contact(point(1.31,0.325,s*1.12),point(1.31,0.325,0))!
            precondition(distance(tyre.point,point(1.31,0.325,s*0.845))<0.001)
            let door=world.contact(point(0,0.685,s*1.12),point(0,0.685,0))!
            precondition(distance(door.point,point(0,0.685,s*0.88))<0.012)
        }
    }
    print("Validated car roofs, doors, wheels and underbody openings for \(cars.count) parked vehicles")
}
