import Foundation
import simd

// Southern Road Recreation Ground. The two short returns stand behind
// the breaks in the long rail, leaving offset pedestrian entrances.
enum Rec {
    static let lines=[
        (P(-158.62,165.02),P(-173.99,232.21)), // 587863726
        (P(-174.38,234.54),P(-187.28,313.71)), // 587863728
        (P(-187.47,314.94),P(-192.48,347.10)), // 587863730
        (P(-192.48,347.10),P(-289.86,326.06)), // 587863731
        (P(-175.21,232.57),P(-175.40,233.80)), // 587863723
        (P(-188.27,313.61),P(-187.92,314.35))  // 587863729
    ]
    // LiDAR locates crowns, not trunk bases. Keep the four measured
    // canopies straddling a rail and lean their trunks in from the field.
    static func root(_ crown:P)->P {
        guard (-291 ... -157).contains(crown.x), (164 ... 348).contains(crown.y) else {return crown}
        for (a,b) in lines.prefix(4) {
            let axis=normalize(b-a), side=P(-axis.y,axis.x)
            let along=dot(crown-a,axis), offset=dot(crown-a,side)
            if along>=0 && along<=distance(a,b) && abs(offset)<0.38 {
                return crown+side*(0.62-offset)
            }
        }
        return crown
    }
    static let seats=[
        (P(-174.52,228.95),P(-0.23,1)),(P(-181.09,267.79),P(-0.16,1)),
        (P(-292.14,292.92),P(0,-1)),(P(-275.35,193.04),P(0.35,-1))
    ]
    static let bins=[P(-161.07,161.41),P(-175.82,236.66),P(-188.57,314.19),P(-274.56,187.35)]
    static let dogBins=[P(-176.97,243.33),P(-287.81,180.14)]
    static let levels=[0.22,0.49,0.83,1.13]
}

extension World {
    func recreationGround() {
        for (index,line) in Rec.lines.enumerated() {
            let (a,b)=line, span=distance(a,b), count=max(1,Int((span/1.65).rounded()))
            let u=normalize(b-a), step=span/Double(count)
            barrier(a,b,0.032)
            // Split by bay so each section culls with its own terrain tile.
            for j in 0..<count {
                let p=a+u*(Double(j)*step), rise=survey.height(p+u*step)-survey.height(p)
                parkMesh(p,u,material:.metal) { f in
                    let ink=0x343b38, collar=0x535955
                    func post(_ x:Double,_ h:Double) {
                        f.rod(f.pos(x,0,h-0.09),f.pos(x,0,h+1.155),0.027,ink,8)
                        f.rod(f.pos(x,0,h+1.14),f.pos(x,0,h+1.16),0.04,collar,8)
                        for y in Rec.levels {
                            f.rod(f.pos(x,0,h+y-0.032),f.pos(x,0,h+y+0.032),0.036,collar,8)
                        }
                    }
                    if j>0 || index != 3 {post(0,0)}
                    if j==count-1 {post(step,rise)}
                    for h in Rec.levels {
                        f.rod(f.pos(0,0,h),f.pos(step,0,h+rise),0.019,ink,8)
                    }
                }
            }
        }
        for (p,axis) in Rec.seats {
            let u=normalize(axis)
            barrier(p-u*0.78,p+u*0.78,0.24)
            parkMesh(p,u,material:.metal) { f in
                f.castSeat()
                for s in [-0.78,0.78] {
                    f.rod(f.pos(s,-0.175,0.39),f.pos(s,-0.32,0.927),0.023,0x303432)
                }
                for j in 0..<4 {
                    let h=0.548+Double(j)*0.097, z = -0.17-(h-0.39)*0.27+0.03
                    f.m.timber=(f.pos(0,z,h),v(u,0))
                    f.box(0,z,1.804,0.04,h,h+0.087,j%2==0 ? 0x978275:0xa59384)
                    f.m.timber=nil
                }
            }
        }
        for p in Rec.bins {
            barrier(p,p,0.305)
            parkMesh(p,P(-0.16,1),material:.metal) {$0.litterBin()}
        }
        for p in Rec.dogBins {
            barrier(p,p,0.205)
            parkMesh(p,P(-0.16,1),material:.metal) { f in
                f.rod(f.pos(0,-0.15,-0.105),f.pos(0,-0.15,1.067),0.042,0x42413e)
                f.box(0,0,0.345,0.265,0.46,0.965,0x922d29)
                f.box(0,0,0.374,0.284,0.965,1.015,0x70231c)
                f.box(0,0.143,0.125,0.028,0.913,0.941,0x312c29)
                f.sign("DOG WASTE",0.278,0.046,0.134,0.782,0xede9dc)
            }
        }
    }
}

func checkRecreation() {
    for crown in [P(-172.46,225.63),P(-176.77,247.58),P(-247.02,335.63),P(-195.16,346.36)] {
        let p=Rec.root(crown)
        precondition(p != crown && !world.clear(p))
        precondition(world.trunks[PKey(floor(p/20))]?.contains(where: {distance($0.0,p)<0.001})==true)
    }
    for road in world.town.roads where road.grass==true {
        for (a,b) in zip(road.points,road.points.dropFirst()) {
            precondition(world.groundKind((a+b)/2) == .grass)
        }
    }
    for (a,b) in Rec.lines {
        let u=normalize(b-a), n=P(-u.y,u.x), p=a+u*0.31
        precondition(!world.clear(p))
        let rise=(world.survey.height(p)-world.survey.height(a))
        for h in Rec.levels+[0.65] {
            let y=world.survey.height(a)+rise+h
            let hit=world.contact(v(p+n*0.15,y),v(p-n*0.15,y))
            precondition(h==0.65 ? hit==nil:hit?.material == .metal)
        }
    }
    for (p,_) in Rec.seats {
        precondition(!world.clear(p))
        precondition(world.contact(world.survey.point(p,0.69),world.survey.point(p,0.4))?.material == .wood)
    }
    for route in [
        [P(-172,233.6),P(-174.52,233.17),P(-174.68,232.04),P(-176.5,231.88)],
        [P(-185,314.68),P(-187.45,314.30),P(-187.79,313.65),P(-187.87,313.09),P(-189.4,312.76)]
    ] {
        for (a,b) in zip(route,route.dropFirst()) {
            for j in 0...100 {
                let p=a+(b-a)*Double(j)/100
                precondition(world.clear(p))
            }
        }
        // Replay both approaches with a walking-speed stick input, including
        // acceleration and the normal axis-by-axis resolution against posts.
        for points in [route,Array(route.reversed())] {
            var walk=Run(exploring:true)
            walk.position=points[0]
            for destination in points.dropFirst() {
                for _ in 0..<420 {
                    let delta=destination-walk.position
                    if length(delta)<0.02 {break}
                    let input=delta*min(1.7,0.44/length(delta))
                    _=walk.advance(Run.step,Controls(move:P(dot(input,walk.right),dot(input,walk.forward))))
                }
                precondition(distance(walk.position,destination)<0.02)
            }
        }
    }
    print("Validated Southern Road grass paths, open rails, seats and both offset entrances")
}
