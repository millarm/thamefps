import Foundation
import simd

/// The Bishop's Palace and two brick neighbours on Moorend Lane, and No. 41
/// Aylesbury Road. Openings, materials and colours are read by eye from
/// photographs, and plans from aerial views. See notes/MoorendLane.md.
///
/// Distances are metres in the frame of one front: x from its left end as seen
/// from outside, z towards the viewer.
enum MoorendLane {
    typealias House=BellLaneFronts.House
    static let white=0xeee9df, joinery=0xf3f1ec, black=0x26262a, lead=0x3a3633, red=0xa65a3f, stone=0xb3a998
    static let tiles=0x774736, moss=0x704739, brown=0x554847, slate=0x4e5056, wood=0x55331f
    static let palace=9000000191, fourteen=9000000144, store=9317841973, pair=9317921961, redCow=9315781271, redCowWing=9800000074, shed=9800000191
    static let lane=RooksLane.Row(P(154.15,-264.75),P(167.29,-274.58)), drive=RooksLane.Row(P(177.1,-262.4),P(174.75,-254.35))
    static let road=RooksLane.Row(P(-19.69,-606.03),P(-14.82,-620.34))

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case palace:bishopsPalace(w)
        case fourteen:numberFourteen(w)
        case pair:sixteenAndEighteen(w)
        case redCow:redCowBarn(w)
        case shed:boardedStore(w)
        case store,redCowWing:break   // Drawn with the garage of No. 14 and with No. 41.
        default:return false
        }
        return true
    }
    /// The generated doors and paths belong to the old fronts.
    static func clear(_ fronts:inout [Int:Home]) {
        for id in [fourteen,pair] {
            guard let h=fronts[id] else {continue}
            fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
        }
    }
    /// The survey missed the wings behind the palace and had turned No. 14.
    static func fit(_ survey:inout Survey) {
        let plans:[(Int,[P])]=[
            (palace,[(0,-15.4),(0,0),(15.9,0),(15.9,-10.3),(10.3,-10.3),(10.3,-6.4),(5,-6.4),(5,-15.4)].map{lane.at($0.0,$0.1)}),
            (fourteen,[(-3.5,-6),(-3.5,0.9),(8.4,0.9),(8.4,-8.2),(0,-8.2),(0,-6)].map{drive.at($0.0,$0.1)}),
            (redCow,[(0,-5.6),(0,0),(15.1,0),(15.1,-8.6),(10.6,-9.5),(4.5,-9.5),(4.5,-5.6)].map{road.at($0.0,$0.1)}),
            (shed,road.box(18.2,24.4,-4.6,-1.2))]
        for (id,p) in plans {
            if let i=survey.buildings.firstIndex(where:{$0.id==id}) {
                let b=survey.buildings[i];survey.buildings[i]=Building(id:id,name:b.name,points:p,height:b.height)
            } else {survey.buildings.append(Building(id:id,name:"",points:p,height:3.2))}
        }
    }

    // MARK: The Bishop's Palace

    static func leaded(_ s:Shell,_ x:Double,_ lights:Int,_ low:Double,_ high:Double,z:Double=0.02) {
        s.casement(x,0.52*Double(lights),low,high,lights,2,3,lead,z:z,sill:0x7a4a38)
    }
    static func bishopsPalace(_ w:World) {
        let h=House(w,palace,lane.at(0,0),lane.at(15.9,0)), oak=Priestend.oak, eave=4.4
        // The range along the lane. The upper floor stands out over the left half.
        let s=h.shell(0,15.9);Priestend.range(s,eave,7.85,6.4,white,tiles,left:0.6,ridge:0.44)
        s.f.box(3.3,0.15,6.6,0.3,2.4,eave-0.15,white);s.f.box(3.3,0.17,6.6,0.36,2.28,2.44,oak)
        Priestend.timbers(s,0,6.6,2.44,eave-0.15,rails:[],gap:1.32,z:0.345)
        for i in 0..<10 {s.f.box(0.35+Double(i)*0.66,0.2,0.1,0.34,2.18,2.3,oak)}
        s.gable(1.0,5.0,eave,6.75,2.6,tiles,white,boards:oak,z:0.3,over:0.22);s.casement(3.0,0.9,4.75,5.5,2,2,2,lead,z:0.33)
        Priestend.timbers(s,1.05,4.95,eave,eave+0.02,6.7,rails:[],gap:1.3,z:0.33)
        leaded(s,1.75,3,2.95,3.9,z:0.36);leaded(s,5.0,2,2.95,3.9,z:0.36);leaded(s,9.9,2,2.95,3.95);leaded(s,13.3,3,2.95,3.95)
        leaded(s,2.0,3,0.95,1.95);leaded(s,5.0,2,0.95,1.95);leaded(s,10.4,3,0.95,1.95);leaded(s,13.7,2,0.95,1.95)
        s.f.box(s.w/2,0.03,s.w,0.1,-0.7,0.45,stone)
        // A tiled porch over a plank door.
        s.f.panel(7.75,0.02,1.0,0,2.05,oak);for i in 0..<5 {s.f.box(7.35+Double(i)*0.2,0.035,0.02,0.02,0.02,2.0,0x1f1b19)}
        s.gable(6.75,8.75,2.25,3.35,0.02,tiles,white,boards:oak,z:1.3,over:0.12)
        for x in [6.82,8.68] {
            s.f.box(x,0.65,0.12,1.3,2.13,2.27,oak);s.f.box(x,1.24,0.13,0.13,-0.4,2.2,oak);s.f.box(x,0.65,0.1,1.2,-0.4,0.75,stone)
        }
        s.f.box(7.75,1.26,1.9,0.12,2.15,2.3,oak);s.pipe(9.0,0,eave-0.1);s.pipe(15.75,0,eave-0.1)

        // The two ends of that range.
        let west=h.left(0,0,6.4), east=h.right(15.9,0,10.3)
        Priestend.timbers(west,0,6.4,2.4,eave,rails:[],gap:1.6);leaded(west,3.3,2,2.95,3.9);leaded(west,3.6,2,0.95,1.9)
        s.face([s.at(15.92,0,eave),s.at(15.92,6.4,eave),s.at(15.92,2.8,7.85)],white,v(s.u,0))
        Priestend.timbers(east,0,5.6,2.4,eave,rails:[],gap:1.4);leaded(east,2.6,2,2.95,3.9);leaded(east,2.6,2,0.95,1.95);leaded(east,8.0,2,0.95,1.95)
        for (p,q) in [(P(0,eave),P(2.8,7.8)),(P(6.3,eave),P(2.8,7.8))] {east.board(p,q,0.1,0.22,0.06,oak,below:true)}

        // The garden wing on the right ends in a tall plain gable.
        let a=h.back(10.3,15.9,-10.3);Priestend.wing(a,4.2,7.7,7.4,white,tiles,boards:oak,over:0.15)
        leaded(a,3.4,3,3.0,3.95);leaded(a,3.0,5,0.95,1.85);a.f.box(2.8,0.04,5.6,0.1,2.28,2.4,white)
        // The older wing on the left steps down to a stone-footed end.
        let b=h.back(0,5,-12.4);Priestend.wing(b,3.95,6.9,7.5,white,tiles,boards:oak,over:0.1)
        let c=h.back(0.1,4.5,-15.4);Priestend.wing(c,3.3,6.0,3.6,white,tiles,boards:oak,over:0.15)
        c.f.box(2.2,0.02,4.4,0.08,-0.7,1.0,stone);leaded(c,2.2,2,1.1,2.0)
        // The timbered wall between them, and the sides of the yard.
        let yard=h.back(5,10.3,-6.4);Priestend.timbers(yard,0,5.3,2.4,eave,rails:[],gap:1.06)
        leaded(yard,1.4,3,2.95,3.85);leaded(yard,4.2,2,2.95,3.85);leaded(yard,1.4,3,0.95,1.9);yard.door(3.9,0.85,2.0,black,oak,light:false,room:.home)
        let inner=h.right(5,-6.4,9);for x in [1.6,4.0] {leaded(inner,x,2,2.75,3.6)};leaded(inner,1.6,2,0.95,1.9);inner.door(4.2,0.85,2.0,joinery,joinery,light:false,room:.home)
        let far=h.left(0,-6.4,9);for x in [2.4,6.6] {leaded(far,x,2,0.95,1.9)}
        for (x,d,low,high,n,wide) in [(6.6,3.1,6.8,10.0,3,1.35),(1.1,6.0,5.5,9.7,2,0.9),(11.6,7.6,5.5,9.4,2,0.95)] {s.chimney(x,d,low,high,n,width:wide,brick:0xa56145)}
        h.done()
    }

    // MARK: No. 14, and Nos 16 and 18

    static func numberFourteen(_ w:World) {
        let h=House(w,fourteen,drive.at(0,0),drive.at(8.4,0)), s=h.shell(0,8.4)
        Priestend.range(s,4.9,7.5,8.2,red,brown);s.f.box(4.2,0.22,8.6,0.05,4.62,4.8,joinery)
        s.casement(1.35,1.3,3.3,4.55,2,1,1,wood);s.casement(3.95,1.2,3.3,4.55,2,1,1,wood)
        // Roof lights over the two bedrooms.
        for x in [2.6,4.6] {
            func p(_ x:Double,_ d:Double)->V {s.at(x,d,4.9+2.6*d/4.1+0.07)}
            s.face([p(x-0.6,1.7),p(x+0.6,1.7),p(x+0.6,2.7),p(x-0.6,2.7)],0x344451,V(0,1,0));s.f.rod(p(x-0.6,1.7),p(x+0.6,1.7),0.04,lead,4);s.f.rod(p(x-0.6,2.7),p(x+0.6,2.7),0.04,lead,4)
        }
        // The gable on the right stands forward.
        let g=h.shell(5.2,8.4,0.9);Priestend.wing(g,4.9,6.5,3.6,red,brown,boards:joinery,over:0.25)
        g.casement(1.6,2.3,3.2,4.5,2,1,1,wood);g.casement(1.6,2.3,0.7,2.05,2,1,1,wood)
        // One tiled slope covers the garage and carries on over the door.
        let k=h.shell(-3.5,0,0.9), up=V(0,1,0);k.walls(2.35,6.9,red)
        for x in [0.0,3.5] {k.face([k.at(x,0,2.35),k.at(x,6.9,2.35),k.at(x,3.4,4.75)],red,v(k.u*(x==0 ? -1:1),0))}
        k.face([k.at(-0.12,-0.25,2.2),k.at(3.5,-0.25,2.2),k.at(3.5,3.4,4.78),k.at(-0.12,3.4,4.78)],brown,up)
        k.face([k.at(-0.12,7.1,2.2),k.at(3.5,7.1,2.2),k.at(3.5,3.4,4.78),k.at(-0.12,3.4,4.78)],brown,up)
        k.face([k.at(3.5,-0.25,2.2),k.at(8.7,-0.25,2.2),k.at(8.7,0.9,3.02),k.at(3.5,0.9,3.02)],brown,up)
        k.face([k.at(3.5,-0.25,2.18),k.at(8.7,-0.25,2.18),k.at(8.7,0.9,2.18),k.at(3.5,0.9,2.18)],joinery,-up)
        k.f.box(4.3,0.26,8.8,0.05,2.05,2.22,joinery)
        k.f.box(1.75,0.02,2.6,0.06,-0.4,2.1,joinery);k.f.panel(1.75,0.055,2.42,0.02,2.03,0xb9c4a6);for i in 1..<7 {k.f.box(1.75,0.06,2.4,0.012,0.28*Double(i),0.28*Double(i)+0.015,0x9ba78a)}
        k.f.box(3.5,-0.2,0.35,0.5,-0.5,2.1,red)
        s.casement(1.25,1.35,1.05,2.0,2,1,1,wood);s.door(3.45,0.95,2.05,wood,wood,glazed:0.35,light:false,room:.home);s.casement(2.55,0.55,0.1,2.05,1,1,2,wood)
        for x in [0.4,1.1,2.6] {s.f.rod(s.f.pos(x,0.45,-0.1),s.f.pos(x,0.45,0.32),0.17,0xa65440,8);s.leaves([(x,0.45,0.45)],0.24,22,[0x4c6b35,0xb8484a,0x5d7d3e])}
        s.leaves(BellLaneFronts.spots(18){i in (5.05+0.12*sin(i*2),0.95,0.3+i*0.13)},0.26,18,[0x4c6b35,0x5d7a36,0x3d5a2c])
        // The garden side and the end by No. 12.
        let b=h.back(0,8.4,-8.2);for x in [2.0,6.2] {b.casement(x,1.9,3.3,4.5,2,1,1,wood)};b.casement(2.2,2.4,0.1,2.05,3,1,1,wood);b.casement(6.2,2.0,0.9,2.05,2,1,1,wood)
        let e=h.right(8.4,0,8.2);e.casement(5.6,0.7,3.4,4.4,1,1,1,wood);h.shell(0,8.4).chimney(3.4,4.4,6.9,8.1,1,width:0.7,brick:red)
        h.done()
    }
    /// A brick pair. No. 18, on the right, has a white porch on brackets.
    static func sixteenAndEighteen(_ w:World) {
        let a=P(193.28,-276.21), b=P(185.41,-267.94), h=House(w,pair,a,b), W=h.p.width, s=h.shell(0,W), grey=0x3c4046
        Priestend.range(s,5.05,7.0,7.0,0xa05039,brown)
        for (k,frame) in [(0,grey),(1,joinery)] {
            let q={(x:Double)->Double in k==0 ? x:W-x}
            s.casement(q(3.6),1.8,3.45,4.6,2,1,1,frame);s.casement(q(1.0),0.85,3.45,4.6,1,1,2,frame);s.casement(q(3.6),1.8,0.85,2.05,2,1,1,frame)
            s.door(q(1.0),0.88,2.05,k==0 ? grey:joinery,frame,glazed:k==0 ? 1.2:nil,light:false,step:0.1,room:.home)
        }
        s.gable(W-1.9,W-0.1,2.3,2.95,0.02,brown,joinery,boards:joinery,z:0.75,over:0.05);s.f.box(W-1.0,0.4,1.7,0.8,2.2,2.32,joinery)
        for x in [W-1.75,W-0.25] {s.f.rod(s.f.pos(x,0.05,1.6),s.f.pos(x,0.65,2.2),0.045,joinery,4)}
        s.f.box(W/2,0.2,W+0.2,0.05,4.78,4.95,joinery);s.pipe(W/2,0,4.9);s.leaves(BellLaneFronts.spots(12){i in (W-2.2+0.2*sin(i),0.06,0.4+i*0.22)},0.24,16,[0x4c6b35,0x5d7a36])
        let r=h.back(0,W,-7.0);for x in [1.6,4.2,W-4.2,W-1.6] {r.casement(x,1.2,3.45,4.6,2,1,1,joinery);r.casement(x,1.6,0.9,2.05,2,1,1,joinery)}
        // Solar panels on the garden slope of No. 18.
        let y={(d:Double)->Double in 5.05+1.95*(7.0-d)/3.5+0.1}
        for i in 0..<4 {let x=W-1.0-Double(i)*1.05;s.face([s.at(x-0.98,6.0,y(6.0)),s.at(x,6.0,y(6.0)),s.at(x,4.4,y(4.4)),s.at(x-0.98,4.4,y(4.4))],0x20242c,V(0,1,0))}
        h.done()
    }

    // MARK: No. 41 Aylesbury Road

    /// Red Cow Barn: a low white cottage and a taller brick house in one row.
    static func redCowBarn(_ w:World) {
        let h=House(w,redCow,road.at(0,0),road.at(15.1,0)), deep=5.6, brick=0xc18765, join=6.7
        let a=h.shell(0,join);Priestend.range(a,3.2,5.75,deep,white,moss)
        // A flat-topped dormer with three lights, and one window below.
        a.f.box(3.5,-0.75,2.1,1.5,3.15,4.45,black);a.f.box(3.5,-0.7,2.35,1.75,4.45,4.57,0x3a3c40)
        a.casement(3.5,1.8,3.35,4.35,3,1,2,joinery,z:0.03);a.casement(3.4,1.7,0.95,2.05,3,1,2,joinery)
        a.chimney(0.5,2.8,5.1,6.9,1,width:0.75,brick:0x9e503d);a.chimney(join-0.6,2.8,5.2,6.9,1,width:0.75,brick:0x9e503d)
        let b=h.shell(join,15.1), W=b.w;Priestend.range(b,4.95,5.9,deep,brick,moss)
        b.f.box(W/2,0.12,W+0.1,0.24,4.78,5.05,black);b.f.box(W/2,0.02,W,0.05,-0.7,0.55,0x9a958a)
        for x in [2.1,6.0] {shuttered(b,x,1.25,3.15,4.35)}
        shuttered(b,6.0,2.1,0.85,2.2);b.pipe(0.12,0,4.7)
        let end=h.right(15.1,0,deep);end.casement(2.8,1.1,3.2,4.3,2,1,1,joinery)

        // The garden side: a tall brick gable between two lean-tos.
        let r=h.back(0,15.1,-deep), g=h.back(4.5,10.6,-9.5), olive=0xa0935c
        r.f.panel(3.0,0.004,5.9,2.0,4.9,olive);r.casement(2.4,1.7,3.65,4.6,3,1,2,joinery)
        SouthernRoad.lean(r,0,4.5,0,-3.0,3.4,2.25,red,brown)
        Priestend.wing(g,3.0,6.5,6.7,red,moss,boards:red,over:0.1)
        g.casement(3.05,3.9,0.08,2.15,4,1,1,joinery,sill:0x9a958a);g.casement(3.05,1.9,2.9,5.0,2,1,1,joinery);g.f.rod(g.f.pos(1.7,0.18,3.95),g.f.pos(4.4,0.18,3.95),0.03,0xa9afb6,5)
        let l=h.back(10.6,15.1,-deep-3.0);l.casement(2.3,2.4,1.1,2.0,4,1,1,joinery)
        r.f.box(12.6,0.35,1.9,0.7,0.8,2.1,joinery);r.f.panel(12.6,0.71,1.7,1.0,1.95,0x344451);r.f.box(12.6,0.4,2.1,0.95,2.1,2.25,0x6d7276)
        for x in [-0.6,0,0.6] {r.f.box(12.6+x,0.72,0.06,0.04,0.95,2.0,joinery)}
        r.f.box(12.6,-0.75,2.0,1.5,3.15,4.4,black);r.casement(12.6,1.8,3.3,4.3,3,1,2,joinery,z:0.02)
        h.done()
    }
    static func shuttered(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double) {
        s.casement(x,width,low,high,width>1.6 ? 3:2,2,3,joinery)
        // A thin rail over the window stands for its shutters.
        s.f.box(x,0.05,width+0.16,0.03,high,high+0.09,0x985a43)
    }
    /// A grey boarded store north of the house, beside the road.
    static func boardedStore(_ w:World) {
        let h=House(w,shed,road.at(18.2,-1.2),road.at(24.4,-1.2)), s=h.shell(0,6.2), board=0xcfcabb
        Priestend.range(s,2.25,3.5,3.4,board,slate)
        for y in stride(from:0.2,to:2.2,by:0.19) {s.f.box(3.1,0.01,6.2,0.025,y,y+0.02,0xa8a394)}
        for x in [0.05,6.15] {s.f.box(x,0.015,0.12,0.05,-0.5,2.2,board)}
        h.done()
    }
    static func ground(_ w:World) {
        // Pale shingle in front of No. 14.
        let q=[drive.at(-3.4,0.9),drive.at(4.9,0.9),drive.at(4.6,6.6),drive.at(-3.2,6.6)]
        LocalStreets.pave(w,q,0.06,0xd3c2a3,.stone,market:false);Areas.cover(q)
        // Low boards join Red Cow Barn to its store.
        let a=road.at(15.2,-0.2), b=road.at(18.1,-1.0), l=distance(a,b);w.barrier(a,b,0.08)
        w.parkMesh((a+b)/2,b-a) {f in
            for i in 0..<7 {f.box(0,0,l,0.04,0.02+Double(i)*0.19,0.18+Double(i)*0.19,0xcfcabb)}
            for x in [-l/2,0,l/2] {f.box(x,-0.05,0.1,0.1,-0.3,1.38,0xcfcabb)}
        }
    }
}
