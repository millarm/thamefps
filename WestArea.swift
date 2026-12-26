import Foundation
import simd

/// Shapes for houses listed in areas/west.json. This estate repeats a few
/// house types: red brick or burnt brick with red dressings, gabled wings,
/// white bay windows on brick plinths, and open timber porches. An entry is a
/// word and its values. House numbers count from 1 along the front, and
/// distances are metres from the left-hand end as seen from the street.
/// Sizes are estimates. Positions follow the game's own doors and windows.
///
///     burnt 1            dark brick front with red corners and window surrounds. "burnt 1 upper"
///                        leaves the ground floor red
///     clad 1             dark boards on the upper floor
///     wing 1 brick       two-storey gabled wing beside the door. The style names the gable:
///                        "brick", "tiled" (red hanging tiles), "burnt" (the whole wing) or "slate"
///     bay 1 lead         white bay window on a brick plinth, with a "lead" or "tiled" roof.
///                        It stands on the wing if there is one
///     hood 1             lean-to tiled roof on brackets over the door, up to the wing if there is one
///     porch 1            open gabled porch on two white posts
///     gable 0 5.3 slate  gable rising from the eaves: a wing style or "timber" (cream and dark).
///                        "light" after the style adds an attic window, and "hung" carries red
///                        tiles down over the upper floor
///     dormers 1          two white flat-topped dormers
///     dormer 1           one gabled dormer above the main window
///     end left lead      bay and windows on the end wall, for corner houses whose door is on the
///                        long side. Also "end right", and "burnt" for a dark brick end
struct WestShape {
    let kind:String, values:[Double], words:[String]
    init(_ text:String) {
        let parts=text.split(separator:" ").map(String.init)
        kind=parts[0]
        values=parts.dropFirst().compactMap(Double.init)
        words=parts.dropFirst().filter{Double($0)==nil}
    }
    var number:Int {Int(values.first ?? 1)}
    var style:String {words.first ?? "brick"}
    static let kinds:Set<String>=["burnt","clad","wing","bay","hood","porch","gable","dormers","dormer","end"]
    static let styles:Set<String>=["brick","tiled","burnt","slate","timber","lead","light","upper","hung","left","right"]
    static let wing=0.7, bay=0.5, hood=0.95, burnt=0x6b4c44, slate=0x454a4f, tile=0x8d4636, white=0xe9e6dc, lead=0x85898c
    /// Solid fronts as (house, distance along, depth, top), and porches as (house, door).
    static var solids=[(Int,Double,Double,Double)](), porches=[(Int,Double)](), hoods=[(Int,Double,Double)]()
    /// Bays on end walls as (house, middle, outward direction, top).
    static var ends=[(Int,P,P,Double)]()
    static func hasEnd(_ id:Int,_ left:Bool)->Bool {
        Areas.kit(id)=="west" && Areas.houses[id]?.shapes?.contains{$0.hasPrefix("end \(left ? "left":"right")")} == true
    }

    /// The wing covers the main windows and stops short of the door.
    static func wing(_ h:TowerseyHouse)->ClosedRange<Double> {
        let s=h.door>h.main ? 1.0:-1.0, outer=s>0 ? h.left+0.02:h.right-0.02
        let inner=h.door-s*max(0.78,min(1.28,h.width*0.2)/2+0.12), far=outer+s*min(4.3,abs(inner-outer))
        return min(outer,far)...max(outer,far)
    }
}

extension World {
    func westDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        let white=WestShape.white, brick=home.brick(id), dark=0x39322d
        let shapes=(house.shapes ?? []).map(WestShape.init)
        func part(_ x:Double,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        func both(_ f:Front,_ a:V,_ b:V,_ c:V,_ d:V,_ tint:Int) {f.m.quad(a,b,c,d,tint);f.m.quad(d,c,b,a,tint)}
        func both(_ f:Front,_ a:V,_ b:V,_ c:V,_ tint:Int) {f.m.tri(a,b,c,tint);f.m.tri(c,b,a,tint)}
        func solid(_ a:Double,_ b:Double,_ depth:Double,_ top:Double) {
            let c=[P(a,0),P(a,depth),P(b,depth),P(b,0)].map{home.point($0.x,$0.y)}
            for (p,q) in zip(c,c.dropFirst()) {barrier(p,q,0.02)}
            Areas.cover(c)
            WestShape.solids.append((id,(a+b)/2,depth,top))
        }
        /// Thin courses or boards across a rectangle or a gable.
        func courses(_ f:Front,_ low:Double,_ top:Double,_ step:Double,_ z:Double,_ tint:Int,_ half:(Double)->Double) {
            for y in stride(from:low+step*0.7,to:top,by:step) {f.panel(0,z,2*half(y),y-0.009,y+0.003,tint)}
        }
        /// A pitched roof whose ridge runs towards the street, with white barge boards.
        func pitched(_ f:Front,_ w:Double,_ front:Double,_ back:Double,_ eave:Double,_ peak:Double,_ verge:Int) {
            let slope=(peak-eave)/w, e=w+0.16, foot=eave-0.16*slope, drop=V(0,0.17,0)
            for s in [-1.0,1.0] {
                let low=f.pos(s*e,front,foot+0.05), rear=f.pos(s*e,back,foot+0.05), top=f.pos(0,front,peak+0.05), end=f.pos(0,back,peak+0.05)
                both(f,low,top,end,rear,tile)
                both(f,low-drop,top-drop,top,low,verge)
                both(f,low-drop,low,rear,rear-drop,verge)
            }
        }
        /// A gable whose ridge runs back until it disappears under the main roof.
        func gable(_ a:Double,_ b:Double,_ face:Double,_ style:String,_ light:Bool) {
            let mid=(a+b)/2, w=(b-a)/2
            guard let roof=roofs[id], let (p,ridge)=home.crest(roof,height,mid) else {preconditionFailure("No roof behind the gable on \(id)")}
            let back=dot(p-home.a,home.n), peak=min(ridge-0.06,height+w*0.95)
            let wall=["tiled":WestShape.tile,"burnt":WestShape.burnt,"slate":WestShape.slate,"timber":0xd9cfb4][style] ?? brick
            func half(_ y:Double)->Double {w*min(1,(peak-y)/(peak-height))}
            part(mid) { f in
                f.box(0,face/2,2*w,face,height-0.24,height,wall)
                f.m.tri(f.pos(-w,face,height),f.pos(w,face,height),f.pos(0,face,peak),wall)
                pitched(f,w,face+0.17,back,height,peak,white)
                if style=="tiled" {courses(f,height,peak-0.12,0.14,face+0.006,0x6b3329,half)}
                if style=="slate" {courses(f,height,peak-0.12,0.16,face+0.006,0x2f3337,half)}
                if style=="timber" {
                    f.box(0,face+0.015,2*w,0.03,height-0.1,height+0.06,dark)
                    for i in -3...3 {
                        let x=w*Double(i)/4
                        f.box(x,face+0.012,0.11,0.024,height,peak-abs(x)*(peak-height)/w-0.06,dark)
                    }
                }
                if light {
                    let top=min(height+1.5,peak-0.75)
                    nelsonSash(f,0,1.0,height+0.32,top,face+0.03,probe,id+Int(mid*9),lights:2)
                    f.box(0,face+0.05,1.12,0.1,height+0.25,height+0.32,white)
                }
            }
        }
        func wing(_ number:Int)->ClosedRange<Double>? {
            shapes.contains{$0.kind=="wing" && $0.number==number} ? WestShape.wing(TowerseyHouse(self,home,id,number,ground,height)):nil
        }
        for shape in shapes {
            let kind=shape.kind
            func unit()->TowerseyHouse {TowerseyHouse(self,home,id,shape.number,ground,height)}
            switch kind {
            case "burnt":
                let h=unit(), mid=(h.left+h.right)/2, upstairs=shape.words.contains("upper")
                let foot=upstairs ? h.storey:h.base+0.22, top=height-0.12
                part(mid) { f in
                    f.panel(0,0.021,h.width-0.01,foot,top,WestShape.burnt)
                    // A front gable carries the brick up to its verges.
                    if let roof=roofs[id], home.runs.count==1 {
                        for q in roof.positions(height,height) where q.y>height+0.7 && abs(dot(P(q.x,q.z)-home.a,home.n))<0.15 {
                            let x=dot(P(q.x,q.z)-home.a,home.u)-mid
                            f.m.tri(f.pos(-h.width/2,0.021,top),f.pos(h.width/2,0.021,top),f.pos(x,0.021,q.y-0.12),WestShape.burnt)
                        }
                    }
                    // Red blocks alternate up the corners and beside the windows.
                    func blocks(_ x:Double,_ low:Double,_ high:Double,_ inward:Double) {
                        for (i,y) in stride(from:low,to:high-0.05,by:0.225).enumerated() {
                            let w=i%2==0 ? 0.34:0.22
                            f.panel(x+inward*w/2,0.024,w,y,min(high,y+0.225),brick)
                        }
                    }
                    if h.left<0.1 {blocks(-h.width/2+0.005,foot,top,1)}
                    if h.right>distance(home.a,home.b)-0.1 {blocks(h.width/2-0.005,foot,top,-1)}
                    func surround(_ x:Double,_ w:Double,_ low:Double,_ high:Double) {
                        for s in [-1.0,1.0] {blocks(x+s*w/2,low-0.06,high+0.2,s)}
                        f.panel(x,0.026,w+0.4,high+0.02,high+0.22,brick)
                        f.panel(x,0.026,w+0.3,low-0.16,low-0.06,brick)
                    }
                    let door=h.door-mid, main=h.main-mid
                    if !upstairs {surround(main,h.window,h.base+0.82,h.head);surround(door,1.07,h.base+0.3,h.head)}
                    if let upper=h.upper {
                        surround(main,h.window,upper.lowerBound,upper.upperBound)
                        if h.width>4.95 {surround(door,min(1.28,h.width*0.2),upper.lowerBound+0.145,upper.upperBound)}
                    }
                    if h.width>8.05 {
                        if !upstairs {surround(0,1.08,h.base+1.11,h.head)}
                        surround(0,1.08,h.storey+0.92,min(height-0.29,h.storey+2.13))
                    }
                }
            case "clad":
                let h=unit(), low=h.storey-0.05, top=height-0.15
                part((h.left+h.right)/2) { f in
                    f.panel(0,0.022,h.width-0.02,low,top,WestShape.slate)
                    courses(f,low,top,0.159,0.026,0x2f3337) {_ in h.width/2-0.01}
                }
            case "wing":
                let h=unit(), r=WestShape.wing(h), d=WestShape.wing, w=(r.upperBound-r.lowerBound)/2, mid=(r.lowerBound+r.upperBound)/2
                let wall=shape.style=="burnt" ? WestShape.burnt:brick
                let bay=shapes.contains{$0.kind=="bay" && $0.number==shape.number}
                part(mid) { f in
                    f.box(0,d/2,2*w,d,h.base-0.6,height,wall)
                    f.panel(0,d+0.006,2*w,h.base-0.3,h.base+0.215,0x754632)
                    if shape.style=="burnt" {
                        for s in [-1.0,1.0] {
                            for (i,y) in stride(from:h.base+0.22,to:height,by:0.225).enumerated() {
                                let l=i%2==0 ? 0.34:0.22
                                f.panel(s*(w-l/2),d+0.004,l,y,min(height,y+0.225),brick)
                            }
                        }
                    }
                    func light(_ x:Double,_ q:Double,_ low:Double,_ high:Double,_ seed:Int,_ lights:Int) {
                        if shape.style=="burnt" {f.panel(x,d+0.008,q+0.44,low-0.16,high+0.2,brick)}
                        nelsonSash(f,x,q,low,high,d+0.03,probe,id+shape.number*7+seed,lights:lights)
                        f.box(x,d+0.05,q+0.14,0.1,low-0.08,low,white)
                    }
                    if !bay {light(0,min(1.9,2*w-0.9),h.base+0.85,h.head,1,3)}
                    if let u=h.upper {
                        if w>1.5 {for s in [-1.0,1.0] {light(s*w*0.4,0.82,u.lowerBound,u.upperBound,Int(s)+4,2)}}
                        else {light(0,min(1.5,2*w-0.7),u.lowerBound,u.upperBound,4,2)}
                    }
                }
                gable(r.lowerBound,r.upperBound,d+0.02,shape.style,false)
                solid(r.lowerBound,r.upperBound,d,height)
            case "bay":
                let h=unit(), r=wing(shape.number), z0=r==nil ? 0:WestShape.wing, d=WestShape.bay
                let x=r.map{($0.lowerBound+$0.upperBound)/2} ?? h.main
                let w=min(1.42,max(h.window/2+0.16,1.05)), sill=h.base+0.62, top=h.head+0.04
                part(x) { f in
                    f.box(0,z0+d/2,2*w,d,h.base-0.5,sill,brick)
                    f.box(0,z0+d/2,2*w,d,sill,top+0.16,white)
                    f.box(0,z0+d/2+0.03,2*w+0.12,d+0.06,sill-0.02,sill+0.05,white)
                    nelsonSash(f,0,2*w-0.16,sill+0.08,top,z0+d+0.012,probe,id+shape.number*7+1,lights:4)
                    for s in [-1.0,1.0] {
                        let g=Front(f.m,f.point(s*w,z0+d/2),s<0 ? f.n:-f.n)
                        nelsonSash(g,0,d-0.12,sill+0.08,top,0.012,probe,id+shape.number*7+Int(s)+3,lights:1)
                    }
                    let e=w+0.1, z=z0+d+0.12, eave=top+0.16
                    let limit=(h.upper?.lowerBound ?? height)-0.12
                    let rise=min(limit,eave+(shape.style=="tiled" ? 0.5:0.13)), cover=shape.style=="tiled" ? tile:WestShape.lead
                    let a=f.pos(-e,z,eave), b=f.pos(e,z,eave), c=f.pos(e-0.12,z0+0.01,rise), o=f.pos(-e+0.12,z0+0.01,rise)
                    f.m.quad(a,b,c,o,cover)
                    both(f,f.pos(-e,z0+0.01,eave),a,o,cover);both(f,f.pos(e,z0+0.01,eave),b,c,cover)
                    f.box(0,(z0+z)/2,2*e,z-z0,eave-0.1,eave,white)
                }
                solid(x-w,x+w,z0+d,top)
            case "hood":
                let h=unit(), r=wing(shape.number), s=h.door>h.main ? 1.0:-1.0
                var a=max(h.left+0.03,h.door-0.95), b=min(h.right-0.03,h.door+0.95)
                if let r {if s>0 {a=r.upperBound;b=h.right-0.03} else {a=h.left+0.03;b=r.lowerBound}}
                let d=WestShape.hood, low=h.head+0.16, high=min(low+0.56,(h.upper?.lowerBound ?? height)+0.02), l=(b-a)/2
                part((a+b)/2) { f in
                    both(f,f.pos(-l,d,low),f.pos(l,d,low),f.pos(l,0.02,high),f.pos(-l,0.02,high),tile)
                    f.box(0,d/2,2*l,d,low-0.06,low-0.015,white)
                    f.box(0,d+0.01,2*l,0.04,low-0.13,low+0.02,white)
                    for s in [-l,l] {
                        both(f,f.pos(s,0.02,low-0.03),f.pos(s,d,low),f.pos(s,0.02,high),white)
                        // Curved brackets become two straight timbers here.
                        let q=s-(s<0 ? -0.06:0.06)
                        f.box(q,0.05,0.07,0.07,low-0.75,low-0.05,white)
                        f.rod(f.pos(q,0.06,low-0.68),f.pos(q,d-0.12,low-0.08),0.035,white,5)
                    }
                }
                WestShape.hoods.append((id,h.door,ground+low))
            case "porch":
                let h=unit(), w=0.9, d=1.0, low=h.head+0.12, peak=low+0.78
                part(h.door) { f in
                    for s in [-1.0,1.0] {f.box(s*(w-0.06),d-0.06,0.11,0.11,h.base-0.3,low,white)}
                    for s in [-1.0,1.0] {f.box(s*(w-0.06),d/2,0.09,d,low-0.1,low,white)}
                    pitched(f,w,d+0.1,0.01,low,peak,white)
                    // Tie beam, king post and two struts leave the gable open.
                    f.box(0,d-0.04,2*w,0.08,low-0.1,low+0.02,white)
                    f.box(0,d-0.04,0.08,0.07,low,peak-0.08,white)
                    for s in [-1.0,1.0] {f.rod(f.pos(0,d-0.04,low+0.04),f.pos(s*w*0.46,d-0.04,low+0.39),0.032,white,5)}
                }
                Areas.cover([P(-w,0),P(-w,d),P(w,d),P(w,0)].map{home.point(h.door+$0.x,$0.y)})
                for s in [-1.0,1.0] {let p=home.point(h.door+s*(w-0.06),d-0.06);barrier(p,p+home.u*0.001,0.06)}
                WestShape.porches.append((id,h.door))
            case "gable":
                if shape.words.contains("hung") {
                    let a=shape.values[0], b=shape.values[1], h=TowerseyHouse(self,home,id,1,ground,height)
                    part((a+b)/2) { f in
                        f.panel(0,0.022,b-a,h.storey-0.05,height-0.1,WestShape.tile)
                        courses(f,h.storey-0.05,height-0.24,0.14,0.026,0x6b3329) {_ in (b-a)/2}
                    }
                }
                gable(shape.values[0],shape.values[1],0.34,shape.style,shape.words.contains("light"))
            case "dormers","dormer":
                let h=unit(), pair=kind=="dormers", mid=(h.left+h.right)/2
                for x in pair ? [mid-h.width*0.29,mid+h.width*0.29]:[h.main] {
                    guard let roof=roofs[id], let (p,ridge)=home.crest(roof,height,x) else {preconditionFailure("No roof for a dormer on \(id)")}
                    let depth = -dot(p-home.a,home.n), pitch=(ridge-height)/depth, face = -0.55
                    let foot=height-face*pitch-0.05, top=min(ridge-0.12,foot+1.32), w=pair ? 0.82:0.66
                    part(x) { f in
                        let back = -(top-height)/pitch-0.15
                        f.box(0,(face+back)/2,2*w,face-back,foot-0.3,top,pair ? white:tile)
                        nelsonSash(f,0,2*w-0.24,foot+0.16,top-0.1,face+0.02,probe,id+Int(x*9),lights:2)
                        if pair {f.box(0,(face+back)/2+0.08,2*w+0.24,face-back+0.16,top,top+0.09,WestShape.lead)}
                        else {
                            let peak=min(ridge-0.02,top+w*0.9), end = -(peak-height)/pitch-0.1
                            f.m.tri(f.pos(-w,face+0.005,top),f.pos(w,face+0.005,top),f.pos(0,face+0.005,peak),WestShape.slate)
                            pitched(f,w,face+0.14,end,top,peak,white)
                        }
                    }
                }
            case "end":cornerEnd(home,id,shape,ground,height,probe)
            default:preconditionFailure("Unknown shape \(kind) on \(id)")
            }
        }
    }

    /// The bay stands near the front corner. A deep end has windows behind it
    /// and none above it. A narrow end has two windows above a central bay.
    private func cornerEnd(_ home:Home,_ id:Int,_ shape:WestShape,_ ground:Double,_ height:Double,_ probe:Int) {
        let left=shape.words.contains("left"), burnt=shape.words.contains("burnt"), white=WestShape.white, brick=home.brick(id)
        let length=distance(home.a,home.b), x=left ? 0:length, u=left ? home.n:-home.n
        let plan=(town.buildings+survey.buildings).first{$0.id==id}!.points
        let depth = -plan.map{P(dot($0-home.a,home.u),dot($0-home.a,home.n))}.filter{abs($0.x-x)<0.5}.map(\.y).min()!
        precondition(depth>4,"End wall of \(id) is \(depth) m")
        let mid=home.point(x,-depth/2), out=P(-u.y,u.x), s=left ? 1.0:-1.0, narrow=depth<8
        let base=survey.height(mid)-ground+0.065, head=base+min(2.2,max(1.82,height-base-0.24))
        let upper=Home.upperWindow(base,height,roofs[id]?.vertices.map(\.z).max() ?? 0)
        let bay=narrow ? 0:s*(depth/2-2.35), w=1.42, d=WestShape.bay, sill=base+0.62, top=head+0.04
        parkMesh(mid,u) { f in
            f.m.offset=ground
            if burnt {
                let foot=base+0.22, high=height-0.12
                f.panel(0,0.021,depth-0.01,foot,high,WestShape.burnt)
                if let roof=roofs[id] {
                    for q in roof.positions(height,height) where q.y>height+0.7 && abs(dot(P(q.x,q.z)-mid,out))<0.15 {
                        f.m.tri(f.pos(-depth/2,0.021,high),f.pos(depth/2,0.021,high),f.pos(dot(P(q.x,q.z)-mid,u),0.021,q.y-0.12),WestShape.burnt)
                    }
                }
                for (i,y) in stride(from:foot,to:high-0.05,by:0.225).enumerated() {
                    let l=i%2==0 ? 0.34:0.22
                    for e in [-1.0,1.0] {f.panel(e*(depth/2-l/2-0.005),0.024,l,y,min(high,y+0.225),brick)}
                }
            }
            func light(_ x:Double,_ q:Double,_ low:Double,_ high:Double,_ seed:Int) {
                if burnt {f.panel(x,0.026,q+0.44,low-0.16,high+0.2,brick)}
                nelsonSash(f,x,q,low,high,0.045,probe,id+seed,lights:2)
                f.box(x,0.065,q+0.14,0.1,low-0.08,low,white)
            }
            if narrow {
                if let upper {for e in [-1.0,1.0] {light(e*min(1.15,depth*0.21),1.1,upper.lowerBound,upper.upperBound,Int(e)+3)}}
            } else {
                for (i,back) in [5.3,8.2].enumerated() where back<depth-0.8 {
                    let at=s*(depth/2-back)
                    light(at,1.1,base+0.86,head,11+i)
                    if let upper {light(at,1.1,upper.lowerBound,upper.upperBound,21+i)}
                }
            }
            f.box(bay,d/2,2*w,d,base-0.5,sill,brick)
            f.box(bay,d/2,2*w,d,sill,top+0.16,white)
            f.box(bay,d/2+0.03,2*w+0.12,d+0.06,sill-0.02,sill+0.05,white)
            nelsonSash(f,bay,2*w-0.16,sill+0.08,top,d+0.012,probe,id+31,lights:4)
            for e in [-1.0,1.0] {
                let g=Front(f.m,f.point(bay+e*w,d/2),e<0 ? f.n:-f.n)
                nelsonSash(g,0,d-0.12,sill+0.08,top,0.012,probe,id+33+Int(e),lights:1)
            }
            let e=w+0.1, z=d+0.12, eave=top+0.16, rise=min((upper?.lowerBound ?? height)-0.12,eave+0.3)
            let a=f.pos(bay-e,z,eave), b=f.pos(bay+e,z,eave), c=f.pos(bay+e-0.12,0.01,rise), o=f.pos(bay-e+0.12,0.01,rise)
            for q in [[a,b,c,o],[o,c,b,a]] {f.m.quad(q[0],q[1],q[2],q[3],WestShape.lead)}
            for (p,q,r) in [(f.pos(bay-e,0.01,eave),a,o),(f.pos(bay+e,0.01,eave),b,c)] {f.m.tri(p,q,r,WestShape.lead);f.m.tri(r,q,p,WestShape.lead)}
            f.box(bay,z/2,2*e,z,eave-0.1,eave,white)
        }
        self.tile(mid).offset=0
        let c=[P(bay-w,0),P(bay-w,d),P(bay+w,d),P(bay+w,0)].map{mid+u*$0.x+out*$0.y}
        for (p,q) in zip(c,c.dropFirst()) {barrier(p,q,0.02)}
        Areas.cover(c)
        WestShape.ends.append((id,mid+u*bay,out,top))
    }
}

func checkWestArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.kit(id)=="west" {
        for shape in (house.shapes ?? []).map(WestShape.init) {
            precondition(WestShape.kinds.contains(shape.kind) && shape.words.allSatisfy(WestShape.styles.contains),"Unknown shape \(shape.kind) on \(id)")
        }
    }
    for (id,x,depth,top) in WestShape.solids {
        // Solid to a player and to a shot, at the depth that is drawn.
        let home=world.homes[id]!, p=home.point(x,0), y=world.survey.height(p)
        precondition(!world.clear(home.point(x,depth)),"Open front on \(id)")
        let from=v(home.point(x,depth+1.5),y+0.45), hit=world.contact(from,from-v(home.n,0)*3)
        let found=hit.map{dot(P($0.point.x,$0.point.z)-p,home.n)} ?? -1
        precondition(top>1.8 && found>depth-0.15 && found<depth+0.7,"Front of \(id) at \(found), not \(depth)")
    }
    for (id,p,out,top) in WestShape.ends {
        let y=world.survey.height(p), from=v(p+out*2,y+0.45), hit=world.contact(from,from-v(out,0)*3)
        let found=hit.map{dot(P($0.point.x,$0.point.z)-p,out)} ?? -1
        precondition(!world.clear(p+out*WestShape.bay),"Open bay on the end of \(id)")
        precondition(top>1.8 && found>WestShape.bay-0.15 && found<WestShape.bay+0.7,"End bay of \(id) at \(found)")
    }
    let corners=Areas.houses.filter{Areas.kit($0.key)=="west"}.flatMap{$0.value.shapes ?? []}.filter{$0.hasPrefix("end ")}.count
    precondition(corners==WestShape.ends.count,"\(WestShape.ends.count) of \(corners) corner bays")
    for (id,x,low) in WestShape.hoods {
        let home=world.homes[id]!, p=home.point(x,0.5), hit=world.contact(v(p,low+0.9),v(p,low-0.3))
        precondition(hit != nil && low-world.survey.height(p)>1.95,"Hood on \(id)")
    }
    for (id,x) in WestShape.porches {
        // The way to the door passes between the posts.
        let home=world.homes[id]!
        for z in stride(from:0.7,through:1.5,by:0.1) {precondition(world.clear(home.point(x,z)),"Porch of \(id) blocks its door")}
    }
    print("Validated \(WestShape.solids.count) wings and bays, \(WestShape.ends.count) corner bays, \(WestShape.hoods.count) hoods and \(WestShape.porches.count) porches in the west")
}
