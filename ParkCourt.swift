import Foundation
import simd

/// Park Street's north-east frontage. Positive depth faces the street.
enum ParkCourt {
    static let first=9500000700, passage=7
    static let origin=P(394.52373159,329.73611302),u=normalize(P(0.70738846,0.70682499)),n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+x*u+d*n}
    struct Range {
        let lo,hi,back,front,eave,peak:Double
        let bays,finish:Int
        init(_ a:Double,_ b:Double,_ c:Double,_ d:Double,_ e:Double,_ f:Double,_ count:Int,_ colour:Int) {
            lo=a;hi=b;back=c;front=d;eave=e;peak=f;bays=count;finish=colour
        }
        var ridge:CrossKeys.Range {
            if back < -30 {
                let x=(lo+hi)/2
                return CrossKeys.Range(at(x,back),at(x,front),hi-lo,eave,peak)
            }
            let d=(back+front)/2
            return CrossKeys.Range(at(lo,d),at(hi,d),front-back,eave,peak)
        }
        func plan(_ run:DrivePlan.Drive?)->[P] {
            var p=[at(lo,front),at(hi,front),at(hi,back),at(lo,back)]
            if let run {p.insert(run.b,at:3);p.insert(run.a,at:1)}
            return p
        }
    }
    static let ranges=[
        Range(-36.27,-27.91,6.51,14.54,5.25,8.05,2,0xa45b41),
        Range(-27.91,-23.94,8.69,13.89,5.28,7.01,1,0xe6dcc6),
        Range(-23.94,-19.83,6.63,14.71,5.42,8.21,1,0x964f3a),
        Range(-19.83,-15.98,4.27,11.98,5.36,8.42,1,0xb36343),
        Range(-14.63,-6.12,4.81,12.42,5.71,8.59,2,0x9b5137),
        Range(-6.12,0.93,5.12,12.25,5.19,7.66,2,0xe9e5d9),
        Range(0.93,10.38,3.83,12.47,5.37,6.63,2,0xa9624b),
        Range(10.38,27.61,4.66,12.78,5.35,6.45,3,0xa65440),
        Range(27.61,31.87,5.03,13.99,5.37,7.94,1,0xeee9df),
        Range(31.87,41.91,6.65,15.88,5.57,8.18,2,0x964633),
        Range(41.91,53.42,8.38,15.38,5.27,7.62,3,0xb3a998),
        Range(1.34,15.18,-0.93,3.83,2.38,3.18,0,0x914931),
        Range(18.17,21.82,-3.98,4.66,2.51,3.74,0,0x9f5340),
        Range(27.69,32.19,0.94,5.03,3.19,4.29,0,0xb96c49),
        Range(34.15,41.82,3.86,6.65,5.18,6.58,0,0xa45a3d),
        Range(34.42,44.78,-2.61,3.86,2.94,3.96,0,0xad5941),
        // Low wing, two-storey bay, recessed return, rear stem and end.
        Range(15.72,20.43,-28.76,-20.71,2.63,4.91,0,0xb96c49),
        Range(20.43,27.72,-29.53,-20.71,4.91,7.53,0,0xb36343),
        Range(27.72,37.68,-29.53,-22.41,4.26,6.93,0,0xb96c49),
        Range(25.21,34.06,-37.28,-29.53,3.54,7.27,0,0xb36343),
        Range(25.21,34.06,-42.08,-37.28,3.14,5.25,0,0xb96c49),
        Range(27.72,30.39,-22.41,-20.58,3.09,4.04,0,0xb96c49)]
    static let source=9000000836
    static var beds:[World.Verge] {
        var beds=[World.Verge]()
        func bush(_ x:Double,_ d:Double,_ h:Double,_ radius:Double) {
            let p=at(x,d)
            beds.append(World.Verge([p.x,p.y,h,radius,u.x,u.y]))
        }
        for (x,h) in [(17.08,1.41),(18.23,1.66),(19.2,1.56),(20.67,1.04),(21.64,1.21),
                      (22.68,1.36),(23.58,1.52),(24.53,1.32),(30.61,1.55),(31.58,1.77),(32.42,1.5)] {
            bush(x,-19.79,h,0.61)
        }
        for j in 0..<13 {bush(38.91,-20.45+Double(j)*0.91,1.28+Double(j%4)*0.065,0.55)}
        for j in 0..<9 {bush(30.42+Double(j)*0.96,-8.51,1.16+Double(j%3)*0.13,0.56)}
        return beds
    }
    static func drive(_ town:Town)->DrivePlan {
        let road=town.roads.first{$0.name=="Park Court"}!.points
        let axis=normalize(road[2]-road[1]),r=ranges[passage]
        func cross(_ d:Double)->P {road[1]+axis*((d-dot(road[1]-origin,n))/dot(axis,n))}
        let run=DrivePlan.Drive(way:40409829,a:cross(r.front),b:cross(r.back),half:1.75)
        let p=r.plan(run),trim=DrivePlan(runs:[run],solids:[])
        return DrivePlan(runs:[run],solids:[[p[0],trim.trim(run.a,toward:p[0]),trim.trim(run.b,toward:p[5]),p[5]],
                                            [trim.trim(run.a,toward:p[2]),p[2],p[3],trim.trim(run.b,toward:p[3])]])
    }
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        survey.buildings.removeAll{$0.id==source}
        roofs.removeValue(forKey:source)
        let run=drive(town).runs[0]
        for (i,r) in ranges.enumerated() {
            town.buildings.append(Building(id:first+i,name:i==passage || i>=16 ? "Park Court":"Park Street",
                points:r.plan(i==passage ? run:nil),height:r.eave))
            if i==21 {
                let v=r.plan(nil).enumerated().map {j,p in V(p.x,p.y,j<2 ? 0:r.peak-r.eave)}
                roofs[first+i]=Roof(kind:"shed",base:r.eave,vertices:v,faces:[0,2,1,0,3,2],edges:[0,1,1,2,2,3,3,0])
            } else {roofs[first+i]=r.ridge.roof}
        }
    }
    static func check(_ world:World)throws {
        var plans=[[P]](),triangles=[[[V]]]()
        for (i,r) in ranges.enumerated() {
            let b=world.town.buildings.first{$0.id==first+i}!,roof=world.roofs[b.id]!
            plans.append(b.points)
            let p=(r.ridge.start+r.ridge.end)/2,floor=world.survey.height(b.points.reduce(.zero,+)/Double(b.points.count))
            let pts=roof.positions(roof.base,roof.base+floor)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{k in (k...k+2).map{pts[roof.faces[$0]]}})
            precondition(!world.clear(p))
            let hit=world.contact(v(p,floor+13),v(p,floor+1))
            let expected=i==21 ? floor+(r.eave+r.peak)/2:pts.last!.y
            precondition(abs((hit?.point.y ?? -100)-expected)<0.14,"Court roof \(i)")
        }
        for j in 0...890 {precondition(world.clear(at(-36+Double(j)*0.1,17.82)),"Court pavement \(j)")}
        let plan=world.drivePlans[first+passage]!
        for x in [22.13,25.53,28.49] {
            let p=at(x,-20.7),floor=world.survey.height(p)
            let shot=world.contact(v(at(x,-18.54),floor+1.86),v(at(x,-21.57),floor+1.86))
            precondition(shot?.material == (x>27 ? .wood:.glass),"Court opening \(x)")
        }
        for (name,data) in [("plans",try JSONEncoder().encode(plans)),("roofs",try JSONEncoder().encode(triangles)),
                            ("solids",try JSONEncoder().encode(plan.solids))] {
            try data.write(to:URL(fileURLWithPath:"build/park-court-"+name+".json"))
        }
        print("Verified Park Court roofs and 891 Park Street pavement positions")
    }
}

extension World {
    func courtPaving() {
        let p=ParkCourt.at
        stoneApron(p(15.91,-20.72),p(15.91,-11.16),p(29.42,-11.16),p(29.42,-20.72),0xaba091)
        stoneApron(p(21.33,-11.16),p(21.91,-7.95),p(25.93,-7.95),p(25.81,-11.16),0x9b9285)
        stoneApron(p(29.42,-22.43),p(29.42,-20.12),p(37.72,-20.12),p(37.72,-22.43),0xb29983)
        // The circular garden and brick rim are inferred from the rear view.
        func circle(_ j:Int,_ radius:Double)->P {
            let t=Double(j)*Double.pi/24
            return p(33.96+radius*cos(t),-14.64+radius*sin(t))
        }
        for j in 0..<48 {
            stoneApron(circle(j,3.38),circle(j+1,3.38),circle(j+1,3.62),circle(j,3.62),j%3==0 ? 0x965139:0xad6349)
            stoneApron(circle(j,3.62),circle(j+1,3.62),circle(j+1,4.53),circle(j,4.53),0xb49f8c)
        }
        for (a,b) in [(-36.27,23.22),(27.29,53.42)] {
            stoneApron(p(a,11.93),p(a,17.12),p(b,17.12),p(b,11.93),0xa19788)
        }
    }
    func parkCourt(_ b:Building,_ m:Batch) {
        let i=b.id-ParkCourt.first,r=ParkCourt.ranges[i],h=r.eave,plan=drivePlans[b.id]
        let colours=i==0 || i==4 || i==9 ? [0x934f37,0x814636,0x854433,0x964c34,0x824934]:
            [0x544943,0x64554c,0x5c5048,0x65594e,0x514b47,0x604e46]
        let roof=roofs[b.id]!
        roof.draw(m,h,colours[0],r.finish)
        tileCourses(m,roof,colours)
        let f=Front(m,r.ridge.start,ParkCourt.u)
        if i != 21 {f.rod(v(r.ridge.start,r.peak),v(r.ridge.end,r.peak),0.081,colours[1])}
        if let plan {coveredDrives(plan,b,m,h,r.finish)}
        for (start,end) in edges(b.points) {
            let a=plan?.trim(start,toward:end) ?? start,c=plan?.trim(end,toward:start) ?? end
            let q=Front(m,(a+c)/2,c-a),w=distance(a,c)
            m.wall(a,c,-0.84,h,r.finish)
            q.box(0,0.017,w,0.047,-0.69,0.361,0x67463a)
            if abs(dot(q.u,ParkCourt.u))>0.95 {
                q.box(0,0.052,w,0.117,h-0.18,h-0.035,0xe4dbce)
                q.rod(q.pos(-w/2,0.129,h-0.04),q.pos(w/2,0.129,h-0.04),0.069,0x352f30)
                if w>1 {q.rod(q.pos(-w/2+0.125,0.099,0),q.pos(-w/2+0.125,0.099,h-0.047),0.052,0x433934)}
            }
        }
        let paint=0xf0e9d8
        func window(_ e:Elevation,_ x:Double,_ w:Double,_ y:Double,_ top:Double) {
            let q=e.f
            e.window(x,0.081,w,y,top,w>1.3 ? 3:2,2,paint)
            q.box(x,0.127,w+0.21,0.211,y-0.112,y-0.046,paint)
            q.box(x,0.048,w+0.26,0.107,top+0.047,top+0.206,i%3==0 ? 0xb98a65:0x773f32)
            courtParts.append(CornerPart(glassFrom:v(q.point(x-w/2,0.106),m.offset+y),
                to:v(q.point(x+w/2,0.106),m.offset+y),height:top-y))
        }
        func face(_ x:Double,_ front:Bool,_ key:String)->Elevation {
            let q=Front(m,ParkCourt.at(x,front ? r.front:r.back),front ? ParkCourt.u : -ParkCourt.u)
            let idx=residential.register(q,2.61,"park-court/\(i)/"+key,depth:0.76)
            return Elevation(f:q,world:self,probe:idx)
        }
        if i>=16 {
            courtGardenHouse(i,r,m)
            return
        }
        let span=(plan==nil ? r.hi:23.36)-r.lo
        for k in 0..<r.bays {
            let w=span/Double(r.bays),x=r.lo+w*(Double(k)+0.5)
            let e=face(x,true,"bay-\(k)"),q=e.f,side=(i+k)%2==0 ? -1.0:1.0
            let door=side*w*0.244,light = -side*w*0.168
            // Pale stone with brick corners, bands and surrounds, seen from the street.
            let stone=i==10, trim=0x9a4f38
            if stone {
                for s in [-1.0,1.0] where (s<0 && k==0) || (s>0 && k==r.bays-1) {q.panel(s*(w/2-0.13),0.02,0.26,0.36,h-0.2,trim)}
                q.panel(0,0.02,w,2.44,2.66,trim)
                q.panel(0,0.02,w,h-0.42,h-0.18,trim)
                q.panel(door,0.024,1.44,0.36,2.45,trim)
                q.panel(light,0.024,1.5,3.1,4.8,trim)
                if k<r.bays-1 {q.panel(light,0.024,1.65,0.75,2.45,trim)}
            }
            let start=m.vert.count
            e.door(door,0.085,0.94,2.187,stone && k==2 ? 0x2f5680:[0x26373a,0x52342c,0x2e414a,0x434a39,0x672e2c][(i+k)%5])
            q.box(door,0.154,1.27,0.395,2.219,2.323,paint)
            courtParts.append(CornerPart(m,start,.wood))
            if stone && k==r.bays-1 {
                // The end bay window has a tiled lean-to roof.
                let out=0.42, half=0.86, start=m.vert.count
                q.box(light,out/2,2*half,out,-0.5,2.3,trim)
                q.box(light,out/2,2*half+0.1,out+0.1,2.3,2.37,paint)
                let a=q.pos(light-half-0.08,out+0.1,2.37),b=q.pos(light+half+0.08,out+0.1,2.37)
                let c=q.pos(light+half+0.08,0.02,2.86),d=q.pos(light-half-0.08,0.02,2.86)
                m.quad(a,b,c,d,0x64554c)
                m.tri(q.pos(light-half-0.08,0.02,2.37),a,d,0x64554c)
                m.tri(b,q.pos(light+half+0.08,0.02,2.37),c,0x64554c)
                courtParts.append(CornerPart(m,start,.stone))
                window(Elevation(f:Front(m,q.point(light,out),q.u),world:self,probe:e.probe),0,1.45,0.871,2.093)
            } else {window(e,light,w>4.2 ? 1.53:1.19,0.871,2.093)}
            window(e,light,1.06,3.218,4.513)
            if w>4.15 {window(e,door,0.79,3.218,4.513)}
            if k==0 && i != 7 {
                let start=m.vert.count
                e.chimney(-w/2+0.521,(r.back-r.front)/2,r.peak-0.69,r.peak+0.84,2)
                courtParts.append(CornerPart(m,start,.stone))
            }
        }
        if let run=plan?.runs.first {
            let x=dot(run.a-ParkCourt.origin,ParkCourt.u)
            let e=face(x,true,"drive")
            window(e,0,1.56,3.43,4.708)
            e.f.box(0,0.127,1.97,0.062,2.976,3.253,0x263938)
            e.f.sign("PARK COURT",1.723,0.165,0.164,3.114,paint)
            window(face(dot(run.b-ParkCourt.origin,ParkCourt.u),false,"return"),0,1.48,3.396,4.67)
        }
        if (r.bays==0 && i != 14) || i<6 || i==10 {
            let e=face((r.lo+r.hi)/2,false,"rear")
            let count=max(1,Int((r.hi-r.lo)/3.2))
            for j in 0..<count {
                let x=(r.hi-r.lo)*((Double(j)+0.5)/Double(count)-0.5)
                window(e,x,1.15,0.89,2.016)
                if h>4.8 {window(e,x,1.11,3.29,4.506)}
            }
        }
    }
}

extension World {
    /// Brick courtyard elevation, with the smaller return set back behind
    /// the entrance. Dormer cheeks extend into the sloping roof.
    func courtGardenHouse(_ i:Int,_ r:ParkCourt.Range,_ m:Batch) {
        let white=0xeee9df,ink=0x30292a,wood=0x544238
        let q=Front(m,ParkCourt.at(0,r.front),ParkCourt.u)
        func opening(_ x:Double,_ y:Double,_ top:Double,_ width:Double,_ name:String,_ depth:Double=0.075) {
            let f=Front(m,q.point(x,depth-0.075),q.u)
            let idx=residential.register(f,2.53,"park-court/garden-"+name,depth:0.71)
            let e=Elevation(f:f,world:self,probe:idx)
            e.window(0,0.075,width,y,top,width>1.3 ? 3:2,1,white)
            courtParts.append(CornerPart(glassFrom:v(q.point(x-width/2,depth+0.096),m.offset+y),
                to:v(q.point(x+width/2,depth+0.096),m.offset+y),height:top-y))
            if y<2 {
                for j in -5...5 {q.box(x+Double(j)*width/10,0.034,width/10-0.009,0.074,top+0.06,top+0.283,0x964633)}
            }
        }
        func dormer(_ x:Double,_ width:Double,_ y:Double,_ name:String) {
            let w=width/2+0.14,top=y+1.36,peak=top+w*1.1,z=0.315
            let start=m.vert.count
            q.box(x,-0.731,2*w,2.03,y-0.14,top,wood)
            q.box(x,z,2*w+0.05,0.14,y-0.185,y-0.065,ink)
            m.tri(q.pos(x-w,z,top),q.pos(x+w,z,top),q.pos(x,z,peak),white)
            q.box(x,z+0.044,0.092,0.091,top,peak,ink)
            q.box(x,z+0.044,w*2,0.102,top-0.069,top+0.058,ink)
            for s in [-1.0,1.0] {
                let e=x+s*(w+0.185)
                q.rod(q.pos(x,z+0.12,top),q.pos(x+s*w*0.52,z+0.12,top+w*0.48),0.053,ink)
                q.rod(q.pos(e,z+0.15,top-0.125),q.pos(x,z+0.15,peak+0.102),0.087,ink)
                q.rod(q.pos(e,z+0.15,top-0.125),q.pos(e,-2.61,top-0.125),0.074,wood)
                for k in 0..<17 {
                    let a=0.53-Double(k)*0.184
                    m.quad(q.pos(e,a,top-0.047),q.pos(x,a,peak+0.172),q.pos(x,a-0.186,peak+0.172),
                           q.pos(e,a-0.186,top-0.047),[0x604e45,0x68564b,0x58493f][k%3])
                }
            }
            courtParts.append(CornerPart(m,start,.wood))
            opening(x,y,top-0.116,width,name,z+0.022)
        }
        if i==16 {opening(19.25,1.07,2.21,1.29,"west")}
        if i==17 {
            opening(22.13,1.37,2.62,1.059,"left")
            opening(25.53,1.37,2.62,1.035,"right")
            dormer(22.13,1.57,4.41,"oriel")
            dormer(25.53,0.935,4.41,"gable")
            for x in [20.79,24.09,26.99] {q.rod(q.pos(x,0.12,0),q.pos(x,0.12,4.86),0.049,ink)}
        }
        if i==18 {
            for (j,x) in [31.68,34.41,36.73].enumerated() {
                opening(x,1.18,2.35,1.04,"lower-\(j)")
                dormer(x,0.886,3.82,"upper-\(j)")
            }
        }
        if i==21 {
            let idx=residential.register(Front(m,q.point(28.49,0),q.u),2.21,"park-court/garden-entry",depth:0.74)
            let start=m.vert.count
            Elevation(f:q,world:self,probe:idx).door(28.49,0.097,0.885,2.42,white)
            q.box(28.49,0.301,1.484,0.677,-0.16,0.182,0xb59779)
            q.box(29.54,0.308,4.32,0.11,2.723,2.876,ink)
            for j in 0..<14 {
                let z=0.438-Double(j)*0.204,y=2.938+Double(j)*0.106
                m.quad(q.pos(27.39,z,y),q.pos(31.7,z,y),q.pos(31.7,z-0.218,y+0.109),q.pos(27.39,z-0.218,y+0.109),
                       [0x62554d,0x58483e,0x5d5049][j%3])
            }
            courtParts.append(CornerPart(m,start,.wood))
            opening(29.67,1.22,2.415,0.459,"side")
        }
    }
}
