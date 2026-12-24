import Foundation
import simd

/// Chimneys and front boundaries measured from open lidar by frontages.py,
/// and the plainer end walls of ordinary houses.
struct Frontages:Decodable {
    struct Stack:Decodable {let home:Int, x,z,low,high:Double}
    struct Boundary:Decodable {let a,b:P, height:Double, hedge:Bool, home:Int; var stone:Bool?=nil}
    let chimneys:[Stack], boundaries:[Boundary]
    /// Houses with a strip of roof between the floors and a boarded upper storey.
    let tiled:Set<Int>
    /// Houses with pale render above brick, and others with grey-green cladding.
    var rendered=Set<Int>(), clad=Set<Int>()
    static var roadside=0, fences=[(P,P,Double)]()
    static var local=Frontages(chimneys:[],boundaries:[],tiled:[])
    static func load(_ folder:URL,_ roads:[Road]) throws {
        let found=try JSONDecoder().decode(Frontages.self,from:Data(contentsOf:folder.appendingPathComponent("frontages.json")))
        struct Hedge:Decodable {let a,b:P, height:Double, fence:Bool?}
        // Longer hedges beside the streets, from hedges.py. They have no home.
        let beside=try JSONDecoder().decode([Hedge].self,from:Data(contentsOf:folder.appendingPathComponent("hedges.json")))
        roadside=beside.count
        fences=beside.filter{$0.fence==true}.map{($0.a,$0.b,min($0.height,1.85))}
        local=Frontages(chimneys:found.chimneys,boundaries:found.boundaries+MapleRoad.hedge(roads)+PlaySpots.hedge
            + beside.filter{$0.fence != true}.map{Boundary(a:$0.a,b:$0.b,height:$0.height,hedge:true,home:0)},tiled:found.tiled,
            rendered:found.rendered,clad:found.clad)
    }
    var planting:[World.Verge] {
        boundaries.filter(\.hedge).flatMap { b -> [World.Verge] in
            let length=distance(b.a,b.b), u=(b.b-b.a)/length, count=max(1,Int((length/0.62).rounded()))
            return (0..<count).map {
                let p=b.a+u*(length*(Double($0)+0.5)/Double(count))
                var section=World.Verge([p.x,p.y,b.height,0.47,u.x,u.y],alongScale:0.46)
                section.clipped=length/Double(count)
                return section
            }
        }
    }
}

extension World {
    /// A shallow tiled roof across the whole front, above the ground floor.
    func tiledStrip(_ home:Home,_ low:Double,_ high:Double,_ ground:Double) {
        let span=distance(home.a,home.b), tile=0x554847, white=0xe6e1d3
        parkMesh(home.point(span/2,0),home.u) { f in
            f.m.offset=ground
            let l = -span/2-0.05, r=span/2+0.05, depth=0.66
            let slope=normalize(V(0,depth,high-low))
            f.m.quad(f.pos(l,depth,low),f.pos(r,depth,low),f.pos(r,0.01,high),f.pos(l,0.01,high),tile)
            // Close the two ends and the soffit.
            for x in [l,r] {
                f.m.tri(f.pos(x,0.01,low-0.02),f.pos(x,depth,low),f.pos(x,0.01,high),white)
                f.m.tri(f.pos(x,0.01,high),f.pos(x,depth,low),f.pos(x,0.01,low-0.02),white)
            }
            f.box(0,depth/2,r-l,depth,low-0.05,low-0.015,white)
            f.box(0,depth+0.012,r-l,0.03,low-0.13,low+0.02,white)
            f.box(0,depth+0.07,r-l,0.10,low-0.05,low+0.035,0x342f2b)
            // Raised lower edge of each tile course.
            let run=hypot(depth,high-low), courses=Int(run/0.15)
            for i in 1..<max(2,courses) {
                let t=Double(i)/Double(courses), z=depth*(1-t)+slope.z*0.012, y=low+(high-low)*t+0.012
                f.box(0,z,r-l,0.022,y-0.012,y+0.004,0x403735)
            }
            f.box(0,0.03,r-l,0.05,high-0.03,high+0.05,0x77746f)
        }
    }
    /// End walls usually carry one small landing window, or none.
    func gableEnd(_ home:Home,_ b:Building,_ m:Batch,_ a:P,_ c:P,_ height:Double,_ ground:Double,_ peak:Double) {
        let length=distance(a,c), u=(c-a)/length, n=P(-u.y,u.x)
        let seed=b.id+(dot(u,home.n)>0 ? 1:0)
        if MapleRoad.ids.contains(b.id) {
            let mid=(a+c)/2
            mapleBrick(Front(m,mid,u),length,survey.height(mid)-ground+0.065,height)
        }
        guard length>3.4 && seed%3 != 0 else {return}
        let mid=a+u*(length*(seed%2==0 ? 0.44:0.58)), base=survey.height(mid)-ground+0.065
        let upper=Home.upperWindow(base,height,peak)
        let top=upper?.upperBound ?? min(base+2.16,height-0.3), low=top-1.02
        guard low>base+0.7 else {return}
        let f=Front(m,mid+n*0.004,u), white=MapleRoad.ids.contains(b.id) ? MapleRoad.timber:0xe6e1d3
        f.panel(0,0.02,0.84,low-0.05,top+0.05,white)
        f.panel(0,0.031,0.72,low+0.03,top-0.03,0x344451)
        f.box(0,0.07,0.92,0.12,low-0.1,low-0.03,white)
        let key=PKey(floor(mid/32))
        if joinery[key]==nil {joinery[key]=Batch()}
        let fine=joinery[key]!
        fine.offset=ground
        let j=Front(fine,mid-(P(key)*32+16),u)
        for x in [-0.39,0.39] {j.box(x,0.05,0.07,0.06,low-0.03,top+0.03,white)}
        for y in [low,top] {j.box(0,0.05,0.71,0.06,y-0.03,y+0.03,white)}
        j.box(0,0.05,0.71,0.05,top-0.34,top-0.295,white)
        j.panel(0,0.024,0.98,top+0.05,top+0.17,0x704534)
    }
    func frontages(_ buildings:[Building]) {
        let plans=Dictionary(buildings.map{($0.id,$0)},uniquingKeysWith:{a,_ in a})
        var stacks=0
        for c in Frontages.local.chimneys {
            // A dedicated model may have replaced this house.
            guard let b=plans[c.home], let home=homes[c.home], homeFaces[c.home] != nil else {continue}
            // On a single house or a pair, a stack that was seen replaces the lidar's.
            if home.runs.count<3, let own=Areas.houses[c.home], own.basis=="viewed", own.shapes?.contains(where:{$0.hasPrefix("chimney")}) == true {continue}
            if Areas.houses[c.home]?.chimneys==false {continue}
            let p=P(c.x,c.z)
            if solarArrays.contains(where:{$0.building==b.id && distance(P($0.centre.x,$0.centre.z),p)<1.2 || $0.centres.contains{distance(P($0.x,$0.z),p)<1.45}}) {continue}
            let base=survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))
            stacks+=1
            parkMesh(p,home.u) { f in
                f.m.offset=base
                let brick=home.brick(c.home)
                f.box(0,0,0.60,0.86,c.low,c.high,brick)
                f.box(0,0,0.68,0.94,c.high-0.2,c.high-0.11,0x7d4838)
                f.box(0,0,0.64,0.90,c.high-0.02,c.high+0.05,0xb49269)
                for z in c.home%3==0 ? [0.0]:[-0.21,0.21] {
                    f.rod(f.pos(0,z,c.high+0.04),f.pos(0,z,c.high+0.36),0.105,0xb0603f,6)
                }
            }
            tile(p).offset=0
        }
        for (a,b,height) in Frontages.fences {
            let length=distance(a,b), u=(b-a)/length, steps=max(1,Int(ceil(length/1.83))), run=length/Double(steps)
            for i in 0..<steps {
                parkMesh(a+u*(run*(Double(i)+0.5)),u,material:.wood) { f in
                    f.box(0,0,run,0.03,0.12,height,0x7b6a57)
                    for k in 0..<Int(run/0.15) {f.box((Double(k)+0.5)*0.15-run/2,0.02,0.012,0.03,0.12,height,0x5d4f40)}
                    f.box(0,0,run,0.05,0,0.14,0x8f8a80)
                    f.box(-run/2,0,0.1,0.1,-0.2,height+0.05,0x6b5b4a)
                }
            }
            barrier(a,b,0.05)
            tile(a).offset=0
        }
        var walls=0
        for b in Frontages.local.boundaries where b.home==0 || homeFaces[b.home] != nil {
            let length=distance(b.a,b.b), u=(b.b-b.a)/length
            // Follow the ground in short level steps.
            let steps=max(1,Int(ceil(length/1.8))), run=length/Double(steps)
            var open=[Bool](repeating:false,count:steps)
            for i in 0..<steps {
                let p=b.a+u*(run*(Double(i)+0.5))
                // Leave the way to a local garage open.
                if !b.hedge && Areas.covered(p,run*0.4) {open[i]=true;continue}
                let ends=[-0.5,0.5].map{survey.height(p+u*run*$0)-survey.height(p)}
                let low=ends.min()!-0.2, top=b.height+(ends[0]+ends[1])/2
                if b.hedge {
                    // A dark core behind the leaf cards closes the gaps.
                    parkMesh(p,u,material:.grass) {$0.box(0,0,run+0.02,0.40,low,top-0.13,0x2c3a20)}
                } else {
                    parkMesh(p,u) { f in
                        // A painted house still has a brick wall.
                        let wall=b.stone==true ? 0xb3a88f:Areas.houses[b.home]?.painted(0)==true ? 0xa05039:homes[b.home]!.brick(b.home)
                        f.box(0,0,run,b.stone==true ? 0.3:0.215,low,top-0.06,wall)
                        f.box(0,0,run+0.02,b.stone==true ? 0.33:0.27,top-0.06,top,b.stone==true ? 0xc0b69f:[0x8b5a44,0xb0a897][b.home%2])
                    }
                }
            }
            if !b.hedge {
                walls+=1
                if !open.contains(true) {barrier(b.a,b.b,0.13)}
                else {for i in 0..<steps where !open[i] {barrier(b.a+u*(run*Double(i)),b.a+u*(run*Double(i+1)),0.13)}}
            }
        }
        print("Measured frontages: \(stacks) chimney stacks, \(walls) garden walls, \(Frontages.local.boundaries.filter(\.hedge).count) hedges")
    }
}

func checkFrontages(_ world:World) {
    let f=Frontages.local
    precondition(f.tiled.count==18)
    for id in f.tiled {
        // The strip stops shots well above head height and leaves the way in clear.
        let home=world.homes[id]!, middle=home.point(distance(home.a,home.b)/2,0.4), ground=world.survey.height(middle)
        let hit=world.contact(v(middle,ground+5),v(middle,ground+1.9))!
        precondition(hit.point.y-ground>2.2 && hit.point.y-ground<4.4,"Tiled strip at \(hit.point.y-ground)")
    }
    precondition(f.chimneys.count>250 && f.boundaries.count>100)
    for c in f.chimneys {precondition(c.high-c.low>1.2 && c.high-c.low<2.6 && c.high<18)}
    for b in f.boundaries where !b.hedge && world.homeFaces[b.home] != nil {
        precondition(!world.clear((b.a+b.b)/2) || Areas.covered((b.a+b.b)/2,1),"Garden wall does not block walking")
    }
    print("Validated \(f.chimneys.count) chimney stacks and \(f.boundaries.count) front boundaries")
}
