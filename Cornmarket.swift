import Foundation
import simd

/// The south side of Cornmarket from the Phone Surgery to the James Figg, and
/// the shops on the corner beside the Town Hall. Outlines are as mapped.
/// Fronts follow photographs, whose sources are in notes/Cornmarket.md.
/// Heights of the taller fronts are scaled from those photographs.
enum Cornmarket {
    static let red=0xa65440, brown=0x9e503d, buff=0x964f3a, flint=0x8b8579, white=0xeee9df, paint=0xeeeae0
    static let clay=0x854d3d, dark=0x704739, slate=0x4e5056, lead=0x74767a, black=0x26272a

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case 950078060:phones(w,b.id)
        case 950078061:spreadEagle(w,b.id)
        case 950078062:fatFace(w,b.id)
        case 950078063:oxfam(w,b.id)
        case 950078064:cleaners(w,b.id)
        case 950078065:photoShop(w,b.id)
        case 950078067:jamesFigg(w,b.id)
        case 1038905331:corner(w,b.id)
        case 1038905329:kitchens(w,b.id)
        default:return false
        }
        return true
    }
    static func ground(_ w:World) {eagleSign(w)}

    // MARK: Shared parts

    /// A front wall with a carriage arch from `x0` to `x1`, and the covered way
    /// behind it. The way ends at closed doors, since the yard is not modelled.
    static func arched(_ s:Shell,_ x0:Double,_ x1:Double,_ spring:Double,_ crown:Double,_ eave:Double,_ tint:Int,_ inner:Int) {
        let mid=(x0+x1)/2, half=(x1-x0)/2, deep=5.0, n=10
        s.face([s.at(0,0,-0.7),s.at(x0,0,-0.7),s.at(x0,0,eave),s.at(0,0,eave)],tint,s.out)
        s.face([s.at(x1,0,-0.7),s.at(s.w,0,-0.7),s.at(s.w,0,eave),s.at(x1,0,eave)],tint,s.out)
        func y(_ t:Double)->Double {spring+(crown-spring)*(1-t*t).squareRoot()}
        for i in 0..<n {
            let t0=Double(i)/Double(n)*2-1, t1=Double(i+1)/Double(n)*2-1, p=mid+t0*half, q=mid+t1*half
            s.face([s.at(p,0,y(t0)),s.at(q,0,y(t1)),s.at(q,0,eave),s.at(p,0,eave)],tint,s.out)
            s.face([s.at(p,0,y(t0)),s.at(q,0,y(t1)),s.at(q,deep,y(t1)),s.at(p,deep,y(t0))],inner,V(0,-1,0))
        }
        for (x,d) in [(x0,1.0),(x1,-1.0)] {s.face([s.at(x,0,-0.5),s.at(x,deep,-0.5),s.at(x,deep,spring),s.at(x,0,spring)],inner,v(s.u*d,0))}
        s.face([s.at(x0,deep,-0.5),s.at(x1,deep,-0.5),s.at(x1,deep,crown),s.at(x0,deep,crown)],0x3a332c,s.out)
        s.face([s.at(x0,0,0.03),s.at(x1,0,0.03),s.at(x1,deep,0.03),s.at(x0,deep,0.03)],0x827d77,V(0,1,0))
    }
    /// A sash under a segmental head, with thick white joinery.
    static func arch(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ rows:Int=4,trim:Int=red) {
        s.window(x,width,low,high,3,rows,paint,head:.arch,trim:trim)
        for k in [-1.0,1] {s.f.box(x+k*(width/2+0.045),0.02,0.09,0.06,low,high+0.02,paint)}
    }

    // MARK: South side, from the Black Horse end

    // No. 16: dark brick, a white three-part window under one arch and a sash.
    static func phones(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(45.46,86.8),P(41.79,83.38),side:P(-7.6,10.3)), w=s.w, eave=6.55, grey=0x5a5c66
        s.walls(eave,7.5,buff);s.rear(7.5,buff,dark)
        s.roof(eave,8.3,7.5,clay,buff)
        s.f.box(w/2,0.03,w,0.12,eave-0.35,eave-0.02,buff)
        s.chequer(0.05,w-0.05,3.2,eave-0.45,0x6f625c,0.15,0.6)
        for x in [w*0.29,w*0.75] {s.window(x,1.0,3.75,5.45,3,4,head:.trim)}
        s.f.box(w/2,0.03,w,0.1,-0.7,0.72,white)
        // Side door, then the arched window in three parts.
        s.door(0.5,0.72,2.45,paint,light:true,step:0.12)
        let c=w*0.53, half=1.05
        for (x,wide,cols) in [(c-0.78,0.42,1),(c,0.98,3),(c+0.78,0.42,1)] {s.window(x,wide,0.86,2.34,cols,4,z:0.04,display:.reception)}
        for i in 0..<10 {
            let t0=Double(i)/10*2-1, t1=Double(i+1)/10*2-1
            func y(_ t:Double)->Double {2.38+0.24*(1-t*t)}
            s.face([s.f.pos(c+t0*half,0.05,2.33),s.f.pos(c+t1*half,0.05,2.33),s.f.pos(c+t1*half,0.05,y(t1)),s.f.pos(c+t0*half,0.05,y(t0))],paint,s.out)
        }
        for k in [-1.0,1] {s.f.box(c+k*half,0.06,0.13,0.12,0.72,2.42,paint)}
        s.window(w*0.86,0.72,0.86,2.34,3,4,head:.trim,display:.reception)
        s.fascia(0.05,w-0.02,2.68,3.12,grey,"PHONE SURGERY",0xf4f4f6,font:"HelveticaNeue-Bold",size:0.6)
        s.done()
    }
    // Nos 16-17: seven bays and three storeys of chequered brick.
    static func spreadEagle(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(41.79,83.38),P(30.67,73.75),side:P(-7.45,9.9)), w=s.w, f=s.f, depth=10.0, top=10.2, wall=0x9b5137
        s.walls(top,depth,wall,side:buff,open:top)
        arched(s,0.5,3.35,2.35,3.05,top,wall,buff);s.rear(depth,buff,lead)
        s.face([s.at(0,0,top-0.02),s.at(w,0,top-0.02),s.at(w,depth,top-0.02),s.at(0,depth,top-0.02)],lead,V(0,1,0))
        let bays=[0.087,0.205,0.354,0.489,0.64,0.79,0.927].map{$0*w}, width=1.12
        // Grey headers show between red dressings, so lay grey panels first.
        for (low,high) in [(1.05,3.35),(4.0,6.05),(6.75,8.75)] {
            for (l,r) in zip([-0.6]+bays,bays+[w+0.6]) {
                let a=max(0.12,l+width/2+0.34), b=min(w-0.12,r-width/2-0.34)
                if b-a<0.12 || (low<2 && a<3.9) {continue}
                f.panel((a+b)/2,0.004,b-a,low,high,flint)
                s.chequer(a,b,low,high,wall,0.15,0.3)
            }
        }
        for x in bays {arch(s,x,width,4.15,5.95);arch(s,x,width,6.95,8.45,3)}
        for x in [bays[2],bays[3],bays[5],bays[6]] {arch(s,x,width,1.2,3.0)}
        // Brick bands, a deep cornice and the parapet with its panels.
        for (y,h) in [(3.62,0.2),(6.42,0.18),(8.95,0.12)] {s.band(0,w,y,h,buff,out:0.09)}
        for (y,z) in [(9.07,0.14),(9.17,0.24),(9.27,0.34)] {f.box(w/2,z/2,w+z*2,z,y,y+0.11,buff)}
        for i in 0...4 {f.box(w*(0.02+0.24*Double(i)),0.05,0.5,0.16,9.38,top+0.02,wall)}
        f.box(w/2,-0.05,w+0.1,0.42,top,top+0.12,buff)
        // Green plinth as photographed in 2024, and the white doorcase.
        for (a,b) in [(0.0,0.5),(3.35,bays[4]-0.72),(bays[4]+0.72,w)] {f.box((a+b)/2,0.03,b-a,0.1,-0.7,0.95,0x53685d)}
        s.door(bays[4],1.05,2.75,0x33453c,paint,glazed:1.0,step:0.16)
        f.box(bays[4],0.07,1.62,0.16,2.84,3.2,paint);f.box(bays[4],0.16,1.9,0.36,3.2,3.3,paint)
        for k in [-1.0,1] {f.box(bays[4]+k*0.69,0.07,0.2,0.16,0,2.86,paint)}
        // Lettering stands clear of the wall above the ground floor.
        for x in [bays[3]-1.0,bays[4]+1.6] {f.rod(f.pos(x,0.02,3.9),f.pos(x,0.24,3.9),0.012,black)}
        f.box(w*0.62,0.22,5.9,0.03,3.84,3.87,black)
        f.sign("THE SPREAD EAGLE HOTEL",5.8,0.27,0.24,4.02,0xf2efe6,w*0.62)
        f.sign("RECEPTION & BANQUETING",2.6,0.12,0.03,3.42,0xf2efe6,1.93)
        f.circle(bays[2]+width/2+0.42,0.02,2.25,0.2,0x2d5fa8);f.panel(bays[3]+width/2+0.5,0.03,0.4,1.35,2.2,paint)
        for x in [bays[2],bays[3],bays[5],bays[6]] {s.trough(x-0.5,x+0.5,0.96,0.2,0x3a332c)}
        s.pipe(w-0.42,0,8.9)
        // Party wall chimneys behind the parapet.
        s.chimney(w-0.4,5.5,top-0.2,top+1.4,4,width:1.5,brick:buff);s.chimney(w*0.36,6.5,top-0.2,top+0.7,3,width:1.2,brick:buff)
        s.done()
    }
    /// The great hanging sign stands on its own post at the kerb.
    static func eagleSign(_ w:World) {
        let a=P(41.79,83.38), b=P(30.67,73.75), u=normalize(b-a), n=P(-u.y,u.x), p=a+u*5.3+n*2.7
        let m=w.tile(p);m.offset=w.survey.height(p)+0.16
        w.obstacles.append((p,0.25))   // Keeps the bike out of the post.
        let f=Front(m,p,u)
        f.box(0,0,0.36,0.36,-0.3,3.7,black);f.box(0,0,0.46,0.46,-0.3,0.5,black);f.box(0,0,0.5,0.5,3.7,3.86,black)
        f.rod(f.pos(0,0,3.86),f.pos(0,0,4.1),0.09,black,8)
        let low=4.1, high=5.6, half=0.92
        // Striped border round a red board.
        f.box(0,0,half*2,0.09,low,high,black)
        for side in [1.0,-1] {
            let g=Front(m,p+n*(0.05*side),u*side)
            g.panel(0,0.0,half*2-0.02,low+0.02,high-0.02,0xd9b98a)
            for i in 0..<9 {
                let x = -half+0.1+Double(i)*0.205
                g.panel(x,0.002,0.09,low+0.02,low+0.13,black);g.panel(x,0.002,0.09,high-0.13,high-0.02,black)
                if i<7 {let y=low+0.16+Double(i)*0.18;for k in [-1.0,1] {g.panel(k*(half-0.065),0.002,0.11,y,y+0.08,black)}}
            }
            g.panel(0,0.006,half*2-0.26,low+0.13,high-0.13,0x8f2531);g.panel(0,0.01,half*2-0.26,low+0.13,low+0.4,0x7f9cb8)
            g.sign("SPREAD EAGLE",1.4,0.15,0.016,low+0.265,0x2b2f3a)
            // The eagle: body, head, raised wings, legs and tail.
            let gold=0xd8c078, dusk=0x5b3a45
            func quill(_ x0:Double,_ y0:Double,_ x1:Double,_ y1:Double,_ wide:Double,_ tint:Int,_ z:Double) {
                let d=normalize(P(x1-x0,y1-y0)), e=P(-d.y,d.x)*wide/2
                let q=[g.pos(x0+e.x,z,low+y0+e.y),g.pos(x0-e.x,z,low+y0-e.y),g.pos(x1,z,low+y1)]
                m.tri(q[0],q[1],q[2],tint);m.tri(q[0],q[2],q[1],tint)
            }
            for k in [-1.0,1] {
                for i in 0..<7 {let t=Double(i)/6;quill(k*0.1,0.92,k*(0.72-0.12*t*t*3),1.0-0.42*t,0.13,dusk,0.02)}
                for i in 0..<5 {let t=Double(i)/4;quill(k*0.1,0.95,k*(0.2+0.32*(1-t)),1.24-0.2*t,0.12,gold,0.024)}
                quill(k*0.06,0.66,k*0.26,0.48,0.08,gold,0.022)
            }
            for i in -2...2 {quill(0,0.68,Double(i)*0.08,0.44,0.09,dusk,0.02)}
            for i in 0..<10 {
                let a=Double(i)*Double.pi/5, b=a+Double.pi/5
                let q=[g.pos(0,0.028,low+0.84),g.pos(0.12*cos(a),0.028,low+0.84+0.24*sin(a)),g.pos(0.12*cos(b),0.028,low+0.84+0.24*sin(b))]
                m.tri(q[0],q[1],q[2],gold);m.tri(q[0],q[2],q[1],gold)
            }
            g.circle(0,0.03,low+1.14,0.07,dusk)
        }
        // Wrought iron scrolls round the frame.
        func scroll(_ x:Double,_ y:Double,_ r:Double) {
            for i in 0..<9 {
                let a=Double(i)*Double.pi/5, b=a+Double.pi/5, r0=r*(1-Double(i)*0.06), r1=r*(1-Double(i+1)*0.06)
                f.rod(f.pos(x+r0*cos(a),0,y+r0*sin(a)),f.pos(x+r1*cos(b),0,y+r1*sin(b)),0.012,black,4)
            }
        }
        for i in 0..<4 {let y=low+0.2+Double(i)*0.37;scroll(-half-0.16,y,0.14);scroll(half+0.16,y,0.14)}
        for i in 0..<5 {let x = -0.72+Double(i)*0.36;scroll(x,high+0.16+(i==2 ? 0.14:0),0.14)}
        f.rod(f.pos(0,0,high),f.pos(0,0,high+0.62),0.016,black,5)
        m.offset=0
    }
    // No. 18: three storeys of brown brick over a white shopfront.
    static func fatFace(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(30.67,73.75),P(25.17,67.3),side:P(-6.1,6.9)), w=s.w, eave=8.0, brick=0xa45b41
        s.walls(eave,6.4,brick,side:buff,open:-0.7);s.rear(6.4,buff,dark)
        s.roof(eave,9.6,6.4,slate,buff)
        s.f.box(w/2,0.04,w,0.14,eave-0.3,eave-0.05,brick)
        for x in [w*0.2,w*0.5,w*0.8] {
            s.window(x,1.12,3.75,5.45,3,4,head:.brick,trim:buff);s.window(x,1.12,6.3,7.4,3,2,head:.brick,trim:buff)
        }
        // White surround, two wide windows on brick and a middle door.
        s.fascia(0.25,w-0.12,2.62,3.3,0xf4f3ee,"FATFACE",0x24344a,font:"HelveticaNeue-Bold",size:0.5,cornice:0xf4f3ee)
        for (x0,x1) in [(0.35,w*0.45),(w*0.585,w-0.2)] {s.display(x0,x1,0.62,2.62,2,0xf4f3ee,.clothes,riser:brick,bars:(1,2))}
        s.door(w*0.517,0.95,2.5,0xf4f3ee,0xf4f3ee,glazed:0.6,step:0.1)
        for x in [0.24,w*0.455,w*0.58,w-0.1] {s.pilaster(x,0.18,2.65,0xf4f3ee)}
        s.pipe(0.08,0,7.7);s.chimney(w-0.35,3.2,8.6,11.0,3,width:1.4,brick:buff)
        s.done()
    }
    // No. 19: a grey shopfront under flint and brick, with a door up two steps.
    static func oxfam(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(25.17,67.3),P(20.16,61.81),side:P(-4.4,4.6)), w=s.w, eave=8.0, grey=0xd7d8dc
        s.walls(eave,6,flint,side:buff,open:-0.7);s.rear(6,buff,dark)
        s.roof(eave,9.9,6,dark,buff)
        s.quoins(0,3.4,eave-0.2,buff,1);s.quoins(w,3.4,eave-0.2,buff,-1)
        for x in [w*0.28,w*0.73] {
            s.window(x,1.05,3.85,5.5,3,4,head:.brick,trim:buff);s.window(x,1.05,6.25,7.5,3,2,head:.brick,trim:buff)
            for k in [-1.0,1] {s.quoins(x+k*0.53,3.8,5.6,buff,k);s.quoins(x+k*0.53,6.2,7.6,buff,k)}
        }
        s.f.box(w*0.39,0.05,w*0.78,0.14,-0.7,3.28,grey);s.f.box(w*0.39,0.1,w*0.78+0.1,0.26,3.28,3.4,grey)
        s.door(w*0.13,0.82,2.75,0xf0efec,grey,glazed:0.8,z:0.12,step:0.3)
        s.window(w*0.48,1.85,0.95,2.6,3,2,0xf0efec,head:.arch,trim:grey,z:0.14,display:.clothes)
        for k in [-1.0,1] {s.f.box(w*0.48+k*1.02,0.16,0.16,0.1,0.8,2.8,grey)}
        s.f.box(w*0.42,0.16,1.9,0.06,2.92,3.2,0xf0f1ee);s.f.sign("Oxfam",0.95,0.22,0.2,3.06,0x4f9a2c,w*0.42-0.4,font:.init(name:"HelveticaNeue-Bold",size:18))
        // The private door beside the shop has its own steps and rails.
        s.f.box(w*0.89,0.04,w*0.22,0.12,-0.7,3.2,0xe9e8e4);s.door(w*0.885,0.9,2.85,0x1d1e22,0xe9e8e4,z:0.1,step:0.42)
        s.f.box(w*0.885,0.55,1.3,0.5,-0.4,0.2,0x9a8f80)
        for k in [-1.0,1] {let x=w*0.885+k*0.62;s.f.rod(s.f.pos(x,0.75,0),s.f.pos(x,0.75,1.0),0.02,black);s.f.rod(s.f.pos(x,0.75,1.0),s.f.pos(x,0.1,1.35),0.02,black)}
        for x in [w*0.36,w*0.6] {s.trough(x-0.25,x+0.25,0,0.42,0x9a8f80)}
        s.chimney(0.4,3.0,8.9,10.9,3,width:1.3,brick:buff);s.pipe(w-0.06,0,7.7)
        s.done()
    }
    // No. 20: cream above, shared by a white office front and the dry cleaner.
    static func cleaners(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(20.16,61.81),P(15.76,56.93),side:P(-4.6,6.1)), w=s.w, cream=0xe6d9c0, green=0x1d4a3a, half=w*0.37, up=V(0,1,0)
        s.walls(7.0,6,cream,open:-0.7);s.rear(6,cream,slate)
        s.face([s.at(0,0,6.75),s.at(w,0,6.75),s.at(w,6,6.6),s.at(0,6,6.6)],lead,up)
        s.f.box(w/2,-0.02,w,0.26,7.0,7.1,paint);s.f.box(w/2,0.1,w,0.22,6.35,6.5,paint)
        for x in [w*0.27,w*0.74] {s.window(x,1.1,3.95,5.75,3,4,head:.trim)}
        // Andrews Eades: a tall white glazed screen and door.
        s.f.box(half/2,0.05,half-0.05,0.14,-0.7,3.3,paint)
        s.fascia(0.08,half-0.08,2.62,2.86,paint);s.f.box(half/2,0.17,half-0.35,0.06,2.88,3.18,0x9c2432);s.f.sign("Andrews Eades",half-0.6,0.19,0.21,3.03,0xffffff,half/2)
        s.f.sign("Chartered Surveyors",half-1.0,0.09,0.17,2.74,0x3a3a3c,half/2)
        s.door(half*0.42,0.8,2.55,paint,paint,glazed:0.35,z:0.12);s.window(half*0.78,0.62,0.35,2.5,1,2,z:0.13,display:.property)
        // Johnsons: dark green, with an open doorway and one shop window.
        let l=half+0.02
        s.f.box((l+w)/2,0.04,w-l,0.14,-0.7,3.3,green)
        s.fascia(l,w,2.68,3.3,green,"Johnsons",0xe8d44a,font:"SnellRoundhand",size:0.7,cornice:green)
        s.f.sign("Dry Cleaning",0.75,0.1,0.18,2.98,0xffffff,l+0.55);s.f.sign("Repairs",0.6,0.1,0.18,2.98,0xffffff,w-0.5)
        s.door(l+0.62,0.85,2.55,green,green,glazed:0.4,z:0.12)
        s.window((l+1.25+w-0.15)/2,w-0.15-l-1.25,0.62,1.95,2,1,green,z:0.13,display:.fabrics)
        s.f.panel((l+1.25+w-0.15)/2,0.15,w-0.2-l-1.25,2.0,2.62,0x2358a8);s.f.sign("The Photo Expert",w-0.7-l-1.25,0.22,0.16,2.32,0xffffff,(l+1.25+w-0.15)/2,font:.init(name:"HelveticaNeue-Bold",size:18))
        s.pipe(l,3.4,6.3,0xd9d2c0)
        s.done()
    }
    // No. 20a: white, with a moulded parapet and a second green front.
    static func photoShop(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(15.76,56.93),P(13.92,54.12),side:P(-5.9,7.5)), w=s.w, green=0x1d4a3a
        s.walls(7.35,6.5,white,open:-0.7);s.rear(6.5,white,slate)
        s.face([s.at(0,0,7.0),s.at(w,0,7.0),s.at(w,6.5,6.8),s.at(0,6.5,6.8)],lead,V(0,1,0))
        s.f.box(w/2,-0.02,w,0.28,7.35,7.46,paint);s.f.box(w/2,0.12,w+0.04,0.24,6.5,6.66,paint)
        for x in [w*0.27,w*0.73] {s.window(x,0.78,3.8,5.75,2,4,head:.trim)}
        s.f.box(w/2,0.04,w,0.14,-0.7,2.75,green);s.fascia(0,w,2.62,2.98,0x22397e,"The Photo Expert",0xffffff,font:"HelveticaNeue-Bold",size:0.4,cornice:green)
        s.window(w*0.36,w*0.56,0.85,2.45,2,1,green,z:0.13,display:.fabrics);s.door(w*0.83,0.75,2.5,green,green,z:0.12)
        s.pipe(w-0.06,3,6.3,0xe9e7e1)
        s.done()
    }
    // No. 21: long white pub with two bays, flower baskets and a carriage arch.
    static func jamesFigg(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(13.92,54.12),P(8.19,46.81),side:P(-7.5,8.3)), w=s.w, f=s.f, eave=5.05, moss=0x554847
        s.walls(eave,6.4,white,open:eave)
        arched(s,w-2.75,w-0.3,1.95,2.75,eave,white,0xc9c4b4);s.rear(6.4,white,moss)
        s.roof(eave,7.5,6.4,slate,white)
        f.box((w-2.75)/2,0.03,w-2.75,0.09,-0.7,0.5,black);f.box(w-0.15,0.03,0.3,0.09,-0.7,0.5,black)
        for x in [w*0.12,w*0.48,w*0.81] {
            s.window(x,0.95,3.3,4.55,3,4)
            s.trough(x-0.48,x+0.48,3.02,0.22,0x3a332c)
            s.leaves([(x-0.3,0.28,3.1),(x,0.3,3.05),(x+0.3,0.28,3.1)],0.18,20,[0xc23b5e,0xe06a8a,0xb8486a,0x4c6b35])
        }
        for x in [w*0.14,w*0.5] {s.bay(x,1.95,0.6,0.85,2.2,paint,3,2,cap:slate,skirt:0.4,cant:0.6,display:.restaurant,capRise:0.4)}
        for x in [w*0.14,w*0.5] {   // The black plinth follows each bay.
            let q=[P(-0.98,0.02),P(-0.62,0.61),P(0.62,0.61),P(0.98,0.02)].map{P(x+$0.x,$0.y)}
            for (a,b) in zip(q,q.dropFirst()) {let d=normalize(f.point(b.x,b.y)-f.point(a.x,a.y));s.face([f.pos(a.x,a.y,-0.6),f.pos(b.x,b.y,-0.6),f.pos(b.x,b.y,0.47),f.pos(a.x,a.y,0.47)],black,v(P(-d.y,d.x),0))}
        }
        // Low arched door between them.
        f.panel(w*0.32,0.012,0.92,-0.1,2.05,0x17171a);f.circle(w*0.32,0.014,2.02,0.46,0x17171a)
        s.door(w*0.32,0.8,1.98,0x2a2422,black,light:false)
        for k in [-1.0,1] {f.box(w*0.32+k*0.72,0.05,0.42,0.06,0.95,1.75,black);f.panel(w*0.32+k*0.72,0.085,0.34,1.0,1.7,0xe9e4d6)}
        f.sign("THE JAMES FIGG",1.75,0.24,0.02,3.75,0x3b3b3e,w*0.3);f.sign("Fine Ales & Food",0.95,0.1,0.02,3.5,0x3b3b3e,w*0.3)
        f.circle(w*0.33,0.02,2.95,0.17,0x2f6fb8)
        // An empty iron bracket for the pub sign, then a basket either side of the arch.
        f.rod(f.pos(w*0.61,0,4.7),f.pos(w*0.61,1.35,4.7),0.022,black);f.rod(f.pos(w*0.61,0,4.15),f.pos(w*0.61,0.95,4.68),0.014,black)
        for x in [w-2.95,w-0.12] {
            f.rod(f.pos(x,0,2.95),f.pos(x,0.42,2.95),0.014,black);f.rod(f.pos(x,0.42,2.5),f.pos(x,0.42,2.95),0.008,black)
            s.leaves([(x,0.42,2.42),(x-0.1,0.4,2.3),(x+0.1,0.44,2.3)],0.2,30,[0x557a3a,0x44652f,0xc23b5e,0xe06a8a,0xe9e2ee])
        }
        s.pipe(w-0.08,0,4.9);s.chimney(w*0.42,3.2,6.6,8.4,2)
        s.done()
    }

    // MARK: The corner by the Town Hall

    // Nos 2: a timber-framed house, a pink pair of gablets and a low white end.
    static func corner(_ world:World,_ id:Int) {
        let a=P(14.99,21.63), b=P(28.48,36.71), side=P(4.34,-3.87), u=normalize(b-a), oak=0x2a2522, tile=0x774736, rise=world.survey.height(a+u*5)+0.17
        func part(_ x0:Double,_ x1:Double)->Shell {let p=a+u*x0, q=a+u*x1;return Shell(world,id,p,q,side:side,rise:rise-world.survey.height((p+q)/2))}
        let end=distance(a,b), depth=5.75
        // Chancellors: framed upper floor, plain gable towards the Town Hall.
        do {
            let s=part(0,9.4), w=s.w, f=s.f
            s.walls(4.55,depth,white);s.roof(4.55,8.3,depth,tile,white,over:0.3)
            f.box(w/2,0.05,w,0.14,2.72,2.9,oak);f.box(w/2,0.04,w,0.1,4.35,4.52,oak);s.studs(0.08,w-0.08,2.9,4.4,oak,0.52)
            for x in [w*0.36,w*0.62,w*0.88] {s.window(x,0.95,3.3,4.25,2,2,z:0.05)}
            for (x0,x1) in [(w*0.14,w*0.42),(w*0.64,w*0.8)] {s.display(x0,x1,0.75,2.25,2,paint,.property,riser:white);f.box((x0+x1)/2,0.1,x1-x0,0.08,2.35,2.62,paint);f.box(x0+0.35,0.15,0.6,0.04,2.4,2.58,0xc02a30)}
            f.sign("Chancellors",1.4,0.17,0.15,2.485,0x35506e,w*0.31)
            s.door(w*0.53,0.85,2.3,paint,black,glazed:0.9,light:false);s.door(w*0.92,0.9,2.45,0x263140,0x263140,glazed:0.7)
            s.plinth(0.2,black);s.pipe(w-0.04,0,4.3)
            s.chimney(w*0.56,2.6,7.5,9.6,3,width:1.2)
            s.done()
        }
        do {
            let s=Shell(world,id,P(19.33,17.76),a,rise:rise-world.survey.height((P(19.33,17.76)+a)/2)), w=s.w, f=s.f
            for (x,y,z) in [(w*0.62,2.9,0.95),(w*0.48,5.35,0.8)] {s.window(x,z,y+0.35,y+1.35,2,2,z:0.06)}
            f.box(w/2,0.05,w,0.14,4.4,4.56,oak);f.box(w/2,0.05,w,0.1,2.8,2.95,oak);s.studs(0.1,w*0.5,2.95,4.4,oak,0.45);s.studs(w*0.74,w-0.08,2.95,4.4,oak,0.45)
            for k in [-1.0,1] {s.board(P(w/2+k*(w/2+0.2),4.35),P(w/2,8.25),0.1,0.2,0.06,oak,below:true)}
            // The single-storey bay with its hipped tiles wraps the corner.
            let l=w*0.3, r=w+0.35, z=1.15, top=2.45, high=3.3
            f.box((l+r)/2,z/2-0.05,r-l,z+0.1,-0.6,top,white);f.box((l+r)/2,z/2-0.04,r-l+0.04,z+0.12,-0.6,0.18,black)
            for k in 0...4 {world.obstacles.append((f.point(l+0.3+(r-l-0.6)*Double(k)/4,z-0.4),0.35))}   // Solid to the bike.
            let e=[f.pos(l-0.2,z+0.22,top),f.pos(r+0.2,z+0.22,top),f.pos(r+0.2,-0.05,top),f.pos(l-0.2,-0.05,top)]
            s.face([e[0],e[1],f.pos(r-0.9,0.02,high),f.pos(l+0.6,0.02,high)],tile,V(s.n.x*0.5,1,s.n.y*0.5))
            s.face([e[1],e[2],f.pos(r-0.9,0.02,high)],tile,V(0,1,0));s.face([e[3],e[0],f.pos(l+0.6,0.02,high)],tile,V(0,1,0));s.face(e,paint,V(0,-1,0))
            s.pane(f,s.world.residential.register(f,1.6,"street-kit/corner"),(l+r)/2-0.1,2.0,0.75,2.15,3,1,paint,z+0.03,.property)
            s.done()
        }
        // Crew Clothing: pink, with a dark beam and two gablets.
        do {
            let s=part(9.4,17.4), w=s.w, f=s.f, pink=0xe6ccc9
            s.walls(4.3,depth,pink);s.roof(4.3,7.4,depth,tile,pink,over:0.03)
            for (l,r) in [(0.02,w*0.31),(w*0.32,w*0.68)] {
                s.gable(l,r,4.3,6.25,2.4,tile,pink,boards:oak,z:0.15,over:0.16)
                // The gablet stands just clear of the gutter behind it.
                f.box((l+r)/2,0.075,r-l,0.15,2.68,4.3,pink)
            }
            for (x,wide,high) in [(w*0.17,1.0,4.65),(w*0.52,1.1,4.75),(w*0.83,1.05,4.1)] {s.window(x,wide,high-1.3,high,3,3,z:high>4.5 ? 0.17:0.03)}
            f.box(w/2,0.09,w,0.2,2.55,2.68,oak)
            s.window(w*0.1,0.85,1.2,2.2,3,2,display:.clothes)
            for i in 0..<3 {s.window(w*0.39+Double(i)*0.98,0.95,1.05,2.3,3,2,display:.clothes)}
            s.door(w*0.77,0.9,2.3,0x3c566b,glazed:1.2,light:false)
            s.f.box(w*0.36,0.45,0.06,0.6,3.0,3.75,0x222b3c)
            s.pipe(w*0.315,0,4.1,z:0.2);s.pipe(w-0.35,0,4.1)
            s.done()
        }
        // Low white wall with old tiles above, beside the former bank.
        do {
            let s=part(17.4,end)
            s.walls(3.7,depth,white);s.roof(3.7,6.7,depth,dark,white);s.plinth(0.55,black)
            s.rear(depth,white,dark);s.done()
        }
    }
    // No. 1: white, with a black cornice over two shop bays.
    static func kitchens(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(22.54,11.8),P(19.02,16.13),side:P(6.6,5.0)), w=s.w, f=s.f
        s.walls(4.95,4.5,white);s.rear(4.5,white,dark)
        s.roof(4.95,6.6,4.5,dark,white)
        for x in [w*0.22,w*0.8] {s.window(x,0.95,3.0,4.35,3,4,head:.trim,trim:black,sill:black)}
        f.circle(w*0.53,0.02,3.8,0.52,0xf7f6f2);f.sign("RELISH KITCHENS",0.9,0.13,0.035,3.66,0xb23a48,w*0.53,font:.init(name:"HelveticaNeue-Bold",size:18))
        for (i,x) in [w*0.47,w*0.53,w*0.59].enumerated() {f.panel(x,0.03,0.12,3.9,4.12,[0xd1495b,0x3c8c7c,0x34506b][i])}
        f.box(w/2,0.3,w+0.12,0.66,2.5,2.66,black);f.box(w/2,0.24,w,0.5,2.3,2.5,black)
        for x in [w*0.24,w*0.77] {s.bay(x,1.8,0.42,0.75,2.12,black,3,2,cap:black,skirt:1.2,cant:0.6,display:.reception,capRise:0.05)}
        f.panel(w*0.505,0.01,1.0,-0.4,2.3,black);s.door(w*0.505,0.86,2.25,black,black,glazed:0.7,light:false,z:0.02)
        s.done()
    }
}
