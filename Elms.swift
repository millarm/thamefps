import simd
import Foundation

// OSM 332294627, the two corners either side of the Park Street entrance.
// Local x runs along the wall towards town. Positive z faces the road.
enum Elms {
    static let a=P(429.53,403.50), b=P(422.95,396.30)
    static let u=normalize(b-a), n=P(-u.y,u.x), centre=(a+b)/2
    static func gate(_ x:Double,_ z:Double)->P {centre+u*x+n*z}
    static let footway=[P(429.56,396.26),P(406.31,419.24),P(367.75,488.5),P(327.75,564.21),P(320.12,577.73)]
    static let court=P(257.50,448.87), along=normalize(P(23.32,18.67))
    static let across=P(-along.y,along.x)
    static func pitch(_ x:Double,_ z:Double)->P {court+along*x+across*z}
    static func apron(_ p:P)->Double? {
        let q=p-centre, x=dot(q,u), z=dot(q,n)
        guard z >= -6 && z<=0.65 && x >= -2.35-z*0.32 && x<=4.32+z*0.51 else {return nil}
        return 0.04+0.105*min(1,(z+6)/5.5)
    }
}

struct ParkBarrier {
    let a,b:P, radius:Double
    func blocks(_ p:P)->Bool {
        let d=b-a, t=min(1,max(0,dot(p-a,d)/max(1e-8,dot(d,d))))
        return distance_squared(p,a+t*d)<radius*radius
    }
}

extension World {
    func barrier(_ a:P,_ b:P,_ radius:Double) {
        let reach=radius+0.34
        let lo=PKey(floor((simd_min(a,b)-reach)/20)),hi=PKey(floor((simd_max(a,b)+reach)/20))
        for i in lo.x...hi.x {for j in lo.y...hi.y {
            parkEdges[PKey(i,j),default:[]].append(ParkBarrier(a:a,b:b,radius:reach))
        }}
    }
    // Index the actual open ironwork, including spaces between bars, for
    // impact and visibility tests. The movement hull spans a whole panel.
    func parkMesh(_ p:P,_ direction:P,material:SurfaceKind = .stone,_ draw:(Front)->Void) {
        let m=tile(p), first=m.vert.count
        m.offset=survey.height(p)
        precondition(m.contactRanges.isEmpty)
        draw(Front(m,p,direction))
        defer {m.contactRanges.removeAll(keepingCapacity:true)}
        var next=0, current=material
        m.offset=0
        for i in stride(from:first,to:m.vert.count,by:3) {
            let a=V(m.vert[i].pos), b=V(m.vert[i+1].pos), c=V(m.vert[i+2].pos)
            // The timber UV range is assigned when emitting the triangle.
            while next<m.contactRanges.count && i>=m.contactRanges[next].0 {
                current=m.contactRanges[next].1
                next+=1
            }
            let finish:SurfaceKind=m.vert[i].uv.x < -10 ? .wood:current
            let low=simd_min(a,simd_min(b,c)),high=simd_max(a,simd_max(b,c))
            let lo=PKey(floor((P(low.x,low.z)-0.51)/20)),hi=PKey(floor((P(high.x,high.z)+0.51)/20))
            for x in lo.x...hi.x {for y in lo.y...hi.y {
                parkShell[PKey(x,y),default:[]].append((a,b,c,finish))
            }}
        }
    }
    func elmsPark() {
        let iron=0x29302e, stone=0x938672
        let gate=Elms.gate
        let pillars=[-4.50,-1.98,1.98,4.50]
        for x in pillars {barrier(gate(x,-0.25),gate(x,0.25),0.38)}
        barrier(gate(-4.5,0),gate(1.98,0),0.105)
        // The narrow pedestrian entrance remains open beside the paired gates.
        for (z,z2) in [(-6.0,-0.5),(-0.5,0.65)] {
            func corner(_ t:Double,_ right:Bool)->V {
                let p=gate(right ? 4.32+t*0.51 : -2.35-t*0.32,t)
                return survey.point(p,0.04+0.105*min(1,(t+6)/5.5))
            }
            let apron=[corner(z,false),corner(z,true),corner(z2,true),corner(z2,false)]
            turf.exclude(apron.map{P($0.x,$0.z)})
            tile(Elms.centre).quad(apron[0],apron[1],apron[2],apron[3],0x8e887e)
        }
        parkMesh(Elms.centre,Elms.u) { f in
            func masonry(_ x:Double,_ w:Double,_ d:Double,_ count:Int) {
                f.box(x,0,w-0.045,d-0.045,-0.3,Double(count)*0.147,0x72695e)
                var random=UInt64(153+Int((x+5)*791))
                func next()->Double {
                    random=random &* 6364136223846793005 &+ 1
                    return Double(random>>32)/4294967296
                }
                for j in 0..<count {
                    let y=Double(j)*0.147
                    var cursor = -w/2
                    while cursor<w/2-0.01 {
                        var span=min(w/2-cursor,0.18+0.35*next())
                        if w/2-cursor-span<0.16 {span=w/2-cursor}
                        let tint=[0xa59681,0xb6a687,0x867969,0xb4a58c,0x938577,0xc0ad8e][Int(next()*6)]
                        f.box(x+cursor+span/2,next()*0.02-0.01,span-0.009,d+next()*0.036,y,y+0.137,tint)
                        cursor+=span
                    }
                }
                let top=Double(count)*0.147
                f.box(x,0,w+0.057,d+0.057,top-0.01,top+0.109,stone)
                f.box(x,0,w-0.032,d-0.032,top+0.109,top+0.193,0xb2a58b)
            }
            for x in pillars {
                masonry(x,0.76,0.73,21)
                if abs(x)<3 {
                    f.box(x,0.416,0.445,0.038,1.69,2.14,iron)
                    f.panel(x,0.44,0.404,1.712,2.12,0xe3deca)
                    f.sign("ELMS PARK",0.368,0.082,0.449,2.001,iron,x)
                    for j in 0..<4 {
                        let y=1.77+Double(j)*0.045
                        f.panel(x,0.446,j==0 ? 0.18:0.31,y,y+0.009,0x766f64)
                    }
                }
            }
            masonry(-3.24,1.81,0.48,7)
            for i in 0...12 {f.box(-4.07+Double(i)*0.139,0,0.024,0.028,1.18,2.21,iron)}
            for y in [1.25,2.18] {f.box(-3.24,0,1.79,0.045,y,y+0.03,iron)}
            for sign in [-1.0,1.0] {
                for y in [0.24,0.86,2.38,2.56] {f.box(sign*0.815,0,1.61,0.041,y,y+0.036,iron)}
                for i in 0...20 {
                    let x=0.024+Double(i)*0.079
                    let high=i%2==0 ? 2.64:0.87
                    f.box(x*sign,0,i==0 ? 0.042:0.017,0.028,0.22,high,iron)
                    if i%2==0 {
                        f.arch(sign*(x+0.078),0.024,2.47,0.067,0.066,0.013,iron)
                        f.arch(sign*(x+0.078),0.024,2.47,0.067,-0.066,-0.013,iron)
                    }
                }
                func crest(_ t:Double)->Double {2.59+0.53*(1+cos(t*Double.pi))/2}
                for j in 0..<24 {
                    let t=Double(j)/24,t2=Double(j+1)/24
                    let p=f.point(sign*1.6*t,0),q=f.point(sign*1.6*t2,0)
                    for y in [0.0,0.107] {
                        let l=crest(t)+y,r=crest(t2)+y
                        f.m.quad(v(p,l),v(q,r),v(q,r+0.026),v(p,l+0.026),iron)
                    }
                }
                f.box(sign*0.031,0,0.045,0.05,2.51,3.37,iron)
                f.arch(sign*0.27,0,2.68,0.19,0.29,0.025,iron)
            }
        }
        // The stopping restriction is visible across the gate in the council
        // photograph. Follow the measured road axis through its slight bend.
        let street=[P(402.39,369.02),Elms.footway[0],P(462.37,431.43)]
        for (a,b) in zip(street,street.dropFirst()) {
            let u=normalize(b-a), n=P(-u.y,u.x)
            for d in [3.18,3.35] {ribbon(a+n*d,b+n*d,0.081,0.061,0xd7b559)}
        }
        parkHouse()
        parkLights()
        gamesArea()
        playground()
    }
    private func parkHouse() {
        // The combined OS outline includes a low rear range. The street half
        // reaches 9–11 metres on the DSM, with a blank rendered park wall.
        let b=survey.buildings.first{$0.id==9000000824}!, p=b.points
        let u=normalize(p[0]-p[3]), w=distance(p[0],p[3])
        let origin=(p[0]+p[3])/2
        parkMesh(origin,u) {f in
            let cream=0xe6dcc6, brick=0xa76145, roof=0x854d3d
            f.box(0,-3.815,w+0.07,7.66,2.88,8.29,cream)
            f.panel(0,0.054,w+0.05,-0.28,8.29,brick)
            for z in [0.026,-7.65] {
                f.m.tri(v(f.point(-w/2,z),8.29),v(f.point(w/2,z),8.29),v(f.point(0,z),10.81),brick)
            }
            for side in [-1.0,1.0] {
                let x=(w/2+0.17)*side
                f.m.quad(v(f.point(x,0.14),8.24),v(f.point(x,-7.84),8.24),v(f.point(0,-7.84),10.86),v(f.point(0,0.14),10.86),roof)
                f.box(side*w/2,-3.84,0.28,7.98,8.15,8.32,0x453e38)
                f.box(side*(w/2-0.18),0.103,0.112,0.11,-0.14,8.29,0x463c36)
            }
            for y in [3.07,3.23,6.12,6.26] {f.box(0,0.069,w,0.055,y,y+0.074,0x624640)}
            for x in [-1.21,1.21] {
                for y in [0.94,4.0,6.71] {
                    let top=y+(y>6 ? 1.18:1.75)
                    f.panel(x,0.084,1.23,y,top,0x344451)
                    for dx in [-0.62,0.0,0.62] {f.box(x+dx,0.112,0.059,0.073,y,top,0xe3dbc8)}
                    f.box(x,0.125,1.36,0.175,y-0.086,y+0.018,0xc0ad99)
                    f.panel(x,0.139,1.22,(y+top)/2,(y+top)/2+0.048,0xe3dbc8)
                    f.arch(x,0.115,top,0.635,0.146,0.115,0x744235)
                }
            }
        }
        // Short side returns bound the entrance without closing the walking route.
        for side in [-1.0,1.0] {
            let a=Elms.gate(4.5*side,0),b=a-Elms.n*14.5
            barrier(a,b,0.08)
            parkMesh(a,b-a) { f in
                for j in 0...10 {
                    f.box(Double(j)*1.45,0,0.095,0.094,-0.2,1.58,0x4c4940)
                }
                for j in 0..<145 {f.panel(Double(j)*0.1,0,0.029,0.04,1.49,0x34372e)}
                for y in [0.15,1.39] {f.box(7.25,0,14.5,0.059,y,y+0.062,0x34372e)}
            }
        }
    }
    private func parkLights() {
        let iron=0x293133
        for (a,b) in zip(Elms.footway,Elms.footway.dropFirst()) {
            let u=normalize(b-a), n=P(-u.y,u.x)
            let count=Int((distance(a,b)/23).rounded())
            for j in 0..<count {
                let p=a+(b-a)*((Double(j)+0.65)/Double(count))-n*1.28
                barrier(p,p,0.106)
                parkMesh(p,u) { f in
                    for (w,low,top) in [(0.235,-0.12,0.15),(0.164,0.15,0.98),(0.205,0.97,1.06),(0.093,1.06,4.21),(0.31,4.18,4.27),(0.46,4.73,4.8)] {
                        f.box(0,0,w,w,low,top,iron)
                    }
                    f.box(0,0,0.296,0.296,4.27,4.73,0xc3c5b4)
                    for x in [-0.16,0.16] {for z in [-0.16,0.16] {f.box(x,z,0.032,0.032,4.26,4.74,iron)}}
                    let ring=[P(-0.25,-0.25),P(0.25,-0.25),P(0.25,0.25),P(-0.25,0.25)]
                    for (s,t) in edges(ring) {f.m.tri(v(f.point(s.x,s.y),4.8),v(f.point(t.x,t.y),4.8),v(p,5.04),iron)}
                    f.box(0,0,0.055,0.055,5,5.16,iron)
                }
            }
        }
    }
    private func gamesArea() {
        let pitch=Elms.pitch, steel=0x304f43, line=0xd4cfae
        let width=13.885, span=29.875
        let corners=[P(257.50,448.87),P(280.82,467.54),P(272.12,478.36),P(263.42,489.18),P(240.10,470.51),P(248.80,459.70)]
        let floor=[corners[0],corners[1],corners[3],corners[4]]
        // Surface clipping requires a convex perimeter in traversal order.
        for i in floor.indices {
            let a=floor[(i+1)%4]-floor[i], b=floor[(i+2)%4]-floor[i]
            precondition(a.x*b.y-a.y*b.x>810)
        }
        surface(floor,0.05,0x646963)
        func fence(_ a:P,_ b:P) {
            let count=Int(ceil(distance(a,b)/2.52))
            barrier(a,b,0.055)
            for i in 0..<count {
                let p=a+(b-a)*Double(i)/Double(count), q=a+(b-a)*Double(i+1)/Double(count)
                let w=distance(p,q)
                parkMesh(p,q-p) { f in
                    let dy=survey.height(q)-survey.height(p)
                    f.box(0,0,0.079,0.079,-0.096,3.19,steel)
                    if i==count-1 {f.box(w,0,0.079,0.079,dy-0.096,dy+3.19,steel)}
                    for k in 1..<31 {
                        let x=w*Double(k)/31, y=dy*Double(k)/31
                        f.panel(x,0,0.009,0.08+y,3.12+y,steel)
                    }
                    for k in 0...15 {
                        let y=0.08+Double(k)*0.202, r=k%5==0 ? 0.036:0.009
                        f.m.quad(v(p,y),v(q,y+dy),v(q,y+dy+r),v(p,y+r),steel)
                    }
                    f.box(w/2,0,w,0.055,-0.04,0.24,steel)
                }
            }
        }
        // Breaks in the two outer sidelines give access to both enclosures.
        for (i,j) in [(0,1),(4,3)] {
            let p=corners[i],q=corners[j]
            fence(p,p+Elms.along*13.9)
            fence(p+Elms.along*15.98,q)
        }
        for (i,j) in [(1,2),(2,3),(4,5),(5,0),(5,2)] {fence(corners[i],corners[j])}
        func stripe(_ a:P,_ b:P,_ ink:Int) {
            ribbon(pitch(a.x,a.y),pitch(b.x,b.y),0.065,0.059,ink)
        }
        for z in [width/2,width*1.5] {
            let inset=1.13
            let boundary=[P(inset,z-6.1),P(span-inset,z-6.1),P(span-inset,z+6.1),P(inset,z+6.1)]
            for (p,q) in edges(boundary) {stripe(p,q,line)}
            stripe(P(span/2,z-6.1),P(span/2,z+6.1),line)
            for x in [span/2,6.21,span-6.21] {
                let circle=(0..<48).map {i -> P in
                    let t=Double(i)*Double.pi/24
                    return P(x+cos(t)*1.69,z+sin(t)*1.69)
                }
                for (p,q) in edges(circle) {stripe(p,q,line)}
            }
            for sign in [1.0,-1.0] {
                let x=sign>0 ? 0.0:span
                for d in [-1.88,1.88] {stripe(P(x+sign*inset,z+d),P(x+sign*6.21,z+d),line)}
                stripe(P(x+sign*6.21,z-1.88),P(x+sign*6.21,z+1.88),line)
                let base=pitch(x+sign*0.17,z)
                // Orient the front of the goal towards the centre of play.
                parkMesh(base,-sign*Elms.across) { f in
                    let white=0xdddcd1, orange=0xc4532d
                    for side in [-1.5,1.5] {
                        f.box(side,0.57,0.086,0.086,0.01,2.13,white)
                        f.box(side,0.28,0.075,0.58,2.04,2.13,white)
                        for j in 0..<8 {f.box(side,0.28,0.027,0.54,0.29+Double(j)*0.23,0.315+Double(j)*0.23,steel)}
                    }
                    f.box(0,0.57,3.08,0.084,2.05,2.14,white)
                    f.box(0,0.01,0.14,0.14,0.01,3.83,steel)
                    f.box(0,0.44,0.122,0.94,3.49,3.63,steel)
                    f.box(0,0.93,1.81,0.076,2.91,4.01,white)
                    for dx in [-0.89,0.89,-0.295,0.295] {
                        f.panel(dx,0.974,0.039,abs(dx)>0.5 ? 2.92:3.1,abs(dx)>0.5 ? 4.01:3.57,0x363a39)
                    }
                    for y in [2.91,3.1,3.55,3.97] {f.panel(0,0.975,y<3 || y>3.9 ? 1.8:0.61,y,y+0.035,0x363a39)}
                    f.box(0,1.052,0.152,0.18,3.04,3.12,orange)
                    func hoop(_ i:Int,_ r:Double,_ h:Double)->V {
                        let a=Double(i)*Double.pi/16
                        return v(f.point(cos(a)*r,1.34+sin(a)*r),h)
                    }
                    for j in 0..<32 {
                        f.m.quad(hoop(j,0.24,3.1),hoop(j+1,0.24,3.1),hoop(j+1,0.24,3.13),hoop(j,0.24,3.13),orange)
                        f.m.quad(hoop(j,0.24,3.13),hoop(j+1,0.24,3.13),hoop(j+1,0.21,3.13),hoop(j,0.21,3.13),orange)
                    }
                }
                barrier(pitch(x+sign*0.74,z-1.5),pitch(x+sign*0.74,z+1.5),0.06)
            }
        }
        for p in [P(252.98,482.71),P(270.23,456.99),P(391,477.97),P(363.77,504.95)] {
            let axis=p.x>300 ? normalize(P(-40,75)):(p.x<260 ? -Elms.along:Elms.along)
            parkMesh(p,axis) {$0.bench(0,0)}
            barrier(p-axis*0.87,p+axis*0.87,0.24)
        }
        for p in [P(251.21,481.32),P(272.08,458.39),P(381.37,393.71),P(274.12,523.8),P(320.52,570.14)] {
            barrier(p,p,0.247)
            parkMesh(p,Elms.along) { f in
                f.box(0,0,0.43,0.43,-0.06,0.93,0x323d38)
                f.box(0,0,0.46,0.46,0.83,0.89,0x344c50)
                f.box(0,0,0.339,0.339,0.932,0.94,0x171b1b)
            }
        }
    }
}

func checkElms() {
    let gate=Elms.gate, pitch=Elms.pitch
    precondition(!world.clear(gate(0,0)) && !world.clear(gate(-3.27,0)))
    let high=world.contact(world.survey.point(gate(-8.1,-4),15),world.survey.point(gate(-8.1,-4),4))!
    precondition(high.point.y-world.survey.height(gate(-8.1,-4))>9)
    let eye=world.survey.point(gate(0.031,2),1.64)
    precondition(!world.unobstructed(eye,world.survey.point(gate(0.031,-1),1.64)))
    precondition(world.unobstructed(world.survey.point(gate(0.103,2),1.64),world.survey.point(gate(0.103,-1),1.64)))
    precondition(world.unobstructed(world.survey.point(gate(3.21,2),1.68),world.survey.point(gate(3.21,-4),1.68)))
    var walk=Run(exploring:true)
    walk.position=gate(3.21,1.8)
    walk.yaw=atan2(Elms.n.x,Elms.n.y)
    for _ in 0..<145 {_=walk.advance(Run.step,Controls(move:P(0,1)))}
    precondition(dot(walk.position-Elms.centre,Elms.n) < -1)
    for (z,d) in [(0.0,1.0),(27.77,-1.0)] {
        precondition(!world.clear(pitch(10,z)))
        for j in -5...30 {precondition(world.clear(pitch(14.94,z+d*Double(j)*0.2)))}
        let p=pitch(1.1,z+d*6.94)
        let hit=world.contact(world.survey.point(pitch(4,z+d*6.94),3.7),world.survey.point(pitch(0,z+d*6.94),3.7))!
        precondition(distance(P(hit.point.x,hit.point.z),p)<0.12)
    }
    precondition(!world.clear(pitch(14.94,13.89)))
    print("Validated Elms Park gate walk, ironwork impacts, both court entrances, divider and backboards")
}
