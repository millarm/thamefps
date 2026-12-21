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
    static let rise=0.132
    static func check(_ world:World) {
        let ridge=Front(Batch(),route[1],P(13.32,13.03)).point(-6,-2.1)
        let base=world.survey.height(ridge)
        let peak=world.contact(v(ridge,base+14),v(ridge,base+4))!
        precondition((9.3...10.2).contains(peak.point.y-base))
        let paths=world.town.roads.filter{$0.width==1.8}
        precondition(paths.contains{$0.points==court+[court[0]]})
        for i in [0,1,2,5,6] {
            let segment=Array(route[i...(i==2 ? 5:i+1)].reversed())
            precondition(paths.contains{$0.points==segment})
        }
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
        else {roofs[b.id]!.draw(m,h,0x854d3d,brick)}
        for i in [entry,exit] {
            for sign in [-1,1] {m.wall(p[i],lip(i,sign),soffit,h,brick)}
        }
        for (index,plan) in wings.enumerated() {
            for (l,r) in zip(plan,plan.dropFirst()) {m.wall(r,l,-0.8,h,brick)}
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
        for tri in paving {
            let lo=PKey(floor(tri.reduce(tri[0],simd_min)/8))
            let hi=PKey(floor(tri.reduce(tri[0],simd_max)/8))
            for x in lo.x...hi.x {for y in lo.y...hi.y {
                streetGrid[PKey(x,y),default:[]].insert((tri,Swan.rise,.stone),at:0)
            }}
            surface([tri[0],tri[2],tri[1]],Swan.rise,0xa89379)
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
        } else {
            // The long edges face the shared court. Split them into shop bays.
            for i in [6,10,13,15,19] {
                let l=p[i], r=p[i-1], length=distance(l,r)
                let f=Front(m,(l+r)/2,r-l)
                let probe=residential.register(f,1.54,"swan/\(i)")
                let e=Elevation(f:f,world:self,probe:probe)
                let units=i==10 ? 3:(i==6 || i==13) ? 2:1, span=length/Double(units)
                for j in 0..<units {
                    let x=(Double(j)+0.5)*span-length/2
                    let ink=[0x243b37,0x374555,0x703732][(i+j)%3]
                    f.box(x,0.026,span-0.11,0.07,0.08,2.52,ink)
                    f.box(x,0.12,span-0.06,0.24,2.49,2.58,cream)
                    f.box(x,0.082,span-0.12,0.11,2.14,2.49,ink)
                    let door=x-span/2+0.65
                    f.box(door,0.09,0.92,0.07,0.1,2.13,cream)
                    e.window(door,0.13,0.79,0.65,2.05,2,3,ink)
                    f.box(door+0.34,0.229,0.036,0.05,0.91,1.22,0xc4a16d)
                    let panes=span>4.4 ? 2:1, bay=(span-1.37)/Double(panes)
                    for k in 0..<panes {
                        let cx=x+0.52+(Double(k)-Double(panes-1)/2)*bay
                        e.window(cx,0.081,bay-0.05,0.54,2.07,3,3,cream)
                    }
                }
            }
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
        let left = -9.93
        func pt(_ x:Double,_ d:Double,_ y:Double)->V {f.pos(x,-d,y)}
        for (z,y,d,t) in [(-0.2,h,2.1,9.76),(2.1,9.76,5.74,h)] {
            m.quad(pt(left,z,y),pt(-1.6,z,y),pt(-1.6,d,t),pt(left,d,t),tile)
        }
        for x in [left,-1.6] {
            m.tri(pt(x,-0.2,h),pt(x,2.1,9.76),pt(x,5.74,h),0x928678)
        }
        func hip(_ l:Double,_ r:Double,_ eave:Double,_ top:Double,_ end:Double) {
            let mid=(l+r)/2, front=pt(mid,1.52,top), back=pt(mid,end-1.6,top)
            let a=pt(l,-0.48,eave), b=pt(r,-0.48,eave)
            let c=pt(r,end,eave), d=pt(l,end,eave)
            m.tri(a,b,front,tile)
            m.quad(b,c,back,front,tile)
            m.tri(c,d,back,tile)
            m.quad(d,a,front,back,tile)
            if eave>h {
                for (u,w) in [(a,d),(d,c),(c,b)] {
                    m.quad(u,w,V(w.x,h,w.z),V(u.x,h,u.z),0x928678)
                }
            }
        }
        hip(1.48,8.94,h,9.74,8.36)
        hip(-3.64,1.88,8.5,10.64,7.36)
        f.box(-0.88,0.025,5.28,0.66,3.08,8.48,0x928678)
        f.box(-2.61,0.025,1.8,0.66,-0.25,3.09,0x928678)
        f.box(-0.88,0.18,5.48,0.68,8.32,8.5,0x413b35)
        for x in [2.45,8.43] {
            f.box(x,-3.61,0.88,0.79,h,10.48,red)
            f.box(x,-3.61,1.03,0.93,10.41,10.58,0x714338)
        }
        // Small street-facing dormer on the right range.
        f.box(4.2,-0.95,1.36,1.54,6.52,8.03,0xece5d8)
        f.panel(4.2,-0.17,1.09,6.93,7.95,0x344451)
        f.box(4.2,-0.138,0.05,0.07,6.93,7.95,0xece5d8)
        m.tri(pt(3.51,0.17,8.03),pt(4.89,0.17,8.03),pt(4.2,0.17,8.69),0xece5d8)
        for x in [3.42,4.98] {
            m.quad(pt(x,0.1,8.01),pt(4.2,0.1,8.74),pt(4.2,2.1,8.74),pt(x,2.1,8.01),tile)
        }
    }

    private func swanHotel(_ m:Batch,_ p:[P],_ h:Double) {
        let red=0x9b4832, ivory=0xf0ebdc, ink=0x243b37
        let probe=residential.register(Front(m,p[12],p[11]-p[0]),3.83,"swan/hotel")
        for (i,s) in [(0,-1.0),(11,1.0)] {
            let w=distance(p[i],p[12])
            let f=Front(m,p[12],(p[i]-p[12])*s)
            let e=Elevation(f:f,world:self,probe:probe)
            f.box(s*1.78,0.035,0.28,0.095,-0.14,h,red)
            f.box(s*(w-0.15),0.035,0.28,0.095,-0.14,h,red)
            f.box(s*w/2,0.08,w,0.21,h-0.19,h+0.01,0x3c3934)
            f.box(s*(w+1.9)/2,0.045,w-1.9,0.12,3.04,3.19,red)
            f.box(s*(w+1.66)/2,0.036,w-1.66,0.09,-0.36,0.58,0x423e39)
            f.box(s*(w-0.23),0.107,0.102,0.116,0.1,h,0x302d28)
            for fraction in [0.26,0.72] {
                let margin=s<0 ? 3.58:1.9
                let x=s*(margin+fraction*(w-margin))
                for y in [0.77,3.79] {
                    f.box(x,0.036,1.62,0.098,y+1.82,y+2.01,red)
                    e.window(x,0.046,1.39,y,y+1.82,4,4,ivory)
                }
            }
        }
        let f=Front(m,p[12],p[11]-p[0])
        let e=Elevation(f:f,world:self,probe:probe)
        f.box(-2.61,0.37,1.8,0.09,-0.25,0.58,0x423e39)
        e.window(-2.55,0.366,0.76,3.94,5.02,2,2,ivory)
        f.sign("THE",0.92,0.32,0.388,7.44,ivory,-2.81)
        f.sign("SWAN",2.32,0.72,0.388,6.91,ivory,-2.08)
        for side in [-1.0,1.0] {
            f.box(side*1.63,0.128,0.125,0.53,0.08,3.21,ivory)
        }
        f.box(0,0.38,3.57,0.26,3.64,3.77,ivory)
        f.box(0,0.39,3.56,0.14,3.09,3.65,ink)
        f.sign("S W A N   W A L K",3.14,0.31,0.47,3.37,ivory)
        for y in [4.02,6.51] {
            e.window(0,0.366,1.49,y,y+1.36,2,3,ivory)
            f.arch(0,0.417,y+1.38,0.82,0.105,0.128,red)
        }
    }
}
