import Foundation
import simd

/// Thame Town Cricket Club at Church Meadow. The 2022 ground model shows
/// the table as a raised rectangle, 41 by 24 m, turned six degrees.
enum ChurchMeadow {
    static let square=P(-79.0,-341.5), u=normalize(P(40.4,4.2)), n=P(-u.y,u.x)
    static let half=P(20.6,12.1)
    static let outfield=P(-78,-347), radius=58.0
    static func at(_ x:Double,_ z:Double)->P {square+u*x+n*z}
    /// Raised first returns fix the cage at 3.7 m high.
    static let nets=P(-176.5,-297.5), lane=3.4, bay=33.0
    static let netAxis=normalize(P(-1.2,-32.6)) // towards the bowlers
    static func net(_ x:Double,_ z:Double)->P {nets+P(-netAxis.y,netAxis.x)*x+netAxis*z}
    /// OSM burial ground edge. The kissing gate is node 1129497025.
    static let wall=[P(-155.7,-338.4),P(-151.8,-359.8),P(-136.5,-440.6)]
    static let gate=P(-151.8,-359.8)+normalize(P(15.3,-80.8))*0.9
    static let screens=[(P(-49.1,-409.3),5.2,3.6),(P(-86.6,-269.4),4.2,2.4)]
    /// The survey fitted tree crowns to first returns from the netting.
    static func cage(_ p:P)->Bool {
        let q=p-nets
        return abs(dot(q,netAxis))<bay/2+1.6 && abs(dot(q,P(-netAxis.y,netAxis.x)))<lane*2+1.6
    }
    static func clear(_ survey:inout Survey) {
        for i in survey.trees.indices.reversed() where cage(P(survey.trees[i].x,survey.trees[i].y)) {
            survey.trees.remove(at:i);survey.radii.remove(at:i);survey.crowns.remove(at:i)
        }
    }
    static func near(_ p:P)->Bool {p.x > -190 && p.x < -10 && p.y > -450 && p.y < -260}
    static func grass(_ p:P)->Bool {near(p) && distance_squared(p,outfield)<radius*radius}
}

/// Courts and green between Hampden Avenue and Queens Road, and the
/// asphalt court at Lord Williams's Lower School, from their OSM outlines.
enum Courts {
    static let corner=P(879.9,423.7), u=normalize(P(79.9,41.8)), n=P(-u.y,u.x)
    static let size=P(90.17,35.44), divider=33.6
    static func at(_ x:Double,_ z:Double)->P {corner+u*x+n*z}
    /// Two courts west of the fence and three to the east.
    static let centres=[8.7,24.6,43.0,61.6,80.4]
    static let gates=[(P(2.0,35.44),P(3.2,35.44)),(P(36.2,35.44),P(37.4,35.44))]
    static let green=P(844.6,425.7), greenHalf=18.6
    static func bowl(_ x:Double,_ z:Double)->P {green+u*x+n*z}
    static let school=P(1064.4,335.6), su=normalize(P(-36.2,80.8)), sn=P(-su.y,su.x)
    static func yard(_ x:Double,_ z:Double)->P {school+su*x-sn*z}
    static let yardSize=P(88.4,33.3)
    static func grass(_ p:P)->Bool {
        let q=p-green
        return abs(dot(q,u))<greenHalf && abs(dot(q,n))<greenHalf
    }
}

extension World {
    /// Groundsheet polygons need a consistent winding for the footing index.
    private func court(_ p:[P],_ rise:Double,_ tint:Int) {
        let area=edges(p).reduce(0.0){$0+$1.0.x*$1.1.y-$1.1.x*$1.0.y}
        groundPolygon(area>0 ? p:p.reversed(),rise,tint)
    }
    private func chainLink(_ a:P,_ b:P,_ high:Double,_ tint:Int=0x33483f) {
        let count=max(1,Int((distance(a,b)/3).rounded(.up)))
        barrier(a,b,0.04)
        for i in 0..<count {
            let p=a+(b-a)*Double(i)/Double(count), q=a+(b-a)*Double(i+1)/Double(count)
            let w=distance(p,q), rise=survey.height(q)-survey.height(p)
            parkMesh(p,q-p,material:.metal) { f in
                f.rod(f.pos(0,0,-0.06),f.pos(0,0,high),0.03,tint,6)
                if i==count-1 {f.rod(f.pos(w,0,rise-0.06),f.pos(w,0,rise+high),0.03,tint,6)}
                for y in [0.06,high/2,high-0.03] {
                    f.rod(f.pos(0,0,y),f.pos(w,0,y+rise),y>high/2 ? 0.02:0.007,tint,5)
                }
            }
            // The fabric is visual only, so pulses pass through its openings.
            let m=tile(p), f=Front(m,p,q-p)
            m.offset=survey.height(p)
            let step=0.12
            for k in -Int(high/step)...Int(w/step) {
                for s in [0.0,1.0] {
                    // Clip each diagonal strand to the bay.
                    let x=Double(k)*step, lo=max(0,-x), hi=min(high,w-x)
                    if hi-lo<0.05 {continue}
                    func pt(_ t:Double)->V {
                        let along=x+t, y=s==0 ? t:high-t
                        return f.pos(along,0,min(high,max(0.04,y))+rise*along/w)
                    }
                    let c=pt(lo),d=pt(hi), across=V(0,0.005,0)
                    m.quad(c,d,d+across,c+across,tint)
                }
            }
            m.offset=0
        }
    }

    func churchMeadow() {
        typealias M=ChurchMeadow
        // Mown bands parallel to the pitches, cut to the boundary circle.
        let bands=14, width=2*M.radius/Double(bands)
        for i in 0..<bands {
            let a = -M.radius+Double(i)*width, b=a+width
            func edge(_ x:Double)->Double {sqrt(max(0,M.radius*M.radius-x*x))}
            let steps=(0...4).map{a+(b-a)*Double($0)/4}
            let ring=steps.map{M.outfield+M.u*$0+M.n*edge($0)}+steps.reversed().map{M.outfield+M.u*$0-M.n*edge($0)}
            surface(ring,0.010,i%2==0 ? 0x638445:0x688948)
        }
        // White boundary line, broken only at the segment joins.
        for i in 0..<120 {
            let a=Double(i)*Double.pi/60, b=Double(i+1)*Double.pi/60
            ribbon(M.outfield+P(cos(a),sin(a))*M.radius,M.outfield+P(cos(b),sin(b))*M.radius,0.09,0.022,0xdedbc8)
        }
        let strips=13, w=2*M.half.x/Double(strips)
        for i in 0..<strips {
            let x = -M.half.x+Double(i)*w
            let tint=i==6 ? 0xb7a66f:(i==4 || i==9 ? 0xb7a66f:0x899453)
            surface([M.at(x,-M.half.y),M.at(x+w,-M.half.y),M.at(x+w,M.half.y),M.at(x,M.half.y)],0.017,tint)
        }
        func paint(_ a:P,_ b:P) {ribbon(M.at(a.x,a.y),M.at(b.x,b.y),0.055,0.026,0xe4e1d2)}
        for s in [-1.0,1.0] {
            paint(P(-1.32,s*10.06),P(1.32,s*10.06))
            paint(P(-1.83,s*8.84),P(1.83,s*8.84))
            for k in [-1.32,1.32] {paint(P(k,s*8.84),P(k,s*11.28))}
            let p=M.at(0,s*10.06)
            parkMesh(p,M.u,material:.wood) { f in
                for x in [-0.095,0,0.095] {f.rod(f.pos(x,0,-0.02),f.pos(x,0,0.711),0.018,0xd9bd86,7)}
                for x in [-0.049,0.049] {f.rod(f.pos(x-0.045,0,0.72),f.pos(x+0.045,0,0.72),0.010,0xcfae73,5)}
            }
        }
        for (p,wide,high) in M.screens {
            let u=normalize(P((M.square-p).y,-(M.square-p).x))
            barrier(p-u*wide/2,p+u*wide/2,0.34)
            parkMesh(p,u,material:.wood) { f in
                let slats=Int(high/0.2)
                for j in 1..<slats {
                    let y=Double(j)*high/Double(slats)
                    f.box(0,0,wide,0.03,y,y+high/Double(slats)-0.03,0xeeede6)
                }
                for x in [-wide/2+0.2,0,wide/2-0.2] {
                    f.box(x,-0.05,0.07,0.07,0.12,high,0xdad9d2)
                    f.rod(f.pos(x,-0.05,high*0.7),f.pos(x,-0.62,0.16),0.025,0xc9c9c2,5)
                    f.rod(f.pos(x-0.04,-0.36,0.14),f.pos(x+0.04,-0.36,0.14),0.14,0x2f3132,10)
                }
                f.box(0,-0.34,wide,0.07,0.13,0.20,0xc9c9c2)
            }
        }
        practiceNets()
        burialWall()
    }

    private func practiceNets() {
        typealias M=ChurchMeadow
        let half=M.lane*2, end=M.bay/2, high=3.7, steel=0x4a5450, cord=0x23312b
        court([M.net(-half,-end),M.net(half,-end),M.net(half,end),M.net(-half,end)],0.03,0x567a4c)
        for i in 0..<4 {
            let x = -half+(Double(i)+0.5)*M.lane
            for z in [-end+2.4,-end+2.4+17.68] {
                ribbon(M.net(x-1.2,z),M.net(x+1.2,z),0.05,0.045,0xe4e1d2)
            }
            let p=M.net(x,-end+1.2)
            parkMesh(p,P(-M.netAxis.y,M.netAxis.x),material:.wood) { f in
                for k in [-0.095,0,0.095] {f.rod(f.pos(k,0,0),f.pos(k,0,0.711),0.018,0xd9bd86,6)}
            }
        }
        // Batting ends and partitions. The bowlers' end stays open.
        var runs=[(M.net(-half,-end),M.net(half,-end))]
        for i in 0...4 {
            let x = -half+Double(i)*M.lane
            runs.append((M.net(x,-end),M.net(x,end)))
        }
        for (a,b) in runs {
            barrier(a,b,0.04)
            let count=Int((distance(a,b)/3.4).rounded(.up)), u=normalize(b-a), step=distance(a,b)/Double(count)
            for i in 0..<count {
                let p=a+u*(Double(i)*step), rise=survey.height(p+u*step)-survey.height(p)
                parkMesh(p,u,material:.metal) { f in
                    f.rod(f.pos(0,0,-0.05),f.pos(0,0,high),0.038,steel,7)
                    if i==count-1 {f.rod(f.pos(step,0,rise-0.05),f.pos(step,0,rise+high),0.038,steel,7)}
                    f.rod(f.pos(0,0,high),f.pos(step,0,high+rise),0.024,steel,6)
                }
                let m=tile(p), f=Front(m,p,u)
                m.offset=survey.height(p)
                for k in 0..<Int(step/0.2) {
                    let x=Double(k)*0.2
                    m.quad(f.pos(x,0,0.04+rise*x/step),f.pos(x+0.006,0,0.04+rise*x/step),f.pos(x+0.006,0,high+rise*x/step),f.pos(x,0,high+rise*x/step),cord)
                }
                for k in 1..<18 {
                    let y=Double(k)*0.2
                    m.quad(f.pos(0,0,y),f.pos(step,0,y+rise),f.pos(step,0,y+rise+0.006),f.pos(0,0,y+0.006),cord)
                }
                m.offset=0
            }
        }
        // Roof cords.
        for z in stride(from:-end,through:end,by:0.55) {
            let p=M.net(-half,z),q=M.net(half,z), m=tile(p)
            let a=survey.point(p,high),b=survey.point(q,high), d=v(M.netAxis*0.012,0)
            m.quad(a,b,b+d,a+d,cord)
        }
    }

    private func burialWall() {
        typealias M=ChurchMeadow
        let stone=0xb6a993, cap=0xa79b86
        for (index,(start,end)) in zip(M.wall,M.wall.dropFirst()).enumerated() {
            let u=normalize(end-start)
            // The entrance is 1.5 m wide just beyond the bend.
            var a=start, b=end
            if index==0 {b=end-u*0.05} else {a=M.gate+u*0.75}
            barrier(a,b,0.17)
            let count=Int((distance(a,b)/4).rounded(.up)), step=distance(a,b)/Double(count)
            for i in 0..<count {
                let p=a+u*(Double(i)*step), q=p+u*step
                let rise=survey.height(q)-survey.height(p)
                parkMesh(p,u) { f in
                    for z in [-0.17,0.17] {
                        f.m.quad(f.pos(0,z,-0.2),f.pos(step,z,rise-0.2),f.pos(step,z,rise+1.02),f.pos(0,z,1.02),stone)
                    }
                    for (x,h) in [(0.0,0.0),(step,rise)] {
                        f.m.quad(f.pos(x,-0.17,h-0.2),f.pos(x,0.17,h-0.2),f.pos(x,0.17,h+1.02),f.pos(x,-0.17,h+1.02),stone)
                    }
                    // Low ridged coping, set 4 cm proud of the faces.
                    let ring=[P(-0.21,1.02),P(-0.21,1.07),P(0,1.14),P(0.21,1.07),P(0.21,1.02)]
                    for (c,d) in edges(ring) {
                        f.m.quad(f.pos(0,c.x,c.y),f.pos(step,c.x,c.y+rise),f.pos(step,d.x,d.y+rise),f.pos(0,d.x,d.y),cap)
                    }
                }
            }
        }
        let u=normalize(M.wall[2]-M.wall[1])
        parkMesh(M.gate,u,material:.metal) { f in
            let iron=0x353b39
            for x in [-0.72,0.72] {f.rod(f.pos(x,0,-0.05),f.pos(x,0,1.25),0.035,iron,8)}
            // The leaf rests open along the burial ground side.
            for y in [0.18,0.5,0.82,1.12] {f.rod(f.pos(-0.72,0,y),f.pos(-0.86,-0.98,y),0.014,iron,6)}
            f.rod(f.pos(-0.86,-0.98,0.12),f.pos(-0.86,-0.98,1.16),0.018,iron,6)
        }
    }

    func hampdenCourts() {
        typealias C=Courts
        let L=C.size.x, D=C.size.y, at=C.at
        court([at(0,0),at(L,0),at(L,D),at(0,D)],0.024,0x465a4b)
        func line(_ a:P,_ b:P,_ width:Double=0.05) {ribbon(at(a.x,a.y),at(b.x,b.y),width,0.040,0xe6e6de)}
        for x in C.centres {
            let mid=D/2
            surface([at(x-5.485,mid-11.885),at(x+5.485,mid-11.885),at(x+5.485,mid+11.885),at(x-5.485,mid+11.885)],0.031,0x4b7264)
            for s in [-1.0,1.0] {
                line(P(x-5.485,mid+s*11.885),P(x+5.485,mid+s*11.885),0.08)
                line(P(x+s*5.46,mid-11.885),P(x+s*5.46,mid+11.885))
                line(P(x+s*4.115,mid-11.885),P(x+s*4.115,mid+11.885))
                line(P(x-4.115,mid+s*6.4),P(x+4.115,mid+s*6.4))
                line(P(x,mid+s*11.885),P(x,mid+s*11.78))
            }
            line(P(x,mid-6.4),P(x,mid+6.4))
            let p=at(x,mid)
            barrier(at(x-6.4,mid),at(x+6.4,mid),0.04)
            parkMesh(p,C.u,material:.metal) { f in
                for s in [-6.4,6.4] {f.rod(f.pos(s,0,0),f.pos(s,0,1.09),0.038,0x2f4438,8)}
                for k in 0..<16 {
                    // The cord dips from 1.07 m at the posts to 0.914 m.
                    func y(_ q:Double)->Double {0.914+0.156*pow(abs(q)/6.4,1.6)}
                    let a = -6.4+Double(k)*0.8, b=a+0.8
                    f.m.quad(f.pos(a,0,y(a)-0.06),f.pos(b,0,y(b)-0.06),f.pos(b,0,y(b)),f.pos(a,0,y(a)),0xf0efe8)
                }
                f.box(0,0,0.05,0.012,0.03,0.91,0xf0efe8)
            }
            let m=tile(p), f=Front(m,p,C.u)
            m.offset=survey.height(p)
            for k in 0..<128 {
                let q = -6.4+Double(k)*0.1
                f.panel(q,0,0.006,0.05,0.86+0.156*pow(abs(q)/6.4,1.6),0x1f2523)
            }
            for k in 1..<9 {f.panel(0,0,12.8,Double(k)*0.1,Double(k)*0.1+0.006,0x1f2523)}
            m.offset=0
        }
        chainLink(at(0,0),at(L,0),2.75)
        chainLink(at(L,0),at(L,D),2.75)
        chainLink(at(0,0),at(0,D),2.75)
        chainLink(at(C.divider,0),at(C.divider,D),2.75)
        var x=0.0
        for (a,b) in C.gates {
            chainLink(at(x,D),at(a.x,D),2.75)
            x=b.x
        }
        chainLink(at(x,D),at(L,D),2.75)

        // Six rinks, a sunken ditch and a retaining bank.
        let r=C.greenHalf, bowl=C.bowl
        for i in 0..<12 {
            let a = -r+Double(i)*r/6, b=a+r/6
            surface([bowl(a,-r),bowl(b,-r),bowl(b,r),bowl(a,r)],0.016,i%2==0 ? 0x638445:0x688948)
        }
        for s in [-1.0,1.0] {
            let e=r-0.19
            ribbon(bowl(-r,s*e),bowl(r,s*e),0.38,0.022,0x5b5548)
            ribbon(bowl(s*e,-r),bowl(s*e,r),0.38,0.022,0x5b5548)
            for (a,b) in [(P(-r,s*(r+0.07)),P(r,s*(r+0.07))),(P(s*(r+0.07),-r),P(s*(r+0.07),r))] {
                let count=9
                for j in 0..<count {
                    let p=bowl(a.x+(b.x-a.x)*Double(j)/9,a.y+(b.y-a.y)*Double(j)/9)
                    let q=bowl(a.x+(b.x-a.x)*Double(j+1)/9,a.y+(b.y-a.y)*Double(j+1)/9)
                    parkMesh(p,q-p,material:.wood) { f in
                        let w=distance(p,q), h=survey.height(q)-survey.height(p)
                        for z in [-0.05,0.05] {f.m.quad(f.pos(0,z,-0.05),f.pos(w,z,h-0.05),f.pos(w,z,h+0.13),f.pos(0,z,0.13),0x8a7760)}
                        f.m.quad(f.pos(0,-0.05,0.13),f.pos(w,-0.05,h+0.13),f.pos(w,0.05,h+0.13),f.pos(0,0.05,0.13),0x9a876d)
                    }
                }
            }
            // Numbered rink markers stand on the end banks.
            for i in 0..<6 {
                let p=bowl(-r+(Double(i)+0.5)*r/3,s*(r+0.32))
                parkMesh(p,C.u*(-s)) { f in f.box(0,0,0.21,0.03,0,0.27,0xe9e7dc) }
            }
        }

        // The school's asphalt court has netball markings and posts.
        let y=C.yard, size=C.yardSize
        court([y(0,0),y(size.x,0),y(size.x,size.y),y(0,size.y)],0.026,0x55585a)
        for i in 0..<4 {
            let x=(Double(i)+0.5)*size.x/4, z=size.y/2
            func mark(_ a:P,_ b:P) {ribbon(y(a.x,a.y),y(b.x,b.y),0.05,0.040,0xdedcd0)}
            for s in [-1.0,1.0] {
                mark(P(x-7.625,z+s*15.25),P(x+7.625,z+s*15.25))
                mark(P(x+s*7.625,z-15.25),P(x+s*7.625,z+15.25))
                mark(P(x-7.625,z+s*5.08),P(x+7.625,z+s*5.08))
                func rim(_ centre:P,_ radius:Double,_ from:Double,_ to:Double) {
                    for k in 0..<18 {
                        let a=from+(to-from)*Double(k)/18, b=from+(to-from)*Double(k+1)/18
                        mark(centre+P(cos(a),sin(a))*radius,centre+P(cos(b),sin(b))*radius)
                    }
                }
                rim(P(x,z+s*15.25),4.9,s>0 ? Double.pi:0,s>0 ? 2*Double.pi:Double.pi)
                rim(P(x,z),0.45,s>0 ? 0:Double.pi,s>0 ? Double.pi:2*Double.pi)
                let p=y(x,z+s*15.25)
                barrier(p,p,0.06)
                parkMesh(p,C.su,material:.metal) { f in
                    f.rod(f.pos(0,0,0),f.pos(0,0,3.05),0.034,0xd8d8d2,8)
                    // Ring points towards the court on either end line.
                    let inward=dot(f.n,y(x,z)-p)>0 ? 1.0:-1.0
                    for k in 0..<12 {
                        let a=Double(k)*Double.pi/6, b=Double(k+1)*Double.pi/6
                        f.rod(f.pos(0.19*cos(a),inward*0.34+0.19*sin(a),3.05),f.pos(0.19*cos(b),inward*0.34+0.19*sin(b),3.05),0.010,0xb5482f,5)
                    }
                    f.rod(f.pos(0,0,3.05),f.pos(0,inward*0.15,3.05),0.012,0xb5482f,5)
                }
            }
        }
    }
}

func checkGrounds() {
    typealias M=ChurchMeadow
    typealias C=Courts
    precondition(world.clear(M.square) && world.footing(M.square) == .grass)
    precondition(world.clear(C.green) && world.footing(C.green) == .grass)
    for x in C.centres {
        let p=C.at(x,6), q=C.at(x,C.size.y/2)
        precondition(world.clear(p) && world.footing(p) == .asphalt,"Court \(x)")
        precondition(!world.clear(q))
    }
    precondition(world.footing(C.yard(44,16)) == .asphalt)
    // Walk the kissing gate and every entrance in both directions.
    let across=normalize(P(-(M.wall[2]-M.wall[1]).y,(M.wall[2]-M.wall[1]).x))
    for i in -30...30 {
        precondition(world.clear(M.gate+across*Double(i)*0.05),"Church Meadow gate \(i)")
        for (a,b) in C.gates {
            let p=C.at((a.x+b.x)/2,C.size.y+Double(i)*0.04)
            precondition(world.clear(p),"Court gate \(p)")
        }
    }
    for (a,b) in zip(M.wall,M.wall.dropFirst()) {
        let p=(a+b)/2, u=normalize(b-a), n=P(-u.y,u.x), y=world.survey.height(p)
        precondition(!world.clear(p) && world.contact(v(p+n,y+0.6),v(p-n,y+0.6))?.material == .stone)
        precondition(world.contact(v(p+n,y+1.5),v(p-n,y+1.5))==nil)
    }
    for i in 0..<4 {
        let p=M.net(-M.lane*2+(Double(i)+0.5)*M.lane,0)
        precondition(world.clear(p),"Practice lane \(i)")
    }
    print("Validated Church Meadow, five tennis courts, the bowling green and school court")
}
