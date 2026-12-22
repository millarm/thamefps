import Cocoa
import simd

/// Barley Hill Primary School. x runs almost due east.
/// Heights are above 68.42 m. The mapped outlines sit up to 2.7 m from the
/// surveyed roofs, so the outlines here follow the 1 m EA surface instead.
enum BarleyHill {
    typealias Block=School.Block
    static let main=School.Frame(origin:P(399,-116),u:normalize(P(0.99892087,0.04644460)))
    static let upper=105356930, hall=105355174, south=105356034, middle=105355773, porch=105355313, cross=105355180
    static let double=105355184, long=105355171, hut=105356935
    private static let corner=[P(-74.0,32.7),P(-64.0,32.7),P(-64.0,43.1),P(-74.0,43.1)]
    static let outlines:[Int:[P]]=[
        double:[P(5,-44.2),P(23.4,-44.2),P(23.4,-34.2),P(5,-34.2)],
        long:[P(25.3,-42.7),P(46.2,-42.7),P(46.2,-34.4),P(25.3,-34.4)],
        cross:[P(13,-28.4),P(30,-28.4),P(30,-24),P(39.2,-24),P(39.2,-16.2),P(30,-16.2),P(30,-10.5),P(22.3,-10.5),
               P(22.3,-13.5),P(20.8,-13.5),P(20.8,-10.5),P(13,-10.5),P(13,-16.2),P(6,-16.2),P(6,-24),P(13,-24)],
        middle:[P(-12,-33.2),P(-3,-33.2),P(-3,-25),P(-1,-25),P(-1,-16.1),P(-3,-16.1),P(-3,-6.8),P(-12,-6.8),
                P(-12,-16.1),P(-18,-16.1),P(-18,-25),P(-12,-25)],
        porch:[P(-1.2,-14.8),P(-1.2,-13.3),P(8.2,-13.3),P(8.2,0),P(7,0),P(7,1.9),P(-4.7,1.9),P(-4.7,-6.8),P(-3,-6.8),P(-3,-14.8)],
        hall:[P(-11.8,5),P(-4.7,5),P(-4.7,1.9),P(14.9,1.9),P(14.9,2.3),P(23,2.3),P(23,13.1),P(14.9,13.1),P(14.9,14.6),
              P(9,14.6),P(9,25.3),P(5,25.3),P(5,23.2),P(-4,23.2),P(-4,18.6),P(-11.8,18.6)],
        south:[P(-4,23.2),P(5,23.2),P(5,27.8),P(13.2,27.8),P(13.2,36.3),P(5,36.3),P(5,40.2),P(-4,40.2),P(-4,34.3),
               P(-12.6,34.3),P(-12.6,25.6),P(-4,25.6)],
        upper:[P(-52,3.2),P(-41,3.2),P(-41,3.8),P(-33,3.8),P(-33,-3.3),P(-25.5,-3.3),P(-25.5,1),P(-19,1),P(-19,-3.3),
               P(-11.8,-3.3),P(-11.8,19.6),P(-19,19.6),P(-19,15),P(-25.5,15),P(-25.5,19.4),P(-31.1,19.4),P(-31.1,27),P(-52,27)],
        hut:corner]

    static let blocks:[Block]=[
        // Two-storey block, hipped to the south with a wing to the north.
        Block(upper,-52,-31.1,10,27,0.45,.barley,across:true,[P(0,6.7),P(8.5,10.0)],shape:.hipped),
        Block(upper,-52,-41,3.2,18,0.45,.barley,across:true,[P(-52,6.7),P(-46.5,8.85),P(-41,6.75)]),
        // Single-storey classrooms with cross gables.
        Block(upper,-41,-33,3.8,10,3.72,0.45,.barley),
        Block(upper,-33,-25.5,-3.3,5.8,0.45,.barley,across:false,[P(-3.3,3.2),P(1.2,4.75),P(5.8,3.3)]),
        Block(upper,-31.1,-25.5,10.8,19.4,0.45,.barley,across:false,[P(10.8,3.4),P(15.1,4.72),P(19.4,3.3)]),
        Block(upper,-33,-11.8,5.4,11,3.28,0.45,.barley),
        Block(upper,-25.5,-19,1,7.4,0.4,.barley,across:false,[P(1,3.1),P(4.3,4.2),P(7.4,3.2)]),
        Block(upper,-25.5,-19,9.2,15,0.4,.barley,across:false,[P(9.2,3.2),P(12.4,4.2),P(15,3.3)]),
        Block(upper,-19,-11.8,-3.3,5.8,0.35,.barley,across:false,[P(-3.3,3.1),P(1.2,4.8),P(5.8,3.3)]),
        Block(upper,-19,-11.8,10.6,19.6,0.35,.barley,across:false,[P(10.6,3.2),P(15.3,4.8),P(19.6,3.2)]),
        // Main hall, its lower east end and the entrance side.
        Block(hall,-4.7,14.9,1.9,14.6,0.1,.barley,across:false,[P(1.9,4.0),P(8.2,5.95),P(14.6,3.8)]),
        Block(hall,-4.7,9,14.6,18.6,0.1,.barley,across:false,[P(14.6,3.8),P(18.6,2.6)]),
        Block(hall,14.9,23,2.3,13.1,0.05,.barley,across:false,[P(2.3,2.6),P(8.6,4.62),P(13.1,3.15)]),
        Block(hall,-11.8,-4.7,5,13,0.15,.barley,across:false,[P(5,3.05),P(8.6,4.2),P(13,2.7)]),
        Block(hall,-11.8,-4.7,13,18.6,2.7,0.15,.barley),
        Block(hall,-4,9,18.6,23.2,2.85,0.1,.barley),
        Block(hall,5,9,23.2,25.3,3.0,0.05,.barley),
        Block(south,-12.6,-4,25.6,34.3,0.1,.barley,across:false,[P(25.6,2.9),P(29.8,4.25),P(34.3,2.8)]),
        Block(south,-4,5,23.2,40.2,0,.barley,across:false,[P(23.2,2.95),P(27.5,4.3),P(31.4,2.95),P(35.6,4.3),P(40.2,2.8)]),
        Block(south,5,13.2,27.8,36.3,0,.barley,across:false,[P(27.8,2.9),P(32,4.25),P(36.3,2.85)]),
        // Northern classrooms, each a cross of low gables.
        Block(middle,-12,-3,-33.2,-24.6,0,.barley,across:true,[P(-12,2.7),P(-7.4,4.3),P(-3,2.7)]),
        Block(middle,-12,-3,-16.4,-6.8,0,.barley,across:true,[P(-12,2.7),P(-7.3,4.25),P(-3,2.7)]),
        Block(middle,-18,-1,-25,-16.1,0,.barley,across:true,[P(-18,2.95),P(-13.3,4.25),P(-8.7,2.65),P(-4.5,4.0),P(-1,2.95)]),
        Block(porch,-1.2,8.2,-13.3,0,0,.barley,across:true,[P(-1.2,3.35),P(3.6,4.82),P(8.2,3.45)]),
        Block(porch,-1.2,7,0,1.9,2.9,0,.barley),
        Block(porch,-4.7,-1.2,-6.8,1.9,2.52,0,.barley),
        Block(porch,-3,-1.2,-14.8,-6.8,2.55,0,.barley),
        Block(cross,6,39.2,-24,-16.2,-0.5,.barley,across:false,[P(-24,2.55),P(-20.1,4.5),P(-16.2,2.4)]),
        Block(cross,13,20.8,-28.4,-10.5,-0.5,.barley,across:true,[P(13,2.2),P(16.9,4.5),P(20.8,2.35)]),
        Block(cross,22.3,30,-28.4,-10.5,-0.55,.barley,across:true,[P(22.3,2.25),P(26.1,4.5),P(30,2.2)]),
        Block(cross,20.8,22.3,-28.4,-13.5,2.4,-0.5,.barley),
        Block(double,5,23.4,-44.2,-34.2,-0.35,.barley,across:false,[P(-44.2,2.65),P(-39.2,4.6),P(-34.2,2.65)]),
        Block(long,25.3,46.2,-42.7,-34.4,2.42,-0.85,.cabin),
        Block(hut,-74,-64,32.7,43.1,1.95,.cabin,across:true,[P(0,4.4),P(1.8,5.3)],shape:.hipped)]
    static let site=School.Site(name:"Barley Hill Primary School",datum:68.42,main:main,blocks:blocks,outlines:outlines)

    static func check(_ world:World) throws {
        let y=site.datum-world.survey.datum
        for (x,d,h) in [(-41.5,18.5,10.0),(-46.5,6.0,8.85),(-37,7,3.72),(-29,1.2,4.75),(3,8.2,5.95),(19,8.6,4.62),(-8,29.8,4.25),
                        (0,35.6,4.3),(-7.4,-30,4.3),(-13.3,-20,4.25),(3.6,-8,4.82),(16.9,-13,4.5),(35,-20.1,4.5),(14,-39.2,4.6),(36,-38,2.42)] {
            let p=main.at(x,d+0.02), hit=world.contact(v(p,y+18),v(p,y+0.8))
            precondition(!world.clear(p) && hit != nil && abs(hit!.point.y-y-h)<0.12,"Barley Hill roof \(x) \(d) \(String(describing:hit))")
        }
        for (id,plan) in outlines {
            let b=world.town.buildings.first{$0.id==id}!
            precondition(zip(b.points,plan).allSatisfy{distance($0,main.at($1.x,$1.y))<1e-9})
        }
        if CommandLine.arguments.contains("--render") {try site.save("barley")}
        print("Validated Barley Hill Primary School: \(blocks.count) blocks, fifteen roof heights and nine corrected outlines")
    }
}

extension World {
    /// Paths and playground between the classrooms.
    func barleyHillYards() {
        func rect(_ x0:Double,_ x1:Double,_ d0:Double,_ d1:Double,_ tint:Int) {
            let p=BarleyHill.main.at
            surface([p(x0,d0),p(x1,d0),p(x1,d1),p(x0,d1)],0.024,tint)
        }
        rect(8.4,24,-10,1.8,0x67696a)
        rect(-1,5,-33,-15,0xaba18e)
        rect(5,40,-33.8,-28.6,0xaba18e)
        rect(-30.8,-12.8,20,33,0x67696a)
    }
}
