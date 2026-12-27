import Foundation
import simd

/// The east side of Southern Road, from the cottages by the Rising Sun to
/// No. 47. Nos 1 to 19 stand on the pavement, the later houses behind gardens.
enum SouthernRoad {
    static let white=0xeee9df, cream=0xe6dcc6, joinery=0xf3f1ec, black=0x26262a
    static let clay=0x854d3d, moss=0x704739, slate=0x4e5056, brown=0x593a30, russet=0x774736
    static let red=0xa05039, brindle=0xa9624b, buffRed=0xb06548, lead=0x5d6267

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case 152405448:oneAndThree(w)
        case 152405938:five(w)
        case 152405962:sevenAndNine(w)
        case 152406023:Shell(w,b.id,P(-186.8,-94.6),P(-188.1,-90.6)).rear(7.2,red,clay)
        case 152406047:eleven(w)
        case 152406077:thirteenToSeventeen(w)
        case 152406123:Shell(w,b.id,P(-193.2,-70.7),P(-195.0,-64.8)).rear(8.7,brindle,clay)
        case 152406177:nineteen(w)
        case 152406303:bungalow(w)
        case 152406306:pair(w,b.id,P(-193.55,-40.32),P(-197.9,-27.3),Pair())
        case 152406659:pair(w,b.id,P(-202.0,-11.3),P(-206.15,1.0),Pair())
        case 154791407:pair(w,b.id,P(-213.2,62.6),P(-217.6,73.8),Pair(upper:0xa45a3d,lower:0xa45a3d,panel:joinery,tile:russet,hip:0.75,depth:8,back:0,gabledPorch:true,plainBoards:true))
        case 152406526:
            house(w,b.id,P(-197.1,-23.9),P(-198.5,-19.4),P(-200.8,-20.2),P(-202.3,-15.5),House(garage:true,wall:0xa65a3f,tile:brown,trim:joinery,depth:9,back:2.2))
        case 152664840:
            house(w,b.id,P(-204.5,4.6),P(-206.2,9.5),P(-208.4,8.7),P(-210.0,13.6),House(wall:0xa65a3f,tile:russet,trim:joinery,depth:8.8,back:2,door:0x26404f))
        case 152664895:victorians(w)
        case 154791372:
            house(w,b.id,P(-212.4,32.4),P(-213.4,34.9),P(-214.2,34.6),P(-215.3,38.2),House(wall:red,tile:russet,trim:0xc18961,depth:8.6,back:0,door:0x2f4a3a,sashes:true))
        case 154791388:
            house(w,b.id,P(-214.8,42.8),P(-216.1,46.5),P(-218.0,45.7),P(-219.3,50.4),House(wall:0xa45a3d,tile:brown,trim:joinery,depth:8.4,back:0,door:0x5e2226))
        // Drawn with the house next door.
        case 152405586,152406107,152406320,152406877,152664930:break
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// A dormer under a tiled hip instead of a gable.
    static func hipped(_ s:Shell,_ x:Double,_ width:Double,_ set:Double,_ low:Double,_ high:Double,_ wall:Int,_ tile:Int,_ cols:Int,_ rows:Int) {
        let l=x-width/2, r=x+width/2, top=high+0.05, deep=1.9, up=V(0,1,0), o=0.12
        s.face([s.at(l,set,low-0.3),s.at(r,set,low-0.3),s.at(r,set,top),s.at(l,set,top)],wall,s.out)
        for (k,d) in [(l,-1.0),(r,1.0)] {s.face([s.at(k,set,low-0.3),s.at(k,set+deep,low-0.3),s.at(k,set+deep,top),s.at(k,set,top)],wall,v(s.u*d,0))}
        let peak=top+0.55, a=s.at(l-o,set-o,top-0.05), b=s.at(r+o,set-o,top-0.05), c=s.at(x,set+0.75,peak), e=s.at(x,set+deep+0.6,peak)
        s.face([a,b,c],tile,up+s.out)
        s.face([a,c,e,s.at(l-o,set+deep+0.6,top-0.05)],tile,up);s.face([b,s.at(r+o,set+deep+0.6,top-0.05),e,c],tile,up)
        s.face([a,b,s.at(r+o,set,top-0.05),s.at(l-o,set,top-0.05)],joinery,-up)
        s.window(x,width-0.22,low,high,cols,rows,joinery,z:0.015-set)
    }
    /// A single-storey range across the back, under a lean-to roof.
    static func lean(_ s:Shell,_ l:Double,_ r:Double,_ from:Double,_ to:Double,_ high:Double,_ low:Double,_ wall:Int,_ tile:Int) {
        for (x,d) in [(l,-1.0),(r,1.0)] {s.face([s.at(x,from,-0.7),s.at(x,to,-0.7),s.at(x,to,low),s.at(x,from,high)],wall,v(s.u*d,0))}
        s.face([s.at(l,to,-0.7),s.at(r,to,-0.7),s.at(r,to,low),s.at(l,to,low)],wall,-s.out)
        s.face([s.at(l-0.1,from,high+0.03),s.at(r+0.1,from,high+0.03),s.at(r+0.1,to+0.15,low),s.at(l-0.1,to+0.15,low)],tile,V(0,1,0))
    }
    /// Walls standing out from the front under a hipped roof that runs back into the main one.
    static func wing(_ s:Shell,_ l:Double,_ r:Double,_ out:Double,_ eave:Double,_ peak:Double,_ wall:Int,_ tile:Int,_ board:Int) {
        let mid=(l+r)/2, half=(r-l)/2, o=0.3, up=V(0,1,0), y=eave-0.12
        s.face([s.at(l,-out,-0.7),s.at(r,-out,-0.7),s.at(r,-out,eave),s.at(l,-out,eave)],wall,s.out)
        for (x,d) in [(l,-1.0),(r,1.0)] {s.face([s.at(x,-out,-0.7),s.at(x,0,-0.7),s.at(x,0,eave),s.at(x,-out,eave)],wall,v(s.u*d,0))}
        let a=s.at(l-o,-out-o,y), b=s.at(r+o,-out-o,y), c=s.at(mid,half-out,peak), back=half+1.6, e=s.at(mid,back,peak)
        s.face([a,b,c],tile,up+s.out);s.face([a,c,e,s.at(l-o,back,y)],tile,up);s.face([b,s.at(r+o,back,y),e,c],tile,up)
        s.face([a,b,s.at(r+o,-out,y),s.at(l-o,-out,y)],board,-up)
        s.f.box(mid,out+o-0.02,r-l+2*o,0.04,y-0.14,y+0.02,board)
        s.ridgeTiles(c,e,tile)
    }
    /// The three faces below, between or above the lights of a bay.
    static func apron(_ s:Shell,_ x:Double,_ width:Double,_ project:Double,_ cant:Double,_ low:Double,_ high:Double,_ tint:Int,grow:Double=0) {
        let c=width-2*project*cant, p=project+grow, h=width/2+grow
        let q=[P(x-h,0),P(x-c/2-grow*0.4,p),P(x+c/2+grow*0.4,p),P(x+h,0)]
        for (a,b) in zip(q,q.dropFirst()) {
            let m=(a+b)/2-P(x,0)
            s.face([s.f.pos(a.x,a.y,low),s.f.pos(b.x,b.y,low),s.f.pos(b.x,b.y,high),s.f.pos(a.x,a.y,high)],tint,v(s.u*m.x+s.n*m.y,0))
        }
    }
    static func render(_ s:Shell,_ depth:Double,_ low:Double,_ high:Double,_ tint:Int) {
        s.face([s.at(0,-0.02,low),s.at(s.w,-0.02,low),s.at(s.w,-0.02,high),s.at(0,-0.02,high)],tint,s.out)
        for (x,d) in [(-0.02,-1.0),(s.w+0.02,1.0)] {s.face([s.at(x,0,low),s.at(x,depth,low),s.at(x,depth,high),s.at(x,0,high)],tint,v(s.u*d,0))}
    }

    // MARK: Nos 1 to 19

    /// Two low cottages, white and cream over one tiled roof with hipped dormers.
    static func oneAndThree(_ world:World) {
        let s=Shell(world,152405448,P(-179.4,-117.2),P(-182.4,-107.6)), w=s.w, f=s.f, party=w*0.49, green=0x2aa84a, stone=0xd8cdb8
        s.walls(2.95,7.2,white);s.roof(2.95,5.75,7.2,clay,white,over:0.2)
        s.face([s.at(party,-0.012,0.2),s.at(w,-0.012,0.2),s.at(w,-0.012,2.92),s.at(party,-0.012,2.92)],stone,s.out)
        s.door(1.0,0.86,1.95,green,white,light:false,z:0.01,room:.home);s.door(w-0.62,0.8,1.95,green,stone,glazed:1.45,light:false,z:0.02,room:.home)
        s.window(3.0,1.1,0.85,1.95,4,4,joinery,head:.arch,trim:white,z:0.03);s.window(w-3.1,1.0,0.85,1.9,4,4,joinery,head:.arch,trim:stone,z:0.03)
        hipped(s,2.9,1.35,0.5,3.2,4.15,joinery,clay,2,2);hipped(s,w-3.5,1.3,0.5,3.2,4.1,joinery,clay,4,3)
        s.plinth(0.22,black);s.pipe(0.12,0,2.8)
        s.chimney(party,3.4,5.1,7.5,2,width:0.95,brick:0x93553e);s.chimney(w-0.4,4.9,4.3,7.2,1,width:0.7)
        // A dark green gate in a brick wall, level with the front.
        f.box(-0.62,-0.14,0.95,0.06,0.02,1.9,0x24543a);for k in 0..<5 {f.box(-1.0+0.19*Double(k),-0.105,0.012,0.012,0.05,1.85,0x1c4430)}
        f.box(-0.07,-0.14,0.14,0.22,-0.4,2.0,red);f.box(-4.0,-0.14,5.8,0.22,-0.7,1.95,red);f.box(-3.45,-0.14,6.9,0.28,1.95,2.04,0x8a4a38)
        s.done()
    }
    /// No. 5, listed: a timber-framed gable whose roof sweeps down over a garage.
    static func five(_ world:World) {
        let id=152405938, s=Shell(world,id,P(-182.4,-107.6),P(-185.3,-98.7)), f=s.f, timber=0x2c2826, brick=0xa65440, up=V(0,1,0)
        let end=8.45, kink=4.85, peak=P(2.4,7.75), deep=8.6
        func top(_ x:Double)->Double {x<peak.x ? 4.3+(peak.y-4.3)*x/peak.x:x<kink ? peak.y-(peak.y-4.55)*(x-peak.x)/(kink-peak.x):4.55-(4.55-2.15)*(x-kink)/(end-kink)}
        for z in [0.0,deep] {
            let o=z==0 ? s.out:-s.out
            s.face([s.at(0,z,-0.7),s.at(kink,z,-0.7),s.at(kink,z,4.55),s.at(peak.x,z,peak.y),s.at(0,z,4.3)],white,o)
            s.face([s.at(kink,z,-0.7),s.at(end,z,-0.7),s.at(end,z,2.15),s.at(kink,z,4.55)],white,o)
        }
        s.face([s.at(0,0,-0.7),s.at(0,deep,-0.7),s.at(0,deep,4.3),s.at(0,0,4.3)],white,v(-s.u,0))
        s.face([s.at(end,0,-0.7),s.at(end,deep,-0.7),s.at(end,deep,2.15),s.at(end,0,2.15)],brick,v(s.u,0))
        for (a,b) in [(P(-0.2,4.02),peak),(peak,P(kink,4.55)),(P(kink,4.55),P(end+0.2,2.02))] {
            s.face([s.at(a.x,-0.18,a.y+0.06),s.at(b.x,-0.18,b.y+0.06),s.at(b.x,deep+0.1,b.y+0.06),s.at(a.x,deep+0.1,a.y+0.06)],clay,up)
            s.board(P(a.x,a.y+0.04),P(b.x,b.y+0.04),0.19,0.2,0.05,timber,below:true)
        }
        s.ridgeTiles(s.at(peak.x,-0.18,peak.y+0.06),s.at(peak.x,deep,peak.y+0.06),clay)
        // The frame: rails, posts up to the slope and two curved braces.
        for (l,r,y) in [(0.0,end-0.1,2.2),(0,kink,4.25),(1.15,3.7,5.75)] {f.box((l+r)/2,0.02,r-l,0.05,y,y+0.17,timber)}
        for (x,lo) in [(0.09,0.5),(1.2,2.2),(2.3,0.5),(3.4,2.2),(kink-0.05,0.5),(5.9,2.2),(6.95,2.2)] {f.box(x,0.02,0.17,0.05,lo,top(x)-0.05,timber)}
        f.box(kink/2,0.02,kink,0.05,0.42,0.56,timber)
        s.board(P(0.2,3.2),P(1.15,4.25),0.045,0.15,0.03,timber);s.board(P(4.7,3.2),P(3.5,4.25),0.045,0.15,0.03,timber)
        s.window(1.72,0.92,1.05,2.18,3,4,joinery,z:0.05);s.window(2.86,0.95,3.35,4.15,3,2,joinery,z:0.05)
        s.door(4.2,0.72,2.0,joinery,timber,glazed:1.05,light:false,z:0.02,room:.home)
        f.box(kink/2-0.32,0.03,kink-0.95,0.06,-0.7,0.42,black)
        // Brick piers either side of a white roller door.
        for (l,r) in [(kink+0.03,5.3),(7.75,end)] {f.box((l+r)/2,0.02,r-l,0.08,-0.7,2.2,brick)}
        f.panel(6.52,0.03,2.44,-0.5,2.2,0xf1f0ec);for k in 0..<10 {f.box(6.52,0.035,2.42,0.014,0.2*Double(k)+0.06,0.2*Double(k)+0.075,0xc9c8c4)}
        // The gate between this house and No. 7.
        let gate=(end+s.w)/2;f.box(gate,-0.1,s.w-end-0.06,0.06,0.02,1.85,joinery);for k in 0..<4 {f.box(gate-0.3+0.2*Double(k),-0.065,0.012,0.012,0.08,1.8,0xc9c8c4)}
        s.done()
    }
    /// Nos 7 and 9: red brick, two gablets with carved boards and tiny arched lights.
    static func sevenAndNine(_ world:World) {
        let s=Shell(world,152405962,P(-185.3,-98.7),P(-188.1,-90.6)), w=s.w, f=s.f, sage=0xa9b3a8
        s.walls(4.65,7.2,red);s.roof(4.65,7.3,7.2,clay,red,over:0.2)
        // White boarding fills the top of the north end.
        s.face([s.at(-0.02,0.3,4.6),s.at(-0.02,6.9,4.6),s.at(-0.02,3.6,7.05)],joinery,v(-s.u,0))
        for (x,y) in [(2.55,0.0),(6.0,0)] {
            s.gable(x-1.35,x+1.35,4.55+y,6.35,2.7,clay,red,boards:0x33363b,z:0.02,over:0.3)
            // Scalloped edge along the boards.
            for side in [-1.0,1] {for k in 0..<9 {let t=(Double(k)+0.5)/9;f.panel(x+side*1.5*(1-t),0.33,0.12,4.3+1.93*t-0.13,4.3+1.93*t+0.05,0x33363b)}}
            s.window(x,0.5,4.85,5.35,2,2,joinery,head:.arch,trim:0x964f3a,z:0.04)
            s.window(x,0.98,2.95,4.2,3,4,joinery,head:.brick,trim:0x964f3a,z:0.03)
            s.window(x,1.15,0.85,2.0,4,4,joinery,head:.brick,trim:0x964f3a,z:0.03)
        }
        s.door(0.95,0.85,2.02,sage,sage,light:false);s.door(4.25,0.8,2.02,sage,sage,light:false);s.door(w-0.85,0.8,2.02,0x26262a,black,light:false)
        f.box(w/2,0.03,w,0.07,4.45,4.62,0x964f3a);s.plinth(0.2,black)
        s.pipe(0.12,0,4.5);s.pipe(4.72,0,4.5)
        s.chimney(0.55,3.6,6.5,8.9,2,width:1.05,brick:0xa65440);s.done()
    }
    /// No. 11: painted white, with brick at its south end. Only its edges show in photographs.
    static func eleven(_ world:World) {
        let id=152406047, s=Shell(world,id,P(-188.1,-90.6),P(-190.8,-82.0)), w=s.w
        s.walls(4.5,7.5,white,side:brindle);s.rear(7.5,white,clay);s.roof(4.5,6.9,7.5,moss,brindle,over:0.2)
        for x in [1.3,w/2,w-1.4] {s.casement(x,1.1,3.05,4.1,2,1,2,joinery)}
        for x in [1.5,w-1.7] {s.casement(x,1.4,0.85,2.05,2,2,2,joinery)}
        s.door(w/2,0.88,2.05,black,glazed:1.3,light:false,room:.home)
        s.plinth(0.25,black);s.pipe(0.1,0,4.3);s.chimney(w-0.45,3.75,6.1,7.8,1,width:0.8);s.done()
    }
    /// Nos 13, 15 and 17: one long low range of mottled brick with arched openings.
    static func thirteenToSeventeen(_ world:World) {
        let s=Shell(world,152406077,P(-190.6,-80.2),P(-195.0,-64.8)), w=s.w, arch=0xa0533d
        s.walls(4.1,8.7,brindle);s.roof(4.1,6.95,8.7,clay,brindle,over:0.22)
        s.chequer(0.1,w-0.1,0.35,3.95,0x8a4a3a,0.3,0.45)
        let grey=0x8c98a3, navy=0x23262c, sets:[(Double,Double,Int,Int)]=[(0.75,3.45,grey,grey),(6.35,8.95,navy,joinery),(w-0.75,w-3.35,navy,joinery)]
        for (d,x,tint,frame) in sets {
            s.door(d,0.86,2.0,tint,frame,glazed:frame==grey ? 1.4:nil,light:false,room:.home);brickArch(s,d,0.95,2.08,arch)
            s.casement(x,1.55,0.85,1.95,3,2,3,joinery,sill:frame);brickArch(s,x,1.55,1.95,arch)
            s.casement(x,1.4,2.95,3.75,3,2,2,joinery,sill:frame)
        }
        for x in [5.15,10.9] {s.chimney(x,4.35,6.3,8.35,1,width:0.85,brick:0x985a43)}
        s.pipe(w-0.1,0,3.95);s.done()
    }
    static func brickArch(_ s:Shell,_ x:Double,_ width:Double,_ y:Double,_ tint:Int) {
        let k=9
        for i in 0..<k {
            let t=(Double(i)+0.5)/Double(k)*2-1, h=y+0.02+0.14*(1-t*t), c=x+t*(width/2+0.05), half=(width+0.1)/Double(k)/2-0.007
            s.face([s.f.pos(c-half,0.012,h),s.f.pos(c+half,0.012,h),s.f.pos(c+half+t*0.03,0.012,h+0.22),s.f.pos(c-half+t*0.03,0.012,h+0.22)],tint,s.out)
        }
        s.f.panel(x,0.01,width*0.8,y,y+0.1,joinery)
    }
    /// No. 19, Rice Cottage: a lower roof, black dormers, blue doors and a white south end.
    static func nineteen(_ world:World) {
        let s=Shell(world,152406177,P(-195.0,-64.8),P(-197.0,-56.9)), w=s.w, f=s.f, blue=0x5b8fd0
        s.walls(3.0,8.6,brindle);s.roof(3.0,5.8,8.6,moss,white,over:0.18)
        s.face([s.at(w+0.02,0,-0.7),s.at(w+0.02,8.6,-0.7),s.at(w+0.02,8.6,3),s.at(w+0.02,4.3,5.78),s.at(w+0.02,0,3)],white,v(s.u,0))
        for x in [1.95,5.6] {s.dormer(x,1.4,0.35,3.12,4.15,0x33302d,moss,3,2,rise:0.72,deep:2.2,boards:0x33302d)}
        s.door(0.8,0.8,1.95,0x2f5fc0,light:false);s.door(7.0,0.92,1.98,blue,blue,light:false)
        s.window(2.5,0.95,0.95,1.95,2,2,joinery,head:.arch,trim:0xa0533d);s.window(5.1,1.05,0.9,1.95,3,2,joinery,head:.arch,trim:0xa0533d,sill:blue)
        f.box(5.95,0.02,0.2,0.03,1.45,1.7,0xd9cba6);f.box(w-0.2,0.03,0.4,0.08,-0.5,0.3,0xb6a993)
        s.pipe(3.8,0,2.85);s.done()
    }

    // MARK: Nos 21a to 47

    /// No. 21a: a brick bungalow whose hipped end and black windows face the road.
    static func bungalow(_ world:World) {
        let id=152406303, brick=buffRed
        let t=Shell(world,id,P(-178.9,-42.5),P(-183.7,-44.0));t.m.offset=t.base;t.walls(2.5,4.4,brick);t.roof(2.5,4.1,4.4,moss,brick);t.done()
        let s=Shell(world,id,P(-182.8,-46.9),P(-196.0,-50.9)), w=s.w
        s.walls(2.5,7.6,brick);s.roof(2.5,5.15,7.6,moss,brick,right:1,over:0.35)
        s.wallGable(w*0.62,1.9,0.9,2.45,3.55,brick,moss)
        s.f.panel(w*0.62,0.915,0.95,-0.4,2.05,0x1f1e20)
        for x in [1.8,4.6,w*0.62+2.1,w-1.6] {s.casement(x,0.75,0.95,2.1,1,1,1,black)}
        s.chimney(w*0.42,3.8,4.8,6.0,1,width:0.6);s.pipe(w-0.15,0,2.4);s.done()
        // The end towards the road has two tall black casements.
        let e=Shell(world,id,P(-196.0,-50.9),P(-198.2,-43.6));e.m.offset=s.base
        for x in [2.1,5.5] {e.casement(x,1.5,0.75,2.2,2,1,1,black)}
        e.f.circle(0.75,0.03,1.55,0.13,0x232427);e.done()
    }

    struct Pair {
        var upper=0xeae3d5, lower=0xa05039, panel=0xf0eadc, tile=slate, hip=0.0, depth=8.6, back=3.0, gabledPorch=false, plainBoards=false
    }
    /// Interwar semis: tall bays beside the party wall, under half-timbered gablets, with porches at the outer ends.
    static func pair(_ world:World,_ id:Int,_ a:P,_ b:P,_ c:Pair) {
        let s=Shell(world,id,a,b,rise:0.1), w=s.w, f=s.f, eave=5.15, timber=0x33363b, boards=c.plainBoards ? 0x2c2826:0xeeeae0
        s.walls(eave,c.depth,c.lower)
        if c.upper != c.lower {render(s,c.depth,2.55,eave,c.upper);s.band(0,w,2.5,0.09,c.panel,out:0.05)}
        s.roof(eave,7.8,c.depth,c.tile,c.upper,left:c.hip,right:c.hip,over:0.35)
        if c.hip==0 && c.upper != c.lower {for (x,d) in [(-0.022,-1.0),(w+0.022,1.0)] {s.face([s.at(x,0,eave),s.at(x,c.depth,eave),s.at(x,c.depth/2,7.78)],c.upper,v(s.u*d,0))}}
        if c.back>0 {lean(s,0.6,w-0.6,c.depth,c.depth+c.back,3.3,2.5,c.lower,c.tile)}
        for m in [-1.0,1] {
            func x(_ d:Double)->Double {w/2+m*d}
            let bay=x(1.85), width=2.5, cant=0.3, out=0.65
            apron(s,bay,width,out,cant,-0.7,0.8,c.lower)
            s.bay(bay,width,out,0.8,2.3,joinery,3,2,cap:c.panel,skirt:0,cant:cant,capRise:0)
            apron(s,bay,width,out,cant,2.42,3.42,c.panel,grow:0.03)
            s.bay(bay,width,out,3.42,4.9,joinery,3,2,cap:c.panel,skirt:0,cant:cant,capRise:0)
            // The gablet over the bay.
            s.gable(bay-1.38,bay+1.38,5.02,6.35,2.4,c.tile,0xf0eadc,boards:boards,z:out+0.02,over:0.2)
            if !c.plainBoards {for (d,h) in [(-0.62,0.62),(0,1.12),(0.62,0.62)] {f.box(bay+d,out+0.04,0.09,0.04,5.05,5.05+h,timber)};f.box(bay,out+0.045,2.4,0.04,5.05,5.14,timber)}
            // Porch and hall window at the outer end.
            let hall=x(w/2-1.35), span=2.3
            s.window(x(w/2-1.55),0.62,3.6,4.75,1,2,joinery,z:0.04)
            if c.gabledPorch {
                s.wallGable(hall,2.4,1.1,2.35,3.4,c.lower,c.tile)
                s.door(hall,0.88,2.1,joinery,glazed:1.0,light:false,z:1.1,room:.home)
                for d in [-0.78,0.78] {s.window(hall+d,0.5,0.95,2.1,1,1,joinery,z:1.12)}
            } else {
                porch(s,hall,span,1.15,2.45,3.2,c.lower,c.tile)
                s.door(hall-m*0.35,0.88,2.1,joinery,glazed:0.95,light:false,z:1.15,step:0.1,room:.home)
                s.window(hall+m*0.72,0.42,0.9,2.05,1,2,joinery,z:1.17)
            }
            s.pipe(m<0 ? 0.12:w-0.12,0,eave-0.1)
            s.chimney(x(0.55),c.depth/2,7.3,8.75,2,width:0.85,brick:0xa65440)
        }
        s.done()
    }
    /// A brick porch under a lean-to roof.
    static func porch(_ s:Shell,_ x:Double,_ width:Double,_ out:Double,_ low:Double,_ high:Double,_ wall:Int,_ tile:Int) {
        let l=x-width/2, r=x+width/2, o=0.22
        s.face([s.at(l,-out,-0.7),s.at(r,-out,-0.7),s.at(r,-out,low),s.at(l,-out,low)],wall,s.out)
        for (k,d) in [(l,-1.0),(r,1.0)] {s.face([s.at(k,-out,-0.7),s.at(k,0,-0.7),s.at(k,0,high),s.at(k,-out,low)],wall,v(s.u*d,0))}
        let y=low-(high-low)/out*o
        s.face([s.at(l-0.12,-out-o,y),s.at(r+0.12,-out-o,y),s.at(r+0.12,0,high+0.04),s.at(l-0.12,0,high+0.04)],tile,V(0,1,0))
        s.face([s.at(l-0.12,-out-o,y-0.02),s.at(r+0.12,-out-o,y-0.02),s.at(r+0.12,-out,low-0.02),s.at(l-0.12,-out,low-0.02)],joinery,V(0,-1,0))
        s.f.box(x,out+o,width+0.24,0.04,y-0.12,y+0.02,joinery)
    }

    struct House {
        var garage=false
        let wall:Int, tile:Int, trim:Int, depth:Double, back:Double
        var door=0x232427, sashes=false
    }
    /// A detached house with a hipped wing at the right: wall a-b, then the wing c-d standing forward.
    static func house(_ world:World,_ id:Int,_ a:P,_ b:P,_ c:P,_ d:P,_ h:House) {
        let u=normalize(b-a), whole=dot(d-a,u), s=Shell(world,id,a,a+u*whole,rise:0.1), n=s.n, out=dot(c-a,n), w=s.w, cut=dot(c-a,u), f=s.f, eave=5.0
        s.walls(eave,h.depth,h.wall);s.roof(eave,h.sashes ? 7.4:7.7,h.depth,h.tile,h.wall,left:0.92,right:0.92,over:0.35)
        wing(s,cut,w,out,eave,7.0,h.wall,h.tile,joinery)
        if h.back>0 {lean(s,0.4,w-0.4,h.depth,h.depth+h.back,3.3,2.5,h.wall,h.tile)}
        let mid=(cut+w)/2, wide=min(2.7,w-cut-0.9)
        apron(s,mid,wide,out+0.6,0.45,-0.7,-0.6,h.wall)
        if h.sashes {
            // Older house: paired sashes under pale brick heads.
            for y in [(0.8,2.35),(3.3,4.6)] {for k in [-0.55,0.55] {s.window(mid+k,0.92,y.0,y.1,2,2,joinery,head:.brick,trim:h.trim,z:out+0.02)}}
            s.window(cut/2,0.8,3.3,4.6,2,2,joinery,head:.brick,trim:h.trim)
            s.door(cut/2,0.92,2.5,h.door,room:.home);s.band(0,cut,2.85,0.12,h.trim,out:0.02);f.box(mid,out+0.01,w-cut,0.03,2.85,2.97,h.trim)
        } else {
            let g=shifted(s,out)
            apron(g,mid,wide,0.6,0.7,-0.7,0.8,h.wall)
            g.bay(mid,wide,0.6,0.8,2.2,joinery,4,1,cap:joinery,skirt:0,cant:0.7,capRise:0)
            apron(g,mid,wide,0.6,0.7,2.32,3.55,h.garage ? 0x5a463f:h.tile,grow:0.04)
            g.bay(mid,wide,0.6,3.55,4.75,joinery,4,1,cap:joinery,skirt:0,cant:0.7,capRise:0)
            if h.garage {
                let steel=0x55686b
                f.panel(1.6,0.02,2.3,-0.5,2.2,steel);for k in 0..<13 {f.box(0.52+0.18*Double(k),0.03,0.014,0.02,0,2.15,0x415153)}
                f.box(1.6,0.035,0.03,0.03,0,2.18,0x2f3b3d)
                s.door(3.75,0.95,2.15,0x35393c,0x35393c,light:false)
                s.casement(1.55,1.75,3.5,4.65,3,1,1,joinery);s.casement(3.85,0.55,3.65,4.65,1,1,1,joinery)
                canopy(s,-0.15,cut,1.0,2.4,3.25,h.tile)
            } else {
                s.casement(cut/2,1.3,3.5,4.65,2,1,2,joinery);s.door(cut/2+0.55,0.92,2.1,h.door,glazed:1.3,light:false,room:.home)
                s.window(cut/2-0.75,0.6,0.95,2.1,1,2,joinery);canopy(s,0.1,cut,0.95,2.4,3.1,h.tile)
                s.chimney(w*0.32,h.depth*0.55,6.6,8.7,2,width:0.9,brick:0xa65440)
            }
        }
        if h.sashes {s.chimney(0.6,h.depth*0.5,5.6,8.4,2,width:0.95,brick:0xa65440)}
        s.pipe(0.12,0,eave-0.15);s.done()
    }
    /// The same frame, moved towards the street.
    static func shifted(_ s:Shell,_ out:Double)->Shell {
        let g=Shell(s.world,s.id,s.a+s.n*out,s.a+s.u*s.w+s.n*out)
        g.m.offset=s.base
        if g.m !== s.m {s.m.offset=s.base}
        return g
    }
    static func canopy(_ s:Shell,_ l:Double,_ r:Double,_ out:Double,_ low:Double,_ high:Double,_ tile:Int) {
        s.face([s.at(l,-out,low),s.at(r,-out,low),s.at(r,0,high),s.at(l,0,high)],tile,V(0,1,0))
        s.face([s.at(l,-out,low-0.02),s.at(r,-out,low-0.02),s.at(r,0,low-0.02),s.at(l,0,low-0.02)],joinery,V(0,-1,0))
        s.face([s.at(l,-out,low),s.at(l,0,low),s.at(l,0,high)],joinery,v(-s.u,0))
        s.f.box((l+r)/2,out,r-l,0.05,low-0.16,low+0.02,joinery)
    }
    /// Nos 35 and 37: a slate-roofed pair. The aerial view gives the roof, the front is inferred.
    static func victorians(_ world:World) {
        let s=Shell(world,152664895,P(-209.5,14.9),P(-213.9,28.8),rise:0.1), w=s.w, trim=0xc18961
        s.walls(5.0,8.4,red);s.roof(5.0,7.6,8.4,slate,red,left:0.8,over:0.25);s.rear(8.4,red,slate)
        for (x,m) in [(w*0.25,1.0),(w*0.75,-1.0)] {
            let bay=x+m*1.3, d=x-m*1.55
            apron(s,bay,2.4,0.65,0.8,-0.7,0.75,red)
            s.bay(bay,2.4,0.65,0.75,2.35,joinery,3,2,cap:slate,skirt:0,capRise:0.45)
            s.window(bay,1.15,3.3,4.65,2,2,joinery,head:.brick,trim:trim);s.window(d,0.9,3.3,4.65,2,2,joinery,head:.brick,trim:trim)
            s.door(d,0.92,2.5,m>0 ? 0x24415c:0x4b1f22,room:.home)
        }
        s.band(0,w,2.9,0.12,trim,out:0.02);s.plinth(0.3,0x4d4748)
        s.chimney(w/2,4.2,7.0,8.9,4,width:1.5);s.pipe(0.12,0,4.85);s.pipe(w-0.12,0,4.85);s.done()
    }

    // MARK: Pavement, drives and garden walls

    /// `s` runs along the road from No. 1 to No. 47 and `d` east from its centre.
    static let centre=[P(-184.4,-111.2),P(-200.5,-55.5),P(-203.7,-44.6),P(-222.1,16.2),P(-229.7,59.3)]
    static func at(_ z:Double,_ d:Double)->P {
        for (a,b) in zip(centre,centre.dropFirst()) where z<=b.y || b==centre.last! {
            let t=(z-a.y)/(b.y-a.y), n=normalize(P((b-a).y,-(b-a).x))
            return a+(b-a)*t+n*d
        }
        return centre[0]
    }
    static func ground(_ w:World) {
        // A narrow footway in front of Nos 1 to 19.
        let wall=[P(-179.4,-117.2),P(-182.4,-107.6),P(-185.3,-98.7),P(-188.1,-90.6),P(-190.8,-82.0),P(-195.0,-64.8),P(-197.0,-56.9)]
        let line=LocalStreets.along(wall,24), edge=LocalStreets.shifted(line,1.05)
        for i in 0..<24 {LocalStreets.pave(w,[line[i],line[i+1],edge[i+1],edge[i]],0.14,0x6e6b67,.asphalt,market:false)}
        LocalStreets.kerb(w,edge,-1,0.0,0.14)
        // Drives and paths run from the footway to a line of the house front.
        func lay(_ p:P,_ q:P,_ tint:Int,_ back:Double=0) {
            func road(_ p:P)->P {let c=LocalStreets.nearest(centre,p);return c+(p-c)*(4.7/distance(c,p))}
            let side=normalize(P((q-p).y,-(q-p).x))*back
            LocalStreets.pave(w,[p,q,road(q),road(p)],0.05,tint,.stone,market:false)
            if back>0 {LocalStreets.pave(w,[p,q,q+side,p+side],0.05,tint,.stone,market:false)}
        }
        let gravel=0xd3c2a3, block=0x98675a, slab=0xaba18e
        // No. 27's gravel forecourt, with a rubble wall in front of its bay.
        lay(P(-197.1,-23.9),P(-198.5,-19.4),gravel);lay(P(-198.5,-19.4),P(-199.3,-16.9),gravel);lay(P(-200.1,-20.4),P(-202.3,-15.5),gravel)
        Priestend.rubbleWall(w,[at(-20.6,4.95),at(-16.4,4.95)],1.05,crested:true)
        // Side drives of the semis beside it, and the forecourt of No. 33.
        for (e,s) in [(P(-197.9,-27.3),1.0),(P(-202.0,-11.3),-1),(P(-206.15,1.0),1)] {
            let u=P(-0.31,0.951)*s, a=e+u*0.35, b=e+u*2.35
            if s>0 {lay(a,b,block,8)} else {lay(b,a,block,8)}
        }
        lay(P(-204.5,4.6),P(-206.2,9.5),block)
        // Garden paths to the front doors of Nos 23 and 35 to 39.
        for p in [P(-194.1,-38.9),P(-210.1,16.9),P(-213.3,26.9),P(-212.9,33.6),P(-215.4,44.6)] {lay(p-P(-0.17,0.52),p+P(-0.17,0.52),slab)}
    }
}
extension Shell {
    /// A small gabled projection with its own walls, such as a porch.
    func wallGable(_ x:Double,_ width:Double,_ out:Double,_ eave:Double,_ peak:Double,_ wall:Int,_ tile:Int) {
        let l=x-width/2, r=x+width/2
        face([at(l,-out,-0.7),at(r,-out,-0.7),at(r,-out,eave),at(l,-out,eave)],wall,self.out)
        for (k,d) in [(l,-1.0),(r,1.0)] {face([at(k,-out,-0.7),at(k,0,-0.7),at(k,0,eave),at(k,-out,eave)],wall,v(u*d,0))}
        gable(l,r,eave,peak,1.2,tile,wall,z:out,over:0.15)
    }
}
