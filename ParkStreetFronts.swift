import Foundation
import simd

/// Park Street from the Cross Keys to Victoria Mead. The Mac game drew these
/// as repeated brick cottages. The fronts here follow sale photographs and a
/// written description of the 2026 street view. See notes/ParkStreetFronts.md.
///
/// House positions along each side are counted from the game's own ranges:
/// `ParkStreet` on the southwest side and `ParkCourt` on the northeast.
enum ParkStreetFronts {
    static let south=ParkStreet.first, north=ParkCourt.first
    static let eighty2=331922862, barber=331926943, ivyHouse=9000000745
    static let red=0x9f4f37, orange=0xad5941, brown=0x985a43, pale=0xb06548, buff=0xe1c296, flint=0x8b8579
    static let white=0xe4e1d8, cream=0xe6dcc6, stucco=0xc0ad90, stock=0xd5a679, mauve=0xb8aaa9, lilac=0xc9c4c2, stone=0xc4b590, dark=0x2b2c2f
    static let slate=0x4e5056, moss=0x704739, joinery=0xf0eee7, navy=0x26334a, black=0x232427

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case south:whitePair(w,b.id)
        case south+1:twinGables(w,b.id)
        case south+2:yellowHouse(w,b.id)
        case south+4:cottages(w,b.id)
        case south+6,eighty2:break             // Drawn with the row they belong to.
        case south+7:tallRow(w,b.id)
        case south+8:whiteCottages(w,b.id)
        case south+9:archway(w,b.id)
        case south+10:break                    // The wing is drawn with No. 77.
        case south+11:mauveVilla(w,b.id)
        case north:brickPair(w,b.id)
        case north+1:overGate(w,b.id)
        case north+2:eleven(w,b.id)
        case north+3:twelve(w,b.id)
        case north+4:stuccoPair(w,b.id)
        case north+5:flintPair(w,b.id)
        case north+6:parapet(w,b.id)
        case north+7:courtHouse(w,b)
        case north+8:oldShopEnd(w,b.id)
        case north+9:oldShop(w,b.id)
        case north+10:bayPair(w,b.id)
        case barber:parade(w,b.id)
        case ivyHouse:gablesInIvy(w,b.id)
        default:return false
        }
        return true
    }
    /// The generated doors and paths belong to the old fronts.
    static func clear(_ fronts:inout [Int:Home]) {
        for id in [eighty2,barber,ivyHouse] {
            guard let h=fronts[id] else {continue}
            fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
        }
    }

    // MARK: Shared parts

    /// The southwest side, seen from the street, runs from its far end back towards the town.
    static func south(_ w:World,_ id:Int,_ lo:Double,_ hi:Double,_ front:Double)->Shell {Shell(w,id,ParkStreet.at(hi,front),ParkStreet.at(lo,front))}
    static func north(_ w:World,_ id:Int,_ lo:Double,_ hi:Double,_ front:Double)->Shell {Shell(w,id,ParkCourt.at(lo,front),ParkCourt.at(hi,front))}
    static func wall(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ tint:Int,d:Double=0) {
        s.face([s.at(x0,d,low),s.at(x1,d,low),s.at(x1,d,high),s.at(x0,d,high)],tint,s.out)
    }
    /// Ends and back. The front is left to `wall`, so that it can change material.
    static func shell(_ s:Shell,_ eave:Double,_ depth:Double,_ left:Int,_ right:Int,_ back:Int) {
        s.face([s.at(0,0,-0.7),s.at(0,depth,-0.7),s.at(0,depth,eave),s.at(0,0,eave)],left,v(-s.u,0))
        s.face([s.at(s.w,0,-0.7),s.at(s.w,depth,-0.7),s.at(s.w,depth,eave),s.at(s.w,0,eave)],right,v(s.u,0))
        s.face([s.at(0,depth,-0.7),s.at(s.w,depth,-0.7),s.at(s.w,depth,eave),s.at(0,depth,eave)],back,-s.out)
    }
    /// Two slopes with no gutter, for roofs with gables standing in the front wall.
    static func slopes(_ s:Shell,_ x0:Double,_ x1:Double,_ eave:Double,_ peak:Double,_ depth:Double,_ tile:Int,_ gable:Int) {
        let mid=depth/2
        s.face([s.at(x0,0,eave),s.at(x1,0,eave),s.at(x1,mid,peak),s.at(x0,mid,peak)],tile,V(0,1,0))
        s.face([s.at(x0,depth+0.1,eave),s.at(x1,depth+0.1,eave),s.at(x1,mid,peak),s.at(x0,mid,peak)],tile,V(0,1,0))
        for (x,k) in [(x0,-1.0),(x1,1.0)] {s.face([s.at(x,0,eave),s.at(x,depth,eave),s.at(x,mid,peak)],gable,v(s.u*k,0))}
        s.ridgeTiles(s.at(x0,mid,peak),s.at(x1,mid,peak),tile)
    }
    /// A plain sash with a stone or brick lintel.
    static func sash(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int=2,_ rows:Int=2,_ frame:Int=joinery,lintel:Int?=nil,sill:Int?=nil,arch:Bool=false,z:Double=0.02) {
        s.window(x,width,low,high,cols,rows,frame,head:arch ? .arch:.plain,trim:lintel ?? pale,sill:sill ?? lintel ?? frame,z:z)
        if let lintel, !arch {s.f.box(x,z+0.01,width+0.34,0.07,high,high+0.21,lintel)}
    }
    /// Two or three narrow lights between stone or timber posts.
    static func lights(_ s:Shell,_ x:Double,_ count:Int,_ each:Double,_ low:Double,_ high:Double,_ surround:Int,z:Double=0.02) {
        let width=(each+0.1)*Double(count)+0.1
        s.f.box(x,z,width+0.2,0.08,high,high+0.24,surround);s.f.box(x,z+0.02,width+0.24,0.12,low-0.12,low,surround)
        for i in 0...count {s.f.box(x-width/2+0.05+Double(i)*(each+0.1),z+0.03,0.1,0.1,low,high,surround)}
        for i in 0..<count {s.pane(s.f,probe(s),x-width/2+0.1+each/2+Double(i)*(each+0.1),each,low,high,1,2,joinery,z)}
    }
    static func probe(_ s:Shell)->Int {s.world.residential.register(s.f,3.2,"park-street/\(s.id)/\(Shell.serial)")}
    /// Windows on the garden side, which shows from Elms Park.
    static func backs(_ s:Shell,_ depth:Double,_ count:Int,_ heights:[(Double,Double)]) {
        let c=s.at(s.w/2,depth,0), g=Front(s.m,P(c.x,c.z),-s.u), pr=s.world.residential.register(g,3.2,"park-back/\(s.id)")
        for i in 0..<count {for (lo,hi) in heights {
            let x=s.w*((Double(i)+0.5)/Double(count)-0.5)
            s.pane(g,pr,x,1.05,lo,hi,2,2,joinery,0.02);g.box(x,0.08,1.2,0.15,lo-0.08,lo,joinery)
        }}
    }
    /// Iron railings with a gap at each door.
    static func railings(_ s:Shell,_ runs:[(Double,Double)],_ z:Double,_ high:Double=0.95) {
        for (a,b) in runs {
            for y in [0.12,high-0.14] {s.f.box((a+b)/2,z,b-a,0.03,y,y+0.03,black)}
            let n=max(1,Int((b-a)/0.16))
            for i in 0...n {let x=a+(b-a)*Double(i)/Double(n);s.f.box(x,z,0.018,0.018,-0.15,high,black)}
            s.world.barrier(s.f.point(a,z),s.f.point(b,z),0.05)
        }
    }
    /// A low brick garden wall with a coping.
    static func low(_ s:Shell,_ runs:[(Double,Double)],_ z:Double,_ high:Double,_ tint:Int=0xa65440,cap:Int=0x8f7a6c) {
        for (a,b) in runs {
            s.f.box((a+b)/2,z,b-a,0.22,-0.5,high,tint);s.f.box((a+b)/2,z,b-a+0.04,0.28,high,high+0.06,cap)
            s.world.barrier(s.f.point(a,z),s.f.point(b,z),0.12)
        }
    }
    /// Bands of brick across a flint wall and up both edges of its openings.
    static func dressed(_ s:Shell,_ x0:Double,_ x1:Double,_ high:Double,_ openings:[(Double,Double,Double,Double)],_ brick:Int=0xa65440) {
        for x in [x0+0.17,x1-0.17] {s.f.panel(x,0.006,0.34,-0.1,high,brick)}
        s.f.panel((x0+x1)/2,0.006,x1-x0,-0.6,0.3,brick);s.f.panel((x0+x1)/2,0.006,x1-x0,2.5,2.72,brick)
        for (x,width,lo,hi) in openings {
            for k in [-1.0,1] {s.f.panel(x+k*(width/2+0.11),0.008,0.26,lo-0.1,hi+0.24,brick)}
            s.f.panel(x,0.008,width+0.4,hi,hi+0.24,brick)
        }
    }

    // MARK: Southwest side, from the roundabout

    /// Nos 91 to 93: a white pair with two gables and one timber porch, then a
    /// red house with a stone bay and a garage set back beside it.
    static func whitePair(_ w:World,_ id:Int) {
        let s=south(w,id,1,15.8,-0.83), f=s.f, D=8.73, eave=7.0
        wall(s,0,8.3,-0.7,eave,white);wall(s,8.3,12.6,-0.7,eave,orange)
        s.face([s.at(0,0,-0.7),s.at(0,D,-0.7),s.at(0,D,eave),s.at(0,0,eave)],white,v(-s.u,0))
        s.face([s.at(12.6,0,-0.7),s.at(12.6,D,-0.7),s.at(12.6,D,eave),s.at(12.6,0,eave)],orange,v(s.u,0))
        s.face([s.at(0,D,-0.7),s.at(12.6,D,-0.7),s.at(12.6,D,eave),s.at(0,D,eave)],orange,-s.out)
        slopes(s,0,12.6,eave,9.7,D,slate,orange)
        for (l,r,tint,edge) in [(0.05,3.65,white,dark),(4.55,8.25,white,dark),(8.35,12.55,orange,0x4a4a4c)] {
            s.gable(l,r,eave,10.35,D/2,slate,tint,boards:edge,z:0.012,over:0.16)
        }
        for x in [1.85,6.4] {
            lights(s,x,2,0.36,7.55,8.35,white);lights(s,x,2,0.5,4.1,5.7,white);lights(s,x,2,0.5,0.85,2.45,white)
            for k in [-0.3,0.3] {f.arch(x+k,0.05,2.45,0.27,0.13,0.06,white)}
        }
        lights(s,4.1,1,0.42,4.55,5.6,white)
        s.band(0,8.3,3.45,0.1,white,out:0.03)
        // Both front doors share a white porch with a pierced gable.
        for (x,tint) in [(3.62,0x1f7f7a),(4.62,0x4a4d52)] {s.door(x,0.8,2.25,tint,white,light:false,step:0.12)}
        for x in [3.05,5.2] {f.box(x,1.15,0.12,0.12,-0.4,2.45,white);s.board(P(x,1.7),P(x+(x<4 ? 0.7:-0.7),2.5),1.2,0.08,0.05,white)}
        s.gable(2.95,5.3,2.45,3.95,1.2,slate,0x55575a,boards:white,fancy:true,z:1.18,over:0.1)
        // No. 93.
        lights(s,10.45,2,0.42,7.6,8.5,stone);lights(s,10.45,2,0.62,4.3,6.0,stone)
        s.bay(10.45,2.75,0.85,0.75,2.65,stone,3,2,cap:moss,skirt:1.0,capRise:0.5)
        for k in [-0.42,0,0.42] {f.arch(10.45+k,0.93,2.5,0.19,0.13,0.06,stone)}
        s.band(8.3,12.6,3.7,0.16,0x964f3a,out:0.03);s.band(8.3,12.6,6.5,0.16,0x964f3a,out:0.03)
        // The garage and the room over it.
        let g=Shell(w,id,s.f.point(12.6,-2.6),s.f.point(14.8,-2.6)), deep=6.1
        g.walls(4.6,deep,orange);g.roof(4.6,6.2,deep,slate,orange)
        lights(g,1.1,2,0.42,3.05,4.15,stone)
        g.f.box(1.1,0.03,1.9,0.08,-0.4,2.05,0x24508c);g.f.box(1.1,0.05,1.9,0.08,2.05,2.12,joinery)
        for i in 0..<4 {g.f.panel(0.44+Double(i)*0.44,0.08,0.34,2.14,2.38,0x344451)}
        g.done();s.m.offset=s.base
        railings(s,[(0.1,3.0),(5.3,12.4)],1.55)
        s.chimney(0.35,D/2,9.0,11.0,2,width:0.8);s.chimney(8.3,D/2,9.0,11.2,4,width:1.3)
        backs(s,D,4,[(0.9,2.2),(3.9,5.2)])
        s.done()
    }
    /// Nos 89 and 90: two tall red gables with stone bays, and a lower wing on the left.
    static func twinGables(_ w:World,_ id:Int) {
        let s=south(w,id,16.2,26.8,0.12), f=s.f, D=9.88, eave=6.35, l=2.2
        let wing=Shell(w,id,s.f.point(0,-2.8),s.f.point(l,-2.8))
        wing.walls(4.7,6.6,red);wing.roof(4.7,6.4,6.6,slate,red)
        sash(wing,1.15,0.95,3.0,4.05,1,2);sash(wing,0.8,1.1,0.9,1.95,2,1);wing.door(1.75,0.72,2.05,joinery,light:false)
        wing.done();s.m.offset=s.base
        let mid=(l+s.w)/2
        wall(s,l,mid,-0.7,eave,red);wall(s,mid,s.w,-0.7,eave,orange)
        for (x,k) in [(l,-1.0),(s.w,1.0)] {s.face([s.at(x,0,-0.7),s.at(x,D,-0.7),s.at(x,D,eave),s.at(x,0,eave)],red,v(s.u*k,0))}
        s.face([s.at(l,D,-0.7),s.at(s.w,D,-0.7),s.at(s.w,D,eave),s.at(l,D,eave)],red,-s.out)
        slopes(s,l,s.w,eave,8.9,D,slate,red)
        for (x0,x1,tint,edge) in [(l+0.03,mid-0.02,red,joinery),(mid+0.02,s.w-0.03,orange,dark)] {
            let c=(x0+x1)/2
            s.gable(x0,x1,eave,9.9,D/2,slate,tint,boards:edge,z:0.012,over:0.2)
            sash(s,c,0.85,7.1,8.1,2,1,lintel:stone);sash(s,c,1.2,4.05,5.6,2,2,lintel:stone)
            s.bay(c,2.35,0.75,0.75,2.65,stone,2,1,cap:slate,skirt:1.0,capRise:0.42)
        }
        s.band(l,s.w,3.45,0.12,0x964f3a,out:0.03)
        // The doors are in the side walls, behind a dark iron fence.
        railings(s,[(l,s.w)],1.45)
        f.box(l-0.05,1.45,0.3,0.3,-0.4,1.15,red)
        s.chimney(mid,D/2,8.4,10.9,3,width:1.1);s.chimney(s.w-0.3,D/2,8.4,10.6,2,width:0.8)
        backs(s,D,3,[(0.9,2.2),(3.8,5.1)])
        s.done()
    }
    /// No. 88: yellow stock brick with a low hipped slate roof.
    static func yellowHouse(_ w:World,_ id:Int) {
        let s=south(w,id,29.35,38,-0.78), D=7.22, eave=5.5, grey=0x5a5550
        wall(s,0,s.w,-0.7,eave,stock);shell(s,eave,D,orange,orange,orange)
        s.roof(eave,7.3,D,slate,orange,left:1,right:1)
        for x in [1.75,4.2,6.85] {sash(s,x,1.0,3.35,4.85,1,2,lintel:grey,sill:grey)}
        for x in [1.75,6.85] {
            sash(s,x,1.5,0.7,2.2,1,2,lintel:grey,sill:grey,arch:true)
            for k in [-0.42,0.42] {s.f.box(x+k,0.06,0.1,0.07,0.75,2.15,joinery)}
        }
        s.door(4.2,0.9,2.35,black,black,glazed:1.0,room:.home)
        for x in [3.2,5.3,8.2] {s.f.box(x,0.05,0.05,0.1,2.2,2.5,black)}
        railings(s,[(0,3.6),(4.8,s.w)],1.1)
        backs(s,D,3,[(0.9,2.2),(3.4,4.6)])
        s.done()
    }
    /// Nos 85 to 87: two red brick houses, a flint one and an old white shopfront.
    static func cottages(_ w:World,_ id:Int) {
        let s=south(w,id,47.05,63.15,-0.55), f=s.f, D=7.43, eave=5.5, h=s.w/4, trim=buff
        wall(s,0,h*2,-0.7,eave,pale);wall(s,h*2,s.w,-0.7,eave,flint);shell(s,eave,D,red,red,orange)
        s.roof(eave,7.9,D,moss,red)
        for (i,tint) in [0x8c1f24,0x55606c].enumerated() {
            let x=Double(i)*h
            s.door(x+0.72,0.86,2.4,tint,tint,glazed:nil);sash(s,x+2.6,1.45,0.75,2.2,2,2,lintel:trim,arch:true)
            for q in [1.4,2.95] {sash(s,x+q,0.9,3.35,4.65,2,2,lintel:trim,arch:true)}
            s.quoins(x+0.02,0.2,eave-0.2,trim,1);s.quoins(x+h-0.02,0.2,eave-0.2,trim,-1)
        }
        for k in 0..<Int(h*2/0.3) {f.panel(0.16+Double(k)*0.3,0.008,0.15,2.78,2.92,k%2==0 ? trim:0x5a4038)}
        s.band(0,h*2,2.95,0.07,trim,out:0.02);s.band(0,h*2,2.68,0.07,trim,out:0.02)
        dressed(s,h*2,s.w,eave-0.1,[(h*2+1.2,0.95,3.25,4.6),(h*2+1.5,0.9,-0.1,2.3),(h*3+0.9,0.95,3.25,4.6),(h*3+2.9,0.95,3.25,4.6)])
        for x in [h*2+1.2,h*3+0.9,h*3+2.9] {sash(s,x,0.95,3.25,4.6,3,4)}
        s.door(h*2+1.5,0.88,2.2,0xa67845,0x8a6238,glazed:1.35,light:false,room:.home)
        // The shop is kept without a name.
        let l=h*2+2.6, r=s.w-0.2
        s.display(l,r-1.2,0.6,2.35,3,joinery,.home,riser:white);s.door(r-0.6,0.9,2.35,joinery,joinery,glazed:0.8,light:false,room:.home)
        s.fascia(l,r,2.45,2.95,white,cornice:joinery)
        railings(s,[(1.4,h),(h+1.4,h*2)],1.2,0.9)
        s.chimney(h,D/2,7.2,9.0,2,brick:0xc3a883);s.chimney(h*2,D/2,7.2,9.0,2,brick:0xc3a883);s.chimney(s.w-0.4,D/2,7.2,9.3,3)
        for x in [h,h*2,h*3] {s.pipe(x,-0.3,eave-0.15)}
        backs(s,D,4,[(0.9,2.2),(3.4,4.6)])
        s.done()
    }
    /// Nos 80 to 83: four houses of three storeys under one long mossy roof. The
    /// map gives No. 82 an outline of its own; it is part of the same row.
    static func tallRow(_ w:World,_ id:Int) {
        let s=south(w,id,71.22,90.68,-1.0), f=s.f, D=8.1, eave=7.4
        wall(s,0,s.w,-0.7,eave,0xb57453);shell(s,eave,D,brown,brown,orange)
        s.roof(eave,10.2,D,moss,brown)
        let rows=[(0.75,2.2,4),(3.3,4.75,4),(5.75,6.75,3)]
        for x in [2.0,6.7,13.4,17.7] {for (lo,hi,n) in rows {sash(s,x,1.12,lo,hi,3,n,lintel:0xb06548,sill:dark)}}
        // Narrow stair windows beside bricked-up ones.
        sash(s,9.35,0.8,3.45,4.6,3,4,lintel:0xb06548,sill:dark)
        for (lo,hi) in [(3.3,4.75),(5.75,6.75)] {f.panel(10.75,0.006,1.1,lo,hi,0x7f3f2c);f.box(10.75,0.03,1.2,0.06,lo-0.07,lo,dark)}
        for (x,tint) in [(4.15,black),(9.35,0x1f4030),(11.95,black),(15.6,0x3a3430)] {s.door(x,0.9,2.45,tint,dark,step:0.06)}
        f.panel(10.6,0.02,0.85,-0.3,2.2,0x26302c);f.box(10.6,0.04,0.95,0.08,2.2,2.3,dark)
        for x in [8.3,14.6] {s.pipe(x,-0.3,eave-0.15)}
        s.leaves(stride(from:9.8,to:14.6,by:0.35).map{($0,0.12,2.85+0.2*sin($0*2.1))},0.32,16,[0x4c6b30,0x5a7a38,0x45622b,0xe8e1da])
        low(s,[(0.1,3.5),(4.8,8.7),(12.6,14.9),(16.2,s.w-0.1)],1.35,0.72,0xa05d40)
        for x in [3.6,4.7,8.8,12.5] {f.box(x,1.35,0.34,0.34,-0.4,1.0,0xa05d40)}
        s.chimney(0.5,D/2,9.4,11.2,2);s.chimney(5.2,D/2,9.4,11.2,2);s.chimney(11.1,D/2,9.4,11.2,3);s.chimney(18.9,D/2,9.4,11.2,2)
        backs(s,D,5,[(0.9,2.2),(3.4,4.7),(5.8,6.8)])
        s.done()
    }
    /// Nos 78 and 79: painted white, with a brown hipped roof, back behind gravel.
    static func whiteCottages(_ w:World,_ id:Int) {
        let s=south(w,id,92,102.4,2.1), D=5.6, eave=5.2, h=s.w/2
        wall(s,0,s.w,-0.7,eave,white);shell(s,eave,D,white,white,white)
        s.roof(eave,7.3,D,moss,white,left:1,right:1)
        for x in [1.3,h-1.3,h+1.3,s.w-1.3] {
            s.casement(x,1.5,3.35,4.5,2,1,1,joinery);s.casement(x,1.65,0.85,2.1,2,1,1,joinery)
        }
        // The front doors are not seen; each end wall has one, as an estimate.
        for (x,k) in [(0.0,-1.0),(s.w,1.0)] {
            let c=s.at(x,1.6,0), g=Front(s.m,P(c.x,c.z),k<0 ? s.back * -1:s.back)
            g.box(0,0.03,1.05,0.1,-0.4,2.15,joinery);g.panel(0,0.09,0.86,0.02,2.05,navy);g.box(0,0.35,1.5,0.7,2.25,2.33,dark)
        }
        s.chimney(h,D/2,6.7,8.4,2)
        backs(s,D,3,[(0.9,2.1),(3.4,4.5)])
        s.done()
    }
    /// The red brick block on the pavement between No. 77 and the white cottages.
    /// It has a carriage arch on the left and blocked windows on the ground floor.
    static func archway(_ w:World,_ id:Int) {
        let s=south(w,id,105.4,123.85,-0.47), f=s.f, D=10.75, eave=6.05
        wall(s,0,s.w,-0.7,eave,orange);shell(s,eave,D,orange,orange,orange)
        s.roof(eave,8.7,D,slate,orange,left:1,right:1)
        f.box(s.w/2,0.17,s.w+0.4,0.36,eave-0.3,eave-0.04,joinery)
        f.panel(2.5,0.01,2.9,-0.6,2.75,black);f.arch(2.5,0.03,2.72,1.45,0.5,0.24,0x964f3a)
        for k in [-0.7,0.7] {f.box(2.5+k,0.04,1.34,0.06,-0.35,2.7,0x4a3a30);for i in 0..<5 {f.box(2.5+k-0.53+Double(i)*0.265,0.08,0.02,0.03,-0.3,2.65,0x33271f)}}
        for x in [8.4,13.9] {
            sash(s,x,1.25,3.55,5.05,2,2,lintel:0x964f3a)
            f.panel(x,0.006,1.3,0.9,2.35,0x964f3a);f.box(x,0.03,1.6,0.08,2.35,2.56,0x8a4532);f.box(x,0.05,1.5,0.12,0.8,0.9,stone)
        }
        s.band(0,s.w,3.05,0.14,0x8a4532,out:0.03);s.plinth(0.35,0x8a4532)
        s.pipe(5.0,-0.3,eave-0.3);s.pipe(s.w-0.3,-0.3,eave-0.3)
        backs(s,D,5,[(0.9,2.2),(3.6,4.9)])
        s.done()
    }
    /// No. 77: a hipped villa in mauve render with white edges, its lower wing,
    /// and a timber-gabled garage on the pavement.
    static func mauveVilla(_ w:World,_ id:Int) {
        let s=south(w,id,132.05,141.12,1.3), f=s.f, D=7.51, eave=5.7
        wall(s,0,s.w,-0.7,eave,mauve);shell(s,eave,D,mauve,mauve,mauve)
        s.roof(eave,7.9,D,slate,mauve,left:1,right:1,over:0.5)
        f.box(s.w/2,0.42,s.w+0.9,0.1,eave-0.42,eave-0.24,joinery)
        for (x,k) in [(0.0,1.0),(s.w,-1.0)] {s.quoins(x,0,eave-0.2,joinery,k)}
        func edged(_ x:Double,_ width:Double,_ lo:Double,_ hi:Double) {
            f.box(x,0.02,width+0.5,0.05,hi,hi+0.3,joinery)
            for q in [-1.0,1] {var y=lo, i=0;while y<hi {let k=i%2==0 ? 0.28:0.18;f.box(x+q*(width/2+k/2),0.02,k,0.05,y,min(hi,y+0.2),joinery);y+=0.2;i+=1}}
            sash(s,x,width,lo,hi,3,4)
        }
        for x in [1.75,4.35,7.1] {edged(x,1.05,3.2,4.75)}
        for x in [1.75,7.1] {edged(x,1.05,0.7,2.2)}
        s.door(4.35,0.92,2.2,joinery,joinery,light:false);f.box(4.35,0.35,1.75,0.75,2.45,2.6,joinery);f.box(4.35,0.35,1.9,0.85,2.6,2.68,0x6d7276)
        for q in [-0.72,0.72] {f.box(4.35+q,0.3,0.1,0.5,2.1,2.45,joinery)}
        low(s,[(0.1,1.5),(2.7,7.9)],2.95,0.75,0x985a43);for x in [1.55,2.6] {f.box(x,2.95,0.36,0.36,-0.4,1.1,0x985a43)}
        railings(s,[(1.75,2.45)],2.95,1.1)
        s.leaves(stride(from:3.0,to:7.8,by:0.4).map{($0,2.4,0.85+0.15*sin($0*3))},0.4,18,[0x44602f,0x55753a,0x3c5628])
        s.chimney(0.6,D*0.55,7.0,9.0,1,width:0.7);s.chimney(s.w-0.5,D*0.4,7.0,9.6,1,width:0.7)
        backs(s,D,3,[(0.9,2.2),(3.3,4.6)])
        s.done()
        let q=south(w,south+10,125.5,132.05,5.96), deep=5.42
        wall(q,0,q.w,-0.7,5.4,mauve);shell(q,5.4,deep,mauve,mauve,mauve)
        q.roof(5.4,7.2,deep,slate,mauve)
        for x in [2.1,4.7] {sash(q,x,0.95,3.2,4.5,3,4)}
        q.door(1.0,0.85,2.05,joinery,light:false);sash(q,2.4,0.95,0.95,2.05,3,2)
        backs(q,deep,2,[(0.9,2.1),(3.3,4.5)])
        q.done()
        // The garage stands forward, on the pavement edge.
        let g=south(w,south+10,125.7,129.9,-0.75), long=5.2, wood=0xa08a7c
        g.walls(2.45,long,0x8a6a58);g.gable(0,g.w,2.45,3.75,long,slate,wood,boards:0x8d786b,over:0.12)
        g.face([g.at(0,long,2.45),g.at(g.w,long,2.45),g.at(g.w/2,long,3.75)],wood,-g.out)
        for k in [-0.86,0.86] {
            g.f.box(g.w/2+k,0.05,1.66,0.08,0.02,2.3,wood)
            for i in 0..<6 {g.f.box(g.w/2+k-0.69+Double(i)*0.276,0.1,0.015,0.02,0.05,2.28,0x7d695d)}
            for y in [1.35,1.95] {g.f.box(g.w/2+k,0.11,1.5,0.03,y,y+0.12,0x8d786b)}
        }
        g.f.box(g.w/2,0.05,g.w,0.1,2.3,2.48,0x8d786b)
        let a=g.f.point(0,0), b=g.f.point(g.w,0), back=g.back*long
        for (p,r) in [(a,b),(a,a+back),(b,b+back)] {w.barrier(p,r,0.1)}
        g.done()
    }

    // MARK: Northeast side, from the Cross Keys

    /// The modern terrace at Nos 9 to 12, in brown-red brick with stone lintels.
    static func brickPair(_ w:World,_ id:Int) {
        let s=north(w,id,-36.27,-27.91,14.54), D=8.03, eave=5.25
        wall(s,0,s.w,-0.7,eave,orange);shell(s,eave,D,orange,orange,orange);s.roof(eave,8.0,D,slate,orange)
        for x in [1.0,3.0,4.7,7.2] {sash(s,x,0.95,3.35,4.65,2,2,lintel:stone)}
        for x in [1.0,7.2] {sash(s,x,0.95,0.95,2.25,2,2,lintel:stone)}
        for x in [3.0,4.7] {s.door(x,0.85,2.15,0x1f4a3a,0x1f4a3a,light:false);s.f.box(x,0.03,1.15,0.07,2.2,2.4,stone)}
        s.band(0,s.w,2.72,0.12,0x8a4532,out:0.03);s.chimney(4.0,D/2,7.4,8.9,2)
        backs(s,D,3,[(0.9,2.2),(3.4,4.6)]);s.done()
    }
    /// Rooms over the way through to the yard.
    static func overGate(_ w:World,_ id:Int) {
        let s=north(w,id,-27.91,-23.94,13.89), D=5.2, eave=5.2
        wall(s,0,s.w,2.6,eave,orange);shell(s,eave,D,orange,orange,orange);s.roof(eave,7.0,D,slate,orange)
        for x in [1.05,2.9] {sash(s,x,0.95,3.35,4.65,2,2,lintel:stone)}
        s.f.box(s.w/2,0.02,s.w,0.12,2.5,2.72,0x3a2f2a)
        // A shaded recess with doors at its back. The way is not open to ride.
        let q=1.6
        for (x,k) in [(0.02,1.0),(s.w-0.02,-1.0)] {s.face([s.at(x,0,-0.7),s.at(x,q,-0.7),s.at(x,q,2.6),s.at(x,0,2.6)],brown,v(s.u*k,0))}
        s.face([s.at(0,0,2.6),s.at(s.w,0,2.6),s.at(s.w,q,2.6),s.at(0,q,2.6)],0xb9ac94,V(0,-1,0))
        wall(s,0,s.w,-0.7,2.6,0x2a2826,d:q);s.face([s.at(0,0,0.0),s.at(s.w,0,0.0),s.at(s.w,q,0.0),s.at(0,q,0.0)],0x6f6a64,V(0,1,0))
        backs(s,D,1,[(3.4,4.6)]);s.done()
    }
    static func eleven(_ w:World,_ id:Int) {
        let s=north(w,id,-23.94,-19.83,14.71), D=8.08, eave=5.6
        wall(s,0,s.w,-0.7,eave,orange);shell(s,eave,D,orange,orange,orange);s.roof(eave,8.2,D,slate,orange)
        for x in [1.05,3.05] {sash(s,x,0.95,3.5,4.85,2,2,lintel:stone)}
        sash(s,1.05,0.95,0.95,2.3,2,2,lintel:stone)
        s.door(3.05,0.95,2.2,0xa9c0b0,0xc9d4c8,glazed:1.3,light:false,room:.home);s.f.box(3.05,0.03,1.3,0.07,2.28,2.5,stone)
        s.band(0,s.w,2.8,0.16,0x8a4532,out:0.03);s.chimney(s.w-0.7,D/2,7.6,9.2,2,width:0.8)
        backs(s,D,1,[(0.9,2.2),(3.5,4.7)]);s.done()
    }
    static func twelve(_ w:World,_ id:Int) {
        let s=north(w,id,-19.83,-15.98,11.98), D=7.71, eave=5.3
        wall(s,0,s.w,-0.7,eave,orange);shell(s,eave,D,orange,orange,orange);s.roof(eave,8.1,D,slate,orange)
        for x in [0.75,2.75] {sash(s,x,0.95,3.2,4.5,2,2,lintel:stone)}
        s.door(0.75,0.88,2.1,0x5f93a8,0x5f93a8,light:false);s.f.box(0.75,0.03,1.2,0.07,2.15,2.36,stone)
        sash(s,2.75,0.95,0.95,2.2,2,2,lintel:stone)
        s.band(0,s.w,2.62,0.14,0x8a4532,out:0.03);low(s,[(1.5,s.w)],2.6,0.55)
        for i in 0..<8 {s.board(P(1.55+Double(i)*0.29,0.6),P(1.84+Double(i)*0.29,0.95),2.6,0.03,0.02,0xa89478);s.board(P(1.55+Double(i)*0.29,0.95),P(1.84+Double(i)*0.29,0.6),2.6,0.03,0.02,0xa89478)}
        backs(s,D,1,[(0.9,2.2),(3.4,4.6)]);s.done()
    }
    /// Nos 15 and 16: old stone-coloured stucco with wisteria.
    static func stuccoPair(_ w:World,_ id:Int) {
        let s=north(w,id,-14.63,-6.12,12.42), f=s.f, D=7.61, eave=5.7
        wall(s,0,s.w,-0.7,eave,stucco);shell(s,eave,D,stucco,stucco,orange);s.roof(eave,8.5,D,moss,stucco)
        f.box(s.w/2,0.12,s.w,0.24,eave-0.35,eave-0.12,0xb5a285)
        for x in [2.45,4.95,7.3] {sash(s,x,1.05,3.45,4.9,3,4)}
        sash(s,2.45,1.15,0.8,2.2,4,4);sash(s,7.35,1.0,0.85,2.1,3,4)
        s.door(4.0,0.82,2.1,joinery,joinery,glazed:1.35,light:false,room:.home);s.door(5.75,0.86,2.1,0xa81e22,joinery,glazed:1.4,light:false,room:.home)
        f.box(0.5,0.03,0.85,0.07,-0.4,1.75,joinery)
        s.leaves(stride(from:0.6,to:4.4,by:0.28).map{($0,0.14,2.55+0.35*sin($0*1.3))},0.34,18,[0x5a7a38,0x6b8a45,0x9d8cc4,0x8a78b8,0xb3a4d6])
        low(s,[(0.2,3.5),(4.5,5.3),(6.2,s.w)],3.2,0.7);for x in [3.55,4.45,5.35,6.15] {f.box(x,3.2,0.34,0.34,-0.4,1.05,0xa65440)}
        s.chimney(0.5,D/2,7.9,9.6,2,width:0.8);s.chimney(s.w-0.6,D/2,7.9,9.5,3,brick:0x6a4a3e)
        backs(s,D,3,[(0.9,2.2),(3.5,4.8)]);s.done()
    }
    /// Nos 17 and 18: ivy over brick with an arched side door, then pale flint.
    static func flintPair(_ w:World,_ id:Int) {
        let s=north(w,id,-6.12,0.93,12.25), f=s.f, D=7.13, eave=5.15, k=3.25
        wall(s,0,k,-0.7,eave,0x99553c);wall(s,k,s.w,-0.7,eave,0xb3a998);shell(s,eave,D,red,red,orange);s.roof(eave,7.6,D,moss,red)
        sash(s,1.35,1.0,3.3,4.5,3,4);sash(s,0.7,0.95,0.85,2.05,3,3);s.door(1.65,0.8,2.1,joinery,joinery,glazed:1.0,light:false,room:.home)
        f.panel(2.6,0.02,0.86,-0.3,1.75,0xa9c3cc);f.arch(2.6,0.03,1.75,0.43,0.42,0.2,0xa65440)
        for i in 0..<8 {let a=Double(i)*Double.pi/8,b=a+Double.pi/8;s.face([f.pos(2.6,0.02,1.75),f.pos(2.6+0.43*cos(a),0.02,1.75+0.42*sin(a)),f.pos(2.6+0.43*cos(b),0.02,1.75+0.42*sin(b))],0xa9c3cc,s.out)}
        StAndrewsWellington.ivy(s,0.05,1.0,2.1,4.9,60)
        dressed(s,k,s.w,eave-0.1,[(k+0.95,0.82,3.3,4.4),(k+2.75,0.86,3.3,4.4),(k+0.95,0.85,-0.1,2.1),(k+2.75,1.0,0.8,2.15)])
        for (x,width) in [(k+0.95,0.82),(k+2.75,0.86)] {sash(s,x,width,3.3,4.4,2,2,sill:0x4a4a4c)}
        s.door(k+0.95,0.84,2.05,0x3a4350,0x3a4350,light:false);sash(s,k+2.75,1.0,0.8,2.15,2,2,sill:0x4a4a4c)
        s.pipe(k,-0.3,eave-0.15)
        low(s,[(0.2,1.2),(2.2,k+0.5),(k+1.5,s.w-0.1)],4.2,0.7);s.chimney(k,D/2,7.0,8.6,2)
        backs(s,D,2,[(0.9,2.1),(3.3,4.4)]);s.done()
    }
    /// Nos 19 and 20: one house behind a parapet, cream on the left and pale
    /// lilac-grey on the right, with a passage through its middle.
    static func parapet(_ w:World,_ id:Int) {
        let s=north(w,id,0.93,10.38,12.47), f=s.f, D=8.64, top=5.95, c=s.w/2
        wall(s,0,c,-0.7,top,cream);wall(s,c,s.w,-0.7,top,lilac);shell(s,top,D,cream,lilac,orange)
        // A shallow roof behind the parapet.
        s.face([s.at(0,0.25,5.6),s.at(s.w,0.25,5.6),s.at(s.w,D/2,6.6),s.at(0,D/2,6.6)],slate,V(0,1,0))
        s.face([s.at(0,D,5.6),s.at(s.w,D,5.6),s.at(s.w,D/2,6.6),s.at(0,D/2,6.6)],slate,V(0,1,0))
        for (x,k) in [(0.0,-1.0),(s.w,1.0)] {s.face([s.at(x,0.25,5.6),s.at(x,D,5.6),s.at(x,D/2,6.6)],k<0 ? cream:lilac,v(s.u*k,0))}
        f.box(s.w/2,0.05,s.w+0.12,0.34,top-0.12,top+0.05,0xd8d2c8);f.box(s.w/2,0.07,s.w+0.06,0.2,top-0.42,top-0.32,0xd8d2c8)
        s.face([s.at(0,0.25,top),s.at(s.w,0.25,top),s.at(s.w,0.25,5.5),s.at(0,0.25,5.5)],0xc9c4bc,-s.out)
        for (x,lo,hi) in [(1.45,3.3,4.8),(c,3.35,4.8),(s.w-1.45,3.4,4.9),(1.45,0.8,2.3),(s.w-1.45,0.8,2.3)] {
            s.window(x,1.05,lo,hi,3,4,joinery,head:.trim,trim:joinery)
        }
        f.panel(c,0.014,1.6,-0.5,2.4,0x1c1b1d);f.box(c,0.05,0.24,0.08,2.42,2.72,lilac)
        s.door(c-1.45,0.85,2.35,0x5b9fb5,joinery);s.door(c+1.45,0.85,2.35,black,black)
        s.leaves(stride(from:0.2,to:2.9,by:0.25).map{(c-0.85,0.12,$0)},0.26,14,[0x4c6b30,0x5a7a38,0x6b8a45])
        railings(s,[(0.2,c-1.95),(c-0.95,c+0.95),(c+1.95,s.w-0.1)],3.4,1.05)
        backs(s,D,3,[(0.9,2.2),(3.4,4.7)]);s.done()
    }
    /// No. 21 and the brick house over the way into Park Court. The passage is
    /// the Mac game's own, so it stays open to ride through.
    static func courtHouse(_ w:World,_ b:Building) {
        guard let plan=w.drivePlans[b.id], let run=plan.runs.first else {preconditionFailure("Park Court has lost its passage")}
        let r=ParkCourt.ranges[ParkCourt.passage], brick=0xb06548, split=7.7
        let s=north(w,b.id,r.lo,r.hi,r.front), f=s.f, D=r.front-r.back, eave=5.35
        w.coveredDrives(plan,b,s.m,eave,brick,fascia:false)
        func along(_ p:P)->Double {dot(p-s.a,s.u)}
        let p=b.points
        let near=along(plan.trim(run.a,toward:p[0])), far=along(plan.trim(run.a,toward:p[2]))
        let back0=along(plan.trim(run.b,toward:p[5])), back1=along(plan.trim(run.b,toward:p[3]))
        wall(s,0,split,-0.7,eave,0xb3a998);wall(s,split,near,-0.7,eave,brick);wall(s,far,s.w,-0.7,eave,brick)
        for (x0,x1) in [(0,back0),(back1,s.w)] {s.face([s.at(x0,D,-0.7),s.at(x1,D,-0.7),s.at(x1,D,eave),s.at(x0,D,eave)],brick,-s.out)}
        for (x,k) in [(0.0,-1.0),(s.w,1.0)] {s.face([s.at(x,0,-0.7),s.at(x,D,-0.7),s.at(x,D,eave),s.at(x,0,eave)],brick,v(s.u*k,0))}
        slopes(s,0,split,eave,7.2,D,slate,brick);slopes(s,split,s.w,eave,6.9,D,moss,brick)
        f.box((split+s.w)/2,0.06,s.w-split,0.1,eave-0.13,eave,joinery)
        // No. 21: flint with red edges, twin gables, two bays and a navy door.
        for x in [1.75,split-1.75] {
            s.gable(x-1.05,x+1.05,eave,6.95,D/2,slate,0x8a4532,boards:joinery,fancy:true,z:0.02,over:0.2)
            sash(s,x,1.05,3.35,4.85,1,2)
            for k in [-1.0,1] {f.panel(x+k*0.72,0.008,0.34,2.95,eave,0xa65440)}
            s.bay(x,2.1,0.6,0.75,2.35,joinery,2,2,cap:0xd8d2c8,skirt:0.95,capRise:0.12)
        }
        dressed(s,0,split,eave-0.1,[(split/2,0.95,3.4,4.8),(split/2,0.95,-0.1,2.45)])
        f.panel(split/2,0.02,0.85,3.4,4.75,0xe6e1d5)
        s.door(split/2,0.92,2.4,navy,navy,light:false)
        low(s,[(0.1,split/2-0.6),(split/2+0.6,split)],3.5,0.45);railings(s,[(0.1,split/2-0.6),(split/2+0.6,split)],3.5,1.15)
        for x in [split/2-0.6,split/2+0.6,split] {f.box(x,3.5,0.42,0.42,-0.4,1.45,0xa65440);f.box(x,3.5,0.5,0.5,1.45,1.53,0x5a4a44)}
        // The brick house, with one window over the passage.
        for x in [split+1.7,(near+far)/2] {s.casement(x,1.3,3.4,4.5,2,1,2,0x4a3a30)}
        s.casement(split+1.7,1.3,0.95,2.05,2,1,2,0x4a3a30);s.door(split+4.0,0.88,2.1,0x4a3a30,0x4a3a30,glazed:1.3,light:false,room:.home)
        f.box((near+far)/2,0.12,1.97,0.06,2.98,3.25,0x263938);f.sign("PARK COURT",1.72,0.165,0.156,3.114,0xf0e9d8,(near+far)/2)
        s.chimney(split,D/2,6.3,8.3,2)
        s.done()
    }
    /// No. 22, once a shop: brick and flint over a sage-green front. Its left
    /// end stands back from the rest.
    static func oldShopEnd(_ w:World,_ id:Int) {
        let s=north(w,id,27.61,31.87,13.99), f=s.f, D=8.96, eave=5.35, sage=0x9aa08a
        wall(s,0,s.w,-0.7,eave,0xb3a998);shell(s,eave,D,red,red,orange);s.roof(eave,7.9,D,slate,red)
        dressed(s,0,s.w,eave-0.1,[(1.1,1.0,3.4,4.7)])
        sash(s,1.1,1.0,3.4,4.7,2,2,sage)
        s.bay(3.05,1.7,0.5,3.35,4.75,sage,2,2,cap:slate,skirt:0.4,capRise:0.12)
        s.fascia(0.1,s.w-0.1,2.45,2.85,sage,cornice:0xb5baa6)
        for x in [1.05,2.95] {sash(s,x,1.2,0.75,2.25,2,2,sage)}
        backs(s,D,1,[(0.9,2.2),(3.4,4.6)]);s.done()
    }
    /// The rest of No. 22, and No. 23 in thick whitewash with an old tile roof.
    static func oldShop(_ w:World,_ id:Int) {
        let s=north(w,id,31.87,41.91,15.88), f=s.f, D=9.23, eave=5.35, k=2.75, sage=0x9aa08a
        wall(s,0,k,-0.7,eave,0xb3a998);wall(s,k,s.w,-0.7,eave,white);shell(s,eave,D,red,red,orange)
        slopes(s,0,k,eave,8.0,D,slate,red);slopes(s,k,s.w,eave,8.0,D,moss,red)
        for (x0,x1) in [(0.0,k),(k,s.w)] {f.rod(f.pos(x0,0.1,eave-0.04),f.pos(x1,0.1,eave-0.04),0.06,0x26272a)}
        dressed(s,0,k,eave-0.1,[(1.2,1.0,3.4,4.7)]);sash(s,1.2,1.0,3.4,4.7,2,2,sage)
        s.fascia(0,k-0.05,2.45,2.85,sage,cornice:0xb5baa6);f.panel(k/2,0.02,k-0.1,-0.1,2.45,white)
        sash(s,0.8,1.05,0.75,2.2,2,2,sage,z:0.03);s.door(k-0.65,0.85,2.15,sage,sage,glazed:1.45,light:false,z:0.02,room:.home)
        for x in [k-1.2,k-0.12] {f.box(x,0.08,0.14,0.14,-0.4,2.5,black)}
        for x in [k+1.45,s.w-1.55] {sash(s,x,0.85,3.65,4.85,3,4,sill:dark)}
        sash(s,k+1.45,0.8,1.0,2.2,4,4,sill:dark);s.door(k+3.05,0.85,2.2,joinery,joinery,glazed:1.0,light:false,step:0.12,room:.home)
        s.bay(s.w-1.6,2.2,0.42,0.95,2.15,joinery,3,2,cap:moss,skirt:0.95,capRise:0.45)
        railings(s,[(k+0.1,k+2.4),(k+3.7,s.w)],1.0)
        s.chimney(k,D/2,7.3,8.9,1,width:0.7);s.chimney(s.w-0.3,D/2,7.3,9.3,2)
        backs(s,D,3,[(0.9,2.2),(3.5,4.7)]);s.done()
    }
    /// Nos 24 and 25: yellow brick with red bands and tiled brick bays.
    static func bayPair(_ w:World,_ id:Int) {
        let s=north(w,id,41.91,53.42,15.38), f=s.f, D=7.0, eave=5.25, brick=0xa65440
        wall(s,0,s.w,-0.7,eave,buff);shell(s,eave,D,red,red,orange);s.roof(eave,7.6,D,moss,red)
        for x in [3.1,6.7,10.3] {
            sash(s,x,1.0,3.35,4.85,1,2,lintel:0x8a6a48,arch:true)
            s.bay(x,2.0,0.55,0.8,2.2,brick,2,1,cap:moss,skirt:0.95,capRise:0.4)
        }
        for (x,tint) in [(0.75,joinery),(5.0,joinery),(8.45,0x23456a)] {s.door(x,0.85,2.15,tint,tint,light:false);f.panel(x,0.012,1.2,2.22,2.42,brick)}
        for y in [2.95,3.2,4.95] {
            f.panel(s.w/2,0.008,s.w,y,y+0.07,brick)
            if y==2.95 {for i in 0..<Int(s.w/0.3) {f.panel(0.15+Double(i)*0.3,0.008,0.14,y+0.07,y+0.18,brick)}}
        }
        s.chimney(0.4,D/2,6.9,8.9,2);s.chimney(s.w-0.4,D/2,6.9,8.7,2);s.pipe(5.7,-0.3,eave-0.15)
        backs(s,D,3,[(0.9,2.2),(3.4,4.6)]);s.done()
    }

    // MARK: By Victoria Mead

    /// Two shops of the 1960s in brown brick: the barber's and a smaller one.
    static func parade(_ w:World,_ id:Int) {
        let s=Shell(w,id,P(511.4,489.94),P(503.53,481.55)), f=s.f, D=7.6, eave=5.35, k=7.2
        wall(s,0,s.w,-0.7,eave,brown);shell(s,eave,D,brown,brown,brown)
        s.roof(eave,6.25,D,0x5a5550,brown,over:0.35);s.rear(D,brown,0x5a5550)
        f.box(s.w/2,0.32,s.w+0.1,0.06,eave-0.32,eave-0.08,joinery)
        for x in [1.95,5.75,9.55] {s.casement(x,2.3,3.45,4.65,3,1,1,joinery)}
        // The barber's, with its door in the middle and a striped post at the end.
        s.fascia(0.15,k,2.45,3.05,0x1b1c1e,"GOLDEN SCISSORS",0xd8b45a,cornice:0x2b2c2f)
        s.display(0.45,3.15,0.55,2.4,2,0x1b1c1e,.home,riser:0x1b1c1e);s.display(4.25,k-0.1,0.55,2.4,2,0x1b1c1e,.home,riser:0x1b1c1e)
        s.door(3.7,0.95,2.38,0x1b1c1e,0x1b1c1e,glazed:0.4,light:false,room:.home)
        f.box(0.24,0.08,0.3,0.18,-0.5,2.45,0xeeeae0)
        for i in 0..<9 {let y=0.05+Double(i)*0.26;s.board(P(0.12,y),P(0.36,y+0.16),0.18,0.09,0.01,i%3==2 ? 0x2b4a8c:0xb3202a)}
        s.fascia(k+0.25,s.w-0.15,2.5,3.0,0xa9c4d4,cornice:0xdfe8ec)
        s.display(k+0.35,s.w-1.4,0.55,2.45,2,joinery,.home,riser:0xc4d4dc);s.door(s.w-0.85,0.92,2.42,joinery,joinery,glazed:0.5,light:false,room:.home)
        for x in [1.2,3.1,6.2,8.4,10.6] {
            f.box(x,0.95,0.16,0.16,-0.3,0.85,0x6b543c);w.obstacles.append((f.point(x,0.95),0.14))
        }
        s.pipe(k+0.1,3.1,eave-0.3)
        s.done()
    }
    /// No. 48: brown brick behind ivy, with two gables, blue sashes and an arched
    /// porch, and the cream shop that joins its right end.
    static func gablesInIvy(_ w:World,_ id:Int) {
        let s=Shell(w,id,P(508.7,470.75),P(519.36,481.97)), f=s.f, D=7.1, eave=4.85, k=11.2, blue=0x2b4a78
        wall(s,0,k,-0.7,eave,brown);wall(s,k,s.w,-0.7,eave,cream);shell(s,eave,D,brown,cream,brown)
        slopes(s,0,s.w,eave,6.9,D,slate,brown);f.box((k+s.w)/2,0.1,s.w-k,0.12,eave-0.12,eave,dark)
        for x in [2.0,k-2.0] {
            s.gable(x-1.75,x+1.75,eave,7.0,D/2,slate,brown,boards:0x3a3431,z:0.02,over:0.2)
            sash(s,x,1.2,3.25,4.65,2,2,blue,lintel:stone);sash(s,x,1.35,0.8,2.25,2,2,blue,lintel:stone)
        }
        let c=k/2
        sash(s,c,0.95,3.35,4.55,2,2,blue,lintel:stone)
        // The arched porch, standing a metre forward.
        f.box(c-0.85,0.5,0.35,1.0,-0.5,2.6,brown);f.box(c+0.85,0.5,0.35,1.0,-0.5,2.6,brown)
        f.box(c,0.5,2.05,1.0,2.55,2.95,brown);f.box(c,0.5,2.2,1.12,2.95,3.05,stone);f.arch(c,1.02,2.0,0.68,0.55,0.2,stone)
        s.door(c,0.95,2.2,blue,blue,light:false)
        for (x0,x1,lo,hi) in [(0.1,1.2,-0.1,5.3),(2.85,4.3,0.2,4.9),(k-4.3,k-2.85,0.2,4.9),(k-1.15,k-0.05,-0.1,5.3)] {StAndrewsWellington.ivy(s,x0,x1,lo,hi,110)}
        railings(s,[(0.1,c-0.7),(c+0.7,k)],2.1,1.05)
        // The shop.
        for x in [k+1.2,s.w-1.2] {sash(s,x,0.95,3.3,4.5,2,2)}
        s.fascia(k+0.1,s.w-0.1,2.4,2.9,0xd9702c,cornice:0xe58a48)
        s.display(k+0.2,s.w-1.4,0.55,2.35,2,0xd9702c,.home,riser:0xd9702c);s.door(s.w-0.75,0.92,2.32,0xd9702c,0xd9702c,glazed:0.5,light:false,room:.home)
        s.chimney(0.4,D/2,6.4,8.2,2);s.chimney(k,D/2,6.4,8.2,2)
        s.done()
        // The wing behind the shop.
        let r=Shell(w,id,s.f.point(7.05,-D),s.f.point(s.w,-D)), deep=7.2
        r.walls(3.6,deep,brown);r.roof(3.6,5.2,deep,slate,brown);r.done()
    }

    // MARK: Ground

    static func ground(_ w:World) {
        // Gravel in front of the white cottages, and paving at the barber's.
        LocalStreets.pave(w,[(92.0,-2.0),(102.4,-1.9),(102.4,2.08),(92.0,2.08)].map{ParkStreet.at($0.0,$0.1)},0.152,0xd3c2a3,.stone)
        let u=normalize(P(503.53,481.55)-P(511.4,489.94)), n=P(-u.y,u.x), a=P(511.4,489.94)
        LocalStreets.pave(w,[a,a+u*11.5,a+u*11.5+n*1.15,a+n*1.15],0.19,0xaba18e,.stone)
    }
}
