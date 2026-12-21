import simd

/// Six houses on the north-west side of Cromwell Avenue. The two central
/// ridges point towards the road and their garage returns are lower.
enum Cromwell {
    static let ids=[9000000813,9100008131,9100008133,9100008135,9100008137,9100008139]
    static let depth=[2.92,2.88,2.51,2.55,2.72,2.66]
    static let paint=[0x4d6376,0x5384ab,0x304d42,0x7d4237,0x304a65,0x62725d]
    static let half=1.75
    static func plan(_ home:Home,_ index:Int)->[P] {
        let c=home.b-home.u*2.04
        let l=c-home.u*half, r=c+home.u*half
        return [l,r,r+home.n*depth[index],l+home.n*depth[index]]
    }

    static func check(_ world:World) {
        for (i,key) in ids.enumerated() {
            let home=world.homes[key]!, roof=world.roofs[key]!
            precondition(roof.kind=="gable" && roof.base>4.7)
            let ridge=roof.vertices.filter{$0.z>1}
            let ends=ridge.map{P($0.x,$0.y)}
            let u=normalize(ends[1]-ends[0])
            precondition(abs(dot(u,(2...3).contains(i) ? home.n:home.u))>0.999)
            let door=home.b-home.u*2.04+home.n*depth[i]
            let start=door+home.n*3
            let eye=world.survey.point(start,1.56)
            let hit=world.contact(eye,eye-v(home.n,0)*4)!
            precondition(hit.material == .metal && abs(dot(P(hit.point.x,hit.point.z)-door,home.n))<0.08)
            precondition(!world.clear(door) && !world.clear(door-home.n))
            let garage=door-home.n*1.1
            let y=world.survey.height(door)
            let cap=world.contact(v(garage,y+6),v(garage,y+1))!
            precondition(abs(cap.point.y-y-((2...3).contains(i) ? 2.8:3.98))<0.18)
            for x in [distance(home.b,home.a)*0.237,distance(home.b,home.a)-2.04] {
                let end=x<3 ? 0.63:depth[i]+0.62
                var player=Run(exploring:true)
                player.position=home.point(x,home.garageRun!)
                player.yaw=atan2(home.n.x,home.n.y)
                for _ in 0..<650 {
                    if dot(player.position-home.a,home.n)<end {break}
                    _=player.advance(Run.step,Controls(move:P(0,1)))
                }
                precondition(distance(player.position,home.point(x,end))<0.1)
            }
        }
        // The generalised footprint used to block all five side passages.
        for (left,right) in zip(ids,ids.dropFirst()) {
            let a=world.homes[left]!, b=world.homes[right]!
            let mid=(a.b+b.a)/2
            let start=mid+a.n*4, end=mid-a.n*9
            for i in 0...65 {precondition(world.clear(start-(Double(i)*0.20)*a.n))}
            precondition(world.unobstructed(world.survey.point(start,1.67),world.survey.point(end,1.67)))
        }
        print("Verified six Cromwell Avenue ridges, garages, twelve approaches and five side passages")
    }
}

extension World {
    func fittedEaves(_ f:Front,_ roof:Roof,_ h:Double) {
        let points=roof.positions(h,h)
        let peak=points.map(\.y).max()!
        let ridge=points.filter{abs($0.y-peak)<0.001}
        let axis=normalize(ridge[1]-ridge[0])
        let stations=ridge.map{dot($0-ridge[0],axis)}
        let a=ridge[0]+axis*(stations.min()!-0.116)
        let b=ridge[0]+axis*(stations.max()!+0.116)
        f.rod(a,b,0.095,0x695048,10)
        let count=Int(ceil(distance(a,b)/0.37))
        for i in 1..<count {
            let p=a+(b-a)*Double(i)/Double(count)
            f.rod(p-axis*0.012,p+axis*0.012,0.102,0x96836c,10)
        }
        for i in stride(from:0,to:roof.edges.count,by:2) {
            let p=points[roof.edges[i]], q=points[roof.edges[i+1]]
            // The exported roof perimeter winds opposite to the wall plan.
            let u=normalize(P(q.x-p.x,q.z-p.z)), n=P(u.y,-u.x)
            let gable=max(p.y,q.y)>h+0.02
            let lip=v(n*0.154,gable ? 0.008:-0.02)
            let drop=V(0,0.145,0)
            f.m.quad(p,q,q+lip,p+lip,0x554847)
            f.m.quad(p+lip,q+lip,q+lip-drop,p+lip-drop,0xe6e1d3)
            f.m.quad(p-drop,q-drop,q+lip-drop,p+lip-drop,0xb8a991)
            if !gable {
                let shift=v(n*0.19,-0.047)
                f.rod(p+shift,q+shift,0.065,0x382f2a)
            }
        }
    }

    func cromwellGarage(_ home:Home,_ id:Int,_ run:Double) {
        let i=Cromwell.ids.firstIndex(of:id)!
        let depth=Cromwell.depth[i], half=Cromwell.half
        let c=home.b-home.u*2.04, mouth=c+home.n*depth
        let low=(2...3).contains(i)
        let plan=Cromwell.plan(home,i)
        for (a,b) in edges(plan) {barrier(a,b,0)}
        // Extend the block paving beneath the threshold to hide terrain seams.
        let end=c+home.n*run
        ribbon(mouth-home.n*0.14,end,2.96,0.043,0x645951)
        ribbon(mouth-home.n*0.10,end,2.75,0.054,0x98675a)
        frontGable(home,id,mouth,depth,half,low ? 2.80:3.98,paint:Cromwell.paint[i])
    }

    /// The two nearby streets use the same brick returns and tiled verges.
    /// A living-room bay takes the place of the steel door on shorter returns.
    func frontGable(_ home:Home,_ id:Int,_ mouth:P,_ depth:Double,_ half:Double,_ peak:Double,
                    paint:Int, bayProbe:Int?=nil) {
        let low=peak<3
        let wall=home.brick(id), iron=0x332f2c, board=0xe6e1d3
        parkMesh(mouth,home.u) { f in
            let m=f.m
            let eave=low ? 2.48:2.54
            let tile=low ? 0x494850:0x554847
            let back = -depth-0.015
            for s in [-1.0,1.0] {
                f.box(s*(half-0.10),back/2,0.20,-back,-0.43,eave,wall)
                let pier=half-1.30
                f.box((half-pier/2)*s,-0.11,pier,0.22,-0.38,2.28,wall)
                f.box(1.342*s,0.006,0.091,0.092,0.062,2.23,iron)
                f.box(1.39*s,0.035,0.042,0.082,0.062,2.23,board)
            }
            f.box(0,-0.09,2*half,0.18,2.22,eave,wall)
            f.box(0,0.014,2.80,0.13,2.18,2.26,0xafa38d)
            f.box(0,0,2.82,0.25,-0.24,0.105,0x91887c)
            m.tri(f.pos(-half,0,eave),f.pos(half,0,eave),f.pos(0,0,peak),wall)
            let pitch=(peak-eave)/half
            for s in [-1.0,1.0] {
                let x=s*(half+0.125), y=eave-pitch*0.125
                let a=f.pos(x,0.17,y), b=f.pos(0,0.17,peak)
                let d=v(f.n*(back-0.17),0)
                let p=s<0 ? a:b, q=s<0 ? b:a
                m.quad(p,q,q+d,p+d,tile)
                let drop=V(0,0.135,0)
                m.quad(p-drop,q-drop,q,p,iron)
                m.quad(p+d-drop,q+d-drop,q-drop,p-drop,0x665747)
                f.rod(a,b,0.047,0x8e7962)
                f.rod(a,a+d,0.072,iron)
                let spout=f.pos(s*(half+0.048),-0.13,y)
                f.rod(spout,spout-V(0,y+0.1,0),0.047,iron)
                for h in [0.42,1.94] {f.box(s*(half+0.04),-0.13,0.118,0.115,h,h+0.038,0x5e5853)}
            }
            f.rod(f.pos(0,back,peak),f.pos(0,0.19,peak),0.084,0x6a5046)
            if let probe=bayProbe {
                weldonWindow(f,id,probe,wall,board)
                return
            }
            m.contactFinish(.metal)
            f.box(0,-0.05,2.61,0.066,0.1,2.19,0x272d32)
            for j in 0..<12 {
                let y=0.11+Double(j)*0.172
                f.box(0,-0.009,2.582,0.032,y,y+0.162,paint)
                f.panel(0,0.009,2.567,y+0.143,y+0.16,0x858b89)
            }
            f.box(0,0.028,0.115,0.04,0.91,1.06,iron)
            f.rod(f.pos(-0.104,0.082,0.99),f.pos(0.104,0.082,0.99),0.019,0xadaeaa)
            f.box(0,0.058,0.034,0.05,0.962,1.014,0x656864)
            f.box(0,0.043,0.128,0.087,2.34,2.455,0x323331)
            f.panel(0,0.089,0.105,2.355,2.432,0xe5d6b0)
        }
    }
}
