import Foundation
import simd

/// Three care homes and three offices. Windmill Place, Cuttlebrook Hall,
/// Meadowcroft and 47 Aylesbury Road follow photographs of their main fronts.
/// The offices beside the Aylesbury Road junction follow an aerial view.
/// All heights here are above the mean ground under the building.
enum CareAndOffices {
    static let white=0xeeeae0, black=0x2a2b2e, cream=0xe9e5d9, buff=0xd5a679, slate=0x4e5056

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case 1037310075:windmill(w,b)
        case 9600000060:cuttlebrook(w,b)
        case 804890779:meadowcroft(w,b)
        case 734231216:headOffice(w,b)
        case 734231215:warehouse(w,b)
        case 734232495:hippedOffices(w,b)
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// One shell for each side of a plan, all measured from the same level.
    /// The map lists these corners so that a side runs left to right from outside.
    static func sides(_ w:World,_ b:Building,_ p:[P],_ each:(Int,Shell)->Void) {
        let ground=w.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))+0.02
        for i in p.indices {
            let s=Shell(w,b.id,p[i],p[(i+1)%p.count]);s.m.offset=ground
            each(i,s);s.done()
        }
    }
    /// The plan moved inwards by `d`, or outwards when negative.
    static func inset(_ p:[P],_ d:Double)->[P] {
        func out(_ a:P,_ b:P)->P {let u=normalize(b-a);return P(-u.y,u.x)}
        return p.indices.map {i in
            let q=p[i], n=out(p[(i+p.count-1)%p.count],q), m=out(q,p[(i+1)%p.count])
            return q-(n+m)*(d/(1+dot(n,m)))
        }
    }
    static func level(_ s:Shell,_ p:[P],_ y:Double,_ tint:Int) {s.face(p.map{v($0,y)},tint,V(0,1,0))}
    static func wall(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ tint:Int,z:Double=0) {
        if x1>x0 {s.f.panel((x0+x1)/2,z,x1-x0,low,high,tint)}
    }
    /// One slope from the wall `s` stands on up to the line from `l` to `r`.
    static func slope(_ s:Shell,_ l:P,_ r:P,_ eave:Double,_ peak:Double,_ tile:Int,board:Int=black,over:Double=0.3) {
        // The overhang carries on down the hip or valley at each end, so that slopes meet.
        func foot(_ corner:P,_ top:P)->V {
            let k=over/max(1,dot(corner-top,s.n));return v(corner-(top-corner)*k,eave-(peak-eave)*k)
        }
        let a=foot(s.a,l), b=foot(s.a+s.u*s.w,r), up=V(s.n.x,1,s.n.y)
        s.face([a,b,v(r,peak)],tile,up)
        if distance(l,r)>0.05 {s.face([a,v(r,peak),v(l,peak)],tile,up)}
        let x0=dot(P(a.x,a.z)-s.a,s.u), x1=dot(P(b.x,b.z)-s.a,s.u), y=min(a.y,b.y)
        s.f.box((x0+x1)/2,over/2,x1-x0,over,y-0.16,y-0.01,board)
        s.f.rod(s.f.pos(x0,over+0.05,y-0.05),s.f.pos(x1,over+0.05,y-0.05),0.06,black,6)
    }
    static func win(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int=2,_ rows:Int=1,z:Double=0,head:Shell.Head = .plain,trim:Int=0xd2a572) {
        s.window(x,width,low,high,cols,rows,white,head:head,trim:trim,z:z+0.02)
    }
    /// Evenly spaced places between x0 and x1 that miss every blocked range.
    static func places(_ x0:Double,_ x1:Double,_ gap:Double,_ blocked:[(Double,Double)]=[])->[Double] {
        let n=max(1,Int(((x1-x0)/gap).rounded()))
        return (0..<n).map{x0+(x1-x0)*(Double($0)+0.5)/Double(n)}.filter{x in !blocked.contains{x>$0.0 && x<$0.1}}
    }
    /// A gabled block that stands `out` metres in front of the wall.
    static func block(_ s:Shell,_ x:Double,_ width:Double,_ out:Double,_ eave:Double,_ peak:Double,_ depth:Double,_ tile:Int,_ low:Int,_ high:Int,split:Double,boards:Int) {
        let l=x-width/2, r=x+width/2
        for (y0,y1,tint) in [(-0.7,split,low),(split,eave,high)] {
            wall(s,l,r,y0,y1,tint,z:out)
            for (k,q) in [(l,-1.0),(r,1.0)] {s.face([s.at(k,0,y0),s.at(k,-out,y0),s.at(k,-out,y1),s.at(k,0,y1)],tint,v(s.u*q,0))}
        }
        s.gable(l,r,eave,peak,depth,tile,high,boards:boards,z:out,over:0.3)
    }
    /// Shadow lines of hung tiles or boards, following a gable at the top.
    static func courses(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ eave:Double,_ peak:Double,_ step:Double,_ tint:Int,z:Double) {
        var y=low
        while y<peak-0.25 {
            let half=width/2*(y>eave ? (peak-y)/(peak-eave):1)-0.05
            wall(s,x-half,x+half,y,y+0.025,tint,z:z+0.008);y+=step
        }
    }
    static func doors(_ s:Shell,_ x:Double,_ width:Double,_ high:Double,_ parts:Int,z:Double=0,frame:Int=white) {
        s.casement(x,width,0.06,high,parts,1,1,frame,z:z+0.03)
        s.f.panel(x,z+0.01,width,-0.5,0.06,frame)
    }

    // MARK: Windmill Place, Corbetts Way

    static func windmill(_ w:World,_ b:Building) {
        let brick=0xb47054, tile=0x854d3d, lead=0x8d9aa0, eave=5.7, peak=w.roofs[b.id]!.base, deep=3.6, p=b.points
        // Flat-roofed ends of both wings, with the tiled roof starting behind them.
        let back0=normalize(p[7]-p[0])*4.2, back1=normalize(p[3]-p[4])*4.2
        var r=p;r[0]+=back0;r[1]+=back0;r[4]+=back1;r[5]+=back1
        let c=inset(r,deep), rise=(peak-eave)/deep
        sides(w,b,r) {i,s in
            slope(s,c[i],c[(i+1)%8],eave,peak,tile)
            if i==0 {for q in [[0,1,2,7],[2,3,6,7],[3,4,5,6]] {level(s,q.map{c[$0]},peak,0x5d4f49)}}
            if i==0 {level(s,[p[0],p[1],r[1],r[0]],eave,0x7d8488)}
            if i==4 {level(s,[p[4],p[5],r[5],r[4]],eave,0x7d8488)}
        }
        func dormer(_ s:Shell,_ x:Double) {s.dormer(x,1.7,0.55,6.45,7.5,lead,tile,2,1,rise:0.8,deep:(8.3-eave)/rise-0.55,boards:white)}
        sides(w,b,p) {i,s in
            let front=i==6, end=i==0 || i==4
            wall(s,0,s.w,-0.7,eave,brick)
            // Cream render over a brick ground floor.
            func render(_ x0:Double,_ x1:Double) {wall(s,x0,x1,2.85,eave,cream,z:0.02);s.band(x0,x1,2.75,0.12,0xd2a572)}
            var blocked=[(Double,Double)]()
            if front {blocked=[5.9,24,42.6].map{($0-4.4,$0+4.4)}}
            if end {
                render(0,s.w)
                for y in [0.75,3.5] {for x in places(0.6,s.w-0.6,5.2) {win(s,x,2.3,y,y+1.6,3,z:y>3 ? 0.02:0)}}
                s.f.box(s.w/2,0.03,s.w+0.1,0.16,eave-0.05,eave+0.12,black)
                for x in stride(from:0.2,through:s.w,by:1.1) {s.f.rod(s.f.pos(x,-0.15,eave),s.f.pos(x,-0.15,eave+1),0.014,black,4)}
                for y in [0.5,1.0] {s.f.rod(s.f.pos(0,-0.15,eave+y),s.f.pos(s.w,-0.15,eave+y),0.02,black,4)}
                return
            }
            // The wing ends, and the inner corners of the courtyard.
            if i==1 {render(0,7);render(s.w-2.4,s.w)}
            if i==3 {render(s.w-7,s.w);render(0,2.4)}
            if i==5 {render(0,5)}
            if i==7 {render(s.w-5,s.w)}
            func rendered(_ x:Double)->Bool {i==1 && (x<7 || x>s.w-2.4) || i==3 && (x>s.w-7 || x<2.4) || i==5 && x<5 || i==7 && x>s.w-5}
            let porch=i==2 ? [(4.2,13.8)]:[]
            for x in places(0.4,s.w-0.4,3.05,blocked) {
                win(s,x,1.25,3.6,4.85,z:rendered(x) ? 0.02:0,head:rendered(x) ? .plain:.brick)
                if !porch.contains(where:{x>$0.0 && x<$0.1}) {win(s,x,1.25,0.85,2.2,head:.brick)}
            }
            switch i {
            case 6:
                for x in [11.7,14.9,18.2,30.0,33.3,36.6,50] {dormer(s,x)}
                for x in [5.9,24,42.6] {
                    block(s,x,7.6,0.45,eave,9.3,(9.2-eave)/rise,tile,brick,cream,split:2.85,boards:black)
                    s.f.box(x,0.48,7.6,0.05,2.75,2.87,0xd2a572)
                    let middle=x==24
                    for q in [-1.55,1.55] {
                        win(s,x+q,1.25,3.6,5.0,z:0.45,head:.brick);win(s,x+q*(middle ? 0.8:1),1.15,6.0,7.2,z:0.45,head:.brick)
                        if !middle {win(s,x+q,1.5,0.7,2.2,z:0.45,head:.brick)}
                    }
                }
                doors(s,18.9,1.9,2.25,2)
                entrancePorch(s,24,tile)
            case 1,3:for x in places(i==1 ? 5:0.8,i==1 ? s.w-0.8:s.w-5,2.9) {dormer(s,x)}
            case 5:for x in places(5.5,s.w-2,5.3) {dormer(s,x)}
            case 7:for x in places(2,s.w-5.5,5.3) {dormer(s,x)}
            default:
                for x in places(1.2,s.w-1.2,3.1) {dormer(s,x)}
                doors(s,2.7,3.0,2.3,3);doors(s,s.w-2.7,3.0,2.3,3)
                conservatory(s,s.w/2)
            }
        }
    }
    /// The open timber porch over the main door.
    static func entrancePorch(_ s:Shell,_ x:Double,_ tile:Int) {
        let half=2.6, reach=3.7
        doors(s,x,3.4,2.3,3,z:0.45)
        s.gable(x-half,x+half,2.65,5.5,0,tile,0x3b4449,boards:black,z:reach-0.4,over:0.4)
        s.face([s.f.pos(x-half,0,2.64),s.f.pos(x+half,0,2.64),s.f.pos(x+half,reach-0.4,2.64),s.f.pos(x-half,reach-0.4,2.64)],0x4b4038,V(0,-1,0))
        s.f.box(x,reach-0.38,half*2,0.2,2.5,2.72,black)
        for q in [-1.0,1] {
            s.f.box(x+q*(half-0.15),1.95,0.18,3.2,2.5,2.7,black)
            for z in [1.2,reach-0.4] {s.f.box(x+q*(half-0.15),z,0.2,0.2,0.75,2.6,black);s.f.box(x+q*(half-0.15),z,0.45,0.45,-0.4,0.78,0xb47054)}
            s.f.rod(s.f.pos(x+q*(half-0.2),reach-0.36,1.7),s.f.pos(x+q*(half-1),reach-0.36,2.55),0.07,black,4)
            s.f.box(x+q*0.75,reach-0.36,0.1,0.08,2.7,4.5,black)
        }
    }
    static func conservatory(_ s:Shell,_ x:Double) {
        let half=3.0, reach=3.0, g=s.f, eave=2.35
        for (a,b) in [(P(-half,0),P(-half+0.6,reach)),(P(-half+0.6,reach),P(half-0.6,reach)),(P(half-0.6,reach),P(half,0))] {
            let from=g.point(x+a.x,a.y), to=g.point(x+b.x,b.y), len=distance(from,to), n=max(3,Int(len/0.95))
            let t=Shell(s.world,s.id,from,to);t.m.offset=s.m.offset
            t.f.box(t.w/2,0,t.w+0.05,0.12,-0.6,0.55,0xb47054)
            t.casement(t.w/2,t.w,0.55,eave,n,1,1,white)
            let q=b.x+a.x==0 ? 1.0:0
            t.face([v(from,eave),v(to,eave),g.pos(x+q*0.8+(q==0 ? (a.x+b.x)/2*0.4:0),0.7,3.35),g.pos(x-q*0.8+(q==0 ? (a.x+b.x)/2*0.4:0),0.7,3.35)],0xb9c6cb,V(0,1,0))
        }
    }

    // MARK: Cuttlebrook Hall, Welply Way

    static func cuttlebrook(_ w:World,_ b:Building) {
        let brick=0xad5941, hung=0x7a443c, eave=5.6, peak=9.1, deep=4.5, p=b.points, c=inset(p,deep), split=2.75
        func gable(_ s:Shell,_ x:Double,_ width:Double=8.4) {
            block(s,x,width,0.45,eave,eave+(width*0.43),(width*0.43)/(peak-eave)*deep,slate,buff,hung,split:split,boards:black)
            courses(s,x,width,split+0.1,eave,eave+width*0.43,0.3,0x5c332e,z:0.45)
        }
        // The drive runs under the building to the courtyard.
        let gap=(27.9,35.9), clear=2.7
        sides(w,b,p) {i,s in
            slope(s,c[i],c[(i+1)%10],eave,peak,slate)
            if i==0 {for q in [[0,1,2,9],[3,4,5,6],[9,2,3],[9,3,6],[9,6,8],[6,7,8]] {level(s,q.map{c[$0]},peak-0.02,0xc6c7c2)}}
            func solid(_ hole:(Double,Double)?) {
                guard let hole else {wall(s,0,s.w,-0.7,eave,brick);return}
                wall(s,0,hole.0,-0.7,eave,brick);wall(s,hole.1,s.w,-0.7,eave,brick);wall(s,hole.0,hole.1,clear,eave,brick)
            }
            switch i {
            case 9:   // The front, towards the car park.
                solid(gap)
                let back=distance(p[0],p[1])
                for (x,q) in [(gap.0,1.0),(gap.1,-1.0)] {s.face([s.at(x,0,-0.7),s.at(x,back,-0.7),s.at(x,back,clear),s.at(x,0,clear)],brick,v(s.u*q,0))}
                s.face([s.at(gap.0,0,clear),s.at(gap.1,0,clear),s.at(gap.1,back,clear),s.at(gap.0,back,clear)],0xc9c8c2,V(0,-1,0))
                s.face([s.at(gap.0,0,0.05),s.at(gap.1,0,0.05),s.at(gap.1,back,0.05),s.at(gap.0,back,0.05)],0xc4ab84,V(0,1,0))
                let mid=(gap.0+gap.1)/2
                s.f.box(mid,0.05,2.6,0.06,clear+0.08,clear+0.4,white);s.f.sign("Maximum height",1.6,0.16,0.09,clear+0.24,0x222222,mid)
                for x in [8.4,23.2,41.3] {gable(s,x)}
                for x in [8.4,23.2] {for q in [-1.8,1.8] {win(s,x+q,1.25,3.45,4.95,2,2,z:0.45)}}
                win(s,39.6,2.2,3.4,4.95,3,2,z:0.45);win(s,43.4,1.25,3.45,4.95,2,2,z:0.45)
                for x in [6.6,10.2] {win(s,x,1.7,0.35,2.25,2,1,z:0.45)}
                for x in [20.2,21.6,23.9,25.5] {win(s,x,0.6,0.35,2.3,1,1,z:0.45)}
                for x in [39.4,43.2] {win(s,x,1.3,0.7,2.25,z:0.45)}
                for x in [1.0,2.7] {win(s,x,0.6,3.4,5.0,1);win(s,x,0.9,0.4,2.2,1)}
                for x in [14.0,17.2] {win(s,x,1.25,3.45,4.95,2,2)}
                win(s,14.0,1.25,0.35,2.25,2,1)
                doors(s,17.0,2.7,2.35,3);s.f.box(17.0,0.75,3.5,1.5,2.5,2.72,black)
                // Two windows rise through the eaves.
                for x in [29.6,34.2] {
                    s.f.box(x,-0.1,1.9,0.6,5.05,6.0,0x7b8387);s.f.box(x,0,2.3,1.0,6.0,6.13,black);win(s,x,1.6,3.5,5.75,2,2,z:0.2)
                }
            case 8:   // The garden along Thame Park Road.
                solid(nil)
                let g=[6.5,25.4,50.3]
                for x in g {gable(s,x);win(s,x,1.8,3.4,5.0,2,2,z:0.45);doors(s,x,2.0,2.25,2,z:0.45);for q in [-2.6,2.6] {win(s,x+q,0.7,0.5,2.2,1,1,z:0.45)}}
                for x in places(0.4,s.w-0.4,3.5,g.map{($0-5,$0+5)}+[(29.5,36)]) {win(s,x,1.6,3.5,4.95,2,2);doors(s,x,1.6,2.25,2)}
                balcony(s,29.9,35.9,2.85);doors(s,32.9,1.7,2.25,2)
                s.casement(32.9,1.9,2.95,5.1,2,1,1,white,z:0.03)
            case 1:
                solid((46-gap.1,46-gap.0))
                for x in places(0.4,s.w-0.4,3.4) {win(s,x,1.6,3.5,4.95,2,2);if x<46-gap.1-1.2 || x>46-gap.0+1.2 {doors(s,x,1.6,2.25,2)}}
            case 2,7:
                solid(nil)
                if i==2 {gable(s,s.w/2,6.4);win(s,s.w/2,1.6,3.5,4.9,2,2,z:0.45);doors(s,s.w/2,1.8,2.25,2,z:0.45)}
                else {for x in places(0.8,s.w-0.8,4.2) {win(s,x,1.6,3.5,4.95,2,2);win(s,x,1.6,0.6,2.2,2,1)}}
            default:
                solid(nil)
                let g=i==3 ? [s.w-5]:i==5 ? [9.0]:[Double]()
                for x in g {gable(s,x,7.6);for q in [-1.7,1.7] {win(s,x+q,1.2,3.45,4.95,2,2,z:0.45)};doors(s,x,2.0,2.25,2,z:0.45)}
                for x in places(0.4,s.w-0.4,3.5,g.map{($0-4.7,$0+4.7)}) {
                    win(s,x,1.6,3.5,4.95,2,2)
                    if i==0 || i==4 {win(s,x,1.6,0.6,2.2,2,1)} else {doors(s,x,1.6,2.25,2)}
                }
            }
        }
    }
    static func balcony(_ s:Shell,_ x0:Double,_ x1:Double,_ y:Double) {
        let mid=(x0+x1)/2, out=1.8
        s.f.box(mid,out/2,x1-x0,out,y-0.25,y,black)
        for x in [x0+0.1,x1-0.1] {s.f.box(x,out-0.1,0.12,0.12,-0.3,y+1.15,black)}
        for x in stride(from:x0+1.3,to:x1-0.5,by:1.2) {s.f.rod(s.f.pos(x,out-0.05,y),s.f.pos(x,out-0.05,y+1.1),0.02,black,4)}
        s.f.box(mid,out-0.05,x1-x0,0.06,y+1.08,y+1.14,black)
        wall(s,x0,x1,y+0.05,y+0.1,black,z:out)
    }

    // MARK: Meadowcroft, Towersey Road

    static func meadowcroft(_ w:World,_ b:Building) {
        let p=b.points, eave=5.1, peak=8.7, tile=0x514f57, dark=0x55504f
        // Ridges read from the aerial view: two short wings meet at `j`, two long ones at `k`.
        let j=P(1136.9,194.6), k=P(1130.8,220.4)
        let n=(p[0]+p[13])/2, e=(p[2]+p[3])/2, t=(p[6]+p[7])/2, g=(p[9]+p[10])/2
        let ridge:[(P,P)?]=[(n,j),(j,e),nil,(e,j),(j,k),(k,t),nil,(t,k),(k,g),nil,(g,k),(k,j),(j,n),nil]
        func bay(_ s:Shell,_ x:Double) {
            let width=4.7, z=0.4
            block(s,x,width,z,eave,eave+1.25,2.4,tile,cream,cream,split:2.6,boards:white)
            courses(s,x,width,2.35,eave,eave+1.25,0.2,0xc9c3b2,z:z)
            wall(s,x-0.5,x+0.5,-0.7,eave+0.95,buff,z:z+0.03);wall(s,x-width/2,x+width/2,-0.7,0.45,buff,z:z+0.02)
            for q in [-1.4,1.4] {win(s,x+q,1.55,0.5,2.2,2,1,z:z+0.02);win(s,x+q,1.55,3.2,4.8,2,1,z:z+0.02)}
        }
        func small(_ s:Shell,_ x:Double) {
            for y in [0.95,3.5] {win(s,x,0.8,y,y+1.2,1,1);s.f.panel(x,0.012,1.0,y+1.2,y+1.42,dark);s.f.panel(x,0.012,1.0,y-0.24,y-0.08,dark)}
        }
        sides(w,b,p) {i,s in
            wall(s,0,s.w,-0.7,eave,buff)
            if let (l,r)=ridge[i] {slope(s,l,r,eave,peak,tile,board:white,over:0.2)}
            else {
                // Gable ends.
                let x=s.w/2
                s.face([s.at(0,0,eave),s.at(s.w,0,eave),s.at(x,0,peak)],cream,s.out);courses(s,x,s.w,eave,eave,peak,0.25,0xc9c3b2,z:0)
                for q in [-1.0,1] {s.board(P(x+q*(s.w/2+0.3),eave-0.15),P(x,peak+0.04),0.12,0.24,0.12,white,below:true)}
                for q in [-3.6,3.6] {small(s,x+q)}
                for y in [0.95,3.5] {win(s,x,1.6,y,y+1.3,2,1)}
                return
            }
            // Bays, in metres from the left end of each side.
            let bays:[Double]
            switch i {
            case 5:bays=[4.0,11.6,19.2,34.0]
            case 7:bays=[4.6,13.8,23.0,32.4]
            case 0,1,8:bays=[s.w*0.52]
            case 3:bays=[4.6,12.6]
            case 4:bays=[]
            case 10:bays=[4.8,13.4]
            case 11:bays=[4.6,13,21.4]
            default:bays=[5,14.6]
            }
            for x in bays where x+2.4<s.w {bay(s,x)}
            if i != 4 {for x in places(0.3,s.w-0.3,3.6,bays.map{($0-2.95,$0+2.95)}) {small(s,x)}}
            else {entrance(s,s.w/2,tile,dark)}
            for x in [s.w-0.35] {s.pipe(x,0.1,eave-0.25)}
        }
    }
    static func entrance(_ s:Shell,_ x:Double,_ tile:Int,_ dark:Int) {
        let width=9.6, z=0.5, eave=5.1, top=7.5
        block(s,x,width,z,eave,top,4.6,tile,cream,cream,split:2.6,boards:white)
        courses(s,x,width,0.75,eave,top,0.2,0xc9c3b2,z:z)
        wall(s,x-width/2,x+width/2,-0.7,0.7,buff,z:z+0.02);wall(s,x-width/2,x+width/2,0.6,0.78,dark,z:z+0.03)
        for q in [-2.35,2.35] {wall(s,x+q-0.45,x+q+0.45,-0.7,6.1,buff,z:z+0.03)}
        for q in [-0.95,0.95] {win(s,x+q,1.6,3.3,4.7,2,1,z:z)}
        for q in [-3.7,3.7] {win(s,x+q,0.75,3.4,4.6,1,1,z:z);win(s,x+q,1.2,0.95,2.1,2,1,z:z)}
        doors(s,x,3.5,2.35,4,z:z)
        // The gabled porch on two posts.
        let half=2.5, reach=2.9
        s.gable(x-half,x+half,2.7,3.9,0,tile,cream,boards:white,z:reach,over:0.3)
        s.face([s.f.pos(x-half,z,2.69),s.f.pos(x+half,z,2.69),s.f.pos(x+half,reach,2.69),s.f.pos(x-half,reach,2.69)],0xe6e1d5,V(0,-1,0))
        s.f.box(x,reach,half*2,0.14,2.52,2.72,white)
        for q in [-1.0,1] {s.f.box(x+q*(half-0.2),reach-0.15,0.2,0.2,0.5,2.6,0x7a5b41);s.f.box(x+q*(half-0.2),reach-0.15,0.42,0.42,-0.4,0.55,buff)}
        for x in [1.1,s.w-1.1] {for y in [0.95,3.5] {win(s,x,0.9,y,y+1.1,1,1)}}
    }

    // MARK: 47 Aylesbury Road

    static let peach=0xc18765, glass=0x24282c, metal=0xc9cccb
    static func headOffice(_ w:World,_ b:Building) {
        let p=b.points, eave=w.roofs[b.id]!.base, peak=eave+w.roofs[b.id]!.vertices.map(\.z).max()!
        let deck=7.2, core=[p[0],p[5],p[6],p[7],p[8]], hall=[p[0],p[5],p[6],p[8]]
        sides(w,b,p) {i,s in
            wall(s,0,s.w,-0.7,deck,peach)
            guard s.w>12 else {   // The stair tower at the back corner.
                wall(s,0,s.w,deck,eave+0.2,peach)
                if i==2 {s.casement(s.w/2,1.6,0.6,8.6,1,1,5,glass);level(s,[p[1],p[2],p[3],p[4]],eave+0.2,0x8f9492)}
                return
            }
            let x0=0.7, x1=s.w-0.7, step=3.05, n=max(1,Int((x1-x0)/step)), each=(x1-x0)/Double(n)
            for k in 0..<n {
                let x=x0+each*(Double(k)+0.5)
                s.casement(x,each-0.55,0.85,2.5,2,1,1,0xb9bfc0,sill:0xb9bfc0)
                s.casement(x,each,3.0,5.35,2,1,2,glass)
            }
            s.f.box(s.w/2,0.12,s.w+0.24,0.24,5.4,deck+0.05,peach);s.f.box(s.w/2,0.14,s.w+0.3,0.32,deck+0.05,deck+0.13,0x9a6d52)
            if i==5 {s.f.box(2.6,0.5,2.4,1.4,-0.7,eave+0.3,peach)}
            if i==6 {
                // The entrance tower near the south end.
                s.f.box(10.4,0.65,6.8,1.9,-0.7,eave+0.35,peach)
                for x in [8.3,12.5] {s.casement(x,1.2,0.05,5.7,1,1,4,glass,z:1.62)}
            }
            if i==7 {s.f.panel(s.w-3.4,0.01,4.6,0.3,2.95,peach);s.f.circle(s.w-3.2,0.03,1.7,0.62,glass)}
        }
        // The top floor stands back behind a terrace.
        sides(w,b,inset(core,1.35)) {i,s in
            if i==0 {for q in [[p[7],p[8],p[0]],[p[7],p[0],p[5]],[p[7],p[5],p[6]]] {level(s,q,deck,0x8a8d8b)}}
            wall(s,0,s.w,deck,eave,0x9aa0a1)
            let n=max(2,Int(s.w/2.6)), each=(s.w-0.3)/Double(n)
            for k in 0..<n {s.casement(0.15+each*(Double(k)+0.5),each-0.05,deck+0.75,eave-0.55,2,1,1,0x5b6265)}
        }
        sheet(w,b,inset(hall,-0.35),eave,peak,9)
    }
    /// A low metal roof with hipped ends and a deep pale edge.
    static func sheet(_ w:World,_ b:Building,_ q:[P],_ eave:Double,_ peak:Double,_ hip:Double) {
        let m=(q[0]+q[3])/2, k=(q[1]+q[2])/2, d=normalize(k-m), a=m+d*hip, c=k-d*hip
        let top=[(a,c),(c,c),(c,a),(a,a)]
        sides(w,b,q) {i,s in
            s.face([v(s.a,eave+0.1),v(s.a+s.u*s.w,eave+0.1),v(top[i].1,peak)],metal,V(0,1,0))
            if i%2==0 {
                s.face([v(s.a,eave+0.1),v(top[i].1,peak),v(top[i].0,peak)],metal,V(0,1,0))
                for x in stride(from:hip,to:s.w-hip,by:2.4) {
                    let r=dot(top[i].0-s.a,s.n)
                    s.f.rod(s.at(x,0,eave+0.1),s.at(x,-r,peak),0.03,0xb2b7b7,3)
                }
            }
            s.f.box(s.w/2,-0.15,s.w,0.3,eave-0.28,eave+0.1,0xe2e4e2)
        }
        sides(w,b,[q[0],q[1],q[2],q[3]]) {i,s in if i==0 {s.face(q.map{v($0,eave-0.27)},0x8f9492,V(0,-1,0))}}
    }
    static func warehouse(_ w:World,_ b:Building) {
        let clad=0xb9c0c2
        WenmanRoad.dress(w,b,clad,metal) {i,s,h in
            let gable=i%2==1
            wall(s,0,s.w,-0.6,2.7,peach,z:0.02)
            if gable {WenmanRoad.verge(w,s,h,0xe2e4e2)} else {s.f.box(s.w/2,0.25,s.w+0.6,0.5,h-1.15,h+0.12,0xe2e4e2)}
            let last=i==2 ? 32.5:s.w-1, n=Int((last-1)/3.1), each=(last-1)/Double(n)
            for k in 0..<n {
                let x=1+each*(Double(k)+0.5)
                if i==0 && k%2==1 {continue}
                s.casement(x,gable ? each-1.1:each,3.3,5.0,2,1,1,glass);s.casement(x,gable ? each-1.1:each,5.6,7.3,2,1,1,glass)
                if i != 0 {s.casement(x,each-0.8,0.9,2.3,2,1,1,glass)}
            }
            if i==2 {   // The covered loading bay at the north end.
                s.f.panel(38.3,0.03,10.6,-0.5,h-1.15,0x1d1f21)
                for x in [32.8,38.3,44.6] {s.f.box(x,0.2,0.8,0.5,-0.6,h-1.1,peach)}
                WenmanRoad.shutter(s,35.6,3.8,4.4,0x7d8588,0x33373a)
            }
        }
    }

    // MARK: Offices by the Aylesbury Road junction

    static func hippedOffices(_ w:World,_ b:Building) {
        let p=b.points, brick=0xbd8561, tile=0x554847, low=5.5, shelf=7.0, top=w.roofs[b.id]!.base+w.roofs[b.id]!.vertices.map(\.z).max()!-1
        sides(w,b,p) {i,s in
            wall(s,0,s.w,-0.7,low,brick);s.f.box(s.w/2,0.02,s.w,0.07,2.75,2.95,0x8a4a38)
            guard s.w>4 else {return}
            for x in places(0.4,s.w-0.4,2.7) {
                s.f.panel(x,0.012,1.5,0.4,low-0.35,0x3a302c)
                s.casement(x,1.3,0.7,2.4,2,1,1,0x4a3f38);s.casement(x,1.3,3.25,4.95,2,1,1,0x4a3f38)
            }
            if i==3 {doors(s,9,2.6,2.35,3,z:0.03,frame:0x4a3f38);s.f.box(9,0.7,3.6,1.4,2.5,2.7,tile)}
        }
        // A tiled skirt, then a strip of windows under the hipped upper roofs.
        let corner=p[4]+(p[3]-p[4])*1.054
        let r=[p[0],corner,p[4],p[5],p[6],p[7],p[8],p[9]], c=inset(r,2.6)
        sides(w,b,r) {i,s in
            slope(s,c[i],c[(i+1)%8],low,shelf,tile,over:0.6)
            if i==0 {for q in [[1,2,3],[1,3,4],[1,4,5],[1,5,6],[0,1,6],[0,6,7]] {level(s,q.map{c[$0]},shelf-0.01,0x6d6660)}}
        }
        let d=normalize(p[8]-p[7]), o=P(-d.y,d.x)*(dot(p[2]-p[7],P(-d.y,d.x))>0 ? 1:-1)
        // Long range from the south end to the road corner, then the west wing.
        let spine=p[7]+o*5.6, south=p[4]*0.5+p[5]*0.5+d*3.2, north=spine+d*(dot(p[8]-spine,d)-3)
        upper(w,b,south,north+o*(dot(south-spine,o)/2),3.6,shelf,top,tile)
        let west=(p[0]+p[9])/2+normalize(p[8]-p[9])*3.2
        upper(w,b,west,west+normalize(p[8]-p[9])*13,4.3,shelf,top-0.9,tile)
    }
    /// A clerestory from `a` to `z`, `half` wide to each side, with a hipped roof.
    static func upper(_ w:World,_ b:Building,_ a:P,_ z:P,_ half:Double,_ low:Double,_ peak:Double,_ tile:Int) {
        let d=normalize(z-a), n=P(-d.y,d.x)*half, eave=low+1.55, q=[a-n,a+n,z+n,z-n]
        let r0=a+d*half, r1=z-d*half
        // Corners run left to right from outside, like the mapped plans.
        let top=[(r0,r0),(r0,r1),(r1,r1),(r1,r0)]
        sides(w,b,q) {i,s in
            wall(s,0,s.w,low-0.1,eave,0x3a302c)
            let k=max(2,Int(s.w/2.2)), each=(s.w-0.4)/Double(k)
            for j in 0..<k {s.casement(0.2+each*(Double(j)+0.5),each,low+0.1,eave-0.12,1,1,1,0x4a3f38)}
            slope(s,top[i].0,top[i].1,eave,peak,tile,board:0xa9a49a,over:0.7)
        }
    }

    // MARK: Car parks

    /// Paving laid just above the service roads that the map already draws.
    static func lot(_ w:World,_ p:[P],_ tint:Int,_ kind:SurfaceKind = .asphalt) {LocalStreets.pave(w,p,0.085,tint,kind,market:false)}
    static func ground(_ w:World) {
        let tar=0x676969, sett=0xc4ab84
        // Windmill Place: a brick apron from the porch to the pavement.
        let door=P(-21.93,565.81), along=normalize(P(-69.51,541.76)-door), street=P(-along.y,along.x)
        lot(w,[door+along*17.5,door+along*28,door+along*29.5+street*6.2,door+along*16+street*6.2],0xa08a78,.stone)
        // Cuttlebrook Hall: pale block paving in front.
        lot(w,[P(1338.5,777),P(1386,775),P(1384.5,794),P(1379.9,797.7),P(1335,788.1)],sett,.stone)
        WenmanRoad.cars(w,P(1361,777.6),P(1383,776.6),8,P(0,1),skip:[2,6])
        // Meadowcroft: tarmac with a gravel strip along the west wing.
        lot(w,[P(1088,214.2),P(1086.5,203),P(1091.8,189),P(1113.2,177.5),P(1115.1,187),P(1130,197),P(1126.8,210.2)],tar)
        WenmanRoad.cars(w,P(1094,193),P(1104,190.6),5,P(0.1,1),skip:[3]);WenmanRoad.cars(w,P(1098,207.4),P(1112,206),6,P(0.1,1),skip:[4])
        // 47 Aylesbury Road: the front car park and the yard between the buildings.
        lot(w,[P(-20.8,-714.6),P(-5,-709.4),P(-21.5,-664),P(-39,-671)],tar)
        let u=normalize(P(-24.7,-675.6)-P(-14.3,-704)), n=P(-u.y,u.x)
        WenmanRoad.cars(w,P(-12.5,-704)+n*0,P(-22.6,-676),11,n,skip:[0,2,7]);WenmanRoad.cars(w,P(-12.5,-704)+n*5.4,P(-22.6,-676)+n*5.4,11,n,skip:[0,5,8,9,10])
        lot(w,[P(-70.3,-716.6),P(-54.8,-759.5),P(-33,-751.5),P(-39.9,-731.5),P(-55.8,-684)],tar)
        WenmanRoad.cars(w,P(-50.5,-706),P(-58.5,-685.5),7,n,skip:[3])
        // The offices by the junction.
        lot(w,[P(-41,-812),P(-17,-812),P(-21,-780),P(-45,-780)],tar)
        WenmanRoad.cars(w,P(-33.4,-808),P(-36.9,-784),9,P(1,0.15),skip:[4]);WenmanRoad.cars(w,P(-24.5,-803),P(-27,-784),7,P(1,0.15),skip:[1])
        lot(w,[P(-1.4,-810),P(6.4,-809),P(1.3,-777),P(-6.5,-778)],tar)
        WenmanRoad.cars(w,P(2.4,-804),P(-1.4,-781),8,P(1,0.16),skip:[5])
    }
}
