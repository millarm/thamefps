import Foundation
import simd

/// The bend in North Street: the salon and white cottages north of Friday
/// Court, the brick court behind them, and Nos 41 to 45 where Moorend Lane
/// leaves. Openings, materials and colours are read by eye from photographs.
/// See notes/NorthStreetBend.md.
///
/// Distances are metres in the frame of one front: x from its left end as seen
/// from outside, z towards the viewer.
enum NorthStreetBend {
    typealias House=BellLaneFronts.House
    typealias Row=RooksLane.Row
    static let white=0xeee9df, cream=0xe6dac4, stone=0xb6a993, red=0xa65a3f, joinery=0xf3f1ec, black=0x26262a
    static let slate=0x4e5056, clay=0x854d3d, moss=0x704739, green=0x1f6b55, sage=0x8fb5a0, buff=0xd8cdb8
    static let bend=9000000184, fortyOne=9000000185, garage=9000000188, salon=1038748899, cottages=1038748880
    /// The ridge of Nos 42 to 45 in the lidar, from the north-west.
    static let ridge=Row(P(113.57,-223.2),P(136.76,-201.65))
    static let courtNorth=Row(P(98.2,-107.4),P(116.5,-107.4)), courtWest=Row(P(100.9,-86.5),P(100.9,-99))

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case bend:terrace(w)
        case fortyOne:numberFortyOne(w)
        case garage:boardedGarage(w)
        case salon:salonAndTwentyNine(w)
        case cottages:whiteCottages(w)
        case 1038748893:whiteGable(w)
        case 1038748896:northRange(w)
        case 1038748892:westRange(w)
        // Drawn with the house next door.
        case 1038748898,1038748894,1038748895,1038748891,1038748890:break
        default:return false
        }
        return true
    }
    /// The generated doors and paths belong to the old fronts.
    static func clear(_ fronts:inout [Int:Home]) {
        for id in [bend,fortyOne] {
            guard let h=fronts[id] else {continue}
            fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
        }
    }
    /// The survey's outline took in the gardens at the corner.
    static func fit(_ survey:inout Survey) {
        guard let k=survey.buildings.firstIndex(where:{$0.id==bend}) else {return}
        let b=survey.buildings[k], r=ridge
        survey.buildings[k]=Building(id:bend,name:b.name,points:[r.at(2.3,-3.9),r.at(2.3,-0.1),r.at(4.2,0.5),r.at(31,0.5),r.at(31,-4.9),r.at(29.6,-7.2),r.at(10.4,-7.2),r.at(10.4,-4.9),r.at(4.2,-4.9)],height:b.height)
    }

    // MARK: Nos 42 to 45

    /// Brick beside and over an opening in a stone wall.
    static func dressed(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ tint:Int=0xa65440) {
        for k in [-1.0,1] {
            var y=low, long=true
            while y<high {
                let q=long ? 0.3:0.2
                s.f.box(x+k*(width/2+q/2),0.01,q,0.03,y,min(high,y+0.225),tint);y+=0.225;long.toggle()
            }
        }
        NorthStreet.arch(s,x,width,high-0.02,tint)
    }
    static func sash(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int=2,_ rows:Int=2,_ frame:Int=joinery,sill:Int?=nil) {
        s.window(x,width,low,high,cols,rows,frame,sill:sill)
    }
    static func terrace(_ w:World) {
        let r=ridge, h=House(w,bend,r.at(0,0.5),r.at(31,0.5)), deep=5.4

        // No. 42: white painted rubble, black sills and a timbered porch.
        let a=h.shell(4.2,10.4);Priestend.range(a,4.3,6.55,deep,white,slate)
        for x in [1.35,4.55] {sash(a,x,0.92,2.95,4.0,sill:black);sash(a,x,1.0,0.85,1.95,sill:black)}
        a.door(3.0,0.9,2.05,black,black,glazed:1.2,light:false,room:.home);BellLaneFronts.porch(a,3.0,1.0)
        a.pipe(0.1,0,4.1);a.chimney(5.95,2.7,5.7,8.1,2,width:0.9,brick:0x9e503d)
        let side=h.shell(2.3,4.2,-0.6);Priestend.range(side,2.55,3.75,3.8,white,slate,left:0.7)
        sash(side,0.95,0.8,1.0,1.95,sill:black)

        // One long slate roof covers Nos 43 to 45, hipped at the lane.
        let s=h.shell(10.4,31), f=s.f, eave=4.75, peak=7.1, party=8.0, far=s.w
        s.walls(eave,deep,white,side:stone)
        s.f.panel((party+far)/2,0.004,far-party,-0.7,eave,stone)
        s.face([s.at(party,deep+0.004,-0.7),s.at(far,deep+0.004,-0.7),s.at(far,deep+0.004,eave),s.at(party,deep+0.004,eave)],stone,-s.out)
        s.roof(eave,peak,deep,slate,white,right:1,over:0.2)
        SouthernRoad.lean(s,0,far-1.4,deep,deep+2.3,3.0,2.15,red,moss)

        // No. 43: painted brick with green sashes and a lead hood over its door.
        s.window(2.5,1.05,3.0,4.3,3,4,joinery,head:.trim,trim:green,sill:joinery);s.window(1.4,1.1,0.95,2.0,4,3,joinery,head:.trim,trim:green)
        for (lo,hi,rows) in [(3.0,4.35,4),(0.95,2.0,3)] {
            s.casement(6.35,2.1,lo,hi,1,1,1,green)
            sash(s,6.35,1.25,lo+0.05,hi-0.05,4,rows,joinery);for q in [-1.0,1] {f.box(6.35+q*0.72,0.09,0.09,0.08,lo,hi,green)}
        }
        s.door(3.35,0.92,2.05,green,joinery,light:false,room:.home)
        for k in 0..<6 {
            let t0=Double(k)/6, t1=Double(k+1)/6
            func y(_ t:Double)->Double {2.28+0.26*sin(Double.pi*t)}
            s.face([f.pos(2.6+1.5*t0,0,y(t0)),f.pos(2.6+1.5*t1,0,y(t1)),f.pos(2.6+1.5*t1,0.75,y(t1)),f.pos(2.6+1.5*t0,0.75,y(t0))],0x33363b,V(0,1,0))
        }
        f.box(3.35,0.72,1.5,0.06,2.2,2.32,green);for x in [2.68,4.02] {f.rod(f.pos(x,0.05,1.75),f.pos(x,0.66,2.22),0.045,green,5)}
        s.leaves(BellLaneFronts.spots(16){i in (4.45+0.45*sin(i*1.7),0.06,0.4+i*0.2)},0.24,14,[0x4c6b35,0x5d7a36,0x3d5a2c])
        s.pipe(party-0.12,0,4.6);s.pipe(4.75,0,4.6,0xe6e2d8)
        s.chimney(party,2.7,6.3,8.3,1,width:0.75,brick:0x9e503d)

        // No. 44: stone, with a brick porch and a wide casement.
        let c=party
        s.casement(c+2.35,1.65,3.15,4.3,3,2,3,joinery,z:0.03,sill:0x9a8f80)
        dressed(s,c+2.8,1.1,0.95,1.75);sash(s,c+2.8,1.1,0.95,1.75,4,3)
        s.gable(c+0.1,c+1.75,2.25,2.95,0.1,slate,red,boards:0x5a4a44,z:1.1,over:0.1)
        f.box(c+0.925,0.55,1.65,1.1,-0.6,2.25,red)
        let porch=Front(s.m,f.point(c+0.925,1.11),s.u);porch.panel(0,0,1.15,0.7,1.95,0x344451)
        for x in [-0.575,0,0.575] {porch.box(x,0.02,0.07,0.05,0.65,2.0,joinery)};for y in [0.68,1.3,1.96] {porch.box(0,0.02,1.2,0.05,y-0.03,y+0.03,joinery)}

        // No. 45, Greyhound Cottage: sashes in brick, a bay and a pale green door.
        let e=party+3.8
        for x in [1.8,4.9] {dressed(s,e+x,1.0,3.1,4.3);sash(s,e+x,1.0,3.1,4.3)}
        dressed(s,e+4.9,1.05,0.95,2.0);sash(s,e+4.9,1.05,0.95,2.0)
        s.bay(e+1.4,1.75,0.45,0.75,2.15,joinery,2,2,cap:0x6d7276,skirt:0.9,cant:0.6)
        dressed(s,e+3.35,1.0,0.1,2.3,0x704739);s.door(e+3.35,0.88,2.3,sage,joinery,glazed:1.15,room:.home)
        f.box(e+7.15,0.01,1.5,0.04,2.6,3.0,0xd2bd93)
        f.sign("THAME",0.8,0.13,0.035,2.89,0x6b6152,e+7.2);f.sign("to AYLESBURY 9½ Miles",1.25,0.09,0.035,2.71,0x6b6152,e+7.2)
        s.chimney(e+0.25,2.7,6.3,8.5,2,width:1.15,brick:0x9e503d);s.chimney(e+5.3,2.7,6.3,8.2,1,width:0.7,brick:0x9e503d)
        s.pipe(e,0,4.6);s.pipe(e+3.0,2.4,4.6)

        // The end by the lane, and the garden side.
        let end=h.right(31,0,deep);dressed(end,2.0,0.95,0.95,2.0);sash(end,2.0,0.95,0.95,2.0)
        let rear=h.back(10.4,31,-deep)
        for (x,q) in [(4.3,0.7),(7.4,0.7),(10.6,1.7),(14.6,1.2),(19.2,1.0)] {rear.window(x,q,3.35,4.25,q>1.3 ? 3:2,2,joinery)}
        let foot=h.back(10.4,29.6,-deep-2.3)
        for (x,q) in [(2.6,1.5),(9.4,1.6),(14.5,1.0),(17.6,0.8)] {foot.casement(x,q,1.0,1.8,q>1.2 ? 3:2,1,1,joinery)}
        foot.door(4.8,0.85,2.02,sage,joinery,light:false,room:.home);foot.door(12.4,0.85,2.02,green,joinery,light:false,room:.home)
        h.done()
    }
    /// No. 41, end on to the road. Its front looks north over the garden.
    static func numberFortyOne(_ w:World) {
        let h=House(w,fortyOne,P(125.8,-235.2),P(118.2,-228.7)), wide=h.p.width
        let s=h.shell(3.7,wide);Priestend.range(s,4.9,7.0,4.4,white,slate)
        for x in [1.4,s.w-1.4] {sash(s,x,0.95,3.1,4.55)}
        s.chimney(s.w*0.42,2.2,6.4,7.9,1,width:0.7,brick:0x9e503d)
        // A glazed lean-to runs along the garden.
        let g=h.shell(3.7,wide,1.6);SouthernRoad.lean(g,0,g.w,0,1.6,2.35,3.0,white,slate)
        g.f.box(g.w/2,0,g.w,0.12,-0.6,0.6,red);g.f.box(g.w/2,0,g.w,0.12,2.15,2.4,joinery)
        g.casement(1.3,2.3,0.6,2.15,3,1,1,joinery);g.casement(g.w-1.4,2.5,0.6,2.15,3,1,1,joinery);g.door(3.05,0.85,2.12,joinery,joinery,glazed:0.4,light:false,room:.home)
        let l=h.shell(0,3.7);Priestend.range(l,4.0,5.3,4.2,white,slate);sash(l,2.6,0.8,2.95,3.8)
        l.chimney(1.3,2.0,4.9,6.5,1,width:0.7,brick:0x9e503d)
        let k=h.shell(0,3.7,1.2);SouthernRoad.lean(k,0,3.7,0,1.2,2.2,2.75,white,slate);k.f.panel(1.85,0.002,3.7,-0.6,2.2,white)
        k.casement(1.4,1.3,1.1,1.95,2,1,1,joinery);k.door(3.0,0.8,2.0,joinery,joinery,glazed:1.1,light:false,room:.home)
        let road=h.right(wide,0,4.4);sash(road,2.2,0.85,3.1,4.2)
        let back=h.back(0,wide,-4.4);for x in [1.5,4.6] {sash(back,x,0.9,3.1,4.2);sash(back,x,0.9,0.95,2.0)}
        h.done()
    }
    static func boardedGarage(_ w:World) {
        let h=House(w,garage,P(136.2,-227.7),P(132.9,-230.5)), s=h.shell(0,h.p.width), board=0xddd6bd
        Priestend.wing(s,2.35,3.75,5.9,board,slate,boards:black)
        BellLaneFronts.boarded(s,0.1,s.w-0.1,2.45,2.6)
        s.f.box(s.w/2,0.02,2.7,0.06,-0.4,2.15,black);s.f.panel(s.w/2,0.06,2.5,-0.3,2.05,0x34363a)
        for i in 1..<5 {s.f.box(s.w/2,0.065,2.5,0.012,0.42*Double(i),0.42*Double(i)+0.02,black)}
        for x in [0.05,s.w-0.05] {s.f.box(x,0.02,0.12,0.06,-0.5,2.4,black)}
        h.done()
    }

    // MARK: Friday Court to the takeaway

    static func salonAndTwentyNine(_ w:World) {
        let h=House(w,salon,P(138.7,-108.2),P(138.7,-123.2)), s=h.shell(0,15), f=s.f, party=9.8, dark=0x6b7074
        Priestend.range(s,5.4,7.5,8,white,slate);f.panel(party/2,0.004,party,-0.7,5.38,cream)
        for x in [3.7,7.75] {sash(s,x,1.0,3.75,5.05)}
        // The salon's grey front, with a pier between its two windows.
        f.box(4.95,0.04,9.0,0.1,-0.6,2.75,dark)
        s.fascia(0.45,9.45,2.65,3.2,dark,"MAZE HAIR",0xe8c3bb,font:"HelveticaNeue",size:0.5,cornice:dark,at:4.6)
        s.door(1.25,0.95,2.35,dark,dark,glazed:0.45,light:false,z:0.07)
        s.display(2.1,5.0,0.5,2.5,3,dark,.salon,z:0.07);s.display(5.6,9.2,0.5,2.5,3,dark,.salon,z:0.07)
        s.hanging(5.3,3.45,0.5,0.6,dark,["MAZE"],0xe8c3bb,reach:0.12,font:"HelveticaNeue",scroll:false)
        // No. 29, with one tall and one narrow sash upstairs.
        sash(s,party+1.85,1.05,3.6,5.05,3,2,buff,sill:joinery);sash(s,party+4.45,0.8,3.6,5.05,2,2,buff,sill:joinery)
        s.casement(party+1.95,1.6,0.8,2.35,3,1,2,buff,sill:joinery)
        s.door(party+4.4,0.88,2.4,sage,joinery,light:false,step:0.17,room:.home)
        s.pipe(party,0,5.2);s.pipe(0.12,0,5.2);s.plinth(0.18,0xbdb5a6)
        s.chimney(party+0.1,4.0,6.7,8.5,2,width:0.95,brick:0x9e503d)
        // The back, towards the parking.
        let b=h.back(0,15,-8);for x in [2.0,5.2,8.4,12.6] {sash(b,x,0.95,3.6,4.9);if x != 5.2 {b.casement(x,1.2,0.95,2.1,2,1,1,joinery)}}
        b.door(5.2,0.9,2.1,dark,joinery,light:false,room:.home)
        h.done()
    }
    /// Three white cottages under one old clay roof.
    static func whiteCottages(_ w:World) {
        let h=House(w,cottages,P(138.7,-123.2),P(137.6,-132.2)), s=h.shell(0,h.p.width)
        Priestend.range(s,4.65,6.75,7.8,white,clay)
        for (d,x,wide,tint) in [(0.75,2.15,0.95,black),(4.2,5.6,0.95,black),(7.35,8.4,0.75,black)] {
            sash(s,x,wide,0.85,2.0,2,2,black,sill:white)
            s.door(d,0.82,2.05,tint,black,glazed:d<1 ? nil:1.0,light:false,room:.home);s.f.box(d,0.05,1.0,0.03,2.12,2.22,white)
        }
        for x in [1.45,5.6,8.0] {sash(s,x,0.95,3.15,4.2,2,2,black,sill:white)}
        s.f.box(s.w/2,0.02,s.w,0.05,-0.7,0.36,black);s.pipe(s.w-0.1,0,4.5)
        s.chimney(s.w-1.2,3.9,6.0,7.8,2,width:0.95,brick:0x9e503d)
        let b=h.back(0,s.w,-7.8);for x in [1.5,4.5,7.5] {sash(b,x,0.9,3.15,4.2);sash(b,x,0.9,0.9,2.0)}
        h.done()
    }

    // MARK: Friday Court

    static let brown=RooksLane.brown
    static var look:RooksLane.Look {var k=RooksLane.Look();k.tile=0x774736;return k}
    /// One brick house: a boarded gablet over a window, and a door under a tiled hood.
    static func house(_ flip:Bool,_ width:Double=4.2)->[RooksLane.Item] {
        let q={(x:Double)->Double in flip ? width-x:x}
        return [.dormer(q(1.05),brown,brown),.down(q(1.05),1.0),.up(q(2.95),0.95),.door(q(3.45),0x33231d),flip ? .hood(0,1.75):.hood(width-1.75,width)]
    }
    static func northRange(_ w:World) {
        let r=courtNorth
        RooksLane.terrace(w,1038748896,r,[5.5,9.8,14.0],0,7.4,4.75,7.5,look,[house(false,4.3),house(true)])
        RooksLane.terrace(w,1038748895,r,[14.0,18.3],-1.15,7.4,4.45,6.9,look,[house(true,4.3)])
    }
    static func westRange(_ w:World) {
        let r=courtWest
        RooksLane.terrace(w,1038748890,r,[0,4.1],-1.6,7.5,4.45,6.9,look,[house(false,4.1)])
        RooksLane.terrace(w,1038748892,r,[4.1,8.3,12.5],0,7.5,4.75,7.5,look,[house(false),house(true)])
    }
    /// The white gable in the corner of the court, with a boarded oriel.
    static func whiteGable(_ w:World) {
        let id=1038748893, h=House(w,id,P(101.95,-99),P(101.95,-107.4)), s=h.shell(0,8.4), top=0xeee9df
        var k=look;k.upper=top
        Priestend.wing(s,4.9,8.4,9.75,red,k.tile,boards:brown,top:top,over:0.22)
        s.f.panel(4.2,0.005,8.4,2.62,4.9,top)
        s.f.box(4.2,0.02,8.4,0.05,2.44,2.62,RooksLane.dark)
        RooksLane.fill(s,0,4.85,k,[.oriel(3.6,brown),.down(3.5,1.5),.down(6.7,0.8)])
        for q in [-0.45,0.45] {s.f.rod(s.f.pos(3.6+q,0.03,2.75),s.f.pos(3.6+q,0.28,3.15),0.05,brown,4)}
        s.casement(6.7,0.7,3.35,4.45,1,1,1,joinery);NorthStreet.arch(s,6.7,0.7,4.45,RooksLane.dark)
        let b=h.back(0,8.4,-9.75);for x in [2.4,6.0] {b.casement(x,1.2,3.3,4.45,2,1,1,joinery);b.casement(x,1.2,0.95,2.05,2,1,1,joinery)}
        h.done()
        // The rooms behind join it to the north range.
        let c=RooksLane.block(w,id,courtNorth,0,5.5,0,10,4.9,7.7,k)
        RooksLane.fill(c,0,4.9,k,[.up(4.65,0.8),.down(4.65,0.8)]);c.done()
        RooksLane.rear(w,id,courtNorth,[0,5.5],-10,4.9,k)
    }

    // MARK: Ground, walls and fences

    /// Close boards between posts, with trellis along the top.
    static func fence(_ w:World,_ line:[P],_ high:Double,_ tint:Int,trellis:Bool) {
        for (a,b) in zip(line,line.dropFirst()) {
            let count=max(1,Int((distance(a,b)/1.9).rounded()));w.barrier(a,b,0.08)
            for i in 0..<count {
                let p=a+(b-a)*(Double(i)/Double(count)), q=a+(b-a)*(Double(i+1)/Double(count)), l=distance(p,q)
                w.parkMesh((p+q)/2,q-p) {f in
                    f.box(0,0,l,0.05,-0.3,high,tint);f.box(-l/2,0,0.11,0.12,-0.3,high+0.08+(trellis ? 0.32:0),tint)
                    for x in stride(from:-l/2+0.14,to:l/2,by:0.28) {f.box(x,0.03,0.02,0.025,0,high-0.02,0x4a3a30)}
                    if trellis {
                        f.box(0,0,l,0.05,high+0.27,high+0.32,tint)
                        for x in stride(from:-l/2+0.16,to:l/2,by:0.16) {f.box(x,0,0.025,0.03,high,high+0.28,tint)}
                        f.box(0,0,l,0.03,high+0.12,high+0.15,tint)
                    }
                }
            }
        }
    }
    static func ground(_ w:World) {
        let r=ridge
        // No. 42 has a low brick wall with an iron gate.
        Priestend.rubbleWall(w,[r.at(1.0,1.75),r.at(6.7,1.8)],0.75,red,cap:0x8a4a38);Priestend.rubbleWall(w,[r.at(7.7,1.8),r.at(10.3,1.9)],0.75,red,cap:0x8a4a38)
        LocalStreets.pave(w,[r.at(6.8,0.5),r.at(6.8,1.9),r.at(7.6,1.9),r.at(7.6,0.5)],0.07,0xaba18e,.stone,market:false)
        // No. 43: clipped yew behind posts and rails, with a gate to the green door.
        let s=Shell(w,bend,r.at(10.5,0.5),r.at(18.3,0.5),rise:0)
        for (x0,x1) in [(0.1,2.65),(3.85,7.6)] {
            BellLaneFronts.hedge(s,x0,x1,1.3,0.7,1.25)
            for x in stride(from:x0,through:x1,by:(x1-x0)/2) {s.f.box(x,1.95,0.1,0.1,-0.3,0.95,0x7a6a55)}
            for y in [0.35,0.72] {s.f.box((x0+x1)/2,1.95,x1-x0,0.05,y,y+0.1,0x7a6a55)}
        }
        s.done()
        LocalStreets.pave(w,[r.at(13.3,0.5),r.at(13.3,2.4),r.at(14.2,2.4),r.at(14.2,0.5)],0.07,0xaba18e,.stone,market:false)
        // Fences in front of Nos 44 and 45, with a gap at the pale green door.
        fence(w,[r.at(18.5,2.5),r.at(22.1,3.0)],1.25,0x8a7f6f,trellis:false)
        fence(w,[r.at(22.1,3.0),r.at(25.0,3.45)],1.15,0x5c4033,trellis:true);fence(w,[r.at(26.1,3.6),r.at(28.6,3.7),r.at(30.3,2.7),r.at(30.9,0.7)],1.15,0x5c4033,trellis:true)
        LocalStreets.pave(w,[r.at(25.05,0.5),r.at(25.05,3.6),r.at(26.05,3.7),r.at(26.05,0.5)],0.07,0x98675a,.setts,market:false)
        // Friday Court: block paving from the street to the houses.
        let court=[[P(103.3,-106.4),P(103.3,-93.0),P(129.0,-92.6),P(130.0,-107.6)],[P(117.0,-106.4),P(130.0,-107.6),P(130.0,-118.4),P(117.0,-118.4)],[P(130.0,-107.6),P(129.5,-102.6),P(139.0,-102.6),P(139.0,-107.6)]]
        for q in court {LocalStreets.pave(w,q,0.16,0x98675a,.setts,market:false);Areas.cover(q)}
        Priestend.rubbleWall(w,[P(107.5,-92.0),P(127.2,-91.7)],1.7,red,cap:0x8a4a38)
        Priestend.rubbleWall(w,[P(130.9,-102.0),P(126.6,-101.8),P(126.6,-92.0)],1.6,red,cap:0x8a4a38)
        // Clipped hedges in front of the two ranges.
        let n=Shell(w,1038748896,P(104.6,-106.6),P(116.4,-106.6),rise:0)
        for (x0,x1) in [(0.1,2.0),(6.2,7.8)] {BellLaneFronts.hedge(n,x0,x1,0.5,0.7,0.95)};n.done()
        let e=Shell(w,1038748892,P(101.7,-90.7),P(101.7,-98.8),rise:0)
        for (x0,x1) in [(0.2,1.8),(6.0,7.8)] {BellLaneFronts.hedge(e,x0,x1,0.6,0.7,0.95)};e.done()
    }
}
