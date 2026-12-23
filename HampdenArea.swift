import Foundation
import simd

/// Shapes for houses listed in areas/hampden.json. A name on its own applies
/// to every house in the building. "wing 1" applies to the second house from
/// the left, as seen from the street. Positions follow the surveyed fronts.
/// All sizes here are plain estimates.
///
///     wing                    a gabled bay at the outer end of a pair
///     bay                     a shallow bay window on both floors
///     hood, porch             a tiled roof above the door, on brackets or posts
///     band                    a strip of upperColour below the bedroom windows
///     panel                   a white panel below the main bedroom window
///     white, tan, ochre, bare a different upper floor for one house of a pair
enum HampdenArea {
    static let paint=0xe9e6dc, glass=0x344451, wing=0.42, bay=0.44
    static let finishes=["white":0xe8e5da,"tan":0xa98c62,"ochre":0xc2ad84]
    static let names:Set<String>=["wing","bay","hood","porch","band","panel","white","tan","ochre","bare"]
    static var wings=[(Int,Double,Double)](), porches=[(Int,Double)]()

    /// Places on one house, measured from the middle of its front. These
    /// repeat the sizes that the shared front uses.
    struct Plan {
        let width,middle,base,storey,head,door,main,window:Double
        let upper:ClosedRange<Double>?
        /// The extent of the gabled bay. It hides whole windows, never parts.
        func wing(_ left:Bool)->ClosedRange<Double> {
            let s=left ? 1.0:-1.0, outer = -width/2
            let d=door*s, m=main*s
            let high=d<0 ? m-window/2-(width>8.05 ? 0.02:0.12):d-0.82
            let low=width>8.05 ? 0.56:-9.0
            let inner=max(low,min(high,outer+4.7))
            return left ? outer...inner:(-inner)...(-outer)
        }
    }
    static func plan(_ world:World,_ home:Home,_ id:Int,_ j:Int,_ ground:Double,_ height:Double)->Plan {
        let l=home.limits, width=l[j+1]-l[j], middle=(l[j]+l[j+1])/2
        let base=world.survey.height(home.point(middle,0))-ground+0.065, room=height-base
        let side=home.doors.map{$0[j]<0 ? -1.0:1.0} ?? ((id+j*37)%2==0 ? 1.0:-1.0)
        let peak=world.roofs[id]?.vertices.map(\.z).max() ?? 0
        return Plan(width:width,middle:middle,base:base,storey:min(3.12,max(2.29,room*0.5)),
                    head:base+min(2.2,max(1.82,room-0.24)),
                    door:home.doors?[j] ?? home.door ?? side*min(width*0.263,2.4),
                    main:-side*min(0.224*width,2.52),window:min(2.48,width*0.355),
                    upper:Home.upperWindow(base,height,peak))
    }
}

extension World {
    /// A white casement with small lights along the top.
    private func casement(_ f:Front,_ x:Double,_ w:Double,_ low:Double,_ high:Double,_ z:Double,_ probe:Int,_ seed:Int,_ lights:Int) {
        let white=HampdenArea.paint
        f.m.contactFinish(.glass)
        f.panel(x,z+0.004,w,low,high,HampdenArea.glass)
        windows.add(residential.probes[probe],probe,f,x,w-0.05,low+0.03,high-0.03,seed,inset:z+0.01)
        f.m.contactFinish(.wood)
        for i in 0...lights {
            f.box(x+(w-0.07)*(Double(i)/Double(lights)-0.5),z+0.025,0.07,0.06,low,high,white)
        }
        for y in [low+0.035,high-0.035,low+(high-low)*0.70] {f.box(x,z+0.025,w,0.06,y-0.035,y+0.035,white)}
        f.box(x,z+0.05,w+0.12,0.12,low-0.08,low,white)
        f.m.contactFinish(.stone)
    }

    func hampdenDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        let brick=home.brick(id), white=HampdenArea.paint
        for j in home.runs.indices {
            func has(_ name:String)->Bool {house.has(name) || house.has("\(name) \(j)")}
            let p=HampdenArea.plan(self,home,id,j,ground,height), at=home.point(p.middle,0)
            let seed=id+j*37
            parkMesh(at,home.u) { f in
                f.m.offset=ground
                for (name,tint) in HampdenArea.finishes where has(name) {
                    f.panel(0,0.029,p.width-0.02,p.base+p.storey,height-0.15,tint)
                }
                if has("bare") {f.panel(0,0.029,p.width-0.02,p.base+p.storey-0.02,height-0.12,brick)}
                if let upper=p.upper {
                    if has("band") {
                        let tint=Areas.colour(house.upperColour) ?? white
                        f.panel(0,0.029,p.width-0.06,p.base+p.storey-0.12,upper.lowerBound-0.06,tint)
                    }
                    if has("panel") {
                        f.box(p.main,0.02,p.window+0.14,0.05,p.head+0.17,upper.lowerBound-0.04,white)
                    }
                    if has("bay") {
                        let own=HampdenArea.finishes.first{has($0.key)}?.value ?? Areas.colour(house.upperColour) ?? white
                        bayWindow(f,p,upper,height,brick,own,tile,probe,seed)
                    }
                }
                if has("wing") {gabledBay(f,home,id,j,p,height,brick,tile,probe)}
                if has("hood") {doorRoof(f,p.door,p.head,0.80,1.9,nil,tile)}
                if has("porch") {doorRoof(f,p.door,p.head,1.25,2.3,p.base,tile)}
            }
            self.tile(at).offset=0
            if has("wing") {
                let r=p.wing(j==0), d=HampdenArea.wing
                HampdenArea.wings.append((id,p.middle+(r.lowerBound+r.upperBound)/2,ground+height))
                // The doorway stays open.
                let gap=(p.door-0.70)...(p.door+0.70)
                let pieces=r.contains(p.door) ? [(r.lowerBound,gap.lowerBound),(gap.upperBound,r.upperBound)]:[(r.lowerBound,r.upperBound)]
                for (a,b) in pieces where b-a>0.1 {barrier(home.point(p.middle+a,d),home.point(p.middle+b,d),0.02)}
            }
            if has("bay"), p.upper != nil {
                let w=p.window/2+0.1, d=HampdenArea.bay
                barrier(home.point(p.middle+p.main-w,d),home.point(p.middle+p.main+w,d),0.02)
            }
            if has("porch") {
                HampdenArea.porches.append((id,p.middle+p.door))
                Areas.cover([P(-1.15,0),P(-1.15,1.25),P(1.15,1.25),P(1.15,0)].map{home.point(p.middle+p.door+$0.x,$0.y)})
                for s in [-1.0,1.0] {
                    let q=home.point(p.middle+p.door+s*1.02,1.13)
                    barrier(q,q+home.n*0.02,0.06)
                }
            }
        }
    }

    /// The outer bay stands a little forward, below its own front gable.
    private func gabledBay(_ f:Front,_ home:Home,_ id:Int,_ j:Int,_ p:HampdenArea.Plan,_ height:Double,_ brick:Int,_ tile:Int,_ probe:Int) {
        let white=HampdenArea.paint, d=HampdenArea.wing, r=p.wing(j==0), seed=id+j*37
        let x=(r.lowerBound+r.upperBound)/2, half=(r.upperBound-r.lowerBound)/2, foot=p.base-0.5
        func wall(_ a:Double,_ b:Double,_ low:Double,_ high:Double) {
            if b-a>0.02 {f.box((a+b)/2,d/2,b-a,d,low,high,brick)}
        }
        let top=p.head+0.24
        wall(r.lowerBound,r.upperBound,top,height)
        if r.contains(p.door) {
            wall(r.lowerBound,p.door-0.70,foot,top);wall(p.door+0.70,r.upperBound,foot,top)
            // One window fits between the door and the inner corner.
            let s=p.door<x ? 1.0:-1.0, edge=p.door+s*0.70, end=s>0 ? r.upperBound:r.lowerBound
            let room=abs(end-edge)
            if room>1.0 {casement(f,(edge+end)/2,min(1.5,room-0.4),p.base+0.9,p.head,d,probe,seed+3,2)}
        } else {
            wall(r.lowerBound,r.upperBound,foot,top)
            casement(f,x,1.75,p.base+0.85,p.head,d,probe,seed+3,3)
        }
        if let upper=p.upper {casement(f,x,1.75,upper.lowerBound+0.05,upper.upperBound,d,probe,seed+5,3)}
        // The gable roof runs back until it meets the slope of the main roof.
        let roof=roofs[id]!, peak=roof.vertices.map(\.z).max()!
        let ridge=roof.vertices.filter{$0.z>peak-0.05}.map{dot(home.a-P($0.x,$0.y),home.n)}
        let depth=max(1.5,ridge.min() ?? 3)
        let rise=min(peak-0.02,half*0.95), pitch=rise/half, over=0.17, front=d+0.26
        f.m.tri(f.pos(x-half,d,height),f.pos(x+half,d,height),f.pos(x,d,height+rise),brick)
        let a=f.pos(x,front,height+rise+0.05), b=f.pos(x,-depth*rise/peak,height+rise+0.05), drop=V(0,0.19,0)
        for s in [-1.0,1.0] {
            let low=height+0.05-over*pitch
            let c=f.pos(x+s*(half+over),front,low), e=f.pos(x+s*(half+over),min(front-0.05,over*pitch*depth/peak),low)
            if s<0 {f.m.quad(c,a,b,e,tile);f.m.quad(c,e,b,a,tile)} else {f.m.quad(a,c,e,b,tile);f.m.quad(a,b,e,c,tile)}
            f.m.quad(c-drop,a-drop,a,c,white);f.m.quad(c-drop,c,a,a-drop,white)
            // Soffit between the boards and the brickwork.
            let q=f.pos(x+s*(half+over),d,low), t=f.pos(x,d,height+rise+0.05)
            f.m.quad(c-drop,a-drop,t-drop,q-drop,white);f.m.quad(c-drop,q-drop,t-drop,a-drop,white)
        }
        f.rod(a-v(f.n*0.05,0.03),b,0.07,0x5b4a43,7)
    }

    /// A shallow square bay on both floors. The main roof sweeps out above it.
    private func bayWindow(_ f:Front,_ p:HampdenArea.Plan,_ upper:ClosedRange<Double>,_ height:Double,_ brick:Int,_ finish:Int,_ tile:Int,_ probe:Int,_ seed:Int) {
        let d=HampdenArea.bay, w=p.window+0.2, x=p.main, white=HampdenArea.paint
        let sill=p.base+0.75, top=height-0.36, mid=p.head+0.10
        f.box(x,d/2,w,d,p.base-0.5,sill,brick)
        f.box(x,d/2,w,d,sill,mid,white)
        f.box(x,d/2,w,d,mid,top,finish)
        casement(f,x,w-0.12,sill+0.04,p.head,d,probe,seed+3,4)
        casement(f,x,w-0.12,upper.lowerBound,top-0.06,d,probe,seed+5,4)
        let l=w/2+0.16, front=d+0.20, low=height-0.36
        let q=[f.pos(x-l,front,low),f.pos(x+l,front,low),f.pos(x+l-0.3,-0.35,height+0.33),f.pos(x-l+0.3,-0.35,height+0.33)]
        f.m.quad(q[0],q[1],q[2],q[3],tile)
        for (s,k) in [(-1.0,0),(1.0,1)] {
            // Tiled cheeks close the sweep.
            let c=f.pos(x+s*l,0.02,low), e=q[k==0 ? 3:2]
            f.m.tri(q[k],c,e,tile);f.m.tri(q[k],e,c,tile)
        }
        f.box(x,front/2,2*l,front,low-0.05,low,white)
        f.box(x,front+0.03,2*l,0.07,low-0.10,low+0.02,0x342f2b)
    }

    /// A small tiled roof that leans on the wall above the front door.
    private func doorRoof(_ f:Front,_ x:Double,_ head:Double,_ depth:Double,_ width:Double,_ posts:Double?,_ tile:Int) {
        let white=HampdenArea.paint, low=head+0.22, high=low+0.46, l=width/2
        f.m.quad(f.pos(x-l,depth,low),f.pos(x+l,depth,low),f.pos(x+l,0.03,high),f.pos(x-l,0.03,high),tile)
        f.box(x,depth/2,width,depth,low-0.06,low-0.01,white)
        f.box(x,depth,width+0.02,0.05,low-0.13,low+0.02,white)
        for s in [-1.0,1.0] {
            let a=f.pos(x+s*l,0.03,low-0.02), b=f.pos(x+s*l,depth,low), c=f.pos(x+s*l,0.03,high)
            f.m.tri(a,b,c,white);f.m.tri(a,c,b,white)
            if let posts {f.box(x+s*(l-0.13),depth-0.12,0.10,0.10,posts-0.3,low-0.05,white)}
            else {f.rod(f.pos(x+s*(l-0.12),0.04,low-0.55),f.pos(x+s*(l-0.12),depth-0.15,low-0.08),0.035,white,6)}
        }
    }
}

func checkHampdenArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.area[id]=="hampden" {
        let count=world.homes[id]!.runs.count
        for shape in house.shapes ?? [] {
            let parts=shape.split(separator:" ").map(String.init)
            precondition(HampdenArea.names.contains(parts[0]) && parts.count<3,"Unknown shape \(shape) for \(id)")
            precondition(parts.count==1 || (0..<count).contains(Int(parts[1]) ?? -1),"No such house for \(shape) of \(id)")
        }
    }
    for (id,x,eave) in HampdenArea.wings {
        // The brick gable stands forward of the wall and above the eaves.
        let home=world.homes[id]!, from=v(home.point(x,4),eave+0.4)
        let hit=world.contact(from,from-v(home.n,0)*5)
        precondition(hit != nil && abs(dot(P(hit!.point.x,hit!.point.z)-home.a,home.n)-HampdenArea.wing)<0.3,"Gable of \(id)")
        precondition(!world.clear(home.point(x,0.2)))
    }
    for (id,x) in HampdenArea.porches {
        // The way to the door passes between the posts.
        let home=world.homes[id]!
        for z in stride(from:0.7,through:1.6,by:0.1) {precondition(world.clear(home.point(x,z)),"Porch of \(id) blocks its door")}
    }
    print("Validated \(HampdenArea.wings.count) gabled bays and \(HampdenArea.porches.count) porches around Hampden Avenue")
}
