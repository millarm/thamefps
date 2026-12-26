import simd

struct DrivePlan:Decodable {
    struct Drive:Decodable {
        let way:Int, a,b:P, half:Double
        var axis:P {normalize(b-a)}
        var normal:P {P(-axis.y,axis.x)}
    }
    let runs:[Drive], solids:[[P]]

    // A portal is a shared OSM vertex between two wall segments. Intersect
    // each segment with the offset drive axis, including skewed entrances.
    func trim(_ p:P,toward q:P)->P {
        for run in runs where run.a==p || run.b==p {
            let t=run.half/abs(dot(q-p,run.normal))
            precondition(t<1)
            return p+(q-p)*t
        }
        return p
    }
}

extension World {
    func coveredDrives(_ plan:DrivePlan,_ b:Building,_ m:Batch,_ h:Double,_ brick:Int,fascia:Bool=true) {
        let first=m.vert.count
        for run in plan.runs {
            let u=run.axis, n=run.normal, span=distance(run.a,run.b)
            let floor=max(survey.height(run.a),survey.height(run.b))-m.offset
            let ceiling=min(h-0.18,floor+2.72)
            func portal(_ p:P)->(P,P) {
                let i=b.points.firstIndex(of:p)!, count=b.points.count
                let neighbours=[b.points[(i+count-1)%count],b.points[(i+1)%count]]
                let ends=neighbours.map{plan.trim(p,toward:$0)}.sorted{dot($0,n)<dot($1,n)}
                for q in ends {
                    let forward=dot(q-p,n)>0
                    let outward=(p==run.a)==forward
                    let start=outward ? p:q, end=outward ? q:p
                    m.wall(start,end,ceiling,h,brick)
                    let f=Front(m,(start+end)/2,end-start)
                    let w=distance(start,end)
                    f.box(0,0.013,w,0.055,ceiling-0.018,ceiling+0.138,0xb5aa94)
                    f.box(0,0.054,w,0.056,ceiling+0.115,ceiling+0.16,0xe6d9c0)
                    if fascia {f.panel(0,0.09,w,h-0.19,h+0.05,0x423833)}
                    let post=Front(m,q,normalize(q-p))
                    post.box(0.063,0,0.14,0.114,-0.62,ceiling,0xb6a993)
                    post.box(0.063,0,0.165,0.142,-0.62,floor+0.34,0x544e46)
                }
                return (ends[0],ends[1])
            }
            let (l,r)=portal(run.a), (s,t)=portal(run.b)
            for (p,q) in [(l,s),(t,r)] {
                let f=Front(m,(p+q)/2,q-p)
                let w=distance(p,q)
                m.wall(p,q,min(-0.65,floor-0.5),ceiling,0x928678)
                f.box(0,0.012,w,0.03,-0.58,floor+0.32,0x514942)
                f.box(0,0.023,w,0.046,floor+0.32,floor+0.365,0x827665)
                f.box(0,0.034,w,0.068,ceiling-0.22,ceiling,0x554847)
            }
            m.quad(v(l,ceiling),v(s,ceiling),v(run.b,ceiling),v(run.a,ceiling),0xb9ac94)
            m.quad(v(run.a,ceiling),v(run.b,ceiling),v(t,ceiling),v(r,ceiling),0xb9ac94)
            let f=Front(m,run.a,u)
            let count=Int(ceil(span/2.5))
            for j in 1..<count {
                let x=span*Double(j)/Double(count)
                f.box(x,0,0.132,2*run.half,ceiling-0.145,ceiling,0x493d34)
                if j%2==1 {
                    f.box(x,0,0.146,0.68,ceiling-0.185,ceiling-0.145,0x353838)
                    f.box(x,0,0.099,0.55,ceiling-0.212,ceiling-0.185,0xf2e9d7)
                }
            }
        }
        driveShell[b.id]=stride(from:first,to:m.vert.count,by:3).map {
            (V(m.vert[$0].pos),V(m.vert[$0+1].pos),V(m.vert[$0+2].pos))
        }
    }
}

func checkPassages(_ world:World) {
    precondition(world.driveShell.count==7)
    for plan in world.drivePlans.values {
        for run in plan.runs {
            let u=run.axis, mid=(run.a+run.b)/2
            let start=run.a-u, end=run.b+u
            print("Covered drive",run.way)
            for i in 0...40 {precondition(world.clear(start+(end-start)*(Double(i)/40)))}
            let eye=world.survey.point(mid,1.67)
            precondition(world.unobstructed(world.survey.point(start,1.67),world.survey.point(end,1.67)))
            let top=world.contact(eye,eye+V(0,4,0))!
            precondition((0.38...(run.half>1.8 ? 2.4:1.7)).contains(top.point.y-eye.y))
            for side in [-run.normal,run.normal] {
                precondition(!world.clear(mid+side*run.half))
                let hit=world.contact(eye,eye+v(side,0)*(run.half+0.25))!
                precondition(abs(distance(hit.point,eye)-run.half)<(run.half==1.85 ? 0.21:0.02))
            }
            var player=Run(exploring:true)
            player.position=start
            player.yaw=atan2(-u.x,-u.y)
            for _ in 0..<900 {
                _=player.advance(Run.step,Controls(move:P(0,1)))
                player.updateClearance()
                precondition(!player.barrelBlocked)
                if dot(player.position-end,u)>=0 {break}
            }
            precondition(distance(player.position,end)<0.1)
        }
    }
}
