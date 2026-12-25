import Foundation
import simd

/// The garage doors that the area kits draw. "paved" is true where the kit leads a
/// drive to the road itself. door_paths.py finds a way for the others.
struct GarageMouth {
    let id:Int, p,n:P, width:Double, paved:Bool
    static var all=[GarageMouth]()
    static func note(_ id:Int,_ home:Home,_ x:Double,_ z:Double,_ width:Double,paved:Bool,shut:Bool) {
        if !shut {all.append(GarageMouth(id:id,p:home.point(x,z),n:home.n,width:width,paved:paved))}
    }
    static func export(_ path:String) throws {
        func r(_ q:P,_ k:Double)->[Double] {[q.x,q.y].map{($0*k).rounded()/k}}
        let rows=all.sorted{($0.id,$0.p.x,$0.p.y)<($1.id,$1.p.x,$1.p.y)}.map { m in
            "{\"id\": \(m.id), \"p\": \(r(m.p,100)), \"n\": \(r(m.n,10000)), \"width\": \((m.width*100).rounded()/100), \"paved\": \(m.paved)}"
        }
        try ("[\n"+rows.joined(separator:",\n")+"\n]\n").write(toFile:path,atomically:true,encoding:.utf8)
        print("\(all.count) garage doors, \(all.filter{!$0.paved}.count) without a drive of their own")
    }
}

/// Surveyed crowns whose middle lies over a front path or drive. trunks.py finds
/// a root beside the paving. The crown keeps its place and the trunk leans.
enum Trunks {
    static var roots=[P:P]()
    static func load(_ folder:URL) throws {
        let rows=try JSONDecoder().decode([[Double]].self,from:Data(contentsOf:folder.appendingPathComponent("trunks.json")))
        roots=Dictionary(uniqueKeysWithValues:rows.map{(P($0[0],$0[1]),P($0[2],$0[3]))})
    }
    static func root(_ crown:P)->P {roots[crown] ?? crown}
}

/// Garden paths and drives that turn once between a door and the road, from
/// door_paths.py. The routes are estimates.
enum DoorPaths {
    struct Row:Decodable {
        let id:Int, points:[P]
        /// Set for a drive.
        var width:Double?=nil
    }
    static var rows=[Row]()
    static func load(_ folder:URL) throws {
        rows=try JSONDecoder().decode([Row].self,from:Data(contentsOf:folder.appendingPathComponent("door_paths.json")))
    }
}

extension World {
    /// Porches and garages from the area files may stand across a route.
    private func opens(_ row:DoorPaths.Row)->Bool {
        let q=row.points
        // Look along both sides of a drive as well.
        let sides=row.width.map { width in [-0.3,0,0.3].map{$0*width} } ?? [0]
        for (a,b) in zip(q,q.dropFirst()) {
            let across=normalize(P(a.y-b.y,b.x-a.x))
            let steps=max(1,Int(distance(a,b)/0.4))
            for i in 0...steps {
                let p=a+(b-a)*(Double(i)/Double(steps))
                // The first half metre belongs to the doorstep and its walls.
                if distance(p,q[0])>0.65 && sides.contains(where:{!clear(p+across*$0)}) {return false}
            }
        }
        return true
    }
    /// Call this once every wall, fence and porch is in place.
    func doorPaths() {
        DoorPaths.rows.removeAll{homes[$0.id]==nil || $0.id==MapleRoad.end || !opens($0)}
        for (i,row) in DoorPaths.rows.enumerated() {
            let q=row.points, u=normalize(q[1]-q[0]), w=normalize(q[2]-q[1])
            // Paving that overlaps has its own height, so the colours never flicker.
            let tint=row.width==nil ? [0xa29785,0x9a9186,0xaa9c86][row.id%3]:[0x8d7f73,0x9a8a7c,0x77736d,0x857a72,0x938577][i%5]
            let height=row.width==nil ? 0.039+0.003*Double(row.id%3):0.049+0.005*Double(i%5), half=(row.width ?? 0.97)/2
            // Meet on the line that halves the turn, so the two parts share an edge.
            func across(_ d:P)->P {P(-d.y,d.x)*half}
            let bend=normalize(u+w), mitre=across(bend)/max(0.5,dot(bend,u))
            surface([q[0]-across(u),q[0]+across(u),q[1]+mitre,q[1]-mitre],height,tint)
            surface([q[1]-mitre,q[1]+mitre,q[2]+across(w),q[2]-across(w)],height,tint)
        }
    }
    func checkDoorPaths() {
        let drives=DoorPaths.rows.filter{$0.width != nil}.count, paths=DoorPaths.rows.count-drives
        precondition(paths>480 && drives>85,"Only \(paths) garden paths and \(drives) drives are left")
        for row in DoorPaths.rows {precondition(opens(row),"Blocked garden path to \(row.id)")}
        for (crown,root) in Trunks.roots {
            precondition(distance(crown,root)<1.8 && clear(crown),"Something still stands in the front path at \(crown)")
        }
        print("Rooted \(Trunks.roots.count) trees beside front paths")
        print("Validated \(paths) garden paths and \(drives) drives that turn towards the road")
    }
}
