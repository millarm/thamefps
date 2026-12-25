import Foundation
import simd

/// Shapes for houses listed in areas/cromwell.json. The estate repeats a few
/// designs: houses whose roof sweeps down over a garage below a boarded
/// dormer, and pairs with flat-roofed garages in front.
///
/// A shape is written as "name" for every house of a block, or "name:0,2" for
/// the first and third. Houses count from the left, seen from the street.
///
///   chalet     garage under a sweep of tiles, with a boarded dormer above it
///   room       the garage is a room with a window. Use with chalet or flat
///   flat       flat-roofed garage beside the door
///   box        small flat-roofed brick porch beside the door
///   porch      the same under a lean-to tiled roof
///   dormer     boarded dormer on the slope of a roof with low eaves
///   garage     garage door in the wall, in place of the main window
///   ends       white boarding on the outer part of each house of a pair
///   both-ends  the same on both ends of a front that the survey treats as one house
///   no-drive   no paving to the garage
///   lea ...    a shape of the lea-park kit, for example "lea canopy:0"
///   towersey ... a shape of the towersey kit, for example "towersey gable 0 6 brick"
///
/// The survey outline already includes the garage, so the sweep of tiles
/// stands just in front of that wall and the dormer lies flat on it. Sizes,
/// colours and door styles are estimates.
enum CromwellArea {
    static let chalet=0.62, flat=1.5, box=0.95, white=0xe9e6dc, dark=0x3d3630
    static let names:Set<String>=["chalet","room","flat","box","porch","dormer","garage","ends","both-ends","no-drive"]
    struct Block {let id:Int, x,depth,top:Double}
    static var blocks=[Block](), dormers=[(Int,P,Double)]()
    static func has(_ house:LocalHouse,_ name:String,_ j:Int)->Bool {
        (house.shapes ?? []).contains { text in
            let parts=text.split(separator:":")
            return parts[0]==name && (parts.count==1 || parts[1].split(separator:",").contains{Int($0)==j})
        }
    }
    /// Shapes that another neighbourhood's file draws.
    static func kit(_ house:LocalHouse,_ name:String)->LocalHouse? {
        let list=(house.shapes ?? []).filter{$0.hasPrefix(name+" ")}.map{String($0.dropFirst(name.count+1))}
        guard !list.isEmpty else {return nil}
        return LocalHouse(wall:house.wall,roof:house.roof,upperColour:house.upperColour,upper:house.upper,shapes:list,kit:nil,basis:house.basis)
    }
}

extension World {
    func cromwellDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        if let own=CromwellArea.kit(house,"lea") {leaParkDetails(home,id,own,ground,height,tile,probe)}
        if let own=CromwellArea.kit(house,"towersey") {towerseyDetails(home,id,own,ground,height,tile,probe)}
        let brick=home.brick(id), white=CromwellArea.white, dark=CromwellArea.dark, count=home.runs.count
        let plots=(0..<count).map{TowerseyHouse(self,home,id,$0+1,ground,height)}
        func part(_ x:Double,_ material:SurfaceKind = .stone,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u,material:material) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        func boards(_ f:Front,_ x:Double,_ w:Double,_ low:Double,_ high:Double,_ z:Double) {
            f.panel(x,z,w,low,high,0xe7e4d9)
            for y in stride(from:low+0.14,to:high,by:0.159) {f.panel(x,z+0.004,w,y-0.012,y,0xaba99f)}
        }
        let middle=(home.a+home.b)/2
        let roads=town.roads.filter { road in
            road.width>=3.5 && zip(road.points,road.points.dropFirst()).contains{gap(middle,$0,$1)<45}
        }
        func gap(_ p:P,_ a:P,_ b:P)->Double {
            let d=b-a, t=max(0,min(1,dot(p-a,d)/max(1e-9,dot(d,d))))
            return distance(p,a+d*t)
        }
        for (j,h) in plots.enumerated() {
            func has(_ name:String)->Bool {CromwellArea.has(house,name,j)}
            let s=h.door>h.main ? 1.0:-1.0
            // The garage side runs from the outer wall to just short of the door.
            let inner=h.door-s*0.86, wall=s>0 ? h.left:h.right, outer=s*(inner-wall)>4.5 ? inner-s*4.5:wall
            let mid=(inner+outer)/2, half=abs(inner-outer)/2-0.01, base=h.base
            func solid(_ depth:Double,_ top:Double,_ x:Double,_ half:Double) {
                let c=[P(-half,0),P(-half,depth),P(half,depth),P(half,0)].map{home.point(x+$0.x,$0.y)}
                for (a,b) in zip(c,c.dropFirst()) {barrier(a,b,0.02)}
                Areas.cover(c)
                CromwellArea.blocks.append(.init(id:id,x:x,depth:depth,top:top))
            }
            /// The garage door stands towards the outer wall. A window fills a
            /// wide remainder.
            func opening(_ depth:Double,_ x:Double,_ half:Double) {
                let garage=has("garage") || !has("room"), w=min(2.42,2*half-0.36)
                let at=garage ? x-s*(half-w/2-0.18):x
                if garage {
                    GarageMouth.note(id,home,at,depth,w,paved:home.runs[j]>depth+2.2,shut:has("no-drive"))
                    let paint=[0xe6e3d9,0xe6e3d9,0x35496b,0xe6e3d9,0x33453c,0xcac6b8][(id/3+j*5)%6]
                    part(at,.metal) { f in
                        f.box(0,depth+0.015,w+0.14,0.05,base-0.06,base+2.14,white)
                        f.box(0,depth+0.035,w,0.05,base-0.03,base+2.06,paint)
                        for i in 1..<5 {f.box(0,depth+0.063,w-0.06,0.012,base+0.41*Double(i)-0.01,base+0.41*Double(i)+0.01,(paint>>1)&0x7f7f7f+0x202020)}
                        f.box(0,depth+0.075,0.13,0.04,base+0.86,base+0.92,0x2b2a28)
                    }
                }
                let from=garage ? at+s*(w/2+0.24):x-s*(half-0.35), to=x+s*(half-0.3), gap=s*(to-from)
                guard gap>0.55 else {return}
                let q=min(garage ? 1.45:2.3,gap)
                part((from+to)/2) { f in
                    self.nelsonSash(f,0,q,base+0.95,base+2.08,depth+0.03,probe,id+j*7+3,lights:q>1.8 ? 3:q>1 ? 2:1)
                    f.box(0,depth+0.05,q+0.14,0.12,base+0.86,base+0.95,white)
                }
            }
            func drive(_ depth:Double) {
                // Shrubs keep off the front of a garage even without a drive.
                if !has("room") {Areas.cover([P(-half,0),P(-half,depth+1.6),P(half,depth+1.6),P(half,0)].map{home.point(mid+$0.x,$0.y)})}
                guard !has("room") && !has("no-drive") && home.runs[j]>depth+2.2 else {return}
                let width=min(2.7,2*half), cx=mid-s*(half-width/2)
                let l=cx-width/2, r=cx+width/2
                // The kerb is not square to every house, so stop short of the road.
                func open(_ z:Double)->Bool {
                    [l,r].allSatisfy { x in
                        let p=home.point(x,z)
                        return !roads.contains { road in
                            zip(road.points,road.points.dropFirst()).contains{gap(p,$0,$1)<road.width/2+0.7}
                        }
                    }
                }
                var end=depth
                while end<home.runs[j]+1.2 && open(end+0.25) {end+=0.25}
                guard end>depth+2 else {return}
                Areas.cover([home.point(l,0),home.point(l,end),home.point(r,end),home.point(r,0)])
                let steps=Int(ceil((end-depth)/1.5))
                for i in 0..<steps {
                    let a=depth+(end-depth)*Double(i)/Double(steps), b=depth+(end-depth)*Double(i+1)/Double(steps)
                    surface([home.point(r,a),home.point(l,a),home.point(l,b),home.point(r,b)],0.045+0.006*Double((id/7+j)%4),[0x8d7f73,0x9a8a7c,0x77736d,0x857a72][(id+j)%4])
                }
            }
            if has("chalet"), let sill=h.upper {
                let d=CromwellArea.chalet, low=base+2.36, high=min(low+0.72,sill.lowerBound-0.1), front=d+0.2
                part(mid) { f in
                    f.box(0,d/2,2*half,d,base-0.6,low,brick)
                    let l=half+0.05, step=low-(high-low)*0.2/d
                    let a=f.pos(-l,front,step), b=f.pos(l,front,step), c=f.pos(l,0.03,high), o=f.pos(-l,0.03,high)
                    f.m.quad(a,b,c,o,tile)
                    f.box(0,front,2*l,0.05,step-0.16,step+0.01,white)
                    for (u,p,q) in [(-l,a,o),(l,b,c)] {
                        // The ends and their boards show from both sides.
                        let e=f.pos(u,0.02,step), drop=V(0,0.16,0)
                        f.m.tri(e,p,q,brick);f.m.tri(p,e,q,brick)
                        f.m.quad(p-drop,q-drop,q,p,white);f.m.quad(p,q,q-drop,p-drop,white)
                    }
                    // Tiles run up beside the dormer to the main eaves.
                    f.panel(0,0.021,2*half,high-0.02,height-0.1,tile)
                }
                // In a row, two neighbouring garages share one wide dormer.
                let k=s>0 ? j-1:j+1
                let shared=plots.indices.contains(k) && CromwellArea.has(house,"chalet",k) && (plots[k].door>plots[k].main)==(s<0)
                let near=h.width>6.3 && !shared ? h.main+s*(h.window/2+0.42):inner-s*0.42
                let far=shared ? wall:max(min(h.main-s*(h.window/2+0.42),h.right-0.12),h.left+0.12)
                part((near+far)/2) { f in
                    let w=abs(near-far), top=height-0.06
                    boards(f,0,w,high-0.03,top,0.027)
                    f.box(0,0.13,w+0.1,0.26,top-0.13,top+0.02,dark)
                    for e in [-1.0,1.0] {f.box(e*w/2,0.03,0.09,0.06,high-0.03,top,0xe7e4d9)}
                }
                opening(d,mid,half);solid(d,low,mid,half);drive(d)
            } else if has("flat") {
                let d=CromwellArea.flat, top=min(base+2.52,(h.upper?.lowerBound ?? 9)-0.2)
                part(mid) { f in
                    f.box(0,d/2,2*half,d,base-0.6,top-0.02,brick)
                    // The felt roof carries on over the door.
                    let a=min(0,s*(abs(h.door-mid)+0.72))-(s>0 ? half+0.08:0), b=max(0,s*(abs(h.door-mid)+0.72))+(s<0 ? half+0.08:0)
                    let l=max(a,h.left-mid+0.02), r=min(b,h.right-mid-0.02)
                    f.box((l+r)/2,(d+0.12)/2,r-l,d+0.12,top-0.16,top,dark)
                }
                opening(d,mid,half);solid(d,top,mid,half);drive(d)
            } else if has("garage") {
                let w=max(1.35,h.window/2+0.1)
                part(h.main) {$0.box(0,0.06,2*w,0.12,base-0.3,h.head+0.12,brick)}
                opening(0.12,h.main,w);drive(0)
            }
            if has("box") || has("porch") {
                // The box ends before the main window.
                let d=CromwellArea.box, a=h.door-s*0.66, b=h.main+s*(h.window/2+0.1), top=base+2.42
                let half=abs(a-b)/2, x=(a+b)/2
                if half>0.2 {
                    part(x) { f in
                        f.box(0,d/2,2*half,d,base-0.6,top-0.02,brick)
                        let e=h.door+s*0.7-x, c = -s*half
                        guard has("porch") else {f.box((e+c)/2,(d+0.1)/2,abs(e-c)+0.1,d+0.1,top-0.17,top,dark);return}
                        let l=min(e,c)-0.08, r=max(e,c)+0.08, z=d+0.18, low=top-0.08, high=min(top+0.5,(h.upper?.lowerBound ?? height)-0.1)
                        let a=f.pos(l,z,low), b=f.pos(r,z,low), q=f.pos(r,0.03,high), o=f.pos(l,0.03,high)
                        f.m.quad(a,b,q,o,tile)
                        f.box((l+r)/2,z/2,r-l,z,low-0.06,low-0.01,white)
                        f.box((l+r)/2,z,r-l,0.04,low-0.13,low+0.01,white)
                        for (u,p,g) in [(l,a,o),(r,b,q)] {
                            let t=f.pos(u,0.02,low)
                            f.m.tri(t,p,g,brick);f.m.tri(p,t,g,brick)
                        }
                    }
                    solid(d,top,x,half)
                }
            }
            if has("dormer") {
                guard let roof=roofs[id], let (p,ridge)=home.crest(roof,height,h.main) else {preconditionFailure("No roof for a dormer on \(id)")}
                let back=dot(p-home.a,home.n), pitch=(ridge-height)/(-back), face = -0.5
                let foot=height-face*pitch-0.08, top=min(foot+1.75,ridge-0.25), deep=(top-height)/pitch
                let w=min(1.9,half-0.1)
                part(mid) { f in
                    f.box(0,(face-deep)/2,2*w,deep+face,foot,top,white)
                    f.box(0,(face-deep)/2+0.08,2*w+0.24,deep+face+0.16,top-0.02,top+0.1,dark)
                    for y in stride(from:foot+0.2,to:top-0.05,by:0.17) {f.box(0,face+0.004,2*w,0.008,y-0.006,y+0.006,0xc9c5b8)}
                    for e in w>1.5 ? [-0.5,0.5]:[0.0] {
                        let q=w>1.5 ? w-0.3:min(1.9,2*w-0.5)
                        self.nelsonSash(f,e*w,q,foot+0.48,top-0.16,face+0.03,probe,id+j*7+Int(e*4),lights:q>1.3 ? 3:2)
                        f.box(e*w,face+0.05,q+0.12,0.1,foot+0.41,foot+0.48,white)
                    }
                }
                CromwellArea.dormers.append((id,home.point(mid,face-0.4),ground+foot))
            }
            if has("ends"), h.upper != nil {
                // Boards start beside the main window and run to the end of the pair.
                let e=j%2==0 ? -1.0:1.0, edge=h.main+e*(-s==e ? -1.0:1.0)*(h.window/2+0.12), end=e<0 ? h.left:h.right
                part((edge+end)/2) {boards($0,0,abs(end-edge)-0.02,h.storey,height-0.15,0.021)}
            }
            if has("both-ends"), h.upper != nil {
                let c=(h.left+h.right)/2, inner=abs(h.main-c)+h.window/2+0.12, w=h.width/2-inner
                for e in [-1.0,1.0] {part(c+e*(inner+w/2)) {boards($0,0,w-0.02,h.storey,height-0.15,0.021)}}
            }
        }
    }
}

func checkCromwellArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.kit(id)=="cromwell" {
        let count=world.homes[id]!.runs.count
        for text in house.shapes ?? [] where !text.hasPrefix("lea ") && !text.hasPrefix("towersey ") {
            let parts=text.split(separator:":")
            precondition(CromwellArea.names.contains(String(parts[0])),"Unknown shape \(text) on \(id)")
            precondition(parts.count==1 || parts[1].split(separator:",").allSatisfy{(0..<count).contains(Int($0) ?? -1)},"No such house for \(text) on \(id)")
        }
    }
    for b in CromwellArea.blocks {
        // A player meets the wall, and a shot from above meets the roof.
        let home=world.homes[b.id]!, p=home.point(b.x,b.depth*0.5), y=world.survey.height(p)
        precondition(!world.clear(home.point(b.x,b.depth)),"Open front on \(b.id)")
        let hit=world.contact(v(p,y+3.4),v(p,y+0.4))
        precondition(hit != nil && hit!.point.y-y>2,"No roof over \(b.id)")
    }
    for (id,p,foot) in CromwellArea.dormers {
        let hit=world.contact(v(p,foot+6),v(p,foot-2))
        precondition(hit != nil && hit!.point.y>foot+1,"No dormer on \(id)")
    }
    print("Validated \(CromwellArea.blocks.count) garages and porches and \(CromwellArea.dormers.count) roof dormers around Cromwell Avenue")
}
