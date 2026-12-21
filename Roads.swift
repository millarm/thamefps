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
    let refuges:[Refuge]
    let road,walk,walls,paint,bars:[[P]]
    let kerbs:[[Bool]]
    let minis:[P]
    static let raised=0.148
}

extension World {
    func footwayRise(_ p:P,_ height:Double)->Double {
        var h=height
        for r in refuges where distance_squared(p,r.centre)<54 {
            h=min(h,height-r.drop(p))
        }
        return h
    }
    func footwayCuts(_ a:P,_ b:P)->[(P,Double)] {
        var cuts=[(P,Double)]()
        for r in refuges where distance_squared(r.centre,simd_clamp(r.centre,a,b))<54 {
            cuts+=r.planes
        }
        return cuts
    }
    func streets(_ data:Streets) {
        // The custom market surfaces have priority in the height grid. Elsewhere
        // carriageways use the default 50 mm road layer above the terrain.
        for t in data.road {surface([t[0],t[2],t[1]],0.05,0x505054)}
        for t in data.walk {
            let lo=PKey(floor(t.reduce(t[0],simd_min)/8)),hi=PKey(floor(t.reduce(t[0],simd_max)/8))
            for x in lo.x...hi.x {for y in lo.y...hi.y {streetGrid[PKey(x,y),default:[]].append((t,Streets.raised,.asphalt))}}
            surface([t[0],t[2],t[1]],Streets.raised,0x88847e,footway:true)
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
            for i in 0..<count {
                let a=ring[i], b=ring[i+1], d=b-a
                if length_squared(d)<1e-8 {continue}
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
                    let v0=survey.point(p,footwayRise(p,top)), v1=survey.point(q,footwayRise(q,top))
                    m.pavement=true
                    m.quad(survey.point(p,-0.01),survey.point(q,-0.01),v1,v0,kerb[i] ? 0x746e64:0x605e58)
                    if kerb[i] {
                        let pIn=p+(n+(t-n)*u)*0.156, qIn=q+(n+(t-n)*w)*0.156
                        m.quad(v0,v1,survey.point(qIn,footwayRise(qIn,cap)),survey.point(pIn,footwayRise(pIn,cap)),0xb2aba0)
                    }
                    m.pavement=false
                }
            }
        }
        for line in data.paint+data.bars {
            for (p,q) in zip(line,line.dropFirst()) where distance_squared(p,q)>0.00001 {
                ribbon(p,q,line.count==2 && distance(p,q)<0.4 ? 0.162:0.105,0.058,0xece7d7)
            }
        }
        for margin in WesternBypass.margins(town) {
            for (p,q) in zip(margin,margin.dropFirst()) {
                ribbon(p,q,0.12,0.058,0xe6e1d1)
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
