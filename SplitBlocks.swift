import simd

/// Parts of merged outlines that partition.py divides. The low ones beside
/// two-storey houses are garages and extensions. Which of them have garage
/// doors is an estimate from their width and the side facing the road.
enum SplitBlocks {
    static let first=9_630_000_000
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
    func splitWall(_ b:Building,_ f:Front,_ length:Double,_ h:Double,_ ground:Double,_ street:Bool)->Bool {
        guard SplitBlocks.contains(b.id), b.low==true, h<4.8 else {return false}
        f.panel(0,0.09,length,h-0.19,h+0.05,0x423833)
        guard street, length>2.7, length<7.6 else {return true}
        let base=survey.height(f.point(0,0.2))-ground, count=length>4.7 ? 2:1
        let w=min(2.5,(length-0.4)/Double(count)-0.1), head=min(2.12,h-0.34)
        guard head>1.8 else {return true}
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
}

func checkSplitBlocks(_ world:World) {
    let all=world.survey.buildings.filter{SplitBlocks.contains($0.id)}
    precondition(all.count>180 && all.allSatisfy{world.roofs[$0.id] != nil})
    let fronts=all.filter{world.homes[$0.id] != nil}
    precondition(fronts.count>70)
    print("Validated \(all.count) parts of divided outlines, \(fronts.count) with house fronts")
}
