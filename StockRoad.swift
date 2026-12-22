import Foundation
import simd

/// The estate built after the height survey. stock.py explains the sources.
/// Colours, garage doors, balconies and window sizes are estimates drawn from
/// the general character of the street.
enum StockRoad {
    static let ids=9600000000..<9600001000
    static let garage=2.35, tall=8.2, flats=8.75, care=5.6
    static func contains(_ id:Int)->Bool {ids.contains(id)}
    static func brick(_ id:Int,_ eave:Double)->Int {
        if eave==care {return 0xc18961}
        return [0xa65a3f,0x9f5340,0xa45a3d][id%3]
    }
    /// The taller blocks and some houses have dark tiles, the rest red.
    static func roof(_ id:Int,_ eave:Double)->Int {
        eave>=care || id%4==1 ? 0x494b51:0x854d3d
    }
}

extension World {
    /// Fittings on the flats, the care home and separate garages.
    func stockWall(_ b:Building,_ f:Front,_ length:Double,_ h:Double,_ ground:Double) {
        let low=(survey.height(f.point(0,0))-ground)
        switch b.height {
        case StockRoad.garage:
            // Only the gable end nearest a road has a door.
            guard length<4.6, length>2.4, stockDoorSide(b,f) else {return}
            f.box(0,0.03,2.36,0.06,low,low+2.16,0xd9d6cc)
            f.box(0,0.05,2.14,0.05,low+0.04,low+2.05,0x2f3336)
            for i in 1..<5 {f.box(0,0.08,2.10,0.012,low+0.41*Double(i)-0.008,low+0.41*Double(i)+0.008,0x23272a)}
        case StockRoad.care:
            // Hung tiles cover the upper storey above buff brick.
            guard length>1 else {return}
            f.panel(0,0.006,length,low+2.92,h-0.1,0x7a4135)
            for y in stride(from:low+3.1,to:h-0.12,by:0.24) {f.panel(0,0.009,length,y-0.012,y,0x64352c)}
        case StockRoad.flats:
            guard length>16 else {return}
            for x in [-length*0.31,length*0.31] {
                for level in [3.0,6.0] {
                    let y=low+level
                    f.box(x,0.70,3.0,1.36,y-0.10,y+0.04,0x3a3d40)
                    f.box(x,1.35,3.0,0.05,y+1.02,y+1.08,0x25282a)
                    for s in [-1.475,1.475] {f.box(x+s,0.70,0.05,1.36,y+1.02,y+1.08,0x25282a)}
                    for i in 0...20 {f.box(x-1.475+0.1475*Double(i),1.35,0.018,0.018,y+0.04,y+1.02,0x25282a)}
                    for s in [-1.475,1.475] {
                        for i in 0..<9 {f.box(x+s,0.10+0.1475*Double(i),0.018,0.018,y+0.04,y+1.02,0x25282a)}
                    }
                }
                for s in [-1.42,1.42] {f.box(x+s,1.30,0.09,0.09,low-0.1,low+6.0,0x25282a)}
            }
        default:break
        }
    }
    private func stockDoorSide(_ b:Building,_ f:Front)->Bool {
        let c=b.points.reduce(P.zero,+)/Double(b.points.count)
        func gap(_ p:P)->Double {
            town.roads.filter{$0.width>=5}.map { r in
                zip(r.points,r.points.dropFirst()).map { a,e -> Double in
                    let d=e-a, t=max(0,min(1,dot(p-a,d)/max(1e-9,length_squared(d))))
                    return distance(p,a+d*t)
                }.min() ?? 1e9
            }.min() ?? 1e9
        }
        let here=f.point(0,0)
        return gap(here)<gap(c*2-here)
    }
}

func checkStockRoad(_ world:World) {
    let all=(world.town.buildings+world.survey.buildings).filter{StockRoad.contains($0.id)}
    precondition(all.count==82)
    for b in all {
        let top=world.roofs[b.id]!.vertices.map(\.z).max()!
        // None of the old factory's ten metre walls may return.
        precondition(b.height<9 && top>1.2 && top<3.8,"Stock Road \(b.id) \(b.height) \(top)")
    }
    let fronts=all.filter{world.homes[$0.id] != nil}
    precondition(fronts.count>=35)
    precondition(all.filter{$0.height==StockRoad.flats}.count==2 && all.filter{$0.height==StockRoad.care}.count==1)
    print("Validated \(all.count) Stock Road buildings, \(fronts.count) with house fronts")
}
