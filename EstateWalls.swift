import Foundation
import simd

/// Garage courts and blank end walls on the estates: Corbetts Way, Edge Hill,
/// Fleetwood Way, Meadow Way, Yeates Close, Goffe Close, Rupert Way, Brett
/// Close, Putman Close, Van Dieman's Road, Croft Close and Weavers Branch.
/// Openings and colours are read by eye from sale photographs, and the garages
/// and yards from the aerial view. See notes/EstateWalls.md.
enum EstateWalls {
    typealias Plot=YouensDrive.Plot
    typealias Row=RooksLane.Row
    typealias Look=RooksLane.Look
    static let white=0xeeeae0, panel=0xe8e6de, render=0xe8e5da, felt=0x5d6267, concrete=0x9b9589, tarmac=0x676969, black=0x26272a
    static let brown=0x947968, red=0xa65a3f, dark=0x9f4f37, flint=0x6b4c44, dressing=0xb06548, tiles=0x554847, slate=0x4e5056, warm=0x704739
    static let plum=0x3a2a25, boarding=0x2f2c2b, stain=0x452c28
    static let east=P(1,0), west=P(-1,0), south=P(0,1), north=P(0,-1)

    // MARK: Outlines

    /// Garages that the map lacks. The lidar gave most of them as plain stores.
    static let edgeRow=9800000901, edgePair=9800000902, edgeEast=9800000903, edgeDouble=9800000904, edgeEnd=9800000905
    static let fleetPair=9800000906, fleetSingle=9800000907, yeatesWest=9800000908, yeatesEast=9800000909
    static let rupertPair=9800000910, croftGarage=9800000911, fleetWest=9800000912, fleetMiddle=9800000913
    static let croft=Row(P(658.3,464.7),P(671.5,470.4))
    static func block(_ x0:Double,_ x1:Double,_ z0:Double,_ z1:Double)->[P] {[P(x0,z1),P(x0,z0),P(x1,z0),P(x1,z1)]}
    static let added:[(Int,[P])]=[
        (edgeRow,block(71.0,75.2,-785.8,-768.8)),(edgePair,block(70.0,75.2,-797.0,-790.9)),
        (edgeEast,block(83.1,87.3,-787.6,-778.7)),(edgeDouble,block(83.1,88.1,-773.7,-768.6)),(edgeEnd,block(87.0,92.0,-763.6,-758.6)),
        (fleetPair,block(144.1,149.3,-734.2,-728.6)),(fleetSingle,block(151.2,155.2,-741.0,-734.0)),
        (yeatesEast,yeatesMid.box(4.4,9.6,0,6.6)),(yeatesWest,yeatesSouth.box(5.4,10.4,0,5.0)),
        (fleetWest,block(125.3,130.6,-733.5,-728.2)),(fleetMiddle,block(134.7,139.9,-733.5,-728.2)),
        (rupertPair,[P(818.4,-330.4),P(829.6,-331.6),P(830.4,-324.2),P(819.2,-323.0)]),
        (croftGarage,croft.box(14.4,17.5,-6.6,-1.0)),
    ]
    /// Yards that hold no trees or shrubs.
    static let yards=[block(74.0,84.0,-797,-757),block(66,90,-769,-757),block(150.5,183.6,-731,-724),block(143,156,-734,-724)]
    static func fit(_ survey:inout Survey) {
        for (id,p) in added {survey.buildings.append(Building(id:id,name:"",points:p,height:2.4))}
        // Cars, hedges and forecourts that the lidar took for buildings.
        survey.buildings.removeAll{$0.id==9630006003}
        if let i=survey.buildings.firstIndex(where:{$0.id==9630024003}) {
            let b=survey.buildings[i];survey.buildings[i]=Building(id:b.id,name:b.name,points:[P(88.0,-419.6),P(87.8,-424.6),P(93.0,-424.9),P(93.2,-419.9)],height:b.height)
        }
        for i in survey.trees.indices.reversed() {
            let p=P(survey.trees[i].x,survey.trees[i].y)
            if added.contains(where:{inside(p,$0.1)}) || yards.contains(where:{inside(p,$0)}) {
                survey.trees.remove(at:i);survey.radii.remove(at:i);survey.crowns.remove(at:i)
            }
        }
    }
    static let rebuilt:Set<Int>=[503730818,503730817,734236349,734236350,734236351,734236497,734236498,734236499,734236218,
        9000000231,9000000178,9000000180,9000000181,9630000003,9630018003,9630024003,9316596709,9000000031,9701000017,9000000413,9000000416,9000000418,9324972591,
        804895525,804895325,804895324,804893523,804893524,860289818,860289819,9000000569,9307247193]
    /// The game's own planting, paths and porches belong to the old fronts.
    static func clear(_ fronts:inout [Int:Home]) {
        for id in rebuilt {
            guard let h=fronts[id] else {continue}
            fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
        }
    }

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case 503730818:corbettsCorner(w)
        case 503730817:corbettsFifty(w)
        case 734236349,734236350,734236351:sawtooth(w,b,east)
        case 734236497,734236498,734236499:sawtooth(w,b,north)
        case 734236218:fleetwoodRow(w,b)
        case fleetWest,fleetMiddle:break   // Drawn with the row behind them.
        case edgeRow:lockups(w,b,east,[panel,panel,0x6a8495,panel,panel,0x2f4f7d])
        case edgePair:lockups(w,b,east,[panel,panel])
        case edgeEast:lockups(w,b,west,[panel,0x6a8495,panel])
        case edgeDouble:lockups(w,b,west,[panel,panel])
        case edgeEnd:lockups(w,b,west,[0x2f4f7d,panel])
        case fleetPair:lockups(w,b,south,[0x9fb59a,panel],fascia:true)
        case fleetSingle:lockups(w,b,south,[panel],fascia:true)
        case 860289818:lockups(w,b,P(0.88,0.47),[panel,panel,panel,panel,panel])
        case 860289819:lockups(w,b,P(-0.88,-0.47),[panel,panel,panel,panel])
        case 9000000231:bungalow(w,b.id,P(55.5,-328.1),P(63.8,-314.2),7.1,true)
        case 9000000178:bungalow(w,b.id,P(68.0,-325.9),P(75.9,-312.9),8.3,false)
        case 9000000180:bungalow(w,b.id,P(82.5,-323.0),P(89.0,-312.1),8.1,true)
        case 9000000181:bungalow(w,b.id,P(93.7,-324.6),P(101.8,-311.2),8.4,false)
        case 9630000003:yeatesNorth(w)
        case 9630018003:yeatesEight(w)
        case 9630024003:pitched(w,b.id,P(87.95,-419.7),P(93.15,-420.0),5,[panel,panel],wall:red,tile:warm)
        case 9316596709:yeatesBrick(w,b.id,yeatesSouth,10.3,6.8,[1.5,5.2,8.7],door:3.6)
        case 9701000017:yeatesBrick(w,b.id,yeatesMid,8.65,6.55,[1.5,5.6],door:3.2)
        case yeatesEast:yeatesGarage(w,b.id,yeatesMid,4.4,9.6,6.6,[(1.75,2.3),(4.7,2.3)],0xd9d0b4)
        case yeatesWest:yeatesGarage(w,b.id,yeatesSouth,5.4,10.4,5.0,[(2.55,4.3)],0x39503f)
        case 9000000031:yeatesBoarded(w)
        case 9000000413:goffe(w,b.id,P(876.7,13.1),P(882.8,27.0))
        case 9000000416:goffe(w,b.id,P(887.7,27.4),P(893.4,40.2))
        case 9000000418:goffe(w,b.id,P(903.4,35.8),P(897.7,54.0),deep:8.4,red:brown)
        case 9324972591:pitched(w,b.id,P(894.7,42.8),P(894.6,48.0),4.8,[0x33473a],wall:brown,tile:warm,gable:true,wide:4.3)
        case rupertPair:rupertGarages(w)
        case 804895525:brettTwo(w)
        case 804895325:putmanTwo(w)
        case 804895324:pyramid(w,b.id,P(1248.4,114.1),P(1254.3,112.2),6.5)
        case 804893523:putmanOne(w)
        case 804893524:pitched(w,b.id,P(1235.1,128.8),P(1233.2,137.4),6.6,[0x5b6268,0x5b6268],wall:red,tile:tiles,shift:-1.5,hip:3.0)
        case 9000000569:croftPair(w)
        case croftGarage:
            let s=RooksLane.block(w,b.id,croft,14.4,17.5,-1.0,5.6,2.4,3.7,Look(wall:0x99553c,boards:white));garage(s,s.w/2,2.3,panel);s.done()
        case 9307247193:weaversCorner(w)
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// Walls and roof of one house, then a view of each side: 0 the wall it is
    /// set out from, 1 its right end, 2 the back and 3 its left end.
    final class House {
        let w:World, id:Int, corners:[P], level:Double, look:Look, eave:Double, peak:Double
        init(_ w:World,_ id:Int,_ a:P,_ b:P,_ depth:Double,_ eave:Double,_ peak:Double,_ look:Look) {
            let r=Row(a,b), s=RooksLane.block(w,id,r,0,distance(a,b),0,depth,eave,peak,look)
            level=s.m.offset;s.done()
            self.w=w;self.id=id;self.look=look;self.eave=eave;self.peak=peak
            corners=[a,b,b-r.n*depth,a-r.n*depth]
        }
        func side(_ k:Int,_ paint:(Shell)->Void) {
            let s=Shell(w,id,corners[k],corners[(k+1)%4]);s.m.offset=level
            paint(s);s.done()
        }
    }
    static func light(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ k:Look,z:Double=0.02) {
        // A frame needs clear wall at both sides.
        if x-width/2>0.1 && x+width/2<s.w-0.1 {RooksLane.casement(s,x,width,low,high,k,z:z)}
    }
    static func garage(_ s:Shell,_ x:Double,_ width:Double,_ tint:Int,z:Double=0,head:Double=2.06) {
        s.f.box(x,z+0.03,width+0.16,0.08,-0.4,head+0.08,white)
        s.f.panel(x,z+0.085,width,0.02,head,tint)
        for i in 1..<6 {let y=0.02+(head-0.02)*Double(i)/6;s.f.box(x,z+0.09,width-0.04,0.012,y-0.012,y+0.012,s.shade(tint,0.82))}
        s.f.box(x,z+0.1,0.16,0.03,0.95,1.0,0x2b2a28)
    }
    /// Weatherboards across one wall and, where it has one, up its gable.
    static func clad(_ s:Shell,_ low:Double,_ eave:Double,_ peak:Double?,_ tint:Int,_ line:Int,z:Double=0.012) {
        Terraces.boards(s,0.02,s.w-0.02,low,eave,tint,line,0.19,z:z)
        guard let peak else {return}
        for y in stride(from:eave+0.19,to:peak-0.2,by:0.19) {
            let half=(1-(y-eave)/(peak-eave))*s.w/2;s.f.panel(s.w/2,z+0.003,half*2,y-0.014,y,line)
        }
    }
    /// Flat-roofed garages under a white fascia, with a door for each paint.
    static func lockups(_ w:World,_ b:Building,_ face:P,_ paints:[Int],fascia:Bool=false,wall:Int=brown) {
        let p=Plot(w,b,face,paving:false), s=p.shell(0,p.width,0), high=fascia ? 2.72:2.4, step=s.w/Double(paints.count)
        s.walls(high,p.depth,wall)
        s.f.box(s.w/2,-p.depth/2+0.02,s.w+0.2,p.depth+0.2,high-0.16,high,white)
        s.f.box(s.w/2,-p.depth/2+0.02,s.w+0.26,p.depth+0.26,high,high+0.05,felt)
        for (i,tint) in paints.enumerated() {
            let x=step*(Double(i)+0.5), wide=min(2.3,step-0.34)
            if fascia {Terraces.boards(s,x-wide/2-0.08,x+wide/2+0.08,2.1,high-0.12,panel,0xb9b6ac,0.13,z:0.05)}
            garage(s,x,wide,tint)
        }
        s.done()
    }
    /// A brick garage with a tiled roof. Its doors stand under the eave, or in
    /// the end wall where `gable` is set.
    static func pitched(_ w:World,_ id:Int,_ a:P,_ b:P,_ depth:Double,_ paints:[Int],wall:Int,tile:Int,gable:Bool=false,shift:Double=0,hip:Double=0,wide:Double?=nil) {
        let r=Row(a,b), long=distance(a,b)
        let h:House
        if gable {h=House(w,id,a-r.n*depth,a,long,2.35,2.35+min(1.9,long*0.34),Look(wall:wall,tile:tile))}
        else {h=House(w,id,a,b,depth,2.35,2.35+min(1.9,depth*0.3),Look(wall:wall,tile:tile,left:hip))}
        h.side(gable ? 1:0) {s in
            let n=Double(paints.count), step=min(2.75,s.w/n)
            for (i,tint) in paints.enumerated() {garage(s,s.w/2+shift+step*(Double(i)-(n-1)/2),wide ?? min(2.3,step-0.32),tint)}
        }
    }
    /// A garden wall with a brick coping. Nobody rides through it.
    static func wall(_ w:World,_ line:[P],_ high:Double,_ tint:Int,_ cap:Int) {
        WenmanRoad.wall(w,line,high,tint,cap)
        for (a,b) in zip(line,line.dropFirst()) {w.barrier(a,b,0.12)}
    }
    static func fence(_ w:World,_ line:[P],_ high:Double) {
        for (a,b) in zip(line,line.dropFirst()) {
            let n=max(1,Int((distance(a,b)/1.8).rounded()))
            for i in 0..<n {
                let p=a+(b-a)*Double(i)/Double(n), q=a+(b-a)*Double(i+1)/Double(n), m=w.tile((p+q)/2), l=distance(p,q)
                m.offset=min(w.survey.height(p),w.survey.height(q))
                let f=Front(m,(p+q)/2,q-p);f.box(0,0,l,0.03,0.12,high,0x7d6248);f.box(0,0,l,0.05,-0.1,0.12,0x8f8b82);f.box(-l/2,0,0.1,0.1,-0.2,high+0.06,0x6d5a45)
                for k in 1..<12 {f.box(-l/2+l*Double(k)/12,0,0.012,0.045,0.12,high-0.02,0x5f4b38)}
                m.offset=0
            }
            w.barrier(a,b,0.08)
        }
    }

    // MARK: Corbetts Way

    /// No. 49 on the corner: windows either side of a door under a gabled hood
    /// on the lane, and two pairs of windows in the end wall by the road.
    static func corbettsCorner(_ w:World) {
        let k=Look(wall:dark,tile:tiles,frame:white,sill:0xc9c4b4,boards:white)
        let h=House(w,503730818,P(-103.2,558.4),P(-94.4,561.7),6.75,5.1,8.0,k)
        h.side(0) {s in
            let c=s.w/2
            for x in [1.75,s.w-1.75] {arched(s,x,1.2,3.62,4.72);arched(s,x,1.35,0.92,2.1)}
            arched(s,c,0.7,3.62,4.72)
            s.door(c,0.95,2.08,0x232427,white,glazed:1.3,light:false,room:.home)
            timberHood(s,c,tiles);s.chimney(0.5,2.6,7.4,8.9,1,width:0.6,brick:dark)
            s.f.box(s.w/2,0.03,s.w,0.08,4.92,5.02,0x7f3f2d)
        }
        h.side(1) {s in for x in [s.w*0.3,s.w*0.7] {arched(s,x,0.72,3.55,4.7);arched(s,x,0.78,0.92,2.1)}}
        h.side(2) {s in arched(s,2.2,1.1,3.62,4.72);arched(s,s.w-2.2,1.1,3.62,4.72);s.window(s.w/2,1.7,0.06,2.1,2,1,white)}
        h.side(3) {s in arched(s,s.w/2,0.6,3.62,4.72)}
    }
    /// A white casement with a brick arch and a stone sill.
    static func arched(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ trim:Int=0xb06548) {
        s.window(x,width,low,high,width>0.6 ? 2:1,2,white,head:.arch,trim:trim,sill:0xc9c4b4)
    }
    /// A small tiled gable on white timbers.
    static func timberHood(_ s:Shell,_ x:Double,_ tile:Int,width:Double=1.7,reach d:Double=0.95,posts:Bool=false) {
        let l=x-width/2, r=x+width/2, f=s.f
        for (p,q) in [(l,x),(r,x)] {
            s.face([f.pos(p-(p<x ? 0.1:-0.1),d+0.08,2.24),f.pos(q,d+0.08,3.1),f.pos(q,0,3.1),f.pos(p-(p<x ? 0.1:-0.1),0,2.24)],tile,V(0,1,0))
            s.board(P(p,2.26),P(q,3.08),d+0.09,0.13,0.05,white,below:true)
            f.box(p,d/2,0.09,d,2.16,2.26,white)
            if posts {f.box(p,d-0.06,0.1,0.1,0.5,2.2,white);f.box(p,d-0.1,0.34,0.34,-0.5,0.55,dressing)}
            else {f.rod(f.pos(p,0.03,1.55),f.pos(p,d-0.1,2.18),0.045,white,4)}
        }
        f.box(x,d+0.05,width,0.06,2.2,2.3,white);f.box(x,d+0.05,0.07,0.05,2.3,2.98,white)
        s.board(P(x-0.05,2.3),P(x-width*0.27,2.66),d+0.07,0.06,0.04,white);s.board(P(x+0.05,2.3),P(x+width*0.27,2.66),d+0.07,0.06,0.04,white)
    }
    /// No. 50, with a bay beside the door and a dormer over it.
    static func corbettsFifty(_ w:World) {
        let k=Look(wall:dark,tile:tiles,frame:white,sill:0xc9c4b4,boards:white)
        let h=House(w,503730817,P(-91.6,552.8),P(-88.9,546.7),8.2,5.1,8.6,k)
        h.side(0) {s in
            let d=1.35, c=s.w-2.1
            s.door(d,0.92,2.08,0x232427,white,glazed:1.3,light:false,room:.home);timberHood(s,d,tiles,width:1.5)
            arched(s,d,0.65,3.6,4.65);arched(s,c,1.25,3.55,4.65)
            s.bay(c,2.3,0.5,0.9,2.1,white,3,2,cap:tiles,skirt:0.25,cant:0.0)
            s.f.box(c,0.25,2.3,0.5,-0.6,0.66,dark)
            s.dormer(c,1.5,0.9,5.75,6.85,0x7d8a92,tiles,2,2,rise:0.85,deep:2.6,boards:white)
            s.chimney(s.w-0.4,4.1,7.6,9.7,1,width:0.6,brick:dark)
            s.f.box(s.w/2,0.03,s.w,0.08,4.92,5.02,0x7f3f2d)
        }
        h.side(2) {s in arched(s,1.6,1.1,3.6,4.7);arched(s,s.w-1.6,1.1,3.6,4.7);s.window(s.w/2,1.7,0.06,2.1,2,1,white)}
    }

    // MARK: Edge Hill and Fleetwood Way

    /// Brown brick houses of about 1970, two to an outline. Each roof climbs
    /// across the house to a peak, then drops past white boards to the next.
    static func sawtooth(_ w:World,_ b:Building,_ face:P) {
        let p=Plot(w,b,face,paving:false), step=p.width/2, deep=p.depth, up=V(0,1,0), low=5.05, top=6.55, drop=5.95, over=0.16
        p.wall=brown
        let s=p.shell(0,p.width,0), f=s.f
        s.walls(low,deep,brown)
        for i in 0..<2 {
            let l=step*Double(i), r=l+step, k=l+step*0.64
            for (d,out) in [(0.0,s.out),(deep,-s.out)] {
                s.face([s.at(l,d,low),s.at(k,d,low),s.at(k,d,top)],brown,out)
                s.face([s.at(k,d,low),s.at(r,d,low),s.at(k,d,drop)],brown,out)
            }
            s.face([s.at(l,-over,low),s.at(k,-over,top),s.at(k,deep+over,top),s.at(l,deep+over,low)],tiles,up)
            s.face([s.at(k,-over,drop),s.at(r,-over,low),s.at(r,deep+over,low),s.at(k,deep+over,drop)],tiles,up)
            s.face([s.at(k,-over,drop),s.at(k,deep+over,drop),s.at(k,deep+over,top),s.at(k,-over,top)],white,v(s.u,0))
            for (a,c) in [(P(l,low),P(k,top)),(P(k,drop),P(r,low))] {s.board(P(a.x,a.y),P(c.x,c.y),over,0.12,0.04,0x4a4846,below:true)}
            // White boards beside the peak, over a narrow window.
            let m=k+0.42;f.panel(m,0.012,0.8,4.5,5.35,white)
            Terraces.casement(s,l+step*0.33,1.95,3.35,4.45,3);s.window(m,0.62,3.35,4.45,1,1,white)
            Terraces.casement(s,l+step*0.3,1.95,0.75,2.1,2);f.panel(l+step*0.3,0.02,1.95,0.15,0.75,panel)
            // The door stands beside a brick store under one flat roof.
            s.door(l+step*0.64,0.88,2.05,[0x5b3a2a,panel,0x24386b][(b.id+i)%3],white,glazed:0.6,light:false,room:.home)
            f.box(l+step*0.88,0.55,step*0.22,1.1,-0.6,2.3,brown)
            f.box(l+step*0.76,0.58,step*0.5,1.24,2.3,2.46,white);f.box(l+step*0.76,0.58,step*0.52,1.3,2.46,2.5,felt)
            s.pipe(r-0.08,0,low-0.3,white)
        }
        s.done()
        Terraces.back(p,0,p.width,-deep,low,2)
    }
    /// Nos 14 to 22: five houses under a shallow roof. Their flat-roofed
    /// garages stand forward in pairs, with lawns between the pairs.
    static func fleetwoodRow(_ w:World,_ b:Building) {
        let p=Plot(w,b,south,paving:false), step=p.width/5, eave=5.04;p.wall=brown;p.tile=tiles
        let s=p.block(0,p.width,0,-p.depth,eave,6.7,verge:0.04)
        for i in 0..<5 {
            // From the west: Nos 22, 20, 18, 16 and 14. Garages meet at every other party wall.
            let l=step*Double(i), turned=i%2==1
            func at(_ t:Double)->Double {turned ? l+step-t:l+t}
            Terraces.casement(s,at(1.2),1.45,3.45,4.5,2);s.window(at(3.35),1.1,3.95,4.4,1,1,white)
            for x in [0.45,1.05] {s.window(at(x),0.38,1.35,2.0,1,1,white)}
            s.door(at(1.85),0.88,2.08,[0x2f4a3a,0x8a4a2a,panel,panel,0x6f8a68][i],white,glazed:1.1,light:false,room:.home)
            if i>0 {s.pipe(l,0,eave-0.35,white)}
        }
        s.done();Terraces.back(p,0,p.width,-p.depth,eave,5)
        p.end(0,0,-p.depth,false,eave);p.end(p.width,0,-p.depth,true,eave)
        for (l,r,paints) in [(step-2.6,step+2.6,[panel,panel]),(step*3-2.6,step*3+2.6,[0xb3202a,panel])] {
            let g=p.shell(l,r,5.5), f=g.f
            g.walls(2.72,5.5,brown)
            f.box(g.w/2,-2.75,g.w+0.2,5.6,2.56,2.72,white);f.box(g.w/2,-2.75,g.w+0.26,5.66,2.72,2.77,felt)
            for (x,tint) in zip([1.33,3.87],paints) {Terraces.boards(g,x-1.2,x+1.2,2.1,2.6,panel,0xb9b6ac,0.13,z:0.05);garage(g,x,2.24,tint)}
            g.done()
            for (x,right) in [(l,false),(r,true)] {
                let e=right ? Shell(w,b.id,p.at(x,5.5),p.at(x,0)):Shell(w,b.id,p.at(x,0),p.at(x,5.5));e.m.offset=p.datum
                e.window(right ? 4.6:0.9,0.5,1.3,2.05,1,1,white);e.done()
            }
        }
    }

    // MARK: Meadow Way

    /// White-fronted bungalows, end on to the road, under grey tile-hung gables.
    static func bungalow(_ w:World,_ id:Int,_ a:P,_ b:P,_ depth:Double,_ door:Bool) {
        let k=Look(wall:red,tile:tiles,frame:white,sill:white,boards:white), eave=2.5, peak=2.5+depth*0.33
        let h=House(w,id,a,b,depth,eave,peak,k)
        h.side(0) {s in
            let r=s.w
            s.door(r-6.6,0.9,2.06,door ? white:0x24386b,white,glazed:0.7,light:false,room:.home)
            s.f.panel(r-4.65,0.016,2.7,0.05,eave-0.1,panel);Terraces.casement(s,r-1.95,1.9,0.8,2.2,2)
            s.f.panel(r-1.95,0.016,1.9,0.05,0.8,panel)
            Terraces.casement(s,2.2,1.2,1.05,2.1,2);s.window(4.6,0.6,1.35,2.1,1,1,white)
            s.chimney(r-4.2,depth/2,peak-0.3,peak+0.95,1,width:0.7,brick:red)
        }
        h.side(1) {s in
            Terraces.casement(s,s.w/2,3.0,0.85,2.25,3);s.f.panel(s.w/2,0.016,3.0,0.05,0.85,panel)
            // Hung tiles fill the gable above the window.
            s.face([s.at(0,-0.03,2.42),s.at(s.w,-0.03,2.42),s.at(s.w,-0.03,eave),s.at(s.w/2,-0.03,peak-0.02),s.at(0,-0.03,eave)],0x7d8076,s.out)
            for y in stride(from:2.6,to:peak-0.2,by:0.2) {let half=y<eave ? s.w/2:(1-(y-eave)/(peak-eave))*s.w/2;s.f.panel(s.w/2,0.035,half*2,y-0.012,y,0x666960)}
        }
        h.side(2) {s in for t in [0.2,0.5,0.8] {Terraces.casement(s,s.w*t,1.3,1.0,2.1,2)}}
        h.side(3) {s in Terraces.casement(s,s.w*0.3,1.3,1.0,2.1,2);s.door(s.w*0.7,0.86,2.05,panel,white,glazed:1.0,light:false,room:.home)}
    }

    // MARK: Yeates Close

    /// The boarded house stands across the end of the lane, facing it.
    static let yeatesSouth=Row(P(62.7,-400.5),P(53.4,-396.1))
    /// Nos 16 and 14: long roofs that come down low, with a pair of white
    /// garage doors in a tiled wing before each house.
    static func yeatesNorth(_ w:World) {
        let k=Look(wall:red,tile:tiles,frame:plum,ridge:4.6,back:4.6)
        for (a,b,turned) in [(P(37.9,-428.3),P(47.8,-428.8),false),(P(47.8,-429.0),P(57.8,-429.5),false)] {
            let h=House(w,9630000003,a,b,8.2,3.0,6.9,k)
            h.side(0) {s in
                light(s,2.0,1.0,1.1,2.1,k);s.door(3.3,0.9,2.05,0x232427,plum,glazed:1.2,light:false,room:.home)
                light(s,0.8,0.7,1.1,2.1,k)
            }
            h.side(2) {s in for x in [2.0,5.0,8.0] {light(s,x,1.4,3.0,4.1,k);light(s,x,1.6,0.9,2.1,k)}}
            // The garage wing.
            let r=Row(a,b), l=turned ? 0.0:4.3
            let g=RooksLane.block(w,9630000003,r,l,l+5.6,4.4,4.8,2.35,4.3,Look(wall:red,tile:tiles))
            s2(g);g.done()
        }
        func s2(_ g:Shell) {
            garage(g,1.5,2.25,panel);garage(g,4.1,2.25,panel)
            // One pair of doors is boarded and hung from the sides.
            for i in 0..<9 {g.f.box(0.45+0.262*Double(i),0.095,0.014,0.012,0.04,2.04,0xb9b6ac)};g.f.box(1.5,0.1,0.03,0.014,0.03,2.05,0x77746f)
        }
    }
    static func yeatesEight(_ w:World) {
        let k=Look(wall:red,tile:tiles,frame:plum), h=House(w,9630018003,P(83.1,-424.5),P(93.1,-424.9),5.6,4.9,7.3,k)
        h.side(0) {s in
            for x in [1.7,5.0,8.3] {light(s,x,x==5 ? 0.8:1.5,3.5,4.6,k)}
            light(s,1.7,1.7,0.9,2.1,k);s.door(3.6,0.9,2.06,0x5b2d2c,plum,glazed:1.2,light:false,room:.home);RooksLane.hood(s,2.9,4.6,k,reach:0.9)
        }
        h.side(2) {s in for x in [1.8,5.0,8.2] {light(s,x,1.4,3.5,4.6,k);light(s,x,1.6,0.9,2.1,k)}}
        h.side(1) {s in light(s,s.w/2,0.6,3.6,4.6,k)};h.side(3) {s in light(s,s.w/2,0.6,3.6,4.6,k)}
    }
    static let yeatesMid=Row(P(75.51,-402.37),P(68.02,-398.04))
    /// Brick on both floors, with a dark boarded panel beside each upper window.
    static func yeatesBrick(_ w:World,_ id:Int,_ r:Row,_ wide:Double,_ deep:Double,_ bays:[Double],door:Double) {
        let k=Look(wall:red,tile:tiles,frame:plum,sill:plum), line=0x2e1c19
        let h=House(w,id,r.at(0,0),r.at(wide,0),deep,5.0,7.6,k)
        h.side(0) {s in
            for x in bays {
                Terraces.boards(s,x+0.6,min(x+1.2,s.w-0.1),3.45,4.65,stain,line,0.19,z:0.02);light(s,x,1.2,3.5,4.6,k)
            }
            light(s,bays[0],1.4,0.95,2.1,k)
            s.door(door,0.95,2.08,0x5b2d2c,plum,glazed:1.1,light:false,room:.home);RooksLane.hood(s,door-0.8,door+0.75,k,reach:0.8)
        }
        h.side(2) {s in for x in [1.8,s.w-1.8] {light(s,x,1.5,3.5,4.6,k);light(s,x,1.7,0.95,2.1,k)}}
        for i in [1,3] {h.side(i) {s in light(s,s.w/2,0.7,3.5,4.6,k)}}
    }
    /// The next house east is boarded in dark stain upstairs.
    static func yeatesBoarded(_ w:World) {
        let k=Look(wall:red,upper:stain,split:2.55,tile:tiles,frame:plum,sill:plum)
        let h=House(w,9000000031,P(90.58,-402.35),P(79.44,-397.21),6.7,5.0,7.6,k), line=0x2e1c19
        h.side(0) {s in
            clad(s,2.55,4.9,nil,stain,line)
            for x in [1.8,6.1,10.4] {light(s,x,x==6.1 ? 1.0:1.6,3.5,4.6,k,z:0.04)}
            light(s,1.8,1.6,0.95,2.1,k);light(s,10.2,1.6,0.95,2.1,k)
            s.door(6.1,0.95,2.08,0x5b2d2c,plum,glazed:1.1,light:false,room:.home);RooksLane.hood(s,5.2,7.0,k,reach:1.0)
        }
        h.side(2) {s in clad(s,2.55,4.9,nil,stain,line);for x in [2.0,6.1,10.2] {light(s,x,1.5,3.5,4.6,k,z:0.04);light(s,x,1.7,0.95,2.1,k)}}
        for i in [1,3] {h.side(i) {s in clad(s,2.55,5.0,7.6,stain,line);light(s,s.w/2,0.9,3.5,4.6,k,z:0.04)}}
    }
    /// A garage wing before a house. Its doors face left, over the forecourt.
    static func yeatesGarage(_ w:World,_ id:Int,_ r:Row,_ x0:Double,_ x1:Double,_ deep:Double,_ doors:[(Double,Double)],_ tint:Int) {
        let h=House(w,id,r.at(x0,deep),r.at(x1,deep),deep,2.4,4.3,Look(wall:red,tile:tiles))
        h.side(3) {s in for (x,wide) in doors {garage(s,x,wide,tint)}}
    }

    // MARK: Goffe Close

    /// Two houses, each with a gable to the road over a tiled lean-to and a
    /// door set back beside it. Bands of blue-grey brick mark the floors.
    static func goffe(_ w:World,_ id:Int,_ a:P,_ b:P,deep:Double=11.6,red:Int=red) {
        let whole=Row(a,b), long=distance(a,b), step=long/2, k=Look(wall:red,tile:warm,frame:plum), grey=0x6f6a66
        for i in 0..<2 {
            let l=step*Double(i), g=min(4.7,step*0.62), eave=5.0, z = -1.1
            // The side part lies back, with its ridge along the road.
            let side=RooksLane.block(w,id,whole,l+g-0.1,l+step-(i==1 ? 0:0.12),z-2.2,6.0,eave,6.7,k), c=0.1+(step-g)/2
            light(side,c,1.1,eave-1.4,eave-0.3,k);side.door(c-0.45,0.88,2.06,[plum,0x5b2d2c][i],plum,glazed:1.2,light:false,room:.home)
            light(side,c+0.55,0.6,1.0,2.06,k);RooksLane.hood(side,0.1,side.w,k,reach:1.0);side.f.box(side.w/2,0.01,side.w,0.03,2.98,3.18,grey)
            side.done()
            // The gable, with its ridge running back from the road.
            let h=House(w,id,whole.at(l,z)-whole.n*(deep-1.1),whole.at(l,z),g,eave,7.2,k)
            h.side(1) {s in
                light(s,s.w/2,1.6,eave-1.45,eave-0.3,k);s.f.box(s.w/2,0.012,1.9,0.03,eave-0.29,eave-0.09,grey);s.f.box(s.w/2,0.01,s.w,0.03,2.98,3.18,grey)
                // The sitting room comes forward under its own tiles.
                s.f.box(s.w/2,0.55,s.w,1.1,-0.7,2.35,red)
                s.face([s.f.pos(-0.1,1.3,2.25),s.f.pos(s.w+0.1,1.3,2.25),s.f.pos(s.w+0.1,0,3.0),s.f.pos(-0.1,0,3.0)],warm,V(0,1,0))
                for (x,t) in [(0.0,-1.0),(s.w,1.0)] {s.face([s.f.pos(x,0,2.35),s.f.pos(x,1.1,2.35),s.f.pos(x,0,2.95)],red,v(s.u*t,0))}
                s.f.box(s.w/2,1.32,s.w+0.2,0.05,2.12,2.27,plum);s.f.rod(s.f.pos(-0.1,1.38,2.22),s.f.pos(s.w+0.1,1.38,2.22),0.05,black,6)
                light(s,s.w*0.34,1.5,0.95,2.0,k,z:1.12)
            }
            h.side(3) {s in light(s,s.w/2,1.6,3.55,4.7,k);s.window(s.w/2,1.7,0.06,2.05,2,1,plum)}
            h.side(0) {s in light(s,s.w*0.35,0.7,3.6,4.6,k)}
        }
    }

    // MARK: Rupert Way

    /// Two wide garages back to back, one for each road.
    static func rupertGarages(_ w:World) {
        let h=House(w,rupertPair,P(819.2,-323.0),P(830.4,-324.2),7.4,2.35,4.2,Look(wall:red,tile:tiles,boards:white))
        h.side(0) {s in garage(s,s.w-3.1,4.3,panel)}
        h.side(2) {s in garage(s,s.w-3.1,4.3,0x24386b)}
    }

    // MARK: Brett Close and Putman Close

    /// No. 2 Brett Close: white render over brick, a stack on the end wall, and
    /// two garage doors under tiles that carry on across the front door.
    static func brettTwo(_ w:World) {
        let k=Look(wall:red,upper:render,split:2.55,tile:tiles,frame:plum), r=Row(P(1346.4,178.7),P(1341.2,168.2))
        let l=2.9, long=distance(P(1346.4,178.7),P(1341.2,168.2))+0.5
        let h=House(w,804895525,r.at(l,-1.5),r.at(long,-1.5),7.4,4.95,7.6,k)
        h.side(0) {s in
            light(s,1.9,1.25,3.55,4.6,k);light(s,4.1,0.55,3.7,4.6,k);light(s,6.9,1.3,3.55,4.6,k);light(s,6.9,1.4,0.9,2.05,k)
            s.door(4.2,0.95,2.06,0x3a332d,plum,glazed:0.5,light:false,room:.home)
        }
        h.side(1) {s in
            s.f.box(s.w*0.55,0.3,1.5,0.6,-0.6,5.4,red);s.f.box(s.w*0.55,0.24,0.95,0.6,5.4,8.6,red);s.f.box(s.w*0.55,0.24,1.07,0.72,8.3,8.5,dark)
            for x in [-0.2,0.2] {s.f.rod(s.f.pos(s.w*0.55+x,0.24,8.6),s.f.pos(s.w*0.55+x,0.24,8.95),0.11,0xa9603f,8)}
            light(s,1.5,0.8,3.6,4.6,k)
        }
        h.side(2) {s in for x in [1.8,s.w/2,s.w-1.8] {light(s,x,1.4,3.55,4.6,k);light(s,x,1.6,0.9,2.05,k)}}
        // The garage end, then the brick front that holds the second door.
        let g=RooksLane.block(w,804895525,r,0,l,0,7.0,2.35,4.6,Look(wall:red,tile:tiles))
        let f=g.f, reach=l+3.0
        g.face([g.at(l,0,-0.7),g.at(reach,0,-0.7),g.at(reach,0,2.35),g.at(l,0,2.35)],red,g.out)
        g.face([g.at(reach,0,-0.7),g.at(reach,1.5,-0.7),g.at(reach,1.5,2.35),g.at(reach,0,2.35)],red,v(g.u,0))
        for x in [1.45,l+1.5] {garage(g,x,2.35,panel)}
        g.face([f.pos(l,0.25,2.22),f.pos(l+5.6,0.25,2.22),f.pos(l+5.6,-1.5,3.35),f.pos(l,-1.5,3.35)],tiles,V(0,1,0))
        f.box(l+2.8,0.25,5.6,0.05,2.08,2.24,plum);f.box(l+5.5,0.12,0.14,0.14,-0.4,2.1,plum)
        g.done()
    }
    /// No. 2 Putman Close: black boards over brick. Its blank end is on the road.
    static func putmanTwo(_ w:World) {
        let k=Look(wall:red,upper:boarding,split:2.5,tile:warm,frame:plum), h=House(w,804895325,P(1243.6,121.8),P(1245.6,111.6),6.8,4.95,7.3,k), line=0x171514
        h.side(0) {s in
            clad(s,2.5,4.9,nil,boarding,line)
            for (x,wide) in [(2.1,0.7),(4.9,0.6),(8.0,1.7)] {light(s,x,wide,3.6,4.6,Look(frame:white,sill:white),z:0.04)}
            s.f.box(2.1,0.25,2.3,0.5,0.75,2.2,plum);light(s,2.1,2.1,0.85,2.1,k,z:0.52)
            s.door(4.5,0.92,2.06,0x232427,plum,glazed:1.2,light:false,room:.home);RooksLane.hood(s,3.8,5.2,k,reach:0.8,low:2.2,high:2.7)
            light(s,8.0,1.6,0.95,2.05,k)
        }
        h.side(2) {s in clad(s,2.5,4.9,nil,boarding,line);for x in [2.0,5.2,8.3] {light(s,x,1.4,3.6,4.6,k,z:0.04);light(s,x,1.6,0.95,2.05,k)}}
        for i in [1,3] {h.side(i) {s in clad(s,2.5,4.95,7.3,boarding,line)}}
    }
    /// No. 2's double garage, under a roof with four slopes.
    static func pyramid(_ w:World,_ id:Int,_ a:P,_ b:P,_ depth:Double) {
        let long=distance(a,b), hip=min(long,depth)/2-0.15
        let h=House(w,id,a,b,depth,2.35,4.3,Look(wall:red,tile:warm,left:hip,right:hip))
        h.side(0) {s in for x in [s.w/2-1.42,s.w/2+1.42] {garage(s,x,2.3,0x24408a)}}
    }
    /// No. 1 Putman Close: a white gable to the road over a brick ground floor.
    static func putmanOne(_ w:World) {
        let k=Look(wall:red,upper:render,split:2.45,tile:tiles,frame:0x232427,sill:0x232427,boards:plum)
        let h=House(w,804893523,P(1233.2,137.4),P(1223.5,135.4),6.2,4.95,7.2,k)
        h.side(1) {s in
            light(s,1.65,1.15,3.4,4.65,k);light(s,s.w-1.7,1.6,3.4,4.6,k)
            s.door(2.1,0.95,2.1,0x232427,0x232427,glazed:0.3,light:false,room:.home);RooksLane.hood(s,0.1,3.2,k,reach:1.0,low:2.25,high:2.95)
            light(s,s.w-1.65,1.7,0.95,2.1,k)
        }
        h.side(0) {s in for x in [s.w-1.2,s.w-2.2] {light(s,x,0.4,1.0,2.0,k)};light(s,s.w-3.5,0.6,3.5,4.6,k)}
        h.side(2) {s in for x in [2.0,5.0,8.0] {light(s,x,1.3,3.5,4.6,k);light(s,x,1.6,0.95,2.05,k)}}
    }

    // MARK: Croft Close

    /// A pair of brick semis with one stack between them. The right hand house
    /// has a garage coming forward under tiles, and another beyond its end wall.
    static func croftPair(_ w:World) {
        let brick=0x99553c, k=Look(wall:brick,tile:tiles,frame:white,sill:white,boards:white)
        let h=House(w,9000000569,croft.at(0,0),croft.at(14.4,0),9.1,5.0,7.8,k)
        h.side(0) {s in
            for x in [2.4,9.2] {Terraces.casement(s,x,2.4,3.5,4.65,3);Terraces.casement(s,x,2.4,0.85,2.1,3)}
            for x in [5.7,12.7] {Terraces.casement(s,x,1.5,3.5,4.65,2)}
            s.door(5.8,0.95,2.08,panel,white,glazed:1.0,light:false,room:.home);RooksLane.hood(s,4.8,6.8,k,reach:0.9)
            let f=s.f, x=12.75, wide=3.1, z=1.2
            f.box(x,z/2,wide,z,-0.6,2.4,brick);garage(s,x,2.3,panel,z:z)
            s.face([f.pos(x-wide/2-0.1,z+0.2,2.35),f.pos(x+wide/2+0.1,z+0.2,2.35),f.pos(x+wide/2+0.1,0,3.15),f.pos(x-wide/2-0.1,0,3.15)],tiles,V(0,1,0))
            for (q,t) in [(x-wide/2,-1.0),(x+wide/2,1.0)] {s.face([f.pos(q,0,2.4),f.pos(q,z,2.4),f.pos(q,0,3.05)],brick,v(s.u*t,0))}
            f.box(x,z+0.21,wide+0.2,0.05,2.24,2.38,white)
            s.chimney(7.2,4.55,7.4,9.6,2,width:0.9,brick:brick)
        }
        w.barrier(croft.at(11.2,1.2),croft.at(14.3,1.2),0.15)
        for i in [1,3] {h.side(i) {s in Terraces.casement(s,s.w*0.5,0.8,3.6,4.6,1)}}
        h.side(2) {s in for x in [2.0,5.2,9.2,12.4] {Terraces.casement(s,x,1.6,3.5,4.65,3);s.window(x,1.8,0.06,2.1,2,1,white)}}
    }

    // MARK: Weavers Branch

    /// The house on the green: grey-brown brick with orange dressings.
    static func weaversCorner(_ w:World) {
        let k=Look(wall:flint,tile:slate,frame:white,sill:dressing,boards:white,right:4.0)
        // Set out from the west wall, so that its ridge ends in a hip by the road.
        let h=House(w,9307247193,P(-880.0,-158.8),P(-880.0,-147.75),9.0,5.3,8.1,k)
        func window(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double) {
            s.f.panel(x,0.012,width+0.46,low-0.2,high+0.24,dressing);s.casement(x,width,low,high,2,2,3,white,z:0.03,sill:dressing)
        }
        func corners(_ s:Shell) {
            s.quoins(0,-0.4,5.1,dressing,1);s.quoins(s.w,-0.4,5.1,dressing,-1)
            s.f.box(s.w/2,0.02,s.w,0.05,2.72,2.88,dressing);s.f.box(s.w/2,0.03,s.w,0.08,5.0,5.2,dressing)
        }
        h.side(2) {s in
            corners(s)
            for x in [2.1,s.w-2.1] {window(s,x,1.25,3.6,4.75);window(s,x,1.25,0.85,2.15)}
            window(s,s.w/2,0.7,3.6,4.75)
            s.door(s.w/2,0.98,2.1,0x232427,white,glazed:nil,light:false);timberHood(s,s.w/2,slate,width:1.9,reach:1.2,posts:true)
        }
        h.side(1) {s in
            corners(s);for x in [2.3,s.w-2.3] {window(s,x,1.1,3.6,4.75)}
            s.bay(s.w/2,2.6,0.6,0.85,2.15,white,3,2,cap:slate,skirt:0.2,cant:0.0);s.f.box(s.w/2,0.3,2.6,0.6,-0.6,0.66,dressing)
        }
        h.side(3) {s in corners(s);window(s,s.w/2,0.7,3.6,4.75)}
        h.side(0) {s in corners(s);for x in [2.2,s.w-2.2] {window(s,x,1.2,3.6,4.75)};s.window(s.w/2,2.2,0.06,2.1,3,1,white);window(s,2.0,1.1,0.95,2.15)}
    }

    // MARK: Yards, walls and paths

    static func lot(_ w:World,_ q:[P],_ tint:Int,_ kind:SurfaceKind = .asphalt,_ lift:Double=0.05) {
        LocalStreets.pave(w,q,lift,tint,kind,market:false);Areas.cover(q)
    }
    static func ground(_ w:World) {
        // Edge Hill: concrete from door to door, wider at the south end.
        lot(w,block(75.2,83.1,-797.5,-768.6),concrete,.stone,0.085);lot(w,block(71,87,-768.6,-757.6),concrete,.stone,0.085)
        // Fleetwood Way: parking bays in tarmac and concrete against a brick wall.
        for (i,(a,b)) in [(154.6,158.4),(158.4,163.6),(163.6,168.4),(168.4,173.6),(173.6,178.6),(178.6,183.4)].enumerated() {
            lot(w,block(a,b,-731,-725.6),i%2==0 ? concrete:tarmac,i%2==0 ? .stone:.asphalt)
        }
        wall(w,[P(155.4,-731.3),P(183.6,-731.3)],1.8,brown,0x7d6656)
        WenmanRoad.cars(w,P(166.0,-728.4),P(166.0,-728.4),1,south);WenmanRoad.cars(w,P(176.2,-728.4),P(176.2,-728.4),1,north)
        lot(w,block(144.2,149.2,-728.6,-724.6),concrete,.stone);lot(w,block(151.3,154.6,-734.0,-724.6),concrete,.stone)
        for x in [127.9,137.25] {lot(w,block(x-2.4,x+2.4,-728.5,-723.6),concrete,.stone)}
        for x in [125.0,130.9,134.4,140.2,143.6] {lot(w,block(x-0.45,x+0.45,-734,-723.6),0xaba18e,.stone,0.055)}
        // Meadow Way: a board fence on the south side, with a hedge over it.
        fence(w,[P(64.4,-300.2),P(83.4,-300.0)],1.75)
        // Yeates Close: forecourts to the garages, garden walls and gate piers.
        lot(w,[P(42.2,-423.9),P(47.9,-424.2),P(48.1,-419.8),P(42.4,-419.4)],0xd3c2a3,.stone);lot(w,[P(52.1,-424.6),P(57.8,-424.9),P(58.2,-417.0),P(52.4,-416.8)],0xd3c2a3,.stone)
        lot(w,[P(87.8,-419.6),P(93.3,-419.9),P(93.8,-412.6),P(88.3,-413.2)],0x857a72)
        wall(w,[P(59.5,-418.7),P(70.6,-419.3)],1.05,red,dark);wall(w,[P(86.6,-424.2),P(87.0,-414.6)],0.9,red,dark)
        wall(w,[P(76.8,-407.0),P(86.0,-405.0),P(95.6,-403.4)],1.7,red,dark);wall(w,[P(76.8,-407.0),P(75.4,-401.0)],1.7,red,dark)
        let y=yeatesSouth, yard=[y.at(0,-0.2),y.at(5.6,-0.2),y.at(5.6,8.2),y.at(0,8.2)];lot(w,yard,0x857a72);lot(w,yeatesMid.box(-0.4,4.4,0,6.6),0xb8ab95,.stone)
        for x in [0.6,5.1] {
            let p=y.at(x,7.5), m=w.tile(p);m.offset=w.survey.height(p);let f=Front(m,p,y.u)
            f.box(0,0,0.45,0.45,-0.3,1.9,red);f.box(0,0,0.56,0.56,1.9,2.0,dark)
            // One boarded gate stands open. The other would hide the garage doors.
            if x<3 {f.box(0.25,-0.9,0.06,1.6,0.15,1.65,stain)}
            m.offset=0;w.barrier(p,p,0.2)
        }
        // Goffe Close: tarmac parking before the houses on the east side.
        let g=Row(P(876.7,13.1),P(882.8,27.0)), h=Row(P(887.7,27.4),P(893.4,40.2))
        lot(w,g.box(0.3,14.9,0,3.6),tarmac);lot(w,h.box(0.3,10.6,0,3.8),tarmac);lot(w,[P(891.9,42.5),P(894.5,42.4),P(894.4,48.4),P(891.7,48.5)],tarmac)
        for (r,x) in [(g,1.8),(g,9.4),(h,4.6)] {let p=r.at(x+1.0,2.6);WenmanRoad.cars(w,p,p,1,r.u)}
        // Rupert Way: drives to the two garages.
        lot(w,[P(824.6,-323.5),P(829.8,-324.1),P(830.6,-317.4),P(825.4,-316.6)],concrete,.stone);lot(w,[P(818.4,-330.5),P(824.4,-331.1),P(821.6,-337.4),P(815.9,-335.0)],concrete,.stone)
        // Brett Close and Putman Close: paved fronts.
        let b=Row(P(1346.4,178.7),P(1341.2,168.2));lot(w,b.box(0.2,6.2,0,4.4),0xd3c2a3,.stone)
        lot(w,[P(1248.4,114.2),P(1254.3,112.3),P(1257.6,123.0),P(1250.2,124.2)],tarmac)
        lot(w,[P(1234.6,130.6),P(1233.4,137.0),P(1225.0,134.6),P(1227.2,128.4)],0xaba18e,.stone)
        // Van Dieman's Road: the yard between the garages, a wall across its
        // end, and timber posts along the edge of the trail.
        lot(w,[P(281.4,639.1),P(287.5,627.8),P(291.6,631.2),P(286.4,640.8),P(284.6,645.6),P(279.4,644.6)],tarmac,.asphalt,0.085)
        wall(w,[P(287.5,627.9),P(291.6,631.2)],1.9,red,dark)
        for i in 0..<26 {
            let t=Double(i)*1.5, p=t<19 ? P(264.6+t*0.985,650.0+t*0.16):P(290.6+(t-19)*0.97,654.2+(t-19)*0.16), m=w.tile(p)
            m.offset=w.survey.height(p);let f=Front(m,p,P(1,0.16));f.box(0,0,0.15,0.15,-0.2,0.75,0x6d5a45);f.box(0,0,0.15,0.15,0.75,0.78,0x8a7257);m.offset=0
            w.obstacles.append((p,0.1))
        }
        // Croft Close: the drives to the two garages, and a path.
        lot(w,croft.box(11.3,14.3,1.2,6.6),0x98675a,.stone);lot(w,croft.box(14.3,17.6,-1.0,6.6),0x98675a,.stone);lot(w,croft.box(5.3,6.3,0,5.4),0xaba18e,.stone,0.055)
        // No. 50 Corbetts Way is deeper than its outline.
        w.barrier(P(-99.1,549.5),P(-96.4,543.4),0.2);w.barrier(P(-96.4,543.4),P(-93.4,544.7),0.2);w.barrier(P(-99.1,549.5),P(-96.1,550.8),0.2)
        // Corbetts Way: a paved strip and low planting round the corner.
        let k=Row(P(-103.2,558.4),P(-94.4,561.7));lot(w,k.box(4.0,5.0,0,2.6),0xaba18e,.stone,0.055)
        // Weavers Branch: the curved garden wall beyond the green.
        wall(w,[P(-879.4,-147.7),P(-877.4,-145.2),P(-877.2,-142.4),P(-878.4,-139.2),P(-881.0,-136.8),P(-884.6,-135.6)],1.8,0xb06548,dark)
    }
}
