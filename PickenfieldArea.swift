import Foundation
import simd

/// Shapes for houses listed in areas/pickenfield.json. The first word can name
/// another kit, with the rest as in that kit's file: "lea", "chinnor" (which
/// includes the words of TowerseyArea.swift), "west", "youens" or "wentworth".
///
/// These are drawn here. Numbers count houses from 1 along the front:
///
///     awning 1     deep tiled lean-to roof from the front door to the main window,
///                  with a dark box bay below it, as on the estate around Hunt Road
///     surround 1   white Georgian door case with a small pediment
///     attic 3      that many flat-topped white dormers, evenly spaced
///     store 1      brick store beside the front door under its own lean-to roof
///     ledge        thin flat canopy over every front door, as on the tall pairs of
///                  Beatrice Gardens. It takes no number
///
/// Positions follow the game's own doors, windows and roofs. Sizes are estimates.
enum PickenfieldArea {
    static let kits=["lea","chinnor","west","youens","wentworth"], own:Set<String>=["awning","surround","attic","store","ledge"]
    static let white=0xe9e6dc, dark=0x40352f, lead=0x85898c, awning=0.95, bay=0.55, store=1.35
    /// Places for the checks: roofs as (house, x, height) and solid parts as (house, x, depth).
    static var roofs=[(Int,Double,Double)](), solids=[(Int,Double,Double)](), dormers=0
}

extension World {
    func pickenfieldDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        for name in PickenfieldArea.kits {
            guard let own=CromwellArea.kit(house,name) else {continue}
            switch name {
            case "lea":leaParkDetails(home,id,own,ground,height,tile,probe)
            case "chinnor":chinnorDetails(home,id,own,ground,height,tile,probe)
            case "west":westDetails(home,id,own,ground,height,tile,probe)
            case "youens":youensDetails(home,id,own,ground,height,tile,probe)
            default:wentworthDetails(home,id,own,ground,height,tile,probe)
            }
        }
        let white=PickenfieldArea.white, dark=PickenfieldArea.dark, brick=home.brick(id), span=distance(home.a,home.b)
        func part(_ x:Double,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        /// A flat shape seen from both sides.
        func both(_ f:Front,_ q:[V],_ tint:Int) {
            for i in 1..<(q.count-1) {f.m.tri(q[0],q[i],q[i+1],tint);f.m.tri(q[i+1],q[i],q[0],tint)}
        }
        func solid(_ x:Double,_ half:Double,_ depth:Double) {
            let c=[P(x-half,0),P(x-half,depth),P(x+half,depth),P(x+half,0)].map{home.point($0.x,$0.y)}
            for (p,q) in zip(c,c.dropFirst()) {barrier(p,q,0.02)}
            Areas.cover(c)
            PickenfieldArea.solids.append((id,x,depth))
        }
        /// A lean-to roof between two distances along the front.
        func lean(_ a:Double,_ b:Double,_ d:Double,_ low:Double,_ high:Double,_ trim:Int) {
            let l=(b-a)/2
            part((a+b)/2) { f in
                both(f,[f.pos(-l,d,low),f.pos(l,d,low),f.pos(l,0.01,high),f.pos(-l,0.01,high)],tile)
                f.box(0,d/2,2*l,d,low-0.05,low-0.012,trim)
                f.box(0,d+0.012,2*l,0.03,low-0.15,low+0.02,trim)
                for s in [-l,l] {both(f,[f.pos(s,0.01,low-0.03),f.pos(s,d,low),f.pos(s,0.01,high)],trim)}
            }
            PickenfieldArea.roofs.append((id,(a+b)/2,ground+low))
        }
        for text in house.shapes ?? [] {
            let words=text.split(separator:" ").map(String.init)
            if words[0]=="ledge" {
                for j in 1...home.runs.count {
                    let h=TowerseyHouse(self,home,id,j,ground,height), low=h.head+0.16, w=min(1.7,2*min(h.door-h.left,h.right-h.door)-0.05)
                    part(h.door) { f in
                        f.box(0,0.36,w,0.72,low,low+0.12,PickenfieldArea.lead)
                        f.box(0,0.725,w,0.03,low-0.02,low+0.13,white)
                    }
                    PickenfieldArea.roofs.append((id,h.door,ground+low))
                }
                continue
            }
            guard PickenfieldArea.own.contains(words[0]), let number=Int(words[1]) else {continue}
            if words[0]=="attic" {
                guard let roof=roofs[id] else {preconditionFailure("No roof for the dormers on \(id)")}
                for i in 0..<number {
                    let x=span*(Double(i)+0.5)/Double(number)
                    guard let (p,ridge)=home.crest(roof,height,x) else {preconditionFailure("No ridge for a dormer on \(id)")}
                    let pitch=(ridge-height)/(-dot(p-home.a,home.n)), face = -0.5
                    let foot=height-face*pitch-0.05, top=min(ridge-0.12,foot+1.25), w=0.62
                    part(x) { f in
                        let back = -(top-height)/pitch-0.15
                        f.box(0,(face+back)/2,2*w,face-back,foot-0.3,top,white)
                        nelsonSash(f,0,2*w-0.2,foot+0.14,top-0.1,face+0.02,probe,id+i*5,lights:2)
                        f.box(0,(face+back)/2+0.08,2*w+0.24,face-back+0.16,top,top+0.09,PickenfieldArea.lead)
                    }
                    PickenfieldArea.dormers+=1
                }
                continue
            }
            let h=TowerseyHouse(self,home,id,number,ground,height), s=h.door>h.main ? 1.0:-1.0
            switch words[0] {
            case "awning":
                let half=min(h.window/2+0.12,1.35), d=PickenfieldArea.awning, z=PickenfieldArea.bay
                let ends=[h.door+s*0.85,h.main-s*(half+0.2)].sorted()
                let low=h.head+0.17, high=min(low+0.6,(h.upper?.lowerBound ?? height)-0.09)
                lean(max(h.left+0.03,ends[0]),min(h.right-0.03,ends[1]),d,low,high,dark)
                let sill=h.base+0.55
                part(h.main) { f in
                    f.box(0,z/2,2*half,z,h.base-0.5,sill,brick)
                    f.box(0,z/2,2*half,z,sill,low-0.04,dark)
                    nelsonSash(f,0,2*half-0.2,sill+0.1,h.head,z+0.012,probe,id+number*7,lights:3)
                }
                solid(h.main,half,z)
            case "surround":
                let top=h.head+0.1
                part(h.door) { f in
                    for s in [-1.0,1.0] {
                        f.box(s*0.66,0.07,0.17,0.14,h.base-0.05,top,white)
                        f.box(s*0.66,0.09,0.23,0.18,top-0.1,top,white)
                    }
                    f.box(0,0.13,1.66,0.26,top,top+0.17,white)
                    both(f,[f.pos(-0.83,0.24,top+0.17),f.pos(0.83,0.24,top+0.17),f.pos(0,0.24,top+0.55)],white)
                    for s in [-1.0,1.0] {
                        both(f,[f.pos(s*0.92,0.32,top+0.15),f.pos(0,0.32,top+0.6),f.pos(0,0.01,top+0.6),f.pos(s*0.92,0.01,top+0.15)],PickenfieldArea.lead)
                        both(f,[f.pos(s*0.92,0.32,top+0.15),f.pos(0,0.32,top+0.6),f.pos(0,0.32,top+0.5),f.pos(s*0.8,0.32,top+0.11)],white)
                    }
                }
                PickenfieldArea.roofs.append((id,h.door,ground+top))
            default:
                // Between the outer wall and the door.
                let outer=s>0 ? h.right-0.03:h.left+0.03, inner=h.door+s*0.62
                let half=abs(outer-inner)/2, x=(outer+inner)/2, d=PickenfieldArea.store
                precondition(half>0.3,"No room for a store beside the door of \(id)")
                let low=h.base+2.1, high=min(low+0.75,(h.upper?.lowerBound ?? height)-0.05)
                part(x) {f in f.box(0,d/2,2*half,d,h.base-0.5,low-0.02,brick)}
                lean(x-half,x+half,d+0.14,low,high,brick)
                solid(x,half,d)
            }
        }
    }
}

func checkPickenfieldArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.kit(id)=="pickenfield" {
        let count=world.homes[id]!.runs.count
        for text in house.shapes ?? [] where !PickenfieldArea.kits.contains(where:{text.hasPrefix($0+" ")}) {
            let words=text.split(separator:" ").map(String.init), number=words.count==2 ? Int(words[1]) ?? 0:0
            if text=="ledge" {continue}
            precondition(PickenfieldArea.own.contains(words[0]) && number>0 && (words[0]=="attic" || number<=count),"Bad shape \(text) on \(id)")
        }
    }
    for (id,x,low) in PickenfieldArea.roofs {
        // A shot from above lands on the roof, which leaves room to walk below.
        let home=world.homes[id]!, p=home.point(x,0.15), hit=world.contact(v(p,low+1.2),v(p,low-0.3))
        precondition(hit != nil && low-world.survey.height(p)>1.9,"Roof over the door of \(id)")
    }
    for (id,x,depth) in PickenfieldArea.solids {
        // Solid to a player and to a shot, at the depth that is drawn.
        let home=world.homes[id]!, p=home.point(x,0), y=world.survey.height(p)
        precondition(!world.clear(home.point(x,depth)),"Open front on \(id)")
        let from=v(home.point(x,depth+1),y+0.4), hit=world.contact(from,from-v(home.n,0)*2)
        let found=hit.map{dot(P($0.point.x,$0.point.z)-p,home.n)} ?? -1
        precondition(abs(found-depth)<0.2,"Front of \(id) at \(found), not \(depth)")
    }
    print("Validated \(PickenfieldArea.roofs.count) door roofs, \(PickenfieldArea.solids.count) bays and stores and \(PickenfieldArea.dormers) dormers around Pickenfield")
}
