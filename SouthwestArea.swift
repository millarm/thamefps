import Foundation
import simd

/// Shapes for houses listed in areas/southwest.json. House numbers count from 1
/// along the front and distances are metres from its left-hand end, as seen
/// from the street. All sizes are estimates.
///
/// Two other kits work here, on the same house if need be:
///
///     youens ...      a word of YouensArea.swift, which includes those of
///                     WestArea.swift, ChinnorArea.swift and HampdenArea.swift
///     wentworth ...   a word of WentworthArea.swift
///
/// and these are drawn here. The first two make the detached houses of about
/// 1990 on Arnold Way, and the third the terraces on Conduit Hill Rise:
///
///     veranda 0 8.9         tiled lean-to roof across the front on white posts, or
///                           on brackets where the pavement is close
///     gablet 2.4            small white gable at the eaves above a bedroom window
///     clad 1 #e8e5da        boarded upper floor between brick piers. "full" after
///                           the colour carries it down to the ground
///     render 0 0 7.1 0      white render on a wall of a Maple Road house, from one end to the
///                           other as distances along and out from the front. "upper" after
///                           them leaves the ground floor in brick
enum SouthwestArea {
    static let kits=["youens","wentworth"], white=0xe9e6dc, half=0.82, face=0.27
    /// Places for the checks, as distances along a front and heights.
    static var verandas=[(id:Int,x:Double,low:Double,depth:Double,posts:[Double])]()
    static var gablets=[(id:Int,x:Double,y:Double)]()
}

extension World {
    func southwestDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        let white=SouthwestArea.white, span=distance(home.a,home.b)
        for kit in SouthwestArea.kits {
            let shapes=(house.shapes ?? []).filter{$0.hasPrefix(kit+" ")}.map{String($0.dropFirst(kit.count+1))}
            guard !shapes.isEmpty else {continue}
            let part=LocalHouse(wall:house.wall,roof:house.roof,upperColour:house.upperColour,upper:house.upper,shapes:shapes,kit:nil,basis:house.basis)
            if kit=="youens" {youensDetails(home,id,part,ground,height,tile,probe)}
            else {wentworthDetails(home,id,part,ground,height,tile,probe)}
        }
        func part(_ x:Double,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        func both(_ f:Front,_ q:[V],_ tint:Int) {
            for i in 1..<(q.count-1) {f.m.tri(q[0],q[i],q[i+1],tint);f.m.tri(q[i+1],q[i],q[0],tint)}
        }
        for text in house.shapes ?? [] {
            let words=text.split(separator:" ").map(String.init), values=words.dropFirst().compactMap(Double.init)
            switch words[0] {
            case "veranda":
                let a=max(0.03,values[0]), b=min(span-0.03,values[1]), mid=(a+b)/2, l=(b-a)/2
                let j=home.limits.lastIndex{$0<=mid}!, h=TowerseyHouse(self,home,id,j+1,ground,height), run=home.runs[j]
                // Where the pavement comes up to the wall, a narrower roof stands on brackets.
                let close=run>0.2 && run<2.2, d=close ? 0.75:run>0.2 ? 1.15:0.95
                let low=h.head+0.08, high=min(low+1.05,(h.upper?.lowerBound ?? height-0.1)-0.07)
                let inner=[(h.door+h.main)/2,2*h.door-(h.door+h.main)/2]
                let posts=close ? []:([a+0.09,b-0.09]+inner.filter{$0>a+0.9 && $0<b-0.9}).filter{abs($0-h.door)>0.75}
                part(mid) { f in
                    both(f,[f.pos(-l,d+0.12,low-0.03),f.pos(l,d+0.12,low-0.03),f.pos(l,0.01,high),f.pos(-l,0.01,high)],tile)
                    f.box(0,d/2,2*l,d,low-0.06,low-0.03,white)
                    f.box(0,d+0.1,2*l,0.03,low-0.16,low-0.01,white)
                    f.box(0,0.03,2*l,0.05,high-0.03,high+0.04,0x77746f)
                    for s in [-l,l] {both(f,[f.pos(s,0.01,low-0.05),f.pos(s,d+0.1,low-0.05),f.pos(s,0.01,high)],white)}
                    if close {
                        for x in [a+0.09,b-0.09,inner[0]] {f.rod(f.pos(x-mid,0.04,low-0.62),f.pos(x-mid,d-0.1,low-0.06),0.035,white,5)}
                    }
                    for x in posts {
                        let foot=survey.height(home.point(x,d-0.06))-ground
                        f.box(x-mid,d-0.06,0.1,0.1,foot-0.1,low-0.04,white)
                    }
                }
                for x in posts {let p=home.point(x,d-0.06);barrier(p,p+home.u*0.001,0.05)}
                Areas.cover([P(a,0),P(a,d+0.1),P(b,d+0.1),P(b,0)].map{home.point($0.x,$0.y)})
                SouthwestArea.verandas.append((id,mid,ground+low,d,posts))
            case "gablet":
                let x=values[0], w=SouthwestArea.half, z=SouthwestArea.face
                guard let roof=roofs[id], let (p,ridge)=home.crest(roof,height,x) else {preconditionFailure("No slope behind the gablet on \(id)")}
                let depth = -dot(p-home.a,home.n), pitch=(ridge-height)/depth, rise=min(0.78,ridge-height-0.2)
                part(x) { f in
                    let peak=height+rise, e=w+0.1, front=z+0.12, foot=height-0.1*rise/w, back=rise/pitch+0.1, drop=V(0,0.13,0)
                    f.box(0,z/2,2*w,z,height-0.16,height,white)
                    both(f,[f.pos(-w,z,height),f.pos(w,z,height),f.pos(0,z,peak)],white)
                    let crown=f.pos(0,front,peak+0.05), end=f.pos(0,-back,peak+0.05)
                    for s in [-1.0,1.0] {
                        let a=f.pos(s*e,front,foot+0.05), rear=f.pos(s*e,-0.25,foot+0.05)
                        both(f,[a,crown,end,rear],tile)
                        both(f,[a-drop,crown-drop,crown,a],0xf2f0e8)
                        both(f,[a-drop,a,rear,rear-drop],white)
                    }
                }
                SouthwestArea.gablets.append((id,x,ground+height+rise*0.4))
            case "clad":
                let h=TowerseyHouse(self,home,id,Int(values[0]),ground,height), w=h.width/2-0.27
                guard let tint=Areas.colour(words[2]) else {preconditionFailure("Bad colour in \(text)")}
                let low=words.contains("full") ? h.base+0.22:h.storey-0.05, top=height-0.15
                part((h.left+h.right)/2) { f in
                    f.panel(0,0.023,2*w,low,top,tint)
                    let line=tint-((tint>>3)&0x1f1f1f)
                    for y in stride(from:low+0.16,to:top-0.05,by:0.16) {f.panel(0,0.027,2*w,y-0.011,y,line)}
                }
            case "render":
                precondition(MapleRoad.ids.contains(id) && values.count==4,"Bad shape \(text) on \(id)")
                mapleRender(home,id,values,words.contains("upper"),ground,height)
            default:precondition(SouthwestArea.kits.contains(words[0]),"Unknown shape \(text) on \(id)")
            }
        }
    }
}

func checkSouthwestArea(_ world:World) {
    for v0 in SouthwestArea.verandas {
        // Tiles stop a shot from above, leave headroom below, and the posts are solid.
        let home=world.homes[v0.id]!, p=home.point(v0.x,0.5), hit=world.contact(v(p,v0.low+1.2),v(p,v0.low-0.3))
        precondition(hit != nil && v0.low-world.survey.height(p)>1.95,"Veranda on \(v0.id)")
        for x in v0.posts {precondition(!world.clear(home.point(x,v0.depth-0.06)),"Open post on \(v0.id)")}
    }
    for g in SouthwestArea.gablets {
        let home=world.homes[g.id]!, p=home.point(g.x,0), from=v(p+home.n*3,g.y), hit=world.contact(from,from-v(home.n,0)*4)
        let depth=hit.map{dot(P($0.point.x,$0.point.z)-p,home.n)} ?? -1
        precondition(abs(depth-SouthwestArea.face)<0.15,"Gablet on \(g.id) at \(depth)")
    }
    print("Validated \(SouthwestArea.verandas.count) verandas and \(SouthwestArea.gablets.count) gablets around Arnold Way")
}
