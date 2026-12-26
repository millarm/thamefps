import Foundation
import simd

/// Lamp columns, telegraph poles and their wires, cars at the kerb and road
/// paint, placed along the mapped roads. See notes/TownFurniture.md for what
/// was seen and what is inferred.
enum TownFurniture {
    /// Lanes, new estates without a finished road layout, and private yards.
    static let unlit:Set<String>=["Rycote Lane","Cotmore Field","Hatchetts Lane","Moreton Lane","Phoenix Trail","Western Bypass","Watkins Bridge",
        "John Fulkes Avenue","Staggs Road","Limmings Lane","Esingdon Drive","Warren Mead","Mays Field","Town Farm","Oxford House","Station Yard",
        "Buttermarket","Greyhound Walk","Swann Walk","Cornmarket","Gas Alley","Spring Path"]
    /// Streets with poles and wires, and the metres between poles.
    static let wired:Set<String>=["Windmill Road","Moat's Crescent","Victoria Mead","King's Road","Cotmore Gardens","Broadwaters Avenue",
        "Hampden Avenue","Nelson Street","Chinnor Road","East Street","Queen's Road","Priest End","Churchill Crescent","Horton Avenue","Hawthorn Avenue"]
    /// Cars at the kerb for each 100 m of road. A road wide enough has them on both sides.
    static let busy:[String:Double]=["Chinnor Road":9,"Nelson Street":5,"Elms Road":4,"Upper High Street":6,"Moat's Crescent":5,
        "Broadwaters Avenue":4,"Pelham Road":4,"Webster Close":3,"Highfield Close":4,"East Street":5,"Park Street":6,"Churchill Crescent":2,
        "Windmill Road":4,"King's Road":4,"Queen's Road":4,"Hampden Avenue":4,"Horton Avenue":3,"High Street":5,"Priest End":3]
    /// Too narrow, too fast or not yet drawn as real streets.
    static let empty:Set<String>=["Tythrop Way","Oxford Road","Western Bypass","Rycote Lane","Howland Road","Aylesbury Road","Thame Park Road","Cotmore Field",
        "Kingsey Road","Towersey Road","Wenman Road","Bertie Road","Rooks Lane","John Fulkes Avenue","Staggs Road","Limmings Lane","Esingdon Drive",
        "Warren Mead","Phoenix Trail","Buttermarket","Cornmarket","Station Yard","North Street","Bell Lane","Church Road","Southern Road"]
    struct Hatch {let p:P, half:Double, street:String}
    static let hatches=[Hatch(p:P(507.5,-509),half:30,street:"Tythrop Way"),Hatch(p:P(-1238,92.3),half:25,street:"Oxford Road"),
        Hatch(p:P(-1005,-7.8),half:25,street:"Oxford Road"),Hatch(p:P(672,971.4),half:22,street:"Wenman Road"),
        Hatch(p:P(13.9,-369),half:22,street:"Aylesbury Road"),Hatch(p:P(1340.5,942),half:20,street:"Howland Road"),
        Hatch(p:P(591,556.5),half:20,street:"Chinnor Road")]
    /// Yellow lines: the street, a point, how far each way, a point on the side
    /// that has them (nil for both) and how many lines.
    static let yellow:[(street:String,p:P,reach:Double,side:P?,lines:Int)]=[("Rooks Lane",P(73.6,132.4),45,nil,2),
        ("Bertie Road",P(694,895.6),60,P(740,895),2),("Bertie Road",P(694,895.6),60,P(650,895),1),
        ("Chinnor Road",P(726.3,626.9),70,P(700,660),2),("Chinnor Road",P(726.3,626.9),15,P(752,594),2)]
    /// Narrow pavements that posts leave clear: Oxford Road by the brook, and
    /// the sides of the Cross Keys, Gas Alley and Wellington Street.
    static let narrow:[(P,P)]=[(Oxford.at(-20,-8.08),Oxford.at(36,-9.03)),(CrossKeys.at(4.16,0),CrossKeys.at(4.16,31.5)),(GasAlley.at(0,23.18),GasAlley.at(18.5,23.18)),
        (Wellington.at(0,7.2),Wellington.at(22.8,7.8)),(Wellington.at(22.8,7.8),Wellington.at(37.2,6.9))]
    /// How far a point is from the paths and drives that lead to front doors.
    static let approaches:[PKey:[(P,P,Double)]]={
        var map=[PKey:[(P,P,Double)]]()
        for row in DoorPaths.rows {for (a,b) in zip(row.points,row.points.dropFirst()) {
            let lo=PKey(floor((simd_min(a,b)-4)/20)), hi=PKey(floor((simd_max(a,b)+4)/20))
            for x in lo.x...hi.x {for z in lo.y...hi.y {map[PKey(x,z),default:[]].append((a,b,(row.width ?? 0.97)/2))}}
        }}
        return map
    }()
    static func gap(_ p:P,_ a:P,_ b:P)->Double {
        let e=b-a, t=min(1,max(0,dot(p-a,e)/max(length_squared(e),1e-9)))
        return distance(p,a+e*t)
    }
    static func onApproach(_ p:P,_ room:Double)->Bool {(approaches[PKey(floor(p/20))] ?? []).contains{a,b,half in gap(p,a,b)<half+room}}
    /// The zebra crossing at the south end of North Street, beside Prezzo.
    static let zebra=P(104,69)

    /// Dashes that a hatched strip replaces.
    static func hatched(_ line:[P])->Bool {
        guard let a=line.first,let b=line.last else {return false}
        let m=(a+b)/2
        return hatches.contains{h in distance(m,h.p)<h.half && (TownTones.nearest(m).map{$0.road.name==h.street && $0.gap<0.9} ?? false)}
    }

    static func place(_ w:World) {
        let roads=w.town.roads.filter{$0.pavedPath==nil && $0.parkWalk==nil && $0.grass != true && $0.width>=3}
        // This estate has lamps and cars of its own.
        func bare(_ r:Road)->Bool {!SouthEstate.holds(r.points[r.points.count/2])}
        let gates=Dictionary(grouping:TownDrives.gates){PKey(floor($0.p/20))}
        func around<T>(_ map:[PKey:[T]],_ p:P)->[T] {
            let k=PKey(floor(p/20))
            return (-1...1).flatMap{x in (-1...1).flatMap{y in map[PKey(k.x+x,k.y+y)] ?? []}}
        }
        // Points every 2 m along the other roads, to keep junctions open.
        var lines=[PKey:[(P,Int,Double)]]()
        for (i,r) in roads.enumerated() {
            for (a,b) in zip(r.points,r.points.dropFirst()) {
                let n=max(1,Int(distance(a,b)/2))
                for k in 0...n {let q=a+(b-a)*(Double(k)/Double(n));lines[PKey(floor(q/20)),default:[]].append((q,i,r.width))}
            }
        }
        /// Points every `step` metres with the direction of the road.
        func walk(_ r:Road,_ step:Double,_ visit:(P,P)->Void) {
            var left=step
            for (a,b) in zip(r.points,r.points.dropFirst()) {
                let l=distance(a,b);if l<0.05 {continue}
                let u=(b-a)/l
                while left<l {visit(a+u*left,u);left+=step}
                left-=l
            }
        }
        func gateNear(_ p:P,_ u:P,_ reach:Double,_ depth:Double=7)->Bool {
            around(gates,p).contains{abs(dot($0.p-p,u))<reach && distance($0.p,p)<depth+reach}
        }
        func junction(_ p:P,_ i:Int,_ gap:Double)->Bool {
            around(lines,p).contains{q,j,width in roads[j].name != roads[i].name && distance(p,q)<width/2+gap}
        }

        // Lamps and poles stand on the pavement, as far from the kerb as it allows.
        var posts=w.streetLights.map(\.p)
        // Keep the pavement along the rebuilt North Street shops open.
        let shops=UpperNorth.rows.values.flatMap{row in row.front.flatMap{s in (1...5).map{s.a+(s.b-s.a)*Double($0)/6+P(-normalize(s.b-s.a).y,normalize(s.b-s.a).x)*(row.turns ? 1.15:1.75)}}}
        // A post close to a house stands by the end of the front or where two
        // houses meet, not before a window or a door.
        var fronts=[PKey:[Home]]()
        for h in w.homes.values {
            let l=distance(h.a,h.b)
            for k in Set(stride(from:0.0,through:l,by:4).map{PKey(floor(h.point($0,0)/20))}) {fronts[k,default:[]].append(h)}
        }
        func faces(_ p:P)->Bool {
            around(fronts,p).contains{h in
                let l=distance(h.a,h.b), x=dot(p-h.a,h.u), z=dot(p-h.a,h.n)
                return z>0 && z<2 && x>0.5 && x<l-0.5 && !h.splits.contains{abs($0-x)<0.5}
            }
        }
        func stand(_ q:P,_ n:P,_ half:Double,_ u:P,_ i:Int)->P? {
            for d in stride(from:1.75,through:0.4,by:-0.15) {
                let p=q+n*(half+d)
                guard abs(w.streetRise(p)-Streets.raised)<0.02,
                      [P(0,0),u*0.25,-u*0.25,n*0.12].allSatisfy({w.clear(p+$0) && w.streetRise(p+$0)>0.1}) else {continue}
                if narrow.contains(where:{gap(p,$0.0,$0.1)<0.65}) || onApproach(p,0.5) || faces(p) {continue}
                if gateNear(p,u,2.1) || junction(p,i,1.2) || w.busStops.contains(where:{distance($0.p,p)<4}) || w.refuges.contains(where:{distance($0.centre,p)<8}) {return nil}
                if RoadBridge.nearby(p) != nil || viewpoints.contains(where:{distance($0.p,p)<1.5}) || shops.contains(where:{distance($0,p)<1}) {return nil}
                return p
            }
            return nil
        }
        var lamps=0
        for (i,r) in roads.enumerated() where !r.name.isEmpty && !unlit.contains(r.name) && bare(r) {
            let tall=r.width>=6.8, gap=tall ? 38.0:34.0
            walk(r,3) {q,u in
                guard !posts.contains(where:{distance($0,q)<gap}) else {return}
                let n=P(-u.y,u.x)
                for s in lamps%2==0 ? [1.0,-1]:[-1.0,1] {
                    guard let p=stand(q,n*s,r.width/2,u,i) else {continue}
                    lamp(w,p,-n*s,tall ? 8:5.5);posts.append(p);lamps+=1
                    return
                }
            }
        }
        let homes=w.homes.map{$0.value}, plans=(w.town.buildings+w.survey.buildings).map{b in (b,b.points.reduce(P.zero,+)/Double(b.points.count))}
        var poles=[P](), wires=0
        for name in wired.sorted() {
            // A road is mapped in several pieces. Follow each in turn.
            for (i,r) in roads.enumerated() where r.name==name {
                var last:P?, side=1.0
                walk(r,3) {q,u in
                    guard !poles.contains(where:{distance($0,q)<41}), !posts.contains(where:{distance($0,q)<7}) else {return}
                    let n=P(-u.y,u.x)
                    if let before=last {side=dot(before-q,n)>0 ? 1:-1}
                    for s in last==nil ? [side,-side]:[side] {
                        guard let p=stand(q,n*s,r.width/2,u,i) else {continue}
                        pole(w,p,u);poles.append(p)
                        if let before=last,distance(before,p)<62 {
                            let near=plans.filter{distance($0.1,(before+p)/2)<60}
                            if !stride(from:0.05,to:1,by:0.05).contains(where:{t in near.contains{inside(before+(p-before)*t,$0.0.points)}}) {
                                wire(w,w.survey.point(before,7.05),w.survey.point(p,7.05),0.5,6);wires+=1
                            }
                        }
                        // Short lines down to the nearest houses.
                        for h in homes.filter({distance(($0.a+$0.b)/2,p)<21 && dot(p-$0.a,$0.n)>3}).sorted(by:{distance($0.a,p)<distance($1.a,p)}).prefix(4) {
                            let at=h.point(distance(h.a,h.b)*0.5,0.05)
                            guard let b=plans.first(where:{distance($0.1,at-h.n*3)<9 && inside(at-h.n*0.6,$0.0.points)})?.0 else {continue}
                            wire(w,w.survey.point(p,7.0),w.survey.point(at,min(b.height,5.4)-0.25),0.25,3)
                        }
                        last=p
                        return
                    }
                }
            }
        }
        cars(w,roads,gateNear,junction)
        paint(w,roads)
        print("Street furniture: \(lamps) lamps, \(poles.count) poles, \(wires) spans, \(w.kerbSites.count) cars")
    }

    static func shaft(_ f:Front,_ lo:Double,_ hi:Double,_ a:Double,_ b:Double,_ sides:Int,_ tint:Int) {
        for j in 0..<sides {
            let t=Double(j)*2*Double.pi/Double(sides), r=t+2*Double.pi/Double(sides)
            f.m.quad(f.pos(a*cos(t),a*sin(t),lo),f.pos(b*cos(t),b*sin(t),hi),f.pos(b*cos(r),b*sin(r),hi),f.pos(a*cos(r),a*sin(r),lo),tint)
        }
    }
    /// A plain grey column with a small head over the road, about 60 triangles.
    static func lamp(_ w:World,_ p:P,_ toward:P,_ height:Double) {
        w.barrier(p,p,0.08)
        w.parkMesh(p,P(toward.y,-toward.x),material:.metal) {f in
            f.m.offset+=w.streetRise(p)
            let steel=0x8a928e, reach=height>6 ? 0.9:0.35, foot=height>6 ? 0.09:0.075
            shaft(f,-0.1,1.25,foot,foot,6,steel)
            shaft(f,1.25,height,foot*0.66,0.036,6,steel)
            f.rod(f.pos(0,0,height-0.04),f.pos(0,reach,height+0.03),0.03,steel,4)
            f.box(0,reach+0.2,0.24,0.5,height-0.03,height+0.07,0x59625f)
            f.box(0,reach+0.22,0.17,0.34,height-0.045,height-0.028,0xe2e1cf)
        }
        w.tile(p).offset=0
    }
    static func pole(_ w:World,_ p:P,_ u:P) {
        w.barrier(p,p,0.13)
        w.parkMesh(p,u,material:.wood) {f in
            shaft(f,-0.1,7.4,0.135,0.095,7,0x6f6252)
            f.box(0,0,0.5,0.07,6.98,7.06,0x5d5348)
            for k in 0..<4 {f.box(0,0,0.36,0.025,2.9+Double(k)*0.9,2.925+Double(k)*0.9,0x4b4f50)}
        }
        w.tile(p).offset=0
    }
    static func wire(_ w:World,_ a:V,_ b:V,_ sag:Double,_ pieces:Int) {
        func at(_ t:Double)->V {a+(b-a)*t-V(0,4*sag*t*(1-t),0)}
        for j in 0..<pieces {
            let s=at(Double(j)/Double(pieces)), e=at(Double(j+1)/Double(pieces))
            Front(w.tile(P(s.x,s.z)),.zero,P(1,0)).rod(s,e,0.012,0x33363a,3)
        }
    }

    static func cars(_ w:World,_ roads:[Road],_ gateNear:(P,P,Double,Double)->Bool,_ junction:(P,Int,Double)->Bool) {
        var parked=w.kerbSites.map(\.p)+w.vehicles.cars.map(\.p), count=0
        // A car does not stand where a footpath meets the road.
        let paths=w.town.roads.filter{$0.width<3}.flatMap{Array(zip($0.points,$0.points.dropFirst()))}
        func path(_ p:P)->Bool {
            paths.contains{a,b in
                let e=b-a, t=min(1,max(0,dot(p-a,e)/max(length_squared(e),1e-9)))
                return distance(p,a+e*t)<3.2
            }
        }
        for (i,r) in roads.enumerated() where !r.name.isEmpty && r.width>=5.4 && !empty.contains(r.name) && !SouthEstate.holds(r.points[r.points.count/2]) {
            // Two places in the path of a challenge target stay empty, and five that the test cameras use.
            let open=[P(898.4,705.8),P(-272.1,-210.5),P(163.7,-26.8),P(449.7,-515.9),P(-215.1,-172.7),College.at(107.5,30.15),P(362.1,331.9)]
            let rate=busy[r.name] ?? 1.1, both=r.width>=6.8, step=5.7
            var left=step
            for (a,b) in zip(r.points,r.points.dropFirst()) {
                let l=distance(a,b);if l<0.05 {continue}
                let u=(b-a)/l
                while left<l {
                    let q=a+u*left;left+=step
                    for s in both ? [1.0,-1]:[Int(abs(r.points[0].x))%2==0 ? 1.0:-1] {
                        // The same choice at every export.
                        let roll=abs(sin(q.x*12.9898+q.y*78.233+s*3.7)*43758.5453).truncatingRemainder(dividingBy:1)
                        guard roll<rate*step/100/(both ? 1.4:1) else {continue}
                        let n=P(-u.y,u.x)*s, p=q+n*(r.width/2-1.03)
                        if yellow.contains(where:{y in y.street==r.name && distance(p,y.p)<y.reach && (y.side.map{dot($0-q,n)>0} ?? true)}) {continue}
                        if hatches.contains(where:{distance($0.p,p)<$0.half+8}) {continue}
                        let fits=[-2.3,-1.1,0,1.1,2.3].allSatisfy{x in [-0.92,0,0.92].allSatisfy{z in
                            let c=p+u*x+n*z
                            return abs(w.streetRise(c)-0.05)<0.012 && w.clear(c) && !onApproach(c,0.4)
                        }}
                        guard fits, !open.contains(where:{distance($0,p)<4}), w.streetRise(p+n*1.35)>0.1, !path(p), !gateNear(p,u,4.2,8), !junction(p,i,7),
                              !w.busStops.contains(where:{distance($0.p,p)<14}), !w.refuges.contains(where:{distance($0.centre,p)<16}),
                              !viewpoints.contains(where:{distance($0.p,p)<6}), RoadBridge.nearby(p)==nil,
                              !parked.contains(where:{c in let d=c-p;return length(d)<5.5 || (!both && length(d)<11 && abs(dot(d,n))>1)}) else {continue}
                        // Most drivers stop on their own side of the road.
                        let own=dot(P(u.y,-u.x),n)>0 ? u:-u
                        w.kerbSites.append(KerbCar.Site(p:p,u:(roll*977).truncatingRemainder(dividingBy:1)<0.2 ? -own:own,shape:Int(roll*7919)%3))
                        parked.append(p);count+=1
                    }
                }
                left-=l
            }
        }
        print("Added \(count) cars at the kerb")
    }

    static func paint(_ w:World,_ roads:[Road]) {
        func pieces(_ name:String,_ p:P,_ reach:Double,_ step:Double,_ visit:(P,P,Double)->Void) {
            for r in roads where r.name==name {
                for (a,b) in zip(r.points,r.points.dropFirst()) where distance(a,b)>0.05 {
                    let l=distance(a,b), n=max(1,Int((l/step).rounded()))
                    for k in 0..<n {
                        let s=a+(b-a)*(Double(k)/Double(n)), e=a+(b-a)*(Double(k+1)/Double(n))
                        if distance((s+e)/2,p)<reach {visit(s,e,distance((s+e)/2,p))}
                    }
                }
            }
        }
        for h in hatches {
            pieces(h.street,h.p,h.half,2.5) {s,e,_ in
                let n=normalize(P(-(e-s).y,(e-s).x))
                func wide(_ p:P)->Double {min(0.62,max(0.05,(h.half-distance(p,h.p))*0.09))}
                for k in [-1.0,1] {w.ribbon(s+n*(k*wide(s)),e+n*(k*wide(e)),0.1,0.058,0xece7d7,road:true)}
                if wide(s)>0.3 {w.ribbon(s-n*wide(s),s+(e-s)*0.45+n*wide(e),0.14,0.0585,0xece7d7,road:true)}
            }
        }
        // Stripes point along the road, as wide as their gaps.
        for r in roads where r.name=="North Street" {
            for (a,b) in zip(r.points,r.points.dropFirst()) where distance(a,b)>0.05 {
                let u=normalize(b-a), t=dot(zebra-a,u)
                guard t>=0 && t<distance(a,b) && distance(zebra,a+u*t)<9 else {continue}
                let n=P(-u.y,u.x), q=a+u*t
                for k in -6...6 {
                    let c=q+n*(Double(k)*1.1)
                    guard [-1.3,1.3].allSatisfy({l in [-0.25,0.25].allSatisfy{abs(w.streetRise(c+u*l+n*$0)-0.05)<0.012}}) else {continue}
                    w.ribbon(c-u*1.3,c+u*1.3,0.55,0.0585,0xece7d7,road:true)
                }
            }
        }
        for y in yellow {
            pieces(y.street,y.p,y.reach,3) {s,e,_ in
                let half=roads.first{$0.name==y.street && $0.width>4}!.width/2
                for k in [-1.0,1] {
                    let n=normalize(P(-(e-s).y,(e-s).x))*k
                    if let side=y.side, dot(side-s,n)<0 {continue}
                    // Only beside a real kerb, so that side roads stay open.
                    guard [s,e].allSatisfy({w.streetRise($0+n*(half+0.4))>0.1 && abs(w.streetRise($0+n*(half-0.5))-0.05)<0.012}) else {continue}
                    for d in [0.26,0.42].prefix(y.lines) {w.ribbon(s+n*(half-d),e+n*(half-d),0.075,0.058,0xcdb469,road:true)}
                }
            }
        }
    }
}
