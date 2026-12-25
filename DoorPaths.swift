import Foundation
import simd

/// Garden paths that turn once between a front door and the road, from
/// door_paths.py. The routes are estimates.
enum DoorPaths {
    struct Row:Decodable {let id:Int, points:[P]}
    static var rows=[Row]()
    static func load(_ folder:URL) throws {
        rows=try JSONDecoder().decode([Row].self,from:Data(contentsOf:folder.appendingPathComponent("door_paths.json")))
    }
}

extension World {
    /// Porches and garages from the area files may stand across a route.
    private func opens(_ q:[P])->Bool {
        for (a,b) in zip(q,q.dropFirst()) {
            let steps=max(1,Int(distance(a,b)/0.4))
            for i in 0...steps {
                let p=a+(b-a)*(Double(i)/Double(steps))
                // The first half metre belongs to the doorstep and its walls.
                if distance(p,q[0])>0.65 && !clear(p) {return false}
            }
        }
        return true
    }
    /// Call this once every wall, fence and porch is in place.
    func doorPaths() {
        DoorPaths.rows.removeAll{homes[$0.id]==nil || $0.id==MapleRoad.end || !opens($0.points)}
        for row in DoorPaths.rows {
            let q=row.points, u=normalize(q[1]-q[0]), w=normalize(q[2]-q[1])
            let tint=[0xa29785,0x9a9186,0xaa9c86][row.id%3]
            // Meet on the line that halves the turn, so the two parts share an edge.
            func across(_ d:P)->P {P(-d.y,d.x)*0.485}
            let bend=normalize(u+w), mitre=across(bend)/max(0.5,dot(bend,u))
            surface([q[0]-across(u),q[0]+across(u),q[1]+mitre,q[1]-mitre],0.043,tint)
            surface([q[1]-mitre,q[1]+mitre,q[2]+across(w),q[2]-across(w)],0.043,tint)
        }
    }
    func checkDoorPaths() {
        precondition(DoorPaths.rows.count>480,"Only \(DoorPaths.rows.count) garden paths are left")
        for row in DoorPaths.rows {precondition(opens(row.points),"Blocked garden path to \(row.id)")}
        print("Validated \(DoorPaths.rows.count) garden paths that turn towards the road")
    }
}
