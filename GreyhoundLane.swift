import Cocoa
import Foundation
import simd

/// Waitrose, the shops of Greyhound Walk and the flats across Greyhound Lane.
/// Fronts follow photographs, and roofs follow an aerial view. Outlines are as
/// mapped. Heights, and every side that no photograph shows, are estimates.
enum GreyhoundLane {
    static let store=4878581, shops=1038773735, flats=1038748875
    static let brick=0xb97450, tile=0x774736, brown=0x554847, black=0x2b2f35, cream=0xe2dccb, timber=0x49332d, white=0xe8e5da, dark=0x2a2522

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case store:waitrose(w,b)
        case shops:walk(w,b)
        case flats:yeatsLodge(w,b)
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// The outline as walls that run left to right when seen from outside.
    static func sides(_ points:[P])->[(P,P)] {
        var area=0.0
        for (p,q) in zip(points,points.dropFirst()+[points[0]]) {area+=p.x*q.y-q.x*p.y}
        let p=area>0 ? Array(points.reversed()):points
        return Array(zip(p,p.dropFirst()+[p[0]]))
    }
    /// A tiled slope round a flat top, for an outline that runs left to right.
    /// `eave` and `top` are heights above sea level less the map's datum.
    static func skirt(_ s:Shell,_ line:[P],_ inset:Double,_ eave:Double,_ top:Double,_ tint:Int,deck:Int=0x74767a) {
        let n=line.count, e=eave-s.base, t=top-s.base
        let normals=line.indices.map {i->P in let d=normalize(line[(i+1)%n]-line[i]);return P(-d.y,d.x)}
        func moved(_ k:Double)->[P] {
            line.indices.map {i in
                let a=normals[(i+n-1)%n], b=normals[i]
                return line[i]+(a+b)*(k/(1+dot(a,b)))
            }
        }
        let outer=moved(0.35), inner=moved(-inset)
        let low=e-(t-e)*0.35/inset
        for i in line.indices {
            let j=(i+1)%n
            s.face([v(outer[i],low),v(outer[j],low),v(inner[j],t),v(inner[i],t)],tint,V(normals[i].x,1,normals[i].y))
            s.face([v(outer[i],low-0.16),v(outer[j],low-0.16),v(outer[j],low),v(outer[i],low)],black,v(normals[i],0))
            s.face([v(line[i],low-0.15),v(line[j],low-0.15),v(outer[j],low-0.15),v(outer[i],low-0.15)],0xd9d4c6,V(0,-1,0))
            s.ridgeTiles(v(inner[i],t),v(inner[j],t),tint)
        }
        fill(s,inner,t-0.45,deck)
        for i in line.indices {
            let j=(i+1)%n
            s.face([v(inner[i],t-0.45),v(inner[j],t-0.45),v(inner[j],t),v(inner[i],t)],0x6a6660,v(-normals[i],0))
        }
    }
    /// A level surface with any outline.
    static func fill(_ s:Shell,_ line:[P],_ y:Double,_ tint:Int,up:Double=1) {
        var p=line
        func turn(_ a:P,_ b:P,_ c:P)->Double {(b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)}
        var area=0.0
        for (a,b) in zip(p,p.dropFirst()+[p[0]]) {area+=a.x*b.y-b.x*a.y}
        if area<0 {p.reverse()}
        var tries=0
        while p.count>2 && tries<p.count {
            let a=p[p.count-1], b=p[0], c=p[1]
            let ear=turn(a,b,c)>1e-9 && !p.dropFirst(2).dropLast().contains {q in turn(a,b,q)>=0 && turn(b,c,q)>=0 && turn(c,a,q)>=0}
            if ear {s.face([v(a,y),v(b,y),v(c,y)],tint,V(0,up,0));p.removeFirst();tries=0} else {p.append(p.removeFirst());tries+=1}
        }
    }
    /// Dark plate glass, one light after another.
    static func glass(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ lights:Int,_ frame:Int,_ kind:WindowDisplay = .reception,z:Double=0.02,rows:Int=1) {
        let step=(x1-x0)/Double(lights), pr=s.world.residential.share(Front(s.m,s.f.point((x0+x1)/2,max(z,0)),s.u),1.6,"street-kit/greyhound")
        for i in 0..<lights {s.pane(s.f,pr,x0+step*(Double(i)+0.5),step,low,high,1,rows,frame,z,kind)}
    }
    static func pipe(_ s:Shell,_ x:Double,_ high:Double) {s.pipe(x,-0.3,high,dark)}
    /// A course of bricks on end.
    static func soldiers(_ s:Shell,_ x0:Double,_ x1:Double,_ y:Double) {
        s.f.box((x0+x1)/2,0.005,x1-x0,0.03,y,y+0.215,0x984f33)
        var x=x0+0.075
        while x<x1 {s.f.panel(x,0.022,0.012,y,y+0.215,0x7a4634);x+=0.075}
    }

    // MARK: Waitrose

    /// Measured from the south end of the car park front: x runs north along
    /// it and d runs back into the shop. The pitched ranges stand round a flat
    /// roof for the plant, with a round corner at the lane.
    static func waitrose(_ w:World,_ b:Building) {
        let a=P(41.12,-110.84), c=P(55.82,-150.2)
        let floor=w.survey.height(a)+0.06, s=Shell(w,b.id,a,c,rise:floor-w.survey.height((a+c)/2)), f=s.f
        let E=3.45, R=10.75, up=V(0,1,0), hall=2.9     // hall: depth of the open walkway
        let span=8.8, far=41.6, west=31.8, k=(R-E)/span, over=0.35, low=E-k*over
        let cone=P(41,8.65), radius=8.7                // The mapped corner fits this circle within 0.2 m.
        func p(_ x:Double,_ d:Double)->P {s.a+s.u*x+s.back*d}
        func round(_ r:Double,_ t:Double)->P {p(cone.x+r*sin(t),cone.y-r*cos(t))}
        let steps=18, arc=(0...steps).map{Double($0)/Double(steps)*Double.pi/2}

        // Walls. The front stands back behind the walkway.
        let outline=sides(b.points)
        for (q,r) in outline {
            let mid=(q+r)/2, x=dot(mid-a,s.u), d=dot(mid-a,s.back)
            if d<8 && x>1 {continue}   // the walkway and the round corner
            s.face([v(q,-2.6),v(r,-2.6),v(r,E),v(q,E)],brick,v(P(-(r-q).y,(r-q).x),0))
        }
        func wall(_ q:P,_ r:P,_ lo:Double,_ hi:Double,_ tint:Int) {s.face([v(q,lo),v(r,lo),v(r,hi),v(q,hi)],tint,v(P(-(r-q).y,(r-q).x),0))}
        wall(p(0,hall),p(cone.x,hall),-0.2,E,brick)
        let inner=radius-(hall-(cone.y-radius))
        for (t0,t1) in zip(arc,arc.dropFirst()) {wall(round(inner,t0),round(inner,t1),-0.2,E,brick)}
        wall(p(cone.x+inner,cone.y),p(cone.x+inner,17.2),-0.2,E,brick)
        // Terrace: level paving on a brick base, as the car park falls away.
        let rim=[p(0,-0.12),p(cone.x,-0.12)]+arc.map{round(radius+0.12,$0)}+[p(49.75,17.2)]
        fill(s,rim+[p(cone.x+inner,17.2)]+arc.reversed().map{round(inner,$0)}+[p(0,hall)],0,0xaba18e)
        for (q,r) in zip(rim,rim.dropFirst()) where distance(q,r)>0.01 {wall(q,r,-2.6,0,brick)}
        // Boarded ceiling.
        let ceiling=[p(0,-over),p(cone.x,-over)]+arc.map{round(radius+over,$0)}+[p(49.95,17.2),p(cone.x+inner,17.2)]+arc.reversed().map{round(inner,$0)}+[p(0,hall)]
        fill(s,ceiling,low-0.02,0x8a5a3a,up:-1)

        // Roofs: four ranges at one pitch round the plant deck.
        func at(_ x:Double,_ d:Double,_ y:Double)->V {s.at(x,d,y)}
        let nw=far-span, half=span+over
        s.face([at(2*span+over,-over,low),at(cone.x,-over,low),at(cone.x,span,R),at(span,span,R)],tile,up)                          // car park side
        s.face([at(span,-over-0.25,R),at(span,west,R),at(-over,west-half,low),at(-over,-over-0.25,low)],tile,up)                       // south range
        s.face([at(span,-over-0.25,R),at(span,span,R),at(2*span+over,-over,low),at(2*span+over,-over-0.25,low)],tile,up)             // north side of the entrance gable
        s.face([at(nw,span,R),at(nw,west,R),at(far+over,west-half,low),at(far+over,17.5,low)],tile,up)                                // north range
        s.face([at(nw,span,R),at(cone.x,span,R),at(far+over,17.5,low)],tile,up)
        for (x,y) in [(-over,span),(far+over,nw)] {s.face([at(x,west,R),at(y,west,R),at(x,west-half,low)],tile,up)}
        s.face([at(-over,west,R),at(far+over,west,R),at(far+over,west+half,low),at(-over,west+half,low)],tile,up)
        let edge=arc.map{round(radius+over,$0)}+[p(49.95,17.55),p(far+over,17.55)], apex=v(p(cone.x,span),R)
        for (q,r) in zip(edge,edge.dropFirst()) {s.face([v(q,low),v(r,low),apex],tile,up)}
        // Plant deck inside the ridges.
        let ring=[p(span,span),p(nw,span),p(nw,west),p(span,west)]
        fill(s,ring,R-1.3,0x74767a)
        for (q,r) in zip(ring,ring.dropFirst()+[ring[0]]) {
            s.face([v(q,R-1.3),v(r,R-1.3),v(r,R),v(q,R)],0x6a6660,v(p(20.8,20.3)-(q+r)/2,0));s.ridgeTiles(v(q,R),v(r,R),tile)
        }
        s.ridgeTiles(at(span,-over,R),at(span,span,R),tile);s.ridgeTiles(at(nw,span,R),apex,tile)
        s.ridgeTiles(at(-over,west,R),at(far+over,west,R),tile)
        for (x,d,wide,deep,high) in [(14.0,14.0,4.5,3.2,1.5),(23.5,18.5,3.0,5.2,1.1),(15.5,25.5,3.4,2.6,1.7),(27.0,26.5,2.4,2.0,1.3)] {
            f.box(x,-d,wide,deep,R-1.3,R-1.3+high,0xb8bdbe);f.box(x,-d,wide*0.5,deep*0.5,R-1.3+high,R-1.15+high,0x7c8286)
        }
        // Gutters and fascias.
        for (q,r) in [(p(2*span,-over),p(cone.x,-over)),(p(far+over,17.55),p(far+over,west-half)),(p(-over,west-half),p(-over,0))]+zip(edge,edge.dropFirst()) where distance(q,r)>0.01 {
            wall(q,r,low-0.28,low,black);f.rod(v(q,low-0.05),v(r,low-0.05),0.07,black,6)
        }

        // Cupola over the round corner.
        let g=Front(s.m,p(cone.x,span),s.u)
        g.box(0,0,1.5,1.5,R-0.9,R+0.25,0xd8d4c8);g.box(0,0,1.3,1.3,R+0.25,R+1.25,0x8a8d8c)
        for i in 0..<4 {let y=R+0.35+Double(i)*0.22;g.box(0,0,1.4,1.4,y,y+0.07,0xd8d4c8)}
        for (x,z) in [(-0.66,-0.66),(0.66,-0.66),(-0.66,0.66),(0.66,0.66)] {g.box(x,z,0.16,0.16,R+0.25,R+1.3,0xd8d4c8)}
        let cap=[g.pos(-1,-1,R+1.3),g.pos(1,-1,R+1.3),g.pos(1,1,R+1.3),g.pos(-1,1,R+1.3)]
        for i in 0..<4 {s.face([cap[i],cap[(i+1)%4],g.pos(0,0,R+2.15)],brown,up)};s.face(cap,0xd8d4c8,V(0,-1,0))
        g.rod(g.pos(0,0,R+2.1),g.pos(0,0,R+2.6),0.03,black)

        // Eight dormers.
        for i in 0..<8 {s.dormer(20.1+Double(i)*2.72,1.6,3.0,6.35,7.6,0x3a3f45,tile,2,1,frame:0x3a3f45,rise:0.98,deep:2.4,boards:black)}

        // The entrance gable: hung tiles, a black beam, a tall window and more tiles.
        func reach(_ y:Double)->Double {(R-y)/k-0.12}
        func slab(_ lo:Double,_ hi:Double,_ tint:Int,_ z:Double) {
            s.face([f.pos(span-reach(lo),z,lo),f.pos(span+reach(lo),z,lo),f.pos(span+reach(hi),z,hi),f.pos(span-reach(hi),z,hi)],tint,s.out)
        }
        slab(E-0.1,R-0.15,0x854d3d,0.06)
        for y in stride(from:E+0.1,to:6.2,by:0.17) {s.face([f.pos(span-reach(y),0.075,y),f.pos(span+reach(y),0.075,y),f.pos(span+reach(y),0.075,y+0.022),f.pos(span-reach(y),0.075,y+0.022)],0x5f382d,s.out)}
        let sill=6.35, head=9.2, half1=reach(sill)-0.55, half2=reach(head)-0.45
        s.face([f.pos(span-half1,0.09,sill),f.pos(span+half1,0.09,sill),f.pos(span+half2,0.09,head),f.pos(span-half2,0.09,head)],0x344451,s.out)
        glass(s,span-half2-0.35,span-0.12,sill+0.05,head-0.42,2,black,.home,z:0.1,rows:2);glass(s,span+0.12,span+half2+0.35,sill+0.05,head-0.42,2,black,.home,z:0.1,rows:2)
        for sign in [-1.0,1] {
            s.board(P(span+sign*(half1+0.1),sill),P(span+sign*(half2+0.05),head),0.17,0.14,0.1,black)
            for j in 1..<4 {
                let x=half2+(half1-half2)*Double(j)/4, top=head-(x-half2)/(half1-half2)*(head-sill)
                f.box(span+sign*x,0.13,0.09,0.1,sill,top,black)
            }
            s.board(P(span+sign*(half2+(half1-half2)*0.5),(sill+head)/2),P(span,(sill+head)/2),0.17,0.08,0.06,black)
            // Heavy black barge boards.
            s.board(P(span+sign*(half+0.05),low-0.05),P(span,R-0.02),0.62,0.42,0.16,black,below:true)
        }
        f.box(span,0.13,half2*2+0.2,0.1,head-0.05,head+0.09,black);f.box(span,0.13,half1*2+0.25,0.14,sill-0.12,sill+0.02,black);f.box(span,0.14,0.24,0.1,sill,head,black)
        f.sign("Waitrose",5.4,1.05,0.13,4.95,0x86d92f,span,font:NSFont(name:"HelveticaNeue",size:18))
        f.box(span,0.0,2*span+0.2,0.34,E-0.42,E-0.1,black)

        // Brick piers with curved cream braces under the gable.
        let piers=[0.3,4.5,8.8,13.1,17.3]
        func brace(_ x0:Double,_ x1:Double,_ z:Double,_ face:Front,_ springs:Double,_ crown:Double,_ tint:Int) {
            let n=10
            for i in 0..<n {
                let t0=Double(i)/Double(n)*2-1, t1=Double(i+1)/Double(n)*2-1, m=(x0+x1)/2, h=(x1-x0)/2
                func y(_ t:Double)->Double {springs+(crown-springs)*(1-t*t)}
                let q=[face.pos(m+t0*h,z,y(t0)),face.pos(m+t1*h,z,y(t1)),face.pos(m+t1*h,z,low-0.16),face.pos(m+t0*h,z,low-0.16)]
                s.face(q,tint,v(face.n,0));s.face(q.map{$0-v(face.n*0.1,0)},tint,v(-face.n,0))
            }
        }
        for x in piers {f.box(x,-0.12,0.56,0.5,-1.4,E-0.42,brick);f.box(x,-0.12,0.68,0.6,-0.02,0.22,0x8f4f37);f.box(x,-0.12,0.68,0.6,2.3,2.42,cream)}
        for (x0,x1) in zip(piers,piers.dropFirst()) {brace(x0+0.28,x1-0.28,0.0,f,2.42,2.88,cream)}
        // Dark glass behind, with the timber entrance lobby right of the middle.
        func shop(_ x0:Double,_ x1:Double,_ n:Int) {glass(s,x0,x1,0.12,2.65,n,black,.reception,z:0.03-hall)}
        shop(0.6,8.0,4);shop(12.9,17.2,2)
        f.box(10.5,-hall/2-0.35,4.0,hall-0.9,0,2.62,0x5c3a28)
        f.panel(10.5,-0.72,2.5,0.03,2.2,0x1c1d20);glass(s,9.3,11.7,0.05,2.15,2,0x5c3a28,.reception,z:-0.71)
        f.box(10.5,-0.68,4.1,0.12,2.32,2.66,0x4a2e20);f.sign("Welcome",1.2,0.2,-0.6,2.49,0xf2eee2,10.5)
        f.box(12.2,-0.69,0.42,0.05,0.75,1.65,0xf0ece0)
        // Trolleys nested by the wall, and flowers on a stand.
        for row in 0..<2 {for i in 0..<7 {
            let x=1.3+Double(i)*0.3, z = -1.35-Double(row)*0.7
            f.box(x,z,0.03,0.5,0.52,0.98,0xb8bdbe);f.box(x,z,0.8,0.5,0.5,0.53,0xa9afb6)
            for q in [-0.25,0.25] {f.rod(f.pos(x+0.35,z+q,0.05),f.pos(x+0.1,z+q,0.98),0.012,0xa9afb6,4)}
            f.box(x+0.06,z,0.05,0.5,0.96,1.01,0x4a8a34)
        }}
        for (i,x) in [5.6,6.3,7.0].enumerated() {
            f.box(x,-0.95,0.6,0.5,0,0.42+Double(i%2)*0.25,0x3a3f45)
            s.leaves([(x-0.12,-0.95,0.62+Double(i%2)*0.25),(x+0.14,-0.9,0.6+Double(i%2)*0.25)],0.2,30,[0x4c6b35,0xd9b13f,0xc23b5e,0xe8e1ea,0xe08a3a])
        }
        for x in [2.4,6.6,10.9,15.2] {let h=w.survey.height(f.point(x,0.75))-s.base;f.rod(f.pos(x,0.75,h),f.pos(x,0.75,h+0.95),0.09,0xe6e4dc,10)}

        // The walkway: white posts, curved white boards and railings.
        func post(_ q:P,_ face:Front) {
            let t=Front(s.m,q,face.u);t.box(0,0,0.2,0.2,0,low-0.15,0xe6e4dc);t.box(0,0,0.3,0.3,0,0.18,0xe6e4dc);t.box(0,0,0.28,0.28,2.3,2.38,0xe6e4dc)
        }
        func bay(_ q:P,_ r:P,rail:Bool) {
            let l=distance(q,r), t=Front(s.m,(q+r)/2,r-q)
            brace(-l/2,l/2,0.05,t,2.45,2.95,0xe6e4dc)
            guard rail else {return}
            for y in [0.12,1.02] {t.box(0,0,l,0.05,y,y+0.05,0x5a5d60)}
            var x = -l/2+0.13
            while x<l/2 {t.box(x,0,0.02,0.02,0.15,1.03,0x5a5d60);x+=0.13}
        }
        let line=stride(from:17.6,through:41.01,by:2.925).map{p($0,0.12)}
        for q in line.dropFirst() {post(q,f)}
        for (i,(q,r)) in zip(line,line.dropFirst()).enumerated() {bay(q,r,rail:i != 3)}   // One gap for the steps.
        let bend=(0...5).map{round(radius-0.12,Double($0)*Double.pi/10)}+[p(49.6,13),p(49.6,17.0)]
        for q in bend.dropFirst() {post(q,Front(s.m,q,q-p(cone.x,cone.y)))}
        for (q,r) in zip(bend,bend.dropFirst()) {bay(q,r,rail:true)}
        let sx=17.6+2.925*3.5
        for i in 0..<4 {let h=w.survey.height(f.point(sx,1))-s.base, y=h*Double(i+1)/4;f.box(sx,0.27+Double(i)*0.3,2.5,0.32,h-0.3,y,0x9a8f80)}
        // Shop windows along the walkway, then the round corner's own door and windows.
        for i in 0..<8 where i != 7 {let x=19.2+Double(i)*2.925;shop(x-1.15,x+1.15,2)}
        for (t,wide,door) in [(0.14,1.7,false),(0.42,1.05,true),(0.66,1.5,false),(1.0,1.9,false),(1.32,1.7,false)] {
            let q=round(inner+0.04,t), tangent=normalize(round(inner,t+0.01)-round(inner,t-0.01))
            let o=q-tangent*(wide/2), c=Shell(w,b.id,o,o+tangent*wide,rise:s.base-w.survey.height(o+tangent*(wide/2)))
            c.f.box(wide/2,-0.1,wide+0.16,0.3,door ? 0:0.35,2.5,0x5a3524)
            if door {c.door(wide/2,0.95,2.35,0x6a3a28,0x5a3524,glazed:0.6,light:false,z:0.06,room:.reception);c.f.box(wide/2,0.1,1.1,0.05,2.36,2.62,0x3f9cc0);c.f.sign("Hearing Care",0.95,0.16,0.14,2.49,0xffffff,wide/2)}
            else {glass(c,0,wide,0.45,2.42,2,0x5a3524,.reception,z:0.07)}
            c.done()
        }
        let t=0.29, q=round(inner+0.03,t), tangent=normalize(round(inner,t+0.01)-round(inner,t-0.01)), poster=Front(s.m,q,tangent)
        poster.box(0,0.03,0.72,0.06,0.45,2.45,dark);poster.panel(0,0.065,0.62,0.95,2.38,0x3f9cc0);poster.panel(0,0.065,0.62,0.52,0.95,0xa8307a)
        poster.sign("ASTON",0.5,0.14,0.075,2.2,0xffffff);poster.sign("HEARING",0.5,0.12,0.075,2.02,0xffffff)
        for i in 0..<9 {poster.panel(-0.03,0.07,0.42-Double(i%3)*0.05,1.1+Double(i)*0.09,1.125+Double(i)*0.09,0xe8f2f5)}
        // Low hedge on the terrace edge round the corner.
        for (t0,t1) in zip(arc,arc.dropFirst()).dropFirst(3) {
            let q=round(radius+0.5,t0), r=round(radius+0.5,t1), h=Front(s.m,(q+r)/2,r-q), g=w.survey.height((q+r)/2)-s.base
            h.box(0,0.38,distance(q,r)+0.05,0.24,g-0.4,g+0.55,brick);h.box(0,0,distance(q,r)+0.08,0.6,g-0.2,g+1.05+0.04*sin(t0*40),0x4c6b35)
            w.barrier(q,r,0.3)
        }

        // Greyhound Lane side: the big gable with the second sign.
        let north=Shell(w,b.id,p(far,17.2),p(far,56.5),rise:s.base-w.survey.height(p(far,36.85))), nf=north.f, m=west-17.2
        north.face([nf.pos(m-half+over,0.03,E),nf.pos(m+half-over,0.03,E),nf.pos(m,0.03,R-0.1)],0x854d3d,north.out)
        for sign in [-1.0,1] {north.board(P(m+sign*(half+0.05),low-0.05),P(m,R-0.02),0.5,0.4,0.16,black,below:true)}
        nf.box(m,0.05,2*span,0.16,E-0.25,E+0.02,black)
        nf.sign("Waitrose",4.6,0.9,0.08,5.2,0x86d92f,m,font:NSFont(name:"HelveticaNeue",size:18))
        for x in stride(from:0.4,through:north.w,by:4.35) {nf.box(x,0.08,0.5,0.2,-2.6,E-0.3,0x9f4f37)}
        nf.box(north.w/2,0.03,north.w,0.1,-2.6,-0.9,0x8f4f37)
        for i in 0..<9 {
            let x=2.6+Double(i)*4.35, h=w.survey.height(nf.point(x,1))-s.base
            if i==1 {nf.panel(x,0.05,1.9,h,h+2.2,0x4a4f55);nf.panel(x,0.055,0.03,h,h+2.2,black);continue}
            // Blind panels: the wall has no shop windows on this side.
            nf.box(x,0.02,3.2,0.05,E-0.75,E-0.62,0x8f4f37);nf.box(x,0.02,3.2,0.05,0.2,0.33,0x8f4f37)
        }
        north.done()
        // South gable end of the same range.
        s.face([at(0,west-half+over,E),at(0,west+half-over,E),at(0,west,R-0.1)],0x854d3d,v(-s.u,0))
        s.face([at(far,17.2,E),at(far,west-half,E),at(far,west-half,low),at(far,17.2,low)],brick,v(s.u,0))

        // Lower ranges round the service yard.
        let yard=[p(0,58.5),p(10.7,58.5),p(14.7,69.3),p(30.2,62.6),p(far,56.5),p(far,36),p(0,36)]
        skirt(s,Array(sides(yard).map(\.0)),4.4,s.base+E,s.base+E+k*4.4,tile)
        let deck=E+k*4.4
        f.box(13,-46.5,4.6,25,deck-0.6,deck+0.35,0xd9dcdc)
        for i in 0..<12 {f.box(13,-35.5-Double(i)*2,4.7,0.08,deck+0.35,deck+0.4,0xb8bdbe)}
        for (x,d) in [(24.0,44.0),(29.0,44.0),(29.0,50.0)] {f.box(x,-d,3.6,4.2,deck-0.45,deck+0.7,0xb8bdbe);f.box(x,-d,1.2,3.6,deck+0.7,deck+0.85,0x7c8286)}
        let dock=Shell(w,b.id,p(14.7,69.3),p(10.7,58.5),rise:0.02), dh=s.base-dock.base
        dock.f.box(dock.w/2,0.04,4.6,0.1,0,dh+2.7,black);dock.f.panel(dock.w/2,0.1,4.2,0,dh+2.5,0x9aa0a4)
        for y in stride(from:0.2,to:dh+2.4,by:0.2) {dock.f.panel(dock.w/2,0.105,4.2,y,y+0.03,0x7d8387)}
        dock.done()
        s.done()
    }

    // MARK: Greyhound Walk

    /// x runs along the walk from the café towards Waitrose, z towards the walk.
    static let near=P(8.21,-48.9), far=P(16.38,-68.98)
    static func shop(_ x:Double,_ z:Double)->P {let u=normalize(far-near);return near+u*x+P(-u.y,u.x)*z}
    static func walk(_ w:World,_ b:Building) {
        let o=near, end=far, u=normalize(end-o), n=P(-u.y,u.x)
        func p(_ x:Double,_ z:Double)->P {o+u*x+n*z}
        let s=Shell(w,b.id,o,end), E=5.15, R=8.35, ridge = -3.5, base=s.base, up=V(0,1,0)
        // Everything shares one roof; the ground falls a metre along the walk.
        func y(_ q:Shell,_ h:Double)->Double {h+base-q.base}
        for (q,r) in sides(b.points) {
            // Umberto's has a doorway set back into the shop.
            let open=dot((q+r)/2-o,n)>1.8 && dot((q+r)/2-o,u)>49
            let foot=open ? 2.2:-1.8
            s.face([v(q,foot),v(r,foot),v(r,E),v(q,E)],brick,v(P(-(r-q).y,(r-q).x),0))
        }
        func slope(_ x0:Double,_ x1:Double,_ z:Double) {
            let k=(R-E)/(z-ridge), low=E-k*0.32
            s.face([v(p(x0,z+0.32),low),v(p(x1,z+0.32),low),v(p(x1,ridge),R),v(p(x0,ridge),R)],brown,up)
            s.face([v(p(x0,z+0.32),low-0.14),v(p(x1,z+0.32),low-0.14),v(p(x1,z+0.32),low),v(p(x0,z+0.32),low)],dark,v(n,0))
            s.face([v(p(x0,z),low-0.13),v(p(x1,z),low-0.13),v(p(x1,z+0.32),low-0.13),v(p(x0,z+0.32),low-0.13)],0x6b5548,V(0,-1,0))
            s.f.rod(v(p(x0,z+0.38),low-0.04),v(p(x1,z+0.38),low-0.04),0.055,dark,6)
        }
        slope(-0.05,47.6,0);slope(47.6,55.7,2.05);slope(55.7,62.5,0.2)
        s.face([v(p(-0.05,-7.0),E-0.2),v(p(62.5,-7.0),E-0.2),v(p(62.5,ridge),R),v(p(-0.05,ridge),R)],brown,up)
        s.ridgeTiles(v(p(0,ridge),R),v(p(62.4,ridge),R),brown)
        for (x,d) in [(0.0,-1.0),(62.4,1.0)] {s.face([v(p(x,-6.75),E),v(p(x,0.2),E),v(p(x,ridge),R)],brick,v(u*d,0))}
        for (x,d) in [(47.6,-1.0),(55.7,1.0)] {
            s.face([v(p(x,0),E),v(p(x,2.05),E),v(p(x,ridge),R)],brick,v(u*d,0))
        }
        for (x,z) in [(0.06,0.3),(32.0,0.3),(47.6,2.3),(55.7,2.3)] {   // Raised party walls between the roofs.
            let k=(R-E)/(z-0.3-ridge), q=[v(p(x,z),E-k*0.3+0.16),v(p(x,ridge),R+0.16)]
            for d in [-0.1,0.1] {let c=q.map{$0+v(u*d,0)};s.face([c[0]-V(0,0.3,0),c[0],c[1],c[1]-V(0,0.3,0)],0x7a4634,v(u*d,0))}
            s.face([q[0]-v(u*0.1,0),q[0]+v(u*0.1,0),q[1]+v(u*0.1,0),q[1]-v(u*0.1,0)],0x6b5548,up)
        }
        // The corner shop turns under a hipped roof with a small timber lantern.
        let turn=[p(21.7,0),p(24.65,3.06),p(29.02,3.07),p(31.99,0.1)], top=v(p(26.8,ridge),R)
        for (q,r) in zip(turn,turn.dropFirst()) {
            let d=normalize(r-q), g=P(-d.y,d.x)*0.32
            s.face([v(q+g,E-0.15),v(r+g,E-0.15),top],brown,up);s.face([v(q+g,E-0.3),v(r+g,E-0.3),v(r+g,E-0.15),v(q+g,E-0.15)],dark,v(g,0))
            s.face([v(q,E-0.28),v(r,E-0.28),v(r+g,E-0.28),v(q+g,E-0.28)],0x6b5548,V(0,-1,0))
        }
        let lantern=Front(s.m,p(26.7,ridge),u)
        lantern.box(0,0,1.5,1.5,R-0.9,R+0.75,timber);for sx in [-1.0,1] {lantern.panel(sx*0.35,0.76,0.55,R+0.0,R+0.6,0x344451)}
        let hat=[lantern.pos(-0.95,-0.95,R+0.75),lantern.pos(0.95,-0.95,R+0.75),lantern.pos(0.95,0.95,R+0.75),lantern.pos(-0.95,0.95,R+0.75)]
        for i in 0..<4 {s.face([hat[i],hat[(i+1)%4],lantern.pos(0,0,R+1.6)],brown,up)}

        /// A timber-framed window that juts out over a shop, under its own gable.
        func jetty(_ s:Shell,_ x:Double,_ wide:Double,paint:Int=timber,panel:Int=white) {
            let f=s.f, z=0.62, lo=y(s,2.95), mid=y(s,3.95), hi=y(s,5.35), peak=y(s,7.0), l=x-wide/2, r=x+wide/2
            f.box(x,z/2,wide,z,lo,hi,panel)
            s.gable(l,r,hi,peak,3.2,brown,panel,boards:paint,z:z,over:0.22)
            f.box(x,z/2,wide+0.1,z+0.1,lo-0.12,lo+0.1,paint);f.box(x,z/2,wide+0.06,z+0.06,hi-0.08,hi+0.06,paint);f.box(x,z/2,wide+0.06,z+0.06,mid-0.12,mid,paint)
            for q in [l+0.06,r-0.06] {f.box(q,z,0.13,0.05,lo,hi,paint);f.box(q,0.12,0.14,0.1,lo,hi,paint)}
            for q in [-0.22,0.22] {f.box(x+q*wide,z,0.1,0.04,lo,mid,paint)}
            glass(s,l+0.12,r-0.12,mid,hi-0.08,3,paint,.home,z:z+0.02)
            f.box(x,z+0.02,0.1,0.04,hi,peak-0.25,paint)
            for q in [-1.0,1] {f.box(x+q*wide*0.24,z+0.02,0.09,0.04,hi,hi+(peak-hi)*0.45,paint)}
        }
        func upper(_ s:Shell,_ x:Double,_ lo:Double=3.72,_ hi:Double=4.92) {
            glass(s,x-0.46,x+0.46,y(s,lo),y(s,hi),1,dark,.home);s.f.box(x,0.05,1.06,0.14,y(s,lo)-0.12,y(s,lo),0x8f4f37)
        }
        func render(_ s:Shell,_ x0:Double,_ x1:Double) {s.f.panel((x0+x1)/2,0.02,x1-x0,y(s,3.35),y(s,E-0.12),white);s.f.box((x0+x1)/2,0.03,x1-x0,0.06,y(s,3.28),y(s,3.38),timber)}

        // Nos 3–4, Ivan R Cammack, below two timber gables.
        let one=s, f=s.f
        f.panel(0.6,0.015,1.2,-0.6,E-0.2,0x8f4f37);pipe(s,1.1,E-0.3)
        render(s,1.25,12.7)
        f.box(3.4,0.02,4.1,0.08,-0.4,2.6,dark)
        glass(s,1.45,2.75,0.85,2.45,1,dark,.reception,z:0.07);glass(s,4.05,5.35,0.85,2.45,1,dark,.reception,z:0.07)
        s.door(3.4,1.0,2.4,0x2f5a3c,0x2f5a3c,glazed:0.45,light:false,z:0.06,room:.reception)
        f.box(3.4,0.07,4.2,0.12,2.58,3.24,0xf0ece2)
        f.sign("Ivan R Cammack",3.1,0.3,0.14,3.02,0x853d3c,3.4,font:NSFont(name:"Georgia-Italic",size:18));f.sign("Optometrists",1.7,0.2,0.14,2.74,0x853d3c,3.4,font:NSFont(name:"Georgia-Italic",size:18))
        for (x,wide) in [(7.2,2.5),(10.3,2.3)] {
            glass(s,x-wide/2+0.05,x+wide/2-0.05,0.55,2.45,1,dark,.fabrics);f.box(x,0.08,wide+0.1,0.2,0.4,0.52,0x8f4f37);f.box(x,0.03,wide+0.1,0.1,2.45,2.58,dark)
            jetty(s,x,wide)
        }
        s.hanging(8.75,2.5,0.62,0.5,0xf0ece2,["Ivan R","Cammack"],0x853d3c,reach:0.12,scroll:false)
        s.door(12.05,0.9,2.3,0xb9c4cc,0xeeeae0,glazed:0.5,light:false,room:.reception);f.box(12.05,0.05,1.15,0.08,2.5,3.1,0xf0ece2)

        // No. 5, Spear Travels, in plain brick.
        pipe(s,12.75,E-0.3)
        for x in [14.7,16.6] {upper(s,x)}
        soldiers(s,12.95,21.6,2.62)
        for (x0,x1) in [(14.0,15.35),(16.05,17.95)] {glass(s,x0,x1,0.5,2.55,1,dark,.property);f.box((x0+x1)/2,0.08,x1-x0+0.12,0.2,0.36,0.48,0x8f4f37)}
        f.box(15.95,0.06,4.3,0.1,2.95,3.52,0xf0ece2);f.box(15.95,0.05,4.4,0.08,2.9,3.57,0xb9b4a8)
        f.sign("SPEAR",1.5,0.3,0.12,3.31,0x1f3a8a,15.7);f.sign("TRAVELS",1.35,0.15,0.12,3.06,0xb03a3a,15.7);f.circle(16.95,0.125,3.24,0.2,0x1f4fb0)
        f.box(19.95,0.02,2.6,0.08,-0.4,2.6,dark);glass(s,18.75,19.55,0.85,2.45,1,dark,.property,z:0.07);glass(s,20.75,21.2,0.85,2.45,1,dark,.property,z:0.07)
        s.door(20.15,0.98,2.35,0x1f4fb0,dark,glazed:0.7,light:false,z:0.06,room:.reception)
        pipe(s,21.5,E-0.3)

        // No. 6 on the corner, with arched openings.
        for (i,(q,r)) in zip(turn,turn.dropFirst()).enumerated() {
            let c=Shell(w,b.id,q,r), x=c.w/2, wide=i==1 ? 1.9:2.35, low=i==1 ? 0.02:0.5, g=c.f, spring=2.2, rise=0.5
            for q in [x-0.75,x+0.75] {upper(c,q)}
            let pts=(0...12).map{k->(Double,Double) in let t=Double(k)/6-1;return (x+t*wide/2,spring+rise*(1-t*t))}
            soldiers(c,0.02,x-wide/2-0.25,2.15);soldiers(c,x+wide/2+0.25,c.w-0.02,2.15)
            for (m0,m1) in zip(pts,pts.dropFirst()) {
                c.face([g.pos(m0.0,0.03,spring-0.1),g.pos(m1.0,0.03,spring-0.1),g.pos(m1.0,0.03,m1.1),g.pos(m0.0,0.03,m0.1)],0x344451,c.out)
                c.board(P(m0.0,m0.1+0.02),P(m1.0,m1.1+0.02),0.08,0.12,0.08,dark)
                c.board(P(m0.0,m0.1+0.2),P(m1.0,m1.1+0.2),0.03,0.24,0.03,0x984f33)
            }
            if i==1 {
                glass(c,x-wide/2,x+wide/2,low,spring,2,dark,.clothes,z:0.04)
                for q in [-0.09,0.09] {g.rod(g.pos(x+q,0.16,0.9),g.pos(x+q,0.16,1.3),0.014,0xb4b8ba)}
            } else {glass(c,x-wide/2,x+wide/2,low,spring,1,dark,.clothes,z:0.04);g.box(x,0.08,wide+0.1,0.2,low-0.14,low,0x8f4f37)}
            if i==0 {c.pipe(c.w-0.1,-0.3,y(c,E)-0.35,0xc9c5ba)}
            c.done()
        }
        one.done()

        // No. 7, the charity shop, and No. 8, Planet Health & Organics.
        let two=Shell(w,b.id,p(32.0,0.11),p(47.55,0.14)), t=two.f
        render(two,0.1,15.4)
        t.box(3.1,0.08,4.9,0.16,2.62,3.3,0x2b3448);t.sign("SO",0.75,0.42,0.17,2.97,0xe0a92e,1.75);t.sign("THAME",1.6,0.3,0.17,2.97,0xf5f4ef,3.3)
        two.display(0.75,5.45,0.42,2.6,2,dark,.fabrics,riser:brick)
        t.box(6.35,0.03,0.5,0.05,1.2,2.1,0x2b3448);t.sign("SO",0.3,0.16,0.065,1.93,0xe0a92e,6.35);t.sign("THAME",0.36,0.08,0.065,1.77,0xf5f4ef,6.35)
        two.hanging(6.6,2.45,0.7,0.62,0x2b3448,["SO","THAME"],0xe0a92e,reach:0.12,scroll:false)
        t.box(8.2,0.02,2.1,0.08,-0.4,2.6,dark);glass(two,7.2,7.7,0.3,2.45,1,dark,.fabrics,z:0.07);glass(two,8.7,9.2,0.3,2.45,1,dark,.fabrics,z:0.07)
        two.door(8.2,0.98,2.4,dark,dark,glazed:0.6,light:false,z:0.06,room:.fabrics)
        jetty(two,8.2,2.5);pipe(two,9.9,y(two,E)-0.3)
        let plum=0x5c2a2e
        t.box(12.0,0.02,2.2,0.08,-0.4,2.6,plum);glass(two,10.95,11.95,0.35,2.45,1,plum,.chocolate,z:0.07)
        two.door(12.5,0.95,2.4,plum,plum,glazed:0.9,light:false,z:0.06,room:.chocolate);soldiers(two,10.7,13.3,2.62)
        jetty(two,12.0,2.4)
        two.display(13.6,15.35,0.5,2.5,1,plum,.chocolate,riser:brick)
        t.box(14.5,0.07,1.9,0.12,2.6,3.2,0xefe9d8);t.circle(14.5,0.135,2.95,0.2,0x9a2f3c);t.sign("planet",0.62,0.2,0.145,2.95,0xffffff,14.5);t.sign("health & organics",1.3,0.12,0.14,2.68,0x9a2f3c,14.5)
        two.aboard(13.0,0.55,0x26282a,["Planet","Health","& Organics"])
        two.done()

        // The return wall, then No. 9, Umberto's.
        let step=Shell(w,b.id,p(47.6,0.15),p(47.58,2.0))
        glass(step,0.45,1.45,0.9,2.3,1,dark,.chocolate);step.awning(0.35,1.55,2.65,0.5,0.25,0x1f5a48);upper(step,0.95);step.done()
        let three=Shell(w,b.id,p(47.6,2.05),p(55.7,2.05)), h=three.f, green=0x1f5a48
        h.panel(4.05,0.02,8.0,y(three,3.35),y(three,E-0.12),white)
        for x in [0.1,1.5,6.6,8.0] {h.box(x,0.03,0.15,0.08,y(three,3.3),y(three,E-0.12),timber)}
        h.box(4.05,0.05,8.1,0.1,y(three,3.22),y(three,3.38),timber)
        h.box(4.05,0.1,7.9,0.22,2.62,3.2,green);h.sign("UMBERTO’S",2.3,0.32,0.22,2.91,0xe6c878,4.05,font:NSFont(name:"Georgia-Bold",size:18));h.box(4.05,0.14,8.0,0.32,3.2,3.27,0x164034)
        three.display(0.15,3.05,0.55,2.55,2,plum,.chocolate,riser:brick);three.lobby(3.05,5.05,0.9,0.55,2.55,plum,plum,.chocolate,riser:brick);three.display(5.05,7.95,0.55,2.55,2,plum,.chocolate,riser:brick)
        jetty(three,4.05,2.8);three.done()

        // No. 10, Gallant Menswear, beside Waitrose.
        let four=Shell(w,b.id,p(55.7,0.2),p(62.36,0.2)), j=four.f, slate=0x3d4654
        pipe(four,0.2,y(four,E)-0.3)
        j.box(2.4,0.02,2.2,0.08,-0.4,2.45,0x33373d);glass(four,1.35,1.9,0.2,2.3,1,0x33373d,.clothes,z:0.07);glass(four,2.9,3.45,0.2,2.3,1,0x33373d,.clothes,z:0.07)
        four.door(2.4,0.95,2.3,0x33373d,0x33373d,glazed:0.5,light:false,z:0.06,room:.clothes)
        jetty(four,2.4,2.4,paint:0x5b6067,panel:0xd9d8d2)
        four.display(4.1,6.45,0.5,2.45,1,0x33373d,.clothes,riser:brick)
        j.box(5.3,0.08,2.6,0.14,2.62,3.35,slate);j.sign("GALLANT",1.8,0.27,0.16,3.03,0xf0ece2,5.3,font:NSFont(name:"Georgia-Bold",size:18));j.sign("MENSWEAR",0.9,0.09,0.16,2.77,0xf0ece2,5.3)
        four.done()

        // End wall towards Waitrose, and the plain back.
        let north=Shell(w,b.id,p(62.38,0.2),p(62.4,-6.6));for x in [2.2,4.6] {upper(north,x)};north.done()
        let back=Shell(w,b.id,p(62.4,-6.75),p(13.5,-6.75));for x in stride(from:3.0,to:back.w-1,by:5.2) {upper(back,x)};back.done()
    }
    /// The brick wall beside the café, which the game had given to the optician.
    static func beside(_ w:World,_ f:Front) {
        let half=3.6, s=Shell(w,Greyhound.id,f.point(-half,0.05),f.point(half,0.05),rise:Greyhound.rise)
        for x in [1.7,5.5] {s.window(x,1.3,0.85,2.35,3,3,0xe6e1d3,head:.brick,trim:0x984f33)}
        s.done()
    }
    /// Stone flags in front of the shops, as far as the mapped path and round
    /// to the entrance of Waitrose.
    static func ground(_ w:World) {
        let o=P(8.21,-48.9), u=normalize(P(16.38,-68.98)-o), n=P(-u.y,u.x)
        func p(_ x:Double,_ z:Double)->P {o+u*x+n*z}
        func flags(_ q:[P],_ h:Double=0.11) {LocalStreets.pave(w,q,h,0xaba18e,.stone,market:false)}
        for (x0,x1,z0,z1) in [(21.7,26.8,0.0,5.6),(26.8,32.0,0.0,5.4),(32.0,40.0,0.1,5.2),(40.0,47.6,0.1,5.0),(47.6,55.7,2.0,5.4),(55.7,62.4,0.1,6.6),(62.4,69.0,-7.0,7.4)] {
            let count=max(1,Int((x1-x0)/2.5))
            for i in 0..<count {let a=x0+(x1-x0)*Double(i)/Double(count), b=x0+(x1-x0)*Double(i+1)/Double(count);flags([p(a,z0),p(b,z0),p(b,z1),p(a,z1)])}
        }
        let a=P(41.12,-110.84), v=normalize(P(55.82,-150.2)-a), out=P(-v.y,v.x)
        for i in 0..<16 {let x = -1.5+Double(i)*2.7;flags([a+v*x+out*0.1,a+v*(x+2.7)+out*0.1,a+v*(x+2.7)+out*1.1,a+v*x+out*1.1],0.09)}
        // The apron between the entrance, the walk and the car park.
        for i in 0..<4 {let x = -1.5+Double(i)*2.4;flags([a+v*x+out*1.1,a+v*(x+2.4)+out*1.1,a+v*(x+2.4)+out*4.9,a+v*x+out*4.9],0.09)}
    }

    // MARK: Yeats Lodge

    enum Part {case gable, dormers(Int)}
    static func yeatsLodge(_ w:World,_ b:Building) {
        let red=0xa65a3f, buff=0xd5a679, slate=0x4e5056, clay=0x854d3d, stone=0xd9cbab, drive=w.drivePlans[b.id]
        /// Two full storeys under the eaves and a third in the roof.
        func block(_ line:[P],_ floor:Double,_ tint:Int,_ inset:Double=4.2) {
            let l=Array(sides(line).map(\.0)), s=Shell(w,b.id,l[0],l[1],rise:0)
            for (q,r) in sides(line) {
                // The walls stop at both sides of the covered drive.
                let c=drive?.trim(q,toward:r) ?? q, d=drive?.trim(r,toward:q) ?? r
                s.face([v(c,floor-3-s.base),v(d,floor-3-s.base),v(d,floor+5.75-s.base),v(c,floor+5.75-s.base)],red,v(P(-(r-q).y,(r-q).x),0))
            }
            if let drive, line.contains(drive.runs[0].a) {w.coveredDrives(drive,b,s.m,floor+5.75-s.base,red,fascia:false)}
            skirt(s,l,inset,floor+5.75,floor+9.5,tint);s.done()
        }
        func front(_ q:P,_ r:P,_ floor:Double,_ parts:[(Double,Int,Int,Part)]) {
            let s=Shell(w,b.id,q,r,rise:floor-w.survey.height((q+r)/2)), f=s.f, total=parts.map(\.0).reduce(0,+)
            var x=0.0
            func window(_ x:Double,_ y:Double,_ wide:Double,_ tint:Int) {
                s.window(x,wide,y,y+1.3,2,1,0xf0eee8,head:.brick,trim:tint==buff ? 0xa65a3f:0x8f4f37,sill:stone)
            }
            for (k,wall,roof,part) in parts {
                let wide=k/total*s.w, mid=x+wide/2, n=max(1,Int((wide/3).rounded())), z=0.12
                f.box(mid,z/2,wide-0.04,z,-3,5.7,wall);f.box(mid,z/2+0.02,wide-0.02,z,2.82,2.97,wall==buff ? red:stone)
                func row(_ y:Double) {for i in 0..<n {let q=x+wide*(Double(i)+0.5)/Double(n);s.window(q,n==1 ? 1.5:1.2,y,y+1.3,2,1,0xf0eee8,head:.brick,trim:wall==buff ? red:0x8f4f37,sill:stone,z:z+0.02)}}
                row(0.85);row(3.7)
                switch part {
                case .gable:
                    let peak=min(9.35,5.7+wide*0.5)
                    s.gable(x+0.05,x+wide-0.05,5.7,peak,4.4,roof,wall,z:z,over:0.3)
                    s.window(mid,1.25,6.15,7.3,2,1,0xf0eee8,head:.brick,trim:wall==buff ? red:0x8f4f37,sill:stone,z:z+0.02)
                case .dormers(let count):
                    for i in 0..<count {s.dormer(x+wide*(Double(i)+0.5)/Double(count),1.7,0.75,6.35,7.45,0x5a5f66,roof,2,1,frame:0xf0eee8,rise:0.75,deep:2.4)}
                }
                pipe(s,x+0.08,5.6);x+=wide
            }
            s.done()
        }
        let q=b.points, south=w.survey.height(P(44,-177))+0.25, west=w.survey.height(P(18.5,-215))+0.2
        block([q[8],q[7],q[6],q[11],q[10],q[9]],south,clay,3.2)
        block([q[1],q[2],q[3],P(35.25,-202.4)],west,slate)
        block([q[12],q[13],q[0],P(35.2,-202.3),q[4],q[5]],west+0.5,slate,3.0)
        for (a,c) in [(q[0],drive?.trim(q[13],toward:q[0]) ?? q[13]),(q[12],q[11])] where distance(a,c)>2 {front(a,c,west+0.5,[(1,red,slate,.dormers(0))])}
        // Facing the lane and Waitrose, from the corner eastwards.
        front(q[8],q[7],south,[(6.4,buff,slate,.gable),(9.5,red,clay,.dormers(3)),(6.2,red,clay,.gable),(10.6,red,clay,.dormers(3)),(6.4,buff,slate,.gable)])
        front(q[10],q[9],south,[(1,red,clay,.dormers(2))])
        front(q[11],q[10],south,[(1,red,slate,.gable)])
        // Down the lane to the roundabout, from its far end back to the corner.
        front(q[2],q[1],west,[(6.6,red,slate,.gable),(8.4,buff,slate,.dormers(2)),(6.6,red,clay,.gable),(8.2,red,slate,.dormers(3)),(6.4,red,clay,.gable)])
        front(q[3],q[2],west,[(1,red,slate,.gable),(1,buff,slate,.dormers(2)),(1,red,slate,.gable)])
        front(q[7],q[6],south,[(1,red,clay,.gable),(1,red,clay,.gable)])
        front(q[6],P(35.6,-193.8),south,[(1,red,clay,.dormers(3)),(1,red,clay,.gable),(1,red,clay,.dormers(3))])
        front(P(35.3,-203),q[3],west,[(1,red,slate,.gable),(2,red,slate,.dormers(4)),(1,buff,slate,.gable),(1,red,slate,.dormers(3))])
        // Garden wall with a hedge behind it.
        func hedge(_ line:[P]) {
            for (a,c) in zip(line,line.dropFirst()) {
                let count=max(1,Int(distance(a,c)/2.4))
                for i in 0..<count {
                    let p=a+(c-a)*(Double(i)/Double(count)), r=a+(c-a)*(Double(i+1)/Double(count)), m=w.tile(p), g=Front(m,(p+r)/2,r-p), l=distance(p,r)
                    m.offset=w.survey.height((p+r)/2)
                    g.box(0,0,l+0.02,0.24,-0.5,0.62,red);g.box(0,0,l+0.02,0.32,0.62,0.7,0x8f4f37)
                    g.box(0,-0.55,l+0.04,0.7,-0.3,1.05+0.05*sin(Double(i)*2.3),0x4c6b35);m.offset=0
                }
                w.barrier(a,c,0.15)
            }
        }
        hedge([P(26.5,-176.4),P(44.5,-174.9),P(62.5,-173.5)])
    }
}
