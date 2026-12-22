import Cocoa
import simd

/// Lord Williams's Lower School, Towersey Road. x runs east-south-east along
/// the ranges. Heights are above 75.39 m. Block edges follow the OSM outlines.
/// Roofs follow the 1 m EA surface.
enum LowerSchool {
    typealias Block=School.Block
    static let main=School.Frame(origin:P(1100,340),u:normalize(P(0.90990434,0.41481814)))
    static let youth=School.Frame(origin:main.at(57.75,-27.55),u:normalize(main.u+main.w))
    static func at(_ x:Double,_ d:Double)->P {main.at(x,d)}
    static let phoenix=105273495, sports=105274485, pavilion=105273344

    private static let north=[P(-57.2,5.0),P(-46.6,4.2),P(-42.8,3.4)]
    private static let link=[P(-43,3.9),P(-31.7,4.55)]
    private static let west=[P(-51.1,4.5),P(-35,3.4)]
    private static let assembly=[P(15.3,7.75),P(20,7.6),P(24,7.2),P(28,7.6),P(34.9,7.75)]
    private static let wings=[P(38.2,3.45),P(43.7,5.3),P(49.6,3.5),P(55.5,5.3),P(61.7,3.35),P(67.6,5.3),P(73,3.45)]
    static let blocks:[Block]=[
        // Former Wenman School range and the two-storey block behind the studio.
        Block(105273340,13.5,51.3,-42.8,-35,0.62,.range,across:false,[P(-42.8,7.45),P(-38.9,7.95),P(-35,7.45)]),
        Block(105273340,-19.5,-3.6,-43,-9.4,0,.sixties,across:true,[P(-19.5,6.2),P(-12,7.4),P(-3.6,6.1)]),
        Block(105273340,-36,-32.1,-44.6,-38.3,9.8,0,.plain),
        Block(105273340,-32.1,-19.5,-51.1,-35,0,.sixties,across:false,west),
        Block(105273340,-33.7,-32.1,-38.3,-35,3.5,0,.plain),
        Block(105273340,-23.8,-12.4,-57,-51.1,0,.sixties,across:false,[P(-57,4.95),P(-51.1,4.55)]),
        Block(105273340,-19.5,0,-51.1,-43,0,.sixties,across:false,[P(-51.1,4.5),P(-43,3.95)]),
        Block(105273340,0,5.3,-46.6,-43,0.3,.sixties,across:false,[P(-46.6,4.2),P(-43,3.95)]),
        Block(105273340,-3.6,8.9,-43,-31.7,0.2,.sixties,across:false,link),
        Block(105273340,8.9,13.5,-43,-36.4,0.4,.sixties,across:false,link),
        Block(105273340,5.3,25.6,-57,-42.8,0.6,.sixties,across:false,north),
        Block(105273340,25.6,39.9,-51.4,-42.8,0.6,.sixties,across:false,north),
        Block(105273340,39.9,51.3,-57.1,-42.8,0.62,.sixties,across:false,north),
        Block(105273340,51.3,59.6,-57.3,-39.2,0.62,.sixties,across:false,[P(-57.3,5.0),P(-46.6,4.2),P(-39.2,4.6)]),
        // Assembly hall, water tank and flat-roofed rooms.
        Block(105272654,15.3,22.9,-19.5,4.4,0.62,.hall,across:true,assembly),
        Block(105272654,22.9,29.2,-17,4.9,0.62,.hall,across:true,assembly),
        Block(105272654,29.2,34.9,-7.8,5.3,0.62,.hall,across:true,assembly),
        Block(105272654,18,21.6,-11,-7.4,10.5,0.62,.plain),
        Block(105272654,10.9,24,4.4,12.4,4.3,0.6,.sixties),
        Block(105272654,24,26.6,4.9,12.4,3.7,0.6,.sixties),
        Block(105272654,17.2,23.5,12.4,19.6,4.35,0.6,.sixties),
        Block(105272654,23.5,28.5,12.4,23.5,3.7,0.6,.sixties),
        Block(105272654,28.5,46.3,11.4,19.6,4.3,0.64,.sixties),
        Block(105272654,15.2,17.2,17,19.6,3.7,0.6,.sixties),
        Block(105272654,15.2,23.5,19.6,23.5,3.7,0.6,.sixties),
        Block(105272654,3.9,15.2,17.8,29.1,0.3,.sixties,across:true,[P(3.9,6.25),P(15.2,5.8)]),
        Block(105272654,15.2,20,23.5,27.9,3.7,0.5,.sixties),
        Block(105272654,18.2,20,27.9,32.7,3.7,0.5,.sixties),
        Block(105272654,20,29.5,23.5,32.7,4.9,0.5,.sixties),
        Block(105272654,28.5,32.7,19.6,23.5,4.0,0.6,.sixties),
        Block(105272654,29.5,32.7,23.5,32.8,3.7,0.6,.sixties),
        Block(105272654,32.7,41.8,19.6,34.1,4.35,0.6,.sixties),
        // Teaching block with a central strip of rooflights.
        Block(105272650,38.8,72.2,-16.1,-1.5,4.5,0.75,.sixties),
        // Pitched brick wings built in the 1990s expansion.
        Block(105272218,52.6,69.6,-1.5,14.5,0.82,.tiled,across:true,[P(52.6,3.7),P(61,6.1),P(69.6,3.55)]),
        Block(105272218,50.9,74.6,14.5,30.9,0.8,.tiled,across:true,[P(50.9,3.55),P(62.3,7.2),P(74.6,3.4)]),
        Block(105272218,50.9,62.6,30.9,40.5,0.8,.tiled,across:true,[P(50.9,3.6),P(62.6,7.2)]),
        Block(105272218,62.6,69,30.9,40.5,0.8,.tiled,across:true,[P(62.6,5.45),P(69,3.6)]),
        Block(105272218,48.5,50.9,36.9,40.5,3.5,0.75,.sixties),
        Block(105272218,38.2,73,40.5,69.4,0.75,.tiled,across:true,wings),
        Block(105272218,38.2,73,69.4,75.2,0.75,.tiled,across:true,[P(0,3.45),P(5.45,5.3)],shape:.hip),
        Block(pavilion,-6.73,6.73,-6.73,6.73,0.7,.tiled,across:true,[P(0,3.3),P(6.73,5.9)],shape:.pyramid),
        Block(phoenix,-23,0,-7,7.2,5.58,-0.12,.phoenix),
        Block(sports,-68.7,-34.1,34.6,64.1,-0.55,.sports,across:false,
              [P(34.6,5.0),P(38.7,6.3),P(41.3,6.92),P(43.7,7.5),P(46.2,8.1),P(48.7,8.6),P(51.5,8.82),
               P(53.9,8.8),P(56.5,8.52),P(59,8.1),P(61.5,7.55),P(64.1,6.9)]),
        // Youth centre, with its raised hall.
        Block(105274482,-64.3,-51.8,-49.5,-30.6,2.9,-0.2,.sixties),
        Block(105274482,-51.8,-47.6,-49.5,-33.9,2.9,-0.15,.sixties),
        Block(105274482,-47.6,-40.5,-49.5,-37.5,-0.1,.sixties,across:true,[P(-47.6,3.2),P(-40.5,3.95)]),
        Block(105274482,-61.8,-52.4,-44.5,-34.5,4.0,-0.2,.plain),
        Block(105274478,-49.5,-42.7,4.2,17.8,-0.35,.plain,across:true,[P(-49.5,2.7),P(-46.1,3.75),P(-42.7,2.7)]),
        Block(331926944,11.1,29.6,62.4,72,3.35,0.1,.cabin),
        Block(331926951,-61.2,-53,-23.2,-15.5,2.62,-0.3,.cabin),
        Block(331926952,-61.2,-53,-11.9,-5.5,2.62,-0.35,.cabin),
        Block(804723605,-41.8,-37.9,-10.1,-0.2,2.4,-0.3,.plain)]
    /// The south range's ridge runs back into the three wings.
    private static let valleys:[[V]]=[(43.7,49.6,55.5),(55.5,61.7,67.6)].map{[V($0.0,69.4,5.3),V($0.1,63.5,3.45),V($0.2,69.4,5.3)]}
    static let site=School.Site(name:"Lord Williams's Lower School",datum:75.385,main:main,blocks:blocks,
                                turned:[pavilion:youth],extra:[105272218:valleys])

    static func check(_ world:World) throws {
        let y=site.datum-world.survey.datum
        for (x,d,h) in [(-11.0,0.0,5.58),(-50,52,8.82),(30,-38.9,7.95),(-12,-25,7.4),(16,-15,7.73),
                        (43.7,55,5.3),(61.7,50,3.35),(62.3,20,7.2),(57.75,-27.55,5.9),(36,25,4.35)] {
            let p=at(x,d), hit=world.contact(v(p,y+14),v(p,y+1))
            precondition(!world.clear(p) && hit != nil && abs(hit!.point.y-y-h)<0.12,"School roof \(x) \(d) \(String(describing:hit))")
        }
        for (a,b,h,kind) in [(P(24,-30),P(24,-36),2.6,SurfaceKind.glass),(P(24,-30),P(24,-36),4.8,.metal),
                             (P(-20,12),P(-20,6),3.2,.stone),(P(-30,46),P(-36,46),0.7,.metal)] {
            let hit=world.contact(v(at(a.x,a.y),y+h),v(at(b.x,b.y),y+h))
            precondition(hit?.material==kind,"School wall \(a) \(String(describing:hit))")
        }
        if CommandLine.arguments.contains("--render") {
            try site.export().write(to:URL(fileURLWithPath:"build/lower-school-roofs.json"))
        }
        print("Validated Lord Williams's Lower School: \(blocks.count) blocks, ten roof heights and four wall finishes")
    }
}

extension World {
    /// Paving and tarmac between the buildings.
    func lowerSchoolYards() {
        func rect(_ x0:Double,_ x1:Double,_ d0:Double,_ d1:Double,_ tint:Int) {
            let p=LowerSchool.at
            surface([p(x0,d0),p(x1,d0),p(x1,d1),p(x0,d1)],0.024,tint)
        }
        let slabs=0xaba18e, tarmac=0x67696a
        rect(-3.5,13.5,-31.6,-19.6,slabs)
        rect(13.5,47,-34.9,-19.6,slabs)
        rect(0.2,15.1,-19.6,4.3,tarmac)
        rect(29.4,38.7,-19.6,-7.9,tarmac)
        rect(35,38.7,-7.9,11.3,tarmac)
        rect(38.7,52.5,-1.4,11.3,tarmac)
        rect(46.4,50.8,11.3,36.8,tarmac)
        rect(41.9,46.4,19.7,36.8,tarmac)
        rect(3.9,48.4,34.2,40.4,tarmac)
    }
}
