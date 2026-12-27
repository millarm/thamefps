import Foundation
import simd

/// Bell Lane from the offices to No. 8, the houses that face the cricket
/// ground at Lashlake, and the cricket pavilion. Fronts, openings and colours
/// are read by eye from photographs. notes/BellLaneFronts.md lists them.
///
/// Distances are metres in the frame of one front: x from its left end as seen
/// from outside, z towards the viewer.
enum BellLaneFronts {
    static let white=0xeeeae0, render=0xeee9df, black=0x26262a, clay=0x854d3d, brown=0x704739, slate=0x554847
    static let red=0x9f4f37, orange=0x98533d, mixed=0x9d5740, dark=0x6b4c44, grey=0x928678, trim=0x9b4832, stone=0xc39d69, green=0x2f6b57, straw=0x8a7d68
    static let seven=152499061, six=152499064, eight=152667000
    static let offices=152499548, middle=152498506, west=152498406, yard=1038773698, annexe=1038773699
    static let lashlake=9630024001, barn=9630006001, store=9630000001, court=9630012001, link=9630018001
    static let pavilion=1236368343, cleared=734240242

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case seven:numberSeven(w)
        case six:numberSix(w)
        case eight:numberEight(w)
        case offices:officeBlock(w)
        case middle:laneRange(w)
        case yard:numberThirteen(w)
        case annexe:fifteenA(w)
        case lashlake:lashlakeHouse(w);woolWarehouse(w);jasmineCottage(w)
        case barn:barnRange(w,b.id,P(-112.4,-473.1),P(-95.4,-477.1),3.95,4.15,5.85)
        case store:barnRange(w,b.id,P(-113.1,-477.0),P(-96.0,-481.0),4.4,3.5,5.8)
        case court:
            let h=House(w,b.id,P(-111.1,-466.3),P(-104.2,-467.9)), s=h.shell(0,h.p.width)
            Priestend.range(s,2.2,4.3,6.7,orange,brown);let l=h.left(0,0,6.7);casements(l,3.6,1.2,0.9,1.9);h.done()
        case link:barnWing(w)
        case pavilion:cricketPavilion(w)
        // The map still shows a block here, but the ground has been cleared.
        case cleared:
            for k in Array(w.grid.keys) {w.grid[k]?.removeAll{$0.id==cleared}}
            for q in track {Areas.cover(q)}
        // Drawn with the rest of the range along the lane.
        case west:break
        default:return false
        }
        return true
    }
    static func clear(_ fronts:inout [Int:Home]) {
        for id in [seven,six,eight,offices,middle,west,yard,annexe,lashlake,barn,store,court,link,pavilion,cleared] {
            guard let h=fronts[id] else {continue}
            fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
        }
    }
    /// The survey cut the corner of Jasmine Cottage, whose end wall is square.
    static func fit(_ survey:inout Survey) {
        for i in survey.buildings.indices where survey.buildings[i].id==lashlake {
            let b=survey.buildings[i], u=normalize(P(-72.7,-465.4)-P(-109.5,-457.8)), n=P(-u.y,u.x)
            func at(_ x:Double,_ z:Double)->P {P(-109.5,-457.8)+u*x+n*z}
            survey.buildings[i]=Building(id:b.id,name:b.name,points:[at(0,-8.4),at(0,0),at(37.5,0),at(37.5,-7.6),at(26,-8.4)],height:b.height)
        }
    }

    // MARK: Shared parts

    /// Every wall of one building, so that no height is left behind on a tile.
    final class House {
        let p:Priestend.Plan
        private var all=[Shell]()
        init(_ w:World,_ id:Int,_ a:P,_ b:P) {p=Priestend.Plan(w,id,a,b)}
        private func keep(_ s:Shell)->Shell {all.append(s);return s}
        func shell(_ x0:Double,_ x1:Double,_ z:Double=0)->Shell {keep(p.shell(x0,x1,z))}
        func left(_ x:Double,_ z:Double,_ depth:Double)->Shell {keep(p.left(x,z,depth))}
        func right(_ x:Double,_ z:Double,_ depth:Double)->Shell {keep(p.right(x,z,depth))}
        func back(_ x0:Double,_ x1:Double,_ z:Double)->Shell {keep(p.back(x0,x1,z))}
        func done() {for s in all {s.done()}}
    }
    /// Places for leaves, each worked out from its number.
    static func spots(_ count:Int,_ at:(Double)->(Double,Double,Double))->[(Double,Double,Double)] {(0..<count).map{at(Double($0))}}
    /// A window under a shallow arch of red bricks.
    static func arched(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int=2,_ rows:Int=3,_ frame:Int=white,sill:Int?=nil) {
        s.window(x,width,low,high,cols,rows,frame,head:.arch,trim:trim,sill:sill)
    }
    /// The same arch over side-by-side casements.
    static func casements(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ parts:Int=2,_ cols:Int=2,_ rows:Int=3,_ frame:Int=white) {
        s.casement(x,width,low,high,parts,cols,rows,frame)
        for i in 0..<7 {s.f.box(x+(Double(i)-3)*(width+0.1)/7,0.01,(width+0.1)/7-0.015,0.03,high+0.01,high+0.2,trim)}
    }
    /// A tiled porch roof on curved brackets.
    static func porch(_ s:Shell,_ x:Double,_ half:Double=0.85) {
        s.gable(x-half,x+half,2.42,3.2,0.02,brown,render,boards:black,z:0.8,over:0.08)
        s.f.box(x,0.8,half*2+0.1,0.1,2.36,2.5,black);s.f.box(x,0.82,0.1,0.06,2.5,3.1,black)
        for k in [-1.0,1] {
            s.board(P(x+k*0.1,2.55),P(x+k*0.42,2.82),0.84,0.08,0.03,black)
            s.f.box(x+k*(half-0.08),0.42,0.1,0.8,2.34,2.44,black)
            s.f.rod(s.f.pos(x+k*(half-0.08),0.05,1.5),s.f.pos(x+k*(half-0.08),0.3,2.05),0.05,black,5)
            s.f.rod(s.f.pos(x+k*(half-0.08),0.3,2.05),s.f.pos(x+k*(half-0.08),0.74,2.38),0.05,black,5)
        }
    }
    /// A boarded green door in a white frame.
    static func cottageDoor(_ s:Shell,_ x:Double,step:Double=0.1) {
        s.door(x,0.95,2.15,green,white,light:false,step:step);porch(s,x)
        s.f.box(x,0.06,0.2,0.02,1.62,1.82,0x344451)
    }
    /// Horizontal boards over a wall that is already there.
    static func boarded(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,z:Double=0.012,gap:Double=0.2) {
        for y in stride(from:low,to:high-0.03,by:gap) {s.f.box((x0+x1)/2,z,x1-x0,0.03,y,y+0.03,0x131315)}
    }
    /// A steep lower slope and a flatter upper one. A hipped end leans in, any other is a wall.
    static func mansard(_ s:Shell,_ depth:Double,_ eave:Double,_ fold:Double,_ inset:Double,_ peak:Double,_ tile:Int,_ wall:Int,left:Bool=false,right:Bool=false,over:Double=0.22) {
        let w=s.w, mid=depth/2, up=V(0,1,0), drop=(fold-eave)/inset*over*0.5
        let l=(left ? inset*0.8:-0.08, left ? inset*0.8+1.6:-0.08), r=(right ? w-inset*0.8:w+0.08, right ? w-inset*0.8-1.6:w+0.08)
        for back in [false,true] {
            func o(_ x:Double,_ d:Double,_ y:Double)->V {s.at(x,back ? depth-d:d,y)}
            let out=back ? -s.out:s.out
            s.face([o(-0.08,-over,eave-drop),o(w+0.08,-over,eave-drop),o(r.0,inset,fold),o(l.0,inset,fold)],tile,out+up)
            s.face([o(l.0,inset,fold),o(r.0,inset,fold),o(r.1,mid,peak),o(l.1,mid,peak)],tile,up)
        }
        for (hip,x,q,k) in [(left,0.0,l,-1.0),(right,w,r,1.0)] {
            if hip {
                s.face([s.at(x+k*0.08,-over,eave-drop),s.at(x+k*0.08,depth+over,eave-drop),s.at(q.0,depth-inset,fold),s.at(q.0,inset,fold)],tile,V(s.u.x*k,1,s.u.y*k))
                s.face([s.at(q.0,inset,fold),s.at(q.0,depth-inset,fold),s.at(q.1,mid,peak)],tile,V(s.u.x*k,1,s.u.y*k))
            } else {
                s.face([s.at(x,0,eave),s.at(x,depth,eave),s.at(x,depth-inset,fold),s.at(x,mid,peak),s.at(x,inset,fold)],wall,v(s.u*k,0))
            }
        }
        s.f.box(w/2,over-0.03,w+0.12,0.05,eave-drop-0.14,eave-drop,black)
        s.f.rod(s.f.pos(-0.08,over+0.05,eave-drop-0.05),s.f.pos(w+0.08,over+0.05,eave-drop-0.05),0.06,black,6)
        s.ridgeTiles(s.at(l.1,mid,peak),s.at(r.1,mid,peak),tile)
    }
    /// A clipped hedge with a solid heart.
    static func hedge(_ s:Shell,_ x0:Double,_ x1:Double,_ z:Double,_ width:Double,_ high:Double) {
        s.f.box((x0+x1)/2,z,x1-x0,width,-0.5,high,0x3b5c27)
        let count=max(1,Int((x1-x0)/0.6))
        let spots:[(Double,Double,Double)]=(0..<count).flatMap{i->[(Double,Double,Double)] in
            let x=x0+(Double(i)+0.5)*(x1-x0)/Double(count)
            return [(x,z+width/2,high*0.3),(x,z+width/2,high*0.72),(x,z,high)]
        }
        s.leaves(spots,0.36,12,[0x3f6029,0x4c7030,0x587c36])
        s.world.barrier(s.f.point(x0,z),s.f.point(x1,z),width/2)
    }
    /// Hooped railings between posts.
    static func railings(_ s:Shell,_ x0:Double,_ x1:Double,_ z:Double,_ tint:Int,low:Double=0) {
        let count=Int(((x1-x0)/0.16).rounded()), step=(x1-x0)/Double(count)
        for i in 0...count {
            let x=x0+Double(i)*step
            if i%14==0 || i==count {s.f.box(x,z,0.07,0.07,low-0.4,low+1.05,tint)} else {s.f.rod(s.f.pos(x,z,low+0.1),s.f.pos(x,z,low+0.88),0.01,tint,4)}
            if i%2==0 && i<count {
                s.f.rod(s.f.pos(x,z,low+0.88),s.f.pos(x+step/2,z,low+0.96),0.01,tint,4);s.f.rod(s.f.pos(x+step/2,z,low+0.96),s.f.pos(x+step,z,low+0.88),0.01,tint,4)
            }
        }
        for y in [0.12,0.72] {s.f.rod(s.f.pos(x0,z,low+y),s.f.pos(x1,z,low+y),0.014,tint,4)}
        s.world.barrier(s.f.point(x0,z),s.f.point(x1,z),0.05)
    }

    // MARK: Nos 6 to 8 Bell Lane

    /// No. 7: a brick gable with a black bay and a yellow door, then the thatched part.
    static func numberSeven(_ w:World) {
        let h=House(w,seven,P(-81.0,-185.0),P(-78.4,-196.7)), wide=h.p.width, g=6.3, deep=6.0
        let a=h.shell(0,g);Priestend.wing(a,4.6,8.3,deep,orange,brown,boards:0x4a3a32,over:0.08)
        // The plinth stops at the door.
        a.f.box(2.5,0.02,5.0,0.07,-0.7,0.72,black)
        Priestend.sash(a,3.1,0.72,6.1,6.95,2,2);arched(a,3.1,1.3,3.25,4.65,4,4)
        a.bay(3.1,1.7,0.32,0.95,2.2,black,3,4,cap:brown,skirt:0.3,cant:0.35,capRise:0.34)
        a.door(5.55,0.78,2.45,0xd8b53c,white,step:0.08)
        let t=h.shell(g,wide);t.walls(4.75,deep,dark);Priestend.thatch(t,0.25,t.w,deep,4.65,8.0,straw,wall:orange)
        t.plinth(0.7,black);t.band(0,t.w,2.75,0.16,trim,out:0.03)
        arched(t,0.62,0.44,0.85,2.2,2,4,white,sill:black);casements(t,2.75,1.35,0.95,2.2,3,2,3);casements(t,2.75,1.35,3.35,4.35,3,1,2)
        for (y,k) in [(0.87,2.2),(3.27,1.5)] {t.f.box(2.75,0.05,k*0.72,0.14,y-0.06,y+0.02,black)}
        Priestend.stack(t,t.w-0.7,deep/2,7.3,9.3,1,orange,0.8)
        let n=h.right(wide,0,deep);n.casement(4.6,0.7,4.9,5.7,1,2,2)
        let b=h.back(0,wide,-deep);b.casement(2.0,1.2,3.3,4.3,2,2,2);b.casement(2.2,1.3,1.0,2.1,2,2,3)
        h.done()
    }
    /// No. 6 runs back from the gable, and looks south over its drive.
    static func numberSix(_ w:World) {
        let h=House(w,six,P(-99.2,-188.8),P(-81.0,-185.0)), wide=h.p.width, deep=6.45, sage=0x9fb09c
        let a=h.shell(0,7.6);Priestend.range(a,4.75,8.0,deep,orange,brown)
        let c=h.shell(7.6,12.75);Priestend.range(c,4.65,7.95,deep,orange,brown)
        let s=h.shell(0,wide,0.01)
        // A kitchen with its own sloping roof stands forward at the far end.
        let k=h.shell(2.3,7.6,2.1);k.walls(2.1,2.1,orange)
        k.face([k.at(-0.15,-0.2,2.05),k.at(k.w+0.15,-0.2,2.05),k.at(k.w+0.15,2.1,3.15),k.at(-0.15,2.1,3.15)],brown,V(0,1,0))
        for x in [0.0,k.w] {k.face([k.at(x,0,2.1),k.at(x,2.1,2.1),k.at(x,2.1,3.1)],orange,v(k.u*(x==0 ? -1:1),0))}
        k.casement(3.0,2.2,0.85,1.95,3,2,3,sage)
        let e=h.left(2.3,2.1,2.1);e.door(1.1,0.8,1.95,sage,white,glazed:0.9,light:false,room:.home)
        s.casement(5.9,1.0,3.45,4.35,2,1,2,sage)
        // The dormer, and a tiled canopy over the bay and the door.
        s.dormer(8.9,1.75,0.5,5.35,6.6,brown,brown,3,3,rise:0.85,deep:2.2,boards:0x7e4a38)
        s.face([s.at(8.0,-1.45,2.3),s.at(13.3,-1.45,2.3),s.at(13.0,0,3.0),s.at(8.3,0,3.0)],brown,V(0,1,0));s.f.box(10.65,1.4,5.3,0.07,2.18,2.33,black)
        s.f.box(13.1,1.3,0.14,0.14,-0.4,2.25,black)
        s.bay(9.4,2.2,0.85,0.85,2.05,sage,4,3,cap:brown,skirt:0.12,cant:0.45,capRise:0.05);s.f.box(9.4,0.38,1.4,0.75,-0.4,0.72,0xe6dcc6)
        s.door(11.7,0.9,2.05,sage,white,light:false,step:0.1)
        for x in [9.4,11.8] {Priestend.sash(s,x,1.05,3.2,4.4,4,4)};arched(s,14.4,1.0,3.2,4.45,4,4);arched(s,14.4,1.0,0.85,2.2,4,4,black)
        s.pipe(8.0,0.1,4.5,black);s.pipe(15.4,0.1,4.5,black)
        Priestend.stack(a,7.3,deep/2,7.4,9.4,2,orange,0.95);Priestend.stack(c,4.9,deep/2,7.4,9.7,2,orange,1.1)
        s.leaves(spots(16){i in let x:Double=13.35+0.35*sin(i*2.1);return (x,0.12,0.4+i*0.25)},0.34,22,[0x4c6b35,0x5d7d3e,0x3f5a2f])
        let f=h.left(0,0,deep);f.casement(2.2,1.2,3.4,4.4,2,2,2,sage);f.casement(4.4,1.4,0.2,2.1,2,2,4,sage)
        let n=h.back(0,12.75,-deep);for x in [2.0,5.6,9.6] {n.casement(x,1.2,3.3,4.3,2,2,2);n.casement(x,1.3,1.0,2.1,2,2,3)}
        h.done()
    }
    /// No. 8: white rubble under a folded slate roof, with a way through at one end.
    static func numberEight(_ w:World) {
        let h=House(w,eight,P(-78.4,-196.7),P(-75.2,-206.1)), wide=h.p.width, deep=6.0, way=2.05, eave=2.5
        let a=h.shell(way,wide);a.walls(eave,deep,render);a.f.box(a.w/2,0.025,a.w,0.09,-0.7,0.55,black)
        let s=h.shell(0,wide);mansard(s,deep,eave,4.35,1.05,5.75,slate,render,over:0.34)
        s.f.box(wide/2,0.06,wide,0.12,eave-0.32,eave,black)
        s.face([s.at(0,0,eave-0.05),s.at(way,0,eave-0.05),s.at(way,deep,eave-0.05),s.at(0,deep,eave-0.05)],0x4a4540,V(0,-1,0))
        for k in [0.0,-deep] {for (x,q) in [(0.08,1.0),(way-0.08,-1.0)] {
            s.f.rod(s.f.pos(x,k-0.02,1.55),s.f.pos(x+q*0.22,k-0.02,1.98),0.075,black,5);s.f.rod(s.f.pos(x+q*0.22,k-0.02,1.98),s.f.pos(x+q*0.75,k-0.02,2.24),0.075,black,5)
        }}
        // A long dormer with three white casements between slates.
        let l=2.9, r=7.0, d=0.42, low=2.95, high=4.15
        s.face([s.at(l,d,low),s.at(r,d,low),s.at(r,d,high),s.at(l,d,high)],0x3b3e44,s.out)
        s.face([s.at(l-0.08,d-0.12,high),s.at(r+0.08,d-0.12,high),s.at(r+0.08,2.4,5.35),s.at(l-0.08,2.4,5.35)],slate,V(0,1,0))
        for (x,k) in [(l,-1.0),(r,1.0)] {s.face([s.at(x,d,low),s.at(x,d,high),s.at(x,2.3,5.3),s.at(x,1.05,4.35)],0x3b3e44,v(s.u*k,0))}
        s.f.box((l+r)/2,0.1-d,r-l+0.16,0.06,high-0.1,high+0.02,black)
        s.casement(l+0.75,1.2,3.1,3.98,3,1,2,z:0.02-d);s.casement(l+2.2,0.95,3.1,3.98,2,1,2,z:0.02-d);s.casement(l+3.45,0.95,3.1,3.98,2,1,2,z:0.02-d)
        for x in [0.95,1.5] {a.window(x,0.34,1.35,1.95,1,1)};a.casement(5.0,0.95,1.05,2.0,2,1,2)
        a.pipe(a.w-0.12,0,2.2,black)
        // The chimney climbs the far gable, painted white below its brick head.
        let e=h.right(wide,0,deep);e.f.box(deep/2,0.1,1.0,0.3,-0.6,5.4,render);Priestend.stack(s,wide-0.35,deep/2,5.2,6.9,1,orange,0.8)
        let b=h.back(way,wide,-deep);b.casement(2.2,1.2,1.0,2.0,2,2,2);b.door(4.4,0.85,2.0,0x3b3f43,white,light:false);b.casement(6.4,1.2,1.0,2.0,2,2,2)
        h.done()
    }

    // MARK: The offices beside the lane

    /// Built where the bus garage stood: a white upper floor over recessed brick.
    static func officeBlock(_ w:World) {
        let h=House(w,offices,P(-130.5,-154.6),P(-108.6,-152.3)), wide=h.p.width, x0=10.3, deep=18.2, side=8.75, eave=5.3, floor=2.75, frame=0x2f3135
        // Ground floor, set back under the overhang to the south and east.
        let g=h.shell(0,wide-0.6,-0.6);g.walls(floor,side-0.6,red);let k=h.shell(x0,wide-0.6,-0.6);k.walls(floor,deep-0.6,red)
        let u=h.shell(0,wide), v0=h.shell(x0,wide), up=V(0,1,0)
        func ring(_ s:Shell,_ d:Double) {
            s.face([s.at(0,0,floor),s.at(s.w,0,floor),s.at(s.w,0,eave),s.at(0,0,eave)],render,s.out);s.face([s.at(0,d,floor),s.at(s.w,d,floor),s.at(s.w,d,eave),s.at(0,d,eave)],render,-s.out)
            for (x,q) in [(0.0,-1.0),(s.w,1.0)] {s.face([s.at(x,0,floor),s.at(x,d,floor),s.at(x,d,eave),s.at(x,0,eave)],render,v(s.u*q,0))}
            s.face([s.at(0,0,floor),s.at(s.w,0,floor),s.at(s.w,d,floor),s.at(0,d,floor)],0xb9b4a8,-up)
        }
        ring(u,side);ring(v0,deep)
        // The tiles rise from every side to a sunk flat with the air plant on it.
        let q=4.0, top=8.6, tile=0x774736
        u.face([u.at(-0.05,-0.3,eave-0.3),u.at(x0+q,-0.3,eave-0.3),u.at(x0+q,side/2,top),u.at(-0.05,side/2,top)],tile,up)
        u.face([u.at(-0.05,side+0.3,eave-0.3),u.at(x0+q,side+0.3,eave-0.3),u.at(x0+q,side/2,top),u.at(-0.05,side/2,top)],tile,up)
        u.face([u.at(0,0,eave),u.at(0,side,eave),u.at(0,side/2,top)],render,v(-u.u,0));u.ridgeTiles(u.at(0,side/2,top),u.at(x0+q,side/2,top),tile)
        let i=[(q,q),(v0.w-q,q),(v0.w-q,deep-q),(q,deep-q)], o=[(-0.3,-0.3),(v0.w+0.3,-0.3),(v0.w+0.3,deep+0.3),(-0.3,deep+0.3)]
        for j in 0..<4 {
            let n=(j+1)%4, c=v0.at(v0.w/2,deep/2,0), e=v0.at((o[j].0+o[n].0)/2,(o[j].1+o[n].1)/2,0)
            v0.face([v0.at(o[j].0,o[j].1,eave-0.3),v0.at(o[n].0,o[n].1,eave-0.3),v0.at(i[n].0,i[n].1,top),v0.at(i[j].0,i[j].1,top)],tile,normalize(e-c)+up)
            v0.face([v0.at(i[j].0,i[j].1,top),v0.at(i[n].0,i[n].1,top),v0.at(i[n].0,i[n].1,top-0.7),v0.at(i[j].0,i[j].1,top-0.7)],0x55575a,normalize(c-e))
        }
        v0.face(i.map{v0.at($0.0,$0.1,top-0.7)},0x6d7072,up)
        for j in 0..<5 {v0.f.box(4.9+Double(j%2)*1.7,-5.6-Double(j)*1.5,1.0,0.7,top-0.7,top+0.25,0xc9cbc9)}
        for s in [u] {s.f.box(s.w/2,0.3,s.w+0.4,0.1,eave-0.42,eave-0.24,black)}
        // Tall narrow windows in an even row.
        func row(_ s:Shell,_ a:Double,_ b:Double) {
            let count=Int((b-a)/1.35), step=(b-a)/Double(count)
            for j in 0..<count {s.window(a+(Double(j)+0.5)*step,0.52,3.45,4.7,1,1,frame,sill:frame)}
        }
        row(u,0.5,wide-0.4)
        let e=h.right(wide,0,deep);row(e,0.5,deep-0.5);e.f.box(deep/2,0.3,deep+0.4,0.1,eave-0.42,eave-0.24,black)
        let n=h.back(x0,wide,-deep);row(n,1.0,n.w-1.0);let m=h.back(0,x0,-side);row(m,1.0,x0-0.8);let l=h.left(x0,-side,deep-side);row(l,0.8,l.w-0.6)
        for x in [2.2,5.6,9.4,13.2,16.8] {WenmanRoad.pane(g,x,1.5,0.85,2.2,2,frame)}
        let c=h.right(wide-0.6,-0.6,deep-0.6);for x in [2.4,5.8,13.0,16.0] {WenmanRoad.pane(c,x,1.5,0.85,2.2,2,frame)};WenmanRoad.entrance(c,9.4,1.7,2.3,frame)
        // Brick piers carry the corners of the overhang.
        for x in [0.25,x0,wide-0.25] {u.f.box(x,-0.25,0.45,0.45,-0.7,floor,red)}
        u.pipe(0.15,0,eave-0.4,black)
        h.done()
    }

    // MARK: Nos 13 to 16 Bell Lane and the office at 15A

    static func laneRange(_ w:World) {
        let h=House(w,middle,P(-88.6,-138.9),P(-101.2,-136.8)), wide=h.p.width, deep=4.6, eave=5.05, peak=7.35
        let s=h.shell(0,wide);Priestend.range(s,eave,peak,deep,mixed,brown,left:1,right:1)
        // No. 15 is behind the first porch and No. 16 behind the second.
        arched(s,1.35,0.5,3.55,4.6,2,3);arched(s,2.95,0.55,3.45,4.65,2,4);casements(s,4.95,1.25,3.4,4.55);arched(s,8.15,0.65,3.35,4.65,2,4);arched(s,11.0,0.8,3.35,4.65,2,4)
        cottageDoor(s,2.95);cottageDoor(s,8.15,step:0.42);casements(s,5.1,1.3,0.95,2.2);casements(s,11.0,1.5,0.9,2.2)
        for x in [2.95,8.15] {s.f.box(x+0.85,0.05,0.16,0.03,1.55,1.68,0xf0eee6)}
        s.f.box(8.15,0.75,1.7,1.4,-0.6,0.34,0x8a4a38)
        s.pipe(0.95,0,eave-0.2,black);s.pipe(wide-0.35,0,eave-0.2,black)
        Priestend.stack(s,6.6,deep*0.62,6.4,9.0,1,red,0.75)
        railings(s,1.7,7.2,1.35,green);railings(s,9.1,10.0,1.35,green)
        s.leaves(stride(from:1.9,to:4.0,by:0.35).map{($0,0.95,0.45)},0.42,34,[0x4c6b35,0x7d9a45,0xb9b956,0x3f5a2f])
        let e=h.right(wide,0,deep);arched(e,1.7,0.6,3.4,4.6,2,4)
        // The courtyard side has French windows.
        let b=h.back(0,wide,-deep);casements(b,1.7,1.25,3.4,4.5);casements(b,10.6,1.25,3.4,4.5)
        // Towards the yard an arched way leads under the end of the range.
        let y=h.left(0,0,deep)
        y.f.panel(1.05,0.015,1.1,-0.4,1.9,0x2a2624);y.f.arch(1.05,0.016,1.88,0,0,0.55,0x2a2624);y.f.arch(1.05,0.02,1.88,0.55,0.3,0.2,trim)
        for x in stride(from:0.65,to:1.5,by:0.13) {y.f.rod(y.f.pos(x,0.04,0.05),y.f.pos(x,0.04,1.9),0.012,black,4)}
        arched(y,0.95,0.55,3.45,4.55,2,3);arched(y,2.6,0.9,3.35,4.55,2,3);arched(y,3.2,0.9,0.95,2.1,3,3)
        h.done()
    }
    /// Nos 12 and 13 face the yard. No. 13 is the one photographed.
    static func numberThirteen(_ w:World) {
        let h=House(w,yard,P(-90.8,-121.4),P(-87.8,-134.4)), wide=h.p.width, deep=5.85, eave=4.8, peak=7.2
        let s=h.shell(0,wide);Priestend.range(s,eave,peak,deep,mixed,brown)
        for (door,pair,small) in [(10.8,8.75,12.4),(2.6,4.65,1.0)] {
            cottageDoor(s,door);casements(s,pair,1.3,0.9,2.2);casements(s,pair,1.0,3.35,4.45,2,2,3);arched(s,door,0.6,3.35,4.45,2,3);arched(s,small,0.55,3.35,4.45,2,3)
        }
        s.pipe(wide-0.15,0,eave-0.2,black);s.pipe(6.7,0,eave-0.2,black)
        Priestend.stack(s,6.9,deep*0.6,6.4,8.6,1,red,0.7)
        // A low brick wall with railings on it.
        for (a,b) in [(0.0,2.0),(3.2,10.2),(11.4,wide-0.3)] {
            s.f.box((a+b)/2,1.5,b-a,0.24,-0.6,0.28,red);w.barrier(s.f.point(a,1.5),s.f.point(b,1.5),0.1)
        }
        railings(s,3.4,8.0,1.5,green,low:0.22)
        let c=h.back(0,wide,-deep);for x in [2.2,5.4,8.6,11.6] {casements(c,x,1.2,3.35,4.45)};for x in [2.2,8.6] {casements(c,x,1.35,0.15,2.15,2,2,5)};for x in [5.4,11.6] {casements(c,x,1.3,0.95,2.15)}
        let e=h.left(0,0,deep);arched(e,deep/2,0.7,3.4,4.5,2,3)
        h.done()
    }
    /// 15A: one low room with a hipped roof and a rounded corner by the porch.
    static func fifteenA(_ w:World) {
        let h=House(w,annexe,P(-83.5,-143.3),P(-89.2,-142.3)), wide=h.p.width, deep=5.3, eave=2.6, r=0.7
        let s=h.shell(0,wide), up=V(0,1,0)
        // Walls, with the corner nearest the porch turned in an arc.
        s.face([s.at(0,0,-0.7),s.at(wide-r,0,-0.7),s.at(wide-r,0,eave),s.at(0,0,eave)],mixed,s.out)
        for i in 0..<6 {
            let a=Double(i)*Double.pi/12, b=a+Double.pi/12
            func c(_ t:Double,_ y:Double)->V {s.at(wide-r+sin(t)*r,r-cos(t)*r,y)}
            s.face([c(a,-0.7),c(b,-0.7),c(b,eave),c(a,eave)],mixed,v(s.u*sin(a+0.13)+s.n*cos(a+0.13),0))
        }
        s.face([s.at(wide,r,-0.7),s.at(wide,deep,-0.7),s.at(wide,deep,eave),s.at(wide,r,eave)],mixed,v(s.u,0))
        s.face([s.at(0,0,-0.7),s.at(0,deep,-0.7),s.at(0,deep,eave),s.at(0,0,eave)],mixed,v(-s.u,0));s.face([s.at(0,deep,-0.7),s.at(wide,deep,-0.7),s.at(wide,deep,eave),s.at(0,deep,eave)],mixed,-s.out)
        s.face([s.at(wide-r,0,eave-0.02),s.at(wide,0,eave-0.02),s.at(wide,r,eave-0.02)],black,-up)
        s.roof(eave,4.95,deep,brown,mixed,left:1)
        casements(s,2.6,1.0,1.0,2.1)
        let p=h.right(wide,0,deep);p.door(2.4,0.85,2.05,0x23303c,white,light:false);porch(p,2.4,0.75)
        let e=h.left(0,0,deep);for x in [1.5,3.7] {casements(e,x,0.95,0.95,2.05)}
        let b=h.back(0,wide,-deep);casements(b,3.4,1.0,0.95,2.05);b.pipe(5.5,0,2.4,black)
        h.done()
    }

    // MARK: Lashlake: the houses that face the cricket ground

    static func lakeHouse(_ w:World)->House {House(w,lashlake,P(-109.5,-457.8),P(-72.7,-465.4))}
    /// A sash in grey brick, with red bricks up its sides and over its head.
    static func dressedSash(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int,_ rows:Int,sill:Int=white) {
        for k in [-1.0,1] {s.f.box(x+k*(width/2+0.13),0.0,0.24,0.025,low-0.05,high+0.18,trim)}
        arched(s,x,width,low,high,cols,rows,white,sill:sill)
    }
    /// Red corners, a band between the floors and dentils under the eaves.
    static func dressings(_ s:Shell,_ eave:Double,_ band:Double) {
        s.quoins(0,0.3,eave,trim,1);s.quoins(s.w,0.3,eave,trim,-1)
        s.band(0,s.w,band,0.26,trim,out:0.05);s.band(0,s.w,eave-0.28,0.1,trim,out:0.06)
        for i in 0..<Int(s.w/0.24) {s.f.box(0.12+Double(i)*0.24,0.04,0.11,0.1,eave-0.18,eave-0.06,trim)}
        s.band(0,s.w,-0.7,1.0,red,out:0.03)
    }
    /// Lashlake House: five sashes wide, with three flat dormers and a blue door.
    static func lashlakeHouse(_ w:World) {
        let h=lakeHouse(w), wide=12.3, deep=8.3, eave=6.35, blue=0x2c4a94
        let s=h.shell(0,wide);s.walls(eave,deep,grey,side:red);mansard(s,deep,eave,8.55,1.2,9.9,brown,red,left:true)
        dressings(s,eave,3.35)
        for (i,x) in [0.137,0.322,0.505,0.692,0.872].enumerated() {
            dressedSash(s,wide*x,1.08,3.95,5.75,3,4,sill:blue)
            if i != 2 {dressedSash(s,wide*x,1.08,1.1,2.75,3,4,sill:blue)}
        }
        for x in [0.25,0.5,0.755] {
            // A small lead-topped dormer in the steep slope.
            s.f.box(wide*x,-1.15,1.05,1.4,6.8,7.86,white);s.f.box(wide*x,-1.05,1.3,1.7,7.86,7.97,white);s.f.box(wide*x,-1.05,1.34,1.74,7.97,8.0,0x73787c)
            s.window(wide*x,0.82,7.0,7.75,3,2,white,z:-0.43)
        }
        let d=wide*0.505
        s.f.box(d,0.05,1.75,0.12,-0.2,2.9,white);s.door(d,1.12,2.75,blue,white,light:false,z:0.1,step:0.22)
        for q in [-0.26,0.26] {s.f.panel(d+q,0.16,0.34,2.3,2.62,0x344451)};s.f.box(d,0.45,2.3,0.9,2.9,3.05,white);s.f.box(d,0.5,1.7,0.8,-0.6,0.1,stone)
        s.pipe(wide-0.1,0,eave-0.2,black)
        // The bare stems of a climber cross the front above the lower windows.
        for (i,q) in [(0.4,3.0,2.6,3.3),(2.6,3.3,5.2,3.15),(5.2,3.15,5.3,0.2),(7.2,0.2,7.3,3.1),(7.3,3.1,9.6,3.35)].enumerated() {
            s.f.rod(s.f.pos(q.0,0.1,q.1),s.f.pos(q.2,0.1,q.3),i%2==0 ? 0.04:0.03,0x6b5a4a,5)
        }
        Priestend.stack(s,3.6,deep*0.72,8.0,10.6,2,red);Priestend.stack(s,wide-0.8,deep*0.72,8.4,10.6,1,red,0.75)
        hedge(s,0.2,d-0.7,0.95,0.7,1.65);hedge(s,d+0.7,wide,0.95,0.7,1.65)
        // An iron gate stands in the gap.
        for i in 0...8 {let x=d-0.6+Double(i)*0.15;s.f.rod(s.f.pos(x,1.0,0),s.f.pos(x,1.0,1.1),0.011,black,4)};for y in [0.12,1.0] {s.f.rod(s.f.pos(d-0.65,1.0,y),s.f.pos(d+0.65,1.0,y),0.016,black,4)}
        let l=h.left(0,0,deep);for x in [2.2,5.8] {arched(l,x,1.05,3.95,5.6,3,4);arched(l,x,1.05,1.1,2.75,3,4)}
        let b=h.back(0,wide,-deep);for x in [2.0,6.0,10.2] {casements(b,x,1.3,4.0,5.3);casements(b,x,1.4,1.0,2.4)}
        h.done()
    }
    /// The wool warehouse between the houses shows blind brick to the ground.
    static func woolWarehouse(_ w:World) {
        let h=lakeHouse(w), x0=12.3, x1=26.0, deep=8.3, eave=6.15, peak=10.0
        let s=h.shell(x0,x1,-0.1);Priestend.range(s,eave,peak,deep,orange,brown);s.band(0,s.w,3.1,0.2,trim,out:0.03);s.pipe(s.w-0.2,0,eave-0.2,black)
        // Bare climbers against the wall.
        for i in 0..<9 {
            let x=1.2+Double(i)*0.95, y=2.0+1.4*abs(sin(Double(i)*1.7))
            s.f.rod(s.f.pos(x,0.06,-0.2),s.f.pos(x+0.2*sin(Double(i)),0.06,y*0.6),0.025,0x5c4c40,4);for k in [-0.5,0.45] {s.f.rod(s.f.pos(x+0.2*sin(Double(i)),0.06,y*0.6),s.f.pos(x+k,0.06,y),0.015,0x5c4c40,4)}
        }
        // The yew that hides its far end.
        hedge(s,0.3,8.0,1.0,0.7,1.5)
        // Its working front is at the back, under the hoist dormer.
        let b=h.back(x0,x1,-8.4), up=b.w/2
        b.f.box(up,0.05,2.6,0.12,-0.3,2.6,0x5a4a3c);b.f.box(up,0.13,0.05,0.03,-0.3,2.6,0x3a3028);b.casement(up,1.5,3.5,5.5,2,1,2,0x6e5a45)
        for x in [up+3.2,up+5.4] {arched(b,x,1.4,0.9,2.3,3,3,0x6e5a45);b.casement(x,1.4,3.7,4.8,3,2,3,0x6e5a45)};for x in [up-3.4,up-5.5] {b.casement(x,1.4,3.7,4.8,3,2,3,0x6e5a45)}
        b.dormer(up,2.0,0.05,6.3,7.8,orange,brown,3,2,frame:0x6e5a45,rise:1.0,deep:3.2,boards:0x6e5a45)
        h.done()
    }
    /// Jasmine Cottage: three sashes wide, with gabled dormers and a white door.
    static func jasmineCottage(_ w:World) {
        let h=lakeHouse(w), x0=26.0, wide=11.5, deep=7.5, eave=5.95
        let s=h.shell(x0,x0+wide);s.walls(eave,deep,grey,side:red);mansard(s,deep,eave,8.05,1.35,9.0,brown,red)
        dressings(s,eave,3.15);s.band(0,s.w,3.15,0.26,trim)
        for (i,x) in [2.1,5.75,9.4].enumerated() {
            s.dormer(x,1.05,0.42,6.75,7.65,white,brown,2,2,rise:0.62,deep:1.5)
            dressedSash(s,x,1.25,3.65,5.3,i==1 ? 3:4,4)
            if i != 1 {dressedSash(s,x,1.25,0.95,2.7,4,4)}
        }
        s.f.box(5.75,0.06,1.7,0.14,-0.2,2.85,white);s.door(5.75,1.05,2.75,0xe8e5da,white,z:0.12,step:0.16);s.f.box(5.75,0.45,2.0,0.85,2.85,3.02,white)
        // Clipped box, a balled bush at each side of the path and a climber.
        hedge(s,0.4,4.7,1.0,0.5,0.6);hedge(s,6.8,wide-0.2,1.0,0.5,0.6)
        for x in [4.3,7.2] {s.leaves(spots(10){i in let a:Double=x+0.3*cos(i*1.3), b:Double=0.95+0.2*sin(i*1.3), c:Double=0.45+0.35*sin(i*0.8);return (a,b,c)},0.3,30,[0x3f6029,0x4c7030,0x35531f])}
        s.leaves(spots(22){i in let a:Double=7.7+0.5*sin(i*1.9), b:Double=i.truncatingRemainder(dividingBy:4)*0.75;return (a+b,0.1,0.6+i*0.16)},0.4,16,[0x6f6a45,0x5d6a34,0x7d6a4c])
        s.pipe(wide-0.1,0,eave-0.2,black)
        // The end wall is plain brick with a wide stack.
        Priestend.stack(s,wide-0.45,deep*0.45,8.2,10.6,1,red,1.2)
        let e=h.right(x0+wide,0,deep);e.band(0,e.w,3.15,0.2,trim,out:0.04);e.band(0,e.w,eave,0.2,trim,out:0.04);e.f.box(1.6,0.12,0.2,0.24,2.6,2.95,black)
        let b=h.back(x0,x0+wide,-deep);for x in [2.0,5.8,9.4] {casements(b,x,1.2,3.6,4.9);casements(b,x,1.3,0.95,2.3)}
        // A lichened wall runs on beside the drive.
        let n=h.p
        Priestend.rubbleWall(w,[n.at(37.6,0.15),n.at(40.4,0.3),n.at(43.0,-0.8)],1.75,grey,cap:0xa39a88)
        h.done()
    }
    /// Two parallel barns: tarred boards between brick ends.
    static func barnRange(_ w:World,_ id:Int,_ a:P,_ b:P,_ deep:Double,_ eave:Double,_ peak:Double) {
        let h=House(w,id,a,b), wide=h.p.width
        let s=h.shell(0,wide);Priestend.range(s,eave,peak,deep,orange,brown)
        for q in id==barn ? [s]:[h.back(0,wide,-deep)] {
            q.f.box(wide/2,0.02,wide-0.5,0.05,0.35,eave-0.05,0x35322f);boarded(q,0.25,wide-0.25,0.5,eave-0.15,z:0.05)
            for x in [0.22,0.78] {q.casement(wide*x,1.6,eave-1.05,eave-0.3,3,1,1,0x6e5a45,z:0.07)}
            q.f.box(wide*0.5,0.06,2.8,0.06,-0.3,min(3.0,eave-0.35),0x292725);q.f.box(wide*0.5,0.1,0.05,0.03,-0.3,min(3.0,eave-0.35),0x4a4540)
        }
        h.done()
    }
    /// A short gabled wing joins the barns to the back of the house.
    static func barnWing(_ w:World) {
        let h=House(w,link,P(-104.2,-467.8),P(-94.3,-470.1)), wide=h.p.width
        let s=h.shell(wide-4.5,wide);Priestend.wing(s,3.0,5.3,6.9,orange,brown,boards:0x5c4a3a);s.casement(2.25,1.5,0.95,2.1,3,1,2);s.casement(2.25,0.9,3.3,4.1,2,1,2)
        let l=h.shell(0,wide-4.5,-3.2);l.walls(2.3,3.7,orange);l.roof(2.3,3.6,3.7,brown,orange);l.door(1.4,0.9,2.0,0x4b4a46,white,light:false);l.casement(3.7,1.4,0.95,2.0,3,1,2)
        h.done()
    }

    // MARK: The cricket pavilion on Church Meadow

    static func cricketPavilion(_ w:World) {
        let h=House(w,pavilion,P(-141.7,-292.0),P(-154.8,-316.5)), wide=h.p.width, deep=10.6, eave=2.75, peak=7.2, tile=clay, teal=0x2c5a63, dark=0x2b2c2e
        // The boarded store at the left has a lower roof.
        let t=h.shell(0,5.2,-0.12);Priestend.range(t,2.6,6.6,9.2,dark,tile);boarded(t,0,t.w,0.1,2.5);t.casement(1.9,1.35,1.2,2.1,2,2,2,dark)
        let s=h.shell(5.1,wide);Priestend.range(s,eave,peak,deep,stone,tile)
        s.f.box(s.w/2,0.02,s.w,0.06,-0.7,0.12,red)
        let o = -5.1
        for (x,width) in [(6.1,1.4),(8.4,1.9),(24.1,2.0),(26.4,1.6)] {s.casement(x+o,width,1.35,2.05,width>1.7 ? 2:2,1,1,dark,sill:stone)}
        for x in [10.15,21.6] {s.door(x+o,1.0,2.2,teal,dark,glazed:1.3,light:false);s.f.circle(x+o+0.85,0.06,2.0,0.13,black)}
        // Folding glass doors under the balcony.
        s.f.box(15.95+o,0.03,9.5,0.1,-0.2,2.42,dark)
        for i in 0..<8 {WenmanRoad.pane(s,11.83+Double(i)*1.18+o,1.1,0.05,2.3,2,dark,3,z:0.09)}
        for (l,r,high,top) in [(6.5,10.6,5.15,6.55),(13.0,19.0,5.05,7.0),(21.6,26.0,5.15,6.55)] {
            let a=l+o, b=r+o, mid=(a+b)/2, set=l==13.0 ? 0.55:0.35
            s.face([s.at(a,set,eave),s.at(b,set,eave),s.at(b,set,high),s.at(a,set,high)],dark,s.out)
            for (x,k) in [(a,-1.0),(b,1.0)] {s.face([s.at(x,set,eave),s.at(x,set+3.6,eave),s.at(x,set+3.6,high),s.at(x,set,high)],dark,v(s.u*k,0))}
            s.gable(a,b,high,top,l==13.0 ? 5.2:4.6,tile,dark,boards:0x4a3a34,z:-set,over:0.25)
            var y=eave+0.25
            while y<top-0.3 {let half=(b-a)/2*min(1,(top-y)/(top-high));s.f.box(mid,0.012-set,half*2-0.05,0.03,y,y+0.03,0x131315);y+=0.2}
            if l==13.0 {
                for x in [mid-1.25,mid+1.25] {s.casement(x,1.75,2.98,4.95,2,1,3,0x55524c,z:0.03-set)}
                s.f.circle(mid,0.05-set,6.05,0.42,0xf4f2ea);s.f.circle(mid,0.056-set,6.05,0.03,black)
                for (dx,dy) in [(0.0,0.3),(0.2,-0.08)] {s.f.rod(s.f.pos(mid,0.07-set,6.05),s.f.pos(mid+dx,0.07-set,6.05+dy),0.018,black,4)}
            } else {s.casement(mid,1.75,3.75,4.75,2,2,2,0x6a675f,z:0.03-set)}
        }
        // The balcony on its four posts.
        let l=11.1+o, r=21.0+o, reach=1.75
        s.f.box((l+r)/2,reach/2-0.2,r-l,reach+0.4,2.62,2.88,dark)
        for i in 0..<4 {let x=l+0.12+Double(i)*(r-l-0.24)/3;s.f.box(x,reach-0.12,0.2,0.2,-0.5,2.62,dark);w.obstacles.append((s.f.point(x,reach-0.12),0.14))}
        for y in [2.98,3.86] {s.f.box((l+r)/2,reach-0.05,r-l,0.07,y,y+0.07,dark);for x in [l+0.04,r-0.04] {s.f.box(x,reach/2,0.07,reach,y,y+0.07,dark)}}
        for i in 0...49 {s.f.rod(s.f.pos(l+0.05+Double(i)*(r-l-0.1)/49,reach-0.05,3.0),s.f.pos(l+0.05+Double(i)*(r-l-0.1)/49,reach-0.05,3.88),0.018,dark,4)}
        for x in [l+0.04,r-0.04] {for i in 1..<9 {let z=Double(i)*reach/9;s.f.rod(s.f.pos(x,z,3.0),s.f.pos(x,z,3.88),0.018,dark,4)}}
        s.pipe(0.12,0,2.5,black);s.pipe(s.w-0.15,0,2.5,black)
        // A low picket fence in front of the terrace, with a gap at each end.
        let fence=0xb8ab92, z=3.1
        for i in 0...34 {s.f.box(5.8+Double(i)*0.31,z,0.09,0.03,0.05,0.85,fence)};for y in [0.25,0.62] {s.f.box(11.1,z-0.03,10.6,0.04,y,y+0.07,fence)};w.barrier(s.f.point(5.8,z),s.f.point(16.4,z),0.05)
        for x in stride(from:0.8,to:4.6,by:0.65) {s.leaves([(x,0.9,0.4),(x+0.2,0.9,0.65)],0.35,30,[0xb79f5a,0x8f8f45,0xc9b06a,0x5d7d3e])}
        // North end and the back, which no photograph shows.
        let e=h.right(wide,0,deep);e.casement(3.0,1.6,1.35,2.05,2,1,1,dark,sill:stone);e.casement(5.3,1.6,3.9,5.0,2,1,2,dark)
        let b=h.back(5.1,wide,-deep);for x in [2.6,6.4,14.6,19.0] {b.casement(x,1.6,1.35,2.05,2,1,1,dark,sill:stone)};b.door(10.4,1.1,2.2,teal,dark,light:false)
        h.done()
    }

    // MARK: Walls, paths and the cleared ground

    /// Gravel tracks over the ground where the block stood.
    static let track=[[P(-79.5,-505.5),P(-81.0,-512.5),P(-128.0,-505.0),P(-126.8,-498.2)],
                      [P(-126.8,-498.2),P(-128.0,-505.0),P(-146.0,-513.0),P(-152.5,-505.0)],
                      [P(-126.8,-498.2),P(-152.5,-505.0),P(-150.0,-491.0),P(-131.0,-489.0)]]
    static func ground(_ w:World) {
        for q in track {LocalStreets.pave(w,q,0.04,0xd3c2a3,.stone,market:false)}
        // The brick wall and the flower bed beside the offices.
        let a=P(-130.5,-154.6), u=normalize(P(-108.6,-152.3)-a), n=P(-u.y,u.x)
        Priestend.rubbleWall(w,[a+u*0.4+n*1.7,a+u*6.4+n*1.7],1.05,red,cap:0x8a4a38)
        let s=Shell(w,offices,a+u*0.8+n*2.3,a+u*8.8+n*2.3,rise:0)
        s.leaves(stride(from:0.3,to:s.w,by:0.42).map{($0,0.15,0.16)},0.24,16,[0xe0c22e,0xd9a92a,0x4c6b35,0x5d7d3e,0xe8d84a]);s.done()
    }
}
