import Foundation
import simd

/// Buildings, forecourts and verge trees along Wenman Road. Walls, openings
/// and colours follow letting photographs and two oblique aerial views. Plans
/// and heights stay as surveyed.
enum WenmanRoad {
    static let buff=0xd5a679, white=0xeee9df, grey=0x4a5057, frame=0x30343a, steel=0xb8bdbe, brick=0x9f4f37

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case 729714172:cornerFlats(w,b)
        case 220455263:longFlats(w,b)
        case 729714144:smallFlats(w,b)
        case 220455266:greenShed(w,b)
        case 220650988:whiteShed(w,b)
        case 729714150:tealRoofs(w,b)
        case 766643852:fasciaWorks(w,b)
        case 729714171:brickWorks(w,b)
        case 729714143:sawtooth(w,b)
        case 729714164:solarWorks(w,b)
        case 766643785:darkWorks(w,b)
        case 766643786:darkOffice(w,b)
        case 766642607,766642608,766642524:lowUnit(w,b)
        case 766642522,766642523:hippedOffice(w,b)
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// Surveyed walls and roof, then one dressed face for each side of the plan.
    /// Faces are numbered from the first mapped corner.
    static func dress(_ w:World,_ b:Building,_ wall:Int,_ roof:Int,_ each:(Int,Shell,Double)->Void) {
        var p=b.points
        var area=0.0
        for i in p.indices {let q=p[(i+1)%p.count];area+=p[i].x*q.y-q.x*p[i].y}
        let flip=area>0   // Seen from outside, corners should run left to right.
        if flip {p.reverse()}
        let ground=w.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))
        let eave=w.roofs[b.id]!.base
        for i in p.indices {
            let a=p[i], c=p[(i+1)%p.count]
            let s=Shell(w,b.id,a,c,rise:0.02)
            if i==0 {s.rear(-1000,wall,roof)}
            let n=p.count, original=flip ? ((n-2-i)+n)%n:i
            each(original,s,ground+eave-s.base)
            s.done()
        }
    }
    static func ribs(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ tint:Int,_ gap:Double=0.5,peak:Double=0) {
        var x=x0+gap/2
        while x<x1 {
            let top=high+peak*(1-abs(x/s.w*2-1))
            s.f.panel(x,0.03,0.05,low,top,tint);x+=gap
        }
    }
    /// Trim along the two slopes of a gable end, meeting at the surveyed ridge.
    static func verge(_ w:World,_ s:Shell,_ h:Double,_ tint:Int) {
        let r=w.roofs[s.id]!, tops=r.vertices.filter{$0.z>0.5*r.vertices.map(\.z).max()!}
        guard let t=tops.min(by:{abs(dot(P($0.x,$0.y)-s.a,s.n))<abs(dot(P($1.x,$1.y)-s.a,s.n))}) else {return}
        let x=dot(P(t.x,t.y)-s.a,s.u)
        s.board(P(-0.1,h-0.05),P(x,h+t.z+0.04),0.12,0.24,0.1,tint);s.board(P(s.w+0.1,h-0.05),P(x,h+t.z+0.04),0.12,0.24,0.1,tint)
    }
    static func pane(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int=1,_ tint:Int=frame,_ rows:Int=1,z:Double=0.03) {
        let parts=max(1,Int((width/2.7).rounded(.up))), each=width/Double(parts)
        let probe=s.world.residential.register(Front(s.m,s.f.point(x,0),s.u),(low+high)/2,"street-kit/wenman")
        for i in 0..<parts {s.pane(s.f,probe,x-width/2+each*(Double(i)+0.5),each,low,high,max(1,cols/parts),rows,tint,z)}
        s.f.box(x,z+0.05,width+0.08,0.12,low-0.05,low,tint)
    }
    static func shutter(_ s:Shell,_ x:Double,_ width:Double,_ high:Double,_ tint:Int,_ trim:Int=0x3a4046) {
        s.f.box(x,0.05,width+0.3,0.13,-0.3,high+0.15,trim)
        s.f.panel(x,0.125,width,-0.3,high,tint)
        for y in stride(from:0.15,to:high,by:0.2) {s.f.panel(x,0.13,width,y,y+0.03,s.shade(tint,0.78))}
    }
    static func entrance(_ s:Shell,_ x:Double,_ width:Double,_ high:Double,_ tint:Int=frame) {
        s.f.panel(x,0.02,width+0.1,-0.3,high+0.06,tint);pane(s,x,width,0.02,high,2,tint,z:0.035)
        for q in [-0.08,0.08] {s.f.rod(s.f.pos(x+q,0.12,0.9),s.f.pos(x+q,0.12,1.3),0.015,0xb4b8ba)}
        s.f.box(x,0.5,width+0.7,1.0,high+0.12,high+0.22,tint)
    }

    // MARK: Three-storey flats by the Bertie Road junction

    /// One storey-high row for each floor, with tall dark casements.
    static func flatWindows(_ s:Shell,_ x0:Double,_ x1:Double,_ count:Int,_ h:Double,wide:Double=0.95) {
        guard count>0 else {return}
        let floor=(h-0.55)/3
        for level in 0..<3 {for i in 0..<count {
            let x=x0+(x1-x0)*(Double(i)+0.5)/Double(count), y=0.5+Double(level)*floor
            pane(s,x,wide,y,y+1.75,wide>1.2 ? 2:1)
        }}
    }
    static func strip(_ s:Shell,_ x0:Double,_ x1:Double,_ h:Double,_ tint:Int,_ count:Int,wide:Double=0.95) {
        if tint != buff {
            s.f.panel((x0+x1)/2,0.02,x1-x0,-0.4,h-0.32,tint)
            if tint==white {s.f.box((x0+x1)/2,0.02,x1-x0,0.06,0.0,0.18,grey)}
        }
        flatWindows(s,x0,x1,count,h,wide:wide)
    }
    static func parapet(_ s:Shell,_ h:Double) {s.f.box(s.w/2,0.05,s.w+0.1,0.16,h-0.3,h+0.06,0x5b6167)}
    static func run(_ s:Shell,_ h:Double,_ parts:[(Double,Int,Int)]) {
        var x=0.0
        for (k,tint,n) in parts {strip(s,x*s.w,(x+k)*s.w,h,tint,n);x+=k}
    }
    static func longFlats(_ w:World,_ b:Building) {
        dress(w,b,buff,0x43474d) {i,s,h in
            parapet(s,h)
            switch i {
            case 1:   // The long front towards the road, left to right.
                run(s,h,[(0.13,buff,3),(0.07,grey,0),(0.135,buff,4),(0.075,white,2),(0.065,buff,1),(0.03,grey,1),(0.065,buff,2),(0.22,white,6),(0.06,buff,1),(0.055,white,2),(0.095,buff,0)])
                let x=s.w*0.165
                pane(s,x,3.6,3.4,h-0.8,4,frame,4);entrance(s,x,1.9,2.5)
                s.f.box(x,0.6,4.6,1.3,2.75,2.95,grey)
            case 3:run(s,h,[(0.12,buff,1),(0.16,white,4),(0.05,grey,1),(0.2,buff,5),(0.16,white,4),(0.13,buff,3),(0.18,white,4)])
            case 0,4:run(s,h,[(0.3,buff,2),(0.25,white,2),(0.45,buff,3)])
            default:run(s,h,[(0.35,buff,1),(0.3,white,1),(0.35,buff,1)])
            }
        }
    }
    static func smallFlats(_ w:World,_ b:Building) {
        dress(w,b,buff,0x43474d) {_,s,h in
            parapet(s,h)
            if s.w<4 {return}
            if s.w>11 {run(s,h,[(0.25,buff,1),(0.35,white,2),(0.4,buff,2)])}
            else {strip(s,0,s.w*0.35,h,buff,1);strip(s,s.w*0.35,s.w*0.5,h,white,0);strip(s,s.w*0.5,s.w,h,buff,1,wide:2.1)}
        }
    }
    static func cornerFlats(_ w:World,_ b:Building) {
        // The survey gives the top of a set-back fourth floor.
        let ground=w.survey.height(b.points.reduce(P.zero,+)/4), top=w.roofs[b.id]!.base, low=top-2.95
        let c=b.points.reduce(P.zero,+)/4
        // Faces: road side, junction end, courtyard side, north end.
        for i in 0..<4 {
            let a=b.points[i], d=b.points[(i+1)%4], s=Shell(w,b.id,a,d,rise:0.02), h=ground+low-s.base
            s.face([s.at(0,0,-0.7),s.at(s.w,0,-0.7),s.at(s.w,0,h),s.at(0,0,h)],buff,s.out)
            parapet(s,h)
            if s.w>20 {
                run(s,h,[(0.16,buff,1),(0.12,white,1),(0.2,buff,2),(0.13,grey,0),(0.17,buff,2),(0.12,white,1),(0.1,buff,1)])
                pane(s,s.w*0.545,2.4,3.2,h-0.7,2,frame,3);entrance(s,s.w*0.545,1.7,2.4)
            } else {
                strip(s,0,s.w*0.3,h,white,1);strip(s,s.w*0.3,s.w,h,buff,0)
                for level in 0..<3 {
                    let y=0.2+Double(level)*(h-0.55)/3, x=s.w*0.62
                    pane(s,x,2.5,y+0.02,y+2.15,2)
                    if level>0 && i==1 {
                        s.f.box(x,0.75,3.3,1.5,y-0.2,y-0.02,grey)
                        for k in 0..<13 {s.f.rod(s.f.pos(x-1.6+Double(k)*3.2/12,1.45,y),s.f.pos(x-1.6+Double(k)*3.2/12,1.45,y+1.05),0.012,frame,5)}
                        s.f.box(x,1.45,3.3,0.05,y+1.02,y+1.08,frame)
                    }
                }
            }
            // Grey top storey behind a terrace.
            let inA=a+normalize(c-a)*1.9, inD=d+normalize(c-d)*1.9
            let t=Shell(w,b.id,inA,inD,rise:0.02);t.m.offset=s.base
            t.face([t.at(0,0,h-0.2),t.at(t.w,0,h-0.2),t.at(t.w,0,h+2.85),t.at(0,0,h+2.85)],0x6d747b,t.out)
            t.f.box(t.w/2,0.1,t.w+0.4,0.3,h+2.8,h+2.98,0x43474d)
            let n=max(2,Int(t.w/4.5))
            for k in 0..<n {pane(t,t.w*(Double(k)+0.5)/Double(n),1.9,h+0.25,h+2.3,2)}
            for k in 0..<max(3,Int(s.w/1.6)) {let x=0.2+Double(k)*1.6;if x<s.w {s.f.rod(s.f.pos(x,-0.2,h),s.f.pos(x,-0.2,h+0.95),0.015,frame,5)}}
            s.f.box(s.w/2,-0.2,s.w-0.3,0.04,h+0.92,h+0.97,frame)
            if i==0 {
                let q=b.points.map{$0+normalize(c-$0)*1.7}
                s.face(q.map{v($0,h+2.95)},0x43474d,V(0,1,0));s.face(b.points.map{v($0,h-0.02)},0x8d8f8e,V(0,1,0))
            }
            s.done()
        }
    }

    // MARK: Jefferson Way

    static func greenShed(_ w:World,_ b:Building) {
        let green=0x34493c, rib=0x2a3c31, red=0xb2282c
        dress(w,b,green,steel) {i,s,h in
            let gable=s.w<20
            ribs(s,0,s.w,0.1,h-0.1,rib,0.45,peak:gable ? 2.05:0)
            s.f.box(s.w/2,0.03,s.w,0.1,-0.4,0.25,0x5c5f5e)
            if gable {
                verge(w,s,h,rib)
            } else {s.f.rod(s.f.pos(0,0.12,h),s.f.pos(s.w,0.12,h),0.09,rib,8);rooflights(w,s,h,2.1,7.9)}
            if i==2 {   // Towards the road.
                pane(s,s.w*0.3,4.6,0.05,4.1,4,0x25282b,4);pane(s,s.w*0.78,1.9,0.05,2.4,2,0x25282b,2);pane(s,s.w*0.78,1.9,2.9,4.1,2,0x25282b)
            } else if i==0 {
                pane(s,s.w*0.17,1.9,0.05,2.3,3,0x25282b,2);pane(s,s.w*0.37,3.0,0.05,4.0,3,0x25282b,4);shutter(s,s.w*0.74,3.9,4.0,red,rib)
            } else {for k in 0..<5 {pane(s,s.w*(0.12+0.19*Double(k)),1.2,1.1,2.1,1,0x25282b)}
                s.f.panel(s.w*0.5,0.05,1.0,-0.3,2.1,rib)}
        }
    }
    /// Pale sheets let into a pitched metal roof, near the middle of the slope.
    static func rooflights(_ w:World,_ s:Shell,_ h:Double,_ rise:Double,_ run:Double,_ gap:Double=5.2,_ tint:Int=0xdfe3e1) {
        var x=gap
        while x<s.w-2 {
            func q(_ dx:Double,_ k:Double)->V {s.at(x+dx,run*k,h+rise*k+0.035)}
            s.face([q(-0.5,0.32),q(0.5,0.32),q(0.5,0.75),q(-0.5,0.75)],tint,V(0,1,0));x+=gap
        }
    }
    static func whiteShed(_ w:World,_ b:Building) {
        let clad=0xc9cdcd, rib=0xa9aeaf, dark=0x55595f
        dress(w,b,clad,steel) {i,s,h in
            let gable=s.w<20
            ribs(s,0,s.w,0.1,h-0.1,rib,0.5,peak:gable ? 2.1:0)
            if gable {
                verge(w,s,h,dark)
                if i==2 {shutter(s,s.w*0.79,4.2,4.4,0x8a9095,dark)} else {shutter(s,s.w*0.3,4.2,4.4,0x8a9095,dark)}
            } else {
                s.f.rod(s.f.pos(0,0.12,h),s.f.pos(s.w,0.12,h),0.09,dark,8);rooflights(w,s,h,2.15,8.3,6.4)
                if i != 3 {return}
                // Offices line the west side, with a loading door for each unit.
                let bays=16, step=s.w/Double(bays)
                for k in 0..<bays {
                    let x=step*(Double(k)+0.5)
                    if k==5 || k==10 {shutter(s,x,3.7,4.2,dark,0x3a4046);continue}
                    for q in [-0.23,0.23] {
                        let glassy=(k+(q>0 ? 1:0))%2==0
                        if glassy {s.f.panel(x+q*step,0.035,1.7,0.0,h-0.3,dark)}
                        pane(s,x+q*step,1.45,3.0,4.2,2);if !(k%4==3 && q>0) {pane(s,x+q*step,1.45,0.9,2.15,2)}
                    }
                    if k%4==3 {entrance(s,x+0.23*step,1.4,2.3)}
                }
                s.f.sign("1",0.5,0.9,0.08,3.5,dark,s.w-0.75)
            }
        }
    }
    // Two pale wings with one blue-green roof.
    static func tealRoofs(_ w:World,_ b:Building) {
        let clad=0xccd0cd, teal=0x7fa9ad, trim=0x5f8b90, p=b.points, eave=3.95, up=V(0,1,0)
        let ground=w.survey.height(p.reduce(P.zero,+)/6)
        // Corners: 0 and 1 west end, 2 road corner, 3 and 4 north end, 5 the inner angle.
        let s=Shell(w,b.id,p[1],p[2],rise:0.02), h=ground+eave-s.base, r=h+1.9
        let u=normalize(p[2]-p[1]), n=normalize(p[3]-p[2]), da=distance(p[0],p[1]), db=distance(p[3],p[4])
        let west=(p[0]+p[1])/2, north=(p[3]+p[4])/2, meet=p[2]-u*(db/2)+n*(da/2)
        func e(_ q:P,_ y:Double=0)->V {v(q,h+y)}
        s.face([e(p[1]-u*0.2),e(p[2]),v(meet,r),v(west-u*0.2,r)],teal,up)
        s.face([e(p[0]-u*0.2),e(p[5]),v(meet,r),v(west-u*0.2,r)],teal,up)
        s.face([e(p[2]),e(p[3]+n*0.2),v(north+n*0.2,r),v(meet,r)],teal,up)
        s.face([e(p[5]),e(p[4]+n*0.2),v(north+n*0.2,r),v(meet,r)],teal,up)
        s.f.rod(v(west,r+0.02),v(meet,r+0.02),0.09,trim,6);s.f.rod(v(meet,r+0.02),v(north,r+0.02),0.09,trim,6)
        for k in stride(from:0.6,to:s.w,by:0.75) {
            let q=p[1]+u*k, depth=min(1,(s.w-k)/(db/2))
            s.f.rod(e(q,0.02),v(q+n*(da/2*depth),h+1.9*depth+0.02),0.02,trim,3)
        }
        s.done()
        for i in 0..<6 {
            let a=[p[1],p[2],p[3],p[4],p[5],p[0]][i], c=[p[2],p[3],p[4],p[5],p[0],p[1]][i]
            let t=Shell(w,b.id,a,c,rise:0.02);t.m.offset=s.base
            t.face([t.at(0,0,-0.8),t.at(t.w,0,-0.8),t.at(t.w,0,h),t.at(0,0,h)],clad,t.out)
            if i==2 || i==5 {t.face([t.at(0,0,h),t.at(t.w,0,h),t.at(t.w/2,0,r)],clad,t.out)}
            else {t.f.box(t.w/2,0.08,t.w+0.1,0.2,h-0.16,h+0.03,trim)}
            ribs(t,0,t.w,0.55,h-0.2,0xaeb3b0,0.9)
            t.f.box(t.w/2,0.02,t.w,0.08,-0.5,0.55,0x8c8578)
            if i==0 {
                // Framed display boards along the road.
                for (x,width,back,ink) in [(0.05,1.7,0x2f6b4a,0xd9e6c8),(0.27,2.2,0xf3f2ee,0x3b3f45),(0.49,1.9,0x7a3038,0xe7b56a),(0.69,1.9,0xf3f2ee,0x3b3f45),(0.88,1.7,0x47357a,0xc9a6d8)] {
                    let q=t.w*x+0.4
                    t.f.box(q,0.05,width+0.12,0.1,1.0,3.3,0xd6d8d6);t.f.panel(q,0.11,width,1.06,3.24,back);t.f.circle(q,0.115,2.35,width*0.25,ink);t.f.panel(q,0.115,width*0.6,1.35,1.55,ink)
                }
                pane(t,t.w*0.79,1.3,1.4,2.5,2)
            } else if i==1 {for k in 0..<4 {pane(t,t.w*(0.2+0.2*Double(k)),1.5,1.2,2.4,2)};entrance(t,t.w*0.1,1.6,2.3)}
            else if i==3 {shutter(t,t.w*0.4,3.2,3.1,0x33383d)}
            t.done()
        }
        mast(w,P(777.0,968.5))
    }
    /// A telephone mast on a steel lattice.
    static func mast(_ w:World,_ p:P) {
        let m=w.tile(p);m.offset=w.survey.height(p)
        let f=Front(m,p,P(0.96,0.27)), tint=0x59625c
        let legs=[P(-0.45,-0.26),P(0.45,-0.26),P(0,0.52)]
        for (i,l) in legs.enumerated() {
            let k=legs[(i+1)%3]
            f.rod(f.pos(l.x,l.y,0),f.pos(l.x*0.8,l.y*0.8,14),0.06,tint,6)
            for j in 0..<12 {let y=Double(j)*1.15;f.rod(f.pos(l.x,l.y,y),f.pos(k.x,k.y,y+1.15),0.022,tint,4)}
        }
        for a in 0..<3 {
            let t=Double(a)*2*Double.pi/3
            f.rod(f.pos(0.75*cos(t),0.75*sin(t),13.3),f.pos(0.75*cos(t),0.75*sin(t),15.6),0.14,0xc9cbc6,8)
            f.rod(f.pos(0,0,14),f.pos(0.75*cos(t),0.75*sin(t),14),0.03,tint,4)
        }
        m.offset=0
    }

    // MARK: Between Lupton Road and the bend

    static func fasciaWorks(_ w:World,_ b:Building) {
        let wall=0x98533d, clad=0xb4babc, blue=0x2f6fae
        dress(w,b,wall,0xa9a598) {i,s,h in
            s.f.box(s.w/2,0.08,s.w+0.2,0.26,h-1.75,h+0.62,clad)
            s.f.box(s.w/2,0.1,s.w+0.24,0.34,h+0.58,h+0.72,0x8f969a)
            ribs(s,0,s.w,h-1.7,h+0.55,0xa2a9ab,1.0)
            func offices(_ x0:Double,_ x1:Double,_ count:Int) {
                for k in 0..<count {
                    let x=x0+(x1-x0)*(Double(k)+0.5)/Double(count), width=(x1-x0)/Double(count)*0.8
                    pane(s,x,width,0.75,1.95,4,0xe9eae8);pane(s,x,width,min(3.1,h-2.95),h-1.82,4,0xe9eae8)
                }
            }
            switch i {
            case 2:offices(0.6,s.w-0.4,8)            // Towards the road.
                sign(s,"MGR",s.w*0.07,h-0.55)
            case 3:                                   // Towards Lupton Road.
                shutter(s,s.w*0.16,5.4,h-1.9,blue);shutter(s,s.w*0.4,5.0,h-1.9,blue)
                offices(s.w*0.52,s.w-0.4,3);sign(s,"MGR",s.w*0.88,h-0.55)
            case 0:shutter(s,s.w*0.3,4.2,h-2,blue);shutter(s,s.w*0.6,4.2,h-2,blue)
            default:offices(s.w*0.1,s.w*0.4,2)
            }
        }
    }
    static func sign(_ s:Shell,_ text:String,_ x:Double,_ y:Double) {
        s.f.box(x,0.24,3.9,0.06,y-0.62,y+0.62,0xf1f2f0);s.f.sign(text,2.6,0.72,0.28,y,0x274b86,x,font:.init(name:"HelveticaNeue-Bold",size:18))
    }
    /// Two floors of windows between brick piers, across a flat-roofed front.
    static func officeFront(_ s:Shell,_ x0:Double,_ x1:Double,_ h:Double,_ count:Int,_ wall:Int,_ glass:Int=frame,infill:Int=0x4a3a35) {
        let step=(x1-x0)/Double(count), mid=h/2
        for k in 0..<count {
            let x=x0+step*(Double(k)+0.5), width=step*0.66
            s.f.panel(x,0.025,width+0.1,0.5,h-0.5,infill)
            pane(s,x,width,0.95,mid-0.35,2,glass);pane(s,x,width,mid+0.65,h-0.7,2,glass)
        }
        s.f.box((x0+x1)/2,0.1,x1-x0+0.2,0.3,h-0.35,h+0.08,0x6a5147)
    }
    /// A flat-topped block standing on the street side of a shed.
    static func frontBlock(_ s:Shell,_ x0:Double,_ x1:Double,_ depth:Double,_ out:Double,_ h:Double,_ wall:Int,_ top:Int) {
        s.f.box((x0+x1)/2,out-(depth/2),x1-x0,depth,-0.7,h,wall)
        s.face([s.at(x0,-out,h+0.01),s.at(x1,-out,h+0.01),s.at(x1,depth-out,h+0.01),s.at(x0,depth-out,h+0.01)],top,V(0,1,0))
    }
    static func brickWorks(_ w:World,_ b:Building) {
        dress(w,b,0x9d5740,steel) {i,s,h in
            if i==1 {
                frontBlock(s,0,s.w,5.5,0.02,h+0.55,0x9d5740,0x43474a)
                officeFront(s,0.5,s.w-0.4,h+0.55,8,0x9d5740)
                s.f.panel(s.w*0.62,0.05,1.7,-0.3,2.35,0x2a2c30);entrance(s,s.w*0.62,1.5,2.3)
                s.f.circle(s.w*0.9,0.06,h-0.4,0.55,0xf0efeb);s.f.circle(s.w*0.9,0.065,h-0.4,0.42,0x8e2f2a)
            } else if s.w>30 {
                s.f.box(s.w/2,0.05,s.w,0.14,h-1.1,h,0x7d6a60);rooflights(w,s,h,2.3,11.0,5.0)
                for k in 0..<6 {pane(s,s.w*(0.1+0.155*Double(k)),3.0,h-2.4,h-1.3,3)}
                if i==0 {pane(s,s.w*0.9,1.5,1.0,2.2,2);entrance(s,s.w*0.8,1.4,2.2)}
            } else {shutter(s,s.w*0.5,4.4,4.3,0x7d8488)}
        }
    }
    static func sawtooth(_ w:World,_ b:Building) {
        dress(w,b,brick,0x8a857a) {i,s,h in
            if s.w>30 {
                rooflights(w,s,h,0.6,9,3.1,0xcbbf98)
                s.f.box(s.w/2,0.06,s.w,0.14,h-0.25,h+0.05,0x5f625f)
                return
            }
            if i != 1 {shutter(s,s.w*0.35,4.0,3.4,0x7d8488);return}
            // Offices with a shallow blue-grey roof stand to the right of the yard gate.
            let x0=s.w*0.42, x1=s.w, top=5.9
            frontBlock(s,x0,x1,6,1.4,top,brick,0x7e93a1)
            let g=Shell(w,b.id,s.f.point(x0,1.42),s.f.point(x1,1.42),rise:0.02);g.m.offset=s.base
            for k in 0..<6 {
                let x=g.w*(Double(k)+0.5)/6
                pane(g,x,1.75,3.6,4.9,2,0xe9eae8);if k != 2 {pane(g,x,1.75,0.95,2.2,2,0xe9eae8)}
            }
            g.f.box(g.w/2,0.12,g.w+0.5,0.5,top-0.16,top+0.12,0x7e93a1)
            entrance(g,g.w*2.5/6,1.6,2.3,0x8e2f2a);g.f.box(g.w*0.42,0.06,2.6,0.08,2.65,3.3,0xb2282c)
            g.done()
            s.m.offset=s.base
            shutter(s,s.w*0.2,4.4,3.5,0x6d8088)
        }
    }
    static func solarWorks(_ w:World,_ b:Building) {
        let teal=0x3f6468, clad=0x9aa1a3, stone=0x6a5f57
        dress(w,b,teal,0xa9a598) {i,s,h in
            if s.w>30 {
                ribs(s,0,s.w,0.2,h-0.2,0x365659,0.6);s.f.box(s.w/2,0.06,s.w,0.14,h-0.2,h+0.05,0x545a5c)
                // Solar panels in three banks on each slope.
                for bank in 0..<3 {
                    let x0=s.w*(0.06+0.31*Double(bank)), x1=x0+s.w*0.27
                    func q(_ x:Double,_ k:Double,_ y:Double=0.09)->V {s.at(x,11.9*k,h+1.96*k+y)}
                    s.face([q(x0,0.3),q(x1,0.3),q(x1,0.92),q(x0,0.92)],0x1f2a44,V(0,1,0))
                    for j in 0...7 {let x=x0+(x1-x0)*Double(j)/7;s.f.rod(q(x,0.3,0.11),q(x,0.92,0.11),0.02,0x8f98a5,3)}
                    for j in 0...3 {let k=0.3+0.62*Double(j)/3;s.f.rod(q(x0,k,0.11),q(x1,k,0.11),0.02,0x8f98a5,3)}
                }
                return
            }
            s.f.panel(s.w/2,0.015,s.w,-0.4,h,clad)
            guard i==1 else {shutter(s,s.w*0.5,4.4,4.3,0x7d8488);return}
            shutter(s,s.w*0.22,4.0,4.3,0xe3e5e4,0x545a5c);shutter(s,s.w*0.47,4.0,4.3,0xe3e5e4,0x545a5c)
            // The dark office block at the right-hand end.
            let x0=s.w*0.64
            frontBlock(s,x0,s.w,7,1.8,h+0.4,stone,0x43474a)
            let g=Shell(w,b.id,s.f.point(x0,1.82),s.f.point(s.w,1.82),rise:0.02);g.m.offset=s.base
            officeFront(g,0.2,g.w-0.2,h+0.4,4,stone,infill:0xc9c4b4)
            entrance(g,g.w*0.375,1.4,2.3);g.done();s.m.offset=s.base
        }
    }
    static func darkWorks(_ w:World,_ b:Building) {
        let wall=0x754632
        dress(w,b,wall,0x585b5d) {i,s,h in
            s.f.box(s.w/2,0.08,s.w+0.1,0.2,h-0.3,h+0.08,0x43474a)
            for x in stride(from:6.0,to:s.w-1,by:6.0) {s.f.box(x,0.06,0.4,0.16,-0.4,h-0.3,wall)}
            if i==0 {shutter(s,s.w*0.82,4.4,4.6,0x3b6ea5);shutter(s,s.w*0.91,4.4,4.6,0x3b6ea5)}
            if i==1 || i==3 {s.f.panel(s.w*0.7,0.05,1.1,-0.3,2.15,0x3a4046)}
        }
    }
    static func darkOffice(_ w:World,_ b:Building) {
        dress(w,b,brick,0x43474a) {i,s,h in
            let n=max(3,Int(s.w/3.4))
            s.f.panel(s.w/2,0.02,s.w*0.96,0.9,3.5,0x2f3136);s.f.panel(s.w/2,0.02,s.w*0.96,5.1,7.4,0x2f3136)
            for k in 0..<n {
                let x=s.w*0.02+s.w*0.96*(Double(k)+0.5)/Double(n), width=s.w*0.96/Double(n)-0.25
                pane(s,x,width,1.0,3.4,3,0x24262a);pane(s,x,width,5.2,7.3,3,0x24262a)
            }
            s.f.box(s.w/2,0.1,s.w+0.2,0.3,h-0.4,h+0.1,0x5c4a42)
            if s.w>15 && i==2 {s.f.box(s.w*0.16,0.8,3.6,1.6,3.55,3.8,0x43474a);entrance(s,s.w*0.16,2.0,2.5)}
        }
    }
    // The aerial view shows these low units with long bands of windows.
    static func lowUnit(_ w:World,_ b:Building) {
        dress(w,b,b.id==766642607 ? 0xc18961:0x9d5740,0xb3ada0) {i,s,h in
            let gable=(w.roofs[b.id]!.vertices.count==7) && s.w<20
            s.f.box(s.w/2,0.06,s.w+0.1,0.16,h-0.28,h+0.04,gable ? 0xd9d6cc:0x6b6a65)
            if s.w<15.5 {
                shutter(s,s.w*0.7,3.6,min(3.8,h-0.6),0x7d8a90);s.door(s.w*0.36,0.95,2.1,0x3f5866,light:false);pane(s,s.w*0.17,1.9,1.0,2.2,2,0xe9eae8)
                return
            }
            let n=max(3,Int(s.w/4.6)), step=s.w/Double(n)
            for k in 0..<n {
                let x=step*(Double(k)+0.5)
                if k==n/2 {entrance(s,x-0.9,1.6,2.25,0x3f5866);continue}
                s.f.panel(x,0.02,step*0.78,0.5,2.75,0xe0dccf);pane(s,x,step*0.74,0.95,2.65,4,0xe9eae8)
            }
            if h>4.6 {for x in stride(from:step,to:s.w-0.5,by:step) {s.f.box(x,0.05,0.35,0.14,-0.4,h-0.3,0xb97450)}}
        }
    }
    // Kille House and Samuel House: red brick, a deep eave and grey oriels.
    static func hippedOffice(_ w:World,_ b:Building) {
        let wall=0x9f4f37, pale=0xb06548, metal=0x5d656d, red=0xa53438
        dress(w,b,wall,0x4e5056) {i,s,h in
            let t=s.w
            s.face([s.f.pos(-0.7,0.7,h-0.32),s.f.pos(t+0.7,0.7,h-0.32),s.f.pos(t,0,h),s.f.pos(0,0,h)],0x4e5056,V(s.n.x*0.4,1,s.n.y*0.4))
            s.face([s.f.pos(-0.7,0.7,h-0.4),s.f.pos(t+0.7,0.7,h-0.4),s.f.pos(t,0,h-0.4),s.f.pos(0,0,h-0.4)],0xd9d4c8,V(0,-1,0))
            s.f.box(t/2,0.72,t+1.44,0.1,h-0.44,h-0.28,red)
            for y in [2.72,h-1.95] {s.band(0,t,y,0.2,pale,out:0.02)}
            if t<4 {return}
            let n=max(2,min(4,Int(t/3.2))), step=(t-2.4)/Double(n)
            for k in 0..<n {
                let x=1.2+step*(Double(k)+0.5)
                // Each upper window sits in a boxed metal surround.
                s.f.box(x,0.2,1.25,0.4,2.55,h-0.42,metal);pane(s,x,1.05,3.35,h-0.55,1,0x3a4046,z:0.41)
                s.f.circle(x,0.41,2.95,0.16,s.shade(metal,0.8))
                if k==n/2 && t>12 {s.f.panel(x,0.02,1.9,-0.3,2.3,0x2a2c30);entrance(s,x,1.6,2.25)}
                else {pane(s,x,1.05,0.75,2.3,1,0x3a4046)}
            }
            for x in [0.62,t-0.62] {pane(s,x,1.0,h-1.75,h-0.55,1,0x3a4046)}
            s.pipe(1.3,0,h-0.5,red)
        }
    }

    // MARK: Forecourts, walls, parked cars and verge trees

    static func centre(_ town:Town)->[P] {
        var c=[P]()
        for r in town.roads where r.name=="Wenman Road" {for p in r.points where p.x>560 && !c.contains(where:{distance($0,p)<0.1}) {c.append(p)}}
        return c.sorted{$0.x<$1.x}
    }
    static func plant(_ town:Town,_ survey:inout Survey) {
        let line=centre(town).filter{$0.x<1010}
        guard line.count>1 else {return}
        let length=zip(line,line.dropFirst()).map{distance($0,$1)}.reduce(0,+)
        let pts=LocalStreets.along(line,Int(length/5.5))
        for i in 1..<pts.count-1 {
            let t=normalize(pts[i+1]-pts[i-1]), n=P(-t.y,t.x), k=i%2
            let p=pts[i]+n*(k==0 ? 7.6:13.4)
            // Leave junctions, drives, houses and trees that the survey already has.
            let free=town.roads.allSatisfy{r in distance(LocalStreets.nearest(r.points,p),p)>(r.name=="Wenman Road" ? 6.4:2.6)}
            let open = !town.buildings.contains{distance($0.points[0],p)<40 && (inside(p,$0.points) || distance(LocalStreets.nearest($0.points+[$0.points[0]],p),p)<4)}
            if free && open && !survey.trees.contains(where:{distance(P($0.x,$0.y),p)<4.5}) {
                let height=6.6+Double((i*7)%5)*0.35
                survey.trees.append(V(p.x,p.y,height));survey.radii.append(1.55+Double((i*3)%4)*0.12);survey.crowns.append([])
            }
        }
    }
    static func lot(_ w:World,_ p:[P],_ tint:Int,_ kind:SurfaceKind = .asphalt) {LocalStreets.pave(w,p,0.05,tint,kind,market:false)}
    static func cars(_ w:World,_ from:P,_ to:P,_ count:Int,_ facing:P,skip:Set<Int>=[]) {
        for i in 0..<count where !skip.contains(i) {
            let p=from+(to-from)*(count==1 ? 0.5:Double(i)/Double(count-1))
            w.kerbSites.append(KerbCar.Site(p:p,u:normalize(facing)*(i%3==1 ? -1:1),shape:(i*2+count)%3))
        }
    }
    static func wall(_ w:World,_ line:[P],_ high:Double,_ tint:Int,_ cap:Int=0xb6b0a2) {
        for (a,b) in zip(line,line.dropFirst()) {
            let n=max(1,Int(distance(a,b)/4))
            for i in 0..<n {
                let p=a+(b-a)*Double(i)/Double(n), q=a+(b-a)*Double(i+1)/Double(n), m=w.tile(p)
                m.offset=min(w.survey.height(p),w.survey.height(q))
                let f=Front(m,(p+q)/2,q-p), l=distance(p,q)
                f.box(0,0,l+0.02,0.24,-0.3,high,tint);f.box(0,0,l+0.02,0.32,high,high+0.06,cap)
                m.offset=0
            }
        }
    }
    static func ground(_ w:World) {
        let u=normalize(P(654.7,948.5)-P(583.8,928.9)), n=P(-u.y,u.x)
        // Flats: a row of spaces between the service lane and a buff wall.
        let a=P(583.8,928.9)+n*5.9, l=P(676.0,954.4)+n*4.1
        lot(w,[a+u*6,l,l+n*4.6,a+u*6+n*4.6],0x676969)
        wall(w,[a+u*7+n*4.9,l+n*4.9+u*(-3)],0.75,buff)
        cars(w,a+u*13+n*2.3,l+n*2.3-u*8,26,n,skip:[2,5,6,9,12,13,17,20,21,24])
        for i in 0...27 {let x=a+u*(11.5+Double(i)*2.52)+n*0.2;LocalStreets.pave(w,[x,x+u*0.1,x+u*0.1+n*4.3,x+n*4.3],0.056,0xddd8c9,.asphalt,market:false)}
        // Jefferson Way: block paving before the green shed, tarmac before the white one.
        let g=P(722.6,964.6), gu=normalize(P(738.1,968.6)-g), gn=P(-gu.y,gu.x)
        lot(w,[g,g+gu*16,g+gu*16+gn*9,g+gn*9],0x98675a,.stone)
        cars(w,g+gu*2+gn*7.2,g+gu*13.6+gn*7.2,5,gn)
        let h=P(754.1,970.9), hu=normalize(P(770.3,974.6)-h), hn=P(-hu.y,hu.x)
        lot(w,[h-hu*2,h+hu*19,h+hu*19+hn*12,h-hu*2+hn*12],0x676969)
        cars(w,h+hu*1.5+hn*8.7,h+hu*17+hn*8.7,6,hn,skip:[2]);wall(w,[h-hu*1.5+hn*12,h+hu*19+hn*12],0.55,0x6d7276)
        let west=P(754.1,970.9), north=P(774.0,887.7), wn=normalize(north-west), wo=P(-hu.x,-hu.y)
        lot(w,[west,north,north+wo*5.2,west+wo*5.2],0x676969)
        cars(w,west+wn*4+wo*2.7,west+wn*78+wo*2.7,29,wo,skip:[3,8,9,13,19,24,28])
        // Blue-green roofs: a gravel strip and a brick wall.
        let t=P(776.1,988.0), tu=normalize(P(812.1,998.0)-t), tn=P(-tu.y,tu.x)
        lot(w,[t,t+tu*38,t+tu*38+tn*7.5,t+tn*7.5],0xd3c2a3,.stone)
        wall(w,[t-tu*2+tn*7.7,t+tu*36+tn*7.7,t+tu*41+tn*4.5],0.7,0x9d5740);cars(w,t+tu*27+tn*3.4,t+tu*33+tn*3.4,3,tn)
        lot(w,[P(779.4,976.4),P(805.2,983.6),P(810.3,965.3),P(784.2,958.6)],0x676969)
        cars(w,P(787,970),P(799,973.2),5,tn,skip:[1])
        // Works between Lupton Road and the bend.
        let m=P(848.6,1001.6), mu=normalize(P(884.6,1008.8)-m), mn=P(-mu.y,mu.x)
        lot(w,[m-mu*7,m+mu*39,m+mu*39+mn*8,m-mu*7+mn*8],0x676969)
        cars(w,m+mu*2+mn*3.2,m+mu*34+mn*3.2,13,mn,skip:[4,9])
        lot(w,[P(842.0,1000.2),P(848.6,1001.6),P(854.5,972.1),P(848.0,970.8)],0x676969);cars(w,P(845.6,996),P(848.0,984),5,-mu)
        for (p,q,count,skip) in [(P(891.2,1015.2),P(913.5,1025.0),9,Set([1,6])),(P(923.7,1026.3),P(949.4,1037.5),9,Set([0,1,4])),(P(955.0,1039.4),P(976.9,1048.8),8,Set([0,2,3]))] {
            let c=normalize(q-p), o=P(-c.y,c.x), long=distance(p,q)
            lot(w,[p-c*3,q+c*3,q+c*3+o*8.4,p-c*3+o*8.4],0x676969)
            cars(w,p+c*2+o*5.2,p+c*(long-1.5)+o*5.2,count,o,skip:skip)
        }
        let d=P(1029.9,1078.2), du=normalize(P(1082.2,1089.1)-P(1010.6,1056.0)), dn=P(-du.y,du.x)
        lot(w,[d-dn*9,d+du*50-dn*9,d+du*46-dn*1,d-dn*0],0x8a877e,.stone)
        // Blue trailer at the end of the works.
        let c=P(1060,1085.5);if w.survey.height(c) != 0 {
            let k=w.tile(c);k.offset=w.survey.height(c)
            let f=Front(k,c,du)
            f.box(0,0,10,2.5,1.05,3.75,0x2f6fae);for x in [-3.8,-2.7,3.6] {for z in [-0.95,0.95] {f.rod(f.pos(x,z-0.13,0.5),f.pos(x,z+0.13,0.5),0.48,0x1f2023,14)}}
            k.offset=0
        }
    }
    static func add(_ town:inout Town) {}
}
