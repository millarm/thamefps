import Foundation
import simd

/// Oxford House, opposite Fish Ponds Lane. Stations follow the long
/// edge of OS OpenMap Local SP feature 4B2537A2-0B8F-44EC-BADE-29EF6BDC6029.
enum Oxford {
    static let id=9500000000
    static let origin=P(-512.31908806,-190.4749008)
    static let u=normalize(P(0.75025732,-0.66114593)), n=P(u.y,-u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+x*u+d*n}
    static let base=6.72
    // First 26 points follow the walls. The remaining points are the
    // intersecting ridges, hips, valleys and lower sides of stair cheeks.
    static let stations=[
        V(-18.65,10.65,6.72),V(-11.56,10.65,9.14),V(-11.56,9.3,9.14),
        V(-6.14,9.3,9.14),V(-6.14,10.65,9.14),V(0.45,10.65,6.72),
        V(0.45,-1.13,6.72),V(12.47,-1.13,6.72),V(12.47,1.96,6.72),
        V(22.34,1.96,9.14),V(22.34,-0.03,9.14),V(27.77,-0.03,9.14),
        V(27.77,1.96,9.14),V(34.18,1.96,7.01),V(34.18,12.98,7.01),
        V(31.85,12.98,6.72),V(31.85,18.1,6.72),V(22.07,18.1,6.72),
        V(22.07,12.98,6.72),V(11.9,12.98,6.92),V(11.9,19.7,8.1),
        V(-2.65,19.7,7.93),V(-2.65,36.98,6.72),V(-13.94,36.98,6.72),
        V(-13.94,22,6.72),V(-18.65,22,6.72),V(-13,16.3,11.63),
        V(-8.6,16.3,11.38),V(-8.33,26.8,11.38),V(-8.33,31.7,10.03),
        V(-8.85,12.48,10.91),V(-4.3,16.3,10.47),V(6.32,16.3,10.65),
        V(6.32,13.33,11.67),V(6.32,7.36,11.38),V(6.32,4.48,11.68),
        V(3.38,7.36,9.33),V(12.47,7.36,11.13),V(25.05,7.36,10.92),
        V(25.05,2.77,10.83),V(29,7.36,11.13),V(27,12.7,10.04),
        V(27,13.94,10.39),V(2.87,13.15,9.26),V(-11.56,10.65,6.72),
        V(-6.14,10.65,6.72),V(22.34,1.96,6.72),V(27.77,1.96,6.72),
        V(20.19,7.36,11.13),V(6.32,10.65,11.68),
    ]
    static let faces=[
        0,26,25, 0,44,26, 44,1,30, 44,30,26, 26,30,27,
        2,3,30, 1,2,30, 3,4,30, 30,4,45, 30,45,31,
        30,31,27, 45,5,43, 45,43,31, 31,43,32, 43,33,32,
        43,5,49, 43,49,33, 5,36,49, 36,34,49, 6,35,36,
        6,36,5, 6,7,35, 35,34,36, 7,8,35, 8,37,34,
        8,34,35, 8,46,48, 8,48,37, 46,9,39, 46,39,48,
        9,10,39, 10,11,39, 11,12,39, 39,38,48, 47,12,39,
        39,47,40, 39,40,38, 47,13,40, 13,14,40, 40,14,15,
        40,15,41, 40,41,38, 15,16,42, 15,42,41, 16,17,42,
        17,18,41, 17,41,42, 18,38,41, 18,19,37, 18,37,48,
        18,48,38, 19,49,34, 19,34,37, 19,33,49, 19,20,32,
        19,32,33, 20,21,32, 21,31,32, 21,27,31, 21,22,29,
        21,29,28, 21,28,27, 22,23,29, 23,24,28, 23,28,29,
        24,27,28, 24,25,26, 24,26,27,
    ]
    static let plan=stations.prefix(26).map {at($0.x,$0.y)}
    static let centre=plan.reduce(P.zero,+)/Double(plan.count)
    static let rim=(0..<26).flatMap {j -> [Int] in
        let lower=[1:44,4:45,9:46,12:47]
        if [0,4,8,12].contains(j) {return [lower[j] ?? j,lower[j+1] ?? j+1]}
        return [j,(j+1)%26]
    }
    static let roof=Roof(kind:"hip",base:base,vertices:stations.map {s in
        let p=at(s.x,s.y)
        return V(p.x,p.y,s.z-base)
    },faces:faces,edges:rim)
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        town.buildings.append(Building(id:id,name:"Oxford House",points:plan,height:base))
        roofs[id]=roof
    }
    static var planting:[World.Verge] {
        var result=[World.Verge]()
        for (x,end,d,h) in [(-20.0,-11.6,-6.45,1.31),(-7.3,1.1,-6.45,0.86),
                            (-19.4,-12.1,7.26,1.12),(1.6,9.3,-3.18,0.83),(27.5,35.8,-3.03,1.04)] {
            for j in stride(from:x,to:end,by:0.91) {
                let p=at(j,d)
                result.append(World.Verge([p.x,p.y,h,0.53,u.x,u.y]))
            }
        }
        for (x,d,h) in [(-12.4,6.42,1.07),(-11.67,6.7,0.73),(-6.48,7.65,0.72),
                        (-5.68,7.7,1.12),(-4.83,7.56,0.74),(-1.7,-1.15,1.37),
                        (-3.0,-0.94,1.17),(12.4,-3.17,0.98),(13.37,-3.17,0.75)] {
            let p=at(x,d)
            result.append(World.Verge([p.x,p.y,h,0.51,u.x,u.y]))
        }
        return result
    }
}

extension World {
    /// Each course follows a contour of the actual roof triangle. Carry
    /// the same gauge around the hips so the lower tile edges line up.
    func tileCourses(_ m:Batch,_ roof:Roof,_ palette:[Int],edge:Int=0x65362d,slate:Bool=false) {
        let pts=roof.positions(roof.base,roof.base)
        for j in stride(from:0,to:roof.faces.count,by:3) {
            let t=roof.faces[j...j+2].map{pts[$0]}.sorted{$0.y<$1.y}
            let a=t[0],b=t[1],c=t[2]
            let normal=cross(b-a,c-a)
            guard abs(normal.y)>0.001 && c.y>a.y+0.02 else {continue}
            func cut(_ q:V,_ r:V,_ y:Double)->V {q+(r-q)*((y-q.y)/(r.y-q.y))}
            let lift=V(0,0.022,0)
            // Stable horizontal co-ordinate on each pitch. For a slightly
            // twisted quad, use the same eave direction on both triangles.
            var axis=V(normal.z,0,-normal.x)
            if normal.y<0 {axis = -axis}
            if slate {
                axis=normalize(axis)
                for i in stride(from:0,to:roof.edges.count,by:2) {
                    let u=pts[roof.edges[i]],v=pts[roof.edges[i+1]]
                    guard u.y==roof.base,v.y==roof.base,distance(u,v)>0.1 else {continue}
                    let line=normalize(v-u),alignment=dot(line,axis)
                    if abs(alignment)>0.98 {axis=alignment>0 ? line:-line;break}
                }
            }
            for k in 0..<38 {
                let y=roof.base+Double(k)*0.141
                let low=max(y,a.y),high=min(c.y,y+0.141)
                if high-low<0.0001 {continue}
                for (q,r) in [(a,b),(b,c)] {
                    let l=max(q.y,low),h=min(r.y,high)
                    if h-l<0.0001 {continue}
                    var p=cut(a,c,l),s=cut(q,r,l),e=cut(a,c,h),f=cut(q,r,h)
                    if cross(s-p,e-p).y<0 {swap(&p,&s);swap(&e,&f)}
                    let tint=palette[(k*7+j)%palette.count]
                    let first=m.vert.count
                    let lip=slate ? lift*0.57:lift
                    m.quad(p+lip,s+lip,f+lip*0.25,e+lip*0.25,tint)
                    if slate {
                        // Encode course number before the lip lift so a
                        // photographed lap follows each physical edge.
                        for i in first..<m.vert.count {
                            let old=m.vert[i],pos=V(old.pos)-V(0,m.offset,0)
                            let low=abs(pos.y-l-lip.y)<abs(pos.y-h-lip.y*0.25)
                            let fraction=((low ? l:h)-y)/0.141
                            let across=dot(pos-pts[0],axis)
                            precondition(abs(across)<125)
                            let uv=SIMD2<Float>(Float(-6-across/256),Float(-Double(k)-fraction))
                            m.vert[i]=Vertex(pos:old.pos,normal:old.normal,rgb:old.rgb,uv:uv)
                        }
                    }
                    if abs(l-y)<0.0001 {m.quad(p,s,s+lip,p+lip,edge)}
                }
            }
        }
    }
    func oxfordTiles(_ m:Batch) {
        let roof=Oxford.roof,pts=roof.positions(roof.base,roof.base)
        tileCourses(m,roof,[0x854d40,0x895244,0x815042,0x96594b,0x7f4b40,0x89523e])
        let f=Front(m,Oxford.centre,Oxford.u)
        for (i,j) in [(26,27),(27,28),(28,29),(30,27),(31,32),(32,33),(33,49),(49,34),
                      (34,35),(34,37),(37,48),(48,38),(38,40),(38,39),(38,41),(41,42),
                      (0,26),(25,26),(23,29),(22,29),(2,30),(3,30),(6,35),(7,35),
                      (10,39),(11,39),(13,40),(14,40),(16,42),(17,42)] {
            f.rod(pts[i],pts[j],0.083,0x9d5740,8)
        }
    }

    func oxfordHouse(_ m:Batch) {
        let brick=0xb36343,frame=0x493932,green=0x28504b,cream=0xe6d9c0
        let roof=Oxford.roof,pts=roof.positions(roof.base,roof.base)
        roof.draw(m,roof.base,0x8e5142,brick)
        oxfordTiles(m)
        for (j,pair) in edges(Oxford.plan).enumerated() {
            let (a,b)=pair,w=distance(a,b),f=Front(m,(a+b)/2,b-a)
            m.wall(a,b,-1.2,roof.base,brick)
            let h=pts[roof.edges[j*2]].y,top=pts[roof.edges[j*2+1]].y
            let tower=j==2 || j==10
            let small=[1,3,7,9,11,14].contains(j)
            let lip=tower || small ? 0.26:0.49
            for (shift,radius,tint) in [(0.0,0.112,green),(-0.15,0.074,0x376259)] {
                f.rod(f.pos(-w/2-0.18,lip,h+shift),f.pos(w/2+0.18,lip,top+shift),radius,tint,8)
            }
            m.quad(f.pos(-w/2,0,h),f.pos(-w/2,lip,h),f.pos(w/2,lip,top),f.pos(w/2,0,top),0x6a483d)
            if small {continue}
            let probe=residential.register(f,4.32,"oxford/\(j)",depth:0.84)
            func glass(_ x:Double,_ width:Double,_ count:Int,_ y:Double,_ up:Double,_ z:Double=0.11) {
                let step=width/Double(count)
                f.box(x,z-0.055,width+0.105,0.098,y-0.09,up+0.09,frame)
                f.box(x,z+0.019,width+0.14,0.135,y-0.07,y+0.022,0x69554b)
                for k in 0..<count {
                    let cx=x-width/2+(Double(k)+0.5)*step
                    // Preserve pane divisions beyond the 100 m reflected-glass cutoff.
                    f.panel(cx,z-0.003,step-0.074,y+0.015,up,y>3 ? 0x52636c:0x404c54)
                    windows.add(residential.probes[probe],probe,f,cx,step-0.074,y+0.015,up,
                                j*47+k+Int((y+1)*20),inset:z,office:true)
                }
                for k in 0...count {
                    f.box(x-width/2+Double(k)*step,z+0.023,0.066,0.083,y,up,frame)
                }
                oxfordParts.append(CornerPart(glassFrom:v(f.point(x-width/2,z),m.offset+y),
                                               to:v(f.point(x+width/2,z),m.offset+y),height:up-y))
            }
            if tower {
                glass(0,2.95,4,0.09,3.32)
                glass(0,2.95,4,3.38,6.42)
                f.arch(0,0.173,6.37,1.51,0.21,0.23,cream)
                f.box(0,0.12,3.44,0.073,6.57,6.83,cream)
                for s in [-1.0,1.0] {
                    f.box(s*1.6,0.096,0.18,0.16,6.06,6.59,cream)
                    f.box(s*0.088,0.235,0.034,0.114,0.94,1.44,0xd3c5a1)
                }
                f.box(0,0.15,3.02,0.08,2.45,2.54,frame)
                glass(0,w-0.25,7,7.62,8.96)
                continue
            }
            let floor=max(0.13,survey.height(f.origin)-m.offset+0.13)
            let left=j==0,right=j==12,wing=j==6
            let group=max(1,Int((w/4.15).rounded()))
            let bay=w/Double(group)
            if wing || left || right {
                let count=wing ? 4:2
                for k in 0..<count {
                    let x=(Double(k)-Double(count-1)/2)*1.44
                    glass(x,0.84,1,floor+0.74,2.82)
                }
                for sign in [-1.0,1.0] {
                    let x=sign*(w/2-1.22)
                    glass(x,1.25,2,floor,4.94)
                    glass(x,2.34,3,5.01,6.48)
                    let pier=x-sign*0.95,start=m.vert.count
                    f.box(pier,0.174,0.46,0.42,-0.43,3.39,brick)
                    f.box(pier,0.172,0.54,0.47,3.39,3.48,0xb1a093)
                    f.rod(f.pos(pier,0.29,3.48),f.pos(pier,0.29,6.6),0.065,green)
                    oxfordParts.append(CornerPart(m,start,.stone))
                    barrier(f.point(pier-0.22,0.29),f.point(pier+0.22,0.29),0.1)
                }
                if !wing {glass(0,w-4.92,3,5.01,6.48)}
            } else {
                for k in 0..<group {
                    let x=bay*(Double(k)+0.5)-w/2
                    glass(x,bay*0.66,max(2,Int(bay/1.26)),floor+0.72,max(2.77,floor+1.79))
                    glass(x,bay-0.35,max(2,Int(bay/0.85)),4.36,6.48)
                }
            }
            if w>5 {
                f.rod(f.pos(-w/2+0.11,0.115,-0.3),f.pos(-w/2+0.11,0.115,h),0.067,green)
            }
        }
        // Projecting hipped dormers above the entrance court and the road.
        for (i,d) in [10.65,-1.13].enumerated() {
            let x=i==0 ? -15.24:6.42
            let f=Front(m,Oxford.at(x,d+1.54),Oxford.u)
            let w=i==0 ? 3.73:7.52
            let start=m.vert.count
            f.box(0,-1.23,w,2.47,7.9,9.12,brick)
            f.box(0,-1.2,w+0.27,2.76,9.12,9.28,green)
            let a=f.pos(-w/2-0.1,0.15,9.28),b=f.pos(w/2+0.1,0.15,9.28)
            let c=f.pos(0,-3.02,11.38)
            m.tri(a,b,c,0x975443)
            m.tri(a,c,f.pos(-w/2,-3.02,9.28),0x915040)
            m.tri(b,f.pos(w/2,-3.02,9.28),c,0x9e5746)
            oxfordParts.append(CornerPart(m,start,.stone))
            let probe=residential.register(f,8.56,"oxford/dormer/\(i)",depth:1.04)
            for side in [-1.0,1.0] {
                let cx=w*0.29*side,span=w*0.37
                f.panel(cx,0.05,span,8.05,9.11,0x54666d)
                for k in 0...3 {
                    f.box(cx+span*(Double(k)/3-0.5),0.076,0.049,0.075,8.05,9.12,frame)
                }
                for k in [-1.0,0,1] {
                    windows.add(residential.probes[probe],probe,f,cx+k*span/3,span/3-0.056,8.09,9.065,
                                63+i,inset:0.084,office:true)
                }
                oxfordParts.append(CornerPart(glassFrom:v(f.point(cx-span/2,0.084),m.offset+8.05),
                    to:v(f.point(cx+span/2,0.084),m.offset+8.05),height:1.06))
            }
        }
        // Flush roof lights, grouped as seen from across Oxford Road.
        for x in [14.0,15.03,16.06,18.3,19.33,20.36] {
            let f=Front(m,Oxford.at(x,1.96),Oxford.u)
            func q(_ a:Double,_ d:Double,_ rise:Double)->V {f.pos(a,-d,6.72+d*(11.13-6.72)/5.4+rise)}
            let first=m.vert.count
            m.quad(q(-0.51,2,0.06),q(0.51,2,0.06),q(0.51,3.68,0.06),q(-0.51,3.68,0.06),0x494447)
            m.quad(q(-0.437,2.07,0.08),q(0.437,2.07,0.08),q(0.437,3.61,0.08),q(-0.437,3.61,0.08),0x728699)
            oxfordParts.append(CornerPart(m,first,.glass))
        }
    }
}

extension World {
    func oxfordCourt() {
        func pave(_ x:Double,_ end:Double,_ d:Double,_ far:Double) {
            let a=Oxford.at(x,d),b=Oxford.at(end,d),c=Oxford.at(end,far),e=Oxford.at(x,far)
            stoneApron(a,b,c,e,0xa18e7c)
        }
        pave(-10.68,-8.22,-8.0,0.85)
        pave(-13.9,0.47,0.85,9.34)
        pave(-6.14,0.47,9.34,10.68)
        pave(22.28,27.78,-8.6,0.04)
        // Dark steel bollards separate the pedestrian gate from the court.
        for x in [-10.45,-8.4] {
            let p=Oxford.at(x,1.05),m=tile(p),first=m.vert.count
            let f=Front(m,p,Oxford.u)
            m.offset=survey.height(p)
            f.rod(f.pos(0,0,0),f.pos(0,0,1.02),0.071,0x303636,10)
            f.rod(f.pos(0,0,0.96),f.pos(0,0,1),0.075,0xb7b6aa,10)
            f.box(0,0,0.115,0.115,1.02,1.038,0x252928)
            oxfordParts.append(CornerPart(m,first,.metal))
            m.offset=0
            barrier(p,p,0.076)
        }
        // Low boundary wall with independent coping blocks following grade.
        for (start,end) in [(-7.74,21.5),(28.52,36.3)] {
            let steps=Int(ceil((end-start)/1.35)),step=(end-start)/Double(steps)
            for k in 0..<steps {
                let x=start+step*(Double(k)+0.5),p=Oxford.at(x,-5.95)
                let m=tile(p),first=m.vert.count,f=Front(m,p,Oxford.u)
                m.offset=survey.height(p)
                f.box(0,0,step+0.006,0.34,-0.36,0.85,0xb6a993)
                f.box(0,0,step-0.01,0.412,0.85,0.93,0xd1c4ab)
                if k==0 || k==steps-1 {f.box(0,0,0.48,0.48,-0.25,1.08,0xb6a993)}
                oxfordParts.append(CornerPart(m,first,.stone))
                m.offset=0
            }
            barrier(Oxford.at(start,-5.95),Oxford.at(end,-5.95),0.21)
        }
    }
}

extension Oxford {
    static func check(_ world:World)throws {
        let ground=world.survey.height(centre)
        let vertices=roof.positions(base,ground+base)
        let triangles=stride(from:0,to:faces.count,by:3).map {j in (j...j+2).map{vertices[faces[$0]]}}
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/oxford-roofs.json"))
        try JSONEncoder().encode(plan).write(to:URL(fileURLWithPath:"build/oxford.json"))
        for (x,d) in [(-8.85,9.3),(25.055,-0.03)] {
            let p=at(x,d)
            precondition(!world.clear(p+n*0.52))
            for y in [1.71,4.7,8.35] {
                let hit=world.contact(v(p-n*2,ground+y),v(p+n,ground+y))
                precondition(hit?.material == .glass,"Oxford glazing \(x), \(y)")
            }
        }
        for i in [27,28,34,38] {
            let p=vertices[i],r=world.contact(p+V(0,4,0),p-V(0,2,0))!
            precondition(abs(r.point.y-p.y)<0.14,"Oxford ridge \(i)")
        }
        // The footway bends inland of the Cuttle Brook flag. A line
        // parallel to the office wall would cross the post at x = 28.07.
        let stop=world.busStops.first{$0.code=="340001657OUT"}!
        precondition(!world.clear(stop.p))
        for j in 0...280 {
            let x=Double(j)*0.2-20
            let p=at(x,-8.42-0.017*x)
            precondition(world.clear(p) && world.footing(p) == .asphalt,"Oxford Road \(x)")
        }
        for x in [-9.44,25.05] {
            for j in 0...65 {precondition(world.clear(at(x,-7.95+Double(j)*0.1)))}
            precondition(world.footing(at(x,-4)) == .stone)
        }
        for j in 0...80 {precondition(world.clear(at(-9.44,-1.45+Double(j)*0.125)))}
        for x in [-10.45,-8.4] {
            let p=at(x,1.05),y=world.survey.height(p)+0.62
            precondition(!world.clear(p))
            precondition(world.contact(v(p-n,y),v(p,y))?.material == .metal)
        }
        precondition(!world.clear(at(6,-5.95)))
        let y=world.survey.height(at(6,-5.95))+0.55
        precondition(world.contact(v(at(6,-7),y),v(at(6,-5),y))?.material == .stone)
        print("Oxford House: six stair windows, four roof junctions, coping, two bollards and 494 route samples")
    }
}
