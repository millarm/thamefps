import Cocoa
import SceneKit
import simd

typealias P = SIMD2<Double>
typealias V = SIMD3<Double>
struct Building: Decodable { let id: Int, name: String, points: [P], height: Double; var low:Bool?; var host:Int? }
struct Road: Decodable { let name: String, points: [P], width: Double, grass: Bool?, fittedFootway,pavedPath:Int?, parkWalk:String? }
struct Town: Decodable { let boundary: [P], rough:[Int], industrial:[Int], closure:[Int], greens:[[P]], churchyard:[P], streams:[[P]]; var buildings: [Building], roads: [Road], trees: [P], lots:[[P]], bays:[[P]]; let bayIDs,charging:[Int] }
func v(_ p:P,_ h:Double)->V { V(p.x,h,p.y) }
func sc(_ p:V)->SCNVector3 { SCNVector3(p.x,p.y,p.z) }
func color(_ n:Int)->NSColor {
    NSColor(srgbRed: Double(n>>16)/255, green:Double((n>>8)&255)/255, blue:Double(n&255)/255, alpha:1)
}
func edges(_ p:[P])->[(P,P)] { Array(zip(p,p.dropFirst()+[p[0]])) }
func inside(_ p:P,_ poly:[P])->Bool {
    var hit=false
    var a=poly.last!
    for b in poly {
        if (a.y>p.y) != (b.y>p.y) && p.x < (b.x-a.x)*(p.y-a.y)/(b.y-a.y)+a.x { hit.toggle() }
        a=b
    }
    return hit
}
final class Batch {
    var vert=[Vertex]()
    var labels=[SCNNode]()
    var offset=0.0
    // Only used while emitting a mixed-material collision mesh.
    var contactRanges=[(Int,SurfaceKind)]()
    func contactFinish(_ kind:SurfaceKind) {contactRanges.append((vert.count,kind))}
    var timber:(origin:V,axis:V)?
    var pavement=false, central=false, weathered=false
    // Wall finishes share the spare clamped corner of the ground light UVs.
    // Assign once, before the bank vault applies its vertex colour gradient.
    private func wallFinish(_ tint:Int)->Float {
        switch tint {
        // Town Hall, brick arch, bank, museum and Bell Lane.
        case 0x9b4832,0x964633,0x9e503d,0xa65440,0xb36343,0x9b5137,0xb96c49,0x964f3a,0x914931,0xa3593b,
             0xa45b41,0xa56145,0x93553e,0xa05d40,0xa16a4d: return 1
        // Residential palettes in Home.brick and the generic ranges.
        case 0x9f4f37,0xa05039,0xad5941,0x964632,0xb57453,0xa45a3d,0xb06548,
             0xb47054,0xab7456,0xb17151,0xc18961,0x98533d,0xa65a3f,0x9f5340,
             0xb97450,0x99553c,0xbd8561,0xa9624b,0xc18765,0x9d5740,
             0xd5a679,0x928678,0x947968,0xb97861,0x985a43,0xe1c296: return 2
        // Brick read from street views, in areas/.
        case 0x97795a,0xab6a4c,0xb5654d,0xb5603f,0x92563f,0x925339,0x94523d: return 2
        // Business Park loading bays, the Elms, Six Bells row and house plinths.
        case 0x9a583f,0xa76145,0xa96045,0x754632: return 2
        case 0x6b4c44: return 2 // John Hampden’s later ranges
        case 0xb6a993,0xc39d69,0xa98b65,0xc9994f,0xb5945f: return 4 // St Mary’s and Lightfoots
        case 0x8b8579,0xb3a998: return 4 // Flint and rubble on Upper High Street and Queen’s Road
        // Painted render, including the jettied frontage at No. 24.
        case 0xf2e9d7,0xbe9f76,0xe9e5d9,0xe6dac4,0xd6b777,0xe6d9c0,0xe3dac4,0xe8e5da,0xc9c4b4,
             0xeedbc0,0xe0d5bc,0xc0ad90,0xeae3d5,0xeddcc0,0xe1c4a4,0xd4b68b: return 3
        // Six Bells, the Elms and the pair of rendered shop gables.
        case 0xeee9df,0xe6dcc6,0xe5dccd: return 3
        default:return 0
        }
    }
    func tri(_ a:V,_ b:V,_ c:V,_ tint:Int) {
        let n=cross(b-a,c-a)
        if length_squared(n)<1e-10 {return}
        let tone=TownTones.tone(tint,a), rgb=SIMD3<Float>(Float(tone>>16),Float((tone>>8)&255),Float(tone&255))/255
        let linear=rgb*rgb
        let normal=SIMD3<Float>(normalize(n))
        let span=central ? P(256,256):P(3200,2304)
        let finish=weathered ? 5:abs(normal.y)<0.05 && !pavement ? wallFinish(tint):0
        for pt in [a,b,c] {
            var uv=pavement ? SIMD2<Float>(Float(pt.x/span.x+0.5),Float(pt.z/span.y+0.5)):
                SIMD2<Float>(-finish,finish==0 ? 0:-Float(pt.y))
            if let timber {
                let d=pt-timber.origin
                let crosswise=cross(normalize(n),timber.axis)
                // Orient the scan down the board. On end grain use the
                // two remaining axes so there is no collapsed texture row.
                let cap=length_squared(crosswise)<0.001
                let axis=cap ? (abs(normal.y)>0.9 ? V(1,0,0):V(0,1,0)):timber.axis
                let across=normalize(cross(normalize(n),axis))
                uv=SIMD2<Float>(Float(dot(d,across)-32),Float(dot(d,axis)))
            }
            vert.append(Vertex(pos:SIMD3<Float>(pt+V(0,offset,0)),normal:normal,rgb:linear,uv:uv))
        }
    }
    func quad(_ a:V,_ b:V,_ c:V,_ d:V,_ tint:Int){
        tri(a,b,c,tint); tri(c,d,a,tint)
    }
    func wall(_ a:P,_ b:P,_ low:Double,_ high:Double,_ tint:Int){
        quad(v(a,low),v(b,low),v(b,high),v(a,high),tint)
    }
    /// Most dense scenery is either upright or level. Each kind has a version
    /// of the shader without the sections that can never apply to it.
    enum Part:CaseIterable {case other,wall,level}
    struct Finish {
        let materials:[Part:SCNMaterial]
        init(_ light:CGImage,_ sunlight:Sunlight,_ turf:Turf) {
            materials=Dictionary(uniqueKeysWithValues:Part.allCases.map{part in
                let m=Batch.material(light,sunlight,part)
                turf.bind(m)
                return (part,m)
            })
        }
    }
    /// Colours tested by the removed sections. Triangles using them keep the full shader.
    private static let special:Set<Int> = [
        0x644d40,0x513b30,0x927c48,0x638445,0x688948,0x899453,0xb7a66f,0x448568,0xdad7be,0xb8bdbe,0xb8bebe,0xb7bdbe,0x9ca6a8,
        0x675039,0x38393a,0x467c93,0x788c64]
    private static let roofs:Set<Int> = [
        0xaaa79a,0x493733,0x4e5056,0x514f57,0x454451,0x554847,0x494850,0x494b51,0x854d3d,0x774736,0x704739,0x593a30,0x524638]
    static func part(_ v:Vertex)->Part {
        let y=abs(v.normal.y)
        guard y<0.049 || y>0.961 else {return .other}
        func byte(_ x:Float)->Int {Int((sqrt(max(0,x))*255).rounded())}
        let paint=byte(v.rgb.x)<<16 | byte(v.rgb.y)<<8 | byte(v.rgb.z)
        if special.contains(paint) {return .other}
        if y<0.049 {return paint==0x89935a ? .other:.wall}
        return v.uv.x < -0.4 || roofs.contains(paint) ? .other:.level
    }
    /// Triangles keep their order. Small groups stay with the full shader.
    static func parts(_ vertices:[Vertex])->[(Part,[Vertex])] {
        var groups=[Part:[Vertex]]()
        for i in stride(from:0,to:vertices.count,by:3) {groups[part(vertices[i]),default:[]].append(contentsOf:vertices[i..<i+3])}
        if groups.contains(where:{$0.key != .other && $0.value.count<600}) {
            let small=Set(groups.filter{$0.key != .other && $0.value.count<600}.map(\.key))
            var next=[Part:[Vertex]]()
            for i in stride(from:0,to:vertices.count,by:3) {
                let p=part(vertices[i])
                next[small.contains(p) ? .other:p,default:[]].append(contentsOf:vertices[i..<i+3])
            }
            groups=next
        }
        return Part.allCases.compactMap{p in groups[p].map{(p,$0)}}
    }
    static func material(_ light:CGImage,_ sunlight:Sunlight,_ part:Part = .other)->SCNMaterial {
        let m=SCNMaterial(); m.isDoubleSided=true; m.lightingModel = .constant
        sunlight.bind(m)
        sunlight.ground.bind(m)
        m.setValue(SCNMaterialProperty(contents:sunlight.sky),forKey:"streetSky")
        let grainFilter=CommandLine.arguments.contains("--point-grain") ? "false":"true"
        let skyStrength=CommandLine.arguments.contains("--uniform-sky") ? "0.0":"0.56"
        m.setValue(SCNMaterialProperty(contents:sunlight.debris.texture),forKey:"debrisSun")
        m.setValue(SCNMaterialProperty(contents:sunlight.moving.texture),forKey:"droneSun")
        m.setValue(SCNMaterialProperty(contents:sunlight.flags.shadow.texture),forKey:"clothSun")
        m.multiply.contents=light
        m.multiply.wrapS = .clamp; m.multiply.wrapT = .clamp
        m.multiply.mipFilter = .linear
        var source="""
        #pragma arguments
        texture2d<float> streetSky;
        texture2d<float> droneSun;
        texture2d<float> debrisSun;
        texture2d<float> clothSun;
        texture2d<float> sunNear;
        texture2d<float> sunFar;
        texture2d<float> roadColor;
        texture2d<float> roadRelief;
        texture2d<float> pathColor;
        texture2d<float> pathRelief;
        texture2d<float> turfMap;
        texture2d<float> lawnColor;
        texture2d<float> lawnRelief;
        texture2d<float> leafColor;
        texture2d<float> leafRelief;
        texture2d<float> tileColor;
        texture2d<float> tileRelief;
        texture2d<float> slateColor;
        texture2d<float> slateRelief;
        texture2d<float> woodGrain;
        texture2d<float> barkColor;
        texture2d<float> barkRelief;
        texture2d<float> oldColor;
        texture2d<float> oldRelief;
        texture2d<float> houseColor;
        texture2d<float> houseRelief;
        texture2d<float> renderColor;
        texture2d<float> renderRelief;
        texture2d<float> ashlarColor;
        texture2d<float> ashlarRelief;
        #pragma declaration
        \(Ground.declarations)
        // Fraction of a projected pixel inside a band either side of a
        // physical joint. These are metre distances before the row offset.
        float2 bandCoverage(float2 edge,float2 span,float radius) {
            return saturate(0.5+(radius-edge)/span)-saturate(0.5-(radius+edge)/span);
        }
        float grainValue(float2 id,float2 salt,float gain) {
            // At 209 grains per metre the playground's sine arguments
            // exceed eight million. Hash the integer coordinates instead.
            if (gain==0.0) {
                uint2 cells=as_type<uint2>(int2(id));
                uint h=cells.x*0x9e3779b9u+cells.y*0x85ebca6bu;
                h=(h^(h>>16))*0x7feb352du;
                h=(h^(h>>15))*0x846ca68bu;
                return float((h^(h>>16))>>8)*(1.0/16777216.0);
            }
            return fract(sin(dot(id,salt))*gain);
        }
        // A cell is constant over its area. Up to one cell per pixel,
        // integrate the overlap with its three nearest neighbours. For
        // broader footprints approach the expected mean instead of
        // flickering as the pixel crosses many independent grains.
        float grainCell(float2 pos,float2 width,float2 salt,float gain) {
            float2 id=floor(pos);
            float centre=grainValue(id,salt,gain);
            if (!\(grainFilter)) return centre;
            float span=max(width.x,width.y);
            if (span>=2.25) return 0.5;
            float2 q=fract(pos)-0.5;
            float2 t=saturate(0.5-(0.5-abs(q))/clamp(width,0.0001,1.0));
            float2 next=id+sign(q);
            float a=grainValue(float2(next.x,id.y),salt,gain);
            float b=grainValue(float2(id.x,next.y),salt,gain);
            float c=grainValue(next,salt,gain);
            float value=mix(mix(centre,a,t.x),mix(b,c,t.x),t.y);
            return mix(value,0.5,smoothstep(0.85,2.25,span));
        }
        float flagTone(float2 id) {
            return fract(sin(dot(id,float2(68.3,17.1)))*2357.2);
        }
        float rowTone(float x,float row,float span) {
            float u=x+0.5*row;
            float2 id=float2(floor(u),row);
            float offset=fract(u)-0.5;
            float amount=saturate(0.5-(0.5-abs(offset))/span);
            return mix(flagTone(id),flagTone(id+float2(sign(offset),0)),amount);
        }
        // Four bilinear depth tests with a small tent filter. Compare depths
        // before interpolating, so a distant roof cannot bleed over a skylight.
        float thameShade(texture2d<float> tex,float2 texel,float reference) {
            constexpr sampler sm(coord::normalized,filter::nearest,address::repeat);
            float2 uv=texel/4096.0;
            float2 f=fract(texel-0.5);
            float4 a=tex.gather(sm,uv,int2(-1,-1));
            float4 b=tex.gather(sm,uv,int2(1,-1));
            float4 c=tex.gather(sm,uv,int2(-1,1));
            float4 d=tex.gather(sm,uv,int2(1,1));
            float4 l=float4(1.0-f.x,2.0-f.x,1.0+f.x,f.x);
            float4 t=float4(1.0-f.y,2.0-f.y,1.0+f.y,f.y);
            float4 z=float4(reference);
            return (dot(step(z,a),l.xyyx*t.yyxx)+dot(step(z,b),l.zwwz*t.yyxx)
                   +dot(step(z,c),l.xyyx*t.wwzz)+dot(step(z,d),l.zwwz*t.wwzz))*0.0625;
        }
        // How much of four neighbouring points of the sun map is in sunlight.
        float thameOpen(texture2d<float> tex,float2 q,float height) {
            constexpr sampler sm(coord::normalized,filter::nearest,address::repeat);
            float2 uv=(q+float2(1.38,-0.77)*height)/512.0+0.5;
            return dot(1.0-smoothstep(height+0.1,height+0.5,tex.gather(sm,uv)),float4(0.25));
        }
        float thameMoving(texture2d<float> map,float2 projected,float height,float extent) {
            float4 state=map.read(uint2(0,0));
            float2 q=(projected-state.xy)/extent;
            if (state.w>0.0 && all(abs(q)<0.495)) {
                constexpr sampler ds(coord::normalized,filter::nearest,address::clamp_to_edge);
                float2 st=q+0.5;
                float2 f=fract(st*256.0-0.5);
                float4 l=float4(1-f.x,2-f.x,1+f.x,f.x);
                float4 t=float4(1-f.y,2-f.y,1+f.y,f.y);
                float4 ref=float4(height+0.01);
                float shadow=dot(step(ref,map.gather(ds,st,int2(-1,-1),component::z)),l.xyyx*t.yyxx)
                            +dot(step(ref,map.gather(ds,st,int2(1,-1),component::z)),l.zwwz*t.yyxx)
                            +dot(step(ref,map.gather(ds,st,int2(-1,1),component::z)),l.xyyx*t.wwzz)
                            +dot(step(ref,map.gather(ds,st,int2(1,1),component::z)),l.zwwz*t.wwzz);
                return shadow*0.0625*state.w;
            }
            return 0.0;
        }
        float thameBlock(texture2d<float> tex,float2 uv,float y,float range) {
            constexpr sampler sm(coord::normalized,filter::nearest,address::repeat);
            float2 dx=float2(range/128.0,0);
            float4 h=float4(tex.sample(sm,uv+dx).g,tex.sample(sm,uv-dx).g,
                            tex.sample(sm,uv+dx.yx).g,tex.sample(sm,uv-dx.yx).g);
            return dot(saturate((h-y-0.075)/range),float4(0.25));
        }
        #pragma body
        float3 p = (scn_frame.inverseViewTransform * float4(_surface.position, 1.0)).xyz;
        float3 normal = abs((scn_frame.inverseViewTransform * float4(_surface.normal, 0.0)).xyz);
        float3 col = _surface.diffuse.rgb;
        float3 paint = round(sqrt(max(col,float3(0.0)))*255.0);
        bool windowPane = (abs(paint.r-52.0)<1 && abs(paint.b-81.0)<8) ||
            (abs(paint.r-67.0)<1 && abs(paint.b-97.0)<1) ||
            (abs(paint.r-70.0)<1 && abs(paint.b-101.0)<1);
        float fade = 1.0 - smoothstep(9.0, 40.0, length(_surface.position));
        float2 uv = normal.y > 0.8 ? p.xz : float2(normal.x > normal.z ? p.z : p.x,p.y);
        float2 footprintUV=fwidth(uv);
        float grit=grainCell(uv*48.0,footprintUV*48.0,float2(12.9898,78.233),4375.5453);
        col *= 1.0 + fade * (grit - 0.5) * 0.24;
        float3 wNormal = normalize((scn_frame.inverseViewTransform * float4(_surface.normal, 0.0)).xyz);
        float3 viewRay = normalize(p - scn_frame.inverseViewTransform[3].xyz);
        bool turf=all(paint==float3(137,147,90));
        if (abs(paint.r-65.0)<0.5 && abs(paint.b-114.0)<0.5) {
            // Non-reflecting bed visible during waterline capture.
            col=float3(0.027,0.042,0.031);
        }
        if (paint.g>paint.r+11.0 && paint.g>paint.b+24.0 && paint.g<140.0) {
            float dapple = sin(uv.x*8.6+sin(uv.y*13.0))*cos(uv.y*11.8+uv.x*7.0);
            float leaves=grainCell(uv*13.0,footprintUV*13.0,float2(23.79,37.22),3547.1);
            col *= 0.84+0.23*dapple+(leaves-0.5)*0.68;
        }
        if (normal.y < 0.15 && windowPane) {
            float3 ray = reflect(viewRay,wNormal);
            float horizon = smoothstep(0.06,0.31,ray.y);
            float grazing = pow(1.0-abs(dot(viewRay,wNormal)),3.0);
            float stripe = fract(atan2(ray.z,ray.x)*11.0);
            float3 opposite = mix(float3(0.065,0.075,0.082),float3(0.185,0.14,0.10),smoothstep(0.47,0.54,stripe));
            float3 env = mix(opposite,float3(0.37,0.53,0.67),horizon);
            col = mix(col*0.57,env,0.24+grazing*0.52);
        }
        if (normal.y > 0.96 && col.r<0.24 && abs(col.r-col.g)<0.035) {
            float patch = sin(uv.x*2.7+sin(uv.y*4.3))*sin(uv.y*1.7+uv.x);
            col *= 0.89 + 0.038*patch + 0.11*(grit-0.5)*fade;
        }
        // Outside corners can have opposite winding. Anchor the horizontal
        // axis to the dominant wall direction, independent of the camera.
        float3 masonryBump=0.0;
        float3 dpdx=dfdx(p), dpdy=dfdy(p);
        float finish=round(-_surface.multiplyTexcoord.x);
        if (finish>10.0) {
            _surface.multiply.rgb=float3(1);
            constexpr sampler timber(coord::normalized,filter::linear,mip_filter::linear,
                                      address::repeat,max_anisotropy(4));
            float2 grainUV=_surface.multiplyTexcoord*float2(2.0,1.42);
            float3 wood=woodGrain.sample(timber,grainUV).rgb;
            float3 fibre=wood/float3(0.1537,0.1295,0.1015);
            col=_surface.diffuse.rgb*clamp(0.1+0.9*fibre,0.12,2.4);
            col*=mix(float3(0.60,0.68,0.57),float3(1.0),smoothstep(-8.57,-8.12,p.y));
        } else if (finish==5) {
            // Broken patches of pale lichen on the exposed churchyard
            // coping and markers. Use the existing aggregate scan at two
            // scales and keep its orientation fixed in world coordinates.
            _surface.multiply.rgb=float3(1);
            constexpr sampler weather(coord::normalized,filter::linear,mip_filter::linear,
                                      address::repeat,max_anisotropy(4));
            float3 axis=normal.y>0.8 ? float3(1,0,0):normalize(float3(wNormal.z,0,-wNormal.x));
            float3 down=cross(wNormal,axis);
            float2 st=float2(dot(p,axis),dot(p,down));
            float2 dx=float2(dot(dpdx,axis),dot(dpdx,down));
            float2 dy=float2(dot(dpdy,axis),dot(dpdy,down));
            float fine=pathColor.sample(weather,st*0.54,gradient2d(dx*0.54,dy*0.54)).g;
            float broad=pathColor.sample(weather,st*0.08,gradient2d(dx*0.08,dy*0.08)).g;
            float2 bump=pathRelief.sample(weather,st*0.54,gradient2d(dx*0.54,dy*0.54)).rg*2.0-1.0;
            float strength=1.0-smoothstep(14.0,45.0,length(_surface.position));
            float pale=smoothstep(0.26,0.36,broad*0.74+fine*0.26);
            float3 aged=col*clamp(0.78+2.6*(fine-0.23)+2.4*(broad-0.23),0.29,1.47);
            col=mix(col,mix(aged,float3(0.48,0.46,0.4),pale*0.72),strength);
            masonryBump=(axis*bump.x+down*bump.y)*strength;
        } else if (finish>0.0 && normal.y<0.05) {
            _surface.multiply.rgb=float3(1);
            float reach=finish==4 ? 115.0:72.0;
            if (length(_surface.position)<reach) {
                constexpr sampler face(coord::normalized,filter::linear,mip_filter::linear,
                                       address::repeat,max_anisotropy(4));
                float2 tangent=normalize(float2(wNormal.z,-wNormal.x));
                tangent*=sign(abs(tangent.x)>abs(tangent.y) ? tangent.x:tangent.y);
                float along=dot(p.xz,tangent);
                // Adjust the scan repeats to the model's brick courses.
                float2 span=finish==1 ? float2(2.645,3.276):(finish==2 ? float2(2.30,2.34):float2(2.0));
                if (finish==4) span=float2(2.41,1.76);
                float2 uvWall=float2(along,-p.y)/span;
                float2 wx=float2(dot(dpdx.xz,tangent),-dpdx.y)/span;
                float2 wy=float2(dot(dpdy.xz,tangent),-dpdy.y)/span;
                float3 tex;
                float2 relief;
                if (finish==1) {
                    tex=oldColor.sample(face,uvWall,gradient2d(wx,wy)).rgb/float3(0.1264,0.0511,0.0201);
                    relief=oldRelief.sample(face,uvWall,gradient2d(wx,wy)).rg;
                } else if (finish==2) {
                    tex=houseColor.sample(face,uvWall,gradient2d(wx,wy)).rgb/float3(0.3587,0.2354,0.1676);
                    relief=houseRelief.sample(face,uvWall,gradient2d(wx,wy)).rg;
                } else if (finish==4) {
                    // Neutralise the scan's brown cast before applying the
                    // local limestone colour and broader weathering.
                    tex=ashlarColor.sample(face,uvWall,gradient2d(wx,wy)).rgb/float3(0.11253,0.08119,0.06128);
                    relief=ashlarRelief.sample(face,uvWall,gradient2d(wx,wy)).rg;
                } else {
                    tex=renderColor.sample(face,uvWall,gradient2d(wx,wy)).rgb/float3(0.6806,0.6518,0.6291);
                    relief=renderRelief.sample(face,uvWall,gradient2d(wx,wy)).rg;
                }
                float detail=1.0-smoothstep(finish==4 ? 55.0:29.0,reach,length(_surface.position));
                float stains=sin(along*1.73+sin(p.y*1.59))*cos(p.y*0.98+sin(along*0.51));
                float grain=dot(tex,float3(0.57,0.32,0.11));
                float3 pigment=mix(float3(grain),tex,finish==1 ? 0.56:0.79);
                float strength=finish==1 ? 0.78:(finish==2 ? 0.84:1.27);
                float3 base=_surface.diffuse.rgb;
                col=base*max(float3(0.15),1.0+detail*((min(pigment,3.3)-1.0)*strength+0.093*stains));
                if (finish==4) {
                    float2 id=floor(float2(along/0.55+0.5*floor(p.y/0.22),p.y/0.22));
                    float weather=fract(sin(dot(id,float2(73.3,39.7)))*1437.8)-0.5;
                    float3 pale=mix(base,float3(dot(base,float3(0.3,0.6,0.1))),0.40);
                    col=mix(base,pale,detail)*clamp(1.0+detail*(0.95*(grain-1.0)+0.044*stains+0.11*weather-0.09),0.29,1.56);
                    col+=detail*float3(0.022,0.008,-0.010)*weather;
                } else if (finish!=3) {
                    // In shade the mortar reads much cooler than the clay.
                    // Preserve pigment variation without tinting every joint red.
                    float lime=finish==1 ? smoothstep(0.35,1.8,tex.b-tex.r):0.0;
                    float grey=dot(col,float3(0.32,0.56,0.12));
                    col=mix(col,float3(grey),detail*(finish==1 ? 0.21:0.14));
                    col=mix(col,float3(0.385,0.321,0.25),lime*0.52*detail);
                }
                float foot=-_surface.multiplyTexcoord.y;
                float damp=1.0-smoothstep(0.06,0.94,foot+0.16*stains+0.12*grain);
                float loss=finish==1 ? 0.48:0.31;
                col*=mix(float3(1),float3(1.0-loss,1.0-loss*0.7,1.0-loss*0.65),damp*detail);
                // Pale lime mortar on the residential scan should not
                // inherit the full saturation of the underlying red brick.
                if (finish==2) {
                    float joint=smoothstep(1.08,1.49,tex.g)*smoothstep(0.05,0.34,tex.g-tex.r);
                    col=mix(col,float3(0.38,0.30,0.215),joint*0.68*detail);
                }
                float2 slope=(relief*2.0-1.0)*detail;
                masonryBump=float3(tangent.x*slope.x,-slope.y,tangent.y*slope.x);
            }
        }
        if (all(paint==float3(184,189,190)) || all(paint==float3(184,190,190))) {
            // Bertie Road. The lights stop short of the eaves and ridge.
            // Alternate long and short runs on the two-span northern roof.
            bool north=paint.g==189.0;
            float2 anchor=north ? float2(608.35,784.42):float2(587.19,826.52);
            float2 axis=normalize(north ? float2(138.63,32.33):float2(94.63,22.02));
            float2 local=p.xz-anchor;
            float along=dot(local,axis);
            float depth=dot(local,float2(-axis.y,axis.x))*(north ? -1.0:1.0);
            float ridge=north ? (along<99.7 ? 13.93:17.66):22.254;
            float delta=abs(depth-ridge);
            float period=north ? (along<99.7 ? 99.7/16.0:42.65/6.0):6.08;
            float bay=(along-(north && along>=99.7 ? 99.7:0.0))/period;
            float end=north && fract(floor(bay)*0.25)<0.5 ? 0.50:0.87;
            float across=abs(fract(bay)-0.5)*period;
            float aa=clamp(abs(dot(dpdx.xz,axis))+abs(dot(dpdy.xz,axis)),0.015,0.8);
            float strip=1.0-smoothstep(0.52-aa*0.5,0.52+aa*0.5,across);
            float edge=north ? 1.0:smoothstep(0.0,0.16,min(along,97.16-along)-14.0+delta*0.62);
            strip*=edge*smoothstep(1.0,1.3,delta)*(1.0-smoothstep(end*ridge,end*ridge+0.21,delta));
            float rib=abs(fract(along*4.2)-0.5);
            col*=1.0-0.18*fade*smoothstep(0.29,0.46,rib);
            col*=mix(float3(1.22),float3(0.32,0.35,0.31),strip);
        } else if (all(paint==float3(183,189,190)) || all(paint==float3(156,166,168))) {
            float along = dot(p.xz,float2(0.9726,0.2325));
            float across = dot(p.xz,float2(-0.2325,0.9726));
            float run = normal.y>0.8 ? (abs(wNormal.x)>abs(wNormal.z) ? across:along) : (normal.x>normal.z ? across:along);
            float rib=abs(fract(run*4.2)-0.5);
            col*=1.0-0.22*fade*smoothstep(0.29,0.46,rib);
            if (normal.y>0.8 && normal.y<0.999 && fract(run/7.9)<0.135) {
                col*=float3(0.43,0.50,0.51);
            }
        }
        if (all(paint==float3(103,80,57))) {
            // Fibres run down each pitch, in bunches across the ridge.
            constexpr sampler reeds(coord::normalized,filter::linear,mip_filter::linear,address::repeat,max_anisotropy(4));
            float span=dot(p.xz,float2(-0.855,-0.518));
            float2 uv=float2(span,p.y);
            float3 bundle=woodGrain.sample(reeds,uv*float2(2.4,0.44)).rgb;
            float age=woodGrain.sample(reeds,uv*0.21).r;
            col*=float3(0.86,0.88,0.90)*(0.29+bundle.r+age*0.47+0.23*grit*fade);
        }
        bool laidSlate=finish==6;
        bool slate = laidSlate || all(paint==float3(170,167,154)) || all(paint==float3(73,55,51)) || all(paint==float3(78,80,86)) || all(paint==float3(81,79,87)) || all(paint==float3(69,68,81)) ||
                     all(paint==float3(85,72,71)) || all(paint==float3(73,72,80)) || all(paint==float3(73,75,81));
        bool clay = all(paint==float3(133,77,61)) || all(paint==float3(119,71,54)) ||
                    all(paint==float3(112,71,57)) || all(paint==float3(89,58,48));
        if ((slate || clay) && normal.y>0.29 && normal.y<0.998) {
            // Derive metric axes from the upward face, including on the
            // reversed triangles of two-sided roofs. +v runs down the pitch.
            float3 up=wNormal.y<0.0 ? -wNormal:wNormal;
            float3 across=normalize(float3(up.z,0,-up.x));
            float3 down=cross(across,up);
            float pitch=length(up.xz);
            float2 metres=laidSlate ? float2((-_surface.multiplyTexcoord.x-6.0)*256.0,
                                              _surface.multiplyTexcoord.y*0.207):float2(dot(p,across),-p.y/pitch);
            if (laidSlate) _surface.multiply.rgb=float3(1);
            // Skip the ridge flashing present in both scans. Join at the
            // trough of a lap and shift each run sideways to break repeats.
            float2 strip=clay ? float2(591,1195):float2(278,1556);
            float2 extent=clay ? float2(2.15,14.0*0.099):float2(4.81,22.0*0.207);
            float2 st=metres/extent;
            float run=fract(st.y);
            st.x+=patchOffset(float2(floor(st.y),8.0)).x;
            st.y=(strip.x+run*strip.y)/2048.0;
            // Do not differentiate the jumps in the wrapped coordinates.
            float2 density=float2(1.0,strip.y/2048.0)/extent;
            float2 dx=float2(dot(dpdx,across),dot(dpdx,down))*density;
            float2 dy=float2(dot(dpdy,across),dot(dpdy,down))*density;
            if (laidSlate) {dx=dfdx(metres)*density;dy=dfdy(metres)*density;}
            constexpr sampler tileSampler(coord::normalized,filter::linear,mip_filter::linear,
                                          address::repeat,max_anisotropy(8));
            float3 scan;
            float2 relief;
            if (clay) {
                scan=tileColor.sample(tileSampler,st,gradient2d(dx,dy)).rgb;
                relief=tileRelief.sample(tileSampler,st,gradient2d(dx,dy)).rg;
            } else {
                scan=slateColor.sample(tileSampler,st,gradient2d(dx,dy)).rgb;
                relief=slateRelief.sample(tileSampler,st,gradient2d(dx,dy)).rg;
            }
            float strength=1.0-smoothstep(42.0,114.0,length(_surface.position));
            float3 reference=clay ? float3(0.321,0.28,0.119):float3(0.162,0.156,0.138);
            // The first four courses of the clay scan darken towards
            // the flashing. Remove that broad cast before repeating it.
            if (clay) {
                reference=mix(float3(0.236,0.204,0.126),float3(0.349,0.31,0.118),smoothstep(0.05,0.38,run));
                reference+=float3(0.018,-0.017,0.005)*smoothstep(0.54,0.94,run);
            }
            float3 relative=scan/reference;
            float value=dot(relative,float3(0.54,0.36,0.1));
            float3 tint=mix(float3(value),relative,clay ? 0.29:0.72);
            // Retain each local roof palette and the dark lines under the laps.
            float3 base=_surface.diffuse.rgb;
            if (clay) {
                // Darker fired tiles and pale mineral staining vary independently
                // of the photographed joints. Filter in metres before minification.
                float2 local=metres/float2(0.169,0.099);
                float2 span=sqrt(dx*dx+dy*dy)*float2(12.72,24.0);
                float row=floor(local.y);
                float tone=rowTone(local.x,row,max(span.x,0.001));
                float amount=1.0-smoothstep(0.27,0.92,max(span.x,span.y));
                float fired=(tone-0.5)*amount;
                float2 stainUV=metres*0.21+float2(0.15,0.74);
                float mineral=ashlarColor.sample(tileSampler,stainUV,gradient2d(dx*0.21/density,dy*0.21/density)).r;
                float stain=smoothstep(0.095,0.22,mineral);
                float3 color=mix(float3(0.81,1.10,1.15),float3(0.55,1.29,1.77),stain);
                base*=color*(1.0+fired*float3(0.78,0.47,0.34));
            }
            col=base*mix(float3(1),clamp(tint,0.16,2.4),strength*(clay ? 0.87:0.91));
            if (laidSlate) {
                // Mineral bloom and dark damp patches cross the joints.
                float2 pos=p.xz*0.29;
                float age=ashlarColor.sample(tileSampler,pos,gradient2d(dpdx.xz*0.29,dpdy.xz*0.29)).r;
                float stain=smoothstep(0.06,0.27,age);
                float row=floor(metres.y/0.207);
                float2 footprint=(abs(dx)+abs(dy))/density/float2(4.81/19.0,0.207);
                float stone=rowTone(st.x*19.0+0.29,row,max(0.001,footprint.x))-0.5;
                float nearTile=1.0-smoothstep(0.24,0.91,max(footprint.x,footprint.y));
                float3 bloom=mix(float3(0.76,0.81,0.87),float3(1.79,1.85,1.55),stain);
                col*=mix(float3(1),bloom*(1.0+0.49*nearTile*stone),strength);
            }
            if (all(paint==float3(112,71,57))) {
                // Six Bells. Damp patches cross tile boundaries. Use a
                // continuous world projection to keep the stain stable
                // where the pitch changes across the historic frontage.
                float damp=ashlarColor.sample(tileSampler,p.xz*0.135,
                    gradient2d(dpdx.xz*0.135,dpdy.xz*0.135)).r;
                float fibre=lawnColor.sample(tileSampler,p.xz*0.57,
                    gradient2d(dpdx.xz*0.57,dpdy.xz*0.57)).g;
                float moss=smoothstep(0.18,0.32,damp+fibre*0.55+(1.0-value)*0.07);
                float3 tuft=float3(0.088,0.080,0.024)*clamp(fibre*6.2,0.45,1.8);
                col=mix(col*float3(1.37,1.12,1.02),tuft,moss*0.75*strength);
            }
            float2 slope=(relief*2.0-1.0)*strength;
            masonryBump=(across*slope.x+down*slope.y)*0.82;
        }
        bool blocks=all(paint==float3(152,103,90));
        if (normal.y>0.95 && (blocks || all(paint==float3(171,161,142)))) {
            // Project the unbroken screen derivatives onto each paving
            // axis before staggering the courses. At grazing angles a pixel
            // can span several joints in depth but still resolve their ends.
            float2 axis=blocks ? float2(0.9733,0.2295):float2(0.681,0.732);
            float2 crossAxis=float2(-axis.y,axis.x);
            float2 local=float2(dot(p.xz,axis),dot(p.xz,crossAxis));
            float2 size=blocks ? float2(0.205,0.104):float2(0.762,0.508);
            float2 dxFlag=float2(dot(dpdx.xz,axis),dot(dpdx.xz,crossAxis));
            float2 dyFlag=float2(dot(dpdy.xz,axis),dot(dpdy.xz,crossAxis));
            float2 span=sqrt(dxFlag*dxFlag+dyFlag*dyFlag+0.000025);
            float2 module=local/size, footprint=span/size;
            float row=floor(module.y), offset=fract(module.y)-0.5;
            float blend=saturate(0.5-(0.5-abs(offset))/footprint.y);
            float stone=mix(rowTone(module.x,row,footprint.x),
                            rowTone(module.x,row+sign(offset),footprint.x),blend);
            float resolve=1.0-smoothstep(0.45,1.35,max(footprint.x,footprint.y));
            stone=mix(0.5,stone,resolve);
            module.x+=0.5*row;
            float2 edge=(0.5-abs(fract(module)-0.5))*size;
            edge=max(float2(0),edge+0.003*(grit-0.5)*(1.0-smoothstep(0.004,0.018,span)));
            float2 lines=bandCoverage(edge,span,0.0055);
            float2 rim=bandCoverage(edge,span,0.0165)-bandCoverage(edge,span,0.0075);
            float fine=1.0-smoothstep(5.0,22.0,length(_surface.position));
            float variation=sin(local.x*3.1+sin(local.y*9.1))*cos(local.y*5.7+sin(local.x*4.8));
            col=_surface.diffuse.rgb*(0.85+(stone-0.5)*0.27+0.07*variation);
            col+=float3(0.024,0.01,-0.011)*(stone-0.5);
            col*=1.0-0.57*fine*(lines.x+lines.y-lines.x*lines.y);
            col*=1.0+0.14*fine*max(rim.x,rim.y);
        }
        bool yard=all(paint==float3(116,118,118));
        bool lot=yard || all(paint==float3(103,105,106));
        bool bayLine=all(paint==float3(221,216,201)) || all(paint==float3(228,221,202));
        bool road=lot || all(paint==float3(80,80,84));
        bool gravel=all(paint==float3(211,194,163));
        bool bitumen=gravel || all(paint==float3(172,163,145)) || all(paint==float3(155,149,137)) || all(paint==float3(136,132,126)) || all(paint==float3(121,121,119));
        bool settLine=all(paint==float3(219,192,109));
        bool setts=settLine || all(paint==float3(130,125,119));
        bool flags=all(paint==float3(171,161,142));
        bool kerbCap=all(paint.rg==float2(178,172));
        bool kerb=kerbCap || all(paint==float3(178,171,160)) || all(paint==float3(151,142,126)) ||
                  all(paint==float3(156,148,134)) || all(paint==float3(140,134,123)) ||
                  all(paint==float3(148,142,132)) || all(paint==float3(163,155,141));
        bool channel=all(paint==float3(62,59,57)) || all(paint==float3(39,40,41));
        bool wornLine=all(paint==float3(205,180,105));
        bool stripe=bayLine || wornLine || all(paint==float3(236,231,215)) || all(paint==float3(225,223,211)) || all(paint==float3(222,197,117));
        float2 slope=0;
        float2 dx=dfdx(p.xz),dy=dfdy(p.xz);
        if (all(paint==float3(100,77,64)) || all(paint==float3(81,59,48))) {
            // Composite the rough ground scans at two scales for churned soil.
            float3 soil=scanGround(leafColor,leafRelief,p.xz/3.3,dx/3.3,dy/3.3,0.247);
            float3 clod=scanGround(pathColor,pathRelief,p.xz/8.5,dx/8.5,dy/8.5,0.230);
            float2 q=p.xz-float2(-229,139);
            float arc=length(q+float2(-8,2));
            float rut=abs(abs(arc-13.0)-0.82);
            float tread=(1.0-smoothstep(0.17,0.26,rut))*(0.73+0.23*cos(arc*4.0+q.y*26.0));
            col*=clamp(0.86+0.71*(soil.x-1.0)+0.87*(clod.x-1.0)-0.29*tread,0.34,1.78);
            slope=soil.yz*0.64+clod.yz*0.82;
        }
        if (all(paint==float3(146,124,72))) {
            // Parallel cultivation marks fade below pixel resolution.
            float2 plot=float2(p.x*0.992+p.z*0.126,p.z*0.992-p.x*0.126);
            float band=plot.x+0.12*sin(plot.y*0.14);
            float broad=sin(band*0.71)*cos(plot.y*0.085)+sin(plot.y*0.174+band*0.21);
            float row=cos(band*24.0)*(1.0-smoothstep(0.03,0.16,fwidth(band)));
            float track=1.0-smoothstep(0.14,0.32,abs(abs(fract(band/16.0)*16.0-8.0)-1.0));
            float3 straw=mix(float3(0.162,0.130,0.052),float3(0.315,0.233,0.107),0.54+0.18*broad);
            col=straw*(1.0+row*0.10-track*0.12+0.25*fade*(grit-0.5));
        }
        bool cutGrass=all(paint==float3(99,132,69)) || all(paint==float3(104,137,72)) ||
                      all(paint==float3(137,148,83)) || all(paint==float3(183,166,111)) ||
                      all(paint==float3(68,133,104)) || all(paint==float3(218,215,190));
        if (cutGrass) {
            float strength=1.0-smoothstep(22.0,60.0,length(_surface.position));
            col=_surface.diffuse.rgb;
            if (strength>0) {
                float3 tuft=scanGround(lawnColor,lawnRelief,p.xz/1.94,dx/1.94,dy/1.94,0.123);
                float sand=paint.b==104.0 ? 0.32:0.71;
                col*=1.0+strength*clamp((tuft.x-1.0)*sand,-0.46,0.72);
                slope=tuft.yz*strength*sand;
            }
        }
        if (turf) {
            float2 q=(p.xz+float2(1550,1100))*2.0;
            constexpr sampler field(coord::pixel,filter::linear,address::clamp_to_edge);
            float zone=turfMap.sample(field,q).r;
            // Soften the edges of leaf litter beyond the trunk and
            // disturb the outline with metre-scale changes in coverage.
            float2 drift=float2(sin(p.x*3.1+p.z),cos(p.z*2.7-p.x*1.8))*0.61;
            float2 a=float2(0.45,1.42), b=float2(-1.42,0.45);
            float4 edges=float4(turfMap.sample(field,q+drift+a).r,turfMap.sample(field,q+drift-a).r,
                               turfMap.sample(field,q+drift+b).r,turfMap.sample(field,q+drift-b).r);
            float leaf=0.32*smoothstep(0.68,0.96,zone)+dot(smoothstep(0.66,0.99,edges),float4(0.17));
            // The grass texture covers the town. Avoid stretching the
            // last texel into long stripes across the wider terrain.
            float rim=min(min(q.x,q.y),min(6200.0-q.x,4480.0-q.y));
            leaf*=smoothstep(-2.0,1.0,rim);
            float wild=mix(0.35,smoothstep(0.31,0.55,zone),smoothstep(-2.0,1.0,rim))*(1.0-leaf);
            float variation=sin(p.x*0.42+sin(p.z*0.57))*cos(p.z*0.27+p.x*0.31);
            col=mix(float3(0.123,0.194,0.047),float3(0.184,0.211,0.064),wild);
            col=mix(col,float3(0.122,0.127,0.045),leaf);
            col*=1.0+variation*0.18;
            float strength=1.0-smoothstep(22.0,60.0,length(_surface.position));
            if (strength>0.0) {
                float3 scan=scanGround(lawnColor,lawnRelief,p.xz/2.51,dx/2.51,dy/2.51,0.123);
                if (leaf>0.0) {
                    float3 detritus=scanGround(leafColor,leafRelief,p.xz*0.5,dx*0.5,dy*0.5,0.247);
                    scan=mix(scan,detritus,leaf);
                }
                col*=1.0+strength*clamp((scan.x-1.0)*1.32,-0.85,1.55);
                slope=scan.yz*strength*0.84;
            }
        }
        if (normal.y>0.95 && (road || bitumen || setts || flags || kerb || channel || stripe)) {
            float distM=length(_surface.position);
            float strength=1.0-smoothstep(18.0,56.0,distM);
            float3 scan=float3(1,0,0);
            if (strength>0.0) {
                if (bitumen || flags || kerb) {
                    scan=scanGround(pathColor,pathRelief,p.xz/4.04,dx/4.04,dy/4.04,0.230);
                } else {
                    scan=scanGround(roadColor,roadRelief,p.xz/3.0,dx/3.0,dy/3.0,0.114);
                }
            }
            slope=scan.yz*strength*(flags || stripe ? 0.48:0.88);
            float grain=clamp(scan.x-1.0,-0.94,1.85)*strength;
            float patch=sin(p.x*0.51+sin(p.z*0.83))*cos(p.z*0.38+sin(p.x*1.52));
            if (road) {
                // Resurfaced stretches retain fine aggregate with less fissuring.
                float age=smoothstep(-0.2,0.65,sin(p.x*0.21+p.z*0.13)+0.4*patch);
                grain+=max(-0.29-grain,0.0)*0.86*age;
                float sheen=pow(1.0-abs(viewRay.y),5.0);
                float3 base=float3(0.107,0.104,0.101);
                if (lot) {
                    // Lighter oxidised aggregate on the hardstanding. Sample
                    // a second, coarser scale for uneven wear between stalls.
                    constexpr sampler apron(coord::normalized,filter::linear,mip_filter::linear,address::repeat);
                    float weather=pathColor.sample(apron,p.xz/17.3,gradient2d(dx/17.3,dy/17.3)).g;
                    base=mix(float3(0.139,0.134,0.131),float3(0.163,0.154,0.149),float(yard));
                    base*=clamp(1.0+0.79*(weather-0.23),0.78,1.22);
                }
                col=base*max(0.05,1.0+0.12*patch+0.97*grain);
                col+=float3(0.022,0.03,0.041)*sheen;
            } else if (setts) {
                // Courses run across the lane, with irregular stone lengths.
                // Keep the bevel and granite tint fixed in local metres.
                float2 along=normalize(float2(8.68,6.85)), across=float2(-along.y,along.x);
                float2 q=float2(dot(p.xz,along),dot(p.xz,across));
                q+=0.0026*sin(q.yx*39.0+sin(q.xy*18.0))+0.0016*scan.yz;
                float course=floor(q.x/0.119);
                float2 row=patchOffset(float2(course,12.0));
                float2 size=float2(0.119,0.177+0.086*row.y);
                float2 grid=q/size+float2(0,row.x);
                float2 seed=patchOffset(floor(grid));
                float2 centre=(fract(grid)-0.5)*size;
                float2 rim=abs(centre)-0.5*size+0.018;
                float2 corner=max(rim,float2(0));
                float edge=0.018-length(corner)-min(max(rim.x,rim.y),0.0);
                float2 outward=sign(centre)*corner/max(0.002,length(corner));
                float footprint=max(length(dx),length(dy));
                float detail=1.0-smoothstep(0.032,0.14,footprint);
                float aa=min(0.009,0.0007+0.42*footprint);
                float stone=smoothstep(0.004-aa,0.007+aa,edge);
                float3 granite=mix(float3(0.103,0.114,0.126),float3(0.37,0.32,0.255),seed.x*seed.x);
                granite+=0.069*(seed.y-0.5);
                float3 bed=float3(0.054,0.049,0.043);
                col=mix(float3(0.168,0.162,0.153),mix(bed,granite,stone),detail);
                // On the old double yellows, recessed joints and small
                // patches of bare aggregate show through the road paint.
                if (settLine) {
                    float wear=patchOffset(floor(p.xz*36.0)).x;
                    float cover=smoothstep(-0.49,0.08,grain+0.48*(wear-0.5)+0.13*patch);
                    float opacity=mix(0.58,cover*(0.17+0.68*stone),detail);
                    col=mix(col,float3(0.68,0.555,0.227),opacity);
                }
                col*=1.0+0.54*max(grain,-0.46)+0.104*patch;
                float bevel=stone*(1.0-smoothstep(0.007,0.018,edge));
                slope+=detail*((outward.x*along+outward.y*across)*bevel*0.52+(seed-0.5)*0.14);
            } else if (stripe) {
                float chip=1.0-smoothstep(-0.88,-0.39,grain);
                col=_surface.diffuse.rgb*(0.89+0.18*grain-0.58*chip);
                if (wornLine || bayLine) {
                    float grit=patchOffset(floor(p.xz*53.0)).y;
                    float wear=smoothstep(0.23,0.54,0.46*grit-0.49*grain+0.12*patch);
                    float fadeOut=smoothstep(0.01,0.065,max(length(dx),length(dy)));
                    float opacity=mix(wear,0.25,fadeOut);
                    float3 under=bayLine ? float3(0.15,0.144,0.14):float3(0.107,0.104,0.101);
                    col=mix(col,under*(1.0+grain),opacity*(bayLine ? 0.75:1.0));
                }
            } else if (kerb) {
                float3 concrete=kerbCap ? float3(178*178,171*171,160*160)/65025.0:_surface.diffuse.rgb;
                col=concrete*(0.92+0.86*grain);
            } else if (gravel) {
                float grit=patchOffset(floor(p.xz*112.0)).y-0.5;
                float detail=1.0-smoothstep(0.003,0.011,max(length(dx),length(dy)));
                col=_surface.diffuse.rgb*clamp(0.95+0.07*patch+0.63*grain+0.32*grit*detail,0.34,1.68);
            } else if (bitumen) {
                col=_surface.diffuse.rgb*(0.76+0.088*patch+0.78*grain);
            } else {
                col*=1.0+(channel ? 0.87:0.53)*grain;
            }
        }
        bool kerbFace=all(paint.rg==float2(116,111));
        if (kerbCap || kerbFace) {
            if (kerbFace) col=float3(116*116,110*110,100*100)/65025.0*(1.0+fade*(grit-0.5)*0.24);
            float blockPosition=_surface.diffuse.b*18.0;
            float blockWidth=fwidth(blockPosition);
            // Integrate the narrow mortar joint over the pixel, including
            // when the kerb recedes almost parallel to the viewing ray.
            float gap=abs(fract(blockPosition+0.5)-0.5);
            float width=max(0.0001,blockWidth);
            float halfPixel=width*0.5;
            float coverage=saturate((min(gap+halfPixel,0.009)-max(gap-halfPixel,-0.009))/width);
            float bevel=1.0-smoothstep(0.008,0.027,gap);
            float detail=1.0-smoothstep(0.12,0.62,width);
            col*=1.0-detail*(0.66*coverage+0.16*bevel);
        }
        if (normal.y > 0.95 && !cutGrass && !turf && !stripe && !bitumen && !setts && !road && !kerb && !flags && col.r > 0.4 && col.g > 0.32) {
            float2 pavingUV = float2(uv.x+uv.y,uv.x-uv.y)*0.707107 / float2(0.75,0.48);
            pavingUV.x+=0.5*fmod(floor(pavingUV.y),2.0);
            float2 paving = fract(pavingUV);
            col *= 0.90+0.105*fract(sin(dot(floor(pavingUV),float2(69.23,7.36)))*36129.5);
            col *= 1.0 - fade * 0.28 * (1.0-smoothstep(0.0,0.035,min(paving.x,paving.y)));
        }
        if (normal.y>0.94 && _surface.multiply.r<0.92) {
            float fleck = sin(uv.x*15.3+sin(uv.y*23.6))*cos(uv.y*13.4-uv.x*3.1);
            _surface.multiply.rgb *= 1.0+fade*0.095*fleck;
        }
        // Static sunlight and skylight are evaluated separately. For thin,
        // two-sided geometry use the normal facing the observer.
        float3 N=dot(viewRay,wNormal)>0.0 ? -wNormal:wNormal;
        float3 L=normalize(float3(-1.38,1.0,0.77));
        float3 lightingNormal=N+float3(slope.x,0,slope.y)+masonryBump;
        // Keep the grain vertical. Blend the two projections across the
        // girth so both sides of a sloping stem retain legible fissures.
        bool bark=all(paint==float3(82,70,56));
        if (bark && fade>0.0) {
            constexpr sampler wood(coord::normalized,filter::linear,mip_filter::linear,
                                   address::repeat,max_anisotropy(4));
            float2 a=float2(p.x,-p.y)/2.15, b=float2(p.z,-p.y)/2.15;
            float w=smoothstep(0.19,0.81,normal.x);
            float3 scan=mix(barkColor.sample(wood,a).rgb,barkColor.sample(wood,b).rgb,w);
            float2 ra=barkRelief.sample(wood,a).rg*2.0-1.0;
            float2 rb=barkRelief.sample(wood,b).rg*2.0-1.0;
            float3 grain=mix(float3(ra.x,-ra.y,0),float3(0,-rb.y,rb.x),w);
            lightingNormal+=fade*(grain-N*dot(grain,N))*0.85;
            col=mix(col,scan*float3(0.68,0.71,0.63),fade);
        }
        float3 sunNormal=normalize(lightingNormal);
        float cosSun=saturate(dot(sunNormal,L));
        float2 cameraXZ=scn_frame.inverseViewTransform[3].xz;
        float2 sunRay=float2(1.38,-0.77);
        float2 projected=p.xz+sunRay*p.y;
        float2 delta=abs(projected-cameraXZ);
        float dist=max(delta.x,delta.y);
        float farBlend=smoothstep(36.0,46.0,dist);
        float occlusion=0.0;
        if (cosSun>0.0 && dist<190.0) {
            float3 q=p+N*0.047;
            float2 coord=q.xz+sunRay*q.y;
            if (dist<46.0) {
                occlusion=thameShade(sunNear,coord*32.0+2048.0,q.y+0.021);
            }
            if (dist>36.0) {
                q=p+N*0.185;
                coord=q.xz+sunRay*q.y;
                float coarse=thameShade(sunFar,coord*8.0+2048.0,q.y+0.083);
                occlusion=mix(occlusion,coarse,farBlend)*(1.0-smoothstep(165.0,189.0,dist));
            }
        }
        if (cosSun>0.0 && occlusion<1.0) {
            occlusion=max(occlusion,thameMoving(droneSun,projected,p.y,4.0));
            occlusion=max(occlusion,thameMoving(debrisSun,projected,p.y,16.0));
            occlusion=max(occlusion,thameMoving(clothSun,projected,p.y,4.0));
        }
        float ambientBlock=0.0;
        if (length(_surface.position)<44.0 && N.y>0.6) {
            float2 groundUV=p.xz/128.0+0.5;
            ambientBlock=(0.52*thameBlock(sunNear,groundUV,p.y,0.28)
                         +0.31*thameBlock(sunNear,groundUV,p.y,0.94)
                         +0.17*thameBlock(sunNear,groundUV,p.y,2.84))
                         *(1.0-smoothstep(28.0,44.0,length(_surface.position)));
        }
        if (fade>0.0 && (all(paint==float3(82,70,56)) || all(paint==float3(102,84,64)))) {
            float t=dot(p.xz,float2(0.81,0.59))*94.0+sin(p.y*4.4+p.x*9.0)+sin(p.z*63.0);
            float ridges=sin(t)+0.68*sin(2.4*t+p.y*6.7)+0.4*sin(5.3*t+p.y*9.2);
            col*=1.0+fade*(0.14*ridges-0.31*smoothstep(0.92,1.65,ridges));
        }
        float3 skyLight=mix(\(Daylight.sky(0.218,0.191,0.173)),\(Daylight.sky(0.465,0.538,0.657)),0.5+0.5*N.y);
        // The nearest metre of roof is often our own overhang. Sample
        // just outside the face, looking into its outward hemisphere.
        if (abs(N.y)<0.42 && length(_surface.position)<120.0) {
            constexpr sampler horizon(coord::normalized,filter::linear,address::clamp_to_edge);
            float2 look=normalize(N.xz);
            float2 addr=(p.xz+look*.82+float2(1600,1152))/float2(3200,4608);
            addr.y=clamp(addr.y,.00012,.49988);
            float4 low=streetSky.sample(horizon,addr);
            float4 high=streetSky.sample(horizon,addr+float2(0,.5));
            float height=p.y-(low.w*32.0-16.0);
            float3 field=mix(low.xyz,high.xyz,saturate((height-1.0)*.25));
            float loss=saturate(field.x+1.570796*dot(field.yz-.5,look));
            float fadeSky=(1.0-smoothstep(5.0,10.0,height))*(1.0-smoothstep(78.0,120.0,length(_surface.position)));
            skyLight*=1.0-\(skyStrength)*loss*fadeSky;
            \(Daylight.bounce)
        }
        float3 direct=\(Daylight.sun(1.48,1.306,1.073))*cosSun*(1.0-occlusion);
        float3 daylight=(skyLight+direct)*(1.0-0.66*ambientBlock);
        if (all(paint==float3(197,150,88))) {
            // Lightly weathered roundwood. Grain follows each upright.
            float grain=dot(p.xz,float2(171.0,52.0))+sin(p.y*3.1+p.z*10.0);
            float fibre=0.081*sin(grain)+0.051*sin(3.43*grain)+0.09*sin(0.57*grain);
            col*=1.0+fibre*fade;
        }
        if (all(paint==float3(56,57,58)) || all(paint==float3(70,124,147)) || all(paint==float3(120,140,100))) {
            float rubber=grainCell(p.xz*209.0,(abs(dx)+abs(dy))*209.0,float2(0),0.0);
            // Retain the former dark base independently of grain contrast.
            float nearMat=1.0-smoothstep(3.0,12.0,length(_surface.position));
            col*=mix(1.0,0.725*(1.0+0.55*(rubber-0.5)),nearMat);
        }
        float3 lit=col*daylight;
        if (all(paint==float3(169,175,182))) {
            float3 ray=reflect(viewRay,N);
            float3 env=mix(float3(0.12,0.132,0.102),float3(0.49,0.61,0.76),smoothstep(-0.15,0.28,ray.y));
            env+=float3(0.23)*exp(-abs(ray.y)*8.0);
            float spec=pow(saturate(dot(ray,L)),32.0)*(1.0-occlusion);
            lit=mix(lit,env,0.57)+float3(0.75,0.7,0.62)*spec;
        }
        \(part == .wall ? "":Daylight.sheen)
        _surface.diffuse.rgb = lit;
        """
        func cut(_ from:String,_ to:String) {
            guard let a=source.range(of:from)?.lowerBound,
                  let b=source.range(of:to,range:a..<source.endIndex)?.lowerBound else {preconditionFailure("Surface shader section \(from)")}
            source.replaceSubrange(a..<b,with:"")
        }
        if part != .other {
            cut("if (all(paint==float3(184,189,190)) ||","bool laidSlate=")
            cut("if ((slate || clay) && normal.y>0.29","bool blocks=")
            cut("if (all(paint==float3(100,77,64)) ||","bool cutGrass=")
            cut("if (cutGrass) {","if (turf) {")
            cut("if (all(paint==float3(56,57,58)) ||","float3 lit=")
        }
        if part == .wall {
            cut("if (normal.y > 0.96 && col.r<0.24","// Outside corners can")
            cut("if (normal.y>0.95 && (blocks ||","bool yard=")
            cut("if (turf) {","if (normal.y>0.95 && (road ||")
            cut("if (normal.y>0.95 && (road ||","bool kerbFace=")
            cut("if (normal.y > 0.95 && !cutGrass","// Static sunlight and skylight")
            cut("if (length(_surface.position)<44.0 && N.y>0.6)","if (fade>0.0 && (all(paint==float3(82")
        }
        if part == .level {
            cut("if (normal.y < 0.15 && windowPane)","if (normal.y > 0.96 && col.r<0.24")
            cut("if (finish>10.0) {","bool laidSlate=")
            cut("// The nearest metre of roof is often","float3 direct=")
        }
        m.shaderModifiers=[.surface:source]
        return m
    }
}
final class World {
    // All capture cameras must see through the full atmospheric fade.
    static let fogEnd=370.0
    static let farPlane=fogEnd+30

    let scene=SCNScene()
    let glazing=Glazing()
    let residential=Glazing()
    let windows=HouseWindows()
    let water=Water()
    let vehicles=Vehicles()
    // Sample road centrelines once. A perpendicular ray to a street is too
    // restrictive at bends and on ranges angled across a market place.
    lazy var centreRoads:[P] = town.roads.filter{!$0.name.isEmpty}.flatMap { road in
        zip(road.points,road.points.dropFirst()).flatMap { a,b -> [P] in
            guard length_squared(a)<550*550 || length_squared(b)<550*550 else {return []}
            let steps=max(1,Int(ceil(distance(a,b)/4)))
            return (0...steps).map {a+(b-a)*(Double($0)/Double(steps))}
        }
    }
    func streetFacing(_ mid:P,_ n:P)->Bool {
        guard length_squared(mid)<440*440 else {return false}
        return centreRoads.contains { p in
            let d=p-mid, depth=dot(n,d)
            return depth>2 && depth<29 && length_squared(d)<1.65*depth*depth
        } && shopApproach(mid,n)
    }
    let sunlight=Sunlight()
    let turf=Turf()
    let town:Town
    let perimeter:TownEdge
    let garages:[Int:Garage]
    struct Verge {
        let p,axis:P, height,radius,alongScale:Double
        /// A trimmed garden hedge fills this length along its axis.
        var clipped:Double?=nil
        init(_ row:[Double]) {self.init(row,alongScale:1)}
        init(_ row:[Double],alongScale:Double) {
            precondition(row.count==6 && alongScale>0)
            self.alongScale=alongScale
            p=P(row[0],row[1]);height=row[2];radius=row[3];axis=normalize(P(row[4],row[5]))
        }
        var shade:SIMD4<Double> {SIMD4(p.x,p.y,height,sqrt(radius*1.45*alongScale))}
    }
    let verges:[Verge]
    let driveCars:[DriveCar]
    var kerbSites:[KerbCar.Site]
    let streetLights:[StreetLight]
    let busStops:[BusStop]
    let woodland:[SIMD4<Double>]
    struct GardenReturn: Decodable {
        let x,z,height,radius,gap:Double
        let joins:[Int]
    }
    let gardenReturns:[GardenReturn]
    let survey:Survey
    let roofs:[Int:Roof]
    var homes:[Int:Home]
    var builtHomes=0
    /// Wall and roof of the houses with recorded colours. A garage or shed
    /// that has none of its own takes those of the nearest house within 32 m.
    private lazy var recorded:[(at:P,wall:Int,roof:Int)]=homes.sorted{$0.key<$1.key}.compactMap{id,h in
        guard let house=Areas.houses[id],let wall=Areas.colour(house.wall),let roof=Areas.colour(house.roof) else {return nil}
        return ((h.a+h.b)/2,wall,roof)
    }
    private func neighbour(_ p:P)->(wall:Int,roof:Int)? {
        guard let near=recorded.min(by:{length_squared($0.at-p)<length_squared($1.at-p)}),length(near.at-p)<32 else {return nil}
        return (near.wall,near.roof)
    }
    let doorAudit=CommandLine.arguments.contains("--test") ? DoorAudit():nil

    // Inferred openings share a single level along the wall. Use the actual
    // door bay (off-centre on even counts), not the building centroid.
    func threshold(_ mid:P,_ u:P,_ n:P,_ ground:Double)->ClosedRange<Double> {
        var low=Double.infinity, high = -Double.infinity
        for x in [-0.635,-0.3175,0,0.3175,0.635] {
            for z in [0.035,0.16,0.28] {
                let p=mid+u*x+n*z
                // The walking fallback includes 5 cm of clearance over
                // grass. Only a drawn street layer raises the visible ground.
                let (rise,material)=streetLayer(p)
                let y=survey.height(p)+(material == nil ? 0:rise)-ground
                low=min(low,y)
                high=max(high,y)
            }
        }
        return low...high
    }
    var porchFloors=[PKey:[([P],Double)]]()
    var wallPlans=[Int:[P]]()
    var homeFaces=[Int:[HomeFace]]()
    var tiles=[SIMD2<Int>:Batch]()
    var refuges=[Refuge]()
    /// Every place where the kerb drops: the islands and the wider crossings.
    var ramps=[Refuge]()
    var miniSigns=[MiniSign]()
    var swanDetails=[CornerPart]()
    var swanExit:Swan.Landing?
    var groundLayers=[PKey:[([P],Double,SurfaceKind)]]()
    var streetGrid=[PKey:[([P],Double,SurfaceKind)]]()
    var merchandise=[PKey:Batch](), shelfFronts=[PKey:Batch]()
    var joinery=[PKey:Batch]()
    /// Narrow trim on the rebuilt streets, in 64 m cells that are hidden beyond 150 m.
    var trim=[PKey:Batch]()
    var grid=[SIMD2<Int>:[Building]]()
    var triangles=0
    var audibleCrowns=[(P,Double)]()
    var trunks=[PKey:[(P,Double)]]()
    var parkEdges=[PKey:[ParkBarrier]]()
    var cabinParts=[CornerPart](), endParts=[CornerPart]()
    var loadingParts=[CornerPart](), terraceParts=[CornerPart](), parkFronts=[CornerPart](), collegeFronts=[CornerPart]()
    var crossingParts=[CornerPart]()
    var keysParts=[CornerPart]()
    var courtParts=[CornerPart]()
    var westgateParts=[CornerPart]()
    var leaTerraceParts=[CornerPart]()
    var swanLaneParts=[CornerPart]()
    var sharmanParts=[CornerPart]()
    var mercianParts=[CornerPart]()
    var burgageParts=[CornerPart]()
    var moatsParts=[CornerPart]()
    var michaelisParts=[CornerPart]()
    var grainParts=[CornerPart]()
    var wellingtonParts=[CornerPart]()
    var corbettsParts=[CornerPart]()
    var alleyParts=[CornerPart]()
    var seymourParts=[CornerPart]()
    var lodgeParts=[CornerPart]()
    var officeParts=[CornerPart](), oxfordParts=[CornerPart](), summerParts=[CornerPart](), windmillParts=[CornerPart]()
    var grocerBracket:CornerPart?
    var solarArrays=[SolarArray](), solarMissing=[(P,Bool)]()
    var cycleParts=[CyclePart]()
    var cycleCeiling = -Double.infinity
    var parkShell=[PKey:[(V,V,V,SurfaceKind)]]()
    var obstacles=[(P,Double)]()
    func tile(_ p:P)->Batch {
        let k=SIMD2<Int>(floor(p/90))
        if let m=tiles[k] {return m}
        let m=Batch(); m.central = (-1...0).contains(k.x) && (-1...0).contains(k.y); tiles[k]=m; return m
    }
    func clear(_ p:P)->Bool {
        if !inside(p,town.boundary) || SouthernWorks.contains(p) {return false}
        if Wetlands.blocks(p) || Allotments.blocks(p) {return false}
        if Rail.near(p) && Rail.inChannel(p) {return false}
        for edge in parkEdges[PKey(floor(p/20))] ?? [] where edge.blocks(p) {return false}
        for (c,r) in churchCover[PKey(floor(p/20))] ?? [] where distance_squared(p,c)<r*r {return false}
        for (c,r) in trunks[PKey(floor(p/20))] ?? [] where distance_squared(p,c)<r*r {return false}
        for car in vehicles.index[PKey(floor(p/20))] ?? [] where car.blocks(p) {return false}
        for i in vehicles.kerbIndex[PKey(floor(p/20))] ?? [] where vehicles.kerb[i].blocks(p) {return false}
        for (c,r) in obstacles where r>0 && distance(p,c)<r+0.32 {return false}
        func blocked(_ plan:[P])->Bool {
            if inside(p,plan) {return true}
            for (a,c) in edges(plan){
                let d=c-a
                let t=max(0,min(1,dot(p-a,d)/max(0.0001,dot(d,d))))
                if distance_squared(p,a+t*d)<0.12 {return true}
            }
            return false
        }
        if distance_squared(p,LeaTerrace.at(5,26))<1024 && LeaTerrace.porches.contains(where:blocked) {return false}
        if distance_squared(p,Barns.centre)<1600 && barnBarriers.contains(where:blocked) {return false}
        if distance_squared(p,ChurchCorner.a)<4900 && cornerBarriers.contains(where:blocked) {return false}
        for b in grid[SIMD2<Int>(floor(p/20))] ?? [] {
            if b.id==ChurchCorner.stand {continue}
            if let home=homes[b.id], let wing=home.wing, blocked(wing.plan(home)) {return false}
            if let home=homes[b.id], home.garageRun != nil,
               let i=Cromwell.ids.firstIndex(of:b.id), blocked(Cromwell.plan(home,i)) {return false}
            if let drive=drivePlans[b.id] {
                if drive.solids.contains(where:blocked) {return false}
                continue
            }
            let plan:[P]
            switch b.id {
            case Bazaar.jewels,Bazaar.agent:plan=bazaarPlans[b.id] ?? b.points
            case Swan.hotel,Swan.rear:
                if swanPlans[b.id]!.contains(where:blocked) {return false}
                continue
            case Greyhound.id:
                if greyhoundPlans.contains(where:blocked) {return false}
                continue
            case BookRow.books,BookRow.coral:plan=BookRow.recess(b)
            case Deli.id:plan=Deli.walkPlan(b)
            case Mend.id:plan=Mend.plan(b)
            case Bank.id:plan=bankPlan
            case StMary.id:plan=churchPlan
            case BellLane.jetty:plan=jettyPlan
            case BellLane.bay:plan=bayPlan
            default:plan=wallPlans[b.id] ?? b.points
            }
            if blocked(plan) {return false}
        }
        return true
    }
    var churchCover=[PKey:[(P,Double)]]()
    var churchPlan=[P]()
    var churchShell=[(V,V,V)]()
    var museumApproach:MuseumApproach?
    var thatchShell=[(V,V,V,SurfaceKind)]()
    var museumShell=[(V,V,V,SurfaceKind)]()
    var hallDetails=[CornerPart]()
    var hallShell=[(V,V,V)]()
    var jettyPlan=[P](), bayPlan=[P]()
    var bazaarPlans=[Int:[P]]()
    var bazaarShell=[Int:[(V,V,V,SurfaceKind)]]()
    var eastStacks=[(V,V,V)]()
    var courtDetails=[CornerPart]()
    var greyhoundShell=[(V,V,V)]()
    var drivePlans=[Int:DrivePlan](), driveShell=[Int:[(V,V,V)]]()
    var swanPlans=[Int:[[P]]](), swanShell=[Int:[(V,V,V)]]()
    var greyhoundPlans=[[P]]()
    var bellShell=[Int:[(V,V,V)]]()
    var bankPlan=[P]()
    var bankDetails=[CornerPart]()
    var rowShell=[(V,V,V,SurfaceKind)]()
    var barnParts=[CornerPart](), barnBarriers=[[P]]()
    var cornerParts=[CornerPart](), cornerBarriers=[[P]]()
    var bellsShell=[(V,V,V,SurfaceKind)]()
    var bakeryParts=[CornerPart]()
    var birdShell=[(V,V,V,SurfaceKind)]()
    var horseShell=[(V,V,V,SurfaceKind)]()
    var bookRowShell=[Int:[(V,V,V,SurfaceKind)]]()
    var deliShell=[(V,V,V,SurfaceKind)]()
    var charityShell=[(V,V,V,SurfaceKind)]()
    var mendShell=[(V,V,V,SurfaceKind)]()
    var petShell=[CornerPart]()
    var leisureShell=[(V,V,V,SurfaceKind)]()
    var shotBounds=[Int:ShotBounds]()
    var schoolShell=[Int:[(V,V,V,SurfaceKind)]](), schoolBounds=[Int:ShotBounds]()
    var bankShell=[(V,V,V)]()
    var cover=[PKey:[Cover]]()
    var treeShells=[PKey:[TreeShell]]()
    init(url:URL) throws {
        garages=try JSONDecoder().decode([Int:Garage].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("garages.json")))
        var mapped=try JSONDecoder().decode(Town.self,from:Data(contentsOf:url))
        gardenReturns=try JSONDecoder().decode([GardenReturn].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("gardens.json")))
        let boarding=try JSONDecoder().decode([BusStop].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("stops.json")))
        driveCars=try JSONDecoder().decode([DriveCar].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("drive_cars.json")))
        kerbSites=try JSONDecoder().decode([KerbCar.Site].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("kerb_cars.json")))
        streetLights=try JSONDecoder().decode([StreetLight].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("lamps.json")))
        busStops=boarding
        let clinic=boarding.first{$0.clinic}!
        let screen=(-8...14).filter{!(-4 ... -2).contains($0)}.map { i in
            let p=clinic.at(Double(i)*0.81+0.83,2.81)
            return Verge([p.x,p.y,1.67+0.04*sin(Double(i)),0.53,clinic.u.x,clinic.u.y])
        }
        woodland=try JSONDecoder().decode([SIMD4<Double>].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("woodland.json")))
        var localSurvey=try JSONDecoder().decode(Survey.self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("survey.json")))
        Home.approaches=try JSONDecoder().decode([Int:[[Double]]].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("approaches.json")))
        var fronts=try JSONDecoder().decode([Int:Home].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("homes.json"))).filter{!LeaTerrace.replaced.contains($0.key) && !Sharman.replaced.contains($0.key)}
        Priestend.clear(&fronts)
        for site in Outer.local.sites {fronts[site.building.id]=site.home}
        try Annexes.load(url.deletingLastPathComponent(),&fronts)
        YouensDrive.clear(&fronts)
        ChinnorBridge.clear(&fronts)
        SouthEstate.clear(&fronts)
        MoreStreets.clear(&fronts)
        homes=fronts
        var fitted=try JSONDecoder().decode([Int:Roof].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("roofs.json")))
        Annexes.fit(&mapped,&fitted,&localSurvey)
        try Wings.fit(url.deletingLastPathComponent(),&fitted)
        BertieCourt.fit(&localSurvey,&fitted)
        try Crescent.fit(url,&mapped,&fitted,&localSurvey)
        ParkStreet.fit(&mapped,&fitted,&localSurvey)
        College.fit(&mapped,&fitted)
        Lodges.fit(&mapped,&fitted)
        Seymour.fit(&mapped,&fitted)
        GasAlley.fit(&mapped,&fitted,&localSurvey)
        CrossKeys.fit(&mapped,&fitted)
        ParkCourt.fit(&mapped,&fitted,&localSurvey)
        Westgate.fit(&mapped,&fitted)
        LeaTerrace.fit(&mapped,&fitted,&localSurvey)
        SwanLane.fit(&mapped,&fitted,&localSurvey)
        Sharman.fit(&mapped,&fitted,&localSurvey)
        Mercian.fit(&mapped,&fitted,&localSurvey)
        Burgage.fit(&mapped,&fitted,&localSurvey)
        Moats.fit(&mapped,&fitted)
        Michaelis.fit(&mapped,&fitted,&localSurvey)
        GrainStore.fit(&mapped,&fitted)
        Wellington.fit(&mapped,&fitted,localSurvey)
        Corbetts.fit(&mapped,&fitted,&localSurvey)
        WenmanRoad.plant(mapped,&localSurvey)
        ChinnorBridge.fit(&localSurvey)
        SouthEstate.fit(&localSurvey)
        MoreStreets.fit(&localSurvey)
        Oxford.fit(&mapped,&fitted)
        Priestend.fit(&localSurvey)
        Summersbee.fit(&mapped,&fitted)
        Windmill.fit(&localSurvey,&fitted)
        let parkHedges=try JSONDecoder().decode([[Double]].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("park_hedges.json"))).map(Verge.init)
        try Frontages.load(url.deletingLastPathComponent(),mapped.roads)
        try GardenWalls.load(url.deletingLastPathComponent())
        try DoorPaths.load(url.deletingLastPathComponent())
        try Trunks.load(url.deletingLastPathComponent())
        try Furniture.load(url.deletingLastPathComponent())
        try Steps.load(url.deletingLastPathComponent())
        try Outbuilding.load(url.deletingLastPathComponent())
        try SplitBlocks.load(url.deletingLastPathComponent())
        try BlockDoors.load(url.deletingLastPathComponent())
        try Works.load(url.deletingLastPathComponent())
        try LeaDormers.load(url.deletingLastPathComponent())
        try Areas.load(url.deletingLastPathComponent())
        Areas.extend(Annexes.local)
        let roadside=try JSONDecoder().decode([[Double]].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("roadside.json"))).map(Verge.init)
        verges=try JSONDecoder().decode([[Double]].self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("verges.json"))).map(Verge.init)+ElmsPark.hedges(parkHedges)+TownHedges.plants+ChinnorBridge.beds+roadside+Outer.local.hedge.map(Verge.init)+BertieCourt.hedge+screen+Crescent.gardens(mapped)+College.gardens+Oxford.planting+Windmill.beds+Seymour.beds+GasAlley.shrubs+ParkCourt.beds+Westgate.beds+Corbetts.beds+GrainStore.beds+Michaelis.beds+Moats.beds+Burgage.beds+Mercian.beds+SwanLane.beds+Sharman.beds+LeaTerrace.beds+JohnHampden.beds+StJosephs.beds+Allotments.local.hedge.map(Verge.init)+Frontages.local.planting+Bertie.planting(localSurvey)
        ChurchMeadow.clear(&localSurvey)
        survey=localSurvey
        for office in Office.blocks {office.fit(&mapped,&fitted,survey)}
        HighStreet.fit(&mapped,&fitted)
        Cooperative.fit(&mapped,&fitted)
        EastRow.fit(mapped,&fitted,survey)
        SwanRow.fit(mapped,&fitted,survey)
        UpperRow.fit(mapped,&fitted,survey)
        UpperNorth.fit(mapped,&fitted,survey)
        Bazaar.fit(mapped,&fitted,survey)
        BellsRow.fit(&mapped,&fitted,survey)
        Barns.fit(&mapped,&fitted,survey)
        ChurchCorner.fit(&fitted,survey)
        SixBells.fit(mapped,&fitted,survey)
        BookRow.fit(mapped,&fitted,survey)
        Deli.fit(mapped,&fitted,survey)
        Nightingale.fit(mapped,&fitted,survey)
        Bakery.fit(mapped,&fitted,survey)
        Birdcage.fit(mapped,&fitted,survey)
        BlackHorse.fit(mapped,&fitted,survey)
        let mend=mapped.buildings.first{$0.id==Mend.id}!
        let previous=fitted[Mend.id]!
        fitted[Mend.id]=previous.fitting(mend.points,Mend.left,Mend.right,previous.base,
            [P(0,5.84),P(3.55,8.24),P(6.48,5.64),P(8.5,0)],survey)
        Bertie.fit(&mapped,&fitted,survey)
        SouthernWorks.fit(&mapped,&fitted)
        Leisure.fit(&mapped,&fitted,survey)
        School.fit(&mapped,&fitted)
        Outer.fit(&mapped,&fitted)
        LocalStreets.add(&mapped)
        TownTones.start(mapped)
        town=mapped
        perimeter=TownEdge(mapped)
        // The survey resolves the rear ranges. Replace the first few metres
        // with the photographed cross-gables and use the same roof for impacts.
        for b in town.buildings where b.id==BellLane.jetty || b.id==BellLane.bay {
            let (i,j)=BellLane.faces[b.id]!, roof=fitted[b.id]!
            let u=normalize(b.points[j]-b.points[i]), n=P(-u.y,u.x)
            let vertices=roof.vertices.map { v -> V in
                let setback=dot(b.points[i]-P(v.x,v.y),n)
                return V(v.x,v.y,v.z*min(1,max(0,(setback-3.5)/2.5)))
            }
            fitted[b.id]=Roof(kind:roof.kind,base:roof.base,vertices:vertices,faces:roof.faces,edges:roof.edges)
        }
        // The fitted rear ridge used to emerge through the bank's front
        // slope. Drop only the three street-edge vertices under that pitch.
        let bank=fitted[Bank.id]!
        let covered=bank.vertices.map { pt -> V in
            abs(dot(P(pt.x,pt.y)-Bank.centre,Bank.n))<0.001 ? V(pt.x,pt.y,0):pt
        }
        fitted[Bank.id]=Roof(kind:bank.kind,base:bank.base,vertices:covered,faces:bank.faces,edges:bank.edges)
        LocalStreets.fit(&fitted,town.buildings+survey.buildings)
        roofs=fitted
        sunlight.mirror.owner=self
        glazing.mirror=sunlight.mirror
        windows.mirror=sunlight.mirror
        precondition(survey.elevation.count==311*225)
        let root=scene.rootNode
        scene.background.contents=NSImage(contentsOf:url.deletingLastPathComponent().appendingPathComponent(Daylight.panorama))!
        scene.fogColor=color(Daylight.late ? 0xb9c8d6:0xc8d7dc); scene.fogStartDistance=90; scene.fogEndDistance=Self.fogEnd
        scene.fogDensityExponent=2
        let sun=SCNNode(); sun.light=SCNLight(); sun.light!.type = .directional
        let ray=Sunlight.ray
        sun.eulerAngles=sc(V(-atan2(1,length(ray)),atan2(-ray.x,-ray.y),0))
        sun.light!.intensity=Daylight.late ? 1450:1120
        sun.light!.color=color(Daylight.late ? 0xffd9a6:0xffebcc)
        root.addChildNode(sun)
        let sky=SCNNode(); sky.light=SCNLight(); sky.light!.type = .ambient
        sky.light!.color=color(0xdce9ff); sky.light!.intensity=Daylight.late ? 410:500; root.addChildNode(sky)
        let buildings=town.buildings+survey.buildings+highStreetInfill()
        turf.begin(town,canopySamples+woodland+Fringe.scrub+verges.map(\.shade),buildings)
        terrain()
        outskirts()
        watercourses()
        phoenixBridge()
        roadBridge(.chinnor)
        let bridge=RoadBridge.parkRoad
        roadBridge(bridge)
        for x in [-3.21,-3.04,3.04,3.21] {
            ribbon(bridge.at(x,bridge.north),bridge.at(x,bridge.south),0.091,0.058,0xd4b85d,road:true)
        }
        chinnorStairs()
        // Approximate central paved envelope pending measured kerb lines.
        ribbon(P(-146,-132),P(85,99),53,0.012,0xb7afa4)
        for road in town.roads where road.width<3.5 && road.grass != true && road.pavedPath==nil && road.parkWalk==nil {
            for (a,b) in zip(road.points,road.points.dropFirst()) where distance(a,b)>0.05 {
                if a==ParkingArea.crossing.first && b==ParkingArea.crossing.last {
                    let route=ParkingArea.crossing
                    for (start,end) in zip(route,route.dropFirst()) {
                        let extensionVector=normalize(end-start)*0.55
                        groundStrip(start-extensionVector,end+extensionVector,road.width,0.04,0x9b9589)
                    }
                    continue
                }
                if a==Chinnor.street && b==Chinnor.turn {
                    groundStrip(Chinnor.upper.point(8.7),Chinnor.upper.point(9.75),1.8,0.04,0x9b9589)
                    continue
                }
                if a==Chinnor.turn && b==Chinnor.foot {
                    groundStrip(Chinnor.lower.point(9.7),b,1.8,0.04,0x9b9589)
                    continue
                }
                // Stone paving already fills the rear passage. Extending
                // this path 40 cm outside it overlaps the joined footway.
                if a==Swan.route[6] && b==Swan.route[5] {continue}
                if a==Watkins.a && b==Watkins.b {continue}
                if a==Rail.west && (b==Rail.east || b==Rail.foot) {continue}
                if road.width<2 && length(a)<110 && abs(a.x-a.y)<46 {continue}
                let u=normalize(b-a)
                groundStrip(a-u*0.4,b+u*0.4,road.width,0.04,road.width>2 ? 0x505054:0x9b9589)
            }
        }
        let pavingURL=url.deletingLastPathComponent().appendingPathComponent("paving.json")
        let streetsURL=url.deletingLastPathComponent().appendingPathComponent("streets.json")
        let network=try JSONDecoder().decode(Streets.self,from:Data(contentsOf:streetsURL))
        drivePlans=network.passages
        drivePlans[Westgate.first+1]=Westgate.passage(mapped)
        drivePlans[ParkCourt.first+ParkCourt.passage]=ParkCourt.drive(mapped)
        Priestend.widen(&drivePlans)
        refuges=network.refuges
        ramps=refuges+Furniture.ramps
        marketSurfaces(try JSONDecoder().decode(Paving.self,from:Data(contentsOf:pavingURL)))
        streets(EastLanes.open(network))
        courtFurniture()
        parkStreetPaving()
        collegePaths()
        unionCourt()
        seymourPaving()
        gasAlleyApproach()
        keysForecourt()
        courtPaving()
        westgateGarden()
        leaTerraceGround()
        swanLaneGround()
        sharmanGround()
        leisureGround()
        mercianGround()
        burgageGround()
        upperRowPaving()
        upperNorthPaving()
        moatsGarden()
        michaelisPath()
        grainYard()
        wellingtonStreet()
        corbettsGround()
        oxfordCourt()
        pearcePaths()
        summerGarden()
        windmillApproach()
        churchPavement(network)
        TownTones.keep=true;_=LocalStreets.sorting(self) {LocalStreets.ground(self);return true};TownTones.keep=false
        Wenman.local.draw(self)
        // The entire street must be indexed before choosing shop windows.
        // Inferred gap buildings appear after the surveyed walls in the list.
        for b in buildings {indexFootprint(b)}
        for b in buildings {build(b)}
        solarRoofs(buildings)
        frontages(buildings)
        elmsPark()
        playingFields()
        recreationGround()
        southernWorks()
        playSpots()
        gardenWalls()
        footpathSteps()
        pearceGarden()
        churchMeadow()
        hampdenCourts()
        lowerSchoolYards()
        upperSchoolYards()
        johnHampdenYards()
        barleyHillYards()
        allotments()
        outbuildings()
        splitDrives()
        blockAprons()
        worksYards()
        stAndrewsCourt()
        rowDrives()
        streetFurniture()
        doorPaths()
        overheadLines()
        vegetation()
        parking()
        businessPark()
        additionalParking()
        upperHighParking()
        churchParking()
        bertieCourt()
        indexGroundLayers(network)
        for car in driveCars {car.install(self)}
        for bay in Bertie.parked {
            let x=Bertie.stalls(bay.unit-9)[bay.slot]+1.275
            parkedCar(Bertie.at(x,4.6),bay.outward ? Bertie.n:-Bertie.n,bay.paint)
        }
        TownFurniture.place(self)
        LocalStreets.retire(self)
        LocalStreets.unpark(self)
        kerbCars()
        furniture()
        cornmarketCrossing()
        BankPavement.install(self)
        for r in refuges {crossingIsland(r)}
        miniSigns=network.miniSigns
        for sign in miniSigns {sign.install(self)}
        turf.finish()
        triangles+=sunlight.flags.triangles
        let light=Batch.Finish(contactMap(),sunlight,turf), shade=Batch.Finish(woodlandLight(),sunlight,turf)
        let whole=CommandLine.arguments.contains("--one-shader")
        if !CommandLine.arguments.contains("--bake-glass") && !CommandLine.arguments.contains("--bake-homes") {
            triangles+=turf.install(scene,survey,sunlight)+Life.install(scene,self)
        }
        for (key,m) in tiles where !m.vert.isEmpty {
            triangles+=m.vert.count/3
            for label in m.labels {root.addChildNode(label)}
            // Extra draws only pay for themselves in and around the centre.
            let near=m.central || max(abs(key.x),abs(key.y))<=4 && m.vert.count>60_000
            for (part,vertices) in near && !whole ? Batch.parts(m.vert):[(.other,m.vert)] {
                let g=StaticMesh.geometry(vertices,sunlight:sunlight,preserveFaces:m.central)
                g.materials=[(m.central ? light:shade).materials[part]!]
                let node=SCNNode(geometry:g)
                root.addChildNode(node)
                TileOrder.nodes.append((P(key)*90+45,node))
            }
            m.vert.removeAll()
        }
        for (key,batch) in trim {
            let g=StaticMesh.geometry(batch.vert,sunlight:sunlight,origin:v(P(key)*64+32,0))
            g.materials=[light.materials[.other]!]
            g.levelsOfDetail=[SCNLevelOfDetail(geometry:nil,worldSpaceDistance:190)]
            let node=SCNNode(geometry:g)
            node.position=sc(v(P(key)*64+32,0))
            node.castsShadow=false
            root.addChildNode(node)
            triangles+=batch.vert.count/3
        }
        trim.removeAll()
        for (key,batch) in joinery {
            // Town coordinates here would be shifted twice. Long strips may
            // leave the cell, but each triangle has a corner in or near it.
            if CommandLine.arguments.contains("--test") {
                precondition(stride(from:0,to:batch.vert.count,by:3).allSatisfy{i in batch.vert[i..<i+3].contains{max(abs($0.pos.x),abs($0.pos.z))<24}},"Joinery drawn outside its cell \(key)")
            }
            for (part,vertices) in whole ? [(.other,batch.vert)]:Batch.parts(batch.vert) {
                let g=StaticMesh.geometry(vertices,sunlight:sunlight,origin:v(P(key)*32+16,0))
                g.materials=[light.materials[part]!]
                g.levelsOfDetail=[SCNLevelOfDetail(geometry:nil,worldSpaceDistance:81)]
                let node=SCNNode(geometry:g)
                node.position=sc(v(P(key)*32+16,0))
                node.castsShadow=false
                root.addChildNode(node)
            }
            triangles+=batch.vert.count/3
            batch.vert.removeAll()
        }
        let fullStock=merchandise.values.reduce(0){$0+$1.vert.count}/3
        for (key,batch) in merchandise where !batch.vert.isEmpty {
            let g=StaticMesh.geometry(batch.vert)
            // At distance only the coloured front faces of the stock remain.
            // Keep the label colours and the depth of each row behind glass.
            let stock=SCNMaterial()
            stock.lightingModel = .lambert
            stock.isDoubleSided=true
            stock.shaderModifiers=[.surface:Front.packagePrint]
            stock.emission.contents=color(0x17130f)
            g.materials=[stock]
            let fronts=shelfFronts[key]!.vert
            precondition(!fronts.isEmpty && fronts.count*3<batch.vert.count)
            let distant=StaticMesh.geometry(fronts)
            distant.materials=[stock]
            g.levelsOfDetail=[SCNLevelOfDetail(geometry:distant,worldSpaceDistance:48),
                              SCNLevelOfDetail(geometry:nil,worldSpaceDistance:155)]
            let node=SCNNode(geometry:g)
            node.name="shelf stock"
            node.position=sc(v(P(key)*20+10,0))
            node.castsShadow=false
            root.addChildNode(node)
            triangles+=batch.vert.count/3
            batch.vert.removeAll()
        }
        print("Shop goods: \(fullStock) full triangles, \(shelfFronts.values.reduce(0){$0+$1.vert.count}/3) at distance")
        shelfFronts.removeAll()
        merchandise.removeAll()
        joinery.removeAll()
        indexLandmarks()
        tiles.removeAll()
        sunlight.bakeSky(survey)
        triangles+=try vehicles.install(scene,sunlight,url.deletingLastPathComponent().appendingPathComponent("Vehicles.jpg"))
        if CommandLine.arguments.contains("--bake-cars") {return}
        let waterURL=url.deletingLastPathComponent().appendingPathComponent("Water.jpg")
        if CommandLine.arguments.contains("--bake-water") {
            try water.bake(scene,sunlight)
            return
        }
        try water.install(scene,waterURL,sunlight)
        triangles+=water.triangles
        if CommandLine.arguments.contains("--bake-homes") {
            try residential.bake(scene,sunlight,columns:36,size:96,file:"Streetscape.jpg")
            try JSONEncoder().encode(residential.probes.map(\.name)).write(to:URL(fileURLWithPath:"Streetscape.json"),options:.atomic)
        } else if CommandLine.arguments.contains("--bake-glass") {
            try glazing.bake(scene,sunlight)
        } else {
            try glazing.install(scene,url.deletingLastPathComponent().appendingPathComponent("Reflections.jpg"))
            triangles+=glazing.paneCount*2
            let atlas=url.deletingLastPathComponent().appendingPathComponent("Streetscape.jpg")
            let manifest=try Data(contentsOf:atlas.deletingPathExtension().appendingPathExtension("json"))
            let names=try JSONDecoder().decode([String].self,from:manifest)
            precondition(names==residential.probes.map(\.name),"Rebuild the housing atlas with bash build.sh --bake-homes")
            try windows.install(scene,atlas,residential.probes.count)
            triangles+=windows.triangleCount
            StaticMesh.report()
        }
    }
    func wallHeight(_ b:Building)->Double {
        if CrossKeys.ranges.indices.contains(b.id-CrossKeys.first) {return b.height}
        if ParkCourt.ranges.indices.contains(b.id-ParkCourt.first) {return b.height}
        if Westgate.sections.indices.contains(b.id-Westgate.first) {return b.height}
        if LeaTerrace.runs.indices.contains(b.id-LeaTerrace.first) {return b.height}
        if b.id==SwanLane.east || SwanLane.runs.indices.contains(b.id-SwanLane.first) {return b.height}
        if Sharman.runs.indices.contains(b.id-Sharman.first) {return b.height}
        if Mercian.runs.indices.contains(b.id-Mercian.first) {return b.height}
        if Burgage.runs.indices.contains(b.id-Burgage.first) {return b.height}
        if Moats.plans.indices.contains(b.id-Moats.first) {return b.height}
        if Michaelis.ranges.indices.contains(b.id-Michaelis.first) {return b.height}
        if GrainStore.plans.indices.contains(b.id-GrainStore.first) {return b.height}
        if Wellington.rows.indices.contains(b.id-Wellington.first) {return b.height}
        if Corbetts.rows.indices.contains(b.id-Corbetts.first) {return b.height}
        if BookRow.ids.contains(b.id) || b.id==Deli.id || b.id==Nightingale.id || b.id==Bakery.id || b.id==Barns.id || ChurchCorner.houses.contains(b.id) || b.id==Birdcage.id || b.id==SixBells.id || b.id==BellsRow.id {return roofs[b.id]!.base}
        if Bazaar.contains(b.id) {return roofs[b.id]!.base}
        if b.id==EastRow.optician || SwanRow.shops[b.id] != nil || UpperRow.rows[b.id] != nil || UpperNorth.rows[b.id] != nil {return roofs[b.id]!.base}
        if Cooperative.contains(b.id) {return b.id==Cooperative.store ? 5.85:b.height}
        // The survey's single roof base cuts across the Swan's lower wings.
        if b.id==Swan.hotel {return Swan.eaves}
        if b.id==Swan.rear {return Swan.shopEaves}
        if b.id==BellLane.croft {return 4.38}
        if b.id==BellLane.jetty {return 5.21}
        if b.id==BellLane.bay {return 5.64}
        if b.id==Thatch.id {return 3.5}
        if b.id==1355446716 {return 5.32}
        if b.id==97558663 {return 8}
        if b.name=="Thame Town Hall" {return 8.4}
        let fallback=survey.roofs[b.id]?.x ?? b.height
        let height=roofs[b.id].flatMap{$0.kind=="estimated" ? nil:$0.base} ?? fallback
        return edges(b.points).contains{retailEdge($0.0,$0.1)} ? max(5.85,height):height
    }
    private func indexFootprint(_ b:Building) {
        var pts=b.points
        // Include the café menu, awnings and pub terrace in the ray grid.
        // Walking uses the separate entrance plan and furniture barriers.
        if b.id==Leisure.id {pts += [Leisure.at(3,-13),Leisure.at(21,-13)]}
        if b.id==Deli.id {pts += [Deli.at(0,2.1),Deli.at(8,2.1)]}
        if b.id==Birdcage.id {pts += [Birdcage.at(0,5.5),Birdcage.at(12,5.5)]}
        if let home=homes[b.id], let wing=home.wing {pts+=wing.plan(home)}
        let lo=SIMD2<Int>(floor((pts.reduce(pts[0],simd_min)-1)/20))
        let hi=SIMD2<Int>(floor((pts.reduce(pts[0],simd_max)+1)/20))
        for x in lo.x...hi.x {for y in lo.y...hi.y {grid[PKey(x,y),default:[]].append(b)}}
    }
    func build(_ b:Building){
        let pts=b.points
        let retail=edges(pts).contains{ retailEdge($0.0,$0.1) }
        let h=wallHeight(b)
        let center=pts.reduce(P.zero,+)/Double(pts.count)
        let m=tile(center)
        let ground=survey.height(center)
        m.offset=ground
        defer {m.offset=0}
        TownTones.keep=true;let drawn=LocalStreets.sorting(self) {LocalStreets.draw(b,self)};TownTones.keep=false
        // A street file can add to a building that is still drawn below.
        m.offset=ground
        if drawn {LocalStreets.drawn.insert(b.id);return}
        if b.id==Leisure.id {leisureCentre(m);return}
        var sides=edges(pts)
        if sides.reduce(0.0,{$0+$1.0.x*$1.1.y-$1.1.x*$1.0.y})>0 {sides=edges(Array(pts.reversed()))}
        if School.lookup[b.id] != nil {school(b,m);return}
        if ParkStreet.ranges.indices.contains(b.id-ParkStreet.first) {parkStreet(b,m);return}
        if Windmill.sections.indices.contains(b.id-Windmill.first) {windmillFlats(b,m);return}
        if Summersbee.wings.indices.contains(b.id-Summersbee.first) {pearceCourt(b,m);return}
        if Lodges.centres.indices.contains(b.id-Lodges.first) {entranceLodge(b,m);return}
        if Lodges.ranges.indices.contains(b.id-Lodges.first-2) {unionRange(b,m);return}
        if Seymour.ranges.indices.contains(b.id-Seymour.first) {seymour(b,m);return}
        if GasAlley.blocks.indices.contains(b.id-GasAlley.first) {eastStreetHomes(b,m);return}
        if CrossKeys.ranges.indices.contains(b.id-CrossKeys.first) {crossKeys(b,m);return}
        if ParkCourt.ranges.indices.contains(b.id-ParkCourt.first) {parkCourt(b,m);return}
        if Westgate.sections.indices.contains(b.id-Westgate.first) {westgate(b,m);return}
        if LeaTerrace.runs.indices.contains(b.id-LeaTerrace.first) {leaTerrace(b,m);return}
        if SwanLane.runs.indices.contains(b.id-SwanLane.first) {swanLane(b,m);return}
        if Sharman.runs.indices.contains(b.id-Sharman.first) {sharman(b,m);return}
        if Mercian.runs.indices.contains(b.id-Mercian.first) {mercian(b,m);return}
        if Burgage.runs.indices.contains(b.id-Burgage.first) {burgage(b,m);return}
        if Moats.plans.indices.contains(b.id-Moats.first) {moats(b,m);return}
        if Michaelis.ranges.indices.contains(b.id-Michaelis.first) {michaelis(b,m);return}
        if GrainStore.plans.indices.contains(b.id-GrainStore.first) {grainStore(b,m);return}
        if Wellington.rows.indices.contains(b.id-Wellington.first) {wellington(b,m);return}
        if Corbetts.rows.indices.contains(b.id-Corbetts.first) {corbetts(b,m);return}
        if b.id==Oxford.id {oxfordHouse(m);return}
        if College.blocks.indices.contains(b.id-College.first) {college(b,m);return}
        if b.id==Crescent.pavilion {gardenRoom(b,m,h);return}
        if b.name=="The Crescent" {crescent(b,m,h);return}
        if b.id==BertieCourt.cabin {entranceCabin(b,m,h);return}
        if b.id==SouthernWorks.scouts {scoutHall(b,m,h);return}
        if let plan=garages[b.id] {garage(plan,b,m,h);return}
        if b.id==Swan.hotel || b.id==Swan.rear {swan(b,m,h);return}
        if b.id==BellsRow.id {bellsRow(b,m,h);return}
        if b.id==Barns.id {barns(m,h);return}
        if b.id==ChurchCorner.stand {bandstand(m,center);return}
        if ChurchCorner.houses.contains(b.id) {churchCorner(b,m,h);return}
        if b.id==SixBells.id {sixBells(b,m,h);return}
        if BookRow.ids.contains(b.id) {bookRow(b,m,h);return}
        if b.id==Deli.id {deli(b,m,h);return}
        if b.id==Bakery.id {bakery(b,m,h);return}
        if b.id==Birdcage.id {birdcage(b,m,h);return}
        if b.id==BlackHorse.id {blackHorse(b,m,h);return}
        if b.id==Greyhound.id {greyhound(b,m,h);return}
        if b.id==Thatch.id {thatch(b,m);return}
        if b.id==1355446716 {museum(b,m);return}
        if b.id==StMary.id {
            churchPlan=b.points
            let c=StMary.porch
            churchPlan.insert(contentsOf:[StMary.point(c+1.14,14.6),StMary.point(c+1.14,14.1),
                StMary.point(c+0.73,14.1),StMary.point(c+0.73,10.2),StMary.point(c-1.13,10.2),
                StMary.point(c-1.13,14.6)],at:7)
            church(m);return
        }
        if b.name=="Thame Town Hall" {townHall(m);return}
        let factory=warehouse(b)
        let block=Office.blocks.first{$0.id==b.id}
        let office=block != nil
        let flats=[220455263,729714144,729714172,9610000009].contains(b.id)
        let home=homes[b.id]
        let peak=home==nil ? 0:roofs[b.id]?.vertices.map(\.z).max() ?? 0
        let pitchedHome=home != nil && roofs[b.id]?.pitchedHome==true
        let rowShop=SwanRow.shops[b.id], upperRow=UpperRow.rows[b.id], upperNorth=UpperNorth.rows[b.id]
        // Extensions share the colours of the building they adjoin.
        let origin=Annexes.parent[b.id] ?? b.host ?? SplitBlocks.host(b.id,homes)
        let like=home==nil && !office && !flats && !factory && !retail && b.name.isEmpty ? neighbour(b.points.reduce(P(0,0),+)/Double(b.points.count)):nil
        let brick=Works.wall(b.id) ?? (OldRows.contains(b.id) ? OldRows.wall(b.id):b.id==StAndrewsCourt.id ? StAndrewsCourt.brick:StockRoad.contains(b.id) ? StockRoad.brick(b.id,b.height):b.id==SwanLane.east ? 0x9d5740:MapleRoad.ids.contains(origin) && home==nil ? 0x9f5340:b.id==98168987 ? 0x9e503d:rowShop?.paint ?? upperRow?.paint ?? upperNorth?.paint ?? (home ?? homes[origin])?.brick(origin) ?? (office ? 0xe1c296:flats ? 0xd4b68b:factory ? 0x985a43:retail ? [0xeedbc0,0xe0d5bc,0xa05d40,0xc0ad90,0xeae3d5,0xa16a4d][origin%6] : like?.wall ?? [0xa9624b,0xc18765,0xeddcc0,0x9d5740,0xe1c4a4,0xb97861][origin%6]))
        let roof=Works.roof(b.id) ?? (Areas.colour(Areas.houses[origin]?.roof) ?? (OldRows.contains(b.id) ? OldRows.roof(b.id):b.id==StAndrewsCourt.id ? StAndrewsCourt.roof:StockRoad.contains(b.id) ? StockRoad.roof(b.id,b.height):Frontages.local.tiled.contains(origin) || MapleRoad.ids.contains(origin) ? 0x554847:b.id==SwanLane.east ? 0x514f50:(home ?? homes[origin])?.style=="cottage" ? 0x4e5056:office ? 0x494850:flats ? 0x494b51:factory ? (b.id==Bertie.north ? 0xb8bdbe:b.id==Bertie.south ? 0xb8bebe:0xb7bdbe):like?.roof ?? [0x554847,0x494850,0x854d3d][origin%3]))
        if (Arnold.side...Arnold.green).contains(b.id) {arnoldReturn(b,m,h,roof);return}
        if b.id==Broadwaters.gable {
            let model=roofs[b.id]!
            model.draw(m,h,roof,brick,customEaves:true)
            model.trim(Front(m,pts[1],pts[2]-pts[1]),h,roof,true)
        } else if b.id==Nightingale.id {
            roofs[b.id]!.draw(m,h,0x854d3d,0x9e503d)
        } else if b.id==Mend.id {
            roofs[b.id]!.draw(m,h,0x854d3d,0x9e503d)
        } else if Bazaar.contains(b.id) {
            let jewels=b.id==Bazaar.jewels
            roofs[b.id]!.draw(m,h,jewels ? 0x854d3d:0x514f57,jewels ? 0xe9e5d9:0x928678)
            bazaar(b,m,h)
        } else if let model=roofs[b.id] {model.draw(m,h,rowShop == nil ? upperRow?.tile ?? upperNorth?.tile ?? roof:0x854d3d,EastRow.ids.contains(b.id) ? EastRow.brick(b.id):brick,concealedFront:b.id==Bank.id,customEaves:pitchedHome)}
        else if HighStreet.shop(b.id) {streetRoof(b,h){a,c,d,t in m.tri(a,c,d,t)}}
        else if !Cooperative.contains(b.id) {infillRoof(pts,m,h,roof,brick)}
        if b.id==Wellington.neighbour {wellingtonWest(m)}
        if b.id==SwanLane.east {
            tileCourses(m,SwanLane.eastRoof,[0x514f50,0x535153,0x504e50,0x565354],edge:0x363437)
        }
        if b.id==158796971 {marketRoof(b,h){a,c,d,t in m.tri(a,c,d,t)}}
        if Cooperative.contains(b.id) {cooperative(b,m,ground,h)}
        let drive=drivePlans[b.id]
        if let drive {coveredDrives(drive,b,m,h,brick)}
        for (start,end) in sides {
            let a=drive?.trim(start,toward:end) ?? start
            let c=drive?.trim(end,toward:start) ?? end
            if let shop=rowShop, (a==shop.a && c==shop.b) || (a==shop.b && c==shop.a) {
                m.wall(a,c,-0.65,h,brick)
                swanFront(shop,m)
                m.offset=ground
                continue
            }
            if let upperNorth, let part=UpperNorth.segment(b.id,a,c) {
                m.wall(a,c,-0.65,h,brick)
                upperNorthFront(upperNorth,part,m,ground)
                m.offset=ground
                continue
            }
            if let upperRow, UpperRow.contains(upperRow,a,c) {
                m.wall(a,c,-0.65,h,brick)
                if [a,c].contains(upperRow.a) {
                    upperRowFront(upperRow,m,ground)
                    m.offset=ground
                }
                continue
            }
            if upperRow?.style == .nags && [P(97.38,130.36),P(97.8,129.72),P(99.66,127.43)].contains(a) && [P(97.38,130.36),P(97.8,129.72),P(99.66,127.43)].contains(c) {
                m.wall(a,c,-0.65,h,brick)
                upperRowTimbers(a,c,m,h)
                continue
            }
            if Cooperative.contains(b.id) {
                let store=b.id==Cooperative.store
                if a==pts[store ? 6:3] {continue}
                if !store || a==pts[5] || a==pts[7] {
                    m.wall(a,c,-0.6,h,0xa45a3d)
                    continue
                }
            }
            if Bazaar.isFront(b,a,c) {continue}
            let len=distance(a,c)
            if len<0.1 {continue}
            let u=(c-a)/len, n=P(-u.y,u.x)
            if (b.id==Arnold.middle || b.id==Arnold.east || b.id==Arnold.west) && a==pts[3] {
                m.wall(a,c,-0.5,h,brick)
                continue
            }
            if b.id==Arnold.west && a==pts[2] {
                m.wall(a,c,-0.5,h,brick)
                for x in [1.73,5.19] {
                    let f=Front(m,a+u*x,u)
                    _=f.opening(3.35,4.67,false,b.id,false,nil)
                    if x>4 {_=f.opening(0.86,2.24,false,b.id,false,nil)}
                }
                continue
            }
            if b.id==Broadwaters.flat || b.id==Broadwaters.gable || (b.id==Broadwaters.house && a==pts[3]) {
                Broadwaters.garden(b,m,a,c,h,brick)
                continue
            }
            if b.id==98168987 && (a==pts[1] || a==pts[5]) && n.y < -0.98 {
                m.wall(a,c,-0.5,h,brick)
                clinicFront(Front(m,(a+c)/2,u),len)
                continue
            }
            if b.id==Nightingale.id && a==Nightingale.left && c==Nightingale.right {
                charityFront(m)
                continue
            }
            if b.id==Mend.id && a==Mend.left && c==Mend.right {
                mendFront(m,h)
                continue
            }
            if b.id==Bank.id && a==Bank.left && c==Bank.right {
                bankFront(m,b)
                continue
            }
            // The common wall beside the carriage arch has no exterior
            // windows. Generated frames here would pierce the passage.
            if (a==Bank.right && c==Bank.party) || (a==Bank.party && c==Bank.right) {
                m.wall(a,c,-0.6,h,brick)
                continue
            }
            if b.id==9000000824 {
                m.wall(a,c,-0.62,h,0xe6dcc6)
                continue
            }
            if bellFront(b,m,a,c,h) {continue}
            // No. 23 and the passage share this party wall. A generated
            // projecting window here would cut through the passage lining.
            if b.id==BellLane.house && [b.points[3],b.points[4],b.points[5]].contains(a)
                && [b.points[3],b.points[4],b.points[5]].contains(c) {
                m.wall(a,c,-0.5,h,0xe6dac4)
                continue
            }
            let covered=Annexes.cover(b,a,c,self)
            if covered != nil && Annexes.parent[b.id] != nil {
                m.wall(a,c,-0.5,h,brick)
                continue
            }
            let storefront = !factory && retailEdge(a,c) && shopApproach((a+c)/2,n)
            if EastRow.ids.contains(b.id) && dot(n,EastRow.n)>0.99999 {
                eastFront(b,Front(m,(a+c)/2,u),len,h,ground)
                continue
            }
            if HighStreet.shop(b.id) && dot(n,HighStreet.n)>0.99999 {
                highStreetFront(b,Front(m,(a+c)/2,u),len,h)
                continue
            }
            let bottom=min(-0.2,min(survey.height(a),survey.height(c))-ground-0.15)
            if let home, home.a==a && home.b==c {
                residentialFront(home,b,m,h,ground,bottom,roof)
                builtHomes+=home.runs.count
                continue
            }
            m.wall(a,c,storefront ? survey.height((a+c)/2)-ground+2.6:bottom,h,brick)
            if StockRoad.contains(b.id) && home==nil {stockWall(b,Front(m,(a+c)/2,u),len,h,ground)}
            if b.id==OldRows.first+12 && len<4.5 && dot(n,P(-0.284,0.959))>0.9 {
                oldHouseFront(Front(m,(a+c)/2,u),h,ground)
                continue
            }
            if blockWall(b,Front(m,(a+c)/2,u),len,h,ground) {continue}
            if splitWall(b,Front(m,(a+c)/2,u),len,h,ground) {continue}
            if [22,24,26].contains(b.id-OldRows.first) {
                rowGarage(b,Front(m,(a+c)/2,u),len,ground)
                m.wall(a+n*0.09,c+n*0.09,h-0.19,h+0.05,0x423833)
                continue
            }
            if b.id==StAndrewsCourt.id {stAndrewsWall(b,Front(m,(a+c)/2,u),len,h,ground);continue}
            if HighStreet.shop(b.id) && b.id != HighStreet.grocer {continue}
            if let block {officeWall(block,Front(m,(a+c)/2,u),len,h); continue}
            if let home,home.marston==true {
                marstonWall(home,b.id,Front(m,(a+c)/2,u),len,h)
                continue
            }
            if let unit=Works.units[b.id] {worksWall(b,unit,Front(m,(a+c)/2,u),len,h,ground);continue}
            if factory {
                factoryWall(b,Front(m,(a+c)/2,u),len,h,ground)
                continue
            }
            if storefront {
                let front=Front(m,(a+c)/2,u)
                if b.id==950078059 {petFront(front,len,h,ground);continue}
                shop(b,front,len,h,ground)
            }
            if !pitchedHome {m.wall(a+n*0.09,c+n*0.09,h-0.19,h+0.05,0x423833)}
            if len<2.1 || h<3 {continue}
            if let home,abs(dot(n,home.n))<0.5 {
                if covered != nil {continue}
                gableEnd(home,b,m,a,c,h,ground,peak)
                continue
            }
            if let home {
                let seen=len<61 && streetFacing((a+c)*0.5,n)
                let view=seen ? "street/\(b.id)/\(pts.firstIndex(of:start)!)":nil
                if rearWall(home,b,m,a,c,h,ground,peak,covered,view) {continue}
            }
            let count=max(1,Int(len/3.2))
            let floors=(b.id==SwanLane.east || b.id==Wellington.neighbour) ? 2:max(1,Int((h+0.4)/3))
            let centre=(a+c)*0.5
            let street=len<61 && streetFacing(centre,n)
            let entry=a+u*(len*(Double(count/2)+0.5)/Double(count))
            let grade=home==nil && !storefront ? threshold(entry,u,n,ground):nil
            // Leave room for the lintel and eaves. Where a slope leaves
            // too little headroom omit the obstructed opening.
            let shift=grade?.upperBound ?? 0
            // Redistribute storey spacing between the local foundation and
            // the surveyed eave instead of losing the top floor on a rise.
            var pitch=3.0
            if grade != nil && floors>1 {
                pitch=max(2.45,min(3-shift/Double(floors),(h-shift-2.81)/Double(floors-1)))
            }
            var capture:Int?
            for j in 0..<count {
                let mid=a+u*(len*(Double(j)+0.5)/Double(count))
                // Match the front's two-storey test at the local wall height.
                // Keep the lintel clear of the eaves on low residential wings.
                let base=home==nil ? 0:survey.height(mid)-ground+0.065
                let upper=home==nil ? nil:Home.upperWindow(base,h,peak)
                for f in 0..<max(floors,upper==nil ? 1:2) {
                    if storefront && f==0 {continue}
                    let door=home==nil && b.id != 9610000009 && Annexes.parent[b.id]==nil && f==0 && j==count/2
                    let level=f==1 ? upper:nil
                    let row=Double(f)*pitch+shift
                    let bottom=level?.lowerBound ?? (row+(door ? 0.06:0.84))
                    var top=level?.upperBound ?? (row+2.42)
                    if let covered,ground+bottom<covered+0.15 {continue}
                    if let grade {
                        // A low eave can accommodate a shorter sash but must
                        // never truncate the door leaf or its fanlight.
                        if !door {top=min(top,h-0.37)}
                        if top+0.37>h+1e-8 || top-bottom<0.92 || bottom<survey.height(mid)-ground-0.18 {continue}
                        if door {
                            doorAudit?.record(b,mid,n,ground+bottom,grade,survey)
                        }
                    }
                    let w=door ? 0.52:0.61
                    func panel(_ width:Double,_ offset:Double,_ low:Double,_ high:Double,_ tint:Int){
                        let p=mid+n*offset
                        m.wall(p-u*width,p+u*width,low,high,tint)
                    }
                    if street || length_squared(mid)<320*320 {
                        // The coarse silhouette remains in the terrain tile. Group
                        // reveals, joinery and hardware by local viewing distance.
                        let key=PKey(floor(mid/32))
                        if joinery[key]==nil {joinery[key]=Batch()}
                        let detail=joinery[key]!
                        detail.offset=ground
                        let facade=Front(detail,mid-(P(key)*32+16),u)
                        let seed=b.id+j
                        let span=facade.opening(bottom,top,door,seed,storefront,grade?.lowerBound)
                        if street && !door && top<11.5 {
                            if capture==nil {
                                let key="street/\(b.id)/\(pts.firstIndex(of:start)!)"
                                capture=residential.register(Front(m,centre,u),min(4.0,h*0.54),key)
                            }
                            let i=capture!
                            windows.add(residential.probes[i],i,Front(m,mid,u),0,span-0.086,
                                        bottom+0.019,top-0.045,seed+f*43,inset:0.042)
                        }
                        panel(span/2+0.066,0.012,bottom-0.045,top+0.086,0xd3cabb)
                        panel(span/2,0.017,bottom,top,door ? 0x263e39:0x344451)
                        continue
                    }
let frame=MapleRoad.ids.contains(origin) ? MapleRoad.timber:0xe9dfca
                                        panel(w+0.1,0.035,bottom-0.04,top+0.12,frame)
                    panel(w,0.06,bottom,top,door ? 0x23433e:0x344451)
                    if !door {
                        panel(0.026,0.085,bottom,top,frame)
                        if home != nil {
                            panel(w,0.09,top-0.39,top-0.34,frame)
                            panel(w+0.16,0.105,bottom-0.103,bottom+0.018,home != nil && frame==MapleRoad.timber ? frame:0xebe6d9)
                            panel(w+0.15,0.082,top+0.06,top+0.181,0x865640)
                        } else {panel(w,0.09,top-0.76,top-0.7,frame)}
                    }
                }
            }
        }
    }
}
typealias PKey = SIMD2<Int>
