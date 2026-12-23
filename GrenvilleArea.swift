import Foundation
import simd

/// Shapes for houses listed in areas/grenville.json. These estates repeat
/// detached houses whose tiled roof sweeps down over a garage in front.
///
///   raise brick, white or dark   upper floor that stands above a low front slope. The
///                                boarded finishes cover the half of each house away from the door
///   bay left white               two-storey boarded end beside a roof that sweeps down over
///                                the rest of the front. Also "right" and "dark"
///   sweep left dark              the same on a house whose survey roof has high eaves: draws the
///                                slope of tiles over the rest of the front, and boards the end
///   lea ...                      a shape of the lea-park kit, for example "lea leanto"
///   cromwell ...                 a shape of the cromwell kit, for example "cromwell garage"
///
/// Lidar gives the roof slope and ridge. The height and position of the raised
/// wall, the widths, the windows and the colours are estimates.
enum GrenvilleArea {
    static let white=0xe7e4d9, dark=0x4b3f3c, trim=0x4a3b32
    static let share=0.36
    struct Raised {let id:Int, p:P, foot:Double}
    static var raised=[Raised](), sweeps=[(id:Int,x:Double)]()
    static func words(_ text:String)->[String] {text.split(separator:" ").map(String.init)}
    static func known(_ text:String)->Bool {
        let w=words(text), finish=["white","dark"]
        switch w[0] {
        case "raise":return w.count==2 && (finish+["brick"]).contains(w[1])
        case "bay","sweep":return w.count==3 && ["left","right"].contains(w[1]) && finish.contains(w[2])
        case "lea","cromwell":return w.count>1
        default:return false
        }
    }
}

extension World {
    func grenvilleDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        if let own=CromwellArea.kit(house,"lea") {leaParkDetails(home,id,own,ground,height,tile,probe)}
        if let own=CromwellArea.kit(house,"cromwell") {cromwellDetails(home,id,own,ground,height,tile,probe)}
        let brick=home.brick(id), span=distance(home.a,home.b), trim=GrenvilleArea.trim
        func part(_ x:Double,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        func both(_ f:Front,_ a:V,_ b:V,_ c:V,_ d:V,_ tint:Int,_ under:Int) {
            let y=V(0,0.05,0)
            f.m.quad(a,b,c,d,tint);f.m.quad(d-y,c-y,b-y,a-y,under)
        }
        func boards(_ f:Front,_ x:Double,_ w:Double,_ low:Double,_ high:Double,_ z:Double,_ white:Bool) {
            f.panel(x,z,w,low,high,white ? GrenvilleArea.white:GrenvilleArea.dark)
            for y in stride(from:low+0.14,to:high,by:0.159) {f.panel(x,z+0.004,w,y-0.012,y,white ? 0xaba99f:0x2f2725)}
        }
        /// A wall between l and r whose own roof runs back to the ridge.
        func lift(_ l:Double,_ r:Double,_ face:Double,_ foot:Double,_ top:Double,_ back:Double,_ ridge:Double,_ draw:(Front,Double)->Void) {
            let mid=(l+r)/2, w=(r-l)/2+0.012
            part(mid) { f in
                f.panel(0,face,2*w,foot,top,brick)
                for s in [-1.0,1.0] {
                    let a=f.pos(s*w,face,foot), b=f.pos(s*w,face,top), c=f.pos(s*w,back,ridge)
                    f.m.tri(a,b,c,brick);f.m.tri(c,b,a,brick)
                }
                let e=w+0.1, front=face+0.24, step=top-0.24*(ridge-top)/(face-back)
                both(f,f.pos(-e,front,step+0.06),f.pos(e,front,step+0.06),f.pos(e,back,ridge+0.06),f.pos(-e,back,ridge+0.06),tile,trim)
                f.box(0,front,2*e,0.05,step-0.1,step+0.07,trim)
                for s in [-1.0,1.0] {
                    let a=f.pos(s*e,front,step+0.05), b=f.pos(s*e,back,ridge+0.05), drop=V(0,0.16,0)
                    f.m.quad(a-drop,b-drop,b,a,trim);f.m.quad(a,b,b-drop,a-drop,trim)
                }
                draw(f,mid)
            }
            GrenvilleArea.raised.append(.init(id:id,p:home.point(mid,min(face,0)-0.5),foot:ground+foot))
        }
        func window(_ f:Front,_ x:Double,_ w:Double,_ low:Double,_ high:Double,_ z:Double,_ seed:Int) {
            nelsonSash(f,x,w,low,high,z,probe,id+seed,lights:w>1.8 ? 3:w>1 ? 2:1)
            f.box(x,z+0.02,w+0.12,0.1,low-0.08,low,GrenvilleArea.white)
        }
        let plots=home.runs.indices.map{TowerseyHouse(self,home,id,$0+1,ground,height)}
        for text in house.shapes ?? [] {
            let w=GrenvilleArea.words(text)
            guard ["raise","bay","sweep"].contains(w[0]) else {continue}
            let base=plots.map(\.base).max()!, left=w.count>2 && w[1]=="left", white=w.last=="white"
            if w[0]=="sweep" {
                let h=plots[0], edge=h.left+(left ? GrenvilleArea.share:1-GrenvilleArea.share)*h.width
                let l=left ? edge:h.left, r=left ? h.right:edge, low=h.base+2.36, depth=0.75
                precondition(h.upper != nil,"A sweep needs two floors on \(id)")
                part((l+r)/2) { f in
                    let e=(r-l)/2+0.03, a=f.pos(-e,depth,low), b=f.pos(e,depth,low), c=f.pos(e,0.27,height-0.04), d=f.pos(-e,0.27,height-0.04)
                    both(f,a,b,c,d,tile,trim)
                    f.box(0,depth,2*e,0.05,low-0.13,low+0.01,trim)
                    // Raised lower edge of each course of tiles.
                    let rise=height-0.04-low, courses=Int(rise/0.17)
                    for i in 1..<courses {
                        let t=Double(i)/Double(courses)
                        f.box(0,depth+(0.27-depth)*t+0.008,2*e,0.02,low+rise*t-0.012,low+rise*t+0.004,(tile>>1)&0x7f7f7f+0x0c0c0c)
                    }
                    f.box(0,depth/2,2*e,depth,low-0.07,low-0.03,trim)
                    for (s,p,q) in [(-e,a,d),(e,b,c)] {
                        let o=f.pos(s,0.01,low), t=f.pos(s,0.01,height-0.04)
                        f.m.quad(o,p,q,t,brick);f.m.quad(t,q,p,o,brick)
                    }
                }
                let m=left ? (h.left+edge)/2:(edge+h.right)/2
                part(m) {boards($0,0,GrenvilleArea.share*h.width-0.05,h.storey,height-0.12,0.021,white)}
                if !left {
                    // The kits put a garage on the left of a central door.
                    part(m) { f in
                        let q=min(2.3,GrenvilleArea.share*h.width-0.3)
                        f.box(0,0.06,q+0.3,0.12,h.base-0.3,h.storey-0.02,brick)
                        f.box(0,0.135,q+0.14,0.05,h.base-0.06,h.base+2.14,GrenvilleArea.white)
                        f.box(0,0.155,q,0.05,h.base-0.03,h.base+2.06,0xe6e3d9)
                        for i in 1..<5 {f.box(0,0.183,q-0.06,0.012,h.base+0.41*Double(i)-0.01,h.base+0.41*Double(i)+0.01,0x8b8c88)}
                    }
                }
                GrenvilleArea.sweeps.append((id,(l+r)/2))
                continue
            }
            // The ridge of the surveyed roof, and its slope down to the front.
            let points=roofs[id]!.positions(height,height), ridge=points.map(\.y).max()!
            let crest=points.filter{$0.y>ridge-0.1}, back=crest.map{dot(P($0.x,$0.z)-home.a,home.n)}.reduce(0,+)/Double(crest.count)
            precondition(back < -3 && ridge>height+1.5,"No slope to raise on \(id)")
            let pitch=(ridge-height)/(-back), top=min(base+5.2,ridge-0.7)
            if w[0]=="bay" {
                let l=left ? 0:span*(1-GrenvilleArea.share), r=left ? span*GrenvilleArea.share:span
                lift(l,r,0.24,height-0.25,top,back,ridge) { f,_ in
                    boards(f,0,r-l,height-0.2,top-0.04,0.25,white)
                    window(f,0,min(1.6,r-l-0.7),top-1.5,top-0.3,0.27,3)
                }
            } else {
                let face=height-base>2.95 ? 0.24:-1.6, foot=face>0 ? height-0.6:height-face*pitch-0.12
                lift(0,span,face,foot,top,back,ridge) { f,mid in
                    for (j,h) in plots.enumerated() {
                        let s=h.door>h.main ? 1.0:-1.0, centre=(h.left+h.right)/2-mid
                        if w[1] != "brick" {boards(f,centre-s*h.width*0.2,h.width*0.6-0.02,foot,top-0.04,face+0.01,white)}
                        window(f,centre-s*h.width*0.23,min(1.9,h.width*0.34),max(foot+0.22,top-1.5),top-0.3,face+0.03,j*7+1)
                        window(f,centre+s*h.width*0.3,min(1.15,h.width*0.2),max(foot+0.22,top-1.4),top-0.3,face+0.03,j*7+2)
                    }
                }
            }
        }
    }
}

func checkGrenvilleArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.kit(id)=="grenville" {
        for text in house.shapes ?? [] {precondition(GrenvilleArea.known(text),"Unknown shape \(text) on \(id)")}
    }
    for r in GrenvilleArea.raised {
        // A shot from above meets the raised roof, not the low slope below it.
        let hit=world.contact(v(r.p,r.foot+7),v(r.p,r.foot-2))
        precondition(hit != nil && hit!.point.y>r.foot+0.6,"No raised floor on \(r.id)")
    }
    for s in GrenvilleArea.sweeps {
        let p=world.homes[s.id]!.point(s.x,0.55), y=world.survey.height(p), hit=world.contact(v(p,y+4.5),v(p,y+1.6))
        precondition(hit != nil && hit!.point.y-y>2.1,"No sweep of tiles on \(s.id)")
    }
    print("Validated \(GrenvilleArea.raised.count) raised floors and \(GrenvilleArea.sweeps.count) sweeping roofs around Grenville Way")
}
