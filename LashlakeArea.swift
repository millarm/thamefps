import Foundation
import simd

/// Shapes for houses listed in areas/lashlake.json. Most of these streets were
/// built in the 1960s and 1970s with designs that other neighbourhoods already
/// have, so an entry can mix them. The first word names the kit and the rest is
/// as in that kit's file: "lea", "cromwell", "chinnor" (which includes the
/// words of TowerseyArea.swift), "west", "youens", "wentworth" or "north".
///
/// These are drawn here. House numbers count from 1 along the front and
/// distances are metres from its left-hand end, as seen from the street:
///
///     skirt 1      white panel on the ground floor, around the main window
///     peak         tile-hung gable in upperColour above the walls of a
///                  bungalow whose gable faces the road
///     strip 1      white panels between the floors, behind the main windows of a
///                  block of flats
///     pane 1.4     small window on both floors, on blocks of flats
///     glaze 1      a window in place of the garage door of "lea leanto"
///     wash 2       white paint on one house of a row
///     stone 3      rubble stone with brick corners, bands and surrounds. Both leave the
///                  opening of a recessed doorway clear, unlike "chinnor paint"
///     no-drive     no paving to it, where a tree stands in the way
///
/// The gable follows the surveyed roof. Other sizes are plain estimates.
enum LashlakeArea {
    static let kits=["lea","cromwell","chinnor","west","youens","wentworth","north"], white=0xe8e5da
    static let own=["skirt":1,"peak":0,"strip":1,"pane":1,"glaze":1,"wash":1,"stone":1,"no-drive":0]
    /// Panels as (house, distance along, height above the datum), for the checks.
    static var panels=[(id:Int,x:Double,y:Double)]()
}

extension World {
    func lashlakeDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        for name in LashlakeArea.kits {
            guard let own=CromwellArea.kit(house,name) else {continue}
            switch name {
            case "lea":leaParkDetails(home,id,own,ground,height,tile,probe)
            case "cromwell":cromwellDetails(home,id,own,ground,height,tile,probe)
            case "chinnor":chinnorDetails(home,id,own,ground,height,tile,probe)
            case "west":westDetails(home,id,own,ground,height,tile,probe)
            case "youens":youensDetails(home,id,own,ground,height,tile,probe)
            case "wentworth":wentworthDetails(home,id,own,ground,height,tile,probe)
            default:northDetails(home,id,own,ground,height,tile,probe)
            }
        }
        let white=LashlakeArea.white, brick=home.brick(id), span=distance(home.a,home.b)
        func part(_ x:Double,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        func unit(_ x:Double)->TowerseyHouse {
            TowerseyHouse(self,home,id,min(home.runs.count,home.limits.lastIndex{$0<=x}!+1),ground,height)
        }
        for text in house.shapes ?? [] {
            let words=text.split(separator:" ").map(String.init)
            guard LashlakeArea.own[words[0]] != nil else {continue}
            let value=words.dropFirst().compactMap(Double.init).first ?? 0
            switch words[0] {
            case "skirt":
                let h=TowerseyHouse(self,home,id,Int(value),ground,height), s=h.door>h.main ? 1.0:-1.0
                // From just inside the outer wall to the door frame.
                let far=s>0 ? h.left+0.03:h.right-0.03, near=h.door-s*0.6
                let edge=s*(h.main-far)>h.window/2+0.7 ? h.main-s*(h.window/2+0.7):far
                part((edge+near)/2) { f in
                    f.panel(0,0.024,abs(near-edge),h.base+0.02,h.head+0.16,white)
                    f.panel(0,0.028,abs(near-edge),h.base-0.02,h.base+0.05,0x77736a)
                }
                LashlakeArea.panels.append((id,h.main,ground+h.base+0.4))
            case "peak":
                guard let tint=Areas.colour(house.upperColour) else {preconditionFailure("House \(id) needs upperColour for its gable")}
                let line=TreesArea.skyline(home,roofs[id],height)
                guard line.count>2 else {preconditionFailure("No gable towards the road on \(id)")}
                let stops=line.map(\.0), mid=span/2, foot=height-0.12, groove=(tint>>1)&0x7f7f7f+((tint>>2)&0x3f3f3f)
                func top(_ x:Double)->Double {max(foot,TreesArea.height(line,x)-0.03)}
                part(mid) { f in
                    for (a,b) in zip(stops,stops.dropFirst()) where b-a>0.01 {
                        f.m.quad(f.pos(a-mid,0.024,foot),f.pos(b-mid,0.024,foot),f.pos(b-mid,0.024,top(b)),f.pos(a-mid,0.024,top(a)),tint)
                    }
                    let peak=stops.map(top).max()!
                    for y in stride(from:foot+0.13,to:peak-0.1,by:0.13) {
                        let inside=stride(from:0.05,through:span-0.05,by:0.05).filter{top($0)>y+0.02}
                        guard let a=inside.first, let b=inside.last, b-a>0.2 else {continue}
                        f.panel((a+b)/2-mid,0.03,b-a,y-0.012,y,groove)
                    }
                    f.box(0,0.03,span-0.04,0.06,foot-0.06,foot+0.03,white)
                }
                let crest=line.max{$0.1<$1.1}!
                LashlakeArea.panels.append((id,crest.0,ground+(foot+crest.1)/2))
            case "wash","stone":
                let h=TowerseyHouse(self,home,id,Int(value),ground,height), mid=(h.left+h.right)/2, foot=h.base-0.3, top=height-0.02
                let inside=home.point(h.door,-0.37)
                let open=porchFloors[PKey(floor(inside/8)),default:[]].contains{Thame.inside(inside,$0.0)}
                let gap=0.752, lintel=h.head+0.06, trim=0x9a4f38
                part(mid) { f in
                    // One layer over the front, in pieces around the opening.
                    func cover(_ a:Double,_ b:Double,_ low:Double,_ high:Double,_ z:Double,_ tint:Int) {
                        func piece(_ l:Double,_ r:Double,_ y:Double,_ t:Double) {
                            if r-l>0.01 && t-y>0.01 {f.panel((l+r)/2-mid,z,r-l,y,t,tint)}
                        }
                        let l=h.door-gap, r=h.door+gap
                        guard open && low<lintel && a<r && b>l else {piece(a,b,low,high);return}
                        piece(a,min(b,l),low,high)
                        piece(max(a,r),b,low,high)
                        piece(max(a,l),min(b,r),max(low,lintel),high)
                    }
                    if words[0]=="wash" {
                        cover(h.left,h.right,foot,top,0.021,white)
                        cover(h.left,h.right,foot,h.base+0.2,0.026,0x77736a)
                        return
                    }
                    cover(h.left,h.right,foot,top,0.018,0xb3a998)
                    for (a,b) in [(h.left,h.left+0.26),(h.right-0.26,h.right)] {cover(a,b,foot,top,0.021,trim)}
                    for y in [h.storey-0.12,height-0.45] {cover(h.left,h.right,y-0.13,y+0.13,0.021,trim)}
                    cover(h.door-(open ? 0.98:0.75),h.door+(open ? 0.98:0.75),foot,h.head+0.3,0.023,trim)
                    if let u=h.upper {cover(h.main-h.window/2-0.25,h.main+h.window/2+0.25,u.lowerBound-0.1,u.upperBound+0.28,0.023,trim)}
                }
                LashlakeArea.panels.append((id,h.main,ground+h.base+0.4))
            case "strip":
                // A central door has a main window on each side.
                let h=TowerseyHouse(self,home,id,Int(value),ground,height), j=Int(value)-1
                for x in home.places(id,j).central ? [h.main,2*h.door-h.main]:[h.main] {
                    part(x) {$0.panel(0,0.024,h.window+0.1,h.base+0.31,height-0.15,white)}
                    LashlakeArea.panels.append((id,x,ground+h.base+0.5))
                }
            case "pane":
                let h=unit(value), w=0.85
                guard let u=h.upper else {preconditionFailure("No upper floor for \(text) on \(id)")}
                part(value) { f in
                    for (low,high) in [(h.base+1.0,h.head),(u.lowerBound+0.15,u.upperBound)] {
                        nelsonSash(f,0,w,low,high,0.05,probe,id+Int(value*7+low),lights:1)
                        f.box(0,0.07,w+0.12,0.1,low-0.07,low,white)
                    }
                }
                LashlakeArea.panels.append((id,value,ground+h.base+0.5))
            case "glaze":
                // The wall, its width and its depth are those of "lea leanto".
                let h=TowerseyHouse(self,home,id,Int(value),ground,height), s=h.door>h.main ? 1.0:-1.0
                let outer=s>0 ? h.left+0.03:h.right-0.03, inner=h.door-s, half=min(1.9,abs(outer-inner)/2), d=LeaPark.leanto
                part((outer+inner)/2) { f in
                    f.box(0,d+0.05,2*half-0.02,0.1,h.base-0.4,h.base+2.16,brick)
                    let w=min(2.1,2*half-0.6)
                    nelsonSash(f,0,w,h.base+0.86,h.base+2.0,d+0.13,probe,id+Int(value)*7,lights:w>1.5 ? 3:2)
                    f.box(0,d+0.15,w+0.14,0.12,h.base+0.78,h.base+0.86,white)
                }
            default:break
            }
        }
    }
}

func checkLashlakeArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.kit(id)=="lashlake" {
        let home=world.homes[id]!, count=home.runs.count, span=distance(home.a,home.b)
        for text in house.shapes ?? [] where !LashlakeArea.kits.contains(where:{text.hasPrefix($0+" ")}) {
            let words=text.split(separator:" ").map(String.init)
            precondition(LashlakeArea.own[words[0]]==words.count-1,"Bad shape \(text) on \(id)")
            guard words.count>1 else {continue}
            let value=Double(words[1]) ?? -1
            precondition(["skirt","glaze","strip","wash","stone"].contains(words[0]) ? (1...count).contains(Int(value)):value>0.4 && value<span-0.4,"No place for \(text) on \(id)")
        }
    }
    for p in LashlakeArea.panels {
        // A shot from the garden meets the front at each panel.
        let home=world.homes[p.id]!, hit=world.contact(v(home.point(p.x,0.6),p.y),v(home.point(p.x,-0.3),p.y))
        precondition(hit != nil && distance(P(hit!.point.x,hit!.point.z),home.point(p.x,0))<0.3,"The panel on \(p.id) misses the wall")
    }
    print("Validated \(LashlakeArea.panels.count) panels around Lashlake")
}
