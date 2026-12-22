import Foundation
import simd

/// The pair of brick houses with twin front gables on Nelson Street. The
/// outline and roof come from annexes.py. The bays, sashes and front wall
/// follow the general character of the street and their sizes are estimates.
enum NelsonStreet {
    static let pair=9800010165
    /// The old cottages divided by nelson.py. All of them are brick.
    static let cottages=(9_620_000_000+1)...(9_620_000_000+6)
    static let wide=1.22, narrow=0.78, depth=0.56
    static func bays(_ home:Home)->[Double] {
        let span=distance(home.a,home.b)
        return [span*0.25,span*0.75]
    }
}

extension World {
    /// A vertical sash in a painted frame, on the plane at `z`.
    func nelsonSash(_ f:Front,_ x:Double,_ w:Double,_ low:Double,_ high:Double,_ z:Double,_ probe:Int,_ seed:Int,lights:Int) {
        let white=0xe9e6dc
        f.m.contactFinish(.glass)
        f.box(x,z-0.02,w,0.04,low,high,0x344451)
        windows.add(residential.probes[probe],probe,f,x,w-0.05,low+0.03,high-0.03,seed,inset:z+0.006)
        f.m.contactFinish(.wood)
        for s in [-1.0,1.0] {f.box(x+s*(w/2-0.03),z+0.02,0.075,0.07,low,high,white)}
        for y in [low+0.035,high-0.035] {f.box(x,z+0.02,w,0.07,y-0.04,y+0.04,white)}
        for i in 1..<max(1,lights) {
            f.box(x+w*(Double(i)/Double(lights)-0.5),z+0.02,0.10,0.07,low,high,white)
        }
        let rail=(low+high)/2
        f.box(x,z+0.025,w-0.05,0.055,rail-0.025,rail+0.025,white)
        f.m.contactFinish(.stone)
    }

    func nelsonFront(_ home:Home,_ id:Int,_ ground:Double,_ probe:Int) {
        let stone=0xcdb98f, cover=0x5b4a43, brick=home.brick(id), span=distance(home.a,home.b)
        let eave=roofs[id]!.base
        for (k,x) in NelsonStreet.bays(home).enumerated() {
            let centre=home.point(x,0), base=survey.height(centre)-ground+0.065
            parkMesh(centre,home.u) { f in
                f.m.offset=ground
                let w=NelsonStreet.wide, q=NelsonStreet.narrow, d=NelsonStreet.depth
                func ring(_ grow:Double)->[P] {
                    [P(-w-grow,0),P(-q-grow*0.6,d+grow),P(q+grow*0.6,d+grow),P(w+grow,0)]
                }
                func band(_ low:Double,_ high:Double,_ grow:Double,_ ink:Int) {
                    let r=ring(grow)
                    for (a,b) in zip(r,r.dropFirst()) {f.m.wall(f.point(a.x,a.y),f.point(b.x,b.y),low,high,ink)}
                    for (y,up) in [(high,true),(low,false)] {
                        let p=r.map{f.pos($0.x,$0.y,y)}
                        if up {f.m.quad(p[0],p[3],p[2],p[1],ink);f.m.quad(p[0],p[1],p[2],p[3],ink)}
                        else {f.m.quad(p[0],p[1],p[2],p[3],ink);f.m.quad(p[0],p[3],p[2],p[1],ink)}
                    }
                }
                let sill=base+0.56, head=base+2.12
                band(base-0.55,sill,0,brick)
                band(sill,sill+0.13,0.055,stone)
                band(sill+0.13,head,-0.05,stone)
                band(head,head+0.26,0,stone)
                band(head+0.26,head+0.35,0.07,stone)
                // One wide sash in front and a narrow one in each side.
                nelsonSash(f,0,2*q-0.34,sill+0.13,head,d-0.03,probe,id+k*7,lights:1)
                for s in [-1.0,1.0] {
                    let a=s<0 ? P(-w,0):P(q,d), b=s<0 ? P(-q,d):P(w,0)
                    let g=Front(f.m,f.point((a.x+b.x)/2,(a.y+b.y)/2),f.u*(b.x-a.x)+f.n*(b.y-a.y))
                    nelsonSash(g,0,distance(a,b)-0.28,sill+0.13,head,-0.015,probe,id+k*7+Int(s)+3,lights:1)
                }
                // A tiled hip leans back against the wall.
                let low=head+0.35, high=low+0.50, r=ring(0.14)
                let top=[f.pos(-w+0.42,0.02,high),f.pos(w-0.42,0.02,high)]
                let e=r.map{f.pos($0.x,$0.y,low)}
                f.m.tri(e[0],e[1],top[0],cover)
                f.m.quad(e[1],e[2],top[1],top[0],cover)
                f.m.tri(e[2],e[3],top[1],cover)
                for (a,b) in zip(e,e.dropFirst()) {f.rod(a,b,0.035,0x342f2b)}
                for (a,b) in [(e[1],top[0]),(e[2],top[1]),(top[0],top[1])] {f.rod(a,b,0.045,0x6a5046)}
                // The bedroom sash sits inside the gable.
                let floor=low+0.62, cap=min(eave+0.05,floor+1.52)
                nelsonSash(f,0,1.86,floor,cap,0.035,probe,id+k*7+11,lights:3)
                f.box(0,0.07,2.06,0.15,floor-0.11,floor-0.005,stone)
                for i in 0..<19 {
                    // A shallow arch of upright bricks.
                    let t=(Double(i)+0.5)/19*2-1, rise=0.06*(1-t*t)
                    f.box(t*1.0,0.012,0.092,0.024,cap+rise,cap+0.215+rise,i%2==0 ? 0x8f4a35:0xa65640)
                }
                // Painted boards follow both slopes of the gable.
                for s in [-1.0,1.0] {
                    let a=f.pos(s*1.78,0.30,eave-0.20), b=f.pos(0,0.30,eave+1.62), drop=V(0,0.24,0)
                    let p=s<0 ? a:b, q=s<0 ? b:a
                    f.m.quad(p-drop,q-drop,q,p,0xeeebe2)
                    f.m.quad(p,q,q-drop,p-drop,0xeeebe2)
                }
            }
            let corners=[P(-NelsonStreet.wide,0),P(-NelsonStreet.narrow,NelsonStreet.depth),
                         P(NelsonStreet.narrow,NelsonStreet.depth),P(NelsonStreet.wide,0)].map{home.point(x+$0.x,$0.y)}
            for (a,b) in zip(corners,corners.dropFirst()) {barrier(a,b,0.02)}
            tile(centre).offset=0
        }
        let middle=home.point(span/2,0), base=survey.height(middle)-ground+0.065
        parkMesh(middle,home.u) { f in
            f.m.offset=ground
            // One narrow sash lights the landing above the door.
            nelsonSash(f,0,0.72,base+3.55,min(eave-0.32,base+4.85),0.035,probe,id+5,lights:1)
            f.box(0,0.07,0.90,0.15,base+3.44,base+3.545,stone)
        }
        tile(middle).offset=0
        // A low brick wall closes the small front garden beside the path.
        for (l,r) in [(-0.05,span/2-0.62),(span/2+0.62,span-0.9)] {
            let a=home.point(l,1.0), b=home.point(r,1.0), steps=3, run=(r-l)/Double(steps)
            for i in 0..<steps {
                let p=home.point(l+run*(Double(i)+0.5),1.0)
                parkMesh(p,home.u) { f in
                    f.box(0,0,run,0.215,-0.3,0.64,brick)
                    f.box(0,0,run+0.02,0.27,0.64,0.71,0xb39a7c)
                }
                tile(p).offset=0
            }
            barrier(a,b,0.13)
        }
    }
}

func checkNelsonStreet(_ world:World) {
    let home=world.homes[NelsonStreet.pair]!, span=distance(home.a,home.b)
    for x in NelsonStreet.bays(home) {
        let p=home.point(x,0), y=world.survey.height(p)
        let from=v(p+home.n*4,y+1.45), hit=world.contact(from,from-v(home.n,0)*5)!
        precondition(abs(dot(P(hit.point.x,hit.point.z)-p,home.n)-NelsonStreet.depth)<0.12,"Bay front at \(hit.point)")
        precondition(!world.clear(home.point(x,0.5)),"Bay does not block walking")
    }
    // The path between the bays reaches the door.
    for d in stride(from:0.45,through:2.4,by:0.05) {
        precondition(world.clear(home.point(span/2,d)),"Path blocked \(d) m from the door")
    }
    print("Validated the Nelson Street bays and front path")
}
