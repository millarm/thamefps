import Foundation
import simd

/// Garage doors on small blocks that the maps outline without saying what they
/// are. block_doors.py picks the wall that a car could reach. Doors that street
/// views showed are listed in block_garages.json. The rest are estimates, and
/// so are the colours, panels and paving.
enum BlockDoors {
    struct Row:Decodable {
        let id:Int, a,b:P, doors:Int, apron:Double
        /// "wide" is one door across the whole front.
        var paint:String?=nil, wide:Bool?=nil
        var u:P {normalize(b-a)}
        var n:P {P(-u.y,u.x)}
        var middle:P {(a+b)/2}
    }
    static var rows=[Int:Row](), used=Set<Int>()
    static let trim=0xe1dbcb, paints=[0xdedbd0,0xdedbd0,0x4a4f52,0xdedbd0,0x35496b,0x5a4333,0x3f4a45]
    static func load(_ folder:URL) throws {
        let all=try JSONDecoder().decode([Row].self,from:Data(contentsOf:folder.appendingPathComponent("block_doors.json")))
        rows=Dictionary(uniqueKeysWithValues:all.map{($0.id,$0)})
    }
}

extension World {
    /// True when the wall is finished here and needs no generated openings.
    func blockWall(_ b:Building,_ f:Front,_ length:Double,_ h:Double,_ ground:Double)->Bool {
        guard let o=BlockDoors.rows[b.id] else {return false}
        f.panel(0,0.09,length,h-0.19,h+0.05,0x423833)
        guard distance(f.point(0,0),o.middle)<0.2 else {return true}
        BlockDoors.used.insert(b.id)
        let bays=o.wide==true ? 1:o.doors, pitch=length/Double(bays)
        let w=min(o.wide==true ? 4.6:2.45,pitch-0.32)
        let paint=Areas.colour(o.paint) ?? BlockDoors.paints[b.id%BlockDoors.paints.count]
        for j in 0..<bays {
            let x=(Double(j)+0.5)*pitch-length/2
            let base=survey.height(f.point(x,0.2))-ground, head=min(base+2.12,h-0.24)
            f.box(x,0.03,w+0.14,0.06,base-0.05,head+0.07,BlockDoors.trim)
            f.box(x,0.05,w,0.05,base+0.03,head,paint)
            for k in 1..<5 {
                let y=base+(head-base)*Double(k)/5
                f.box(x,0.079,w-0.06,0.012,y-0.01,y+0.01,paint>0xc00000 ? 0xb5b2a8:0x26282a)
            }
            f.box(x,0.09,0.14,0.035,base+0.86,base+0.92,0x2b2a28)
        }
        return true
    }
    /// Paving before the doors, where nothing else is in the way.
    func blockAprons() {
        for o in BlockDoors.rows.values.sorted(by:{$0.id<$1.id}) where o.apron>0 {
            let half=o.u*(distance(o.a,o.b)/2-0.2), s=o.middle+o.n*0.05, e=o.middle+o.n*o.apron
            turf.exclude([s-half,s+half,e+half,e-half])
            // Short pieces keep the paving on the ground.
            let steps=max(1,Int(ceil(o.apron/1.5)))
            for k in 0..<steps {
                let p=s+(e-s)*(Double(k)/Double(steps)), q=s+(e-s)*(Double(k+1)/Double(steps))
                surface([p-half,p+half,q+half,q-half],0.045,[0x867c70,0x77736d,0x8f8474][o.id%3])
            }
        }
    }
}

func checkBlockDoors(_ world:World) {
    let rows=BlockDoors.rows
    let lost=rows.keys.filter{!BlockDoors.used.contains($0)}
    if !lost.isEmpty {print("Garage doors without a wall:",lost.sorted().prefix(9))}
    precondition(rows.count>250 && lost.isEmpty)
    for o in rows.values {
        precondition(o.doors>0 && distance(o.a,o.b)/Double(o.wide==true ? 1:o.doors)>2.2,"Doors too narrow at \(o.id)")
        if world.clear(o.middle-o.n*0.1) {print("No wall behind the garage door of \(o.id)")}
        precondition(!world.clear(o.middle-o.n*0.1))
    }
    print("Validated doors on \(rows.count) mapped garages")
}
