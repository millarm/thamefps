import Foundation
import simd

/// Shapes for houses listed in areas/towersey.json. Each entry is a word and
/// its values: house numbers count from 1 along the front, and distances are
/// metres from the left-hand end as seen from the street. Sizes are estimates.
///
///     chimney 1          stack on the ridge at the party wall after house 1 (0 is the left end)
///     paint 2, brick 2   one house of a row in white paint or in brick
///     garage 1           garage door in place of the main ground-floor window
///     canopy 1           tiled lean-to roof over the door and main window
///     porch 1            gabled porch on two posts
///     bay 1 2 dark       bay with 1 or 2 floors. "white" and "brick" name the walls, "mixed" is brick
///                        under a white gable, "timbered" is white under a dark timbered gable,
///                        and "dark" adds crossed timbers between the floors. "flat" is white with a
///                        level top, to stand below an attic
///     gable 0 6.5 tiled  gable rising from the eaves: "brick", "tiled", "render", "timber" (cream and
///                        dark), "slats" (dark strips on the upper wall colour) or "coping" (plain brick).
///                        A third number limits its height
///     timber 0 6.5       cream upper wall with dark timbers
///     panel 0 4          white boarded panel on the upper wall
///     piers              brick strips between boarded upper walls
///     oval 1             oval plaque above the door, on a brick pier
///     passage 27         arched way through a terrace
///     rubble 1           pale stone wall with brick corners, bands and window surrounds
///     dormer 1.6 8.8     long flat-topped white dormer on the roof slope above low eaves
///     attic 1            stone gable over the main windows, with a top-floor window in it
struct TowerseyShape {
    let kind:String, values:[Double], style:String
    init(_ text:String) {
        let words=text.split(separator:" ").map(String.init)
        kind=words[0]
        values=words.dropFirst().compactMap(Double.init)
        style=words.dropFirst().first{Double($0)==nil} ?? ""
    }
    static let kinds:Set<String>=["chimney","paint","brick","garage","canopy","porch","bay","gable","timber","panel","piers","oval","passage","rubble","attic","dormer"]
    static let bay=0.55
}

/// The parts of one house in a front that the shared drawing fixes.
struct TowerseyHouse {
    let left,right,door,main,window,base,storey,head:Double
    let upper:ClosedRange<Double>?
    var width:Double {right-left}
    init(_ world:World,_ home:Home,_ id:Int,_ number:Int,_ ground:Double,_ height:Double) {
        let j=number-1, l=home.limits
        precondition(home.runs.indices.contains(j),"House \(number) of \(id)")
        left=l[j];right=l[j+1]
        let mid=(left+right)/2, at=home.places(id,j)
        door=mid+at.door;main=mid+at.main;window=at.window
        base=world.survey.height(home.point(mid,0))-ground+0.065
        let room=height-base
        upper=Home.upperWindow(base,height,world.roofs[id]?.vertices.map(\.z).max() ?? 0)
        storey=base+(upper != nil ? min(3.12,max(2.29,room*0.5)):2.58)
        head=base+min(2.2,max(1.82,room-0.24))
    }
}

extension World {
    func towerseyDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        let white=0xe7e4d9, dark=0x39322d, stone=0xb3a998, brick=home.brick(id), length=distance(home.a,home.b)
        func part(_ x:Double,_ material:SurfaceKind = .stone,_ draw:(Front)->Void) {
            parkMesh(home.point(x,0),home.u,material:material) {f in f.m.offset=ground;draw(f)}
        }
        func both(_ f:Front,_ a:V,_ b:V,_ c:V,_ d:V,_ tint:Int) {f.m.quad(a,b,c,d,tint);f.m.quad(d,c,b,a,tint)}
        func both(_ f:Front,_ a:V,_ b:V,_ c:V,_ tint:Int) {f.m.tri(a,b,c,tint);f.m.tri(c,b,a,tint)}
        func gable(_ a:Double,_ b:Double,_ face:Double,_ style:String,_ rise:Double) {
            let mid=(a+b)/2, w=(b-a)/2
            guard let roof=roofs[id], let (p,ridge)=home.crest(roof,height,mid) else {preconditionFailure("No roof behind the gable on \(id)")}
            // The ridge runs back until it disappears under the main roof.
            let back=dot(p-home.a,home.n), peak=min(ridge-0.05,height+rise), slope=(peak-height)/w
            let wall=["brick":brick,"tiled":0x8d4636,"timber":0xd9cfb4,"white":white,"slats":Areas.colour(house.upperColour) ?? 0xa2937a,
                      "dark":white,"timbered":white,"mixed":white,"render":brick,"coping":brick,"rubble":stone][style]!
            let verge=style=="coping" ? 0x8b5a44:["timber","dark","timbered"].contains(style) ? dark:white
            part(mid) { f in
                f.box(0,face/2,2*w,face,height-0.24,height,style=="tiled" ? 0x8d4636:wall)
                f.m.tri(f.pos(-w,face,height),f.pos(w,face,height),f.pos(0,face,peak),wall)
                let e=w+0.18, front=face+0.17, foot=height-0.18*slope, drop=V(0,0.18,0)
                for s in [-1.0,1.0] {
                    let low=f.pos(s*e,front,foot+0.05), rear=f.pos(s*e,back,foot+0.05), top=f.pos(0,front,peak+0.05), end=f.pos(0,back,peak+0.05)
                    both(f,low,top,end,rear,tile)
                    both(f,low-drop,top-drop,top,low,verge)
                    both(f,low-drop,low,rear,rear-drop,verge)
                }
                if style=="tiled" {
                    for y in stride(from:height+0.1,to:peak-0.15,by:0.13) {
                        let l=w*(peak-y)/(peak-height)
                        f.box(0,face+0.004,2*l,0.012,y-0.008,y+0.004,0x6b3329)
                    }
                } else if ["timber","slats","dark","timbered"].contains(style) {
                    f.box(0,face+0.015,2*w,0.03,height-0.12,height+0.05,dark)
                    let count=max(2,Int(w/0.42))
                    for i in -count...count {
                        let x=w*Double(i)/Double(count+1), top=peak-abs(x)*slope
                        f.box(x,face+0.012,0.11,0.024,height,top-0.06,dark)
                    }
                }
            }
        }
        for shape in (house.shapes ?? []).map(TowerseyShape.init) {
            let number=Int(shape.values.first ?? 0)
            func unit()->TowerseyHouse {TowerseyHouse(self,home,id,number,ground,height)}
            switch shape.kind {
            case "chimney":
                let x=min(length-0.42,max(0.42,home.limits[number]))
                guard let roof=roofs[id], let (p,ridge)=home.crest(roof,height,x) else {preconditionFailure("No ridge for a chimney on \(id)")}
                parkMesh(p,home.u) { f in
                    f.m.offset=ground
                    let top=ridge+1.05
                    f.box(0,0,0.62,0.92,ridge-0.7,top,brick)
                    f.box(0,0,0.71,1.01,top-0.2,top-0.1,0x7d4838)
                    f.box(0,0,0.66,0.96,top-0.02,top+0.05,0xb49269)
                    for z in [-0.23,0.23] {f.rod(f.pos(0,z,top+0.04),f.pos(0,z,top+0.35),0.105,0xb0603f,6)}
                }
            case "paint","brick":
                let h=unit()
                part((h.left+h.right)/2) { f in
                    f.panel(0,0.021,h.width,h.base-0.3,height-0.12,shape.kind=="paint" ? 0xe8e5da:brick)
                    f.panel(0,0.026,h.width,h.base-0.3,h.base+0.2,shape.kind=="paint" ? 0x77736a:0x754632)
                }
            case "rubble":
                let h=unit(), trim=0x9a4f38, foot=h.base-0.3
                part((h.left+h.right)/2) { f in
                    f.panel(0,0.018,h.width,foot,height-0.02,stone)
                    for s in [-1.0,1.0] {f.panel(s*(h.width/2-0.13),0.021,0.26,foot,height-0.02,trim)}
                    for y in [h.storey-0.12,height-0.45] {f.panel(0,0.021,h.width,y-0.13,y+0.13,trim)}
                    let mid=(h.left+h.right)/2
                    f.panel(h.door-mid,0.023,1.5,foot,h.head+0.3,trim)
                    if let upper=h.upper {f.panel(h.main-mid,0.023,h.window+0.5,upper.lowerBound-0.1,upper.upperBound+0.28,trim)}
                }
            case "attic":
                let h=unit(), w=1.55, low=max(height-1.35,(h.upper?.upperBound ?? h.storey)+0.5), top=height+0.05
                gable(h.main-w,h.main+w,0.05,"rubble",1.75)
                part(h.main) { f in
                    f.panel(0,0.056,1.4,low-0.12,top+0.26,0x9a4f38)
                    nelsonSash(f,0,0.95,low,top,0.075,probe,id+number*7+5,lights:1)
                    f.box(0,0.1,1.1,0.12,low-0.09,low,white)
                }
            case "dormer":
                let a=shape.values[0], b=shape.values[1], w=(b-a)/2, face = -0.45
                guard let roof=roofs[id], let (p,ridge)=home.crest(roof,height,(a+b)/2) else {preconditionFailure("No roof for a dormer on \(id)")}
                let pitch=(ridge-height)/dot(home.a-p,home.n), foot=height-face*pitch-0.05, top=min(ridge-0.12,foot+1.3)
                part((a+b)/2) { f in
                    let back = -(top-height)/pitch-0.15, count=max(1,Int((2*w/2.6).rounded())), pane=min(1.9,2*w/Double(count)-0.5)
                    f.box(0,(face+back)/2,2*w,face-back,foot-0.3,top,white)
                    for i in 0..<count {
                        nelsonSash(f,-w+2*w*(Double(i)+0.5)/Double(count),pane,foot+0.2,top-0.12,face+0.02,probe,id+i*5,lights:pane>1.3 ? 3:2)
                    }
                    f.box(0,(face+back)/2+0.08,2*w+0.2,face-back+0.16,top,top+0.09,0x85898c)
                }
            case "garage":
                let h=unit(), w=max(2.5,h.window+0.24)/2, top=h.head+0.02
                GarageMouth.note(id,home,h.main,0.27,2*w-0.24,paved:false,shut:(Areas.houses[id]?.shapes ?? []).contains{$0.hasSuffix("no-drive")})
                part(h.main,.metal) { f in
                    f.box(0,0.12,2*w,0.24,h.base-0.3,top+0.12,white)
                    let paint=[0xe8e6de,0x354f78,0xe8e6de,0x8d3a33][id%4]
                    f.box(0,0.25,2*w-0.24,0.03,h.base-0.02,top,paint)
                    for i in 1..<5 {
                        let y=h.base+(top-h.base)*Double(i)/5
                        f.box(0,0.268,2*w-0.3,0.012,y-0.012,y+0.012,0x8b8c88)
                    }
                    f.box(0,0.28,0.14,0.04,h.base+0.9,h.base+0.96,0x2b2a28)
                }
                // Room remains for a smaller window beside the door.
                let s=h.door>h.main ? 1.0:-1.0, near=h.main+s*(w+0.14), far=h.door-s*0.75, gap=abs(far-near)
                if gap>0.8 && h.width<=8.05 {
                    let q=min(1.6,gap)
                    part((near+far)/2) { f in
                        nelsonSash(f,0,q,h.base+0.9,h.head,0.045,probe,id+number,lights:q>1.2 ? 2:1)
                        f.box(0,0.07,q+0.14,0.13,h.base+0.82,h.base+0.9,white)
                    }
                }
            case "canopy":
                let h=unit(), depth=0.86, low=h.head+0.13, high=min(low+0.5,(h.upper?.lowerBound ?? height-0.3)-0.09)
                part((h.left+h.right)/2) { f in
                    let l=h.width/2-0.04
                    f.m.quad(f.pos(-l,depth,low),f.pos(l,depth,low),f.pos(l,0.01,high),f.pos(-l,0.01,high),tile)
                    f.box(0,depth/2,2*l,depth,low-0.05,low-0.012,white)
                    f.box(0,depth+0.012,2*l,0.03,low-0.15,low+0.02,white)
                    for s in [-l,l] {both(f,f.pos(s,0.01,low-0.03),f.pos(s,depth,low),f.pos(s,0.01,high),white)}
                    f.box(0,0.03,2*l,0.05,high-0.03,high+0.04,0x77746f)
                }
            case "porch":
                let h=unit(), w=0.86, d=0.95, low=h.head+0.16, peak=low+0.62
                part(h.door) { f in
                    for s in [-1.0,1.0] {
                        f.box(s*(w-0.06),d-0.06,0.11,0.11,h.base-0.3,low,white)
                        both(f,f.pos(s*(w+0.12),d+0.1,low-0.08),f.pos(0,d+0.1,peak),f.pos(0,0.01,peak),f.pos(s*(w+0.12),0.01,low-0.08),tile)
                        both(f,f.pos(s*(w+0.12),d+0.11,low-0.2),f.pos(0,d+0.11,peak-0.12),f.pos(0,d+0.11,peak),f.pos(s*(w+0.12),d+0.11,low-0.08),white)
                    }
                    f.box(0,d/2,2*w,d,low-0.08,low,white)
                    f.m.tri(f.pos(-w,d,low),f.pos(w,d,low),f.pos(0,d,peak-0.05),white)
                }
                Areas.cover([P(-w,0),P(-w,d),P(w,d),P(w,0)].map{home.point(h.door+$0.x,$0.y)})
                for s in [-1.0,1.0] {let p=home.point(h.door+s*(w-0.06),d-0.06);barrier(p,p+home.u*0.001,0.06)}
            case "bay":
                let h=unit(), floors=Int(shape.values[1]), d=TowerseyShape.bay, w=max(1.0,h.window/2+0.22)
                let wall=["brick","mixed"].contains(shape.style) ? brick:white
                part(h.main) { f in
                    func light(_ sill:Double,_ top:Double,_ seed:Int) {
                        nelsonSash(f,0,2*w-0.3,sill,top,d+0.012,probe,id+number*7+seed,lights:h.window>1.6 ? 3:2)
                        f.box(0,d+0.05,2*w+0.06,0.12,sill-0.09,sill,white)
                        for s in [-1.0,1.0] {
                            let g=Front(f.m,f.point(s*w,d/2),s<0 ? f.n:-f.n)
                            nelsonSash(g,0,d-0.14,sill,top,0.012,probe,id+number*7+seed+Int(s),lights:1)
                        }
                    }
                    let flat=shape.style=="flat", end=flat ? (h.upper?.upperBound ?? h.head)+0.2:floors==2 ? height-0.02:h.head+0.18
                    if flat {f.box(0,d/2,2*w+0.2,d+0.2,end,end+0.1,white)}
                    f.box(0,d/2,2*w,d,h.base-0.4,end,wall)
                    light(h.base+0.72,h.head,1)
                    if floors==2, let upper=h.upper {
                        light(upper.lowerBound,upper.upperBound,4)
                        if shape.style=="dark" {
                            // Crossed timbers between the floors.
                            let low=h.head+0.1, high=upper.lowerBound-0.13
                            for y in [low,high] {f.box(0,d+0.02,2*w,0.04,y-0.04,y+0.04,dark)}
                            for i in 0..<3 {
                                let l = -w+2*w*Double(i)/3, r=l+2*w/3
                                f.rod(f.pos(l,d+0.012,low),f.pos(r,d+0.012,high),0.03,dark,4)
                                f.rod(f.pos(l,d+0.012,high),f.pos(r,d+0.012,low),0.03,dark,4)
                            }
                        }
                    } else {
                        let e=w+0.12, z=d+0.13, rise=min(end+0.42,(h.upper?.lowerBound ?? height)-0.09)
                        let a=f.pos(-e,z,end), b=f.pos(e,z,end), c=f.pos(e-0.4,0.01,rise), o=f.pos(-e+0.4,0.01,rise)
                        f.m.quad(a,b,c,o,tile)
                        both(f,f.pos(-e,0.01,end),a,o,tile);both(f,f.pos(e,0.01,end),b,c,tile)
                        f.box(0,z/2,2*e,z,end-0.07,end,white)
                    }
                }
                if floors==2 && shape.style != "flat" {gable(h.main-w-0.05,h.main+w+0.05,d+0.01,shape.style,(w+0.05)*1.05)}
                let c=[P(-w,0),P(-w,d),P(w,d),P(w,0)].map{home.point(h.main+$0.x,$0.y)}
                for (a,b) in zip(c,c.dropFirst()) {barrier(a,b,0.02)}
                Areas.cover(c)
            case "gable":
                gable(shape.values[0],shape.values[1],0.4,shape.style,shape.values.count>2 ? shape.values[2]:(shape.values[1]-shape.values[0])*0.5)
            case "timber","panel":
                let a=shape.values[0], b=shape.values[1]
                let j=home.limits.lastIndex{$0<=(a+b)/2}!, h=TowerseyHouse(self,home,id,j+1,ground,height), w=(b-a)/2
                part((a+b)/2) { f in
                    if shape.kind=="panel" {
                        f.panel(0,0.022,2*w,h.storey,height-0.15,white)
                        for y in stride(from:h.storey+0.12,to:height-0.16,by:0.159) {f.panel(0,0.026,2*w,y-0.012,y,0xaba99f)}
                    } else {
                        f.panel(0,0.022,2*w,h.storey-0.1,height-0.12,0xd9cfb4)
                        for i in 0...Int((2*w/0.6).rounded()) {
                            let x = -w+2*w*Double(i)/(2*w/0.6).rounded()
                            f.panel(max(-w+0.06,min(w-0.06,x)),0.034,0.12,h.storey-0.1,height-0.12,dark)
                        }
                        for y in [h.storey-0.03,(h.storey+height)/2+0.1] {f.panel(0,0.036,2*w,y-0.07,y+0.07,dark)}
                    }
                }
            case "piers":
                for x in home.limits {
                    part(min(length-0.2,max(0.2,x))) {$0.box(0,0.02,0.4,0.05,h0(home,ground)-0.3,height-0.15,brick)}
                }
            case "oval":
                let h=unit(), a=h.door<h.main ? h.left+0.02:h.door-0.72, b=h.door<h.main ? h.door+0.72:h.right-0.02
                part((a+b)/2) { f in
                    f.box(0,0.105,b-a,0.21,h.head+0.24,height-0.2,brick)
                    let mid=((h.upper?.lowerBound ?? h.storey)+(h.upper?.upperBound ?? height-0.4))/2+0.05
                    for (r,z,tint) in [(1.0,0.216,0xe9e6dc),(0.78,0.222,0xcfcabb)] {
                        for i in 0..<20 {
                            let p=Double(i)*Double.pi/10, q=Double(i+1)*Double.pi/10
                            f.m.tri(f.pos(0,z,mid),f.pos(0.2*r*cos(p),z,mid+0.34*r*sin(p)),f.pos(0.2*r*cos(q),z,mid+0.34*r*sin(q)),tint)
                        }
                    }
                }
            case "passage":
                part(shape.values[0]) { f in
                    let base=h0(home,ground), spring=base+1.75, w=0.52
                    f.panel(0,0.03,2*w,base-0.05,spring,0x191817)
                    for i in 0..<12 {
                        let p=Double(i)*Double.pi/12, q=Double(i+1)*Double.pi/12
                        f.m.tri(f.pos(0,0.03,spring),f.pos(w*cos(p),0.03,spring+w*sin(p)),f.pos(w*cos(q),0.03,spring+w*sin(q)),0x191817)
                        f.m.quad(f.pos(w*cos(p),0.04,spring+w*sin(p)),f.pos((w+0.2)*cos(p),0.04,spring+(w+0.2)*sin(p)),
                                 f.pos((w+0.2)*cos(q),0.04,spring+(w+0.2)*sin(q)),f.pos(w*cos(q),0.04,spring+w*sin(q)),i%2==0 ? 0x84422f:0x944c36)
                    }
                }
            default:preconditionFailure("Unknown shape \(shape.kind) on \(id)")
            }
        }
    }
    /// Lowest ground along the front, above the building datum.
    private func h0(_ home:Home,_ ground:Double)->Double {
        [home.a,(home.a+home.b)/2,home.b].map{survey.height($0)}.min()!-ground+0.065
    }
}

func checkTowerseyArea(_ world:World) {
    var bays=0, canopies=0
    for (id,house) in Areas.houses where Areas.kit(id)=="towersey" {
        let home=world.homes[id]!
        for shape in (house.shapes ?? []).map(TowerseyShape.init) {
            precondition(TowerseyShape.kinds.contains(shape.kind),"Unknown shape \(shape.kind) on \(id)")
            guard ["bay","canopy","garage"].contains(shape.kind) else {continue}
            let h=TowerseyHouse(world,home,id,Int(shape.values[0]),0,20)
            let p=home.point(h.main,0), y=world.survey.height(p)
            if shape.kind=="canopy" {
                // Rain and shots stop at the tiles, above head height.
                let q=home.point(h.door,0.5), hit=world.contact(v(q,y+3.2),v(q,y+1.9))
                precondition(hit != nil && hit!.point.y-y>1.95,"Canopy on \(id)")
                canopies+=1
            } else {
                let from=v(p+home.n*1.6,y+0.45), hit=world.contact(from,from-v(home.n,0)*3)
                let depth=hit.map{dot(P($0.point.x,$0.point.z)-p,home.n)} ?? -1
                precondition(depth>0.15 && depth<TowerseyShape.bay+0.2,"\(shape.kind) on \(id) at \(depth)")
                if shape.kind=="bay" {precondition(!world.clear(home.point(h.main,0.4)));bays+=1}
            }
        }
    }
    print("Validated \(bays) bays and \(canopies) canopies east of the centre")
}
