import Cocoa
import Foundation
import simd

/// Christchurch, the community hospital, the BP garage with its shop, the
/// Baptist chapel and The Falcon. The street fronts follow photographs and the
/// roofs follow the lidar and an aerial view. notes/EastLandmarks.md says which
/// parts are seen and which are guesses.
enum EastLandmarks {
    static let church=220669272, hospital=98169245, wings=9800000000, canopy=331926941, shop=331926939, chapel=9300000003, falcon=1296056626
    static let white=0xeeeae0, ashlar=0xd9c9a4, dark=0x2b2c2f, glass=0x344451, slate=0x494850, red=0x9f4f37, orange=0xb06548, rubble=0xa98b65, cream=0xc9b27f
    static let mint=0xa9bcab, leaf=0x008c45

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case church:christchurch(w,b)
        case hospital:cottageHospital(w,b)
        case wings:clinics(w,b)
        case canopy:forecourt(w,b)
        case shop:garageShop(w,b)
        case chapel:baptists(w,b)
        case falcon:pub(w,b)
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// A front whose heights count from `floor`, a height on the town's datum.
    static func front(_ w:World,_ id:Int,_ a:P,_ b:P,_ floor:Double)->Shell {Shell(w,id,a,b,rise:floor-w.survey.height((a+b)/2))}
    /// Finish a front inside another one. They can share a batch, which holds one height.
    static func close(_ inner:Shell,_ outer:Shell) {inner.done();outer.m.offset=outer.base}
    static func middle(_ p:[P])->P {p.reduce(P.zero,+)/Double(p.count)}
    /// A band between two outlines of an arch, in short blocks of the given colours.
    static func ring(_ s:Shell,_ x:Double,_ half:Double,_ y:Double,_ rise:Double,_ from:Double,_ to:Double,_ z:Double,_ tints:[Int],pointed:Bool=false,_ n:Int=14) {
        func at(_ i:Int,_ o:Double)->V {
            let p=head(half+o,rise+o,Double(i)/Double(n),pointed)
            return s.f.pos(x+p.x,z,y+p.y)
        }
        for i in 0..<n {s.face([at(i,from),at(i+1,from),at(i+1,to),at(i,to)],tints[i%tints.count],s.out)}
    }
    /// A point on an arch head, from its left springing at 0 to its right at 1.
    static func head(_ half:Double,_ rise:Double,_ t:Double,_ pointed:Bool)->P {
        if pointed {
            let q=t*2-1, k=1-abs(q)
            return P((q<0 ? -1:1)*half*(1-k*k),rise*k)
        }
        return P(-half*cos(.pi*t),rise*sin(.pi*t))
    }
    static func fan(_ s:Shell,_ x:Double,_ half:Double,_ y:Double,_ rise:Double,_ z:Double,_ tint:Int,pointed:Bool=false,_ n:Int=14) {
        let c=s.f.pos(x,z,y), p=(0...n).map{(i:Int)->V in let q=head(half,rise,Double(i)/Double(n),pointed);return s.f.pos(x+q.x,z,y+q.y)}
        for i in 0..<n {s.face([c,p[i],p[i+1]],tint,s.out)}
    }
    /// A flat ring or, from a radius of nothing, a disc.
    static func disc(_ s:Shell,_ x:Double,_ y:Double,_ r0:Double,_ r1:Double,_ z:Double,_ tints:[Int],_ n:Int=16) {
        func at(_ i:Int,_ r:Double)->V {let a=Double(i)/Double(n)*2 * .pi;return s.f.pos(x+r*cos(a),z,y+r*sin(a))}
        for i in 0..<n {
            let p=r0>0 ? [at(i,r0),at(i+1,r0),at(i+1,r1),at(i,r1)]:[s.f.pos(x,z,y),at(i,r1),at(i+1,r1)]
            s.face(p,tints[i%tints.count],s.out)
        }
    }
    /// Sashes under a round or pointed head with its own glazing bars.
    static func arched(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ spring:Double,_ rise:Double,_ cols:Int,_ rows:Int,_ frame:Int=white,pointed:Bool=false,rays:Int=3,z:Double=0.02,head tint:Int=glass) {
        s.window(x,width,low,spring,cols,rows,frame,sill:dark,z:z)
        fan(s,x,width/2-0.03,spring,rise-0.03,z,tint,pointed:pointed)
        ring(s,x,width/2,spring,rise,-0.08,0.01,z+0.05,[frame],pointed:pointed)
        for i in 0..<rays {
            let q=head(width/2-0.06,rise-0.06,Double(i+1)/Double(rays+1),pointed)
            s.board(P(x,spring),P(x+q.x,spring+q.y),z+0.03,0.03,0.02,frame)
        }
    }
    /// Alternating long and short blocks up both sides of an opening.
    static func jambs(_ s:Shell,_ x:Double,_ half:Double,_ low:Double,_ high:Double,_ tint:Int,_ step:Double=0.225,_ short:Double=0.1,_ long:Double=0.2) {
        var y=low, i=0
        while y<high-0.03 {
            let k=i%2==0 ? long:short
            for d in [-1.0,1] {s.f.panel(x+d*(half+k/2),0.014,k,y,min(high,y+step),tint)}
            y+=step;i+=1
        }
    }
    /// A small gabled porch standing out from the wall, with its opening left to the caller.
    static func porch(_ s:Shell,_ x:Double,_ width:Double,_ out:Double,_ eave:Double,_ peak:Double,_ wall:Int,_ tile:Int,_ boards:Int) {
        s.f.box(x,out/2,width,out,-0.5,eave,wall)
        s.gable(x-width/2,x+width/2,eave,peak,0.05,tile,wall,boards:boards,z:out,over:0.14)
    }
    static func railing(_ w:World,_ s:Shell,_ x0:Double,_ x1:Double,_ z:Double,_ high:Double) {
        let n=max(1,Int((x1-x0)/0.24))
        for y in [0.12,high-0.18] {s.f.box((x0+x1)/2,z,x1-x0,0.03,y,y+0.035,dark)}
        for i in 0...n {
            let x=x0+(x1-x0)*Double(i)/Double(n)
            s.f.box(x,z,0.02,0.02,-0.1,high-0.06,dark)
            if i<n {ring(s,x+(x1-x0)/Double(n)/2,(x1-x0)/Double(n)/2,high-0.07,0.08,-0.01,0.015,z,[dark],5)}
        }
        w.barrier(s.f.point(x0,z),s.f.point(x1,z),0.05)
    }

    // MARK: Christchurch

    /// A gable of grey rubble with twin traceried windows below a rose, and a
    /// pale stone porch with canted corners. x runs from the southeast corner.
    static func christchurch(_ w:World,_ b:Building) {
        let q=b.points, floor=w.survey.height((q[2]+q[3])/2)+0.1, datum=w.survey.height(middle(q))-floor
        let s=front(w,b.id,q[0],q[5],floor), f=s.f, W=s.w, c=W/2, deep=distance(q[5],q[6]), E=7.86+datum, R=14.36+datum
        s.walls(E,deep,rubble,side:orange)
        s.gable(0,W,E,R,deep,slate,rubble,boards:ashlar,over:0)
        s.face([s.at(0,deep,E),s.at(W,deep,E),s.at(c,deep,R)],orange,-s.out)
        // Raised coping with kneelers, shoulders near the top and a thin finial.
        for d in [-1.0,1] {
            s.board(P(c+d*(c+0.12),E-0.05),P(c+d*1.35,R-1.1),0.06,0.3,0.42,ashlar)
            f.box(c+d*(c-0.05),0.0,0.62,0.44,E-0.5,E+0.12,ashlar)
            f.box(c+d*1.42,-0.12,0.42,0.4,R-1.3,R-0.45,ashlar)
            s.board(P(c+d*1.3,R-0.95),P(c,R+0.35),0.06,0.3,0.42,ashlar)
            s.quoins(d<0 ? 0:W,-0.5,E-0.5,ashlar,-d)
            f.panel(c+d*4.4,0.03,2.3,8.05,8.2,ashlar)
        }
        s.face([s.at(c-1.3,-0.03,R-1.25),s.at(c+1.3,-0.03,R-1.25),s.at(c,-0.03,R+0.2)],rubble,s.out)
        f.box(c,-0.12,0.44,0.44,R+0.15,R+0.75,ashlar);f.rod(f.pos(c,-0.12,R+0.7),f.pos(c,-0.12,R+1.5),0.13,ashlar,8);f.rod(f.pos(c,-0.12,R+1.45),f.pos(c,-0.12,R+2.15),0.06,ashlar,6)
        f.box(c,0.03,W,0.1,3.3,3.45,ashlar);f.box(c,0.05,W+0.04,0.12,-0.6,0.5,rubble)
        disc(s,c,R-1.35,0,0.32,0.04,[glass]);disc(s,c,R-1.35,0.32,0.5,0.045,[ashlar])
        // Twin windows inside one tall pointed arch.
        fan(s,c,2.62,8.3,3.1,0.012,ashlar,pointed:true);ring(s,c,2.62,8.3,3.1,0,0.28,0.05,[ashlar,0xc9b78e],pointed:true,20)
        jambs(s,c,2.52,5.2,8.3,ashlar,0.3,0.14,0.26)
        f.panel(c,0.012,5.1,5.05,8.3,ashlar)
        for d in [-1.0,1] {
            let x=c+d*1.29
            s.window(x,2.12,5.2,8.35,3,5,0xe8e2d2,sill:ashlar)
            fan(s,x,1.03,8.35,1.72,0.03,glass,pointed:true);ring(s,x,1.03,8.35,1.72,-0.07,0.08,0.09,[ashlar],pointed:true)
            for i in 0..<3 {ring(s,x+Double(i-1)*0.69,0.34,8.35,0.52,-0.07,0.02,0.07,[ashlar],pointed:true,8)}
            disc(s,x,9.27,0.24,0.35,0.07,[ashlar],12)
            for k in [-0.35,0.35] {f.box(x+k,0.07,0.09,0.1,5.2,8.4,ashlar)}
            f.panel(x,0.035,1.95,5.27,5.85,0xe8e2d2)
        }
        disc(s,c,10.95,0,1.02,0.07,[glass],20);disc(s,c,10.95,0.96,1.3,0.085,[ashlar,0xc9b78e],20)
        for i in 0..<6 {let a=Double(i) * .pi/3;disc(s,c+0.62*cos(a),10.95+0.62*sin(a),0.27,0.35,0.09,[ashlar],10)}
        // Low openings either side of the porch.
        arched(s,1.55,1.0,1.05,1.95,0.42,2,1,pointed:true,rays:1);ring(s,1.55,0.5,1.95,0.42,0.02,0.2,0.03,[ashlar],pointed:true);jambs(s,1.55,0.52,0.95,1.95,ashlar)
// The neighbour's mapped outline covers the small door on the right.

        // The porch, on its mapped plan but with canted corners.
        let l=dot(q[1]-q[0],s.u), r=dot(q[4]-q[0],s.u), z=dot(q[2]-q[0],s.n), h=3.35
        let line=[P(l,0),P(l,z-1.25),P(l+1.05,z),P(r-1.05,z),P(r,z-1.25),P(r,0)].map{f.point($0.x,$0.y)}
        let x=(l+r)/2, top=5.0, a0=f.pos(x,0,top), a1=f.pos(x,z,top), lead=0x3b4149, up=V(0,1,0)
        let e=line.map{v($0,h)}
        s.face([e[0],e[1],a1,a0],lead,up);s.face([e[1],e[2],a1],lead,up);s.face([e[3],e[4],a1],lead,up);s.face([e[4],e[5],a0,a1],lead,up)
        s.face([a0,a0+V(0,0.45,0),s.at(l-0.2,0,h+0.35),s.at(l,0,h)],rubble,s.out)
        for i in 0..<5 {
            let g=front(w,b.id,line[i],line[i+1],floor), m=g.w/2
            g.face([v(line[i],-0.5),v(line[i+1],-0.5),v(line[i+1],h),v(line[i],h)],ashlar,g.out)
            g.f.box(m,0.03,g.w+0.06,0.16,h-0.12,h+0.08,0xcdbb92);g.plinth(0.42,0xcdbb92);g.f.panel(m,0.012,g.w,2.05,2.15,0xcdbb92)
            if i==1 || i==3 {arched(g,m,0.86,0.12,2.15,0.46,1,2,rays:1);ring(g,m,0.43,2.15,0.46,0.02,0.2,0.03,[0xcdbb92])}
            if i==2 {
                // Blue glazed doors under a round fanlight, in a small gable.
                g.face([g.at(-0.05,-0.03,h),g.at(g.w+0.05,-0.03,h),g.at(m,-0.03,top+0.1)],ashlar,g.out)
                for d in [-1.0,1] {
                    g.board(P(m+d*(m+0.15),h-0.02),P(m,top+0.2),0.1,0.17,0.3,0xcdbb92)
                    g.f.panel(m+d*0.45,0.02,0.88,0.05,2.15,0x2a4b9b);g.light(g.f,w.residential.register(g.f,1.4,"street-kit/christchurch"),m+d*0.45,0.6,0.35,2.0,0.04,.hall)
                    g.window(m+d*1.23,0.32,0.95,2.0,1,1,white,sill:0xcdbb92)
                }
                fan(g,m,0.92,2.15,0.82,0.02,glass);ring(g,m,0.92,2.15,0.82,-0.08,0.02,0.05,[white]);ring(g,m,0.92,2.15,0.82,0.03,0.27,0.04,[0xcdbb92,ashlar],15)
                for d in [-0.3,0.3] {g.f.box(m+d,0.05,0.05,0.04,2.15,2.9,white)};g.f.box(m,0.05,1.84,0.06,2.12,2.2,white)
                disc(g,m,4.05,0.13,0.24,0.03,[0xcdbb92],12);g.f.box(m,0.35,2.1,0.7,-0.4,0.03,0x9a8f80)
            }
            close(g,s)
        }
        s.done()
    }

    // MARK: Baptist chapel

    static func baptists(_ w:World,_ b:Building) {
        let r=ParkStreet.ranges[3], a=ParkStreet.at(r.hi,r.front), c=ParkStreet.at(r.lo,r.front)
        let floor=w.survey.height((a+c)/2)+0.16, datum=w.survey.height(middle(b.points))-floor
        let s=front(w,b.id,a,c,floor), f=s.f, W=s.w, m=W/2, E=r.eave+0.15+datum, R=r.peak+datum, deep=r.back-r.front
        s.walls(E,deep,orange,side:red);s.gable(0,W,E,R,deep,slate,orange,boards:dark,over:0.12)
        s.face([s.at(0,deep,E),s.at(W,deep,E),s.at(m,deep,R)],red,-s.out)
        s.quoins(0,-0.3,E-0.2,cream,1);s.quoins(W,-0.3,E-0.2,cream,-1)
        // Stepped pale bricks under the verge.
        let k=(R-E)/m
        for d in [-1.0,1] {
            for i in 0..<17 {let x=m*(Double(i)+0.5)/17.5;f.box(m+d*x,0.03,0.12,0.07,R-k*x-0.44,R-k*x-0.27,cream)}
            s.board(P(m+d*(m+0.02),E-0.2),P(m,R-0.2),0.055,0.09,0.05,cream)
        }
        // Two tall round-headed windows and a round one between them.
        for x in [1.95,W-1.75] {
            arched(s,x,1.36,1.85,4.35,0.68,4,6,white,rays:5)
            f.box(x,0.05,1.36,0.08,3.05,3.17,white)
            ring(s,x,0.68,4.35,0.68,0.02,0.24,0.02,[cream,orange],17);jambs(s,x,0.7,1.85,4.35,cream,0.16,0.1,0.22)
        }
        disc(s,m,4.72,0,0.62,0.02,[glass],20);disc(s,m,4.72,0.58,0.68,0.05,[white],20);disc(s,m,4.72,0.68,0.94,0.02,[cream,orange],22)
        disc(s,m,4.72,0.2,0.23,0.05,[white],12)
        for i in 0..<8 {let a=Double(i) * .pi/4;s.board(P(m+0.22*cos(a),4.72+0.22*sin(a)),P(m+0.6*cos(a),4.72+0.6*sin(a)),0.045,0.03,0.02,white)}
        f.box(m,0.03,1.0,0.07,6.35,6.78,0xe3ddd0);f.panel(m,0.02,1.26,6.24,6.89,cream)
        f.sign("BAPTIST CHAPEL",0.82,0.12,0.075,6.65,0x4a4640,m,font:NSFont(name:"Georgia-Bold",size:18));f.sign("ERECTED",0.42,0.1,0.075,6.47,0x4a4640,m,font:NSFont(name:"Georgia-Bold",size:18))
        // Brick porch with a black boarded door in a round arch.
        porch(s,m,2.6,1.0,2.6,3.65,orange,dark,dark)
        let p=front(w,b.id,f.point(m-1.3,1.0),f.point(m+1.3,1.0),floor), x=p.w/2
        for d in [0.0,1] {p.quoins(d*p.w,-0.3,2.45,cream,1-2*d);p.f.box(d*p.w,0.05,0.34,0.2,2.4,2.62,ashlar)}
        p.f.panel(x,0.015,1.3,-0.1,1.62,0x202023);fan(p,x,0.65,1.62,0.65,0.015,0x202023)
        for i in 0..<9 {let t=(Double(i)+0.5)/9*2-1;p.f.panel(x+t*0.62,0.02,0.012,0,1.6+0.6*sqrt(max(0,1-t*t)),0x0f0f11)}
        ring(p,x,0.65,1.62,0.65,0,0.1,0.03,[dark]);ring(p,x,0.65,1.62,0.65,0.1,0.36,0.02,[cream,orange],19);jambs(p,x,0.72,0.1,1.62,cream,0.15,0.08,0.22)
        p.f.panel(x,0.03,0.07,1.15,1.62,0xb79a66);p.f.panel(x,0.03,0.05,1.75,1.98,glass);p.f.box(x,0.15,1.4,0.3,-0.4,0.02,0x9a5a42)
        w.barrier(p.f.point(0,-0.1),p.f.point(p.w,-0.1),0.1);close(p,s)
        railing(w,s,0,m-1.35,1.05,0.95)
        s.pipe(0.12,-0.1,E-0.2);s.done()
    }

    // MARK: Community hospital

    /// The frame shared by the old house and the low wings: x runs west along
    /// the front from its northeast corner and d runs back from East Street.
    static func grounds(_ w:World)->(a:P,u:P,back:P,floor:Double) {
        let a=P(618.12,284.94), u=normalize(P(577.32,287.77)-a)
        return (a,u,P(u.y,-u.x),w.survey.height(a+u*10)+0.1)
    }
    static func cottageHospital(_ w:World,_ b:Building) {
        let g=grounds(w), stone=0xc9994f, trim=0xd6c49c, brick=0xa45a3d, W=21.0, l=7.2, r=14.8, c=11.0, deep=9.5
        let datum=w.survey.height(middle(b.points))-g.floor, E=5.7+datum, R=8.35+datum, T=8.95+datum, z=0.35
        let s=front(w,b.id,g.a,g.a+g.u*W,g.floor), f=s.f
        s.walls(E,deep,stone,side:brick)
        s.roof(E,R,deep,slate,brick,over:0.32);s.gable(l,r,E,T,16.35,slate,stone,boards:dark,z:z,over:0.34)
        f.box(c,z/2,r-l,z,-0.7,E,stone);f.box(c,-13,r-l,6.7,-0.7,E,brick)
        s.face([s.at(l,16.35,E),s.at(r,16.35,E),s.at(c,16.35,T)],brick,-s.out)
        f.box(3.5,-12.6,7.2,6.4,-0.7,3.0,brick);f.box(3.5,-12.6,7.4,6.6,3.0,3.15,0xa89a88);f.box(16.4,-13,3.2,7,-0.7,3.0,brick);f.box(16.4,-13,3.4,7.2,3.0,3.15,0x74767a)
        // Pale bargeboards on the brick end towards the drive.
        for (x,n) in [(-0.06,-1.0)] {
            for (p,q) in [(V(x,-0.32,E-0.1),V(x,deep/2,R)),(V(x,deep+0.1,E),V(x,deep/2,R))] {
                let i=s.at(p.x+n*0.06,p.y,p.z), j=s.at(q.x+n*0.06,q.y,q.z)
                s.face([i,j,j-V(0,0.26,0),i-V(0,0.26,0)],white,v(s.u*n,0))
            }
        }
        // Course, plinth, corner stones and pipes.
        for (x0,x1,k) in [(0.0,l,0.0),(l,r,z),(r,W,0.0)] {
            f.box((x0+x1)/2,k+0.03,x1-x0,0.07,3.02,3.14,trim);f.box((x0+x1)/2,k+0.04,x1-x0,0.09,-0.7,0.42,trim)
        }
        s.quoins(0,0.4,E-0.2,trim,1);s.quoins(W,0.4,E-0.2,trim,-1)
        for (x,k) in [(0.5,0.1),(l-0.12,0.1),(r+0.12,0.1),(W-0.2,0.1)] {s.pipe(x,-0.2,E-0.25,z:k)}
        func pair(_ x:Double,_ low:Double,_ high:Double,_ k:Double=0) {
            f.box(x,k+0.02,1.82,0.05,low-0.12,high+0.24,trim)
            for d in [-0.42,0.42] {s.window(x+d,0.6,low,high,1,2,white,sill:trim,z:k+0.05)}
            f.box(x,k+0.07,1.95,0.14,low-0.17,low-0.05,trim);f.box(x,k+0.05,1.9,0.12,high+0.2,high+0.3,trim)
        }
        for x in [2.2,5.7] {pair(x,3.55,4.95)};pair(5.7,0.95,2.35)
        for x in [9.2,12.75] {pair(x,3.5,4.85,z)};pair(18.0,3.55,4.9);pair(18.0,0.95,2.3)
        s.bay(2.2,2.7,0.85,0.95,2.6,trim,3,2,cap:slate,skirt:0.95,cant:0.55)
        // The gable's bay stands on the wall that comes forward.
        let y=front(w,b.id,f.point(l,z),f.point(r,z),g.floor)
        y.bay(2.05,2.5,0.75,0.95,2.6,trim,3,2,cap:slate,skirt:0.95,cant:0.55)
        // Date stone, then the porch with its pale door.
        y.f.box(c-l,0.03,1.75,0.09,6.45,7.15,trim);y.f.box(c-l,0.045,1.45,0.09,6.58,7.02,0xb98f5c);y.f.box(c-l,0.07,1.95,0.16,7.15,7.27,trim)
        let px=5.75
        porch(y,px,1.85,1.15,2.3,3.15,stone,slate,dark)
        y.f.panel(px,1.165,1.15,-0.1,2.2,trim);y.f.panel(px,1.17,0.98,0,2.12,0xc9ccd0);y.f.panel(px,1.18,0.012,0,2.12,0x8d9194)
        disc(y,px,2.62,0,0.12,1.18,[0xf0ece0],10)
        close(y,s)
        s.chimney(0.7,deep/2,R-0.6,R+1.0,1);s.chimney(l+0.1,3.7,R-1.4,R+0.75,0,width:1.3,brick:0x7a4634)
        // Windows on the brick end, seen from the drive.
        let e=front(w,b.id,s.f.point(0,-deep),g.a,g.floor)
        for x in [3.4,6.6] {e.window(x,0.7,3.5,4.95,1,2,white,head:.trim,trim:trim,sill:trim)}
        e.window(6.6,0.6,0.95,2.35,1,2,white,head:.trim,trim:trim,sill:trim);e.done()
        s.done()
    }
    /// The single-storey wings behind and west of the old house.
    static func clinics(_ w:World,_ b:Building) {
        let g=grounds(w), brick=0xa9624b, tile=0x774736, E=2.95
        func p(_ x:Double,_ d:Double)->P {g.a+g.u*x+g.back*d}
        func block(_ x0:Double,_ x1:Double,_ d0:Double,_ d1:Double,_ top:Double) {
            let l=[p(x0,d0),p(x1,d0),p(x1,d1),p(x0,d1)], s=front(w,b.id,l[0],l[1],g.floor)
            for (q,r) in zip(l,l.dropFirst()+[l[0]]) {
                s.face([v(q,-0.8),v(r,-0.8),v(r,E),v(q,E)],brick,v(P(-(r-q).y,(r-q).x),0))
            }
            GreyhoundLane.skirt(s,l,min(x1-x0,d1-d0)/2-0.15,s.base+E,s.base+top,tile);s.done()
            for (q,r) in zip(l,l.dropFirst()+[l[0]]).dropFirst() where distance(q,r)>5 {
                let f=front(w,b.id,q,r,g.floor), n=max(1,Int(f.w/4.2))
                for i in 0..<n {f.window(f.w*(Double(i)+0.5)/Double(n),1.5,1.0,2.2,2,1,white,sill:0x8f4f37)}
                f.done()
            }
        }
        block(31.6,35.6,1.2,12.6,4.3);block(17.0,40.4,12.6,18.0,4.5);block(31.4,40.2,18.0,41.2,4.4);block(15.2,29.8,18.0,41.2,4.9)
        // The entrance: glass under a flat dark roof with blue signs.
        let s=front(w,b.id,p(23.4,1.2),p(31.6,1.2),g.floor), f=s.f
        s.walls(2.7,11.4,brick);f.box(s.w/2,-5.2,s.w+0.3,13.2,2.7,3.2,dark);f.box(s.w/2,1.42,s.w+0.32,0.05,2.74,3.16,0x2b62a8)
        GreyhoundLane.glass(s,0.4,s.w-2.4,0.1,2.5,4,dark,.reception);s.window(s.w-1.2,1.3,1.0,2.3,2,1,white,sill:0x8f4f37)
        f.sign("Thame Community Hospital",s.w*0.7,0.24,1.46,2.95,0xffffff,s.w/2,font:NSFont(name:"HelveticaNeue",size:18))
        for x in [0.1,s.w-0.1] {f.rod(f.pos(x,1.2,-0.2),f.pos(x,1.2,2.7),0.06,dark,8)}
        s.done()
        // A brick wall with a gate closes the passage beside the old house.
        let k=front(w,b.id,p(21.0,0.6),p(23.4,0.6),g.floor)
        k.f.box(k.w/2,0,k.w,0.22,-0.5,1.95,brick);k.f.panel(k.w/2,0.13,1.0,0.02,1.85,0x6a4a34);k.done()
    }

    // MARK: BP

    /// x runs southeast along Park Street and d runs back to the shop.
    static func forecourt(_ w:World,_ b:Building) {
        // Cars pass under the canopy, so only its islands stand in the way.
        for k in Array(w.grid.keys) {w.grid[k]?.removeAll{$0.id==canopy}}
        let q=b.points, s=front(w,b.id,q[1],q[2],w.survey.height(middle(q))+0.05), f=s.f, W=s.w, D=distance(q[0],q[1]), low=4.55, top=5.4
        // A deep green fascia round a pale ribbed deck on posts.
        f.box(W/2,-D/2,W,D,low,top,0xe6e8e8)
        for i in 1..<4 {f.box(W*Double(i)/4,-D/2,0.12,D-0.3,top,top+0.05,i==2 ? 0xf4f4f0:0x9aa0a2)}
        let rim=[(q[1],q[2]),(q[2],q[3]),(q[3],q[0]),(q[0],q[1])]
        for (a,c) in rim {
            let g=front(w,b.id,a,c,s.base), m=g.w/2
            g.f.box(m,0.03,g.w+0.12,0.12,low-0.03,top+0.08,leaf);g.f.panel(m,0.095,g.w+0.1,low+0.02,low+0.14,0xf2d21f);g.f.panel(m,0.095,g.w+0.1,top-0.05,top+0.05,0x7fbf3a)
            g.f.sign("bp",1.0,0.5,0.1,(low+top)/2+0.06,0xffffff,g.w-1.3,font:NSFont(name:"HelveticaNeue",size:18));close(g,s)
        }
        for x in stride(from:2.4,to:W,by:4.7) {for d in stride(from:2.7,to:D,by:5.4) {f.box(x,-d,0.7,0.7,low-0.04,low+0.01,0xfffbe8)}}
        // Four islands, each with a post, two pumps and bollards.
        for x in [4.9,14.1] {for d in [4.4,11.6] {
            f.box(x,-d,4.8,1.15,-0.3,0.14,0xb9b6ac);f.box(x,-d,0.36,0.36,0.1,low,0xf0f0ec);f.box(x,-d,0.42,0.42,0.14,1.1,leaf)
            for k in [-1.35,1.35] {
                f.box(x+k,-d,1.0,0.52,0.14,1.75,0xf0f0ec);f.box(x+k,-d,1.04,0.56,0.14,0.42,0x3a3f45);f.box(x+k,-d,1.04,0.56,1.62,1.95,leaf)
                f.box(x+k,-d,0.66,0.55,1.12,1.5,0x1c2024)
                for t in [-0.4,0.4] {for n in 0..<3 {f.box(x+k-0.3+Double(n)*0.3,-d+t*0.72,0.12,0.09,0.72,1.05,[0x1c1d20,0x2f8a45,0xd8b21f][n])}}
            }
            for k in [-2.2,2.2] {f.rod(f.pos(x+k,-d,0.1),f.pos(x+k,-d,1.0),0.07,0xe2c23a,8)}
            w.barrier(f.point(x-2.3,-d),f.point(x+2.3,-d),0.45)
        }}
        s.done()
    }
    static func garageShop(_ w:World,_ b:Building) {
        let q=b.points, base=w.survey.height(middle(q)), top=3.75, pale=0xe9eaea
        let s=front(w,b.id,q[1],q[3],base+0.08), f=s.f, W=s.w
        let line=GreyhoundLane.sides(q)
        for (a,c) in line {
            let n=v(P(-(c-a).y,(c-a).x),0)
            s.face([v(a,-0.8),v(c,-0.8),v(c,top),v(a,top)],pale,n)
            let g=normalize(c-a), o=P(-g.y,g.x), k=Front(s.m,(a+c)/2,c-a)
            k.box(0,0.02,distance(a,c)+0.1,0.12,top-0.12,top+0.06,0x3a3f45);k.panel(0,0.02,distance(a,c),-0.8,0.3,0x6d7276);_=o
        }
        GreyhoundLane.fill(s,line.map(\.0),top-0.15,0xe4e1d8)
        for (x,d) in [(8.0,5.0),(14.5,6.5)] {f.box(x,-d,1.9,1.3,top-0.2,top+0.75,0xb8bdbe)}
        // Glazed front under a dark fascia.
        f.box(W/2,0.12,W-0.6,0.24,2.65,3.45,0x1d2321);f.box(W/2,0.02,W-1.2,0.06,-0.4,2.65,0x3a3f45)
        GreyhoundLane.glass(s,0.9,8.7,0.25,2.6,5,0x3a3f45,.reception,z:0.06);GreyhoundLane.glass(s,11.6,W-0.9,0.25,2.6,5,0x3a3f45,.reception,z:0.06)
        GreyhoundLane.glass(s,8.9,11.4,0.05,2.6,2,0xb8bdbe,.reception,z:0.08)
        let sans=NSFont(name:"HelveticaNeue",size:18)
        f.sign("M&S SIMPLY FOOD",4.6,0.42,0.25,3.05,0xffffff,W/2,font:sans);f.sign("wild bean cafe",2.3,0.3,0.25,3.05,0x9fd04a,W-2.6,font:sans)
        s.done()
        // The dark green sign that faces Victoria Mead.
        let g=front(w,b.id,q[0],q[1],base+0.08), x=g.w-3.2
        g.f.box(x,0.04,2.9,0.08,1.35,3.5,0x23402f)
        g.f.sign("M&S",2.0,0.62,0.09,3.0,0x9fd04a,x,font:sans);g.f.sign("SIMPLY",2.1,0.42,0.09,2.35,0xffffff,x,font:sans);g.f.sign("FOOD",1.5,0.42,0.09,1.8,0xffffff,x,font:sans)
        g.done()
    }

    // MARK: The Falcon

    /// x runs north from the south corner of the front. The brewery's recent
    /// photograph gives the pale green paint. An older one shows both ends.
    static func pub(_ w:World,_ b:Building) {
        let a=b.points[4], u=normalize(b.points[5]-a), n=P(-u.y,u.x), floor=w.survey.height(a+u*9)+0.12
        func p(_ x:Double,_ z:Double)->P {a+u*x+n*z}
        let brick=orange, stone=0xd0bd8e, E=4.75, R=7.2, set=2.2, deep=8.9
        /// Round-headed window in a stone surround that breaks the eaves, under a curved lead hood.
        func eyebrow(_ s:Shell,_ x:Double) {
            let y=4.55, half=0.62, rise=0.66
            s.f.box(x,0.02,2.0,0.06,2.75,y,stone);fan(s,x,1.0,y,1.02,0.045,stone)
            arched(s,x,1.24,3.0,y,rise,4,2,white,rays:0,z:0.05,head:white);ring(s,x,half,y,rise,0.03,0.36,0.06,[stone,0xbfa878],11)
            for d in [-1.0,1] {s.board(P(x+d*0.5,y+0.1),P(x+d*0.02,y+0.55),0.1,0.06,0.02,mint);s.f.box(x+d*1.05,0.1,0.36,0.3,y-0.4,y-0.05,stone)}
            s.f.box(x,0.12,1.6,0.24,2.86,3.0,dark)
            func at(_ i:Int,_ o:Double,_ z:Double)->V {let q=head(1.08+o,1.1+o,Double(i)/12,false);return s.f.pos(x+q.x,z,y+q.y)}
            for i in 0..<12 {
                let m=head(1,1,(Double(i)+0.5)/12,false), away=V(s.u.x*m.x,m.y,s.u.y*m.x)
                s.face([at(i,0,0.36),at(i+1,0,0.36),at(i+1,0,-2.6),at(i,0,-2.6)],0x4a5058,away)
                s.face([at(i,-0.08,0.36),at(i+1,-0.08,0.36),at(i+1,-0.08,0),at(i,-0.08,0)],mint,-away)
                s.face([at(i,-0.12,0.37),at(i+1,-0.12,0.37),at(i+1,0.04,0.37),at(i,0.04,0.37)],mint,s.out)
            }
        }
        /// White band with small brackets under the eaves.
        func frieze(_ s:Shell,_ x0:Double,_ x1:Double) {
            s.f.box((x0+x1)/2,0.02,x1-x0,0.05,E-0.42,E-0.08,white);s.f.box((x0+x1)/2,0.03,x1-x0,0.08,E-0.52,E-0.42,stone)
            for i in 0..<max(1,Int((x1-x0)/0.6)) {s.f.box(x0+0.3+Double(i)*0.6,0.09,0.1,0.18,E-0.42,E-0.1,mint)}
        }

        // South: an open porch under a white gable that carries the name.
        let g=front(w,b.id,p(0,0),p(3.9,0),floor)
        g.f.box(1.95,-(2.4+deep)/2,3.8,deep-2.4,-0.5,2.5,brick);g.gable(0.05,3.85,2.5,4.7,deep,slate,white,boards:dark,over:0.25)
        g.f.box(1.95,-0.05,3.9,0.14,2.36,2.56,white);g.f.box(1.95,-1.2,3.8,2.4,2.42,2.48,white)
        for x in [0.15,3.75] {g.f.box(x,-0.08,0.15,0.15,-0.3,2.4,white)}
        let i=front(w,b.id,p(0.05,-2.4),p(3.85,-2.4),floor)
        i.door(1.2,0.95,2.1,0x33463f,white,glazed:0.9,light:false,room:.restaurant);i.window(2.75,1.0,0.9,2.05,3,2,white,display:.restaurant);close(i,g)
        g.face([g.at(0.05,deep,2.5),g.at(3.85,deep,2.5),g.at(1.95,deep,4.7)],brick,-g.out)
        g.f.sign("THE",0.75,0.3,0.03,3.62,0x3a3d40,1.95,font:NSFont(name:"Georgia-Bold",size:18));g.f.sign("FALCON",1.7,0.34,0.03,3.12,0x3a3d40,1.95,font:NSFont(name:"Georgia-Bold",size:18))
        g.done()

        // Middle: a window bay, a trellised wall and the turret.
        let s=front(w,b.id,p(3.9,0),p(12.0,0),floor), f=s.f
        s.walls(E,deep,brick);s.roof(E,R,deep,slate,brick,over:0.28,ridge:0.52);frieze(s,0,0.6);frieze(s,2.7,4.2);s.plinth(0.3,dark)
        eyebrow(s,1.65);s.quoins(0,0.3,E-0.6,stone,1)
        f.box(1.65,0.2,2.3,0.4,0.55,2.3,white);s.window(1.65,1.35,0.75,2.15,3,2,mint,z:0.42,display:.restaurant)
        for d in [-0.92,0.92] {s.window(1.65+d,0.42,0.75,2.15,1,2,mint,z:0.42,display:.restaurant)}
        f.box(1.65,0.25,2.5,0.55,2.3,2.48,mint)
        for y in stride(from:0.45,through:2.55,by:0.3) {f.box(3.45,0.06,1.4,0.03,y,y+0.035,dark)}
        for x in stride(from:2.75,through:4.15,by:0.28) {f.box(x,0.06,0.035,0.03,0.45,2.58,dark)}
        s.pipe(2.68,0,E-0.4)
        let t0=4.35, t1=8.05, z=1.05, cant=0.85, tc=(t0+t1)/2, line=[P(t0,0),P(t0+cant,z),P(t1-cant,z),P(t1,0)].map{f.point($0.x,$0.y)}
        for k in 0..<3 {
            let h=front(w,b.id,line[k],line[k+1],floor), m=h.w/2
            h.face([v(line[k],-0.5),v(line[k+1],-0.5),v(line[k+1],E+0.12),v(line[k],E+0.12)],brick,h.out);h.plinth(0.3,dark)
            h.f.box(m,0.05,h.w+0.08,0.14,2.72,2.86,0x8f4f37);h.f.box(m,0.08,h.w+0.14,0.2,E,E+0.14,dark);h.f.box(m,0.03,h.w,0.08,0.62,0.72,dark)
            if k==1 {for d in [-0.5,0.5] {
                h.window(m+d,0.72,3.0,4.45,2,2,white,sill:dark);h.window(m+d,0.72,0.75,2.05,3,2,white,sill:dark,display:.restaurant)
                h.f.panel(m+d,0.02,0.72,2.05,2.6,white)
            }} else {
                arched(h,m,0.66,3.0,4.05,0.33,1,2,white,rays:0);ring(h,m,0.33,4.05,0.33,0.02,0.24,0.02,[0x8f4f37,0xa65440],9)
                h.window(m,0.68,0.75,2.35,2,2,white,sill:dark,display:.restaurant)
            }
            close(h,s)
        }
        // The turret's white upper storey and its own steep roof.
        f.box(tc,z/2-1.4,2.5,z+2.8,E+0.1,6.0,white)
        s.face([f.pos(t0,0,E+0.14),f.pos(t0+cant,z,E+0.14),f.pos(t1-cant,z,E+0.14),f.pos(t1,0,E+0.14)],0x6d7276,V(0,1,0))
        s.gable(tc-1.25,tc+1.25,6.0,8.0,deep*0.52,slate,white,boards:mint,z:z,over:0.35)
        for d in [-1.0,1] {s.board(P(tc+d*1.05,6.3),P(tc+d*0.45,6.95),z+0.36,0.07,0.04,mint)};f.box(tc,z+0.34,0.9,0.05,6.95,7.03,mint)
        f.sign("The",0.6,0.3,z+0.03,6.55,0x2f3a3c,tc,font:NSFont(name:"Georgia-Bold",size:18));f.sign("Falcon",1.5,0.42,z+0.03,6.12,0x2f3a3c,tc,font:NSFont(name:"Georgia-Bold",size:18))
        s.chimney(3.6,deep*0.52,R-0.5,R+1.5,2,width:1.15,brick:0x964633);s.chimney(6.9,deep*0.6,R-0.5,R+1.6,2,width:1.3,brick:0x964633)
        s.done()

        // North: the bar, set back, with a wide stone arch and a flat porch.
        let r=front(w,b.id,p(12.0,-set),p(16.6,-set),floor), B=deep-set
        r.walls(E,B,brick);r.roof(E,R-0.25,B,slate,brick,over:0.28,ridge:0.42);frieze(r,0,1.6);frieze(r,3.9,4.6);r.plinth(0.3,dark);r.quoins(r.w,0.3,E-0.6,stone,-1)
        eyebrow(r,2.75)
        let wx=2.85
        for (d,wide) in [(-0.92,0.6),(0.0,1.15),(0.92,0.6)] {r.window(wx+d,wide,0.85,2.0,d==0 ? 4:2,2,white,sill:dark,z:0.03,display:.restaurant)}
        fan(r,wx,1.24,2.0,0.42,0.03,white);ring(r,wx,1.24,2.0,0.42,0.02,0.34,0.04,[stone,0xbfa878],13);jambs(r,wx,1.26,0.75,2.0,stone,0.3,0.16,0.34)
        r.f.panel(0.7,0.02,1.1,0,2.15,dark);r.door(0.75,0.9,2.1,0x33463f,white,glazed:1.0,light:false,room:.restaurant)
        r.f.box(0.72,0.75,1.6,1.5,2.35,2.62,mint);for x in [0.02,1.42] {r.f.box(x,1.4,0.13,0.13,-0.2,2.35,mint)}
        r.f.box(0.95,0.03,1.0,0.05,3.05,3.75,0xe9e2c9);r.f.sign("HOOK NORTON ALES",0.86,0.13,0.06,3.55,0x7a2430,0.95,font:NSFont(name:"Georgia-Bold",size:18))
        r.chimney(r.w-0.55,B*0.42,R-1.0,R+2.0,1,width:0.9,brick:0x964633);r.done()

        // Garage doors with the painted falcon, up to the next terrace.
        let e=front(w,b.id,p(16.6,-set),b.points[7],floor), G=2.75
        e.walls(G,5.4,brick);e.roof(G,4.7,5.4,slate,brick,over:0.2);e.f.box(e.w/2,0.03,e.w-0.1,0.08,-0.4,G-0.1,mint)
        for x in stride(from:0.7,to:e.w-0.4,by:0.16) {e.f.panel(x,0.075,0.012,0.03,2.3,0x8ea392)}
        for x in [0.55,e.w/2,e.w-0.45] {e.f.box(x,0.08,0.05,0.04,0,2.35,dark)};e.f.box(e.w/2+0.05,0.08,e.w-1,0.04,2.32,2.38,dark)
        let bx=e.w/2-0.75, bird=[[P(-0.12,0),P(0.12,-0.2),P(0.34,0.02),P(0.05,0.2)],[P(0.05,0.18),P(-0.12,0.05),P(-0.48,0.42),P(-0.3,0.5)],[P(0.08,0.15),P(0.2,0.05),P(0.5,0.62),P(0.28,0.55)],[P(-0.1,0.02),P(0.02,-0.12),P(-0.2,-0.42),P(-0.32,-0.3)],[P(0.26,0.12),P(0.32,-0.02),P(0.52,0.02)]]
        for q in bird {e.face(q.map{e.f.pos(bx+$0.x,0.085,1.45+$0.y)},0x17181a,e.out)}
        e.done()
        furniture(w,b,p,floor,n)
    }
    /// Gravel terrace with tables, sleeper planters and the hanging sign.
    static func furniture(_ w:World,_ b:Building,_ p:(Double,Double)->P,_ floor:Double,_ n:P) {
        func ground(_ q:P)->Double {w.survey.height(q)+0.07}
        for (x,z) in [(7.25,0.75),(14.6,-0.35)] {
            let c=p(x,z), s=front(w,b.id,c,p(x+1,z),ground(c)), f=s.f, wood=0x6b4632
            f.box(0,0,1.7,0.75,0.7,0.76,wood);for d in [-0.68,0.68] {f.box(0,d,1.7,0.26,0.42,0.47,wood)}
            for x in [-0.6,0.6] {f.box(x,0,0.08,1.5,0.34,0.42,wood);for d in [-1.0,1] {f.rod(f.pos(x,d*0.62,0),f.pos(x,d*0.18,0.7),0.045,wood,4)}}
            f.rod(f.pos(0,0,0),f.pos(0,0,2.45),0.025,0xe8e6e0,6)
            for i in 0..<8 {
                let a=Double(i) * .pi/4, k=a + .pi/4, q=f.pos(cos(a)*1.25,sin(a)*1.25,2.0), r=f.pos(cos(k)*1.25,sin(k)*1.25,2.0), t=f.pos(0,0,2.5), c=i%2==0 ? 0x6a1f3a:0xe8c02e
                s.face([q,r,t],c,V(0,1,0));s.face([q,r,t].map{$0-V(0,0.015,0)},c,V(0,-1,0));s.face([q,r,r-V(0,0.17,0),q-V(0,0.17,0)],c,(q+r)/2-f.pos(0,0,2.0))
            }
            s.done();w.barrier(p(x-0.6,z),p(x+0.6,z),0.5)
        }
        for (x0,x1,z) in [(4.2,8.0,1.75),(12.6,16.0,1.0)] {
            let q=p(x0,z), r=p(x1,z), s=front(w,b.id,q,r,ground((q+r)/2)), m=s.w/2
            s.f.box(m,0,s.w,0.42,-0.3,0.5,0x7a5236);s.f.box(m,0,s.w+0.04,0.46,0.5,0.55,0x8a6040);s.f.panel(m,0.215,s.w,0.22,0.24,0x4a3020)
            for i in 0..<Int(s.w/0.95) {
                let x=0.5+Double(i)*0.95, h=0.75+Double((i*7)%4)*0.09
                for (lo,hi,rad) in [(0.5,0.5+h*0.6,0.2),(0.5+h*0.35,0.5+h,0.13)] {for k in 0..<6 {
                    let a=Double(k) * .pi/3, c=a + .pi/3
                    s.face([s.f.pos(x+cos(a)*rad,sin(a)*rad,lo),s.f.pos(x+cos(c)*rad,sin(c)*rad,lo),s.f.pos(x,0,hi)],k%2==0 ? 0x3d5a2c:0x4c6b35,v(s.u*cos(a+0.5)+n*sin(a+0.5),0.3))
                }}
            }
            s.done();w.barrier(q,r,0.1)
        }
        let q=p(-0.4,1.1), s=front(w,b.id,q,p(-0.4,2.1),ground(q)), f=s.f
        f.rod(f.pos(0,0,-0.2),f.pos(0,0,3.3),0.075,white,8);f.box(0,0,0.95,0.08,3.3,4.4,0x23304a)
        for d in [-1.0,1] {
            let g=Front(s.m,q,s.u*d);g.panel(0,0.045,0.82,3.38,4.32,0x31507a);g.sign("THE FALCON",0.74,0.14,0.055,4.18,0xf0ece0,font:NSFont(name:"Georgia-Bold",size:18))
            for t in [[P(-0.3,3.95),P(0,3.7),P(0.05,3.85)],[P(0,3.7),P(0.32,4.0),P(0.05,3.88)],[P(-0.05,3.85),P(0.08,3.85),P(0.02,3.5)]] {s.face(t.map{g.pos($0.x,0.05,$0.y)},0xd9c9a4,v(g.n,0))}
        }
        s.done();w.barrier(q,q+n*0.05,0.1)
    }

    // MARK: Ground

    static func ground(_ w:World) {
        func lot(_ q:[P],_ tint:Int,_ kind:SurfaceKind = .asphalt) {LocalStreets.pave(w,q,0.05,tint,kind,market:false)}
        lot([P(537.6,503.2),P(553.6,487.9),P(572.3,507.2),P(556.6,522.6)],0x67696a)
        lot([P(568.0,502.9),P(577.9,489.0),P(584.2,498.6),P(565.6,517.6)],0x67696a)
        lot([P(572.3,507.2),P(565.6,517.6),P(560.5,525.0),P(556.6,522.6)],0x67696a)
        WenmanRoad.cars(w,P(577.2,493.8),P(581.4,498.4),2,P(0.7,-0.7))
        let t=P(551.3,511.6), g=w.survey.height(t)+0.05, s=front(w,canopy,t,t+P(0.72,-0.69),g), f=s.f      // Faces traffic from the northwest.
        let r=Front(s.m,t,P(0.695,0.719))
        r.box(0,0,6.4,1.3,-0.4,0.75,0xe4e4df);r.box(0,0,6.1,1.0,0.75,1.0,0x4c6b35)
        f.box(0,0,1.7,0.42,0.7,5.6,0xc9cdce);f.box(0,0,1.74,0.46,4.2,5.65,leaf)
        for d in [-1.0,1] {
            let g=Front(s.m,t,f.u*d);g.sign("bp",1.0,0.6,0.25,4.95,0xf2e14a,font:NSFont(name:"HelveticaNeue",size:18))
            for i in 0..<3 {g.panel(0,0.22,1.4,1.5+Double(i)*0.62,2.0+Double(i)*0.62,0x1c2a22)}
            g.panel(0,0.22,1.4,3.45,4.05,0x23402f);g.sign("M&S FOOD",1.2,0.24,0.23,3.75,0xffffff,font:NSFont(name:"HelveticaNeue",size:18))
        }
        s.done();w.barrier(r.point(-3.1,0),r.point(3.1,0),0.6)

        // The hospital's drive and the spaces behind its hedge.
        let h=grounds(w)
        func p(_ x:Double,_ d:Double)->P {h.a+h.u*x+h.back*d}
        lot([p(-3.4,-9.0),p(22.6,-9.0),p(22.6,0.1),p(-3.4,0.1)],0x67696a);lot([p(-3.4,0),p(-0.05,0),p(-0.05,16),p(-3.4,16)],0x67696a)
        lot([p(22.6,-9.0),p(35.6,-9.0),p(35.6,1.2),p(22.6,1.2)],0x67696a)
        lot([p(-3.4,-13.4),p(2.2,-13.4),p(2.2,-9),p(-3.4,-9)],0x67696a)
        for i in 0...6 {lot([p(4.9+Double(i)*2.5,-8.6),p(5.0+Double(i)*2.5,-8.6),p(5.0+Double(i)*2.5,-4.2),p(4.9+Double(i)*2.5,-4.2)],0xddd8c9)}
        WenmanRoad.cars(w,p(6.2,-6.4),p(18.7,-6.4),6,h.back,skip:[1,3,4])

        // The church's paved front, the pub's terrace and its yard.
        let c=P(181.51,196.6), cu=normalize(P(170.53,190.81)-c), cn=P(-cu.y,cu.x)
        lot([c-cu*0.6,c+cu*13.2,c+cu*13.2+cn*11.8,c-cu*0.6+cn*11.8],0x8a877e,.stone)
        let a=P(573.54,595.68), u=normalize(P(569.72,583.72)-a), n=P(-u.y,u.x)
        lot([a+u*3.9,a+u*12.5,a+u*12.5+n*2.2,a+u*3.9+n*2.2],0xe3dfd2,.stone);lot([a+u*12.5-n*2.2,a+u*16.6-n*2.2,a+u*16.6+n*1.4,a+u*12.5+n*1.4],0xe3dfd2,.stone)
        lot([a-u*0.4-n*2.4,a+u*3.9-n*2.4,a+u*3.9+n*3.4,a-u*0.4+n*3.4],0x67696a);lot([a+u*16.6-n*2.2,a+u*20.8-n*2.2,a+u*20.8+n*3.4,a+u*16.6+n*3.4],0x67696a)
    }
}
