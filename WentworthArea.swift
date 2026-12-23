import Foundation
import simd

/// Shapes for houses listed in areas/wentworth.json. Most of these streets
/// use designs that other neighbourhoods already have, so an entry can mix
/// them. The first word names the kit and the rest is as in that kit's file:
///
///   lea ...        for example "lea canopy" or "lea leanto:0"
///   towersey ...   for example "towersey canopy 1"
///   cromwell ...   for example "cromwell flat:0"
///   west ...       for example "west wing 1 brick"
///
/// This file adds what the kits lack. "name:0,2" means the first and third
/// house from the left, seen from the street, and no number means them all.
///
///   porch          brick porch with an open front and a gabled tiled roof
///   hood           small white gable on brackets over the door
///   apex 0.1 0.8   panel in upperColour on the upper floor and up into the
///                  gable, as shares of the front from the left. "apex-full"
///                  starts at the ground
///   no-drive       no paving to a garage
///
/// The panels follow the surveyed roof. Other sizes are plain estimates.
enum WentworthArea {
    static let kits=["lea","towersey","cromwell","west"], white=0xe9e6dc, depth=1.0, half=0.86
    static let names:Set<String>=["porch","hood","apex","apex-full","no-drive"]
    static var porches=[(id:Int,x:Double,top:Double)](), hoods=[(id:Int,x:Double,top:Double)](), panels=[(id:Int,x:Double,top:Double)]()
}

extension World {
    func wentworthDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        func kit(_ name:String)->LocalHouse? {
            guard let own=CromwellArea.kit(house,name) else {return nil}
            let extra=name=="cromwell" ? (house.shapes ?? []).filter{$0.hasPrefix("no-drive")}:[]
            return LocalHouse(wall:own.wall,roof:own.roof,upperColour:own.upperColour,upper:own.upper,shapes:own.shapes!+extra,kit:nil,basis:own.basis)
        }
        if let own=kit("lea") {leaParkDetails(home,id,own,ground,height,tile,probe)}
        if let own=kit("towersey") {towerseyDetails(home,id,own,ground,height,tile,probe)}
        if let own=kit("cromwell") {cromwellDetails(home,id,own,ground,height,tile,probe)}
        if let own=kit("west") {westDetails(home,id,own,ground,height,tile,probe)}
        let white=WentworthArea.white, brick=home.brick(id)
        func part(_ x:Double,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        /// A small gabled roof over a door, seen from every side.
        func gable(_ f:Front,_ half:Double,_ depth:Double,_ low:Double,_ peak:Double,_ face:Int) {
            let drop=V(0,0.13,0)
            func both(_ a:V,_ b:V,_ c:V,_ d:V,_ tint:Int) {f.m.quad(a,b,c,d,tint);f.m.quad(d,c,b,a,tint)}
            for s in [-1.0,1.0] {
                let a=f.pos(s*(half+0.12),depth+0.1,low-0.07), b=f.pos(0,depth+0.1,peak), c=f.pos(0,0.01,peak), d=f.pos(s*(half+0.12),0.01,low-0.07)
                both(a,b,c,d,tile)
                both(a-drop,b-drop,b,a,white)
            }
            f.m.tri(f.pos(-half,depth,low),f.pos(half,depth,low),f.pos(0,depth,peak-0.06),face)
            f.box(0,depth/2,2*half,depth,low-0.07,low,white)
        }
        if home.doors != nil {
            // Shrubs follow the generated door side, so keep them off a moved door.
            for j in home.runs.indices {
                let x=(home.limits[j]+home.limits[j+1])/2+home.places(id,j).door
                Areas.cover([P(-0.7,0),P(-0.7,1.4),P(0.7,1.4),P(0.7,0)].map{home.point(x+$0.x,$0.y)})
            }
        }
        for j in home.runs.indices {
            func has(_ name:String)->Bool {CromwellArea.has(house,name,j)}
            guard has("porch") || has("hood") else {continue}
            let h=TowerseyHouse(self,home,id,j+1,ground,height), low=h.head+0.16
            let peak=min(low+0.62,(h.upper?.lowerBound ?? height)-0.1)
            if has("porch") {
                let w=WentworthArea.half, d=WentworthArea.depth
                part(h.door) { f in
                    for s in [-1.0,1.0] {f.box(s*(w-0.06),d/2,0.12,d,h.base-0.4,low,brick)}
                    gable(f,w,d,low,peak,brick)
                }
                for s in [-1.0,1.0] {barrier(home.point(h.door+s*(w-0.06),0),home.point(h.door+s*(w-0.06),d-0.06),0.06)}
                Areas.cover([P(-w,0),P(-w,d),P(w,d),P(w,0)].map{home.point(h.door+$0.x,$0.y)})
                WentworthArea.porches.append((id,h.door,ground+low))
            } else {
                part(h.door) { f in
                    gable(f,0.74,0.62,low,peak,white)
                    for s in [-1.0,1.0] {f.rod(f.pos(s*0.66,0.03,low-0.55),f.pos(s*0.66,0.5,low-0.06),0.035,white,5)}
                }
                WentworthArea.hoods.append((id,h.door,ground+low))
            }
        }
        for text in house.shapes ?? [] where text.hasPrefix("apex") {
            guard let tint=Areas.colour(house.upperColour) else {preconditionFailure("House \(id) needs upperColour for its panel")}
            let words=text.split(separator:" "), length=distance(home.a,home.b)
            let l=Double(words[1])!*length, r=Double(words[2])!*length, mid=(l+r)/2
            let line=TreesArea.skyline(home,roofs[id],height), h=TowerseyHouse(self,home,id,1,ground,height)
            let low=words[0]=="apex-full" ? h.base+0.22:h.storey-0.05
            let stops=[l]+line.map(\.0).filter{$0>l && $0<r}+[r]
            func top(_ x:Double)->Double {TreesArea.height(line,x)-0.03}
            part(mid) { f in
                for (a,b) in zip(stops,stops.dropFirst()) {
                    f.m.quad(f.pos(a-mid,0.022,low),f.pos(b-mid,0.022,low),f.pos(b-mid,0.022,top(b)),f.pos(a-mid,0.022,top(a)),tint)
                }
                // Board lines stop where the sloping verge cuts them.
                for y in stride(from:low+0.16,to:stops.map(top).max()!-0.1,by:0.16) {
                    let inside=stride(from:l,through:r,by:0.05).filter{top($0)>y+0.02}
                    guard let a=inside.first, let b=inside.last, b-a>0.2 else {continue}
                    f.panel((a+b)/2-mid,0.027,b-a,y-0.01,y,tint-((tint>>3)&0x1f1f1f))
                }
            }
            WentworthArea.panels.append((id,mid,ground+top(mid)))
        }
    }
}

func checkWentworthArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.kit(id)=="wentworth" {
        let count=world.homes[id]!.runs.count
        for text in house.shapes ?? [] {
            let first=String(text.split(separator:" ")[0])
            if WentworthArea.kits.contains(first) {continue}
            let parts=first.split(separator:":")
            precondition(WentworthArea.names.contains(String(parts[0])),"Unknown shape \(text) on \(id)")
            precondition(parts.count==1 || parts[1].split(separator:",").allSatisfy{(0..<count).contains(Int($0) ?? -1)},"No such house for \(text) on \(id)")
        }
    }
    for p in WentworthArea.porches {
        // The side walls stop a player, and the way to the door stays open.
        let home=world.homes[p.id]!, side=WentworthArea.half-0.06
        precondition(!world.clear(home.point(p.x-side,0.5)) && !world.clear(home.point(p.x+side,0.5)),"Open porch side on \(p.id)")
    }
    for p in WentworthArea.porches+WentworthArea.hoods {
        let q=world.homes[p.id]!.point(p.x,0.4), hit=world.contact(v(q,p.top+1.5),v(q,p.top-0.6))
        precondition(hit != nil && hit!.point.y>p.top-0.2,"No roof over the door of \(p.id)")
    }
    for p in WentworthArea.panels {
        let home=world.homes[p.id]!, y=p.top-0.12
        let hit=world.contact(v(home.point(p.x,0.6),y),v(home.point(p.x,-0.3),y))
        precondition(hit != nil && distance(P(hit!.point.x,hit!.point.z),home.point(p.x,0))<0.2,"The panel on \(p.id) misses the wall")
    }
    print("Validated \(WentworthArea.porches.count) porches, \(WentworthArea.hoods.count) hoods and \(WentworthArea.panels.count) gable panels around Wentworth Road")
}
