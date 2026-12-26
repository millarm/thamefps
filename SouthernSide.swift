import Foundation
import simd

/// The rest of Southern Road: the stone cottage and barn near Chinnor Road, the
/// old library opposite, the corner house at Mitchell Close, and the garden walls. Evidence is in notes/SouthernSide.md.
enum SouthernSide {
    static let cottage=1063312940, barn=9316128138, library=9000001202, white=9000001200, corner=152401490
    static let whiteLow=9800011017, cornerLow=9800000001
    static let red=0xa9624b, modern=0xa65a3f, header=0x8f8782, stone=0xa98b65, grey=0xb6a993, slate=0x4e5056, plain=0x593a30, soldier=0x964f3a
    static let black=0x26262a, joinery=0xf3f1ec, mahogany=0x4a251d, render=0xeee9df, coping=0x8a4a38

    static func clear(_ fronts:inout [Int:Home]) {
        for id in [cottage,barn,library,white,corner] {
            guard let h=fronts[id] else {continue}
            fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
        }
    }
    /// The survey joins the barn to Nos 80 and 82 as one block set back from the
    /// road. Photographs show the barn at the edge of the road and each house behind the last.
    static func fit(_ survey:inout Survey) {
        guard let i=survey.buildings.firstIndex(where:{$0.id==barn}) else {return}
        let b=survey.buildings[i]
        survey.buildings[i]=Building(id:b.id,name:b.name,points:[by(38.8,11.9),by(18.3,11.0),by(18.3,3.45),by(28.9,3.45),by(28.9,4.95),by(33.8,4.95),by(33.8,5.85),by(38.8,5.85)],height:b.height)
        // The lidar took shrubs in front of No. 65 for a tree over the pavement.
        if let k=survey.trees.firstIndex(where:{distance(P($0.x,$0.y),P(-118.84,182.36))<0.6}) {
            survey.trees.remove(at:k);survey.radii.remove(at:k);survey.crowns.remove(at:k)
        }
    }
    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case cottage:stoneCottage(w)
        case barn:oldBarn(w);pairBeyond(w)
        case library:oldLibrary(w)
        case white:whiteHouse(w)
        case corner:mitchellCorner(w)
        // The low parts at the back, drawn with their houses.
        case whiteLow,cornerLow:break
        default:return false
        }
        return true
    }

    // MARK: The south side, towards Chinnor Road

    /// `s` runs along the road from Rooks Lane and `d` south from its centre.
    static func by(_ s:Double,_ d:Double)->P {P(-2.67,292.32)+P(0.7204,0.6935)*s+P(-0.6935,0.7204)*d}
    /// Another wall of the same building, standing on the same floor.
    static func side(_ s:Shell,_ a:P,_ b:P)->Shell {let t=Shell(s.world,s.id,a,b);t.m.offset=s.base;return t}
    /// The plan point `x` along a front and `d` behind it.
    static func plan(_ s:Shell,_ x:Double,_ d:Double)->P {s.a+s.u*x+s.back*d}
    /// Work on a side wall leaves the shared batch at the right height for the front.
    static func on(_ s:Shell,_ a:P,_ b:P,_ draw:(Shell)->Void) {let t=side(s,a,b);draw(t);t.done();s.m.offset=s.base}

    /// The gable of the cottage: rubble below, brick with grey headers above, and a stack up its face.
    static func stoneCottage(_ world:World) {
        let s=Shell(world,cottage,by(18.24,3.5),by(8.92,3.7)), f=s.f, w=s.w, deep=7.55, apex=5.6, low=4.2, high=4.45, peak=7.35, mid=2.7
        s.walls(low,deep,red,side:render)
        s.gable(0,w,low,peak,deep,slate,red,boards:0x3a3431,apex:apex/w,over:0.12,left:low,right:high)
        s.face([s.at(0,deep,low),s.at(w,deep,low),s.at(w,deep,high),s.at(apex,deep,peak)],render,-s.out)
        s.face([s.at(w,0,low),s.at(w,deep,low),s.at(w,deep,high),s.at(w,0,high)],render,v(s.u,0))
        s.face([s.at(0,-0.03,-0.7),s.at(w,-0.03,-0.7),s.at(w,-0.03,mid),s.at(0,-0.03,mid)],stone,s.out)
        s.chequer(0.15,6.3,mid+0.05,4.1,header,0.3,0.45)
        for y in stride(from:4.4,to:6.6,by:0.3) {
            let l=apex*(y+0.2-low)/(peak-low)+0.25;if l<5.9 {s.chequer(l,6.3,y,y+0.05,header,0.3,0.45)}
        }
        // Four white casements in brick surrounds, the upper pair nearer the ridge.
        for (x,y) in [(1.4,0.85),(4.65,0.85),(1.95,3.15),(4.75,3.3)] {
            let z=y<2 ? 0.045:0.0
            f.box(x,z/2,1.72,z+0.02,y-0.12,y+1.42,soldier)
            s.casement(x,1.2,y,y+1.1,2,2,3,joinery,z:z+0.03)
        }
        // The stack stands out from the wall.
        f.box(7.05,0.2,1.35,0.42,-0.7,5.9,red);f.box(7.05,0.12,1.05,0.55,5.9,8.35,red);f.box(7.05,0.12,1.2,0.7,8.05,8.2,soldier);f.box(7.05,0.12,1.14,0.64,8.35,8.45,soldier)
        for x in [6.8,7.3] {f.rod(f.pos(x,0.12,8.45),f.pos(x,0.12,8.8),0.11,coping,8)}
        panels(s,apex:apex,low:low,peak:peak)
        s.pipe(0.35,0,4.1);s.pipe(5.9,3.0,5.9)
        // White extension at the back, seen from neighbouring gardens.
        SouthernRoad.lean(s,0.1,5.8,deep,deep+3.4,3.6,2.3,render,slate)
        on(s,plan(s,w,deep),plan(s,0,deep)) {r in
            for x in [1.9,4.4] {r.casement(x,1.1,3.0,4.1,2,1,2,joinery)}
        }
        s.done()
    }
    /// Solar panels on the slope that faces the barn.
    static func panels(_ s:Shell,apex:Double,low:Double,peak:Double) {
        func p(_ t:Double,_ d:Double,_ lift:Double)->V {s.at(apex*t,d,low+(peak-low)*t+lift)}
        for i in 0..<5 {for j in 0..<2 {
            let d=0.8+1.05*Double(i), t=0.24+0.33*Double(j)
            s.face([p(t,d,0.1),p(t,d+1.02,0.1),p(t+0.315,d+1.02,0.1),p(t+0.315,d,0.1)],0x1d2740,V(-s.u.x,1,-s.u.y))
            for k in 1..<4 {let y=t+0.315*Double(k)/4;s.face([p(y,d,0.108),p(y,d+1.02,0.108),p(y+0.006,d+1.02,0.108),p(y+0.006,d,0.108)],0x5a6680,V(-s.u.x,1,-s.u.y))}
        }}
    }
    /// The barn, now Nos 76 and 78, with one timber-framed entrance shared by both.
    static func oldBarn(_ world:World) {
        let s=Shell(world,barn,by(28.9,3.45),by(18.3,3.45)), f=s.f, w=s.w, deep=7.55, eave=4.2, peak=6.95, mid=w/2
        s.walls(eave,deep,red);s.roof(eave,peak,deep,slate,red,left:1,right:1,over:0.22)
        s.chequer(0.12,2.9,0.2,4.0,header,0.3,0.45);s.chequer(2.9,mid-1.45,1.95,4.0,header,0.3,0.45)
        s.chequer(mid-1.45,mid+1.45,2.55,4.0,header,0.3,0.45);s.chequer(mid+1.45,w-0.12,0.2,4.0,header,0.3,0.45)
        for x in [2.15,w-2.15] {
            s.casement(x,0.95,0.92,1.82,2,1,2,black,z:0.03);f.box(x,0.05,1.45,0.12,1.84,2.0,black)
        }
        // Two dark passages either side of a brick pier, under a curved brace.
        for m in [-1.0,1] {
            let x=mid+m*0.72
            f.panel(x,0.012,1.1,-0.5,2.2,0x17161a)
            for k in 0..<8 {f.box(x-0.44+0.125*Double(k),0.03,0.02,0.02,0.05,1.25,0x2f3034)};f.box(x,0.035,1.0,0.025,1.23,1.27,0x2f3034)
            f.box(mid+m*1.33,0.06,0.15,0.16,-0.5,2.25,black)
            s.board(P(mid+m*1.25,1.72),P(mid+m*0.62,2.2),0.09,0.17,0.06,black)
        }
        f.box(mid,0.04,0.32,0.1,-0.5,2.05,red);f.box(mid,0.09,3.1,0.2,2.22,2.42,black)
        f.box(w-0.1,0.05,0.2,0.12,3.9,4.15,soldier);s.pipe(w-0.12,0,4.0)
        // The garden side.
        on(s,plan(s,w,deep),plan(s,0,deep)) {r in
            for x in [1.4,3.5,6.9,9.1] {r.casement(x,1.1,2.95,3.95,2,1,1,black)}
            r.f.panel(3.1,0.02,1.9,0,2.1,0x1b1c20);r.casement(3.1,1.9,0.05,2.08,2,1,1,mahogany,z:0.03)
            r.casement(7.8,3.2,0.8,2.1,3,1,1,mahogany,z:0.03)
        }
        s.done()
    }
    /// Nos 82 and 80: two modern brick houses that step down from the barn.
    static func pairBeyond(_ world:World) {
        for (from,front,back,wide,eave,peak,frame) in [(38.8,5.85,11.9,5.0,4.45,6.75,mahogany),(33.8,4.95,11.0,6.9,4.8,7.1,black)] {
            let s=Shell(world,barn,by(from,front),by(from-wide,front)), f=s.f, deep=back-front
            s.walls(eave,deep,modern);s.roof(eave,peak,deep,slate,modern,over:0.2)
            f.box(2.45,0.012,4.9,0.03,2.45,2.68,soldier)
            for (lo,hi) in [(0.95,2.1),(3.25,4.35)] {s.casement(1.35,1.12,lo,hi,2,1,2,frame)}
            s.casement(4.2,0.45,3.35,4.35,1,1,2,frame)
            s.door(3.95,0.88,2.05,frame,frame,glazed:0.9,light:false,room:.home)
            canopy(s,3.15,4.85,0.85,2.3,2.85,slate,frame)
            for x in [3.3,4.7] {f.rod(f.pos(x,0.04,1.6),f.pos(x,0.75,2.2),0.045,frame,4)}
            for x in [2.45,2.9] {f.box(x,0.08,0.36,0.16,0.02,0.6,0x3b2b27)}
            s.pipe(0.12,0,eave-0.15)
            on(s,plan(s,4.9,deep),plan(s,0,deep)) {r in
                r.casement(1.7,1.7,3.2,4.2,3,1,2,frame);r.casement(3.9,0.45,3.35,4.2,1,1,1,frame)
                r.f.panel(2.0,0.02,2.0,0,2.1,0x1b1c20);r.casement(2.0,2.0,0.05,2.08,2,1,1,joinery,z:0.03)
            }
            s.done()
        }
    }
    /// A lean-to porch roof with dark boards.
    static func canopy(_ s:Shell,_ l:Double,_ r:Double,_ out:Double,_ low:Double,_ high:Double,_ tile:Int,_ board:Int) {
        s.face([s.at(l,-out,low),s.at(r,-out,low),s.at(r,0,high),s.at(l,0,high)],tile,V(0,1,0))
        s.face([s.at(l,-out,low-0.02),s.at(r,-out,low-0.02),s.at(r,0,high-0.02),s.at(l,0,high-0.02)],board,V(0,-1,0))
        for (x,d) in [(l,-1.0),(r,1.0)] {s.face([s.at(x,-out,low-0.18),s.at(x,0,low-0.18),s.at(x,0,high),s.at(x,-out,low)],board,v(s.u*d,0))}
        s.f.box((l+r)/2,out,r-l,0.05,low-0.18,low+0.02,board)
    }
    /// No. 74, painted white over brick, behind its wall. The front is inferred from its garden side.
    static func whiteHouse(_ world:World) {
        let s=Shell(world,white,P(-5.54,296.18),P(-12.39,294.37)), w=s.w, deep=13.1, f=s.f, tall=4.0, eave=4.8, peak=6.45
        s.walls(2.75,deep,render)
        s.gable(0,tall,eave,peak,deep,slate,render,boards:0x3a3431,over:0.2)
        for (x,d) in [(0.0,-1.0),(tall,1.0)] {s.face([s.at(x,0,2.7),s.at(x,deep,2.7),s.at(x,deep,eave),s.at(x,0,eave)],render,v(s.u*d,0))}
        for (d,o) in [(0.0,s.out),(deep,-s.out)] {
            s.face([s.at(0,d,2.7),s.at(tall,d,2.7),s.at(tall,d,eave),s.at(0,d,eave)],render,o)
            s.face([s.at(tall,d,2.7),s.at(w,d,2.7),s.at(tall,d,3.95)],render,o)
        }
        s.face([s.at(0,deep,eave),s.at(tall,deep,eave),s.at(tall/2,deep,peak)],render,-s.out)
        s.face([s.at(tall,-0.15,4.0),s.at(w+0.15,-0.15,2.75),s.at(w+0.15,deep+0.15,2.75),s.at(tall,deep+0.15,4.0)],slate,V(s.u.x,2,s.u.y))
        on(s,plan(s,w,deep),plan(s,0,deep)) {r in
            r.f.box(w/2,0.01,w,0.03,-0.7,2.3,red)
            for x in [1.5,w-1.9] {r.window(x,1.0,0.85,2.05,2,3,joinery,z:0.04)};r.casement(w-tall/2,1.2,3.1,4.2,2,2,2,joinery,z:0.03)
        }
        f.box(w/2,0.01,w,0.03,-0.7,2.3,red)
        s.bay(1.95,1.7,0.55,0.9,2.1,joinery,3,3,cap:slate,skirt:0.5);s.casement(tall/2,1.2,3.3,4.4,2,2,2,joinery,z:0.03)
        s.window(5.5,1.0,0.85,2.05,2,3,joinery,z:0.04)
        s.chimney(tall/2,5.4,5.8,7.6,2);s.done()
    }

    // MARK: The old library

    /// A white gabled hall behind a flat-roofed brick entrance, raised above the road.
    static func oldLibrary(_ world:World) {
        let s=Shell(world,library,P(18.63,292.32),P(14.72,299.31),rise:0.1), f=s.f, w=s.w, set=2.4, deep=15.8, eave=3.05, peak=4.75, flat=2.75, board=0x33302d, brick=0xb06548
        // The hall and its shallow felt roof.
        for (x,d) in [(0.0,-1.0),(w,1.0)] {s.face([s.at(x,set,-1.8),s.at(x,deep,-1.8),s.at(x,deep,eave),s.at(x,set,eave)],render,v(s.u*d,0))}
        s.face([s.at(0,deep,-1.2),s.at(w,deep,-1.2),s.at(w,deep,eave),s.at(w/2,deep,peak),s.at(0,deep,eave)],render,-s.out)
        s.face([s.at(0,set,-0.7),s.at(w,set,-0.7),s.at(w,set,eave),s.at(w/2,set,peak),s.at(0,set,eave)],render,s.out)
        for (x,o) in [(0.0,-1.0),(w,1.0)] {
            let edge=x+o*0.3, y=eave-0.13
            s.face([s.at(edge,set-0.55,y),s.at(edge,deep+0.2,y),s.at(w/2,deep+0.2,peak+0.05),s.at(w/2,set-0.55,peak+0.05)],0x494b4e,V(s.u.x*o,2,s.u.y*o))
            s.face([s.at(edge,set-0.55,y-0.03),s.at(w/2,set-0.55,peak+0.02),s.at(w/2,set,peak+0.02),s.at(edge,set,y-0.03)],joinery,V(0,-1,0))
            s.board(P(edge,y),P(w/2,peak+0.05),0.56-set,0.26,0.06,joinery,below:true)
            s.board(P(edge,y+0.05),P(w/2,peak+0.1),0.575-set,0.1,0.06,board,below:true)
            s.face([s.at(edge,set-0.55,y-0.2),s.at(edge,deep+0.2,y-0.2),s.at(edge,deep+0.2,y+0.02),s.at(edge,set-0.55,y+0.02)],joinery,v(s.u*o,0))
        }
        // Dark glass and white panels fill the gable above the flat roof.
        let z=0.02-set
        for i in 0..<10 {
            let l=0.55+0.69*Double(i), r=l+0.69, top={(x:Double)->Double in eave+(peak-eave)*(1-abs(x-w/2)/(w/2))-0.3}
            if min(top(l),top(r))<flat+0.12 {continue}
            let glass=(i>=3 && i<=5) || i==1 || i==8
            s.face([s.f.pos(l,z,flat+0.1),s.f.pos(r,z,flat+0.1),s.f.pos(r,z,top(r)),s.f.pos(l,z,top(l))],glass ? 0x1b1e24:joinery,s.out)
            f.box(l,z+0.02,0.07,0.05,flat+0.1,top(l),board)
        }
        f.box(w/2,z+0.02,6.9,0.05,flat+0.62,flat+0.68,board)
        // The entrance block, its porch on white posts and the glass bricks.
        func slab(_ l:Double,_ r:Double,_ near:Double,_ far:Double,_ y:Double) {
            f.box((l+r)/2,(near+far)/2,r-l,near-far,y,y+0.2,joinery);f.box((l+r)/2,(near+far)/2,r-l+0.06,near-far+0.06,y+0.2,y+0.27,board)
        }
        let block=[P(-2.6,-3.4),P(-2.6,2.6),P(3.0,2.6),P(3.0,-0.2)]
        for (a,b) in zip(block,block.dropFirst()) {
            let d=b-a, out=P(-d.y,d.x)/length(d)
            s.face([f.pos(a.x,a.y,-1.2),f.pos(b.x,b.y,-1.2),f.pos(b.x,b.y,flat),f.pos(a.x,a.y,flat)],brick,v(s.u*out.x+s.n*out.y,0))
        }
        slab(-2.8,5.2,3.0,-3.4,flat);slab(5.2,w+0.25,0.3,-set,flat)
        slab(-5.2,-2.6,1.9,0.1,flat-0.3)
        for (x,y) in [(3.3,2.8),(4.2,2.8),(5.0,2.8)] {f.box(x,y,0.1,0.1,-0.6,flat,joinery)}
        for x in [-5.0,-2.9] {for y in [0.3,1.75] {f.box(x,y,0.09,0.09,-0.9,flat-0.3,joinery)}}
        s.face([s.at(3.0,0.2,-0.7),s.at(5.2,0.2,-0.7),s.at(5.2,0.2,flat),s.at(3.0,0.2,flat)],render,s.out)
        s.casement(4.1,2.0,0.05,2.3,3,1,1,joinery,z:-0.17)
        s.face([s.at(5.2,0,-1.4),s.at(w,0,-1.4),s.at(w,0,flat),s.at(5.2,0,flat)],render,s.out)
        s.face([s.at(w,0,-1.6),s.at(w,set,-1.6),s.at(w,set,flat),s.at(w,0,flat)],render,v(s.u,0))
        f.box(6.5,0.03,2.25,0.07,0.2,2.3,board)
        for i in 0..<9 {for j in 0..<8 {f.panel(5.56+0.235*Double(i),0.075,0.2,0.29+0.245*Double(j),0.5+0.245*Double(j),(i*5+j*3)%7<3 ? 0xb8c4c4:0x9fb0b3)}}
        // Black oval sign without its lettering.
        f.box(1.7,2.62,0.62,0.05,1.0,2.0,0x1f2a24)
        // A strip of windows high in the long wall towards the road.
        on(s,plan(s,w,set),plan(s,w,deep)) {r in
            r.casement(4.4,4.2,1.75,2.6,5,1,1,joinery,z:0.03);r.casement(10.2,2.6,1.75,2.6,3,1,1,joinery,z:0.03);r.pipe(0.2,-1,2.8,0x9aa0a0)
        }
        // Steps, and a brick-walled ramp with grey rails.
        for k in 0..<4 {f.box(4.1,3.0+0.32*Double(k),2.0,0.34,-1.2,-0.02-0.16*Double(k),0x9a968c)}
        f.box(7.1,2.4,3.7,0.24,-1.8,0.35,brick);f.box(8.95,1.2,0.24,2.6,-1.9,0.35,brick)
        for (a,b) in [(P(5.3,2.4),P(8.95,2.4)),(P(8.95,2.4),P(8.95,0.1))] {
            for y in [0.75,1.15] {f.rod(f.pos(a.x,a.y,y),f.pos(b.x,b.y,y),0.03,0x5b6468,6)}
            for k in 0...3 {let p=a+(b-a)*(Double(k)/3);f.rod(f.pos(p.x,p.y,0.3),f.pos(p.x,p.y,1.15),0.03,0x5b6468,6)}
        }
        s.done()
    }

    // MARK: The corner of Mitchell Close

    /// The brick house at the corner of Mitchell Close, whose long roof comes down over the porch.
    static func mitchellCorner(_ world:World) {
        let k=normalize(P(0.464,-0.886)), out=P(-k.y,k.x), o=P(-215.46,-32.55), brick=0xb06548, clay=0x704739
        let s=Shell(world,corner,o+k*(-1.3)-out*2.7,o+k*7.9-out*2.7), w=s.w, f=s.f, deep=4.55, eave=5.4, peak=7.6, middle=2.0, l=1.3, r=6.4
        s.walls(eave,deep,brick);s.roof(eave,peak,deep,clay,brick,over:0.02,ridge:middle/deep)
        // The main slope runs on down to one storey.
        let z=2.7, low=eave-(peak-eave)/middle*z
        s.face([s.at(l,-z,-0.7),s.at(r,-z,-0.7),s.at(r,-z,low),s.at(l,-z,low)],brick,s.out)
        for (x,d) in [(l,-1.0),(r,1.0)] {s.face([s.at(x,-z,-0.7),s.at(x,0,-0.7),s.at(x,0,eave),s.at(x,-z,low)],brick,v(s.u*d,0))}
        s.face([s.at(l-0.2,-z-0.3,low-0.33),s.at(r+0.2,-z-0.3,low-0.33),s.at(r+0.2,0.05,eave+0.07),s.at(l-0.2,0.05,eave+0.07)],clay,V(0,1,0))
        f.box((l+r)/2,z+0.29,r-l+0.4,0.05,low-0.47,low-0.3,joinery)
        // A brick dormer with its own gable breaks the slope.
        let g=SouthernRoad.shifted(s,1.7)
        f.box(2.9,0.85,1.7,1.7,low,4.75,brick);g.gable(2.05,3.75,4.75,5.65,3.4,clay,brick,boards:joinery,z:0.01,over:0.15)
        g.casement(2.9,1.15,3.45,4.5,2,1,1,joinery,z:0.03);g.done();s.m.offset=s.base
        s.door(5.3,0.95,min(2.05,low-0.3),0xa0562c,joinery,light:false,z:z,room:.home)
        s.casement(2.9,1.7,0.9,min(2.0,low-0.4),3,1,1,joinery,z:z+0.02)
        s.casement(7.8,1.1,3.3,4.4,2,1,1,joinery);s.casement(7.8,1.4,0.9,2.05,2,1,1,joinery)
        SouthernRoad.lean(s,0.3,8.9,deep,deep+4.3,3.3,2.5,brick,clay)
        on(s,plan(s,w,deep),plan(s,0,deep)) {b in for x in [1.6,w-1.6] {b.casement(x,1.1,3.7,4.7,2,1,1,joinery)}}
        s.chimney(w-1.4,middle,7.0,8.6,2,width:0.8);s.done()
    }

    // MARK: Garden walls

    /// The road in one line, from the High Street to Chinnor Road.
    static func road(_ w:World)->[P] {
        var line=[P]()
        for start in [P(-166.96,-147.25),P(-144.71,157.56)] {
            guard let r=w.town.roads.first(where:{$0.name=="Southern Road" && $0.points.first==start}) else {return []}
            line += line.isEmpty ? r.points:Array(r.points.dropFirst())
        }
        return line
    }
    /// The piece of a line beside `a` to `b`, moved `d` to the right.
    static func beside(_ line:[P],_ a:P,_ b:P,_ d:Double)->[P] {
        func run(_ p:P)->Double {
            var best=(Double.infinity,0.0), s=0.0
            for (q,r) in zip(line,line.dropFirst()) {
                let l=distance(q,r), t=max(0,min(1,dot(p-q,r-q)/(l*l))), e=distance(p,q+(r-q)*t)
                if e<best.0 {best=(e,s+l*t)}
                s+=l
            }
            return best.1
        }
        func at(_ x:Double)->P {
            var s=x
            for (q,r) in zip(line,line.dropFirst()) {
                let l=distance(q,r);if s<=l {let u=(r-q)/l;return q+u*s+P(-u.y,u.x)*d};s-=l
            }
            return line.last!
        }
        let from=run(a), to=run(b), count=max(1,Int((abs(to-from)/4).rounded()))
        return (0...count).map{at(from+(to-from)*Double($0)/Double(count))}
    }
    /// Rubble under a sloping course of tiles, with brick piers at the ends.
    static func tiled(_ w:World,_ line:[P],_ high:Double,piers:Bool=true) {
        for (i,(a,b)) in zip(line,line.dropFirst()).enumerated() {
            w.barrier(a,b,0.18)
            let l=distance(a,b)
            w.parkMesh((a+b)/2,b-a) {f in
                let g=[a,b].map{w.survey.height($0)-w.survey.height((a+b)/2)}, low=g.min()!-0.4, top=(g[0]+g[1])/2+high
                f.box(0,0,l+0.04,0.34,low,top,stone);f.box(0,0,l+0.04,0.46,top,top+0.07,coping);f.box(0,0,l+0.04,0.22,top+0.07,top+0.15,coping)
                for (x,on) in [(-l/2,i==0),(l/2,i==line.count-2)] where on && piers {
                    f.box(x,0,0.42,0.42,low,top+0.12,red);f.box(x,0,0.5,0.5,top+0.12,top+0.2,coping)
                }
            }
        }
    }
    static func ground(_ w:World) {
        let line=road(w);guard line.count>10 else {return}
        func rubble(_ a:P,_ b:P,_ d:Double,_ high:Double) {
            Priestend.rubbleWall(w,beside(line,a,b,d),high,grey,cap:0xa39a88)
        }
        // Opposite No. 1, before the first drive on the west side.
        rubble(P(-176,-132),P(-191,-113.5),5.0,1.75)
        // The brick wall beside the gate of No. 1, drawn in SouthernRoad.swift, stops the bike.
        w.barrier(P(-174.9,-123.8),P(-177.8,-117.5),0.1)
        // The east side at the bend, broken by the drives of Nos 43 and 45.
        rubble(P(-221,34),P(-222.5,51),-5.0,1.15)
        rubble(P(-222.5,61.5),P(-208,88.5),-5.0,1.15)
        // Before the house at the road's edge by the roundabout.
        rubble(P(-173.5,125),P(-166.5,133),-5.0,1.3)
        // The long wall of Sharman Beer Court, from the roundabout to the lane.
        let court=[P(-152.0,173.4),P(-145.5,172.0),P(-139.4,172.6),P(-129.0,183.2),P(-117.6,195.0),P(-106.2,207.2),P(-104.7,209.8),P(-107.0,221.0),P(-110.4,238.0)]
        Priestend.rubbleWall(w,court,1.6,grey,cap:0xa39a88)
        // Brick round the garden of No. 63.
        Priestend.rubbleWall(w,[P(-112.0,158.6),P(-124.6,158.2),P(-129.0,161.0),P(-130.0,166.0),P(-129.2,170.2),P(-127.0,172.0)],1.85,0xb06548,cap:coping)
        // The south side: tiled walls between the drives and garden paths.
        for (a,b,h) in [(P(-86.8,224.6),P(-79.4,231.8),0.75),(P(-73.4,235.0),P(-68.0,240.6),1.1),(P(-62.0,245.7),P(-59.8,247.9),1.1),
                        (P(-54.8,252.4),P(-53.0,254.8),1.1),(P(-51.6,256.0),P(-48.6,257.7),1.1),(P(-43.8,261.4),P(-42.6,263.6),1.1),
                        (P(-41.2,264.8),P(-38.8,266.9),1.1),(P(-32.8,270.6),P(-31.3,272.6),1.1),(P(-29.9,273.8),P(-24.4,278.0),1.1)] {
            tiled(w,beside(line,a,b,3.35),h)
        }
        // No. 74 stands behind a taller wall with a boarded gate.
        tiled(w,[by(8.7,3.75),by(4.6,3.6)],1.75,piers:false);tiled(w,[by(3.5,3.6),by(-3.2,3.6)],1.75)
        w.parkMesh(by(4.05,3.6),by(3,3.6)-by(5,3.6)) {f in
            f.box(0,0,1.1,0.05,0.05,1.7,0x8b7f6c);for y in [0.35,1.35] {f.box(0,0.04,1.05,0.04,y,y+0.12,0x73685a)}
        }
        w.barrier(by(3.5,3.6),by(4.6,3.6),0.1)
        // Rubble with a brick top in front of Nos 80 and 82, and the path behind it.
        tiled(w,[by(38.6,3.6),by(34.3,3.6),by(30.1,3.6)],0.95)
        LocalStreets.pave(w,[by(38.6,3.8),by(38.6,5.85),by(28.95,5.85),by(28.95,3.8)],0.05,0xaba18e,.stone,market:false)
        w.barrier(by(18.3,3.45),by(28.9,3.45),0.05)
        // In front of the old library the footway runs beside a stone wall.
        let front=[P(6.6,294.7),P(12.31,300.56),P(32.55,320.1),P(41.02,329.22),P(45.4,335.59)]
        Priestend.rubbleWall(w,front,1.05,stone,cap:0x9b917e)
        // Block paving round the corner house at Mitchell Close.
        LocalStreets.pave(w,[P(-214.9,-32.2),P(-212.8,-31.2),P(-210.7,-38.6),P(-212.9,-39.9)],0.05,0x98675a,.stone,market:false)
        // Green railings beside the recreation ground.
        rail(w,beside(line,P(-222.1,22),P(-230.4,68),3.5))
    }
    static func rail(_ w:World,_ line:[P]) {
        let green=0x2f5a3c
        for (a,b) in zip(line,line.dropFirst()) {
            w.barrier(a,b,0.06)
            w.parkMesh((a+b)/2,b-a) {f in
                let l=distance(a,b), d=(w.survey.height(b)-w.survey.height(a))/l
                for y in [0.12,1.0] {f.rod(f.pos(-l/2,0,y-d*l/2),f.pos(l/2,0,y+d*l/2),0.022,green,4)}
                let n=max(2,Int(l/0.16))
                for k in 0...n {let x=l*(Double(k)/Double(n)-0.5), post=k%14==0;f.box(x,0,post ? 0.06:0.016,post ? 0.06:0.016,x*d+(post ? -0.2:0.12),x*d+(post ? 1.08:1.0),green)}
            }
        }
    }
}
