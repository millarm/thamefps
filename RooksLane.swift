import Foundation
import simd

/// Rooks Lane, Rooks Court, Dorchester Place, Lincoln Place and Hazelton Close: small
/// staggered brick terraces of the 1980s, with a few older and newer houses
/// between them. Openings, materials and colours are read by eye from sale
/// photographs. Positions start from the mapped outlines. Where the map has no
/// outline they are estimated from the aerial view.
///
/// Distances are metres in the frame of one row: x from its left end as seen
/// from the street, z towards the street.
enum RooksLane {
    static let red=0xa65a3f, dark=0x964632, cream=0xeee9df, white=0xeeeae0, brown=0x3a2a25, maroon=0x5b2d2c
    static let tiles=0x554847, clay=0x704739, gutter=0x26272a, blue=0x45424a, cedar=0xb07a50

    // MARK: Outlines

    struct Row {
        let o:P, u:P, n:P
        /// `degrees` turns the row clockwise on the map from due east.
        init(_ x:Double,_ z:Double,_ degrees:Double) {let a=degrees*Double.pi/180;o=P(x,z);u=P(cos(a),sin(a));n=P(-sin(a),cos(a))}
        init(_ a:P,_ b:P) {o=a;u=normalize(b-a);n=P(-u.y,u.x)}
        func at(_ x:Double,_ z:Double)->P {o+u*x+n*z}
        func box(_ x0:Double,_ x1:Double,_ z0:Double,_ z1:Double)->[P] {[at(x0,z1),at(x0,z0),at(x1,z0),at(x1,z1)]}
    }
    static let south=Row(-149.3,137.2,21), west=Row(-138.5,121.7,-68), east=Row(-91,76,112), north=Row(-127,74,18), southern=Row(-128.7,174.6,21)
    static let courtyard=Row(P(-72.55,158.62),P(-80.78,155.33)), lowWing=Row(P(-92.15,163.08),P(-99.34,180.99)), gardens=Row(P(-99.34,180.99),P(-84.76,186.88))
    static let eight=Row(P(-75.91,125.86),P(-78.01,131.1)), yard=Row(P(-61.35,113.36),P(-67.67,129.15))
    static let fourteen=Row(P(-69.23,107.82),P(-53.65,114.03)), twelve=Row(P(-50.51,106.16),P(-66.08,99.94)), lockup=Row(P(-80.52,136.45),P(-83.48,143.92))
    static let hazelton=Row(P(-152.0,63.08),P(-162.78,91.51)), pairOff=Row(P(-172.67,113.5),P(-160.2,118.35))
    static let lane=Row(P(65.52,174.22),P(49.97,208.57)), rookery=Row(P(92.32,183.99),P(79.22,177.38)), behind=Row(P(93.82,203.06),P(73.43,192.4))
    static let villas=Row(P(48.34,211.38),P(44.04,219.58)), flats=Row(P(52.58,258.89),P(30.2,247.89)), eleven=Row(P(74.17,169.98),P(81.63,157.07))
    static let bungalows=[9000001122:Row(P(23.84,229.41),P(31.17,214.16)),9000001125:Row(P(34.94,206.32),P(42.26,191.08)),9000001121:Row(P(12.94,252.05),P(20.06,237.16))]
    /// Nos 65 to 75 across the car park, the workshop beside them, and the pub's barns.
    static let court75=Row(P(50.47,236.94),P(43.48,251.12)), workshop=Row(P(49.55,225.46),P(45.49,233.71)), barn=Row(P(60.80,156.08),P(81.23,112.73)), diner=Row(P(46.5,147),P(58.44,121.2))
    /// The red brick house opposite the barn, then the corner of Hazelton Close.
    static let laneNorth=Row(P(78.4,128.43),P(74.88,133.75)), laneSouth=Row(P(76.85,135.05),P(71.76,144.59))
    static let hipped=Row(P(-206.3,83.4),P(-191.73,88.38)), fortyNine=Row(P(-175.0,96.0),P(-179.04,107.0)), wing49=Row(P(-178.16,94.9),P(-180.2,100.31)), store49=Row(P(-176.5,85.86),P(-177.9,89.27)), gabled=Row(P(-213.18,62.64),P(-217.59,73.84))

    static let lincolnSouth=9000001135, lincolnWest=9000001136, southernRow=9000001139
    static let lincolnWestEnd=9800000101, lincolnNorth=9800000102, lincolnEast=9800000103, lincolnEastEnd=9800000104, garages=9800000105, eightWing=9800000106, lockups=[9800000107,9800000108,9800000109], dinerId=9800000141

    /// Garages of the two courts behind Lincoln Place, each from its door side.
    static let courts=[Row(-82.2,90.6,22),Row(-91.6,100.6,22),Row(-89.6,121.6,202)]

    /// Outlines that the map lacks, or has too short.
    static let outlines:[(Int,[P])]=[
        (lincolnSouth,south.box(0.2,25,-10,1)),(lincolnWest,west.box(0,12,-6.6,1.2)),(lincolnWestEnd,west.box(15.5,35.5,-9.2,1)),
        (lincolnNorth,north.box(1.9,20.5,-3.4,6.1)),
        (lincolnEast,[east.at(3.6,-7.4),east.at(3.6,2),east.at(15.6,2),east.at(15.6,3),east.at(23,3),east.at(23,5),east.at(32.4,5),east.at(32.4,-3),east.at(15.6,-4.6),east.at(15.6,-7.4)]),
        (lincolnEastEnd,[east.at(35.4,-4.6),east.at(35.4,3.4),east.at(51,3.2),east.at(55,2.2),east.at(55,-2),east.at(64,-2),east.at(64,-4.5),east.at(76,-5),east.at(76,-12.2),east.at(55,-9.6),east.at(55,-4.6)]),
        (southernRow,southern.box(0,20.8,-8.6,0)),(garages,southern.box(21,27.2,-6.2,-1)),(eightWing,eight.box(5.6,11.4,-4.6,0)),
        (dinerId,diner.box(0,28.4,-6,0)),(9610000022,workshop.box(0,9.2,-18.5,0)),(9640000526,court75.box(0,15.8,-7.4,0)),
        (lockups[0],courts[0].box(0,7.4,-5.2,0)),(lockups[1],courts[1].box(0,8.4,-5.4,0)),(lockups[2],courts[2].box(0,5.8,-5.4,0)),
    ]
    static func fit(_ survey:inout Survey) {
        for (id,p) in outlines {
            if let i=survey.buildings.firstIndex(where:{$0.id==id}) {
                let b=survey.buildings[i];survey.buildings[i]=Building(id:id,name:b.name,points:p,height:b.height)
            } else {survey.buildings.append(Building(id:id,name:"",points:p,height:4.9))}
        }
        // The lidar took parts of the unmapped rows for trees.
        for i in survey.trees.indices.reversed() where outlines.contains(where:{inside(P(survey.trees[i].x,survey.trees[i].y),$0.1)}) {
            survey.trees.remove(at:i);survey.radii.remove(at:i);survey.crowns.remove(at:i)
        }
    }

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case lincolnSouth:lincolnOdd(w)
        case lincolnWest,lincolnWestEnd:lincolnUpper(w,b.id==lincolnWest)
        case lincolnNorth:lincolnTop(w)
        case lincolnEast:lincolnEven(w)
        case lincolnEastEnd:lincolnLow(w)
        case southernRow:southernRoad(w)
        case garages:shed(w,garages,southern,21,27.2,-1,5.2,2.3,4.0)
        case 9000001106:dorchesterSouth(w)
        case 9000001109:dorchesterCourt(w)
        case 9000001107,9800000065:break   // Drawn with the houses that it joins.
        case lockups[0],lockups[1],lockups[2]:lockupRow(w,lockups.firstIndex(of:b.id)!)
        case 9000001110:shed(w,b.id,lockup,0,8,0,6,2.45,4.4,hip:2.6)
        case 9000001111:dorchesterYard(w)
        case eightWing:break
        case 9000001113:dorchesterNorth(w)
        case 9000001132:hazeltonClose(w)
        case 154792774:southernPair(w)
        case 154792799:break
        case 9000001154:rooksFront(w)
        case 9000001155:rooksBack(w)
        case 9000001156:rooksCourt(w)
        case 9000001158:rooksEleven(w)
        case 9000001126:villaPair(w)
        case 9000001123:courtFlats(w)
        case 9000001121,9000001122,9000001125:bungalow(w,b.id)
        case BlackHorse.id:barnSide(w);return false   // The pub itself is drawn as before.
        case dinerId:shed(w,dinerId,diner,0,28.4,0,6,2.7,5.2)
        case 1035876428:laneHouse(w)
        case 9610000022:workshopFront(w)
        case 9640000526:courtHouses(w)
        case 154791896:cornerPair(w)
        case 154792530:break
        case 154791407:gabledHouse(w)
        case 154792749:number49(w)
        case 9000001129:garage49(w)
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// What stands on a front, with x from the left end of its house.
    enum Item {
        case up(Double,Double), down(Double,Double), small(Double)
        case oriel(Double,Int), dormer(Double,Int,Int), gablet(Double,Double)
        case door(Double,Int), hood(Double,Double), store(Double,Double), porch(Double)
    }
    struct Look {
        var wall=RooksLane.red, upper:Int?=nil, split=2.62, tile=RooksLane.tiles, frame=RooksLane.white, sill=RooksLane.dark, boards=RooksLane.brown
        /// Distance from the front to the ridge, the eave behind, hips, and a way through.
        var ridge:Double?=nil, back:Double?=nil, left=0.0, right=0.0, pass:(Double,Double)?=nil, glass=true
    }

    /// Walls and roof of one block. Its shell keeps the block's own floor level.
    static func block(_ w:World,_ id:Int,_ r:Row,_ x0:Double,_ x1:Double,_ z:Double,_ depth:Double,_ eave:Double,_ peak:Double,_ k:Look=Look())->Shell {
        let a=r.at(x0,z), b=r.at(x1,z), s=Shell(w,id,a,b)
        s.m.offset=[0.0,0.5,1.0].map{w.survey.height(a+(b-a)*$0)}.max()!+0.1
        let W=s.w, rz=k.ridge ?? depth/2, eb=k.back ?? eave, over=0.24, up=V(0,1,0)
        let bands:[(Double,Double,Int)]=k.upper.map{[(-0.7,k.split,k.wall),(k.split,eave,$0)]} ?? [(-0.7,eave,k.wall)]
        for (d,side,top) in [(0.0,1.0,eave),(depth,-1.0,eb)] {
            for (lo,hi,tint) in bands {
                let high=min(hi==eave ? top:hi,top)
                if high<=lo {continue}
                if let (l,q)=k.pass,lo<0 {
                    let head=2.3
                    for (p,e) in [(0,l),(q,W)] where e>p+0.02 {s.face([s.at(p,d,lo),s.at(e,d,lo),s.at(e,d,head),s.at(p,d,head)],tint,s.out*side)}
                    s.face([s.at(0,d,head),s.at(W,d,head),s.at(W,d,high),s.at(0,d,high)],tint,s.out*side)
                } else {s.face([s.at(0,d,lo),s.at(W,d,lo),s.at(W,d,high),s.at(0,d,high)],tint,s.out*side)}
            }
        }
        if let (l,q)=k.pass {
            for (x,t) in [(l,1.0),(q,-1.0)] {s.face([s.at(x,0,-0.7),s.at(x,depth,-0.7),s.at(x,depth,2.3),s.at(x,0,2.3)],k.wall,v(s.u*t,0))}
            s.face([s.at(l,0,2.3),s.at(q,0,2.3),s.at(q,depth,2.3),s.at(l,depth,2.3)],0xd8d2c6,-up)
        }
        for (x,t,h) in [(0.0,-1.0,k.left),(W,1.0,k.right)] {
            let foot=k.upper != nil && eb>k.split ? k.split:-0.7
            if foot>0 {s.face([s.at(x,0,-0.7),s.at(x,depth,-0.7),s.at(x,depth,foot),s.at(x,0,foot)],k.wall,v(s.u*t,0))}
            var p=[s.at(x,0,foot),s.at(x,depth,foot),s.at(x,depth,eb)]
            if h==0 {p.append(s.at(x,rz,peak))}
            p.append(s.at(x,0,eave));s.face(p,foot>0 ? k.upper!:k.wall,v(s.u*t,0))
        }
        // Both slopes, hipped by `left` and `right` metres.
        let lowF=eave-(peak-eave)/rz*over, lowB=eb-(peak-eb)/(depth-rz)*over, v0=k.left>0 ? over:0.1, v1=k.right>0 ? over:0.1
        let r0=s.at(k.left>0 ? k.left:-0.1,rz,peak), r1=s.at(k.right>0 ? W-k.right:W+0.1,rz,peak)
        let f0=s.at(-v0,-over,lowF), f1=s.at(W+v1,-over,lowF), b0=s.at(-v0,depth+over,lowB), b1=s.at(W+v1,depth+over,lowB)
        s.face([f0,f1,r1,r0],k.tile,up);s.face([b0,b1,r1,r0],k.tile,up)
        if k.left>0 {s.face([f0,b0,r0],k.tile,up)};if k.right>0 {s.face([f1,b1,r1],k.tile,up)}
        s.f.rod(r0,r1,0.1,s.shade(k.tile,0.9),6)
        for (p,q,o) in [(f0,f1,s.out),(b1,b0,-s.out)] {
            let drop=V(0,0.17,0)
            s.face([p,q,q-drop,p-drop],k.boards,o)
            s.face([p-drop,q-drop,q-drop-o*over,p-drop-o*over],k.boards,-up)
            s.f.rod(p+o*0.05-V(0,0.05,0),q+o*0.05-V(0,0.05,0),0.055,gutter,6)
        }
        for (p,q,t,h) in [(f0,r0,-1.0,k.left),(b0,r0,-1.0,k.left),(f1,r1,1.0,k.right),(b1,r1,1.0,k.right)] where h==0 {
            let drop=V(0,0.2,0), o=v(s.u*(t*0.012),0)
            s.face([p+o,q+o,q-drop+o,p-drop+o],k.boards,v(s.u*t,0))
        }
        return s
    }
    static func casement(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ k:Look,z:Double=0.02) {
        s.casement(x,width,low,high,width>1.55 ? 3:width>0.8 ? 2:1,1,1,k.frame,z:z,sill:k.sill)
    }
    /// Tiles on dark timber brackets over a door, from l to r.
    static func hood(_ s:Shell,_ l:Double,_ r:Double,_ k:Look,reach d:Double=1.0,low:Double=2.32,high:Double=2.98) {
        let f=s.f
        s.face([f.pos(l,d,low),f.pos(r,d,low),f.pos(r,0,high),f.pos(l,0,high)],k.tile,V(0,1,0))
        s.face([f.pos(l,0,low-0.03),f.pos(r,0,low-0.03),f.pos(r,d,low-0.03),f.pos(l,d,low-0.03)],k.boards,V(0,-1,0))
        for (x,t) in [(l,-1.0),(r,1.0)] {
            s.face([f.pos(x,0,low-0.12),f.pos(x,d,low-0.12),f.pos(x,d,low),f.pos(x,0,high)],k.boards,v(s.u*t,0))
            f.rod(f.pos(x-t*0.06,0.03,low-0.85),f.pos(x-t*0.06,d-0.15,low-0.1),0.045,k.boards,4)
        }
        f.box((l+r)/2,d,r-l,0.04,low-0.14,low+0.01,k.boards)
        f.box((l+r)/2,0.02,r-l,0.05,high-0.02,high+0.07,0x8a8f93)
    }
    /// A small tiled gable on brackets.
    static func porch(_ s:Shell,_ x:Double,_ k:Look,width:Double=1.6,reach d:Double=0.95,brick:Bool=false,face:Int?=nil) {
        let l=x-width/2, r=x+width/2
        s.gable(l,r,2.3,2.3+width*0.42,0,k.tile,face ?? k.wall,boards:k.boards,z:d,over:0.08)
        s.face([s.f.pos(l,0,2.28),s.f.pos(r,0,2.28),s.f.pos(r,d,2.28),s.f.pos(l,d,2.28)],k.boards,V(0,-1,0))
        for q in [l+0.08,r-0.08] {
            if brick {s.f.box(q,d/2,0.16,d,-0.6,2.3,k.wall)} else {s.f.rod(s.f.pos(q,0.03,1.45),s.f.pos(q,d-0.1,2.22),0.045,k.boards,4)}
        }
    }
    /// The openings of one house whose left end is `at` along the shell.
    static func fill(_ s:Shell,_ at:Double,_ eave:Double,_ k:Look,_ items:[Item]) {
        for item in items {
            switch item {
            case .up(let x,let w):casement(s,at+x,w,eave-(w>0.8 ? 1.42:1.25),eave-0.3,k)
            case .small(let x):casement(s,at+x,0.5,1.2,2.05,k)
            case .down(let x,let w):
                casement(s,at+x,w,0.92,2.05,k);s.f.panel(at+x,0.008,w+0.24,2.05,2.27,dark)
            case .oriel(let x,let board):
                let lo=eave-1.55, hi=eave-0.2, c=at+x
                s.f.box(c,0.15,1.42,0.3,lo-0.13,hi+0.12,k.frame);casement(s,c,1.24,lo,hi,k,z:0.31)
                s.gable(c-0.78,c+0.78,hi+0.1,hi+0.92,1.9,k.tile,board,boards:k.boards,z:0.31,over:0.1)
            case .dormer(let x,let cheek,let board):
                let lo=eave+0.06, c=at+x
                s.dormer(c,1.4,0.02,lo,lo+1.12,cheek,k.tile,2,1,frame:k.frame,rise:0.82,deep:2.0,boards:k.boards)
                s.face([s.at(c-0.62,0.006,lo+1.2),s.at(c+0.62,0.006,lo+1.2),s.at(c,0.006,lo+1.84)],board,s.out)
            case .gablet(let x,let w):
                let c=at+x, h=w/2+0.35
                s.f.panel(c,0.012,h*2,eave-0.5,eave+0.12,k.wall)
                s.gable(c-h,c+h,eave+0.1,eave+0.1+h*0.85,2.1,k.tile,k.wall,boards:k.boards,z:0.013,over:0.28)
                casement(s,c,w,eave-1.05,eave+0.12,k,z:0.03)
            case .door(let x,let tint):
                s.door(at+x,0.9,2.06,tint,k.frame==white ? white:brown,glazed:tint==white ? 1.45:1.2,light:false,room:.home)
            case .hood(let l,let r):hood(s,at+l,at+r,k)
            case .store(let x,let w):s.f.box(at+x,0.42,w,0.84,-0.6,2.3,k.wall)
            case .porch(let x):porch(s,at+x,k)
            }
        }
    }
    /// Garden doors and windows, for each house of a block.
    static func rear(_ w:World,_ id:Int,_ r:Row,_ cuts:[Double],_ z:Double,_ eave:Double,_ k:Look) {
        for (a,b) in zip(cuts,cuts.dropFirst()) {
            let p=r.at(b,z), q=r.at(a,z), s=Shell(w,id,p,q), c=s.w/2
            s.m.offset=[0.0,0.5,1.0].map{w.survey.height(p+(q-p)*$0)}.max()!+0.1
            if eave>4.5 {casement(s,c-0.95,1.1,eave-1.42,eave-0.3,k);casement(s,c+0.95,0.95,eave-1.42,eave-0.3,k)}
            if eave>2.4 {s.casement(c-0.5,1.6,0.08,2.05,2,1,1,k.frame,sill:0x9a8f80);if s.w>3.6 {casement(s,c+1.1,0.7,0.95,2.05,k)}}
            s.done()
        }
    }
    /// The end wall of a block, seen from outside. x runs from its left.
    static func end(_ w:World,_ id:Int,_ r:Row,_ x:Double,_ z:Double,_ depth:Double,_ right:Bool,_ paint:(Shell)->Void) {
        let p=r.at(x,right ? z:z-depth), q=r.at(x,right ? z-depth:z), s=Shell(w,id,p,q)
        s.m.offset=[0.0,0.5,1.0].map{w.survey.height(p+(q-p)*$0)}.max()!+0.1
        paint(s);s.done()
    }
    /// A block of whole houses, with their fronts and backs.
    static func terrace(_ w:World,_ id:Int,_ r:Row,_ cuts:[Double],_ z:Double,_ depth:Double,_ eave:Double,_ peak:Double,_ k:Look,_ houses:[[Item]]) {
        let s=block(w,id,r,cuts[0],cuts.last!,z,depth,eave,peak,k)
        for (i,h) in houses.enumerated() {
            fill(s,cuts[i]-cuts[0],eave,k,h)
            if i>0 {s.pipe(cuts[i]-cuts[0],0,eave-0.4,gutter)}
        }
        s.done()
        if k.glass {rear(w,id,r,cuts,z-depth,k.back ?? eave,k)}
    }
    static func shed(_ w:World,_ id:Int,_ r:Row,_ x0:Double,_ x1:Double,_ z:Double,_ depth:Double,_ eave:Double,_ peak:Double,hip:Double=0) {
        block(w,id,r,x0,x1,z,depth,eave,peak,Look(left:hip,right:hip)).done()
    }
    /// Ground from a wall towards the road, as far as the kerb or `most` metres.
    static func strip(_ w:World,_ r:Row,_ x:Double,_ z:Double,_ width:Double,_ most:Double,_ tint:Int,_ kind:SurfaceKind) {
        func reach(_ x:Double)->Double {
            var d=0.4
            while d<most {
                let p=r.at(x,z+d)
                if w.town.roads.contains(where:{$0.width>=3.5 && distance(LocalStreets.nearest($0.points,p),p)<$0.width/2+0.05}) {break}
                if w.survey.buildings.contains(where:{b in !outlines.contains{$0.0==b.id} && distance(b.points[0],p)<45 && inside(p,b.points)}) && d>1 {break}
                d+=0.2
            }
            return d
        }
        let a=x-width/2, b=x+width/2, q=[r.at(a,z),r.at(b,z),r.at(b,z+reach(b)),r.at(a,z+reach(a))]
        LocalStreets.pave(w,q,0.055,tint,kind,market:false);Areas.cover(q)
    }
    static func ground(_ w:World) {
        for (r,x0,x1,z0,z1) in [(west,12.0,15.5,-7.0,6.0),(east,32.4,35.4,-9.0,6.0)] {
            let q=r.box(x0,x1,z0,z1)
            LocalStreets.pave(w,q,0.05,0x505054,.asphalt,market:false);Areas.cover(q)
        }
        let doors:[(Row,[(Double,Double)])]=[
            (south,[(1.6,1),(6.3,-2),(11.6,-2),(15.75,1),(17.8,1),(21.8,-1.2)]),
            (west,[(2.9,1.2),(4.75,0.4),(8.95,0.4),(16.7,1),(20.9,1),(24.9,-2),(30.8,-2),(32.5,-2)]),
            (north,[(2.9,6.1),(8.5,6.1),(10.3,4.1),(15.6,4.1),(19.3,4.1)]),
            (east,[(4.7,2),(9,0),(12.8,0),(18.3,3),(22,3),(26.3,5),(29.1,5),(36.35,3.4),(39.95,3.2),(45.8,3.2),(48.3,3.2),(52,2.2),(57.7,-2),(61.1,-2),(66.7,-4.5),(69.2,-4.5),(73,-5)]),
            (southern,[(4,-0.4),(7.3,0),(10.15,0),(15.4,-0.8),(18,0)]),
        ]
        for (r,list) in doors {for (x,z) in list {strip(w,r,x,z,1.1,6,0xaba18e,.stone)}}
        // Drives, and the forecourts on the lane.
        for (x,q) in [(2.0,3.0),(13.9,5.0),(27.0,5.2)] {strip(w,hazelton,x,0,q,16,0x98675a,.stone)}
        dorchesterGround(w);courtGround(w);cornerGround(w)
        strip(w,lane,26.3,-1.1,4.0,6,0xaba18e,.stone);strip(w,lane,33.1,-0.6,9.2,6,0x98675a,.stone)
    }

    // MARK: Lincoln Place

    static let plain=Look(), banded=Look(upper:cream)
    /// Nos 1 to 11, facing Southern Road.
    static func lincolnOdd(_ w:World) {
        let id=lincolnSouth, r=south
        // No. 1 has its gable to the road.
        let a=r.at(0.3,1), g=Shell(w,id,a,r.at(5,1));g.m.offset=w.survey.height(a)+0.1
        g.walls(4.9,8.2,red);g.gable(0,g.w,4.9,7.3,8.3,tiles,red,boards:brown,over:0.1)
        g.face([g.at(0,8.2,4.9),g.at(g.w,8.2,4.9),g.at(g.w/2,8.2,7.3)],red,-g.out)
        fill(g,0,4.9,plain,[.up(1.35,0.55),.up(3.4,1.15),.down(3.4,1.15),.door(1.3,white),.hood(0.1,2.5)]);g.done()
        terrace(w,id,r,[5,9,13],-2,8,4.9,7.4,plain,[
            [.up(1.1,0.55),.up(2.9,1.15),.down(2.9,1.05),.door(1.3,white),.hood(0.1,2.1),.store(0.35,0.6)],
            [.up(1.0,1.2),.up(2.9,0.6),.down(1.0,1.2),.door(2.6,white),.hood(1.8,3.8)]])
        terrace(w,id,r,[13,16.75,20.5],1,7.8,3.95,6.8,plain,[
            [.dormer(1.4,cream,brown),.down(1.2,1.25),.door(2.75,0x9fb8a8),.hood(1.95,5.5),.store(3.75,0.5)],
            [.dormer(2.2,cream,brown),.down(2.6,1.35),.door(1.05,brown)]])
        terrace(w,id,r,[20.5,25],-1.2,7.8,4.75,6.9,plain,[
            [.up(1.5,0.55),.up(3.2,1.1),.down(3.2,1.1),.door(1.3,white),.hood(0.1,2.2)]])
        lincolnEnd(w)
    }
    /// The window and the garden wall at the end of No. 11.
    static func lincolnEnd(_ w:World) {
        end(w,lincolnSouth,south,25,-1.2,7.8,true) {s in casement(s,3.9,1.0,3.35,4.45,plain)}
        Priestend.rubbleWall(w,[south.at(26.1,-8.6),south.at(26.1,2.6),south.at(21.8,2.6)],0.85,red,cap:0x8a4a38)
    }
    /// Nos 13 to 27, on the west side, with a way through beside No. 17.
    static func lincolnUpper(_ w:World,_ first:Bool) {
        let r=west
        if first {
            terrace(w,lincolnWest,r,[0,4],1.2,7.8,4.9,7.2,banded,[[.up(1.1,1.1),.up(2.9,0.55),.down(1.1,1.1),.door(2.9,white),.hood(2.1,3.95)]])
            var k=banded;k.split=2.75
            terrace(w,lincolnWest,r,[4,8,12],0.4,7,3.9,6.6,k,[
                [.dormer(2.3,cream,maroon),.down(2.3,1.2),.door(0.75,brown),.hood(0.05,1.5)],
                [.dormer(2.6,cream,maroon),.down(2.7,1.15),.door(0.95,white),.porch(0.95)]])
            // One low roof carries on over the drive.
            shelter(w,lincolnWest,r,12,15.5,0.2,6.6,2.6,4.9)
        } else {
            let id=lincolnWestEnd
            var k=banded;k.split=3.3
            terrace(w,id,r,[15.5,19.7,24],1,7.8,4.9,7.3,k,[
                [.up(1.35,0.6),.up(3.0,1.15),.down(3.1,1.1),.door(1.2,0x2f4a3a),.hood(-0.2,2.1)],
                [.up(1.2,0.6),.oriel(3.3,maroon),.down(3.1,1.15),.door(1.2,0xb9bdb8),.hood(0.3,2.3),.store(0.35,0.35)]])
            k.split=2.75;k.right=2.4
            terrace(w,id,r,[24,27.8,31.6,35.5],-2,7.2,3.95,6.6,k,[
                [.dormer(2.4,cream,brown),.down(2.5,1.1),.door(0.9,white),.hood(0.1,1.7)],
                [.dormer(1.5,cream,brown),.down(1.4,1.1),.door(3.0,white),.hood(2.2,5.5)],
                [.dormer(1.8,cream,brown),.down(2.6,1.1),.door(0.9,brown)]])
        }
    }
    /// A tiled roof over a drive, on a dark beam between two houses.
    static func shelter(_ w:World,_ id:Int,_ r:Row,_ x0:Double,_ x1:Double,_ z:Double,_ depth:Double,_ eave:Double,_ peak:Double) {
        let s=Shell(w,id,r.at(x0,z),r.at(x1,z));s.m.offset=w.survey.height(r.at((x0+x1)/2,z))+0.1
        s.face([s.at(0,-0.3,eave),s.at(s.w,-0.3,eave),s.at(s.w,depth/2,peak),s.at(0,depth/2,peak)],tiles,V(0,1,0))
        s.face([s.at(0,depth+0.3,eave),s.at(s.w,depth+0.3,eave),s.at(s.w,depth/2,peak),s.at(0,depth/2,peak)],tiles,V(0,1,0))
        s.face([s.at(0,-0.3,eave),s.at(s.w,-0.3,eave),s.at(s.w,depth+0.3,eave),s.at(0,depth+0.3,eave)],0x8a8072,V(0,-1,0))
        for d in [0.0,depth] {s.f.box(s.w/2,-d,s.w,0.16,eave-0.22,eave+0.12,brown)}
        s.done()
    }
    /// Nos 29 to 37, across the top of the close.
    static func lincolnTop(_ w:World) {
        let id=lincolnNorth, r=north
        terrace(w,id,r,[1.9,5.6,9.3],6.1,7.8,4.9,7.2,banded,[
            [.up(1.1,0.75),.oriel(2.9,maroon),.down(2.8,1.15),.door(1.0,white),.hood(0.0,2.0)],
            [.up(1.2,1.1),.up(2.9,0.6),.down(1.2,1.1),.door(2.9,maroon),.hood(2.0,3.7)]])
        terrace(w,id,r,[9.3,12.9],4.1,7.3,3.95,6.5,plain,[[.dormer(2.4,cream,cream),.down(2.5,1.15),.door(1.0,white),.hood(0.0,1.9)]])
        var k=plain;k.right=2.2
        terrace(w,id,r,[12.9,16.7,20.5],4.1,7.5,4.8,7.0,k,[
            [.up(1.1,1.15),.up(2.7,0.55),.down(1.1,1.0),.door(2.7,white),.hood(2.0,4.4),.store(3.75,0.5)],
            [.up(1.1,1.0),.up(2.8,0.5),.down(1.1,0.9),.door(2.7,white),.hood(1.9,3.75)]])
    }
    /// Nos 34 down to 22.
    static func lincolnEven(_ w:World) {
        let id=lincolnEast, r=east
        let pale=Look(wall:cream)
        terrace(w,id,r,[3.6,8],2,8.4,3.95,6.6,pale,[[.dormer(2.4,cream,cream),.down(2.9,1.2),.door(1.1,white),.hood(0.1,2.1)]])
        var old=pale;old.frame=brown
        terrace(w,id,r,[8,11.8,15.6],0,7.4,3.95,6.6,old,[
            [.dormer(2.4,cream,brown),.down(2.6,1.15),.door(1.0,brown),.hood(0.1,1.8)],
            [.dormer(2.6,cream,brown),.down(2.6,1.15),.door(1.0,brown),.hood(-0.6,1.8),.store(-0.05,0.8)]])
        var k=banded;k.split=3.4
        terrace(w,id,r,[15.6,19.3,23],3,7.6,4.8,7.0,k,[
            [.up(1.1,1.15),.up(2.7,0.55),.down(1.1,1.1),.door(2.7,white),.hood(2.0,3.6)],
            [.up(1.1,1.1),.up(2.7,0.55),.down(1.1,1.0),.door(2.7,white),.hood(2.0,3.6)]])
        terrace(w,id,r,[23,27.7,32.4],5,8,5.1,7.6,plain,[
            [.oriel(1.5,maroon),.up(3.4,0.6),.down(1.5,1.3),.door(3.3,white),.hood(2.5,6.7),.store(4.7,0.9)],
            [.up(1.3,0.6),.up(3.3,1.15),.down(3.3,1.15),.door(1.4,brown)]])
        shelter(w,id,r,32.4,35.4,2.4,7,2.6,4.9)
    }
    /// Nos 20 down to 2.
    static func lincolnLow(_ w:World) {
        let id=lincolnEastEnd, r=east
        // Nos 20 and 12 are pale gables towards the road.
        for (x0,x1,z,door,porched) in [(35.4,39.0,3.4,0.95,true),(51.0,55.0,2.2,1.0,false)] {
            let g=Shell(w,id,r.at(x0,z),r.at(x1,z));g.m.offset=w.survey.height(r.at((x0+x1)/2,z))+0.1
            let c=g.w/2, low=porched ? 2.5:-0.7
            if porched {g.walls(2.5,8,red)}
            g.face([g.at(0,0,low),g.at(g.w,0,low),g.at(g.w,0,4.9),g.at(0,0,4.9)],cream,g.out)
            for (x,t) in [(0.0,-1.0),(g.w,1.0)] {g.face([g.at(x,0,low),g.at(x,8,low),g.at(x,8,4.9),g.at(x,0,4.9)],cream,v(g.u*t,0))}
            g.face([g.at(0,8,low),g.at(g.w,8,low),g.at(g.w,8,4.9),g.at(c,8,7),g.at(0,8,4.9)],cream,-g.out)
            g.gable(0,g.w,4.9,7,8.1,tiles,cream,boards:brown,over:0.1)
            fill(g,0,4.9,plain,[.up(door,0.55),.up(g.w-1.05,1.1),.down(g.w-1.0,0.95),.door(door,white)])
            if porched {porch(g,door+0.25,plain,face:white)} else {hood(g,0,g.w,plain,reach:0.8)}
            g.done()
        }
        terrace(w,id,r,[39,43,47,51],3.2,7.8,4.9,7.4,plain,[
            [.up(1.0,0.6),.up(2.9,1.1),.down(2.7,1.1),.door(0.95,brown),.hood(0.1,1.8)],
            [.oriel(1.3,white),.up(3.0,0.65),.down(1.2,1.1),.door(2.8,brown),.hood(2.1,5.9),.store(4.0,0.9)],
            [.up(1.2,0.6),.up(3.0,1.1),.down(3.05,1.1),.door(1.3,white)]])
        terrace(w,id,r,[55,59.5,64],-2,7.4,3.95,6.6,plain,[
            [.dormer(1.2,cream,cream),.down(1.0,0.9),.door(2.7,brown),.hood(1.8,7.1),.store(4.5,0.7)],
            [.dormer(2.9,cream,brown),.down(3.2,1.15),.door(1.6,white)]])
        terrace(w,id,r,[64,68,72],-4.5,7.6,4.85,7.2,plain,[
            [.up(1.0,1.1),.up(2.9,0.6),.down(1.0,1.1),.door(2.7,0xb9bdb8),.hood(1.9,6.2),.store(3.9,0.6)],
            [.up(1.0,0.6),.oriel(2.8,white),.down(3.0,1.2),.door(1.2,white)]])
        var k=Look(upper:cream,split:0.5,frame:brown);k.right=2.3
        terrace(w,id,r,[72,76],-5,7,4.6,6.6,k,[[.up(2.4,1.3),.door(1.0,brown),.hood(0.1,2.2),.down(3.1,0.7)]])
    }
    /// Nos 63 to 71 Southern Road.
    static func southernRoad(_ w:World) {
        let id=southernRow, r=southern
        var k=plain;k.left=2.2
        let s=block(w,id,r,0,4.5,-0.4,7.6,4.6,6.5,k)
        fill(s,0,4.6,k,[.up(1.5,1.1),.down(0.8,0.75),.door(4.0,white)])
        // A square bay under a hipped lean-to beside the taller house.
        s.f.box(2.75,0.45,1.7,0.9,-0.6,0.9,red);s.f.box(2.75,0.45,1.66,0.86,0.9,2.2,white)
        casement(s,2.75,1.55,0.95,2.1,k,z:0.9);hood(s,1.7,4.45,k,reach:1.15,low:2.28,high:3.2);s.done()
        rear(w,id,r,[0,4.5],-8,4.6,k)
        terrace(w,id,r,[4.5,8.6,12.7],0,8.4,5.0,7.5,plain,[
            [.up(1.0,1.15),.up(2.9,0.6),.down(1.0,1.1),.door(2.8,white),.hood(2.0,6.3),.store(4.1,1.0)],
            [.up(1.1,0.6),.oriel(2.9,brown),.down(2.9,0.95),.door(1.55,brown)]])
        terrace(w,id,r,[12.7,16.6],-0.8,7.6,4.6,6.8,plain,[[.up(1.0,1.1),.up(2.7,0.6),.down(1.0,1.0),.door(2.7,brown),.hood(1.9,3.9)]])
        terrace(w,id,r,[16.6,20.8],0,7.8,5.0,7.2,plain,[[.up(1.3,0.65),.up(3.0,1.1),.down(3.0,1.0),.door(1.4,white),.hood(-0.6,2.4),.store(0.3,0.7)]])
    }

    // MARK: Dorchester Place

    static let court=Look(upper:cream,frame:brown), brick=Look(frame:brown)
    /// Nos 1 to 4: a low wing along the road and a row of gabled windows.
    static func dorchesterSouth(_ w:World) {
        let id=9000001106
        var k=brick;k.ridge=3;k.back=2.3;k.pass=(2.2,4.0)
        let s=block(w,id,lowWing,-2.45,11.3,0,6.4,2.6,4.7,k)
        s.casement(0.95,1.0,0.35,2.0,2,1,1,brown,sill:dark);s.casement(5.9,1.15,1.15,2.0,1,1,1,brown,sill:dark)
        for x in [8.0,11.6] {
            s.door(x,0.9,2.06,maroon,brown,glazed:1.1,light:false,room:.home);s.casement(x+0.85,0.65,0.1,2.06,1,1,1,brown,sill:dark)
        }
        for x in [6.75,7.2] {s.f.box(x,0.08,0.3,0.14,0.7,1.15,gutter)}
        // The way in to the courtyard comes forward under its own gable.
        for x in [1.75,4.45] {s.f.box(x,0.45,0.9,0.9,-0.6,2.36,red)}
        s.f.box(3.1,0.45,1.8,0.9,2.3,2.4,red)
        s.gable(1.3,4.9,2.36,3.85,2.6,tiles,red,boards:brown,z:0.9,over:0.14);s.done()
        var c=brick;c.glass=false
        terrace(w,id,gardens,[0,5.2,10.4,15.7],0,8.1,4.75,7.15,c,[
            [.gablet(1.3,1.2),.gablet(3.8,0.8),.door(2.4,brown),.down(3.9,0.8)],
            [.gablet(1.3,1.2),.gablet(3.9,0.8),.door(2.2,brown),.down(3.9,0.8)],
            [.gablet(1.4,1.1),.gablet(4.0,0.8),.door(2.2,brown),.down(4.0,1.0)]])
        // Pale upper walls and tiled porches on the courtyard side.
        end(w,id,gardens,0,0,8.1,false) {s in casement(s,2.5,0.8,3.3,4.4,k)}
        let p=gardens.at(15.7,-8.1), q=gardens.at(4.9,-8.1), n=Shell(w,id,p,q);n.m.offset=w.survey.height(p)+0.1
        n.f.panel(n.w/2,0.012,n.w,2.62,4.6,cream)
        for x in [0.0,5.4] {fill(n,x,4.75,court,[.up(1.3,0.6),.up(3.6,1.1),.down(1.2,0.7),.door(3.2,brown),.hood(2.3,5.2)])}
        n.done()
    }
    /// Nos 5 to 7, joined over a passage, with a pale gable to the road.
    static func dorchesterCourt(_ w:World) {
        let id=9000001109, r=courtyard
        let s=block(w,id,r,0,8.9,0,8.5,5.2,7.8,brick)
        fill(s,0,5.2,brick,[.up(1.4,0.9),.up(3.4,1.1),.up(5.6,1.1),.up(7.6,0.8),.down(3.6,1.1),.down(5.3,1.0)])
        for x in [1.7,7.4] {porch(s,x,brick,width:1.9,reach:1.2,brick:true);s.door(x,0.9,2.06,brown,brown,glazed:1.1,light:false,room:.home)}
        s.done();rear(w,id,r,[0,4.45,8.9],-8.5,5.2,brick)
        var k=court;k.pass=(0.35,2.6)
        let t=block(w,id,r,8.9,16.6,-1.6,6.9,4.9,7.2,k)
        fill(t,0,4.9,k,[.up(1.6,1.5),.up(5.4,1.1),.down(5.2,1.1)]);t.done()
        end(w,id,r,16.6,-1.6,6.9,true) {s in casement(s,4.2,0.75,3.35,4.45,k)}
        rear(w,id,r,[11.8,16.6],-8.5,4.9,k)
    }
    /// Nos 8 to 11: a pale gable by the road and a row round a small court.
    static func dorchesterYard(_ w:World) {
        let id=9000001111, r=yard
        var k=court;k.right=0
        terrace(w,id,r,[0,4.2],0,6.5,4.9,7.1,court,[[.up(1.4,1.3),.down(1.5,1.3),.door(3.3,brown),.hood(0.1,4.1)]])
        var b=brick;b.ridge=3.25
        terrace(w,id,r,[4.2,7.6],0.5,7,4.2,7.1,b,[[.dormer(1.7,brown,brown),.small(2.6)]])
        terrace(w,id,r,[7.6,11.8],0,6.5,4.9,7.1,court,[[.up(1.4,1.3),.down(1.5,1.3),.door(3.3,brown),.hood(0.1,4.1)]])
        terrace(w,id,r,[11.8,22.6],-0.02,6.5,4.9,7.1,brick,[[.up(1.6,1.1),.small(3.4)]])
        // The wing towards the road ends in the pale gable of No. 8.
        let g=Shell(w,id,eight.at(0,0),eight.at(5.6,0));g.m.offset=w.survey.height(eight.at(2.8,0))+0.1
        g.face([g.at(0,0,-0.7),g.at(g.w,0,-0.7),g.at(g.w,0,2.7),g.at(0,0,2.7)],red,g.out)
        g.face([g.at(0,0,2.7),g.at(g.w,0,2.7),g.at(g.w,0,5),g.at(0,0,5)],cream,g.out)
        for (x,t) in [(0.0,-1.0),(g.w,1.0)] {for (lo,hi,tint) in [(-0.7,2.7,red),(2.7,5.0,cream)] {g.face([g.at(x,0,lo),g.at(x,9,lo),g.at(x,9,hi),g.at(x,0,hi)],tint,v(g.u*t,0))}}
        g.gable(0,g.w,5,7.3,12,tiles,cream,boards:brown,over:0.1)
        casement(g,2.7,1.15,3.6,4.75,brick);g.done()
        // Its low hipped entrance runs on beside the pavement.
        var low=brick;low.right=2.2
        let s=block(w,id,eight,4.4,11.4,0.06,4.8,2.35,4.1,low)
        s.door(0.8,0.92,2.1,brown,brown,glazed:1.2,light:false,room:.home);casement(s,2.1,0.45,1.05,2.05,brick)
        s.f.box(3.3,0.06,0.35,0.1,1.0,1.5,gutter);s.done()
    }
    /// Nos 12 to 14: a plain brick gable by the road and gabled windows.
    static func dorchesterNorth(_ w:World) {
        let id=9000001113
        var k=brick;k.glass=false
        terrace(w,id,fourteen,[0,5.15,10.3],0,8.5,4.8,7.7,k,[
            [.gablet(1.7,1.1),.gablet(3.9,0.9),.down(3.6,1.2)],
            [.gablet(1.3,1.1),.gablet(3.7,0.9),.down(1.4,1.2),.door(3.9,brown),.porch(3.9)]])
        // The door of No. 14 faces the road under a small gable at the corner.
        let c=Shell(w,id,fourteen.at(0.02,0),fourteen.at(0.02,1.7));c.m.offset=w.survey.height(fourteen.at(0,0))+0.1
        c.f.box(0.85,-0.95,1.7,1.9,-0.6,2.25,red);c.door(1.1,0.9,2.06,brown,brown,glazed:1.1,light:false,room:.home);casement(c,0.32,0.4,1.1,2.0,k);c.done()
        let h=Shell(w,id,fourteen.at(0,0),fourteen.at(2.1,0));h.m.offset=w.survey.height(fourteen.at(0,0))+0.1
        h.gable(-0.7,2.2,2.3,3.45,0,tiles,red,boards:brown,z:1.95,over:0.1)
        h.face([h.f.pos(-0.7,0,2.28),h.f.pos(2.2,0,2.28),h.f.pos(2.2,1.95,2.28),h.f.pos(-0.7,1.95,2.28)],brown,V(0,-1,0));h.done()
        var o=court;o.pass=(4.9,6.3)
        let s=block(w,id,twelve,0,6.5,-0.8,6.9,4.6,6.8,o)
        fill(s,0,4.6,o,[.up(1.7,1.4),.up(4.9,1.1),.small(4.2)]);s.done()
        rear(w,id,twelve,[0,4.6],-7.7,4.6,court)
        let n=Shell(w,id,twelve.at(6.5,0),twelve.at(16.8,0));n.m.offset=w.survey.height(twelve.at(10,0))+0.1
        for x in [0.0,5.1] {fill(n,x,4.8,brick,[.up(1.2,1.0),.up(3.6,1.0),.down(1.3,1.2),.door(3.4,brown)])}
        n.done()
    }

    /// Brick garages with dark doors in pairs.
    static func lockupRow(_ w:World,_ i:Int) {
        let width=[7.4,8.4,5.8][i], s=block(w,lockups[i],courts[i],0,width,0,[5.2,5.4,5.4][i],2.35,4.2), n=i==2 ? 2:3, each=width/Double(n)
        for j in 0..<n {
            let x=each*(Double(j)+0.5)
            s.f.box(x,0.02,2.2,0.06,-0.4,2.1,brown);s.f.panel(x,0.055,2.05,0.02,2.02,0x4a2e28)
            for q in 1..<8 {s.f.panel(x-1.02+Double(q)*0.255,0.06,0.02,0.06,1.98,0x35211d)}
        }
        s.done()
    }
    /// Garden walls, as lines on the map with a height.
    static let walls:[([P],Double)]=[
        // Either side of the gate to the court of Nos 9 to 11, up to No. 8.
        ([P(-70.0,109.8),P(-72.2,115.8)],1.75),([P(-72.65,117.0),P(-75.85,125.7)],1.45),
        // Beside No. 5, and along the public car park.
        ([P(-88.7,154.3),P(-85.9,148.7)],1.75),
        ([P(-63.85,137.0),P(-65.2,140.4)],1.5),([P(-66.4,143.4),P(-72.4,158.4)],1.5),([P(-75.8,166.8),P(-81.6,179.2)],1.5),
        // Both sides of the passage beside No. 12.
        ([twelve.at(4.5,-0.8),twelve.at(4.5,3.4),twelve.at(0.2,3.4)],1.8),([twelve.at(6.7,0),twelve.at(6.7,3.4),twelve.at(12.5,3.4)],1.7),
        // Gardens and garage courts behind Lincoln Place.
        ([P(-105.2,149.3),P(-98.6,143.9),P(-91.9,138.6),P(-97,126)],1.75),([P(-94.3,109.2),P(-97.2,117.6)],1.75),([P(-84.4,81.5),P(-90,94.6)],1.75),
        ([P(-90,79),P(-78.8,84),P(-72.6,86.6),P(-77.6,98)],1.75),
    ]
    static func dorchesterGround(_ w:World) {
        for (line,high) in walls {
            for (a,b) in zip(line,line.dropFirst()) {
                let count=max(1,Int(distance(a,b)/3))
                for i in 0..<count {
                    let p=a+(b-a)*(Double(i)/Double(count)), q=a+(b-a)*(Double(i+1)/Double(count)), m=w.tile(p), l=distance(p,q)
                    m.offset=max(w.survey.height(p),w.survey.height(q))+0.06
                    let f=Front(m,(p+q)/2,b-a);f.box(0,0,l+0.02,0.22,-0.5,high-0.1,red);f.box(0,0,l+0.02,0.27,high-0.1,high,dark);m.offset=0
                }
                for i in 0...Int(distance(a,b)/0.45) {w.obstacles.append((a+normalize(b-a)*(Double(i)*0.45),0.16))}
            }
        }
        func pave(_ q:[P],_ tint:Int,_ kind:SurfaceKind,_ h:Double=0.05) {LocalStreets.pave(w,q,h,tint,kind,market:false);Areas.cover(q)}
        // Garage courts, reached through the drive beside No. 22.
        pave([P(-85.4,85.2),P(-82.6,85.5),P(-82.2,90.6),P(-75.3,93.4),P(-77.6,97.6),P(-80.9,98.4),P(-89,95.2)],0xaba18e,.stone)
        pave([P(-93.2,103),P(-91.6,100.6),P(-83.8,103.7),P(-86,110),P(-90.4,120.4),P(-95,119.4),P(-94.2,108.8)],0xaba18e,.stone)
        pave([P(-104.2,103.8),P(-93.2,103),P(-94.2,108.8),P(-103,107)],0x505054,.asphalt)
        // Parking beside No. 8, and by the end of the row at No. 12.
        pave([P(-76.8,138.8),P(-65.8,142),P(-69,150.4),P(-79.8,146.5)],0x505054,.asphalt)
        pave([P(-83.2,144.3),P(-78,146.2),P(-79.4,150.6),P(-86.4,149.4)],0x505054,.asphalt)
        pave([P(-62.4,87),P(-52.6,91),P(-54,97.6),P(-61.6,94.8)],0x505054,.asphalt)
        // Flagged courts inside the two groups of houses, and the ways in.
        pave([lowWing.at(-2.2,-6.5),lowWing.at(9.8,-6.5),lowWing.at(9.8,-10.6),lowWing.at(-0.5,-10.6)],0xaba18e,.stone)
        pave(lowWing.box(-0.2,1.5,-6.6,3.4),0xaba18e,.stone,0.055)
        pave([yard.at(0.4,0),yard.at(17,0),yard.at(17,1.9),yard.at(0.4,1.9)],0xaba18e,.stone)
        pave([yard.at(3.2,1.9),yard.at(4.8,1.9),P(-72.5,116.9),P(-72.1,115.9)],0xaba18e,.stone)
        pave(twelve.box(4.7,6.6,-8,6),0xaba18e,.stone);strip(w,fourteen,0,0,1.2,0.6,0xaba18e,.stone)
        // Clipped shrubs in front of Nos 4 and 5.
        for (x,z) in [(-1.6,1.5),(3.6,1.9),(5.6,3.0),(9.0,3.2)] {
            let s=Shell(w,0,lowWing.at(x-0.7,z),lowWing.at(x+0.7,z));s.m.offset=w.survey.height(lowWing.at(x,z))
            s.leaves([(0.35,0,0.5),(1.05,0,0.5),(0.7,0.15,0.75)],0.5,120,[0x4c6b35,0x3d5a2c,0x557a3a]);s.done()
        }
    }

    // MARK: Hazelton Close and the pair behind it

    /// Older brick houses with pale ground floors, wide windows and garages.
    static func hazeltonClose(_ w:World) {
        let id=9000001132, r=hazelton
        var k=Look(wall:0x9d5740,tile:0x554847,sill:white,boards:white);k.glass=false
        func garage(_ s:Shell,_ x:Double,_ tint:Int) {
            s.f.box(x,0.03,2.5,0.08,-0.4,2.2,white);s.f.panel(x,0.085,2.3,0.02,2.1,tint)
            for i in 1..<6 {s.f.box(x,0.09,2.26,0.012,0.35*Double(i)-0.01,0.35*Double(i)+0.01,s.shade(tint,0.8))}
        }
        let a=block(w,id,r,0,12.6,0.1,8.6,4.85,7.2,k)
        for (x,q) in [(2.0,1.6),(5.6,1.2),(9.6,2.0)] {fill(a,x,4.85,k,[.up(0,q)])}
        garage(a,2.0,0xe8e6de);a.door(5.4,0.92,2.06,white,white,glazed:1.1,light:false,room:.home);casement(a,9.6,2.2,0.75,2.05,k)
        a.f.box(6.2,0.35,3.6,0.7,2.25,2.4,white);a.chimney(9.5,4.3,6.6,8.2,2,brick:0x9d5740);a.done()
        k.upper=nil
        let b=block(w,id,r,12.6,30.4,0,8.6,4.85,7.2,k)
        // No. 5, then No. 4 with its white ground floor, lean-to and garage.
        for (x,q) in [(1.4,0.9),(4.4,1.9),(8.6,1.9),(11.7,1.0),(15.2,1.6)] {fill(b,x,4.85,k,[.up(0,q)])}
        b.f.panel(9.0,0.014,5.0,0.12,2.6,cream);casement(b,8.8,1.9,0.8,2.1,k,z:0.03);casement(b,4.5,2.1,0.75,2.05,k)
        b.f.box(1.4,0.5,1.8,1.0,-0.5,2.2,white);b.f.box(1.4,0.52,1.95,1.12,2.2,2.34,white)
        let e=Front(b.m,b.f.point(1.4,1.01),b.u);e.panel(0,0,1.5,0.1,2.05,0x344451);for x in [-0.75,0.0,0.75] {e.box(x,0.01,0.07,0.04,0.05,2.1,white)}
        b.f.box(12.1,0.03,2.0,0.08,0,2.1,cedar);b.casement(12.1,1.9,0.1,2.06,4,1,2,cedar,z:0.07)
        garage(b,15.0,0x4a2e28);hood(b,11.0,17.75,Look(tile:0x554847,boards:white),reach:0.9,low:2.4,high:3.0)
        b.chimney(6.6,4.3,6.6,8.2,2,brick:0x9d5740);b.done()
        rear(w,id,r,[0,6.3,12.6,19,24.7,30.4],-8.6,4.85,k)
    }
    /// Nos 51 and 53 Southern Road.
    static func southernPair(_ w:World) {
        let id=154792774, r=pairOff
        var k=Look(wall:0x9d5740,tile:0x554847,sill:white,boards:white);k.upper=0x964632
        let s=block(w,id,r,0,13.4,0,8.7,4.9,7.0,k)
        for (x,q,d) in [(4.4,1.9,1.4),(9.0,1.9,12.0)] {
            fill(s,0,4.9,k,[.up(x,q),.up(d,1.0)]);s.f.panel(x,0.014,3.4,0.15,2.55,cream);casement(s,x,2.0,0.85,2.1,k,z:0.03)
            s.f.box(d,0.05,1.9,0.12,0,2.2,white);s.door(d,0.85,2.05,white,white,glazed:0.6,light:false,z:0.12,room:.home)
        }
        s.chimney(6.7,4.3,6.5,8.0,2,brick:0x9d5740);s.done();rear(w,id,r,[0,6.7,13.4],-8.7,4.9,k)
    }

    // MARK: Rooks Lane

    static let rooks=Look(wall:0x9d5740,tile:clay,sill:blue,boards:brown)
    /// Black rails round a balcony, through points in the frame of a front.
    static func rail(_ s:Shell,_ line:[(Double,Double,Double)],timber:Bool=false) {
        let ink=timber ? 0x55493d:gutter
        for (a,b) in zip(line,line.dropFirst()) {
            let p=s.f.pos(a.0,a.1,a.2), q=s.f.pos(b.0,b.1,b.2), count=max(1,Int(length(q-p)/(timber ? 0.3:0.2)))
            for h in [0.12,1.0] {s.f.rod(p+V(0,h,0),q+V(0,h,0),0.03,ink,4)}
            for i in 0...count {let c=p+(q-p)*(Double(i)/Double(count));s.f.rod(c+V(0,0,0),c+V(0,1,0),i%6==0 ? 0.035:0.014,ink,4)}
        }
    }
    /// A walled stair along the front or out from it, from (x0,z0) to (x1,z1).
    static func stair(_ s:Shell,_ from:P,_ to:P,_ width:Double,_ high:Double,_ wall:Int) {
        let count=14, d=to-from, a=s.f.point(from.x,from.y), b=s.f.point(to.x,to.y), g=Front(s.m,(a+b)/2,b-a), l=length(d), step=l/Double(count)
        for i in 0..<count {g.box(-l/2+step*(Double(i)+0.5),0,step+0.001,width,-0.6,high*Double(i+1)/Double(count),i==0 ? 0x9a968c:wall)
            g.box(-l/2+step*(Double(i)+0.5),0,step,width-0.02,high*Double(i+1)/Double(count),high*Double(i+1)/Double(count)+0.02,0x9a968c)}
        for z in [-width/2,width/2] {
            let p=g.pos(-l/2,z,0.95), q=g.pos(l/2,z,high+0.95);s.f.rod(p,q,0.035,gutter,5)
            for i in 0...7 {let c=p+(q-p)*(Double(i)/7);s.f.rod(c-V(0,0.95,0),c,0.016,gutter,4)}
        }
    }
    /// Nos 31 to 49 on the lane: two blocks of flats with outside stairs, and
    /// a pair of new houses with timber below and render above.
    static func rooksFront(_ w:World) {
        let id=9000001154, r=lane, k=rooks
        // Nos 37 to 41.
        terrace(w,id,r,[0,5.2],-0.3,8.6,4.8,7.3,k,[[.up(2.4,1.7),.down(2.4,1.7),.small(4.5)]])
        var tall=k;tall.ridge=5;tall.glass=false
        let a=block(w,id,r,5.2,10.6,-1.8,8.6,4.95,8.0,tall)
        a.casement(3.4,1.9,2.75,4.75,2,1,2,white,sill:blue);a.done()
        // The balcony stands on a room that comes forward to the lane.
        let c=Shell(w,id,r.at(5.2,0.7),r.at(10.6,0.7));c.m.offset=w.survey.height(r.at(8,0.7))+0.1
        c.walls(2.75,2.5,red);c.face([c.at(0,0,2.75),c.at(c.w,0,2.75),c.at(c.w,2.5,2.75),c.at(0,2.5,2.75)],0x9a968c,V(0,1,0))
        c.face([c.at(-0.05,-0.15,2.7),c.at(1.9,-0.15,2.7),c.at(1.9,2.5,4.7),c.at(-0.05,2.5,4.7)],clay,V(0,1,0))
        c.face([c.at(1.9,0,2.7),c.at(1.9,2.5,2.7),c.at(1.9,2.5,4.6)],red,v(c.u,0))
        casement(c,1.1,0.8,0.95,2.05,k);rail(c,[(1.95,-0.05,2.75),(c.w-0.1,-0.05,2.75)])
        stair(c,P(2.2,0.62),P(6.4,0.62),1.05,2.75,red);c.f.box(6.95,0.2,1.1,1.9,-0.6,3.6,red);c.done()
        var low=k;low.ridge=5.6;low.back=4.6;low.glass=false
        let m=block(w,id,r,10.6,15.2,-2.4,8,2.6,6.6,low)
        m.casement(2.6,1.4,0.1,2.1,2,1,3,white);m.done()
        // Nos 31, 33, 43 and 45.
        low.ridge=5.8
        let n=block(w,id,r,15.2,19,-0.4,8.8,2.75,6.9,low);casement(n,2.5,1.2,0.95,2.05,k);n.done()
        let t=block(w,id,r,19,24.2,-1.8,8,4.95,7.9,tall);t.casement(2.4,1.9,2.85,4.7,2,1,2,white,sill:blue);t.done()
        let g=Shell(w,id,r.at(19,0.4),r.at(23.2,0.4));g.m.offset=w.survey.height(r.at(21,0.4))+0.1
        g.walls(2.75,2.2,red);g.face([g.at(0,0,2.75),g.at(g.w,0,2.75),g.at(g.w,2.2,2.75),g.at(0,2.2,2.75)],0x9a968c,V(0,1,0))
        casement(g,2.6,1.7,0.85,2.1,k);rail(g,[(0,-0.05,2.75),(g.w-0.05,-0.05,2.75),(g.w-0.05,-2.1,2.75)],timber:true)
        stair(g,P(g.w+0.55,1.5),P(g.w+0.55,-2.0),0.95,2.75,red);g.done()
        terrace(w,id,r,[24.2,28.3],-1.1,7.8,4.75,7.0,k,[[.up(0.9,0.65),.up(2.6,1.45),.down(1.2,1.1),.door(3.2,white),.hood(2.5,4.0)]])
        rear(w,id,r,[0,5.2],-8.9,4.8,k);rear(w,id,r,[5.2,10.6],-10.4,4.95,k);rear(w,id,r,[19,24.2],-9.8,4.95,k)
        // Nos 47 and 49.
        for (i,tint) in [0x5d8fb5,0xd8c81e].enumerated() {
            let x0=28.55+4.6*Double(i), s=Shell(w,id,r.at(x0,-0.6),r.at(x0+4.55,-0.6));s.m.offset=w.survey.height(r.at(33,-0.6))+0.1
            s.walls(5.2,10,red);s.gable(0,s.w,5.2,8.0,10,0x4e5056,red,boards:red,over:0.03)
            s.face([s.at(0,10,5.2),s.at(s.w,10,5.2),s.at(s.w/2,10,8.0)],red,-s.out)
            let c=s.w/2
            s.face([s.f.pos(0.25,0.03,2.65),s.f.pos(s.w-0.25,0.03,2.65),s.f.pos(s.w-0.25,0.03,5.15),s.f.pos(c,0.03,7.6),s.f.pos(0.25,0.03,5.15)],0xe8e5da,s.out)
            for j in 0..<13 {let y=0.1+Double(j)*0.19;s.f.box(c,0.02,s.w-0.4,0.045,y,y+0.18,j%3==1 ? 0xa9724a:cedar)}
            let q=i==0 ? 1.0:-1.0, grey=0x7c8285
            s.casement(c-q*0.35,0.95,3.7,5.3,1,1,1,grey,z:0.05,sill:grey);s.casement(c-q*0.75,1.0,1.0,2.35,1,1,1,grey,z:0.06,sill:grey)
            s.f.panel(c+q*1.3,0.05,1.1,0.02,2.45,grey);s.f.panel(c+q*1.3,0.06,1.0,0.04,2.4,tint);s.f.box(c+q*0.95,0.09,0.04,0.04,0.9,1.4,0xc8ccce)
            s.done()
            let b=Shell(w,id,r.at(x0+4.55,-10.6),r.at(x0,-10.6));b.m.offset=w.survey.height(r.at(33,-10.6))+0.1
            b.casement(c,1.6,3.3,5.0,2,1,1,grey);b.casement(c,2.8,0.08,2.2,3,1,1,grey);b.done()
        }
    }
    /// Nos 17 to 23, stepped back from the yard behind.
    static func rooksCourt(_ w:World) {
        let id=9000001156, r=rookery, k=rooks
        terrace(w,id,r,[0,5],0,9.4,4.9,7.3,k,[[.up(2.4,1.7),.up(4.3,0.55),.down(3.7,1.15),.door(1.1,0x232427),.hood(0.3,1.95)]])
        var tall=k;tall.ridge=4.9;tall.back=4.2
        let s=block(w,id,r,5,10.3,-0.4,10.4,5.9,8.3,tall)
        casement(s,1.4,1.0,3.5,4.6,k)
        oriel(s,3.9,1.75,2.55,5.8);s.casement(3.9,1.5,0.1,2.2,3,1,1,white)
        for x in [1.2,3.4] {let y=6.75, d=4.9*(y-5.9)/2.4;s.face([s.at(x-0.4,d-0.02,y+0.06),s.at(x+0.4,d-0.02,y+0.06),s.at(x+0.4,d+0.9,y+0.52),s.at(x-0.4,d+0.9,y+0.52)],0xb8c6cf,V(0,1,0))}
        s.done();rear(w,id,r,[5,10.3],-10.8,4.8,k)
        var slope=k;slope.ridge=4.7;slope.back=2.7
        terrace(w,id,r,[10.3,14.7],0,12.4,4.5,6.9,slope,[[.up(0.8,0.6),.up(2.8,1.5),.small(0.9),.door(2.6,white),.hood(1.6,3.7)]])
    }
    /// Boarded bay hung on the wall, with one large window.
    static func oriel(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double) {
        s.f.box(x,0.3,width,0.6,low,high,brown)
        s.casement(x,width-0.3,low+0.95,high-0.25,2,1,1,white,z:0.61)
        s.face([s.f.pos(x-width/2-0.05,0.7,high),s.f.pos(x+width/2+0.05,0.7,high),s.f.pos(x+width/2+0.05,0,high+0.4),s.f.pos(x-width/2-0.05,0,high+0.4)],clay,V(0,1,0))
    }
    /// Nos 25 to 31, a stepped row behind the lane.
    static func rooksBack(_ w:World) {
        let id=9000001155, r=behind, k=rooks
        terrace(w,id,r,[0,5.5],0,7.2,4.85,7.1,k,[[.up(1.2,0.65),.up(3.3,1.6),.down(1.7,1.6),.door(4.2,0xb8c6cf),.hood(3.4,5.1)]])
        terrace(w,id,r,[5.5,11],-1,7.2,4.85,7.1,k,[[.up(1.4,0.65),.up(3.4,1.3),.small(1.4),.door(3.8,brown),.hood(3.0,4.7)]])
        terrace(w,id,r,[11,16.6],0.6,7.8,5.3,7.9,k,[[.up(1.7,1.6),.up(4.0,1.5),.small(1.1),.door(2.6,0xb9bdb8),.hood(0.0,5.6)]])
        var low=k;low.ridge=5.2;low.back=4.6
        let s=block(w,id,r,16.6,23,0,8,2.55,6.7,low)
        s.casement(2.6,1.7,0.08,2.15,2,1,3,white);s.f.panel(0.9,0.012,0.6,0.7,1.6,0xe0dcd2)
        for x in [1.6,3.7] {s.f.rod(s.f.pos(x,0.02,1.6),s.f.pos(x,0.3,2.35),0.05,brown,4)}
        s.done();rear(w,id,r,[16.6,23],-8,4.6,k)
    }
    /// No. 11, whose front faces its own yard, away from the lane.
    static func rooksEleven(_ w:World) {
        let id=9000001158, r=eleven, k=rooks
        terrace(w,id,r,[0,5.2],0,9,4.8,7.9,k,[[.up(1.9,1.5),.up(4.2,0.7),.down(4.0,1.1),.door(1.5,0x232427),.hood(0.5,2.8)]])
        terrace(w,id,r,[5.2,14.9],-0.5,8.5,4.8,7.6,k,[[.up(2.2,1.5),.up(5.0,0.7),.up(7.6,1.5),.down(2.2,1.5),.down(7.6,1.4),.door(5.0,brown),.hood(4.0,6.0)]])
    }
    /// Nos 51 and 53, a Victorian pair with twin gables.
    static func villaPair(_ w:World) {
        let id=9000001126, r=villas, buff=0xd2bd93, half=4.65
        for i in 0..<2 {
            let s=Shell(w,id,r.at(half*Double(i),0),r.at(half*Double(i+1),0));s.m.offset=w.survey.height(r.at(4.65,0))+0.22
            s.walls(5.0,14.2,red,side:i==0 ? cream:red);s.gable(0,s.w,5.0,7.6,14.2,clay,red,boards:gutter,fancy:false,over:0.22)
            s.face([s.at(0,14.2,5.0),s.at(s.w,14.2,5.0),s.at(s.w/2,14.2,7.6)],red,-s.out)
            s.f.rod(s.f.pos(s.w/2,0.2,7.5),s.f.pos(s.w/2,0.2,8.1),0.04,gutter,5)
            for (y,h) in [(2.72,0.12),(3.02,0.08)] {s.f.panel(s.w/2,0.012,s.w,y,y+h,buff)}
            let c=i==0 ? 2.9:2.95, tint=i==0 ? 0x5d8f98:white, d=0.95
            s.window(c,1.0,0.85,2.3,i==0 ? 1:2,2,white,sill:buff);s.f.panel(c,0.014,1.3,2.3,2.62,buff)
            for x in i==0 ? [2.6]:[1.25,3.2] {s.window(x,0.9,3.5,4.85,1,2,white,sill:buff);s.f.panel(x,0.014,1.2,4.85,5.1,buff)}
            s.door(d,0.88,2.4,tint,tint,glazed:1.3,step:0.12,room:.home);s.f.panel(d,0.014,1.2,2.5,2.72,buff)
            // Iron railings on a low wall.
            let far=1.25;s.f.box(s.w/2+0.55,far,s.w-1.4,0.24,-0.5,0.3,red)
            for j in 0...12 {let x=1.3+Double(j)*(s.w-1.4)/12;s.f.rod(s.f.pos(x,far,0.3),s.f.pos(x,far,1.05),0.014,gutter,4)}
            for y in [0.42,0.95] {s.f.rod(s.f.pos(1.3,far,y),s.f.pos(s.w-0.1,far,y),0.018,gutter,4)}
            s.chimney(i==0 ? 0.5:s.w-0.5,6.5,5.2,8.3,2,width:0.8);s.done()
        }
        let k=Look();rear(w,id,r,[0,half,half*2],-14.2,5.0,k)
    }
    /// The flats round the car park at Rooks Court, with a pale end by the lane.
    static func courtFlats(_ w:World) {
        let id=9000001123, r=flats, k=Look(tile:clay)
        let s=block(w,id,r,0,16.6,0,8.6,4.9,7.6,k)
        for (x,q) in [(3.4,1.0),(12.9,1.0)] {casement(s,x,q,3.5,4.6,k)}
        fill(s,0,4.9,k,[.down(3.4,1.0),.gablet(6.2,1.2),.down(6.2,1.3),.door(8.4,brown),.down(14.6,0.9)])
        // Tiles sweep down over a pair of doors.
        s.f.box(10.4,0.6,2.3,1.2,-0.6,2.35,red);s.door(10.4,0.95,2.1,brown,white,glazed:0.4,light:false,z:1.2,room:.home)
        s.face([s.at(9.1,-1.4,2.35),s.at(11.7,-1.4,2.35),s.at(11.7,0,4.85),s.at(9.1,0,4.85)],clay,V(0,1,0))
        for (x,t) in [(9.2,-1.0),(11.6,1.0)] {s.face([s.at(x,-1.2,2.3),s.at(x,0,2.3),s.at(x,0,4.6)],red,v(s.u*t,0))}
        // The open landing at the inner corner.
        s.f.panel(1.0,0.012,1.9,2.6,4.7,0x2e2624);s.f.panel(1.0,0.012,1.9,0.0,2.3,cream);rail(s,[(0.0,0.1,2.6),(2.0,0.1,2.6)],timber:true)
        for x in [0.1,1.95] {s.f.box(x,0.1,0.14,0.14,-0.5,4.8,brown)}
        s.done()
        let g=Shell(w,id,r.at(16.4,1.1),r.at(24.9,1.1));g.m.offset=w.survey.height(r.at(20.6,1.1))+0.1
        for (lo,hi,t) in [(-0.7,2.62,red),(2.62,4.9,cream)] {
            g.face([g.at(0,0,lo),g.at(g.w,0,lo),g.at(g.w,0,hi),g.at(0,0,hi)],t,g.out);g.face([g.at(0,10.6,lo),g.at(g.w,10.6,lo),g.at(g.w,10.6,hi),g.at(0,10.6,hi)],t,-g.out)
            for (x,q) in [(0.0,-1.0),(g.w,1.0)] {g.face([g.at(x,0,lo),g.at(x,10.6,lo),g.at(x,10.6,hi),g.at(x,0,hi)],t,v(g.u*q,0))}
        }
        g.gable(0,g.w,4.9,7.9,10.7,clay,cream,boards:gutter,over:0.18);g.face([g.at(0,10.6,4.9),g.at(g.w,10.6,4.9),g.at(g.w/2,10.6,7.9)],cream,-g.out)
        casement(g,g.w/2,1.9,3.35,4.65,k);casement(g,g.w/2,2.0,0.95,2.1,k);g.done()
        end(w,id,r,24.9,1.1,10.6,true) {s in porch(s,4.6,k,width:1.7);s.door(4.6,0.95,2.1,brown,white,glazed:0.5,light:false,room:.home);casement(s,8.0,1.1,0.95,2.05,k)}
        rear(w,id,r,[0,5.5,11,16.4],-8.6,4.9,k);rear(w,id,r,[16.4,24.9],-9.5,4.9,k)
    }
    /// Two bungalows under one tiled roof, with pale fronts and brick ends.
    static func bungalow(_ w:World,_ id:Int) {
        let r=bungalows[id]!, wide=id==9000001121 ? 16.5:16.9, k=Look(tile:clay,sill:white)
        let s=block(w,id,r,0,wide,0,6.3,2.65,4.85,k)
        s.f.panel(wide/2,0.012,wide-1.3,-0.05,2.6,cream)
        for (x,q) in [(1.8,1.7),(6.0,1.5),(wide-6.0,1.5),(wide-1.8,1.7)] {casement(s,x,q,0.95,2.1,k,z:0.03)}
        for x in [3.9,wide-3.9] {s.door(x,0.9,2.08,x<8 ? white:0x27347a,white,glazed:1.1,light:false,z:0.02,room:.home);s.f.box(x,0.3,1.4,0.6,2.2,2.3,white)}
        for x in [5.0,wide-5.0] {s.chimney(x,3.2,4.3,5.7,1,width:0.65)}
        s.done();rear(w,id,r,[0,5.6,11.3,wide],-6.3,2.65,k)
    }

    // MARK: The barn of the Black Horse and the house opposite

    /// Rubble and painted brick along the lane, set just in front of the plain
    /// wall behind the pub. Heights are measured from the ground at the pub's front.
    static func barnSide(_ w:World) {
        let stone=0xa98b65, paint=0xe9e5d9, moss=clay, s=Shell(w,BlackHorse.id,barn.o,barn.at(26.2,0)), join=18.5, W=26.2, z = -0.16
        s.m.offset=w.survey.height(BlackHorse.at(BlackHorse.width/2,0))
        let ground=w.survey.height(barn.at(13,0))-s.m.offset, k=Look(sill:white), up=V(0,1,0)
        s.face([s.at(0,z,-1.4),s.at(join,z,-1.4),s.at(join,z,2.62),s.at(0,z,2.62)],stone,s.out)
        s.face([s.at(join,z,-1.4),s.at(W,z,-1.4),s.at(W,z,2.62),s.at(join,z,2.62)],paint,s.out)
        // Its south end, up to the ridge.
        s.face([s.at(-0.16,z,-1.4),s.at(-0.16,5.9,-1.4),s.at(-0.16,5.9,2.6),s.at(-0.16,4.28,4.36),s.at(-0.16,z,2.6)],stone,v(-s.u,0))
        for x in [0.25,6.3,12.4,join] {s.f.box(x,0.14,0.5,0.14,-1.4,2.55,red)}
        for i in 0..<8 {let x=join+(W-join)*(Double(i)+0.5)/8, g=w.survey.height(barn.at(x,0.5))-s.m.offset;s.f.box(x,0.15,(W-join)/8+0.01,0.05,g-0.6,g+0.32,0x2b2c2f)}
        for i in 0..<Int((W-join)/0.24) {s.f.box(join+0.4+Double(i)*0.24,0.19,0.11,0.1,2.36,2.46,paint)}
        // One long slope of old tiles, with roof lights.
        func top(_ d:Double)->Double {2.67+d*0.42}
        s.face([s.at(-0.3,-0.42,top(-0.42)),s.at(W,-0.42,top(-0.42)),s.at(W,4.28,top(4.28)),s.at(-0.3,4.28,top(4.28))],moss,up)
        s.face([s.at(-0.3,4.28,top(4.28)),s.at(W,4.28,top(4.28)),s.at(W,6.1,2.75),s.at(-0.3,6.1,2.75)],moss,up)
        s.ridgeTiles(s.at(-0.3,4.28,top(4.28)),s.at(W,4.28,top(4.28)),moss)
        s.f.rod(s.f.pos(-0.25,0.48,top(-0.42)-0.05),s.f.pos(W,0.48,top(-0.42)-0.05),0.06,gutter,6)
        for x in [4.5,9.6,15.0] {s.face([s.at(x-0.35,1.5,top(1.5)+0.05),s.at(x+0.35,1.5,top(1.5)+0.05),s.at(x+0.35,2.5,top(2.5)+0.05),s.at(x-0.35,2.5,top(2.5)+0.05)],0xb8c6cf,up)}
        for i in 0..<9 {let d = -0.2+Double(i)*0.5;s.f.box(join,-d-0.25,0.24,0.5,top(d)-0.2,top(d+0.5)+0.22,0x8a4a38)}
        for x in [16.2,20.6] {casement(s,x,0.62,ground+1.15,ground+1.85,k,z:0.18)}
        // A white door with a dark pane, near the pub.
        s.m.offset=w.survey.height(barn.at(24.6,0.5))+0.1;s.door(24.6,0.9,2.02,white,white,light:false,z:0.16);s.f.panel(24.6,0.22,0.42,1.3,1.72,0x344451);s.done()
    }
    /// Two blocks forward and a link between them, in orange-brown brick.
    static func laneHouse(_ w:World) {
        let id=1035876428, pebble=0xb9ab95, k=Look(wall:0xa65a3f,tile:0x554847,sill:pebble,boards:gutter)
        func front(_ s:Shell,_ l:Double,_ width:Double) {
            for x in [l+width*0.26,l+width*0.74] {casement(s,x,1.1,3.4,4.55,k)}
            s.f.panel(l+width/2,0.01,2.3,0.72,2.2,0x7c4632);casement(s,l+width/2,2.1,0.85,2.1,k)
        }
        let a=block(w,id,laneNorth,0,6.38,0,7.8,4.9,7.5,k);front(a,0,6.38);a.pipe(6.2,0,4.6,gutter);a.done()
        let b=block(w,id,laneSouth,0,4.7,0,5.5,4.9,7.2,k)
        casement(b,2.0,1.1,3.4,4.55,k)
        for x in [0.9,1.6] {b.f.box(x,0.06,0.5,0.12,0.5,1.25,0xe8e6de)}
        b.f.panel(3.6,0.012,1.35,-0.4,2.3,0x2e2624);b.door(3.6,0.92,2.06,white,white,glazed:1.0,light:false,z:0.02,room:.home)
        b.f.box(3.6,0.3,1.7,0.6,2.3,2.42,k.boards);b.pipe(0.3,0,4.6,gutter);b.done()
        let c=block(w,id,laneSouth,4.7,10.81,0.5,6.0,4.9,7.5,k);front(c,0,6.11);c.pipe(0.2,0,4.6,gutter);c.done()
        end(w,id,laneSouth,10.81,0.5,6.0,true) {s in
            for x in [1.6,4.4] {casement(s,x,1.0,3.4,4.5,k);casement(s,x,1.0,0.95,2.1,k)}
        }
        rear(w,id,laneNorth,[0,6.38],-7.8,4.9,k);rear(w,id,laneSouth,[0,4.7,10.81],-5.5,4.9,k)
    }

    // MARK: Rooks Court

    /// A brown brick workshop: a stepped parapet, blue folding doors, and a
    /// steep metal roof behind.
    static func workshopFront(_ w:World) {
        let id=9610000022, r=workshop, brown=0x947968, blockwork=0xc9b993, blue=0x5f7f9c, metal=0x9ca6a8
        let s=Shell(w,id,r.at(0,0),r.at(9.2,0)), W=s.w, up=V(0,1,0), ridge=6.0, crown=6.3, back=10.0
        s.m.offset=w.survey.height(r.at(4.6,0))+0.1
        func parapet(_ d:Double,_ f:V) {
            for (l,q,y) in [(0.0,3.0,4.3),(3.0,5.2,5.45),(5.2,W,6.75)] {
                s.face([s.at(l,d,-0.7),s.at(q,d,-0.7),s.at(q,d,y),s.at(l,d,y)],brown,f)
                s.f.box((l+q)/2,-d,q-l+0.02,0.3,y,y+0.09,0x7d6a5a)
            }
        }
        parapet(0,s.out);parapet(0.26,-s.out)
        for (x,y) in [(3.0,4.3),(5.2,5.45)] {s.face([s.at(x,0,y-0.1),s.at(x,0.26,y-0.1),s.at(x,0.26,y+1.35),s.at(x,0,y+1.35)],brown,v(-s.u,0))}
        s.face([s.at(W,0,3),s.at(W,0.26,3),s.at(W,0.26,6.75),s.at(W,0,6.75)],brown,v(s.u,0))
        // The roof: steep to the car park, shallow the other way.
        s.face([s.at(W+0.2,0.26,3.7),s.at(W+0.2,back,3.7),s.at(ridge,back,crown),s.at(ridge,0.26,crown)],metal,v(s.u,1))
        s.face([s.at(0,0.26,3.6),s.at(0,back,3.6),s.at(ridge,back,crown),s.at(ridge,0.26,crown)],0x6b6d6f,up)
        for i in 0..<32 {let d=0.4+Double(i)*0.3;s.f.rod(s.at(W+0.19,d,3.74),s.at(ridge,d,crown+0.03),0.025,0x8a9294,4)}
        s.f.rod(s.at(W+0.24,0.1,3.62),s.at(W+0.24,back,3.62),0.07,gutter,6)
        s.face([s.at(W,0,-0.7),s.at(W,back,-0.7),s.at(W,back,3.8),s.at(W,0,3.8)],blockwork,v(s.u,0))
        s.face([s.at(0,0,-0.7),s.at(0,back,-0.7),s.at(0,back,3.7),s.at(0,0,3.7)],brown,v(-s.u,0))
        for d in [0.4,3.6,6.8,9.7] {s.f.rod(s.at(W+0.08,d,0),s.at(W+0.08,d,3.6),0.045,gutter,6)}
        s.face([s.at(5.0,back,-0.7),s.at(W,back,-0.7),s.at(W,back,6.2),s.at(5.0,back,6.2)],brown,-s.out)
        s.face([s.at(0,back,-0.7),s.at(5.0,back,-0.7),s.at(5.0,back,5.7),s.at(0,back,3.7)],brown,-s.out)
        s.face([s.at(5.0,back-0.02,3),s.at(W,back-0.02,3),s.at(W,back-0.02,6.2),s.at(5.0,back-0.02,6.2)],brown,s.out)
        // Lower red brick rooms behind it, falling away from the lane.
        for (l,q,a,b,tint) in [(10.0,14.2,4.7,3.9,0x747676),(14.2,18.5,3.9,3.0,0xcfd4d2)] {
            s.face([s.at(-0.05,l,a),s.at(W+0.05,l,a),s.at(W+0.05,q,b),s.at(-0.05,q,b)],tint,up)
            for (x,d) in [(0.0,-1.0),(W,1.0)] {s.face([s.at(x,l,-0.7),s.at(x,q,-0.7),s.at(x,q,b),s.at(x,l,a)],0x9f4f37,v(s.u*d,0))}
        }
        s.face([s.at(0,18.5,-0.7),s.at(W,18.5,-0.7),s.at(W,18.5,3),s.at(0,18.5,3)],0x9f4f37,-s.out)
        // Folding doors with glazed tops, and a window with a sign over it.
        s.f.box(6.4,0.03,4.5,0.1,-0.4,3.2,0x4a5a68)
        for i in 0..<6 {
            let x=4.55+0.74*Double(i);s.f.panel(x,0.09,0.7,0.02,3.1,blue)
            s.light(s.f,s.world.residential.register(s.f,2,"street-kit/workshop"),x,0.54,2.05,2.9,0.11,.reception)
            s.f.box(x,0.1,0.56,0.02,0.25,1.85,s.shade(blue,0.88))
        }
        s.casement(1.8,1.7,1.0,2.2,2,1,1,white,sill:0x7d6a5a);s.f.box(1.8,0.05,2.2,0.08,2.55,3.05,0x27477e)
        s.done()
    }
    /// Nos 65 to 75: gabled windows, two porches and a sweep of tiles.
    static func courtHouses(_ w:World) {
        let id=9640000526, r=court75, k=Look(tile:clay)
        let s=block(w,id,r,0,13.6,0,7.4,4.9,7.6,k)
        fill(s,0,4.9,k,[.gablet(2.0,1.7),.gablet(9.5,1.2)])
        for (x,q) in [(1.4,1.4),(5.3,1.2),(9.5,1.35),(12.2,0.9)] {casement(s,x,q,0.95,2.1,k);s.f.panel(x,0.008,q+0.3,2.1,2.35,0xb5603c)}
        for x in [5.3,12.2] {
            casement(s,x,1.05,3.75,4.4,k)
            let lo=5.5, rise=(7.6-4.9)/3.7, d=(lo-4.9)/rise
            s.face([s.at(x-0.55,d-0.03,lo+0.08),s.at(x+0.55,d-0.03,lo+0.08),s.at(x+0.55,d+0.9,lo+0.08+0.93*rise),s.at(x-0.55,d+0.9,lo+0.08+0.93*rise)],0xb8c6cf,V(0,1,0))
        }
        // The brick porch, then the doors under the long slope.
        s.f.box(3.3,0.6,1.7,1.2,-0.6,2.3,red);s.gable(2.35,4.25,2.3,3.3,0,clay,red,boards:brown,z:1.2,over:0.15)
        s.door(3.3,0.92,2.06,brown,brown,glazed:0.5,light:false,z:1.2,room:.home)
        s.face([s.at(6.6,-1.0,2.4),s.at(8.4,-1.0,2.4),s.at(8.4,0,4.85),s.at(6.6,0,4.85)],clay,V(0,1,0))
        for (x,d) in [(6.7,-1.0),(8.3,1.0)] {s.face([s.at(x,-0.9,-0.6),s.at(x,0,-0.6),s.at(x,0,4.6),s.at(x,-0.9,2.4)],red,v(s.u*d,0))}
        s.f.box(7.5,0.86,1.6,0.08,-0.6,2.4,red);s.door(7.5,0.95,2.1,0x3c4652,white,light:false,z:0.92)
        for i in 0..<4 {s.f.box(7.2+0.2*Double(i),0.97,0.06,0.02,0.15,2.0,0xb8c0c4)}
        s.done();rear(w,id,r,[0,6.8,13.6],-7.4,4.9,k)
        // The covered landing that joins the two rows of flats.
        let g=Shell(w,id,r.at(13.6,-1.6),r.at(17.6,-1.6));g.m.offset=w.survey.height(r.at(15.4,-1.6))+0.1
        g.face([g.at(0,-0.4,4.9),g.at(4,-0.4,4.9),g.at(4,2.6,6.6),g.at(0,2.6,6.6)],clay,V(0,1,0));g.face([g.at(0,5.6,4.9),g.at(4,5.6,4.9),g.at(4,2.6,6.6),g.at(0,2.6,6.6)],clay,V(0,1,0))
        g.face([g.at(0,-0.4,4.86),g.at(4,-0.4,4.86),g.at(4,5.6,4.86),g.at(0,5.6,4.86)],brown,V(0,-1,0))
        g.face([g.at(0,4,-0.6),g.at(4,4,-0.6),g.at(4,4,4.9),g.at(0,4,4.9)],0xc9b993,g.out);g.f.box(2,-2,4,4,2.4,2.55,brown)
        rail(g,[(0,0.0,2.55),(4,0.0,2.55)],timber:true);for x in [0.1,2.0,3.9] {g.f.box(x,0,0.14,0.14,-0.5,4.9,brown)}
        g.done()
    }
    /// The car park, the raised court in front of the flats, and the workshop's yard.
    static func courtGround(_ w:World) {
        func pave(_ q:[P],_ tint:Int,_ kind:SurfaceKind,_ h:Double=0.05) {LocalStreets.pave(w,q,h,tint,kind,market:false)}
        let r=court75, cap=0x8a4a38, level=0.185   // Just above the footways of the mapped turning.
        pave(r.box(1.7,16.3,7.2,16.1),0x505054,.asphalt,level);pave(r.box(1.7,10.2,5.3,7.2),0x505054,.asphalt,level)
        pave(r.box(0.2,1.6,0.4,14.6),0xaba18e,.stone,level+0.01);pave(r.box(0.2,16.2,0,3.6),0x98675a,.stone,0.055);pave(r.box(16.3,17.5,3.6,14.6),0xaba18e,.stone,level+0.01)
        pave(r.box(8.3,10.1,3.6,5.3),0xaba18e,.stone,0.06)
        WenmanRoad.cars(w,r.at(3.3,8.2),r.at(8.9,8.2),3,r.n,skip:[])
        pave(workshop.box(0,8.9,0.1,9.2),0x747676,.asphalt)
        func wall(_ line:[P],_ high:Double,_ tint:Int=red,_ top:Int=cap) {Priestend.rubbleWall(w,line,high,tint,cap:top)}
        // Keep shrubs off the paving, but not so near the court's tree that it goes too.
        for q in [r.box(0.2,7.8,0,16.1),r.box(7.8,16.3,9.3,16.1),workshop.box(0,8.9,0.1,9.2)] {Areas.cover(q)}
        // Brick retaining walls with clipped shrubs behind, and the steps between them.
        wall([r.at(1.7,14.0),r.at(1.7,5.2),r.at(8.2,5.2)],0.55);wall([r.at(10.2,3.6),r.at(10.2,7.3),r.at(16.2,7.3)],0.75)
        let s=Shell(w,9640000526,r.at(0,0),r.at(15.8,0));s.m.offset=w.survey.height(r.at(8,5))
        BellLaneFronts.hedge(s,2.0,8.0,4.5,1.0,0.75);BellLaneFronts.hedge(s,12.7,16.0,6.4,0.8,0.95)   // Clear of the tree.
        
        rail(s,[(1.5,1.0,0.1),(1.5,14.0,0.1)],timber:true);rail(s,[(2.0,3.8,0.1),(8.1,3.8,0.1)],timber:true)
        for x in [8.35,10.0] {rail(s,[(x,3.6,0.1),(x,6.0,-0.1)],timber:true)}
        // The lamp beside the steps.
        s.f.rod(s.f.pos(8.0,5.0,0),s.f.pos(8.0,5.0,2.7),0.05,brown,8);s.f.box(8.0,5.0,0.26,0.26,2.7,3.05,0xd9d2b0);s.f.box(8.0,5.0,0.34,0.34,3.05,3.12,brown);s.done()
        // Ivy on the side of the workshop.
        let ivy=Shell(w,9610000022,r.at(-0.3,5.6),r.at(-0.3,0.4));ivy.m.offset=w.survey.height(r.at(-0.3,3))
        BellLaneFronts.hedge(ivy,0,ivy.w,0,0.55,1.9);ivy.done()
        // The yard wall is brick, with a pale face to the ramp.
        wall([workshop.at(9.05,0.2),workshop.at(9.05,8.4)],1.2)
        timberFence(w,[workshop.at(-0.35,0.3),workshop.at(-0.35,8.6)],1.1,0x8a7a62,open:true)
        // A tall rendered wall behind the flats.
        wall([P(61.6,242.6),P(51.9,262.0)],2.4,cream)
        // Rubble with clipped shrubs along the lane, and kerb walls to the bungalows' lawns.
        let lane=w.town.roads.filter{$0.name=="Rooks Lane"}.max{$0.points.count<$1.points.count}?.points ?? []
        guard lane.count>3 else {return}
        let line=LocalStreets.along(lane,260), near=LocalStreets.shifted(line,-3.2).filter{$0.y>247 && $0.y<260}, bed=LocalStreets.shifted(line,-3.75).filter{$0.y>247 && $0.y<260}
        if near.count>1 {
            Priestend.rubbleWall(w,near,0.75,0xa98b65)
            let h=Shell(w,9000001123,bed.first!,bed.last!);h.m.offset=w.survey.height((bed.first!+bed.last!)/2)
            BellLaneFronts.hedge(h,0,h.w,0,0.6,1.15);h.done()
        }
        let doors=bungalows.values.flatMap{b in [3.9,12.8].map{b.at($0,0)}}
        var run=[P]()
        for p in LocalStreets.shifted(line,5.0) where p.y>191 && p.y<253 {
            if doors.contains(where:{distance($0,p)<6 && abs(dot(p-$0,bungalows[9000001122]!.u))<0.75}) {if run.count>1 {wall(run,0.35)};run=[]} else {run.append(p)}
        }
        if run.count>1 {wall(run,0.35)}
        for b in bungalows.values {for x in [3.9,12.8] {strip(w,b,x,0,1.1,6,0xaba18e,.stone)}}
    }
    /// Boards between posts. `open` leaves gaps, `trellis` adds a lattice above.
    static func timberFence(_ w:World,_ line:[P],_ high:Double,_ tint:Int,open:Bool=false,trellis:Bool=false) {
        for (a,b) in zip(line,line.dropFirst()) where distance(a,b)>0.3 {
            let count=max(1,Int((distance(a,b)/1.85).rounded()));w.barrier(a,b,0.06)
            for i in 0..<count {
                let p=a+(b-a)*(Double(i)/Double(count)), q=a+(b-a)*(Double(i+1)/Double(count)), l=distance(p,q)
                w.parkMesh((p+q)/2,q-p,material:.wood) {f in
                    let shades=[tint,shaded(tint,0.92),shaded(tint,1.05)]
                    f.box(-l/2,0,0.1,0.1,-0.4,high+(trellis ? 0.45:0.06),shaded(tint,0.8))
                    if open {for y in [0.25,0.6,0.95] where y<high {f.box(0,0,l,0.04,y-0.07,y+0.07,tint)};return}
                    let n=max(1,Int(l/0.16)), each=l/Double(n)
                    f.box(0,0,l,0.03,-0.2,0.12,shaded(tint,0.8));f.box(0,0,l,0.07,high-0.02,high+0.04,shaded(tint,0.85))
                    for j in 0..<n {f.box(-l/2+each*(Double(j)+0.5),0,each-0.012,j%2==0 ? 0.04:0.03,0.1,high,shades[(j*7+i)%3])}
                    if trellis {
                        f.box(0,0,l,0.03,high+0.38,high+0.43,shaded(tint,0.85))
                        for j in 0...Int(l/0.2) {f.box(-l/2+Double(j)*0.2,0,0.02,0.02,high,high+0.4,shaded(tint,0.9))}
                        f.box(0,0,l,0.02,high+0.18,high+0.2,shaded(tint,0.9))
                    }
                }
            }
        }
    }
    static func shaded(_ c:Int,_ k:Double)->Int {[16,8,0].reduce(0){$0 | min(255,Int(Double(c>>$1 & 255)*k))<<$1}}

    // MARK: The corner of Hazelton Close and Southern Road

    /// Nos 45 and 47: bays under small gables to the road, white render to the
    /// sides and back.
    static func cornerPair(_ w:World) {
        let id=154791896, r=hipped, wide=distance(P(-206.3,83.4),P(-191.73,88.38))
        SouthernRoad.pair(w,id,r.at(0,0),r.at(wide,0),SouthernRoad.Pair(upper:0x9d5740,lower:0x9d5740,panel:0xf3f1ec,tile:clay,hip:1,depth:8,back:0,gabledPorch:true,plainBoards:true))
        let s=Shell(w,id,r.at(0,0),r.at(wide,0),rise:0.1)
        for (x,d) in [(-0.03,-1.0),(s.w+0.03,1.0)] {s.face([s.at(x,0.02,-0.7),s.at(x,8.03,-0.7),s.at(x,8.03,5.1),s.at(x,0.02,5.1)],cream,v(s.u*d,0))}
        s.face([s.at(-0.03,8.03,-0.7),s.at(s.w+0.03,8.03,-0.7),s.at(s.w+0.03,8.03,5.1),s.at(-0.03,8.03,5.1)],cream,-s.out)
        // The open lean-to beside No. 47.
        let l=s.w+0.03, q=s.w+2.7
        s.face([s.at(l,1.2,3.1),s.at(l,7.2,3.1),s.at(q+0.2,7.2,2.2),s.at(q+0.2,1.2,2.2)],clay,V(0,1,0));s.face([s.at(l,1.2,3.05),s.at(l,7.2,3.05),s.at(q+0.2,7.2,2.15),s.at(q+0.2,1.2,2.15)],brown,V(0,-1,0))
        s.face([s.at(l,1.2,2.2),s.at(q,1.2,2.2),s.at(l,1.2,3.05)],white,s.out)
        s.face([s.at(q,1.2,-0.6),s.at(q,7.2,-0.6),s.at(q,7.2,2.2),s.at(q,1.2,2.2)],cream,v(s.u,0));s.face([s.at(q-0.1,1.2,-0.6),s.at(q-0.1,7.2,-0.6),s.at(q-0.1,7.2,2.2),s.at(q-0.1,1.2,2.2)],cream,v(-s.u,0))
        s.done()
        end(w,id,r,wide,-0.03,8,true) {e in casement(e,3.0,0.8,3.6,4.7,plain,z:0.05);casement(e,5.9,0.6,1.2,2.1,plain,z:0.05)}
        rear(w,id,r,[0,wide/2,wide],-8.04,5.1,Look(sill:white))
    }
    /// The house north of the pair. A garden photograph shows only its south
    /// gable, brick below and white above. The front is inferred.
    static func gabledHouse(_ w:World) {
        let k=Look(wall:0x9d5740,upper:cream,split:2.6,tile:0x554847,sill:white,boards:gutter)
        terrace(w,154791407,gabled,[0,12.04],0,7.8,5.0,7.5,k,[[.up(1.8,1.7),.up(4.8,0.9),.up(7.4,0.9),.up(10.2,1.7),.down(1.8,1.9),.down(10.2,1.9),.down(7.4,0.9),.door(4.8,0x2f4a3a),.porch(4.8)]])
    }
    /// No. 49, Southern Road: an L of brown brick with its door in the corner.
    static func number49(_ w:World) {
        let id=154792749, brick=0x947968, k=Look(wall:brick,tile:0x554847,sill:white,boards:white)
        let s=block(w,id,fortyNine,0,11.72,0,5.9,4.9,7.2,k)
        for x in [7.4,10.2] {casement(s,x,1.25,3.5,4.6,k);casement(s,x,1.25,0.95,2.1,k)}
        s.door(5.9,0.9,2.06,0x8c2a26,white,glazed:1.2,light:false,room:.home);s.f.box(5.9,0.45,1.5,0.9,2.25,2.37,white);s.done()
        let g=Shell(w,id,wing49.o,wing49.at(5.4,0));g.m.offset=w.survey.height(wing49.at(2.7,0))+0.1
        g.walls(4.9,5.2,brick);g.gable(0,g.w,4.9,7.1,6.2,0x554847,brick,boards:white,over:0.2)
        for x in [1.45,3.95] {casement(g,x,1.2,3.5,4.6,k);casement(g,x,1.2,0.95,2.1,k)};g.done()
        // The low brick store at the south end.
        let e=Shell(w,id,fortyNine.at(11.72,-1.0),fortyNine.at(13.4,-1.0));e.m.offset=w.survey.height(fortyNine.at(12.5,-1))+0.1
        for (d,o) in [(0.0,1.0),(3.6,-1.0)] {e.face([e.at(0,d,-0.6),e.at(e.w,d,-0.6),e.at(e.w,d,2.0),e.at(0,d,2.7)],brick,e.out*o)}
        e.face([e.at(e.w,0,-0.6),e.at(e.w,3.6,-0.6),e.at(e.w,3.6,2.0),e.at(e.w,0,2.0)],brick,v(e.u,0))
        e.face([e.at(0,-0.15,2.75),e.at(0,3.75,2.75),e.at(e.w+0.15,3.75,2.0),e.at(e.w+0.15,-0.15,2.0)],0x554847,V(0,1,0));e.done()
        rear(w,id,fortyNine,[0,5.8,11.72],-5.9,4.9,k)
    }
    static func garage49(_ w:World) {
        let s=Shell(w,9000001129,store49.at(0,0),store49.at(3.68,0));s.m.offset=w.survey.height(store49.at(1.8,0))+0.1
        s.walls(2.35,6.4,0x947968);s.f.box(s.w/2,-3.2,s.w+0.2,6.6,2.35,2.52,0xe8e6de);s.face([s.at(0,0,2.53),s.at(s.w,0,2.53),s.at(s.w,6.4,2.53),s.at(0,6.4,2.53)],0x747676,V(0,1,0))
        s.f.box(s.w/2,0.03,2.5,0.08,-0.4,2.1,white);for i in 1..<6 {s.f.box(s.w/2,0.08,2.4,0.012,0.35*Double(i)-0.01,0.35*Double(i)+0.01,0xc9c7c0)};s.done()
    }
    static func cornerGround(_ w:World) {
        // Gravel in front of the pair, divided by a low fence.
        let q=[hipped.at(-0.6,0.9),hipped.at(17.4,0.9),P(-196.9,103.4),P(-201.8,98.4),P(-210.6,89.6)]
        LocalStreets.pave(w,q,0.05,0xd3c2a3,.stone,market:false);Areas.cover(q)
        let stone=0xa98b65
        Priestend.rubbleWall(w,[P(-208.2,92.9),P(-202.4,98.8)],1.15,stone,crested:true)
        Priestend.rubbleWall(w,[P(-199.4,101.8),P(-196.5,104.7)],1.15,stone,crested:true)
        timberFence(w,[hipped.at(7.7,1.6),hipped.at(7.7,8.0)],0.9,0x8a7a62)
        // Panels along the close: weathered by the pair, taller behind it.
        timberFence(w,[P(-196.3,104.8),P(-191.6,103.2),P(-185.0,85.0)],1.1,0x8a7a62);timberFence(w,[P(-185.0,85.0),P(-179.5,69.8),P(-190.6,65.8)],1.75,0x8f7a5c)
        timberFence(w,[P(-181.0,101.3),P(-181.9,104.0)],1.5,0xb07a50,trellis:true);timberFence(w,[P(-182.3,105.2),P(-183.0,107.2),P(-180.7,113.4),P(-173.4,121.3)],1.5,0xb07a50,trellis:true)
        LocalStreets.pave(w,[P(-182.6,104.0),P(-182.9,105.1),fortyNine.at(6.5,0.1),fortyNine.at(5.3,0.1)],0.055,0xaba18e,.stone,market:false)
        for (x,z) in [(-198.2,101.4),(-193.6,102.0)] {
            let s=Shell(w,0,P(x-0.8,z),P(x+0.8,z));s.m.offset=w.survey.height(P(x,z))
            s.leaves([(0.3,0,0.6),(1.3,0,0.6),(0.8,0.2,1.2),(0.8,-0.2,1.6)],0.75,150,[0x4c6b35,0x3d5a2c,0x557a3a]);s.done()
        }
    }
}
