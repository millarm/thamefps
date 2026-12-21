import Foundation
import simd

/// Station runs along the road from the trail axis. X measures perpendicular
/// distance from the road. Deck and vault elevations are metres ODN.
struct RoadBridge {
    let origin,road,trail:P
    let deck,north,south,half,middle,radius,spring,crown:Double
    var across:P {P(road.y,-road.x)}
    var skew:P {trail/dot(trail,across)}
    var kerb:Double {half-1.6}
    static let chinnor=RoadBridge(origin:P(995.93054622,802.25289902),road:normalize(P(2.54,16.41)),
        trail:normalize(P(71.25,17.31)),deck:79.46,north:-12.5,south:9.5,half:5.1,
        middle:-1.18,radius:4.94,spring:76.24,crown:78.48)
    static let parkRoad=RoadBridge(origin:P(586.53363564,722.15555172),road:normalize(P(-4.08,20.34)),
        trail:normalize(P(93.57,22.19)),deck:78.47,north:-9.08,south:11.66,half:5.0,
        middle:1.28,radius:4.98,spring:75.24,crown:77.49)
    static func nearby(_ p:P)->RoadBridge? {
        if chinnor.near(p) {return chinnor}
        if parkRoad.near(p) {return parkRoad}
        return nil
    }
    func near(_ p:P)->Bool {distance_squared(p,origin)<650}
    func at(_ x:Double,_ z:Double)->P {origin+skew*x+road*z}
    func local(_ p:P)->P {
        let q=p-origin, x=dot(q,across)
        return P(x,dot(q-skew*x,road))
    }
    func over(_ q:P)->Bool {abs(q.x)<half+0.45 && q.y>=north && q.y<=south}
    func roadHeight(_ p:P,_ ground:Double,_ datum:Double)->Double {
        let q=local(p)
        guard abs(q.x)<5.8 else {return ground}
        let t=max(0,min(1,q.y-north+1,south-q.y+1))
        return ground+t*(deck-datum-ground)
    }

}

enum Chinnor {
    static let street=P(991.78,783.52), turn=P(1003.7,794), foot=P(1008.02,805.19)
    struct Flight {
        let a:P, u:P, side:P
        let first,last,top,bottom:Double
        let count:Int
        init(_ start:P,_ end:P,_ first:Double,_ last:Double,_ top:Double,_ bottom:Double,_ count:Int) {
            a=start;u=normalize(end-start);side=P(-u.y,u.x)
            self.first=first;self.last=last;self.top=top;self.bottom=bottom;self.count=count
        }
        func point(_ d:Double,_ x:Double=0)->P {a+d*u+x*side}
        func grade(_ d:Double)->Double {top+(bottom-top)*min(1,max(0,(d-first)/(last-first)))}
    }
    static let upper=Flight(street,turn,11.60,15.10,79.54,77.20,13)
    static let lower=Flight(turn,foot,1.15,8.30,77.20,73.36,21)
    static let bend=distance(street,turn)
    static func stairs(_ p:P)->Double? {
        guard RoadBridge.chinnor.near(p) else {return nil}
        if distance_squared(p,turn)<0.55 {return 77.20}
        for f in [upper,lower] {
            let d=dot(p-f.a,f.u)
            if abs(dot(p-f.a,f.side))<=1.09 && d>=(f.first>2 ? 9.18:0) && d<=(f.first>2 ? bend:10.22) {
                return f.grade(d)
            }
        }
        return nil
    }
}

extension Survey {
    func roadPoint(_ p:P,_ rise:Double)->V {v(p,(RoadBridge.nearby(p)?.roadHeight(p,height(p),datum) ?? height(p))+rise)}
}

extension Run {
    var walkingBase:Double {
        if let elevated {return elevated.deck-world.survey.datum}
        if let h=Chinnor.stairs(position) {return h-world.survey.datum-0.05}
        return world.walkingHeight(position)
    }

    /// The entrances at either end of the road are the only way onto the
    /// deck. Crossing the same plan position on the trail keeps the lower level.
    mutating func takeStep(_ next:P)->Bool {
        guard world.clear(next) else {return false}
        if let bridge=RoadBridge.nearby(next),bridge.over(bridge.local(next)) {
            let a=bridge.local(position), b=bridge.local(next)
            if elevated != nil || a.y<bridge.north || a.y>bridge.south {
                guard abs(b.x)<bridge.half-0.42 else {return false}
                elevated=bridge
            } else if abs(b.y-bridge.middle)>bridge.radius-0.44 {return false}
        } else {elevated=nil}
        return true
    }
}

extension World {
    func roadBridge(_ C:RoadBridge) {
        let brick=0x93553e, ring=0x78483c, dark=0x493935, cap=0x9e9381
        let half=C.half, middle=C.middle, radius=C.radius, spring=C.spring, crown=C.crown
        parkMesh(C.origin,C.across) { f in
            let m=f.m, datum=survey.datum+m.offset
            func pt(_ x:Double,_ z:Double,_ y:Double)->V {v(C.at(x,z),y-datum)}
            func side(_ x:Double,_ l:Double,_ r:Double,_ low:Double,_ high:Double,_ tint:Int) {
                m.quad(pt(x,l,low),pt(x,r,low),pt(x,r,high),pt(x,l,high),tint)
            }
            func band(_ x:Double,_ w:Double,_ l:Double,_ r:Double,_ y:Double,_ h:Double,_ paint:Int) {
                side(x,l,r,y,h,paint);side(x+w,r,l,y,h,paint)
                m.quad(pt(x,l,h),pt(x,r,h),pt(x+w,r,h),pt(x+w,l,h),paint)
                for z in [l,r] {m.quad(pt(x,z,y),pt(x+w,z,y),pt(x+w,z,h),pt(x,z,h),paint)}
            }
            func arch(_ j:Int,_ out:Double=0)->P {
                let t=Double(j)*Double.pi/40
                return P(middle-(radius+out)*cos(t),spring+(crown-spring+out)*sin(t))
            }
            for j in 0..<40 {
                let a=arch(j),b=arch(j+1),c=arch(j+1,0.42),d=arch(j,0.42)
                m.quad(pt(-half,a.x,a.y),pt(half,a.x,a.y),pt(half,b.x,b.y),pt(-half,b.x,b.y),0x645d4d)
                for s in [-1.0,1.0] {
                    let x=half*s
                    m.quad(pt(x,a.x,a.y),pt(x,b.x,b.y),pt(x,b.x,C.deck),pt(x,a.x,C.deck),brick)
                    func face(_ q:P)->V {pt(x+s*0.055,q.x,q.y)}
                    m.quad(face(a),face(b),face(c),face(d),j%3==0 ? 0x9b5137:ring)
                    m.quad(pt(x,a.x,a.y),face(a),face(b),pt(x,b.x,b.y),dark)
                    let seam=a+(b-a)*0.023, edge=d+(c-d)*0.023
                    let inner=a+(d-a)*0.23, next=b+(c-b)*0.23
                    let fillet=v(C.skew*s*0.003,0)
                    m.quad(face(a)+fillet,face(b)+fillet,face(next)+fillet,face(inner)+fillet,0x897f6b)
                    let lip=v(C.skew*s*0.004,0)
                    m.quad(face(a)+lip,face(seam)+lip,face(edge)+lip,face(d)+lip,0xb6a993)
                }
            }
            for s in [-1.0,1.0] {
                let z=middle+radius*s, end=s<0 ? C.north:C.south
                m.quad(pt(-half,z,71),pt(half,z,71),pt(half,z,spring),pt(-half,z,spring),brick)
                m.quad(pt(-half,z,spring-0.16),pt(half,z,spring-0.16),
                       pt(half,z-0.055*s,spring),pt(-half,z-0.055*s,spring),dark)
                for x in [-half,half] {side(x,z,end,71,C.deck,brick)}
                let x=half*s
                band(x,-s*0.34,C.north,C.south,C.deck-0.02,C.deck+1.06,brick)
                band(x+s*0.065,-s*0.45,C.north,C.south,C.deck-0.25,C.deck-0.07,ring)
                let count=ceil(C.south-C.north), width=(C.south-C.north)/count
                for i in 0..<Int(count) {
                    let l=C.north+Double(i)*width
                    band(x+s*0.06,-s*0.47,l,l+width-0.007,C.deck+1.06,C.deck+1.20,cap)
                }
                for z in [C.north+0.25,C.south-0.25] {
                    band(x+s*0.11,-s*0.61,z-0.28,z+0.28,C.deck-0.06,C.deck+1.21,brick)
                    band(x+s*0.15,-s*0.69,z-0.34,z+0.34,C.deck+1.21,C.deck+1.35,cap)
                }
            }
            m.quad(pt(-half,C.north,C.deck),pt(-half,C.south,C.deck),
                   pt(half,C.south,C.deck),pt(half,C.north,C.deck),0x514c4a)
        }
    }

    func chinnorStairs() {
        typealias C=Chinnor
        let stone=0x998e7c, edge=0xc6bda8, iron=0x384239
        for flight in [C.upper,C.lower] {
            let first=flight.first, last=flight.last
            let step=(last-first)/Double(flight.count)
            let high=flight.top, low=flight.bottom
            let begin=first>2 ? 9.18:0, end=first>2 ? C.bend:10.22
            turf.exclude([flight.point(begin,-1.34),flight.point(end,-1.34),
                          flight.point(end,1.34),flight.point(begin,1.34)])
            parkMesh(flight.a,flight.u) { f in
                let datum=survey.datum+f.m.offset
                func tread(_ a:Double,_ b:Double,_ y:Double) {
                    f.box((a+b)/2,0,b-a,2.18,y-datum-2.45,y-datum,stone)
                }
                tread(begin,first,high)
                for i in 0..<flight.count {
                    let a=first+step*Double(i), y=flight.grade(a+step)
                    tread(a,a+step,y)
                    f.box(a+0.021,0,0.052,2.18,y-datum-0.035,y-datum+0.004,edge)
                }
                tread(last,end,low)
                if first>2 {
                    let p=C.turn, y=low-datum, centre=v(p,y)
                    let a=v(flight.point(end,-1.09),y), b=v(C.lower.point(0,-1.09),y)
                    f.m.tri(centre,a,b,stone)
                    f.m.quad(a,b,b-V(0,1.4,0),a-V(0,1.4,0),stone)
                }
            }
            parkMesh(flight.a,flight.u,material:.metal) { f in
                let datum=survey.datum+f.m.offset
                for s in [-1.0,1.0] {
                    let x=s*1.01
                    func rail(_ d:Double,_ y:Double)->V {f.pos(d,x,flight.grade(d)+y-datum)}
                    let count=Int(ceil((last-first)/1.44))
                    for j in 0...count {
                        let d=first+Double(j)*(last-first)/Double(count)
                        f.rod(rail(d,-0.23),rail(d,0.97),0.039,iron)
                    }
                    for h in [0.49,0.97] {
                        f.rod(rail(first,h),rail(last,h),0.038,iron)
                        f.rod(rail(first-0.29,h),rail(first,h),0.038,iron)
                        f.rod(rail(last,h),rail(last+0.29,h),0.038,iron)
                    }
                    barrier(flight.point(first-0.29,x),flight.point(last+0.29,x),0.039)
                }
            }
        }
    }
}

func checkChinnor() {
    let C=RoadBridge.chinnor
    let datum=world.survey.datum
    let low=v(C.origin,75-datum)
    let underside=world.contact(low,low+V(0,8,0))!
    let surface=world.contact(low+V(0,8,0),low)!
    let ceiling=underside.point.y+datum, pavement=surface.point.y+datum
    print("Chinnor crossing soffit and road ODN",ceiling,pavement)
    precondition((78.31...78.48).contains(ceiling) && abs(pavement-79.51)<0.001)
    precondition(surface.material == .asphalt && underside.material == .stone)
    let hit=world.contact(v(C.origin,81-datum),v(C.at(9,0),80-datum))!
    precondition((4.74...4.81).contains(C.local(P(hit.point.x,hit.point.z)).x))
    for f in [Chinnor.upper,Chinnor.lower] {
        for j in 0..<f.count {
            let d=f.first+(Double(j)+0.5)*(f.last-f.first)/Double(f.count)
            let top=world.contact(v(f.point(d),81-datum),v(f.point(d),72-datum))!
            let y=f.top+(f.bottom-f.top)*Double(j+1)/Double(f.count)
            precondition(abs(top.point.y+datum-y)<0.015,"Step \(j) \(top.point.y+datum) vs \(y)")
            precondition(world.footing(f.point(d)) == .stone)
        }
    }
    checkCrossing(C,[Chinnor.street,Chinnor.turn,Chinnor.foot,C.at(-12,0)])
    let park=RoadBridge.parkRoad
    let below=v(park.origin,74-datum), above=v(park.origin,82-datum)
    let vault=world.contact(below,above)!, asphalt=world.contact(above,below)!
    precondition(vault.material == .stone && abs(vault.point.y+datum-77.41)<0.02)
    precondition(asphalt.material == .asphalt && abs(asphalt.point.y+datum-78.52)<0.001)
    checkCrossing(park,[P(599.76,759.12),P(602.63,751.44),P(604.76,734.35),P(605.57,726.67),park.at(-12,0)])
    print("Validated 28 walks at both Phoenix Trail bridges, four parapets, 34 tread heights, arch clearance and separate road impacts")
}

private func checkCrossing(_ C:RoadBridge,_ connector:[P]) {
    let datum=world.survey.datum
    func walk(_ route:[P],_ upper:Bool,_ sprint:Bool=false) {
        var run=Run(exploring:true)
        run.position=route[0]
        var crossed=false, worst=0.0
        for goal in route.dropFirst() {
            for _ in 0..<1600 {
                let d=goal-run.position
                if length(d)<0.12 {break}
                let h=run.walkingBase
                run.yaw=atan2(-d.x,-d.y)
                _=run.advance(Run.step,Controls(move:P(0,1),sprint:sprint))
                worst=max(worst,abs(run.walkingBase-h))
                let q=C.local(run.position)
                if abs(q.x)<1.5 && abs(q.y)<1.5 || upper && abs(q.y)<1.5 {
                    crossed=true
                    precondition((run.elevated != nil)==upper)
                    precondition(upper ? run.eye.y+datum>C.deck+1.4:run.eye.y+datum<C.deck-3.8)
                }
            }
            precondition(distance(run.position,goal)<0.12,"Bridge walk stopped at \(run.position) en route to \(goal)")
        }
        precondition(crossed && run.elevated==nil && worst<0.24,"Bridge level discontinuity \(worst)")
    }
    for sign in [-1.0,1.0] {
        for x in [-4.02,0,4.02] {
            let route=[C.at(x,C.north-2.5),C.at(x,C.south+2.5)]
            walk(sign>0 ? route:Array(route.reversed()),true,x==0)
        }
        for z in [-0.85,0,0.85] {
            let a=C.at(-13*sign,z),b=C.at(12*sign,z)
            precondition(world.unobstructed(v(a,75-datum),v(b,75-datum)))
            walk([a,b],false,z==0)
        }
        walk(sign>0 ? connector:Array(connector.reversed()),false)
        var atRail=Run(exploring:true)
        atRail.position=C.origin; atRail.elevated=C
        atRail.yaw=atan2(-C.across.x*sign,-C.across.y*sign)
        for _ in 0..<260 {_=atRail.advance(Run.step,Controls(move:P(0,1)))}
        precondition(atRail.elevated != nil && abs(C.local(atRail.position).x)<C.half-0.41)
    }
}
