import Foundation
import simd

/// Westgate Court. Station increases south along Croft Road. Depth
/// increases into the garage court, from the OS frontage baseline.
enum Westgate {
    static let first=9500000800,way=1062618090
    static let origin=P(671.49494067,520.47219599)
    static let u=normalize(P(-0.45213084,0.89195163)),n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+u*x+n*d}
    struct Section {
        let plan:[P],roof:Roof
        init(_ coordinates:[V],_ rim:Int,_ faces:[Int],_ eave:Double,_ kind:String="hip") {
            let pts=coordinates.map {q -> V in
                let p=at(q.x,q.y)
                return V(p.x,p.y,q.z-eave)
            }
            plan=pts.prefix(rim).map{P($0.x,$0.y)}
            roof=Roof(kind:kind,base:eave,vertices:pts,faces:faces,
                      edges:(0..<rim).flatMap{[$0,($0+1)%rim]})
        }
        init(_ a:P,_ b:P,_ depth:Double,_ eave:Double,_ top:Double) {
            let t=normalize(b-a),d=P(-t.y,t.x)*depth
            let r=CrossKeys.Range(a+d/2,b+d/2,depth,eave,top)
            plan=[a,a+d,b+d,b]
            roof=r.roof
        }
    }
    static let sections=[
        Section([V(0.22,-1.43,5.34),V(4.62,-1.43,9.12),V(9.02,-1.43,5.34),
                 V(9.02,11.86,5.34),V(4.62,11.86,9.12),V(0.22,11.86,5.34)],
                6,[0,1,4,0,4,5,1,2,3,1,3,4],5.34,"gable"),
        // The clipped ends of the upper roof fall to horizontal verges.
        Section([V(9.02,-0.95,7.43),V(11.07,-0.95,9.07),V(14.54,-0.95,9.07),V(16.34,-0.95,7.43),
                 V(16.34,11.86,7.43),V(14.54,11.86,9.07),V(11.07,11.86,9.07),V(9.02,11.86,7.43),
                 V(12.81,1.14,10.36),V(12.81,9.81,10.36)],
                8,[0,1,8,1,2,8,2,3,8,3,4,9,3,9,8,4,5,9,5,6,9,6,7,9,7,0,8,7,8,9],7.43),
        Section([V(16.34,0.54,5.22),V(27.65,0.54,5.22),V(27.65,12.32,5.22),
                 V(16.34,12.32,5.22),V(16.34,6.43,10.07),V(24.68,6.43,10.07)],
                5,[0,1,5,0,5,4,1,2,5,2,3,4,2,4,5],5.22),
        Section(at(-0.75,30.01),at(14.74,32.45),5.18,2.38,4.52),
        Section(at(14.85,20.42),at(27.72,21.62),5.08,2.31,4.41)]
    static func passage(_ town:Town)->DrivePlan {
        // The only mapped building passage on this axis has a short
        // approach on each side. Intersect it with the surveyed wall lines.
        let line=town.roads.first{r in
            r.points.count==2 && distance(r.points[0],at(11.97,11.93))<0.1 &&
                distance(r.points[1],at(12.68,-1.89))<0.1
        }!.points
        let t=normalize(line[0]-line[1])
        func on(_ d:Double)->P {line[1]+t*((d-dot(line[1]-origin,n))/dot(t,n))}
        let a=on(-0.95),b=on(11.86)
        let run=DrivePlan.Drive(way:way,a:a,b:b,half:2.22)
        let trim=DrivePlan(runs:[run],solids:[]),p=sections[1].plan
        return DrivePlan(runs:[run],solids:[
            [p[0],trim.trim(a,toward:p[0]),trim.trim(b,toward:p[7]),p[7]],
            [p[3],p[4],trim.trim(b,toward:p[4]),trim.trim(a,toward:p[3])]])
    }
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        let run=passage(town).runs[0]
        for (i,s) in sections.enumerated() {
            let p=s.plan
            // Keep the roof's clipped vertices out of the side-wall list.
            let points=i==1 ? [p[0],p[7],run.b,p[4],p[3],run.a]:[p[0],p[3],p[2],p[1]]
            let walls=i==0 ? [p[0],p[5],p[3],p[2]]:(i>=3 ? p:points)
            town.buildings.append(Building(id:first+i,name:"Westgate Court",points:walls,height:s.roof.base))
            roofs[first+i]=s.roof
        }
    }
    static var beds:[World.Verge] {
        var result=[World.Verge]()
        for j in 0...34 {
            let x=0.86+Double(j)*0.756
            if (9.84...16.65).contains(x) {continue}
            let p=at(x,-4.73+Double(j%3)*0.074)
            result.append(World.Verge([p.x,p.y,1.29+0.048*Double(j%4),0.49,u.x,u.y]))
        }
        return result
    }
    static func check(_ world:World)throws {
        var plans=[[P]](),triangles=[[[V]]]()
        for (i,s) in sections.enumerated() {
            let b=world.town.buildings.first{$0.id==first+i}!,roof=s.roof
            plans.append(b.points)
            let floor=world.survey.height(b.points.reduce(.zero,+)/Double(b.points.count))
            let pts=roof.positions(roof.base,roof.base+floor)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{k in (k...k+2).map{pts[roof.faces[$0]]}})
            let peak=pts.max{$0.y<$1.y}!.y
            let p=pts.filter{abs($0.y-peak)<0.001}.map{P($0.x,$0.z)}.reduce(.zero,+)/2
            let hit=world.contact(v(p,floor+15),v(p,floor+1))
            precondition(abs((hit?.point.y ?? -100)-peak)<0.13,"Westgate ridge \(i)")
            if i != 1 {precondition(!world.clear(p))}
        }
        let run=world.drivePlans[first+1]!
        for (name,data) in [("plans",try JSONEncoder().encode(plans)),("roofs",try JSONEncoder().encode(triangles)),
                            ("solids",try JSONEncoder().encode(run.solids))] {
            try data.write(to:URL(fileURLWithPath:"build/westgate-"+name+".json"))
        }
        let blocked=(0...290).filter{!world.clear(at(-1+Double($0)*0.1,-6.76))}
        precondition(blocked.isEmpty,"Westgate pavement obstructions \(blocked)")
        let lane=run.runs[0]
        for j in 0...64 {
            let p=lane.a+(lane.b-lane.a)*(Double(j)/64)
            for s in [-1.0,1.0] {
                precondition(world.streetRise(p+lane.normal*(s*1.98))>0.12)
            }
        }
        for x in [2.17,7.07,11.34,14.02,17.91,20.64] {
            let p=at(x,-3.3),h=world.survey.height(p)+4.22
            precondition(world.contact(v(p,h),v(at(x,1.25),h))?.material == .glass,"Westgate pane \(x)")
        }
        for j in 3...4 {
            let p=sections[j].plan,t=normalize(p[3]-p[0]),out=P(t.y,-t.x)*(j==3 ? 1.0:-1.0)
            let a=j==3 ? p[0]:p[1],b=j==3 ? p[3]:p[2],count=j==3 ? 6:5
            for k in 0..<count {
                let centre=a+(b-a)*((Double(k)+0.5)/Double(count)),h=world.survey.height(centre)+1.2
                precondition(world.streetLayer(centre+out*0.21).1 == .asphalt)
                precondition(world.contact(v(centre+out,h),v(centre-out,h))?.material == .metal,"Garage door \(j) \(k)")
            }
        }
        print("Westgate Court verified five ridges, six panes, eleven garage doors and 291 pavement points")
    }
}

extension World {
    func westgateGarden() {
        let at=Westgate.at
        func wall(_ a:P,_ b:P) {
            let w=distance(a,b)
            barrier(a,b,0.137)
            parkMesh((a+b)/2,b-a) {q in
                q.box(0,0,w,0.258,-0.48,0.782,0x964f3a)
                q.box(0,0,w+0.01,0.279,0.751,0.787,0xe6dcc6)
                let count=Int(ceil(w/0.115))
                for j in 0..<count {
                    q.box((Double(j)+0.5)*w/Double(count)-w/2,0,w/Double(count)-0.005,0.277,
                          0.785,0.893,[0xa45b41,0x914931,0xa3593b][j%3])
                }
            }
        }
        for (start,end,side) in [(0.23,9.35,1.0),(27.27,17.08,-1.0)] {
            wall(at(start,-5.43),at(end,-5.43))
            var p=at(end,-5.43)
            for k in 1...8 {
                let a=Double(k)*Double.pi/16
                let q=at(end+side*1.16*sin(a),-4.27-1.16*cos(a))
                wall(p,q);p=q
            }
            wall(p,at(end+side*1.16,-1.57))
        }
        // A short iron gate and a taller brick return close the north garden.
        let post=at(-0.88,-5.43),end=at(-0.88,11.89)
        barrier(post,at(0.23,-5.43),0.065)
        parkMesh(post,Westgate.u,material:.metal) {q in
            for j in 0...8 {q.box(0.136*Double(j),0,0.023,0.024,0.122,1.001,0x342f2b)}
            for y in [0.19,0.919] {q.box(0.545,0,1.117,0.041,y,y+0.052,0x342f2b)}
        }
        barrier(post,end,0.136)
        parkMesh((post+end)/2,Westgate.n) {q in
            q.box(0,0,17.33,0.26,-0.43,1.921,0xa45b41)
            q.box(0,0,17.39,0.317,1.921,2.012,0x774938)
        }
        // Continuous tarmac from the drive to both rows of doors. The
        // narrow raised paths follow the skew of the drive under the flats.
        func asphalt(_ a:P,_ b:P,_ c:P,_ d:P) {
            for t in [[a,b,c],[a,c,d]] {
                let lo=PKey(floor(t.reduce(t[0],simd_min)/8)),hi=PKey(floor(t.reduce(t[0],simd_max)/8))
                for x in lo.x...hi.x {for y in lo.y...hi.y {
                    streetGrid[PKey(x,y),default:[]].append((t,0.062,.asphalt))
                }}
                surface([t[0],t[2],t[1]],0.062,0x686460,road:true)
            }
        }
        let run=drivePlans[Westgate.first+1]!.runs[0]
        for s in [-1.0,1.0] {
            let outer=run.normal*(2.25*s),inner=run.normal*(1.696*s)
            let a=run.a-run.axis*0.13,b=run.b+run.axis*0.18
            let strip=s>0 ? [a+inner,a+outer,b+outer,b+inner]:[a+outer,a+inner,b+inner,b+outer]
            stoneApron(strip[0],strip[1],strip[2],strip[3],0x958d80)
            // The pavement surface alone leaves an open riser visible
            // from both ends of the passage. Close it down to the road.
            for (p,q) in edges(strip) {
                let count=Int(ceil(distance(p,q)/0.6))
                for j in 0..<count {
                    let l=p+(q-p)*(Double(j)/Double(count)),r=p+(q-p)*(Double(j+1)/Double(count))
                    let m=tile((l+r)/2)
                    m.quad(survey.point(l,-0.05),survey.point(r,-0.05),
                           survey.point(r,0.138),survey.point(l,0.138),j%3==0 ? 0x746e63:0x81796e)
                }
            }
        }
        let apron=run.normal*2.236
        asphalt(run.a+apron,run.a-apron,run.b-apron,run.b+apron)
        asphalt(at(10.47,-5.86),at(15.91,-5.86),run.a-apron,run.a+apron)
        asphalt(at(-0.72,11.83),at(27.58,11.83),at(27.58,20.56),at(-0.72,20.56))
        asphalt(at(-0.72,20.56),at(14.86,20.56),at(14.86,32.52),at(-0.72,30.09))
        asphalt(at(14.86,25.32),at(27.58,26.52),at(27.58,31.89),at(14.86,32.52))
    }
    func westgate(_ b:Building,_ m:Batch) {
        let i=b.id-Westgate.first,h=b.height,roof=roofs[b.id]!,plan=drivePlans[b.id]
        let brick=i==1 ? 0xeee9df:(i==0 ? 0xb96c49:0xb06548)
        let dark=0x41322b,iron=0x292a28,at=Westgate.at
        let tiles=[0x675447,0x6a574a,0x5f5045,0x655449,0x69554a,0x705a4c]
        roof.draw(m,h,tiles[0],brick)
        tileCourses(m,roof,tiles)
        for (start,end) in edges(b.points) {
            let a=plan?.trim(start,toward:end) ?? start,c=plan?.trim(end,toward:start) ?? end
            let q=Front(m,(a+c)/2,c-a),w=distance(a,c)
            m.wall(a,c,-0.82,h,brick)
            q.box(0,0.014,w,0.037,-0.66,0.246,i==1 ? 0x964f3a:0x754632)
            let eaves=i<2 ? abs(dot(q.u,Westgate.u))<0.5:abs(dot(q.u,Westgate.u))>0.9
            if eaves {
                q.box(0,0.055,w,0.134,h-0.144,h-0.023,dark)
                q.rod(q.pos(-w/2,0.14,h-0.037),q.pos(w/2,0.14,h-0.037),0.069,iron)
                for x in [-w/2+0.123,w/2-0.123] {q.rod(q.pos(x,0.109,0),q.pos(x,0.109,h-0.05),0.046,dark)}
            }
        }
        if i>=3 {
            let p=b.points,a=i==3 ? p[3]:p[1],c=i==3 ? p[0]:p[2],count=i==3 ? 6:5
            let w=distance(a,c)/Double(count)-0.38
            for k in 0..<count {
                let x=a+(c-a)*((Double(k)+0.5)/Double(count))
                let q=Front(m,x,c-a),base=survey.height(x)-m.offset
                let start=m.vert.count
                q.box(0,0.038,w+0.13,0.095,base-0.19,base+2.139,0x52463d)
                q.box(0,0.092,w,0.047,base+0.021,base+2.068,0xe6e1d7)
                for j in -8...8 {q.panel(Double(j)*w/18,0.119,0.014,base+0.062,base+2.02,0xb5b0a7)}
                q.box(0,0.139,0.168,0.064,base+0.986,base+1.031,iron)
                westgateParts.append(CornerPart(m,start,.metal))
            }
            return
        }
        let front=[-1.43,-0.95,0.54][i],back=i==2 ? 12.32:11.86
        let f=Front(m,at(0,front),-Westgate.u)
        if let plan {
            coveredDrives(plan,b,m,h,brick,fascia:false)
            f.box(-12.68,0.082,5.13,0.18,2.868,3.187,0xeee9df)
            f.box(-12.68,0.19,0.615,0.063,2.867,3.26,0xa53c28)
            f.sign("PRIVATE",0.482,0.097,0.231,3.137,0xffeee0,-12.68)
            f.sign("ACCESS",0.455,0.096,0.231,2.993,0xffeee0,-12.68)
            f.box(-14.97,0.102,0.349,0.284,-0.51,3.248,0xb06548)
        }
        func bay(_ x:Double,_ street:Bool,_ key:String)->Elevation {
            let q=Front(m,at(x,street ? front:back),street ? -Westgate.u:Westgate.u)
            let idx=residential.register(q,3.16,"westgate/\(i)/"+key,depth:0.87)
            return Elevation(f:q,world:self,probe:idx)
        }
        func pane(_ e:Elevation,_ w:Double,_ y:Double,_ top:Double,_ cols:Int,_ vent:Bool=true) {
            let q=e.f
            e.window(0,0.076,w,y,top,cols,1,dark,dark)
            q.box(0,0.124,w+0.154,0.204,y-0.126,y-0.042,0x77533b)
            if vent {q.panel(0,0.146,w, y+0.305,y+0.368,dark)}
            if i != 1 {
                for j in -6...6 {q.box(Double(j)*w/12,0.044,w/12-0.007,0.096,top+0.044,top+0.229,0x9b5137)}
            }
            westgateParts.append(CornerPart(glassFrom:v(q.point(-w/2,0.146),m.offset+y),
                to:v(q.point(w/2,0.146),m.offset+y),height:top-y))
        }
        let xs=[[2.17,4.62,7.07],[11.34,14.02],[17.91,20.64,23.37,26.1]][i]
        for (j,x) in xs.enumerated() {
            let e=bay(x,true,"street-\(j)"),q=e.f
            if i==0 && j==1 {
                for y in [0.29,3.046] {
                    pane(e,1.434,y,y+1.903,2,false)
                    let start=m.vert.count
                    for k in -7...7 {q.box(Double(k)*0.104,0.292,0.022,0.024,y-0.053,y+0.957,iron)}
                    for z in [y+0.055,y+0.878,y+0.951] {q.box(0,0.292,1.522,0.046,z,z+0.039,iron)}
                    westgateParts.append(CornerPart(m,start,.metal))
                }
                pane(e,1.401,6.623,8.125,2,false)
                m.tri(q.pos(-0.674,0.119,8.142),q.pos(0.674,0.119,8.142),q.pos(0,0.119,8.731),0xbfc6bf)
                for s in [-1.0,1.0] {q.rod(q.pos(0,0.158,8.78),q.pos(s*0.737,0.158,8.134),0.057,dark)}
                q.box(0,0.141,0.058,0.071,8.087,8.72,dark)
            } else {
                pane(e,1.107,3.627,4.989,1)
                if i==1 {pane(e,1.107,6.253,7.607,1)}
                else {pane(e,1.108,0.932,2.295,1)}
            }
            let rear=bay(x,false,"yard-\(j)")
            pane(rear,1.218,3.48,4.815,2)
            if i==1 {pane(rear,1.153,6.187,7.494,2)}
            else if j==0 {
                let start=m.vert.count
                rear.door(0,0.101,1,2.34,0x443832)
                westgateParts.append(CornerPart(m,start,.wood))
            } else {pane(rear,1.216,0.956,2.276,2)}
        }
        if i==2 {
            for x in [18.77,23.36] {
                func point(_ dx:Double,_ d:Double,_ rise:Double)->V {
                    v(at(x+dx,front+d),h+d*(10.07-h)/5.89+rise)
                }
                for (w,a,c,z,tint) in [(0.754,1.91,2.99,0.061,dark),(0.657,2.012,2.89,0.079,0x8397a0)] {
                    m.quad(point(-w,a,z),point(-w,c,z),point(w,c,z),point(w,a,z),tint)
                }
            }
        }
    }
}
