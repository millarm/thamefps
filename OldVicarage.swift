import Foundation
import simd

/// The Old Vicarage of 1842, where Priest End turns past the church. The plan,
/// ridges, gables and chimneys follow aerial views. The stone, slate and plain
/// gables show in one photograph. The windows and doors are placed by judgement.
/// See notes/OldVicarage.md.
///
/// Distances are metres from the south-west corner of the mapped outline:
/// x east along the garden front and d north, away from it.
enum OldVicarage {
    static let id=9000000060
    static let stone=0xa98b65, trim=0xc4b590, slate=0x4e5056, oak=0x4a3a2c, lead=0x6d7276
    static let corner=P(-209.03,-448.57), u=normalize(P(-199.07,-449.26)-P(-209.03,-448.57)), north=P(u.y,-u.x)
    static func at(_ x:Double,_ d:Double)->P {corner+u*x+north*d}
    static let eave=5.4

    static func draw(_ b:Building,_ w:World)->Bool {
        guard b.id==id else {return false}
        house(w)
        return true
    }
    /// The generated door and path belong to the old front.
    static func clear(_ fronts:inout [Int:Home]) {
        guard let h=fronts[id] else {return}
        fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
    }
    /// The survey missed the east wing, and took the shrubs at the gate for a tree.
    static func fit(_ survey:inout Survey) {
        let plan=[(10.2,0.8),(10.2,9.0),(19.2,9.0),(19.2,14.2),(7.4,14.2),(7.4,16.4),(1.4,16.4),(1.4,12.4),(0,12.4),(0,7.1),(1.4,7.1),(1.4,0),(7.4,0),(7.4,0.8)]
        guard let k=survey.buildings.firstIndex(where:{$0.id==id}) else {return}
        let b=survey.buildings[k]
        survey.buildings[k]=Building(id:id,name:b.name,points:plan.map{at($0.0,$0.1)},height:b.height)
        if let i=survey.trees.firstIndex(where:{distance(P($0.x,$0.y),P(-229.93,-459.43))<0.6}) {
            survey.trees.remove(at:i);survey.radii.remove(at:i);survey.crowns.remove(at:i)
        }
    }

    // MARK: The house

    /// A range with a stone-coped gable at its front end.
    static func range(_ s:Shell,_ eave:Double,_ peak:Double,_ depth:Double,rear:Bool=false) {
        Priestend.wing(s,eave,peak,depth,stone,slate,boards:trim,over:0.02)
        s.f.box(s.w/2,0.03,s.w+0.12,0.14,-0.7,0.34,stone);s.f.box(s.w/2,0.03,s.w+0.12,0.16,0.34,0.42,trim)
        coping(s,eave,peak,0)
        if rear {coping(s,eave,peak,depth-0.34)}
        for (x,k) in [(0.0,1.0),(s.w,-1.0)] {s.quoins(x,0.42,eave-0.1,trim,k)}
    }
    /// Flat stones up both slopes of a gable, with a block at each foot.
    static func coping(_ s:Shell,_ eave:Double,_ peak:Double,_ d:Double) {
        let near=d-0.07, far=d+0.36, rise=0.2, k=(peak-eave)/(s.w/2)
        for (x,q) in [(0.0,-1.0),(s.w,1.0)] {
            let e=x+q*0.2, low=eave-k*0.2, mid=s.w/2
            func p(_ x:Double,_ d:Double,_ y:Double)->V {s.at(x,d,y)}
            s.face([p(e,near,low+rise),p(mid,near,peak+rise),p(mid,far,peak+rise),p(e,far,low+rise)],trim,V(s.u.x*q,1,s.u.y*q))
            s.face([p(e,near,low-0.06),p(mid,near,peak-0.06),p(mid,near,peak+rise),p(e,near,low+rise)],trim,s.out)
            s.face([p(e,far,low-0.06),p(mid,far,peak-0.06),p(mid,far,peak+rise),p(e,far,low+rise)],trim,-s.out)
            s.face([p(e,near,low-0.06),p(e,far,low-0.06),p(e,far,low+rise),p(e,near,low+rise)],trim,v(s.u*q,0))
            s.f.box(x+q*0.07,-(near+far)/2,0.34,0.46,low-0.3,low+0.04,trim)
        }
        s.f.box(s.w/2,-(near+far)/2,0.3,0.44,peak+0.05,peak+0.36,trim)
    }
    /// A stone stack with a separate shaft for each flue.
    static func stack(_ s:Shell,_ x:Double,_ d:Double,_ low:Double,_ high:Double,_ flues:Int) {
        let g=Front(s.m,s.a+s.u*x+s.back*d,s.back), width=Double(flues)*0.52+0.16
        g.box(0,0,width,0.72,low,high-1.35,stone);g.box(0,0,width+0.14,0.86,high-1.35,high-1.2,trim)
        for i in 0..<flues {
            let c=(Double(i)-Double(flues-1)/2)*0.52
            g.rod(g.pos(c,0,high-1.2),g.pos(c,0,high-0.2),0.21,stone,8)
            g.rod(g.pos(c,0,high-0.24),g.pos(c,0,high),0.27,trim,8);g.rod(g.pos(c,0,high),g.pos(c,0,high+0.26),0.13,0xa9603f,10)
        }
    }
    static func house(_ w:World) {
        // Datum: the highest ground along the garden front. One level for every part.
        let p=Priestend.Plan(w,id,at(0,0),at(10,0))
        func light(_ s:Shell,_ x:Double,_ lights:Int,_ low:Double,_ high:Double,_ hood:Bool=true) {Priestend.mullion(s,x,lights,low,high,hood:hood)}
        /// A narrow slit that lets air into the roof.
        func slit(_ s:Shell,_ y:Double) {s.f.box(s.w/2,0.02,0.34,0.08,y-0.1,y+0.75,trim);s.f.panel(s.w/2,0.065,0.14,y,y+0.62,0x26262a)}

        // The main range runs north from the garden, with a gable at each end.
        let south=p.shell(1.4,7.4);range(south,eave,8.9,16.4,rear:true)
        light(south,3,3,3.45,4.75);slit(south,6.7)
        south.bay(3,3.0,0.85,0.95,2.6,trim,3,2,cap:lead,skirt:0.2,cant:0.75)
        let foot=[P(1.5,0),P(2.14,0.85),P(3.86,0.85),P(4.5,0)]
        for (a,b) in zip(foot,foot.dropFirst()) {
            let e=b-a, out=south.f.pos(-e.y,e.x,0)-south.f.pos(0,0,0)
            south.face([south.f.pos(a.x,a.y,-0.7),south.f.pos(b.x,b.y,-0.7),south.f.pos(b.x,b.y,0.77),south.f.pos(a.x,a.y,0.77)],stone,out)
        }
        let rear=p.back(1.4,7.4,-16.4)
        for x in [1.6,4.4] {light(rear,x,2,3.45,4.7);light(rear,x,2,0.95,2.25)}
        slit(rear,6.7);rear.pipe(3.0,0,eave)

        // The entrance wing faces the forecourt, between two smaller gables.
        let porch=p.left(0,-7.1,5.3);range(porch,eave,8.4,4.2)
        light(porch,porch.w/2,3,3.55,4.95);slit(porch,6.55)
        porch.f.box(porch.w/2,0.05,2.0,0.2,-0.4,2.75,trim);porch.f.panel(porch.w/2,0.16,1.3,-0.4,2.0,0x2b2320)
        porch.f.arch(porch.w/2,0.17,2.0,0.65,0.4,0.16,trim)
        porch.f.panel(porch.w/2,0.165,1.16,0.12,2.3,oak)
        for i in 0..<6 {porch.f.box(porch.w/2-0.48+Double(i)*0.192,0.172,0.02,0.014,0.14,2.25,0x33271d)}
        for y in [0.55,1.75] {porch.f.box(porch.w/2,0.18,1.05,0.02,y,y+0.07,0x232326)}
        porch.f.circle(porch.w/2+0.42,0.19,1.1,0.05,0x232326)
        porch.f.box(porch.w/2,0.1,2.5,0.24,2.75,2.88,trim)
        porch.f.box(porch.w/2,0.55,2.1,0.95,-0.5,0.1,0x9a8f80)
        for x in [0.75,porch.w-0.75] {light(porch,x,1,0.95,2.15,false)}
        let west=p.left(1.4,0,16.4)   // x here is 16.4-d
        for d in [3.55,14.3] {
            let g=p.left(1.28,-(d-1.2),2.4);Priestend.wing(g,eave,7.3,2.3,stone,slate,boards:trim,over:0.02);coping(g,eave,7.3,0)
            light(g,1.2,2,3.5,5.1);light(g,1.2,3,0.95,2.35)
        }
        for d in [1.3,5.9] {light(west,16.4-d,1,3.5,4.7,false);light(west,16.4-d,1,0.95,2.25,false)}
        west.pipe(16.4-6.75,0,eave);west.pipe(16.4-12.8,0,eave)

        // The rooms on the garden side end in an east gable.
        let east=p.right(10.2,-0.8,5.6);range(east,eave,8.3,5.5)
        light(east,2.8,3,3.45,4.75);light(east,2.8,3,0.95,2.35);slit(east,6.5)
        let garden=p.shell(7.4,10.2,-0.8);light(garden,1.45,2,3.45,4.7);light(garden,1.45,2,0.95,2.35)
        // A second roof lies behind them, with a lead gutter against the main one.
        let inner=p.shell(6.2,10.2,-3.6);Priestend.wing(inner,eave,7.8,8.0,stone,slate,boards:trim,over:0)
        let yard=p.right(10.2,-6.4,2.6);light(yard,1.3,2,3.45,4.6);yard.door(1.3,0.95,2.2,0x3f4a3f,trim,light:false)

        // The lower service wing, with a gable to north and south.
        let end=p.right(19.2,-9.0,5.2);range(end,4.5,7.2,10.6)
        light(end,2.6,2,3.1,4.2);light(end,2.6,2,0.95,2.1)
        let front=p.shell(10.2,19.2,-9.0), back=p.back(7.4,19.2,-14.2)
        for x in [2.0,7.9] {light(front,x,2,0.95,2.1,false);light(front,x,2,3.1,4.1,false)}
        for x in [1.5,7.4,10.0] {light(back,x,2,0.95,2.1,false);light(back,x,2,3.1,4.1,false)}
        for (q,depth) in [(p.shell(13.7,16.9,-8.85),2.9),(p.back(13.7,16.9,-14.35),2.9)] {
            Priestend.wing(q,4.5,6.9,depth,stone,slate,boards:trim,over:0.02);coping(q,4.5,6.9,0)
            light(q,1.6,2,3.2,4.6)
        }
        p.shell(13.7,16.9,-8.85).door(1.6,0.95,2.15,0x3f4a3f,trim,light:false)
        light(p.back(13.7,16.9,-14.35),1.6,2,0.95,2.1,false)

        // Chimneys stand along the gutter between the roofs.
        for (x,d,n,high) in [(6.5,3.0,2,10.7),(6.5,8.6,3,10.8),(6.6,14.6,2,10.6)] {stack(south,x-1.4,d,5.0,high,n)}
        stack(south,18.6-1.4,11.6,4.5,8.9,2)

        // Climbers on the garden side, seen from the air.
        var climb=[(Double,Double,Double)]()
        for i in 0..<42 {
            let t=Double(i), beside=i%3>0   // Beside the windows, then low along the wall.
            climb.append(beside ? (2.4+(t*0.71).truncatingRemainder(dividingBy:0.35),0.08,0.2+(t*0.43).truncatingRemainder(dividingBy:4.6)):(0.2+(t*0.37).truncatingRemainder(dividingBy:2.4),0.12,0.2+0.3*abs(sin(t))))
        }
        garden.leaves(climb,0.24,46,[0x4c6b35,0x5d7a36,0x3d5a2c,0x6f7a35])
        south.done()
    }

    // MARK: Forecourt, gate and garden wall

    static func ground(_ w:World) {
        let gravel=[[at(1.2,3.0),at(1.2,14.5),at(-9.5,13.0),at(-11.5,8.5),at(-9.5,3.4)],
                    [at(-9.5,13.0),at(-21.0,8.9),at(-20.7,5.6),at(-9.5,3.4)]]
        for q in gravel {LocalStreets.pave(w,q,0.05,0xd3c2a3,.stone,market:false);Areas.cover(q)}
        // The drive crosses the footway.
        LocalStreets.pave(w,[at(-21.0,8.9),P(-235.4,-456.6),P(-236.0,-452.8),at(-20.7,5.6)],0.14,0xd3c2a3,.stone,market:false)
        // Stone walls with a gate towards the lane, then along the path by the churchyard.
        let a=at(-21.35,5.4), b=at(-21.55,9.1)
        Priestend.rubbleWall(w,[b,P(-231.6,-466.5),P(-231.0,-478.0)],1.45,stone,cap:trim)
        Priestend.rubbleWall(w,[a,P(-229.3,-447.6),P(-228.3,-444.2),P(-226.0,-441.9)],1.45,stone,cap:trim)
        Priestend.rubbleWall(w,[P(-216.0,-439.6),P(-198.0,-439.4),P(-182.0,-442.7)],1.3,stone,cap:trim)
        for p in [a,b] {
            w.obstacles.append((p,0.35))
            w.parkMesh(p,b-a) {f in
                f.box(0,0,0.56,0.56,-0.4,1.85,stone);f.box(0,0,0.72,0.72,1.85,1.98,trim);f.box(0,0,0.5,0.5,1.98,2.12,trim);f.box(0,0,0.26,0.26,2.12,2.24,trim)
            }
        }
        // The gate stands open against the drive.
        let hinge=a+normalize(b-a)*0.36, leaf=hinge+P(-u.x,-u.y) * -3.0
        w.barrier(hinge,leaf,0.05)
        w.parkMesh((hinge+leaf)/2,leaf-hinge) {f in
            for y in [0.18,0.42,0.68,0.94,1.2] {f.box(0,0,3.0,0.035,y,y+0.085,0xcfcabd)}
            for x in [-1.46,0.0,1.46] {f.box(x,0,0.09,0.06,0.1,1.34,0xcfcabd)}
        }
    }
}
