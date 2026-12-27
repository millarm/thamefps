import Foundation
import simd

/// Parts of merged outlines that partition.py divides. The low ones beside
/// two-storey houses are garages and extensions. split_drives.py makes one a
/// garage only where a car could reach it. The doors, paving and windows are
/// estimates. lost_houses.py divides a few more, and names the house as "host".
enum SplitBlocks {
    static let first=9_630_000_000
    /// "wall" is -1 for a garage door that Areas.swift draws beside a house.
    struct Opening:Decodable {let id,doors,wall:Int, width,run:Double, p,n:P, ends:[Double]?}
    static var openings=[Int:Opening](), used=Set<Int>()
    static func load(_ folder:URL) throws {
        let rows=try JSONDecoder().decode([Opening].self,from:Data(contentsOf:folder.appendingPathComponent("split_drives.json")))
        openings=Dictionary(uniqueKeysWithValues:rows.map{($0.id,$0)})
    }
    static func contains(_ id:Int)->Bool {id>first && id<first+100_000}
    /// The part whose house front sets the brick and tile for its block.
    static func host(_ id:Int,_ homes:[Int:Home])->Int {
        guard contains(id), homes[id]==nil else {return id}
        let group=(id-first)%6000
        return (0..<16).map{first+group+6000*$0}.first{homes[$0] != nil} ?? id
    }
}

extension World {
    /// True when the wall is finished here and needs no generated openings.
    func splitWall(_ b:Building,_ f:Front,_ length:Double,_ h:Double,_ ground:Double)->Bool {
        guard SplitBlocks.contains(b.id) || b.host != nil, b.low==true, h<4.8 else {return false}
        f.panel(0,0.09,length,h-0.19,h+0.05,0x423833)
        guard let o=SplitBlocks.openings[b.id], distance(f.point(0,0),o.p)<0.3 else {return true}
        SplitBlocks.used.insert(b.id)
        let base=survey.height(f.point(0,0.2))-ground
        if o.doors==0 {
            // Plain casements keep the extension from being a blank wall.
            let count=max(1,Int((length/4).rounded())), w=min(1.7,length*0.55), top=min(2.1,h-0.3), low=top-1.05
            for i in 0..<count {
                let x=((Double(i)+0.5)/Double(count)-0.5)*length
                f.box(x,0.03,w+0.12,0.06,base+low-0.06,base+top+0.06,0xe1dbcb)
                for s in [-1.0,1.0] {f.box(x+s*w/4,0.05,w/2-0.09,0.05,base+low+0.03,base+top-0.03,0x2b3942)}
                f.box(x,0.07,w+0.2,0.14,base+low-0.12,base+low-0.05,0xd5cfc0)
            }
            return true
        }
        let count=o.doors, w=min(2.5,o.width/Double(count)-0.1), head=min(2.12,h-0.3)
        for i in 0..<count {
            let x=(Double(i)-Double(count-1)/2)*(w+0.16)
            let paint=[0xd8d5ca,0xd8d5ca,0x4a4f52,0x35496b,0x5a4333][(b.id+i*3)%5]
            f.box(x,0.03,w+0.12,0.06,base-0.05,base+head+0.07,0xe1dbcb)
            f.box(x,0.05,w,0.05,base+0.03,base+head,paint)
            for k in 1..<6 {
                let y=base+head*Double(k)/6
                f.box(x,0.08,w-0.06,0.012,y-0.008,y+0.008,paint==0xd8d5ca ? 0xb5b2a8:0x26282a)
            }
        }
        return true
    }
    /// Paving from each garage door to the public road or pavement.
    func splitDrives() {
        for o in SplitBlocks.openings.values.sorted(by:{$0.id<$1.id}) where o.doors>0 {
            let half=P(o.n.y,-o.n.x)*(o.width/2), ends=o.ends ?? [o.run,o.run]
            let l=o.n*ends[0], r=o.n*ends[1]
            turf.exclude([o.p-half,o.p+half,o.p+half+r,o.p-half+l])
            // Short pieces keep the paving on the ground.
            let steps=max(1,Int(ceil(max(ends[0],ends[1])/1.5)))
            for k in 0..<steps {
                let s=Double(k)/Double(steps), t=Double(k+1)/Double(steps)
                surface([o.p+l*s-half,o.p+r*s+half,o.p+r*t+half,o.p+l*t-half],0.045,[0x867c70,0x77736d,0x8f8474][o.id%3])
            }
        }
    }
}

func checkSplitBlocks(_ world:World) {
    let all=world.survey.buildings.filter{SplitBlocks.contains($0.id)}
    precondition(all.count>180 && all.allSatisfy{world.roofs[$0.id] != nil})
    let fronts=all.filter{world.homes[$0.id] != nil}
    precondition(fronts.count>70)
    precondition(SplitBlocks.openings.values.allSatisfy{$0.wall<0 || SplitBlocks.used.contains($0.id) || world.roofs[$0.id]==nil},"Some garage doors or windows found no wall")
    let garages=SplitBlocks.openings.values.filter{$0.doors>0}
    for o in garages {
        precondition(o.wall<0 || world.survey.buildings.first{$0.id==o.id}?.low==true)
        for s in stride(from:0.8,through:o.run,by:0.4) {
            for x in [-0.8,0,0.8] {precondition(world.clear(o.p+o.n*s+P(o.n.y,-o.n.x)*x),"Blocked drive at \(o.p)")}
        }
    }
    print("Validated \(all.count) parts of divided outlines, \(fronts.count) with house fronts, \(garages.count) with garage drives")
}
