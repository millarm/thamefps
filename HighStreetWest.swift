import Foundation
import simd

/// The west end of the High Street. South side: The Malt House, Church House,
/// The Cruke, Nos 41 and 42, the row at Nos 45 to 49, and Nos 50 to 52. North
/// side: Nos 80 to 82, beside Croft Cottage. Fronts follow photographs. Backs
/// and the parts named in notes/HighStreetWest.md are inferred.
///
/// In each front x runs from the left end as seen from outside, and d runs back
/// into the building.
enum HighStreetWest {
    static let malt=153916826, church=153916893, cruke=154070292, east=154070316, west=154070342
    static let rears=[9800000005,9800000006,9800000007], row=BellsRow.id, fifty=1120516614, pair=986712794, club=BellLane.croft
    static let white=0xeeeae0, cream=0xf0dcb8, render=0xe8e5da, black=0x26262a, oak=0x33302d, lead=0x74787c
    static let brown=0xb97450, red=0xa05039, deep=0x98533d, grey=0x947968, rubble=0xc9994f, buff=0xd6c59a
    static let mossy=0x593a30, tile=0x704739, orange=0x854d3d, slate=0x4e5056, reed=0x675039

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case malt:maltHouse(w)
        case church:churchHouse(w)
        case cruke:theCruke(w)
        case east:townhouses(w)
        case west:break   // Drawn with No. 41.
        case _ where rears.contains(b.id):break
        case row:cottages(w,b)
        case fifty:numberFifty(w)
        case pair:greyPair(w)
        case club:number80(w);number81(w);number82(w);croftCottage(w,b);yards(w)
        default:return false
        }
        return true
    }
    /// These doors open on the pavement, so none has a garden path.
    static func clear(_ fronts:inout [Int:Home]) {
        for id in [malt,church,cruke,east,west,fifty,pair]+rears {
            guard let h=fronts[id] else {continue}
            fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
        }
    }

    // MARK: Ground

    static func ground(_ w:World) {
        let roads=w.town.roads.filter{$0.name=="High Street"}.map(\.points)
        func pavement(_ a:P,_ b:P) {
            // From the walls to the pavement that the map already has.
            func edge(_ p:P)->P {
                let c=roads.map{LocalStreets.nearest($0,p)}.min{distance($0,p)<distance($1,p)}!
                return distance(p,c)>4.6 ? c+(p-c)*(4.6/distance(p,c)):p
            }
            let n=max(1,Int(distance(a,b)/3))
            for i in 0..<n {
                let s=a+(b-a)*(Double(i)/Double(n)), t=a+(b-a)*(Double(i+1)/Double(n))
                LocalStreets.pave(w,[s,t,edge(t),edge(s)],0.156,0x797977,.stone)
            }
        }
        pavement(maltA,maltB);pavement(churchA,churchB);pavement(crukeA,crukeB);pavement(townA,townB)
        pavement(fiftyA,fiftyB);pavement(fiftyB,pairA);pavement(pairA,pairB);pavement(clubB,clubA)
        // Keep the bike off the steps and the bay windows.
        let t=normalize(townB-townA), o=P(-t.y,t.x)
        for x in [1.4,12.6] {w.obstacles.append((townA+t*x+o*0.45,0.55))}
        let c=normalize(clubB-clubA), q=P(-c.y,c.x)
        for x in [11.6,12.9] {w.obstacles.append((clubA+c*x+q*0.3,0.6))}
    }

    // MARK: Shared parts

    static func level(_ w:World,_ a:P,_ b:P)->Double {[0.0,0.5,1.0].map{w.survey.height(a+(b-a)*$0)}.max()!+0.16}
    /// A front drawn from a given level, so that all parts of a house agree.
    static func shell(_ w:World,_ id:Int,_ a:P,_ b:P,_ base:Double,side:P?=nil)->Shell {
        Shell(w,id,a,b,side:side,rise:base-w.survey.height((a+b)/2))
    }
    /// A range whose gable is towards the viewer, closed at the far end as well.
    static func wing(_ s:Shell,_ eave:Double,_ peak:Double,_ depth:Double,_ wall:Int,_ roof:Int) {
        s.walls(eave,depth,wall);s.gable(0,s.w,eave,peak,depth,roof,wall,boards:oak,over:0.12)
        s.face([s.at(0,depth,eave),s.at(s.w,depth,eave),s.at(s.w/2,depth,peak)],wall,-s.out)
    }
    /// Red brick up both sides of an opening.
    static func dressed(_ s:Shell,_ x:Double,_ wide:Double,_ low:Double,_ high:Double,_ tint:Int=red,_ k:Double=0.22) {
        for q in [-1.0,1] {s.band(x+q*(wide/2+k/2)-k/2,x+q*(wide/2+k/2)+k/2,low,high-low,tint,out:0.018)}
    }
    static func beam(_ s:Shell,_ x0:Double,_ x1:Double,_ y:Double,_ high:Double=0.16,_ tint:Int=oak) {s.f.box((x0+x1)/2,0.02,x1-x0,0.07,y,y+high,tint)}
    /// Stone treads with a white handrail on each side.
    static func steps(_ s:Shell,_ x:Double,_ rise:Double) {
        for i in 0..<4 {let k=Double(i);s.f.box(x,0.1+0.13*(3-k),1.35,0.28+0.26*(3-k),-0.5,rise*(k+1)/4,0x9a8f80)}
        for q in [-0.66,0.66] {
            s.f.rod(s.f.pos(x+q,0.06,rise+0.95),s.f.pos(x+q,1.0,0.98),0.022,white)
            for (z,y) in [(0.08,rise),(0.42,rise*0.6),(0.72,rise*0.3),(1.0,0.0)] {s.f.rod(s.f.pos(x+q,z,y),s.f.pos(x+q,z,y+0.95),0.016,white,5)}
        }
    }

    // MARK: The Malt House, No. 27

    static let maltA=P(-174.5,-146.0), maltB=P(-191.5,-153.5), churchA=P(-191.1,-154.0), maltEnd=P(-180.6,-132.3)
    static func maltHouse(_ w:World) {
        let base=level(w,maltA,maltB), party=maltEnd-maltA, d=6.7, eave=3.7, peak=6.45
        let s=shell(w,malt,maltA,maltB,base,side:party), f=s.f, L=s.w
        s.walls(eave,d,brown,side:rubble);s.roof(eave,peak,d,mossy,rubble,over:0.22,ridge:0.58)
        // Rubble below, with the brick rising round the openings.
        s.band(0.35,L,-0.7,1.45,rubble,out:0.014)
        for (l,r,top) in [(3.7,4.5,1.75),(10.4,13.2,2.35),(13.5,14.4,1.6),(15.95,16.2,1.6)] {s.band(l,r,0.7,top-0.7,rubble,out:0.014)}
        s.casement(1.95,2.7,0.95,2.0,4,2,4,white);beam(s,0.45,3.55,2.06)
        s.casement(5.75,1.85,0.95,2.0,3,2,4,white);beam(s,4.65,6.85,2.06)
        s.window(7.85,0.8,1.05,1.7,2,2,white);s.window(3.1,0.8,2.85,3.42,2,2,white);s.window(7.9,0.85,2.85,3.42,2,2,white)
        s.casement(15.15,1.05,1.15,1.85,2,2,2,white);beam(s,14.4,15.95,1.92)
        for (x,wide,high) in [(9.4,1.02,2.05),(16.8,0.8,1.92)] {
            dressed(s,x,wide,-0.2,high+0.1,brown);s.door(x,wide,high,0x7a4a2c,oak,light:false,room:.home)
            for k in -2...2 {f.box(x+Double(k)*wide*0.19,0.045,0.02,0.02,0.1,high-0.06,0x5b361f)}
        }
        beam(s,8.7,10.1,2.12);f.box(9.75,0.35,0.05,0.7,2.95,3.0,oak)
        s.pipe(13.35,0,eave-0.15)
        s.chimney(4.3,d*0.58,6.1,7.75,1,width:0.62,brick:deep);s.chimney(10.2,d*0.58,6.1,7.7,1,width:0.75,brick:deep)
        s.done()

        // The end towards Southern Road, and the lower range behind it.
        let dir=normalize(maltEnd-maltA), long=distance(maltA,maltEnd), inner=long-d*0.58
        let k=shell(w,malt,maltEnd,maltA+dir*(long-inner),base)
        k.walls(4.4,6.2,rubble);k.roof(4.4,6.35,6.2,orange,rubble,over:0.16);k.chimney(5.0,3.1,5.9,7.5,1,width:0.75,brick:deep);k.done()
        let e=shell(w,malt,maltEnd,maltA,base), g=e.f, W=e.w
        e.quoins(W,0,3.6,red,-1);e.band(0,0.24,-0.4,4.7,red,out:0.02)
        g.panel(1.55,0.03,1.5,-0.4,1.85,black);for x in [-0.45,0,0.45] {g.box(1.55+x,0.04,0.03,0.02,0,1.8,0x3a3a3f)}
        HighStreetSouth.half(e,1.55,1.9,1.85,0.3,0.016,red);HighStreetSouth.half(e,1.55,1.5,1.85,0.12,0.03,black)
        for (x,parts,wide,low,high) in [(4.3,4,1.95,0.95,1.75),(1.4,2,0.85,2.85,3.8),(4.25,3,1.35,2.85,3.8),(6.95,1,0.6,3.15,3.95),
                                        (10.1,2,1.4,3.0,4.15),(7.95,2,1.25,1.1,1.9),(11.0,2,1.2,1.15,2.3)] {
            dressed(e,x,wide,low,high,red,0.16);e.band(x-wide/2-0.16,x+wide/2+0.16,high,0.2,red,out:0.018)
            e.casement(x,wide,low,high,parts,1,2,white)
        }
        e.pipe(6.6,0,2.9);e.pipe(12.4,0,2.7);e.done()
    }

    // MARK: Church House, No. 28

    static let churchB=P(-202.5,-160.6)
    static func churchHouse(_ w:World) {
        let base=level(w,churchA,churchB), party=P(-3.7,7.2), d=7.6, eave=5.0, peak=7.4, split=8.6
        let s=shell(w,church,churchA,churchB,base,side:party), f=s.f, W=s.w
        s.walls(eave,d,cream);s.roof(eave,peak,d,mossy,cream,over:0.2)
        s.gable(split,W,eave,8.1,d,mossy,cream,boards:0x8d8576,over:0.16)
        s.face([s.at(split,d,eave),s.at(W,d,eave),s.at((split+W)/2,d,8.1)],cream,-s.out)
        s.casement(1.65,1.8,1.3,2.55,2,2,4,white);f.panel(1.75,0.03,0.7,0.0,0.4,black)
        s.door(6.6,0.95,2.3,0x8c2a2e,white,light:false,step:0.12,room:.home)
        for x in [5.72,7.48] {s.window(x,0.55,1.15,2.3,2,4,white)}
        s.casement(1.75,1.8,3.55,4.72,2,2,3,white);s.casement(6.75,1.5,3.55,4.65,2,2,3,white)
        s.bay(11.0,2.9,0.5,1.3,3.1,white,6,4,cap:lead,skirt:0.25,cant:0.55,capRise:0.1)
        s.casement(10.95,2.0,3.75,5.0,3,2,4,white)
        s.band(0,W,-0.6,1.1,0xdcc9a6,out:0.03);s.pipe(split,0,4.9,0xdcc9a6);s.pipe(W-0.1,0,4.9)
        s.chimney(0.45,d*0.5,6.9,8.7,1,width:0.7,brick:deep);s.chimney(9.0,d*0.7,6.8,8.3,2,width:0.9,brick:deep);s.done()
        // Inferred: the range behind, whose tiled ridge shows from the air.
        wing(shell(w,church,P(-209.3,-144.6),P(-205.3,-142.4),base),4.1,6.4,11.5,cream,tile)
        w.tile((P(-209.3,-144.6)+P(-205.3,-142.4))/2).offset=0
    }

    // MARK: The Cruke

    static let crukeA=P(-260.2,-195.4), crukeB=P(-273.1,-202.3)
    static func theCruke(_ w:World) {
        let base=level(w,crukeA,crukeB), d=6.6, eave=4.25, peak=7.75, lip=0.42
        let s=shell(w,cruke,crukeA,crukeB,base), f=s.f, W=s.w, m=d*0.5
        s.walls(eave,d,render)
        s.face([s.at(0,0,eave),s.at(0,d,eave),s.at(0,m,peak)],render,v(-s.u,0));s.face([s.at(W,0,eave),s.at(W,d,eave),s.at(W,m,peak)],render,v(s.u,0))
        // Thatch: deep eaves, a rounded edge and a sloped west end.
        let low=eave-0.25, thick=0.38, hip=1.5
        for (z0,z1) in [(-lip,m),(d+lip,m)] {
            let o=z0<0 ? s.out:-s.out, k=z0<0 ? 1.0:-1.0
            s.face([s.at(-0.35,z0,low+thick),s.at(W+0.2,z0,low+thick),s.at(W-hip,z1,peak+0.12),s.at(-0.2,z1,peak+0.12)],reed,V(0,1,0))
            s.face([s.at(-0.35,z0+k*0.14,low),s.at(W+0.2,z0+k*0.14,low),s.at(W+0.2,z0,low+thick),s.at(-0.35,z0,low+thick)],reed,o)
            s.face([s.at(-0.35,z0+k*0.14,low),s.at(W+0.2,z0+k*0.14,low),s.at(W+0.2,z0+k*0.7,low+0.3),s.at(-0.35,z0+k*0.7,low+0.3)],0x4d3f31,V(0,-1,0))
        }
        s.face([s.at(W+0.2,-lip,low+thick),s.at(W+0.2,d+lip,low+thick),s.at(W-hip,m,peak+0.12)],reed,v(s.u,1))
        s.face([s.at(-0.35,-lip,low+thick),s.at(-0.35,d+lip,low+thick),s.at(-0.2,m,peak+0.12)],reed,v(-s.u,0))
        for q in [-1.0,1] {f.rod(s.at(-0.2,m+q*0.12,peak+0.1),s.at(W-hip,m+q*0.12,peak+0.1),0.17,reed,7)}
        s.chimney(5.4,m,7.4,9.0,1,width:1.25,brick:deep)
        // Heavy posts and rails, with small leaded casements between them.
        for x in [0.12,1.25,3.0,4.3,5.5,6.6,7.5,9.65,11.1,12.55,W-0.12] {f.box(x,0.025,0.17,0.08,0.3,eave-0.1,oak)}
        for (l,r,y) in [(0.0,W,2.42),(0.0,W,0.3),(3.0,7.5,1.45),(3.0,8.4,3.35),(9.65,W,1.45)] {beam(s,l,r,y,0.15)}
        for x in [6.05,7.05] {f.box(x,0.02,0.1,0.06,0.45,2.42,oak)}
        s.plinth(0.3,0x6f6a62)
        for (x,parts,wide,low,high) in [(2.12,3,1.5,3.1,4.0),(9.0,2,0.95,3.05,3.95),(11.8,4,1.25,3.5,4.0),(13.2,2,0.8,3.2,3.95),
                                        (2.1,2,1.3,1.1,2.25),(3.6,1,0.7,1.1,2.25),(8.55,2,1.5,1.1,2.25),(13.3,2,1.25,1.05,2.3)] {
            s.casement(x,wide,low,high,parts,2,4,oak)
        }
        s.door(10.4,0.85,2.05,0x4a3a2e,oak,light:false,room:.home);s.done()
        // Inferred: a low strip along the back.
        let r=shell(w,cruke,P(-274.1,-195.0),P(-263.6,-189.3),base)
        r.walls(2.5,1.4,render);r.face([r.at(0,-0.1,2.45),r.at(r.w,-0.1,2.45),r.at(r.w,1.5,3.6),r.at(0,1.5,3.6)],tile,V(0,1,0));r.done()
    }

    // MARK: Nos 41 and 42

    static let townA=P(-272.5,-203.4), townB=P(-288.2,-213.4)
    static func townhouses(_ w:World) {
        let base=level(w,townA,townB), d=5.7, eave=8.5, peak=9.95
        let s=shell(w,east,townA,townB,base), f=s.f, W=s.w
        s.walls(eave,d,red);s.roof(eave,peak,d,slate,red,left:1,right:1,over:0.34)
        f.box(W/2,0.16,W+0.3,0.36,eave-0.2,eave-0.1,white)
        s.band(0,W,-0.6,1.2,0x9b8f80,out:0.03)
        for x in [1.4,4.6,9.25,12.6,16.0] {
            s.window(x,1.05,6.85,7.85,4,2,white,head:.brick,trim:0xb06548);s.window(x,1.1,4.25,6.05,4,4,white,head:.brick,trim:0xb06548)
            if x != 1.4 && x != 12.6 {
                s.window(x,1.12,1.45,3.3,4,4,white,head:.brick,trim:0xb06548)
                s.window(x,1.0,0.12,0.6,4,1,white,head:.brick,trim:0xb06548)
            }
        }
        // Round-headed recesses with pale tympana, over a flight of steps.
        for (x,paint) in [(1.4,0x2f4478),(12.6,0x6f8a92)] {
            HighStreetSouth.half(s,x,1.62,3.0,0.86,0.012,0xb06548);HighStreetSouth.half(s,x,1.24,3.0,0.64,0.022,render)
            f.box(x,0.05,0.2,0.1,3.56,3.95,white);f.box(x,0.06,1.75,0.12,2.92,3.02,white)
            s.door(x,1.0,2.9,paint,white,glazed:2.0,light:false,step:0.78,room:.home);steps(s,x,0.78)
        }
        f.circle(14.35,0.02,2.95,0.22,0xe8eef4);f.circle(14.35,0.026,2.95,0.2,0x2f78b8);f.sign("W B YEATS",0.3,0.05,0.034,2.97,0xf2f4f6,14.35)
        s.pipe(7.6,0,8.2);s.chimney(0.5,d*0.75,8.4,10.6,1,width:0.7,brick:deep);s.done()
        // Behind: two tiled ranges and the lower part between them, seen from the air only.
        let l=shell(w,east,P(-281.8,-191.5),P(-277.5,-189.2),base);wing(l,4.2,6.8,12,deep,orange);l.done()
        let r=shell(w,west,P(-295.1,-198.0),P(-290.2,-195.4),base);wing(r,5.6,7.9,13,red,orange);r.done()
        let k=shell(w,west,P(-287.6,-202.2),P(-280.0,-197.9),base)
        k.walls(4.4,5,red);k.face([k.at(0,-0.1,4.4),k.at(k.w,-0.1,4.4),k.at(k.w,4,6.6),k.at(0,4,6.6)],orange,V(0,1,0))
        for x in [2.0,5.4] {k.window(x,1.0,1.0,2.4,3,4,white)};k.done()
    }

    // MARK: Nos 45 to 49

    static func cottages(_ w:World,_ b:Building) {
        let h=w.wallHeight(b), p=b.points, m=w.tile(p.reduce(P.zero,+)/Double(p.count))
        m.offset=w.survey.height(p.reduce(P.zero,+)/Double(p.count))
        w.roofs[b.id]!.draw(m,h,tile,deep,customEaves:true)
        for (a,c) in GreyhoundLane.sides(p) where !([a,c].contains(BellsRow.start) && [a,c].contains(BellsRow.end)) {m.wall(a,c,-1.1,h,deep)}
        m.offset=0
        let base=w.survey.height(SixBells.at(SixBells.width/2,0))
        let s=shell(w,row,BellsRow.start,BellsRow.end,base), f=s.f, W=s.w, blue=0x2f4e74
        // One storey of brown brick, then grey headers with red brick dressings.
        s.face([s.at(0,0,-1.1),s.at(W,0,-1.1),s.at(W,0,5.12),s.at(0,0,5.12)],grey,s.out)
        s.band(0,4.8,-1.1,4.0,deep,out:0.012);s.band(16.2,W,-1.1,6.2,deep,out:0.012)
        for y in [2.98,3.28] {s.band(0,16.2,y,0.13,red,out:0.03)}
        for x in [4.8,7.75,16.1] {s.band(x-0.13,x+0.13,-0.5,5.5,red,out:0.022)}
        s.band(4.9,13.0,-1.1,1.55,white,out:0.045);s.band(0,W,4.95,0.15,red,out:0.05)
        for (x,wide,low,high,cols,rows) in [(1.9,1.25,1.15,2.6,4,4),(2.4,1.3,3.7,4.8,2,2),(5.75,1.1,3.65,4.75,2,2),(9.9,1.15,1.05,2.4,2,2),(9.75,1.0,3.7,4.7,2,2),
                                            (13.75,1.05,1.05,2.45,2,2),(13.65,1.0,3.7,4.7,2,2),(18.0,1.05,1.05,2.4,2,2),(18.0,1.0,3.7,4.7,2,2)] {
            dressed(s,x,wide,low,high)
            if x==1.9 {s.window(x,wide,low,high,cols,rows,white,sill:black);beam(s,0.7,4.6,high+0.12)}
            else if low<2 {s.casement(x,wide,low,high,2,1,rows,white);HighStreetSouth.half(s,x,wide+0.3,high,0.2,0.014,red)}
            else {s.casement(x,wide,low,high,2,1,rows,white)}
        }
        for (x,paint,step) in [(3.9,blue,0.18),(5.75,0x8fc0a4,0.36),(11.45,0x3a5f9a,0.2)] {dressed(s,x,0.95,0,2.6);s.door(x,0.9,2.55+step*0.4,paint,white,step:step,room:.home)}
        f.box(4.85,-0.02,0.1,0.1,0,5,red)
        s.pipe(7.95,0,4.9);f.rod(f.pos(0,0.17,5.05),f.pos(W,0.17,5.05),0.07,black,8);f.box(W/2,0.07,W,0.14,5.0,5.12,oak);s.done()
        for (x,pots,wide,high) in [(5.0,2,0.95,9.1),(11.7,1,0.6,8.5)] {
            let c=shell(w,row,BellsRow.start,BellsRow.end,base);c.chimney(x,BellsRow.ridge(x),7.3,high,pots,width:wide,brick:0xa9624b);c.done()
        }
    }

    // MARK: No. 50

    static let fiftyA=P(-328.1,-242.1), fiftyB=P(-332.3,-244.4)
    static func numberFifty(_ w:World) {
        let base=level(w,fiftyA,fiftyB), frame=0x55555c, d=16.0, eave=3.95, peak=6.1
        let s=shell(w,fifty,fiftyA,fiftyB,base,side:P(-7.9,13.9)), f=s.f, W=s.w
        s.walls(eave,d,cream);s.gable(0,W,eave,peak,d,orange,cream,boards:frame,over:0.28)
        s.face([s.at(0,d,eave),s.at(W,d,eave),s.at(W/2,d,peak)],cream,-s.out)
        // Timbers show in the gable only.
        beam(s,0,W,eave-0.1,0.2,frame);beam(s,1.35,W-1.35,4.95,0.13,frame)
        for x in [0.85,1.6,2.35,3.1,3.85] {let top=eave+(peak-eave)*(1-abs(x-W/2)/(W/2))-0.1;f.box(x,0.02,0.12,0.06,eave,top,frame)}
        s.door(0.98,0.9,2.12,0x5b3a2a,frame,light:false,step:0.3,room:.home);s.window(3.15,1.25,1.3,2.35,3,2,white,sill:frame)
        s.window(2.6,1.2,3.0,3.8,3,2,white,sill:frame);f.panel(1.95,0.03,0.3,1.5,1.72,black)
        s.plinth(0.2,frame);s.chimney(W/2,6.2,5.6,7.7,2,width:1.2,brick:deep);s.done()
        // Towards No. 51: framing all the way back.
        let r=shell(w,fifty,fiftyB,fiftyB+P(-7.9,13.9),base)
        for i in 0...8 {r.f.box(0.1+Double(i)*(r.w-0.2)/8,0.02,0.15,0.06,-0.3,eave,frame)}
        beam(r,0,r.w,2.05,0.14,frame);beam(r,0,r.w,eave-0.18,0.16,frame);r.done()
    }

    // MARK: Nos 51 and 52

    static let pairA=P(-333.6,-244.5), pairB=P(-346.3,-252.9)
    static func greyPair(_ w:World) {
        let base=level(w,pairA,pairB), front=5.0, d=8.9, eave=5.75, roughcast=0xd6b777
        let s=shell(w,pair,pairA,pairB,base), f=s.f, W=s.w
        s.walls(eave,front,grey,side:roughcast);s.roof(eave,7.55,front,slate,roughcast,over:0.16)
        s.band(0,W,-0.6,0.9,0xb5a88f,out:0.03)
        for y in [3.12,5.35] {s.band(0,W,y,0.22,red,out:0.03)};s.band(0,W,5.57,0.18,red,out:0.08)
        for x in [0.0,W-0.4,5.3,9.2] {s.band(x,x+0.4,0.3,5.1,red,out:0.02)}
        for x in [1.75,7.45,13.4] {
            for (low,high) in [(1.05,2.75),(3.72,5.22)] {dressed(s,x,1.2,low,high);s.window(x,1.2,low,high,4,4,white,head:.brick,trim:red)}
        }
        for (x,paint) in [(3.85,0x20302a),(11.05,0x4a3a6c)] {
            // A blind panel above each door.
            dressed(s,x,0.95,3.6,5.2,red,0.1);s.band(x-0.55,x+0.55,3.55,0.08,red,out:0.03);s.band(x-0.55,x+0.55,5.16,0.08,red,out:0.03)
            dressed(s,x,1.05,0,2.2);HighStreetSouth.half(s,x,1.6,2.2,0.82,0.014,red);HighStreetSouth.half(s,x,1.05,2.2,0.54,0.024,white)
            if x<5 {
                HighStreetSouth.half(s,x,0.92,2.22,0.46,0.034,0x344451)
                for k in 1...4 {let t=Double(k)*Double.pi/5;f.rod(f.pos(x,0.04,2.22),f.pos(x+0.46*cos(t),0.04,2.22+0.46*sin(t)),0.013,white,4)}
            }
            s.door(x,0.95,2.15,paint,white,glazed:1.35,light:false,step:0.2,room:.home)
            for q in [-0.95,0.95] {
                f.box(x+q,0.3,0.4,0.4,0,0.36,x<5 ? 0x9a958a:0xb08a55)
                s.leaves([(x+q,0.3,0.6),(x+q,0.3,0.9)],x<5 ? 0.26:0.16,22,[0x4c6b35,0x5d7d3e,0x3d5a2c])
            }
        }
        s.pipe(9.0,0,5.4);s.pipe(W-0.1,0,5.4)
        s.chimney(5.0,front*0.5,7.2,8.9,1,width:0.75,brick:deep);s.chimney(11.0,front*0.5,7.2,8.8,1,width:0.7,brick:deep);s.done()
        // Behind the slates, four tiled ranges side by side. Seen from the air only.
        let a=pairB+P(-4.9,7.4), t=normalize(pairA-pairB), each=W/4
        for i in 0..<4 {
            let q=a+t*(Double(i)*each), g=shell(w,pair,q,q+t*each,base)
            g.walls(4.3,d-front+0.2,deep);g.gable(0.02,each-0.02,4.3,6.7,d-front+1.8,orange,deep,boards:oak,over:0.08)
            g.window(each/2,1.0,1.0,2.3,3,4,white);g.window(each/2,0.95,3.0,4.1,3,3,white);g.done()
        }
        let e=shell(w,pair,pairA+P(-4.9,7.4),pairA,base);e.chimney(0.6,0.5,3.8,8.1,1,width:0.8,brick:deep);e.done()
    }

    // MARK: Nos 80 to 82

    static let clubA=P(-166.2,-157.8), clubB=P(-145.2,-149.8)
    static let clubU=normalize(clubB-clubA)
    static func club(_ w:World,_ x0:Double,_ x1:Double)->Shell {shell(w,club,clubA+clubU*x0,clubA+clubU*x1,level(w,clubA,clubB))}
    static func number80(_ w:World) {
        let s=club(w,0,7.65), f=s.f, W=s.w, paint=0x8fa3ad, d=6.6
        s.walls(4.45,d,render);s.roof(4.45,6.8,d,orange,render,over:0.2)
        for x in [2.35,4.75,6.7] {s.casement(x,0.85,2.95,3.95,2,2,3,white)}
        s.fascia(1.6,7.35,2.3,2.62,paint,cornice:paint)
        for (x,wide) in [(2.6,1.65),(6.45,1.25)] {s.window(x,wide,0.75,2.12,5,4,paint,display:.reception)}
        s.door(4.6,1.1,2.15,paint,paint,glazed:0.55,light:false);f.box(4.6,0.06,0.05,0.04,0.05,2.1,paint)
        s.door(0.85,0.85,1.95,0x7d8f96,render,light:false,room:.home)
        for x in [3.75,5.5] {f.rod(f.pos(x,0.3,0),f.pos(x,0.3,0.35),0.16,0x4a4a4c,9);s.leaves([(x,0.3,0.6),(x,0.3,0.95),(x,0.3,1.3)],0.17,20,[0x3d5a2c,0x4c6b35])}
        s.chimney(0.4,d*0.5,6.2,7.9,1,width:0.75,brick:deep);s.done()
    }
    static func number81(_ w:World) {
        let s=club(w,7.65,17.5), f=s.f, W=s.w, d=8.6, top=8.3, stone=white
        s.walls(7.6,d,grey);parapet(s,top,d,grey)
        s.quoins(0,0,top,stone,1);s.quoins(W,0,top,stone,-1)
        s.band(0.3,W-0.3,3.98,0.17,stone);s.band(0.3,W-0.3,7.15,0.17,stone);s.band(0,W,top-0.05,0.1,stone,out:0.1)
        /// A round head with a moulded frame, impost blocks and a keystone.
        func arched(_ x:Double,_ wide:Double,_ low:Double,_ spring:Double) {
            HighStreetSouth.half(s,x,wide+0.44,spring,wide/2+0.22,0.03,stone)
            for q in [-1.0,1] {f.box(x+q*(wide/2+0.11),0.02,0.22,0.08,low,spring,stone);f.box(x+q*(wide/2+0.13),0.04,0.3,0.12,spring-0.08,spring+0.08,stone)}
            f.box(x,0.05,0.2,0.12,spring+wide/2-0.02,spring+wide/2+0.32,stone)
        }
        for x in [1.6,3.65,5.65,8.35] {arched(x,1.0,4.6,6.15);sash(s,x,1.0,4.6,6.15);f.box(x,0.08,1.5,0.18,4.45,4.58,stone)}
        for x in [1.55,9.0] {arched(x,0.98,0,2.35);HighStreetSouth.half(s,x,0.98,2.35,0.49,0.036,x<5 ? 0x344451:0xdcd8cc);s.door(x,0.95,2.32,0x2f3a44,stone,light:false,z:0.02,step:0.1,room:.home)}
        for k in 1...3 {let t=Double(k)*Double.pi/4;f.rod(f.pos(1.55,0.05,2.36),f.pos(1.55+0.48*cos(t),0.05,2.36+0.48*sin(t)),0.014,stone,4)}
        arched(7.45,0.95,1.0,2.6);HighStreetSouth.half(s,7.45,0.95,2.6,0.475,0.034,grey);f.panel(7.45,0.034,0.95,1.0,2.61,grey);f.box(7.45,0.1,1.4,0.22,0.86,1.0,stone)
        f.rod(f.pos(7.45,0.12,1.0),f.pos(7.45,0.12,1.3),0.07,stone,8);f.rod(f.pos(7.45,0.12,1.3),f.pos(7.45,0.12,1.62),0.17,stone,10)
        // The canted bay, in white stone with a column between each pair of lights.
        s.bay(4.5,3.0,0.85,1.15,3.15,stone,2,1,cap:stone,skirt:1.3,cant:0.75,capRise:0.08);f.box(4.5,0.42,2.6,0.84,3.33,3.62,stone)
        for x in [3.88,4.5,5.12] {f.box(x,0.88,0.17,0.12,1.15,3.2,stone)}
        s.leaves([(0.35,0.4,0.5),(0.35,0.4,1.0),(0.35,0.4,1.5)],0.42,70,[0x4c6b35,0x5d7d3e,0x3d5a2c]);s.leaves([(2.45,0.2,1.0),(2.45,0.2,2.0),(2.45,0.2,3.0)],0.25,45,[0x4c6b35,0x5d7d3e])
        s.leaves([(6.7,0.4,0.25),(7.9,0.4,0.25)],0.3,34,[0x5d7d3e,0x7b8a4a]);s.leaves([(8.2,0.2,0.8),(8.2,0.2,1.7),(8.2,0.2,2.5)],0.22,40,[0x4c6b35,0x3d5a2c]);s.done()
    }
    static func sash(_ s:Shell,_ x:Double,_ wide:Double,_ low:Double,_ spring:Double) {
        s.window(x,wide,low,spring,3,3,white)
        HighStreetSouth.half(s,x,wide,spring,wide/2,0.036,white);HighStreetSouth.half(s,x,wide-0.14,spring,wide/2-0.07,0.044,0x344451)
        for a in [0.33,0.67] {let t=a*Double.pi;s.f.rod(s.f.pos(x,0.05,spring),s.f.pos(x+(wide/2-0.05)*cos(t),0.05,spring+(wide/2-0.05)*sin(t)),0.014,white,4)}
    }
    /// A flat lead roof behind a brick parapet.
    static func parapet(_ s:Shell,_ top:Double,_ d:Double,_ brick:Int) {
        s.face([s.at(0,0.2,7.6),s.at(s.w,0.2,7.6),s.at(s.w,d,7.6),s.at(0,d,7.6)],lead,V(0,1,0))
        s.f.box(s.w/2,-0.14,s.w,0.28,7.55,top,brick)
        for x in [0.12,s.w-0.12] {s.f.box(x,-d/2,0.24,d,7.55,top-0.02,brick)}
    }
    static func number82(_ w:World) {
        let s=club(w,17.5,distance(clubA,clubB)), f=s.f, W=s.w, d=8.6
        s.walls(7.6,d,deep);parapet(s,8.25,d,deep);s.band(0,W,8.2,0.08,0x7f4230,out:0.06)
        for (low,high) in [(2.95,4.4),(5.2,6.6)] {
            f.box(1.95,0.012,2.0,0.03,high,high+0.24,0xb06548)
            for (x,wide) in [(1.24,0.36),(1.95,1.0),(2.66,0.36)] {s.window(x,wide,low,high,1,2,white)}
            f.box(1.95,0.07,1.95,0.16,low-0.1,low,buff)
        }
        s.bay(2.05,2.2,0.5,0.9,2.45,buff,3,2,cap:buff,skirt:0.12,cant:0.6,capRise:0.05);f.box(2.05,0.2,1.8,0.42,-0.4,0.8,red)
        s.door(4.3,0.78,2.05,0x5f7a80,0x7f4230,light:false,step:0.06,room:.home)
        s.leaves([(0.2,0.35,0.6),(0.2,0.35,1.2),(0.2,0.35,1.8),(0.2,0.35,2.4)],0.36,60,[0x4c6b35,0x3d5a2c,0xc8602a,0xd9702e])
        s.pipe(0.12,2.8,7.9,0x6f7a5a);s.chimney(W-0.6,3.2,7.6,9.0,2,width:0.9,brick:deep);s.done()
    }
    /// The Mac game's own front and roof, with a wall across the back.
    static func croftCottage(_ w:World,_ b:Building) {
        guard let i=b.points.firstIndex(where:{distance($0,clubB)<0.5}) else {return}
        let p=b.points, end=p[(i+1)%p.count], centre=p.reduce(P.zero,+)/Double(p.count), m=w.tile(centre), at=w.survey.height(centre)
        m.offset=at;_=w.bellFront(b,m,p[i],end,w.wallHeight(b));m.offset=0
        let u=normalize(end-p[i]), n=P(-u.y,u.x), s=shell(w,club,end-n*6.8,p[i]-n*6.8,at)
        s.face([s.at(0,0,-0.7),s.at(s.w,0,-0.7),s.at(s.w,0,4.56),s.at(0,0,4.56)],0xe9e5d9,s.out)
        for (a,c) in [(end,end-n*6.8),(p[i]-n*6.8,p[i])] {
            let e=shell(w,club,c,a,at), q=e.w;e.face([e.at(0,0,-0.7),e.at(q,0,-0.7),e.at(q,0,4.4),e.at(0,0,4.56)],0xe9e5d9,a==end ? v(u,0):v(-u,0))
        }
        s.done()
    }
    /// Inferred: the ranges behind, placed from the map and the view from the air.
    static func yards(_ w:World) {
        let base=level(w,clubA,clubB), north=P(-156.7,-190.1), corner=P(-144.5,-186.8), t=normalize(corner-north)
        let a=shell(w,club,north+t*6.6,north,base);wing(a,3.4,6.1,27.5,deep,orange);a.done()
        let lane=shell(w,club,north,clubA,base)
        for x in stride(from:2.5,to:24,by:4.6) {lane.casement(x,1.2,1.1,2.2,2,2,3,white)};lane.door(26,0.9,2.1,0x4a5a50,white,light:false,room:.home);lane.done()
        let c=shell(w,club,corner,corner-t*4.9,base);wing(c,3.0,5.0,23,deep,orange);c.done()
        let e=shell(w,club,P(-138.9,-168.3),P(-143.8,-169.7),base);wing(e,3.4,5.8,13,deep,orange);e.done()
    }
}
