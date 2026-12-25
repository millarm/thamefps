import Foundation
import simd

/// Shapes for houses listed in areas/lea-park.json. Most of these streets are
/// later estates whose houses have garages, porches and gables in front.
///
/// A shape is written as "name" for every house of a block, or "name:0,2" for
/// the first and third. Houses count from the left, seen from the street.
///
///   garage     gabled garage beside the door, with a tiled canopy over the door
///   snug       the same with a window in place of the garage door
///   leanto     garage beside the door under one roof that also covers the door
///   strip      the same at half the depth
///   porch      small projecting room beside the door under a lean-to roof
///   canopy     tiled canopy on brackets over the door
///   wing       two-storey gabled front beside the door
///   gablet     small gable over the main bedroom window
///   gable      one wide gable across the middle of a pair, or over a single house
///   gable-dark the same with dark boarding
///   white, cream, dark, slate, umber   finish of the upper floor
///   no-drive   no paving to the garage, where a hedge or wall stands across it
///   boards     white boarding on the outer part of the upper floor of a pair
///
/// Lidar shows the garages and lean-to roofs. Their positions follow the
/// game's own doors, and all sizes, colours and door styles are estimates.
enum LeaPark {
    static let garage=1.9, leanto=1.7, strip=0.9, porch=1.05, wing=0.9
    static let trim=0x4a3b32, timber=0x5a4335, cream=0xe3dac4, white=0xe9e6dc
    static let finishes=["white":0xe8e5da,"cream":0xe3dac4,"dark":0x4b3f3c,"slate":0x4a525b,"umber":0x53423d]
    /// Solid parts in front of a house, for the checks.
    struct Block {let id:Int, x,half,depth,top:Double}
    static var blocks=[Block](), drawn=Set<String>()
    static func has(_ house:LocalHouse,_ name:String,_ j:Int)->Bool {
        (house.shapes ?? []).contains { text in
            let parts=text.split(separator:":")
            guard parts[0]==name else {return false}
            return parts.count==1 || parts[1].split(separator:",").contains{Int($0)==j}
        }
    }
}

/// One house of a block, laid out like the shared front.
private struct LeaPlot {
    let world:World, home:Home, id:Int, j:Int, ground:Double, tiles:Int, probe:Int
    let base,height,x,width,side,door,main,storey,window:Double, sill:ClosedRange<Double>?
    init(_ world:World,_ home:Home,_ id:Int,_ j:Int,_ ground:Double,_ height:Double,_ tiles:Int,_ probe:Int) {
        self.world=world;self.home=home;self.id=id;self.j=j;self.ground=ground;self.height=height;self.tiles=tiles;self.probe=probe
        let l=home.limits
        width=l[j+1]-l[j];x=(l[j]+l[j+1])/2
        base=world.survey.height(home.point(x,0))-ground+0.065
        let at=home.places(id,j)
        side=at.side;door=at.door;main=at.main;window=at.window
        let room=height-base, peak=world.roofs[id]?.vertices.map(\.z).max() ?? 0
        sill=Home.upperWindow(base,height,peak)
        storey=sill==nil ? 2.58:min(3.12,max(2.29,room*0.5))
    }
    var brick:Int {home.brick(id)}
    /// From the outer wall to just short of the door.
    var beside:(Double,Double) {
        let outer = -side*(width/2-0.03), inner=door-side*1.0
        return ((outer+inner)/2,min(1.9,abs(outer-inner)/2))
    }
    var limit:Double {(sill?.lowerBound ?? height)-0.1}
    func mesh(_ material:SurfaceKind = .stone,_ draw:(Front)->Void) {
        let p=home.point(x,0)
        world.parkMesh(p,home.u,material:material) { f in f.m.offset=ground;draw(f) }
        world.tile(p).offset=0
    }
    /// A quad seen from both sides.
    func sheet(_ f:Front,_ a:V,_ b:V,_ c:V,_ d:V,_ tint:Int,_ under:Int) {
        f.m.quad(a,b,c,d,tint)
        let y=V(0,0.05,0)
        f.m.quad(d-y,c-y,b-y,a-y,under)
    }
    func solid(_ cx:Double,_ half:Double,_ depth:Double,_ top:Double) {
        let c=[P(-half,0),P(-half,depth),P(half,depth),P(half,0)].map{home.point(x+cx+$0.x,$0.y)}
        for (a,b) in zip(c,c.dropFirst()) {world.barrier(a,b,0.02)}
        Areas.cover(c)
        LeaPark.blocks.append(.init(id:id,x:x+cx,half:half,depth:depth,top:top))
    }
    /// A gabled roof whose ridge runs towards the street.
    func pitched(_ f:Front,_ cx:Double,_ half:Double,_ front:Double,_ back:Double,_ eave:Double,_ ridge:Double) {
        let h=half+0.16, y=eave-0.16*(ridge-eave)/half
        for s in [-1.0,1.0] {
            let a=f.pos(cx+s*h,front,y), b=f.pos(cx,front,ridge), c=f.pos(cx,back,ridge), d=f.pos(cx+s*h,back,y)
            if s<0 {sheet(f,d,a,b,c,tiles,LeaPark.trim)} else {sheet(f,a,d,c,b,tiles,LeaPark.trim)}
            let drop=V(0,0.17,0), out=v(home.n*0.015,0)
            if s<0 {f.m.quad(a-drop+out,b-drop+out,b+out,a+out,LeaPark.trim)}
            else {f.m.quad(b-drop+out,a-drop+out,a+out,b+out,LeaPark.trim)}
        }
    }
    /// A roof that falls from the wall towards the street.
    func slope(_ f:Front,_ l:Double,_ r:Double,_ depth:Double,_ low:Double,_ high:Double,_ end:Int) {
        sheet(f,f.pos(l,depth,low),f.pos(r,depth,low),f.pos(r,0.03,high),f.pos(l,0.03,high),tiles,LeaPark.trim)
        f.box((l+r)/2,depth-0.02,r-l,0.05,low-0.13,low+0.005,LeaPark.trim)
        for u in [l,r] {
            let a=f.pos(u,0.02,low-0.05), b=f.pos(u,depth,low-0.05), c=f.pos(u,0.02,high-0.03)
            f.m.tri(a,b,c,end);f.m.tri(b,a,c,end)
        }
    }
    func garageDoor(_ cx:Double,_ half:Double,_ depth:Double) {
        let w=min(2.45,2*half-0.5), paint=[0xe0ddd2,0x5a4335,0xe0ddd2,0x35496b,0x33453c,0xcac6b8][(id+j*5)%6]
        GarageMouth.note(id,home,x+cx,depth,w,paved:home.runs[j]>depth+2.2,shut:LeaPark.has(Areas.houses[id]!,"no-drive",j))
        mesh(.metal) { f in
            f.box(cx,depth+0.015,w+0.16,0.05,base-0.06,base+2.1,LeaPark.trim)
            f.box(cx,depth+0.035,w,0.05,base-0.03,base+2.02,paint)
            for i in 1..<5 {f.box(cx,depth+0.063,w-0.06,0.012,base+0.4*Double(i)-0.01,base+0.4*Double(i)+0.01,(paint>>1)&0x7f7f7f+0x101010)}
            f.box(cx,depth+0.075,0.13,0.04,base+0.86,base+0.92,0x2b2a28)
        }
    }
    /// Paving from the garage to where the house's own path ends.
    func drive(_ cx:Double,_ half:Double,_ depth:Double) {
        guard home.runs[j]>depth+2.2 && !LeaPark.has(Areas.houses[id]!,"no-drive",j) else {return}
        let reach=Home.approaches[id].flatMap{$0.indices.contains(j) && $0[j][0]>0.1 ? $0[j]:nil} ?? [home.runs[j],home.runs[j]]
        let across=home.drives[j] ? 2.72:0.97, lean=(reach[1]-reach[0])/across, mid=(reach[0]+reach[1])/2
        // The path's own slope says where the pavement runs. Ignore steep ones.
        func end(_ u:Double)->Double {min(home.runs[j]+1.5,mid+max(-0.35,min(0.35,lean))*(u-door))-0.05}
        let l=cx-half, r=cx+half, steps=max(1,Int(ceil((max(end(l),end(r))-depth)/1.5)))
        guard min(end(l),end(r))>depth+1 else {return}
        Areas.cover([home.point(x+l,0),home.point(x+l,end(l)),home.point(x+r,end(r)),home.point(x+r,0)])
        for i in 0..<steps {
            let s=Double(i)/Double(steps), t=Double(i+1)/Double(steps)
            func at(_ u:Double,_ k:Double)->P {home.point(x+u,depth+(end(u)-depth)*k)}
            world.surface([at(r,s),at(l,s),at(l,t),at(r,t)],0.045+0.006*Double((id/7+j)%4),[0x8d7f73,0x9a8a7c,0x77736d,0x857a72][(id+j)%4])
        }
    }
    func canopy(_ depth:Double=0.86) {
        mesh { f in
            let low=base+2.42, high=min(low+0.55,limit+0.05), half=min(0.95,width/2-abs(door)-0.02)
            slope(f,door-half,door+half,depth,low,high,LeaPark.trim)
            for s in [-1.0,1.0] {
                f.rod(f.pos(door+s*(half-0.1),0.04,low-0.62),f.pos(door+s*(half-0.1),depth-0.14,low-0.06),0.035,LeaPark.trim,5)
            }
        }
    }
    func garage(snug:Bool=false) {
        let (cx,half)=beside, d=LeaPark.garage, eave=base+2.26, ridge=min(eave+half*0.62,limit)
        mesh { f in
            f.box(cx,d/2,2*half,d,base-0.6,eave,brick)
            f.m.tri(f.pos(cx-half,d,eave),f.pos(cx+half,d,eave),f.pos(cx,d,ridge-0.03),brick)
            pitched(f,cx,half,d+0.2,-0.4,eave,ridge)
        }
        if snug {
            let w=min(2.1,2*half-0.7)
            mesh { f in
                world.nelsonSash(f,cx,w,base+0.86,base+2.0,d+0.03,probe,id+j*7,lights:w>1.5 ? 3:2)
                f.box(cx,d+0.05,w+0.14,0.12,base+0.78,base+0.86,LeaPark.white)
            }
        } else {garageDoor(cx,half,d)}
        solid(cx,half,d,eave);drive(cx,half,d);canopy()
    }
    func leanto(_ d:Double) {
        let (cx,half)=beside, low=base+2.3, high=min(base+storey+0.42,limit+0.05)
        mesh { f in
            f.box(cx,d/2,2*half,d,base-0.6,low,brick)
            slope(f,-width/2+0.01,width/2-0.01,d+0.22,low,high,brick)
        }
        garageDoor(cx,half,d);solid(cx,half,d,low);drive(cx,half,d)
    }
    func porch() {
        // The room fits between the front window and the door.
        let d=LeaPark.porch, a=door-side*0.66, b=main+side*(window/2+0.12)
        let half=abs(a-b)/2, cx=(a+b)/2, low=base+2.34, high=min(low+0.62,limit+0.05)
        guard half>0.3 else {canopy();return}
        let paint=[LeaPark.white,LeaPark.cream][id/3%2]
        mesh { f in
            f.box(cx,d/2,2*half,d,base-0.6,low,paint)
            nelson(f,cx,min(0.62,2*half-0.3),base+1.15,base+1.95,d+0.02)
            let l=min(cx-half,door-0.72), r=max(cx+half,door+0.72)
            slope(f,l-0.1,r+0.1,d+0.2,low,high,LeaPark.trim)
        }
        solid(cx,half,d,low)
    }
    func nelson(_ f:Front,_ cx:Double,_ w:Double,_ low:Double,_ high:Double,_ z:Double,_ lights:Int=1) {
        world.nelsonSash(f,cx,w,low,high,z,probe,id+j*7+Int(low*3),lights:lights)
    }
    func wing() {
        guard let sill else {return}
        let (cx,half)=beside, d=LeaPark.wing, ridge=height+half*0.62
        let paint=LeaPark.finishes.first{LeaPark.has(Areas.houses[id]!,$0.key,j)}?.value
        mesh { f in
            f.box(cx,d/2,2*half,d,base-0.6,height,brick)
            f.m.tri(f.pos(cx-half,d,height),f.pos(cx+half,d,height),f.pos(cx,d,ridge-0.03),paint ?? brick)
            if let paint {
                f.panel(cx,d+0.012,2*half+0.02,base+storey,height,paint)
                for s in [-1.0,1.0] {f.box(cx+s*(half+0.006),d/2,0.012,d,base+storey,height,paint)}
            }
            pitched(f,cx,half,d+0.22,-2*half,height,ridge)
            let w=min(2.0,2*half-0.9)
            for (low,high) in [(base+0.86,base+2.12),(sill.lowerBound,sill.upperBound)] {
                nelson(f,cx,w,low,high,d+0.03,3)
                f.box(cx,d+0.06,w+0.14,0.12,low-0.08,low,LeaPark.white)
            }
        }
        solid(cx,half,d,height)
    }
    func gablet() {
        let half=min(1.25,window/2+0.22), eave=height-0.12, ridge=eave+half*0.72
        mesh { f in
            f.m.tri(f.pos(main-half,0.2,eave),f.pos(main+half,0.2,eave),f.pos(main,0.2,ridge-0.03),brick)
            f.box(main,0.1,2*half,0.19,eave-0.12,eave,LeaPark.trim)
            pitched(f,main,half,0.32,-1.9,eave,ridge)
        }
    }
    func finish(_ tint:Int,_ name:String) {
        guard sill != nil else {return}
        let low=base+storey, top=height-0.15
        mesh { f in
            f.panel(0,0.021,width-0.02,low,top,tint)
            guard ["dark","slate","umber"].contains(name) else {return}
            for y in stride(from:low+0.14,to:top,by:0.159) {f.panel(0,0.026,width-0.02,y-0.012,y,(tint>>1)&0x7f7f7f)}
        }
    }
    func boards() {
        guard sill != nil else {return}
        let s=j==0 ? -1.0:1.0, w=width*0.62, cx=s*(width-w)/2, low=base+storey, top=height-0.15
        mesh { f in
            f.panel(cx,0.021,w-0.02,low,top,0xe7e4d9)
            for y in stride(from:low+0.14,to:top,by:0.159) {f.panel(cx,0.026,w-0.02,y-0.012,y,0xaba99f)}
        }
    }
}

extension World {
    func leaParkDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        for j in home.runs.indices {
            let plot=LeaPlot(self,home,id,j,ground,height,tile,probe)
            func has(_ name:String)->Bool {
                guard LeaPark.has(house,name,j) else {return false}
                LeaPark.drawn.insert("\(id) \(name)")
                return true
            }
            for (name,tint) in LeaPark.finishes where has(name) {plot.finish(tint,name)}
            _=has("no-drive")
            if has("boards") {plot.boards()}
            if has("garage") {plot.garage()}
            if has("snug") {plot.garage(snug:true)}
            if has("leanto") {plot.leanto(LeaPark.leanto)}
            if has("strip") {plot.leanto(LeaPark.strip)}
            if has("porch") {plot.porch()}
            if has("canopy") {plot.canopy()}
            if has("wing") {plot.wing()}
            if has("gablet") {plot.gablet()}
        }
        for name in ["gable","gable-dark"] where LeaPark.has(house,name,0) {
            LeaPark.drawn.insert("\(id) \(name)")
            leaGable(home,id,house,ground,height,tile,dark:name=="gable-dark")
        }
    }
    /// A wide gable in the middle of the front, level with the upper floor.
    private func leaGable(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,dark:Bool) {
        let span=distance(home.a,home.b), plot=LeaPlot(self,home,id,0,ground,height,tile,0)
        guard plot.sill != nil else {return}
        let half=min(3.3,span*0.32), low=plot.base+plot.storey, ridge=height+half*0.58
        let paint=dark ? LeaPark.timber:LeaPark.finishes.first{LeaPark.has(house,$0.key,0)}?.value ?? home.brick(id)
        let p=home.point(span/2,0)
        parkMesh(p,home.u) { f in
            f.m.offset=ground
            // The wall stays flat, so the shared windows still show in front.
            f.panel(0,0.024,2*half,low,height,paint)
            f.m.tri(f.pos(-half,0.22,height-0.05),f.pos(half,0.22,height-0.05),f.pos(0,0.22,ridge-0.03),paint)
            if dark {for y in stride(from:low+0.14,to:height-0.15,by:0.159) {f.panel(0,0.028,2*half,y-0.012,y,(paint>>1)&0x7f7f7f)}}
            plot.pitched(f,0,half,0.36,-2*half,height-0.05,ridge)
        }
        self.tile(p).offset=0
    }
}

func checkLeaParkArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.kit(id)=="lea-park" {
        for text in house.shapes ?? [] {
            precondition(LeaPark.drawn.contains("\(id) \(text.split(separator:":")[0])"),"Shape \(text) of \(id) was not drawn")
        }
    }
    for b in LeaPark.blocks {
        // Solid to a player and to a shot, with open ground in front.
        let home=world.homes[b.id]!, p=home.point(b.x,b.depth-0.3)
        precondition(!world.clear(home.point(b.x,b.depth)),"Open garage \(b.id)")
        let y=world.survey.height(p), hit=world.contact(v(p,y+12),v(p,y+0.4))
        precondition(hit != nil && hit!.point.y-y>2,"No roof over \(b.id)")
    }
    print("Validated \(LeaPark.blocks.count) solid projections in Lea Park")
}
