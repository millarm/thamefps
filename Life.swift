import SceneKit
import simd

/// Movement in the live picture: wind in the trees, drifting cloud shadow,
/// falling leaves and birds. The graphics processor works all of it out from
/// the scene clock, so nothing here costs processor time each frame. Tests,
/// bakes and comparisons with photographs leave it out. The amounts, the
/// flight paths and the number of birds are artistic choices.
enum Life {
    /// Moves leaves around their modelled place. Trunks, collision and the
    /// saved shadows stay still, so the movement stays below about 12 cm. It
    /// fades out between 24 and 36 m from the camera.
    static let sway=Daylight.late ? """
        #pragma body
        float3 rooted=(scn_node.modelTransform*float4(_geometry.position.xyz,1.0)).xyz;
        float front=dot(rooted.xz,float2(0.88,0.47));
        float near=1.0-smoothstep(24.0,36.0,distance(rooted,scn_frame.inverseViewTransform[3].xyz));
        if (near>0.0) {
        float gust=sin(front*0.13-scn_frame.time*1.05);
        float flutter=sin(dot(rooted,float3(3.1,2.3,2.7))-scn_frame.time*5.3)*(0.6+0.4*gust);
        _geometry.position.xyz+=near*(float3(0.88,-0.05,0.47)*(0.055*gust)+float3(-0.30,0.55,0.62)*(0.021*flutter));
        }
        """:nil
    /// Share of the sun left by passing cloud. Broad patches cross the town
    /// at 7 m/s. The painted sky does not move with them.
    static func cloud(_ p:String)->String {Daylight.late ? "(1.0-\(cover(p)))":"1.0"}
    static func cover(_ p:String)->String {Daylight.late ? """
        (0.62*float(smoothstep(0.30h,0.85h,half(sin(\(p).x*0.0137+\(p).y*0.0088-scn_frame.time*0.085))
            +0.62h*half(sin(\(p).y*0.0212-\(p).x*0.0062-scn_frame.time*0.066+0.9)))))
        """:"0.0"}

    /// Circling birds. Red kites are common over Thame.
    private static let flocks:[(centre:P,count:Int,radius:Double,height:Double,kite:Bool)]=[
        (P(8,-30),1,31,29,true), (P(-190,-330),2,44,52,true), (P(330,190),1,38,33,true), (P(-60,300),1,41,36,true),
        (P(18,6),11,27,21,false), (StMary.centre,9,24,27,false)]

    static func install(_ scene:SCNScene,_ world:World)->Int {
        guard Daylight.late else {return 0}
        return birds(scene,world)+leaves(scene,world)
    }

    private static func birds(_ scene:SCNScene,_ world:World)->Int {
        var total=0
        // Right, up and forward in units of half the wingspan. The third
        // number of each corner's colour says how far out on the wing it is.
        let kite:[[V]]=[[V(0,0,0.30),V(0.48,0,0.17),V(0.42,0,-0.16)],[V(0,0,0.30),V(0.42,0,-0.16),V(0,0,-0.10)],
                        [V(0.48,0,0.17),V(1,0,-0.10),V(0.42,0,-0.16)],
                        [V(0,0,0.42),V(0.06,0,0.1),V(0,0,-0.4)],[V(0,0,-0.30),V(0.17,0,-0.68),V(0,0,-0.55)]]
        let swift:[[V]]=[[V(0,0,0.18),V(0.45,0,0.12),V(0,0,-0.08)],[V(0.45,0,0.12),V(1,0,-0.36),V(0.38,0,-0.05)],
                         [V(0,0,0.36),V(0.08,0,0),V(0,0,-0.5)]]
        for flock in flocks {
            var verts=[Vertex]()
            for i in 0..<flock.count {
                for face in flock.kite ? kite:swift {
                    for side in [-1.0,1.0] {
                        for c in face {
                            verts.append(Vertex(pos:[Float(c.x*side),Float(i),Float(c.z)],normal:[0,1,0],rgb:[1,1,1],uv:.zero))
                        }
                    }
                }
            }
            let m=SCNMaterial();m.lightingModel = .constant;m.isDoubleSided=true
            let span=flock.kite ? 0.86:0.20, pace=flock.kite ? 0.21:0.52
            m.shaderModifiers=[.geometry:"""
                #pragma body
                float3 b=_geometry.position.xyz;
                float n=b.y, t=scn_frame.time;
                float3 chance=fract(sin(float3(n*12.9+1.7,n*78.2+4.1,n*37.7+2.3))*43758.5);
                float turn=chance.x*6.283+t*\(pace)*(0.85+0.3*chance.y);
                float2 middle=float2(sin(t*0.037+n),cos(t*0.029+n*2.0))*\(flock.radius*0.3);
                float reach=\(flock.radius)*(0.55+0.5*chance.z+0.12*sin(t*0.31+n*3.0));
                float3 forward=normalize(float3(-sin(turn),0.10*cos(t*0.4+n),cos(turn)));
                float3 inward=float3(-cos(turn),0,-sin(turn));
                float bank=\(flock.kite ? "0.36":"0.62");
                float3 across=normalize(inward*cos(bank)-float3(0,1,0)*sin(bank)), up=normalize(cross(forward,across));
                up*=sign(up.y);
                float beat=\(flock.kite ? "sin(t*5.2+n)*smoothstep(0.55,0.9,sin(t*0.43+n*2.1))*0.30+0.13":"sin(t*41.0+n*5.0)*smoothstep(-0.2,0.5,sin(t*1.7+n*2.7))*0.55+0.05");
                float3 place=float3(\(flock.centre.x)+middle.x+cos(turn)*reach,
                                    \(world.survey.height(flock.centre)+flock.height)+(chance.y-0.5)*9.0+2.0*sin(t*0.23+n),
                                    \(flock.centre.y)+middle.y+sin(turn)*reach);
                _geometry.position.xyz=place+(across*b.x+forward*b.z+up*abs(b.x)*beat)*\(span);
                float edge=saturate(abs(b.x));
                _geometry.color=float4(\(flock.kite ? "mix(float3(0.115,0.050,0.024),float3(0.030,0.024,0.022),smoothstep(0.35,0.75,edge))*(b.z<-0.45 ? 1.9:1.0)":"float3(0.020,0.018,0.017)"),1.0);
                """]
            total+=add(scene,verts,m,flock.centre,flock.radius*1.6,"Birds")
        }
        return total
    }

    /// One leaf in each cell of a grid that moves with the camera. A leaf only
    /// shows where the grass map marks litter under a crown.
    private static func leaves(_ scene:SCNScene,_ world:World)->Int {
        var verts=[Vertex]()
        for j in 0..<22 {for i in 0..<22 {for k in [0,1,2,2,1,3] {
            verts.append(Vertex(pos:[Float(i),Float(k),Float(j)],normal:[0,1,0],rgb:[1,1,1],uv:.zero))
        }}}
        let m=SCNMaterial();m.lightingModel = .constant;m.isDoubleSided=true
        world.turf.bind(m)
        m.setValue(SCNMaterialProperty(contents:world.turf.elevations(world.survey,P(-1550,-1100),10,311,225)),forKey:"turfHeights")
        m.shaderModifiers=[.geometry:"""
            #pragma arguments
            texture2d<float> turfMap;
            texture2d<float> turfHeights;
            #pragma body
            float3 eye=scn_frame.inverseViewTransform[3].xyz;
            float2 cell=floor(eye.xz)+_geometry.position.xz-11.0;
            float3 seed=fract(sin(float3(dot(cell,float2(12.9,78.2)),dot(cell,float2(39.3,11.1)),dot(cell,float2(73.1,52.2))))*43758.5);
            float2 home=cell+seed.xy;
            float2 tc=clamp((home+float2(1550,1100))*2.0,float2(0),float2(6199,4479));
            float zone=turfMap.read(uint2(tc)).r;
            // Most cells have no leaf, so leave them at one point.
            if (zone<0.62 || seed.y>0.55) {_geometry.position.xyz=eye;_geometry.color=float4(0);} else {
            // Fall for most of the cycle, then lie still and fade.
            float cycle=fract(scn_frame.time/(8.0+5.0*seed.z)+seed.x*7.0), fall=min(1.0,cycle/0.8);
            float2 q=tc*0.05, f=fract(q);uint2 a=uint2(q);
            float ground=mix(mix(turfHeights.read(a).r,turfHeights.read(a+uint2(1,0)).r,f.x),
                             mix(turfHeights.read(a+uint2(0,1)).r,turfHeights.read(a+uint2(1,1)).r,f.x),f.y);
            float t=fall*(9.0+4.0*seed.y);
            float2 drift=float2(0.88,0.47)*fall*1.7+0.32*float2(sin(t+seed.x*6.0),cos(t*0.83+seed.y*6.0))*(1.0-0.4*fall);
            float k=_geometry.position.y;
            float2 corner=float2(k==1.0 || k==3.0 ? 0.5:-0.5,k>=2.0 ? 0.5:-0.5);
            float loose=1.0-smoothstep(0.93,1.0,fall);
            float spin=t*1.7+seed.z*6.283, tilt=(0.9*sin(t*2.1+seed.x*4.0))*loose;
            float3 u=float3(cos(spin),sin(tilt),sin(spin)), w=float3(-sin(spin)*cos(tilt),0.6*sin(t*1.6)*loose,cos(spin)*cos(tilt));
            float size=0.095*(0.7+0.6*seed.z)*smoothstep(0.0,0.04,cycle)*(1.0-smoothstep(0.93,1.0,cycle));
            float away=distance(home,eye.xz);
            size*=(1.0-smoothstep(8.0,10.8,away));
            float3 centre=float3(home.x+drift.x,ground+0.03+(1.0-fall)*(3.6+1.8*seed.x),home.y+drift.y);
            _geometry.position.xyz=centre+(u*corner.x+w*corner.y*0.72)*size;
            float3 leaf=mix(float3(0.21,0.27,0.052),float3(0.47,0.315,0.066),seed.z);
            _geometry.color=float4(leaf*\(Daylight.sun(0.52,0.52,0.50)),1.0);
            }
            """]
        return add(scene,verts,m,P(0,20),1600,"Falling leaves")
    }
    private static func add(_ scene:SCNScene,_ verts:[Vertex],_ m:SCNMaterial,_ centre:P,_ reach:Double,_ name:String)->Int {
        let g=StaticMesh.geometry(verts,preserveFaces:true)
        g.materials=[m]
        g.boundingBox=(sc(V(centre.x-reach,-60,centre.y-reach)),sc(V(centre.x+reach,140,centre.y+reach)))
        // Birds this far away are smaller than a pixel.
        if name=="Birds" {g.levelsOfDetail=[SCNLevelOfDetail(geometry:nil,worldSpaceDistance:420)]}
        let node=SCNNode(geometry:g)
        node.name=name;node.castsShadow=false
        scene.rootNode.addChildNode(node)
        return verts.count/3
    }
}
