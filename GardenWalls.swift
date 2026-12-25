import Foundation
import simd

/// Brick walls round the back gardens beside the main roads, traced by
/// garden_walls.py. The line is measured. The height, piers and coping are
/// estimates that follow what was seen from the road.
enum GardenWalls {
    struct Section:Decodable {let a,b:P, height:Double}
    static var sections=[Section](), panels=[(P,P)]()
    static func load(_ folder:URL) throws {
        sections=try JSONDecoder().decode([Section].self,from:Data(contentsOf:folder.appendingPathComponent("garden_walls.json")))
    }
}

extension World {
    func gardenWalls() {
        let brick=0x98533d, cap=0x85503d
        for wall in GardenWalls.sections {
            let length=distance(wall.a,wall.b), u=(wall.b-wall.a)/length
            // Level panels between piers, stepped with the ground.
            let count=max(1,Int((length/2.8).rounded())), run=length/Double(count)
            for i in 0..<count {
                let p=wall.a+u*(run*(Double(i)+0.5))
                let ends=[-0.5,0.5].map{survey.height(p+u*run*$0)-survey.height(p)}
                let low=ends.min()!-0.25, top=wall.height+(ends[0]+ends[1])/2
                parkMesh(p,u) {f in
                    f.box(0,0,run,0.215,low,top-0.075,brick)
                    f.box(0,0,run+0.01,0.25,top-0.075,top,cap)
                    f.box(-run/2,0,0.33,0.33,low,top+0.02,brick)
                    f.box(-run/2,0,0.38,0.38,top+0.02,top+0.07,cap)
                }
                GardenWalls.panels.append((p,P(-u.y,u.x)))
            }
            barrier(wall.a,wall.b,0.13)
        }
        let total=GardenWalls.sections.reduce(0){$0+distance($1.a,$1.b)}
        print("Garden walls beside the main roads: \(Int(total)) m in \(GardenWalls.panels.count) panels")
    }
}

func checkGardenWalls() {
    precondition(GardenWalls.panels.count>200)
    for (p,n) in GardenWalls.panels {
        precondition(!world.clear(p),"Open garden wall at \(p)")
        let eye=world.survey.height(p)+1.1
        precondition(!world.unobstructed(v(p+n*0.8,eye),v(p-n*0.8,eye)),"See-through garden wall at \(p)")
        precondition(world.streetRise(p)<0.1,"Garden wall on the pavement at \(p)")
    }
    print("Validated \(GardenWalls.panels.count) garden wall panels against walking and sight")
}
