import Cocoa
import Foundation
import simd

/// The north side of High Street from Bell Lane to No. 100a. Plans come from
/// the town model. Fronts follow photographs, and heights are read from those
/// photographs beside the surveyed roofs. See notes/HighStreetNorth.md.
enum HighStreetNorth {
    static let clay=0x854d3d, moss=0x704739, red=0xa65440, orange=0xa05d40, grey=0x928678, flint=0x8b8579
    static let white=0xe4e1d8, joinery=0xf0eee6, cream=0xe9e5d9, ink=0x24262a, black=0x2a2b2e, sage=0x9fb39b, blue=0x23479a

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case 1038773702:corner(w,b)
        case 1038773703:studio(w,b)
        case 1038773704:jeweller(w,b)
        case 1038773705:gabled(w,b)
        case 1038773709:cafe(w,b)
        case 1038773707:townhouse(w,b)
        case 1038773708:bookHouse(w,b)
        case 1038773706:agent(w,b)
        case 1038773711:charity(w,b)
        case 1038773712:toys(w,b)
        case 1038773717:longHouse(w,b)
        case 1038773721:nationwide(w,b)
        case 1038773720:barber(w,b)
        case 1038773722:autoparts(w,b)
        case 1038773719:pizza(w,b)
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// A lower range behind a front. `line` runs near left, near right, far
    /// right, far left as seen from the street.
    static func range(_ s:Shell,_ line:[P],_ eave:Double,_ peak:Double,_ wall:Int,_ tile:Int) {
        let ridge=[(line[0]+line[1])/2,(line[3]+line[2])/2]
        for (p,q,out) in [(line[0],line[3],line[0]-line[1]),(line[1],line[2],line[1]-line[0]),(line[3],line[2],line[3]-line[0])] {
            s.face([v(p,-0.9),v(q,-0.9),v(q,eave),v(p,eave)],wall,v(out,0))
        }
        for (i,out) in [(0,line[0]-line[3]),(1,line[3]-line[0])] {
            let e=i==0 ? (line[0],line[1]):(line[3],line[2])
            s.face([v(e.0,eave),v(e.1,eave),v(ridge[i],peak)],wall,v(out,0))
        }
        s.face([v(line[0],eave),v(line[3],eave),v(ridge[1],peak),v(ridge[0],peak)],tile,V(0,1,0))
        s.face([v(line[1],eave),v(line[2],eave),v(ridge[1],peak),v(ridge[0],peak)],tile,V(0,1,0))
        s.ridgeTiles(v(ridge[0],peak),v(ridge[1],peak),tile)
    }
    /// Red bricks up each side of an opening and over its head.
    static func dress(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,head:Double=0.24,_ tint:Int=red) {
        for k in [-1.0,1] {s.f.panel(x+k*(width/2+0.13),0.008,0.3,low,high,tint)}
        if head>0 {s.f.panel(x,0.01,width+0.4,high,high+head,tint)}
    }
    static func sash(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int=3,_ rows:Int=4,_ kind:WindowDisplay = .home,z:Double=0.02) {
        s.window(x,width,low,high,cols,rows,joinery,z:z,display:kind)
    }
    /// A painted flat brick arch, splayed at its ends.
    static func lintel(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double) {
        s.face([s.f.pos(x-width/2,0.03,low),s.f.pos(x+width/2,0.03,low),s.f.pos(x+width/2+0.12,0.03,high),s.f.pos(x-width/2-0.12,0.03,high)],white,s.out)
    }
    /// A flat hood on two brackets.
    static func hood(_ s:Shell,_ x:Double,_ width:Double,_ y:Double,_ tint:Int=joinery) {
        s.f.box(x,0.25,width,0.5,y,y+0.12,tint);s.f.box(x,0.26,width+0.06,0.54,y+0.12,y+0.16,0x6d7276)
        for k in [-1.0,1] {s.f.box(x+k*(width/2-0.12),0.16,0.09,0.3,y-0.3,y,tint)}
    }
    static func dogTooth(_ s:Shell,_ y:Double,_ tint:Int) {
        s.f.box(s.w/2,0.04,s.w,0.1,y+0.1,y+0.19,tint);s.f.box(s.w/2,0.02,s.w,0.06,y-0.08,y,tint)
        var x=0.1
        while x<s.w {s.f.box(x,0.03,0.11,0.08,y,y+0.1,tint);x+=0.24}
    }

    // MARK: No. 85, the corner of Bell Lane

    static func corner(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-136.09,-133.02),P(-130.74,-128.69)), D=5.93, eave=4.65, peak=7.35, timber=0x4a433c
        s.walls(eave,D,white);s.roof(eave,peak,D,clay,white,ridge:0.46)
        range(s,[P(-132.6,-137.0),P(-127.6,-133.0),P(-125.4,-135.9),P(-129.3,-135.3)],3.2,5.0,white,clay)
        s.plinth(0.42,black)
        for x in [2.15,4.75] {sash(s,x,0.95,2.95,4.3,3,4)}
        s.display(0.45,3.2,0.75,2.2,5,joinery,.reception,riser:white,bars:(1,4),z:0.03)
        s.door(4.05,0.85,2.2,black,joinery,glazed:0.6,light:false)
        s.casement(5.55,1.1,0.95,2.15,2,2,3,joinery)
        s.pipe(s.w-0.08,0,eave-0.2);s.chimney(s.w-0.55,D*0.46,6.6,8.35,2)
        s.done()

        // The big timbered gable towards the lane, over the wrapped shopfront.
        let g=Shell(w,b.id,P(-132.36,-137.63),P(-136.09,-133.02),rise:s.base-w.survey.height((P(-132.36,-137.63)+P(-136.09,-133.02))/2)), f=g.f, W=g.w, top=W*0.54
        func roof(_ x:Double)->Double {(x<top ? eave+(peak-eave)*x/top:eave+(peak-eave)*(W-x)/(W-top))-0.12}
        for (x,lo,hi) in [(0.08,2.95,eave),(0.62,2.95,roof(0.62)),(1.25,2.95,4.45),(1.95,2.95,5.35),(2.45,2.95,4.45),(3.75,2.95,4.45),(4.25,2.95,5.35),(4.9,2.95,4.45),(5.4,2.95,4.45),(W-0.08,2.95,eave),(2.55,4.45,roof(2.55)),(3.75,4.45,roof(3.75))] {
            f.box(x,0.02,0.15,0.05,lo,min(hi,roof(x)),timber)
        }
        for (x0,x1,y) in [(0.0,W,2.98),(0.2,W-0.2,4.45),(1.05,W-0.95,5.35)] {f.box((x0+x1)/2,0.025,x1-x0,0.06,y-0.08,y+0.08,timber)}
        for (p,q) in [(P(0.65,4.4),P(1.9,3.35)),(P(5.35,4.4),P(4.3,3.35)),(P(2.4,3.1),P(1.35,3.9)),(P(3.8,3.1),P(4.85,3.9)),(P(1.95,5.3),P(2.5,6.1)),(P(4.25,5.3),P(3.8,6.1))] {g.board(p,q,0.045,0.14,0.05,timber)}
        g.casement(3.1,1.15,3.3,4.25,2,2,3,timber)
        f.box(3.75,0.03,0.4,0.05,5.75,6.0,joinery)
        for (p,q) in [(P(-0.1,eave-0.1),P(top,peak)),(P(W+0.1,eave-0.1),P(top,peak))] {g.board(p,q,0.16,0.2,0.16,ink,below:true)}
        f.box(W/2,0.16,W+0.1,0.4,2.62,2.68,0x5d6166)
        g.face([f.pos(0,0.36,2.68),f.pos(W,0.36,2.68),f.pos(W,0.02,2.92),f.pos(0,0.02,2.92)],0x5d6166,V(0,1,0))
        f.box(W/2,0.14,W,0.3,2.28,2.62,ink);f.sign("Indigo Waves",1.5,0.2,0.3,2.45,0xe9e7e1,2.3,font:NSFont(name:"SnellRoundhand",size:18))
        f.box(W/2,0.13,W+0.04,0.38,-0.9,0.35,black)
        g.display(0.1,4.15,0.62,2.28,6,joinery,.reception,riser:joinery,bars:(1,3),z:0.16)
        f.box(4.75,0.12,1.2,0.2,0.3,2.28,joinery);g.door(4.72,0.88,2.2,joinery,joinery,glazed:0.7,light:false,z:0.2,step:0.12,room:.reception)
        g.display(5.32,W,0.62,2.28,1,joinery,.reception,riser:joinery,z:0.16)
        g.done()
    }

    // MARK: No. 86, Studio 86

    static func studio(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-130.74,-128.69),P(-126.74,-125.46)), f=s.f, D=7.4, eave=4.95, peak=8.1, frame=0x2f55a4
        s.walls(eave,D,orange,side:orange);s.roof(eave,peak,D,clay,moss)
        range(s,[P(-126.0,-134.0),P(-122.2,-131.9),P(-119.2,-137.4),P(-123.0,-138.1)],3.3,5.2,orange,clay)
        // Pale flint-grey bricks between the red edges.
        for (x0,x1,lo,hi) in [(0.3,0.95,0.1,4.8),(2.5,3.2,3.4,4.8),(4.62,4.9,0.1,4.8),(0.95,4.62,3.12,3.4)] {f.panel((x0+x1)/2,0.006,x1-x0,lo,hi,grey)}
        for x in [1.75,3.9] {
            s.casement(x,1.25,3.45,4.85,2,2,4,frame);f.box(x,0.03,1.4,0.08,4.85,4.95,frame)
        }
        // The long blue dormer under its own shallow tiles.
        let slope=(peak-eave)/(D/2), l=0.95, r=4.15, set=1.35, low=eave+slope*set+0.05, high=low+0.75, end=(high+0.12-eave)/slope+0.55
        s.casement((l+r)/2,r-l,low,high,5,2,2,frame,z:0.02-set)
        s.face([s.at(l-0.12,set-0.22,high),s.at(r+0.12,set-0.22,high),s.at(r+0.12,end,eave+slope*end),s.at(l-0.12,end,eave+slope*end)],clay,V(0,1,0))
        f.box((l+r)/2,0.2-set,r-l+0.24,0.05,high-0.1,high,ink)
        for (x,k) in [(l,-1.0),(r,1.0)] {s.face([s.at(x,set,low),s.at(x,set,high),s.at(x,end,eave+slope*end)],moss,v(s.u*k,0))}
        s.fascia(0.85,4.75,2.42,3.12,0xdfe5e6)
        f.sign("Studio",1.35,0.32,0.17,2.72,ink,2.35,font:NSFont(name:"Georgia-Bold",size:18));f.sign("86",0.55,0.32,0.17,2.72,0x2d8b95,3.42)
        f.sign("JAMIE MICHELLE PFEIFER",1.6,0.09,0.17,3.0,0x55595e,2.8,font:NSFont(name:"Georgia",size:18))
        s.door(1.38,0.95,2.4,joinery,joinery,glazed:0.35,light:false,room:.reception)
        for y in stride(from:0.75,to:2.2,by:0.36) {f.box(1.38,0.07,0.7,0.02,y,y+0.03,joinery)}
        s.window(3.3,2.75,0.72,2.38,6,4,joinery,z:0.03,display:.reception)
        f.circle(0.45,0.02,2.45,0.14,joinery)
        s.pipe(0.08,0,eave-0.2);s.pipe(s.w-0.08,0,eave-0.2)
        s.aboard(4.6,0.8,0x3d4248,["Studio 86","Hair"])
        s.done()
    }

    // MARK: No. 87, Thame Jewellery Workshop

    static func jeweller(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-126.74,-125.46),P(-118.11,-118.1)), f=s.f, D=8.3, eave=2.65, peak=6.35, pale=0xc5d0bf
        s.walls(eave,D,white);s.roof(eave,peak,D,clay,white)
        range(s,[P(-122.0,-131.5),P(-118.5,-128.6),P(-117.0,-131.1),P(-120.7,-133.4)],2.4,4.0,white,clay)
        for x in [2.5,5.75,8.95] {s.dormer(x,1.4,0.75,3.7,4.65,white,clay,2,2,frame:pale,rise:1.1,deep:2.3,boards:0x6a4c3e)}
        s.plinth(0.42,black)
        // Slim columns and a black fascia, in a frame that stands forward.
        f.box(2.2,0.08,4.3,0.16,-0.6,0.35,black);f.box(2.2,0.1,4.4,0.24,2.18,2.62,ink)
        f.sign("Thame Jewellery Workshop",2.7,0.22,0.23,2.4,0xc9a25a,2.0);f.circle(3.75,0.225,2.4,0.13,0xc9a25a)
        f.box(2.2,0.2,4.55,0.42,2.62,2.68,0x6d7276)
        s.display(0.25,3.05,0.42,2.18,2,sage,.chocolate,riser:sage,z:0.1)
        s.door(3.55,0.85,2.15,sage,sage,glazed:0.95,light:false,z:0.02)
        for x in [0.13,4.22] {s.pilaster(x,0.22,2.62,sage,z:0.08)}
        f.box(4.62,0.03,0.5,0.06,1.2,2.05,ink)
        for y in [1.85,1.68,1.51,1.34] {f.panel(4.62,0.065,0.3,y,y+0.05,0xd8d2c0)}
        for x in [5.85,9.8] {s.casement(x,1.6,0.98,2.05,3,1,2,pale)}
        s.door(7.65,0.85,2.12,sage,sage,light:false)
        s.pipe(s.w-0.1,0,eave-0.25)
        s.aboard(4.4,0.85,0x3a3a38,["Jewellery","Repairs"])
        s.done()
    }

    // MARK: Nos 88 and 89

    static func gabled(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-118.11,-118.1),P(-110.5,-111.61)), f=s.f, D=10.5, eave=6.4, peak=9.05, brick=0x9f4f37, violet=0x5a2a6e
        s.walls(eave,D,brick);s.roof(eave,peak,D,moss,brick,ridge:0.42)
        for (p,q,r,t) in [(P(-112.2,-125.2),P(-109.6,-129.6),P(-106.4,-127.8),P(-108.7,-123.6)),(P(-105.8,-122.3),P(-103.4,-125.3),P(-101.1,-123.4),P(-103.8,-120.2))] {range(s,[p,t,r,q],3.6,5.6,brick,moss)}
        s.plinth(0.3,black)
        for x in [3.15,6.95] {
            sash(s,x,1.25,0.78,2.55,4,4);lintel(s,x,1.45,2.55,2.95);sash(s,x,1.25,3.65,5.2,4,4);lintel(s,x,1.45,5.2,5.6)
            s.gable(x-1.2,x+1.2,eave,8.45,3.6,moss,brick,boards:0x74483a,z:0.02,over:0.1)
            sash(s,x,0.8,6.55,7.3,3,2,z:0.04);lintel(s,x,0.9,7.3,7.55)
        }
        s.door(0.68,0.85,2.5,violet,joinery);lintel(s,0.68,1.0,2.6,2.95)
        for x in [0.1,5.0,8.7] {s.pipe(x,0,eave-0.2,joinery)}
        f.circle(1.45,0.015,3.4,0.13,0x3f8fc0)
        s.chimney(5.0,D*0.42,8.3,10.6,3,width:1.15);s.chimney(9.4,D*0.42,8.5,9.6,1,width:0.6)
        s.done()
    }

    // MARK: No. 90, a house beside Smoochy Moo Moos

    static func cafe(_ w:World,_ b:Building) {
        let a=P(-109.75,-112.53), c=P(-99.91,-104.58), D=4.8, eave=4.75, peak=6.6
        let s=Shell(w,b.id,a,c), f=s.f, pink=0xe3a5b8
        s.walls(eave,D,grey);s.roof(eave,peak,D,clay,grey)
        s.face([s.at(0,D,-0.7),s.at(0,2*D,-0.7),s.at(0,2*D,eave),s.at(0,D*1.5,peak),s.at(0,D,eave)],grey,v(-s.u,0))
        s.face([s.at(s.w,D,-0.7),s.at(s.w,2*D,-0.7),s.at(s.w,2*D,eave),s.at(s.w,D*1.5,peak),s.at(s.w,D,eave)],grey,v(s.u,0))
        s.face([s.at(0,2*D,-0.7),s.at(s.w,2*D,-0.7),s.at(s.w,2*D,eave),s.at(0,2*D,eave)],grey,-s.out)
        for (d,e) in [(D,D*1.5),(D*2,D*1.5)] {s.face([s.at(0,d,eave),s.at(s.w,d,eave),s.at(s.w,e,peak),s.at(0,e,peak)],clay,V(0,1,0))}
        // The later left part is greyer; the older part has red dressings.
        f.panel(2.25,0.004,4.3,0.3,4.7,flint);f.panel(4.35,0.006,0.35,0.3,4.7,red)
        s.plinth(0.3,black)
        for x in [2.6,6.15,11.0] {dress(s,x,1.05,x<3 ? 0.6:3.0,4.62,head:0);sash(s,x,1.05,3.2,4.55)}
        for x in [8.6] {f.panel(x,0.006,0.6,3.1,4.6,red)}   // The blocked window.
        s.window(2.6,1.2,0.85,2.45,3,4,joinery,head:.arch,trim:red)
        s.door(5.7,1.0,2.2,black,joinery,light:false);hood(s,5.7,1.6,2.42,black);dress(s,5.7,1.15,0.3,2.4,head:0)
        s.display(7.35,10.85,0.8,2.5,3,joinery,.restaurant,riser:grey,transom:2.0)
        f.box(11.45,0.03,1.05,0.08,-0.4,2.5,black);s.door(11.45,0.85,2.3,black,black,glazed:0.6,light:false,z:0.05,room:.restaurant)
        f.box(9.65,0.12,5.1,0.26,2.72,2.92,0x4b5056);s.awning(7.2,12.1,2.85,1.25,0.7,ink)
        let g=Front(s.m,f.point(0,1.27),s.u);g.sign("smoochy moo moos",2.7,0.2,0,2.05,0xf2eef0,9.4,font:NSFont(name:"SnellRoundhand",size:18))
        s.hanging(8.9,3.2,0.5,0.75,pink,["Moo"],0xffffff,reach:0.1,scroll:false)
        s.aboard(10.3,1.6,pink,["Cakes","Coffee"])
        for (x,z) in [(7.7,0.75),(9.2,0.75)] {   // Two small café tables.
            f.rod(f.pos(x,z,0),f.pos(x,z,0.7),0.025,pink,5);f.rod(f.pos(x,z,0.7),f.pos(x,z,0.73),0.3,pink,10)
            for k in [-0.5,0.5] {f.box(x+k,z,0.34,0.34,0.42,0.45,pink);f.box(x+k*1.32,z,0.03,0.34,0.45,0.82,pink);for q in [-0.13,0.13] {f.box(x+k+q,z,0.03,0.3,0,0.42,pink)}}
        }
        s.pipe(s.w-0.1,0,eave-0.2)
        s.done()
    }

    // MARK: Nos 91 and 92

    static func townhouse(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-99.91,-104.58),P(-91.5,-97.79)), f=s.f, W=s.w, D=9.6, cornice=8.55, top=9.6
        s.walls(cornice,D,grey,side:0xa16a4d);s.roof(cornice-0.05,10.3,D,moss,grey,left:0.8,right:0.8,over:0.0);s.rear(D,grey,moss)
        // Parapet with sunk panels, standing in front of the roof.
        f.box(W/2,-0.12,W,0.3,cornice,top,grey);f.box(W/2,-0.1,W+0.06,0.4,top,top+0.08,0xb3a998)
        for i in 0..<5 {f.box(W*(0.12+0.19*Double(i)),0.035,1.45,0.03,cornice+0.38,top-0.12,orange);f.panel(W*(0.12+0.19*Double(i)),0.055,1.25,cornice+0.46,top-0.2,grey)}
        for (y,h,out) in [(cornice-0.02,0.12,0.24),(cornice-0.14,0.12,0.15),(6.45,0.3,0.05),(3.4,0.3,0.05)] {s.band(0,W,y,h,red,out:out)}
        f.box(W/2,0.02,W,0.07,-0.7,0.5,0x6f675d)
        for i in 0..<5 {
            let x=W*(0.12+0.19*Double(i))
            for (lo,hi,rows,on) in [(0.95,2.95,4,i != 2),(4.1,5.95,4,true),(6.98,8.1,2,true)] where on {
                dress(s,x,1.05,lo-0.2,hi,head:0.34);sash(s,x,1.05,lo,hi,3,rows)
            }
        }
        for x in [0.14,W-0.14] {f.panel(x,0.008,0.28,0.5,cornice-0.15,red)}
        // Pedimented doorway with a fanlight.
        let x=W/2
        f.panel(x,0.02,1.25,0,2.9,joinery);s.door(x,0.98,2.15,0x1f2023,joinery,light:false,z:0.03,room:.home)
        for i in 0..<8 {
            let a=Double(i)*Double.pi/8, c=a+Double.pi/8
            s.face([f.pos(x,0.06,2.26),f.pos(x+0.48*cos(a),0.06,2.26+0.48*sin(a)),f.pos(x+0.48*cos(c),0.06,2.26+0.48*sin(c))],0x344451,s.out)
            f.rod(f.pos(x,0.07,2.26),f.pos(x+0.48*cos(a),0.07,2.26+0.48*sin(a)),0.012,joinery,4)
        }
        for k in [-1.0,1] {s.pilaster(x+k*0.68,0.2,2.8,joinery);s.board(P(x+k*1.0,2.88),P(x,3.2),0.34,0.12,0.32,joinery,below:true)}
        f.box(x,0.2,2.0,0.4,2.8,2.88,joinery);s.face([f.pos(x-0.9,0.05,2.88),f.pos(x+0.9,0.05,2.88),f.pos(x,0.05,3.15)],joinery,s.out)
        s.pipe(W-0.08,0,cornice-0.25);s.pipe(0.08,0,cornice-0.25)
        // The great end stacks.
        s.chimney(0.55,3.0,5,11.9,4,width:1.1);s.chimney(0.55,7.0,5,11.7,4,width:1.1);s.chimney(W-0.55,5.0,8,11.2,3,width:1.0)
        s.done()
    }

    // MARK: Nos 93 and 94, one long range under a brick parapet

    static func long(_ s:Shell,_ D:Double) {
        let f=s.f, W=s.w
        s.walls(5.2,D,grey);s.roof(5.15,6.55,D,clay,grey,over:0.0);s.rear(D,grey,clay)
        f.panel(W/2,0.006,W,4.95,5.18,orange);f.box(W/2,0.02,W,0.12,5.18,5.26,0x9a8f80)
        dogTooth(s,4.72,red)
    }
    static func bookHouse(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-91.5,-97.79),P(-85.71,-93.12)), f=s.f, W=s.w
        long(s,6.9)
        f.box(W/2,0.03,W,0.08,-0.6,0.62,blue)
        for x in [1.7,5.75] {
            dress(s,x,1.15,0.7,2.4);sash(s,x,1.15,0.88,2.4,2,2,.fabrics);f.box(x,0.09,1.35,0.18,0.76,0.86,blue)
            dress(s,x,1.15,3.0,4.42);sash(s,x,1.15,3.05,4.4,2,2)
        }
        dress(s,3.95,0.95,0.62,2.15,head:0);s.door(3.95,0.9,2.1,0x1e2c50,joinery,glazed:0.9,light:false,room:.fabrics);hood(s,3.95,1.25,2.24)
        f.box(3.95,0.06,2.35,0.08,2.6,2.98,blue);f.sign("THE BOOK HOUSE",2.05,0.24,0.11,2.79,0xffffff,3.95,font:NSFont(name:"HelveticaNeue-Bold",size:18))
        s.hanging(3.95,3.35,0.65,0.62,blue,["THE","BOOK","HOUSE"],0xffffff,font:"HelveticaNeue-Bold",scroll:false)
        f.circle(2.95,0.025,1.7,0.36,blue);f.sign("BOOKS",0.4,0.1,0.035,1.72,0xffffff,2.95)
        for x in [0.65,6.75] {f.box(x,0.03,0.42,0.05,1.25,2.1,blue);f.panel(x,0.06,0.3,1.6,1.95,0xe8eef5)}
        f.box(1.7,0.42,1.3,0.34,0,0.32,0x5a4334);s.leaves(stride(from:1.15,to:2.3,by:0.2).map{($0,0.42,0.45)},0.16,14,[0x7f8f6c,0x93a07e,0x7a6a9a,0x6d7f5c])
        // The shop's two puffins.
        for (x,scarf) in [(4.95,0xd9577a),(5.75,0x3a78c0)] {
            f.rod(f.pos(x,0.75,0),f.pos(x,0.75,0.1),0.28,0x5fb8b0,12);f.rod(f.pos(x,0.75,0.1),f.pos(x,0.75,0.72),0.2,0x17181a,10)
            f.rod(f.pos(x,0.75,0.72),f.pos(x,0.75,1.04),0.15,0x17181a,10);f.box(x,0.9,0.24,0.12,0.16,0.66,0xf4f3ee)
            f.box(x,0.86,0.2,0.1,0.78,0.98,0xf4f3ee);f.box(x,0.97,0.07,0.16,0.8,0.93,0xd8452c);f.rod(f.pos(x,0.75,0.69),f.pos(x,0.75,0.76),0.175,scarf,10)
        }
        s.pipe(W-0.06,0,4.6);s.chimney(W-0.9,5.2,5.6,8.4,2,width:0.8)
        s.done()
    }
    static func agent(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-85.71,-93.12),P(-76.82,-85.93)), f=s.f, W=s.w, slate=0x6d7a80
        long(s,6.9)
        for (x,wide) in [(1.75,1.2),(5.7,1.2),(9.95,1.1)] {s.window(x,wide,3.25,4.4,2,2,joinery,head:.arch,trim:red)}
        s.fascia(0.1,W-0.1,2.5,2.95,slate,cornice:slate)
        for (t,x,wide) in [("www.reestonbrown.co.uk",2.0,2.6),("REESTON BROWN",5.6,1.7),("Sales · Lettings · Commercial",8.9,2.7)] {f.sign(t,wide,0.15,0.17,2.72,0xf0f1ee,x)}
        s.display(0.3,3.7,0.6,2.45,2,slate,.property,riser:slate);s.display(7.7,9.65,0.6,2.45,1,slate,.property,riser:slate)
        for (x0,x1) in [(0.3,3.7),(7.7,9.65)] {   // Rows of property cards.
            for y in [1.0,1.45,1.9] {var x=x0+0.45;while x<x1-0.2 {f.panel(x,0.085,0.42,y,y+0.28,0xe6eaec);x+=0.68}}
        }
        for x in [4.1,7.15] {f.panel(x,0.03,1.0,-0.4,2.5,white)}
        f.box(5.6,0.03,2.0,0.06,-0.4,2.5,slate);s.display(4.65,5.45,0.35,2.4,1,slate,.property,z:0.03);s.door(6.0,0.95,2.35,slate,slate,glazed:0.3,light:false,z:0.05,room:.property)
        f.sign("R",0.3,0.4,0.12,1.7,0xf0f1ee,6.0)
        s.door(10.35,0.85,2.35,0x2b4fa0,slate,light:false);f.panel(11.1,0.03,0.5,-0.4,2.5,slate)
        s.pipe(0.08,0,4.6);s.chimney(5.2,5.2,5.6,8.2,2,width:0.9)
        s.done()
    }

    // MARK: No. 95, Shaw Trust

    static func charity(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-76.82,-85.93),P(-71.63,-81.74)), f=s.f, W=s.w, D=7.2, green=0x1f5a48, ivory=0xe6dac4
        s.walls(5.5,D,ivory);s.gable(0,W,5.5,8.95,D,0x4e5056,white,boards:green,apex:0.66,over:0.28,left:5.6,right:6.6);s.rear(D,white,0x4e5056)
        s.face([s.at(0,D,5.5),s.at(W,D,5.5),s.at(W,D,6.6),s.at(W*0.66,D,8.95),s.at(0,D,5.6)],white,-s.out)
        for x in [2.15,4.85] {s.casement(x,1.55,3.45,4.75,2,2,3,joinery)}
        s.window(W*0.62,0.9,6.0,7.1,2,3,joinery,head:.arch,trim:joinery)
        f.box(0.75,0.02,1.4,0.05,-0.5,3.0,ivory);f.box(0.75,-0.02,0.95,0.12,0,2.35,0x6d6257);f.box(0.75,0.04,1.4,0.1,-0.5,0.5,0xa56145)
        s.fascia(1.5,W-0.1,2.45,3.1,0xf4f5f3,cornice:joinery)
        f.sign("Shaw Trust",2.0,0.34,0.17,2.78,0x27408b,4.3,font:NSFont(name:"HelveticaNeue-Bold",size:18))
        for (x,y,t) in [(2.72,2.88,0x3fa04a),(2.92,2.7,0x3fa04a),(2.92,2.92,0x7cc26a),(2.72,2.66,0x27408b)] {f.panel(x,0.17,0.17,y-0.08,y+0.08,t)}
        s.display(1.6,3.6,0.4,2.4,2,0x3a3c3e,.clothes,riser:0x8f4f37);s.door(4.3,1.2,2.4,0x3a3c3e,0x3a3c3e,glazed:0.3,light:false,z:0.03,room:.clothes);s.display(5.0,W-0.15,0.4,2.4,1,0x3a3c3e,.clothes,riser:0x8f4f37)
        f.box(0.2,0.05,0.22,0.12,4.0,4.35,0xb3262c)
        s.done()
    }

    // MARK: Nos 96 and 97, Wally's Toy Shop

    static func toys(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-71.63,-81.74),P(-63.06,-74.82)), f=s.f, W=s.w, D=7.6, eave=4.9, peak=7.5, paint=0x2c5597, lime=0xb5d66b, pale=0xeee9df
        s.walls(eave,D,pale);s.roof(eave,peak,D,clay,pale);s.rear(D,pale,clay)
        for x in [2.6,8.0] {
            let half=1.95, top=7.05
            s.gable(x-half,x+half,eave,top,3.4,clay,pale,boards:paint,z:0.06,over:0.28)
            f.box(x,0.08,2*half,0.1,eave-0.08,eave+0.08,paint)
            for k in [-0.95,0.0,0.95] {f.box(x+k,0.08,0.13,0.08,eave+0.08,top-0.25-abs(k)*1.1,paint)}
            f.box(x,0.09,1.9,0.08,5.72,5.85,paint)
            s.bay(x,2.0,0.42,3.5,4.6,paint,4,2,cap:paint,skirt:0.25,cant:0.25,capRise:0.1)
            for k in [-1.3,1.3] {f.box(x+k,0.03,0.14,0.07,3.2,eave,paint);s.board(P(x+k,3.45),P(x+k*1.4,4.1),0.05,0.12,0.05,paint)}
        }
        s.window(5.3,0.6,3.55,4.6,1,3,paint);f.box(W/2,0.04,W,0.09,3.12,3.24,paint)
        s.fascia(0.1,W-0.25,2.5,3.1,0xf4f5f3,cornice:joinery)
        f.sign("Wally’s",1.5,0.42,0.17,2.8,0x7fb52e,4.7,font:NSFont(name:"ChalkboardSE",size:18));f.box(6.15,0.165,1.1,0.02,2.68,2.95,0xd23a30);f.sign("TOY SHOP",0.95,0.17,0.18,2.81,0xffffff,6.15)
        f.sign("Great toys for everyone!",2.2,0.17,0.17,2.75,0x55595e,8.8,font:NSFont(name:"ChalkboardSE",size:18))
        f.sign("96",0.22,0.17,0.17,2.75,0xc23a30,0.4);f.sign("97",0.22,0.17,0.17,2.75,0xc23a30,W-0.5)
        s.door(1.05,1.25,2.4,0x4a3a34,joinery,light:false);s.display(1.95,3.0,0.45,2.4,1,joinery,.fabrics,riser:joinery)
        s.display(3.1,5.2,0.5,2.4,2,lime,.fabrics,riser:grey);s.door(5.9,1.2,2.4,0x3c4043,lime,glazed:0.3,light:false,z:0.03,room:.fabrics);s.display(6.6,W-0.45,0.5,2.4,2,lime,.fabrics,riser:grey)
        s.awning(3.0,W-0.4,2.62,0.8,0.38,lime,0xa8cb5c)
        let g=Front(s.m,f.point(0,0.815),s.u);g.sign("TOYS . . .   TOYS . . .   TOYS . . .",3.6,0.13,0,2.13,0xffffff,6.6)
        s.chimney(3.6,D/2,7.0,8.9,1,width:0.55);s.pipe(W-0.1,3.1,eave-0.2)
        s.done()
    }

    // MARK: No. 98, the long painted house over its drive

    static func longHouse(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-63.06,-74.82),P(-53.45,-67.05)), f=s.f, W=s.w, D=7.55, eave=5.35, peak=8.0, walls=0xe1ded4
        // The drive under the house is the game's own, so it stays open to ride through.
        guard let plan=w.drivePlans[b.id] else {preconditionFailure("No. 98 has lost its drive")}
        w.coveredDrives(plan,b,s.m,eave,walls,fascia:false)
        let l=0.48, r=distance(P(-63.06,-74.82),P(-60.432,-72.689))
        for (x0,x1) in [(0,l),(r,W)] {
            s.face([s.at(x0,0,-0.7),s.at(x1,0,-0.7),s.at(x1,0,eave),s.at(x0,0,eave)],walls,s.out)
            s.face([s.at(x0,D,-0.7),s.at(x1,D,-0.7),s.at(x1,D,eave),s.at(x0,D,eave)],walls,-s.out)
        }
        for (x,k) in [(0.0,-1.0),(W,1.0)] {s.face([s.at(x,0,-0.7),s.at(x,D,-0.7),s.at(x,D,eave),s.at(x,0,eave)],walls,v(s.u*k,0))}
        s.roof(eave,peak,D,clay,walls)
        range(s,[P(-53.6,-76.7),P(-49.9,-74.7),P(-40.58,-93.79),P(-44.44,-95.64)],4.4,6.4,walls,clay)
        for x in [1.95,5.6,9.9] {sash(s,x,1.0,3.35,4.75)}
        for x in [4.15,8.4,10.75] {sash(s,x,1.0,0.95,2.35,3,4,.property);f.box(x,0.07,1.25,0.16,2.42,2.55,0x6f584c)}
        s.door(6.2,0.9,2.3,0x6b4632,0x7b5a40,glazed:0.45,light:false,room:.property);f.box(6.2,0.08,1.4,0.2,2.42,2.56,0x6f584c)
        f.sign("Andrew Murray & Co Estate Agents",4.6,0.27,0.02,2.92,0x1c2850,6.4,font:NSFont(name:"Georgia",size:18))
        f.box(3.85,0.03,0.35,0.05,1.3,1.45,0x8c6b3e)
        s.chimney(4.7,D/2,7.3,10.3,2,width:1.15);s.chimney(W-0.9,D/2,7.3,10.4,3,width:1.35)
        s.done()
    }

    // MARK: Nos 99 to 100a, four narrow shops

    static func mansard(_ s:Shell,_ eave:Double,_ top:Double,_ wall:Int,_ tile:Int,_ dormers:[Double]) {
        let D=7.8, W=s.w, set=0.85, steep=top-0.45
        s.walls(eave,D,wall)
        s.face([s.at(0,0.05,eave),s.at(W,0.05,eave),s.at(W,set,steep),s.at(0,set,steep)],tile,V(s.n.x,0.4,s.n.y))
        s.face([s.at(0,D,eave),s.at(W,D,eave),s.at(W,D-set,steep),s.at(0,D-set,steep)],tile,V(-s.n.x,0.4,-s.n.y))
        for (d,e) in [(set,D/2),(D-set,D/2)] {s.face([s.at(0,d,steep),s.at(W,d,steep),s.at(W,e,top),s.at(0,e,top)],0x4e5056,V(0,1,0))}
        for (x,k) in [(0.0,-1.0),(W,1.0)] {s.face([s.at(x,0.05,eave),s.at(x,set,steep),s.at(x,D/2,top),s.at(x,D-set,steep),s.at(x,D,eave)],wall,v(s.u*k,0))}
        s.f.box(W/2,0.04,W,0.14,eave-0.08,eave+0.08,wall)
        for x in dormers {
            s.f.box(x,-0.45,1.15,0.9,eave+0.25,steep-0.1,white);s.f.box(x,-0.4,1.3,1.05,steep-0.1,steep,white)
            sash(s,x,0.95,eave+0.35,steep-0.2,1,2,z:0.02)
        }
    }
    static func nationwide(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-53.45,-67.05),P(-49.96,-64.24)), f=s.f, W=s.w, slate=0x5e6c75
        mansard(s,6.6,8.75,white,0x4e5056,[1.25,3.25])
        range(s,[P(-48.7,-74.4),P(-45.2,-71.6),P(-42.3,-79.4),P(-46.4,-81.3)],3.2,4.6,white,clay)
        for x in [1.25,3.25] {s.window(x,0.95,3.75,5.15,1,2,joinery)}
        s.fascia(0.1,W-0.1,2.5,3.15,slate,cornice:slate);f.box(2.4,0.165,2.2,0.04,2.56,3.08,0x1f3fa6);f.sign("Nationwide",1.65,0.28,0.19,2.83,0xffffff,2.55,font:NSFont(name:"HelveticaNeue-Bold",size:18));f.box(2.4,0.19,2.2,0.015,2.56,2.6,0xd2333a)
        f.panel(0.2,0.03,0.4,-0.4,2.5,0x9b5137)
        s.door(0.95,0.95,2.4,slate,slate,glazed:0.3,light:false,room:.reception);s.display(1.5,W-0.1,0.5,2.45,3,slate,.reception)
        f.box(3.3,0.1,0.75,0.16,0.75,2.1,0x1f3fa6);f.panel(3.3,0.185,0.45,1.25,1.65,0xb9c2c8)
        f.box(2.3,0.28,0.05,0.55,3.45,4.0,0x1f3fa6)
        s.done()
    }
    static func barber(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-49.96,-64.24),P(-46.47,-61.42)), f=s.f, W=s.w, ash=0x868b8f
        mansard(s,7.15,9.45,cream,0x5e5a55,[1.2,3.25])
        for x in [1.2,3.25] {s.window(x,1.0,4.0,5.6,1,2,joinery)}
        f.box(W/2,0.02,W,0.06,-0.6,2.5,0xa56145)
        s.fascia(0.05,W-0.05,2.5,3.35,ink);f.sign("BARBER CHOP",3.3,0.4,0.17,2.95,0xffffff,W/2);f.sign("TRADITIONAL TURKISH BARBERS",2.5,0.11,0.17,2.63,0xd8b35a,W/2)
        s.display(0.2,1.75,0.7,2.45,2,ash,.reception,riser:0xa56145,z:0.04);s.door(2.2,0.8,2.4,ash,ash,glazed:0.45,light:false,z:0.05,room:.reception)
        s.door(3.7,0.9,2.4,ash,ash,glazed:0.9,light:false,z:0.05)
        f.rod(f.pos(0.12,0.24,2.0),f.pos(0.12,0.24,2.6),0.06,0xf4f3ee,8);for (y,t) in [(2.08,0xc23030),(2.26,0x2b4fa0),(2.44,0xc23030)] {f.rod(f.pos(0.12,0.24,y),f.pos(0.12,0.24,y+0.08),0.064,t,8)}
        s.done()
    }
    /// Upper floors of Nos 100 and 100a. Only the brick above the signs shows
    /// in photographs, so these plain sashes are a guess.
    static func brickUpper(_ s:Shell) {
        let D=7.9, brick=0xa65a3f
        s.walls(8.1,D,brick);s.roof(8.1,9.9,D,moss,brick)
        for x in [1.15,3.1] {for (lo,hi) in [(3.85,5.35),(6.25,7.55)] {s.window(x,0.95,lo,hi,2,2,joinery,head:.brick,trim:0x8f4f37)}}
    }
    static func autoparts(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-46.47,-61.42),P(-43.17,-58.76)), f=s.f, W=s.w
        brickUpper(s)
        f.box(W/2,0.1,W-0.5,0.16,2.65,3.35,0xf4f5f3);f.box(W/2,0.09,W-0.42,0.14,2.61,3.39,0x2b4fa0)
        f.sign("NOT JUST",0.6,0.16,0.19,3.1,0x2f7fc4,0.85);f.sign("AUTOPARTS",2.1,0.36,0.19,3.0,0xd2333a,2.2,font:NSFont(name:"HelveticaNeue-Bold",size:18));f.sign("?",0.25,0.42,0.19,3.0,0x2b4fa0,3.6)
        s.door(0.75,0.8,2.5,joinery,joinery,glazed:0.3,room:.fabrics);s.display(1.25,3.1,0.4,2.5,1,joinery,.fabrics,riser:joinery,transom:2.15);s.door(3.55,0.75,2.5,joinery,joinery,glazed:1.0)
        // Stock set out on the pavement.
        for (i,t) in [0x3a8fd0,0xe06a8a,0xe8e5da,0x5aa84a,0xd9b13f,0xd2333a].enumerated() {let x=1.3+Double(i%3)*0.6;f.box(x,0.4,0.42,0.36,Double(i/3)*0.4,Double(i/3)*0.4+0.36,t)}
        f.rod(f.pos(1.5,0.4,0.8),f.pos(1.5,0.4,1.1),0.14,0xe06a8a,10)
        s.done()
    }
    static func pizza(_ w:World,_ b:Building) {
        let s=Shell(w,b.id,P(-43.17,-58.76),P(-39.88,-56.09)), f=s.f, amber=0xc9732c
        brickUpper(s)
        f.box(1.85,0.1,3.1,0.16,2.65,3.35,0xf4f5f3);f.sign("PATRONS",1.5,0.27,0.19,3.12,0x25304a,1.85,font:NSFont(name:"HelveticaNeue-Bold",size:18));f.sign("PIZZA & BURGER",1.4,0.13,0.19,2.82,0x25304a,1.85)
        s.display(0.35,2.35,0.6,2.5,3,amber,.restaurant,riser:amber,transom:2.1)
        for i in 0..<3 {f.arch(0.68+Double(i)*0.667,0.09,1.75,0.27,0.27,0.05,joinery)}
        s.door(2.85,0.85,2.5,amber,amber,glazed:0.5,room:.restaurant)
        s.done()
    }
}
