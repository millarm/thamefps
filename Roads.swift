import Foundation
import simd

struct Refuge:Decodable {
    let centre,axis:P
    let source:Int
    enum CodingKeys:String,CodingKey {case centre,axis,source}
    init(from decoder:Decoder) throws {
        let c=try decoder.container(keyedBy:CodingKeys.self)
        centre=try c.decode(P.self,forKey:.centre)
        axis=normalize(try c.decode(P.self,forKey:.axis))
        source=try c.decode(Int.self,forKey:.source)
    }
    var across:P {P(-axis.y,axis.x)}
    // Flat strip 2.2 m wide, then two sloped wings to ordinary footway level.
    func drop(_ p:P)->Double {
        let t=p-centre
        return 0.087*max(0,min(1,(2-abs(dot(t,axis)))/0.9,(7-abs(dot(t,across)))/1.6))
    }
    var planes:[(P,Double)] {
        var result=[(P,Double)]()
        for u in [-axis,axis] {
            for x in [1.1,2.0] {result.append((u,dot(centre,u)+x))}
            for v in [-across,across] {
                let d=u/0.9-v/1.6
                result.append((d,dot(centre,d)+2/0.9-7/1.6))
            }
        }
        for u in [-across,across] {for x in [5.4,7.0] {result.append((u,dot(centre,u)+x))}}
        return result
    }
}

struct Streets:Decodable {
    struct Paths:Decodable {let bed,edge,joint:[[P]]}
    struct Park:Decodable {let gravel,margin:[[P]]}
    let park:Park
    let paths:Paths
    let passages:[Int:DrivePlan]
    let refuges:[Refuge]
    let road,drives,walk,walls,paint,bars:[[P]]
    let kerbs:[[Bool]]
    let minis:[P]
    let miniSigns:[MiniSign]
    static let raised=0.148
}

private extension Batch {
    // The light map needs both UV components. Reserve two red/green
    // pairs and carry distance along the kerb in the blue component.
    // Split at the existing terrain cuts so only a local phase is needed.
    func kerbStrip(_ a:V,_ b:V,_ c:V,_ d:V,_ start:Double,_ end:Double,cap:Bool) {
        let phase=floor(start/0.914)
        let s=Float((start/0.914-phase)/18),t=Float((end/0.914-phase)/18)
        precondition(s>=0 && t<=1)
        func face(_ p:V,_ q:V,_ r:V,_ x:Float,_ y:Float,_ z:Float) {
            let first=vert.count
            tri(p,q,r,cap ? 0xb2ac00:0x746f00)
            guard vert.count>first else {return}
            for (i,u) in [x,y,z].enumerated() {
                let v=vert[first+i]
                vert[first+i]=Vertex(pos:v.pos,normal:v.normal,rgb:[v.rgb.x,v.rgb.y,u],uv:v.uv)
            }
        }
        face(a,b,c,s,t,t)
        face(c,d,a,t,s,s)
    }
}

extension World {
    func footwayRise(_ p:P,_ height:Double)->Double {
        var h=height
        for r in ramps where distance_squared(p,r.centre)<54 {
            h=min(h,height-r.drop(p))
        }
        return h
    }
    func footwayCuts(_ a:P,_ b:P)->[(P,Double)] {
        var cuts=[(P,Double)]()
        for r in ramps where distance_squared(r.centre,simd_clamp(r.centre,a,b))<54 {
            cuts+=r.planes
        }
        return cuts
    }
    func streets(_ data:Streets) {
        // The custom market surfaces have priority in the height grid. Elsewhere
        // carriageways use the default 50 mm road layer above the terrain.
        // Joined footpaths sit below road and pavement overlays. Match the
        // terrain cuts and ground mask of the other surfaced strips.
        for (triangles,tint) in [(data.paths.bed,0x88847e),(data.paths.edge,0xb2aba0),(data.paths.joint,0x3e3b39)] {
            for t in triangles {surface([t[0],t[2],t[1]],0.04,tint)}
        }
        for (faces,tint) in [(data.park.gravel,0xd3c2a3),(data.park.margin,0x978e7e)] {
            for t in faces {
                let lo=PKey(floor(t.reduce(t[0],simd_min)/8)),hi=PKey(floor(t.reduce(t[0],simd_max)/8))
                for x in lo.x...hi.x {for y in lo.y...hi.y {
                    streetGrid[PKey(x,y),default:[]].append((t,0.05,.stone))
                }}
                surface([t[0],t[2],t[1]],0.05,tint)
            }
        }
        let concrete=ConcreteRoad(town.roads)
        for t in data.road {
            let parts=concrete.split([t[0],t[2],t[1]])
            for p in parts.outside {surface(p,0.05,TownTones.road(p),road:true)}
            for p in parts.inside {surface(p,0.05,ConcreteRoad.tint,road:true)}
        }
        concreteJoints(concrete)
        for t in data.drives {surface([t[0],t[2],t[1]],0.05,0x948778,road:true)}
        for t in data.walk {
            let lo=PKey(floor(t.reduce(t[0],simd_min)/8)),hi=PKey(floor(t.reduce(t[0],simd_max)/8))
            for x in lo.x...hi.x {for y in lo.y...hi.y {streetGrid[PKey(x,y),default:[]].append((t,Streets.raised,.asphalt))}}
            surface([t[0],t[2],t[1]],Streets.raised,0x88847e,footway:true,road:true)
        }
        for (ring,kerb) in zip(data.walls,data.kerbs) {
            let count=ring.count-1
            precondition(count==kerb.count && ring.first==ring.last)
            let normals=zip(ring,ring.dropFirst()).map { a,b -> P in
                let d=b-a
                return P(-d.y,d.x)/max(1e-8,length(d))
            }
            // Winding puts the pavement to the left even on interior rings.
            let joins=(0..<count).map { i -> P in
                let l=normals[(i+count-1)%count],r=normals[i]
                return (l+r)/max(0.68,1+dot(l,r))
            }
            var chainage=0.0
            for i in 0..<count {
                let a=ring[i], b=ring[i+1], d=b-a
                if length_squared(d)<1e-8 || EastLanes.gone((a+b)/2) {continue}
                let metres=length(d)
                defer {chainage=kerb[i] ? chainage+metres:0}
                var cuts=[0.0,1.0]
                for n in [P(1,0),P(0,1),P(1,1)] {
                    let x=dot(n,a), y=dot(n,b)
                    for k in stride(from:floor(min(x,y)/10)*10+10,to:max(x,y),by:10) {cuts.append((k-x)/(y-x))}
                }
                for (n,k) in footwayCuts(simd_min(a,b),simd_max(a,b)) {
                    let x=dot(n,a),y=dot(n,b)
                    if (x-k)*(y-k)<0 {cuts.append((k-x)/(y-x))}
                }
                cuts.sort()
                let cap=Streets.raised+0.006
                let n=joins[i], t=joins[(i+1)%count]
                for (u,w) in zip(cuts,cuts.dropFirst()) where w-u>1e-7 {
                    let p=a+d*u, q=a+d*w, m=tile(p)
                    let top=kerb[i] ? cap:Streets.raised
                    let v0=survey.roadPoint(p,footwayRise(p,top)), v1=survey.roadPoint(q,footwayRise(q,top))
                    m.pavement=true
                    let bottom0=survey.roadPoint(p,-0.01),bottom1=survey.roadPoint(q,-0.01)
                    if kerb[i] {
                        let start=chainage+metres*u,end=chainage+metres*w
                        m.kerbStrip(bottom0,bottom1,v1,v0,start,end,cap:false)
                        let pIn=p+(n+(t-n)*u)*0.156, qIn=q+(n+(t-n)*w)*0.156
                        m.kerbStrip(v0,v1,survey.roadPoint(qIn,footwayRise(qIn,cap)),
                                    survey.roadPoint(pIn,footwayRise(pIn,cap)),start,end,cap:true)
                    } else {m.quad(bottom0,bottom1,v1,v0,0x605e58)}
                    m.pavement=false
                }
            }
        }
        for line in data.paint+data.bars where !TownFurniture.hatched(line) {
            for (p,q) in zip(line,line.dropFirst()) where distance_squared(p,q)>0.00001 && !Furniture.interrupts(p,q) {
                ribbon(p,q,line.count==2 && distance(p,q)<0.4 ? 0.162:0.105,0.058,0xece7d7,road:true)
            }
        }
        for margin in WesternBypass.margins(town) {
            for (p,q) in zip(margin,margin.dropFirst()) {
                ribbon(p,q,0.12,0.058,0xe6e1d1)
            }
        }
        for sign in data.miniSigns {
            for mark in sign.marks {
                ribbon(mark[0],mark[1],0.5,0.058,0xece7d7,road:true)
            }
        }
        for p in data.minis {miniRoundabout(p)}
    }

    private func miniRoundabout(_ p:P) {
        let white=0xece7d7
        func at(_ angle:Double,_ radius:Double)->P {p+P(cos(angle),sin(angle))*radius}
        // Clockwise in east/south map coordinates.
        for i in 0..<48 {
            let a=Double(i)*Double.pi/24, b=a+Double.pi/24
            surface([p,at(b,1.26),at(a,1.26)],0.06,white)
        }
        for j in 0..<3 {
            let start=Double(j)*2*Double.pi/3
            for i in 0..<12 {
                let a=start+Double(i)*0.084,b=a+0.084
                surface([at(a,2.38),at(b,2.38),at(b,2.58),at(a,2.58)],0.06,white)
            }
            let end=start+1.008
            surface([at(end,2.03),at(end+0.36,2.53),at(end,2.92)],0.06,white)
        }
    }
}

func checkStreets() {
    MiniSign.check(world)
    Wenman.local.check(world)
    precondition(world.refuges.count==8)
    for r in world.refuges {
        precondition(world.clear(r.centre))
        for sign in [-1.0,1.0] {
            let base=r.centre+r.axis*sign*1.85
            precondition(!world.clear(base))
            let strike=world.contact(world.survey.point(base,2),world.survey.point(base,0))!
            precondition(abs(strike.point.y-world.survey.height(base)-1.34)<0.001)
        }
    }
    let upper=world.refuges.first{$0.source==480423919}!
    for s in [-1.0,1.0] {
        let q=upper.centre+upper.across*(s*4.1)
        precondition(abs(world.streetRise(q)-0.061)<0.0001)
        precondition(abs(world.streetRise(q+upper.axis*1.55)-0.1045)<0.0001)
        precondition(abs(world.streetRise(q+upper.axis*2.15)-Streets.raised)<0.0001)
    }
    // Mapped mini-roundabout nodes, including the pair at the museum.
    for p in [P(89,105.06),P(-150.74,-139.11),P(-166.96,-147.25),P(323.15,283.54),
              P(736.78,254.98),P(-144.71,157.56),P(-1008.33,119.34)] {
        for j in 0..<24 {
            let a=Double(j)*Double.pi/12, q=p+P(cos(a),sin(a))*3.6
            precondition(world.streetRise(q)==0.05,"Raised pavement on mini-roundabout at \(q)")
        }
    }
    let a=P(17.13,-249.32), b=P(44.66,-243.87), u=normalize(b-a), n=P(-u.y,u.x)
    let middle=(a+b)*0.5
    for s in [-1.0,1.0] {
        let p=middle+n*(s*4.21)
        precondition(world.streetRise(p)==Streets.raised,"North Street kerb missing at \(p)")
        let hit=world.contact(world.survey.point(p,1.8),world.survey.point(p,-0.1))!
        precondition(abs(hit.point.y-world.survey.height(p)-Streets.raised)<0.001)
        precondition(world.streetRise(middle+n*(s*3.35))==0.05)
    }
    // Southern Road is tagged with a footway on the left only.
    let road=world.town.roads.first{$0.points.first==P(-144.71,157.56) && $0.name=="Southern Road"}!
    let l=road.points[2], r=road.points[3], left=normalize(P(r.y-l.y,l.x-r.x))
    let pt=(l+r)/2
    precondition(world.streetRise(pt+left*3.5)==Streets.raised && world.streetRise(pt-left*3.5)==0.05)
    print("Validated eight pedestrian refuges, ramp heights, seven mini-roundabouts, North Street kerbs, impact height and one-sided Southern Road pavement")
}

extension World {
    func crossingIsland(_ refuge:Refuge) {
        let centre=refuge.centre, along=refuge.axis
        let across=P(-along.y,along.x)
        // Put buff studded flags only on continuous dropped pavement. Some
        // mapped islands lead to a path or an open drive instead.
        for sign in [-1.0,1.0] {
            let candidates=stride(from:3.0,through:5.0,by:0.1)
            for x in candidates {
                func pt(_ dx:Double,_ z:Double)->P {centre+across*(sign*(x+dx))+along*z}
                let h=streetRise(pt(0.4,0))
                guard abs(h-0.061)<0.001 || abs(h-0.074)<0.001 else {continue}
                let corners=[pt(0,-0.87),pt(0,0.87),pt(0.81,0.87),pt(0.81,-0.87)]
                guard corners.allSatisfy({abs(streetRise($0)-h)<0.001}) else {continue}
                surface(corners,h+0.008,0xb79a67)
                for i in 0..<5 {for j in -5...5 {
                    let dx=0.082+Double(i)*0.16, z=Double(j)*0.16
                    func stud(_ du:Double,_ dv:Double)->V {survey.point(pt(dx+du,z+dv),h+0.014)}
                    tile(centre).quad(stud(-0.027,-0.027),stud(-0.027,0.027),stud(0.027,0.027),stud(0.027,-0.027),0xd6b881)
                }}
                break
            }
        }
        for side in [-1.0,1.0] {
            let base=centre+along*(1.85*side)
            let m=tile(base)
            let f=Front(m,base,-across*side)
            var kerb=[P]()
            for i in 0..<24 {
                let t=Double(i)*Double.pi/12
                kerb.append(f.point(0.58*cos(t),sin(t)*0.82))
            }
            surface(kerb,0.188,0xb7af9e)
            for (a,b) in edges(kerb) {
                m.quad(survey.point(a,0.05),survey.point(b,0.05),survey.point(b,0.188),survey.point(a,0.188),0x797267)
            }
            m.offset=survey.height(base)+0.188
            f.box(0,0,0.38,0.295,0,0.16,0x262525)
            f.box(0,0,0.31,0.18,0.14,1.15,0x262525)
            f.box(0,0.08,0.403,0.078,0.2,1.125,0xf6b225)
            f.circle(0,0.129,0.899,0.182,0xf4eee2)
            f.circle(0,0.136,0.899,0.165,0x17569f)
            func arrow(_ x:Double,_ y:Double)->V {v(f.point(x,0.145),0.899+y)}
            m.quad(arrow(0.096,0.064),arrow(0.064,0.096),arrow(-0.085,-0.053),arrow(-0.053,-0.085),0xf5ebd7)
            m.tri(arrow(-0.094,-0.094),arrow(0.04,-0.094),arrow(-0.094,0.04),0xf5ebd7)
            m.offset=0
            obstacles.append((base,0.24))
            addCover(base,0.24,1.34)
        }
    }
}

// A418 between the Oxford Road and Aylesbury Road approaches. The
// photographed rural section ends before the painted roundabout entries.
enum WesternBypass {
    static func route(_ town:Town)->[P] {
        let line=Array(town.boundary[0...44])
        precondition(line.first==P(-1400.88,94.49) && line.last==P(-55.25,-865.16))
        return line
    }
    static func margins(_ town:Town)->[[P]] {
        var line=route(town)
        line[0]+=normalize(line[1]-line[0])*32
        let last=line.count-1
        line[last]+=normalize(line[last-1]-line[last])*35
        let normals=zip(line,line.dropFirst()).map { a,b -> P in
            let u=normalize(b-a)
            return P(-u.y,u.x)
        }
        let joins=line.indices.map { i -> P in
            let a=normals[max(0,i-1)], b=normals[min(i,last-1)]
            return (a+b)/(1+dot(a,b))
        }
        return [-3.61,3.61].map { offset in
            let points=zip(line,joins).map { point,n in point+n*offset }
            var rounded=[points[0]]
            for i in 1..<last {
                let b=points[i], a=points[i-1]-b, c=points[i+1]-b
                let l=normalize(a), r=normalize(c)
                // Quadratic fillets deviate by at most 17 cm at the
                // midpoint, leaving the full stripe on the eight-metre road.
                let d=min(length(a)*0.44,length(c)*0.44,0.68/max(0.001,length(l+r)))
                for j in 0...6 {
                    let t=Double(j)/6, s=1-t
                    rounded.append(b+l*(d*s*s)+r*(d*t*t))
                }
            }
            rounded.append(points[last])
            return rounded
        }
    }
}

struct Wenman:Decodable {
    let roads,paths:[[P]], doors:[SIMD4<Double>]
    let field:[[P]], fence:[P], lamps:[SIMD4<Double>], roofs:[[[V]]], supported:[Bool]
    static let local:Wenman = {
        let url=Bundle.main.url(forResource:"wenman",withExtension:"json")!
        return try! JSONDecoder().decode(Wenman.self,from:Data(contentsOf:url))
    }()

    func decorate(_ world:World,_ m:Batch,_ a:V,_ b:V,_ seed:Int) {
        let p=P(a.x,a.z),q=P(b.x,b.z), span=distance(p,q)
        guard span>1.3 else {return}
        let f=Front(m,p,q-p)
        let footing=world.survey.height((p+q)*0.5)
        let trim=0xe1dfd0
        let peak=min(a.y,b.y)
        let out=v(f.n*0.095,0)
        m.quad(a,b,b+out,a+out,0x423e38)
        m.quad(a+out,b+out,b+out-V(0,0.15,0),a+out-V(0,0.15,0),0x433d38)
        f.panel(0.18,0.041,0.085,footing-0.18,a.y-0.16,0x463d38)
        guard span>2.65 else {return}
        let door=doors.contains{distance_squared(P($0.x,$0.y),(p+q)*0.5)<0.001}
        let count=max(1,Int((span/3.35).rounded()))
        for i in 0..<count {
            let x=(Double(i)+0.5)*span/Double(count)
            let base=world.survey.height(f.point(x,0))
            for storey in 0..<3 {
                let y=base+0.89+Double(storey)*2.71
                if y+1.31>peak-0.23 {break}
                if storey==0 && door && abs(x-span*0.5)<1.56 {continue}
                let width=storey==0 ? 1.53:1.26
                f.panel(x,0.028,width+0.18,y-0.1,y+1.27,0x504438)
                f.panel(x,0.047,width+0.1,y-0.05,y+1.23,trim)
                f.panel(x,0.067,width-0.06,y+0.03,y+1.15,0x344551)
                f.panel(x,0.077,width-0.08,y+0.87,y+1.14,0x6a8089)
                f.panel(x,0.088,0.068,y,y+1.19,trim)
                f.panel(x,0.088,width,y+0.81,y+0.87,trim)
                f.panel(x,0.12,width+0.24,y-0.105,y-0.01,0xcac2ad)
            }
        }
        if door {
            let x=span*0.5, low=footing+0.10
            f.panel(x,0.065,1.20,footing,low+2.17,trim)
            f.panel(x,0.09,1.02,low,low+2.08,[0x314146,0x4c5d53,0x593b3a][seed%3])
            f.panel(x,0.102,0.64,low+1.16,low+1.91,0x80969b)
            f.panel(x,0.115,0.29,low+0.81,low+0.89,0xc2a15d)
            f.box(x,0.29,1.36,0.6,footing-0.1,low,0x94897d)
            f.box(x,0.41,1.67,0.87,low+2.19,low+2.33,0x484145)
            for s in [-1.0,1.0] {f.box(x+s*0.72,0.66,0.085,0.085,footing,low+2.2,trim)}
        }
    }

    func draw(_ world:World) {
        for t in roads {world.surface(t,0.049,0x505054,extended:true)}
        for t in paths {world.surface(t,0.054,0x928e84,extended:true)}
        for triangle in field {
            world.surface(triangle,0.026,0x927c48,extended:true)
        }
        var rng=RandomStream(state:952215)
        var posts=[V]()
        for (i,p) in fence.enumerated() {
            let axis=normalize(fence[min(i+1,fence.count-1)]-fence[max(i-1,0)])
            let f=Front(world.tile(p),p,axis)
            let root=world.survey.point(p,-0.09)
            let lean=v(axis*(rng.next()-0.5)*0.14,0)
            let top=root+lean+V(0,1.21+0.12*rng.next(),0)
            let colour=[0x635240,0x74614a,0x695442,0x897456][i%4]
            f.rod(root,top,0.067,colour,5)
            f.rod(top,top+V(0,0.014,0),0.065,0x968470,5)
            posts.append(top)
        }
        for i in 1..<posts.count {
            let p=fence[i-1], q=fence[i], u=normalize(q-p), n=P(-u.y,u.x)
            let f=Front(world.tile(p),p,u)
            for k in 0..<4 {
                let fall=V(0,0.14+Double(k)*0.248,0)
                let a=posts[i-1]-fall, b=posts[i]-fall
                let mid=(a+b)*0.5-V(0,0.035+rng.next()*0.03,0)
                f.rod(a,mid,0.008,0x635e51,3)
                f.rod(mid,b,0.008,0x635e51,3)
            }
            // Dry stems follow the fence, with varied height and seed heads.
            for j in 0..<175 {
                let x=(Double(j)+rng.next())/175
                let shift=rng.next()-0.5
                let point=p+(q-p)*x+n*shift*1.35
                let base=world.survey.point(point,0.01)
                let h=(0.31+0.44*rng.next())*(1-abs(shift)*1.3)
                let tip=base+v(u*(rng.next()-0.35)*0.23+n*(rng.next()-0.5)*0.27,h)
                let side=v(u*(0.006+0.013*rng.next()),0)
                let straw=[0x948749,0x9a8d52,0xc0ad66,0x757331,0x585f28][j%5]
                f.m.tri(base-side,base+side,tip,straw)
                if j%3==0 {
                    let end=tip+(tip-base)*0.24
                    f.m.tri(tip-side*0.35,tip+side*0.35,end,0xb4a268)
                }
            }
        }
        for t in lamps {
            let p=P(t.x,t.y), n=normalize(P(t.z,t.w))
            let f=Front(world.tile(p),p,P(n.y,-n.x))
            let h=world.survey.height(p)
            let finish=0x797e78
            func at(_ z:Double,_ y:Double)->V {v(p+n*z,h+y)}
            f.rod(at(0,0),at(0,1.1),0.106,0x666860)
            f.rod(at(0,1.1),at(0,7.65),0.065,finish)
            f.rod(at(0,7.65),at(0.12,7.84),0.062,finish)
            f.rod(at(0.12,7.84),at(1.09,7.93),0.052,finish)
            f.box(0,1.23,0.32,0.84,h+7.86,h+8.00,0x484e50)
            f.box(0,1.27,0.27,0.68,h+7.82,h+7.86,0xd3cbb1)
            f.box(0,0.071,0.086,0.014,h+1.53,h+1.68,0xd2b650)
            world.addCover(p,0.082,7.7,material:.metal)
            if inside(p,world.town.boundary) {world.obstacles.append((p,0.106))}
        }
    }

    func check(_ world:World) {
        precondition(roofs.count==supported.count && !roofs.isEmpty)
        for t in lamps {
            let p=P(t.x,t.y), n=normalize(P(t.z,t.w))
            precondition(!world.clear(p))
            let hit=world.contact(world.survey.point(p+n,2),world.survey.point(p,2))
            precondition(hit?.material == .metal)
            if inside(p,world.town.boundary) {precondition(world.clear(p+n*1.8))}
        }
        precondition(fence.allSatisfy{!inside($0,world.town.boundary)})
        print("Verified Wenman Road lamp contacts, \(fence.count) fence posts and \(roofs.count) additional roofs")
    }
}

/// Diagram 611.1. The mesh and collision triangles share the same local
/// coordinates, including the empty space either side of the narrow post.
struct MiniSign:Decodable {
    let node:Int, post:P, facing:P, marks:[[P]]
    var n:P {normalize(facing)}
    var u:P {P(n.y,-n.x)}
    var historic:Bool {node==300850 || node==300863 || node==1111676269}
    static let centre=2.43
    func install(_ world:World) {
        world.barrier(post,post,0.065)
        world.parkMesh(post,u,material:.metal) {f in
            f.m.offset+=world.streetRise(post)
            let steel=historic ? 0x303636:0x878d8e, collar=historic ? 0x1e2526:0x676f70
            let plate=0x9ca19f, blue=0x0065ae, chalk=0xf6f4eb, y=Self.centre
            func shaft(_ lo:Double,_ hi:Double,_ r:Double,_ ink:Int) {
                f.rod(v(post,lo),v(post,hi),r,ink,12)
            }
            shaft(-0.035,y+0.194,0.038,steel)
            shaft(-0.02,0.078,0.065,collar)
            shaft(0.078,0.109,0.052,steel)
            shaft(y+0.18,y+0.209,0.041,collar)
            if historic {
                shaft(0.09,0.54,0.052,steel)
                for h in [0.135,0.51,1.15,2.025] {
                    shaft(h,h+0.032,h<0.6 ? 0.061:0.045,collar)
                }
            }
            for h in [y-0.134,y+0.134] {
                f.box(0,0.053,0.491,0.028,h-0.016,h+0.016,0x787e7b)
                f.box(0,-0.004,0.092,0.087,h-0.013,h+0.013,collar)
                for side in [-1.0,1.0] {
                    f.box(side*0.06,0.027,0.017,0.025,h-0.01,h+0.01,plate)
                }
            }
            f.rod(v(f.point(0,0.066),y),v(f.point(0,0.084),y),0.3,plate,48)
            f.circle(0,0.085,y,0.299,blue)
            f.circle(0,0.086,y,0.294,chalk)
            f.circle(0,0.087,y,0.282,blue)
            for i in 0..<3 {
                let turn=Double(i)*2*Double.pi/3
                func q(_ x:Double,_ h:Double)->V {
                    v(f.point(x*cos(turn)-h*sin(turn),0.089),y+x*sin(turn)+h*cos(turn))
                }
                func arc(_ a:Double,_ r:Double)->V {q(cos(a)*r,sin(a)*r)}
                for j in 0..<16 {
                    let a=1.309-Double(j)*0.073, b=a-0.073
                    f.m.quad(arc(a,0.168),arc(a,0.206),arc(b,0.206),arc(b,0.168),chalk)
                }
                let tip=q(0.199,-0.052), notch=q(0.184,0.018)
                f.m.quad(tip,q(0.128,-0.009),q(0.116,0.048),notch,chalk)
                f.m.quad(tip,notch,q(0.229,0.074),q(0.242,0.017),chalk)
            }
        }
    }

    static func check(_ world:World) {
        let signs=world.miniSigns
        precondition(signs.count==22 && Set(signs.map(\.node)).count==7)
        print("Checking",signs.count,"mini-roundabout signs and",signs.flatMap(\.marks).count,"entry blocks")
        for s in signs {
            let floor=world.survey.height(s.post)+world.streetRise(s.post)
            func ray(_ x:Double,_ y:Double,_ a:Double=0.46,_ b:Double = -0.46)->Bool {
                let p=s.post+s.u*x
                return world.contact(v(p+s.n*a,floor+y),v(p+s.n*b,floor+y))?.material == .metal
            }
            let paths=[0.0,0.65,0.85,1.05].map { world.clear(s.post+s.u*$0) }
            let hits=[ray(0,1.41),ray(0.22,centre),ray(-0.22,centre,-0.46,0.46),
                      ray(0.22,1.41),ray(0.24,centre+0.24),ray(-0.32,centre)]
            precondition(paths==[false,true,true,true],"Blocked verge at \(s.post)")
            // The road is on +u. Require a continuous player-width route
            // on the verge side of the pole as well as an open carriageway.
            let pass=[0.58,0.72,0.86,1.0].contains { inset in
                (-6...6).allSatisfy { j in
                    world.clear(s.post-s.u*inset+s.n*(Double(j)*0.16))
                }
            }
            if !pass {print("No walking line behind post",s.node,s.post)}
            precondition(pass)
            for mark in s.marks {
                precondition(abs(distance(mark[0],mark[1])-0.7)<0.0002)
                for p in mark {
                    if world.streetRise(p) != 0.05 || !world.clear(p) {
                        print("Obstructed paint",s.node,p,world.streetRise(p),world.clear(p))
                        preconditionFailure("Entry line outside clear carriageway")
                    }
                }
            }
            precondition(hits==[true,true,true,false,false,false])
        }
    }
}
