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
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        for (i,r) in rows.enumerated() {
            town.buildings.append(Building(id:first+i,name:"Wellington Street",points:r.plan,height:r.eave))
            roofs[first+i]=r.roof
        }
    }
    static let lamp=rows[0].edge(4.01)+n*0.49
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
                let stack=r.ridge((r.start+r.end)/2)
                let cap=world.contact(v(stack,floor+13),v(stack,floor+1))
                if cap?.material != .stone || (cap?.point.y ?? -100)<floor+r.peak+0.9 {
                    failures.append("chimney")
                }
            }
            for j in r.homes {
                let x=r.centre(j)
                func hit(_ dx:Double,_ y:Double,_ kind:SurfaceKind) {
                    let p=r.edge(x+dx)
                    let got=world.contact(v(p+n*0.91,floor+y),v(p-n*0.63,floor+y))?.material
                    if got != kind || world.clear(p) {failures.append("opening \(j) \(y) \(String(describing:got))")}
                }
                hit(r.door(j),1.25,.wood)
                hit(j%2==0 ? 0.66:-0.66,1.56,.glass)
                hit(0,r.eave-0.99,.glass)
            }
            for k in 0..<(r.homes.count*40) {
                let x=r.start+Double(k)*r.span/40
                let p=r.edge(x)+n*(0.67+0.52*max(0,1-abs(x-4.01)/2.0))
                if !world.clear(p) {failures.append("path \(i) \(k)")}
            }
        }
        let y=world.survey.height(lamp)+1.2
        if world.clear(lamp) || world.contact(v(lamp+u*0.34,y),v(lamp-u*0.34,y))?.material != .metal {
            failures.append("lamp")
        }
        try JSONEncoder().encode(rows.map{$0.plan}).write(to:URL(fileURLWithPath:"build/wellington-plans.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/wellington-roofs.json"))
        if !failures.isEmpty {print("Wellington failures",failures.prefix(12));preconditionFailure("Wellington")}
        print("Verified Wellington Street ridges, nine entries, eighteen panes and 360 walk samples")
    }
}

extension World {
    // Short green column between the first two houses, visible in both
    // frontage views. Its position and height are estimates from those views.
    func wellingtonLamp() {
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

    func wellington(_ b:Building,_ m:Batch) {
        let i=b.id-Wellington.first,r=Wellington.rows[i],h=r.eave
        let white=0xece7db,iron=0x28272a,brick=0x9b4832
        let slate=[0x48484c,0x535156,0x494950,0x58565c,0x5c5a5e,0x515057]
        let colours=[0x9f4f37,0xad5941,0xeee9df,0x9b4832,0xe8e5da,0xe3dac4,0x9d5740,0x9e503d,0xa65440]
        let doors=[0x212126,0x30363c,0x3c474b,0xe6e1d3,0x273b4d,0x54715d,0x384546,0x5e3429,0x293d4d]
        let roof=r.roof
        roof.draw(m,h,slate[1],brick)
        tileCourses(m,roof,slate,edge:0x303036)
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
                    let cols=rear || paint ? 1:(j==0 || j==3 ? 3:2)
                    e.window(x,0.069,w,y,y+height,cols,cols==3 ? 4:2,white)
                    q.box(x,0.139,w+0.202,0.188,y-0.106,y-0.026,paint && j != 2 ? white:iron)
                    if y<3 {arch(x,y+height+0.051,w)}
                    wellingtonParts.append(CornerPart(glassFrom:v(q.point(x-w/2,0.094),m.offset+y),
                        to:v(q.point(x+w/2,0.094),m.offset+y),height:height))
                }
                let door=r.door(j),side=j%2==0 ? 1.0:-1.0
                var start=m.vert.count
                q.box(door,0.169,1.016,0.274,-0.485,0.096,0x393539)
                e.door(door,0.071,0.823,2.255,rear ? 0x5c5145:doors[j])
                if !rear && j==2 {
                    let centre=P(door,1.83)
                    for d in [-1.0,1.0] {
                        e.strip(centre+P(0,0.148),centre+P(d*0.144,0),0.139,0.035,iron)
                        e.strip(centre-P(0,0.148),centre+P(d*0.144,0),0.139,0.035,iron)
                    }
                    q.circle(door,0.146,1.54,0.056,0x9c7951)
                }
                if !rear && j==3 {
                    q.panel(door,0.132,0.68,0.772,2.146,0x36434a)
                    q.panel(door,0.143,0.027,0.772,2.146,white)
                    for y in [1.12,1.46,1.8] {q.panel(door,0.143,0.68,y,y+0.029,white)}
                }
                save(start,.wood)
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
                if [0,2,4,7].contains(j) {
                    let p=r.ridge(centre+r.span/2)
                    start=m.vert.count
                    e.chimney(dot(p-q.origin,q.u),dot(p-q.origin,q.n),r.peak-0.62,r.peak+0.968,2)
                    save(start,.stone)
                }
            }
        }
    }
}
