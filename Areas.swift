import Foundation
import simd

/// Local details of ordinary houses, kept in one data file and one Swift file
/// for each neighbourhood so that several people can work at once.
/// areas/<name>.json lists houses by id. <Name>Area.swift draws any shapes
/// that the shared house fronts lack.
struct LocalHouse:Decodable {
    enum Upper:String,Decodable {case render, boarding, brick}
    /// Colours as "#rrggbb".
    let wall,roof,upperColour:String?
    /// The window frames at the front, where they are not white.
    var frames:String?=nil
    /// The finish above the ground floor.
    let upper:Upper?
    /// Names of shapes that the neighbourhood's Swift file draws.
    let shapes:[String]?
    /// The neighbourhood whose shapes this house uses, if not its own.
    let kit:String?
    /// False where the real houses have no chimney.
    var chimneys:Bool?=nil
    /// True for flats that are entered from another side. Windows take the
    /// place of the front doors.
    var doorless:Bool?=nil
    /// "viewed" where a real view supports the entry, otherwise "inferred".
    let basis:String
    /// For a block divided by front_cuts.py: the number of houses before the
    /// cut, and the shapes of its second part.
    var cut:Int?=nil
    var second:[String]?=nil
    /// Read by front_cuts.py: 2 keeps room for upstairs windows after a cut.
    var floors:Int?=nil
    /// A garage door in the low part beside a divided house: its two ends in
    /// metres from the left end of the remaining front.
    var beside:[Double]?=nil, besideColour:String?=nil
    func has(_ shape:String)->Bool {shapes?.contains(shape) == true}
    /// "paint 2" and "brick 2" set the finish of one house in a row, counted
    /// from 1. A pale wall colour means that every house is painted. The
    /// shared front then leaves out the contrasting brick trim.
    func painted(_ index:Int)->Bool? {
        if has("paint \(index+1)") {return true}
        if has("brick \(index+1)") {return false}
        return Areas.colour(wall).map{min($0>>16,$0>>8&255,$0&255)>0xa0}
    }
}

enum Areas {
    static let names=["lea-park","hampden","towersey",
                      "west","trees","southwest","north","lashlake","oldtown","centre",
                      "youens","cromwell","grenville","wentworth","kingsey","chinnor","pickenfield"]
    static var houses=[Int:LocalHouse](), area=[Int:String]()
    /// The neighbourhood whose Swift file draws this house.
    static func kit(_ id:Int)->String? {houses[id]?.kit ?? area[id]}
    /// Ground that local garages, bays, porches and drives cover, as corners
    /// in metres. Garden plants keep clear of it.
    private static var pads=[PKey:[[P]]]()
    static func cover(_ corners:[P]) {
        for key in Set(corners.map{PKey(floor($0/16))}) {pads[key,default:[]].append(corners)}
    }
    static func covered(_ p:P,_ radius:Double)->Bool {
        guard !pads.isEmpty else {return false}
        let around=[P(0,0),P(radius,0),P(-radius,0),P(0,radius),P(0,-radius)].map{p+$0}
        return around.contains{q in
            let k=floor(q/16)
            return [-1.0,0,1].contains{x in [-1.0,0,1].contains{y in pads[PKey(k+P(x,y))]?.contains{inside(q,$0)} == true}}
        }
    }
    static func colour(_ text:String?)->Int? {text.flatMap{$0.count==7 && $0.hasPrefix("#") ? Int($0.dropFirst(),radix:16):nil}}
    static func load(_ folder:URL) throws {
        houses=[:];area=[:];pads=[:]
        for name in names {
            let rows=try JSONDecoder().decode([String:LocalHouse].self,from:Data(contentsOf:folder.appendingPathComponent("area-\(name).json")))
            for (key,house) in rows {
                let id=Int(key)!
                precondition(houses[id]==nil,"House \(id) is in two neighbourhoods")
                houses[id]=house;area[id]=name
            }
        }
    }
}

extension Areas {
    /// The second part of a block divided by front_cuts.py keeps its finishes.
    static func extend(_ rows:[Annexes]) {
        for row in rows where row.parts[1].home != nil {
            guard let house=houses[row.id], houses[row.annex]==nil else {continue}
            houses[row.annex]=LocalHouse(wall:house.wall,roof:house.roof,upperColour:house.upperColour,frames:house.frames,upper:house.upper,
                                         shapes:house.second,kit:house.kit,chimneys:house.chimneys,doorless:house.doorless,basis:house.basis)
            area[row.annex]=area[row.id]
        }
    }
}

extension World {
    /// Called once for each listed house, after its shared front is drawn.
    /// Heights are above `ground`. Set the batch offset inside parkMesh.
    func localDetails(_ home:Home,_ id:Int,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        guard let house=Areas.houses[id] else {return}
        if let ends=house.beside {
            let p=home.point((ends[0]+ends[1])/2,0), w=ends[1]-ends[0], base=survey.height(p)-ground, tint=Areas.colour(house.besideColour) ?? 0xe9e6dc
            parkMesh(p,home.u) { f in
                f.m.offset=ground
                f.box(0,0.02,w+0.16,0.06,base-0.05,base+2.18,0xe9e6dc)
                f.panel(0,0.055,w,base+0.02,base+2.1,tint)
                for i in 1...6 {f.panel(0,0.06,w,base+Double(i)*0.3,base+Double(i)*0.3+0.02,0x2a2a2a)}
            }
            self.tile(p).offset=0
        }
        guard house.shapes?.isEmpty == false else {return}
        switch Areas.kit(id) {
        case "lea-park":leaParkDetails(home,id,house,ground,height,tile,probe)
        case "hampden":hampdenDetails(home,id,house,ground,height,tile,probe)
        case "towersey":towerseyDetails(home,id,house,ground,height,tile,probe)
        case "west":westDetails(home,id,house,ground,height,tile,probe)
        case "trees":treesDetails(home,id,house,ground,height,tile,probe)
        case "southwest":southwestDetails(home,id,house,ground,height,tile,probe)
        case "north":northDetails(home,id,house,ground,height,tile,probe)
        case "lashlake":lashlakeDetails(home,id,house,ground,height,tile,probe)
        case "oldtown":oldtownDetails(home,id,house,ground,height,tile,probe)
        case "centre":centreDetails(home,id,house,ground,height,tile,probe)
        case "youens":youensDetails(home,id,house,ground,height,tile,probe)
        case "cromwell":cromwellDetails(home,id,house,ground,height,tile,probe)
        case "grenville":grenvilleDetails(home,id,house,ground,height,tile,probe)
        case "wentworth":wentworthDetails(home,id,house,ground,height,tile,probe)
        case "kingsey":kingseyDetails(home,id,house,ground,height,tile,probe)
        case "chinnor":chinnorDetails(home,id,house,ground,height,tile,probe)
        case "pickenfield":pickenfieldDetails(home,id,house,ground,height,tile,probe)
        default:preconditionFailure("No neighbourhood for \(id)")
        }
    }
}

func checkAreas(_ world:World) {
    for (id,house) in Areas.houses {
        precondition(world.homes[id] != nil,"Local details for a missing house \(id)")
        precondition(["viewed","inferred"].contains(house.basis),"House \(id) needs a basis")
        for text in [house.wall,house.roof,house.upperColour,house.frames] where text != nil {precondition(Areas.colour(text) != nil,"Bad colour \(text!)")}
        // Every front door stays reachable past any added shape.
        let home=world.homes[id]!, limits=home.limits
        for j in home.runs.indices where home.runs[j]>1.3 && house.doorless != true {
            let x=(limits[j]+limits[j+1])/2+home.places(id,j).door
            let open=world.clear(home.point(x,1.1))
            if !open {print("Door \(j) of \(id) is blocked")}
            precondition(open)
        }
    }
    checkLeaParkArea(world);checkHampdenArea(world);checkTowerseyArea(world);checkWestArea(world)
    checkTreesArea(world);checkSouthwestArea(world);checkNorthArea(world);checkLashlakeArea(world)
    checkOldtownArea(world);checkCentreArea(world);checkYouensArea(world);checkCromwellArea(world)
    checkGrenvilleArea(world);checkWentworthArea(world);checkKingseyArea(world);checkChinnorArea(world)
    checkPickenfieldArea(world)
    print("Validated local details of \(Areas.houses.count) houses in \(Areas.names.count) neighbourhoods")
}
