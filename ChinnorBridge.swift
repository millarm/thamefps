import Foundation
import simd

/// The buildings beside the Chinnor Road bridge: the two blocks of flats at
/// Phoenix Court and the overgrown outbuildings on the bank below the road.
/// The south fronts and the outbuildings' lane side follow estate agents'
/// photographs. The north fronts follow the Mac game's own viewed notes.
enum ChinnorBridge {
    static let red=0xa65a3f, tile=0x554847, sill=0xcdc09f, arch=0xb9ad90, white=0xeeeae0, lead=0x6d7276
    static let corner=766648310, long=766648457, stores=9000000980
    static let ids:Set<Int>=[corner,long,stores]

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case corner:cornerBlock(w)
        case long:longBlock(w)
        case stores:outbuildings(w)
        default:return false
        }
        return true
    }
    /// The game's own paths and porches belong to the old fronts.
    static func clear(_ fronts:inout [Int:Home]) {
        for id in ids {
            guard let h=fronts[id] else {continue}
            fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
        }
    }

    /// The surveyed outline takes in creeper that hangs towards the road and
    /// would close the pavement. The stores themselves stand along the lane.
    static func fit(_ survey:inout Survey) {
        guard let i=survey.buildings.firstIndex(where:{$0.id==stores}) else {return}
        let b=survey.buildings[i], lane=[P(1009.06,787.92),P(1000.94,779.14)], u=normalize(lane[0]-lane[1]), n=P(-u.y,u.x)*4.7
        survey.buildings[i]=Building(id:b.id,name:b.name,points:[lane[1]+n,lane[0]+n,lane[0],lane[1]],height:b.height)
    }

    // MARK: Shared parts

    /// Part of a building on one common floor level, `a` to `b` as seen from outside.
    static func part(_ w:World,_ id:Int,_ a:P,_ b:P,_ floor:Double)->Shell {
        let s=Shell(w,id,a,b);s.m.offset=floor
        return s
    }
    /// White sash with a stone sill under a flat arch of pale bricks.
    static func sash(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,cols:Int=2) {
        s.window(x,width,low,high,cols,2,white,head:.brick,trim:arch,sill:sill)
    }
    static func string(_ s:Shell,_ y:Double) {s.band(0,s.w,y,0.09,0x6f4a40,out:0.025)}
    /// A gable end above the eaves, `x0` to `x1` metres along the front.
    static func end(_ s:Shell,_ x0:Double,_ x1:Double,_ eave:Double,_ peak:Double,boards:Bool=true) {
        s.face([s.at(x0,0,eave),s.at(x1,0,eave),s.at((x0+x1)/2,0,peak)],red,s.out)
        guard boards else {return}
        let c=(x0+x1)/2, k=(peak-eave)/(c-x0)
        for (x,d) in [(x0,-0.18),(x1,0.18)] {s.board(P(x+d,eave-0.18*k),P(c,peak),0.16,0.2,0.04,white,below:true)}
    }
    /// Canted brick bay through both floors with a shallow lead roof.
    static func bay(_ w:World,_ s:Shell,_ x:Double,_ floor:Double,_ width:Double=3.9,_ out:Double=1.05,_ top:Double=5.35) {
        let cant=1.05, p=[P(x-width/2,0),P(x-width/2+cant,out),P(x+width/2-cant,out),P(x+width/2,0)].map{s.f.point($0.x,$0.y)}
        for (i,(a,b)) in zip(p,p.dropFirst()).enumerated() {
            let g=part(w,s.id,a,b,floor)
            g.face([g.at(0,0,-0.7),g.at(g.w,0,-0.7),g.at(g.w,0,top),g.at(0,0,top)],red,g.out)
            string(g,2.72);g.f.box(g.w/2,0.08,g.w+0.12,0.2,top-0.14,top+0.02,0x26272a)
            for y in [0.75,3.45] {sash(g,g.w/2,i==1 ? 1.15:0.95,y,y+1.4)}
        }
        s.m.offset=floor
        let q=p.map{v($0,top+0.02)}, back=[p[0],p[3]].map{v($0-s.n*0.05,top+0.38)}
        s.face([q[0],q[1],back[0]],lead,V(0,1,0));s.face([q[1],q[2],back[1],back[0]],lead,V(0,1,0));s.face([q[2],q[3],back[1]],lead,V(0,1,0))
    }
    /// The two slopes of a ridge that runs away from this front.
    static func slopes(_ s:Shell,_ x0:Double,_ x1:Double,_ eave:Double,_ peak:Double,_ near:Double,_ far:Double,hip:Double=0) {
        let c=(x0+x1)/2, k=(peak-eave)/(c-x0), lip=0.18
        for (x,side) in [(x0-lip,-1.0),(x1+lip,1.0)] {
            s.face([s.at(x,near,eave-k*lip),s.at(c,near,peak),s.at(c,far-hip,peak),s.at(x,far,eave-k*lip)],tile,V(s.u.x*side,1,s.u.y*side))
        }
        if hip>0 {s.face([s.at(x0-lip,far,eave-k*lip),s.at(x1+lip,far,eave-k*lip),s.at(c,far-hip,peak)],tile,V(s.back.x,1,s.back.y))}
        s.ridgeTiles(s.at(c,near,peak),s.at(c,far-hip,peak),tile)
    }
    static func rooflight(_ s:Shell,_ x:Double,_ d:Double,_ eave:Double,_ peak:Double,_ mid:Double) {
        func at(_ dx:Double,_ e:Double,_ lift:Double)->V {s.at(x+dx,e,eave+(peak-eave)*e/mid+lift)}
        s.face([at(-0.42,d-0.5,0.05),at(0.42,d-0.5,0.05),at(0.42,d+0.5,0.05),at(-0.42,d+0.5,0.05)],0x2c2f33,V(0,1,0))
        s.face([at(-0.33,d-0.41,0.06),at(0.33,d-0.41,0.06),at(0.33,d+0.41,0.06),at(-0.33,d+0.41,0.06)],0x8fa3b0,V(0,1,0))
    }
    /// White door under a small roof on brackets.
    static func hood(_ s:Shell,_ x:Double) {
        s.door(x,1.0,2.15,0x2a3440,white,glazed:1.2,light:false,step:0.06,room:.home)
        s.face([s.f.pos(x-0.85,0.85,2.45),s.f.pos(x+0.85,0.85,2.45),s.f.pos(x+0.85,0,2.95),s.f.pos(x-0.85,0,2.95)],tile,V(0,1,0))
        s.f.box(x,0.42,1.6,0.84,2.36,2.44,white)
        for d in [-0.7,0.7] {s.f.rod(s.f.pos(x+d,0.05,1.85),s.f.pos(x+d,0.72,2.38),0.035,white,6)}
    }
    static func pipes(_ s:Shell,_ xs:[Double],_ eave:Double) {for x in xs {s.pipe(x,0.1,eave-0.35)}}

    // MARK: The block at the corner of the lane

    /// A cross wing with its gable to the south, and a range beside it with two
    /// ridges, so that the east end shows two gables.
    static func cornerBlock(_ w:World) {
        let sw=P(996.88,764.99), se=P(1012.71,769.04), ne=P(1017.41,758.56), nw=P(999.69,754.04)
        let u=normalize(se-sw), north=P(u.y,-u.x), floor=w.survey.height((sw+ne)/2)+0.12
        let eave=5.6, wing=7.7, width=distance(sw,se), wide=distance(nw,ne), depth=dot(nw-sw,north), split=7.0
        // South front of the wing.
        let a=part(w,corner,sw,sw+u*wing,floor)
        a.walls(eave,depth,red);end(a,0,wing,eave,10.5);slopes(a,0,wing,eave,10.5,-0.2,depth+0.2,hip:3.2);string(a,2.72)
        bay(w,a,2.4,floor);sash(a,3.4,1.75,6.35,7.55,cols:4);sash(a,5.9,0.6,3.55,4.95,cols:1)
        // White porch with a pediment on two columns.
        a.door(5.9,1.0,2.2,0xf2f0ea,white,light:false,step:0.08)
        for x in [5.2,6.6] {a.f.rod(a.f.pos(x,0.75,0),a.f.pos(x,0.75,2.45),0.1,white,12);a.f.box(x,0.75,0.28,0.28,2.35,2.47,white)}
        a.f.box(5.9,0.45,1.85,0.95,2.47,2.72,white);a.f.box(5.9,0.45,1.9,1.0,-0.3,0.07,0xa9a294)
        a.face([a.f.pos(4.92,0.95,2.72),a.f.pos(6.88,0.95,2.72),a.f.pos(5.9,0.95,3.22)],white,a.out)
        for (x,d) in [(4.87,-1.0),(6.93,1.0)] {a.face([a.f.pos(x,1.0,2.72),a.f.pos(5.9,1.0,3.27),a.f.pos(5.9,0,3.27),a.f.pos(x,0,2.72)],lead,V(a.u.x*d,1,a.u.y*d))}
        pipes(a,[0.15,wing-0.12],eave);a.done()
        // South range.
        let b=part(w,corner,sw+u*wing,se,floor), run=width-wing
        b.walls(eave,split,red);b.roof(eave,9.6,split,tile,red);string(b,2.72)
        for x in [run*0.27,run*0.76] {
            for y in [0.75,3.45] {sash(b,x,1.25,y,y+1.45)}
            b.dormer(x,1.35,0.55,6.15,7.55,0x7c8286,tile,2,2,rise:0.75,deep:2.6)
        }
        pipes(b,[run-0.15],eave);b.done()
        // North range towards Cotmore Gardens. Its east end stands a little further out.
        let c=part(w,corner,ne,nw,floor), back=depth-split+0.02, rest=wide-wing
        c.walls(eave,back,red);string(c,2.72)
        c.face([c.at(-0.1,-0.24,eave-0.35),c.at(rest+2,-0.24,eave-0.35),c.at(rest+2,back/2,9.0),c.at(-0.1,back/2,9.0)],tile,V(0,1,0))
        c.face([c.at(-0.1,back,eave),c.at(rest+2,back,eave),c.at(rest+2,back/2,9.0),c.at(-0.1,back/2,9.0)],tile,V(0,1,0))
        c.face([c.at(0,0,eave),c.at(0,back,eave),c.at(0,back/2,9.0)],red,v(-c.u,0));c.ridgeTiles(c.at(-0.1,back/2,9.0),c.at(rest+2,back/2,9.0),tile)
        for x in [1.4,4.1,8.4,12.0,16.3] {sash(c,x,1.15,3.45,4.85);if x != 8.4 {sash(c,x,1.15,0.75,2.15)}}
        hood(c,2.75+3.6);hood(c,14.2)
        c.gable(14.4,18.2,eave,7.4,3.4,tile,red,boards:white,z:-0.02);pipes(c,[0.15,10.2],eave);c.done()
        // East end, seen from the car park.
        let e=part(w,corner,se,se+north*split,floor)
        string(e,2.72);end(e,0,split,eave,9.6)
        for y in [0.75,3.45] {sash(e,2.0,0.95,y,y+1.4)}
        sash(e,split/2,0.95,6.4,7.6);e.done()
        let g=part(w,corner,ne-north*(depth-split),ne,floor)
        string(g,2.72);for y in [0.75,3.45] {sash(g,g.w/2,0.95,y,y+1.4)}
        g.done()
        // West side, towards the bridge.
        let d=part(w,corner,nw,sw,floor)
        string(d,2.72)
        for x in [2.0,d.w*0.5,d.w-2.2] {for y in [0.75,3.45] {sash(d,x,x==2.0 ? 0.95:1.15,y,y+1.4)}}
        d.done()
        chimney(w,sw+u*(wing/2)+north*7.0,u,floor,9.6,11.6)
    }
    static func chimney(_ w:World,_ p:P,_ u:P,_ floor:Double,_ low:Double,_ high:Double) {
        let m=w.tile(p);m.offset=floor
        let f=Front(m,p,u)
        f.box(0,0,0.95,0.6,low,high,red);f.box(0,0,1.07,0.72,high-0.28,high-0.14,red)
        for x in [-0.22,0.22] {f.rod(f.pos(x,0,high),f.pos(x,0,high+0.38),0.12,0xa65440,10)}
        m.offset=0
    }

    // MARK: The long block beside the car park

    static func longBlock(_ w:World) {
        let sw=P(1020.34,768.17), se=P(1038.98,773.0), ne=P(1041.26,764.27), nw=P(1022.62,759.44)
        let floor=w.survey.height((sw+ne)/2)+0.12, eave=5.6, peak=9.6, depth=distance(sw,nw), mid=depth/2
        let s=part(w,long,sw,se,floor), wide=s.w
        s.walls(eave,depth,red);s.roof(eave,peak,depth,tile,red);string(s,2.72)
        for k in [-1.0,1.0] {
            let x=wide/2+k*6.3
            bay(w,s,x,floor)
            for d in [-1.05,1.05] {s.dormer(x+k*0.35+d,1.3,0.45,6.05,7.35,0xe9ebe8,tile,2,2,rise:0.8,deep:2.6)}
            for y in [0.75,3.45] {sash(s,wide/2+k*1.95,0.95,y,y+1.35)}
            rooflight(s,wide/2+k*1.75,2.5,eave,peak,mid)
            s.pipe(wide/2+k*(wide/2-0.15),0.1,eave-0.35)
        }
        // Tiled porch with white posts.
        s.door(wide/2,1.05,2.1,0xf2f0ea,white,light:false,step:0.05)
        s.face([s.f.pos(wide/2-1.05,1.0,2.25),s.f.pos(wide/2+1.05,1.0,2.25),s.f.pos(wide/2+0.95,0,3.15),s.f.pos(wide/2-0.95,0,3.15)],tile,V(0,1,0))
        s.f.box(wide/2,0.5,2.0,1.0,2.13,2.24,white)
        for x in [-0.9,0.9] {s.f.box(wide/2+x,0.88,0.09,0.09,0,2.15,white)}
        s.f.rod(s.f.pos(wide-1.2,-mid,peak),s.f.pos(wide-1.2,-mid,peak+1.9),0.02,0x9a9d9f,6)
        for i in 0..<5 {let y=peak+1.8-Double(i)*0.02;s.f.rod(s.f.pos(wide-1.5+Double(i)*0.2,-mid-0.35,y),s.f.pos(wide-1.5+Double(i)*0.2,-mid+0.35,y),0.008,0x9a9d9f,4)}
        s.done()
        let n=part(w,long,ne,nw,floor)
        string(n,2.72)
        for (i,x) in [2.4,wide-2.4].enumerated() {hood(n,x+(i==0 ? 1.6:-1.6))}
        for x in [1.6,6.5,9.5,14.0,17.6] {for y in [0.75,3.45] {sash(n,x,1.15,y,y+1.4)}}
        for x in [5.0,12.6] {n.gable(x,x+2.9,eave,7.0,2.6,tile,red,boards:white,z:-0.02)}
        n.done()
        for (p,q) in [(nw,sw),(se,ne)] {
            let e=part(w,long,p,q,floor);string(e,2.72)
            let k=(peak-eave)/mid
            for (x,d) in [(0.0,-0.12),(e.w,0.12)] {e.board(P(x+d,eave-0.12*k),P(e.w/2,peak),0.07,0.18,0.05,white,below:true)}
            e.done()
        }
    }

    // MARK: Outbuildings on the bank

    /// Low brick and rubble stores with their doors on the lane. A mat of
    /// creeper hides the roof, the south end and the side towards the bridge.
    static func outbuildings(_ w:World) {
        let s0=P(1009.06,787.92), s1=P(1000.94,779.14)   // Along the lane, left to right.
        let rubble=0xa98b65, deep=4.7, brick=0x9f5340, board=0x2b2a2c
        let floor=[s0,s1].map{w.survey.height($0)}.min()!+0.05, a=part(w,stores,s0,s1,floor), wide=a.w, eave=2.25
        a.walls(eave,deep,brick)
        a.f.box(wide-1.7,0.02,3.4,0.07,-0.5,eave,rubble);a.f.box(wide-5.5,0.02,1.1,0.07,-0.5,eave,rubble)
        for (x,width) in [(4.6,1.0),(7.55,1.35)] {
            a.f.box(x,0.07,width+0.2,0.09,-0.3,2.05,0x4b3a30);a.f.box(x,0.1,width,0.08,0.02,1.95,board)
            for i in 0..<Int(width/0.16) {a.f.box(x-width/2+0.08+Double(i)*0.16,0.145,0.012,0.012,0.04,1.93,0x161618)}
        }
        a.f.box(wide-1.9,0.07,0.75,0.06,1.05,1.65,board)
        // Creeper: a lumpy skin over the roof that spills over the eaves, thick
        // at the south end and dry towards the north, with loose leaves on it.
        let greens=[0x5f7d38,0x6f8d42,0x4d6a2f,0x83994f], dry=[0xa08a72,0x8f7a62,0x7d8550,0xb09c84], nx=30, nd=16, lap=0.4
        var seed=UInt64(980)
        func r()->Double {seed=seed &* 6364136223846793005 &+ 1442695040888963407;return Double(seed>>40)/Double(1<<24)}
        func spill(_ x:Double)->Double {x<3.4 ? 1.75-0.12*x:x<wide*0.62 ? 0.42:0.2}
        func skin(_ i:Int,_ j:Int)->V {
            let x = -lap+(wide+2*lap)*Double(i)/Double(nx), d = -lap+(deep+2*lap)*Double(j)/Double(nd)
            let t=2*Double(j)/Double(nd)-1, dome:Double=sqrt(max(0,1-t*t*0.92)), ends:Double=min(1,0.45+Double(min(i,nx-i))*0.2)
            let bump:Double=0.13*sin(x*2.3+d*1.7)+0.10*sin(x*4.1-d*3.3), top:Double=eave+0.05+(1.35*dome+bump)*ends
            return a.at(x,d,j==0 ? eave-spill(x):j==nd ? -0.4:top)
        }
        for i in 0..<nx {for j in 0..<nd {
            let q=[skin(i,j),skin(i+1,j),skin(i+1,j+1),skin(i,j+1)], old=Double(i)>Double(nx)*0.66, tints=old ? dry:greens
            let up=j==0 ? a.out+V(0,0.3,0):j==nd-1 ? V(0,0.3,0)-a.out:V(0,1,0)
            for t in [[q[0],q[1],q[2]],[q[0],q[2],q[3]]] {a.face(t,a.shade(tints[(i*7+j*3)%4],0.72),up)}
            for _ in 0..<42 {
                let u=r(), k=r(), size=0.07+0.09*r()
                let near:V=q[0]+(q[1]-q[0])*u, far:V=q[3]+(q[2]-q[3])*u, c:V=near+(far-near)*k+up*(0.02+0.12*r())
                let e:V=V(r()-0.5,r()-0.5,r()-0.5)*(size*2), g:V=V(r()-0.5,r()-0.5,r()-0.5)*(size*2), tint=tints[Int(r()*4)]
                a.m.tri(c,c+e,c+g,tint);a.m.tri(c,c+g,c+e,tint)
            }
        }}
        // Both ends hang down as well, the south one to the ground.
        for (i,side,foot,tints) in [(0,-1.0,-0.4,greens),(nx,1.0,eave-0.45,dry)] {for j in 0..<nd {
            let p=skin(i,j), q=skin(i,j+1), out=v(a.u*side,0), low=[V(p.x,min(p.y,foot),p.z)+out*0.12,V(q.x,min(q.y,foot),q.z)+out*0.12]
            a.face([low[0],low[1],q,p],a.shade(tints[j%4],0.72),out)
            for _ in 0..<Int(28*(eave+1.2-foot)) {
                let u=r(), k=r(), size=0.07+0.09*r()
                let head:V=p+(q-p)*u, base:V=low[0]+(low[1]-low[0])*u, c:V=base+(head-base)*k+out*(0.02+0.12*r())
                let e:V=V(r()-0.5,r()-0.5,r()-0.5)*(size*2), g:V=V(r()-0.5,r()-0.5,r()-0.5)*(size*2), tint=tints[Int(r()*4)]
                a.m.tri(c,c+e,c+g,tint);a.m.tri(c,c+g,c+e,tint)
            }
        }}
        a.done()
    }

    // MARK: Ground and planting

    static func pave(_ w:World,_ q:[P],_ tint:Int,_ kind:SurfaceKind,_ lift:Double=0.05) {LocalStreets.pave(w,q,lift,tint,kind,market:false)}
    static func ground(_ w:World) {
        // Car park south of the long block, and the path to its door.
        let o=P(1020.34,768.17), u=normalize(P(1038.98,773.0)-o), n=P(-u.y,u.x)
        func at(_ x:Double,_ z:Double)->P {o+u*x+n*z}
        pave(w,[at(-0.3,8.5),at(20.5,8.5),at(20.5,17),at(-0.3,17.8)],0x505054,.asphalt,0.03)
        pave(w,[at(8.9,1),at(10.3,1),at(10.3,8.5),at(8.9,8.5)],0xaba18e,.stone,0.058)
        WenmanRoad.cars(w,at(12.3,11.2),at(19.2,11.2),3,n)
        railing(w,[P(998.2,768.4),P(1003.4,772.3),P(1012.4,774.6),P(1014.6,770.6)])
    }
    /// Low black hooped railing round the lawn of the corner block.
    static func railing(_ w:World,_ line:[P]) {
        for (a,b) in zip(line,line.dropFirst()) {
            let count=max(1,Int((distance(a,b)/2).rounded())), black=0x1d1e20
            for i in 0..<count {
                let p=a+(b-a)*(Double(i)/Double(count)), q=a+(b-a)*(Double(i+1)/Double(count)), l=distance(p,q), h=w.survey.height(q)-w.survey.height(p)
                let m=w.tile(p);m.offset=w.survey.height(p)
                let f=Front(m,p,q-p)
                func at(_ x:Double,_ y:Double)->V {f.pos(x,0,y+h*x/l)}
                f.rod(at(0,-0.2),at(0,1.12),0.032,black,6)
                for y in [0.14,0.92] {f.rod(at(0,y),at(l,y),0.016,black,5)}
                for k in 1..<Int(l/0.13) {f.rod(at(Double(k)*0.13,0.08),at(Double(k)*0.13,1.02),0.009,black,4)}
                m.offset=0
            }
            w.barrier(a,b,0.05)
        }
    }
    /// Shrubs: the creeper's thick side towards the bridge, the bank between
    /// the road and the lane, and the hedges in front of the long block.
    static var beds:[World.Verge] {
        var all=[World.Verge]()
        func row(_ a:P,_ b:P,_ height:Double,_ radius:Double,_ gap:Double) {
            let l=distance(a,b), u=(b-a)/l, count=max(1,Int((l/gap).rounded()))
            for i in 0...count {
                let p=a+(b-a)*(Double(i)/Double(count))
                all.append(World.Verge([p.x,p.y,height*(1+0.14*sin(p.x*2.1+p.y*1.3)),radius,u.x,u.y],alongScale:0.9))
            }
        }
        row(P(998.6,784.2),P(1004.6,790.8),2.7,1.0,1.4)
        row(P(989.2,765.0),P(997.0,777.2),1.7,1.1,1.6)
        let o=P(1020.34,768.17), u=normalize(P(1038.98,773.0)-o), n=P(-u.y,u.x)
        for x in [8.3,10.9] {row(o+u*x+n*2.6,o+u*x+n*8.0,0.95,0.55,0.9)}
        for (x,y) in [(1.0,7.2),(11.9,18.2)] {row(o+u*x+n*2.4,o+u*y+n*2.4,0.8,0.5,0.9)}
        return all
    }
}
