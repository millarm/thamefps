import Foundation
import simd

/// Youens Drive, Blackmore Close and the lanes off them, built by Crest about
/// the year 2000. The game chooses one unbroken wall of each outline as its
/// front. Where houses are joined by garages set back from the street, that
/// was an end wall. Here every outline has the side it faces, and is divided
/// into the houses and garages that its corners show.
///
/// Distances are metres in the frame of one outline: x from its left end as
/// seen from the street, z towards the street, with the foremost wall at 0.
enum YouensDrive {
    static let red=0xa65a3f, buff=0xd5a679, white=0xeeeae0, grey=0x554847, dark=0x4e5056
    static let doors=[0x232427,0x24386b,0x26404f,0x5e2226,0x2f4a3a,0x3c4046]
    static let east=P(1,0), west=P(-1,0), north=P(0,-1), south=P(0,1)

    /// The side that each outline faces, and what stands on it.
    static let plots:[Int:(P,(Plot)->Void)]=[
        // Terraces and pairs on the west side.
        860288463:(east,{p in p.link(0,4.8,-1.3,-5.1,[2.4]);p.town(4.7,17.4,0,-11,8.87)}),
        860287631:(east,{p in p.link(0,6.6,-1.2,-4.8,[1.8,4.8]);p.row([6.6,12.1,17.4,22.9],0,-9.9,8.0,[0,2],[-1,1,1])}),
        860287630:(east,{p in p.link(0,4.4,-0.15,-4.1,[2.2]);p.row([4.4,9.9,14.3,19.8],0,-9,7.9,[0,2],[-1,-1,1])}),
        860287629:(east,{p in p.row([0,5.0,10.0,15.3],0,-9.8,7.9,[0,2],[-1,1,1])}),
        860287628:(east,{p in p.row([0,4.9,9.6,14.5],0,-9.8,7.8,[0,2],[-1,1,1])}),
        860287472:(west,{p in p.row([0,5.4,11.0],0,-8.9,8.1,[1],[1,-1])}),
        860287473:(west,{p in p.row([0,5.2,9.9,14.7],0,-9.3,8.0,[0,2],[-1,1,1])}),
        860287538:(north,{p in p.row([0,5.4,9.8,14.2],0,-9.7,7.9,[0],[-1,1,1])}),
        860287539:(north,{p in p.row([0,5.4,10.8],0,-10.2,7.9,[1],[-1,1])}),
        860287537:(east,{p in p.wide(0,9.3,0,-6.1,7.6)}),
        // Around the first bend and along the north side.
        860288489:(south,{p in p.linked(0,5.8,11.4,17.2,0,-3.8,-9.3,8.4)}),
        860288506:(south,{p in p.gabled(0,6.2,0,-10.2,8.6,(2.9,6.1),-1)}),
        860288507:(south,{p in p.link(6.3,9.1,-4,-9.6,[7.7]);p.house(0,6.3,0,-9.6,8.15,1)}),
        860288508:(south,{p in p.link(0,2.9,-4.4,-10.4,[1.45]);p.house(2.9,9.5,0,-10.4,8.2,-1)}),
        860288536:(south,{p in p.garaged(0,8.4,0,-10.4,8.4,true)}),
        860288537:(south,{p in p.garaged(0,8.6,0,-10.4,8.4,true)}),
        860288538:(south,{p in p.garaged(0,8.8,0,-10.5,8.4,false)}),
        860288557:(south,{p in p.fronted(0,8.9,0,-9.1)}),
        860288558:(south,{p in p.link(0,3.1,-2.9,-9.4,[1.5]);p.house(3.0,12.1,0,-9.4,8.3,-1)}),
        860288559:(south,{p in p.link(0,7.6,-3.4,-9.5,[1.7,5.0]);p.house(7.6,14.2,0,-9.5,8.3,-1)}),
        860288555:(east,{p in p.wing(0,4.5,10)}),
        860288587:(east,{p in p.wide(0,8.5,0,-6.4,7.4)}),
        804518325:(south,{p in p.wide(0,9,0,-6.3,7.4)}),
        804518324:(south,{p in p.wide(0,8.9,0,-6.2,7.4)}),
        804518326:(P(-0.7,0.7),{p in p.wide(0,7.7,0,-12.7,8.1);p.wide(7.7,15.4,0,-12.7,8.1)}),
        860288464:(south,{p in p.wide(0,p.width,0,-p.depth,8.3)}),
        860288487:(north,{p in p.link(0,5.1,-1.7,-8.1,[1.6,3.8]);p.house(5.1,10.5,0,-8.1,8.05,-1)}),
        860288488:(south,{p in p.wall=buff;p.fronted(0,9.4,0,-11.2)}),
        // The island between the two arms of the drive.
        860287471:(north,{p in p.linked(0,6,10.9,17.1,0,-2.3,-8.9,8.4)}),
        860287360:(north,{p in p.link(0,2.9,-3.7,-9.8,[1.45]);p.house(2.9,9.2,0,-9.8,8.3,-1)}),
        860287357:(east,{p in p.fronted(0,9.3,0,-9.4)}),
        860287348:(east,{p in p.linked(0,6.5,10.1,16.7,0,-3.3,-8.3,8.3)}),
        860287347:(east,{p in p.garaged(0,8.9,0,-9.9,8.3,true);p.shed(0,4.4,-9.9,-13.8)}),
        860287346:(east,{p in p.wall=red;p.fronted(0,8.5,0,-9.7,hipped:false)}),
        860287264:(south,{p in p.link(10,14.3,-2,-6.4,[12.1]);p.row([0,4.9,10],0,-10,7.8,[0],[-1,1])}),
        860287263:(south,{p in p.link(10,14.2,-1,-5.2,[12.1]);p.row([0,4.9,10],0,-9.6,7.8,[0],[-1,1])}),
        860287182:(south,{p in p.row([0,5.5,11],0,-9.3,7.8,[],[-1,1])}),
        860287181:(west,{p in p.house(0,5.8,0,-9,8.0,-1)}),
        860287180:(west,{p in p.linked(0,5.5,10.3,16.3,0,-2.6,-9,7.9)}),
        // Blackmore Close and the houses round the green.
        860286933:(west,{p in p.linked(0,7.1,11.8,18.2,0,-4.6,-10.7,8.35)}),
        860287013:(west,{p in p.fronted(0,8.8,0,-10.1);p.shed(8.8,11.7,-6.9,-12.9)}),
        860286939:(south,{p in p.link(6.4,9.3,-3.9,-10.8,[7.85]);p.house(0,6.4,0,-10.8,8.8,1);p.flank(6.4,0,-3.9,true)}),
        860286938:(south,{p in p.link(0,2.5,-4.7,-11.3,[1.25]);p.house(2.5,9.4,0,-11.3,8.8,-1);p.flank(2.5,0,-4.7,false)}),
        860286937:(south,{p in p.town(0,12.1,0,-9.7,8.96)}),
        860286936:(south,{p in p.fronted(0,8.9,0,-9.5)}),
        860287043:(north,{p in p.house(0,6.1,0,-9.5,8.2,1)}),
        860287042:(north,{p in p.town(0,12,0,-9.1,9.0)}),
        860287041:(north,{p in p.town(0,11.9,0,-9.6,8.96)}),
        // The east arm and the way out.
        860286931:(north,{p in p.shed(0,1.8,-2.5,-11.4);p.link(14.1,19.5,-4.5,-8.2,[15.5,18.1]);p.row([1.8,7.9,14.1],0,-8.2,8.4,[0],[-1,1]);p.house(19.5,24.9,-0.2,-8.2,8.4,-1)}),
        860286894:(north,{p in p.wide(0,9.7,0,-6,7.8);p.shed(0,5.2,-6,-8.4)}),
        860286895:(east,{p in p.linked(0,6.3,10.8,17.8,0,-4.6,-10.6,8.2)}),
        860286814:(west,{p in p.town(0,12.5,0,-10.4,8.96)}),
        860286815:(west,{p in p.link(0,3.1,-2.4,-9,[1.55]);p.house(3.1,8.7,0,-9,7.9,1)}),
        860286816:(west,{p in p.link(0,2.7,-3.5,-9.2,[1.35]);p.row([2.7,9.2,15.7,22.5],0,-9.2,8.2,[2],[-1,1,1])}),
        860286879:(P(-0.55,-0.83),{p in p.ten();p.row([9.2,14.9,20.6],-2.4,-13.5,8.88,[],[-1,1])}),
        860286880:(west,{p in p.row([0,6.85,13.7],0,-8.6,7.8,[],[-1,1])}),
        860287014:(east,{p in p.linked(0,4.8,8.3,14.3,0,-4.5,-8.6,8.1);p.link(14.3,18.5,-3.7,-8.6,[16.4]);p.house(18.5,24.3,0,-8.6,8.1,1)}),
        // Detached garages.
        860287480:(north,{p in p.lockup()}),860287359:(north,{p in p.lockup()}),860286932:(north,{p in p.lockup()}),
        860287481:(east,{p in p.lockup()}),9000001372:(east,{p in p.lockup()}),
        860287358:(east,{p in p.wall=buff;p.lockup()}),860288556:(south,{p in p.wall=buff;p.lockup()}),860286896:(south,{p in p.wall=buff;p.lockup()}),
    ]

    static func draw(_ b:Building,_ w:World)->Bool {
        guard let (face,build)=plots[b.id] else {return false}
        build(Plot(w,b,face,paving:false))
        return true
    }
    static func ground(_ w:World) {
        for b in w.town.buildings+w.survey.buildings {if let (face,build)=plots[b.id] {build(Plot(w,b,face,paving:true))}}
        // The lane along the west side of the green serves the garages of
        // No. 37's neighbours. The map has only its footpaths.
        if let b=(w.town.buildings+w.survey.buildings).first(where:{$0.id==860286933}) {
            let p=Plot(w,b,west,paving:true)
            LocalStreets.pave(w,[p.at(-6.5,1.6),p.at(19.5,1.6),p.at(19.5,5.2),p.at(-6.5,5.2)],0.05,0x505054,.asphalt,market:false)
        }
    }
    /// The game's own planting, paths and porches belong to the old fronts.
    static func clear(_ fronts:inout [Int:Home]) {
        for id in plots.keys {
            guard let h=fronts[id] else {continue}
            LocalStreets.retired[id]=h
            fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
        }
    }

    /// One outline, either being drawn or having its drives and paths laid.
    final class Plot {
        let world:World, id:Int, o:P, u:P, n:P, datum:Double, paving:Bool, width:Double, depth:Double
        var wall:Int, tile:Int
        private var count=0
        init(_ w:World,_ b:Building,_ face:P,paving:Bool) {
            world=w;id=b.id;self.paving=paving
            // The longest wall that looks the right way sets the angle.
            let want=normalize(face)
            var n=want, longest=0.0
            for (p,q) in zip(b.points,b.points.dropFirst()+[b.points[0]]) {
                let l=distance(p,q)
                guard l>longest else {continue}
                var k=P(-(q-p).y,(q-p).x)/l
                if dot(k,want)<0 {k = -k}
                if dot(k,want)>0.85 {n=k;longest=l}
            }
            self.n=n;u=P(n.y,-n.x)
            let u=P(n.y,-n.x)
            o=u*b.points.map{dot($0,u)}.min()!+n*b.points.map{dot($0,n)}.max()!
            let far=b.points.map{dot($0,u)}.max()!-dot(o,u), start=o
            width=far;depth=b.points.map{dot($0,n)}.max()!-b.points.map{dot($0,n)}.min()!
            datum=[0.0,0.5,1.0].map{w.survey.height(start+u*(far*$0))}.max()!+0.09
            wall=[860288557,860287357,860287013,860286936].contains(id) ? YouensDrive.buff:YouensDrive.red
            tile=[860288463,860286814,860287041,860287042,860286937,860287348,860287471,860286895].contains(id) ? dark:grey
        }
        func at(_ x:Double,_ z:Double)->P {o+u*x+n*z}
        func shell(_ x0:Double,_ x1:Double,_ z:Double)->Shell {
            let s=Shell(world,id,at(x0,z),at(x1,z));s.m.offset=datum;return s
        }
        func paint()->Int {count+=1;return doors[(id+count*5)%doors.count]}

        // MARK: Drives and paths

        /// Free length from a point on a front to the kerb, a wall or `most`.
        func reach(_ x:Double,_ z:Double,_ most:Double)->Double {
            var d=0.6
            while d<most {
                let p=at(x,z+d)
                if world.town.roads.contains(where:{$0.width>=3.5 && distance(LocalStreets.nearest($0.points,p),p)<$0.width/2+0.05}) {return d}
                if world.town.buildings.contains(where:{$0.id != id && distance($0.points[0],p)<40 && inside(p,$0.points)}) {return max(0.6,d-1.5)}
                d+=0.2
            }
            return most
        }
        func lay(_ x:Double,_ z:Double,_ width:Double,_ most:Double,_ tint:Int,_ kind:SurfaceKind,_ lift:Double) {
            let a=x-width/2, b=x+width/2
            let q=[at(a,z),at(b,z),at(b,z+reach(b,z,most)),at(a,z+reach(a,z,most))]
            if paving {LocalStreets.pave(world,q,lift,tint,kind,market:false)} else {Areas.cover(q)}
        }
        func path(_ x:Double,_ z:Double) {
            // Short where a lane passes the door or two rows meet at a corner.
            let most=[860286933:1.5,860287013:1.5,860287628:3.2,860287539:3.6][id] ?? 7.0
            lay(x,z,1.05,most,0xaba18e,.stone,0.058)
        }
        func drive(_ x:Double,_ z:Double,_ width:Double=2.7) {
            let green=id==860286933, blocks = !green && id%3==0
            lay(x,z,width,green ? 6:11,blocks ? 0x98675a:0x505054,blocks ? .stone:.asphalt,0.05)
        }

        // MARK: Parts of a house

        /// Walls and a roof whose ridge runs along the street. `gables` are
        /// flush with the wall and rise through the eaves.
        func block(_ x0:Double,_ x1:Double,_ z0:Double,_ z1:Double,_ eave:Double,_ peak:Double,gables:[(Double,Double)]=[],hipped:Bool=false,verge:Double=0.07)->Shell {
            let s=shell(x0,x1,z0), w=s.w, deep=z0-z1, mid=deep/2, k=(peak-eave)/mid, over=0.26, up=V(0,1,0)
            s.walls(eave,deep,wall)
            let low=eave-k*over
            if hipped {
                let l=min(mid,w/2-0.3), c=[s.at(-over,-over,low),s.at(w+over,-over,low),s.at(w+over,deep+over,low),s.at(-over,deep+over,low)], r=[s.at(l,mid,peak),s.at(w-l,mid,peak)]
                s.face([c[0],c[1],r[1],r[0]],tile,up);s.face([c[2],c[3],r[0],r[1]],tile,up)
                s.face([c[1],c[2],r[1]],tile,up);s.face([c[3],c[0],r[0]],tile,up)
                for (a,b) in [(c[0],r[0]),(c[3],r[0]),(c[1],r[1]),(c[2],r[1]),(r[0],r[1])] {s.ridgeTiles(a,b,tile)}
                for (a,b) in zip(c,c.dropFirst()+[c[0]]) {trim(s,a,b)}
            } else {
                var at=0.0, runs=[(Double,Double,Bool)]()
                for g in gables.sorted(by:{$0.0<$1.0}) {
                    if g.0>at+0.05 {runs.append((at,g.0,false))}
                    runs.append((g.0,g.1,true));at=g.1
                }
                if at<w-0.05 {runs.append((at,w,false))}
                for (l,r,flush) in runs {
                    let a=l<0.05 ? -verge:l, b=r>w-0.05 ? w+verge:r, d=flush ? 0:-over
                    s.face([s.at(a,d,flush ? eave:low),s.at(b,d,flush ? eave:low),s.at(b,mid,peak),s.at(a,mid,peak)],tile,up)
                    if !flush {trim(s,s.at(a,d,low),s.at(b,d,low))}
                }
                s.face([s.at(-verge,deep+over,low),s.at(w+verge,deep+over,low),s.at(w+verge,mid,peak),s.at(-verge,mid,peak)],tile,up)
                trim(s,s.at(w+verge,deep+over,low),s.at(-verge,deep+over,low))
                s.ridgeTiles(s.at(-verge,mid,peak),s.at(w+verge,mid,peak),tile)
                for (x,side) in [(0.0,-1.0),(w,1.0)] {
                    s.face([s.at(x,0,eave),s.at(x,deep,eave),s.at(x,mid,peak)],wall,v(u*side,0))
                    // The underside of the tiles that oversail the end wall.
                    let e=x+side*verge
                    for (d,h) in [(-over,low),(deep+over,low)] {s.face([s.at(x,d,h-0.03),s.at(e,d,h-0.03),s.at(e,mid,peak-0.03),s.at(x,mid,peak-0.03)],0x8f4e38,V(0,-1,0))
                        s.face([s.at(e,d,h-0.1),s.at(e,d,h),s.at(e,mid,peak),s.at(e,mid,peak-0.1)],0x8f8678,v(u*side,0))}
                }
            }
            for g in gables {
                let rise=min(peak-0.25,eave+(g.1-g.0)/2*k)
                s.gable(g.0,g.1,eave,rise,(rise-eave)/k+0.2,tile,wall,boards:0x8f8678,z:0.012,over:0.05)
            }
            return s
        }
        /// White fascia, soffit and black gutter below an eave.
        func trim(_ s:Shell,_ a:V,_ b:V) {
            let p=P(a.x,a.z), q=P(b.x,b.z), g=Front(s.m,(p+q)/2,q-p), l=distance(p,q)
            // Eaves run from left to right as seen from outside.
            g.box(0,-0.02,l,0.03,a.y-0.2,a.y-0.01,white)
            g.box(0,-0.14,l,0.24,a.y-0.2,a.y-0.18,white)
            g.rod(V(a.x,a.y-0.05,a.z)+v(g.n,0)*0.05,V(b.x,b.y-0.05,b.z)+v(g.n,0)*0.05,0.055,0x26272a,8)
        }
        /// White casements with a brick arch above and a brick sill below.
        func window(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ z:Double=0.02,lights:Int=2) {
            s.casement(x,width,low,high,lights,1,2,white,z:z,sill:0x98533d)
            let k=8, half=(width+0.1)/Double(k)/2
            for i in 0..<k {
                let t=(Double(i)+0.5)/Double(k)*2-1, c=x+t*(width/2+0.05), y=high+0.035*(1-t*t)
                s.f.panel(c,z-0.008,half*2-0.014,y,y+0.215,0x964632)
            }
        }
        func upper(_ s:Shell,_ x:Double,_ width:Double,_ eave:Double,_ z:Double=0.02) {window(s,x,width,eave-1.55,eave-0.38,z,lights:width>1.3 ? 3:2)}
        func lower(_ s:Shell,_ x:Double,_ width:Double,_ z:Double=0.02) {window(s,x,width,0.95,2.1,z,lights:width>1.5 ? 3:2)}
        func garage(_ s:Shell,_ x:Double,_ width:Double=2.25,_ tint:Int=0xe8e6de,_ z:Double=0) {
            s.f.box(x,z+0.03,width+0.18,0.08,-0.4,2.2,white)
            s.f.panel(x,z+0.085,width,0.02,2.1,tint)
            for i in 1..<10 {s.f.box(x-width/2+width*Double(i)/10,z+0.09,0.02,0.012,0.08,2.04,s.shade(tint,0.8))}
            s.f.box(x,z+0.1,0.16,0.03,0.95,1.0,0x2b2a28)
        }
        /// Tiles, white boards and brackets from x = l to r, `d` out from the wall.
        func lean(_ s:Shell,_ l:Double,_ r:Double,_ d:Double,_ low:Double,_ high:Double,brackets:[Double]=[]) {
            let f=s.f, z=d+0.06
            s.face([f.pos(l,z,low),f.pos(r,z,low),f.pos(r,0,high),f.pos(l,0,high)],tile,V(0,1,0))
            s.face([f.pos(l,0,low-0.02),f.pos(r,0,low-0.02),f.pos(r,z,low-0.02),f.pos(l,z,low-0.02)],white,V(0,-1,0))
            for (x,k) in [(l,-1.0),(r,1.0)] {s.face([f.pos(x,0,low-0.14),f.pos(x,z,low-0.14),f.pos(x,z,low),f.pos(x,0,high)],white,v(u*k,0))}
            f.box((l+r)/2,z,r-l,0.03,low-0.15,low+0.01,white)
            f.rod(f.pos(l,z+0.05,low-0.02),f.pos(r,z+0.05,low-0.02),0.045,0x26272a,8)
            f.box((l+r)/2,0.02,r-l,0.05,high-0.02,high+0.07,0x77746f)
            for x in brackets {f.rod(f.pos(x,0.04,low-0.75),f.pos(x,d-0.1,low-0.14),0.04,white,6)}
        }
        /// A tiled porch on a brick cupboard with a narrow window. `side` is
        /// where the cupboard stands beside the door.
        func porch(_ s:Shell,_ x:Double,_ side:Double) {
            let f=s.f, c=x+side*1.1, d=0.85
            f.box(c,d/2,1.05,d,-0.7,2.3,wall)
            s.casement(c,0.5,1.15,2.05,1,1,2,white,z:d+0.015,sill:0x98533d)
            s.door(x,0.92,2.08,paint(),white,glazed:1.25,light:false,room:.home)
            lean(s,min(x-side*0.62,c+side*0.58),max(x-side*0.62,c+side*0.58),d+0.12,2.36,2.95,brackets:[x-side*0.56])
        }
        /// A flat lead canopy on two small brackets.
        func canopy(_ s:Shell,_ x:Double) {
            s.door(x,0.92,2.08,paint(),white,glazed:1.25,light:false,room:.home)
            s.f.box(x,0.34,1.5,0.68,2.32,2.42,white);s.f.box(x,0.34,1.56,0.74,2.42,2.47,0x7c858c)
            for k in [-0.62,0.62] {s.f.rod(s.f.pos(x+k,0.03,1.98),s.f.pos(x+k,0.5,2.32),0.03,white,6)}
        }
        /// Garden windows and glazed doors, for one house or each in a row.
        func rear(_ x0:Double,_ x1:Double,_ z:Double,_ eave:Double) {
            let s=Shell(world,id,at(x1,z),at(x0,z)), w=s.w;s.m.offset=datum
            for t in w>7 ? [0.18,0.5,0.82]:[0.26,0.74] {upper(s,w*t,t==0.5 ? 0.7:1.15,eave)}
            s.casement(w*0.3,1.6,0.08,2.08,2,1,1,white,sill:0x9a8f80)
            lower(s,w*0.76,1.1)
            s.done()
        }
        /// A small landing window in an end wall. `right` is the right-hand end.
        func end(_ x:Double,_ z0:Double,_ z1:Double,_ right:Bool,_ eave:Double) {
            let s=right ? Shell(world,id,at(x,z0),at(x,z1)):Shell(world,id,at(x,z1),at(x,z0));s.m.offset=datum
            window(s,s.w*(right ? 0.58:0.42),0.62,eave-1.6,eave-0.5,lights:1)
            s.done()
        }

        /// The part of an end wall that stands forward of a garage: two narrow
        /// windows, and tiles that carry on from the garage door.
        func flank(_ x:Double,_ z0:Double,_ z1:Double,_ right:Bool) {
            if paving {return}
            let s=right ? Shell(world,id,at(x,z0),at(x,z1)):Shell(world,id,at(x,z1),at(x,z0));s.m.offset=datum
            window(s,s.w/2,0.55,3.5,4.6,lights:1);window(s,s.w/2,0.55,1.1,2.05,lights:1)
            lean(s,s.w/2-0.75,s.w/2+0.75,0.5,2.42,2.85)
            s.done()
        }

        // MARK: House types

        /// Garages set back between two houses, each with a room above.
        func link(_ x0:Double,_ x1:Double,_ z0:Double,_ z1:Double,_ garages:[Double]) {
            for x in garages {drive(x,z0)}
            if paving {return}
            let deep=z0-z1, eave=4.65, s=block(x0,x1,z0,z1,eave,eave+deep/2*0.66,verge:0)
            for (i,x) in garages.enumerated() {
                let c=x-x0, wide=min(2.25,s.w-0.5)
                garage(s,c,wide,(id+i)%3==0 ? 0x2b2d30:0xe8e6de)
                upper(s,c,min(1.05,wide),eave)
            }
            s.done();rear(x0,x1,z1,eave)
        }
        /// Two windows over a porch and a sitting room window. The door is on
        /// the left where `side` is -1.
        func house(_ x0:Double,_ x1:Double,_ z0:Double,_ z1:Double,_ peak:Double,_ side:Double) {
            let w=x1-x0, d=w/2+side*(w/2-1), eave=5.1
            path(x0+d,z0)
            if paving {return}
            let s=block(x0,x1,z0,z1,eave,peak)
            for t in w>8 ? [0.17,0.5,0.83]:[0.26,0.74] {upper(s,w*t,1.15,eave)}
            porch(s,d,-side);lower(s,w/2-side*(w/2-0.95),min(1.5,w-4.0))
            if w>8 {lower(s,w/2,1.2)}
            s.pipe(side<0 ? w-0.1:0.1,0,eave-0.35)
            s.done();rear(x0,x1,z1,eave)
            end(x0,z0,z1,false,eave);end(x1,z0,z1,true,eave)
        }
        func linked(_ a:Double,_ b:Double,_ c:Double,_ d:Double,_ z0:Double,_ back:Double,_ z1:Double,_ peak:Double) {
            link(b,c,back,z1,c-b>4.4 ? [b+(c-b)*0.26,b+(c-b)*0.74]:[(b+c)/2])
            house(a,b,z0,z1,peak,b-a>5 ? 1:-1);house(c,d,z0,z1,peak,-1)
        }
        /// A row of small houses. `gables` rise to the street over some of
        /// them, and `sides` gives each door as left (-1) or right (1).
        func row(_ x:[Double],_ z0:Double,_ z1:Double,_ peak:Double,_ gables:[Int],_ sides:[Double]) {
            let eave=5.0
            for i in sides.indices {path((x[i]+x[i+1])/2+sides[i]*((x[i+1]-x[i])/2-(sides[i]<0 ? 0.8:1.95)),z0)}
            if paving {return}
            let s=block(x[0],x.last!,z0,z1,eave,peak,gables:gables.map{(x[$0]-x[0],x[$0+1]-x[0])})
            for i in sides.indices {
                let l=x[i]-x[0], w=x[i+1]-x[i], side=sides[i], z=gables.contains(i) ? 0.03:0.02
                let d=side<0 ? l+0.8:l+w-1.95
                if gables.contains(i) {upper(s,l+w/2,1.35,eave+0.12,z)} else {upper(s,l+w/2,w>5 ? 1.75:1.6,eave)}
                // The cupboard is always to the right of the door.
                porch(s,d,1)
                let a=side<0 ? l+2.55:l+0.35, b=side<0 ? l+w-0.35:d-0.75
                if b-a>0.7 {lower(s,(a+b)/2,min(1.3,b-a),z)}
                if i>0 {s.pipe(l,0,eave-0.35)}
            }
            s.done()
            for i in sides.indices {rear(x[i],x[i+1],z1,eave)}
            end(x[0],z0,z1,false,eave);end(x.last!,z0,z1,true,eave)
        }
        /// A pair on three floors: garages side by side in the middle under one
        /// tiled canopy, doors outside them and a white dormer to each house.
        func town(_ x0:Double,_ x1:Double,_ z0:Double,_ z1:Double,_ peak:Double) {
            let w=x1-x0, eave=5.25, deep=z0-z1, g=[w/2-1.5,w/2+1.5], d=[w/2-3.55,w/2+3.55]
            for x in g {drive(x0+x,z0,3)};for x in d {path(x0+x,z0)}
            if paving {return}
            let s=block(x0,x1,z0,z1,eave,peak)
            for x in g {garage(s,x)}
            for x in d {s.door(x,0.92,2.08,paint(),white,glazed:1.25,light:false,room:.home)}
            lean(s,-0.12,w+0.12,1.0,2.42,3.08)
            for h in [-1.0,1.0] {
                for x in [1.3,w/2-1.35] {upper(s,w/2+h*x,1.1,eave)}
                // Blue bricks set as a diamond beside each door.
                let c=w/2+h*(w/2-0.72)
                for i in -4...4 {for q in Set([-1,1].map{$0*(4-abs(i))}) {s.f.panel(c+Double(q)*0.1,0.012,0.1,1.25+Double(i)*0.14-0.05,1.25+Double(i)*0.14+0.05,0x4a4a55)}}
                let k=(peak-eave)/(deep/2), low=eave+k*1.15+0.12
                s.dormer(w/2+h*w*0.27,1.5,1.0,low,low+1.05,0x55505a,tile,2,2,rise:0.72,deep:min(2.4,deep/2-1.2),boards:white)
            }
            s.pipe(w/2,2.9,eave-0.35);s.done()
            rear(x0,x0+w/2,z1,eave);rear(x0+w/2,x1,z1,eave)
            end(x0,z0,z1,false,eave);end(x1,z0,z1,true,eave)
        }
        /// Double-fronted, with a hipped roof. A tiled roof across the front
        /// covers two square bays and rises to a gable over the door.
        func fronted(_ x0:Double,_ x1:Double,_ z0:Double,_ z1:Double,hipped:Bool=true) {
            let w=x1-x0, c=w/2, eave=5.1, slate=0x55505a
            path(x0+c,z0)
            if paving {return}
            let s=block(x0,x1,z0,z1,eave,hipped ? 7.5:8.3,hipped:hipped), f=s.f
            // The middle gable has white boards and a narrow arched window.
            f.panel(c,0.02,3.3,4.7,eave,wall)
            s.gable(c-1.65,c+1.65,eave-0.02,eave+1.3,hipped ? 2.6:2.2,tile,wall,boards:white,z:0.02,over:0.28)
            s.window(c,0.62,3.6,4.9,1,3,white,head:.arch,trim:0x964632,z:0.04)
            for k in [-1.0,1.0] {
                upper(s,c+k*(w*0.31),1.2,eave)
                let x=c+k*(w/2-1.35), d=0.6
                f.box(x,d/2,2.0,d,-0.7,0.72,wall);f.box(x,d/2,2.02,d+0.04,0.72,0.86,0x964632)
                f.box(x,d/2,1.94,d-0.02,0.86,2.3,white)
                s.casement(x,1.86,0.92,2.2,3,1,2,white,z:d+0.02)
                lean(s,k<0 ? -0.15:c+1.15,k<0 ? c-1.15:w+0.15,0.85,2.4,2.98)
            }
            s.door(c,0.95,2.1,0x232427,white,glazed:0.9,light:false,room:.home)
            for k in [-1.0,1.0] {f.box(c+k*1.0,0.42,0.3,0.84,-0.7,2.4,wall)}
            f.panel(c,0.9,2.3,2.32,2.44,white)
            s.gable(c-1.2,c+1.2,2.4,3.25,0.1,tile,slate,boards:white,z:0.88,over:0.12)
            s.face([f.pos(c-1.2,0,2.36),f.pos(c+1.2,0,2.36),f.pos(c+1.2,0.9,2.36),f.pos(c-1.2,0.9,2.36)],white,V(0,-1,0))
            s.done();rear(x0,x1,z1,eave)
            end(x0,z0,z1,false,eave);end(x1,z0,z1,true,eave)
            let q=[-0.1,0.7].map{at(x0,z0+$0)}+[at(x1,z0+0.7),at(x1,z0-0.1)];Areas.cover(q)
        }
        /// A front gable on one side, and a tiled roof over door and garage.
        func garaged(_ x0:Double,_ x1:Double,_ z0:Double,_ z1:Double,_ peak:Double,_ left:Bool) {
            let w=x1-x0, eave=5.1, g=left ? (0.0,3.6):(w-3.6,w), c=left ? w-1.75:1.75, d=left ? 4.4:w-4.4
            drive(x0+c,z0);path(x0+d,z0)
            if paving {return}
            let s=block(x0,x1,z0,z1,eave,peak,gables:[g])
            upper(s,(g.0+g.1)/2,1.35,eave+0.12,0.03);lower(s,(g.0+g.1)/2,1.75,0.03)
            upper(s,c,1.15,eave);upper(s,d+(left ? 0.1:-0.1),0.7,eave)
            s.door(d,0.92,2.08,paint(),white,glazed:1.25,light:false,room:.home);garage(s,c)
            lean(s,left ? 3.7:-0.12,left ? w+0.12:w-3.7,0.9,2.4,3.0)
            s.done();rear(x0,x1,z1,eave)
            end(x0,z0,z1,false,eave);end(x1,z0,z1,true,eave)
        }
        /// A narrow house with a gable over the sitting room.
        func gabled(_ x0:Double,_ x1:Double,_ z0:Double,_ z1:Double,_ peak:Double,_ g:(Double,Double),_ side:Double) {
            let w=x1-x0, d=side<0 ? 0.85:w-0.85, eave=5.1
            path(x0+d,z0)
            if paving {return}
            let s=block(x0,x1,z0,z1,eave,peak,gables:[g])
            upper(s,(g.0+g.1)/2,1.35,eave+0.1,0.03);lower(s,(g.0+g.1)/2+0.35,1.3,0.03);upper(s,w-(g.0+g.1)/2,1.1,eave)
            porch(s,d,-side);s.done();rear(x0,x1,z1,eave)
            end(x0,z0,z1,false,eave);end(x1,z0,z1,true,eave)
        }
        /// Shallow and wide, with the door in the middle.
        func wide(_ x0:Double,_ x1:Double,_ z0:Double,_ z1:Double,_ peak:Double) {
            let w=x1-x0, eave=5.1
            path(x0+w/2,z0)
            if paving {return}
            let s=block(x0,x1,z0,z1,eave,peak)
            for t in [0.2,0.8] {upper(s,w*t,1.2,eave);lower(s,w*t,1.35)}
            upper(s,w/2,0.75,eave);canopy(s,w/2);s.pipe(0.1,0,eave-0.35)
            s.done();rear(x0,x1,z1,eave)
            end(x0,z0,z1,false,eave);end(x1,z0,z1,true,eave)
        }
        /// An L-shaped house with a wing that comes forward under its own gable.
        func wing(_ x0:Double,_ x1:Double,_ x2:Double) {
            let eave=4.9, back = -11.9, z = -4.1, w=x1-x0
            path(x0+w-0.9,z);drive(x0+1.6,z,2.6)
            if paving {return}
            let s=block(x0,x2,z,back,eave,7.9)
            upper(s,1.2,1.1,eave);upper(s,w-0.95,1.0,eave);lower(s,1.35,1.35);canopy(s,w-0.9);s.done()
            let t=shell(x1,x2,0), v=t.w
            t.walls(eave,-z+0.5,wall);t.gable(0,v,eave,7.6,4.1+3.8,tile,wall,boards:white,z:0.005,over:0.14)
            upper(t,v/2,1.4,eave,0.03);lower(t,v/2,1.6,0.03);t.done()
            rear(x0,x2,back,eave);end(x0,z,back,false,eave);end(x2,z,back,true,eave)
        }
        /// No. 10, which has a drawn plan: a sitting room window left of the
        /// door, and a garage set back under a dormer.
        func ten() {
            path(3.75,0);drive(7.75,-2.4)
            if paving {return}
            let s=block(0,6.4,0,-8.3,5.1,8.2)
            for x in [1.65,4.3] {upper(s,x,1.05,5.1)}
            lower(s,1.65,1.55);canopy(s,3.85);s.done();rear(0,6.4,-8.3,5.1);end(0,0,-8.3,false,5.1)
            let g=block(6.4,9.2,-2.4,-8.3,3.75,6.1,verge:0)
            garage(g,g.w/2);g.dormer(g.w/2,1.35,0.05,3.55,4.6,0x55505a,tile,2,2,rise:0.7,deep:1.9,boards:white);g.done()
            rear(6.4,9.2,-8.3,3.9)
        }
        /// A brick garage for one or two cars, with its doors in the gable.
        func lockup() {
            let two=width>5.4
            drive(width/2,0,two ? 5:2.7)
            if paving {return}
            let s=shell(0,width,0), peak=2.45+min(1.9,width*0.27)
            s.walls(2.45,depth,wall)
            s.gable(0,width,2.45,peak,depth+0.1,tile,wall,boards:white,z:0.005,over:0.12)
            s.face([s.at(0,depth,2.45),s.at(width,depth,2.45),s.at(width/2,depth,peak)],wall,v(-n,0))
            for x in two ? [width/2-1.35,width/2+1.35]:[width/2] {garage(s,x)}
            s.done()
        }
        /// A low addition beside or behind a house.
        func shed(_ x0:Double,_ x1:Double,_ z0:Double,_ z1:Double) {
            if paving {return}
            let s=block(x0,x1,z0,z1,2.45,2.45+(z0-z1)/2*0.5,verge:0)
            if s.w>2.6 && z0-z1>3 {garage(s,s.w/2)}
            s.done()
        }
    }
}
