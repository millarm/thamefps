import SceneKit
import simd

/// Upper High Street to the service lane via the two carriage openings.
enum Swan {
    static let hotel=1035876458, rear=1035876508
    static let route=[P(149.39,107.63),P(153.95,101.88),P(159.21,95.23),P(164.5,85.03),
                      P(165.29,84.1),P(171.76,73.17),P(177.6,68.43),P(182.43,67.25)]
    // OSM 1035876459. Earcut triangles preserve the shop recesses on both sides.
    static let court=[P(161.64,97.15),route[2],P(156.42,93.03),P(158.41,87.95),
        P(159.69,88.44),P(161.52,83.75),P(163.46,84.51),P(164.3,82.37),
        P(165.04,82.65),P(166.89,77.91),P(166.34,77.7),P(168.59,71.95),
        route[5],P(172.5,75.81),P(167.13,86.34),P(165.55,85.54),
        P(164.07,88.44),P(165.87,89.35),P(162.36,96.25)]
    static let paving=[[17,18,0],[1,2,3],[4,5,6],[6,7,8],[9,10,11],[11,12,13],
        [13,14,15],[16,17,0],[0,1,3],[9,11,13],[0,3,4],[8,9,13],[16,0,4],
        [6,8,13],[15,16,4],[4,6,13],[13,15,4]]
    static let kerbNormal:P = {
        let tangent=normalize(route[0]-P(134.49,93.35))
        return P(-tangent.y,tangent.x)
    }()
    static func contains(_ p:P)->Bool {
        if inside(p,court) {return true}
        for i in [1,5,6] {
            let a=route[i], d=route[i+1]-a
            let t=dot(p-a,d)/length_squared(d)
            if t>=0 && t<=1 && distance_squared(p,a+t*d)<2.89 {return true}
        }
        return false
    }
    static let rise=0.132
    static let eaves=6.38
    // The exported service-road edge runs obliquely to the passage.
    // The footway ends on its centreline, beyond the visible kerb.
    struct Landing {
        let west, east:P
        static let edge=P(175.81365,66.62029)
        static let axis=normalize(P(181.7493,68.86232)-edge)
        static let normal=P(-axis.y,axis.x)
        static let run=0.98
        static func depth(_ p:P)->Double {dot(p-edge,normal)}
        static func grade(_ p:P)->Double {
            0.05+(rise-0.05)*max(0,min(1,depth(p)/run))
        }
        let left=edge+axis*1.85, right=edge+axis*5.65
        var plan:[P] {[west,route[6],east,right,left]}
        func section(_ d:Double)->(P,P) {
            (left+(west-left)*(d/Self.depth(west)),right+(east-right)*(d/Self.depth(east)))
        }
    }

    static func check(_ world:World) {
        let plan=world.town.buildings.first{$0.id==hotel}!.points
        let ground=world.survey.height(plan.reduce(P.zero,+)/Double(plan.count))
        let front=Front(Batch(),plan[12],plan[11]-plan[0])
        // Strike all three ridges, the rear return and the dormer from above.
        for (x,d,y) in [(-6.0,3.0,9.98),(-0.65,4.0,11.30),(5.16,4.0,9.64),
                        (-7.79,9.3,7.24),(4.62,0.78,8.74)] {
            let at=front.point(x,-d)
            let hit=world.contact(v(at,ground+14),v(at,ground+4))!
            precondition(abs(hit.point.y-ground-y)<0.14,"Swan roof contact at \(x), \(d)")
        }
        // The enamel board, its open suspension and the clear space below
        // it must remain distinct even at an oblique angle of fire.
        for side in [-1.0,1.0] {
            func ray(_ z:Double,_ h:Double)->Contact? {
                let a=front.pos(0.29+side,z,ground+h)
                return world.contact(a,front.pos(0.29-side,z,ground+h))
            }
            let board=ray(2.65,4.89)!
            precondition(board.material == .metal)
            precondition(abs(dot(P(board.point.x,board.point.z)-front.origin,front.u)-0.29-side*0.036)<0.002)
            precondition(ray(2.65,4.18)==nil && ray(2.65,5.56)==nil)
            precondition(ray(2.65,5.76)?.material == .metal)
            precondition(ray(2.28,5.56)?.material == .metal)
        }
        let fixtures:[(P,Double,SurfaceKind)]=[
            (P(166.51,84.56),1.69,.metal),(P(162.01,86.03),0.73,.wood),
            (P(163.37,90.01),0.73,.wood),(P(164.06,88.82),0.38,.stone),
            (P(162.28,84.49),0.38,.stone),(P(168.6,81.62),0.38,.stone)]
        for (p,h,material) in fixtures {
            precondition(!world.clear(p) && inside(p,court),"Swan furniture position \(p)")
            let y=world.survey.height(p)+h
            let normal=normalize(P(-0.46,0.86))
            let hit=world.contact(v(p+normal*0.36,y),v(p-normal*0.36,y))
            precondition(hit?.material==material,"Swan furniture material \(p)")
        }
        let bays=world.swanPlans[rear]!.dropFirst(2)
        precondition(bays.count==9)
        for corners in bays {
            let at=(corners[1]+corners[2])/2
            let tangent=normalize(corners[2]-corners[1])
            precondition(!world.clear(at+P(-tangent.y,tangent.x)*0.22))
        }
        print("Verified Swan Walk lamp, two boards, three planters and nine display footprints")
        let glass=world.swanDetails.filter{$0.faces.first?.3 == .glass}
        precondition(glass.count>=27)
        for part in glass {
            let (a,b,c,_)=part.faces[0]
            let point=(a+b+c)/3, n=normalize(cross(b-a,c-a))
            let hit=world.contact(point+n*0.06,point-n*0.06)
            precondition(hit?.material == .glass && distance(hit!.point,point)<0.001,"Swan display \(point)")
        }
        print("Verified Swan display glass",glass.count)
        let paths=world.town.roads.filter{$0.width==1.8}
        precondition(paths.contains{$0.points==court+[court[0]]})
        for i in [0,1,2,5,6] {
            let segment=Array(route[i...(i==2 ? 5:i+1)].reversed())
            precondition(paths.contains{$0.points==segment})
        }
        let apron=world.swanExit!
        precondition(paths.contains{$0.pavedPath==1035876435 && $0.points==[route[7],route[6]]})
        for i in 0...20 {
            let d=Swan.Landing.run*Double(i)/20
            let (a,b)=apron.section(d)
            for j in 1...19 {
                let p=a+(b-a)*Double(j)/20
                let y=world.survey.height(p), expected=0.05+(rise-0.05)*Double(i)/20
                precondition(abs(world.streetRise(p)-expected)<0.0001)
                let impact=world.contact(v(p,y+0.38),v(p,y-0.1))!
                precondition(abs(impact.point.y-y-expected)<0.0003,"Swan landing contact at \(p)")
                if i>0 {precondition(world.footing(p) == .stone && impact.material == .stone)}
            }
        }
        print("Validated 399 Swan Walk ramp heights and vertical impacts")
        var area=0.0
        for indices in paving {
            let p=indices.map{court[$0]}
            let u=p[1]-p[0], w=p[2]-p[0]
            let signed=(u.x*w.y-u.y*w.x)/2
            precondition(signed>0 && inside((p[0]+p[1]+p[2])/3,court))
            area+=signed
        }
        precondition(abs(area-127.5115)<0.001)
        for i in 1...5 {
            for j in 1..<50 {
                let p=route[i]+(route[i+1]-route[i])*(Double(j)/50)
                precondition(world.clear(p) && abs(world.streetRise(p)-rise)<0.001,"Swan paving at \(p)")
            }
        }
        for points in [route,Array(route.reversed())] {
            var walk=Run(exploring:true)
            walk.position=points[0]
            for target in points.dropFirst() {
                for _ in 0..<540 {
                    let d=target-walk.position
                    if length(d)<0.12 {break}
                    walk.yaw=atan2(-d.x,-d.y)
                    _=walk.advance(Run.step,Controls(move:P(0,1)))
                }
                precondition(distance(walk.position,target)<0.13,"Swan Walk blocked at \(walk.position) toward \(target)")
            }
        }
        for i in [1,5] {
            let a=route[i], b=route[i+1], axis=normalize(b-a), n=P(-axis.y,axis.x)
            let mid=(a+b)/2, y=world.survey.height(mid)
            precondition(abs(world.streetRise(mid)-rise)<0.001)
            for x in [-0.48,0,0.48] {
                precondition(world.unobstructed(v(a-axis*0.9+n*x,y+1.66),v(b+axis*0.9+n*x,y+1.66)))
            }
            for side in [-1.0,1.0] {
                let p=mid+n*side*2.2
                precondition(!world.clear(p) && !world.unobstructed(v(mid,y+1.6),v(p,y+1.6)))
            }
            let hit=world.contact(v(mid,y+1.5),v(mid,y+5))!
            precondition((2.1...3.7).contains(hit.point.y-y))
        }
        print("Validated both directions through Swan Walk, six sightlines, side walls and ceilings")
    }
}

extension World {
    func swanLanding(_ ramp:Swan.Landing) {
        swanExit=ramp
        // The road crosses a tile boundary. Check the positions actually
        // uploaded on both sides, including any inherited batch offsets.
        let batches=[tile(ramp.left),tile(ramp.right)]
        let starts=batches.map{$0.vert.count}
        let run=Swan.Landing.run
        let (l,r)=ramp.section(run)
        let middle=Swan.route[6]
        // Split the concave landing at the bend in the building wall.
        surface([ramp.west,middle,l],Swan.rise,0xa89379)
        surface([middle,ramp.east,r,l],Swan.rise,0xa89379)
        // The narrow header and the courses share edges, including at the
        // change in grade. No coplanar decals or hidden overlapping strips.
        let rows=[0.0,0.12,0.13,0.55,0.56,run]
        let colours=[0x938776,0x514b44,0xac987e,0x514b44,0xa89379]
        for (i,tint) in colours.enumerated() {
            let (a,b)=ramp.section(rows[i]), (c,d)=ramp.section(rows[i+1])
            surface([a,c,d,b],0,tint,grade:Swan.Landing.grade)
        }
        if CommandLine.arguments.contains("--test") {
            var area=0.0
            for (batch,start) in zip(batches,starts) {
                for i in stride(from:start,to:batch.vert.count,by:3) {
                    let points=batch.vert[i...i+2].map { vertex -> V in
                        let v=V(vertex.pos), p=P(v.x,v.z)
                        let y=survey.height(p)+Swan.Landing.grade(p)
                        precondition(abs(v.y-y)<0.00001,"Swan ramp mesh height at \(p)")
                        return v
                    }
                    let face=cross(points[1]-points[0],points[2]-points[0])
                    precondition(face.y>0)
                    area+=face.y/2
                }
            }
            precondition(abs(area-5.847295)<0.0001,"Swan landing area \(area)")
            print("Measured Swan landing mesh across both tiles",area)
        }
        // Exposed edges meet the grass. Split each at the top of the ramp
        // and at terrain triangle boundaries, just like the walking surface.
        for (a,b) in [(ramp.left,l),(l,ramp.west),(ramp.east,r),(r,ramp.right)] {
            var cuts=[0.0,1.0]
            for axis in [P(1,0),P(0,1),P(1,1)] {
                let x=dot(a,axis), y=dot(b,axis)
                for k in stride(from:floor(min(x,y)/10)*10+10,to:max(x,y),by:10) {
                    cuts.append((k-x)/(y-x))
                }
            }
            cuts.sort()
            for (s,t) in zip(cuts,cuts.dropFirst()) {
                let p=a+(b-a)*s, q=a+(b-a)*t
                let h=survey.point(p,Swan.Landing.grade(p)), k=survey.point(q,Swan.Landing.grade(q))
                tile(p).quad(h,survey.point(p,-0.01),survey.point(q,-0.01),k,0x877b6b)
            }
        }
    }

    func swan(_ b:Building,_ m:Batch,_ h:Double) {
        let front=b.id==Swan.hotel, p=b.points, count=p.count
        let entry=front ? 12:0, exit=front ? 7:11
        let a=p[entry], z=p[exit]
        precondition(a==Swan.route[front ? 1:6] && z==Swan.route[front ? 2:5])
        let brick=front ? 0x928678:0xa45a3d, red=0x9b4832, wood=0x392a24, cream=0xe6dac4
        let soffit=front ? 3.08:2.43
        // At the two corners of the service wing the openings bend around
        // a vertex. Trim each edge separately and keep the original header.
        func lip(_ i:Int,_ dir:Int)->P {
            let delta=p[(i+dir+count)%count]-p[i]
            return p[i]+normalize(delta)*(front ? 1.64:1.75)
        }
        func wing(_ i:Int,_ j:Int)->[P] {
            var q=[lip(i,1)], k=(i+1)%count
            while k != j {q.append(p[k]); k=(k+1)%count}
            q.append(lip(j,-1))
            return q
        }
        let wings=[wing(entry,exit),wing(exit,entry)]
        swanPlans[b.id]=wings
        var paving=[[P]]()
        let start=m.vert.count
        if front {swanRoof(m,p,h)}
        else {Swan.shopRoof(m,p)}
        for i in [entry,exit] {
            for sign in [-1,1] {m.wall(p[i],lip(i,sign),soffit,h,brick)}
        }
        for (index,plan) in wings.enumerated() {
            for (l,r) in zip(plan,plan.dropFirst()) {
                let east=front && l==p[11] && r==lip(entry,-1)
                m.wall(r,l,-0.8,h,east ? 0x98533d:brick)
            }
            let l=plan.first!,r=plan.last!
            m.wall(l,r,-0.8,soffit,cream)
            let u=index==0 ? a:z, w=u==a ? z:a
            for tri in [[u,l,r],[u,r,w]] {
                m.tri(v(tri[0],soffit),v(tri[1],soffit),v(tri[2],soffit),0xb9ae99)
                paving.append(tri)
            }
        }
        var shell=[(V,V,V)]()
        for i in stride(from:start,to:m.vert.count,by:3) {
            shell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos)))
        }
        swanShell[b.id]=shell
        if front {
            paving+=Swan.paving.map{indices in indices.map{Swan.court[$0]}}
            let normal=Swan.kerbNormal
            func kerb(_ q:P)->P {q+normal*(dot(Swan.route[0]-q,normal)-1.75)}
            // The pavement continues past the hotel on both sides.
            let shops=SwanRow.shops.values.sorted{$0.number<$1.number}
            let edges=[(p[0],a),(a,p[11])]+shops.map{($0.a,$0.b)}
            for (l,r) in edges {
                paving+=[[l,r,kerb(r)],[l,kerb(r),kerb(l)]]
                let c=kerb(l), d=kerb(r)
                let y=survey.height(c)-m.offset, t=survey.height(d)-m.offset
                m.quad(v(c,y-0.03),v(d,t-0.03),v(d,t+Swan.rise),v(c,y+Swan.rise),0x978e81)
            }
        }
        let base=m.offset
        m.offset=0
        if !front {swanLanding(Swan.Landing(west:lip(entry,-1),east:lip(entry,1)))}
        for tri in paving {
            let lo=PKey(floor(tri.reduce(tri[0],simd_min)/8))
            let hi=PKey(floor(tri.reduce(tri[0],simd_max)/8))
            for x in lo.x...hi.x {for y in lo.y...hi.y {
                streetGrid[PKey(x,y),default:[]].insert((tri,Swan.rise,.stone),at:0)
            }}
            surface([tri[0],tri[2],tri[1]],Swan.rise,inside((tri[0]+tri[1]+tri[2])/3,Swan.court) ? 0x98675a:0xa89379)
        }
        m.offset=base
        for (index,plan) in wings.enumerated() {
            let l=plan.first!,r=plan.last!, width=distance(l,r)
            let f=Front(m,(l+r)/2,r-l)
            f.box(0,0.023,width,0.055,-0.25,0.47,red)
            f.box(0,0.048,width,0.1,soffit-0.16,soffit,wood)
            for j in -2...2 {
                f.box(Double(j)*width/5,0.036,0.12,0.085,0.43,soffit,wood)
            }
            if front {
                let x=(index==0 ? -1.0:1.0)*(width/2-0.78)
                f.box(x,0.084,1.48,0.08,0.15,soffit,0x28413b)
                for dx in [-0.34,0.34] {for y in [0.35,1.63] {
                    f.box(x+dx,0.139,0.56,0.042,y,y+1.07,0x456155)
                    f.panel(x+dx,0.163,0.47,y+0.05,y+1.02,0x293f3a)
                }}
            }
        }
        if front {
            swanHotel(m,p,h)
            swanReturn(m,p)
        } else {
            swanCourt(m,p)
        }
    }

    /// The automatic fit has one ridge perpendicular to the street. The
    /// survey instead has a left ridge parallel to it and two deeper hips.
    private func swanRoof(_ m:Batch,_ p:[P],_ h:Double) {
        let f=Front(m,p[12],p[11]-p[0])
        let roof=roofs[Swan.hotel]!, tile=0x854d3d, red=0x9b4832
        // Retain the triangulated footprint over the irregular rear returns.
        for i in stride(from:0,to:roof.faces.count,by:3) {
            func point(_ j:Int)->V {
                let v=roof.vertices[roof.faces[i+j]]
                return V(v.x,h,v.y)
            }
            m.tri(point(0),point(2),point(1),0x554847)
        }
        // Fit the left verge to the angle of the party wall. A straight
        // rectangular gable here left the end of the roof short of the wall.
        func pt(_ x:Double,_ d:Double,_ y:Double)->V {f.pos(x,-d,y)}
        func verge(_ d:Double,_ y:Double)->V {pt(-9.88-0.10*d,d,y)}
        let clay=0x9b5844
        for (z,y,d,t) in [(-0.19,h,3.0,9.98),(3.0,9.98,5.98,h)] {
            m.quad(verge(z,y),pt(-1.6,z,y),pt(-1.6,d,t),verge(d,t),tile)
            f.rod(verge(z,y),verge(d,t),0.065,0x563832,8)
        }
        m.tri(verge(-0.19,h),verge(3,9.98),verge(5.98,h),0x928678)
        m.tri(pt(-1.6,-0.19,h),pt(-1.6,3,9.98),pt(-1.6,5.98,h),0x928678)
        f.rod(verge(3,9.98),pt(-1.6,3,9.98),0.075,clay,10)
        // The rear wing turns west as it follows the courtyard.
        let near=pt(-7.23,5.6,7.12), far=pt(-8.24,12.12,7.33)
        let corners=[pt(-10.36,5.6,h),pt(-5.41,5.6,h),pt(-6.6,13.1,h),pt(-10.9,11.2,h)]
        m.tri(corners[0],corners[1],near,tile)
        m.quad(corners[1],corners[2],far,near,tile)
        m.quad(corners[3],corners[0],near,far,tile)
        m.tri(corners[2],corners[3],far,tile)
        f.rod(near,far,0.065,clay,8)
        func hip(_ l:Double,_ r:Double,_ eave:Double,_ top:Double,_ end:Double,
                 _ x:Double,_ start:Double,_ finish:Double,_ overhang:Double) {
            let front=pt(x,start,top), back=pt(x,finish,top)
            let a=pt(l,overhang,eave), b=pt(r,overhang,eave)
            let c=pt(r,end,eave), d=pt(l,end,eave)
            m.tri(a,b,front,tile)
            m.quad(b,c,back,front,tile)
            m.tri(c,d,back,tile)
            m.quad(d,a,front,back,tile)
            for (p,q) in [(a,front),(b,front),(front,back),(back,c),(back,d)] {
                f.rod(p,q,0.072,clay,9)
            }
            if eave>h {
                for (u,w) in [(a,d),(d,c),(c,b)] {
                    m.quad(u,w,V(w.x,h,w.z),V(u.x,h,u.z),0x928678)
                }
            }
        }
        hip(1.48,8.94,h,9.64,10.12,5.16,2.88,8.21,-0.18)
        hip(-3.64,1.88,8.5,11.30,8.37,-0.65,2.36,6.82,-0.48)
        f.box(-0.88,0.025,5.28,0.66,3.08,8.48,0x98533d)
        f.box(-2.61,0.025,1.8,0.66,-0.25,3.09,0x98533d)
        f.box(-0.88,0.18,5.48,0.68,8.32,8.5,0x413b35)
        f.box(-0.88,0.372,5.29,0.091,5.93,6.04,0x714338)
        // The tall, narrow stack is visible above the right of the sign.
        let stack=3.75
        f.box(stack,-2.27,0.57,0.63,h,10.39,red)
        f.box(stack,-2.27,0.73,0.79,10.26,10.41,0x743c30)
        f.box(stack,-2.27,0.65,0.7,10.41,10.49,0x946454)
        f.rod(pt(stack,2.27,10.48),pt(stack,2.27,11.76),0.15,0x954a34,14)
        f.rod(pt(stack,2.27,11.69),pt(stack,2.27,11.8),0.177,0x643a30,14)
        // A recessed two-light dormer sits in front of the hip.
        let x=4.62, face=0.56
        f.box(x,-face-0.77,1.36,1.54,6.52,8.03,0xece5d8)
        f.panel(x,0.01-face,1.09,6.93,7.95,0x344451)
        f.box(x,0.042-face,0.05,0.07,6.93,7.95,0xece5d8)
        f.box(x,0.057-face,1.14,0.082,7.39,7.45,0xece5d8)
        f.box(x,0.045-face,1.32,0.19,6.86,6.94,0xccc6b8)
        m.tri(pt(x-0.69,face,8.03),pt(x+0.69,face,8.03),pt(x,face,8.69),0xece5d8)
        for side in [-1.0,1.0] {
            f.rod(pt(x+side*0.69,face-0.04,8.03),pt(x,face-0.04,8.69),0.047,0xece5d8)
            m.quad(pt(x+side*0.78,face-0.08,8.01),pt(x,face-0.08,8.74),
                   pt(x,2.58,8.74),pt(x+side*0.78,2.58,8.01),tile)
        }
    }

    private func swanHotel(_ m:Batch,_ p:[P],_ h:Double) {
        let red=0x9b4832, ivory=0xf0ebdc
        let probe=residential.register(Front(m,p[12],p[11]-p[0]),3.83,"swan/hotel")
        for (i,s) in [(0,-1.0),(11,1.0)] {
            let w=distance(p[i],p[12])
            let f=Front(m,p[12],(p[i]-p[12])*s)
            let e=Elevation(f:f,world:self,probe:probe)
            f.box(s*1.78,0.035,0.28,0.095,-0.14,h,red)
            f.box(s*(w-0.15),0.035,0.28,0.095,-0.14,h,red)
            f.box(s*w/2,0.08,w,0.21,h-0.19,h+0.01,0x3c3934)
            let band=s<0 ? 3.65:3.47
            f.box(s*(w+1.9)/2,0.045,w-1.9,0.12,band,band+0.137,red)
            f.box(s*(w+1.66)/2,0.036,w-1.66,0.09,-0.36,1.01,0x343233)
            f.box(s*(w+1.66)/2,0.055,w-1.66,0.115,0.97,1.038,0x423e39)
            for x in s<0 ? [-9.55,-3.65]:[1.88,8.66] {
                f.rod(f.pos(x,0.135,-0.1),f.pos(x,0.135,h),0.056,0x302d28)
                for y in [0.85,3.1,5.67] {f.box(x,0.142,0.171,0.138,y,y+0.071,0x262524)}
            }
            if s<0 {
                // Irregular fired headers among the pale bricks of the west
                // wing. Half-brick offsets keep the joints staggered.
                let shades=[0xa05d40,0x914931,0xab7456,0x98533d,0x947968]
                for row in 0..<67 {
                    let y=1.05+0.078*Double(row)
                    for col in 0..<27 {
                        let x = -9.43+0.225*Double(col)+0.1125*Double(row%2)
                        let hash=(row*761+col*311+row*col*113)%991
                        if hash>255 || (y>3.56 && y<3.82) {continue}
                        if (abs(x+7.87)<0.88 || abs(x+5.22)<0.88) &&
                            ((y>1.34 && y<3.52) || (y>3.92 && y<5.91)) {continue}
                        f.panel(x,0.008,hash%3==0 ? 0.202:0.096,y,y+0.065,shades[hash%5])
                    }
                }
            }
            // Back-projected jambs and sills on the two almost coplanar wings.
            for x in s<0 ? [-7.87,-5.22]:[3.91,6.45] {
                let width=s<0 ? 1.24:1.04
                for low in s<0 ? [1.57,4.17]:[1.57,4.31] {
                    let top=low+(low<2 ? 1.72:1.61)
                    for dx in [-1.0,1.0] {
                        f.panel(x+dx*(width/2+0.09),0.014,0.18,low-0.09,top+0.05,0x99553c)
                    }
                    if low<2 {f.arch(x,0.05,top+0.018,width/2+0.086,0.081,0.153,red)}
                    e.window(x,0.046,width,low,top,4,4,ivory)
                    f.box(x,0.098,width+0.21,0.227,low-0.124,low-0.057,ivory)
                }
            }
        }
        let f=Front(m,p[12],p[11]-p[0])
        let e=Elevation(f:f,world:self,probe:probe)
        f.box(-2.61,0.37,1.8,0.09,-0.25,1.02,0x343233)
        e.window(-2.71,0.366,0.68,3.53,4.57,2,2,ivory)
        f.sign("THE",1.01,0.376,0.397,7.37,ivory,-2.81)
        f.sign("SWAN",2.32,0.72,0.397,6.71,ivory,-2.18)
        for side in [-1.0,1.0] {
            f.box(side*1.63,0.128,0.125,0.53,0.08,3.21,ivory)
        }
        f.box(0,0.38,3.57,0.26,3.14,3.27,ivory)
        f.box(0,0.39,3.56,0.14,3.07,3.16,ivory)
        f.sign("SWAN WALK",2.04,0.194,0.154,2.908,ivory)
        f.sign("S H O P P I N G",1.08,0.088,0.154,2.735,ivory)
        e.window(-0.33,0.366,1.44,4.14,5.5,4,4,ivory)
        f.arch(-0.33,0.417,5.54,0.811,0.12,0.157,red)
        f.box(-0.33,0.512,1.71,0.332,4.01,4.119,ivory)
        f.box(-0.33,0.496,1.64,0.295,5.5,5.581,ivory)
        e.window(-0.25,0.366,1.15,7.04,8.28,2,3,ivory)
        f.box(-0.25,0.458,1.37,0.238,8.21,8.324,ivory)
        f.hotelNotices()
        let ground=m.offset
        // Keep contact on the projecting ironwork and entrance header.
        parkMesh(f.origin,f.u,material:.metal) { sign in
            sign.m.offset=ground
            sign.box(0,0.103,2.77,0.078,2.622,3.036,0x1e2224)
            sign.swanBracket()
        }
        m.offset=ground
        f.hotelSigns()
        // The entire hoist lies on the angled mast, including the lower tie.
        sunlight.flags.attach(scene,sunlight.fine,f.pos(0.52,1.99,ground+4.51545),
                              v(-f.u,0),v(-f.n*0.47,-0.341818),1.16,phase:0)
    }
}

private extension Front {
    func hotelNotices() {
        let black=0x191c20, cream=0xe6ddc9
        box(-5.09,0.119,0.873,0.061,-0.05,0.572,black)
        for i in 0..<8 {
            let y=0.032+Double(i)*0.065
            box(-5.09,0.165,0.828,0.058,y,y+0.021,0x484441)
        }
        box(-5.09,0.194,0.038,0.046,-0.02,0.551,black)
        box(-6.34,0.047,0.455,0.109,1.69,2.28,black)
        sign("FRESH",0.332,0.076,0.115,2.181,cream,-6.34)
        sign("COFFEE",0.37,0.069,0.115,2.092,cream,-6.34)
        sign("The Swan",0.378,0.067,0.115,1.84,cream,-6.34)
        box(-2.79,0.424,0.812,0.137,1.32,1.737,black)
        panel(-2.79,0.497,0.693,1.375,1.681,0xb7af9c)
        box(-2.03,0.425,0.571,0.124,1.031,2.262,black)
        sign("The Swan",0.47,0.079,0.502,2.127,cream,-2.03)
        sign("HOTEL",0.334,0.066,0.502,1.976,cream,-2.03)
        sign("UPPER",0.31,0.062,0.502,1.323,cream,-2.03)
        sign("HIGH STREET",0.456,0.058,0.502,1.223,cream,-2.03)
        arch(-2.03,0.504,1.626,0.117,0.154,0.024,cream)
        panel(-2.03,0.509,0.322,1.537,1.558,cream)
        box(2.611,0.087,1.078,0.167,1.239,2.971,black)
        sign("SWAN WALK",0.873,0.106,0.177,2.811,cream,2.611)
        for y in [1.407,1.819,2.24,2.653] {panel(2.611,0.174,0.862,y,y+0.012,0xbcb19c)}
        sign("4",0.11,0.116,0.18,2.531,cream,2.611)
        sign("MAXIMUS BARBERS",0.932,0.083,0.18,2.371,cream,2.611)
        sign("8",0.11,0.116,0.18,2.104,cream,2.611)
        sign("THAME FRIED CHICKEN",0.951,0.076,0.18,1.958,cream,2.611)
        sign("S H O P P I N G",0.808,0.085,0.18,1.608,cream,2.611)
        box(5.15,0.077,1.212,0.093,3.31,3.614,0x153332)
        panel(5.15,0.135,1.151,3.336,3.59,0x257777)
        sign("SWAN WALK",0.907,0.101,0.145,3.454,cream,5.15)
    }

    func swanBracket() {
        let iron=0x242126, pole=0.29
        func at(_ z:Double,_ y:Double)->V {pos(pole,z,y)}
        box(pole,0.391,0.192,0.105,5.63,5.914,iron)
        rod(at(0.37,5.76),at(3.83,5.76),0.033,iron)
        rod(at(0.38,7.05),at(2.45,5.76),0.011,iron,5)
        for dx in [-1.52,1.52] {
            rod(pos(pole+dx,0.375,6.12),at(2.42,5.76),0.012,iron,5)
        }
        for z in [2.28,3.02] {rod(at(z,5.389),at(z,5.76),0.017,iron)}
        for j in 0..<6 {
            let z=1.67+Double(j)*0.358, direction=j%2==0 ? 1.0:-1.0
            func curl(_ i:Int)->V {
                let t=Double(i)/20, r=0.17-0.146*t, a=t*7.9*direction
                return at(z+r*sin(a),5.93-r*cos(a))
            }
            for i in 0..<20 {rod(curl(i),curl(i+1),0.013,iron,5)}
        }
        rod(at(3.48,5.57),at(3.48,5.94),0.025,iron)
        box(pole,2.65,0.072,1.02,4.28,5.41,0x17181c)
        rod(pos(0.52,0.36,3.33),pos(0.52,2.01,4.53),0.028,0x514539)
    }

    func hotelSigns() {
        for side in [-1.0,1.0] {
            let board=Front(m,point(0.29,2.65),n*side)
            board.swanEmblem()
        }
    }

    func swanEmblem() {
        let enamel=0xe4e0d1
        // Paired cubic curves outline the neck, body and two swept feathers
        // in local board metres. Leave the dark ground visible between them.
        func band(_ a:P,_ b:P,_ c:P,_ d:P,_ e:P,_ f:P,_ g:P,_ h:P) {
            func curve(_ a:P,_ b:P,_ c:P,_ d:P,_ t:Double)->V {
                let s=1-t, p=a*(s*s*s)+b*(3*s*s*t)+c*(3*s*t*t)+d*(t*t*t)
                return pos(p.x,0.043,4.87+p.y)
            }
            var l=curve(a,b,c,d,0), r=curve(e,f,g,h,0)
            for i in 1...22 {
                let t=Double(i)/22
                let u=curve(a,b,c,d,t), v=curve(e,f,g,h,t)
                m.quad(l,r,v,u,enamel)
                l=u;r=v
            }
        }
        band(P(-0.266,0.297),P(-0.23,0.545),P(0.23,0.446),P(-0.039,0.039),
             P(-0.188,0.312),P(-0.131,0.465),P(0.068,0.403),P(-0.174,0.131))
        band(P(-0.174,0.131),P(-0.282,0.019),P(-0.409,-0.129),P(-0.354,-0.278),
             P(-0.039,0.039),P(-0.167,0.002),P(-0.294,-0.037),P(-0.354,-0.278))
        band(P(-0.35,-0.286),P(-0.205,-0.112),P(0.196,-0.445),P(0.355,-0.064),
             P(-0.35,-0.286),P(-0.211,0.09),P(0.105,-0.216),P(0.355,-0.064))
        band(P(-0.228,-0.083),P(0.019,0.06),P(0.341,-0.25),P(0.315,0.173),
             P(-0.228,-0.083),P(-0.033,0.115),P(0.385,-0.18),P(0.315,0.173))
        circle(-0.222,0.045,5.169,0.047,enamel)
        circle(-0.243,0.049,5.181,0.012,0x272529)
        m.tri(pos(-0.264,0.046,5.163),pos(-0.219,0.046,5.125),pos(-0.29,0.046,5.079),0xd59450)
        sign("The Swan Hotel",0.831,0.088,0.05,4.384,enamel)
    }
}
