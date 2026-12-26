import Foundation
import simd

/// Joined roofs for homes with wings, fitted to the survey by wings.py.
enum Wings {
    static var ids=Set<Int>()
    static func fit(_ folder:URL,_ roofs:inout [Int:Roof]) throws {
        let rows=try JSONDecoder().decode([String:Roof].self,from:Data(contentsOf:folder.appendingPathComponent("wings.json")))
        for (key,roof) in rows {
            let id=Int(key)!
            precondition(roofs[id] != nil,"Joined roof \(id) has no building")
            roofs[id]=roof
            ids.insert(id)
        }
    }
}

func checkWings(_ world:World) {
    let buildings=Dictionary(uniqueKeysWithValues:(world.town.buildings+world.survey.buildings).map{($0.id,$0)})
    var valleys=0, hits=0
    for id in Wings.ids where !LocalStreets.drawn.contains(id) {
        let b=buildings[id]!, roof=world.roofs[id]!, points=roof.positions(roof.base,roof.base)
        precondition(roof.kind=="wings" && (world.homes[id] != nil || Works.units[id] != nil))
        let folds=roof.folds(points)
        precondition(folds.contains{$0.valley},"Joined roof \(id) has no valley")
        valleys+=folds.filter(\.valley).count
        // Shots land on the drawn slopes.
        let ground=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))
        for i in stride(from:0,to:roof.faces.count,by:3) {
            let a=points[roof.faces[i]], c=points[roof.faces[i+1]], d=points[roof.faces[i+2]]
            guard length(cross(c-a,d-a))>1.5 else {continue}
            let p=(a+c+d)/3, top=V(p.x,ground+p.y+1.2,p.z)
            if let hit=world.contact(top,top-V(0,3,0)), abs(hit.point.y-ground-p.y)<0.12 {hits+=1}
            else {preconditionFailure("Shot missed joined roof \(id) at \(p)")}
        }
    }
    print("Validated \(Wings.ids.count) joined roofs, \(valleys) valleys and \(hits) roof shots")
}
