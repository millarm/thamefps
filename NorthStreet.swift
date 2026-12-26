import Foundation
import simd

/// North Street from the Upper High Street corner to Bull Lane. The corner
/// shop, the former Two Brewers with its neighbours, No. 59 and the three
/// cottages by Bull Lane follow photographs. The rest is inferred from the
/// surveyed heights, listing texts and the general look of the street.
enum NorthStreet {
    static let clay=Buttermarket.clay, dark=Buttermarket.dark, slate=0x4e5056, joinery=0xeeeae0, red=0xa65440, buff=0xc18961

    /// OpenStreetMap has no outlines for this row. OS OpenMap Local shows one
    /// continuous block here, so its street line is used and divided by eye.
    static let first=9500009000
    static let line=(a:P(148.4,-19.2),b:P(126.7,25.4))
    static let widths=[4.6,4.6,5.4,6.1,4.9,5.6,6.4,5.2,6.7]
    static let deep=7.2
    static func plot(_ i:Int)->(P,P) {
        let u=normalize(line.b-line.a), scale=distance(line.a,line.b)/widths.reduce(0,+)
        let s=widths[0..<i].reduce(0,+)*scale
        return (line.a+u*s,line.a+u*(s+widths[i]*scale))
    }
    static let corner=[P(148.4,-19.2),P(153.0,-26.7),P(160.6,-20.0),P(156.2,-14.8)]
    static func add(_ town:inout Town) {
        for i in widths.indices {
            let (a,b)=plot(i), n=normalize(P(-(b-a).y,(b-a).x))
            town.buildings.append(Building(id:first+i,name:"North Street",points:[a,a-n*deep,b-n*deep,b],height:5))
        }
        town.buildings.append(Building(id:first+20,name:"North Street",points:corner,height:5))
    }

    static func draw(_ b:Building,_ w:World)->Bool {
        if b.id>=first && b.id<first+20 {row(w,b.id-first);return true}
        switch b.id {
        case first+20:brewers(w)
        case 950078081:zen(w,b.id)
        case 950078082:timpson(w,b.id)
        case 1035876482:cottageShops(w,b.id)
        case 1035876446:lowHouse(w,b.id)
        case 1035876487:fiftyNine(w,b.id)
        case 950078080:barberGroup(w,b.id)
        case 337187497:library(w,b.id)
        case 1038739070,1038739071,1038739072,1038739073,1038739069,1038739067,1038739066,1038739062,1038739061,1038739068,1038739060,1038739059,1038739056,1038739054:terrace(w,b.id)
        case 1038748901:bullLane(w,b.id)
        case 1038748902:break   // Drawn with the first cottage.
        case 1038748903:lowCottage(w,b.id)
        default:return false
        }
        return true
    }

    // The three-storey corner shop in chequered brick.
    static func zen(_ world:World,_ id:Int) {
        let c=P(109.0,58.4), wall=0x964f3a, pale=0xc9a27c, black=0x25262a
        let s=Shell(world,id,P(115.2,49.1),c), v=s.w, eave=8.55, deep=6.0
        s.walls(eave,deep,wall,open:-0.7)
        s.roof(eave,10.3,deep,clay,wall,left:0.95,right:0.95,over:0.3)
        let datum=s.base
        s.chequer(0,v,0.6,eave-0.3,pale)
        for y in [3.35,5.95,8.25] {s.band(0,v,y,0.22,wall,out:0.06)}
        for (i,x) in [v*0.16,v*0.46,v*0.77].enumerated() {
            s.window(x,1.0,3.95,5.5,3,4,head:.arch,trim:red);s.window(x,0.95,6.65,7.65,2,2,head:.brick,trim:red)
            if i==0 {s.window(x,0.95,1.0,2.4,3,4,head:.arch,trim:red)}
        }
        s.door(v*0.33,0.9,2.3,0x34363a)
        s.fascia(v*0.55,v-0.02,2.62,3.2,black,"Zen  hair design",0xf0e6ea,font:"AvenirNext",size:0.55,cornice:0x6a7078)
        s.display(v*0.58,v*0.86,0.75,2.6,2,0xf3f1ec,.salon,riser:wall)
        s.pipe(0.1,0,eave-0.1)
        s.done()
        let r=Shell(world,id,c,P(113.1,62.4)), w=r.w
        r.m.offset=datum
        r.f.panel(w/2,0,w,-0.7,eave,wall)
        r.chequer(0,w,0.6,eave-0.3,pale)
        for y in [3.35,5.95,8.25] {r.band(0,w,y,0.22,wall,out:0.06)}
        r.window(w*0.55,1.05,3.95,5.5,3,4,head:.arch,trim:red);r.window(w*0.55,1.0,6.65,7.65,2,2,head:.brick,trim:red)
        r.fascia(0,w*0.92,2.62,3.2,black,"Zen  hair design",0xf0e6ea,font:"AvenirNext",size:0.55,cornice:0x6a7078,at:w*0.55)
        r.display(1.6,w*0.95,0.75,2.6,2,0xf3f1ec,.salon,riser:wall)
        // White double doors beside the corner.
        r.f.panel(0.75,0.03,1.3,-0.5,2.62,0xf3f1ec)
        for q in [0.44,1.06] {
            r.light(r.f,r.world.residential.register(r.f,1.5,"street-kit/zen"),q,0.42,0.55,2.4,0.05,.salon)
            r.f.box(q,0.05,0.5,0.03,0.12,0.45,0xe6e4de)
        }
        for q in [0.70,0.80] {r.f.rod(r.f.pos(q,0.1,0.95),r.f.pos(q,0.1,1.3),0.015,0x8b8f94)}
        r.f.box(0.75,0.02,0.85,0.03,3.62,3.8,0xf1f0ec);r.f.sign("UPPER HIGH STREET",0.76,0.1,0.045,3.71,0x222222,0.75)
        r.done()
    }
    // The shoe repairer has brick, a green shopfront and white dormers.
    static func timpson(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(113.1,62.4),P(118.4,67.3),side:P(6.7,-9.4)), w=s.w, brick=0xa45b41, tone=0x23356b
        s.walls(4.3,7,brick,open:2.6);s.rear(7,brick,clay)
        s.roof(4.3,7.0,7,clay,brick)
        for x in [w*0.3,w*0.72] {s.dormer(x,1.25,0.15,3.45,4.55,joinery,clay,2,2,rise:0.7)}
        s.f.panel(w*0.1,0,w*0.2,-0.7,2.62,brick);s.door(w*0.09,0.8,2.35,joinery,light:false)
        s.fascia(w*0.18,w,2.6,3.1,tone,"TIMPSON",0xf4d44c,font:"HelveticaNeue-Bold",cornice:tone)
        s.display(w*0.2,w*0.55,0.6,2.55,2,joinery,.reception,riser:brick);s.lobby(w*0.55,w*0.75,0.7,0.6,2.55,joinery,joinery,.reception,splay:0.2,riser:brick);s.display(w*0.75,w-0.1,0.6,2.55,1,joinery,.reception,riser:brick)
        s.done()
    }
    // White painted front with two wide shop windows, seen beyond the corner.
    static func cottageShops(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(120.6,38.9),P(115.2,49.1),side:P(5.1,2.6)), w=s.w, white=0xeee9df
        s.walls(4.65,5.6,white,open:-0.7)
        s.roof(4.65,6.7,5.6,slate,white)
        for i in 0..<5 {s.casement(w*(0.1+0.2*Double(i)),1.05,3.15,4.15,2,1,2,joinery)}
        s.plinth(0.3,0x2b2c2f)
        for (x,l) in [(w*0.72,3.0),(w*0.25,2.6)] {
            s.f.box(x,0.05,l+0.35,0.14,2.55,2.75,0x33363b);s.display(x-l/2,x+l/2,0.65,2.5,3,0x3c4046,.reception,riser:white,z:0.03)
        }
        s.door(w*0.47,0.95,2.35,0x3c4046,glazed:0.8);s.door(w*0.06,0.8,2.2,0x5a6a70)
        s.f.sign("NORTH STREET",0.85,0.1,0.03,2.95,0x1c1c1c,w*0.92)
        s.pipe(w*0.49,2.9,4.5);s.chimney(w*0.55,2.8,5.9,7.7,2)
        s.done()
    }
    static func lowHouse(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(124.0,32.2),P(122.4,36.2),side:P(5.3,2.1)), w=s.w, white=0xe9e5d9
        s.walls(4.3,6.5,white);s.rear(6.5,white,slate);s.roof(4.3,6.1,6.5,clay,white)
        s.window(w*0.3,0.95,3.0,4.0,2,2);s.window(w*0.74,0.9,3.0,4.0,2,2);s.window(w*0.7,1.2,0.95,2.2,3,3);s.door(w*0.25,0.9,2.2,0x33506a)
        s.plinth(0.35,0x2b2c2f);s.done()
    }
    // No. 59, listed: painted brick with arched ground floor openings.
    static func fiftyNine(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(126.7,25.4),P(124.0,32.2),side:P(5.3,2.0)), w=s.w, white=0xeceae4
        s.walls(5.2,6.5,white);s.rear(6.5,white,clay);s.roof(5.2,7.3,6.5,dark,white)
        for x in [w*0.17,w*0.5,w*0.83] {s.window(x,0.95,3.3,4.6,2,2)}
        s.window(w*0.13,1.05,0.95,2.3,4,4,head:.arch,trim:white);s.window(w*0.68,0.9,0.95,2.3,3,4,head:.arch,trim:white)
        s.door(w*0.4,0.92,2.25,0x26404f,glazed:1.2,light:false,room:.home);s.door(w*0.89,0.9,2.45,0x6a665c)
        s.plinth(0.3,0x2f3033);s.chimney(w*0.42,3.2,6.7,8.6,3);s.pipe(w-0.05,0,5.1)
        s.f.panel(w*0.55,0.02,0.16,1.75,1.93,0x222222);s.f.sign("59",0.12,0.11,0.03,1.84,0xffffff,w*0.55)
        s.done()
    }
    // Red shopfront under a brick upper floor.
    static func barberGroup(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(102.2,39.8),P(106.6,29.8),side:P(-5.4,-3)), w=s.w, brick=0xa05d40, shop=0x8e2f2a
        s.walls(5.3,5.6,brick,open:-0.7);s.rear(5.6,brick,clay)
        s.roof(5.3,7.4,5.6,clay,brick)
        for i in 0..<4 {s.window(w*(0.13+0.245*Double(i)),1.05,3.55,4.85,2,2,head:.brick,trim:0xb36343)}
        s.fascia(0.1,w*0.56,2.65,3.15,shop,"The Barber Shop Group",0xf3ead6,size:0.6,cornice:shop)
        s.display(0.25,w*0.36,0.65,2.6,3,shop,.salon,riser:shop);s.door(w*0.46,0.95,2.55,shop,shop,glazed:0.7)
        for x in [0.14,w*0.4,w*0.54] {s.pilaster(x,0.22,2.65,shop)}
        s.window(w*0.7,1.3,0.95,2.35,3,4,head:.brick,trim:0xb36343);s.door(w*0.89,0.95,2.45,0x2c3d35)
        // Barber's pole.
        for i in 0..<9 {s.f.rod(s.f.pos(w*0.58,0.22,1.7+Double(i)*0.09),s.f.pos(w*0.58,0.22,1.79+Double(i)*0.09),0.06,[0xf4f3ef,0xb3262e,0xf4f3ef,0x23407d][i%4],10)}
        s.chimney(0.6,2.8,6.6,8.8,3,width:1.2);s.pipe(w*0.6,0,5.2)
        s.done()
    }
    // The library opened in 2010 in a modern building. No reusable photograph
    // shows its front, so the arrangement here is inferred.
    static func library(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(106.6,29.8),P(110.4,18.9)), w=s.w, pale=0xeceae3, grey=0x4a5057, brick=0x98533d
        guard let b=world.town.buildings.first(where:{$0.id==id}) else {return}
        let h=6.7, ground=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))
        let pts=b.points
        func onFront(_ p:P)->Bool {abs(dot(p-s.a,s.n))<0.3}
        for i in pts.indices {
            let p=pts[i], q=pts[(i+1)%pts.count]
            if onFront(p) && onFront(q) {continue}
            let n=normalize(P(-(q-p).y,(q-p).x)), side=inside((p+q)/2+n*0.2,b.points) ? -n:n
            s.face([v(p,-1),v(q,-1),v(q,h),v(p,h)],brick,v(side,0));s.face([v(p+side*0.05,h-0.25),v(q+side*0.05,h-0.25),v(q+side*0.05,h),v(p+side*0.05,h)],grey,v(side,0))
        }
        // Flat roof, as four convex parts of the plan.
        let roof=world.roofs[id]!, rp=roof.vertices
        for i in stride(from:0,to:roof.faces.count,by:3) {s.face((0..<3).map{V(rp[roof.faces[i+$0]].x,h-0.02,rp[roof.faces[i+$0]].y)},0x6d7276,V(0,1,0))}
        _=ground
        s.walls(h,0.5,pale,open:3.0)
        s.f.box(w/2,0.12,w,0.26,h-0.3,h,grey);s.f.box(w/2,0.1,w,0.22,3.0,3.35,grey)
        for i in 0..<6 {let x=w*(Double(i)+0.5)/6;s.pane(s.f,s.world.residential.register(s.f,4.8,"street-kit/library"),x,w/6-0.12,3.6,6.1,2,1,grey,0.03,.hall)}
        s.display(0.15,w*0.62,0.25,2.95,4,grey,.hall,riser:grey);s.display(w*0.82,w-0.15,0.25,2.95,1,grey,.hall,riser:grey)
        s.lobby(w*0.62,w*0.82,0.42,0.25,2.95,grey,grey,.hall,splay:0.15)
        s.f.sign("Thame Library",3.4,0.24,0.22,3.175,0xffffff,w*0.36,font:.init(name:"HelveticaNeue-Bold",size:18))
        s.done()
    }

    struct Cottage {
        var wall:Int, eave,peak:Double, floors=2, bays=1, door:Int, right=false, head:Shell.Head = .plain, trim=0xa65440, tile=0x854d3d, plinth=0x3a3b3d, dormer=false, cols=2, rows=2, chimney=true
    }
    static func cottage(_ s:Shell,_ c:Cottage,number:String="") {
        let w=s.w, depth=min(7.2,s.w*2.2)
        s.walls(c.eave,depth,c.wall);s.roof(c.eave,c.peak,depth,c.tile,c.wall)
        s.plinth(0.28,c.plinth)
        let dx=c.right ? w-0.75:0.75, lo=c.right ? 0.15:1.35, hi=c.right ? w-1.35:w-0.15
        s.door(dx,0.86,2.4,c.door)
        let count=c.bays
        for i in 0..<count {
            let x=lo+(hi-lo)*(Double(i)+0.5)/Double(count)
            s.window(x,min(1.25,(hi-lo)/Double(count)-0.35),0.95,2.3,c.cols,c.rows,head:c.head,trim:c.trim)
        }
        if c.floors==2 {
            let n=max(2,count+(w>5.6 ? 1:0))
            for i in 0..<n {s.window(w*(Double(i)+0.5)/Double(n),min(1.0,w/Double(n)-0.6),c.eave-1.72,c.eave-0.5,c.cols,c.rows,head:c.head,trim:c.trim)}
        }
        if c.dormer {s.dormer(w*0.5,1.35,0.5,c.eave+0.15,c.eave+1.1,c.wall,c.tile,2,2,rise:0.6)}
        if c.chimney {s.chimney(c.right ? 0.35:w-0.35,depth/2,c.peak-0.9,c.peak+1.0,2,width:0.8)}
        s.pipe(c.right ? 0.08:w-0.08,0,c.eave-0.1)
        if !number.isEmpty {s.f.sign(number,0.16,0.11,0.05,2.12,0xb79a66,dx)}
    }

    // West side terrace, south to north. Heights come from the survey.
    static func terrace(_ world:World,_ id:Int) {
        let white=0xeee9df, cream=0xe6dcc6, brick=0x98533d, orange=0xa9624b
        let info:[Int:(P,P,Cottage,String)]=[
            1038739070:(P(121.8,-15.0),P(122.9,-18.2),Cottage(wall:brick,eave:5.0,peak:7.6,door:0x24415c,head:.brick),"33"),
            1038739071:(P(122.9,-18.2),P(123.9,-21.5),Cottage(wall:brick,eave:5.1,peak:7.7,door:0x4b1f22,right:true,head:.brick),"31"),
            1038739072:(P(123.9,-21.5),P(125.4,-25.9),Cottage(wall:orange,eave:5.1,peak:7.8,door:0x2f4a3a,head:.brick,trim:0xc18961),"29"),
            1038739073:(P(125.4,-25.9),P(126.5,-29.1),Cottage(wall:brick,eave:5.1,peak:7.7,door:0x23262c,right:true,head:.brick),"27"),
            1038739069:(P(126.5,-29.1),P(127.9,-34.5),Cottage(wall:cream,eave:4.4,peak:6.6,door:0x5a6b58,cols:3,rows:4),"25"),
            1038739067:(P(127.9,-34.5),P(128.8,-37.9),Cottage(wall:white,eave:4.6,peak:6.7,door:0x3b5468,right:true),"15"),
            // No. 13, listed: one storey and an attic under plain tiles.
            1038739066:(P(128.8,-37.9),P(129.8,-41.3),Cottage(wall:cream,eave:2.95,peak:6.0,floors:1,door:0x5b4028,tile:0x704739,dormer:true),"13"),
            1038739062:(P(129.8,-41.3),P(130.9,-45.7),Cottage(wall:white,eave:4.7,peak:6.8,door:0x6b2a2a,right:true,cols:3,rows:4),"11"),
            1038739061:(P(130.9,-45.7),P(132.1,-49.9),Cottage(wall:orange,eave:5.3,peak:7.7,door:0x23262c,head:.brick,tile:0x4e5056),"9"),
            1038739068:(P(132.1,-49.9),P(133.2,-54.0),Cottage(wall:white,eave:4.9,peak:6.8,door:0x3c5a4a,right:true,tile:0x4e5056),"7"),
            1038739060:(P(133.2,-54.0),P(134.3,-58.1),Cottage(wall:brick,eave:4.6,peak:6.8,door:0x24415c,head:.brick,trim:0xc18961),"5"),
            1038739059:(P(134.3,-58.1),P(136.1,-69.3),Cottage(wall:white,eave:5.4,peak:7.6,bays:3,door:0x23262c,cols:3,rows:4),""),
            1038739056:(P(136.1,-69.3),P(137.0,-78.4),Cottage(wall:orange,eave:5.6,peak:8.4,bays:2,door:0x4b1f22,head:.arch,cols:3,rows:4),""),
            1038739054:(P(137.0,-78.4),P(137.6,-84.1),Cottage(wall:cream,eave:5.2,peak:7.0,door:0x33506a,right:true,tile:0x4e5056),"")]
        let (a,b,c,_)=info[id]!
        let s=Shell(world,id,a,b)
        s.rear(min(7.2,s.w*2.2),c.wall,c.tile)
        cottage(s,c);s.done()
    }

    // A brick pair on the corner of Bull Lane: a window bay each side of two
    // doors, with carved boards on small gables. Fronts here run from south to
    // north, because a shell stands to the left of its front line.
    static func bullLane(_ world:World,_ id:Int) {
        let corner=P(137.94,-87.69), s=Shell(world,id,corner,P(138.29,-97.06)), w=s.w, wall=0xa05039, pale=0xf0eee7, black=0x4d4748
        s.walls(4.95,7,wall);s.roof(4.95,7.2,7,slate,wall)
        for (x,wide,high) in [(1.6,1.0,1.35),(w/2,0.75,1.35),(w-1.6,1.0,1.35)] {
            s.gable(x-0.95,x+0.95,4.75,6.35,3,slate,wall,boards:pale,fancy:true,z:0.03,over:0.28)
            s.window(x,wide,4.85-high,4.85,2,2,pale,z:0.05)
            arch(s,x,wide,4.9,black)
        }
        for x in [1.6,w-1.6] {s.window(x,1.5,0.85,2.15,3,2,pale,z:0.03);arch(s,x,1.5,2.2,black)}
        for x in [w/2-0.75,w/2+0.75] {
            s.door(x,0.88,2.15,0xf4f3ee,light:false,step:0.16)
            s.gable(x-0.62,x+0.62,2.45,3.2,0.1,slate,pale,boards:pale,fancy:true,z:0.42,over:0.12)
        }
        s.plinth(0.35,0x34302f)
        s.chimney(0.4,3.5,6.3,8.2,2,width:0.8);s.chimney(w*0.71,3.5,6.3,8.2,2,width:0.8)
        for x in [0.5,3.05,w-3.05,w-0.05] {s.pipe(x,0,4.8)}
        s.done()
        // The street name is on the end wall, beside the lane.
        let end=Shell(world,id,s.a+s.back*7,corner)
        end.m.offset=s.base
        end.f.box(end.w-0.55,0.02,0.8,0.03,2.2,2.37,0x25262a);end.f.sign("BULL LANE",0.66,0.09,0.045,2.285,0xf1f0ec,end.w-0.55)
        end.done()
    }
    /// A shallow arch of alternating dark and pale bricks.
    static func arch(_ s:Shell,_ x:Double,_ span:Double,_ y:Double,_ dark:Int) {
        for k in 0..<7 {
            let t=(Double(k)+0.5)/7*2-1, h=y+(1-t*t)*0.16
            s.face([s.f.pos(x+t*span*0.54-0.07,0.055,h),s.f.pos(x+t*span*0.54+0.07,0.055,h),s.f.pos(x+t*span*0.62+0.08,0.055,h+0.24),s.f.pos(x+t*span*0.62-0.08,0.055,h+0.24)],k%2==0 ? dark:0xc18961,s.out)
        }
    }
    // No. 24, the lower cottage at the north end of the pair. Its gable turns
    // the corner into Friday Court.
    static func lowCottage(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(137.69,-97.08),P(137.87,-101.76)), w=s.w, wall=0x985a43, pale=0xf0eee7
        s.walls(4.55,6.7,wall);s.roof(4.55,6.6,6.7,slate,wall)
        for x in [1.05,3.0] {s.window(x,0.9,3.3,4.4,2,2,pale)}
        s.window(3.0,1.35,0.9,2.05,3,2,pale,head:.brick,trim:0xa65440)
        s.door(1.05,0.86,2.1,0xf4f3ee,light:false,step:0.12,room:.home);arch(s,1.05,0.86,2.15,0xa65440)
        for k in 0..<5 {let a=(Double(k)+0.5)*Double.pi/5;s.f.box(1.05+0.2*cos(a),0.05,0.09,0.02,1.62+0.2*sin(a),1.72+0.2*sin(a),0x344451)}
        s.pipe(0.1,0,4.4);s.pipe(w-0.1,0,4.4)
        // A brick planter under the window.
        s.f.box(3.0,0.75,2.9,0.2,-0.5,0.42,wall);s.f.box(1.6,0.4,0.2,0.8,-0.5,0.42,wall);s.f.box(4.4,0.4,0.2,0.8,-0.5,0.42,wall)
        s.leaves([(2.2,0.4,0.4),(2.8,0.4,0.42),(3.4,0.4,0.4),(3.9,0.4,0.4)],0.3,20,[0x4c6b35,0x5d7d3e])
        s.done()
        // The gable towards Friday Court has one narrow window.
        let end=Shell(world,id,P(137.87,-101.76),s.a+s.u*w+s.back*6.7)
        end.m.offset=s.base
        end.window(4.7,0.4,1.1,2.0,1,2,pale,head:.brick,trim:0xa65440)
        end.f.box(1.1,0.02,1.0,0.03,2.35,2.52,0xe9e4d8);end.f.sign("FRIDAY COURT",0.86,0.09,0.045,2.435,0x222222,1.1)
        for x in [0.7,1.15] {end.f.box(x,0.06,0.4,0.14,0.5,1.2,0xe9e4d8)}
        for (p,q) in [(P(-0.05,4.5),P(3.35,6.62)),(P(6.75,4.5),P(3.35,6.62))] {end.board(p,q,0.06,0.18,0.05,pale,below:true)}
        end.done()
    }

    // The former Two Brewers: painted walls, old tiles and a tall end stack.
    static func brewers(_ world:World) {
        let id=first+20, wall=0xeadfb4, black=0x25272a
        let c=corner[1], s=Shell(world,id,c,corner[0],side:corner[2]-c), w=s.w, eave=4.15, deep=6.4
        s.walls(eave,deep,wall);s.roof(eave,6.8,deep,dark,wall,left:0.35)
        for (x,k) in [(w*0.17,0.7),(w*0.55,0.8),(w*0.84,0.8)] {s.casement(x,k,3.0,3.85,1,1,2,z:0.03,sill:black)}
        for (x,k) in [(w*0.24,1.9),(w*0.78,1.6)] {s.casement(x,k,0.95,2.05,3,1,2,z:0.03,sill:black)}
        s.door(w*0.53,0.85,2.1,joinery,glazed:0.8,light:false)
        s.plinth(0.42,black)
        s.f.panel(w*0.66,0.02,0.4,1.35,1.85,0x24402f)
        s.hanging(w*0.36,2.75,0.62,0.8,0x1c1d1f,["The Two","Brewers","House"],0xd9c48e)
        let datum=s.base
        s.chimney(0.55,0.75,3.5,8.1,2,width:0.8,brick:0x93553e)
        s.done()
        // Wellington Street side and the taller range at the back.
        let r=Shell(world,id,corner[2],c), v=r.w
        r.m.offset=datum
        r.plinth(0.42,black)
        for x in [v*0.72,v*0.86] {r.window(x,0.62,0.95,1.95,2,2,sill:black)}
        r.window(v*0.62,0.6,3.0,3.85,1,2,sill:black)
        r.done()
        let u=normalize(c-corner[2]), n=P(-u.y,u.x)
        let q=Shell(world,id,corner[2]+n*0.12,corner[2]+n*0.12+u*4.7), t=q.w
        q.m.offset=datum
        q.walls(5.0,7.4,wall);q.roof(5.0,7.8,7.4,dark,wall)
        for x in [t*0.25,t*0.75] {q.window(x,0.85,3.3,4.5,2,3,sill:black)}
        q.casement(t*0.27,1.2,0.05,2.15,2,1,4);q.window(t*0.75,0.75,1.0,2.0,2,2,sill:black)
        q.plinth(0.42,black);q.done()
    }

    /// Nos 51 to 58, north to south from the old public house.
    static func row(_ world:World,_ i:Int) {
        let (a,b)=plot(i), s=Shell(world,first+i,a,b), w=s.w, white=0xeee9df, cream=0xe6dcc6, brick=0x98533d
        switch i {
        case 0,1:
            // A tall red brick pair with small gables over the upper windows.
            let wall=0x964632
            s.walls(5.6,deep,wall);s.roof(5.6,8.8,deep,dark,wall)
            let x=i==0 ? w*0.64:w*0.36, d=i==0 ? 0.75:w-0.75
            s.gable(x-0.95,x+0.95,5.4,7.0,2.6,dark,wall,boards:0x4a3b33,z:0.03,over:0.22)
            s.window(x,1.0,3.75,5.2,2,2,head:.brick,trim:0xc18961,z:0.05);s.window(x,1.35,0.95,2.45,2,2,head:.brick,trim:0xc18961)
            s.door(d,0.9,2.45,0xeae8e0,glazed:1.25,room:.home);s.f.arch(d,0.06,2.45,0.45,0.16,0.18,0xc18961)
            s.f.sign(i==0 ? "51":"52",0.17,0.13,0.05,2.0,0x222222,d)
            s.band(0,w,3.05,0.14,0xc18961,out:0.03);s.plinth(0.35,0x5a4a44)
            if i==1 {s.chimney(0,deep/2,8.0,10.2,4,width:1.3)}
            s.pipe(i==0 ? 0.08:w-0.08,0,5.4)
        case 2:cottage(s,Cottage(wall:white,eave:4.9,peak:7.2,door:0x2c5a86,cols:2,rows:2))
        case 3:cottage(s,Cottage(wall:brick,eave:5.3,peak:7.8,bays:2,door:0x24302c,head:.brick,trim:0xb36343,tile:0x704739,cols:3,rows:4))
        case 4:cottage(s,Cottage(wall:cream,eave:4.6,peak:7.0,door:0x6b2a2a,right:true,tile:0x704739))
        case 5:cottage(s,Cottage(wall:0xa9624b,eave:5.2,peak:7.6,bays:1,door:0x23262c,head:.arch,trim:0xc18961,tile:0x4e5056))
        case 6:
            // One former shop keeps its window.
            let shop=0x3e5560
            s.walls(5.0,deep,white,open:2.6);s.roof(5.0,7.4,deep,clay,white)
            for x in [w*0.2,w*0.52,w*0.83] {s.window(x,0.95,3.4,4.6,2,2)}
            s.fascia(0,w,2.55,3.0,shop,cornice:shop);s.display(0.15,w*0.55,0.65,2.55,3,shop,.hall,riser:shop);s.door(w*0.69,0.92,2.45,shop,shop,glazed:0.8)
            s.f.panel(w*0.89,-0.01,w*0.22,-0.7,2.6,white);s.door(w*0.9,0.82,2.35,0x5a4028,light:false)
            s.chimney(0.4,deep/2,6.6,8.5,3);s.pipe(w-0.06,0,4.9)
        case 7:cottage(s,Cottage(wall:cream,eave:4.8,peak:7.0,door:0x3c5a4a,right:true,cols:3,rows:4))
        default:cottage(s,Cottage(wall:brick,eave:5.1,peak:7.5,bays:2,door:0x24415c,head:.brick,trim:0xb36343))
        }
        s.done()
    }
}
