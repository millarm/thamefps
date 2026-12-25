import Foundation
import simd

/// Footpath steps that the map marks and the churchyard wall beside one of
/// them. The treads follow the game's ground, which is smoother than the real
/// banks, so a flight can have fewer and lower steps than in life.
enum Steps {
    enum Kind {case concrete, stone, timber}
    struct Flight {
        let foot, head:P, count:Int, half:Double, kind:Kind
        var u:P {normalize(head-foot)}
        var length:Double {distance(foot,head)}
        func point(_ d:Double,_ x:Double=0)->P {let q=u;return foot+q*d+P(-q.y,q.x)*x}
    }
    static let flights=[
        // Brookside to the garage court, OSM way 40413703.
        Flight(foot:P(108.9,-503.7),head:P(109.05,-508.5),count:4,half:1.0,kind:.concrete),
        // Priest End to the churchyard, way 1320045206.
        Flight(foot:P(-285.0,-412.2),head:P(-282.85,-408.76),count:4,half:0.85,kind:.stone),
        // Banks beside Cuttle Brook, ways 40467395 and 40467402.
        Flight(foot:P(-403.09,372.12),head:P(-397.3,366.5),count:7,half:0.82,kind:.timber),
        Flight(foot:P(-510.6,465.2),head:P(-506.9,470.13),count:7,half:0.82,kind:.timber)]
    struct Station:Decodable {
        let p:P, top:Double
        init(from decoder:Decoder) throws {
            var row=try decoder.unkeyedContainer()
            p=P(try row.decode(Double.self),try row.decode(Double.self));top=try row.decode(Double.self)
        }
    }
    static var wall=[[Station]](), panels=[(P,P,Double)]()
    static func load(_ folder:URL) throws {
        wall=try JSONDecoder().decode([[Station]].self,from:Data(contentsOf:folder.appendingPathComponent("churchyard_wall.json")))
    }
}

extension World {
    /// Height of the paved path over the ground, with the treads just above it.
    private func treadLevel(_ f:Steps.Flight,_ d:Double)->Double {
        survey.height(f.point(d))+streetRise(f.point(d))+0.014
    }
    func footpathSteps() {
        for f in Steps.flights {
            let run=f.length/Double(f.count), base=survey.height(f.foot)
            let tops=(1...f.count).map {treadLevel(f,run*Double($0))-base}
            let across=f.half*2, first=treadLevel(f,0)-base
            turf.exclude([f.point(0,-f.half-0.1),f.point(f.length,-f.half-0.1),f.point(f.length,f.half+0.1),f.point(0,f.half+0.1)])
            parkMesh(f.foot,f.u,material:f.kind == .timber ? .wood:.stone) {g in
                for (i,top) in tops.enumerated() {
                    let x=run*(Double(i)+0.5), low=(i==0 ? first:tops[i-1])-0.5
                    switch f.kind {
                    case .concrete:
                        g.box(x,0,run,across,low,top,0x9a968c)
                        g.box(run*Double(i)+0.03,0,0.07,across,top-0.05,top+0.003,0xc4c0b4)
                    case .stone:
                        // Worn slabs that overhang the riser below.
                        g.box(x,0,run,across,low,top-0.05,0x837a69)
                        g.box(x-0.02,0,run+0.02,across+0.05*sin(Double(i)*2.3),top-0.05,top,0xa59b87)
                    case .timber:
                        g.box(x+0.05,0,run-0.1,across-0.1,low,top-0.012,0x8c806a)
                        g.box(run*Double(i)+0.05,0,0.1,across+0.16,low,top,0x6d573f)
                        for s in [-1.0,1.0] {g.box(run*Double(i)-0.03,s*(f.half-0.12),0.06,0.06,low,top-0.03,0x59462f)}
                    }
                }
            }
        }
        brooksideRamp(Steps.flights[0])
        churchyardWall()
    }

    /// A second way up beside the Brookside steps, with galvanised rails.
    private func brooksideRamp(_ f:Steps.Flight) {
        let steel=0x9ba1a1, inner = -f.half-0.08, outer = -f.half-1.48, last=f.length+0.1
        func y(_ d:Double,_ x:Double)->Double {
            max(survey.height(f.point(d,x)),survey.height(f.point(d,inner)))+0.1
        }
        turf.exclude([f.point(-0.3,outer-0.1),f.point(last,outer-0.1),f.point(last,inner),f.point(-0.3,inner)])
        let pieces=8, base=survey.height(f.foot)
        parkMesh(f.foot,f.u) {g in
            for i in 0..<pieces {
                let a = -0.3+(last+0.3)*Double(i)/Double(pieces), b = -0.3+(last+0.3)*Double(i+1)/Double(pieces)
                let ya=y(a,outer)-base, yb=y(b,outer)-base
                let q=[g.pos(a,outer,ya),g.pos(b,outer,yb),g.pos(b,inner,yb),g.pos(a,inner,ya)]
                g.m.quad(q[0],q[3],q[2],q[1],0x8d897f)
                let down=V(0,0.5,0)
                g.m.quad(q[0],q[1],q[1]-down,q[0]-down,0x8d897f)
                g.m.quad(q[2],q[3],q[3]-down,q[2]-down,0x8d897f)
            }
        }
        for x in [outer+0.06,inner-0.02,f.half-0.06] {
            parkMesh(f.foot,f.u,material:.metal) {g in
                func rail(_ d:Double,_ h:Double)->V {
                    g.pos(d,x,(x>0 ? treadLevel(f,min(max(d,0),f.length)):y(d,x))-base+h)
                }
                let posts=4
                for i in 0...posts {
                    let d=f.length*Double(i)/Double(posts)
                    g.rod(rail(d,-0.2),rail(d,0.98),0.024,steel)
                    if i>0 {
                        let c=f.length*Double(i-1)/Double(posts)
                        for h in x>0 ? [0.98]:[0.52,0.98] {g.rod(rail(c,h),rail(d,h),0.024,steel)}
                    }
                }
            }
            barrier(f.point(0,x),f.point(f.length,x),0.03)
        }
    }

    private func churchyardWall() {
        var length=0.0
        for run in Steps.wall {
            for (i,(a,b)) in zip(run,run.dropFirst()).enumerated() {
                let span=distance(a.p,b.p), u=(b.p-a.p)/span, p=(a.p+b.p)/2
                // Follow the churchyard level, but leave a wall to see where
                // the game's ground rises sooner than the real bank.
                let ground=survey.height(p), top=max((a.top+b.top)/2-survey.datum-ground,0.62)
                let low=min(survey.height(a.p),survey.height(b.p))-ground-0.3
                parkMesh(p,u) {g in
                    g.m.weathered=true
                    g.box(0,0,span+0.05,0.42,low,top-0.07,[0x857a69,0x8b806e,0x7e7464][i%3])
                    g.box(0,0,span+0.05,0.5,top-0.08,top+0.015*sin(Double(i)*1.7),0x9b917e)
                    g.m.weathered=false
                }
                barrier(a.p,b.p,0.25)
                Steps.panels.append((p,P(-u.y,u.x),top))
                length+=span
            }
        }
        print("Footpath steps: \(Steps.flights.count) flights. Churchyard wall: \(Int(length)) m")
    }
}

func checkSteps() {
    for f in Steps.flights {
        let run=f.length/Double(f.count)
        var last = -Double.infinity
        for i in 0..<f.count {
            let p=f.point(run*(Double(i)+0.5)), g=world.survey.height(p)
            let hit=world.contact(v(p,g+1.6),v(p,g-0.4))!
            precondition(hit.material == (f.kind == .timber ? .wood:.stone),"Step \(i) at \(p) is \(hit.material)")
            precondition(hit.point.y>last+0.03 && hit.point.y-g<0.36,"Step \(i) at \(p) is \(hit.point.y-g) m high")
            last=hit.point.y
        }
        // Walk up and down the middle, and past both ends.
        for i in 0...Int((f.length+1)/0.2) {
            let p=f.point(Double(i)*0.2-0.5)
            precondition(world.clear(p),"Blocked steps at \(p)")
        }
    }
    precondition(Steps.panels.count>100)
    for (p,n,top) in Steps.panels {
        precondition(!world.clear(p) && (0.6...1.9).contains(top),"Churchyard wall \(top) m at \(p)")
        let eye=world.survey.height(p)+top*0.6
        precondition(!world.unobstructed(v(p+n*0.8,eye),v(p-n*0.8,eye)),"See-through churchyard wall at \(p)")
    }
    print("Validated \(Steps.flights.count) flights of steps and \(Steps.panels.count) sections of churchyard wall")
}
