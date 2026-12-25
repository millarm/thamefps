import Foundation
import simd

/// Shapes for houses listed in areas/centre.json. House numbers count from 1
/// along the front and distances are metres from its left-hand end, as seen
/// from the street. All sizes are estimates.
///
/// Words of the chinnor and towersey kits need no prefix, for example
/// "front 0 4.3 2 #a65a3f" or "chimney 1". Other kits work with their name in
/// front: "west burnt 1", "hampden hood 0", "youens lean 0 6", "lea ...",
/// "cromwell ...", "wentworth ...". These are drawn here:
///
///     double 1             white box windows on both sides of a central door, to stand
///                          under a "youens lean" roof
///     box 1                the same below the main window only
///     infill 1 #e9e6dc     coloured panel from the main window down to the ground
///     balcony 1            dark railings and a tall window above the main window
///     court                four storeys of flats under a flat roof, with two stacks of
///                          balconies and a glazed entrance, as at Lee Court
///     fascia               deep white board under the eaves
///     slab 1               thin flat canopy over the door
///     portico 1            stone entablature on two columns in front of the door
///     pointed 1            dark open gable on timber brackets over the door
///     entry 13.6           square covered way through a terrace
///     roof 1.5 8           pitched roof of that rise and depth, for a house that the survey
///                          gives a flat one. These two stand on it:
///     peak 0 4.3 1.3 #a65a3f   gable in front, of a given height and colour
///     stack 1              chimney at the party wall after house 1
///
/// The survey gives some houses a flat roof. Gables and chimneys on those wait
/// until "ridge" in the data file has given them a pitched one.
enum CentreArea {
    static let kits:Set<String>=["west","hampden","youens","lea","cromwell","wentworth"]
    static let own:Set<String>=["double","box","infill","balcony","court","fascia","slab","portico","pointed","entry","roof","peak","stack"], ridged:Set<String>=["front","gable","chimney"]
    static let white=0xe9e6dc, box=0.42
    /// Places for the checks, as distances along a front and heights.
    static var boxes=[(Int,Double)](), slabs=[(Int,Double,Double)](), rails=[(Int,Double,Double)](), tops=[(Int,P,Double)]()
    static func words(_ text:String)->[String] {text.split(separator:" ").map(String.init)}
}

extension World {
    func centreDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        let white=CentreArea.white, dark=0x2f2e2d, span=distance(home.a,home.b)
        let pitched=(roofs[id]?.vertices.map(\.z).max() ?? 0)>0.8
        func pass(_ shapes:[String])->LocalHouse {
            LocalHouse(wall:house.wall,roof:house.roof,upperColour:house.upperColour,upper:house.upper,shapes:shapes,kit:nil,basis:house.basis)
        }
        var plain=[String](), kits=[String:[String]]()
        for text in house.shapes ?? [] {
            let w=CentreArea.words(text)
            if CentreArea.kits.contains(w[0]) {kits[w[0],default:[]].append(w.dropFirst().joined(separator:" "))}
            else if !CentreArea.own.contains(w[0]) && (pitched || !CentreArea.ridged.contains(w[0])) {plain.append(text)}
        }
        if !plain.isEmpty {chinnorDetails(home,id,pass(plain),ground,height,tile,probe)}
        for (kit,shapes) in kits.sorted(by:{$0.key<$1.key}) {
            switch kit {
            case "west":westDetails(home,id,pass(shapes),ground,height,tile,probe)
            case "hampden":hampdenDetails(home,id,pass(shapes),ground,height,tile,probe)
            case "youens":youensDetails(home,id,pass(shapes),ground,height,tile,probe)
            case "lea":leaParkDetails(home,id,pass(shapes),ground,height,tile,probe)
            case "cromwell":cromwellDetails(home,id,pass(shapes),ground,height,tile,probe)
            default:wentworthDetails(home,id,pass(shapes),ground,height,tile,probe)
            }
        }
        func part(_ x:Double,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        /// A shallow white bay with sash windows, flush under a lean-to roof.
        func bay(_ h:TowerseyHouse,_ x:Double,_ seed:Int) {
            let d=CentreArea.box, w=max(0.85,min(1.3,h.window/2+0.16)), top=h.head+0.1, sill=h.base+0.55
            part(x) { f in
                f.box(0,d/2,2*w,d,h.base-0.4,top,white)
                nelsonSash(f,0,2*w-0.26,sill,h.head,d+0.012,probe,id+seed,lights:2)
                f.box(0,d+0.05,2*w+0.08,0.12,sill-0.09,sill,white)
                for s in [-1.0,1.0] {
                    let g=Front(f.m,f.point(s*w,d/2),s<0 ? f.n:-f.n)
                    g.panel(0,0.012,d-0.16,sill,h.head,0x344451)
                }
            }
            let c=[P(-w,0),P(-w,d),P(w,d),P(w,0)].map{home.point(x+$0.x,$0.y)}
            for (a,b) in zip(c,c.dropFirst()) {barrier(a,b,0.02)}
            Areas.cover(c)
            CentreArea.boxes.append((id,x))
        }
        // The roof that "roof" adds: its rise, and half its depth with the eaves.
        let added=(house.shapes ?? []).map(CentreArea.words).first{$0[0]=="roof"}.map{(rise:Double($0[1])!,half:Double($0[2])!/2+0.3)}
        let eave=height+0.06
        func both(_ f:Front,_ q:[V],_ tint:Int) {
            for i in 1..<(q.count-1) {f.m.tri(q[0],q[i],q[i+1],tint);f.m.tri(q[i+1],q[i],q[0],tint)}
        }
        for text in house.shapes ?? [] {
            let words=CentreArea.words(text), value=words.compactMap(Double.init).first ?? 1
            guard CentreArea.own.contains(words[0]) else {continue}
            func unit()->TowerseyHouse {TowerseyHouse(self,home,id,Int(value),ground,height)}
            switch words[0] {
            case "double":
                // Without a central door there is room for one bay only.
                let h=unit(), mid=(h.left+h.right)/2
                if abs(h.door-mid)<0.3 {for s in [-1.0,1.0] {bay(h,mid+s*0.27*h.width,Int(value)*9+Int(s))}}
                else {bay(h,h.main,Int(value)*9)}
            case "box":
                let h=unit();bay(h,h.main,Int(value)*9)
            case "infill":
                let h=unit(), tint=words.last.flatMap{Areas.colour($0)} ?? white
                part(h.main) { f in
                    f.box(0,0.025,h.window+0.12,0.05,h.base,h.base+0.80,tint)
                    for i in 0...3 {
                        f.box((h.window+0.06)*(Double(i)/3-0.5),0.055,0.05,0.012,h.base+0.04,h.base+0.76,tint==white ? 0xc9c6bd:tint)
                    }
                }
            case "balcony":
                let h=unit()
                guard let upper=h.upper else {preconditionFailure("No upper floor for a balcony on \(id)")}
                let w=h.window+0.3, foot=h.storey+0.02, rail=upper.lowerBound+0.38, d=0.16
                part(h.main) { f in
                    f.box(0,d/2,w,d,foot-0.12,foot,0xb5b0a6)
                    f.panel(0,0.026,w-0.2,foot,upper.lowerBound,0x344451)
                    for x in [-(w-0.2)/2,0,(w-0.2)/2] {f.box(x,0.045,0.06,0.05,foot,upper.lowerBound,white)}
                    f.box(0,d-0.02,w,0.045,rail-0.05,rail,dark)
                    f.box(0,d-0.02,w,0.03,foot+0.06,foot+0.1,dark)
                    let bars=Int(w/0.12)
                    for i in 0...bars {f.box(w*(Double(i)/Double(bars)-0.5),d-0.02,0.022,0.022,foot,rail,dark)}
                }
                CentreArea.rails.append((id,h.main,ground+(foot+rail)/2))
            case "court":
                // A slab hides the shared two-storey windows. The openings
                // follow the measured height, divided into four storeys.
                let base=unit().base, floor=(height-base)/4, d=0.22, brick=home.brick(id)
                part(span/2) { f in
                    f.box(0,d/2,span-0.02,d,base-0.3,height-0.02,brick)
                    f.box(0,d+0.02,span,0.05,height-0.42,height-0.02,white)
                    f.box(0,d+0.015,span,0.03,base+floor-0.24,base+floor+0.02,white)
                    for i in 0...3 {
                        let row=base+floor*Double(i)
                        for (at,w,tall) in [(0.09,0.8,false),(0.24,1.6,false),(0.385,1.7,true),(0.497,0.75,false),(0.60,1.7,false),(0.707,0.75,false),(0.81,1.7,true)] {
                            let x=(at-0.5)*span
                            if i==0 && at==0.60 {
                                f.box(x,d+0.03,2.3,0.06,row,row+2.2,white)
                                for s in [-0.55,0.55] {f.panel(x+s,d+0.07,0.95,row+0.12,row+2.08,0x344451)}
                                f.box(x,d+0.5,2.7,1.0,row+2.28,row+2.4,white)
                                continue
                            }
                            if tall && i>0 {
                                // A glazed door beside a window, behind the railing.
                                f.panel(x,d+0.012,w+0.12,row+0.06,row+2.12,white)
                                f.panel(x-w*0.27,d+0.024,w*0.4,row+0.14,row+2.04,0x344451)
                                nelsonSash(f,x+w*0.24,w*0.44,row+0.85,row+2.04,d+0.03,probe,id+i*5+Int(at*90),lights:1)
                                let out=d+0.95, rail=row+1.0
                                f.box(x,d+0.475,2.7,0.95,row-0.13,row,0xb5b0a6)
                                for y in [row+0.1,rail] {
                                    f.box(x,out-0.03,2.7,0.035,y-0.035,y,dark)
                                    for s in [-1.33,1.33] {f.box(x+s,d+0.475,0.035,0.9,y-0.035,y,dark)}
                                }
                                for n in 0...18 {f.box(x-1.33+2.66*Double(n)/18,out-0.03,0.02,0.02,row,rail,dark)}
                                CentreArea.rails.append((id,x+span/2,ground+(row+rail)/2))
                            } else {
                                nelsonSash(f,x,w,row+0.88,row+2.05,d+0.03,probe,id+i*7+Int(at*90),lights:w>1 ? 2:1)
                                f.box(x,d+0.05,w+0.12,0.09,row+0.8,row+0.87,white)
                            }
                        }
                    }
                }
            case "fascia":
                part(span/2) {$0.box(0,0.045,span,0.09,height-0.27,height-0.02,white)}
            case "slab":
                let h=unit(), low=h.head+0.17
                part(h.door) { f in
                    f.box(0,0.42,1.9,0.84,low,low+0.11,white)
                    for s in [-1.0,1.0] {f.rod(f.pos(s*0.8,0.03,low-0.4),f.pos(s*0.8,0.66,low),0.025,white,5)}
                }
                CentreArea.slabs.append((id,h.door,ground+low))
            case "portico":
                let h=unit(), low=h.head+0.14, d=0.62, stone=0xc9c0ad
                part(h.door) { f in
                    f.box(0,d/2+0.02,2.04,d+0.04,low,low+0.26,stone)
                    f.box(0,d/2+0.06,2.2,d+0.12,low+0.26,low+0.35,stone)
                    for s in [-1.0,1.0] {
                        f.box(s*0.84,0.05,0.26,0.1,h.base-0.05,low,stone)
                        f.box(s*0.84,d-0.14,0.32,0.32,h.base-0.3,h.base+0.12,stone)
                        f.rod(f.pos(s*0.84,d-0.14,h.base+0.1),f.pos(s*0.84,d-0.14,low),0.115,stone,8)
                        f.box(s*0.84,d-0.14,0.3,0.3,low-0.1,low,stone)
                    }
                }
                CentreArea.slabs.append((id,h.door,ground+low))
            case "pointed":
                let h=unit(), w=0.82, d=0.72, low=h.head+0.02, peak=low+0.98
                part(h.door) { f in
                    for s in [-1.0,1.0] {
                        let foot=f.pos(s*(w+0.1),d+0.08,low-0.1), rear=f.pos(s*(w+0.1),0.01,low-0.1), top=f.pos(0,d+0.08,peak), end=f.pos(0,0.01,peak)
                        f.m.quad(foot,top,end,rear,tile);f.m.quad(rear,end,top,foot,tile)
                        f.rod(f.pos(s*(w+0.08),d+0.1,low-0.12),f.pos(0,d+0.1,peak-0.04),0.055,dark,5)
                        f.box(s*(w-0.04),0.05,0.09,0.09,low-0.75,low+0.05,dark)
                        f.box(s*(w-0.04),d/2,0.08,d,low-0.04,low+0.05,dark)
                        f.rod(f.pos(s*(w-0.04),0.07,low-0.65),f.pos(s*(w-0.04),d-0.1,low-0.02),0.035,dark,5)
                    }
                }
                CentreArea.slabs.append((id,h.door,ground+low))
            case "entry":
                let base=survey.height(home.point(value,0))-ground, top=base+2.2
                part(value) { f in
                    f.panel(0,0.03,0.96,base-0.05,top,0x1b1918)
                    for s in [-1.0,1.0] {f.box(s*0.52,0.03,0.08,0.06,base-0.05,top+0.08,white)}
                    f.box(0,0.03,1.12,0.06,top,top+0.08,white)
                }
            case "roof":
                let (rise,half)=added!, e=span/2+0.14, ridge=0.3-half, brick=home.brick(id)
                part(span/2) { f in
                    for z in [0.3,ridge*2-0.3] {both(f,[f.pos(-e,z,eave),f.pos(e,z,eave),f.pos(e,ridge,eave+rise),f.pos(-e,ridge,eave+rise)],tile)}
                    f.box(0,0.29,2*e,0.05,eave-0.16,eave,0x33302e)
                    f.box(0,ridge,2*e,0.2,eave+rise-0.03,eave+rise+0.05,tile)
                    for s in [-1.0,1.0] {
                        let x=s*(span/2-0.01), h=rise*(half-0.3)/half+0.24
                        both(f,[f.pos(x,0,height-0.1),f.pos(x,ridge*2,height-0.1),f.pos(x,ridge,height-0.12+h)],brick)
                        for z in [0.3,ridge*2-0.3] {
                            both(f,[f.pos(s*e,z,eave-0.17),f.pos(s*e,ridge,eave+rise-0.17),f.pos(s*e,ridge,eave+rise),f.pos(s*e,z,eave)],white)
                        }
                    }
                }
                CentreArea.tops.append((id,home.point(span*0.5,ridge*0.6),ground+eave+rise*0.3))
            case "peak":
                guard let (main,half)=added else {preconditionFailure("No roof behind \(text) on \(id)")}
                let v=words.compactMap(Double.init), a=v[0], b=v[1], rise=v[2], w=(b-a)/2, tint=Areas.colour(words.last)!
                part((a+b)/2) { f in
                    let face=0.22, front=0.42, e=w+0.16, slope=rise/w, foot=eave-0.16*slope, top=eave+rise, drop=V(0,0.18,0)
                    // The crest runs back until it meets the main slope.
                    let back=0.25-half*rise/main
                    f.box(0,face/2,2*w,face,height-0.24,eave,tint)
                    both(f,[f.pos(-w,face,eave),f.pos(w,face,eave),f.pos(0,face,top)],tint)
                    for s in [-1.0,1.0] {
                        let low=f.pos(s*e,front,foot), crest=f.pos(0,front,top+0.03)
                        both(f,[low,crest,f.pos(0,back,top+0.03),f.pos(s*e,0.25,foot)],tile)
                        both(f,[low-drop,crest-drop,crest,low],white)
                    }
                }
            case "stack":
                guard let (rise,half)=added else {preconditionFailure("No roof below \(text) on \(id)")}
                let x=min(span-0.42,max(0.42,home.limits[Int(value)])), p=home.point(x,0.3-half), brick=home.brick(id)
                parkMesh(p,home.u) { f in
                    f.m.offset=ground
                    let low=eave+rise, top=low+1.05
                    f.box(0,0,0.62,0.92,low-0.6,top,brick)
                    f.box(0,0,0.71,1.01,top-0.2,top-0.1,0x7d4838)
                    for z in [-0.23,0.23] {f.rod(f.pos(0,z,top-0.02),f.pos(0,z,top+0.3),0.105,0xb0603f,6)}
                }
                self.tile(p).offset=0
            default:break
            }
        }
    }
}

func checkCentreArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.kit(id)=="centre" {
        let home=world.homes[id]!, count=home.runs.count, length=distance(home.a,home.b)
        for text in house.shapes ?? [] {
            let words=CentreArea.words(text), values=words.compactMap(Double.init), kind=words[0]
            let known=CentreArea.own.union(CentreArea.kits).union(ChinnorShape.own).union(ChinnorShape.hampden.keys).union(TowerseyShape.kinds)
            precondition(known.contains(kind),"Unknown shape \(text) on \(id)")
            if ["double","box","infill","balcony","slab","portico","pointed"].contains(kind) {
                precondition(values.count==1 && (1...count).contains(Int(values[0])),"No such house for \(text) on \(id)")
            }
            if kind=="roof" {precondition(world.roofs[id]!.vertices.allSatisfy{$0.z<0.8} && values.count==2,"\(id) has a pitched roof already")}
            if kind=="peak" {precondition(values.count==3 && values[0]>=0 && values[0]<values[1] && values[1]<=length && Areas.colour(words.last) != nil,"Bad \(text) on \(id)")}
            if kind=="stack" {precondition((0...count).contains(Int(values[0])),"Bad \(text) on \(id)")}
            if kind=="entry" {precondition(values[0]>0.6 && values[0]<length-0.6,"Bad \(text) on \(id)")}
        }
    }
    for (id,x) in CentreArea.boxes {
        // Solid to a shot and to a player.
        let home=world.homes[id]!, p=home.point(x,0), from=v(p+home.n*1.0,world.survey.height(p)+0.4)
        let hit=world.contact(from,from-v(home.n,0)*3), depth=hit.map{dot(P($0.point.x,$0.point.z)-p,home.n)} ?? -1
        precondition(depth>0.3 && depth<CentreArea.box+0.2 && !world.clear(home.point(x,0.3)),"Box window on \(id) at \(depth)")
    }
    for (id,x,low) in CentreArea.slabs {
        // From above the slope of a pointed hood, beside its ridge.
        let home=world.homes[id]!, p=home.point(x+0.2,0.5), hit=world.contact(v(p,low+1.3),v(p,low-0.3))
        precondition(hit != nil && low-world.survey.height(p)>1.95,"Canopy on \(id)")
    }
    for (id,x,y) in CentreArea.rails {
        precondition(y-world.survey.height(world.homes[id]!.point(x,0))>2.3,"Balcony on \(id) is too low")
    }
    for (id,p,y) in CentreArea.tops {
        precondition(world.contact(v(p,y+2.5),v(p,y-0.3)) != nil,"Open roof on \(id)")
    }
    print("Validated \(CentreArea.boxes.count) box windows, \(CentreArea.slabs.count) canopies, \(CentreArea.tops.count) added roofs and \(CentreArea.rails.count) balconies in the centre")
}
