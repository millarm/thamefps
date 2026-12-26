import Foundation
import simd

/// Wellington Street from the North Street end to Wentworth Road, No. 19 behind
/// its garden, and the takeaway, garages and yard beside Gas Alley. Openings,
/// materials and colours are read by eye from sale photographs, and roofs from
/// the aerial view. The notes say what is seen and what is inferred.
///
/// Distances are metres. Fronts use the frame of `RooksLane.Row`: x from the
/// left end as seen from the street, z towards the street.
enum WellingtonStreet {
    typealias Row=RooksLane.Row
    typealias Look=RooksLane.Look
    static let red=0xa65a3f, orange=0xad5941, old=0x9e503d, plum=0x8a4a38, flint=0x8b8579, stone=0xb5945f
    static let white=0xeeeae0, cream=0xe3dac4, ivory=0xeee9df, black=0x26272a, frame=0x4f5c68, tar=0x505054
    static let moss=0x554847, slate=0x494850, clay=0x854d3d, rust=0x704739

    static let upper=Wellington.first+1
    static let backs=9000001046, charter=9000001040, charterAnnexe=9800000064, nineteen=202840402, cottages=9000001006, slab=9000001014
    static let corner=9321952908, cornerGarage=9322007895
    static let southRange=9000001034, timbered=9322358003, alleyHouse=9000000791, yardBlock=9320262946, whiteEnd=9000000652
    static let takeaway=9000000789, endGarage=9000000788, garages=9800000201, workshop=9800000202

    // MARK: Outlines

    static let street=Row(P(266.87,65.33),P(285.07,81.63))
    static let yard=Row(P(431.0,184.4),P(419.3,210.4))
    static let shedRow=Row(P(436.0,207.9),P(432.3,219.4))
    /// The takeaway narrows to a point at the street.
    static let shop=[P(439.3,184.0),P(441.9,183.6),P(445.0,191.7),P(445.0,197.0),P(441.8,207.4),P(436.4,203.4),P(430.9,203.0),P(431.6,199.6)]

    static func fit(_ survey:inout Survey) {
        // The five cottages stand about 1.6 m further along and 1.4 m further back.
        let outlines:[(Int,[P],Double)]=[
            (cottages,street.box(0,24.4,-8.4,0),4.7),(takeaway,shop,3.1),
            (garages,yard.box(0,28.4,0,5.2),2.3),(workshop,shedRow.box(0,12.1,-2.8,2.7),2.7)]
        for (id,p,high) in outlines {
            if let i=survey.buildings.firstIndex(where:{$0.id==id}) {
                survey.buildings[i]=Building(id:id,name:survey.buildings[i].name,points:p,height:high)
            } else {survey.buildings.append(Building(id:id,name:"",points:p,height:high))}
        }
        // The lidar's round tree over Gas Alley stands in the garden beside it.
        if let i=survey.trees.firstIndex(where:{distance(P($0.x,$0.y),P(445.89,214.3))<0.6}) {
            let t=survey.trees[i];survey.trees[i]=V(448.6,214.9,t.z);survey.radii[i]=1.5;survey.crowns[i]=[]
        }
    }
    static func clear(_ fronts:inout [Int:Home]) {
        for id in [backs,charter,nineteen,cottages,slab,corner,takeaway,southRange,timbered,alleyHouse,yardBlock] {
            guard let h=fronts[id] else {continue}
            fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
        }
    }
    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case upper:thirteen(w)
        case backs:rubbleRow(w)
        case charter:charterHouse(w)
        case charterAnnexe:break               // The survey's upper part of Charter House.
        case nineteen:barnHouse(w)
        case cottages:five(w)
        case slab:clad(w)
        case corner:wentworth(w)
        case cornerGarage:doubleGarage(w)
        case southRange:brickRange(w)
        case timbered:halfTimber(w)
        case alleyHouse:alleyBrick(w)
        case yardBlock:brownBlock(w,b.points)
        case takeaway:shopfront(w,b.points)
        case garages:lockups(w)
        case endGarage:endUnit(w)
        case workshop:lit(RooksLane.block(w,workshop,shedRow,0,12.1,2.7,5.5,2.6,4.3,Look(wall:old,tile:0x605f5e,boards:black)), openings:[1.8,4.6,7.4,10.2])
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// A painted or brick patch of wall between two heights.
    static func patch(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ tint:Int,z:Double=0.008) {s.f.panel((x0+x1)/2,z,x1-x0,low,high,tint)}
    /// Weatherboards, with a shadow under each.
    static func boards(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ tint:Int,_ step:Double=0.2) {
        s.f.box((x0+x1)/2,0.02,x1-x0,0.05,low,high,tint)
        for y in stride(from:low+step,to:high-0.05,by:step) {patch(s,x0,x1,y,y+0.018,s.shade(tint,0.7),z:0.048)}
    }
    /// A white painted brick surround whose sides step in and out.
    static func toothed(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ tint:Int) {
        var y=low, long=false
        while y<high {
            let k=long ? 0.24:0.14
            for d in [-1.0,1] {s.f.box(x+d*(width/2+k/2),0.01,k,0.05,y,min(high,y+0.15),tint)}
            y+=0.15;long.toggle()
        }
        for k in -4...4 {let t=Double(k)/4;s.f.box(x+t*(width/2+0.09),0.015,(width+0.36)/9,0.06,high-0.05*t*t,high+0.24-0.05*t*t,tint)}
    }
    static func ends(_ w:World,_ id:Int,_ a:P,_ b:P,_ level:Shell,_ paint:(Shell)->Void) {
        let s=Shell(w,id,a,b);s.m.offset=level.base;paint(s);s.done();level.m.offset=level.base
    }

    // MARK: Nos 13 to 17, the taller end of the terrace

    static func thirteen(_ w:World) {
        let r=Wellington.rows[1], a=r.edge(r.start), b=r.edge(r.end), s=Shell(w,upper,a,b,rise:0.12), wide=s.w, each=wide/3, deep=6.6, e=r.eave-0.1, top=r.peak-0.1
        s.walls(e,deep,old);s.roof(e,top,deep,moss,old)
        for (i,tint) in [cream,flint,0xb06548].enumerated() {
            let x=each*Double(i)
            patch(s,x,x+each,-0.5,e-0.02,tint,z:0.003);s.f.box(x+each/2,0.02,each,0.05,-0.5,0.22,black)
        }
        s.chequer(each+0.2,each*2-0.2,0.3,e-0.2,0x7a5f4a,0.15,0.36);s.chequer(each+0.3,each*2-0.2,0.375,e-0.2,0x9a8a72,0.15,0.5)
        // A painted string course runs across the first two houses.
        s.band(0,each*2,2.86,0.12,ivory,out:0.045)
        s.window(3.3,1.0,3.5,4.95,2,4,white,head:.arch,trim:ivory);s.window(3.3,1.0,0.95,2.45,2,4,white,head:.arch,trim:ivory)
        s.door(1.05,0.86,2.45,0x2f5a45,white,room:.home)
        let x=each
        for (c,wd,lo,hi) in [(x+3.35,0.98,3.45,4.95),(x+3.35,0.98,0.9,2.42),(x+1.2,0.9,0.0,2.45)] {toothed(s,c,wd,lo,hi,ivory)}
        for (lo,hi) in [(3.45,4.95),(0.9,2.42)] {s.window(x+3.35,0.98,lo,hi,3,4,white)}
        s.door(x+1.2,0.86,2.42,0x24407a,white,room:.home)
        for q in [x+0.06,x*2-0.06] {s.f.box(q,0.012,0.12,0.05,0.2,e-0.1,ivory)}
        s.window(x*2+1.75,1.05,3.55,4.85,2,3,white);s.window(x*2+1.75,1.05,1.0,2.25,2,3,white)
        s.door(x*2+3.75,0.84,2.1,white,white,glazed:1.1,light:false,room:.home)
        s.f.box(x*2+each/2,0.01,each,0.03,2.88,2.93,0x8c4a34)
        s.pipe(x-0.2,-0.2,e-0.35,black)
        s.chimney(each+0.1,deep/2,top-0.8,top+1.25,3);s.chimney(each*2+0.1,deep/2,top-0.8,top+1.2,3)
        let g=Shell(w,upper,b+s.back*deep,a+s.back*deep)
        for i in 0..<3 {let c=each*(Double(i)+0.5);g.casement(c-0.9,1.0,3.5,4.6,2,1,2);g.casement(c+0.9,0.9,1.0,2.1,2,1,2);g.door(c-0.9,0.85,2.1,white,light:false,room:.home)}
        g.done();s.done()
    }

    // MARK: Nos 2 to 8: white to the street, rubble and brick to the gardens

    static func rubbleRow(_ w:World) {
        let r=Row(P(189.01,6.84),P(175.59,-5.83)), split=12.6, wide=18.45, deep=7.69
        for (x0,x1,e,top) in [(0.0,split,5.2,7.7),(split,wide,4.7,7.1)] {
            let s=RooksLane.block(w,backs,r,x0,x1,0,deep,e,top,Look(wall:stone,tile:clay,boards:black)), n=x0==0 ? 3:1, each=s.w/Double(n)
            // The street front and the ends are painted white.
            patch(s,0,s.w,-0.6,e-0.02,ivory);s.f.box(s.w/2,0.02,s.w,0.05,-0.6,0.22,black)
            for i in 0..<n {
                let c=each*(Double(i)+0.5)
                for (x,lo,hi) in [(c-0.75,e-1.55,e-0.42),(c+0.8,e-1.55,e-0.42),(c+0.8,0.95,2.1)] {s.window(x,0.96,lo,hi,2,3,white,sill:0x9a8f80)}
                s.door(c-0.8,0.84,2.1,0x8fa088,white,light:false,room:.home)
            }
            let far=x0==0 ? r.at(0,-deep):r.at(wide,0), near=x0==0 ? r.at(0,0):r.at(wide,-deep)
            ends(w,backs,far,near,s) {g in g.face([g.at(0,-0.01,-0.6),g.at(deep,-0.01,-0.6),g.at(deep,-0.01,e-0.03),g.at(deep/2,-0.01,top-0.03),g.at(0,-0.01,e-0.03)],ivory,g.out)}
            let stacks=x0==0 ? [0.35,each,each*2]:[0.45]
            for c in stacks {s.chimney(c,deep/2,top-0.7,top+1.35,2,width:0.8,brick:old)}
            ends(w,backs,r.at(x1,-deep),r.at(x0,-deep),s) {g in
                for i in 0..<n {
                    let c=each*(Double(i)+0.5)
                    for (x,lo,hi) in [(c+0.75,e-1.5,e-0.35),(c+0.75,0.95,2.05),(c-0.85,e-1.4,e-0.4)] {
                        g.quoins(x-0.5,lo,hi,old,-1);g.quoins(x+0.5,lo,hi,old,1);g.casement(x,0.98,lo,hi,2,1,2)
                    }
                    g.door(c-0.85,0.85,2.05,white,light:false,room:.home)
                }
            }
            s.done()
        }
    }

    /// A wall that stands `deep` forward of the block behind it.
    static func skin(_ s:Shell,_ deep:Double,_ top:Double,_ low:Int,_ high:Int) {
        for (y0,y1,tint) in [(-0.7,2.75,low),(2.75,top,high)] {
            s.face([s.at(0,0,y0),s.at(s.w,0,y0),s.at(s.w,0,y1),s.at(0,0,y1)],tint,s.out)
            for (x,k) in [(0.0,-1.0),(s.w,1.0)] {s.face([s.at(x,0,y0),s.at(x,deep,y0),s.at(x,deep,y1),s.at(x,0,y1)],tint,v(s.u*k,0))}
        }
        s.face([s.at(0,0,top),s.at(s.w,0,top),s.at(s.w,deep,top),s.at(0,deep,top)],0x8f8a82,V(0,1,0))
    }

    // MARK: Charter House, No. 14, and the old cottages beside it

    static func charterHouse(_ w:World) {
        let r=Row(P(214.76,30.4),P(195.61,12.82)), wide=14.0, deep=9.2, e=7.3, top=10.2
        // The gable walls stand forward of the eaves, which stop beside them.
        let set=0.42, roof=RooksLane.block(w,charter,r,0,wide,-set,deep-set*2,e,top,Look(wall:0xe5dccd,tile:rust,boards:frame,left:2.6,right:2.6));roof.done()
        let s=Shell(w,charter,r.at(0,0),r.at(wide,0)), f=s.f;s.m.offset=roof.base
        skin(s,set,e,0xe5dccd,0xe5dccd)
        // Two timbered gables with a pair of windows in each.
        for (l,q) in [(0.35,6.6),(7.4,13.65)] {
            let c=(l+q)/2
            s.gable(l,q,e,top-0.1,deep/2,rust,0xe5dccd,boards:frame,z:0.03,over:0.28)
            func rise(_ x:Double)->Double {e+(top-0.1-e)*(1-abs(x-c)/((q-l)/2))-0.35}
            f.box(c,0.05,q-l-0.7,0.05,e+0.72,e+0.86,frame);f.box(c,0.05,0.13,0.05,e+0.85,rise(c),frame)
            for d in [-1.0,1] {
                s.board(P(c+d*0.12,e+0.95),P(c+d*1.05,rise(c+d*1.05)),0.075,0.12,0.05,frame)
                f.box(c+d*1.75,0.05,0.12,0.05,e+0.05,rise(c+d*1.75),frame)
                s.window(c+d*0.85,1.15,e-0.72,e+0.7,3,3,frame,sill:frame,z:0.05)
            }
            f.box(c,0.05,q-l-0.5,0.05,e-0.86,e-0.76,frame)
        }
        for x in [2.35,5.1,8.0,10.1,12.2] {s.window(x,1.1,3.7,5.2,3,3,frame,sill:frame)}
        for x in [2.2,5.1,8.0] {s.window(x,1.15,1.05,2.6,3,3,frame,sill:frame)}
        f.box(11.2,0.22,2.7,0.44,0.95,2.75,frame);GreyhoundLane.glass(s,9.95,12.45,1.1,2.6,5,frame,.home,z:0.46,rows:3)
        s.plinth(0.72,0x66707a)
        s.pipe(7.0,-0.2,e-0.3,black);f.circle(0.9,0.03,2.9,0.24,0x2f6fa8)
        s.chimney(3.3,deep*0.62,top-1.0,top+1.0,3,width:1.6,brick:old);s.chimney(wide-0.5,deep*0.55,e+0.6,top+1.5,2,width:0.85,brick:old)
        // Courtyard side: brick over cream render, with the flats' doors.
        ends(w,charter,r.at(wide,-deep),r.at(0,-deep),s) {g in
            skin(g,set,e,0xe5dccd,red)
            g.f.box(wide/2,0.03,wide,0.07,2.72,2.84,0x8f8a82)
            for (l,q) in [(0.7,6.6),(7.2,13.6)] {
                g.gable(l,q,e,top-0.1,deep/2,rust,red,boards:frame,z:0.03,over:0.28)
                for d in [-0.95,0.95] {
                    g.window((l+q)/2+d,1.05,e-0.75,e+0.65,3,3,frame,head:.brick,trim:old,sill:frame,z:0.05)
                    g.window((l+q)/2+d,1.05,3.6,5.0,3,3,frame,head:.brick,trim:old,sill:frame)
                }
            }
            for x in [0.75,5.3,12.0] {g.door(x,0.92,2.1,frame,frame,light:false,room:.home);g.f.box(x,0.25,1.3,0.5,2.25,2.33,white)}
            for x in [2.6,9.7] {g.window(x,1.05,0.95,2.2,3,3,frame,sill:frame)};g.window(7.8,0.95,1.25,2.2,3,2,frame,sill:frame)
            g.pipe(6.9,-0.2,e-0.3,black)
        }
        s.done()
        cottageRange(w,r,wide)
    }
    /// Rubble at the near end, then a timber frame filled with brick.
    static func cottageRange(_ w:World,_ r:Row,_ from:Double) {
        let end=distance(P(214.76,30.4),P(195.61,12.82)), e=3.75, top=6.5, deep=7.2, stoneEnd=4.9, oak=0x4b4038, wood=0xdedacb
        let s=RooksLane.block(w,charter,r,from,end,0,deep,e,top,Look(wall:plum,tile:moss,boards:black)), f=s.f, wide=s.w
        patch(s,0,stoneEnd,-0.5,e-0.02,stone);f.box(stoneEnd/2,0.015,stoneEnd,0.05,-0.5,0.95,ivory)
        for x in [1.35,3.35] {
            s.window(x,0.95,1.2,2.5,2,3,white)
            s.dormer(x,1.25,0.25,e-0.1,e+0.85,ivory,moss,2,2,rise:0.72,deep:1.8)
        }
        s.studs(stoneEnd+0.08,wide-0.08,2.35,e-0.1,oak,0.42);f.box((stoneEnd+wide)/2,0.025,wide-stoneEnd,0.06,2.22,2.36,oak)
        for x in [stoneEnd+0.08,stoneEnd+1.35,8.5,wide-0.08] {f.box(x,0.02,0.15,0.05,-0.3,2.3,oak)}
        let mid=(stoneEnd+wide)/2
        for (door,window,tint) in [(stoneEnd+0.72,mid-0.75,0x9aa58c),(mid+0.75,wide-1.3,0x2b2d31)] {
            s.door(door,0.82,2.15,tint,wood,light:false,step:0.32,room:.home)
            s.casement(window,1.45,0.95,2.0,3,1,2)
            s.dormer((door+window)/2+0.35,1.3,0.25,e-0.1,e+0.85,ivory,moss,2,2,rise:0.72,deep:1.8)
        }
        f.rod(f.pos(2.0,0.05,2.95),f.pos(2.4,0.05,3.25),0.03,black);f.rod(f.pos(2.4,0.05,2.95),f.pos(2.0,0.05,3.25),0.03,black)
        s.pipe(stoneEnd-0.06,-0.2,e-0.35,black)
        s.chimney(stoneEnd-0.3,deep/2,top-0.8,top+1.4,1,width:0.9,brick:plum);s.chimney(wide-1.6,deep/2,top-0.8,top+1.0,1,width:1.1,brick:plum)
        ends(w,charter,r.at(end,-deep),r.at(from,-deep),s) {g in
            for x in [1.8,5.2,9.0] {g.casement(x,1.3,0.95,2.05,2,1,2);g.casement(x+0.2,1.1,2.55,3.4,2,1,1)}
            g.door(3.5,0.85,2.05,0x37534c,light:false,room:.home);g.door(7.2,0.85,2.05,white,light:false,room:.home)
        }
        s.done()
    }

    // MARK: No. 19: an old brick house behind a long garden

    static func barnHouse(_ w:World) {
        let r=Row(P(204.39,-24.04),P(218.88,-16.31)), wide=16.42, deep=9.88, main=6.2, e=4.85, top=7.0, brown=0x964632, header=0x5d4a4a
        let s=RooksLane.block(w,nineteen,r,0,wide,0,main,e,top,Look(wall:brown,tile:slate,boards:black)), f=s.f
        // Plain red brick at the left end, dark headers over the rest.
        patch(s,0,3.8,-0.5,e-0.05,orange);s.chequer(3.95,wide-0.1,0.1,e-0.25,header)
        s.pipe(3.85,-0.2,e-0.3,black)
        s.window(2.15,1.05,3.05,4.45,2,2,white);s.bay(2.1,2.5,0.75,0.75,2.3,white,3,2,cap:0x8f8a82)
        s.casement(6.9,1.9,3.15,4.45,3,1,1);s.casement(10.3,1.25,3.2,4.4,2,2,3);s.casement(13.7,1.25,3.2,4.4,2,2,2)
        s.casement(6.7,1.5,0.95,2.1,3,1,2);s.casement(13.7,1.3,0.95,2.1,2,2,3)
        s.door(10.6,0.95,2.1,0x3a3230,black,light:false,room:.home)
        s.gable(9.6,11.6,2.2,3.35,0,moss,brown,boards:black,z:1.15,over:0.12)
        for x in [9.72,11.48] {f.box(x,1.05,0.13,0.13,-0.3,2.2,black);f.rod(f.pos(x,0.05,1.5),f.pos(x,0.95,2.15),0.05,black,4)}
        s.chimney(3.7,main/2,top-0.7,top+1.35,2,width:0.95,brick:plum);s.chimney(wide-1.4,main/2,top-0.7,top+1.25,2,width:0.8,brick:plum)
        // A low range under one slope behind. Lee Court passes the end wall.
        let up=V(0,1,0), low=2.6, high=e-0.1
        s.face([s.at(-0.1,deep+0.2,low-0.1),s.at(wide+0.1,deep+0.2,low-0.1),s.at(wide+0.1,main,high),s.at(-0.1,main,high)],moss,up)
        s.face([s.at(0,deep,-0.7),s.at(wide,deep,-0.7),s.at(wide,deep,low),s.at(0,deep,low)],brown,-s.out)
        for (x,k) in [(0.0,-1.0),(wide,1.0)] {s.face([s.at(x,main,-0.7),s.at(x,deep,-0.7),s.at(x,deep,low),s.at(x,main,high)],brown,v(s.u*k,0))}
        ends(w,nineteen,r.at(wide,0),r.at(wide,-deep),s) {g in
            g.chequer(0.1,main,0.1,e-0.2,header);g.casement(2.9,1.2,3.2,4.35,2,2,2);g.casement(2.9,1.3,0.95,2.1,2,2,2);g.casement(7.9,1.1,0.95,2.0,2,2,2)
        }
        ends(w,nineteen,r.at(wide,-deep),r.at(0,-deep),s) {g in
            for x in [2.5,8.2,13.4] {g.casement(x,1.2,1.0,2.05,2,2,2)};g.door(5.4,0.9,2.05,0x37534c,light:false,room:.home)
        }
        s.done()
    }

    // MARK: Nos 27 to 35

    static func five(_ w:World) {
        let r=street, each=4.88, deep=5.4, plastic=0xe9e6dc, wine=0x4a1f22
        // No. 27 is lower and still shows its brick.
        let a=RooksLane.block(w,cottages,r,0,each,0,deep,4.45,6.7,Look(wall:red,tile:rust,boards:black))
        for (lo,hi) in [(3.0,4.15),(0.95,2.0)] {a.window(2.35,0.95,lo,hi,1,2,plastic,head:.brick,trim:old)}
        a.door(3.95,0.84,2.05,0x222327,black,light:false,room:.home)
        a.chimney(0.4,deep/2,5.9,8.2,3,width:1.0,brick:plum);a.done()
        let s=RooksLane.block(w,cottages,r,each,each*5,0,deep,4.85,7.35,Look(wall:ivory,tile:rust,boards:black)), f=s.f
        let up=V(0,1,0)
        // Slate on No. 29.
        for back in [false,true] {
            func at(_ x:Double,_ d:Double,_ y:Double)->V {s.at(x,back ? deep-d:d,y)}
            let k=(7.35-4.85)/(deep/2)
            s.face([at(-0.1,-0.24,4.85-k*0.24+0.025),at(each,-0.24,4.85-k*0.24+0.025),at(each,deep/2,7.375),at(-0.1,deep/2,7.375)],slate,up)
        }
        for (i,tint) in [ivory,0xe6d9c0,0xe5dccd,0xc9c4b4].enumerated() {
            let x=each*Double(i);patch(s,x,x+each,-0.5,4.8,tint)
            f.box(x+each/2,0.02,each,0.05,-0.5,0.2,i==3 ? tint:black)
        }
        for x in [1.35,3.5] {s.window(x,0.9,3.35,4.5,1,2,plastic,sill:black)}
        s.window(1.35,0.9,0.95,2.05,1,2,plastic,sill:black);s.door(3.35,0.9,2.1,0x9dbfa8,plastic,glazed:1.2,light:false,room:.home)
        var x=each
        s.window(x+2.95,1.1,3.2,4.5,1,2,plastic,sill:0x9a8f80);s.window(x+3.3,1.05,0.9,2.1,1,2,plastic,sill:0x9a8f80);s.door(x+1.2,0.84,2.0,plastic,plastic,glazed:0.9,light:false,room:.home)
        x=each*2
        s.window(x+1.5,0.95,3.15,4.5,1,2,wine,sill:black);s.window(x+1.45,0.95,0.95,2.0,1,3,wine,sill:black);s.door(x+3.4,0.88,2.15,wine,wine,light:false,room:.home)
        for c in [x+1.5,x+3.9] {for (p,q) in [((-0.13,2.45),(0.13,2.62)),((0.13,2.62),(-0.1,2.72))] {f.rod(f.pos(c+p.0,0.05,p.1),f.pos(c+q.0,0.05,q.1),0.03,black)}}
        x=each*3
        s.window(x+1.55,1.05,3.3,4.45,2,2,wine);s.window(x+1.5,1.0,0.95,2.0,2,2,wine);s.door(x+3.65,0.92,2.15,wine,wine,glazed:1.2,light:false,room:.home)
        for q in [0.12,each-0.05,each*4-0.7] {s.pipe(q,-0.2,4.45,black)}
        s.chimney(each,deep/2,6.6,8.3,2,width:0.75,brick:plum);s.chimney(each*3,deep/2,6.6,8.2,2,width:0.8,brick:plum)
        s.done()
        // Short wings behind, as the aerial view shows.
        for (i,tint) in [red,ivory,0xe6d9c0,0xe5dccd,0xc9c4b4].enumerated() {
            let l=each*Double(i)+(i==0 ? 0.6:1.9), g=Shell(w,cottages,r.at(l+2.8,-8.4),r.at(l,-8.4)), high=i==0 ? 2.6:4.0, tile=i==1 ? slate:rust
            g.m.offset=s.base;g.walls(high,3.0,tint)
            if i==0 {g.face([g.at(0,-0.15,2.6),g.at(g.w,-0.15,2.6),g.at(g.w,3,3.3),g.at(0,3,3.3)],0x605f5e,up)} else {
                g.gable(0,g.w,high,high+1.35,3.6,tile,tint,boards:0xd8d4c8,over:0.12);g.casement(1.4,1.0,2.9,3.9,2,1,2)
            }
            g.door(0.7,0.8,2.0,white,light:false,room:.home);g.casement(1.95,0.9,1.0,2.0,2,1,1);g.done()
        }
        ends(w,cottages,r.at(0,-deep),r.at(0,0),a) {g in g.f.box(deep/2,0.05,1.3,0.12,-0.4,6.3,red)}
        a.m.offset=0
    }

    // MARK: South side opposite: a brick range with a wing behind

    static func brickRange(_ w:World) {
        let r=Row(P(284.87,98.6),P(268.4,83.28)), wide=22.49, deep=6.8, e=4.0, top=7.3
        let s=RooksLane.block(w,southRange,r,0,wide,0,deep,e,top,Look(wall:old,tile:moss,boards:black))
        for x in [2.2,6.6,15.2,19.6] {s.window(x,1.1,1.05,2.2,2,3,white,head:.brick,trim:plum)}
        for x in [4.4,10.9,17.4] {s.window(x,0.95,2.9,3.75,2,2,white,sill:plum)}
        s.door(10.9,0.95,2.15,0x37534c,white,light:false,room:.home);s.pipe(12.9,-0.2,e-0.35,black)
        for x in [0.5,12.6] {s.chimney(x,deep/2,top-0.8,top+1.1,2,width:0.95,brick:plum)}
        ends(w,southRange,r.at(wide,0),r.at(wide,-deep),s) {g in g.window(deep/2,0.95,3.9,4.95,2,2,white,head:.brick,trim:plum);g.window(1.9,1.0,1.05,2.2,2,3,white,head:.brick,trim:plum)}
        ends(w,southRange,r.at(0,-deep),r.at(0,0),s) {g in g.window(deep/2,0.95,3.9,4.95,2,2,white,head:.brick,trim:plum)}
        ends(w,southRange,r.at(wide-4.6,-deep),r.at(0,-deep),s) {g in
            for x in [2.6,8.6,14.8] {g.casement(x,1.4,0.95,2.1,2,1,2);g.casement(x,1.1,2.9,3.75,2,1,1)};g.door(5.6,0.9,2.1,0x37534c,light:false,room:.home)
        }
        s.done()
        let u=normalize(P(268.4,83.28)-P(284.87,98.6)), n=P(-u.y,u.x), k=P(268.4,83.28)-n*(deep-0.1)
        let wing=RooksLane.block(w,southRange,Row(k,k-n*8.2),0,8.2,0,4.6,2.6,5.0,Look(wall:0x754632,tile:moss,boards:black))
        for x in [2.2,5.8] {wing.casement(x,1.2,1.0,2.0,2,1,2)};wing.done()
    }
    /// Brick, with a half-timbered gable at each end of the main roof.
    static func halfTimber(_ w:World) {
        let r=Row(P(633.4,258.27),P(641.49,255.15)), wide=8.67, deep=11.03, e=5.1, top=7.9, oak=0x3b322c
        let s=Shell(w,timbered,r.at(0,0),r.at(wide,0)), back=Shell(w,timbered,r.at(wide,-deep),r.at(0,-deep));back.m.offset=s.base
        s.m.offset=s.base;s.walls(e,deep,old)
        for g in [s,back] {
            g.gable(0,wide,e,top,deep/2,rust,0xe8e5da,boards:oak,over:0.25)
            func rise(_ x:Double)->Double {e+(top-e)*(1-abs(x-wide/2)/(wide/2))-0.12}
            g.studs(0.7,wide-0.7,e,top,oak,0.72,within:rise);g.f.box(wide/2,0.03,wide,0.07,e-0.1,e+0.08,oak);g.f.box(wide/2,0.03,wide*0.52,0.07,e+1.15,e+1.27,oak)
            for x in [2.1,6.5] {g.casement(x,1.55,3.4,4.6,3,1,1,sill:plum);g.casement(x,1.6,0.95,2.1,3,1,1,sill:plum)}
            g.door(4.3,0.92,2.1,g === s ? 0x37534c:white,white,glazed:1.2,light:false,room:.home)
        }
        s.chimney(wide-0.9,deep*0.5,e+0.4,top+0.9,2,width:0.85,brick:old)
        back.done();s.done()
    }
    /// The two-storey house across the alley from the yard.
    static func alleyBrick(_ w:World) {
        let r=Row(P(438.39,222.03),P(432.0,230.75)), wide=10.81, e=4.6
        let s=RooksLane.block(w,alleyHouse,r,0,wide,0,7.1,e,6.6,Look(wall:red,tile:slate,boards:black))
        for x in [2.4,8.3] {s.casement(x,1.3,3.1,4.2,2,1,1);s.casement(x,1.4,0.95,2.1,2,1,1)}
        s.door(5.3,0.9,2.1,0x475465,white,light:false,room:.home);s.done()
    }

    // MARK: Nos 37 to 41: pale boards over brick

    static func clad(_ w:World) {
        let r=Row(P(316.11,104.43),P(327.04,91.78)), wide=16.71, deep=10.33, e=5.1, k=Look(wall:red,tile:moss,frame:white,sill:white,boards:white)
        let s=RooksLane.block(w,slab,r,0,wide,0,deep,e,7.1,k), each=wide/3
        boards(s,0.02,wide-0.02,2.55,e-0.12,0xe8e5da)
        for i in 0..<3 {
            let x=each*Double(i)
            if i>0 {s.f.box(x,0.05,0.1,0.06,2.5,e-0.1,0xcfcbbd)}
            s.casement(x+1.3,1.3,3.3,4.45,2,1,1,z:0.05);s.casement(x+4.1,1.75,3.3,4.45,3,1,1,z:0.05);s.casement(x+4.1,1.85,0.95,2.15,3,1,1)
            s.door(x+1.35,0.88,2.1,[0x5e3429,white,0x37534c][i],white,glazed:1.1,light:false,room:.home)
            s.f.panel(x+2.05,0.02,0.42,0.1,2.1,white);s.f.panel(x+2.05,0.03,0.32,0.9,2.0,0x344451);s.f.box(x+1.6,0.3,1.7,0.6,2.18,2.28,white)
        }
        ends(w,slab,r.at(wide,-deep),r.at(0,-deep),s) {g in
            for i in 0..<3 {
                let x=each*Double(i)
                for (q,wd) in [(1.4,1.6),(4.0,1.2)] {g.casement(x+q,wd,3.3,4.45,wd>1.5 ? 3:2,1,1);g.casement(x+q,wd,0.95,2.1,wd>1.5 ? 3:2,1,1)}
                g.door(x+2.75,0.85,2.1,white,light:false,room:.home)
            }
        }
        s.done()
    }

    // MARK: No. 2 Wentworth Road, on the corner

    static func wentworth(_ w:World) {
        let r=Row(P(592.95,198.38),P(590.37,207.1)), wide=9.09, deep=7.25, e=4.9, top=7.6, brown=0x4a3a33
        let s=RooksLane.block(w,corner,r,0,wide,-0.9,deep-0.9,e,top,Look(wall:red,tile:moss,boards:brown)), f=s.f, l=0.0, q=4.35
        // A brick gable stands forward at the left. Hung tiles fill the rest above.
        let g=Shell(w,corner,r.at(l,0),r.at(q,0));g.m.offset=s.base
        g.walls(e,0.95,red);g.gable(0,g.w,e,7.25,3.6,moss,red,boards:brown,over:0.25)
        for (lo,hi) in [(3.35,4.65),(0.95,2.2)] {g.casement(2.55,1.85,lo,hi,3,1,2,sill:plum);g.f.panel(2.55,0.008,2.1,hi,hi+0.22,plum)}
        g.done();s.m.offset=s.base
        patch(s,q,wide,2.95,e-0.05,0x8f4a3a,z:0.03)
        for y in stride(from:3.1,to:e-0.1,by:0.17) {patch(s,q,wide,y,y+0.02,0x733a2e,z:0.036)}
        s.casement(4.95,0.6,3.4,4.65,1,1,2,z:0.05);s.casement(7.35,1.6,3.4,4.65,3,1,2,z:0.05)
        patch(s,q,wide,-0.4,2.6,ivory,z:0.02);f.box((q+wide)/2,0.03,wide-q,0.05,-0.5,0.25,red)
        s.casement(7.3,1.65,0.95,2.15,3,1,2,z:0.04);f.box(7.3,0.16,1.9,0.3,0.78,0.92,white)
        s.door(5.05,0.92,2.1,0x2c4a3c,white,light:false,z:0.03,room:.home)
        // One long tiled porch roof over the door and window.
        s.face([f.pos(q,1.25,2.45),f.pos(wide+0.2,1.25,2.45),f.pos(wide+0.2,0,3.05),f.pos(q,0,3.05)],moss,V(0,1,0))
        s.face([f.pos(q,0,2.42),f.pos(wide+0.2,0,2.42),f.pos(wide+0.2,1.25,2.42),f.pos(q,1.25,2.42)],white,V(0,-1,0))
        s.face([f.pos(wide+0.2,0,2.42),f.pos(wide+0.2,1.25,2.42),f.pos(wide+0.2,0,3.05)],brown,v(s.u,0));f.box((q+wide+0.2)/2,1.25,wide+0.2-q,0.04,2.32,2.48,brown)
        s.chimney(wide-1.1,(deep-0.9)/2,top-0.6,top+0.75,1,width:0.8,brick:old)
        ends(w,corner,r.at(wide,-0.9),r.at(wide,-deep),s) {k in k.casement(3.2,0.65,3.5,4.45,1,1,2,sill:plum)}
        ends(w,corner,r.at(0,-deep),r.at(0,-0.9),s) {k in k.casement(3.4,0.55,3.3,4.3,1,1,2,sill:plum);k.casement(4.6,0.5,1.2,2.1,1,1,1,sill:plum)}
        ends(w,corner,r.at(wide,-deep),r.at(0,-deep),s) {k in
            k.casement(2.2,1.7,3.35,4.65,3,1,2,sill:plum);k.casement(6.7,1.4,3.35,4.65,2,1,2,sill:plum);k.casement(6.7,1.7,0.95,2.15,3,1,2,sill:plum)
            // The glazed garden room, at the street end.
            k.f.box(2.3,1.5,3.7,3.0,-0.5,0.6,red);k.f.box(2.3,1.5,3.6,2.9,0.6,2.2,0x344451)
            for i in 0...5 {k.f.box(0.5+0.72*Double(i),2.98,0.07,0.07,0.6,2.25,white)}
            k.f.box(2.3,1.5,3.75,3.05,2.2,2.32,white)
            k.face([k.f.pos(0.4,3.05,2.32),k.f.pos(4.2,3.05,2.32),k.f.pos(4.2,0,3.05),k.f.pos(0.4,0,3.05)],0xa9c9c6,V(0,1,0))
            for (x,t) in [(0.4,-1.0),(4.2,1.0)] {k.face([k.f.pos(x,0,2.32),k.f.pos(x,3.05,2.32),k.f.pos(x,0,3.05)],white,v(k.u*t,0))}
        }
        s.done()
    }
    static func doubleGarage(_ w:World) {
        let r=Row(P(599.84,193.56),P(597.06,198.95)), s=RooksLane.block(w,cornerGarage,r,0,6.06,0,5.1,2.35,4.2,Look(wall:red,tile:moss,boards:0x4a3a33))
        for x in [1.4,3.8] {s.f.box(x,0.02,2.2,0.06,0,2.12,0xe6e3da);for k in 1..<5 {s.f.panel(x,0.055,2.1,0.42*Double(k),0.42*Double(k)+0.02,0xbdb9ae)}}
        s.door(5.45,0.72,2.05,white,white,light:false,room:.home);s.done()
    }

    // MARK: Gas Alley: the takeaway, the garages and the yard

    static func shopfront(_ w:World,_ p:[P]) {
        let pale=0xb8bdbe, grey=0x8d9092, wall=0xc9cac6, level=w.survey.height(P(438,196))+0.12, high=3.1
        for (a,b) in GreyhoundLane.sides(p) {
            let s=Shell(w,takeaway,a,b), mid=(a+b)/2;s.m.offset=level
            s.face([s.at(0,0,-0.7),s.at(s.w,0,-0.7),s.at(s.w,0,high),s.at(0,0,high)],wall,s.out)
            s.f.box(s.w/2,0.04,s.w+0.08,0.12,high-0.32,high+0.12,grey)
            if mid.x>442 && mid.y<190 {
                // Glazed front towards Gas Alley, under an orange sign.
                let x=s.w/2
                GreyhoundLane.glass(s,x-3.2,x+0.9,0.55,2.35,4,white,.home,z:0.03);s.door(x+1.6,0.95,2.3,white,white,glazed:0.5,light:false)
                GreyhoundLane.glass(s,x+2.25,x+3.4,0.55,2.35,1,white,.home,z:0.03)
                s.fascia(x-3.4,x+3.6,2.42,2.92,0xd9772b,"THAME RECIPE",size:0.55)
            } else if s.w>8 {for x in [2.6,8.2] {s.casement(x,1.2,1.2,2.1,2,1,1)}}
            s.done()
        }
        let s=Shell(w,takeaway,p[0],p[1]);s.m.offset=level
        // Silver extract flue at the back.
        s.f.rod(v(P(440.2,203.0),high),v(P(440.2,203.0),high+2.2),0.2,0xa9afb6,12);s.f.rod(v(P(440.2,203.0),high+2.2),v(P(440.2,203.0),high+2.35),0.28,0xa9afb6,12)
        // The street end is a dark flat roof. Pale sheets cover the rest.
        GreyhoundLane.fill(s,p,high+0.02,0x605f5e)
        GreyhoundLane.fill(s,[P(438.2,186.6),P(442.2,190.6),P(444.2,197.0),P(441.4,206.2),P(436.4,202.6),P(431.6,202.3),P(432.3,199.7)],high+0.35,pale)
        s.done()
    }
    /// Eleven garages with grey doors, under a pale sheet roof.
    static func lockups(_ w:World) {
        let count=11, long=28.4, step=long/Double(count)
        for i in 0..<count {
            let x=step*Double(i), s=Shell(w,garages,yard.at(x+step,0),yard.at(x,0)), up=V(0,1,0)
            s.walls(2.3,5.2,old);s.face([s.at(-0.02,-0.2,2.34),s.at(s.w+0.02,-0.2,2.34),s.at(s.w+0.02,5.3,2.62),s.at(-0.02,5.3,2.62)],0xb8bdbe,up)
            s.face([s.at(0,5.2,2.3),s.at(s.w,5.2,2.3),s.at(s.w,5.2,2.62),s.at(0,5.2,2.62)],old,-s.out)
            s.f.box(s.w/2,0.12,s.w+0.02,0.2,2.14,2.36,0xd9d4c7)
            s.f.box(s.w/2,0.03,2.2,0.06,0.02,2.04,0x9a9fa2);for k in 1..<5 {s.f.panel(s.w/2,0.065,2.12,0.4*Double(k),0.4*Double(k)+0.02,0x757a7d)}
            s.f.box(s.w/2,0.08,0.14,0.05,0.86,0.92,black);s.done()
        }
    }
    /// The brick unit between the garages and the street: two white doors to the yard
    /// and a blank wall to the road.
    static func endUnit(_ w:World) {
        let a=P(433.58,179.04), b=P(431.01,184.79), s=Shell(w,endGarage,b,a), up=V(0,1,0), high=2.95
        s.walls(high,6.45,red)
        s.f.box(s.w/2,-3.2,s.w+0.12,6.6,high-0.3,high+0.03,white)
        s.face([s.at(-0.05,-0.08,high+0.05),s.at(s.w+0.05,-0.08,high+0.05),s.at(s.w+0.05,6.5,high+0.05),s.at(-0.05,6.5,high+0.05)],0xb8bdbe,up)
        for x in [s.w*0.27,s.w*0.73] {s.f.box(x,0.03,2.4,0.07,0.02,2.15,0xe6e3da);for k in 1..<5 {s.f.panel(x,0.07,2.3,0.42*Double(k),0.42*Double(k)+0.02,0xbdb9ae)}}
        s.done()
    }

    static func lit(_ s:Shell,openings:[Double]) {for x in openings {s.casement(x,0.8,1.3,2.0,2,1,1)};s.done()}
    /// Two storeys of brown brick under a flat roof, at the end of the yard.
    static func brownBlock(_ w:World,_ p:[P]) {
        let brown=0x754632, high=6.2, level=w.survey.height(p.reduce(P.zero,+)/Double(p.count))+0.15
        for (a,b) in GreyhoundLane.sides(p) {
            let s=Shell(w,yardBlock,a,b);s.m.offset=level
            s.face([s.at(0,0,-0.8),s.at(s.w,0,-0.8),s.at(s.w,0,high),s.at(0,0,high)],brown,s.out);s.f.box(s.w/2,0.05,s.w+0.12,0.14,high-0.25,high+0.08,white)
            if s.w>10 {
                for x in [1.9,s.w/2,s.w-1.9] {s.casement(x,1.5,3.75,4.95,3,1,1)}
                for x in [1.9,s.w-1.9] {s.casement(x,1.5,1.0,2.15,3,1,1)};s.door(s.w/2,0.95,2.1,0x475465,white,glazed:1.2,light:false,room:.home)
            } else {s.casement(s.w/2,0.9,3.85,4.9,2,1,1)}
            s.done()
        }
        let s=Shell(w,yardBlock,p[0],p[1]);s.m.offset=level;GreyhoundLane.fill(s,p,high+0.05,0x605f5e);s.done()
    }
    /// The brick house left of the takeaway has a white end wall.
    static func paintedEnd(_ w:World) {
        guard let b=w.survey.buildings.first(where:{$0.id==whiteEnd}), let roof=w.roofs[whiteEnd] else {return}
        let s=Shell(w,whiteEnd,P(454.23,189.04),P(452.4,193.63)), wide=s.w, e=roof.base-0.05, top=roof.base+1.7
        s.m.offset=w.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))
        s.face([s.at(0,-0.012,-0.5),s.at(wide,-0.012,-0.5),s.at(wide,-0.012,e),s.at(wide/2,-0.012,top),s.at(0,-0.012,e)],ivory,s.out)
        s.done()
    }

    // MARK: Yard surface

    static func ground(_ w:World) {
        paintedEnd(w)
        // Tarmac from the pavement round the takeaway to the houses behind.
        let areas:[[P]]=[
            [P(434.4,174.6),P(447.9,178.1),P(446.6,184.0),P(433.0,180.6)],
            [P(441.9,183.0),P(446.6,184.0),P(446.4,191.4),P(445.0,191.4)],
            [P(433.0,180.6),P(439.3,183.0),P(438.9,185.2),P(431.1,184.6)],
            [P(431.1,184.6),P(438.9,185.2),P(431.6,199.6),P(425.0,198.2)],
            [P(425.0,198.2),P(431.6,199.6),P(430.9,203.0),P(419.4,210.4)],
            [P(419.4,210.4),P(430.9,203.0),P(436.4,203.4),P(432.8,208.0)],
            [P(419.4,210.4),P(432.8,208.0),P(430.0,216.6),P(423.6,215.4)]]
        for q in areas {LocalStreets.pave(w,q,0.05,tar,.asphalt,market:false);Areas.cover(q)}
        // The pavement reaches the walls of Charter House and the cottages.
        let front=Row(P(214.76,30.4),P(195.61,12.82))
        for i in 0..<8 {RooksLane.strip(w,front,1.625+3.25*Double(i),0,3.26,3.2,0xaba18e,.stone)}
        // Drive in front of the double garage on Wentworth Road.
        let o=P(599.84,193.56), u=normalize(P(597.06,198.95)-o), n=P(-u.y,u.x)
        let near=o+u*0.2, far=o+u*5.0, out=n*6.4
        let d:[P]=[near,far,far+out,near+out]
        LocalStreets.pave(w,d,0.055,0x98675a,.stone,market:false);Areas.cover(d)
    }
}
