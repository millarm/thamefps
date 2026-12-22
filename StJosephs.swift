import Cocoa
import simd

/// St Joseph's Catholic Church and primary school, Brook Lane. Heights are
/// above 69.89 m. The church's own axes run along its ridge, with d increasing
/// towards the sanctuary. Its road front is the high x side.
enum StJosephs {
    typealias Block=School.Block
    static let church=97682968, school=168207203, annexe=152660478, cabin=152403605
    static let main=School.Frame(origin:P(-329,-101),u:normalize(P(0.88895422,0.45799607)))
    private static let turned=[
        school:School.Frame(origin:P(-367,-60),u:normalize(P(0.88782707,0.46017724))),
        annexe:School.Frame(origin:P(-324,-61),u:normalize(P(0.88111919,0.47289425))),
        cabin:School.Frame(origin:P(-400,-52),u:normalize(P(0.75550233,0.65514596)))]
    /// The mapped school stops short of its south-eastern wing.
    static let outlines:[Int:[P]]=[school:[P(-17,-12.2),P(13.6,-12.2),P(13.6,-5),P(7.3,-5),P(7.3,11.2),P(14,11.2),
                                           P(14,21.1),P(8.5,21.1),P(8.5,23.4),P(-6.7,23.4),P(-6.7,14.9),P(-17,14.9)]]
    /// Gabled windows: wall position x, centre d and half width.
    static let gables:[(x:Double,d:Double,half:Double)]=[(11.1,0.6,1.95),(11.1,6.4,1.95),(-5.2,0.6,1.95),(-5.2,6.4,1.95),(7.8,-16.2,2.35)]
    private static let wing=[P(-6.7,2.2),P(14,4.1)]
    static let blocks:[Block]=[
        Block(church,-5.2,11.1,-6.1,13.1,0.25,.church,across:true,[P(-5.2,2.75),P(2.85,9.4),P(11.1,2.6)]),
        Block(church,-0.5,6,13.1,15.95,0.25,.church,across:true,[P(-0.5,3.6),P(2.75,6.15),P(6,3.55)]),
        Block(church,-6.1,7.8,-21.8,-6.1,0.25,.church,across:true,[P(-6.1,2.5),P(0.9,8.05),P(7.8,2.5)]),
        Block(church,-11.9,-2.6,-13.3,-4.9,0.25,.church,across:false,[P(-13.3,2.55),P(-9.1,6.15),P(-4.9,2.55)]),
        Block(school,-17,7.3,-12.2,14.9,2.45,-0.75,.steel),
        Block(school,-12.8,-2,-11.4,4.4,3.2,-0.75,.steel),
        Block(school,7.3,13.6,-12.2,-5,2.35,-0.75,.steel),
        Block(school,-6.7,14,14.9,21.1,-0.75,.modern,across:true,wing),
        Block(school,-6.7,8.5,21.1,23.4,-0.75,.modern,across:true,wing),
        Block(school,7.3,14,11.2,14.9,-0.75,.modern,across:true,wing),
        Block(annexe,-8.7,1.6,-12,-4.4,-0.1,.slate,across:false,[P(-12,3.0),P(-8.1,4.5),P(-4.4,3.25)]),
        Block(annexe,-8.7,1.6,-8,4,-0.1,.slate,across:true,[P(-8.7,2.45),P(-3.4,4.35),P(1.6,2.5)]),
        Block(annexe,-8.7,1.6,0,8.5,-0.1,.slate,across:false,[P(0,3.1),P(3.7,4.5),P(8.5,2.75)]),
        Block(annexe,1.6,7.9,2.5,8.5,-0.1,.slate,across:false,[P(2.5,2.65),P(5.3,3.7),P(8.5,2.75)]),
        Block(cabin,-8.1,9.1,-4.5,4.8,2.05,-1.3,.cabin)]+gables.map{g in
            let road=g.x>0, inner=g.x==7.8 ? 3.8:road ? 7.3:-1.6
            return Block(church,road ? inner:g.x,road ? g.x:inner,g.d-g.half,g.d+g.half,0.25,.church,across:false,
                         [P(g.d-g.half,3.15),P(g.d,5.5),P(g.d+g.half,3.15)])
        }
    static let site=School.Site(name:"St Joseph's Church and School",datum:69.89,main:main,blocks:blocks,turned:turned,outlines:outlines)

    /// Low clipped hedges along the road front.
    static var beds:[World.Verge] {
        (stride(from:-19.0,through:12.5,by:0.75).filter{!($0 > -10.2 && $0 < -6.4)}).map{d in
            let p=main.at((d < -6 ? 7.8:11.1)+1.15,d)
            return World.Verge([p.x,p.y,0.52,0.36,main.w.x,main.w.y])
        }
    }

    static func check(_ world:World) throws {
        let y=site.datum-world.survey.datum
        for (id,x,d,h) in [(church,2.85,8.0,9.4),(church,0.9,-15,8.05),(church,-9,-9.1,6.15),(church,2.75,15,6.15),(church,9.8,0.6,5.5),
                           (school,-8,-4,3.2),(school,3,8,2.45),(school,3,18,3.09),(annexe,-3.4,-8.1,4.5),(annexe,5,5.3,3.7),(cabin,0,0,2.05)] {
            let p=site.frame(id).at(x,d+0.02), hit=world.contact(v(p,y+20),v(p,y+0.5))
            precondition(!world.clear(p) && hit != nil && abs(hit!.point.y-y-h)<0.13,"St Joseph's roof \(id) \(x) \(d) \(String(describing:hit))")
        }
        for (x,d,h,kind) in [(11.1,0.35,2.0,SurfaceKind.glass),(11.1,3.5,1.6,.stone),(7.8,-13.3,0.9,.stone)] {
            let hit=world.contact(v(main.at(x+2,d),y+h),v(main.at(x-2,d),y+h))
            precondition(hit?.material==kind,"St Joseph's wall \(x) \(d) \(String(describing:hit))")
        }
        if CommandLine.arguments.contains("--render") {try site.save("josephs")}
        print("Validated St Joseph's Church and School: \(blocks.count) blocks, eleven roof heights and three wall finishes")
    }
}

extension World {
    /// Details from photographs of the road front, repeated on the hidden side.
    func stJosephs(_ m:Batch,_ collect:(SurfaceKind)->Void) {
        typealias J=StJosephs
        let base=0.25, glass=0x344451, timber=0x3c2c25, grey=0x4b4f54, iron=0x33302f, slate=0x4d5154, white=0xe9e8e2
        let road=Front(m,J.main.at(11.1,13.1),-J.main.w), hall=Front(m,J.main.at(7.8,-6.1),-J.main.w)
        let back=Front(m,J.main.at(-5.2,-6.1),J.main.w)

        // Pointed opening filled to the slope of its gable.
        func light(_ f:Front,_ x:Double,_ half:Double,_ sill:Double,_ spring:Double,_ apex:Double,_ bars:Int) {
            for (z,g,ink) in [(0.02,0.14,grey),(0.045,0.0,glass)] {
                let w=half+g,lo=sill-g,top=apex+g*1.5
                m.quad(f.pos(x-w,z,lo),f.pos(x+w,z,lo),f.pos(x+w,z,spring),f.pos(x-w,z,spring),ink)
                m.tri(f.pos(x-w,z,spring),f.pos(x+w,z,spring),f.pos(x,z,top),ink)
                collect(ink==glass ? .glass:.stone)
            }
            func head(_ t:Double)->Double {spring+(apex-spring)*(1-abs(t)/half)}
            for i in 0...bars {
                let t=half*(Double(i)*2/Double(bars)-1)
                f.rod(f.pos(x+t,0.07,sill),f.pos(x+t,0.07,max(spring,head(t)-0.25)),0.04,timber,5)
            }
            for s in [-1.0,1.0] {
                f.rod(f.pos(x+s*half,0.07,spring),f.pos(x,0.07,apex),0.045,timber,5)
                if bars>2 {f.rod(f.pos(x+s*half/3,0.07,spring),f.pos(x-s*half*0.36,0.07,head(half*0.36)),0.035,timber,5)}
            }
            f.box(x,0.09,half*2+0.3,0.2,sill-0.13,sill,grey)
            collect(.metal)
        }
        func eaves(_ f:Front,_ a:Double,_ b:Double,_ h:Double) {
            f.box((a+b)/2,0.13,b-a,0.26,h-0.12,h+0.03,iron)
        }
        for g in J.gables {
            let f=g.x==11.1 ? road:g.x==7.8 ? hall:back
            let t=g.x==11.1 ? 13.1-g.d:g.x==7.8 ? -6.1-g.d:g.d+6.1
            light(f,t,g.half-0.4,base+0.75,base+2.75,4.85,3)
            // Slates run 0.35 m past the wall behind a timber bargeboard.
            for s in [-1.0,1.0] {
                let a=f.pos(t+s*(g.half+0.12),0,3.03),b=f.pos(t,0,5.53),c=f.pos(t,0.35,5.53),d=f.pos(t+s*(g.half+0.12),0.35,3.03)
                if s<0 {m.quad(d,c,b,a,slate);m.quad(a,b,c,d,timber)} else {m.quad(a,b,c,d,slate);m.quad(d,c,b,a,timber)}
                f.rod(f.pos(t+s*(g.half+0.12),0.35,2.95),f.pos(t,0.35,5.45),0.075,timber,4)
            }
            collect(.stone)
        }
        // Gutters stop at the gabled windows.
        for (a,b) in [(0.0,4.75),(8.65,10.55),(14.45,19.2)] {eaves(road,a,b,2.6)}
        for (a,b) in [(0.0,7.75),(12.45,15.7)] {eaves(hall,a,b,2.5)}
        for (a,b) in [(1.2,4.75),(8.65,10.55),(14.45,19.2)] {eaves(back,a,b,2.75)}
        for t in [0.3,18.9] {road.rod(road.pos(t,0.12,0),road.pos(t,0.12,2.5),0.045,iron)}
        collect(.metal)

        // Glazed entrance under the deep eaves, with panelled timber doors.
        hall.box(2.15,0.02,3.9,0.05,base,2.38,0x25282b)
        collect(.metal)
        for x in [0.8,3.6] {hall.panel(x,0.05,0.8,base+0.25,2.25,glass)}
        collect(.glass)
        for s in [-1.0,1.0] {
            hall.box(2.2+s*0.48,0.07,0.9,0.07,base,2.25,0x5b3f30)
            for i in 0..<3 {hall.panel(2.2+s*0.48+Double(i-1)*0.25,0.11,0.15,base+0.8,2.05,glass)}
        }
        hall.box(4.3,0.12,0.45,0.28,0,2.45,0x985a43)
        // Sign beside the entrance.
        hall.box(6.0,0.06,1.6,0.06,1.35,1.85,0xa3202c)
        hall.sign("ST. JOSEPH'S",1.0,0.14,0.095,1.70,white,6.0)
        hall.sign("CATHOLIC CHURCH",1.35,0.13,0.095,1.50,white,6.0)
        collect(.metal)
        // Nave gable beside the entrance, then the far ends and rear entrance arm.
        let north=Front(m,J.main.at(11.1,-6.1),-J.main.u), south=Front(m,J.main.at(-5.2,13.1),J.main.u)
        light(north,1.75,0.45,base+0.75,2.35,3.05,2)
        light(south,2.4,0.45,base+0.9,2.3,3.0,2);light(south,14.0,0.45,base+0.9,2.3,3.0,2)
        light(Front(m,J.main.at(-11.9,-13.3),J.main.w),4.2,1.1,base+0.6,2.6,4.2,2)
        light(Front(m,J.main.at(7.8,-21.8),-J.main.u),6.9,1.5,base+0.75,2.9,4.9,3)

        // Timbered gable where the nave rises above the hall, with a square light set on its corner.
        let apex=8.25
        m.tri(north.pos(apex-1.95,0.04,7.81),north.pos(apex+1.95,0.04,7.81),north.pos(apex,0.04,9.35),white)
        for (a,b) in [(P(-1.95,7.85),P(1.95,7.85)),(P(-1.95,7.85),P(0,9.38)),(P(1.95,7.85),P(0,9.38)),(P(-0.62,7.85),P(-0.62,8.85)),(P(0.62,7.85),P(0.62,8.85))] {
            north.rod(north.pos(apex+a.x,0.07,a.y),north.pos(apex+b.x,0.07,b.y),0.07,timber,4)
        }
        collect(.stone)
        for f in [north,south] {
            let x=f.origin==north.origin ? apex:8.05, y=f.origin==north.origin ? 8.42:7.5
            m.quad(f.pos(x-0.5,0.09,y),f.pos(x,0.09,y-0.5),f.pos(x+0.5,0.09,y),f.pos(x,0.09,y+0.5),glass)
        }
        collect(.glass)
        // Verges on the free ends of the nave.
        for (f,x) in [(north,8.25),(south,8.05)] {
            f.rod(f.pos(-0.1,0.08,2.55),f.pos(x,0.08,9.42),0.08,iron,4)
            f.rod(f.pos(16.4,0.08,2.62),f.pos(x,0.08,9.42),0.08,iron,4)
        }
        collect(.metal)
        // Flèche near the sanctuary end of the ridge.
        let f=Front(m,J.main.at(2.85,10.6),J.main.w)
        f.box(0,0,0.95,0.95,8.8,10.35,0x6a4535)
        f.box(0,0,1.15,1.15,10.35,10.45,grey)
        let top=f.pos(0,0,13.1),rim=[f.pos(-0.55,-0.55,10.45),f.pos(0.55,-0.55,10.45),f.pos(0.55,0.55,10.45),f.pos(-0.55,0.55,10.45)]
        for i in 0..<4 {
            let a=rim[i],b=rim[(i+1)%4], n=cross(b-a,top-a), mid=(a+b)/2-f.pos(0,0,10.45)
            if dot(n,mid)>0 {m.tri(a,b,top,0x5b5f61)} else {m.tri(b,a,top,0x5b5f61)}
        }
        f.rod(top-V(0,0.1,0),top+V(0,0.75,0),0.025,0xb59a58,5)
        f.rod(f.pos(-0.2,0,13.6),f.pos(0.2,0,13.6),0.025,0xb59a58,5)
        collect(.metal)
    }
}
