import Foundation
import simd

/// Shapes for houses listed in areas/north.json. Several streets here repeat
/// two designs of about 1970: terraces with pairs of flat-roofed garages well
/// forward of the doors, and pairs of houses under one sweep of roof.
///
/// A shape is written as "name" for every house of a block, or "name:0,2" for
/// the first and third. Houses count from the left, seen from the street.
///
///   garage     flat-roofed garage standing in front of the house, to one side of
///              the door, with a white board above its door
///   room       that garage is a room with a window
///   no-drive   no paving to it, where a wall or fence stands in the way
///   pair       garages of two houses under one slope of tiles, with one wide
///              boarded dormer. For fronts whose surveyed eaves are too low for
///              the "chalet" of the cromwell kit, and for pairs that the survey
///              treats as one house, which also get their second front door
///   cromwell ..., lea ..., west ..., hampden ..., towersey ...
///              a shape of that kit, for example "west wing 1 brick"
///
/// Garages stand 2.2 to 6.8 m in front of the houses, as the lidar shows for the
/// seven blocks that outbuildings.py found on these streets. Ours take their
/// place. Other positions follow the game's own doors. The remaining sizes and
/// all colours are estimates.
enum NorthArea {
    static let near=2.2, garage=6.8, pair=0.62, white=0xe9e6dc, dark=0x3d3630
    static let names:Set<String>=["garage","room","pair","no-drive"], kits=["cromwell","lea","west","hampden","towersey"]
    /// Solid parts, for the checks.
    static var blocks=[(id:Int,x:Double,near:Double,depth:Double)]()
}

extension World {
    func northDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        for name in NorthArea.kits {
            guard let own=CromwellArea.kit(house,name) else {continue}
            switch name {
            case "cromwell":cromwellDetails(home,id,own,ground,height,tile,probe)
            case "lea":leaParkDetails(home,id,own,ground,height,tile,probe)
            case "west":westDetails(home,id,own,ground,height,tile,probe)
            case "hampden":hampdenDetails(home,id,own,ground,height,tile,probe)
            default:towerseyDetails(home,id,own,ground,height,tile,probe)
            }
        }
        let brick=home.brick(id), white=NorthArea.white, dark=NorthArea.dark, count=home.runs.count
        let plots=(0..<count).map{TowerseyHouse(self,home,id,$0+1,ground,height)}
        func has(_ name:String,_ j:Int)->Bool {CromwellArea.has(house,name,j)}
        func part(_ x:Double,_ material:SurfaceKind = .stone,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u,material:material) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        func solid(_ l:Double,_ r:Double,_ depth:Double,_ near:Double=0) {
            let c=[P(l,near),P(l,depth),P(r,depth),P(r,near)].map{home.point($0.x,$0.y)}
            for (a,b) in zip(c,c.dropFirst()+c.prefix(1)) {barrier(a,b,0.02)}
            if near>0 {
                // Fill the middle so that nothing can stand inside.
                let x=(l+r)/2, half=(r-l)/2
                barrier(home.point(x,near+half),home.point(x,depth-half),half-0.05)
            }
            Areas.cover(c)
            NorthArea.blocks.append((id,(l+r)/2,near,depth))
        }
        func sash(_ x:Double,_ w:Double,_ low:Double,_ high:Double,_ z:Double,_ seed:Int) {
            part(x) { f in
                self.nelsonSash(f,0,w,low,high,z+0.03,probe,id+seed,lights:w>1.8 ? 3:w>0.9 ? 2:1)
                f.box(0,z+0.05,w+0.14,0.12,low-0.09,low,white)
            }
        }
        func garageDoor(_ x:Double,_ w:Double,_ z:Double,_ base:Double,_ top:Double,_ seed:Int) {
            let paint=[0xe6e3d9,0xe6e3d9,0x35496b,0xe6e3d9,0x7c3a33,0xcac6b8][(id/3+seed*5)%6]
            GarageMouth.note(id,home,x,z,w,paved:home.runs[min(seed,count-1)]>z+2.2,shut:has("no-drive",seed))
            part(x,.metal) { f in
                f.box(0,z+0.015,w+0.14,0.05,base-0.06,top+0.07,white)
                f.box(0,z+0.035,w,0.05,base-0.03,top,paint)
                for i in 1..<5 {
                    let y=base+(top-base)*Double(i)/5
                    f.box(0,z+0.063,w-0.06,0.012,y-0.01,y+0.01,(paint>>1)&0x7f7f7f+0x202020)
                }
                f.box(0,z+0.075,0.13,0.04,base+0.86,base+0.92,0x2b2a28)
            }
        }
        let middle=(home.a+home.b)/2
        func gap(_ p:P,_ a:P,_ b:P)->Double {
            let d=b-a, t=max(0,min(1,dot(p-a,d)/max(1e-9,dot(d,d))))
            return distance(p,a+d*t)
        }
        let roads=town.roads.filter { road in
            road.width>=3.5 && zip(road.points,road.points.dropFirst()).contains{gap(middle,$0,$1)<45}
        }
        /// Paving from a garage towards the road, stopping short of the kerb.
        func drive(_ l:Double,_ r:Double,_ depth:Double,_ run:Double,_ j:Int) {
            func open(_ z:Double)->Bool {
                [l,r].allSatisfy { x in
                    let p=home.point(x,z)
                    return !roads.contains { road in
                        zip(road.points,road.points.dropFirst()).contains{gap(p,$0,$1)<road.width/2+0.7}
                    }
                }
            }
            var end=depth
            while end<run+1.2 && open(end+0.25) {end+=0.25}
            guard end>depth+2 else {return}
            Areas.cover([home.point(l,0),home.point(l,end),home.point(r,end),home.point(r,0)])
            let steps=Int(ceil((end-depth)/1.5))
            for i in 0..<steps {
                let a=depth+(end-depth)*Double(i)/Double(steps), b=depth+(end-depth)*Double(i+1)/Double(steps)
                surface([home.point(r,a),home.point(l,a),home.point(l,b),home.point(r,b)],0.045+0.006*Double((id/7+j)%4),[0x8d7f73,0x9a8a7c,0x77736d,0x857a72][(id+j)%4])
            }
        }
        for (j,h) in plots.enumerated() where has("garage",j) {
            let s=h.door>h.main ? 1.0:-1.0, wall=s>0 ? h.left:h.right
            let inner=h.door-s*0.86, outer=s*(inner-wall)>3.1 ? inner-s*3.1:wall
            let l=min(inner,outer), r=max(inner,outer), mid=(l+r)/2, half=(r-l)/2-0.01, near=NorthArea.near, d=NorthArea.garage, deep=d-near
            // Gardens slope, so the walls start low and the door follows the drive.
            let base=max(h.base-0.6,min(h.base+0.6,survey.height(home.point(mid,d))-ground+0.05)), top=base+2.62
            part(mid) { f in
                f.box(0,near+deep/2,2*half,deep,min(h.base,base)-0.7,top-0.03,brick)
                f.box(0,near+deep/2+0.03,2*half+0.06,deep+0.08,top-0.03,top+0.05,dark)
                f.box(0,d+0.02,2*half,0.05,base+2.0,top+0.02,white)
            }
            let w=min(2.42,2*half-0.34)
            if has("room",j) {sash(mid,min(1.8,w),base+0.92,base+1.98,d,j*7+3)}
            else {garageDoor(mid,w,d,base,base+1.94,j)}
            solid(l+0.01,r-0.01,d,near)
            if !has("room",j) && !has("no-drive",j) && home.runs[j]>d+2.2 {drive(mid-w/2-0.1,mid+w/2+0.1,d,home.runs[j],j)}
        }
        if (house.shapes ?? []).contains(where:{$0.split(separator:":")[0]=="pair"}) {
            let first=plots[0], last=plots[count-1], length=distance(home.a,home.b), base=first.base
            // One surveyed house has its door towards one end, and the other door is ours.
            let turned=count==1 && first.door>length/2, second=turned ? 0.8:length-0.8
            let l=(turned ? second:first.door)+0.8, r=(count>1 ? last.door:turned ? first.door:second)-0.8
            // Two doors side by side in the middle leave no room for it.
            precondition(count<3,"Too many houses for a pair on \(id)")
            guard r-l>4.4 else {return}
            let mid=(l+r)/2, half=(r-l)/2, d=NorthArea.pair, low=base+2.36, high=low+0.7, front=d+0.2
            let peak=roofs[id]!.positions(height,height).map(\.y).max()!
            let top=min(peak-0.12,max(height-0.06,base+4.75)), back=top>height ? 2.6:0.0
            part(mid) { f in
                f.box(0,d/2,2*half,d,base-0.6,low,brick)
                let e=half+0.05, step=low-(high-low)*0.2/d
                let a=f.pos(-e,front,step), b=f.pos(e,front,step), c=f.pos(e,0.03,high), o=f.pos(-e,0.03,high)
                f.m.quad(a,b,c,o,tile)
                f.box(0,front,2*e,0.05,step-0.16,step+0.01,white)
                for (u,p,q) in [(-e,a,o),(e,b,c)] {
                    let g=f.pos(u,0.02,step), drop=V(0,0.16,0)
                    f.m.tri(g,p,q,brick);f.m.tri(p,g,q,brick)
                    f.m.quad(p-drop,q-drop,q,p,white);f.m.quad(p,q,q-drop,p-drop,white)
                }
                // The dormer stands on the slope and carries on above low eaves.
                let w=half-0.35, z=0.16
                if height>high {f.panel(0,0.021,2*half,high-0.02,height-0.1,tile)}
                f.box(0,(z-back)/2,2*w,z+back,high-0.05,top-0.02,0xe7e4d9)
                for y in stride(from:high+0.14,to:top-0.1,by:0.159) {f.panel(0,z+0.004,2*w,y-0.012,y,0xaba99f)}
                f.box(0,(0.34-back)/2,2*w+0.12,0.34+back,top-0.02,top+0.1,dark)
            }
            for s in [-1.0,1.0] {
                sash(mid+s*half*0.48,min(1.7,half-0.9),high+0.42,top-0.14,0.16,Int(s)+5)
                let j=s<0 ? 0:1, x=mid+s*half/2, w=min(2.3,half-0.3)
                if has("room",j) {sash(x,min(1.9,w),base+0.9,base+2.02,d,j*7+3)}
                else {
                    garageDoor(x,w,d,base,base+2.05,j)
                    let run=home.runs[min(j,count-1)]
                    if run>d+2.2 && !has("no-drive",j) {drive(x-w/2-0.1,x+w/2+0.1,d,run,j)}
                }
            }
            if count==1 {
                // The second front door matches the usual plain ones.
                part(second) { f in
                    f.box(0,0.035,1.04,0.07,base-0.08,base+2.12,white)
                    f.box(0,0.06,0.84,0.05,base-0.04,base+2.03,[0x34495c,0x5b3029,0x3f5748,0xe2dfd5][id%4])
                    f.box(0,0.09,0.5,0.02,base+1.2,base+1.85,0x344451)
                    f.box(0,0.3,1.2,0.5,base-0.4,base-0.02,0x8d8880)
                }
            }
            solid(l,r,d)
        }
    }
}

func checkNorthArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.kit(id)=="north" {
        let count=max(2,world.homes[id]!.runs.count)
        for text in house.shapes ?? [] where !NorthArea.kits.contains(where:{text.hasPrefix($0+" ")}) {
            let parts=text.split(separator:":")
            precondition(NorthArea.names.contains(String(parts[0])),"Unknown shape \(text) on \(id)")
            precondition(parts.count==1 || parts[1].split(separator:",").allSatisfy{(0..<count).contains(Int($0) ?? -1)},"No such house for \(text) on \(id)")
        }
    }
    for (id,x,near,depth) in NorthArea.blocks {
        // A player meets the front wall, and a shot from above meets the roof.
        let home=world.homes[id]!, p=home.point(x,(near+depth)*0.5), y=world.survey.height(p)
        precondition(!world.clear(home.point(x,depth)),"Open front on \(id)")
        let hit=world.contact(v(p,y+3.6),v(p,y+0.4))
        precondition(hit != nil && hit!.point.y-y>1.8,"No roof over \(id)")
    }
    print("Validated \(NorthArea.blocks.count) garage blocks in the north")
}
