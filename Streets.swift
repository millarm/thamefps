import Foundation
import simd

/// The one place where the game's World calls this folder, with the ground,
/// signs and furniture of Buttermarket and North Street.
enum LocalStreets {
    /// The buildings that these files draw in place of the generated ones.
    nonisolated(unsafe) static var drawn=Set<Int>()
    /// House fronts that a street file has replaced.
    nonisolated(unsafe) static var retired=[Int:Home]()
    static func add(_ town:inout Town) {
        NorthStreet.add(&town);WenmanRoad.add(&town);SouthEstate.add(&town);EastLanes.fit(&town)
        // A large block off Bell Lane that has been cleared away.
        town.buildings.removeAll{$0.id==734240242}
        // The lane beside Fleetwood Way passes between the two garages.
        if let i=town.roads.firstIndex(where:{$0.fittedFootway==22909226 || $0.pavedPath==22909226}) {
            let r=town.roads[i]
            town.roads[i]=Road(name:r.name,points:[r.points[0],P(148.1,-754),P(148.1,-742.5),P(150.25,-735.6),P(150.25,-727),r.points[r.points.count-1]],width:r.width,grass:r.grass,
                               fittedFootway:r.fittedFootway,pavedPath:r.pavedPath,parkWalk:r.parkWalk)
        }
        // The north end of MKM's shed has been taken down. The corners keep
        // their numbers, with those of the lost part set along the new end.
        if let i=town.buildings.firstIndex(where:{$0.id==766643994}) {
            let b=town.buildings[i];var p=b.points
            let u=normalize(p[12]-p[0]), out=P(-u.y,u.x), a=p[0]+u*30.7, c=a-out*dot(a-p[6],out)
            for k in 0...5 {p[k]=a+(c-a)*(Double(k)/5)}
            town.buildings[i]=Building(id:b.id,name:b.name,points:p,height:b.height)
        }
    }
    /// Cut the fitted roof of the MKM shed to its shorter plan, and leave out
    /// the roofs of buildings that these files take away.
    static func fit(_ roofs:inout [Int:Roof],_ buildings:[Building]) {
        for id in [734240242,766648459,766736394,9000000985,9630006003] where !buildings.contains(where:{$0.id==id}) {roofs[id]=nil}
        if let r=roofs[766643994], let b=buildings.first(where:{$0.id==766643994}) {
            let p=b.points, u=normalize(p[12]-p[0])
            roofs[766643994]=r.cut(at:p[0],keeping:u)
        }
    }
    /// Strips narrower than 5 cm, such as glazing bars and palings, are half a pixel
    /// wide at 81 m and join the joinery that is hidden there. Sills, frames and
    /// lintels up to 13 cm wide are kept to 150 m. The walls stay in the town's tiles.
    static func sorting(_ w:World,_ draw:()->Bool)->Bool {
        let before=w.tiles.mapValues{$0.vert.count}, drawn=draw()
        for (key,m) in w.tiles where m.vert.count>(before[key] ?? 0) {
            let first=before[key] ?? 0, new=m.vert[first...]
            var kept=[Vertex](), i=first
            kept.reserveCapacity(new.count)
            while i<m.vert.count {
                let a=m.vert[i].pos, b=m.vert[i+1].pos, c=m.vert[i+2].pos
                let long=max(simd_distance(a,b),simd_distance(b,c),simd_distance(c,a)), area=simd_length(simd_cross(b-a,c-a))
                let thick=area/max(long,1e-6)
                if thick<0.13 {
                    let size=thick<0.05 ? 32.0:64, cell=PKey(floor(P(Double(a.x),Double(a.z))/size))
                    let cells=thick<0.05 ? \World.joinery:\World.trim
                    if w[keyPath:cells][cell]==nil {w[keyPath:cells][cell]=Batch()}
                    let batch=w[keyPath:cells][cell]!, middle=P(cell)*size+size/2, shift=SIMD3<Float>(Float(middle.x),0,Float(middle.y))
                    for q in m.vert[i..<i+3] {batch.vert.append(Vertex(pos:q.pos-shift,normal:q.normal,rgb:q.rgb,uv:q.uv))}
                } else {kept.append(contentsOf:m.vert[i..<i+3])}
                i+=3
            }
            m.vert.replaceSubrange(first...,with:kept)
        }
        return drawn
    }
    /// Drop added cars whose bodies would stand in a wall, a shed, a building
    /// or a tree trunk.
    static func unpark(_ w:World) {
        let buildings=w.town.buildings+w.survey.buildings, before=w.kerbSites.count
        w.kerbSites.removeAll{site in
            let u=normalize(site.u), n=P(-u.y,u.x)
            let near=buildings.filter{b in b.points.contains{distance($0,site.p)<90}}
            return stride(from:-2.1,through:2.1,by:0.6).contains{d in [-0.8,0,0.8].contains{e in
                let p=site.p+u*d+n*e, k=PKey(floor(p/20))
                return (w.parkEdges[k] ?? []).contains{$0.blocks(p)} || (w.trunks[k] ?? []).contains{distance($0.0,p)<$0.1} || near.contains{inside(p,$0.points)}
            }}
        }
        print("Parked cars left out for walls, buildings and trees: \(before-w.kerbSites.count)")
    }
    /// The generated fronts and doors of buildings that these files draw stand down.
    static func retire(_ w:World) {
        let own=Set(w.residential.probes.map(\.name))
        for id in drawn where !own.contains(String(id)) {
            retired[id]=retired[id] ?? w.homes[id]
            w.homes[id]=nil;Areas.houses[id]=nil;SplitBlocks.openings[id]=nil;BlockDoors.rows[id]=nil;Works.units[id]=nil
        }
    }
    static func draw(_ b:Building,_ w:World)->Bool {Buttermarket.draw(b,w) || NorthStreet.draw(b,w) || WenmanRoad.draw(b,w) || YouensDrive.draw(b,w) || Priestend.draw(b,w) || GreyhoundLane.draw(b,w) || ChinnorBridge.draw(b,w) || SouthEstate.draw(b,w) || MoreStreets.draw(b,w)}

    // MARK: Buttermarket: a narrow road between slabbed pavements
    static let north=[P(35.39,3.48),P(44.2,8.6),P(56.2,17.0),P(64.6,22.9),P(76.0,30.8),P(84.8,37.0),P(89.1,41.8),P(97.4,47.8),P(98.6,49.0)]
    static let south=[P(34.6,9.1),P(43.2,15.9),P(52.5,23.2),P(56.9,26.2),P(65.1,32.1),P(74.9,39.7),P(81.1,46.4),P(94.4,56.5),P(100.7,62.9)]
    static let road=0.172, path=0.246
    static func smooth(_ a:[P])->[P] {
        var q=a
        for _ in 0..<2 {
            var r=[q[0]]
            for (s,t) in zip(q,q.dropFirst()) {r += [s+(t-s)*0.25,s+(t-s)*0.75]}
            q=r+[q.last!]
        }
        return q
    }
    static let kerbN=smooth([P(34.2,4.6),P(43.1,10.35),P(55.1,18.7),P(63.5,24.6),P(74.9,32.5),P(83.7,38.7),P(88.0,43.3),P(94.2,48.0),P(97.0,49.0),P(99.1,48.6)])
    static let kerbS=smooth([P(33.2,8.9),P(35.1,7.6),P(44.2,14.6),P(53.5,21.8),P(66.0,30.8),P(75.9,38.5),P(82.2,45.1),P(92.4,52.8),P(97.8,57.4),P(100.9,60.4)])

    static func pave(_ w:World,_ poly:[P],_ h:Double,_ tint:Int,_ kind:SurfaceKind,market:Bool=true) {
        for i in 2..<poly.count {
            var t=[poly[0],poly[i-1],poly[i]]
            let c=(t[1].x-t[0].x)*(t[2].y-t[0].y)-(t[1].y-t[0].y)*(t[2].x-t[0].x)
            if abs(c)<1e-4 {continue}
            if c>0 {t.swapAt(1,2)}
            w.surface(t,h,tint,market:market)
            let g=[t[0],t[2],t[1]]
            let lo=PKey(floor(t.reduce(t[0],simd_min)/8)), hi=PKey(floor(t.reduce(t[0],simd_max)/8))
            for x in lo.x...hi.x {for y in lo.y...hi.y {w.streetGrid[PKey(x,y),default:[]].insert((g,h,kind),at:0)}}
        }
    }
    /// The nearest point of a line to `p`.
    static func nearest(_ line:[P],_ p:P)->P {
        var best=line[0], d=Double.infinity
        for (a,b) in zip(line,line.dropFirst()) {
            let t=max(0,min(1,dot(p-a,b-a)/max(1e-9,length_squared(b-a)))), q=a+(b-a)*t
            if distance_squared(p,q)<d {d=distance_squared(p,q);best=q}
        }
        return best
    }
    /// Quads between two lines of the same length.
    static func along(_ a:[P],_ count:Int)->[P] {
        let runs=zip(a,a.dropFirst()).map{distance($0,$1)}, total=runs.reduce(0,+)
        return (0...count).map {i in
            var s=total*Double(i)/Double(count)
            for (k,r) in runs.enumerated() {if s<=r || k==runs.count-1 {return a[k]+(a[k+1]-a[k])*min(1,s/r)};s-=r}
            return a.last!
        }
    }
    static func shifted(_ a:[P],_ d:Double)->[P] {
        a.indices.map {i in
            let t=normalize(a[min(a.count-1,i+1)]-a[max(0,i-1)]);return a[i]+P(-t.y,t.x)*d
        }
    }
    static func kerb(_ w:World,_ line:[P],_ inward:Double,_ low:Double,_ high:Double) {
        let inner=shifted(line,inward*0.15)
        for i in 0..<line.count-1 {
            pave(w,[line[i],line[i+1],inner[i+1],inner[i]],high+0.004,0x9a968c,.stone)
            let m=w.tile(line[i]), g={(p:P)->Double in w.survey.height(p)}
            let a=line[i], b=line[i+1], n=normalize(P(-(b-a).y,(b-a).x)) * -inward
            let q=[v(a,g(a)+low),v(b,g(b)+low),v(b,g(b)+high+0.004),v(a,g(a)+high+0.004)]
            if dot(cross(q[1]-q[0],q[2]-q[0]),v(n,0))>0 {m.quad(q[0],q[1],q[2],q[3],0x8f8b82)} else {m.quad(q[1],q[0],q[3],q[2],0x8f8b82)}
        }
    }
    static func ground(_ w:World) {
        let k=40, kn=along(kerbN,k), ks=along(kerbS,k)
        for i in 0..<k {pave(w,[kn[i],kn[i+1],ks[i+1],ks[i]],road,0x505054,.asphalt)}
        // Setts mark both ends of the road.
        for i in [0,1,2,36,37,38,39] {pave(w,[kn[i],kn[i+1],ks[i+1],ks[i]],road+0.006,0x827d77,.setts)}
        for (line,wall) in [(kn,north),(ks,south)] {
            let back=line.map{nearest(wall,$0)}
            for i in 0..<k {pave(w,[line[i],line[i+1],back[i+1],back[i]],path,0xaba18e,.stone)}
        }
        kerb(w,kn,-1,road-0.05,path);kerb(w,ks,1,road-0.05,path)
        // Double yellow lines.
        for (line,s) in [(kn,1.0),(ks,-1.0)] {for d in [0.24,0.40] {
            let a=shifted(line,s*d), b=shifted(line,s*(d+0.06))
            for i in 1..<k-1 {pave(w,[a[i],a[i+1],b[i+1],b[i]],road+0.012,0xd4b85d,.asphalt)}
        }}
        northStreet(w)
        signs(w)
        WenmanRoad.ground(w);ElmsPark.ground(w);TownHedges.ground(w);YouensDrive.ground(w);Priestend.ground(w);GreyhoundLane.ground(w);ChinnorBridge.ground(w);SouthEstate.ground(w);MoreStreets.ground(w)
    }

    // MARK: North Street: pavements reach the walls
    static func northStreet(_ w:World) {
        var centre=[P]()
        for r in w.town.roads where r.name=="North Street" {for p in r.points where p.y > -135 && p.y<72 {if centre.last.map({distance($0,p)>0.1}) ?? true {centre.append(p)}}}
        let fronts=[[P(109.0,58.4),P(115.2,49.1),P(120.6,38.9),P(122.4,36.2),P(124.0,32.2),P(126.7,25.4),P(148.4,-19.2),P(153.0,-26.7)],
                    [P(97.4,47.8),P(102.2,39.8),P(106.6,29.8),P(110.4,18.9)],
                    [P(121.8,-15.0),P(126.5,-29.1),P(129.8,-41.3),P(134.3,-58.1),P(136.1,-69.3),P(137.0,-78.4),P(137.6,-84.1)],
                    [P(137.9,-87.7),P(138.3,-97.1),P(137.9,-101.8)]]
        for (j,line) in fronts.enumerated() {
            let count=max(4,Int(zip(line,line.dropFirst()).map{distance($0,$1)}.reduce(0,+)/2.5)), pts=along(line,count)
            for (a,b) in zip(pts,pts.dropFirst()) {
                func edge(_ p:P)->P {
                    let c=nearest(centre,p), d=distance(p,c)
                    return d>3.9 ? c+(p-c)*(3.82/d):p
                }
                // Wellington Street curves away from the last corner.
                if j==0 && min(a.y,b.y) < -24.5 {continue}
                let q=[edge(a),edge(b)]
                if distance(a,q[0])>0.3 || distance(b,q[1])>0.3 {pave(w,[a,b,q[1],q[0]],0.156,0xaba18e,.stone,market:true)}
            }
        }
        // The corner turns into Wellington Street.
        pave(w,[P(151.6,-24.4),P(153.0,-26.7),P(150.6,-31.4),P(147.0,-32.6),P(144.9,-30.0),P(145.6,-27.0)],0.156,0xaba18e,.stone)
    }

    // MARK: Signs and furniture
    static func signs(_ w:World) {
        func with(_ p:P,_ d:P,_ rise:Double,_ draw:(Front)->Void) {
            let m=w.tile(p);m.offset=w.survey.height(p)+rise;draw(Front(m,p,d));m.offset=0
        }
        let u=normalize(P(97.8,57.4)-P(92.4,52.8)), black=0x232427
        // Lamp column, "except for loading" signs and a litter bin.
        func noMotors(_ f:Front,_ y:Double,_ z:Double) {
            f.circle(0,z,y,0.31,0xb3202a);f.circle(0,z+0.004,y,0.245,0xf5f4ef)
            f.box(-0.0,z+0.006,0.25,0.006,y-0.13,y-0.02,0x1a1a1a);f.box(0,z+0.006,0.17,0.006,y-0.03,y+0.03,0x1a1a1a)
            for x in [-0.08,0.08] {f.circle(x,z+0.012,y-0.13,0.032,0x1a1a1a)}
            f.box(0,z+0.006,0.2,0.006,y+0.09,y+0.12,0x1a1a1a);for x in [-0.08,0.08] {f.circle(x,z+0.012,y+0.08,0.03,0x1a1a1a)};f.circle(0,z+0.012,y+0.16,0.028,0x1a1a1a)
            f.panel(0,z,0.62,y-0.68,y-0.36,0x2a2a2a);f.panel(0,z+0.004,0.59,y-0.665,y-0.375,0xf5f4ef)
            f.sign("Except for",0.46,0.1,z+0.012,y-0.45,0x141414);f.sign("loading",0.34,0.1,z+0.012,y-0.59,0x141414)
        }
        func column(_ p:P,_ d:P,_ height:Double,_ lamp:Bool) {
            with(p,d,path) {f in
                f.rod(f.pos(0,0,0),f.pos(0,0,1.3),0.105,black,12);f.rod(f.pos(0,0,1.25),f.pos(0,0,height),0.058,black,12)
                for (y,r) in [(0.0,0.15),(0.35,0.125),(1.2,0.13),(2.4,0.075)] {f.rod(f.pos(0,0,y),f.pos(0,0,y+0.12),r,black,12)}
                if lamp {
                    f.rod(f.pos(-0.45,0,3.55),f.pos(0.45,0,3.55),0.02,black)
                    f.rod(f.pos(0,0,height),f.pos(0,0.55,height+0.35),0.03,black);f.rod(f.pos(0,0.55,height+0.35),f.pos(0,0.8,height+0.12),0.028,black)
                    f.rod(f.pos(0,0.8,height-0.18),f.pos(0,0.8,height+0.12),0.17,black,12);f.rod(f.pos(0,0.8,height-0.24),f.pos(0,0.8,height-0.17),0.13,0xfff0c8,12)
                }
            }
        }
        func bin(_ p:P) {with(p,u,path) {f in
            f.rod(f.pos(0,0,0),f.pos(0,0,0.95),0.25,black,16);f.rod(f.pos(0,0,0.95),f.pos(0,0,1.06),0.29,black,16);f.rod(f.pos(0,0,0.7),f.pos(0,0,0.74),0.256,0xb59a5a,16)
        }}
        let east=P(97.0,57.6), towards=P(-u.y,u.x)   // Signs face North Street.
        column(east,towards,4.3,true);with(east,towards * -1,path) {f in noMotors(f,2.75,0.07)}
        with(P(98.2,48.3),towards,path) {f in f.rod(f.pos(0,0,0),f.pos(0,0,3.0),0.038,0x8d9194,10)}
        with(P(98.2,48.3),towards * -1,path) {f in noMotors(f,2.7,0.05)}
        bin(P(95.4,56.2))
        for (i,p) in [P(58.4,20.2),P(80.3,37.1)].enumerated() {
            column(p,P(-0.57,0.82)*(i==0 ? 1:1),4.2,true)
            let s=Shell(w,0,p,p+P(0.82,0.57)*0.5)
            for x in [-0.4,0.4] {
                s.f.rod(s.f.pos(x,0,3.1),s.f.pos(x,0,3.52),0.012,black,5);s.f.rod(s.f.pos(x,0,2.92),s.f.pos(x,0,3.12),0.19,0x3b3026,10)
                s.leaves([(x,0,3.2),(x,0,3.05),(x-0.12,0.05,2.92),(x+0.12,0,2.95)],0.24,34,[0x557a3a,0x44652f,0x6b8a45,0xc23b5e,0xe06a8a,0xe9e2ee,0x7a4aa0])
            }
            s.done()
        }
        for p in [P(99.3,60.9),P(98.6,60.3)] {with(p,u,path) {f in f.rod(f.pos(0,0,0),f.pos(0,0,1.0),0.06,black,10);f.rod(f.pos(0,0,0.86),f.pos(0,0,0.92),0.064,0xeeeae0,10)}}
    }
}
