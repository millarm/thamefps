import Foundation
import simd

/// Southern Road, December 2026. Preserve the historic footprints in the
/// source survey and apply the dated changes before building spatial indices.
enum SouthernWorks {
    static let changing=322648553, scouts=322648554
    static let fence=[P(-286,124.4),P(-286,150),P(-270,161.3),P(-231,160.8),
                      P(-226,157),P(-225,149),P(-204,125),P(-235,89.5),
                      P(-253,104),P(-255,124.4)]
    static func contains(_ p:P)->Bool {
        p.x >= -286 && p.x <= -204 && p.y >= 89.5 && p.y <= 161.3 && inside(p,fence)
    }
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        town.buildings.removeAll{$0.id==changing}
        roofs[changing]=nil
        guard let b=town.buildings.first(where:{$0.id==scouts}) else {return}
        let p=b.points, u=normalize(p[1]-p[0])
        let west=(p[0]+p[3])/2+u*7.86, east=(p[1]+p[2])/2-u*7.86
        let verts=p.map{V($0.x,$0.y,0)}+[west,east].map{V($0.x,$0.y,3.136)}
        roofs[scouts]=Roof(kind:"hip",base:2.646,vertices:verts,
                           faces:[0,1,5,0,5,4,1,2,5,2,3,4,2,4,5,3,0,4],edges:[0,1,1,2,2,3,3,0])
    }
}

extension World {
    func scoutHall(_ b:Building,_ m:Batch,_ h:Double) {
        let p=b.points, dark=0x343338, brick=0x964633
        roofs[b.id]!.draw(m,h,0x494850,brick)
        for i in p.indices {
            let a=p[(i+1)%4], b=p[i], length=distance(a,b)
            let f=Front(m,a,b-a)
            m.wall(a,b,-0.75,h,brick)
            f.box(length/2,0.125,length+0.32,0.31,h-0.155,h+0.015,dark)
            f.rod(f.pos(-0.2,0.304,h-0.12),f.pos(length+0.2,0.304,h-0.12),0.065,0x242126)
            for x in [0.35,length-0.35] {
                f.rod(f.pos(x,0.095,-0.41),f.pos(x,0.095,h-0.37),0.051,dark)
                f.rod(f.pos(x,0.095,h-0.37),f.pos(x,0.30,h-0.12),0.051,dark)
                for y in [0.41,1.94] {f.box(x,0.08,0.134,0.136,y,y+0.04,0x5a5554)}
            }
            if i==2 {
                for x in [3.8,9.3,14.8] {
                    f.box(x,0.052,3.1,0.13,0.74,2.25,dark)
                    for j in -9...9 {
                        let dx=x+Double(j)*0.154
                        m.timber=(f.pos(dx,0,0.78),V(0,1,0))
                        f.box(dx,0.118,0.145,0.064,0.79,2.19,j%2==0 ? 0x714838:0x815241)
                        m.timber=nil
                    }
                    f.box(x,0.09,3.21,0.24,0.69,0.77,0xa38e79)
                }
                // Skylights follow the slope of the long southern roof plane.
                for x in [8.6,12.58,16.56] {
                    for (w,lo,hi,rise,ink) in [(0.56,4.27,5.69,0.067,dark),(0.47,4.36,5.6,0.086,0x96a6b0)] {
                        func q(_ shift:Double,_ d:Double)->V {f.pos(x+shift,-d,h+rise+d*3.136/7.94)}
                        m.quad(q(-w,hi),q(-w,lo),q(w,lo),q(w,hi),ink)
                    }
                }
            }
            if i==1 {
                let x=length*0.49
                f.box(x,0.09,2.34,0.195,0.02,2.36,dark)
                for sign in [-1.0,1.0] {
                    let k=x+sign*0.543
                    f.box(k,0.18,1.064,0.065,0.06,2.26,0x31564f)
                    f.box(k,0.219,0.48,0.036,1.23,1.98,0x344351)
                    f.box(x+sign*0.104,0.244,0.032,0.09,0.89,1.18,0xb7af97)
                }
                f.box(x,0.42,3.46,0.92,2.36,2.49,dark)
                f.box(x+2.6,0.084,2.15,0.11,1.48,1.98,0x373247)
                f.sign("1st THAME SCOUTS",1.94,0.26,0.147,1.73,0xefe9dd,x+2.6)
            }
        }
    }

    func southernWorks() {
        let site=SouthernWorks.fence
        // Fan out from a point with sight of the entire perimeter. The road and
        // the Scout entrance remain outside the enclosure.
        let hub=P(-249,137)
        for (i,pair) in edges(site).enumerated() {
            let (a,b)=pair
            surface([hub,a,b],0.071,0x644d40)
            barrier(a,b,0.09)
            let span=distance(a,b), count=Int(ceil(span/3.5)), w=span/Double(count)
            let u=normalize(b-a)
            for j in 0..<count {
                let p=a+u*(Double(j)*w), rise=survey.height(p+u*w)-survey.height(p)
                parkMesh(p,u,material:.metal) { f in
                    let steel=0x969892
                    f.box(0,0,0.22,0.63,-0.035,0.18,0x373638)
                    for x in [0.045,w-0.045] {
                        let y=rise*x/w
                        f.rod(f.pos(x,0,y+0.095),f.pos(x,0,y+2.065),0.024,steel,6)
                    }
                    for h in [0.233,2.048] {
                        f.rod(f.pos(0.045,0,h),f.pos(w-0.045,0,h+rise),0.022,steel,6)
                    }
                    let n=Int(w/0.115)
                    for k in 1..<n {
                        let x=w*Double(k)/Double(n),y=rise*x/w
                        f.panel(x,0,0.006,0.23+y,2.05+y,0x797e7a)
                    }
                    for k in 1..<9 {
                        let y=0.23+Double(k)*0.202
                        f.m.quad(f.pos(0.05,0,y),f.pos(w-0.05,0,y+rise),
                                 f.pos(w-0.05,0,y+rise+0.006),f.pos(0.05,0,y+0.006),0x797e7a)
                    }
                    if i==6 && j==6 {
                        f.box(w/2,0.04,2.96,0.025,0.52,1.93,0x552247)
                        f.box(w/2,0.057,2.96,0.012,0.52,0.61,0xe1b76e)
                        f.sign("OPENING IN 2028",2.57,0.304,0.061,1.577,0xf3cb81,w/2)
                        f.sign("THAME COMMUNITY",2.04,0.155,0.061,1.22,0xf7edd7,w/2)
                        f.sign("& YOUTH CENTRE",1.98,0.155,0.061,1.008,0xf7edd7,w/2)
                    } else if (j+2*i)%5==1 {
                        f.box(0.54,0.035,0.38,0.019,1.18,1.71,0xe3dfcd)
                        f.box(0.54,0.051,0.34,0.012,1.53,1.67,0xb63427)
                        f.sign("DANGER",0.30,0.079,0.059,1.60,0xffffff,0.54)
                        f.sign("KEEP OUT",0.31,0.072,0.059,1.41,0x24282d,0.54)
                    }
                }
            }
        }
        // Formwork and reinforcement for the linked foundation pads.
        for (p,w,d) in [(P(-260,139.9),43.4,12.2),(P(-274.4,130),14.6,7.6)] {
            parkMesh(p,P(1,0),material:.metal) { f in
                f.m.offset=survey.height(P(-245,139))
                f.box(0,0,w,d,-0.96,0.197,0x564744)
                for s in [-1.0,1.0] {
                    f.box(0,s*d/2,w,0.105,-0.74,0.32,0xb18a52)
                    f.box(s*w/2,0,0.105,d,-0.74,0.32,0xb18a52)
                }
                for k in 1..<Int(w/0.32) {f.box(Double(k)*0.32-w/2,0,0.025,d,0.198,0.224,0x8e6251)}
                for k in 1..<Int(d/0.32) {f.box(0,Double(k)*0.32-d/2,w,0.025,0.224,0.25,0x865948)}
            }
        }
        // Spoil is banked beside the excavators, clear of the main pour.
        var rng=RandomStream(state:322648553)
        for (p,w,d,h) in [(P(-228,121),6.2,3.8,1.71),(P(-220,119),4.5,2.7,1.38),
                           (P(-249,149.2),3.7,1.75,0.96),(P(-270,153),4.5,2.7,1.68),
                           (P(-236.5,129),3.1,2.0,1.16)] {
            parkMesh(p,P(1,0)) { f in
                var ring=[V]()
                for j in 0..<18 {
                    let a=Double(j)*Double.pi/9, k=0.78+0.28*rng.next()
                    ring.append(f.pos(cos(a)*w*k,sin(a)*d*k,-0.23))
                }
                for level in 1...3 {
                    let k=1-Double(level)*0.303
                    var next=[V]()
                    for j in 0..<18 {
                        let a=Double(j)*Double.pi/9+0.085*Double(level),r=k*(0.78+0.33*rng.next())
                        next.append(f.pos(w*(cos(a)*r+0.13*(1-k)),sin(a)*d*r,h*(1-k+0.16*rng.next())))
                    }
                    for j in 0..<18 {
                        let end=(j+1)%18
                        f.m.quad(ring[end],ring[j],next[j],next[end],0x513b30)
                    }
                    ring=next
                }
                for j in 0..<18 {f.m.tri(ring[(j+1)%18],ring[j],f.pos(w*0.13,0,h),0x513b30)}
            }
        }
        for p in [P(-249,116),P(-246,106),P(-242,112)] {
            parkMesh(p,P(0,1),material:.metal) { f in
                f.box(0,0,6.04,2.42,0.02,2.64,0x284370)
                for j in -15...15 {f.box(Double(j)*0.184,0,0.069,2.50,0.16,2.55,0x345884)}
                f.box(0,0,6.12,2.55,2.56,2.69,0x777e81)
                for x in [-1.52,1.52] {
                    f.box(x,1.25,1.72,0.06,1.05,2.14,0xe2ddd1)
                    f.box(x,1.295,1.57,0.04,1.125,2.075,0x394756)
                    for k in -4...4 {f.box(x+Double(k)*0.16,1.33,0.019,0.022,1.11,2.10,0xaaa99e)}
                }
                let end=Front(f.m,p,P(-1,0))
                for x in [-0.57,0.57] {
                    end.box(x,-3.04,1.10,0.064,0.14,2.51,0x325986)
                    for s in [-0.32,0.32] {
                        end.rod(end.pos(x+s,-3.085,0.18),end.pos(x+s,-3.085,2.47),0.025,0xb6b8ad)
                    }
                }
                for x in [-2.97,2.97] {f.box(x,0,0.129,2.53,0,2.64,0x203861)}
            }
        }
        for (p,a,paint) in [(P(-232,152),0.44,0xb74239),(P(-259,155),2.92,0xe5a132),
                             (P(-215,129),1.46,0xcf8730),(P(-238,123),-1.6,0xd4662b)] {
            parkMesh(p,P(cos(a),sin(a)),material:.metal) {$0.excavator(paint)}
        }
    }
}

private extension Front {
    func excavator(_ yellow:Int) {
        let tyre=0x302d2b, black=0x292a2b, glass=0x405463
        for s in [-1.0,1.0] {
            let z=s*0.81
            box(0,z,2.81,0.44,0.12,0.68,tyre)
            for x in [-1.37,1.37] {
                rod(pos(x,z-0.218,0.4),pos(x,z+0.218,0.4),0.28,tyre,12)
                rod(pos(x,z-0.229,0.4),pos(x,z+0.229,0.4),0.19,0x645747,10)
            }
            for k in -7...7 {box(Double(k)*0.183,z,0.14,0.478,0.114,0.713,0x443d36)}
        }
        rod(pos(0,0,0.42),pos(0,0,0.91),0.86,black,16)
        box(-0.31,0,2.79,1.93,0.87,1.31,yellow)
        box(-1.16,0,1.08,1.86,1.29,1.78,yellow)
        for k in 0..<7 {box(-1.18,0,0.72,1.882,1.33+Double(k)*0.053,1.352+Double(k)*0.053,tyre)}
        box(0.135,0.456,1.51,0.974,1.29,2.765,glass)
        for x in [-0.62,0.07,0.89] {
            for z in [-0.035,0.942] {box(x,z,0.059,0.056,1.3,2.78,black)}
        }
        box(0.135,0.456,1.63,1.051,2.75,2.846,black)
        box(0.135,0.456,1.56,1.047,1.47,1.555,black)
        rod(pos(-0.41,0.36,2.82),pos(-0.41,0.36,2.999),0.08,0xffa540)
        func joint(_ x:Double,_ h:Double)->V {pos(x,-0.36,h)}
        let a=joint(0.48,1.29), b=joint(1.55,3.54), c=joint(3.21,3.89), d=joint(3.58,0.595)
        for (start,end,r) in [(a,b,0.223),(b,c,0.198),(c,d,0.156)] {rod(start,end,r,yellow,6)}
        for point in [a,b,c,d] {rod(point-v(n*0.226,0),point+v(n*0.226,0),0.102,tyre,8)}
        for (start,end) in [(joint(1.06,1.16),b),(joint(1.56,3.89),joint(3.22,4.14)),
                            (joint(3.57,3.51),joint(3.79,0.62))] {
            rod(start,end,0.052,0xb7b9af)
            rod(start,start+(end-start)*0.58,0.093,yellow)
        }
        box(3.27,-0.36,0.88,0.94,0.073,0.42,0x56493a)
        box(3.61,-0.36,0.19,0.93,0.39,0.77,0x625040)
        for i in -2...2 {box(2.77,-0.36+Double(i)*0.19,0.25,0.074,0.071,0.163,0x898273)}
    }
}

func checkSouthernWorks() {
    precondition(!world.town.buildings.contains{$0.id==SouthernWorks.changing})
    precondition(world.roofs[SouthernWorks.changing]==nil)
    let former=P(-245,139)
    precondition(world.unobstructed(world.survey.point(former,7),world.survey.point(former,0.6)))
    let slab=world.contact(world.survey.point(former,0.6),world.survey.point(former,0.1))!
    precondition(slab.material == .metal && slab.point.y-world.survey.height(former)>0.19)
    precondition(!world.clear(former) && world.streetRise(former)==0.071)
    for (a,b) in edges(SouthernWorks.fence) {
        let p=(a+b)/2, key=PKey(floor(p/20))
        precondition(world.parkEdges[key]?.contains{$0.blocks(p)}==true)
    }
    for p in [P(-267.5,154.28),P(-261.42,148.36)] {
        precondition(!(world.trunks[PKey(floor(p/20))] ?? []).contains{distance($0.0,p)<0.001})
    }
    for i in 0...100 {
        let t=Double(i)/100
        precondition(world.clear(P(-258,105+18*t)))
        precondition(world.clear(P(-286+84*t,166)))
    }
    let excavator=P(-232,152)
    precondition(world.contact(world.survey.point(excavator,4),world.survey.point(excavator,0.3))?.material == .metal)
    print("Validated Southern Road demolition, steelwork, fence, Scout access and open field crossing")
}
