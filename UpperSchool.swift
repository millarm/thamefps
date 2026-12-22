import Cocoa
import simd

/// Lord Williams's Upper School, Oxford Road. x runs east-north-east along the
/// 1879 range. Heights are above 72.39 m. The ground falls about 5 m from the
/// old school to the southern classrooms.
enum UpperSchool {
    typealias Block=School.Block
    static let main=School.Frame(origin:P(-870,80),u:normalize(P(0.9113104451860713,-0.41171989567516)))
    static let square=School.Frame(origin:main.at(-55.5,55.95),u:normalize(main.u*0.9713-main.w*0.2379))
    static func at(_ x:Double,_ d:Double)->P {main.at(x,d)}
    static let old=168205992, tiled=168206002, science=168206004, tall=729719312

    private static let range=[P(-83.2,8.9),P(-77,15.1),P(-72.9,10.7)]
    private static let assembly=[P(-87.4,10.3),P(-83.2,14.2),P(-78.6,11.3),P(-77.7,11.2)]
    static let blocks:[Block]=[
        // Original school of 1879: master's house, long range and south wing.
        Block(old,-55.1,-50.3,-80.2,-73,4,.victorian,across:false,[P(-80.2,12.9),P(-76.8,15.6),P(-73,12.6)]),
        Block(old,-50.3,-44.6,-80.2,-73,4,.victorian,across:true,[P(-50.3,12.6),P(-47.45,15.7),P(-44.6,12.6)]),
        Block(old,-51.3,-44.8,-101.4,-80.2,4,.victorian,across:true,[P(-51.3,12.4),P(-48.7,15.6),P(-44.8,11.3)]),
        Block(old,-46,-40,-98.6,-93.6,4,.victorian,across:false,[P(-98.6,13.9),P(-97.5,14.9),P(-93.6,11.1)]),
        Block(old,-44.8,-40,-93.6,-80.2,4,.victorian,across:true,[P(-44.8,9.5),P(-40,8.6)]),
        Block(old,-44.6,-36.1,-80.2,-73,4,.victorian,across:false,range),
        Block(old,-36.1,-31.4,-83.2,-73,4,.victorian,across:false,range),
        Block(old,-31.4,-27.1,-83.2,-73,4,.victorian,across:true,[P(-31.4,12.1),P(-29.25,14.6),P(-27.1,12.1)]),
        Block(old,-27.1,-19.2,-87.4,-64.8,4,.victorian,across:true,[P(-27.1,11.3),P(-23.2,15.3),P(-19.2,10.7)]),
        Block(old,-19.2,-11.9,-87.4,-79.6,3.6,.victorian,across:false,assembly),
        Block(old,-11.9,2.1,-87.4,-77.7,3.6,.victorian,across:false,assembly),
        Block(old,2.1,3.1,-82,-77.7,3.5,.victorian,across:false,assembly),
        Block(old,-30.9,-22.1,-95.5,-83.1,7.1,3.8,.plain),
        Block(old,-19.2,-11.7,-79.6,-68.9,3.6,.victorian,across:false,[P(-79.6,7.1),P(-74.2,6.8),P(-71.4,8.2),P(-68.9,6.9)]),
        Block(old,-1.3,3.1,-77.7,-73.3,11.2,3.4,.victorian),
        Block(old,3.1,10.3,-76.4,-64.4,3,.victorian,across:true,[P(3.1,9.1),P(5.7,11),P(9.4,8),P(10.3,8.1)]),
        // Flat-roofed classrooms added to the east.
        Block(old,2.1,26,-92.4,-82,9.7,3,.band),
        Block(old,13.2,16,-88.6,-85.9,11.7,3,.plain),
        Block(old,3.1,11,-82,-76.4,7.1,3,.plain),
        Block(old,11,16.5,-82,-75.8,9.3,3,.band),
        Block(old,10.3,22,-75.8,-60.2,9.35,2.7,.band),
        Block(old,4.1,22,-60.2,-57.2,9.35,2.7,.band),
        Block(old,4.1,15.6,-57.2,-46.1,9.35,2.7,.band),
        // Main teaching block with its glazed link and pyramid-roofed rooms.
        Block(old,13.5,66,-46.1,-37.1,8.25,0.6,.modern),
        Block(old,66,68.8,-42.1,-37.1,8.25,0.6,.modern),
        Block(old,45.1,66,-58.3,-46.1,8.25,1.8,.modern),
        Block(old,45.1,66,-62.3,-58.3,7.2,1.8,.modern),
        Block(old,45.1,51.9,-64.1,-62.3,4.4,1.8,.sixties),
        Block(old,62.4,66,-65,-58,10.2,1.6,.plain),
        Block(old,51.9,62.4,-74.8,-62.3,5.05,1.7,.sixties),
        Block(old,62.4,71.5,-70.7,-62.2,5.05,1.5,.sixties),
        Block(old,66,78.6,-62.2,-42.1,6.15,1.3,.sixties),
        Block(old,65,68.8,-37.1,-26.7,3.7,0.3,.link),
        Block(old,50.3,65.2,-29,-11.4,0.2,.slate,across:true,[P(0,3.35),P(1,6.4)],shape:.pyramid),
        Block(old,65.2,77.7,-26.7,-14.6,4.3,0.3,.sixties),
        // Single-storey classrooms with facing monopitch roofs.
        Block(tiled,59.2,64.9,-7.4,9.1,-1,.tiled,across:true,[P(59.2,3.1),P(64.9,4.35)]),
        Block(tiled,64.9,75.2,-10.5,7.6,-1,.tiled,across:true,[P(64.9,3.25),P(75.2,2.2)]),
        Block(tiled,75.2,83.3,-10.5,-1.3,2.25,-1,.sixties),
        Block(tiled,49.4,55.3,7.3,14,1.75,-1.2,.sixties),
        Block(tiled,55.3,68.1,9.1,16.8,1.9,-1.2,.sixties),
        Block(tiled,68.1,83.4,7.6,15.6,-1.2,.tiled,across:false,[P(7.6,3.5),P(15.6,2.1)]),
        Block(tiled,68.1,83.4,15.6,25.8,-1.2,.tiled,across:false,[P(15.6,3.4),P(25.8,1.6)]),
        Block(tiled,51.3,57.3,16.8,32.6,-1.3,.tiled,across:true,[P(51.3,1.7),P(57.3,3)]),
        Block(tiled,57.3,68.1,16.8,32.7,1.9,-1.3,.sixties),
        Block(tiled,42.7,49.8,32.6,49,-1.4,.tiled,across:true,[P(42.7,1.75),P(49.8,3)]),
        Block(tiled,49.8,60.1,32.6,48.5,1.9,-1.4,.sixties),
        Block(tiled,49.8,57.8,48.5,56.5,2.1,-1.4,.sixties),
        Block(tiled,42.7,49.8,49,61.9,-1.4,.tiled,across:true,[P(42.7,2.2),P(49.8,3.25)]),
        Block(tiled,49.8,57.8,56.5,61.9,-1.4,.tiled,across:false,[P(56.5,3.25),P(61.9,2.1)]),
        Block(tiled,57.8,83.8,50.4,61.9,-1.4,.tiled,across:false,[P(50.4,4.5),P(61.9,2.1)]),
        Block(tiled,73,83.7,38.6,50.4,-1.4,.tiled,across:false,[P(38.6,4.45),P(50.4,2.35)]),
        // Science block and the rooms wrapped around its two courts.
        Block(science,-23.4,-2.4,14.6,25.8,-1.4,.science,across:false,[P(14.6,6.05),P(18.9,7.3),P(25.8,5.9)]),
        Block(science,-2.4,17.7,14.5,23.1,-1.4,.science,across:false,[P(14.5,5.5),P(19,6.7),P(23.1,5.6)]),
        Block(science,17.7,18.3,14.5,23.1,1.8,-1.4,.plain),
        Block(science,-2.4,-0.1,23.1,25.8,2.3,-1.4,.plain),
        Block(science,-2.3,8.5,3.4,14.5,-1.3,.science,across:true,[P(-2.3,5.1),P(3.9,6.65),P(8.5,5.45)]),
        Block(science,-0.1,8.7,23.1,34.5,-1.4,.tiled,across:true,[P(-0.1,1.3),P(8.7,4.6)]),
        Block(science,-0.1,8.7,34.5,44.6,-1.4,.tiled,across:true,[P(0,1.3),P(1,4.6)],shape:.corner),
        Block(science,8.7,18.3,34.5,44.6,-1.4,.tiled,across:false,[P(34.5,4.6),P(44.6,1.3)]),
        Block(science,8.7,18.3,23.1,34.5,1.7,-1.4,.plain),
        Block(science,18.3,28.4,14.6,24,1.8,-1.4,.plain),
        Block(science,28.4,37.4,14.6,24,-1.4,.tiled,across:true,[P(28.4,4.75),P(37.4,1.5)]),
        Block(science,28.4,37.4,24,33.4,-1.4,.tiled,across:false,[P(0,1.5),P(1,4.75)],shape:.corner),
        Block(science,18.3,28.4,24,33.4,-1.4,.tiled,across:false,[P(24,4.75),P(33.4,1.5)]),
        Block(tall,-27.5,-14.6,30.1,52.1,-1.4,.science,across:true,[P(-27.5,6.1),P(-14.6,9.2)]),
        Block(tall,-14.6,-12.8,30.1,52.1,6.65,-1.4,.science),
        // Smaller buildings around the southern and western edges.
        Block(168205991,8.8,36.6,49.1,61.8,-1.6,.tiled,across:false,[P(49.1,1.4),P(54.7,3.7),P(61.8,0.9)]),
        Block(168205991,17.9,27.8,61.8,67.1,-1.6,.tiled,across:false,[P(61.8,1.6),P(65.5,3.1),P(67.1,2.3)]),
        Block(168206688,-57,-44,-10.1,2,0.8,.slate,across:false,[P(-10.1,4.5),P(-4.8,6.9),P(2,3.9)]),
        Block(168206688,-67.4,-57,-10.8,1.6,4.1,0.7,.sixties),
        Block(168206688,-72.1,-67.4,-10.6,1.3,0.7,.slate,across:false,[P(-10.6,4.3),P(-6.1,6.35),P(1.3,3.7)]),
        Block(168206688,-64.2,-56.2,-19,-10.8,1.1,.slate,across:false,[P(-19,4.4),P(-15.3,6.5),P(-10.8,4.6)]),
        Block(168206688,-61.5,-48.7,1.8,7.9,0.2,.slate,across:false,[P(1.8,4),P(7.9,2.5)]),
        Block(168206000,-7,7,-6.28,6.28,4.35,-1.5,.plain),
        Block(168206690,13.1,30.4,73.5,81.2,1.6,-1.9,.cabin),
        Block(331926937,-0.6,8.6,68.5,81.5,0.85,-1.85,.cabin)]
    static let site=School.Site(name:"Lord Williams's Upper School",datum:72.385498046875,main:main,blocks:blocks,turned:[168206000:square])

    /// South walls drawn from the school's own photographs.
    static func photographed(_ k:Block)->Bool {
        k.id==old && ((k.d.upperBound == -73 && k.x.upperBound<0) || k.d.upperBound == -37.1)
    }

    static func check(_ world:World) throws {
        let y=site.datum-world.survey.datum
        for (x,d,h) in [(-40.0,-77.0,15.1),(-23.2,-70,15.3),(-10,-83.2,14.2),(15,-65,9.35),(30,-42,8.25),(57.75,-20.2,6.4),
                        (62,0,3.72),(65,50.4,4.5),(-15,18.9,7.3),(-20,40,7.9),(20,54.7,3.7),(-50,-4.8,6.9)] {
            let p=at(x,d+0.02), hit=world.contact(v(p,y+20),v(p,y+0.5))
            precondition(!world.clear(p) && hit != nil && abs(hit!.point.y-y-h)<0.15,"Upper School roof \(x) \(d) \(String(describing:hit))")
        }
        // Science gable, glazed link, attic lights and the brickwork beside them.
        for (a,b,h,kind) in [(P(-27,20),P(-22,20),0.2,SurfaceKind.glass),(P(61,-32),P(67,-32),2.2,.glass),
                             (P(-47.7,-70),P(-47.7,-75),5.3,.glass),(P(-49.8,-70),P(-49.8,-75),7.5,.stone)] {
            let hit=world.contact(v(at(a.x,a.y),y+h),v(at(b.x,b.y),y+h))
            precondition(hit?.material==kind,"Upper School wall \(a) \(String(describing:hit))")
        }
        if CommandLine.arguments.contains("--render") {
            try site.export().write(to:URL(fileURLWithPath:"build/upper-school-roofs.json"))
        }
        print("Validated Lord Williams's Upper School: \(blocks.count) blocks, twelve roof heights and four wall finishes")
    }
}

extension World {
    /// Terraces and playgrounds between the teaching blocks.
    func upperSchoolYards() {
        func rect(_ x0:Double,_ x1:Double,_ d0:Double,_ d1:Double,_ tint:Int) {
            let p=UpperSchool.at
            surface([p(x0,d0),p(x1,d0),p(x1,d1),p(x0,d1)],0.024,tint)
        }
        rect(19,50.2,-36.9,-26,0x67696a)
        rect(40,59.1,-26,7.2,0x67696a)
        rect(18.5,42.6,34,48.8,0x67696a)
        rect(-12.6,-0.3,26,56,0x67696a)
    }

    /// Mullioned window in a dressed stone surround.
    func stoneWindow(_ f:Front,_ x:Double,_ w:Double,_ lo:Double,_ hi:Double,_ lights:Int,_ collect:(SurfaceKind)->Void,z:Double=0) {
        let stone=0xcdbd98, white=0xeceae2
        f.box(x,z+0.02,w+0.42,0.09,lo-0.2,hi+0.22,stone)
        // Alternate blocks tie the surround into the brickwork.
        var y=lo-0.05, wide=true
        while y+0.3<hi+0.2 {
            for s in [-1.0,1.0] where wide {f.box(x+s*(w/2+0.24),z+0.018,0.2,0.08,y,y+0.3,stone)}
            y+=0.3;wide.toggle()
        }
        collect(.stone)
        f.panel(x,z+0.075,w,lo,hi,0x344451)
        collect(.glass)
        for i in 0...lights {f.box(x-w/2+w*Double(i)/Double(lights),z+0.08,0.1,0.07,lo,hi,stone)}
        if hi-lo>1.4 {f.box(x,z+0.08,w,0.07,lo+(hi-lo)*0.62,lo+(hi-lo)*0.62+0.1,stone)}
        collect(.stone)
        for i in 0..<lights {
            let c=x-w/2+w*(Double(i)+0.5)/Double(lights), g=w/Double(lights)-0.1
            for s in [-1.0,1.0] {f.box(c+s*(g/2-0.025),z+0.085,0.05,0.03,lo,hi,white)}
            f.box(c,z+0.085,g,0.03,lo,lo+0.05,white)
            f.box(c,z+0.085,g,0.03,(lo+hi)/2-0.12,(lo+hi)/2-0.08,white)
        }
        collect(.metal)
    }

    /// Grey cladding between brick piers with black window bands on two floors.
    func scienceWall(_ f:Front,_ k:School.Block,_ side:Int,_ from:Double,_ to:Double,_ base:Double,_ eave:Double,
                     _ panes:(Front,Double,Double,Double,Double,Double,Int,Int?)->Void,_ collect:(SurfaceKind)->Void) {
        let clear=to-from, black=0x23282c
        let pale=side==3 ? 0x9b9f9f:0x737a81, pier=min(1.5,clear/6)
        guard clear>3 else {return}
        for (s,e) in School.cuts(k,side,from+pier,to-pier) {
            let a=School.height(k,side,s)-0.2,c=School.height(k,side,e)-0.2
            f.m.quad(f.pos(s,0.02,base-0.1),f.pos(e,0.02,base-0.1),f.pos(e,0.02,c),f.pos(s,0.02,a),pale)
        }
        collect(.metal)
        let bays=max(1,Int((clear-2*pier)/8.5)), pitch=(clear-2*pier)/Double(bays)
        for j in 0..<bays {
            let x0=from+pier+pitch*Double(j)+0.3, x1=x0+pitch-0.6
            panes(f,x0,x1,base+0.3,base+2.5,1.1,black,nil)
            panes(f,x0,x1,base+4.1,base+min(5.9,eave-0.6),1.1,black,nil)
            // Sunshade over the ground-floor glazing.
            if side==3 || side==0 {f.box((x0+x1)/2,0.4,x1-x0,0.7,base+2.62,base+2.68,0xb9c0c4)}
        }
        for i in 1..<max(2,Int(clear/2.4)) {
            let x=from+clear*Double(i)/Double(max(2,Int(clear/2.4)))
            if x>from+pier+0.2 && x<to-pier-0.2 {f.box(x,0.025,0.03,0.02,base+2.75,base+4,0x5a6167)}
        }
        collect(.metal)
    }

    func upperSchool(_ b:Building,_ m:Batch,_ panes:(Front,Double,Double,Double,Double,Double,Int,Int?)->Void,_ collect:(SurfaceKind)->Void) {
        guard b.id==UpperSchool.old else {return}
        typealias U=UpperSchool
        let u=U.main.u, stone=0xcdbd98, brick=0xa45a3d, iron=0x33302f, lead=0x5d6266, base=4.0
        func south(_ x:Double,_ d:Double)->Front {Front(m,U.at(x,d),u)}
        func course(_ x0:Double,_ x1:Double,_ y:Double,_ f:Front) {f.box((x0+x1)/2,0.05,x1-x0,0.12,y,y+0.12,0x8b5a45)}

        // Canted bay on the master's house.
        let f=south(0,-73)
        let mid = -52.75, half=1.75, deep=0.42
        for (lo,hi,skin) in [(base-1.2,base+0.55,brick),(base+0.55,base+3.3,stone),(base+3.3,base+4.1,brick),(base+4.1,base+6.7,stone),(base+6.7,base+7.3,brick)] {
            let q=[(mid-half,0.0),(mid-half+0.45,deep),(mid+half-0.45,deep),(mid+half,0.0)]
            for i in 0..<3 {
                m.quad(f.pos(q[i].0,q[i].1,lo),f.pos(q[i+1].0,q[i+1].1,lo),f.pos(q[i+1].0,q[i+1].1,hi),f.pos(q[i].0,q[i].1,hi),skin)
            }
            m.quad(f.pos(q[0].0,q[0].1,hi),f.pos(q[1].0,q[1].1,hi),f.pos(q[2].0,q[2].1,hi),f.pos(q[3].0,q[3].1,hi),stone)
        }
        collect(.stone)
        stoneWindow(f,mid,2.1,base+0.85,base+3.05,3,collect,z:deep)
        stoneWindow(f,mid,2.1,base+4.35,base+6.45,3,collect,z:deep)
        stoneWindow(f,mid,1.3,base+7.6,base+8.3,2,collect)
        // Stepped gable with its attic lights and ventilation slit.
        let gable = -47.45
        stoneWindow(f,gable,2.3,base+0.75,base+2.75,4,collect)
        stoneWindow(f,gable,1.75,base+4.15,base+5.95,3,collect)
        stoneWindow(f,gable,1.5,base+7.2,base+8.5,3,collect)
        f.panel(gable,0.03,0.14,base+9.7,base+10.5,iron)
        for x in [-42.6,-39.5,-36.4,-33.3] {
            stoneWindow(f,x,1.55,base+0.9,base+2.75,3,collect)
            stoneWindow(f,x,1.6,base+4.75,base+5.95,3,collect)
        }
        stoneWindow(f,-29.25,1.3,base+0.8,base+2.2,3,collect)
        stoneWindow(f,-29.25,1.3,base+4,base+5.4,3,collect)
        stoneWindow(f,-29.25,1.3,base+6.3,base+7.5,3,collect)
        f.panel(-29.25,0.03,0.12,base+8.9,base+9.6,iron)
        for (x0,x1) in [(-55.1,-50.3),(-50.3,-44.6),(-44.6,-27.1)] {
            course(x0,x1,base+3.65,f)
            if x0 < -45 {course(x0,x1,base+6.55,f)}
        }
        for x in [-50.4,-44.4,-40.9,-34.9] {f.rod(f.pos(x,0.12,base-0.3),f.pos(x,0.12,base+(x < -45 ? 8.4:6.5)),0.055,iron)}
        // Gable of the south wing.
        let wing=south(-23.2,-64.8)
        collect(.metal)
        stoneWindow(wing,0,2.1,base+0.8,base+2.6,3,collect)
        stoneWindow(wing,0,1.9,base+4.3,base+6.3,3,collect)
        wing.panel(0,0.03,0.12,base+8.4,base+9,iron)
        course(-3.9,3.9,base+3.65,wing)

        // Dressed copings along the gables.
        for (g,x0,xm,x1,lo,hi) in [(f,-50.3,-47.45,-44.6,12.6,15.7),(f,-31.4,-29.25,-27.1,12.1,14.6),(wing,-3.9,0,4.0,11.3,15.3)] {
            for (a,c,ya,yc) in [(x0,xm,lo,hi),(xm,x1,hi,lo)] {
                let t=0.16
                m.quad(g.pos(a,0.1,ya-0.05),g.pos(c,0.1,yc-0.05),g.pos(c,0.1,yc+t),g.pos(a,0.1,ya+t),stone)
                m.quad(g.pos(a,0.1,ya+t),g.pos(c,0.1,yc+t),g.pos(c,-0.25,yc+t),g.pos(a,-0.25,ya+t),stone)
            }
            for x in [x0+0.1,x1-0.1] {g.box(x,-0.02,0.42,0.42,lo-0.3,lo+0.35,stone)}
            g.box(xm,-0.08,0.3,0.32,hi+0.05,hi+0.6,stone)
        }
        // Chimneys, bell turret and the finial over the west wing.
        for (x,d,w,z,lo,hi) in [(-54.7,-77.6,0.75,1.5,12.5,18.2),(-49.7,-76.6,1.3,0.8,14.6,18.1),(-33,-77.4,1.4,0.8,14,17.2),(-24.9,-83.5,0.8,1.3,12.5,16.4)] {
            let c=south(x,d)
            c.box(0,0,w,z,lo,hi-0.45,brick)
            c.box(0,0,w+0.16,z+0.16,hi-0.45,hi-0.2,0xa3593b)
            c.box(0,0,w+0.04,z+0.04,hi-0.2,hi,0xb09a70)
            for s in [-0.25,0.25] {c.box(w>z ? s*w:0,w>z ? 0:s*z,0.24,0.24,hi,hi+0.38,0xb9724c)}
        }
        collect(.stone)
        let bell=south(-29.9,-78.6)
        bell.box(0,0,1.5,1.5,13.2,15.7,0x73574a)
        for x in [-0.6,0,0.6] {for z in [-0.6,0,0.6] where abs(x)+abs(z)>0.1 {bell.box(x,z,0.13,0.13,15.7,17,0x4a4038)}}
        bell.box(0,0,1.6,1.6,16.95,17.1,0x4a4038)
        bell.box(0,0,0.5,0.5,16.1,16.6,0x6d5a35)
        func spire(_ g:Front,_ r:Double,_ y:Double,_ h:Double,_ ink:Int) {
            let p=[g.pos(-r,r,y),g.pos(r,r,y),g.pos(r,-r,y),g.pos(-r,-r,y)], top=g.pos(0,0,y+h)
            for i in 0..<4 {m.tri(p[i],p[(i+1)%4],top,ink)}
        }
        spire(bell,1.05,17.05,1.9,0x68544d)
        bell.rod(bell.pos(0,0,18.9),bell.pos(0,0,19.5),0.03,iron)
        let vane=south(-48.2,-83.5)
        vane.box(0,0,0.7,0.7,15.2,16.1,lead)
        spire(vane,0.5,16.1,1.2,lead)
        vane.rod(vane.pos(0,0,17.2),vane.pos(0,0,18.8),0.03,iron)
        vane.rod(vane.pos(-0.4,0,18.3),vane.pos(0.4,0,18.3),0.025,iron)
        collect(.metal)

        // Main teaching block: canopy, glazed entrance and high strip windows.
        let g=south(0,-37.1), pale=0xe2e4e0, steel=0x59626a, floor=0.6
        for x in [21.0,23.2,25.4,27.6] {panes(g,x-0.55,x+0.55,floor+5.1,floor+6.2,1.2,pale,nil)}
        panes(g,31,41,floor+3.75,floor+7,1.25,steel,nil)
        panes(g,31.6,40.4,floor+0.1,floor+2.6,1.25,steel,nil)
        panes(g,43,64.4,floor+5.6,floor+6.9,1.5,steel,nil)
        g.box(35.5,0.7,30,1.5,floor+3.05,floor+3.45,0x3a3d40)
        for x in stride(from:21.5,through:49.5,by:4) {g.rod(g.pos(x,1.35,floor-0.6),g.pos(x,1.35,floor+3.05),0.06,0x3a3d40)}
        collect(.metal)
    }
}
