import Foundation
import simd

/// Local metres from the western end of OSM bridge 40467391. x follows
/// the former railway eastwards. z is negative on the reserve side.
enum Rail {
    static let west=P(-663.68,501.38), east=P(-649.05,504.36)
    static let foot=P(-654.46,485.28)
    static let u=normalize(east-west), n=P(-u.y,u.x)
    static let deck=67.12, water=62.62, front = -4.25, back=3.45
    static let bottom = -13.55, top = -2.45
    static let steps=18, rise=3.18/Double(steps), run=(top-bottom)/Double(steps)
    static func near(_ p:P)->Bool {distance_squared(p,west)<1200}
    static func point(_ x:Double,_ z:Double)->P {west+u*x+n*z}
    static func local(_ p:P)->P {let d=p-west;return P(dot(d,u),dot(d,n))}
    static func centre(_ z:Double)->Double {7.59-0.365*z}
    static func stair(_ z:Double)->Double {-0.33*z}
    static func keepOpen(_ p:P)->Bool {
        let q=local(p)
        return abs(q.y)<2.05 || (q.y>bottom-6 && q.y<0 && abs(q.x-stair(q.y))<1.46)
            || (abs(q.y)<6 && abs(q.x-centre(q.y))<3.36)
    }
    static func inChannel(_ p:P)->Bool {
        let q=local(p)
        // Include the steep cut at the abutments, tapering to the
        // natural banks as the brook leaves the bridge.
        let bank=2.86+1.76*min(1,max(0,(q.y+12)/5))
        return q.y < front && q.y > -17.5 && abs(q.x-centre(q.y)) < bank
    }
}

extension World {
    /// The deck must not fill the space below the arch in a shot query.
    /// Use a continuous incline over the step nosings for the camera.
    func walkingHeight(_ p:P)->Double {
        if let y=Watkins.deck(p) {return y-survey.datum-0.05}
        let ground=survey.height(p)
        guard Rail.near(p) else {return ground}
        let q=Rail.local(p), z=q.y
        if z>=Rail.top && z<=1.65 && q.x >= -1.5 && q.x<=16.15 {return Rail.deck-survey.datum-0.05}
        if abs(q.x-Rail.stair(z))<1.03 && z>=Rail.bottom-4 && z<Rail.top {
            let t=min(1,max(0,(z-Rail.bottom)/(Rail.top-Rail.bottom)))
            let y=63.96+3.18*t-survey.datum-0.05
            let blend=min(1,(z-Rail.bottom+4)/3.4)
            return ground+(y-ground)*blend
        }
        return ground
    }

    func phoenixBridge() {
        let point=Rail.point, span=distance(Rail.west,Rail.east)
        let north=Rail.front,south=Rail.back, deck=Rail.deck
        let red=0x9b4832, dark=0x392824, rim=0x78483c
        // Every elevation on the masonry and steps is in metres ODN.
        parkMesh(Rail.west,Rail.u) { f in
            let m=f.m
            m.offset = -survey.datum
            func pt(_ x:Double,_ z:Double,_ y:Double)->V {v(point(x,z),y)}
            func section(_ z:Double,_ j:Int,_ extra:Double=0)->V {
                let t=Double(j)*Double.pi/48
                return pt(Rail.centre(z)+(2.83+extra)*cos(t),z,63.81+(2.31+extra)*sin(t))
            }
            // Two skew spandrels, radial courses and a continuous intrados.
            for j in 0..<48 {
                let a=section(north,j), b=section(north,j+1)
                let c=section(south,j), d=section(south,j+1)
                m.quad(a,b,d,c,j%3==0 ? 0x352620:0x392824)
                for z in [north,south] {
                    let sign=z<0 ? -1.0:1.0
                    let p=section(z,j), q=section(z,j+1)
                    m.quad(p,q,V(q.x,deck-0.18,q.z),V(p.x,deck-0.18,p.z),red)
                    let lip=v(Rail.n*sign*0.047,0)
                    let r=section(z,j,0.355), s=section(z,j+1,0.355)
                    m.quad(p+lip,q+lip,s+lip,r+lip,[0x925439,0x854d37,0x9a6446,0x955b41][j%4])
                    m.quad(p,q,q+lip,p+lip,rim)
                    m.quad(r,s,s+lip,r+lip,rim)
                    let joint=lip*1.1
                    m.quad(p+joint,p+joint+(q-p)*0.064,r+joint+(s-r)*0.064,r+joint,0xb29d7c)
                }
            }
            for side in [-1.0,1.0] {
                let a=Rail.centre(north)+side*2.83,b=Rail.centre(south)+side*2.83
                m.wall(point(a,north),point(b,south),61.73,63.81,dark)
                for z in [north,south] {
                    let x=Rail.centre(z)+side*2.83
                    let end=side<0 ? (z<0 ? 2.78:-0.38):span+0.42
                    m.wall(point(x,z),point(end,z),61.88,deck-0.18,red)
                    f.box(end,z,0.59,0.78,62.12,deck-0.17,red)
                    f.box(end,z,0.72,0.89,deck-0.18,deck+0.035,rim)
                }
            }
            // The western corner is cut back where the stair reaches the top.
            f.box(span/2,-0.43,span+0.88,5.54,deck-0.37,deck-0.045,0x625446)
            f.box(9.12,-3.69,12.67,1.18,deck-0.36,deck-0.046,0x5b6738)
            f.box(9.12,north,12.76,0.32,deck-0.22,deck+0.035,rim)
            f.box(span/2,2.84,span+0.88,1.3,deck-0.36,deck-0.045,0x5b6738)
            f.box(span/2,south,span+0.96,0.36,deck-0.22,deck+0.035,rim)
            m.contactFinish(.asphalt)
            f.box(span/2,0,span+0.92,2.8,deck-0.097,deck,0x515459)
            for s in [-1.0,1.0] {
                let start=s<0 ? 2.41:-0.25, end=span+0.28
                let z=s*2.11
                m.contactFinish(.stone)
                f.box((start+end)/2,z,end-start,0.39,deck-0.22,deck+0.55,red)
                f.box((start+end)/2,z,end-start+0.06,0.453,deck+0.55,deck+0.636,0x948476)
                m.contactFinish(.metal)
                for j in 0...8 {
                    let x=start+(end-start)*Double(j)/8
                    f.box(x,z,0.069,0.067,deck+0.61,deck+1.23,0x3e4646)
                }
                for h in [0.86,1.2] {f.box((start+end)/2,z,end-start+0.05,0.059,deck+h,deck+h+0.057,0x42494a)}
                barrier(point(start,z),point(end,z),0.19)
            }
            barrier(point(2.84,north),point(span+0.41,north),0.18)
            barrier(point(2.84,north),point(2.41,-2.11),0.15)
            barrier(point(span+0.41,north),point(span+0.28,-2.11),0.15)
            let axis=normalize(Rail.west-Rail.foot)
            let face=Front(m,point(Rail.stair(Rail.bottom),Rail.bottom),axis)
            let tread=Rail.run*sqrt(1+0.33*0.33)
            let length=Double(Rail.steps)*tread
            turf.exclude([face.point(0,-0.96),face.point(length+1.12,-0.96),face.point(length+1.12,0.96),face.point(0,0.96)])
            m.contactFinish(.wood)
            for j in 0..<Rail.steps {
                let x=Double(j)*tread, h=63.96+Double(j+1)*Rail.rise
                face.box(x+tread/2,0,tread+0.003,1.79,h-0.46,h-0.014,j%2==0 ? 0x786759:0x746659)
                face.box(x+0.071,0,0.15,1.82,h-0.18,h,0x685340)
                face.box(x+0.073,0,0.155,1.82,h-0.026,h+0.004,0xa18f78)
                for s in [-1.0,1.0] {face.box(x+tread/2,s*0.906,tread,0.087,h-0.38,h+0.051,0x645345)}
            }
            m.contactFinish(.asphalt)
            face.box(length+0.56,0,1.12,1.86,deck-0.36,deck,0x928979)
            m.contactFinish(.metal)
            let steel=0xa9afb6
            for j in 0...6 {
                let x=Double(j)*length/6, y=63.96+Double(j)*3.18/6
                face.box(x,-0.67,0.052,0.055,y-0.22,y+1.02,steel)
            }
            let rail=face.point(-0.15,-0.67), end=face.point(length+0.09,-0.67)
            let offset=v(face.n*0.034,0),dy=V(0,0.063,0)
            let p=v(rail,64.91), q=v(end,68.16)
            m.quad(p-offset,q-offset,q+offset,p+offset,steel)
            m.quad(p-offset+dy,q-offset+dy,q+offset+dy,p+offset+dy,steel)
            for s in [-1.0,1.0] {m.quad(p+s*offset,q+s*offset,q+s*offset+dy,p+s*offset+dy,steel)}
            barrier(rail,end,0.034)
            barrier(face.point(0,0.94),face.point(length-0.1,0.94),0.046)
            m.contactFinish(.stone)
            // Water lies below the deck, and light passing through the
            // opening reaches a single continuous plane beneath the vault.
            func channel(_ z:Double)->V {pt(Rail.centre(z),z,Rail.water+0.009*z-survey.datum)}
            let faceWater=self.water.reach(channel(-10),channel(8),spacing:1.55)
            for j in -20..<16 {
                let z=Double(j)*0.5
                func edge(_ k:Double,_ side:Double)->V {pt(Rail.centre(k)+side*2.76,k,Rail.water+0.009*k)}
                let water=[edge(z,-1),edge(z,1),edge(z+0.5,1),edge(z+0.5,-1)]
                let plane=water.map{$0-V(0,survey.datum,0)}
                faceWater(plane[0],plane[1],plane[2])
                faceWater(plane[2],plane[3],plane[0])
                turf.exclude(water.map{P($0.x,$0.z)})
                m.quad(water[0],water[1],water[2],water[3],abs(z)<4.25 ? 0x20363b:0x345258)
            }
        }
        ribbon(Rail.foot,point(Rail.stair(Rail.bottom),Rail.bottom+0.06),1.81,0.045,0x908476)
    }
}

func checkRail() {
    let point=Rail.point, base=world.survey.datum
    let arch=point(Rail.centre(0),0)
    let under=v(arch,64-base)
    let roof=world.contact(under,under+V(0,6,0))!
    let deck=world.contact(under+V(0,5,0),under)!
    print("Phoenix crossing heights",roof.point.y+base,deck.point.y+base)
    precondition(abs(roof.point.y+base-66.12)<0.02 && abs(deck.point.y+base-Rail.deck)<0.01)
    let a=point(Rail.centre(-7),-7), b=point(Rail.centre(6),6)
    precondition(world.unobstructed(v(a,64-base),v(b,64-base)))
    var walk=Run(exploring:true)
    walk.position=point(Rail.stair(-15),-15)
    walk.yaw=atan2(Rail.foot.x-Rail.west.x,Rail.foot.y-Rail.west.y)
    for _ in 0..<365 {_=walk.advance(Run.step,Controls(move:P(0,1)))}

    precondition(Rail.local(walk.position).y > -2.4 && world.clear(walk.position))

    walk.yaw+=Double.pi
    for _ in 0..<365 {
        let y=world.walkingHeight(walk.position)
        _=walk.advance(Run.step,Controls(move:P(0,1)))
        precondition(abs(world.walkingHeight(walk.position)-y)<0.06)
    }
    precondition(Rail.local(walk.position).y < -14)
    for sign in [-1.0,1.0] {
        var crossing=Run(exploring:true)
        crossing.position=point(7.5-8.5*sign,-0.85)
        crossing.yaw=atan2(-Rail.u.x*sign,-Rail.u.y*sign)
        for _ in 0..<465 {
            _=crossing.advance(Run.step,Controls(move:P(0,1)))
            precondition(abs(world.walkingHeight(crossing.position)+base-67.07)<0.14)
        }
        precondition((Rail.local(crossing.position).x-7.5)*sign>7.5)
    }
    precondition(!world.clear(a) && !world.clear(point(7,0.5)))
    for side in [-1.0,1.0] {
        precondition(!world.clear(point(Rail.centre(-5)+side*4.1,-5)))
    }
    for x in stride(from:2.5,to:15.0,by:0.1) {
        precondition(!world.clear(point(x,-2.45)))
    }
    print("Validated stair ascent and descent, both deck approaches, arch opening, water and boundary")
}
