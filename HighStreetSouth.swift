import Foundation
import simd

/// The south side of the High Street, from Lancastrian Cottage east to the
/// chequered brick house beyond Thame House. Fronts follow photographs. Backs
/// and the parts named in notes/HighStreetSouth.md are inferred.
///
/// In each front x runs from the left end as seen from the road, which is the
/// east end, and d runs back into the building.
enum HighStreetSouth {
    static let cottage=152495481, timbered=152495551, shop=152495923, carriage=152496086, agents=152496173, dental=152496203, chequered=152497299, starbank=BellLane.house
    static let joinery=0xeeeae0, black=0x26262a, cream=0xeedbc0, white=0xeee9df, paint=0xe8e5da
    static let clay=0x6c463a, mossy=0x5b4a3c, orange=0x854d3d, slate=0x4e5056
    static let red=0x9f4f37, deep=0x98533d, grey=0x947968, stone=0xc9baa0, blue=0x27347a, oak=0x33302d

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case cottage:lancastrian(w)
        case timbered:gabledHouse(w)
        case shop:lowShop(w)
        case carriage:creamHouse(w)
        case agents:threeStorey(w)
        case dental:twinGables(w)
        case chequered:georgian(w)
        case starbank:rendered(w,b)
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// Another front of the same building, drawn from the same level as `s`.
    static func beside(_ s:Shell,_ a:P,_ b:P,side:P?=nil)->Shell {
        Shell(s.world,s.id,a,b,side:side,rise:s.base-s.world.survey.height((a+b)/2))
    }
    /// The upper half of an ellipse on the front, as one flat face.
    static func half(_ s:Shell,_ x:Double,_ wide:Double,_ y:Double,_ rise:Double,_ z:Double,_ tint:Int) {
        s.face((0...12).map{let t=Double($0)/12*Double.pi;return s.f.pos(x+wide/2*cos(t),z,y+rise*sin(t))},tint,s.out)
    }
    /// A round-headed sash with a fan of glazing bars.
    static func roundHead(_ s:Shell,_ x:Double,_ wide:Double,_ low:Double,_ spring:Double,_ rows:Int) {
        s.window(x,wide,low,spring,3,rows,joinery)
        half(s,x,wide,spring,wide/2,0.03,joinery);half(s,x,wide-0.16,spring,wide/2-0.08,0.04,0x344451)
        for a in [0.33,0.67] {
            let t=a*Double.pi, r=wide/2-0.06
            s.f.rod(s.f.pos(x,0.045,spring),s.f.pos(x+r*cos(t),0.045,spring+r*sin(t)),0.014,joinery,4)
        }
    }
    /// A plain range whose front is a gable, closed at the back as well.
    static func range(_ s:Shell,_ depth:Double,_ eave:Double,_ peak:Double,_ wall:Int,_ tile:Int,boards:Int) {
        s.walls(eave,depth,wall);s.gable(0,s.w,eave,peak,depth,tile,wall,boards:boards)
        s.face([s.at(0,depth,eave),s.at(s.w,depth,eave),s.at(s.w/2,depth,peak)],wall,-s.out)
    }
    /// A sash under a moulded hood.
    static func hooded(_ s:Shell,_ x:Double,_ wide:Double,_ low:Double,_ high:Double,_ rows:Int=4) {
        s.window(x,wide,low,high,3,rows,joinery)
        s.f.box(x,0.05,wide+0.16,0.1,high+0.12,high+0.22,joinery);s.f.box(x,0.11,wide+0.42,0.24,high+0.22,high+0.3,joinery)
    }

    // MARK: Lancastrian Cottage

    /// Painted brick and timber: a cruck range end-on to the road, and a lower wing.
    static func lancastrian(_ w:World) {
        let corner=P(-138.3,-110.2), along=normalize(P(-6.1,13.1)), long=14.2
        // The long side that faces the garden. Its right end meets the road.
        let s=Shell(w,cottage,corner+along*long,corner), f=s.f, L=s.w, eave=2.42, peak=5.0, deepth=5.2
        s.walls(eave,deepth,paint);s.roof(eave,peak,deepth,mossy,paint,over:0.2)
        s.chimney(L-3.5,deepth*0.5,4.4,6.9,1,width:1.15,brick:0x9e503d)
        s.dormer(L-1.9,1.25,0.3,2.85,3.7,paint,mossy,2,2,rise:0.72,deep:1.9,boards:oak)
        s.window(L-1.3,1.0,0.95,1.95,2,3,joinery,sill:0x7b4a3c)
        f.box(L-1.25,0.02,2.5,0.08,2.12,2.3,oak)
        for x in [L-2.42,L-0.1] {f.box(x,0.02,0.2,0.09,x<L-1 ? 2.1:0.3,eave,oak)}
        f.box(L-1.3,0.02,0.14,0.08,2.3,eave,oak);s.plinth(0.3,black);s.done()

        // The gable end, with its posts, rail and one cruck blade.
        let g=beside(s,corner,corner+P(along.y,-along.x) * -deepth), h=g.f, W=g.w
        func post(_ x:Double,_ low:Double,_ high:Double,_ wide:Double=0.17) {h.box(x,0.02,wide,0.08,low,high,oak)}
        post(0.12,0.3,2.4,0.26);post(W-0.1,0.3,2.4,0.2);post(1.35,0.3,3.55);post(2.55,0.3,3.0)
        h.box(W/2,0.025,W,0.09,2.18,2.38,oak);h.box(W*0.62,0.025,W*0.42,0.08,3.42,3.56,oak)
        for (a,b) in zip([P(2.35,0.3),P(2.3,2.2),P(2.1,3.5)],[P(2.3,2.2),P(2.1,3.5),P(1.85,4.05)]) {g.board(a,b,0.075,0.2,0.07,oak)}
        for (a,b) in [(P(-0.1,2.3),P(W/2,4.94)),(P(W+0.1,2.3),P(W/2,4.94))] {g.board(a,b,0.09,0.17,0.08,oak,below:true)}
        g.window(3.75,0.85,0.95,2.0,2,3,joinery,sill:0x7b4a3c);g.window(3.0,0.72,2.62,3.4,2,2,joinery,sill:0x7b4a3c)
        h.box(0.62,0.03,0.6,0.04,1.72,1.92,0x5a4030);g.plinth(0.3,black)
        g.leaves([(1.75,0.32,1.75),(1.75,0.3,1.6)],0.2,26,[0x4c6b35,0x5d7d3e,0xc23b5e,0xe06a8a]);g.done()

        // The low wing to the left, and an inferred range behind it.
        let k=beside(s,P(-135.9,-106.3),P(-139.4,-107.95),side:along), e=k.f
        k.walls(2.35,4.6,paint);k.roof(2.35,4.0,4.6,mossy,paint,over:0.2)
        k.casement(k.w*0.52,1.75,0.95,1.95,3,2,3,joinery,sill:0x7b4a3c);e.box(k.w*0.52,0.04,2.2,0.1,2.02,2.2,oak)
        e.circle(0.55,0.02,1.75,0.13,0x3d5596);e.circle(0.55,0.026,1.75,0.1,joinery);k.plinth(0.3,black);k.done()
        let back=beside(s,k.at(0,4.55,0).plan,k.at(k.w,4.55,0).plan,side:along)
        back.walls(2.35,6.5,paint);back.roof(2.35,3.8,6.5,mossy,paint,over:0);back.done()
    }

    // MARK: The gabled house that stands forward

    /// No. 21: a range along the road and a taller cross-wing, in cream render with dark trim.
    static func gabledHouse(_ w:World) {
        let trim=0x4a3b40, wall=0xf0dcb8, corner=P(-125.3,-100.4), inner=P(-130.3,-103.5)
        let s=Shell(w,timbered,corner,inner,side:P(-2.4,4.4)), W=s.w, deepth=5.0, eave=4.5
        s.walls(eave,deepth,wall);s.roof(eave,6.6,deepth,clay,wall,over:0.2)
        for x in [2.05,3.95] {
            s.gable(x-0.72,x+0.72,eave,6.3,2.6,clay,wall,boards:trim,fancy:true,over:0.22,left:4.95,right:4.95)
            s.window(x,0.95,0.9,2.4,1,2,trim);s.window(x,0.92,3.3,4.72,1,2,trim)
        }
        porch(s,5.1,trim);s.door(5.1,0.88,2.1,0x33292c,trim,light:false,step:0.2,room:.home)
        s.band(0,W,-0.6,1.2,0x5a4848,out:0.03);s.pipe(1.2,0,4.3,wall);s.pipe(3.1,0,4.3,wall);s.chimney(1.7,deepth*0.62,6.2,7.6,2,width:0.8,brick:0xb36343)
        s.done()
        // Its end, with an oriel, looks east over the wide pavement.
        let g=beside(s,P(-127.7,-96.0),corner), G=g.w
        g.gable(0.05,G-0.05,eave,6.6,0.1,clay,wall,boards:trim,fancy:true,over:0.34)
        g.bay(G/2,1.95,0.42,2.95,4.0,trim,6,3,cap:clay,skirt:0.3,cant:0.6,capRise:0.4)
        g.casement(1.2,0.8,0.95,2.1,1,2,3,trim);g.casement(3.6,1.0,0.95,2.1,2,2,3,trim);g.band(0,G,-0.6,1.2,0x5a4848,out:0.03);g.done()
        // The cross-wing.
        let away=P(-6.8,12.2), k=beside(s,P(-130.1,-104.9),P(-134.2,-107.0),side:away), K=k.w, d=13.6, high=4.75, apex=7.7
        k.walls(high,d,wall);k.gable(0,K,high,apex,d,clay,wall,boards:trim,fancy:true,over:0.35)
        k.face([k.at(0,d,high),k.at(K,d,high),k.at(K/2,d,apex)],wall,-k.out)
        for (x,wide) in [(K/2-0.62,0.36),(K/2,0.88),(K/2+0.62,0.36)] {k.window(x,wide,1.0,2.65,1,2,trim)}
        k.window(K/2,0.82,3.5,4.95,1,2,trim);k.window(K/2,0.62,5.75,6.6,1,1,trim)
        k.band(0,K,-0.6,1.2,0x5a4848,out:0.03);k.pipe(K-0.1,0,4.5,wall);k.done()
        // Inferred: a low roof fills the corner behind the shop next door.
        let c=beside(s,P(-129.5,-92.8),P(-127.7,-96.0))
        c.walls(3.4,4.2,wall);c.face([c.at(0,0,3.4),c.at(c.w,0,3.4),c.at(c.w,4.2,4.4),c.at(0,4.2,4.4)],orange,V(0,1,0));c.done()
    }
    /// A steep tiled hood on brackets over a door.
    static func porch(_ s:Shell,_ x:Double,_ trim:Int) {
        let half=0.82, reach=0.75, low=2.3, top=3.3
        for q in [-1.0,1] {
            let edge=x+q*half
            s.face([s.f.pos(edge,0,low),s.f.pos(edge,reach,low),s.f.pos(x,reach,top),s.f.pos(x,0,top)],clay,V(s.u.x*q,1,s.u.y*q))
            s.face([s.f.pos(edge,0,low-0.04),s.f.pos(edge,reach,low-0.04),s.f.pos(x,reach,top-0.04),s.f.pos(x,0,top-0.04)],trim,V(0,-1,0))
            s.board(P(edge,low),P(x,top),reach+0.02,0.17,0.04,trim,below:true)
            s.f.rod(s.f.pos(edge-q*0.1,0.04,1.75),s.f.pos(edge-q*0.1,reach-0.1,low-0.02),0.05,trim,6);s.f.box(edge-q*0.1,0.05,0.1,0.1,1.7,2.35,trim)
        }
        s.f.box(x,0.5,0.14,0.14,2.55,2.8,0x232326)
    }

    // MARK: The white shop, No. 19

    static func lowShop(_ w:World) {
        let s=Shell(w,shop,P(-119.3,-90.6),P(-127.0,-95.6),side:P(-5.2,7.6)), f=s.f, W=s.w, charcoal=0x4b4e57, eave=4.75
        s.walls(eave,7.6,paint);s.roof(eave,7.7,7.6,mossy,paint)
        s.door(0.65,0.8,2.15,joinery,light:false,room:.home);f.panel(0.65,0.06,0.24,1.45,1.72,0x344451)
        s.fascia(1.5,8.1,2.55,3.1,charcoal,cornice:joinery)
        // Two small-paned windows on each side of the shop door.
        for (x,wide) in [(3.25,1.95),(6.75,1.7)] {
            f.box(x,0.02,wide+0.5,0.09,-0.6,0.6,charcoal);s.window(x,wide,0.75,2.15,6,5,joinery,z:0.08,display:.reception);f.box(x,0.12,wide+0.2,0.24,2.18,2.3,charcoal)
        }
        s.door(5.0,0.78,2.2,joinery,joinery,glazed:0.7,light:false)
        s.casement(3.65,1.75,3.45,4.4,3,2,3,joinery);s.casement(7.35,1.5,3.45,4.4,3,2,3,joinery)
        s.dormer(2.6,1.1,1.7,6.0,6.8,paint,mossy,2,3,rise:0.6,deep:1.6)
        s.pipe(W-0.1,0,4.5);s.done()
        let r=beside(s,P(-137.3,-77.0),P(-132.1,-75.0),side:P(2.7,-7.2))
        range(r,12.6,3.9,6.6,paint,orange,boards:joinery);r.done()
    }

    // MARK: The cream house with the carriage arch

    static func creamHouse(_ w:World) {
        let a=P(-111.5,-85.7), b=P(-119.3,-90.6), side=P(-4.7,7.3), split=5.5, depth=7.5
        let s=Shell(w,carriage,a,b,side:side), f=s.f, W=s.w, foot=6.45, apex=9.9
        // Gabled part, then the range to its right with a lower eave.
        s.face([s.at(0,0,-0.7),s.at(W,0,-0.7),s.at(W,0,5.9),s.at(0,0,5.9)],cream,s.out)
        s.gable(0,split,5.9,apex,depth,clay,cream,over:0.26,left:foot,right:foot)
        s.face([s.at(0,0,-0.7),s.at(0,depth,-0.7),s.at(0,depth,foot),s.at(0,0,foot)],cream,v(-s.u,0))
        s.face([s.at(0,depth,-0.7),s.at(split,depth,-0.7),s.at(split,depth,foot),s.at(split/2,depth,apex),s.at(0,depth,foot)],cream,-s.out)
        let r=beside(s,a+s.u*split,b,side:side), ridge=9.05, mid=depth/2
        r.walls(5.9,depth,cream);r.roof(5.9,ridge,depth,clay,cream,over:0.2)
        // The range roof runs on until it meets the slope of the gable.
        let start=(foot-5.9)/(ridge-5.9)*mid, inner=split-(ridge-foot)/(apex-foot)*split/2
        for d in [start,depth-start] {s.face([s.at(split,d,foot),s.at(split,mid,ridge),s.at(inner,mid,ridge)],clay,V(0,1,0))}
        s.rear(depth,cream,clay)   // Both parts share one mesh and one level.

        // White moulded verge with returned ends, and a cornice over the attic windows.
        for x in [0.12,split-0.12] {f.box(x,0.2,0.62,0.4,foot-0.32,foot-0.16,joinery);f.box(x,0.16,0.5,0.3,foot-0.46,foot-0.32,joinery)}
        f.box(split/2,0.07,2.5,0.14,8.17,8.27,joinery)
        for x in [2.15,3.4] {s.window(x,0.62,6.75,8.05,3,4,joinery)}
        hooded(s,1.45,0.85,3.7,5.2);hooded(s,4.25,0.95,3.7,5.25);hooded(s,7.6,1.08,3.75,5.4)
        // One sash between two narrow ones.
        s.window(4.25,1.9,0.8,2.72,1,1,joinery)
        for (x,k) in [(3.54,2),(4.25,3),(4.96,2)] {s.pane(f,w.residential.register(f,1.7,"street-kit/triple"),x,k==3 ? 0.88:0.44,0.84,2.7,k,4,joinery,0.05)}
        s.plinth(0.34,black)
        s.door(1.45,0.92,2.6,black,cream,step:0.16,room:.home)
        f.circle(5.88,0.02,2.68,0.215,0xe8eef4);f.circle(5.88,0.026,2.68,0.195,0x2f78b8);f.sign("FRANK H KIRBY",0.3,0.045,0.034,2.7,0xf2f4f6,5.88)
        // Carriage doors under a low arch.
        let c=7.8, wide=1.95
        f.panel(c,0.03,wide,-0.5,2.05,black);half(s,c,wide,2.05,0.78,0.03,black)
        for x in [-0.72,-0.24,0.24,0.72] {f.box(c+x,0.045,0.4,0.03,0.25,1.05,0x323237);f.box(c+x,0.045,0.4,0.03,1.18,2.15,0x323237)}
        f.box(c,0.05,0.05,0.04,0.02,2.8,0x17171a)
        // Flat-topped dormer.
        let q=1.05, x0=7.1, x1=8.2, top=8.15
        s.face([s.at(x0,q,6.6),s.at(x1,q,6.6),s.at(x1,q,top),s.at(x0,q,top)],joinery,s.out)
        for (x,k) in [(x0,-1.0),(x1,1.0)] {s.face([s.at(x,q,6.6),s.at(x,q+1.8,6.6),s.at(x,q+1.8,top),s.at(x,q,top)],0xd9dbd8,v(s.u*k,0))}
        s.face([s.at(x0-0.12,q-0.15,top),s.at(x1+0.12,q-0.15,top),s.at(x1+0.12,q+2.0,top+0.12),s.at(x0-0.12,q+2.0,top+0.12)],0x6d7276,V(0,1,0))
        f.box(7.65,0.05-q,1.32,0.2,top-0.12,top,joinery);s.window(7.65,0.66,6.95,7.98,3,4,joinery,z:0.02-q)
        s.chimney(W-0.42,mid,8.3,12.6,1,width:0.68,brick:0x964f3a);s.chimney(5.9,6.2,7.0,10.3,3,width:1.3,brick:0x964f3a)
        s.pipe(0.08,0,6.0,joinery);s.pipe(W-0.12,0,5.65,joinery)
        s.done()
    }

    // MARK: Three storeys with stone window frames

    static func threeStorey(_ w:World) {
        let line=[P(-100.0,-75.5),P(-111.5,-85.7),P(-116.0,-78.1),P(-118.6,-72.2),P(-111.8,-66.0)]
        let s=Shell(w,agents,line[0],line[1]), f=s.f, W=s.w, eave=9.65, buff=0xe6dac4
        for i in line.indices {
            let p=line[i], q=line[(i+1)%line.count], d=normalize(q-p)
            s.face([v(p,-0.7),v(q,-0.7),v(q,eave),v(p,eave)],red,v(P(-d.y,d.x),0))
        }
        GreyhoundLane.skirt(s,line,4.3,s.base+eave,s.base+11.35,slate)
        // Eaves cornice: a stone band, brackets and brick between them.
        s.band(0,W,8.98,0.11,stone,out:0.09);s.band(0,W,9.42,0.13,stone,out:0.2)
        for i in 0...14 {f.box(0.2+(W-0.4)*Double(i)/14,0.09,0.2,0.18,9.09,9.42,stone)}
        // Ground floor in cream render under a moulded cornice.
        f.box(W/2,0.03,W,0.08,-0.7,3.62,buff);f.box(W/2,0.11,W+0.06,0.24,3.62,3.76,buff);f.box(W/2,0.07,W,0.16,3.5,3.62,buff)
        f.box(W/2,0.09,W,0.06,-0.7,0.42,buff)
        for (c,count) in [(3.05,2),(7.4,2),(11.35,2),(14.5,1)] {
            let wide=count==2 ? 2.5:1.25, at=count==2 ? [c-0.56,c+0.56]:[c]
            // Stone runs from the cornice to the eaves, with a brick apron under each window.
            for k in [-1.0,1] {f.box(c+k*(wide/2-0.12),0.05,0.24,0.12,3.76,8.98,stone)}
            if count==2 {f.box(c,0.05,0.2,0.12,3.76,8.98,stone)}
            f.box(c,0.045,wide,0.1,5.82,6.42,stone);f.box(c,0.13,wide+0.2,0.28,6.42,6.55,stone);f.box(c,0.045,wide,0.1,8.68,8.98,stone)
            for x in at {
                s.window(x,0.84,4.12,5.82,1,2,joinery,sill:stone,z:0.03);s.window(x,0.84,7.0,8.68,1,2,joinery,sill:stone,z:0.03)
            }
        }
        // Two pairs of display windows, the main door and the door to the upper floors.
        for c in [3.05,11.35] {
            for x in [c-0.56,c+0.56] {s.window(x,0.86,0.75,2.72,1,2,joinery,z:0.09,display:.property)}
            f.box(c,0.13,2.7,0.08,2.98,3.32,blue)
        }
        s.door(7.4,0.95,2.8,blue,joinery,z:0.08,step:0.1)
        for x in [6.42,8.38] {s.window(x,0.34,1.05,2.75,1,2,joinery,z:0.09)}
        for x in [6.75,8.05] {f.box(x,0.15,0.2,0.18,2.75,3.35,buff)}
        half(s,7.4,2.7,3.6,0.62,0.24,buff);half(s,7.4,2.3,3.62,0.44,0.25,0xd2c5aa);f.box(7.4,0.2,0.42,0.2,3.0,4.0,buff)
        s.door(14.5,0.92,2.9,blue,joinery,z:0.08,step:0.1,room:.reception)
        s.hanging(8.85,2.75,0.8,0.55,blue,[],0xffffff,reach:0.15,border:blue,scroll:false)
        s.chimney(8.3,4.2,10.6,13.1,3,width:1.35);s.chimney(W-0.75,4.4,10.2,13.3,3,width:1.35)
        s.pipe(0.12,3.7,9.2);s.pipe(W-0.12,3.7,9.2);s.done()
    }

    // MARK: Thame House

    static func twinGables(_ w:World) {
        let s=Shell(w,dental,P(-92.4,-68.4),P(-100.0,-75.5),side:P(-5.7,6.0)), f=s.f, W=s.w, h=W/2, coping=0x8f8468, depth=7.8
        s.walls(6.2,depth,deep);s.rear(depth,deep,mossy)
        for i in 0..<2 {
            let l=Double(i)*h
            s.gable(l+0.02,l+h-0.02,6.2,9.45,depth,mossy,deep,boards:coping,over:0.05)
            s.face([s.at(l,depth,6.2),s.at(l+h,depth,6.2),s.at(l+h/2,depth,9.45)],deep,-s.out)
            f.box(l+h/2,-0.02,0.3,0.24,9.25,9.62,coping)
            let x=l+h*0.5+(i==0 ? 0.05:0.1)
            s.window(x,0.95,3.85,5.8,1,2,joinery,head:.brick,trim:0x7f4230,sill:0x5a4a44)
        }
        for x in [0.14,h,W-0.14] {f.box(x,0.03,0.3,0.16,6.05,6.25,coping)}
        // A wide arch filled with white joinery, and a small arched entrance.
        let c=2.9, wide=2.7
        half(s,c,wide+0.36,1.9,0.98,0.012,0x7f4230);half(s,c,wide,1.9,0.8,0.02,joinery);half(s,c,wide-0.2,1.98,0.66,0.03,0x5a6a62)
        f.panel(c,0.02,wide,-0.4,1.92,joinery)
        for i in 0..<4 {
            let x=c+(Double(i)-1.5)*0.65
            f.panel(x,0.035,0.44,0.62,1.45,0x344451);half(s,x,0.44,1.45,0.22,0.035,0x344451);f.box(x,0.035,0.44,0.02,0.12,0.5,0xdad6ca)
        }
        for x in [-0.65,0,0.65] {f.box(c+x,0.04,0.05,0.03,1.95,2.55,joinery)}
        half(s,8.0,1.5,2.05,0.76,0.012,0x7f4230);half(s,8.0,1.08,2.05,0.54,0.02,0x2a1f1c);f.panel(8.0,0.02,1.08,-0.4,2.06,0x2a1f1c)
        f.box(8.0,0.03,0.9,0.03,0.05,2.05,0x4a2d25)
        s.band(h,W,3.2,0.08,0x7f4230,out:0.03)
        f.box(5.95,0.05,1.75,0.06,1.6,2.3,0x1d1e22);f.sign("THAME HOUSE",1.5,0.2,0.09,2.08,0xf4f2ea,5.95);f.sign("DENTAL PRACTICE",1.5,0.14,0.09,1.78,0xf4f2ea,5.95)
        for x in [h,W-0.1] {s.pipe(x,0,6.0)}
        s.chimney(h*1.5,4.6,8.6,10.1,1,width:0.6);s.done()
    }

    // MARK: Chequered brick, three storeys and five bays

    static func georgian(_ w:World) {
        let s=Shell(w,chequered,P(-84.8,-57.1),P(-92.7,-66.4),side:P(-5.9,5.6)), f=s.f, W=s.w, depth=7.0
        s.walls(8.6,depth,grey,side:deep);s.rear(depth,deep,orange)
        s.roof(8.6,10.25,depth,orange,deep,over:-0.25)
        // Parapet over a brick cornice, returned at both ends.
        f.box(W/2,-0.12,W,0.3,8.5,9.62,grey);f.box(W/2,-0.12,W+0.1,0.42,9.62,9.72,stone)
        f.box(W/2,0.05,W+0.05,0.2,8.42,8.62,red);f.box(W/2,0.02,W,0.1,8.28,8.42,red)
        for y in [2.85,5.98] {s.band(0,W,y,0.24,red,out:0.045)}
        for (x,k) in [(0.0,1.0),(W,-1.0)] {s.quoins(x,0,8.3,red,k)}
        let step=(W-0.9)/5
        for i in 0..<5 {
            let x=0.45+step*(Double(i)+0.5)
            // Red brick frames each window from floor to floor.
            for (low,high) in [(0.75,2.45),(3.45,5.4),(6.75,7.98)] where i != 2 || low>6 {
                for k in [-1.0,1] {s.band(x+k*0.63-0.09,x+k*0.63+0.09,low-0.05,high-low+0.1,red,out:0.02)}
                s.window(x,1.02,low,high,3,low>6 ? 3:4,joinery,head:.brick,trim:red)
            }
        }
        let c=W/2
        half(s,c,1.5,5.3,0.75,0.012,red);for k in [-1.0,1] {s.band(c+k*0.64-0.1,c+k*0.64+0.1,3.4,1.9,red,out:0.02)}
        roundHead(s,c,1.08,3.45,5.3,4)
        f.box(c,0.05,1.7,0.12,-0.4,2.6,joinery);f.box(c,0.14,1.95,0.34,2.6,2.74,joinery)
        s.door(c,0.95,2.45,black,joinery,z:0.12,step:0.16)
        s.pipe(W-0.12,0,8.2);s.plinth(0.3,0x7d6a5c);s.done()
    }

    // MARK: The rendered house beside the cottage

    /// The Mac game's own front, with rendered walls in place of brick ones.
    static func rendered(_ w:World,_ b:Building) {
        let p=b.points, centre=p.reduce(P.zero,+)/Double(p.count), ground=w.survey.height(centre), h=w.wallHeight(b)
        let m=w.tile(centre), stucco=0xe6dac4, stone=0xefe6d5
        m.offset=ground
        w.roofs[b.id]?.draw(m,h,0x74767a,stucco)
        _=w.bellFront(b,m,p[0],p[5],h)
        for (a,c) in GreyhoundLane.sides(p) where !([p[0],p[5]].contains(a) && [p[0],p[5]].contains(c)) {m.wall(a,c,-0.7,h+0.12,stucco)}
        m.offset=0
        func level(_ a:P,_ c:P)->Shell {Shell(w,b.id,a,c,rise:ground-w.survey.height((a+c)/2))}
        func framed(_ s:Shell,_ x:Double,_ low:Double,_ high:Double,_ rows:Int) {
            s.window(x,1.0,low,high,3,rows,stone,head:.trim,trim:stone)
        }
        // Towards the cottage: three real windows, a blind one and a blind roundel.
        let s=level(p[1],p[0]), f=s.f, W=s.w, blind=3.6, real=7.4
        for (y,d) in [(h-0.69,0.2),(h-0.53,0.34),(h-0.43,0.26),(h+0.12,0.2)] {f.box(W/2,0.04,W+0.04,d,y,y+0.124,stone)}
        framed(s,real,0.8,2.77,4);framed(s,real,3.21,5.19,4);framed(s,real,6.37,7.36,2)
        for k in [-1.0,1] {f.box(blind+k*0.56,0.04,0.14,0.1,3.12,5.31,stone)}
        f.box(blind,0.04,1.26,0.1,5.19,5.32,stone);f.box(blind,0.07,1.36,0.16,3.1,3.21,stone);f.panel(blind,0.006,0.98,3.21,5.19,0xc9c4b4)
        // The front stands a little proud, so close the corner between them.
        f.box(W-0.05,0,0.16,0.04,-0.5,h-0.4,stucco)
        // The blind roundel and its ring.
        s.face((0..<20).map{let t=Double($0)/20*2*Double.pi;return f.pos(blind+0.41*cos(t),0.006,6.87+0.41*sin(t))},0xc9c4b4,s.out)
        for i in 0..<20 {
            func q(_ k:Int,_ r:Double)->V {let t=Double(k)/20*2*Double.pi;return f.pos(blind+r*cos(t),0.05,6.87+r*sin(t))}
            s.face([q(i,0.39),q(i+1,0.39),q(i+1,0.55),q(i,0.55)],stone,s.out)
        }
        s.chimney(1.0,0.5,h,h+0.75,2,width:1.0,brick:stucco);s.done()
        // Inferred: plain sashes at the back.
        let r=level(p[2],p[1])
        for x in [r.w*0.28,r.w*0.72] {framed(r,x,3.21,5.19,4);framed(r,x,6.37,7.36,2)}
        framed(r,r.w*0.28,0.8,2.77,4);r.door(r.w*0.72,0.95,2.5,black,stone,room:.home);r.done()
    }

    // MARK: The cottage garden

    static func ground(_ w:World) {
        // Brick wall with rounded piers and an iron gate.
        let a=P(-134.35,-107.4), b=P(-139.75,-118.9), d=normalize(b-a), long=distance(a,b), gate=(4.7,6.1), brick=0x9f5340
        Priestend.rubbleWall(w,[a,a+d*gate.0],1.05,brick,cap:0x8a4a38);Priestend.rubbleWall(w,[a+d*gate.1,b],1.05,brick,cap:0x8a4a38)
        w.barrier(a+d*gate.0,a+d*gate.1,0.05)
        for x in [gate.0-0.2,gate.1+0.2] {
            let p=a+d*x;w.parkMesh(p,d) {f in f.box(0,0,0.5,0.46,-0.4,1.32,brick);f.box(0,0,0.42,0.4,1.32,1.42,0x8a4a38);f.box(0,0,0.26,0.36,1.42,1.49,0x8a4a38)}
        }
        w.parkMesh(a+d*(gate.0+gate.1)/2,d) {f in
            let wide=gate.1-gate.0-0.1
            for y in [0.12,0.95,1.15] {f.box(0,0,wide,0.03,y,y+0.035,black)}
            for i in 0...10 {let x=(Double(i)/10-0.5)*wide;f.box(x,0,i%5==0 ? 0.04:0.018,0.02,0.06,1.25+0.1*abs(x)/wide,black)}
        }
        // Boarded gate to the back, between the cottage and its neighbour.
        let p=P(-135.85,-106.35), q=P(-134.55,-106.75), m=w.tile(p);m.offset=w.survey.height(p)
        let t=Front(m,(p+q)/2,p-q), wide=distance(p,q)
        for s in [1.0,-1.0] {
            let g=Front(m,(p+q)/2,(q-p)*s);g.panel(0,0.03,wide,-0.3,2.05,0x4d7f7c)
            for x in [-0.3,0.3] {for (l,h) in [(0.2,0.95),(1.1,1.85)] {g.box(x,0.04,0.44,0.02,l,h,0x447270)}}
        }
        t.box(0,0,wide+0.06,0.12,2.05,2.13,0x447270);m.offset=0;w.barrier(p,q,0.06)
        // Pots and shrubs by the cottage door and the Georgian house.
        let s=Shell(w,cottage,P(-135.9,-106.3),P(-139.4,-107.95),rise:0.02), green=[0x4c6b35,0x3d5a2c,0x5d7d3e,0x6b8a45]
        s.leaves([(2.9,0.55,0.4),(3.05,0.5,0.8),(2.7,0.6,0.25),(1.2,0.4,0.25)],0.36,60,green)
        s.leaves([(1.2,0.4,0.42),(3.5,1.7,0.55)],0.2,24,[0xc23b5e,0xe06a8a,0xe9e2ee]);s.done()
        let k=Shell(w,cottage,P(-139.6,-111.6),P(-142.2,-113.2),rise:0.02)
        for (i,x) in [0.2,1.0,1.8].enumerated() {
            k.f.rod(k.f.pos(x,0.5,0),k.f.pos(x,0.5,0.36),0.2,[0xa9603f,0x8d8674,0x2f4468][i],10);k.leaves([(x,0.5,0.52)],0.22,30,green)
        }
        k.done()
        for (i,p) in [P(-141.0,-114.6),P(-140.4,-116.1)].enumerated() {
            let r=Shell(w,cottage,p,p+P(-0.5,-0.9),rise:0);r.leaves([(0,0,0.45),(0.2,0.1,0.7),(-0.2,0,0.6)],0.5,90,i==0 ? green:green+[0xe3c3cf]);r.done()
        }
    }
}
private extension V {var plan:P {P(x,z)}}
