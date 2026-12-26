import Foundation
import simd

/// Shapes for houses listed in areas/youens.json. House numbers count from 1
/// along the front and distances are metres from its left-hand end, as seen
/// from the street. All sizes are estimates.
///
/// Three other kits work here, on the same house if need be:
///
///     west ...      a word of WestArea.swift, for example "west hood 1"
///     chinnor ...   a word of ChinnorArea.swift, which includes those of TowerseyArea.swift
///     hampden ...   a word of HampdenArea.swift, where houses count from 0
///
/// and these are drawn here:
///
///     lean 3.4 8.6         tiled lean-to roof on brackets, at the height of the door head
///     lean 0 8.9 gable     the same with a small slate gable above the front door
///     garage 6.8           garage door, with its middle at that distance; "dark" after it paints the leaf black
///     flats                three storeys, with white panels between the windows of two bays
///     courses              thin dark courses across a Victorian front
///     dressed              red brick corners and window surrounds on paler brick
enum YouensArea {
    static let kits:Set<String>=["west","chinnor","hampden"], own:Set<String>=["lean","garage","flats","courses","dressed"]
    static let white=0xe9e6dc, red=0x9f5340
    /// Places for the checks, as distances along a front and heights.
    static var roofs=[(Int,Double,Double)](), garages=[(Int,Double)]()
    static func words(_ house:LocalHouse,_ kit:String)->[String] {
        (house.shapes ?? []).filter{$0.hasPrefix(kit+" ")}.map{String($0.dropFirst(kit.count+1))}
    }
}

extension World {
    func youensDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        let white=YouensArea.white, span=distance(home.a,home.b)
        for kit in ["west","chinnor","hampden"] {
            let shapes=YouensArea.words(house,kit)
            guard !shapes.isEmpty else {continue}
            let part=LocalHouse(wall:house.wall,roof:house.roof,upperColour:house.upperColour,upper:house.upper,shapes:shapes,kit:nil,basis:house.basis)
            switch kit {
            case "west":westDetails(home,id,part,ground,height,tile,probe)
            case "chinnor":chinnorDetails(home,id,part,ground,height,tile,probe)
            default:hampdenDetails(home,id,part,ground,height,tile,probe)
            }
        }
        func unit(_ x:Double)->TowerseyHouse {
            TowerseyHouse(self,home,id,min(home.runs.count,home.limits.lastIndex{$0<=x}!+1),ground,height)
        }
        func part(_ x:Double,_ material:SurfaceKind = .stone,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u,material:material) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        func both(_ f:Front,_ q:[V],_ tint:Int) {
            for i in 1..<(q.count-1) {f.m.tri(q[0],q[i],q[i+1],tint);f.m.tri(q[i+1],q[i],q[0],tint)}
        }
        for text in house.shapes ?? [] {
            let words=text.split(separator:" ").map(String.init), values=words.compactMap(Double.init)
            switch words[0] {
            case "lean":
                let a=max(0.03,values[0]), b=min(span-0.03,values[1]), h=unit((a+b)/2), l=(b-a)/2, d=0.88
                let low=h.head+0.15, high=min(low+0.52,(h.upper?.lowerBound ?? height-0.3)-0.09)
                part((a+b)/2) { f in
                    both(f,[f.pos(-l,d,low),f.pos(l,d,low),f.pos(l,0.01,high),f.pos(-l,0.01,high)],tile)
                    f.box(0,d/2,2*l,d,low-0.05,low-0.012,white)
                    f.box(0,d+0.012,2*l,0.03,low-0.14,low+0.02,white)
                    for s in [-l,l] {
                        both(f,[f.pos(s,0.01,low-0.03),f.pos(s,d,low),f.pos(s,0.01,high)],white)
                        let q=s-(s<0 ? -0.06:0.06)
                        f.rod(f.pos(q,0.05,low-0.62),f.pos(q,d-0.12,low-0.07),0.035,white,5)
                    }
                }
                if words.contains("gable") {
                    let w=0.95, peak=min(high+0.12,low+0.68)
                    part(h.door) { f in
                        both(f,[f.pos(-w,d+0.03,low),f.pos(w,d+0.03,low),f.pos(0,d+0.03,peak)],WestShape.slate)
                        for s in [-1.0,1.0] {
                            both(f,[f.pos(s*(w+0.1),d+0.12,low-0.04),f.pos(0,d+0.12,peak+0.05),f.pos(0,0.02,peak+0.05),f.pos(s*(w+0.1),0.02,low-0.04)],tile)
                            both(f,[f.pos(s*(w+0.1),d+0.13,low-0.18),f.pos(0,d+0.13,peak-0.09),f.pos(0,d+0.13,peak+0.05),f.pos(s*(w+0.1),d+0.13,low-0.04)],white)
                        }
                    }
                }
                YouensArea.roofs.append((id,(a+b)/2,ground+low))
            case "garage":
                let x=values[0], h=unit(x), top=h.head+0.02, w=1.28, leaf=words.contains("dark") ? 0x26272a:0xe8e6de
                part(x,.metal) { f in
                    f.box(0,0.12,2*w,0.24,h.base-0.3,top+0.1,white)
                    f.box(0,0.25,2*w-0.24,0.03,h.base-0.02,top,leaf)
                    for i in 1..<5 {
                        let y=h.base+(top-h.base)*Double(i)/5
                        f.box(0,0.268,2*w-0.3,0.012,y-0.012,y+0.012,0x8b8c88)
                    }
                    f.box(0,0.28,0.14,0.04,h.base+0.9,h.base+0.96,0x2b2a28)
                }
                YouensArea.garages.append((id,x))
                GarageMouth.note(id,home,x,0.27,2*w-0.24,paved:KingseyArea.paves(id,x),shut:(Areas.houses[id]?.shapes ?? []).contains{$0.hasSuffix("no-drive")})
            case "flats":
                // A slab hides the shared upper windows. The rows of windows
                // follow the measured height, divided into three storeys.
                let h=unit(span/2), floor=(height-h.base)/3, foot=h.head+0.2, d=0.21
                part(span/2) { f in
                    f.box(0,d/2,span-0.02,d,foot,height-0.12,home.brick(id))
                    let bays=span>7 ? [-0.17,0.17].map{$0*span}:[0.0], q=min(1.5,span*0.17)
                    for x in bays {
                        f.panel(x,d+0.012,q+0.12,foot+0.04,height-0.2,white)
                        for i in 1...2 {
                            let low=h.base+floor*Double(i)+0.85
                            nelsonSash(f,x,q,low,low+1.2,d+0.03,probe,id+i*5+Int(x*3),lights:2)
                        }
                    }
                    if span>7 {
                        for s in [-1.0,1.0] {
                            for i in 1...2 {
                                let low=h.base+floor*Double(i)+1.05
                                nelsonSash(f,s*span*0.385,0.8,low,low+1.0,d+0.03,probe,id+i*7+Int(s),lights:1)
                                f.box(s*span*0.385,d+0.05,0.92,0.09,low-0.07,low,white)
                            }
                        }
                    }
                }
            case "courses":
                for j in home.runs.indices {
                    let l=home.limits, x=(l[j]+l[j+1])/2, h=unit(x)
                    part(x) { f in
                        for y in stride(from:h.base+0.45,to:height-0.2,by:0.45) {f.panel(0,0.013,h.width,y,y+0.055,0x3f3531)}
                    }
                }
            case "dressed":
                for j in home.runs.indices {
                    let l=home.limits, x=(l[j]+l[j+1])/2, h=unit(x), top=height-0.12
                    part(x) { f in
                        func blocks(_ at:Double,_ low:Double,_ high:Double,_ inward:Double) {
                            for (i,y) in stride(from:low,to:high-0.05,by:0.225).enumerated() {
                                let w=i%2==0 ? 0.3:0.19
                                f.panel(at+inward*w/2,0.024,w,y,min(high,y+0.225),YouensArea.red)
                            }
                        }
                        func surround(_ at:Double,_ w:Double,_ low:Double,_ high:Double) {
                            for s in [-1.0,1.0] {blocks(at+s*w/2,low-0.06,high+0.2,s)}
                            f.panel(at,0.026,w+0.36,high+0.02,high+0.22,YouensArea.red)
                        }
                        blocks(-h.width/2+0.005,h.base+0.2,top,1);blocks(h.width/2-0.005,h.base+0.2,top,-1)
                        surround(h.main-x,h.window,h.base+0.82,h.head);surround(h.door-x,1.07,h.base+0.3,h.head)
                        if let u=h.upper {
                            surround(h.main-x,h.window,u.lowerBound,u.upperBound)
                            if h.width>4.95 {surround(h.door-x,min(1.28,h.width*0.2),u.lowerBound+0.145,u.upperBound)}
                        }
                    }
                }
            default:precondition(YouensArea.kits.contains(words[0]),"Unknown shape \(text) on \(id)")
            }
        }
    }
}

func checkYouensArea(_ world:World) {
    var bays=0
    for (id,house) in Areas.houses where Areas.kit(id)=="youens" {
        let home=world.homes[id]!, count=home.runs.count
        for text in YouensArea.words(house,"hampden") {
            let parts=text.split(separator:" ").map(String.init)
            precondition(HampdenArea.names.contains(parts[0]) && (parts.count==1 || (0..<count).contains(Int(parts[1]) ?? -1)),"Bad \(text) on \(id)")
        }
        for text in YouensArea.words(house,"chinnor") {
            let shape=ChinnorShape(text)
            if ChinnorShape.hampden[shape.kind] != nil {precondition((1...count).contains(Int(shape.values[0])),"No such house for \(text) on \(id)")}
            guard shape.kind=="bay" else {continue}
            // Solid to a shot and to a player. A car may stand a little further out.
            let h=TowerseyHouse(world,home,id,Int(shape.values[0]),0,20), p=home.point(h.main,0)
            let from=v(p+home.n*0.9,world.survey.height(p)+0.45), hit=world.contact(from,from-v(home.n,0)*3)
            let depth=hit.map{dot(P($0.point.x,$0.point.z)-p,home.n)} ?? -1
            precondition(depth>0.15 && depth<TowerseyShape.bay+0.2 && !world.clear(home.point(h.main,0.4)),"Bay on \(id) at \(depth)")
            bays+=1
        }
    }
    for (id,x,low) in YouensArea.roofs {
        // Tiles stop a shot from above and leave headroom below.
        let home=world.homes[id]!, p=home.point(x,0.5), hit=world.contact(v(p,low+0.9),v(p,low-0.3))
        precondition(hit != nil && low-world.survey.height(p)>1.95,"Lean-to roof on \(id)")
    }
    for (id,x) in YouensArea.garages {
        let home=world.homes[id]!, p=home.point(x,0), from=v(p+home.n*0.9,world.survey.height(p)+0.45)
        let hit=world.contact(from,from-v(home.n,0)*3), depth=hit.map{dot(P($0.point.x,$0.point.z)-p,home.n)} ?? -1
        precondition(depth>0.15 && depth<0.5,"Garage on \(id) at \(depth)")
    }
    print("Validated \(bays) bays, \(YouensArea.roofs.count) lean-to roofs and \(YouensArea.garages.count) garages around Youens Drive")
}
