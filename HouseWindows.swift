import SceneKit
import MetalKit
import simd

// Ground-floor shop displays use their own 128-slot ranges above the
// existing door glass range. The low seven bits retain the opening height.
enum WindowDisplay:Int {case home=0, reception=5, clothes, restaurant, chocolate, hall, property, fabrics, salon}

/// Opaque parallax panes keep the same building shell and depth tests as
/// the coarse glass. The street atlas is indexed in building traversal order.
final class HouseWindows {
    weak var mirror:DroneMirror?
    private var cells=[PKey:[Vertex]]()
    private(set) var count=0
    private(set) var triangleCount=0
    private(set) var historicCount=0
    private(set) var officeCount=0
    private(set) var doorCount=0
    func add(_ probe:Glazing.Probe,_ index:Int,_ f:Front,_ x:Double,_ w:Double,
             _ low:Double,_ high:Double,_ seed:Int, inset:Double?=nil, office:Bool=false, pub:Bool=false, door:Bool=false, display:WindowDisplay = .home, archRise:Double=0) {
        let centre=f.point(x,inset ?? 0.058)
        if !door {mirror?.add(v(centre,(low+high)*0.5+f.m.offset),f.n,w,high-low,index+128)}
        let key=PKey(floor(centre/48))
        let origin=v(P(key)*48+24,0)
        let u=v(f.u,0), n=SIMD3<Float>(v(f.n,0))
        // Extended slots carry the actual opening height in 5 cm increments.
        // Leave the original housing atlas variants and projection intact.
        var variant=Double(seed%113)
        if inset != nil {
            if display != .home {
                historicCount+=1
                variant+=113*128*Double(display.rawValue)
            } else if door {doorCount+=1; variant+=113*512}
            else if office {officeCount+=1; variant+=113*128} else {historicCount+=1; if pub {variant+=113*256}}
            variant+=113*((high-low)*20).rounded()
        }
        precondition(w>0 && w<3 && high>low)
        func vertex(_ s:Double,_ t:Double) {
            let p=v(centre,low+t*(high-low)+f.m.offset)+u*((s-0.5)*w)
            let delta=p-probe.centre
            let dx=dot(delta,u)
            precondition(abs(dx)<31.9 && abs(delta.y)<7.9)
            // Red/green carry aperture coordinates. Texcoords retain metres
            // relative to the probe as well as a per-window furnishing variant.
            let uv=P(Double(index)*64+32+dx,variant*16+8+delta.y)
            let aperture=SIMD3<Float>(Float(s),Float(t),Float(w/3))
            cells[key,default:[]].append(Vertex(pos:SIMD3<Float>(p-origin),normal:n,rgb:aperture,uv:SIMD2<Float>(uv)))
        }
        precondition(archRise>=0 && archRise<high-low)
        triangleCount+=2
        let spring=1-archRise/(high-low)
        vertex(0,0); vertex(1,0); vertex(1,spring)
        vertex(1,spring); vertex(0,spring); vertex(0,0)
        if archRise>0 {
            triangleCount+=32
            func head(_ i:Int) {
                let a=Double(i)*Double.pi/32
                vertex(0.5+0.5*cos(a),spring+(1-spring)*sin(a))
            }
            for i in 0..<32 {vertex(0.5,spring); head(i); head(i+1)}
        }
        count+=1
    }
    static func material(_ texture:MTLTexture,_ mirror:DroneMirror?=nil)->SCNMaterial {
        let material=SCNMaterial()
        material.lightingModel = .constant
        let atlas=SCNMaterialProperty(contents:texture)
        atlas.mipFilter = .linear
        material.setValue(atlas,forKey:"neighbourhood")
        if let mirror {material.setValue(SCNMaterialProperty(contents:mirror.texture),forKey:"droneGlass")}
        LiveMirror.attach(material)
        material.shaderModifiers=[.surface:Self.shader(mirror)]
        return material
    }
    func install(_ scene:SCNScene,_ url:URL,_ probes:Int) throws {
        let texture=try ReflectionAtlas.load(url)
        precondition(texture.width==108*96 && texture.height==((probes+35)/36)*96)
        let material=Self.material(texture,mirror)
        for (key,vertices) in cells {
            let g=StaticMesh.geometry(vertices,preserveFaces:true)
            g.materials=[material]
            g.levelsOfDetail=[SCNLevelOfDetail(geometry:nil,worldSpaceDistance:100)]
            let node=SCNNode(geometry:g)
            node.position=sc(v(P(key)*48+24,0))
            node.castsShadow=false
            scene.rootNode.addChildNode(node)
        }
        cells.removeAll()
    }
    static func shader(_ mirror:DroneMirror?)->String {"""
    #pragma arguments
    texture2d<float> neighbourhood;
    \(LiveMirror.arguments)
    \(mirror == nil ? "" : "texture2d<float> droneGlass;")
    #pragma declaration
    \(LiveMirror.declaration)
    #pragma body
    float2 packed=_surface.diffuseTexcoord;
    float index=floor(packed.x/64.0), variant=floor(packed.y/16.0);
    float2 offset=packed-float2(index*64.0+32.0,variant*16.0+8.0);
    float3 N=normalize((scn_frame.inverseViewTransform*float4(_surface.normal,0.0)).xyz);
    float3 V=normalize((scn_frame.inverseViewTransform*float4(_surface.position,0.0)).xyz);
    float3 T=float3(N.z,0,-N.x);
    float3 reflected=reflect(V,N);
    // Approximate translation against a plane across the road. Side cameras
    // use the same basis as the three shopfront captures.
    float3 ray=normalize(reflected*19.0+T*offset.x+float3(0,offset.y,0));
    float x=-dot(ray,T), z=dot(ray,N);
    float columns=36.0, tileSize=96.0, maxLevel=2.0;
    float2 tiles=float2(3.0*columns,float(neighbourhood.get_height())/tileSize);
    float dist=length(_surface.position);
    float lod=clamp(log2(max(1.0,dist/19.0)),0.0,maxLevel);
    \(ReflectionAtlas.streetUV)
    constexpr sampler filtering(coord::normalized,filter::linear,mip_filter::linear);
    float3 street=neighbourhood.sample(filtering,(cell+st)/tiles,level(lod)).rgb;
    street=mix(street,float3(0.30,0.49,0.73),smoothstep(0.88,1.28,screen.y));
    street=mix(street,float3(0.14,0.13,0.12),smoothstep(0.9,1.4,-screen.y));
    \(Daylight.glint("reflected",1.0))
    \(LiveMirror.sample("street","(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz","reflected","abs(dot(V,N))"))
    uint mirrorBase=128;
    float3 mirrorRay=reflected;
    \(mirror == nil ? "" : DroneMirror.sample)
    // Window space is in metres, with positive depth pointing into the room.
    float width=3.0*_surface.diffuse.b;
    float2 aperture=_surface.diffuse.rg;
    float heightSlot=floor(variant/113.0);
    variant-=heightSlot*113.0;
    float shopType=heightSlot>=640.0 ? floor(heightSlot/128.0):0.0;
    heightSlot-=shopType*128.0;
    bool doorGlass=heightSlot>=512.0;
    if (doorGlass) heightSlot-=512.0;
    bool pub=heightSlot>=256.0;
    if (pub) heightSlot-=256.0;
    bool office=heightSlot>=128.0;
    if (office) heightSlot-=128.0;
    float2 dimensions=float2(width,heightSlot>0.0 ? heightSlot*0.05:1.22);
    float2 point=(aperture-0.5)*dimensions;
    float facing=saturate(-dot(V,N));
    float2 slope=float2(dot(V,T),V.y)/max(0.06,facing);
    float seed=fract(variant*0.618034);
    float warm=fract(variant*0.392739);
    float2 halfRoom=float2(1.65+0.58*seed,1.26);
    float2 wallDist=(halfRoom-point*sign(slope))/max(abs(slope),float2(0.001));
    float depth=3.25+seed;
    float t=min(min(wallDist.x,wallDist.y),depth);
    float2 hit=point+t*slope;
    float3 plaster=mix(float3(0.068,0.077,0.082),float3(0.125,0.095,0.067),warm);
    float3 room=plaster*(0.78-0.106*t);
    if (t==wallDist.y) {
        room*=hit.y>0.0 ? 1.28:0.31;
        if (hit.y>0.0 && abs(hit.x)<0.035 && t<0.92) room*=0.63;
    } else {
        float along=t==depth ? hit.x:t-depth*0.58;
        float2 frame=abs(float2(along+seed-0.5,hit.y-0.19));
        if (frame.x<0.49 && frame.y<0.37) {
            room*=0.24;
            if (frame.x<0.44 && frame.y<0.32) room+=float3(0.035,0.029,0.021);
            if (frame.x<0.36 && frame.y<0.25) room*=0.46+0.17*cos(hit.y*23.0+sin(along*6.0));
        }
        if (hit.y < -0.46 && abs(along)<1.17) room*=0.30;
        if (hit.y>1.16) room*=1.33;
    }
    // A pendant sits forward of the far wall, so it moves relative to its frame.
    float2 pendant=point+slope*1.72-float2(seed-0.5,0.50);
    if (t>1.72 && warm>0.28) {
        if (abs(pendant.x)<0.011 && pendant.y>0.06) room*=0.21;
        if (abs(pendant.x)<0.185-0.39*pendant.y && abs(pendant.y)<0.135) {
            room=warm>0.78 ? float3(0.49,0.292,0.118):plaster*1.28;
            room*=1.0-0.38*smoothstep(0.05,0.2,abs(pendant.x));
        }
    }
    // The shallow reveal, folds and blinds travel at different rates.
    float2 beyond=point+slope*0.115;
    float2 clearance=dimensions*0.5-abs(beyond);
    float hem=0.052+width*(0.045+0.17*warm)+0.029*sin(beyond.y*4.2+seed*7.0);
    float fold=beyond.x*68.0+0.51*sin(4.0*beyond.y+seed*8.0);
    float detail=1.0-smoothstep(13.0,39.0,dist);
    float wave=0.72+detail*(0.19*sin(fold)+0.07*cos(2.0*fold));
    float3 fabric=mix(float3(0.076,0.094,0.101),float3(0.355,0.31,0.235),warm);
    if (shopType==9.0) {
        // Town Hall vertical blinds sit behind the sash. Fade their seams
        // before the projected spacing drops below two pixels.
        float slat=(point.x+0.21*slope.x)*11.5;
        float visibility=1.0-smoothstep(0.2,0.52,fwidth(slat));
        float seam=1.0-smoothstep(0.015,0.083,abs(fract(slat)-0.5));
        float3 cloth=heightSlot<48.0 ? float3(0.105,0.097,0.081):float3(0.052,0.068,0.082);
        room=cloth*(0.94+visibility*(0.18*fract(slat)-0.51*seam));
    } else if (shopType>0.0) {
        // Counter, display and backdrop sit at different depths behind
        // the glass. Use the same view ray as the wall and street image.
        float2 counter=point+slope*1.65;
        float2 stock=point+slope*0.52;
        room=float3(0.055,0.044,0.038)*(0.94-0.18*t);
        if (t>1.65 && counter.y< -0.22)
            room=counter.y> -0.28 ? float3(0.33,0.244,0.16):float3(0.078,0.049,0.033);
        if (shopType==5.0 && t>1.65) {
            room+=float3(0.067,0.078,0.076);
            if (counter.y>0.58 && abs(counter.y-0.72)<0.035) room+=0.21;
        }
        if (shopType==6.0 && t>0.52) {
            float rail=stock.x/0.49+seed;
            float dx=abs(fract(rail)-0.5);
            float dye=fract(floor(rail)*0.382+warm);
            float drop=0.42-stock.y;
            float hemline=0.91+0.34*dye;
            if (abs(stock.y-0.59)<0.016 || (dx<0.021 && drop> -0.17 && drop<0.08))
                room=float3(0.33,0.29,0.21);
            if (drop>0.0 && drop<hemline && dx<min(0.435,0.11+drop*2.7)) {
                float3 cloth=dye<0.33 ? float3(0.33,0.18,0.097):
                    (dye<0.65 ? float3(0.057,0.105,0.157):float3(0.54,0.47,0.38));
                room=cloth*(0.74+0.18*detail*cos(dx*32.0)-0.31*drop);
            }
        }
        if (shopType==7.0 && t>1.65) {
            float lamp=abs(fract(counter.x/1.26)-0.5);
            if (counter.y>0.53 && lamp<0.009) room*=0.14;
            if (abs(counter.y-0.45)<0.095 && lamp<0.12-0.6*(counter.y-0.45))
                room=float3(0.72,0.43,0.19);
            if (abs(counter.y+0.41)<0.13 && lamp<0.17) room=float3(0.39,0.31,0.23);
        }
        if (shopType==8.0 && t>0.52 && stock.y<0.14) {
            float2 cellPos=stock/float2(0.236,0.37);
            float2 item=fract(cellPos);
            float flavour=fract(dot(floor(cellPos),float2(0.39,0.73))+warm);
            if (item.y<0.09) room=float3(0.38,0.232,0.12);
            else if (item.y<0.61 && abs(item.x-0.5)<0.41) {
                room=mix(float3(0.089,0.031,0.025),float3(0.32,0.17,0.063),flavour);
                if (abs(item.x-0.5)<0.081 || abs(item.y-0.37)<0.041)
                    room=float3(0.58,0.38,0.179);
            }
        }
        // Swan Walk. Keep the fittings behind the glass and let the view
        // move across them independently of the reflected neighbouring bay.
        if (shopType==10.0 && t>0.26) {
            float2 rack=point+slope*0.26;
            float2 cellPos=rack/float2(0.39,0.318)+0.5;
            float2 local=fract(cellPos)-0.5;
            float tone=fract(dot(floor(cellPos),float2(0.39,0.57))+seed);
            if (abs(local.x)>0.475) room=float3(0.27,0.25,0.2);
            if (abs(rack.y)<0.477 && abs(local.x)<0.423 && abs(local.y)<0.404) {
                room=float3(0.56,0.53,0.46);
                if (abs(local.x)<0.37 && local.y> -0.084 && local.y<0.346) {
                    room=float3(0.19,0.32,0.42);
                    if (local.y<0.17+tone*0.14-abs(local.x)*0.46)
                        room=local.y>0.11 ? float3(0.11,0.073,0.058):float3(0.37,0.22,0.14);
                    if (local.y<0.066 && abs(abs(local.x)-0.132)<0.048)
                        room=float3(0.041,0.05,0.064);
                }
                if (abs(local.y+0.19)<0.04 && local.x<0.12) room=float3(0.046,0.133,0.12);
                if (abs(local.y+0.301)<0.016) room*=0.26;
            }
        }
        if (shopType==11.0 && t>0.47) {
            float2 shelf=point+slope*0.47;
            float2 slot=shelf/float2(0.111,0.339);
            float2 uv=fract(slot);
            float dye=fract(dot(floor(slot),float2(0.757,0.421))+seed);
            if (shelf.y<0.43 && shelf.y> -0.69) {
                if (uv.y<0.083) room=float3(0.304,0.177,0.094);
                else if (abs(uv.x-0.5)<0.405 && uv.y<0.62+0.28*dye) {
                    room=mix(float3(0.035,0.095,0.14),float3(0.56,0.32,0.18),dye);
                    room*=0.65+0.34*sin(uv.x*3.14159);
                    if (abs(uv.y-0.39)<0.095) room=float3(0.59,0.52,0.38);
                }
            }
        }
        if (shopType==12.0 && t>0.39) {
            float2 bottles=point+slope*0.39;
            float2 slot=bottles/float2(0.089,0.294);
            float2 uv=fract(slot);
            float hue=fract(dot(floor(slot),float2(0.38,0.61))+seed);
            if (t>1.65 && abs(fract(counter.x/1.26)-0.5)<0.32 && abs(counter.y-0.19)<0.54)
                room=float3(0.146,0.159,0.167);
            if (bottles.y<0.05 && bottles.y> -0.58) {
                if (uv.y<0.07) room=float3(0.24,0.2,0.17);
                else if (abs(uv.x-0.5)<0.32 && uv.y<0.52+0.27*hue) {
                    room=mix(float3(0.06,0.17,0.16),float3(0.46,0.14,0.12),hue);
                    if (uv.y>0.47+0.27*hue) room=float3(0.052);
                    if (abs(uv.y-0.31)<0.091) room=float3(0.48,0.46,0.41);
                    if (abs(uv.x-0.36)<0.064) room+=0.087*detail;
                }
            }
        }
    } else if (office) {
        float2 ceiling=abs(fract(hit/float2(1.2,0.6))-0.5);
        room=float3(0.026,0.036,0.048);
        if (t==wallDist.y && hit.y>0.0 && ceiling.x<0.37 && ceiling.y<0.14)
            room=float3(0.38,0.41,0.40);
        float slat=fract(beyond.x*11.0+warm);
        if (seed>0.72 || beyond.x< -width*0.41)
            room=float3(0.215,0.234,0.23)*(0.75+detail*(0.2-0.46*slat));
    } else if (seed<0.18) {
        float slat=fract((point.y+slope.y*0.085)*18.0);
        float closing=0.64-1.09*warm;
        if (beyond.y>closing) room=float3(0.24,0.225,0.19)*(0.72+detail*(0.21-0.46*slat));
    } else if (clearance.x<hem || seed>0.91) {
        room=fabric*wave;
    } else if (seed>0.62) {
        room=mix(room,float3(0.26,0.235,0.204)*wave,0.56);
    }
    if (min(clearance.x,clearance.y)<-0.017) room=plaster*0.85;
    float2 edge=min(aperture,1.0-aperture)*dimensions;
    room*=0.48+0.52*smoothstep(0.0,0.086,min(edge.x,edge.y));
    float fresnel=0.198+0.60*pow(1.0-facing,3.8);
    float3 colour=room*float3(0.78,0.88,0.91)*(1.0-fresnel)+street*float3(0.73,0.91,1.0)*fresnel;
    // Older small lights sit deeper behind their glazing bars.
    if (heightSlot>0.0) {
        float shade=0.89-0.27*smoothstep(0.15,0.62,ray.y);
        colour*=shade*(0.66+0.34*smoothstep(0.0,0.073,min(edge.x,edge.y)));
    }
    if (shopType==9.0 && heightSlot<48.0 && aperture.y<0.17) {
        float2 grain=point*258.0;
        float fade=1.0-smoothstep(0.55,1.8,length(fwidth(grain)));
        float speck=fract(sin(dot(floor(grain),float2(31.3,17.1)))*4531.2);
        float2 blurUV=clamp(st,float2(0.021),float2(2.979,0.979));
        float3 blur=neighbourhood.sample(filtering,(cell+blurUV)/tiles,level(2.0)).rgb;
        colour=mix(float3(0.115,0.124,0.12),blur,0.16)*(1.0+fade*(speck-0.5)*0.68);
        colour*=0.69+0.31*smoothstep(0.0,0.04,min(edge.x,edge.y));
    }
    if (doorGlass) {
        // Patterned privacy glass keeps a soft image of the road. Fade
        // the narrow flutes before their projected spacing aliases.
        float ridge=point.x*62.0;
        float cutoff=1.0-smoothstep(0.16,0.5,fwidth(ridge));
        float facet=sin(6.2831853*ridge)*cutoff;
        float2 samplePoint=clamp(st+float2(0.019*facet,0.0),float2(0.026),float2(2.974,0.974));
        float3 soft=neighbourhood.sample(filtering,(cell+samplePoint)/tiles,level(1.65)).rgb;
        float3 obscured=mix(float3(0.049,0.076,0.082),float3(0.139,0.125,0.096),warm);
        float glint=0.16+0.38*pow(1.0-facing,3.0);
        colour=mix(obscured*(0.78+0.22*aperture.y),soft,glint);
        colour*=0.86+0.13*facet+0.065*facet*facet;
        colour*=0.57+0.43*smoothstep(0.0,0.038,min(edge.x,edge.y));
    }
    if (pub) colour*=float3(0.255,0.245,0.22);
    colour+=float3(0.006,0.012,0.017);
    _surface.diffuse.rgb=colour;
    """}
}
