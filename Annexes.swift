import Foundation
import simd

/// Outlines that cover a tall building and a lower extension, separated by
/// annexes.py so each part keeps its own surveyed roof.
struct Annexes:Decodable {
    struct Part:Decodable {let points:[P], roof:Roof, home:Home?}
    let id,annex:Int, parts:[Part]
    static var local=[Annexes]()
    /// The building an extension belongs to, for its colours.
    static var parent=[Int:Int]()
    private static var joined=[Int:Int](), plans=[Int:[P]]()
    static func load(_ folder:URL,_ homes:inout [Int:Home]) throws {
        local=try JSONDecoder().decode([Annexes].self,from:Data(contentsOf:folder.appendingPathComponent("annexes.json")))
        for row in local {
            parent[row.annex]=row.id
            joined[row.annex]=row.id;joined[row.id]=row.annex
            for (id,part) in zip([row.id,row.annex],row.parts) {
                plans[id]=part.points
                if part.home != nil {homes[id]=part.home}
            }
        }
    }
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        let rows=Dictionary(uniqueKeysWithValues:local.map{($0.id,$0)})
        var count=0
        func divide(_ buildings:[Building])->[Building] {
            buildings.flatMap { b->[Building] in
                guard let row=rows[b.id] else {return [b]}
                count+=1
                for (id,part) in zip([row.id,row.annex],row.parts) {roofs[id]=part.roof}
                return [Building(id:row.id,name:b.name,points:row.parts[0].points,height:b.height),
                        Building(id:row.annex,name:"",points:row.parts[1].points,height:b.height)]
            }
        }
        town.buildings=divide(town.buildings)
        survey.buildings=divide(survey.buildings)
        precondition(count==local.count,"A divided outline is missing")
    }
    /// Height of the adjoining part, for a wall on the shared line.
    static func cover(_ b:Building,_ a:P,_ c:P,_ world:World)->Double? {
        guard let other=joined[b.id], let near=plans[other], let roof=world.roofs[other] else {return nil}
        for p in [a,(a+c)/2,c] {
            let touching=edges(near).contains { q,r in
                let d=r-q, t=min(1,max(0,dot(p-q,d)/max(1e-9,length_squared(d))))
                return distance(p,q+d*t)<0.06
            }
            if !touching {return nil}
        }
        let ground=world.survey.height(near.reduce(P.zero,+)/Double(near.count))
        return ground+roof.base+(roof.vertices.map(\.z).max() ?? 0)
    }
}

func checkAnnexes(_ world:World) {
    let buildings=Dictionary(uniqueKeysWithValues:(world.town.buildings+world.survey.buildings).map{($0.id,$0)})
    var walls=0
    for row in Annexes.local {
        // Where a street file draws both parts, it draws the wall between them too.
        if LocalStreets.drawn.contains(row.id) {continue}
        let pair=[row.id,row.annex].map{buildings[$0]!}
        for b in pair {
            let shared=edges(b.points).filter{Annexes.cover(b,$0.0,$0.1,world) != nil}
            walls+=shared.count
            precondition(row.parts.contains{$0.home != nil} || !shared.isEmpty,"Divided outline \(row.id) has no common wall")
        }
        precondition(world.homes[row.id]==nil || world.homes[row.id]!.runs.count==world.homes[row.id]!.splits.count+1)
    }
    print("Validated \(Annexes.local.count) divided outlines with \(walls) common walls")
}
