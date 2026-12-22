import Foundation
import simd

/// Plans of buildings that code adds or reshapes after the map data loads.
/// terraces.py treats these as occupied when it looks for missing houses.
enum Outlines {
    static func export(_ world:World,_ path:String) throws {
        let folder=Bundle.main.resourceURL!
        let town=try JSONDecoder().decode(Town.self,from:Data(contentsOf:folder.appendingPathComponent("town.json")))
        let survey=try JSONDecoder().decode(Survey.self,from:Data(contentsOf:folder.appendingPathComponent("survey.json")))
        var source=[Int:[P]]()
        for b in town.buildings+survey.buildings {source[b.id]=b.points}
        var plans=[[[Double]]]()
        for b in world.town.buildings+world.survey.buildings+world.highStreetInfill() {
            if source[b.id] != b.points {plans.append(b.points.map{[$0.x,$0.y]})}
            guard let home=world.homes[b.id] else {continue}
            if let wing=home.wing {plans.append(wing.plan(home).map{[$0.x,$0.y]})}
            if let i=Cromwell.ids.firstIndex(of:b.id) {plans.append(Cromwell.plan(home,i).map{[$0.x,$0.y]})}
        }
        let rounded=plans.map{$0.map{$0.map{($0*100).rounded()/100}}}
            .sorted{($0[0][0],$0[0][1])<($1[0][0],$1[0][1])}
        let text="[\n"+rounded.map{plan in "["+plan.map{"[\($0[0]),\($0[1])]"}.joined(separator:",")+"]"}.joined(separator:",\n")+"\n]\n"
        try text.write(toFile:path,atomically:true,encoding:.utf8)
        print("Exported \(plans.count) outlines")
    }
}
