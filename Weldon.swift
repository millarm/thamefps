import simd

struct WeldonWing:Decodable {
    let x,half,depth,peak:Double
    let garage:Bool
    let driveEnd:P?
    func plan(_ h:Home)->[P] {
        [h.point(x-half,0),h.point(x+half,0),h.point(x+half,depth),h.point(x-half,depth)]
    }
}

extension World {
    func weldonWing(_ home:Home,_ id:Int,_ wing:WeldonWing,_ probe:Int) {
        for (a,b) in edges(wing.plan(home)) {barrier(a,b,0)}
        let mouth=home.point(wing.x,wing.depth)
        if let end=wing.driveEnd {
            ribbon(mouth-home.n*0.14,end,2.96,0.043,0x645951)
            ribbon(mouth-home.n*0.10,end,2.75,0.047,0x98675a)
        }
        if home.runs[0]==0 {
            // The pavement turns past the last front door.
            let turn=home.point(4.95,6.20)
            ribbon(home.point(4.95,0),turn+home.n*0.22,0.97,0.043,0xa29785)
            ribbon(turn,P(826.71,66.02),0.97,0.042,0xa29785)
        }
        frontGable(home,id,mouth,wing.depth,wing.half,wing.peak,
                   paint:id%2==0 ? 0x51727e:0x753e33,bayProbe:wing.garage ? nil:probe)
    }

    func weldonWindow(_ f:Front,_ id:Int,_ probe:Int,_ brick:Int,_ frame:Int) {
        f.box(0,-0.107,2.62,0.214,-0.38,0.76,brick)
        f.box(0,0.04,2.81,0.27,0.70,0.79,0xd4c4a8)
        f.m.contactFinish(.glass)
        f.box(0,0,2.60,0.104,0.78,2.21,0x344451)
        windows.add(residential.probes[probe],probe,f,0,2.59,0.78,2.21,id)
        f.m.contactFinish(.wood)
        for x in [-1.27,-0.64,0.64,1.27] {
            f.box(x,0.081,0.073,0.084,0.78,2.21,frame)
        }
        for y in [0.818,2.175] {f.box(0,0.082,2.59,0.09,y-0.036,y+0.036,frame)}
        for x in [-0.95,0.95] {
            f.box(x,0.081,0.64,0.08,1.79,1.848,frame)
            f.box(x,0.128,0.125,0.024,1.857,1.875,0x5d5243)
        }
    }
}

enum Weldon {
    static func check(_ world:World) {
        let ids=[9100004450,9100004452,9000000445,9100004454,9100004456,9100004459]
        for (i,key) in ids.enumerated() {
            let home=world.homes[key]!, wing=home.wing!, roof=world.roofs[key]!
            precondition(roof.kind=="gable" && roof.base>4.7)
            let ridge=roof.vertices.filter{$0.z>1}.map{P($0.x,$0.y)}
            precondition(abs(dot(normalize(ridge[1]-ridge[0]),i==0 ? home.n:home.u))>0.999)
            let mouth=home.point(wing.x,wing.depth)
            let base=world.survey.height(mouth)
            let eye=v(mouth+home.n*1.6+home.u*0.3,base+1.4)
            let hit=world.contact(eye,eye-v(home.n,0)*2)!
            precondition(hit.material == (wing.garage ? .metal:.glass))
            precondition(abs(dot(P(hit.point.x,hit.point.z)-mouth,home.n))<0.08)
            if let end=wing.driveEnd {
                for j in 1...20 {
                    let p=mouth+(end-mouth)*(Double(j)/20)
                    if distance(p,mouth)>0.42 {precondition(world.clear(p))}
                }
            }
            let centre=mouth-home.n*0.91
            precondition(!world.clear(centre) && !world.clear(mouth))
            let cap=world.contact(v(centre,base+6),v(centre,base+1))!
            precondition(abs(cap.point.y-base-wing.peak)<0.15)
            let door=distance(home.b,home.a)*(key%2==0 ? 0.763:0.237)
            var player=Run(exploring:true)
            player.position=home.point(door,i==0 ? 6.2:home.runs[0])
            player.yaw=atan2(home.n.x,home.n.y)
            for _ in 0..<650 {
                if dot(player.position-home.a,home.n)<0.64 {break}
                _=player.advance(Run.step,Controls(move:P(0,1)))
            }
            precondition(distance(player.position,home.point(door,0.64))<0.1,"Door \(i) at \(player.position)")
            if i>0 {
                let previous=world.homes[ids[i-1]]!
                let mid=(previous.b+home.a)/2
                for j in -25...45 {
                    precondition(world.clear(mid-home.n*(0.2*Double(j))),"Gap \(i), sample \(j)")
                }
            }
        }
        print("Verified six Weldon Way ridges, roof and frontage impacts, door approaches and five gaps")
    }
}
