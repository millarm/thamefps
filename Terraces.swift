import Foundation
import simd

/// Long terraces that the survey records as single outlines, with a few houses
/// near them, the Orchard Close bungalows and the barn at Town Farm.
///
/// Houses use the frame of `YouensDrive.Plot`: x runs from the left end as
/// seen from the street and z towards the street, with the outline's foremost
/// wall at 0. Distances are metres.
enum Terraces {
    typealias Plot=YouensDrive.Plot
    static let white=0xeeeae0, black=0x26272a, tiles=0x554847, clay=0x854d3d, stone=0xb6a993
    static let east=P(1,0), west=P(-1,0), south=P(0,1)

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case 9000000405:churchill(w,false)
        case 9000000890:churchillEast(w,false)
        case 9000001298:coombe(w,false)
        case 734234863:lambert(w,b,west,false)
        case 734234864:lambert(w,b,east,false)
        case 734236839,734236840,734236891,734236892:roundhead(w,b,false)
        case 734238060:garages(w,b)
        case 734238127:pairOnCorner(w,b,false)
        case 734238981,734238982,734238983,734238984,734238985:stepped(w,b,false)
        case 734237438,734237754,734237777,734238059:behind(w,b)
        case 9000000540:
            let p=Plot(w,b,P(0.94,-0.32),paving:false)
            bungalows(p,0,p.width,p.depth,5.7,2,left:0.9,right:0.9)
        case 9000000541:orchard(w,false)
        case 9000000245:farm(w)
        // The rear parts of three outlines and of the stepped row, drawn with
        // the houses above.
        case 9800000012,9800000045,9800000059,9610000012:break
        default:return false
        }
        return true
    }
    static func ground(_ w:World) {
        churchill(w,true);churchillEast(w,true);coombe(w,true);orchard(w,true)
        for b in w.town.buildings+w.survey.buildings {
            switch b.id {
            case 734234863:lambert(w,b,west,true)
            case 734234864:lambert(w,b,east,true)
            case 734236839,734236840,734236891,734236892:roundhead(w,b,true)
            case 734238127:pairOnCorner(w,b,true)
            case 734238981,734238982,734238983,734238984,734238985:stepped(w,b,true)
            case 9000000540:
                let p=Plot(w,b,P(0.94,-0.32),paving:true);for x in homes(p.width,2) {p.lay(x+3.15,0,0.95,4,0x77736d,.stone,0.058)}
            default:break
            }
        }
    }
    /// The rear of the stepped row was drawn as a house with its own garden.
    static func clear(_ fronts:inout [Int:Home]) {
        guard let h=fronts[9610000012] else {return}
        fronts[9610000012]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
    }

    // MARK: Shared parts

    /// A frame for one part of a building, from its corners.
    static func part(_ w:World,_ id:Int,_ points:[P],_ face:P,_ paving:Bool,_ wall:Int,_ tile:Int)->Plot {
        let p=Plot(w,Building(id:id,name:"",points:points,height:6),face,paving:paving)
        p.wall=wall;p.tile=tile
        return p
    }
    /// Corners of a rectangle whose front runs from `a` to `b`, `deep` metres deep.
    static func block(_ a:P,_ b:P,_ deep:Double)->[P] {
        let u=normalize(b-a), back=P(u.y,-u.x)*deep
        return [a,b,b+back,a+back]
    }
    static func homes(_ width:Double,_ count:Int)->[Double] {(0..<count).map{width*Double($0)/Double(count)}}
    /// White plastic casements. The first light has a small pane at its top.
    static func casement(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ lights:Int,z:Double=0.02) {
        let each=width/Double(lights)
        for i in 0..<lights {s.window(x-width/2+each*(Double(i)+0.5),each,low,high,1,i==0 ? 2:1,white,z:z)}
    }
    /// A plain back wall: windows upstairs, a glazed door and a window below.
    static func back(_ p:Plot,_ x0:Double,_ x1:Double,_ z:Double,_ eave:Double,_ count:Int) {
        let s=p.shell(x1,x0,z), step=s.w/Double(count)
        for i in 0..<count {
            let l=step*Double(i)
            casement(s,l+step*0.3,min(1.6,step*0.32),eave-1.5,eave-0.35,2);casement(s,l+step*0.76,0.85,eave-1.2,eave-0.35,1)
            s.window(l+step*0.3,1.7,0.06,2.1,2,1,white);casement(s,l+step*0.76,1.0,1.0,2.1,1)
        }
        s.done()
    }
    /// A flat canopy or the flat roof of a porch.
    static func slab(_ s:Shell,_ l:Double,_ r:Double,_ out:Double,_ low:Double,_ deep:Double=0.2) {
        s.f.box((l+r)/2,out/2,r-l,out,low,low+deep,white);s.f.box((l+r)/2,out/2-0.02,r-l-0.08,out-0.06,low+deep,low+deep+0.03,0x5d6267)
    }
    /// Closed boarding: a flat panel with a shadow line under each board.
    static func boards(_ s:Shell,_ l:Double,_ r:Double,_ low:Double,_ high:Double,_ tint:Int,_ line:Int,_ gap:Double=0.17,z:Double=0.012) {
        s.f.panel((l+r)/2,z,r-l,low,high,tint)
        for y in stride(from:low+gap,to:high-0.03,by:gap) {s.f.panel((l+r)/2,z+0.003,r-l,y-0.014,y,line)}
    }

    // MARK: Churchill Crescent

    /// Pairs of houses that share an arched passage under a small balcony.
    enum Front {case flush, forward, gabled}
    static func churchill(_ w:World,_ paving:Bool) {
        // Five pairs. The ends and the gabled middle pair stand slightly forward.
        let a=P(870.6,186.9), b=P(938.6,160.2), p=part(w,9000000405,block(a,b,9.35),south,paving,0xad5941,0x593a30)
        let step=p.width/5
        for (i,kind) in [Front.forward,.flush,.gabled,.flush,.forward].enumerated() {pair(p,step*Double(i),step,kind,i)}
        // The pair across the corner.
        let q=part(w,9000000405,[P(868.3,181.0),P(852.1,173.7),P(848.2,182.6),P(864.7,190.0)],P(-0.41,0.91),paving,0xad5941,0x593a30)
        pair(q,0,q.width,.flush,7)
        if !paving {ends(p);ends(q)}
    }
    static func churchillEast(_ w:World,_ paving:Bool) {
        let p=part(w,9000000890,[P(951.2,156.1),P(1003.6,141.3),P(1001.4,133.7),P(949.3,148.9)],south,paving,0xad5941,0x593a30), step=p.width/4
        for i in 0..<4 {pair(p,step*Double(i),step,.flush,i+10)}
        // One more pair, set back a little, and the pair round the corner.
        let u=normalize(P(1003.6,141.3)-P(951.2,156.1)), back=P(u.y,-u.x), a=P(1003.6,141.3)+back*0.9
        let q=part(w,9000000890,block(a,a+u*15.6,7.6),south,paving,0xad5941,0x593a30)
        pair(q,0,q.width,.flush,15)
        let r=part(w,9000000890,[P(1025.7,133.2),P(1035.0,117.1),P(1028.9,113.5),P(1019.6,129.7)],P(0.87,0.5),paving,0xad5941,0x593a30)
        pair(r,0,r.width,.flush,17)
        if !paving {ends(p);ends(q);ends(r)}
    }
    static let churchillEave=5.0
    static func ends(_ p:Plot) {
        p.end(0,-0.4,-p.depth,false,churchillEave);p.end(p.width,-0.4,-p.depth,true,churchillEave)
    }
    static func pair(_ p:Plot,_ x0:Double,_ step:Double,_ kind:Front,_ seed:Int) {
        let mid=x0+step/2, grid=step/7, set=kind == .flush ? 0.32:0.0
        let drives=[mid-grid*2.6,mid+grid*2.6]
        if p.paving {
            // Gravel or concrete drives in most front gardens, and a path to each door.
            for (i,x) in drives.enumerated() {
                if (seed+i)%4 != 1 {p.lay(x,-set,3.4,12,(seed+i)%3==0 ? 0x857a72:0xd3c2a3,(seed+i)%3==0 ? .asphalt:.stone,0.05)}
                p.lay(mid+(i==0 ? -1:1)*grid,-set,0.95,12,0xaba18e,.stone,0.058)
            }
            return
        }
        let eave=churchillEave, peak=eave+p.depth/2*0.66
        let s=p.block(x0,x0+step,-set,-p.depth,eave,peak,verge:0), f=s.f, c=step/2
        // Seven tall windows upstairs. The middle one is a door to the balcony.
        for i in -3...3 where i != 0 {
            let x=c+grid*Double(i)
            s.window(x,0.78,3.22,4.66,1,2,white,sill:0xc9c4b4)
            if abs(i)>1 {
                if (seed+i)%5==0 {s.window(x,1.0,0.86,2.24,2,1,white,sill:0xc9c4b4)} else {s.window(x,0.8,0.86,2.24,1,2,white,sill:0xc9c4b4)}
                f.panel(x,0.012,1.05,2.27,2.42,0x964632)
            }
        }
        s.window(c,0.74,2.84,4.66,1,2,white)
        balcony(s,c-0.25,2.0)
        // The passage: a dark opening under a ring of brick.
        f.panel(c,0.014,1.16,-0.5,1.72,0x231d1b)
        for i in 0..<9 {
            let t=Double.pi*Double(i)/9, q=Double.pi*Double(i+1)/9
            func at(_ r:Double,_ a:Double,_ z:Double)->V {f.pos(c-r*cos(a),z,1.72+r*sin(a))}
            f.m.tri(f.pos(c,0.014,1.72),at(0.58,q,0.014),at(0.58,t,0.014),0x231d1b)
            s.face([at(0.585,t+0.02,0.018),at(0.585,q-0.02,0.018),at(0.81,q-0.02,0.018),at(0.81,t+0.02,0.018)],0x964632,s.out)
        }
        for k in [-1.0,1] {
            let x=c+k*grid*1.02, lead=k<0 ? seed%5:(seed*3+2)%5
            s.door(x,0.88,2.1,[white,0x26404f,0x24386b,white,0x5e2226][lead],white,glazed:1.0,light:false,room:.home)
            if lead==1 {
                // The dark green trellis porch in the photograph.
                f.box(x,0.42,1.5,0.84,2.28,2.35,0x3c4046)
                for e in [-0.68,0.68] {f.box(x+e,0.8,0.05,0.05,-0.2,2.28,0x2b3a33);f.box(x+e,0.05,0.05,0.05,-0.2,2.28,0x2b3a33);for y in [0.5,1.1,1.7] {f.box(x+e,0.42,0.03,0.75,y,y+0.03,0x2b3a33)}}
            }
            s.chimney(c+k*2.15,p.depth/2-set,peak-0.6,peak+1.75,1,width:0.78,brick:0xad5941)
        }
        if kind == .gabled {
            // A coped gable over the balcony with a round stone in it.
            let l=c-grid*1.5, r=c+grid*1.5, z=0.1, top=eave+2.15
            f.panel(c,z,r-l,2.7,eave,0xad5941)
            for x in [l,r] {f.box(x,z/2,0.02,z,2.7,eave,0xad5941)}
            f.box(c,z/2,r-l,z,2.66,2.7,0x964632)
            s.gable(l,r,eave,top,3.3,p.tile,0xad5941,boards:0xb6a993,z:z,over:0.02)
            f.circle(c,z+0.02,eave+0.95,0.26,0xd8cdb8)
            for x in [c-grid,c,c+grid] {s.window(x,0.76,x==c ? 2.84:3.22,4.66,1,2,white,sill:0xc9c4b4,z:z+0.02)}
            balcony(s,c-0.25,2.0,z)
        }
        s.pipe(0.08,0,eave-0.3)
        s.done()
        // The backs have the same windows without balconies.
        let g=p.shell(x0+step,x0,-p.depth)
        for i in -3...3 {
            let x=c+grid*Double(i)
            g.window(x,i==0 ? 0.6:0.85,3.25,4.6,1,2,white)
            if abs(i)>1 {g.window(x,1.1,0.95,2.1,2,1,white)} else if i != 0 {g.door(x,0.85,2.05,0xe8e6de,white,glazed:1.0,light:false,room:.home)}
        }
        g.f.panel(c,0.014,1.16,-0.5,2.2,0x231d1b)
        g.done()
    }
    /// An iron balcony with crossed bars.
    static func balcony(_ s:Shell,_ x:Double,_ width:Double,_ z:Double=0) {
        let f=s.f, iron=black, d=z+0.5, l=x-width/2, r=x+width/2, y0=2.86, y1=3.72
        f.box(x,z+0.26,width+0.06,0.54,2.72,2.8,0x4a4846)
        for y in [y0,y1] {
            f.box(x,d,width,0.03,y,y+0.03,iron)
            for e in [l,r] {f.box(e,z+0.25,0.03,0.5,y,y+0.03,iron)}
        }
        for e in [l,r] {f.box(e,d,0.035,0.035,2.8,y1,iron)}
        let count=6
        for i in 0..<count {
            let a=l+width*Double(i)/Double(count), b=l+width*Double(i+1)/Double(count)
            s.board(P(a,y0),P(b,y1),d,0.022,0.01,iron);s.board(P(b,y0),P(a,y1),d,0.022,0.01,iron)
        }
    }

    // MARK: Coombe Hill Crescent

    /// Two blocks of flats between three rows of houses, all on one outline.
    static func coombe(_ w:World,_ paving:Bool) {
        let id=9000001298, a=P(-482.9,482.0), b=P(-387.2,411.5), u=normalize(b-a), out=P(-u.y,u.x)
        func row(_ from:Double,_ to:Double,_ forward:Double,_ deep:Double)->Plot {
            part(w,id,block(a+u*from+out*forward,a+u*to+out*forward,deep),out,paving,0xa9624b,tiles)
        }
        houses(row(0,25.2,1.2,8.6),true,0);flats(row(25.2,49.1,0,11.2));flats(row(49.1,72.9,-0.4,11.0))
        houses(row(72.9,96,1.4,8.6),true,2);houses(row(96,118.8,-0.8,9.4),false,1)
    }
    static func flats(_ p:Plot) {
        let half=p.width/2, eave=5.05
        for h in [0,half] {
            if p.paving {
                p.lay(h+half/2-0.2,0,half-2,1.9,0x8c8a84,.stone,0.05)
                p.lay(h+half*0.48,1.8,1.0,9,0x98675a,.stone,0.055)
            }
        }
        if p.paving {return}
        let s=p.block(0,p.width,0,-p.depth,eave,6.9), f=s.f
        for k in [0.0,1] {
            let l=half*k
            // From the left: a window, two front doors either side of the common door, and a wide window.
            for (low,high) in [(0.95,2.05),(3.5,4.62)] {casement(s,l+1.35,1.5,low,high,2);casement(s,l+half-1.5,1.95,low,high,3)}
            for x in [4.6,7.2] {casement(s,l+x,0.82,3.62,4.62,1)}
            for x in [3.45,7.95] {s.door(l+x,0.9,2.08,0xe8e6de,white,glazed:1.2,light:false,room:.home)}
            for x in [4.45,6.95] {s.window(l+x,0.55,1.72,2.08,1,1,white)}
            for x in [4.6,7.0] {f.box(l+x,0.09,0.42,0.18,0.35,0.95,0xe4e2da)}
            // Pale brick piers hold the tiled canopy beside the glazed common door.
            f.box(l+6.35,0.5,0.24,1.0,-0.6,2.3,0xd5a679)
            s.door(l+5.72,0.9,2.12,white,white,glazed:0.25,light:false,room:.reception)
            p.lean(s,l+2.75,l+8.65,1.15,2.32,2.95)
            if k==0 {f.box(half,0.03,0.5,0.06,-0.6,eave-0.2,0xd5a679);s.pipe(half+0.02,0,eave-0.3,white,z:0.12)}
        }
        s.pipe(p.width-0.1,0,eave-0.3,white)
        s.done()
        // Gardens side: balconies cut into the wall between the windows.
        let g=p.shell(p.width,0,-p.depth)
        for k in [0.0,1] {
            let l=half*k
            for y in [0.0,2.6] {
                for x in [1.3,half-1.3] {casement(g,l+x,1.35,y+0.95,y+2.0,2)}
                for x in [4.1,7.6] {
                    g.f.panel(l+x,0.012,2.7,y+0.02,y+2.35,0x5a4a40)
                    g.window(l+x+0.15,1.9,y+0.05,y+2.1,2,1,white,z:0.03)
                    g.f.box(l+x,0.05,2.7,0.05,y+0.62,y+0.95,0x3d3630);g.f.box(l+x,0.05,2.7,0.05,y+0.2,y+0.5,0x3d3630)
                }
            }
        }
        g.done()
    }
    static func houses(_ p:Plot,_ ext:Bool,_ seed:Int) {
        let step=p.width/4, eave=5.15
        if p.paving {
            for i in 0..<4 {p.lay(step*(Double(i)+0.62),0,3.0,9,(seed+i)%2==0 ? 0x857a72:0x8d7f73,.asphalt,0.05);p.lay(step*Double(i)+1.0,0,0.9,9,0xaba18e,.stone,0.058)}
            return
        }
        let s=p.block(0,p.width,0,-p.depth,eave,7.15), f=s.f
        for i in 0..<4 {
            let l=step*Double(i), pale=(i+seed)%3 != 1
            boards(s,l+0.12,l+step-0.12,2.75,eave-0.2,pale ? 0xe8e5da:0x4b352f,pale ? 0xb9b6ac:0x33241f)
            casement(s,l+step*0.68,1.95,3.45,4.65,3,z:0.03);casement(s,l+1.05,0.95,3.45,4.65,2,z:0.03)
            casement(s,l+step*0.66,2.3,0.8,2.1,3)
            s.door(l+1.0,0.9,2.08,p.paint(),white,glazed:1.1,light:false,room:.home)
            slab(s,l+0.3,l+1.75,0.75,2.28,0.14)
            if i>0 {f.box(l,0.03,0.06,0.06,-0.5,eave-0.2,white)}
        }
        s.done()
        if ext {
            // A flat-roofed kitchen across the backs.
            let g=p.shell(p.width,0,-p.depth-2.7);g.walls(2.5,2.7,p.wall)
            g.f.box(g.w/2,-1.36,g.w+0.1,2.86,2.5,2.66,0x5d6267)
            for i in 0..<4 {let l=step*Double(i);g.window(l+step*0.35,1.7,0.06,2.1,2,1,white);casement(g,l+step*0.78,1.1,1.0,2.1,2)}
            g.done()
            let h=p.shell(p.width,0,-p.depth);for i in 0..<4 {let l=step*Double(i);casement(h,l+step*0.3,1.6,3.6,4.75,2);casement(h,l+step*0.76,0.9,3.8,4.75,1)};h.done()
        } else {back(p,0,p.width,-p.depth,eave,4)}
        p.end(0,0,-p.depth,false,eave);p.end(p.width,0,-p.depth,true,eave)
    }

    // MARK: Lambert Walk

    /// Rows of five that step down the slope. A brick store with a flat roof
    /// stands between each two front doors.
    static func lambert(_ w:World,_ b:Building,_ face:P,_ paving:Bool) {
        let whole=Plot(w,b,face,paving:false), step=whole.width/5, deep=whole.depth
        for i in 0..<5 {
            let x=step*Double(i), q=[whole.at(x,0),whole.at(x+step,0),whole.at(x+step,-deep),whole.at(x,-deep)]
            let p=part(w,b.id,q,face,paving,0x6b4c44,tiles), turned=i%2==1
            func at(_ t:Double)->Double {turned ? step-t:t}
            if paving {p.lay(at(2.95),0,0.95,6.5,0xaba18e,.stone,0.058);continue}
            let s=p.block(0,step,0,-deep,4.95,7.15,verge:0.04), f=s.f
            // A white panel fills the wall under the sitting room window.
            f.panel(at(1.4),0.02,1.95,0.05,0.9,0xe8e6de);casement(s,at(1.4),1.95,0.9,2.15,3)
            casement(s,at(1.4),1.95,3.5,4.6,3);casement(s,at(4.25),1.2,3.5,4.6,2)
            s.door(at(2.95),0.86,2.1,[0xe8e6de,0x3c4046,0x24386b,0x5e2226,0xe8e6de][i],white,glazed:0.9,light:false,room:.home)
            let near=3.5, l=min(at(near),at(step)), r=max(at(near),at(step))
            f.box((l+r)/2,0.6,r-l,1.2,-0.7,2.42,p.wall)
            slab(s,min(l,at(2.45)),max(r,at(2.45)),1.28,2.42)
            if turned {s.pipe(0.0,0,4.6,white)}
            s.done();back(p,0,step,-deep,4.95,1)
            if i==0 {p.end(0,0,-deep,false,4.95)};if i==4 {p.end(step,0,-deep,true,4.95)}
        }
    }

    // MARK: Roundhead Drive

    static func roundhead(_ w:World,_ b:Building,_ paving:Bool) {
        var q=b.points, face=west, blank=0.0
        switch b.id {
        case 734236839:
            // The bar of the L. Its corner is drawn with the arm.
            q=[b.points[0],P(b.points[1].x-3.9,b.points[1].y),P(b.points[1].x-3.9,b.points[4].y),b.points[5]];face=south
        case 734236840:
            q=q.map{$0.y < -701 ? P($0.x,$0.y-6.9):$0};blank=6.9
        default:break
        }
        let p=part(w,b.id,q,face,paving,0xa9624b,tiles), eave=5.05
        // Seen from the street, the hidden corner is at the left of the arm and the right of the bar.
        let bar=b.id==734236839, l=blank, r=bar ? p.width-4.3:p.width
        let count=3, step=(r-l)/Double(count)
        func door(_ i:Int)->Double {l+step*Double(i)+(i%2==0 ? step-0.8:0.8)}
        if paving {for i in 0..<count {p.lay(door(i),0,0.95,b.id==734236892 ? 1.8:6,0xaba18e,.stone,0.058)};return}
        let s=p.block(0,p.width,0,-p.depth,eave,7.15)
        for i in 0..<count {
            let x=l+step*Double(i), m=i%2==0 ? 1.0:-1.0, c=x+step/2
            casement(s,c-m*step*0.18,1.75,3.45,4.6,3);casement(s,c+m*step*0.3,0.85,3.65,4.6,2)
            casement(s,c-m*step*0.18,1.85,0.8,2.1,3)
            s.door(door(i),0.88,2.08,p.paint(),white,glazed:1.1,light:false,room:.home)
            slab(s,door(i)-0.75,door(i)+0.75,0.8,2.3,0.14)
            if i>0 {s.pipe(x,0,eave-0.35)}
        }
        s.done();back(p,l,bar ? p.width:r,-p.depth,eave,3)
        p.end(0,0,-p.depth,false,eave);p.end(p.width,0,-p.depth,true,eave)
    }
    /// The two garages in front of the south row, under one flat roof.
    static func garages(_ w:World,_ b:Building) {
        let p=Plot(w,b,west,paving:false), s=p.shell(0,p.width,0), wall=0xa9624b
        s.walls(2.5,p.depth+2.0,wall)
        s.f.box(s.w/2,-(p.depth+2)/2+0.05,s.w+0.12,p.depth+2.1,2.5,2.68,0x4a4846)
        for (x,tint) in [(s.w*0.27,0x9f9d95),(s.w*0.73,0xe8e6de)] {p.garage(s,x,2.25,tint)}
        s.done()
    }
    /// Two houses at the end of a row, copied from the pair beside them.
    static func pairOnCorner(_ w:World,_ b:Building,_ paving:Bool) {
        let p=Plot(w,b,P(0.72,0.69),paving:paving), step=p.width/2, eave=5.1;p.wall=0xa65a3f;p.tile=tiles
        if paving {for i in 0..<2 {p.lay(step*Double(i)+0.9,0,0.95,5,0xaba18e,.stone,0.058)};return}
        let s=p.block(0,p.width,0,-p.depth,eave,7.0)
        for i in 0..<2 {
            let l=step*Double(i)
            casement(s,l+step*0.66,1.75,3.45,4.65,3);casement(s,l+0.95,0.8,3.6,4.65,1);casement(s,l+step*0.66,2.0,0.85,2.1,3)
            s.door(l+0.9,0.88,2.08,p.paint(),white,glazed:1.1,light:false,room:.home);slab(s,l+0.2,l+1.6,0.75,2.3,0.14)
        }
        s.pipe(step,0,eave-0.35);s.done();back(p,0,p.width,-p.depth,eave,2)
        p.end(0,0,-p.depth,false,eave);p.end(p.width,0,-p.depth,true,eave)
    }
    /// Five small houses, each set forward or back from the next.
    static func stepped(_ w:World,_ b:Building,_ paving:Bool) {
        // The outlines stop short of the back walls, so every house gets the same depth.
        let p=Plot(w,b,P(0.7,-0.7),paving:paving), eave=5.0, deep=8.8;p.wall=0xa65a3f;p.tile=tiles
        if paving {p.lay(0.95,0,0.95,5,0xaba18e,.stone,0.058);return}
        let s=p.block(0,p.width,0,-deep,eave,6.9)
        casement(s,p.width*0.66,1.75,3.4,4.55,3);casement(s,1.0,0.8,3.55,4.55,1);casement(s,p.width*0.66,1.9,0.85,2.1,3)
        s.door(0.95,0.88,2.08,p.paint(),white,glazed:1.1,light:false,room:.home);slab(s,0.25,1.65,0.75,2.3,0.14)
        s.pipe(p.width-0.1,0,eave-0.35);s.done()
        back(p,0,p.width,-deep,eave,1)
        p.end(0,0,-deep,false,eave);p.end(p.width,0,-deep,true,eave)
    }
    /// The rear halves of four pairs whose fronts the game draws as separate buildings.
    static func behind(_ w:World,_ b:Building) {
        let face=b.id==734237438 ? P(-0.86,0.51):P(-0.68,0.73)
        let p=Plot(w,b,face,paving:false), eave=4.75;p.wall=0xb06548;p.tile=tiles
        let s=p.block(0,p.width,0,-p.depth,eave,6.25);s.done()
        back(p,0,p.width,-p.depth,eave,2)
        p.end(0,0,-p.depth,false,eave);p.end(p.width,0,-p.depth,true,eave)
    }

    // MARK: Orchard Close

    static func orchard(_ w:World,_ paving:Bool) {
        let id=9000000541, a=P(717.3,171.9), b=P(769.3,153.8), u=normalize(b-a), n=P(-u.y,u.x), third=distance(a,b)/3
        for i in 0..<3 {
            // Each two bungalows stand a little higher than the last, up the slope.
            let l=a+u*third*Double(i)+n*(i==1 ? 0.35:0), p=part(w,id,block(l,l+u*third,9.7),n,paving,0xa65a3f,tiles)
            if paving {for x in homes(p.width,2) {if !(i==1 && x>1) {p.lay(x+3.15,0,0.95,4,0x77736d,.stone,0.058)}};continue}
            bungalows(p,0,p.width,p.depth,5.6,2,left:i==0 ? 0.9:0,right:i==2 ? 0.9:0,skip:i==1 ? 1:nil)
        }
        let q=part(w,id,[P(739.9,164.2),P(746.0,182.1),P(752.9,179.7),P(746.6,161.4)],P(0.945,-0.326),paving,0xa65a3f,tiles)
        if paving {for x in homes(q.width-2,2) {q.lay(x+3.15,0,0.95,3,0x77736d,.stone,0.058)};return}
        bungalows(q,0,q.width,q.depth,5.2,2,left:0.9,right:0)
    }
    /// Low brick homes under one steep roof, each with a gabled brick porch.
    static func bungalows(_ p:Plot,_ x0:Double,_ x1:Double,_ deep:Double,_ peak:Double,_ count:Int,left:Double,right:Double,skip:Int?=nil) {
        let s=p.shell(x0,x1,0), f=s.f, wall=0xa65a3f, eave=2.45, step=s.w/Double(count);p.wall=wall
        s.walls(eave,deep,wall);s.roof(eave,peak,deep,tiles,wall,left:left,right:right,over:0.3)
        let k=(peak-eave)/(deep/2)
        for i in 0..<count where i != skip {
            let l=step*Double(i), x=l+1.5, out=1.15, half=1.08
            // The porch, with an arched window or a niche in its front.
            f.box(x,out/2,half*2,out,-0.7,2.3,wall)
            s.gable(x-half,x+half,2.25,3.75,(3.75-eave)/k+0.1,tiles,wall,boards:0x964632,z:out+0.005,over:0.1)
            if (i+count)%3==0 {f.panel(x+0.2,out+0.012,0.6,0.9,2.0,0x4b2f28)} else {s.window(x,0.62,0.95,2.0,1,2,white,head:.arch,trim:0x964632,z:out+0.02)}
            s.door(l+3.15,0.88,2.05,0xe8e6de,white,glazed:0.9,light:false,room:.home)
            for (c,wide,n) in [(l+5.0,1.7,3),(l+step-0.95,1.05,2)] {
                s.casement(c,wide,0.95,2.02,n,1,2,white,sill:0x98533d)
                f.panel(c,0.012,wide+0.2,2.04,2.24,0x964632)
            }
            f.rod(f.pos(l+5.6,-deep*0.3,eave+k*deep*0.3-0.1),f.pos(l+5.6,-deep*0.3,eave+k*deep*0.3+0.45),0.06,0xd8d5cc,6)
        }
        s.pipe(step,0,2.2);s.done()
        let g=p.shell(x1,x0,-deep), w=g.w/Double(count)
        for i in 0..<count {let l=w*Double(i);g.window(l+w*0.3,1.6,0.06,2.05,2,1,white);casement(g,l+w*0.7,1.1,1.0,2.05,2)}
        g.done()
    }

    // MARK: Town Farm

    /// The black boarded barn beside the lane, the lower range that carries it
    /// on, and the arm that closes the yard.
    static func farm(_ w:World) {
        let id=9000000245, a=P(-722.5,-81.0), b=P(-747.5,-121.3), u=normalize(b-a), cut=26.8
        let tar=0x2b2826, seam=0x171514, red=0x774736
        func clad(_ s:Shell,_ l:Double,_ r:Double,_ low:Double,_ high:Double) {boards(s,l,r,low,high,tar,seam,0.21,z:0.03)}
        func plinth(_ s:Shell,_ l:Double,_ r:Double,_ high:Double) {s.f.box((l+r)/2,0.03,r-l,0.1,-0.7,high,stone)}
        func light(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ lights:Int) {s.casement(x,width,low,high,lights,1,1,tar,z:0.05,sill:tar)}
        let deep=6.25, eave=4.0, peak=7.05
        do {
            let s=Shell(w,id,a,a+u*cut,rise:0.12), f=s.f, base=s.base
            s.walls(eave,deep,tar);s.roof(eave,peak,deep,red,tar,over:0.3)
            clad(s,0,s.w,0.6,eave-0.15);plinth(s,0,s.w,0.6)
            light(s,5.0,0.95,1.35,2.65,2);light(s,12.2,0.8,1.35,2.5,2);light(s,16.6,0.8,1.35,2.5,2);light(s,21.4,1.15,1.35,2.5,2)
            // Tall cart doors, boarded below and glazed above.
            let c=8.6
            f.box(c,0.05,3.5,0.1,-0.4,3.72,tar)
            for i in 0..<4 {
                let x=c-1.2+0.8*Double(i)
                s.window(x,0.76,2.45,3.55,1,1,tar,z:0.12);f.panel(x,0.115,0.74,0.1,2.36,0x33302d)
            }
            f.box(c,0.13,0.04,0.02,0.1,2.36,seam);f.box(c+0.62,0.16,0.3,0.1,1.0,1.4,0x3c4046)
            for x in [c-2.1,14.4] {f.box(x,0.12,0.12,0.18,2.0,2.3,0x3a3a3c)}
            f.box(3.4,0.05,0.9,0.02,1.75,1.93,0xe8e6de)
            // Rooflights and a flue.
            let k=(peak-eave)/(deep/2)
            for x in [9.6,17.0] {s.face([s.at(x-0.4,0.9,eave+k*0.9+0.06),s.at(x+0.4,0.9,eave+k*0.9+0.06),s.at(x+0.4,2.0,eave+k*2+0.06),s.at(x-0.4,2.0,eave+k*2+0.06)],0x344451,V(0,1,0)+s.out)}
            f.rod(f.pos(15.6,-deep/2-0.3,peak-0.3),f.pos(15.6,-deep/2-0.3,peak+1.1),0.1,0x3a3a3c,8)
            s.done()
            // The end by the road, and the yard side.
            let e=Shell(w,id,a+P(u.y,-u.x)*deep,a);e.m.offset=base
            clad(e,0,e.w,0.6,eave);plinth(e,0,e.w,0.6)
            for i in 0..<13 {let y=eave+0.21*Double(i), half=(1-(y-eave)/(peak-eave))*e.w/2;if half>0.15 {e.f.panel(e.w/2,0.02,half*2,y,y+0.014,seam)}}
            light(e,e.w/2,1.1,1.3,2.5,2);light(e,e.w/2,0.9,4.4,5.3,2);e.done()
            let g=Shell(w,id,a+u*cut+P(u.y,-u.x)*deep,a+P(u.y,-u.x)*deep);g.m.offset=base
            clad(g,0,g.w,0.6,eave-0.15);plinth(g,0,g.w,0.6)
            g.f.box(g.w-8.6,0.05,3.4,0.1,-0.3,3.5,tar)
            for i in 0..<4 {g.window(g.w-9.8+0.8*Double(i),0.76,0.15,3.4,1,2,tar,z:0.12)}
            for x in [4.0,9.0,13.5,23.0] {light(g,x,1.0,1.2,2.4,2)}
            g.done()
        }
        // The lower range beyond, of stone with boarded doors.
        do {
            let s=Shell(w,id,a+u*cut,b,rise:0.1), base=s.base
            s.walls(2.7,deep-0.3,stone);s.roof(2.7,5.2,deep-0.3,red,stone,over:0.25)
            for x in [2.6,8.4,14.2] {
                s.f.box(x,0.03,2.7,0.06,-0.3,2.35,0x8a6a48)
                for i in 0..<9 {s.f.panel(x-1.2+0.3*Double(i),0.064,0.02,-0.1,2.3,0x5f4730)}
            }
            for x in [5.5,11.3,17.6] {light(s,x,0.8,1.1,2.0,2)}
            s.done()
            let g=Shell(w,id,b+P(u.y,-u.x)*(deep-0.3),a+u*cut+P(u.y,-u.x)*(deep-0.3));g.m.offset=base
            for x in [9.0,13.0,17.5] {light(g,x,1.1,0.9,2.0,2)}
            g.done()
        }
        do {
            let s=Shell(w,id,P(-764.3,-105.8),P(-749.4,-114.1),rise:0.1)
            s.walls(2.5,5.3,stone);s.roof(2.5,4.7,5.3,red,stone,over:0.25)
            for x in [2.2,6.6,11.0] {light(s,x,1.3,0.9,2.05,2)}
            for x in [4.4,8.9] {s.door(x,0.9,2.05,tar,tar,glazed:1.1,light:false,room:.home)}
            s.done()
        }
    }
}
