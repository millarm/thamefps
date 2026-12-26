import Foundation
import simd

/// Wellington Street from the North Street end. Local x increases towards
/// Lee Court and depth increases across the pavement towards the road.
enum Wellington {
    static let first=9500001000
    static let origin=P(171.27824669,-38.35394879),u=normalize(P(0.69124225,0.72262311)),n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+u*x+n*d}
    struct Row {
        let start,end,front0,front1,back0,back1,ridge0,ridge1,eave,peak:Double
        let homes:Range<Int>
        var span:Double {(end-start)/Double(homes.count)}
        func edge(_ x:Double,_ rear:Bool=false)->P {
            let t=(x-start)/(end-start)
            return at(x,rear ? back0+(back1-back0)*t:front0+(front1-front0)*t)
        }
        var plan:[P] {[edge(start,true),edge(start),edge(end),edge(end,true)]}
        // The ridge changes direction more sharply than the eaves at
        // the break between the sixth and seventh property points.
        func ridge(_ x:Double)->P {at(x,ridge0+(ridge1-ridge0)*(x-start)/(end-start))}
        var roof:Roof {
            let p=plan,a=ridge(start),b=ridge(end)
            let verts=p.map{V($0.x,$0.y,0)}+[V(a.x,a.y,peak-eave),V(b.x,b.y,peak-eave)]
            return Roof(kind:"gable",base:eave,vertices:verts,
                        faces:[4,1,2,4,2,5,0,4,5,0,5,3],edges:[0,4,4,1,1,2,2,5,5,3,3,0])
        }
        func centre(_ j:Int)->Double {start+(Double(j-homes.lowerBound)+0.5)*span}
        func door(_ j:Int)->Double {(j%2==0 ? -1.0:1.0)*(span/2-0.94)}
    }
    static let rows=[
        Row(start:0,end:22.8,front0:6.26,front1:6.85,back0:-0.43,back1:0.72,ridge0:2.69,ridge1:4.39,eave:5.03,peak:7.45,homes:0..<6),
        Row(start:22.8,end:37.2,front0:6.85,front1:5.91,back0:0.35,back1:-0.8,ridge0:3.67,ridge1:2.21,eave:5.73,peak:8.29,homes:6..<9)]
    // The two western stacks are seen beyond the gable. Preserve the
    // five actual wall corners and put the ridge across the adjoining row.
    static let neighbour=9000001052
    static let westStacks=[(at(-4.05,0.07),9.35),(at(-7.12,-0.33),8.97)]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let p=survey.buildings.first{$0.id==neighbour}!.points
        precondition(p.count==5 && distance(p[2],at(-3.96,3.97))<0.03)
        let west=p[0]+(p[1]-p[0])*0.36,east=p[3]+(p[2]-p[3])*0.344
        let lift=2.56
        var vertices=(p+[west,east]).map{V($0.x,$0.y,0)}
        vertices[5].z=lift;vertices[6].z=lift
        vertices[3].z=lift*distance(p[3],p[4])/distance(east,p[4])
        roofs[neighbour]=Roof(kind:"gable",base:5.09,vertices:vertices,
            faces:[5,1,2,5,2,6,0,5,6,0,6,3,0,3,4],edges:[0,5,5,1,1,2,2,6,6,3,3,4,4,0])
        for (i,r) in rows.enumerated() {
            town.buildings.append(Building(id:first+i,name:"Wellington Street",points:r.plan,height:r.eave))
            roofs[first+i]=r.roof
        }
    }
    static let lamp=rows[0].edge(4.01)+n*0.49
    static let lines=[0.135,0.253].map {setback in
        [-2.78,15.2].map{x in at(x,8.672-0.033034*x+setback)}
    }
    static func check(_ world:World)throws {
        var triangles=[[[V]]]()
        var failures=[String]()
        for (i,r) in rows.enumerated() {
            let mid=r.plan.reduce(.zero,+)/4,floor=world.survey.height(mid)
            let roof=world.roofs[first+i]!,pts=roof.positions(roof.base,roof.base+floor)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{k in (k...k+2).map{pts[roof.faces[$0]]}})
            // The first shared stack at the middle of the low row rises
            // above the tiles. Trace the ridge clear of its flashing.
            let top=r.ridge((r.start+r.end)/2-0.98)
            let peak=world.contact(v(top,floor+13),v(top,floor+1))
            if abs((peak?.point.y ?? -100)-floor-r.peak)>0.14 {failures.append("ridge \(i)")}
            if i==0 {
                let along=normalize(r.edge(r.end)-r.edge(r.start))
                for (x,side) in [(3.8,0.368),(11.4,-0.368)] {
                    let pole=r.ridge(x)+along*side,y=floor+r.peak+1.61
                    let hit=world.contact(v(pole+n*0.6,y),v(pole-n*0.23,y))
                    if hit?.material != .metal {failures.append("aerial at \(x)")}
                }
                let stack=r.ridge((r.start+r.end)/2)
                let cap=world.contact(v(stack,floor+13),v(stack,floor+1))
                if cap?.material != .stone || (cap?.point.y ?? -100)<floor+r.peak+0.9 {
                    failures.append("chimney")
                }
            }
            // Those that WellingtonStreet.swift draws have other openings.
            for j in r.homes where !LocalStreets.drawn.contains(first+i) {
                let x=r.centre(j)
                func hit(_ dx:Double,_ y:Double,_ kind:SurfaceKind) {
                    let p=r.edge(x+dx)
                    let got=world.contact(v(p+n*0.91,floor+y),v(p-n*0.63,floor+y))?.material
                    if got != kind || world.clear(p) {failures.append("opening \(j) \(y) \(String(describing:got))")}
                }
                hit(r.door(j),1.25,.wood)
                if j==0 {
                    for side in [-1.0,1.0] {hit(r.door(j)+side*0.193,1.98,.glass)}
                    hit(r.door(j),0.875,.metal)
                }
                if j==3 {
                    hit(r.door(j)+0.139,1.26,.glass)
                    hit(r.door(j),0.49,.wood)
                    hit(r.door(j),0.893,.metal)
                }
                hit(j%2==0 ? 0.66:-0.66,1.56,.glass)
                hit(0,r.eave-0.99,.glass)
            }
            for k in 0..<(r.homes.count*40) {
                let x=r.start+Double(k)*r.span/40
                let p=r.edge(x)+n*(0.67+0.52*max(0,1-abs(x-4.01)/2.0))
                if !world.clear(p) {failures.append("path \(i) \(k)")}
            }
        }
        let row=world.survey.buildings.first{$0.id==neighbour}!
        let base=world.survey.height(row.points.reduce(.zero,+)/Double(row.points.count))
        let west=world.roofs[neighbour]!,shape=west.positions(west.base,west.base+base)
        let faces=stride(from:0,to:west.faces.count,by:3).map{k in (k...k+2).map{shape[west.faces[$0]]}}
        try JSONEncoder().encode(faces).write(to:URL(fileURLWithPath:"build/wellington-west-roof.json"))
        for (p,top) in westStacks {
            let hit=world.contact(v(p,base+12),v(p,base+6))
            if hit?.material != .stone || abs((hit?.point.y ?? -100)-base-top)>0.03 {
                failures.append("western stack")
            }
        }
        let y=world.survey.height(lamp)+1.2
        if world.clear(lamp) || world.contact(v(lamp+u*0.34,y),v(lamp-u*0.34,y))?.material != .metal {
            failures.append("lamp")
        }
        try JSONEncoder().encode(rows.map{$0.plan}).write(to:URL(fileURLWithPath:"build/wellington-plans.json"))
        try JSONEncoder().encode(lines).write(to:URL(fileURLWithPath:"build/wellington-lines.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/wellington-roofs.json"))
        if !failures.isEmpty {print("Wellington failures",failures.prefix(12));preconditionFailure("Wellington")}
        print("Verified Wellington Street ridges, two western stacks, two metal aerials, nine entries, three door lights, two letter plates, eighteen windows and 360 walk samples")
    }
}

extension World {
    func wellingtonStreet() {
        // Fit the near edge of streets.road. The photographs only resolve
        // this short length, not the extent of the parking restriction.
        for line in Wellington.lines {ribbon(line[0],line[1],0.065,0.061,0xcdb469,road:true)}
        // Short green column between the first two houses.
        let p=Wellington.lamp
        barrier(p,p,0.087)
        parkMesh(p,Wellington.u,material:.metal) {f in
            f.m.offset+=streetRise(p)
            let steel=0x828676
            f.rod(f.pos(0,0,-0.18),f.pos(0,0,1.23),0.086,steel,12)
            f.rod(f.pos(0,0,1.23),f.pos(0,0,4.91),0.056,steel,12)
            f.rod(f.pos(0,0,4.87),f.pos(0,0.18,5.04),0.044,steel,10)
            f.box(0,0.368,0.242,0.496,4.974,5.097,0x545851)
            f.box(0,0.406,0.215,0.368,4.941,4.974,0xddd8bc)
            f.box(0,0.086,0.091,0.014,0.36,0.97,0x666d60)
        }
    }

    func wellingtonWest(_ m:Batch) {
        tileCourses(m,roofs[Wellington.neighbour]!,[0x514f53,0x535154,0x56545a,0x555357],edge:0x383537,slate:true)
        let start=m.vert.count
        for (p,top) in Wellington.westStacks {
            let q=Front(m,p,Wellington.u+Wellington.n*0.124)
            Elevation(f:q,world:self,probe:0).chimney(0,0,6.42,top,2)
        }
        wellingtonParts.append(CornerPart(m,start,.stone))
    }

    func wellington(_ b:Building,_ m:Batch) {
        let i=b.id-Wellington.first,r=Wellington.rows[i],h=r.eave
        let white=0xece7db,iron=0x28272a,brick=0x9b4832
        let slate=[0x48484c,0x535156,0x494950,0x58565c,0x5c5a5e,0x515057]
        let colours=[0x9f4f37,0xad5941,0xeee9df,0x9b4832,0xe8e5da,0xe3dac4,0x9d5740,0x9e503d,0xa65440]
        let doors=[0x212126,0x30363c,0x3c474b,0xe6e1d3,0x273b4d,0x54715d,0x384546,0x5e3429,0x293d4d]
        let roof=r.roof
        roof.draw(m,h,slate[1],brick)
        tileCourses(m,roof,slate,edge:0x303036,slate:true)
        func save(_ from:Int,_ material:SurfaceKind) {wellingtonParts.append(CornerPart(m,from,material))}
        for (a,c) in edges(b.points) {m.wall(a,c,-0.63,h,brick)}
        let ridgeA=r.ridge(r.start),ridgeB=r.ridge(r.end)
        let ridge=Front(m,ridgeA,ridgeB-ridgeA)
        ridge.rod(v(ridgeA,r.peak),v(ridgeB,r.peak),0.082,0x93553e)
        for rear in [false,true] {
            let a=r.edge(r.start,rear),c=r.edge(r.end,rear),dir=rear ? a-c:c-a
            let span=length(dir)/Double(r.homes.count)
            for j in r.homes {
                let centre=r.centre(j),q=Front(m,r.edge(centre,rear),dir)
                let key="wellington/\(j)/"+(rear ? "garden":"street")
                let probe=residential.register(q,3.04,key,depth:0.71)
                let e=Elevation(f:q,world:self,probe:probe)
                let paint=[2,4,5].contains(j)
                q.panel(0,0.013,span,-0.56,h-0.09,colours[j])
                q.box(0,0.026,span,0.046,-0.46,0.298,paint && j != 2 ? colours[j]:iron)
                q.box(0,0.054,span,0.116,h-0.153,h-0.051,0x433f3c)
                q.rod(q.pos(-span/2,0.148,h-0.07),q.pos(span/2,0.148,h-0.07),0.067,iron)
                if j%2==0 {
                    let x=span/2-0.093
                    q.rod(q.pos(x,0.121,-0.19),q.pos(x,0.121,h-0.31),0.046,iron)
                    q.rod(q.pos(x,0.121,h-0.31),q.pos(x-0.191,0.148,h-0.07),0.051,iron)
                    for y in [0.52,2.52,4.55] {q.box(x,0.119,0.135,0.112,y,y+0.044,iron)}
                }
                func arch(_ x:Double,_ top:Double,_ w:Double) {
                    let tint=paint ? (j==2 ? iron:colours[j]):0x86412d
                    for k in -7...7 {
                        let step=(w+0.17)/15,t=Double(k)/7,y=top-0.067*t*t
                        q.box(x+step*Double(k),0.054,step-0.004,0.068,y,y+0.172,tint)
                    }
                }
                func window(_ x:Double,_ y:Double,_ w:Double,_ height:Double) {
                    let cols=rear || paint ? 1:(j==0 ? 4:(j==3 ? 3:2))
                    let casement = !rear && j==1
                    let divided = !rear && j==2
                    e.window(x,0.069,w,y,y+height,casement || divided ? 1:cols,casement ? 1:(cols>=3 ? 4:2),white)
                    if casement {
                        // Wide upper fanlight over two casements. The ground
                        // floor has finer bars across both lower leaves.
                        let rail=y+height*0.762
                        q.box(x,0.131,w-0.105,0.053,rail-0.036,rail+0.036,white)
                        q.box(x,0.131,y>3 ? 0.077:0.031,0.049,y,rail,white)
                        for d in [-1.0,1.0] {
                            let mid=x+d*0.224
                            q.panel(mid,0.127,0.019,y>3 ? rail:y,y+height,white)
                            if y>3 {
                                q.panel(mid,0.132,0.035,y,rail,white)
                                q.panel(mid,0.135,0.395,y+0.641,y+0.662,white)
                            }
                        }
                        if y<3 {
                            for dy in [0.36,0.73] {q.panel(x,0.134,w-0.12,y+dy,y+dy+0.022,white)}
                        }
                    } else if divided {
                        q.panel(x,0.136,0.029,y,y+height,white)
                        if y>3 {
                            // Closely spaced slats on both upper lights.
                            for k in 0..<25 {
                                let level=y+0.052+Double(k)*0.053
                                q.panel(x,0.108,w-0.166,level,level+0.014,0x9ca5a1)
                            }
                        } else {
                            for k in 0..<12 {
                                let level=y+0.793+Double(k)*0.053
                                q.box(x,0.108,w-0.159,0.022,level,level+0.018,0xc7c5b7)
                            }
                        }
                    }
                    q.box(x,0.139,w+0.202,0.188,y-0.106,y-0.026,paint && j != 2 ? white:iron)
                    if y<3 {arch(x,y+height+0.051,w)}
                    wellingtonParts.append(CornerPart(glassFrom:v(q.point(x-w/2,0.094),m.offset+y),
                        to:v(q.point(x+w/2,0.094),m.offset+y),height:height))
                }
                let door=r.door(j),side=j%2==0 ? 1.0:-1.0
                var start=m.vert.count
                q.box(door,0.169,1.016,0.274,-0.485,0.096,0x393539)
                if !rear && j==3 {
                    // White half-glazed replacement door with a recessed
                    // lower panel. Keep its three narrow glazing bars solid.
                    q.box(door,0.076,0.971,0.106,-0.05,2.339,0xd4cfc3)
                    q.panel(door,0.132,0.847,0.163,2.264,0x595753)
                    q.panel(door,0.137,0.819,0.175,2.251,white)
                    q.panel(door,0.142,0.646,0.269,0.793,0x948f86)
                    q.panel(door,0.146,0.603,0.291,0.769,0xdbd8d0)
                    q.box(door,0.18,0.965,0.278,0.083,0.172,0x4c4947)
                    save(start,.wood)
                    start=m.vert.count
                    q.panel(door,0.15,0.634,1.006,2.157,0x354550)
                    for k in 0..<9 {
                        let dx=Double(k-4)*0.067
                        q.panel(door+dx,0.153,0.029,1.012,2.15,0x52636c)
                    }
                    save(start,.glass)
                    start=m.vert.count
                    q.box(door,0.174,0.032,0.032,1.004,2.16,white)
                    for y in [1.389,1.774] {q.box(door,0.174,0.633,0.032,y-0.015,y+0.015,white)}
                } else if rear || j != 2 {
                    e.door(door,0.071,0.823,2.255,rear ? 0x5c5145:doors[j])
                } else {
                    q.box(door,0.086,0.979,0.147,-0.18,2.355,iron)
                    q.box(door,0.172,0.972,0.263,0.025,0.174,0x443f3a)
                    // Flush slate door with vertical boards, a glazed
                    // diamond and a low dark letter plate.
                    q.panel(door,0.164,0.83,0.177,2.273,doors[j])
                    for k in -3...3 {q.panel(door+Double(k)*0.111,0.167,0.006,0.18,2.265,0x293134)}
                    q.box(door,0.181,0.302,0.029,0.312,0.408,0x1e1e21)
                    let centre=P(door,1.779)
                    let rim=[P(0,0.128),P(0.128,0),P(0,-0.128),P(-0.128,0)].map{q.pos(door+$0.x,0.173,centre.y+$0.y)}
                    m.quad(rim[0],rim[1],rim[2],rim[3],0x182529)
                    for d in [-1.0,1.0] {
                        e.strip(centre+P(0,0.148),centre+P(d*0.144,0),0.182,0.035,0x716c62)
                        e.strip(centre-P(0,0.148),centre+P(d*0.144,0),0.182,0.035,0x716c62)
                    }
                    q.circle(door,0.19,1.497,0.062,0x1b1b1c)
                    q.circle(door,0.192,1.503,0.033,0x584e42)
                }
                save(start,.wood)
                if !rear && j==0 {
                    // Two small patterned lights above the fielded panels.
                    start=m.vert.count
                    for side in [-1.0,1.0] {
                        let mid=door+side*0.193
                        q.panel(mid,0.119,0.234,1.885,2.079,0x82918d)
                        for k in -3...3 {
                            let dx=Double(k)*0.029
                            q.panel(mid+dx,0.122,0.011,1.891,2.073,0xabb0a4)
                        }
                    }
                    save(start,.glass)
                }
                if !rear && [0,1,3].contains(j) {
                    start=m.vert.count
                    let metal=j==1 ? 0xb89154:0xb6b8b2
                    let z=j==3 ? 0.172:0.153
                    let x=door+0.348
                    q.box(x,z,0.05,0.042,0.946,1.174,metal)
                    q.box(x-0.052,z+0.046,0.134,0.051,1.046,1.078,metal)
                    if j != 1 {
                        q.box(door,z,0.335,0.038,0.832,0.928,0x454648)
                        q.box(door,z+0.018,0.301,0.021,0.851,0.915,metal)
                    }
                    if j==0 {
                        q.circle(door,0.134,1.617,0.052,metal)
                        q.circle(door,0.137,1.617,0.033,iron)
                        q.box(door,0.146,0.019,0.038,1.546,1.708,metal)
                    }
                    save(start,.metal)
                }
                arch(door,2.361,0.92)
                window(side*0.66,0.831,1.041,1.475)
                window(0,h-1.742,1.063,1.423)
                if rear {continue}
                if j==0 {
                    start=m.vert.count
                    q.box(-1.11,0.072,1.51,0.054,2.903,3.166,0xe5d8bc)
                    q.box(-1.11,0.103,1.48,0.021,2.922,3.148,0x644337)
                    q.sign("WELLINGTON STREET",1.397,0.15,0.119,3.034,white,-1.11)
                    save(start,.metal)
                }
                if j==2 {
                    // Two service pipes fork below the lintel at the change
                    // from red brick to white paint.
                    start=m.vert.count
                    for side in [-1.0,1.0] {
                        let x = -span/2+0.094+side*0.028
                        q.rod(q.pos(x,0.056,-0.14),q.pos(x,0.056,2.42),0.015,0x494647)
                        q.rod(q.pos(x,0.056,2.42),q.pos(x+side*0.072,0.055,2.56),0.015,0x494647)
                        q.rod(q.pos(x+side*0.072,0.055,2.56),q.pos(x+side*0.136,0.014,2.59),0.015,0x494647)
                    }
                    for y in [0.34,1.34,2.34] {q.box(-span/2+0.094,0.058,0.114,0.042,y,y+0.024,iron)}
                    q.box(door+0.659,0.04,0.108,0.034,1.31,1.46,0x474547)
                    save(start,.metal)
                }
                if j==1 {
                    start=m.vert.count
                    for dx in [-1.485,0.192] {
                        q.box(dx,0.046,0.183,0.058,0.418,0.615,0x442d28)
                        for k in 0..<5 {
                            let y=0.436+Double(k)*0.034
                            q.panel(dx,0.078,0.146,y,y+0.019,0x181717)
                        }
                    }
                    q.box(door,0.281,0.813,0.036,0.174,0.193,0xb19758)
                    save(start,.metal)
                }
                if [0,2,4,7].contains(j) {
                    let p=r.ridge(centre+r.span/2)
                    start=m.vert.count
                    e.chimney(dot(p-q.origin,q.u),dot(p-q.origin,q.n),r.peak-0.62,r.peak+(j==0 || j==2 ? 1.417:0.968),2)
                    save(start,.stone)
                    if j==0 || j==2 {
                        start=m.vert.count
                        let axis=Front(m,p,q.u)
                        let x=j==0 ? 0.368 : -0.368
                        let top=r.peak+(j==0 ? 2.195:1.969)
                        let metal=0x525258
                        func point(_ dx:Double,_ z:Double,_ y:Double)->V {axis.pos(x+dx,z,y)}
                        axis.rod(point(0,0,r.peak+0.19),point(0,0,top),0.024,metal)
                        for h in [0.36,0.77] {axis.box(x,0,0.109,0.177,r.peak+h,r.peak+h+0.056,metal)}
                        let lead=j==0 ? 0.719:0.761,tail=j==0 ? 0.513:0.02
                        axis.rod(point(-lead,0,top+lead*0.22),point(tail,0,top-tail*0.22),0.015,metal)
                        for k in 0..<11 {
                            let dx=Double(k)*(lead+tail-0.058)/10-lead+0.029
                            let half=0.101+Double(k)*0.01
                            axis.rod(point(dx,-half,top-dx*0.22),point(dx,half,top-dx*0.22),0.01,metal,5)
                        }
                        save(start,.metal)
                    }
                }
            }
        }
    }
}
