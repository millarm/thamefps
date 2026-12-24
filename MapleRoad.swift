import Foundation
import simd

/// The estate around Maple Road: red brick with dark corner bricks and bands,
/// and brown timber windows. Outlines and heights are mapped and surveyed. The
/// brick patterns, timber window and hedge follow the general character seen
/// from the street, and all of their sizes are estimates. A few houses are
/// partly white: "render" in areas/southwest.json says which walls.
enum MapleRoad {
    static let ids=665449851...665449884
    /// This house turns a blank end wall to the road.
    static let end=665449863
    static let timber=0x4a3429, dark=0x3d3633, render=0xe8e5da
    /// Rendered walls, as (house, a point on the wall, its outward normal,
    /// height above the datum), for the check.
    static var rendered=[(id:Int,at:P,n:P,y:Double)]()
    /// A clipped hedge between the pavement and the end wall.
    static func hedge(_ roads:[Road])->[Frontages.Boundary] {
        guard let road=roads.first(where:{$0.name=="Maple Road" && $0.points.count>10}) else {return []}
        func at(_ s:Double)->P {
            var left=s
            for (a,b) in zip(road.points,road.points.dropFirst()) {
                let d=distance(a,b)
                if left<d {
                    let u=(b-a)/d
                    return a+u*left+P(-u.y,u.x)*4.88
                }
                left-=d
            }
            return road.points.last!
        }
        let stops=stride(from:80.0,through:104,by:4).map(at)
        return zip(stops,stops.dropFirst()).enumerated().map { i,pair in
            Frontages.Boundary(a:pair.0,b:pair.1,height:i<3 ? 1.65:0.98,hedge:true,home:end)
        }
    }
}

extension World {
    /// Dark corner bricks and a double band between the floors.
    func mapleBrick(_ f:Front,_ width:Double,_ base:Double,_ height:Double) {
        guard width>2.2 else {return}
        let dark=MapleRoad.dark, step=0.225
        for s in [-1.0,1.0] {
            for i in 0..<max(0,Int((height-base-0.2)/step)) {
                let w=i%2==0 ? 0.34:0.225, y=base+Double(i)*step
                f.panel(s*(width/2-w/2),0.021,w,y+0.008,y+step-0.008,dark)
            }
        }
        let y=base+2.42
        guard height>base+3.4 else {return}
        for k in [0.0,0.15] {f.panel(0,0.0225,width-0.5,y+k,y+k+0.072,dark)}
    }

    /// White render between the brick corners of one wall. Some houses here have
    /// it on the main wall, or above a brick ground floor. The ends of the wall
    /// are given as distances along and out from the front in the area data,
    /// from left to right as seen from outside.
    func mapleRender(_ home:Home,_ id:Int,_ ends:[Double],_ upper:Bool,_ ground:Double,_ height:Double) {
        let a=home.point(ends[0],ends[1]), b=home.point(ends[2],ends[3])
        let mid=(a+b)/2, width=distance(a,b)-0.7, base=survey.height(mid)-ground+0.065
        let low=upper ? base+2.62:base+0.22, high=height-0.16
        guard width>0.5 && high>low+0.3 else {preconditionFailure("No room for render on \(id)")}
        parkMesh(mid,b-a) { f in
            f.m.offset=ground
            f.panel(0,0.024,width,low,high,MapleRoad.render)
            MapleRoad.rendered.append((id,f.point(width/2-0.08,0),f.n,ground+high-0.08))
        }
        tile(mid).offset=0
    }

    /// Two diamonds and a small timber window in its own gable.
    func mapleEnd(_ home:Home,_ id:Int,_ ground:Double,_ probe:Int) {
        let mid=home.point(distance(home.a,home.b)/2,0), base=survey.height(mid)-ground+0.065
        let eave=roofs[id]!.base, timber=MapleRoad.timber
        parkMesh(mid,home.u) { f in
            f.m.offset=ground
            for x in [-1.15,1.15] {
                // Header bricks step along each side.
                for i in 0..<24 {
                    let side=i/6, t=(Double(i%6)+0.5)/6, r=0.62
                    let p=[P(r*(1-t),r*t),P(-r*t,r*(1-t)),P(-r*(1-t),-r*t),P(r*t,-r*(1-t))][side]
                    f.panel(x+p.x,0.023,0.15,base+1.38+p.y-0.045,base+1.38+p.y+0.045,MapleRoad.dark)
                }
            }
            let low=base+2.95, high=eave-0.08, z=0.34, half=0.62, peak=eave+0.62
            f.m.contactFinish(.wood)
            f.box(0,z/2,2*half,z,low,high,timber)
            f.m.tri(f.pos(-half,z,high),f.pos(half,z,high),f.pos(0,z,peak-0.06),timber)
            f.m.contactFinish(.glass)
            f.panel(0,z+0.006,0.92,low+0.16,high-0.02,0x344451)
            windows.add(residential.probes[probe],probe,f,0,0.90,low+0.17,high-0.03,id,inset:z+0.012)
            f.m.contactFinish(.wood)
            for x in [-0.46,0,0.46] {f.box(x,z+0.03,0.065,0.05,low+0.12,high,timber)}
            for y in [low+0.15,high-0.03] {f.box(0,z+0.03,0.98,0.05,y-0.035,y+0.035,timber)}
            f.m.contactFinish(.stone)
            for s in [-1.0,1.0] {
                let a=f.pos(s*(half+0.12),z+0.12,high-0.10), b=f.pos(0,z+0.12,peak)
                let back=v(f.n*(-1.5),0), drop=V(0,0.13,0)
                let p=s<0 ? a:b, q=s<0 ? b:a
                f.m.quad(p,q,q+back,p+back,0x554847)
                f.m.quad(p-drop,q-drop,q,p,timber)
                f.m.quad(p+back-drop,q+back-drop,q-drop,p-drop,timber)
            }
            f.rod(f.pos(0,z+0.13,peak),f.pos(0,z-1.35,peak),0.06,0x695048)
        }
        tile(mid).offset=0
    }
}

func checkMapleRoad(_ world:World) {
    let home=world.homes[MapleRoad.end]!, mid=home.point(distance(home.a,home.b)/2,0)
    precondition(world.roofs[MapleRoad.end]!.kind=="wings")
    let y=world.survey.height(mid)+world.roofs[MapleRoad.end]!.base-0.8
    let from=v(mid+home.n*2,y), hit=world.contact(from,from-v(home.n,0)*3)!
    precondition(abs(dot(P(hit.point.x,hit.point.z)-mid,home.n)-0.36)<0.08,"Timber window at \(hit.point)")
    let hedge=MapleRoad.hedge(world.town.roads)
    precondition(hedge.count==6 && hedge.allSatisfy{!world.clear(($0.a+$0.b)/2)},"Maple Road hedge")
    for r in MapleRoad.rendered {
        // The render lies on an outside wall of its house.
        let from=v(r.at+r.n*1.2,r.y), hit=world.contact(from,from-v(r.n,0)*2)
        let gap=hit.map{dot(P($0.point.x,$0.point.z)-r.at,r.n)} ?? -1
        precondition(abs(gap-0.024)<0.005,"Render off the wall on \(r.id): \(gap)")
    }
    print("Validated the Maple Road end wall, hedge and \(MapleRoad.rendered.count) rendered walls")
}
