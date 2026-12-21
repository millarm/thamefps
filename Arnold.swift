import simd

/// Street-facing gables and lower returns on the eastern spur of Arnold Way.
enum Arnold {
    static let west=9000001275, middle=9100012752, east=9100012753
    static let side=9100012754, rear=9100012755, blue=9100012756, green=9100012757

    static func check(_ world:World) {
        let home=world.homes[west]!
        func at(_ x:Double,_ d:Double)->P {home.point(x-3.02,1.35-d)}
        for (x,d,h) in [(6.5,6.06,8.36),(18.1,5.85,8.36),(29.5,5.925,8.31),
                         (1.6,10.13,4.52),(8,12,2.81),(13.24,4.51,5.65),(24.81,7.01,7.17)] {
            let p=at(x,d)
            let hit=world.contact(world.survey.point(p,11),world.survey.point(p,1))!
            precondition(!world.clear(p) && abs(hit.point.y-world.survey.height(p)-h)<0.2)
        }
        for (x,d) in [(13.24,0.59),(24.81,0.83)] {
            let p=at(x,d)
            let eye=world.survey.point(p+home.n*2,1.45)
            let hit=world.contact(eye,eye-v(home.n,0)*3)!
            precondition(hit.material == .metal && distance(P(hit.point.x,hit.point.z),p)<0.1)
        }
        for x in [10.92,22.58] {
            var player=Run(exploring:true)
            player.position=at(x,-5)
            player.yaw=atan2(home.n.x,home.n.y)
            let end=at(x,14)
            let sight=world.contact(world.survey.point(player.position,1.6),world.survey.point(end,1.6))
            precondition(sight==nil)
            for _ in 0..<900 {
                if distance(player.position,end)<0.1 {break}
                _=player.advance(Run.step,Controls(move:P(0,1)))
            }
            precondition(distance(player.position,end)<0.1)
        }
        print("Verified Arnold Way roof sections, garage contacts and both side passages")
    }
}

extension World {
    func arnoldReturn(_ b:Building,_ m:Batch,_ h:Double,_ roof: Int) {
        let pts=b.points, id=b.id
        let paint=id==Arnold.blue ? 0x455b70:0x37534a
        let parent=id==Arnold.blue ? Arnold.middle:id==Arnold.green ? Arnold.east:Arnold.west
        let brick=homes[parent]!.brick(parent)
        let model=roofs[id]!, flat=id==Arnold.rear
        let centre=(pts[0]+pts[1])/2, u=normalize(pts[1]-pts[0])
        let front=Front(m,centre,u)
        model.draw(m,h,roof,brick,customEaves:true)
        if !flat {model.trim(front,h,roof,true)}
        for i in 0..<4 {
            let a=pts[i], c=pts[(i+1)%4]
            let f=Front(m,(a+c)/2,c-a), width=distance(a,c)
            if flat {
                if i==0 {continue}
                f.box(0,0.035,width+0.14,0.14,h-0.18,h+0.05,0xd4cabe)
                f.box(0,0.052,width+0.16,0.16,h-0.025,h+0.065,0x474348)
            }
            // Avoid coincident walls where the side wing adjoins the house.
            if !flat && i==1 {
                let plan=homes[parent]!
                let start=dot(a-plan.a,plan.n)
                let end=dot(c-plan.a,plan.n)
                let depth=distance(plan.a,survey.buildings.first{$0.id==parent}!.points[3])
                if start>0 {m.wall(a,a-plan.n*start,-0.5,h,brick)}
                if end < -depth {m.wall(c-plan.n*(end+depth),c,-0.5,h,brick)}
                continue
            }
            m.wall(a,c,-0.5,h,brick)
            if i==2 || (i==0 && id==Arnold.side) {
                _=f.opening(0.86,2.25,false,id+i,false,nil)
            } else if i==3 && !flat {
                for dx in [-0.23,0.23] {
                    _=Front(m,f.point(width*dx,0),f.u).opening(1.38,2.24,false,id,false,nil)
                }
            }
        }
        guard id==Arnold.blue || id==Arnold.green else {return}
        let run=id==Arnold.blue ? 6.43:6.66
        m.offset=0
        ribbon(centre,front.point(0,run),2.56,0.042,0x736964)
        ribbon(centre,front.point(0,run),2.34,0.053,0x9b8272)
        parkMesh(centre,u) { f in
            let frame=0xe0dcd2
            f.box(0,0.045,2.48,0.12,2.20,2.37,frame)
            f.box(0,0.075,2.44,0.22,-0.18,0.091,0x908679)
            for s in [-1.0,1.0] {f.box(s*1.17,0.058,0.105,0.12,0.06,2.22,frame)}
            f.m.contactFinish(.metal)
            f.box(0,0.018,2.25,0.032,0.088,2.22,0x2a2a2c)
            for j in 0..<12 {
                let y=0.105+Double(j)*0.174
                f.box(0,0.045,2.23,0.024,y,y+0.161,paint)
                f.panel(0,0.059,2.22,y+0.15,y+0.161,0x78878c)
            }
            f.box(0,0.084,0.24,0.068,0.91,0.958,0x242326)
        }
    }
}
