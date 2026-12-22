import Foundation
import simd

/// Chimneys and front boundaries measured from open lidar by frontages.py,
/// and the plainer end walls of ordinary houses.
struct Frontages:Decodable {
    struct Stack:Decodable {let home:Int, x,z,low,high:Double}
    struct Boundary:Decodable {let a,b:P, height:Double, hedge:Bool, home:Int}
    let chimneys:[Stack], boundaries:[Boundary]
    static var local=Frontages(chimneys:[],boundaries:[])
    static func load(_ folder:URL) throws {
        local=try JSONDecoder().decode(Frontages.self,from:Data(contentsOf:folder.appendingPathComponent("frontages.json")))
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
    /// End walls usually carry one small landing window, or none.
    func gableEnd(_ home:Home,_ b:Building,_ m:Batch,_ a:P,_ c:P,_ height:Double,_ ground:Double,_ peak:Double) {
        let length=distance(a,c), u=(c-a)/length, n=P(-u.y,u.x)
        let seed=b.id+(dot(u,home.n)>0 ? 1:0)
        guard length>3.4 && seed%3 != 0 else {return}
        let mid=a+u*(length*(seed%2==0 ? 0.44:0.58)), base=survey.height(mid)-ground+0.065
        let upper=Home.upperWindow(base,height,peak)
        let top=upper?.upperBound ?? min(base+2.16,height-0.3), low=top-1.02
        guard low>base+0.7 else {return}
        let f=Front(m,mid+n*0.004,u), white=0xe6e1d3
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
        var walls=0
        for b in Frontages.local.boundaries where homeFaces[b.home] != nil {
            let length=distance(b.a,b.b), u=(b.b-b.a)/length
            // Follow the ground in short level steps.
            let steps=max(1,Int(ceil(length/1.8))), run=length/Double(steps)
            for i in 0..<steps {
                let p=b.a+u*(run*(Double(i)+0.5))
                let ends=[-0.5,0.5].map{survey.height(p+u*run*$0)-survey.height(p)}
                let low=ends.min()!-0.2, top=b.height+(ends[0]+ends[1])/2
                if b.hedge {
                    // A dark core behind the leaf cards closes the gaps.
                    parkMesh(p,u,material:.grass) {$0.box(0,0,run+0.02,0.40,low,top-0.13,0x2c3a20)}
                } else {
                    parkMesh(p,u) { f in
                        f.box(0,0,run,0.215,low,top-0.06,homes[b.home]!.brick(b.home))
                        f.box(0,0,run+0.02,0.27,top-0.06,top,[0x8b5a44,0xb0a897][b.home%2])
                    }
                }
            }
            if !b.hedge {walls+=1;barrier(b.a,b.b,0.13)}
        }
        print("Measured frontages: \(stacks) chimney stacks, \(walls) garden walls, \(Frontages.local.boundaries.filter(\.hedge).count) hedges")
    }
}

func checkFrontages(_ world:World) {
    let f=Frontages.local
    precondition(f.chimneys.count>250 && f.boundaries.count>100)
    for c in f.chimneys {precondition(c.high-c.low>1.2 && c.high-c.low<2.6 && c.high<18)}
    for b in f.boundaries where !b.hedge && world.homeFaces[b.home] != nil {
        precondition(!world.clear((b.a+b.b)/2),"Garden wall does not block walking")
    }
    print("Validated \(f.chimneys.count) chimney stacks and \(f.boundaries.count) front boundaries")
}
