import Foundation
import simd

/// Shapes for houses listed in areas/kingsey.json. These estates of about 1980
/// mix a few designs, and much of what they need is in other kits. The first
/// word then names the kit and the rest is as in that kit's file: "lea",
/// "cromwell", "chinnor", "west", "youens", "wentworth", "southwest",
/// "centre" or "lashlake".
///
/// These are drawn here. House numbers count from 1 along the front and
/// distances are metres from its left-hand end, as seen from the street:
///
///     oriel 1 dark           boxed main bedroom window under a steep gablet, standing out from
///                            the wall. "dark", "white" or "brick" names its sides. House 0
///                            means every house
///     gablet 9.6             small brick gable at the eaves above a bedroom window
///     jetty 0 3.1 #53423d    boarded upper floor that stands out a little under its own gable.
///                            "brick" in place of the colour gives plain brick
///     ground 0 6 #e8e5da     the ground floor in render
///     drive 1.6 4.2          paving from a garage door to the pavement
///
/// The gables follow the surveyed roof. Other sizes are plain estimates.
enum KingseyArea {
    static let kits=["lea","cromwell","chinnor","west","youens","wentworth","southwest","centre","lashlake"]
    /// Whether a "drive" shape already leads to a garage door at x.
    static func paves(_ id:Int,_ x:Double)->Bool {
        (Areas.houses[id]?.shapes ?? []).contains { text in
            let words=text.split(separator:" "), ends=words.dropFirst().compactMap{Double($0)}
            return words[0]=="drive" && ends.count==2 && ends[0]<=x && x<=ends[1]
        }
    }
    static let own=["oriel":2,"gablet":1,"jetty":3,"ground":3,"drive":2], sides=["dark":0x4b3f3c,"white":0xe8e5da]
    static let white=0xe9e6dc, trim=0x4a3b32, oriel=0.42, jetty=0.32
    /// Fronts as (house, distance along, height above the datum, depth), for the checks.
    static var faces=[(id:Int,x:Double,y:Double,depth:Double)]()
}

extension World {
    func kingseyDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        for name in KingseyArea.kits {
            guard let own=CromwellArea.kit(house,name) else {continue}
            switch name {
            case "lea":leaParkDetails(home,id,own,ground,height,tile,probe)
            case "cromwell":cromwellDetails(home,id,own,ground,height,tile,probe)
            case "chinnor":chinnorDetails(home,id,own,ground,height,tile,probe)
            case "west":westDetails(home,id,own,ground,height,tile,probe)
            case "youens":youensDetails(home,id,own,ground,height,tile,probe)
            case "wentworth":wentworthDetails(home,id,own,ground,height,tile,probe)
            case "southwest":southwestDetails(home,id,own,ground,height,tile,probe)
            case "centre":centreDetails(home,id,own,ground,height,tile,probe)
            default:lashlakeDetails(home,id,own,ground,height,tile,probe)
            }
        }
        let white=KingseyArea.white, trim=KingseyArea.trim, brick=home.brick(id)
        func part(_ x:Double,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        func unit(_ x:Double)->TowerseyHouse {
            TowerseyHouse(self,home,id,min(home.runs.count,home.limits.lastIndex{$0<=x}!+1),ground,height)
        }
        func both(_ f:Front,_ q:[V],_ tint:Int) {
            for i in 1..<(q.count-1) {f.m.tri(q[0],q[i],q[i+1],tint);f.m.tri(q[i+1],q[i],q[0],tint)}
        }
        /// A gable on a wall at `face`. Its ridge runs back until the main roof hides it.
        func gable(_ x:Double,_ w:Double,_ face:Double,_ steep:Double,_ tint:Int,_ edge:Int) {
            guard let roof=roofs[id], let (p,ridge)=home.crest(roof,height,x) else {preconditionFailure("No roof behind the gable at \(x) on \(id)")}
            let back=dot(p-home.a,home.n), peak=min(ridge-0.06,height+w*steep), slope=(peak-height)/w
            part(x) { f in
                f.m.tri(f.pos(-w,face,height),f.pos(w,face,height),f.pos(0,face,peak),tint)
                let e=w+0.13, front=face+0.15, foot=height-0.13*slope+0.05, drop=V(0,0.16,0)
                let crown=f.pos(0,front,peak+0.05), end=f.pos(0,back,peak+0.05)
                for s in [-1.0,1.0] {
                    let low=f.pos(s*e,front,foot), rear=f.pos(s*e,back,foot)
                    both(f,[low,crown,end,rear],tile)
                    both(f,[low-drop,crown-drop,crown,low],edge)
                    both(f,[low-drop,low,rear,rear-drop],edge)
                }
            }
        }
        for text in house.shapes ?? [] {
            let words=text.split(separator:" ").map(String.init)
            guard KingseyArea.own[words[0]] != nil else {continue}
            let values=words.dropFirst().compactMap(Double.init)
            switch words[0] {
            case "oriel":
              let number=Int(values[0])
              for number in number==0 ? 1...home.runs.count:number...number {
                let h=TowerseyHouse(self,home,id,number,ground,height), w=h.window/2+0.13, z=KingseyArea.oriel
                guard let u=h.upper else {preconditionFailure("No upper floor for \(text) on \(id)")}
                let tint=KingseyArea.sides[words[2]] ?? brick, low=u.lowerBound-0.24
                part(h.main) { f in
                    f.box(0,z/2,2*w,z,low,height,tint)
                    f.box(0,z/2+0.02,2*w+0.06,z+0.04,low-0.06,low,trim)
                    nelsonSash(f,0,2*w-0.3,u.lowerBound,u.upperBound,z+0.03,probe,id+number*7,lights:2)
                    f.box(0,z+0.05,2*w-0.2,0.1,u.lowerBound-0.07,u.lowerBound,white)
                    for s in [-1.0,1.0] {f.rod(f.pos(s*(w-0.12),0.03,low-0.45),f.pos(s*(w-0.12),z-0.06,low-0.05),0.035,trim,5)}
                }
                gable(h.main,w,z,1.15,tint,trim)
                KingseyArea.faces.append((id,h.main,ground+low+0.1,z))
              }
            case "gablet":
                let x=values[0]
                part(x) {$0.box(0,0.09,2.2,0.18,height-0.16,height,brick)}
                gable(x,1.1,0.18,0.8,brick,trim)
                KingseyArea.faces.append((id,x,ground+height+0.15,0.18))
            case "jetty":
                let a=values[0], b=values[1], x=(a+b)/2, w=(b-a)/2, z=KingseyArea.jetty, h=unit(x)
                guard let u=h.upper else {preconditionFailure("No upper floor for \(text) on \(id)")}
                let board=Areas.colour(words[3]), tint=board ?? brick, low=max(h.storey-0.12,h.head+0.2)
                gable(x,w,z,0.95,tint,board==nil ? trim:white)
                part(x) { f in
                    f.box(0,z/2,2*w,z,low,height,tint)
                    f.box(0,z/2+0.01,2*w+0.02,z+0.02,low-0.1,low,trim)
                    if let board {
                        let line=(board>>1)&0x7f7f7f+((board>>2)&0x3f3f3f)
                        for y in stride(from:low+0.16,to:height-0.05,by:0.16) {f.panel(0,z+0.006,2*w-0.01,y-0.01,y,line)}
                    }
                    let q=min(1.75,2*w-0.9)
                    nelsonSash(f,0,q,u.lowerBound,u.upperBound,z+0.03,probe,id+Int(x*9),lights:q>1.5 ? 3:2)
                    f.box(0,z+0.05,q+0.12,0.1,u.lowerBound-0.07,u.lowerBound,white)
                }
                KingseyArea.faces.append((id,x,ground+(u.lowerBound+u.upperBound)/2,z))
            case "ground":
                let a=values[0], b=values[1], h=unit((a+b)/2)
                part((a+b)/2) { f in
                    f.panel(0,0.026,b-a,h.base-0.3,h.storey-0.02,Areas.colour(words[3])!)
                    f.panel(0,0.030,b-a,h.base-0.3,h.base+0.2,0x77736a)
                }
                KingseyArea.faces.append((id,a+0.12,ground+h.base+0.5,0))
            case "drive":
                let a=values[0], b=values[1], j=home.limits.lastIndex{$0<=(a+b)/2}!, h=unit((a+b)/2), run=home.runs[j]
                // The slope of the door's own path says where the pavement runs.
                let reach=Home.approaches[id].flatMap{$0.indices.contains(j) && $0[j][0]>0.1 ? $0[j]:nil} ?? [run,run]
                let lean=max(-0.35,min(0.35,(reach[1]-reach[0])/(home.drives[j] ? 2.72:0.97))), mid=(reach[0]+reach[1])/2
                func end(_ x:Double)->Double {min(run+1.5,mid+lean*(x-h.door))-0.05}
                let foot=0.3, steps=max(1,Int(ceil((max(end(a),end(b))-foot)/1.5)))
                guard min(end(a),end(b))>1.5 else {preconditionFailure("No room for \(text) on \(id)")}
                Areas.cover([P(a,0),P(a,end(a)),P(b,end(b)),P(b,0)].map{home.point($0.x,$0.y)})
                for i in 0..<steps {
                    let s=Double(i)/Double(steps), t=Double(i+1)/Double(steps)
                    func at(_ x:Double,_ k:Double)->P {home.point(x,foot+(end(x)-foot)*k)}
                    surface([at(b,s),at(a,s),at(a,t),at(b,t)],0.045+0.006*Double((id/7+j)%4),[0x8d7f73,0x9a8a7c,0x77736d,0x857a72][(id+j)%4])
                }
            default:break
            }
        }
    }
}

func checkKingseyArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.kit(id)=="kingsey" {
        let home=world.homes[id]!, count=home.runs.count, span=distance(home.a,home.b)
        for text in house.shapes ?? [] where !KingseyArea.kits.contains(where:{text.hasPrefix($0+" ")}) {
            let words=text.split(separator:" ").map(String.init), values=words.compactMap(Double.init)
            precondition(KingseyArea.own[words[0]]==words.count-1,"Bad shape \(text) on \(id)")
            switch words[0] {
            case "oriel":precondition((0...count).contains(Int(values[0])) && (words[2]=="brick" || KingseyArea.sides[words[2]] != nil),"Bad \(text) on \(id)")
            case "gablet":precondition(values[0]>1.1 && values[0]<span-1.1,"No room for \(text) on \(id)")
            default:
                precondition(values.count==2 && values[0]>=0 && values[1]>values[0]+1.5 && values[1]<=span+0.05,"No place for \(text) on \(id)")
                precondition(words[0]=="drive" || Areas.colour(words[3]) != nil || (words[0]=="jetty" && words[3]=="brick"),"Bad colour in \(text) on \(id)")
            }
        }
    }
    for face in KingseyArea.faces {
        // A shot from the garden meets each front at the depth that is drawn.
        // A street lamp may stand in the way, so start behind it.
        let home=world.homes[face.id]!, p=home.point(face.x,0), from=v(p+home.n*(world.clear(p+home.n*1.6) ? 1.6:0.9),face.y), hit=world.contact(from,from-v(home.n,0)*3)
        let depth=hit.map{dot(P($0.point.x,$0.point.z)-p,home.n)} ?? -1
        precondition(abs(depth-face.depth)<0.2,"Front of \(face.id) at \(depth), not \(face.depth)")
    }
    print("Validated \(KingseyArea.faces.count) fronts and gables around Kingsey Road")
}
