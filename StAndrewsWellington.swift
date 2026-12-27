import Foundation
import simd

/// The offices, flats and snooker hall round St Andrews Court, the cottage
/// behind them and the empty range across the lane on Wellington Street.
/// Fronts and roofs follow drone photographs. The notes say what is inferred.
enum StAndrewsWellington {
    static let court=1273590942, offices=1273590943, snooker=1273590941, cottage=9318877762, lodge=9000000773
    static let range=9630000045, wing=9630006045, store=9630012045
    static let red=0xad5941, brown=0x754632, plum=0x6b4c44, tile=0x4e5056, slate=0x494850, moss=0x554847
    static let dark=0x25282c, board=0x2a2725, deck=0x737978, soffit=0xd9d4c6, aqua=0xa9c9c6, steel=0x2f3b42, white=0xe8e5da

    /// The far end of the wing is about 3.9 m further along the lane than mapped.
    static let wingEnd=[P(355.1,171.8),P(360.17,174.86)]
    static func fit(_ survey:inout Survey) {
        guard let i=survey.buildings.firstIndex(where:{$0.id==wing}) else {return}
        let b=survey.buildings[i]
        survey.buildings[i]=Building(id:b.id,name:b.name,points:[P(366.18,164.9),P(361.11,161.84)]+wingEnd,height:b.height)
    }
    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case court:standrews(w,b.points)
        case offices:brownRange(w,b.points)
        case snooker:hall(w,b.points)
        case cottage:thatched(w)
        case lodge:bungalows(w)
        case range:corner(w)
        case wing:break                       // Drawn with the range it joins.
        case store:flat(w,b)
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// A wall between two heights above the map's datum.
    static func wall(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ tint:Int,d:Double=0) {
        s.face([s.at(x0,d,low-s.base),s.at(x1,d,low-s.base),s.at(x1,d,high-s.base),s.at(x0,d,high-s.base)],tint,s.out)
    }
    /// Dark-framed windows in a row, with a brick sill.
    static func strip(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ lights:Int,z:Double=0.02,sill:Bool=true,_ kind:WindowDisplay = .home) {
        GreyhoundLane.glass(s,x0,x1,low,high,lights,dark,kind,z:z)
        if sill {s.f.box((x0+x1)/2,z+0.05,x1-x0+0.12,0.14,low-0.09,low,0x8c4735)}
    }
    /// Fascia and soffit between the eaves line and the wall behind it.
    static func eaves(_ s:Shell,_ p:V,_ q:V,_ a:V,_ b:V,_ out:P) {
        let drop=V(0,-0.2,0)
        s.face([p+drop,q+drop,q,p],dark,v(out,0))
        s.face([p+drop,q+drop,V(b.x,p.y-0.2,b.z),V(a.x,p.y-0.2,a.z)],soffit,V(0,-1,0))
    }
    /// A window lying in a roof slope, given its four corners.
    static func rooflight(_ s:Shell,_ p:[V]) {
        let c=(p[0]+p[1]+p[2]+p[3])/4, n=normalize(cross(p[1]-p[0],p[2]-p[0])), up=n.y<0 ? -n:n
        s.face(p.map{$0+up*0.05},0xc9ced0,up)
        s.face(p.map{c+($0-c)*0.84+up*0.07},0x344451,up)
    }
    /// Creeper: a leafy skin with loose leaves on it.
    static func ivy(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ leaves:Int) {
        let nx=max(2,Int((x1-x0)/0.9)), ny=max(2,Int((high-low)/0.8)), greens=[0x4c6b30,0x5a7a38,0x45622b]
        func q(_ i:Int,_ j:Int)->V {
            let x=x0+(x1-x0)*Double(i)/Double(nx), edge=i==0 || i==nx || j==ny
            var y=low+(high-low)*Double(j)/Double(ny)
            if j==ny {y+=0.45*sin(x*1.9)+0.25*sin(x*4.3)-0.35}
            return s.f.pos(x,edge ? 0.03:0.2+0.07*sin(x*3.1+y*2.3),y)
        }
        for i in 0..<nx {for j in 0..<ny {
            let t=greens[(i*5+j*3)%3]
            s.face([q(i,j),q(i+1,j),q(i+1,j+1)],t,s.out);s.face([q(i,j),q(i+1,j+1),q(i,j+1)],t,s.out)
        }}
        for k in 0..<leaves/12 {
            let a=Double(k)*0.618034, b=Double(k)*0.754878
            s.leaves([(x0+(x1-x0)*(a-floor(a)),0.24,low+(high-low-0.4)*(b-floor(b)))],0.4,12,greens+[0x7c9450])
        }
    }

    // MARK: St Andrews Court, the office on the street and the flats behind

    static func standrews(_ w:World,_ p:[P]) {
        let s=Shell(w,court,p[2],p[3]), wide=s.w, front=7.7-s.base, high=8.5-s.base, peak=13.0-s.base
        let depth=distance(p[3],p[4]), inner=wide-distance(p[4],p[5])
        func d(_ q:P)->Double {dot(q-s.a,s.back)}
        func x(_ q:P)->Double {dot(q-s.a,s.u)}
        let far=d(p[1]), end=(d(p[6])+d(p[7]))/2, west=x(p[7]), up=V(0,1,0)
        streetFront(s,front,depth)

        // Street block: hipped roof that runs up against the gable behind.
        let lip = -0.1, over=0.5, e=front-0.1, r=front+2.95, m=6.0
        let fl=s.at(-over,lip,e), fr=s.at(wide+over,lip,e), br=s.at(wide+over,depth+over,e), rl=s.at(wide-11.2,m,r), rr=s.at(wide-6.6,m,r)
        let bl=s.at(-over,depth,e), top=s.at(inner/2,depth,r+0.75), back=s.at(inner,depth+over,e)
        for f in [[fl,fr,rr,rl],[fr,br,rr],[br,back,rr],[back,top,rr],[top,rl,rr],[rl,top,fl],[fl,top,bl]] {s.face(f,tile,up)}
        for (a,b) in [(rr,fr),(rr,br),(rl,fl),(rl,rr),(rl,top)] {s.f.rod(a,b,0.08,0x5a5956,5)}
        eaves(s,fl,fr,s.at(0,0.5,0),s.at(wide,0.5,0),s.n)
        eaves(s,fr,br,s.at(wide,0,0),s.at(wide,depth,0),s.u)
        eaves(s,br,back,s.at(wide,depth,0),s.at(inner,depth,0),s.back)

        // Flats: a long roof behind a brick gable, hipped at the car park.
        let k=(peak-high)/(inner/2), lean=over*k, le=high-lean, ridge=inner/2, apex=s.at(ridge,37.3,peak)
        let nw=s.at(west+over,end-over,le), sw=s.at(west+over,far+over,le), se=s.at(-over,far+over,le), valley=s.at(inner+over,end-over,le)
        s.face([s.at(-over,depth,le),se,apex,s.at(ridge,depth,peak)],tile,up)
        for f in [[valley,nw,apex],[nw,sw,apex],[sw,se,apex]] {s.face(f,tile,up)}
        for q in [nw,sw,se] {s.f.rod(apex,q,0.08,0x5a5956,5)}
        s.f.rod(s.at(ridge,depth,peak),apex,0.09,0x5a5956,5)
        // West slope, cut open for three roof terraces.
        func on(_ x:Double,_ d:Double,_ lift:Double=0)->V {s.at(x,d,peak-(x-ridge)*k+lift)}
        let terraces=[depth+9.8,depth+15.2,depth+20.4], half=1.5, rail=inner-1.1, door=inner-3.3, head=door-2.3
        var from=depth
        for t in terraces {
            s.face([on(ridge,from),on(ridge,t-half),on(inner+over,t-half),on(inner+over,from)],tile,up)
            s.face([on(rail,t-half),on(rail,t+half),on(inner+over,t+half),on(inner+over,t-half)],tile,up)
            s.face([on(ridge,t-half),on(ridge,t+half),on(head,t+half),on(head,t-half)],tile,up)
            let floorY=on(rail,t).y, topY=on(head,t).y-0.12
            func at(_ x:Double,_ d:Double,_ y:Double)->V {s.at(x,d,y)}
            s.face([at(rail,t-half,floorY),at(rail,t+half,floorY),at(door,t+half,floorY),at(door,t-half,floorY)],0x8a8478,up)
            s.face([on(head,t-half),on(head,t+half),at(door+0.15,t+half,topY),at(door+0.15,t-half,topY)],0x8b9092,up)
            for q in [-half,half] {
                let side=v(s.back*(q<0 ? 1:-1),0)
                s.face([at(door,t+q,floorY),at(rail,t+q,floorY),on(door,t+q)],white,side)
                s.face([on(head,t+q),on(door,t+q),at(door,t+q,topY)],tile,-side)
                // Glass wings at the sides of the terrace.
                for o in [-1.0,1] {s.face([on(rail,t+q),at(rail,t+q,floorY+1.05),at(door+0.9,t+q,floorY+1.05),on(door+0.9,t+q)],aqua,side*o)}
            }
            let g=Shell(w,court,s.a+s.u*door+s.back*(t-half),s.a+s.u*door+s.back*(t+half)), shift=s.base-g.base
            GreyhoundLane.glass(g,0,g.w,floorY+shift,topY+shift-0.05,3,dark,.home,z:0)
            g.f.box(g.w/2,rail-door,g.w,0.03,floorY+shift-0.05,floorY+shift+1.05,aqua)
            g.done()
            s.m.offset=s.base
            from=t+half
        }
        s.face([on(ridge,from),apex,valley,on(inner+over,from)],tile,up)
        for (x0,d0,w0) in [(ridge+1.0,depth+13.0,0.75),(ridge+1.0,depth+14.0,0.75),(ridge+1.0,depth+15.0,0.75),(ridge+5.0,depth+2.4,1.0),(ridge+1.6,depth+22.6,0.75),(ridge+3.0,depth+24.0,0.7)] {
            rooflight(s,[on(x0,d0),on(x0,d0+w0),on(x0+1.35,d0+w0),on(x0+1.35,d0)])
        }
        // The brick gable stands a little above both roofs.
        let cap=0.22
        for (sign,q) in [(1.0,depth-0.15),(-1.0,depth+0.15)] {
            s.face([s.at(-over,q,front-0.4),s.at(inner+over,q,front-0.4),s.at(inner+over,q,le+cap),s.at(ridge,q,peak+cap),s.at(-over,q,le+cap)],red,s.out*sign)
        }
        for h in [-over,inner+over] {
            s.face([s.at(h,depth-0.15,le+cap),s.at(h,depth+0.15,le+cap),s.at(ridge,depth+0.15,peak+cap),s.at(ridge,depth-0.15,peak+cap)],0x5a4a44,up)
            s.face([s.at(h,depth-0.15,front-0.4),s.at(h,depth+0.15,front-0.4),s.at(h,depth+0.15,le+cap),s.at(h,depth-0.15,le+cap)],red,v(s.u*(h<0 ? -1:1),0))
        }
        eaves(s,s.at(inner+over,depth+0.15,le),valley,s.at(inner,depth,0),s.at(inner,end,0),s.u)
        eaves(s,valley,nw,s.at(inner,end,0),s.at(west,end,0),s.n)
        eaves(s,nw,sw,s.at(west,end,0),s.at(west,far,0),s.u)
        eaves(s,sw,se,s.at(west,far,0),s.at(0,far,0),s.back)
        eaves(s,se,s.at(-over,depth,le),s.at(0,far,0),s.at(0,depth,0),s.u * -1)
        s.done()
        flats(w,p,front+s.base)
    }

    /// Wellington Street: brick bays under a tiled skirt, a band of dark
    /// windows above and glazed doors across the corner.
    static func streetFront(_ s:Shell,_ eave:Double,_ depth:Double) {
        let wide=s.w, cut=1.6, set=0.5, lintel=2.72, top=3.5, up=V(0,1,0)
        wall(s,0,wide-cut,s.base-0.7,s.base+3.0,red)
        // Upper wall in dark boarding with three long windows.
        wall(s,0,wide,s.base+3.0,s.base+eave,board,d:set)
        for (x0,x1) in [(0.8,6.6),(7.3,13.1),(13.8,19.4)] {
            GreyhoundLane.glass(s,x0,x1,4.05,5.55,5,0x35302c,.home,z:0.02-set)
            s.f.box((x0+x1)/2,0.08-set,x1-x0+0.1,0.14,3.95,4.05,board)
        }
        for i in 0..<3 {s.f.panel(wide/2,0.012-set,wide,3.6+Double(i)*0.12,3.605+Double(i)*0.12,0x171513)}
        s.f.box(6.95,0.05-set,0.2,0.12,3.7,eave,board);s.f.box(13.45,0.05-set,0.2,0.12,3.7,eave,board)
        // Tiled skirt, turning the corner over the doors.
        let y0=2.78, out = -0.6
        let a=s.at(-0.3,out,y0), b=s.at(wide-cut+0.2,out,y0), c=s.at(wide+0.55,cut-0.15,y0), e=s.at(wide+0.55,2.7,y0)
        let a1=s.at(-0.3,set,top), b1=s.at(wide,set,top), e1=s.at(wide,2.7,top)
        s.face([a,b,b1,a1],tile,up);s.face([b,c,b1],tile,up);s.face([c,e,e1,b1],tile,up)
        s.f.rod(s.at(-0.3,set-0.02,top+0.02),b1,0.07,0x8f9496,6);s.f.rod(b,b1,0.06,0x5a5956,5);s.f.rod(c,b1,0.06,0x5a5956,5)
        s.face([a,s.at(-0.3,set,y0),a1],red,v(s.u * -1,0));s.face([e,s.at(wide,2.7,y0),e1],red,v(s.back,0))
        eaves(s,a,b,s.at(0,0,0),s.at(wide-cut,0,0),s.n);eaves(s,b,c,s.at(wide-cut,0,0),s.at(wide,cut,0),normalize(s.n+s.u))
        eaves(s,c,e,s.at(wide,cut,0),s.at(wide,2.7,0),s.u)
        // Ground floor bays between brick piers.
        for (x0,x1) in [(0.75,6.0),(6.75,12.2),(12.95,18.6)] {strip(s,x0,x1,1.4,lintel-0.12,5)}
        for x in [0.3,6.37,12.57,wide-cut-0.3] {s.f.box(x,0.1,0.52,0.32,-0.7,2.75,red)}
        s.pipe(0.12,-0.3,2.6,dark)
        // Corner doors under a dark frame, with paving in front.
        let g=Shell(s.world,court,s.a+s.u*(wide-cut),s.a+s.u*wide+s.back*cut), k=s.base-g.base
        wall(g,0,g.w,g.base-0.7,g.base+3.0+k,dark)
        for x in [g.w*0.3,g.w*0.7] {g.door(x,0.86,2.4,0x30353a,dark,glazed:0.35,light:false,room:.home)}
        g.f.box(g.w/2,0.03,g.w,0.08,2.5,2.8+k,board)
        g.done();s.m.offset=s.base
    }

    static func flats(_ w:World,_ p:[P],_ front:Double) {
        // St Andrews Court side of the street block.
        let a=Shell(w,court,p[3]+normalize(p[4]-p[3])*1.6,p[4]), f=front-a.base
        wall(a,0,a.w,a.base-0.9,front,red)
        a.f.box(-0.25,-0.75,0.5,1.5,3.0,f,red)
        a.f.box(0.25,0.08,0.5,0.24,-0.9,2.6,red)
        strip(a,6.0,a.w-0.4,4.0,5.2,4);strip(a,2.9,3.6,3.7,4.7,1)
        a.door(4.6,0.95,2.35,0x3a4046,0xd8d6cf,glazed:0.3,light:false,room:.home);strip(a,5.5,a.w-0.5,0.85,2.35,4)
        for x in [1.5,2.1] {a.f.box(x,0.12,0.45,0.24,0.5,1.25,white)}
        a.f.panel(a.w/2,0.012,a.w,2.95,3.09,0x984f3b)
        a.pipe(a.w-0.12,-0.4,f-0.4,dark);a.done()
        // Return wall with a small tiled porch in the corner.
        let r=Shell(w,court,p[4],p[5]), t=front-r.base
        wall(r,0,r.w,r.base-0.9,front+0.3,red);strip(r,0.5,2.3,3.75,4.85,2)
        r.f.box(2.9,0.9,2.8,1.8,-0.6,2.35,red)
        let up=V(0,1,0), y0=2.3, y1=3.5
        let q=[r.f.pos(1.2,2.15,y0),r.f.pos(r.w,2.15,y0),r.f.pos(r.w,0,y1),r.f.pos(2.5,0,y1),r.f.pos(1.2,0,y0)]
        r.face([q[0],q[1],q[2],q[3]],tile,up);r.face([q[0],q[3],q[4]],tile,up)
        r.f.box(2.8,2.15,3.2,0.05,y0-0.18,y0,dark)
        for x in [2.45,3.3] {r.f.box(x,1.83,0.82,0.06,0.02,2.2,dark);r.f.panel(x,1.87,0.6,0.35,2.08,0x344451)}
        r.pipe(0.15,-0.4,t-0.4,dark);r.done()

        // The flats: windows in fours, a long balcony and walled gardens.
        let s=Shell(w,court,p[5],p[6]), top=8.5-s.base, wide=s.w
        wall(s,0,wide,s.base-0.9,8.5,red)
        for (x0,x1,n) in [(0.5,3.5,4),(4.9,10.2,6),(11.3,16.7,6),(17.8,21.2,4)] {
            strip(s,x0,x1,x0<1 ? 3.95:3.1,5.2,n,sill:x0<1,.home);strip(s,x0+0.4,x1-0.2,x0<1 ? 1.0:0.15,2.3,max(2,n-1),sill:x0<1,.home)
        }
        s.f.panel(wide/2,0.012,wide,5.35,5.5,0x984f3b);s.f.panel(wide/2,0.012,wide,2.45,2.6,0x984f3b)
        for x in [4.2,10.75,17.2] {s.pipe(x,2.9,top-0.45,dark)}
        let start=4.6, reach=1.65, slab=2.72
        s.f.box((start+wide)/2,reach/2,wide-start,reach,slab,slab+0.2,steel);s.f.box((start+wide)/2,reach,wide-start,0.1,slab-0.1,slab+0.22,steel)
        func glass(_ f:Front,_ x0:Double,_ x1:Double,_ z:Double,_ low:Double,_ high:Double) {
            let n=max(1,Int(((x1-x0)/1.35).rounded())), step=(x1-x0)/Double(n)
            for i in 0..<n {f.box(x0+step*(Double(i)+0.5),z,step-0.05,0.025,low,high,aqua)}
        }
        glass(s.f,start,wide,reach+0.03,slab+0.24,slab+1.3)
        for x in [start,10.75,17.2] {
            let g=Front(s.m,s.f.point(x,reach/2),s.n)
            g.box(0,0,reach,0.025,slab+0.24,slab+(x==start ? 1.3:1.85),aqua)
        }
        for x in stride(from:start+0.15,to:wide,by:4.4) {s.f.box(x,reach-0.05,0.13,0.13,-0.3,slab,steel)}
        // Gardens: low brick walls with railings between taller piers.
        let z=3.0, black=0x1d1e20
        for (x0,x1) in [(4.9,12.2),(13.4,20.6)] {
            s.f.box((x0+x1)/2,z,x1-x0,0.23,-0.6,0.95,red);s.f.box((x0+x1)/2,z,x1-x0+0.04,0.27,0.95,1.02,0x8c4735)
            for x in [x0,(x0+x1)/2,x1] {s.f.box(x,z,0.42,0.42,-0.6,1.85,red);s.f.box(x,z,0.48,0.48,1.85,1.92,0x8c4735)}
            for y in [1.12,1.72] {s.f.box((x0+x1)/2,z,x1-x0,0.03,y,y+0.03,black)}
            for x in stride(from:x0+0.3,to:x1-0.2,by:0.16) {s.f.panel(x,z+0.01,0.018,1.02,1.75,black)}
            for x in [x0,x1] {
                let g=Front(s.m,s.f.point(x,z/2),s.n)
                g.box(0,0,z,0.23,-0.6,1.7,red);g.box(0,0,z,0.27,1.7,1.77,0x8c4735)
                w.barrier(s.f.point(x,0.2),s.f.point(x,z),0.12)
            }
            w.barrier(s.f.point(x0,z),s.f.point(x1,z),0.12)
            s.leaves(stride(from:x0+0.2,to:x1,by:0.38).map{($0,z+0.4,0.3)},0.3,14,[0x5a6b38,0x6d3b33,0x4a5c2e,0x83453a])
        }
        s.done()

        // End block: the balcony turns the corner over an entrance.
        let n=Shell(w,court,p[6],p[7]);wall(n,0,n.w,n.base-0.9,8.5,red)
        strip(n,2.6,4.2,3.75,4.95,2,.home);n.door(2.9,1.0,2.3,0x3a4046,dark,glazed:0.3,light:false,room:.home)
        n.f.box(1.9,0.85,2.4,1.7,slab,slab+0.2,steel);glass(n.f,1.6,3.1,1.7,slab+0.24,slab+1.3)
        n.f.box(3.05,1.65,0.13,0.13,-0.3,slab,steel);n.f.box(4.1,1.1,0.25,2.2,-0.6,1.25,red)
        n.f.sign("2",0.2,0.3,0.03,1.75,0x2d6fb5,3.75)
        n.done()
        let e=Shell(w,court,p[7],p[0]);wall(e,0,e.w,e.base-0.9,8.5,red)
        strip(e,1.2,4.4,3.85,5.1,4);strip(e,6.2,11.6,3.85,5.1,6);strip(e,1.2,4.4,0.9,2.3,4);strip(e,6.2,11.6,0.9,2.3,6)
        for y in [2.7,5.3] {e.f.panel(e.w/2,0.012,e.w,y,y+0.14,0x984f3b)}
        e.leaves(stride(from:0.6,to:7.5,by:0.3).map{($0,0.6,0.25)},0.35,42,[0x5a7a38,0x4c6b30,0x6d8a3c,0x5f7d38,0xb5a842]);e.pipe(5.3,-0.3,5.3,dark);e.done()
        // Car park side, after the Mac game's own viewed notes.
        let c=Shell(w,court,p[0],p[1]), step=c.w/3
        wall(c,0,c.w,c.base-0.9,8.5,red)
        for i in 0..<3 {
            let x0=step*Double(i)+0.75, x1=step*Double(i+1)-0.75
            strip(c,x0,x1,3.9,5.2,6)
            if i==0 {c.door(1.75,1.5,2.4,0x3a2c28,dark,glazed:0.3,light:false,room:.home);strip(c,3.4,x1,0.95,2.4,3)} else {strip(c,x0,x1,0.95,2.4,6)}
        }
        for y in [2.75,5.35] {c.f.panel(c.w/2,0.012,c.w,y,y+0.14,0x984f3b)}
        c.done()
        // The narrow gap beside the brown offices: mostly blank.
        let g=Shell(w,court,p[1],p[2]), run=g.w-distance(p[3],p[4])
        wall(g,0,run,g.base-0.9,8.5,red);wall(g,run,g.w,g.base-0.9,front,red)
        for x in stride(from:3.0,to:run-2,by:6.0) {strip(g,x,x+1.5,3.9,5.0,2);strip(g,x,x+1.5,0.9,2.0,2)}
        g.done()
    }

    // MARK: Brown brick offices with four raised slate roofs

    static func brownRange(_ w:World,_ p:[P]) {
        let s=Shell(w,offices,p[2],p[3]), wide=s.w, long=distance(p[2],p[1]), up=V(0,1,0)
        let eave=7.0-s.base, top=9.6-s.base, low=7.45-s.base
        wall(s,0,wide,s.base-0.8,s.base+eave,brown)
        // Distance from the street where each slope starts, levels off, turns down and ends.
        let humps=[(0.0,2.6,11.8,14.0),(23.4,25.8,29.8,31.8),(39.0,41.4,46.2,48.6),(55.8,58.2,60.4,long)]
        var line=[(Double,Double)]()
        for (i,h) in humps.enumerated() {line += [(h.0,i==0 ? eave:low),(h.1,top),(h.2,top),(h.3,low)]}
        for (i,(a,b)) in zip(line,line.dropFirst()).enumerated() {
            let rise=b.1-a.1
            s.face([s.at(0.12,a.0,a.1),s.at(wide-0.12,a.0,a.1),s.at(wide-0.12,b.0,b.1),s.at(0.12,b.0,b.1)],abs(rise)<0.01 ? deck:slate,up)
            for (x,k) in [(0.0,-1.0),(wide,1.0)] {
                s.face([s.at(x,a.0,-0.9),s.at(x,b.0,-0.9),s.at(x,b.0,b.1+0.12),s.at(x,a.0,a.1+0.12)],brown,v(s.u*k,0))
                let i1=x-k*0.22
                s.face([s.at(x,a.0,a.1+0.12),s.at(x,b.0,b.1+0.12),s.at(i1,b.0,b.1+0.12),s.at(i1,a.0,a.1+0.12)],0x3f4246,up)
                s.face([s.at(i1,a.0,a.1),s.at(i1,b.0,b.1),s.at(i1,b.0,b.1+0.12),s.at(i1,a.0,a.1+0.12)],0x3f4246,v(s.u * -k,0))
            }
            if rise>1 && i>0 {
                for j in 0..<5 {
                    let x=1.7+Double(j)*(wide-3.4)/4
                    func on(_ x:Double,_ t:Double)->V {s.at(x,a.0+(b.0-a.0)*t,a.1+rise*t)}
                    rooflight(s,[on(x-0.36,0.25),on(x+0.36,0.25),on(x+0.36,0.72),on(x-0.36,0.72)])
                }
            }
        }
        s.face([s.at(0,long,-0.9+1.5),s.at(wide,long,0.6),s.at(wide,long,low),s.at(0,long,low)],brown,v(s.back,0))
        s.f.box(wide/2,0.08,wide+0.1,0.2,eave-0.12,eave+0.06,0x3a3d40);s.f.panel(wide/2,0.014,wide,eave-0.36,eave-0.13,red)
        func small(_ s:Shell,_ x:Double,_ low:Double) {
            s.window(x,0.8,low,low+1.08,1,1,0x4a4038,sill:0x8c4735,z:-0.01,display:.home)
            s.f.box(x,0.012,1.06,0.05,low+1.08,low+1.3,red)
        }
        for x in [1.9,4.15,6.4,8.7] {small(s,x,3.7)}
        for x in [1.9,4.15] {small(s,x,1.05)}
        s.door(6.35,1.1,2.25,0x2e2b2a,0x3a302b,glazed:0.5,light:false,room:.home);s.f.box(6.35,0.02,1.4,0.06,2.3,2.52,red)
        ivy(s,7.3,wide-0.05,-0.5,4.9,360)
        s.done()
        // Lane side. No photograph shows it, so the front's windows repeat.
        let l=Shell(w,offices,p[1],p[2]), g=(w.survey.height(p[1])-w.survey.height(p[2]))/2
        for i in 0..<13 {
            let x=2.6+Double(i)*4.7, y=g*(1-2*x/l.w)
            small(l,x,min(3.5,7.0-l.base-1.65))
            if i%5==2 {l.door(x,1.05,2.2+max(0,y),0x2e2b2a,0x3a302b,glazed:0.5,light:false,step:max(0,y),room:.home)} else {small(l,x,0.95+y*0.5)}
        }
        l.done()
    }

    // MARK: Snooker hall: one blind brick gable to the street

    static func hall(_ w:World,_ p:[P]) {
        let s=Shell(w,snooker,p[4],p[5]), wide=s.w, long=distance(p[5],p[0]), short=distance(p[4],p[3]), step=distance(p[3],p[2])
        let eave=6.2, peak=6.95, brick=0x914931, up=V(0,1,0)
        func roofY(_ x:Double)->Double {peak-(peak-eave)*abs(x-wide/2)/(wide/2)}
        s.face([s.at(0,0,-0.8),s.at(wide,0,-0.8),s.at(wide,0,eave),s.at(wide/2,0,peak),s.at(0,0,eave)],brick,s.out)
        s.face([s.at(0,0,-0.8),s.at(0,short,-0.8),s.at(0,short,eave),s.at(0,0,eave)],brick,v(s.u * -1,0))
        s.face([s.at(wide,0,-0.8),s.at(wide,long,-0.8),s.at(wide,long,eave),s.at(wide,0,eave)],brick,v(s.u,0))
        for (x0,x1,d) in [(0.0,step,short),(step,wide,long)] {
            s.face([s.at(x0,d,-0.8),s.at(x1,d,-0.8),s.at(x1,d,roofY(x1)),s.at(max(x0,min(x1,wide/2)),d,peak),s.at(x0,d,roofY(x0))],brick,v(s.back,0))
        }
        s.face([s.at(step,short,-0.8),s.at(step,long,-0.8),s.at(step,long,roofY(step)),s.at(step,short,roofY(step))],brick,v(s.u * -1,0))
        // Weathered corrugated sheets, a shade apart from one row to the next.
        let n=20
        for i in 0..<n {
            let a=long*Double(i)/Double(n), b=long*Double(i+1)/Double(n), c=[0x7a7671,0x75716c,0x7e7a74][i%3], b1=min(b,short)
            s.face([s.at(wide+0.2,a,eave-0.03),s.at(wide+0.2,b,eave-0.03),s.at(wide/2,b,peak),s.at(wide/2,a,peak)],c,up)
            if a<short {s.face([s.at(-0.2,a,eave-0.03),s.at(-0.2,b1,eave-0.03),s.at(wide/2,b1,peak),s.at(wide/2,a,peak)],c,up)}
        }
        s.f.rod(s.at(wide/2,0,peak+0.02),s.at(wide/2,long,peak+0.02),0.09,0x6b6762,5)
        for (a,b) in [(P(-0.15,eave+0.06),P(wide/2,peak+0.1)),(P(wide+0.15,eave+0.06),P(wide/2,peak+0.1))] {s.board(a,b,0.1,0.32,0.12,0xeeeae0,below:true)}
        s.f.box(0.02,0.05,0.2,0.18,-0.4,eave,0xeeeae0)
        s.f.box(6.35,0.02,1.5,0.07,-0.3,2.3,0x5b3028)
        for x in [5.62,6.35,7.08] {s.f.box(x,0.05,0.04,0.05,-0.3,2.3,0x43231d)}
        s.f.box(0.75,0.08,0.3,0.14,3.7,4.1,0x2c5b52);s.f.box(wide/2,0.05,wide,0.16,-0.8,0.12,0x8b8579)
        s.done()
        // St Andrews Court side: pale high windows above creeper.
        let l=Shell(w,snooker,p[3],p[4])
        for i in 0..<9 {
            let x=2.2+Double(i)*(l.w-4.4)/8
            l.f.box(x,0.03,2.6,0.08,3.9,5.7,0xd9d8d0)
            GreyhoundLane.glass(l,x-1.15,x+1.15,4.1,5.5,3,0xd9d8d0,.home,z:0.085)
        }
        ivy(l,2.0,l.w-3.4,-0.4,4.7,1300)
        l.done()
    }

    // MARK: Thatched cottage behind the snooker hall

    static func thatched(_ w:World) {
        let a=P(293.14,125.34), b=P(287.82,122.92), back=P(281.45,136.98), timber=0x2a2522
        let dir=normalize(back-b), deep=distance(a,b), long=distance(b,back), straw=8.8
        // Thatched part, its half-hipped end towards the street.
        let s=Shell(w,cottage,b,b+dir*straw);s.walls(3.1,deep,white)
        Priestend.thatch(s,0,s.w,deep,3.0,6.5,Priestend.grey,left:4.7,wall:white)
        s.chimney(straw-0.3,deep/2,5.4,8.0,2,width:1.1,brick:0x9e503d)
        s.window(3.0,1.1,1.0,2.1,2,3);s.window(6.2,1.1,1.0,2.1,2,3)
        for x in [0.08,1.7,4.6,7.5] {s.f.box(x,0.02,0.14,0.05,-0.2,3.0,timber)}
        s.f.box(s.w/2,0.02,s.w,0.05,2.35,2.48,timber);s.done()
        // Tiled part behind, then a glazed garden end.
        let mid=b+dir*straw, last=long-2.3
        let r=Shell(w,cottage,mid,b+dir*last);r.walls(3.0,deep,white);r.roof(3.0,6.0,deep,tile,white)
        r.casement(2.2,1.6,1.0,2.1,2,1,2);r.done()
        let g=Shell(w,cottage,b+dir*last,back), eave=2.9, top=5.7, up=V(0,1,0), pane=0x344451
        g.walls(eave,deep,white)
        for back in [false,true] {
            func at(_ x:Double,_ d:Double,_ y:Double)->V {g.at(x,back ? deep-d:d,y)}
            g.face([at(0,-0.1,eave),at(g.w,-0.1,eave),at(g.w,deep/2,top),at(0,deep/2,top)],pane,up)
            for i in 0...3 {let x=g.w*Double(i)/3;g.f.rod(at(x,-0.1,eave+0.03),at(x,deep/2,top+0.03),0.045,0xeeeae0,5)}
            g.face([at(g.w,0,eave),at(g.w,deep/2,eave),at(g.w,deep/2,top)],pane,v(g.u,0))
        }
        g.done()
        // White gable to the street with black timbers, seen from the drone.
        let f=Shell(w,cottage,a,b), wide=f.w
        for x in [0.08,wide-0.08] {f.f.box(x,0.02,0.16,0.05,-0.2,3.1,timber)}
        for (x,y0,y1) in [(1.25,0.0,4.1),(2.5,2.4,4.6),(3.7,2.4,4.6),(0.65,0.0,2.4),(4.75,2.4,3.8)] {f.f.box(x,0.02,0.13,0.05,y0,y1,timber)}
        for (x0,x1,y) in [(0.0,wide,2.38),(0.35,wide-0.35,3.42)] {f.f.box((x0+x1)/2,0.022,x1-x0,0.055,y,y+0.14,timber)}
        for x in [1.88,3.1] {f.window(x,0.98,2.62,3.36,2,2)}
        f.window(1.95,1.1,0.95,2.1,2,3)
        // Porch with a tiled hood and an orange-brown door.
        let x=4.15, out=1.25
        f.f.box(x+0.55,out/2,1.0,out,-0.3,2.0,white)
        f.f.box(x-0.45,out-0.1,1.0,0.1,-0.3,2.0,0xa4552a);f.f.box(x-0.95,out/2,0.1,out,-0.3,2.0,timber)
        for i in 0...4 {f.f.panel(x-0.9+Double(i)*0.22,out-0.045,0.012,0,1.95,0x7c3f20)}
        f.f.box(x+0.6,out+0.02,0.35,0.05,1.15,1.6,dark)
        for (x0,x1) in [(x-1.25,x),(x+1.3,x)] {f.face([f.f.pos(x0,out+0.25,1.95),f.f.pos(x1,out+0.25,2.5),f.f.pos(x1,0,2.75),f.f.pos(x0,0,2.2)],0x6d4a3c,up)}
        f.face([f.f.pos(x-1.1,out+0.05,1.95),f.f.pos(x+1.15,out+0.05,1.95),f.f.pos(x,out+0.05,2.42)],white,f.out)
        f.done()
    }

    // MARK: Low tiled buildings west of the cottage. Only the roofs are seen.

    static func bungalows(_ w:World) {
        let a=P(285.01,104.88), b=P(274.69,125.74), dir=normalize(b-a), deep=7.74, split=11.4
        for (from,to,tint,eave,peak) in [(0.0,split,0x854d3d,2.4,4.3),(split,distance(a,b),moss,2.6,4.6)] {
            let s=Shell(w,lodge,a+dir*from,a+dir*to);s.walls(eave,deep,0x9f5340)
            s.roof(eave,peak,deep,tint,0x9f5340,left:1,right:1)
            for x in [2.2,s.w-2.4] {s.casement(x,1.7,0.95,2.05,2,1,2)}
            s.door(s.w/2,0.92,2.1,0x4b3a30,light:false,room:.home);s.done()
        }
        // The end towards the street.
        let e=Shell(w,lodge,a+P(-dir.y,dir.x) * -deep,a);e.casement(e.w/2,2.2,0.95,2.05,3,1,2);e.done()
    }

    // MARK: Empty range on the corner of the lane

    static func corner(_ w:World) {
        let east=P(381.04,166.38), turn=P(364.45,156.27), s=Shell(w,range,east,turn), wide=s.w, da=6.45, db=5.9
        let t=Shell(w,wing,turn,wingEnd[0]), long=t.w, eave=6.55-s.base, peak=9.15-s.base, up=V(0,1,0)
        // Dull boards over the windows, small dark lights and a boarded corner.
        func shut(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ tint:Int=0xb9ad93) {
            s.f.box(x,0.02,width+0.12,0.06,low-0.06,high+0.06,board);s.f.box(x,0.05,width,0.06,low,high,tint)
        }
        func oriel(_ s:Shell,_ x:Double) {
            s.f.box(x,0.22,1.25,0.44,2.75,4.55,board)
            GreyhoundLane.glass(s,x-0.45,x+0.45,3.0,4.3,1,0x35302c,.home,z:0.46)
            s.face([s.f.pos(x-0.75,0.6,4.55),s.f.pos(x+0.75,0.6,4.55),s.f.pos(x+0.75,-0.1,5.0),s.f.pos(x-0.75,-0.1,5.0)],moss,up)
        }
        func boards(_ s:Shell,_ x0:Double,_ x1:Double) {
            let top=6.55-s.base-0.32
            s.f.box((x0+x1)/2,0.09,x1-x0,0.18,2.6,top,board)
            for i in 1..<Int((top-2.6)/0.18) {s.f.panel((x0+x1)/2,0.186,x1-x0,2.6+Double(i)*0.18,2.612+Double(i)*0.18,0x141210)}
        }
        wall(s,0,wide,s.base-0.8,s.base+eave,plum)
        for x in [1.8,5.0,8.2,11.2] {shut(s,x,0.95,2.95,4.2)}
        for x in [1.8,5.0,8.2,11.2,14.0] {shut(s,x,0.95,0.7,1.9)}
        oriel(s,13.9);boards(s,wide-3.3,wide+0.18)
        // Roof of both ranges, hipped where they meet.
        let mx=wide-db/2, my=da/2, o=0.35, le=eave-0.28
        let c=s.at(mx,my,peak), hip=s.at(wide+o,-o,le), end=s.at(mx,long+0.15,peak), first=s.at(-0.15,my,peak), nook=s.at(wide-db-o,da+o,le)
        s.face([s.at(-0.15,-o,le),hip,c,first],moss,up);s.face([hip,s.at(wide+o,long+0.15,le),end,c],moss,up)
        s.face([first,c,nook,s.at(-0.15,da+o,le)],moss,up);s.face([c,end,s.at(wide-db-o,long+0.15,le),nook],moss,up)
        for (a,b) in [(first,c),(c,end),(c,hip)] {s.f.rod(a,b,0.1,0x5a4a44,6)}
        eaves(s,s.at(-0.15,-o,le),hip,s.at(0,0,0),s.at(wide,0,0),s.n);eaves(s,hip,s.at(wide+o,long,le),s.at(wide,0,0),s.at(wide,long,0),s.u)
        s.face([s.at(0,0,-0.8),s.at(0,da,-0.8),s.at(0,da,eave),s.at(0,my,peak),s.at(0,0,eave)],plum,v(s.u * -1,0))
        s.face([s.at(wide,long,-0.8),s.at(wide-db,long,-0.8),s.at(wide-db,long,eave),s.at(mx,long,peak),s.at(wide,long,eave)],plum,v(s.back,0))
        s.face([s.at(0,da,-0.8),s.at(wide-db,da,-0.8),s.at(wide-db,da,eave),s.at(0,da,eave)],plum,v(s.back,0))
        s.face([s.at(wide-db,da,-0.8),s.at(wide-db,long,-0.8),s.at(wide-db,long,eave),s.at(wide-db,da,eave)],plum,v(s.u * -1,0))
        s.done()
        // Lane side.
        wall(t,0,long,t.base-0.8,s.base+eave,plum);boards(t,-0.18,4.0)
        t.door(4.9,1.0,2.15,0x3a3634,board,glazed:0.4,light:false,room:.home);oriel(t,6.6)
        strip(t,8.6,9.5,3.2,4.1,1);strip(t,11.2,11.9,3.2,4.1,1);shut(t,14.6,0.8,3.2,4.1);shut(t,16.8,0.8,3.2,4.1)
        shut(t,6.6,0.9,0.8,1.9);t.f.box(9.2,0.02,2.6,0.05,0.2,2.2,0xb3a998);shut(t,11.6,0.9,0.8,1.9)
        for x in [13.9,16.6] {t.f.box(x,0.03,1.1,0.08,-0.2,2.1,0x2a2c30)}
        t.done()
    }
    /// The low flat-roofed store in the angle behind the range.
    static func flat(_ w:World,_ b:Building) {
        for (a,c) in GreyhoundLane.sides(b.points) {
            let s=Shell(w,b.id,a,c);wall(s,0,s.w,s.base-0.8,5.0,plum)
            s.f.box(s.w/2,0.04,s.w+0.1,0.1,4.84-s.base,5.06-s.base,0x3f4246);s.done()
        }
        let s=Shell(w,b.id,b.points[0],b.points[1]);GreyhoundLane.fill(s,b.points,5.0-s.base,deck);s.done()
    }

    // MARK: Paving, and the board at the corner of the court

    static func ground(_ w:World) {
        // Block paving from the street to the car park, between the planting
        // under the hall's creeper and the gardens of the flats.
        let o=P(326.62,127.34), u=normalize(P(344.3,138.54)-o), n=P(-u.y,u.x)
        func at(_ x:Double,_ d:Double)->P {o+u*x+n*d}
        for i in 0..<8 {
            let a = -1.0+4.6*Double(i), b=a+4.6
            LocalStreets.pave(w,[at(-6.2,a),at(-0.1,a),at(-0.1,b),at(-6.2,b)],0.066,0x98675a,.stone,market:false)
        }
        for i in 0..<5 {
            let a=11.9+4.6*Double(i)
            LocalStreets.pave(w,[at(-0.1,a),at(0.9,a),at(0.9,min(34.7,a+4.6)),at(-0.1,min(34.7,a+4.6))],0.066,0x98675a,.stone,market:false)
        }
        // Slabs along the street front.
        for i in 0..<4 {
            let a=5.2*Double(i)
            LocalStreets.pave(w,[at(a,0.1),at(a+5.2,0.1),at(a+5.2,-1.6),at(a,-1.6)],0.1,0xaba18e,.stone,market:false)
        }
        // Concrete where cars stand along the empty range.
        let c=P(364.45,156.27), along=normalize(P(355.1,171.8)-c), side=P(-along.y,along.x)
        for i in 0..<4 {
            let a=1.2+4.4*Double(i)
            LocalStreets.pave(w,[c+along*a,c+along*(a+4.4),c+along*(a+4.4)+side*8.2,c+along*a+side*8.2],0.045,0x9b9589,.stone,market:false)
        }
        let p=P(325.8,127.5), m=w.tile(p);m.offset=w.survey.height(p)+0.1
        let f=Front(m,p,P(344.3,138.54)-P(326.62,127.34)), g=Front(m,p,P(326.62,127.34)-P(344.3,138.54))
        for q in [f,g] {
            q.box(0,0,1.3,0.06,0.3,2.1,0x23282a);q.panel(0,0.035,1.18,0.36,2.04,0x1c3a36)
            q.sign("ST ANDREWS",1.0,0.16,0.045,1.75,0xeef0ea);q.sign("COURT",0.6,0.13,0.045,1.52,0xeef0ea)
        }
        for x in [-0.6,0.6] {f.rod(f.pos(x,0,-0.2),f.pos(x,0,2.1),0.04,0x23282a,6)}
        m.offset=0
        w.obstacles.append((p,0.7))
    }
}
