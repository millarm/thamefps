import Foundation
import simd

struct Paving:Decodable {
    let lip:[P]
    let stone,setts,bitumen,road,kerbs,walls:[[P]]
}

enum SettLane {
    static let bed=0.086, paint=bed+0.004
    // The survey mesh is continuous beneath the street. End the drop with
    // three shallow ramps at the limits of the photographic coverage.
    static func lift(_ p:P)->Double {
        let q=p-Bazaar.left
        let x=dot(q,Bazaar.u),z=dot(q,Bazaar.n)
        return 0.075*min(1,max(0,-17-x,x-16,z-11))
    }
    static func check(_ world:World) {
        let samples=[(-12.0,2.9,0.161),(-12,3.3,bed),(9,2.85,0.161),(9,3.4,bed),
                     (1,6.86,0.161),(1,7.15,bed),(-17.5,8,0.1235),(16.5,8,0.1235),
                     (8,11.5,0.1235),(16.75,11.5,0.14225),(-17.25,11.75,0.14225)]
        for (x,z,h) in samples {
            let p=Bazaar.at(x,z),g=world.survey.height(p)
            precondition(abs(world.streetRise(p)-h)<0.00001,"Sett height at \(x), \(z)")
            let hit=world.contact(v(p,g+0.33),v(p,g-0.1))!
            precondition(abs(hit.point.y-g-h)<0.0003,"Sett impact at \(x), \(z)")
        }
        print("Validated High Street kerb, stone setts, ramp joins and ground contact")
    }
    static let cuts:[(P,Double)] = {
        let u=Bazaar.u,n=Bazaar.n
        return [(u,-17.0),(u,16.0),(n,11.0),(n+u,-6.0),(n-u,-5.0)].map {
            ($0.0,dot($0.0,Bazaar.left)+$0.1)
        }
    }()
}

extension World {
    func marketRise(_ p:P,_ h:Double)->Double {
        if h==SettLane.bed || h==SettLane.paint {return h+SettLane.lift(p)}
        return h<0.145 ? h:footwayRise(p,Crossing.rise(p,h))
    }
    func streetRise(_ p:P)->Double {streetLayer(p).0}
    func streetLayer(_ p:P)->(Double,SurfaceKind?) {
        if let bridge=RoadBridge.nearby(p) {
            if Chinnor.stairs(p) != nil {return (0.05,.stone)}
            if bridge.over(bridge.local(p)) {return (0.04,.asphalt)}
        }
        if SouthernWorks.contains(p) {return (0.071,.stone)}
        if let court=museumApproach,distance_squared(p,court.origin)<60,
           let rise=court.rise(p,survey) {return (rise,.stone)}
        if distance_squared(p,Greyhound.entry)<2450 && (inside(p,Greyhound.floorPlan) ||
            Greyhound.courts.contains(where:{inside(p,$0)})) {return (Greyhound.rise,.stone)}
        if distance_squared(p,BellLane.origin)<28 && BellLane.passage(p) {return (0.148,.stone)}
        if distance_squared(p,Bank.centre)<72 && Bank.passage(p) {return (0.163,.stone)}
        let cell=PKey(floor(p/8))
        if let landings=porchFloors[cell] {
            for (plan,y) in landings where inside(p,plan) {return (y-survey.height(p),.stone)}
        }
        for (tri,h,material) in streetGrid[cell] ?? [] {
            let a=tri[0], b=tri[1], c=tri[2]
            func side(_ q:P,_ r:P)->Double {(r.x-q.x)*(p.y-q.y)-(r.y-q.y)*(p.x-q.x)}
            if side(a,b) >= -1e-8 && side(b,c) >= -1e-8 && side(c,a) >= -1e-8 {return (h==Streets.raised ? footwayRise(p,h):marketRise(p,h),material)}
        }
        if distance_squared(p,Elms.centre)<75,let h=Elms.apron(p) {return (h,.asphalt)}
        return (0.05,nil)
    }
    func marketSurfaces(_ paving:Paving) {
        for (triangles,rise,tint) in [(paving.setts,SettLane.bed,0x827d77),(paving.stone,0.161,0xaba18e),(paving.bitumen,0.161,0x797977),(paving.road,0.066,0x505054)] {
            let material:SurfaceKind=tint==0x827d77 ? .setts:(tint==0xaba18e ? .stone:.asphalt)
            for tri in triangles {
                let lo=PKey(floor(tri.reduce(tri[0],simd_min)/8))
                let hi=PKey(floor(tri.reduce(tri[0],simd_max)/8))
                for i in lo.x...hi.x {for j in lo.y...hi.y {streetGrid[PKey(i,j),default:[]].append((tri,rise,material))}}
                surface([tri[0],tri[2],tri[1]],rise,tint,market:true)
            }
        }
        // Split vertical returns on exactly the same terrain seams as their tops.
        func face(_ a:P,_ b:P,_ bottom:Double,_ top:Double,_ paint:Int) {
            var cuts=[0.0,1.0]
            for axis in [P(1,0),P(0,1),P(1,1)] {
                let x=dot(a,axis), y=dot(b,axis)
                for k in stride(from:floor(min(x,y)/10)*10+10,to:max(x,y),by:10) {cuts.append((k-x)/(y-x))}
            }
            for (axis,cut) in SettLane.cuts+Crossing.cuts+footwayCuts(simd_min(a,b),simd_max(a,b)) {
                let x=dot(a,axis),y=dot(b,axis)
                if (x-cut)*(y-cut)<0 {cuts.append((cut-x)/(y-x))}
            }
            cuts.sort()
            for (s,t) in zip(cuts,cuts.dropFirst()) {
                let p=a+(b-a)*s,q=a+(b-a)*t
                tile(p).quad(survey.point(p,marketRise(p,bottom)),survey.point(q,marketRise(q,bottom)),survey.point(q,marketRise(q,top)),survey.point(p,marketRise(p,top)),paint)
            }
        }
        let lip=paving.lip
        let sides=zip(lip,lip.dropFirst()).map { a,b in normalize(P(a.y-b.y,b.x-a.x)) }
        let joins=lip.indices.map { i -> P in
            let a=sides[max(i-1,0)],b=sides[min(i,sides.count-1)]
            return (a+b)/(1+dot(a,b))
        }
        for i in sides.indices {
            let a=lip[i], b=lip[i+1]
            face(a,b,SettLane.bed,0.161,0x62584f)
            func band(_ lo:Double,_ hi:Double,_ height:Double,_ color:Int) {
                surface([a+joins[i]*lo,a+joins[i]*hi,b+joins[i+1]*hi,b+joins[i+1]*lo],height,color,market:true)
            }
            band(-0.141,0,0.165,0x948e84)
            for d in [0.105,0.224] {band(d,d+0.065,SettLane.paint,0xdbc06d)}
        }
        for ring in paving.walls {
            for (a,b) in zip(ring,ring.dropFirst()) {face(a,b,0,0.161,0x665c4d)}
        }
        for line in paving.kerbs {
            // Intersect neighbouring gutter offsets at each change of direction.
            let normals=zip(line,line.dropFirst()).map { a,b in normalize(P(a.y-b.y,b.x-a.x)) }
            let joins=line.indices.map { i -> P in
                let l=normals[max(0,i-1)], r=normals[min(normals.count-1,i)]
                return (l+r)/max(0.5,1+dot(l,r))
            }
            for iLine in normals.indices {
                let a=line[iLine], b=line[iLine+1]
                let u=normalize(b-a), n=P(-u.y,u.x), span=distance(a,b)
                let count=max(1,Int((span/0.91).rounded())), step=span/Double(count)
                for (width,h,tint) in [(0.302,0.069,0x3e3b39),(0.097,0.071,0x272829)] {
                    surface([a,a+joins[iLine]*width,b+joins[iLine+1]*width,b],h,tint)
                }
                for i in 0..<count {
                    let p=a+u*(Double(i)*step+0.006), q=p+u*(step-0.012)
                    let paint=[0x978e7e,0x9c9486,0x8c867b,0x948e84,0xa39b8d][(i+Int(abs(a.x)))%5]
                    if abs(dot((p+q)/2-Crossing.centre,Crossing.along))<2.9 && distance((p+q)/2,Crossing.centre)<7 {continue}
                    if footwayRise((p+q)/2,0.161)<0.161 {continue}
                    face(p+n*0.017,q+n*0.017,0.063,0.15,0x696155)
                    ribbon(p-n*0.088,q-n*0.088,0.178,0.168,paint)
                    tile(p).quad(survey.point(p+n*0.017,0.15),survey.point(q+n*0.017,0.15),survey.point(q,0.168),survey.point(p,0.168),0xb9ae98)
                    if count>10 && i%18==6 {
                        let c=(p+q)/2+n*0.231
                        ribbon(c-u*0.28,c+u*0.28,0.388,0.073,0x232422)
                        ribbon(c-u*0.247,c+u*0.247,0.328,0.075,0x101212)
                        for j in -5...5 {
                            let s=c+u*(Double(j)*0.043)
                            ribbon(s-n*0.17,s+n*0.17,0.022,0.077,0x514c44)
                        }
                        ribbon(c-u*0.25,c+u*0.25,0.025,0.079,0x514c44)
                    }
                }
            }
        }
    }
}

func checkMarket() {
    for p in [spawn]+route {precondition(world.streetRise(p)==0.066)}
    for p in [P(-14.29,-16.38),Kiosk.centre,P(-5.15,7.75),P(-24,4)] {
        precondition(world.streetRise(p)==0.161,"Missing raised paving at \(p)")
    }
    let p=P(-18,-5)
    let hit=world.contact(world.survey.point(p,1.2),world.survey.point(p,-0.5))!
    precondition(abs(hit.point.y-world.survey.height(p)-0.161)<0.004)
    var walk=Run(exploring:true)
    walk.position=P(-23,-5);walk.yaw = -Double.pi/2
    for _ in 0..<120 {
        let old=walk.floorOffset
        _=walk.advance(Run.step,Controls(move:P(0,1)))
        precondition(abs(walk.floorOffset-old)<0.016)
    }
    precondition(walk.position.x > -19 && abs(walk.floorOffset-0.111)<0.001)
    for _ in 0..<150 {_=walk.advance(Run.step,Controls(move:P(0,-1)))}
    precondition(walk.position.x < -23 && abs(walk.floorOffset-0.016)<0.001)
    print("Validated High Street paving, challenge carriageway and pavement impact height")
}

/// OSM node 5615082850. Along is positive towards the Town Hall.
/// The west and east kerbs lie at slightly different centreline offsets.
enum Crossing {
    static let centre=P(14.09,36.62)
    static let along=normalize(P(0.76,22.21)-centre)
    static let across=P(-along.y,along.x)
    static func point(_ x:Double,_ z:Double)->P {centre+across*x+along*z}
    static func rise(_ p:P,_ h:Double)->Double {
        if h<0.145 || distance_squared(p,centre)>50 {return h}
        let delta=p-centre
        let z=abs(dot(delta,along)),x=abs(dot(delta,across))
        let ramp=max(0,min(1,(2.43-z)/0.88,(5.92-x)/1.92))
        return h-0.084*ramp
    }
    static let cuts:[(P,Double)] = {
        var planes=[(P,Double)]()
        for sign in [-1.0,1.0] {
            for z in [1.55,2.43] {planes.append((along,dot(centre,along)+z*sign))}
            for x in [4.0,5.92] {planes.append((across,dot(centre,across)+x*sign))}
            for side in [-1.0,1.0] {
                let axis=along*sign/0.88-across*side/1.92
                planes.append((axis,dot(centre,axis)+1.55/0.88-4/1.92))
            }
        }
        return planes
    }()
}

extension World {
    func cornmarketCrossing() {
        let pt=Crossing.point, paint=0xe1dfd3, metal=0x323535
        for sign in [-1.0,1.0] {
            let kerb=sign>0 ? 3.78:3.4
            let p=pt(sign*(kerb+0.46),sign*1.94)
            let m=tile(p)
            m.offset=survey.height(p)+streetRise(p)
            let post=Front(m,p,Crossing.across*sign)
            post.box(0,0,0.12,0.12,-0.13,3.54,metal)
            post.box(0,0,0.19,0.19,-0.07,0.34,0x1e2224)
            post.box(0,0,0.168,0.168,3.54,3.61,0x141619)
            for s in [-1.0,1.0] {
                let f=Front(m,p,Crossing.across*s)
                f.box(0,0.15,0.47,0.18,2.19,3.48,0x171c1d)
                f.panel(0,0.246,0.44,2.215,3.455,0xeee9dd)
                f.panel(0,0.251,0.405,2.24,3.43,0x161b1c)
                for k in 0..<3 {
                    let y=2.46+Double(k)*0.37
                    f.circle(0,0.26,y,0.149,0x080c0f)
                    f.circle(0,0.269,y,0.114,[0x33ea93,0x47361d,0x49221c][k])
                    f.box(0,0.333,0.29,0.174,y+0.129,y+0.151,0x121717)
                }
            }
            let push=Front(m,p,-Crossing.along*sign)
            push.box(0,0.13,0.206,0.18,0.87,1.29,0xdfa426)
            push.panel(0,0.225,0.175,0.91,1.25,0x1b2022)
            push.circle(0,0.234,1.0,0.055,0xc0c1ba)
            push.panel(0,0.236,0.13,1.13,1.214,0x372319)
            push.box(0,0.19,0.38,0.26,1.6,2.23,0x191d1f)
            push.circle(0,0.329,2.095,0.042,0xeb4936)
            push.panel(0,0.33,0.067,1.95,2.05,0xeb4936)
            for leg in [-0.043,0.043] {push.panel(leg,0.33,0.034,1.86,1.96,0xeb4936)}
            m.offset=0
            obstacles.append((p,0.15))
            addCover(p,0.148,3.63)
            // Two rows of crossing studs, approach stop bars and edge/centre zig-zags.
            for j in -6...7 {
                let x=Double(j)*0.46
                ribbon(pt(x-0.052,1.57*sign),pt(x+0.052,1.57*sign),0.103,0.073,paint)
            }
            ribbon(pt(-sign*0.08,-sign*3.23),pt(-sign*3.09,-sign*3.23),0.2,0.072,paint)
            for x in [-2.81,0.0,3.05] {
                for j in 0..<8 {
                    let d=Double(j)*1.98+3.46
                    let shift=j%2==0 ? 0.225:-0.225
                    ribbon(pt(x+shift,sign*d),pt(x-shift,sign*(d+1.9)),0.102,0.072,paint)
                }
            }
            let cx=(kerb+0.756)*sign
            surface([pt(cx-0.59,-1.47),pt(cx-0.59,1.47),pt(cx+0.59,1.47),pt(cx+0.59,-1.47)],0.166,0x9c5d4c,market:true)
            for j in -3...3 {
                let x=cx+Double(j)*0.16
                for k in -9...9 {
                    let z=Double(k)*0.15
                    let a=pt(x-0.025,z-0.025),b=pt(x-0.025,z+0.025),c=pt(x+0.025,z+0.025),d=pt(x+0.025,z-0.025)
                    func tip(_ q:P)->V {survey.point(q,Crossing.rise(q,0.172))}
                    tile(a).quad(tip(a),tip(b),tip(c),tip(d),0xc4856c)
                }
            }
        }
    }
}
