import Foundation
import simd

/// Places on the east side and the industrial roads that a second look at
/// photographs found wrong: Walker Drive, Bandet Way, Lupton Road, Station
/// Yard, Essex Road, Newbarn Close, Horseshoes Place, Charles Jones Road,
/// Howland Road and the track at Cotmore Field. notes/EastRoads.md says what
/// was seen and what is guessed.
enum EastRoads {
    typealias Row=RooksLane.Row
    typealias Look=RooksLane.Look
    static let red=0xa65a3f, brown=0x985a43, white=0xeeeae0, slate=0x4e5056, clay=0x854d3d, grit=0xd3c2a3, tar=0x676969
    static let roughcast=0xe8e5da, blue=0x2f55a4, steel=0x8d9599

    // MARK: Outlines

    static let lacey=Row(P(1241.89,909.66),P(1225.07,890.04)), walker=Row(P(1230.62,954.9),P(1263.4,926.77))
    static let slateHouse=Row(P(1345.15,684.66),P(1351.79,686.11)), clayHouse=Row(P(1336.06,682.68),P(1344.07,684.43))
    static let garageOne=Row(P(1335.26,670.63),P(1338.51,671.33)), garageTwo=Row(P(1344.2,672.55),P(1347.5,673.25))
    static let cottages=Row(P(581.27,539.04),P(596.04,552.55))
    static let tower=Row(P(947.18,718.74),P(957.06,724.05)), essex=Row(P(954.17,702.57),P(948.86,712.39))
    static let gabled=Row(P(950.84,674.02),P(954.63,663.89))

    static let outlines:[(Int,[P])]=[
        (9600000015,clayHouse.box(0,8.2,-8.3,0)),(9640000543,slateHouse.box(0,6.8,-9.6,0)),
        (9640000544,garageOne.box(0,3.3,-6.5,0)),(9640000542,garageTwo.box(0,3.4,-6.5,0)),
    ]
    static func fit(_ survey:inout Survey) {
        // The lidar took a stand of tall trees for a building.
        survey.buildings.removeAll{$0.id==9000000985}
        for (id,p) in outlines {
            if let i=survey.buildings.firstIndex(where:{$0.id==id}) {
                let b=survey.buildings[i];survey.buildings[i]=Building(id:id,name:b.name,points:p,height:b.height)
            } else {survey.buildings.append(Building(id:id,name:"",points:p,height:p[0].y>672 ? 5.05:2.35))}
        }
        func drop(_ p:P) {
            guard let i=survey.trees.firstIndex(where:{distance(P($0.x,$0.y),p)<1}) else {return}
            survey.trees.remove(at:i);survey.radii.remove(at:i);survey.crowns.remove(at:i)
        }
        func plant(_ x:Double,_ z:Double,_ high:Double,_ radius:Double) {
            survey.trees.append(V(x,z,high));survey.radii.append(radius);survey.crowns.append([])
        }
        for (x,z,h,r) in [(1203.5,931.0,12.5,3.6),(1207.5,926.5,11.0,3.2),(1200.5,936.5,10.5,3.0)] {plant(x,z,h,r)}
        // Containers stand where these two were, before one long hedge.
        drop(P(695.2,696));drop(P(688.2,694.9));drop(P(1056.4,757.1))
        for i in 0..<22 {
            let t=Double(i)/21, p=P(673,686.6)+(P(741,701.4)-P(673,686.6))*t
            plant(p.x,p.y,3.7+0.5*sin(Double(i)*1.9),1.55)
        }
        // Two street trees on the lawn before the car park.
        for (x,z,h) in [(1329.0,966.8,5.2),(1340.2,966.0,6.4),(1342.8,964.2,5.8)] {plant(x,z,h,1.6)}
    }
    static func clear(_ fronts:inout [Int:Home]) {
        for id in [766648694,766648899,9600000015,9640000543,9640000542,9640000544,9321913586,9000000749,9800011011,766652372,766731148,766655149,766645119,766645120] {fronts[id]=nil}
    }
    static var tidied=false
    static func draw(_ b:Building,_ w:World)->Bool {
        if !tidied {
            // Stores that the lidar fit made from containers, a garden wall and parked vans.
            tidied=true
            Outbuilding.all.removeAll{o in [P(685.78,697.56),P(702.14,699.49),P(746.3,681.09),P(940.99,676.47)].contains{distance($0,o.p)<0.5}}
        }
        switch b.id {
        case 766648694:laceyDrive(w)
        case 766648899:walkerDrive(w)
        case 9600000015:clayFront(w)
        case 9640000543:slateFront(w)
        case 9640000544:carHouse(w,b.id,garageOne)
        case 9640000542:carHouse(w,b.id,garageTwo)
        case 9321913586:chinnorCottages(w)
        case 9000000749:cornerHouse(w)
        case 9800011011:break // The taller end, drawn with the rest.
        case 766652372:towerHouse(w)
        case 766731148:gabledHouse(w)
        case 766655149:workshop(w,b)
        case 766645119:porchTerrace(w,b.id,Row(P(1285.61,984.25),P(1300.98,970.54)))
        case 766645120:porchTerrace(w,b.id,Row(P(1270.99,999.16),P(1286.79,985.63)))
        case 766642632:bandetUnit(w,b)
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// A wall or fence that follows the ground in short lengths and stops the bicycle.
    static func run(_ w:World,_ line:[P],_ step:Double,_ kind:SurfaceKind,_ each:(Front,Double,Double,Double)->Void) {
        for (a,b) in zip(line,line.dropFirst()) where distance(a,b)>0.2 {
            w.barrier(a,b,0.12)
            let count=max(1,Int((distance(a,b)/step).rounded()))
            for i in 0..<count {
                let p=a+(b-a)*(Double(i)/Double(count)), q=a+(b-a)*(Double(i+1)/Double(count)), c=(p+q)/2
                let low=min(w.survey.height(p),w.survey.height(q))-w.survey.height(c), rise=max(w.survey.height(p),w.survey.height(q))-w.survey.height(c)
                w.parkMesh(c,q-p,material:kind) {f in each(f,distance(p,q),low-0.3,rise)}
                w.tile(c).offset=0
            }
        }
    }
    static func brickWall(_ w:World,_ line:[P],_ high:Double,_ tint:Int=red,cap:Int=0x8a4a38) {
        run(w,line,3,.stone) {f,l,low,rise in
            f.box(0,0,l+0.02,0.22,low,rise+high,tint);f.box(0,0,l+0.03,0.27,rise+high,rise+high+0.07,cap)
        }
    }
    static func boards(_ w:World,_ line:[P],_ high:Double=1.8,_ tint:Int=0x8a7257) {
        run(w,line,1.85,.wood) {f,l,low,rise in
            f.box(-l/2,0,0.1,0.1,low,rise+high+0.06,0x6d5a45)
            f.box(0,0,l-0.08,0.03,rise+0.04,rise+high,tint)
            for k in 0..<Int(l/0.15) {
                let x = -l/2+0.1+Double(k)*0.15
                for z in [-0.018,0.018] {f.box(x,z,0.012,0.012,rise+0.06,rise+high-0.05,0x6d5a45)}
            }
            f.box(0,0,l,0.06,rise+high,rise+high+0.04,0x6d5a45)
        }
    }
    static func postAndRail(_ w:World,_ line:[P]) {
        run(w,line,2.6,.wood) {f,l,low,rise in
            f.box(-l/2,0,0.11,0.11,low,rise+1.25,0x7d6248)
            for y in [0.38,0.72,1.06] {f.box(0,0.05,l,0.045,rise+y,rise+y+0.1,0x8a7257)}
        }
    }
    static func pave(_ w:World,_ q:[P],_ tint:Int,_ kind:SurfaceKind = .asphalt,_ lift:Double=0.085) {
        LocalStreets.pave(w,q,lift,tint,kind,market:false);Areas.cover(q)
    }
    static func rooflights(_ s:Shell,_ xs:[Double],_ d:Double,_ eave:Double,_ peak:Double,_ mid:Double) {
        for x in xs {ChinnorBridge.rooflight(s,x,d,eave,peak,mid)}
    }
    /// Tiles sloping off the wall over a door and a store beside it.
    static func leanTo(_ s:Shell,_ l:Double,_ r:Double,_ out:Double,_ tile:Int,_ wall:Int,_ paint:Int,left:Bool) {
        let f=s.f, low=2.25, high=3.35
        for x in [l,r] {
            let t=x==l ? -1.0:1.0
            s.face([f.pos(x,0,-0.5),f.pos(x,out,-0.5),f.pos(x,out,low),f.pos(x,0,high)],wall,v(s.u*t,0))
        }
        s.face([f.pos(l,out,-0.5),f.pos(r,out,-0.5),f.pos(r,out,low),f.pos(l,out,low)],wall,s.out)
        s.face([f.pos(l-0.15,out+0.2,low-0.08),f.pos(r+0.15,out+0.2,low-0.08),f.pos(r+0.15,0,high+0.05),f.pos(l-0.15,0,high+0.05)],tile,V(0,1,0))
        s.f.box((l+r)/2,out+0.19,r-l+0.3,0.04,low-0.2,low-0.06,0x3a2a25)
        let x=left ? l+0.75:r-0.75
        s.door(x,0.88,2.02,paint,white,glazed:1.2,light:false,z:out,room:.home)
    }

    // MARK: Walker Drive and Lacey Drive

    static let estate=Look(tile:slate,frame:white,sill:0x8a4a38,ridge:5.4,back:4.2)
    /// Four houses with their backs to a garden court. The end wall on Walker
    /// Drive is plain brick.
    static func laceyDrive(_ w:World) {
        let id=766648694, r=lacey, eave=4.75, peak=7.35, cuts=[0,6.46,12.92,19.38,25.84]
        let s=RooksLane.block(w,id,r,0,25.84,0,9.39,eave,peak,estate)
        for i in 0..<4 {
            let l=cuts[i], flip=i%2==1
            leanTo(s,l+(flip ? 0.3:3.4),l+(flip ? 3.1:6.2),1.5,slate,red,[0xe9e9e2,0x2a3440,0xe9e9e2,0x5b2d2c][i],left:!flip)
            RooksLane.fill(s,l,eave,estate,[.down(flip ? 4.8:1.7,1.5),.up(flip ? 1.7:4.8,0.55)])
            if i>0 {s.pipe(l,0,eave-0.4)}
        }
        rooflights(s,[1.8,4.4,8.4,10.9,14.8,17.4,21.2,23.8],2.4,eave,peak,5.4);s.done()
        RooksLane.rear(w,id,r,cuts,-9.39,4.2,estate)
    }
    /// Six houses that face south-east. Their gardens back on Walker Drive.
    static func walkerDrive(_ w:World) {
        let id=766648899, a=P(1230.62,954.9), r=Row(a,P(1256.83,932.8)), k=Look(tile:slate,sill:0x8a4a38)
        func house(_ flip:Bool,_ paint:Int,_ m:Double)->[RooksLane.Item] {
            flip ? [.up(1.5,1.2),.up(m-1.5,1.2),.down(m-1.7,1.5),.door(1.2,paint),.hood(0.3,2.2)]:[.up(1.5,1.2),.up(m-1.5,1.2),.down(1.7,1.5),.door(m-1.2,paint),.hood(m-2.2,m-0.3)]
        }
        RooksLane.terrace(w,id,r,[0,7.8],0,10.9,5.24,7.6,k,[house(false,0xe9e9e2,7.8)])
        let m=26.5/4
        RooksLane.terrace(w,id,r,(0...4).map{7.8+m*Double($0)},0,7.9,5.24,7.05,k,[house(true,0x2a3440,m),house(false,0xe9e9e2,m),house(true,0x5b2d2c,m),house(false,0xe9e9e2,m)])
        RooksLane.terrace(w,id,r,[34.3,41.3],1.9,9.8,5.24,7.4,k,[house(true,0xe9e9e2,7)])
        // Garden walls: along the road, and between one garden and the next.
        let z = -20.2
        brickWall(w,[r.at(4,z),r.at(38.5,z),r.at(43.5,z+3.4),r.at(43.5,-9)],1.85)
        for x in [7.8]+(1...4).map({7.8+m*Double($0)}) {boards(w,[r.at(x,-8.2),r.at(x,z+0.2)],1.7)}
        brickWall(w,[r.at(4,z),r.at(4,-11.2)],1.85)
    }

    // MARK: Charles Jones Road

    static func clayFront(_ w:World) {
        let s=RooksLane.block(w,9600000015,clayHouse,0,8.2,0,8.3,5.05,8.15,Look(wall:red,tile:clay,boards:white))
        let k=Look(tile:clay,boards:white)
        RooksLane.fill(s,0,5.05,k,[.up(1.6,1.2),.up(5.6,1.7),.down(5.6,2.2),.door(1.6,0x2a3440)]);canopy(s,0.5,2.9,clay);s.done()
        RooksLane.rear(w,9600000015,clayHouse,[0,8.2],-8.3,5.05,k)
    }
    /// Tiles sloping off the wall over a door, on two brackets.
    static func canopy(_ s:Shell,_ l:Double,_ r:Double,_ tile:Int) {
        let f=s.f, out=1.05
        s.face([f.pos(l,out,2.35),f.pos(r,out,2.35),f.pos(r,0,3.0),f.pos(l,0,3.0)],tile,V(0,1,0))
        f.box((l+r)/2,out-0.03,r-l,0.06,2.22,2.36,white);f.box((l+r)/2,out/2,r-l,out,2.27,2.31,white)
        for x in [l+0.1,r-0.1] {f.box(x,0.4,0.08,0.8,2.14,2.27,white);f.box(x,0.05,0.08,0.1,1.6,2.2,white)}
    }
    /// Cream render, slates, and a bay on both floors under its own gable.
    static func slateFront(_ w:World) {
        let cream=0xe6dac4, buff=0xc9b88f, k=Look(wall:cream,tile:slate,boards:white), s=RooksLane.block(w,9640000543,slateHouse,0,6.8,0,9.6,5.05,8.3,k)
        let l=3.3, r=6.2, out=0.75
        s.f.box((l+r)/2,out/2,r-l,out,-0.5,5.2,cream)
        s.gable(l,r,5.2,6.7,2.6,slate,cream,boards:white,z:out,over:0.18)
        for (lo,hi) in [(0.75,2.15),(3.35,4.65)] {s.casement((l+r)/2,2.2,lo,hi,3,1,1,white,z:out+0.02)}
        s.quoins(0,0.1,5.0,buff,1);s.quoins(6.8,0.1,5.0,buff,-1)
        RooksLane.fill(s,0,5.05,k,[.up(1.6,1.15),.door(1.6,0x3b4a55)]);canopy(s,0.4,2.9,slate);s.done()
        RooksLane.rear(w,9640000543,slateHouse,[0,6.8],-9.6,5.05,k)
    }
    static func carHouse(_ w:World,_ id:Int,_ r:Row) {
        let long=id==9640000544 ? 3.3:3.4, s=RooksLane.block(w,id,r,0,long,0,6.5,2.35,2.36,Look(tile:clay,boards:white))
        // The ridge runs back from the door.
        s.gable(0,long,2.35,3.75,6.5,clay,red,boards:white,over:0.12)
        s.face([s.at(0,6.5,2.35),s.at(long,6.5,2.35),s.at(long/2,6.5,3.75)],red,-s.out)
        s.f.box(long/2,0.03,2.5,0.06,-0.3,2.12,white);s.f.panel(long/2,0.065,2.36,-0.3,2.05,0x3a4046)
        for y in [0.5,1.0,1.5] {s.f.panel(long/2,0.07,2.36,y,y+0.03,0x2b3035)}
        s.done()
    }

    // MARK: Chinnor Road by Horseshoes Place

    /// A newer orange brick pair with its two doors side by side under small
    /// porches, and one more cottage. The end by the lane is blank.
    static func chinnorCottages(_ w:World) {
        let id=9321913586, r=cottages, k=Look(wall:0xb47054,tile:slate,sill:0xc9c1b2)
        RooksLane.terrace(w,id,r,[0,6.4,12.8],0,7.5,5.45,8.09,k,[
            [.up(1.7,1.15),.up(4.9,1.15),.down(2.0,1.5),.door(5.2,0x2f4a3a),.porch(5.2)],
            [.up(1.5,1.15),.up(4.7,1.15),.down(4.4,1.5),.door(1.2,0x5b2d2c),.porch(1.2)]])
        RooksLane.terrace(w,id,r,[12.8,20],-0.6,6.6,4.7,6.7,k,[[.up(1.6,1.1),.up(5.3,1.1),.down(1.7,1.4),.door(5.2,0x2a3440),.porch(5.2)]])
        for (x,d,hi) in [(6.4,3.7,9.2)] {
            let s=Shell(w,id,r.at(0,0),r.at(12.8,0));s.chimney(x,d,6.9,hi,2);s.done()
        }
        // Low clipped hedge between the doors.
        for (a,b) in [(0.2,4.3),(8.6,16.9),(19.0,20.6)] {hedge(w,r.at(a,2.3),r.at(b,2.3),1.05,0.3)}
    }
    /// The corner west of the lane: mixed brown and grey brick with red heads
    /// and a red band, white sashes and a black plinth. The survey gives a
    /// taller house by the lane and a lower range beside it.
    static func cornerHouse(_ w:World) {
        let id=9000000749, r=Row(P(561.17,526.72),P(573.02,536.9)), step=9.5, wide=15.62, redBrick=0x98533d
        let k=Look(wall:0x928678,tile:slate,sill:0xc9c1b2,boards:white)
        func opening(_ s:Shell,_ x:Double,_ lo:Double,_ hi:Double) {
            Priestend.sash(s,x,1.0,lo,hi,2,4);s.f.panel(x,0.012,1.26,hi+0.03,hi+0.27,redBrick)
        }
        let low=RooksLane.block(w,id,r,0,step,0,7.18,4.2,5.6,k);low.plinth(0.45,0x24262a)
        for x in [1.5,4.6,7.8] {opening(low,x,2.75,3.8)}
        for x in [1.5,7.8] {opening(low,x,0.85,2.1)}
        low.door(4.6,0.92,2.1,0x2a3440,white,light:false,room:.home);low.chimney(0.6,3.6,4.9,6.9,2);low.done()
        let s=RooksLane.block(w,id,r,step,wide,0,7.18,5.65,7.8,k)
        s.plinth(0.45,0x24262a);s.band(0,s.w,2.85,0.16,redBrick,out:0.02)
        for x in [1.2,s.w-1.2] {opening(s,x,0.9,2.3);opening(s,x,3.55,4.95)}
        s.door(s.w/2,0.92,2.1,0x2f4a3a,white,room:.home);s.chimney(s.w-0.6,3.6,6.8,9.1,2);s.done()
        RooksLane.rear(w,id,r,[0,step],-7.18,4.2,k);RooksLane.rear(w,id,r,[step,wide],-7.18,5.65,k)
    }
    static func hedge(_ w:World,_ a:P,_ b:P,_ high:Double,_ half:Double) {
        w.barrier(a,b,0.2)
        let s=Shell(w,0,a,b,rise:0)
        s.f.box(s.w/2,0,s.w,half*1.5,-0.2,high*0.86,0x35452a)
        for side in [-1.0,1.0] {
            s.leaves(stride(from:0.2,to:s.w,by:0.36).flatMap{x in [0.28,0.62,0.94].map{(x,side*half*0.75,high*$0)}},0.24,14,[0x4c6b35,0x5a7a3c,0x3f5a2c])
        }
        s.done()
    }

    // MARK: Essex Road

    /// Tower House: a stone-dressed villa with an eight-sided corner turret,
    /// and a long range behind it down Essex Road.
    static func towerHouse(_ w:World) {
        let id=766652372, wall=0xb97450, tile=0x554847, stone=0xe0d2b0, dark=0x3a2a25
        // The long range, in two heights.
        var k=Look(wall:wall,tile:tile,sill:stone,boards:dark);k.left=0
        let range=RooksLane.block(w,id,essex,0,12.2,0,7.4,6.2,9.0,k)
        for x in [1.6,4.6,7.6,10.4] {range.window(x,0.95,4.0,5.6,2,2,white,head:.trim,trim:stone)}
        range.casement(2.2,1.9,0.8,2.3,3,1,2,white);range.window(5.6,0.8,0.9,2.2,2,1,white,head:.trim,trim:stone)
        range.door(9.6,0.95,2.2,0x2a2c30,white,glazed:1.1,room:.home);range.done()
        var low=Look(wall:brown,tile:tile,boards:dark);low.back=4.6
        let end=RooksLane.block(w,id,essex,-7.2,0,0.8,5.2,4.3,7.6,low)
        end.dormer(4.4,1.7,0.9,4.9,6.0,roughcast,tile,2,1,rise:0.75,deep:2.2)
        end.door(2.1,0.9,2.1,white,white,glazed:1.2,light:false,room:.home);end.casement(5.2,1.1,1.0,2.1,2,1,1,white)
        end.done()
        // The front block, hipped at both ends.
        var h=Look(wall:wall,tile:tile,sill:stone,boards:dark);h.left=4.6;h.right=4.6
        let s=RooksLane.block(w,id,tower,0,11.2,0,10.8,6.94,10.6,h)
        s.band(0,s.w,3.72,0.1,0x7a4a3a,out:0.03);s.plinth(0.45,0x8f5a42)
        for x in [4.0,6.7,9.5] {
            s.window(x,1.15,4.25,6.25,2,2,white,head:.trim,trim:stone,sill:stone)
            s.f.box(x,0.05,0.12,0.09,4.25,6.25,stone);s.f.box(x,0.05,1.15,0.09,5.4,5.52,stone)
        }
        s.window(4.4,1.0,0.95,2.6,2,2,white,head:.trim,trim:stone,sill:stone)
        // Pointed stone arch round a deep porch.
        s.f.panel(6.9,0.02,1.15,-0.4,2.1,0x2a2523)
        s.face([s.f.pos(6.32,0.02,2.1),s.f.pos(7.48,0.02,2.1),s.f.pos(7.3,0.02,2.55),s.f.pos(6.9,0.02,2.85),s.f.pos(6.5,0.02,2.55)],0x2a2523,s.out)
        let arch=[P(6.2,-0.3),P(6.2,2.1),P(6.42,2.62),P(6.9,2.98),P(7.38,2.62),P(7.6,2.1),P(7.6,-0.3)]
        for (p,q) in zip(arch,arch.dropFirst()) {s.board(p,q,0.12,0.24,0.12,stone)}
        s.f.box(6.9,0.06,0.8,0.05,-0.2,2.0,0x4a3528)
        s.bay(9.5,2.1,0.75,0.75,2.55,white,3,2,cap:tile)
        rooflights(s,[4.3,6.6],2.4,6.94,10.6,5.4)
        RooksLane.end(w,id,tower,11.2,0,10.8,true) {e in
            for x in [3.0,7.6] {e.window(x,1.0,4.25,6.1,2,2,white,head:.trim,trim:stone,sill:stone)}
            e.window(5.2,1.0,0.95,2.6,2,2,white,head:.trim,trim:stone,sill:stone);e.band(0,e.w,3.72,0.1,0x7a4a3a,out:0.03)
        }
        s.m.offset=s.base
        // The turret.
        let c=s.f.point(1.0,-1.0), radius=1.75, base=7.0, top=9.75, tip=13.7
        func ring(_ i:Int,_ r:Double)->P {let t=(Double(i)+0.5)*Double.pi/4;return c+s.u*(cos(t)*r)+s.n*(sin(t)*r)}
        for i in 0..<8 {
            let a=ring(i,radius), b=ring(i+1,radius), o=normalize((a+b)/2-c)
            s.face([v(a,-0.7),v(b,-0.7),v(b,top),v(a,top)],wall,v(o,0))
            // A dark cornice, then tiles that sweep out at the foot.
            let e0=ring(i,radius+0.42), e1=ring(i+1,radius+0.42), m0=ring(i,radius*0.62), m1=ring(i+1,radius*0.62), up=V(o.x*0.5,1,o.y*0.5)
            s.face([v(a,top-0.35),v(b,top-0.35),v(e1,top),v(e0,top)],dark,V(o.x,-1,o.y))
            s.face([v(e0,top),v(e1,top),v(e1,top+0.14),v(e0,top+0.14)],dark,v(o,0))
            s.face([v(e0,top+0.14),v(e1,top+0.14),v(m1,top+1.35),v(m0,top+1.35)],0x704739,up)
            s.face([v(m0,top+1.35),v(m1,top+1.35),v(c,tip)],0x704739,up)
            // Openings on the sides that stand clear of the house.
            guard dot(o,s.n)>0.3 || dot(o,-s.u)>0.8 else {continue}
            let q=dot(b-a,P(-o.y,o.x)) < 0 ? (a,b):(b,a)
            let g=Front(s.m,(q.0+q.1)/2,q.1-q.0), f=dot(g.n,o)>0 ? g:Front(s.m,(q.0+q.1)/2,q.0-q.1)
            f.box(0,0.02,0.52,0.06,base+0.75,base+2.0,stone);f.panel(0,0.055,0.17,base+1.0,base+1.78,0x2a2f36)
            for (lo,hi) in [(4.2,6.2),(0.95,2.6)] {
                f.box(0,0.02,0.98,0.06,lo-0.12,hi+0.14,stone);f.panel(0,0.055,0.72,lo,hi,0x344451)
                f.box(0,0.06,0.06,0.03,lo,hi,white);f.box(0,0.06,0.72,0.03,(lo+hi)/2-0.03,(lo+hi)/2+0.03,white)
            }
        }
        s.f.rod(v(c,tip-0.15),v(c,tip+0.35),0.06,0x8a8f93,6)
        s.done()
        // Brick walls with buff-capped piers, and the hedge in the corner.
        let r=tower
        let line=[r.at(13.6,3.3),r.at(9.6,3.3),r.at(8.3,3.3),r.at(2.4,3.3),r.at(-2.3,2.3),r.at(-2.9,-2.6)]
        brickWall(w,[line[0],line[1]],0.75,wall);brickWall(w,Array(line[2...]),0.75,wall)
        brickWall(w,[essex.at(-1,2.9),essex.at(-7,3.0)],1.1,brown)
        for p in line {
            w.parkMesh(p,r.u) {f in f.box(0,0,0.42,0.42,-0.3,1.45,wall);f.box(0,0,0.56,0.56,1.45,1.6,0xc98f4e);f.box(0,0,0.4,0.4,1.6,1.72,0xc98f4e)}
            w.tile(p).offset=0
        }
        hedge(w,r.at(-1.4,1.7),r.at(2.6,2.6),1.9,0.6);hedge(w,r.at(9.9,2.6),r.at(13.2,2.6),1.8,0.5)
    }
    /// A dark roughcast house with red brick dressings and its gable to the
    /// road, behind a long white wall.
    static func gabledHouse(_ w:World) {
        let id=766731148, tile=clay, wall=0x8b8579, brick=0x98533d, wide=8.0
        let s=Shell(w,id,gabled.at(0,0),gabled.at(wide,0))
        s.walls(5.2,17.2,wall);s.gable(0,wide,5.2,8.79,17.3,tile,wall,boards:white,fancy:true,over:0.35)
        s.face([s.at(0,17.2,5.2),s.at(wide,17.2,5.2),s.at(wide/2,17.2,8.79)],wall,-s.out)
        s.plinth(0.6,brick)
        for y in [2.7,5.0] {s.band(0,wide,y,0.24,brick,out:0.03)}
        s.quoins(0,0.6,5.0,brick,1);s.quoins(wide,0.6,5.0,brick,-1)
        s.bay(2.7,2.6,0.8,0.75,2.45,white,3,1,cap:tile)
        s.casement(2.7,2.0,3.4,4.75,3,1,1,white);s.casement(6.1,1.2,3.4,4.75,2,1,1,white)
        s.door(6.2,0.95,2.3,0x5b2d2c,white,glazed:1.1,room:.home)
        s.face([s.f.pos(5.3,1.0,2.5),s.f.pos(7.1,1.0,2.5),s.f.pos(7.1,0,3.05),s.f.pos(5.3,0,3.05)],tile,V(0,1,0))
        s.f.box(6.2,0.5,1.7,1.0,2.4,2.5,white)
        s.chimney(1.0,6.5,6.0,9.4,2);s.chimney(wide-1.0,12,6.0,9.3,2);s.done()
        // Side windows towards the garden.
        RooksLane.end(w,id,gabled,0,0,17.2,false) {e in
            for x in [3.0,8.0,13.5] {e.casement(x,1.2,3.4,4.7,2,1,1,white)}
            for x in [4.4,11.5] {e.casement(x,1.5,0.9,2.1,3,1,1,white)}
        }
        let k=Look(wall:wall,tile:tile,boards:white)
        let g=RooksLane.block(w,id,gabled,wide,10.8,-1.2,3.1,2.5,3.9,k);g.casement(1.4,1.2,1.0,2.1,2,1,1,white);g.done()
        // The white garden wall follows the pavement to the corner house.
        let garden=[P(949.4,676.2),P(947.2,682.5),P(944.3,689.6),P(941.2,695.4)]
        run(w,garden,3,.stone) {f,l,low,rise in
            f.box(0,0,l+0.02,0.24,low,rise+1.55,roughcast);f.box(0,0,l+0.025,0.27,low,rise+0.22,0x3b3d40);f.box(0,0,l+0.03,0.32,rise+1.55,rise+1.63,0x8a4a38)
        }
    }

    // MARK: Newbarn Close

    static func workshop(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,0xe9e5d9,0x8a8d8c) {i,s,h in
            guard i==0 || i==3 else {return}
            s.f.box(s.w/2,0.1,s.w+0.1,0.2,h-0.45,h+0.08,0x2f6b5a)
            if i==3 {   // Towards the lane.
                IndustrialUnits.shutter(s,s.w*0.62,3.0,2.45,0x8a9095);IndustrialUnits.door(s,s.w*0.25,0x2f6b5a)
            } else {
                IndustrialUnits.row(s,1,s.w-1,3,1.6,1.0,2.1,3,0xe9eae8,skip:[1]);IndustrialUnits.door(s,s.w/2,0x2f6b5a)
            }
        }
    }

    // MARK: Bandet Way

    /// Brown brick, a blue fascia and a roller door towards the yard.
    static func bandetUnit(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,0xab7456,0xb3ada0) {i,s,h in
            let n=max(2,Int((s.w/4.6).rounded())), step=s.w/Double(n), yard=dot(s.n,P(-0.9,-0.43))>0.8
            for x in stride(from:step,to:s.w-0.5,by:step) {s.f.box(x,0.05,0.35,0.14,-0.4,h-0.5,0x985a43)}
            s.f.box(s.w/2,0.09,s.w+0.1,0.2,h-0.6,h+0.05,0x2f5f9a)
            if yard {
                for k in 0..<n {
                    let x=step*(Double(k)+0.5)
                    switch k {
                    case 1,4:IndustrialUnits.shutter(s,x,3.5,min(3.6,h-0.9),0x3b6ea5)
                    case 2:IndustrialUnits.door(s,x-0.9,0x2f5f9a);IndustrialUnits.glass(s,x+0.9,1.5,1.0,2.2,2,0xe9eae8)
                    default:IndustrialUnits.glass(s,x,2.6,1.0,2.2,3,0xe9eae8)
                    }
                }
            } else if s.w<16 {IndustrialUnits.row(s,1,s.w-1,2,2.2,1.0,2.2,3,0xe9eae8)}
        }
    }

    // MARK: Howland Road: works beyond the edge of the map data

    /// A plain shed or office whose front runs from a to b.
    static func hall(_ w:World,_ a:P,_ b:P,_ depth:Double,_ eave:Double,_ peak:Double,_ wall:Int,_ roof:Int,_ paint:(Shell)->Void) {
        let s=Shell(w,0,a,b,rise:0.05)
        s.walls(eave,depth,wall);s.roof(eave,peak,depth,roof,wall,over:0.1);paint(s);s.done()
        let q=[a,b,b+s.back*depth,a+s.back*depth]
        for (p,t) in zip(q,q.dropFirst()+q.prefix(1)) {w.barrier(p,t,0.15)}
        Areas.cover(q)
    }
    static func howland(_ w:World) {
        // Car park behind the lawn, read from the aerial view.
        pave(w,[P(1313.5,988.8),P(1351.5,962.5),P(1362,966),P(1362.5,979),P(1346,983),P(1323.5,995.5)],tar)
        pave(w,[P(1349,963),P(1355,949),P(1365,951.5),P(1364.5,968)],tar)
        let u=normalize(P(1351.5,966)-P(1318.5,984)), n=P(-u.y,u.x)
        for i in 0...12 {let p=P(1320.5,984.6)+u*(2.55*Double(i)) - n*2.4;pave(w,[p,p+u*0.1,p+u*0.1+n*4.4,p+n*4.4],0xddd8c9,.asphalt,0.092)}
        WenmanRoad.cars(w,P(1321.8,983.9),P(1321.8,983.9)+u*28,12,n,skip:[0,2,4,7,8,10,11])
        WenmanRoad.cars(w,P(1328.5,992.2),P(1328.5,992.2)+u*28,11,n,skip:[3,7])
        // White offices with dark blue bands of glass.
        let glassy:(Shell)->Void={s in
            s.f.box(s.w/2,0.05,s.w+0.1,0.14,6.5,7.6,0x27466f)
            let n=max(3,Int(s.w/3))
            for (lo,hi) in [(0.9,2.3),(4.2,5.7)] {
                s.f.box(s.w/2,0.03,s.w-0.8,0.08,lo-0.1,hi+0.1,0x27466f)
                for k in 0..<n {IndustrialUnits.glass(s,0.6+(s.w-1.2)*(Double(k)+0.5)/Double(n),(s.w-1.2)/Double(n)-0.12,lo,hi,2,0x27466f)}
            }
        }
        // The end towards the road, then the side towards the lawn.
        hall(w,P(1363.5,970.3),P(1363.5,985),23.5,7.4,8.2,0xe6e7e4,0xb8bdbe) {s in glassy(s)}
        let side=Shell(w,0,P(1363.6,985.02),P(1387,985.02),rise:0.05);glassy(side);side.done()
        // The large shed beyond has pale walls under deep blue sheeting.
        hall(w,P(1365.7,938.9),P(1365.7,963),55.5,9.2,11.2,0xc4c9cb,0xb8bdbe) {s in
            s.f.box(s.w/2,0.05,s.w+0.1,0.12,6.0,9.3,0x34567a);WenmanRoad.ribs(s,0,s.w,6.0,9.2,0x2b4869,1.0)
            IndustrialUnits.shutter(s,s.w*0.75,4.2,4.4,0x8a9095);IndustrialUnits.door(s,s.w*0.55,0x34567a)
        }
        let long=Shell(w,0,P(1365.7,963.02),P(1421,963.02),rise:0.05)
        long.f.box(long.w/2,0.05,long.w+0.1,0.12,6.0,9.3,0x34567a);WenmanRoad.ribs(long,0,long.w,0,9.2,0x9aa1a4,1.6);long.done()
        // Works by the entrance, behind blue palisades.
        hall(w,P(1322.5,1019),P(1322.5,1040),18.5,5.8,6.3,0x9da3a5,0x605f5e) {s in
            IndustrialUnits.row(s,0.8,s.w-0.8,6,1.9,3.5,4.7,3,0xe9eae8);IndustrialUnits.row(s,0.8,s.w-0.8,6,1.9,0.9,2.1,3,0xe9eae8,skip:[2])
            IndustrialUnits.door(s,s.w*0.42,0x27466f)
        }
        pave(w,[P(1294.3,1002.6),P(1304.4,992),P(1309.5,999.5),P(1343,1004),P(1343,1011),P(1299,1008.6)],tar)
        IndustrialUnits.palisade(w,P(1299.2,1010.6),P(1320.4,1013.2),blue,2.4);IndustrialUnits.palisade(w,P(1299.2,1010.6),P(1283.5,1025.5),blue,2.4)
        // The direction sign on the verge.
        let p=P(1309.2,992.6)
        for face in [P(0.75,-0.66),P(-0.75,0.66)] {
            IndustrialUnits.with(w,p,face) {f in
                for x in [-1.1,1.1] {f.rod(f.pos(x,-0.05,0),f.pos(x,-0.05,3.6),0.05,0x8d9194,8)}
                f.box(0,0,2.9,0.03,1.9,3.6,0xf5f4ef);f.panel(0,0.02,2.78,1.96,3.54,0x1f6b56)
                f.sign("Industrial Estate",2.2,0.26,0.03,3.1,0xf5f4ef);f.sign("Town Centre",1.7,0.26,0.03,2.45,0xf5f4ef)
            }
        }
        w.barrier(p-P(1,0),p+P(1,0),0.1)
        // A low dark rail along the verge before the homes across the road.
        run(w,[P(1301.8,977.5),P(1291.8,987.4),P(1284.6,993.6),P(1275.2,1002.0)],1.9,.metal) {f,l,low,rise in
            f.box(-l/2,0,0.07,0.07,low,rise+0.75,0x2b2f33)
            for y in [0.38,0.7] {f.box(0,0,l,0.05,rise+y,rise+y+0.06,0x2b2f33)}
        }
    }
    /// Three houses with brick porches under one steep slope of tiles.
    static func porchTerrace(_ w:World,_ id:Int,_ r:Row) {
        let k=Look(wall:0xb47054,tile:0x5a4a42,sill:0x8a4a38,boards:white), cuts=[0,6.9,13.8,20.7], eave=4.6, peak=6.8
        let s=RooksLane.block(w,id,r,0,20.7,0,7.4,eave,peak,k)
        for i in 0..<3 {
            let l=cuts[i], paint=[0xe9e9e2,0x2f7f86,0xe9e9e2][i]
            leanTo(s,l+0.5,l+2.5,1.35,0x5a4a42,0xb47054,paint,left:true)
            for x in [1.6,5.0] {s.casement(l+x,1.1,3.45,eave-0.1,2,1,1,white)}
            RooksLane.fill(s,l,eave,k,[.down(4.8,1.6)])
            if i>0 {s.pipe(l,0,eave-0.3)}
        }
        rooflights(s,[3.4,10.3,17.2],1.9,eave,peak,3.7);s.done()
        RooksLane.rear(w,id,r,cuts,-7.4,eave,k)
    }

    // MARK: Ground

    static func ground(_ w:World) {
        howland(w)
        let slab=ConcreteRoad.tint
        /// Corners read from the aerial view, in tenths of its 45 m half width.
        func plot(_ x:Double,_ z:Double)->([(Double,Double)],Int,SurfaceKind)->Void {
            {q,tint,kind in pave(w,q.map{P(x-45+$0.0*90/950,z-45+$0.1*90/950)},tint,kind)}
        }
        // Bandet Way: concrete from wall to wall.
        let b=plot(1161.6,1010.2)
        b([(560,290),(640,215),(700,300),(600,330),(545,425),(480,745),(395,475)],slab,.stone)
        b([(395,475),(480,745),(340,950),(200,905),(332,608)],slab,.stone)
        b([(250,405),(395,475),(332,608),(175,540)],slab,.stone)
        b([(480,745),(630,810),(590,880),(460,800),(410,950),(340,950)],slab,.stone)
        pave(w,[P(1135.2,1050.5),P(1144,1056),P(1141.5,1064),P(1135,1068),P(1111,1057.5),P(1114.5,1046.5)],slab,.stone)
        WenmanRoad.cars(w,P(1137.5,1016.2),P(1144.5,1019.4),4,P(0.4,-0.9),skip:[2]);WenmanRoad.cars(w,P(1153.0,1033.0),P(1150.0,1040.0),2,P(-0.43,0.9))
        pallets(w,P(1160.8,1016.8),P(1157.8,1022.6),3)
        // Lupton Road: yards reach the road on both sides.
        let a0=P(820.2,1013.2), a1=P(837.6,942.7), over=normalize(P(-(a1-a0).y,(a1-a0).x)), scale=90.0/950
        func l(_ q:[(Double,Double)],_ tint:Int,_ kind:SurfaceKind) {
            let p=q.map{P(787.7+$0.0*scale,917.6+$0.1*scale)}, middle=p.reduce(P.zero,+)/Double(p.count), side=dot(middle-a0,over)>0 ? over:-over
            // Up to the back of the pavement, and no further.
            pave(w,EastLanes.clip(p,side,dot(a0,side)+4.0),tint,kind)
        }
        l([(400,60),(555,60),(468,400),(372,392),(400,250)],slab,.stone)
        l([(0,322),(468,400),(450,478),(372,440)],slab,.stone);l([(0,322),(245,418),(190,690),(0,640)],slab,.stone)
        l([(568,262),(715,290),(692,395),(742,410),(730,515),(590,530),(506,500)],slab,.stone)
        l([(598,535),(700,585),(642,885),(500,900),(530,700)],tar,.asphalt)
        IndustrialUnits.palisade(w,P(842.0,943.5),P(839.7,953.0),steel);IndustrialUnits.palisade(w,P(838.4,958.2),P(836.0,968.0),steel)
        IndustrialUnits.palisade(w,P(822.4,960.8),P(829.2,962.9),steel);IndustrialUnits.palisade(w,P(787.9,948.4),P(807.6,953.0),blue)
        pallets(w,P(845.5,958.6),P(848.5,959.3),2)
        // Station Yard: tarmac to the hedge, with containers and pallets.
        pave(w,[P(660,687.5),P(673,688.6),P(741,703.4),P(778,711),P(780,722.4),P(680.9,701.9),P(665,697.3),P(661,693.5)],tar)
        let along=normalize(P(794.7,728.1)-P(680.4,704.5)), out=P(-along.y,along.x)
        for (p,tint,k) in [(P(685.6,693.6),0x9b3b30,0),(P(703.2,697.4),0x8a9095,1),(P(703.7,694.8),0x7b8187,2),(P(711.6,699.2),0x5c6266,3),(P(738.0,704.6),0x2f5f9a,4)] {
            container(w,p,along,k==3 ? 3.0:6.06,tint)
        }
        pallets(w,P(718.4,700.8),P(727,702.6),5);pallets(w,P(691.5,694.9),P(696.5,695.9),3)
        WenmanRoad.cars(w,P(676.5,695.6),P(681.0,696.5),2,out);WenmanRoad.cars(w,P(692.5,699.8),P(716.5,704.8),4,along,skip:[2])
        // Newbarn Close: a lane between boards and brick, then a small car park.
        let n=normalize(P(768.1,641.3)-P(751.3,692.3)), side=P(-n.y,n.x), foot=P(751.3,692.3)
        func lane(_ s:Double,_ d:Double)->P {foot+n*s+side*d}
        let right=dot(side,P(1,0))>0 ? 1.0:-1.0
        boards(w,[lane(13.5,-2.6*right),lane(44,-2.6*right)]);brickWall(w,[lane(13.8,2.4*right),lane(40,2.4*right)],1.7)
        pave(w,[P(734,678.6),P(752.6,682.6),P(749,697.8),P(730.6,694.2)],tar)
        for i in 0...5 {let p=P(733.4,688.9)+P(0.978,0.21)*(2.6*Double(i));pave(w,[p,p+P(0.1,0.02),p+P(-0.9,4.8),p+P(-1.0,4.78)],0xddd8c9,.asphalt,0.092)}
        WenmanRoad.cars(w,P(734.2,691.6),P(744.6,693.8),5,P(-0.21,0.978),skip:[1,3])
        // Horseshoes Place: boards on the town side, hedge and trees opposite.
        boards(w,[P(593.9,513.6),P(583.2,529.2)]);hedge(w,P(598.9,515.2),P(589.4,529.0),1.7,0.45)
        // Charles Jones Road: paved parking before both rows.
        pave(w,[P(1351.4,705.2),P(1356.9,704.3),P(1353.2,720.6),P(1348.2,720.8)],tar);pave(w,[P(1335.2,696.2),P(1341.9,697.8),P(1337.4,718.4),P(1330.4,717.4)],tar)
        WenmanRoad.cars(w,P(1354.1,707.2),P(1351.5,718.8),4,P(-0.98,-0.21),skip:[2])
        cotmore(w)
    }
    /// Stacked pallets, some with goods under wrap.
    static func pallets(_ w:World,_ a:P,_ b:P,_ count:Int) {
        for i in 0..<count {
            let p=a+(b-a)*(Double(i)/Double(max(1,count-1)))
            IndustrialUnits.with(w,p,b-a) {f in
                let layers=[6,1,9,1,4][i%5]
                for k in 0..<layers {
                    let y=Double(k)*0.144, shift=0.03*sin(Double(k*5+i))
                    for z in [-0.5,0,0.5] {f.box(shift,z,1.2,0.1,y,y+0.1,0x9b7148)}
                    for j in 0..<6 {f.box(shift-0.54+Double(j)*0.216,0,0.13,1.0,y+0.1,y+0.125,0xc0a071)}
                }
                if layers==1 {
                    let high=i%5==3 ? 0.95:1.35
                    f.box(0,0,1.1,0.92,0.13,high,[0xd9dcdb,0x8d6a4c][i%2]);for y in [0.4,0.75] {f.box(0,0,1.12,0.94,y,y+0.03,0x4b5257)}
                }
            }
            w.obstacles.append((p,0.75))
        }
    }
    static func container(_ w:World,_ p:P,_ u:P,_ long:Double,_ tint:Int) {
        IndustrialUnits.with(w,p,u) {f in
            f.box(0,0,long,2.4,0.05,2.62,tint)
            let dark=[tint>>16,tint>>8&255,tint&255].map{Int(Double($0)*0.72)}, shade=dark[0]<<16|dark[1]<<8|dark[2]
            for s in [-1.0,1.0] {
                for k in 0..<Int(long/0.3) {f.box(-long/2+0.2+Double(k)*0.3,s*1.2,0.12,0.05,0.2,2.5,shade)}
                for y in [0.05,2.5] {f.box(0,s*1.21,long+0.02,0.06,y,y+0.13,shade)}
                f.box(s*long/2,0,0.06,2.42,0.05,2.64,shade)
            }
        }
        IndustrialUnits.block(w,p-u*(long/2-0.6),p+u*(long/2-0.6),1.2)
    }
    /// A gravel track between rails, with its field gate standing open.
    static func cotmore(_ w:World) {
        let line=EastLanes.track, pts=LocalStreets.along(line,48), l=LocalStreets.shifted(pts,-2.0), r=LocalStreets.shifted(pts,2.0)
        for i in 0..<48 {
            pave(w,[l[i],l[i+1],r[i+1],r[i]],grit,.stone)
        }
        // Grass keeps to the middle of the track.
        let a=LocalStreets.shifted(pts,-0.22), b=LocalStreets.shifted(pts,0.22)
        for i in 6..<48 where i%5 != 0 {LocalStreets.pave(w,[a[i],a[i+1],b[i+1],b[i]],0.095,0x89935a,.grass,market:false)}
        func rail(_ d:Double,_ from:Int,_ to:Int) {
            let s=LocalStreets.shifted(pts,d);postAndRail(w,stride(from:from,through:to,by:3).map{s[$0]})
        }
        rail(-2.7,4,28);rail(2.7,4,22);rail(2.7,34,46)
        let post=l[4]+normalize(pts[5]-pts[4])*0.2, way=normalize(pts[7]-pts[4])
        w.parkMesh(post+way*1.75,way,material:.wood) {f in
            for x in [-1.75,1.75] {f.box(x,0.1,0.1,0.07,0.15,1.3,0x8a7257)}
            for y in [0.2,0.42,0.66,0.92,1.2] {f.box(0,0.1,3.5,0.045,y,y+0.09,0x9a8468)}
            f.board(-1.7,0.25,1.7,1.22,0.13,0x9a8468)
        }
        w.tile(post+way*1.75).offset=0
        for p in [l[4],r[4]] {w.parkMesh(p,way,material:.wood) {f in f.box(0,0,0.2,0.2,-0.3,1.5,0x7d6248)};w.tile(p).offset=0}
    }
}
private extension Front {
    /// A thin brace between two points of a gate.
    func board(_ x0:Double,_ y0:Double,_ x1:Double,_ y1:Double,_ z:Double,_ tint:Int) {rod(pos(x0,z,y0),pos(x1,z,y1),0.04,tint,4)}
}

/// Changes to the town plan. Streets.swift calls this before the ground is laid.
enum EastLanes {
    /// The middle of the track at Cotmore Field, from the aerial view.
    static let track=[P(1049.3,757.9),P(1056.4,760.2),P(1067,762.6),P(1079,764.4),P(1090,766.6),P(1099.6,769.6),P(1105.6,773),P(1112.8,778.9),P(1120.5,783),P(1127.4,786.1),P(1151.5,792.2)]
    static func fit(_ t:inout Town) {
        // A house that has made way for gardens, and a store that is no longer there.
        let gone=[766648459,766736394]
        let roads=t.roads.map {r->Road in
            guard r.name=="Cotmore Field" else {return r}
            return Road(name:r.name,points:track,width:3.5,grass:r.grass,fittedFootway:r.fittedFootway,pavedPath:r.pavedPath,parkWalk:r.parkWalk)
        }
        t=Town(boundary:t.boundary,rough:t.rough,industrial:t.industrial,closure:t.closure,greens:t.greens,churchyard:t.churchyard,streams:t.streams,
               buildings:t.buildings.filter{!gone.contains($0.id)},roads:roads,trees:t.trees,lots:t.lots,bays:t.bays,bayIDs:t.bayIDs,charging:t.charging)
    }

    /// The first corners of two distant roofs that stand where the Howland Road sheds are drawn.
    static let sheds=[P(1384.78,977.25),P(1329.38,1064.98)]
    static func near(_ p:P)->Bool {sheds.contains {length($0-p)<0.05}}

    // MARK: Kerbs, footways and tarmac that are not there

    /// Convex plots. The carriageway goes too where `road` is true.
    static let plots:[(road:Bool,ring:[P])]=[
        (true,[P(1056.5,754),P(1160,782),P(1160,806),P(1056.5,770)]),
        (false,[P(664,690.5),P(782,714),P(782,732.5),P(664,708)]),
        (false,[P(1158.6,1003.0),P(1170.2,1008.4),P(1146.5,1059),P(1134.8,1053.6)]),
        (false,[P(1146.5,1059),P(1142,1070),P(1108,1056),P(1113,1043.6)]),
    ]
    /// The part of a polygon where dot(p,n) is at least k.
    static func clip(_ q:[P],_ n:P,_ k:Double)->[P] {
        var out=[P]()
        for (a,b) in zip(q,q.dropFirst()+q.prefix(1)) {
            let x=dot(a,n)-k, y=dot(b,n)-k
            if x>=0 {out.append(a)}
            if x*y<0 {out.append(a+(b-a)*(x/(x-y)))}
        }
        return out
    }
    static func sides(_ ring:[P])->[(P,Double)] {
        let c=ring.reduce(P.zero,+)/Double(ring.count)
        return zip(ring,ring.dropFirst()+ring.prefix(1)).map {a,b in
            let d=normalize(b-a), n=P(-d.y,d.x), t=dot(c-a,n)>0 ? n:-n
            return (t,dot(a,t))
        }
    }
    static func outside(_ faces:[[P]],_ ring:[P])->[[P]] {
        let s=sides(ring), low=ring.reduce(ring[0],simd_min), high=ring.reduce(ring[0],simd_max)
        return faces.flatMap {f->[[P]] in
            let a=f.reduce(f[0],simd_min), b=f.reduce(f[0],simd_max)
            if b.x<low.x || b.y<low.y || a.x>high.x || a.y>high.y {return [f]}
            var left=f, kept=[[P]]()
            for (n,k) in s {
                let away=clip(left,-n,-k)
                if away.count>2 {for i in 2..<away.count {kept.append([away[0],away[i-1],away[i]])}}
                left=clip(left,n,k)
                if left.count<3 {break}
            }
            return kept.filter{abs(($0[1].x-$0[0].x)*($0[2].y-$0[0].y)-($0[1].y-$0[0].y)*($0[2].x-$0[0].x))>1e-5}
        }
    }
    static func gone(_ p:P)->Bool {plots.contains{sides($0.ring).allSatisfy{dot(p,$0.0)>=$0.1}}}
    static func open(_ s:Streets)->Streets {
        var road=s.road, walk=s.walk, walls=s.walls, kerbs=s.kerbs
        for p in plots {
            walk=outside(walk,p.ring);if p.road {road=outside(road,p.ring)}
            // Kerbs break where they enter a plot. Roads.swift skips the part inside.
            for i in walls.indices {
                var ring=[walls[i][0]], flags=[Bool]()
                for (k,(a,b)) in zip(walls[i],walls[i].dropFirst()).enumerated() {
                    let cuts=sides(p.ring).compactMap {n,c->Double? in
                        let x=dot(a,n)-c, y=dot(b,n)-c
                        guard x*y<0 else {return nil}
                        let t=x/(x-y), q=a+(b-a)*t
                        return sides(p.ring).allSatisfy{dot(q,$0.0) > $0.1-1e-6} ? t:nil
                    }.sorted()
                    for t in cuts {ring.append(a+(b-a)*t);flags.append(kerbs[i][k])}
                    ring.append(b);flags.append(kerbs[i][k])
                }
                walls[i]=ring;kerbs[i]=flags
            }
        }
        return Streets(park:s.park,paths:s.paths,passages:s.passages,refuges:s.refuges,road:road,drives:s.drives,walk:walk,walls:walls,paint:s.paint,bars:s.bars,kerbs:kerbs,minis:s.minis,miniSigns:s.miniSigns)
    }
}
