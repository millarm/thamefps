import Foundation
import simd

/// Industrial units, a metal shed, brick workshops and small offices that address points made
/// look like homes. works.json lists them, and homes.py leaves them out. The
/// outlines and roofs are surveyed. "viewed" colours and shutters follow a
/// street view. The spacing of doors and windows is an estimate.
enum Works {
    struct Unit:Decodable {let kind,faces:String; let wall,base,shutter:String?, doors:Int?, yard:Bool?}
    static var units=[Int:Unit]()
    static var fronts=0, yards=0
    static func load(_ folder:URL) throws {
        let rows=try JSONDecoder().decode([String:Unit].self,from:Data(contentsOf:folder.appendingPathComponent("works.json")))
        units=Dictionary(uniqueKeysWithValues:rows.map{(Int($0.key)!,$0.value)})
    }
    static func wall(_ id:Int)->Int? {
        units[id].map{Areas.colour($0.wall) ?? 0x9ca6a8}
    }
    static func roof(_ id:Int)->Int? {
        units[id].map{$0.kind=="office" ? 0x554847:0x7f888b}
    }
    static func cross(_ a:P,_ b:P)->Double {a.x*b.y-a.y*b.x}
    /// The compass bearing of the wall with the doors.
    static func front(_ unit:Unit,_ n:P)->Bool {
        let i=["n","ne","e","se","s","sw","w","nw"].firstIndex(of:unit.faces)!, a=Double(i)*Double.pi/4
        return dot(n,P(sin(a),-cos(a)))>0.75
    }
}

extension World {
    func worksWall(_ b:Building,_ unit:Works.Unit,_ f:Front,_ width:Double,_ h:Double,_ ground:Double) {
        let front=Works.front(unit,f.n), floor=survey.height(f.origin)-ground, half=width/2
        if front {Works.fronts+=1}
        let dark=0x344451, pale=0xe4e2da
        if unit.kind=="office" {
            f.panel(0,0.09,width,h-0.19,h+0.05,0xe1dbcb)
            if width<3 {return}
            let count=max(1,Int(width/2.9)), step=width/Double(count)
            for i in 0..<count {
                let x=(Double(i)+0.5)*step-half
                for level in 0...1 {
                    let low=floor+0.95+Double(level)*2.55, high=min(low+1.2,h-0.32)
                    if high-low<0.8 {continue}
                    if front && level==0 && i==count/2 {
                        f.box(x,0.05,1.9,0.1,floor-0.1,floor+2.3,pale)
                        f.panel(x,0.105,1.7,floor+0.08,floor+2.18,dark)
                        f.box(x,0.12,0.07,0.04,floor+0.08,floor+2.18,pale)
                        f.box(x,0.5,2.3,1.0,floor+2.42,floor+2.54,0x4c575c)
                        continue
                    }
                    f.box(x,0.03,1.46,0.06,low-0.06,high+0.06,pale)
                    f.panel(x,0.065,1.32,low,high,dark)
                    f.box(x,0.08,0.06,0.03,low,high,pale)
                    f.box(x,0.09,1.6,0.16,low-0.14,low-0.06,0xc9c1b2)
                }
            }
            return
        }
        if unit.kind=="brick" {
            // A plain brick box: a workshop with folding doors, or a blank store.
            f.box(0,0.02,width+0.1,0.2,h-0.02,h+0.12,0xb9b3a6)
            let doors=unit.doors ?? 1
            if !front || doors==0 {return}
            // The parapet steps up over the taller side.
            let step=width/3
            for i in 0..<3 {
                let x=(Double(i)+0.5)*step-half, top=h+0.35+Double(i)*0.75
                f.box(x,-0.12,step,0.24,h-0.1,top,Areas.colour(unit.wall) ?? 0x947968)
                f.box(x,-0.12,step+0.06,0.32,top,top+0.08,0xb9b3a6)
            }
            let paint=Areas.colour(unit.shutter) ?? 0x4f7086, w=min(3.4,width*0.45), x=half-w/2-1, top=min(h-0.4,floor+3)
            f.box(x,0.03,w+0.2,0.06,floor-0.3,top+0.14,pale)
            f.panel(x,0.065,w,floor-0.3,top,paint)
            for i in 0..<4 {
                let leaf=x+(Double(i)-1.5)*w/4
                f.box(leaf+w/8,0.075,0.03,0.03,floor-0.3,top,0x3d5468)
                f.panel(leaf,0.07,w/4-0.24,top-0.75,top-0.2,dark)
            }
            f.box(-half+1.7,0.03,1.6,0.06,floor+1,floor+2.1,pale)
            f.panel(-half+1.7,0.065,1.46,floor+1.07,floor+2.03,dark)
            return
        }
        let black=unit.base != nil, trim=black ? 0x24292c:0x4c575c
        if unit.kind=="unit" {f.panel(0,0.02,width,floor-0.5,floor+1.05,Areas.colour(unit.base) ?? 0x9a583f)}
        f.box(0,0.08,width+0.1,0.18,h-0.22,h+0.06,trim)
        for s in [-1.0,1.0] {f.box(s*(half-0.08),0.05,0.16,0.1,floor-0.3,h,trim)}
        // Standing ribs give the sheeting its scale.
        let ribs=max(1,Int(width/1.0)), shade=black ? 0x2a2f32:unit.wall==nil ? 0x8d989b:0x727e80, low=unit.kind=="unit" ? floor+1.05:floor-0.2
        for i in 1..<max(2,ribs) {f.panel(Double(i)*width/Double(ribs)-half,0.024,0.05,low,h-0.22,shade)}
        if !front || width<5 {return}
        let paint=Areas.colour(unit.shutter) ?? 0x4f7086, doors=unit.doors ?? max(1,Int(width/13.5))
        let step=width/Double(doors), top=min(h-0.5,floor+4.2), w=min(4.1,step*0.6)
        for i in 0..<doors {
            let left=Double(i)*step-half, x=unit.kind=="shed" ? left+step/2:left+0.55+w/2
            f.box(x,0.07,w+0.24,0.14,floor-0.4,top+0.12,trim)
            f.panel(x,0.145,w,floor-0.35,top,paint)
            for y in stride(from:floor+0.15,to:top,by:0.24) {f.panel(x,0.15,w,y,y+0.025,trim)}
            f.box(x,0.16,w+0.2,0.32,top,top+0.2,trim)
            if unit.kind=="shed" {continue}
            let room=step-w-1.1, door=x+w/2+0.35+min(0.6,room/2)
            if room<1 {continue}
            f.box(door,0.05,1.06,0.1,floor-0.2,floor+2.2,trim)
            f.panel(door,0.105,0.9,floor-0.1,floor+2.1,0x35496b)
            let mid=door+0.75+(left+step-0.3-door-0.75)/2, span=min(2.6,left+step-0.3-door-0.95)
            if span<0.8 {continue}
            for level in 0...1 {
                let sill=floor+1.1+Double(level)*2.6, head=min(sill+1.05,h-0.4)
                if head-sill<0.6 {continue}
                f.box(mid,0.04,span+0.14,0.08,sill-0.07,head+0.07,pale)
                f.panel(mid,0.085,span,sill,head,dark)
                f.box(mid,0.1,0.06,0.03,sill,head,pale)
            }
        }
    }
}

extension World {
    /// Concrete between the shutters and the edge of the service road.
    func worksYards() {
        let road=town.roads.filter{$0.name=="Station Yard"}, all=town.buildings+survey.buildings
        let office=all.filter{Works.units[$0.id]?.kind=="office"}
        func hits(_ p:P,_ n:P,_ line:[P],_ inset:Double)->[Double] {
            zip(line,line.dropFirst()).compactMap {a,b in
                let d=b-a, k=Works.cross(n,d)
                if abs(k)<1e-6 {return nil}
                let t=Works.cross(a-p,d)/k, s=Works.cross(a-p,n)/k
                return s >= 0 && s <= 1 && t>1 && t<36 ? t-inset*length(d)/abs(k):nil
            }
        }
        func reach(_ p:P,_ n:P)->Double? {
            (road.flatMap{hits(p,n,$0.points,$0.width/2)}+office.flatMap{hits(p,n,$0.points+$0.points.prefix(1),0)}).min()
        }
        for b in all {
            guard let unit=Works.units[b.id], unit.yard==true else {continue}
            let ring=Array(zip(b.points,b.points.dropFirst()+b.points.prefix(1)))
            let turn=ring.reduce(0.0){$0+Works.cross($1.0,$1.1)}
            var laid=0
            for (start,end) in ring where distance(start,end)>8 {
                let u=normalize(end-start), n=turn>0 ? P(u.y,-u.x):P(-u.y,u.x)
                // The slab runs on past each corner to meet its neighbour.
                let a=start-u*0.9, c=end+u*0.9
                guard Works.front(unit,n), let near=reach(a,n), let far=reach(c,n), min(near,far)>1 else {continue}
                laid+=1
                let bays=max(1,Int((distance(a,c)/4.6).rounded()))
                for i in 0..<bays {
                    let s=Double(i)/Double(bays), e=Double(i+1)/Double(bays)
                    let p=a+(c-a)*s, q=a+(c-a)*e, l=near+(far-near)*s, m=near+(far-near)*e
                    surface([p,q,q+n*m,p+n*l],0.03,ConcreteRoad.tint)
                    if i>0 {surface([p-u*0.02,p+u*0.02,p+u*0.02+n*l,p-u*0.02+n*l],0.034,ConcreteRoad.joint)}
                }
                for d in stride(from:4.6,to:max(near,far),by:4.6) {
                    // Keep each cross joint on the slab where the road runs at an angle.
                    let lo=near<far ? max(0,(d+0.1-near)/(far-near)):0, hi=near>far ? min(1,(near-d-0.1)/(near-far)):1
                    if hi-lo<0.03 {continue}
                    let p=a+(c-a)*lo+n*d, q=a+(c-a)*hi+n*d
                    surface([p-n*0.02,q-n*0.02,q+n*0.02,p+n*0.02],0.034,ConcreteRoad.joint)
                }
            }
            if laid==0 {print("No forecourt for \(b.id)")} else {Works.yards+=1}
        }
    }
}

func checkWorks(_ world:World) {
    let all=Dictionary(uniqueKeysWithValues:(world.town.buildings+world.survey.buildings).map{($0.id,$0)})
    for (id,unit) in Works.units {
        precondition(all[id] != nil && world.homes[id]==nil && world.roofs[id] != nil,"\(id) is still a home")
        precondition(["unit","shed","office","brick"].contains(unit.kind))
    }
    precondition(Works.fronts>=Works.units.count,"Only \(Works.fronts) works fronts")
    precondition(Works.yards>=Works.units.values.filter{$0.yard==true}.count,"Only \(Works.yards) forecourts")
    print("Validated \(Works.units.count) industrial units and offices with \(Works.fronts) door walls")
}
