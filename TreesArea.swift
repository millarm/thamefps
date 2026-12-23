import Foundation
import simd

/// Shapes for houses listed in areas/trees.json. Most houses here are single
/// bungalows whose gable faces the road. The usual front has a boarded or
/// painted middle that runs up into the gable, between two plain brick piers.
///
///     clad     that middle part in upperColour, with fine board lines
///     smooth   the same without the lines, for paint or flat panels
///     full     carries either of them across the whole front, without piers.
///              Unlike a pale `wall`, this leaves the garden wall in brick
///
/// The panel follows the surveyed roof. The width of the piers is an estimate.
enum TreesArea {
    static let pier=0.13, proud=0.022
    static let names:Set<String>=["clad","smooth","full"]
    /// The middle and top of each panel, for the checks.
    static var panels=[(id:Int,x:Double,top:Double)]()

    /// The height of the wall top along a front, as (metres from home.a, height).
    /// It is level at the eaves, or rises to the ridge where a gable faces the road.
    static func skyline(_ home:Home,_ roof:Roof?,_ eave:Double)->[(Double,Double)] {
        let length=distance(home.a,home.b)
        let line=(roof?.positions(eave,eave) ?? []).compactMap { q->(Double,Double)? in
            let d=P(q.x,q.z)-home.a, x=dot(d,home.u)
            return abs(dot(d,home.n))<0.12 && x>0.2 && x<length-0.2 ? (x,q.y):nil
        }
        return [(0,eave)]+line.sorted{$0.0<$1.0}+[(length,eave)]
    }
    static func height(_ line:[(Double,Double)],_ x:Double)->Double {
        for (p,q) in zip(line,line.dropFirst()) where x<=q.0 && q.0>p.0 {
            return p.1+(q.1-p.1)*max(0,x-p.0)/(q.0-p.0)
        }
        return line.last!.1
    }
}

extension World {
    func treesDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        guard house.has("clad") || house.has("smooth") else {return}
        guard let tint=Areas.colour(house.upperColour) else {preconditionFailure("House \(id) needs upperColour for its panel")}
        let line=TreesArea.skyline(home,roofs[id],height), limits=home.limits
        let groove=(tint>>1)&0x7f7f7f+((tint>>2)&0x3f3f3f)
        for j in home.runs.indices {
            let pier=house.has("full") ? 0.02:(limits[j+1]-limits[j])*TreesArea.pier, l=limits[j]+pier, r=limits[j+1]-pier, mid=(l+r)/2
            let low=survey.height(home.point(mid,0))-ground+0.065+0.215
            let stops=[l]+line.map(\.0).filter{$0>l && $0<r}+[r]
            func top(_ x:Double)->Double {TreesArea.height(line,x)-0.03}
            let at=home.point(mid,0)
            parkMesh(at,home.u) { f in
                f.m.offset=ground
                for (a,b) in zip(stops,stops.dropFirst()) {
                    f.m.quad(f.pos(a-mid,TreesArea.proud,low),f.pos(b-mid,TreesArea.proud,low),
                             f.pos(b-mid,TreesArea.proud,top(b)),f.pos(a-mid,TreesArea.proud,top(a)),tint)
                }
                guard house.has("clad") else {return}
                let peak=stops.map(top).max()!
                for y in stride(from:low+0.16,to:peak-0.1,by:0.16) {
                    // Each line stops where the sloping verge cuts it.
                    let inside=stride(from:l,through:r,by:0.05).filter{top($0)>y+0.02}
                    guard let a=inside.first, let b=inside.last, b-a>0.2 else {continue}
                    f.panel((a+b)/2-mid,TreesArea.proud+0.005,b-a,y-0.013,y,groove)
                }
            }
            self.tile(at).offset=0
            TreesArea.panels.append((id,mid,ground+top(mid)))
        }
    }
}

func checkTreesArea(_ world:World) {
    let wanted=Areas.houses.filter{Areas.kit($0.key)=="trees" && $0.value.shapes?.isEmpty==false}
    for (id,house) in wanted {
        for name in house.shapes! {precondition(TreesArea.names.contains(name),"Unknown shape \(name) on \(id)")}
        precondition(TreesArea.panels.contains{$0.id==id},"No panel on \(id)")
    }
    for p in TreesArea.panels {
        // A shot from the garden meets the front near the top of the panel.
        let home=world.homes[p.id]!, y=p.top-0.12
        let hit=world.contact(v(home.point(p.x,0.6),y),v(home.point(p.x,-0.3),y))
        precondition(hit != nil && distance(P(hit!.point.x,hit!.point.z),home.point(p.x,0))<0.2,"The panel on \(p.id) misses the wall")
    }
    print("Validated \(TreesArea.panels.count) panelled fronts in the tree streets")
}
