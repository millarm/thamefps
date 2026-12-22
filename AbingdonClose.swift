import Foundation
import simd

/// The terrace on Abingdon Close. Each house has a garage that stands a little
/// forward of the wall, with a small gable and bedroom window above it. The
/// outline is surveyed. The garages follow the general character of the
/// street, and their sizes and colours are estimates.
enum AbingdonClose {
    // The map scripts leave out every id written in full in the game code,
    // as a building with its own model. This one still needs its house data.
    static let id=9_610_000_000+5
    static let depth=0.8, half=1.42
    static func bays(_ home:Home)->[Double] {
        let l=home.limits
        return (0..<l.count-1).map { j in
            // The same side as the main window on other fronts, away from the door.
            let width=l[j+1]-l[j], side=(id+j*37)%2==0 ? 1.0 : -1.0
            return (l[j]+l[j+1])/2-side*min(0.224*width,2.52)
        }
    }
}

extension World {
    func abingdonFront(_ home:Home,_ ground:Double,_ height:Double,_ probe:Int) {
        let id=AbingdonClose.id, brick=home.brick(id), white=0xe6e1d3, tiles=0x5f5048, dark=0x4a3a30
        for (j,x) in AbingdonClose.bays(home).enumerated() {
            let centre=home.point(x,0), base=survey.height(centre)-ground+0.065
            let w=AbingdonClose.half, d=AbingdonClose.depth, head=base+2.52
            parkMesh(centre,home.u) { f in
                f.m.offset=ground
                f.box(0,d/2,2*w,d,base-0.5,head,brick)
                // The roof sweeps down over the garage.
                let l=w+0.12, z=d+0.17, low=head-0.03, high=head+0.86
                f.m.quad(f.pos(-l,z,low),f.pos(l,z,low),f.pos(l,0.01,high),f.pos(-l,0.01,high),tiles)
                f.box(0,z-0.01,2*l,0.05,low-0.14,low+0.02,white)
                for s in [-1.0,1.0] {
                    let a=f.pos(s*w,0,head-0.02), b=f.pos(s*w,d,head-0.02), c=f.pos(s*w,0,high-0.02)
                    f.m.tri(a,b,c,brick);f.m.tri(a,c,b,brick)
                }
                // A gabled window rises through the slope.
                let q=0.92, face=d*0.72, sill=head+0.42, top=min(height-0.02,sill+1.22), peak=top+0.72
                f.box(0,face/2,2*q,face,head+0.1,top,brick)
                f.m.tri(f.pos(-q,face,top),f.pos(q,face,top),f.pos(0,face,peak-0.05),dark)
                let e=q+0.17, front=face+0.16, foot=top-0.12
                for s in [-1.0,1.0] {
                    let a=f.pos(s*e,front,foot), b=f.pos(s*e,-1.1,foot), r=f.pos(0,-1.1,peak), t=f.pos(0,front,peak)
                    f.m.quad(a,b,r,t,tiles);f.m.quad(a,t,r,b,tiles)
                    let drop=V(0,0.15,0)
                    f.m.quad(a-drop,t-drop,t,a,dark);f.m.quad(a-drop,a,t,t-drop,dark)
                }
                nelsonSash(f,0,1.42,sill,top-0.08,face+0.03,probe,id+j*11,lights:2)
                f.box(0,face+0.05,1.56,0.11,sill-0.08,sill,white)
            }
            tile(centre).offset=0
            let paint=[0xe0ddd2,0x8d3a33,0x35496b,0xe0ddd2,0x4c5a52,0xcac6b8][j%6]
            parkMesh(home.point(x,d),home.u,material:.metal) { f in
                f.box(0,0.02,2.42,0.05,-0.02,2.14,white)
                f.box(0,0.04,2.24,0.05,0.04,2.06,paint)
                for k in 1..<5 {f.box(0,0.068,2.18,0.012,0.41*Double(k)-0.01,0.41*Double(k)+0.01,paint)}
                f.box(0,0.08,0.13,0.04,0.88,0.94,0x2b2a28)
            }
            tile(home.point(x,d)).offset=0
            let c=[P(x-w,0),P(x-w,d),P(x+w,d),P(x+w,0)].map{home.point($0.x,$0.y)}
            for (a,b) in zip(c,c.dropFirst()) {barrier(a,b,0.02)}
            // Paving for a parked car reaches the pavement.
            let reach=home.runs[j]
            if reach>d+0.25 {
                ribbon(home.point(x,d+0.02),home.point(x,reach),2.7,0.045,[0x8d7f73,0x9a8a7c,0x857a72][j%3])
            }
        }
    }
}

func checkAbingdonClose(_ world:World) {
    let home=world.homes[AbingdonClose.id]!
    precondition(home.runs.count==8)
    for x in AbingdonClose.bays(home) {
        let p=home.point(x,0), y=world.survey.height(p), from=v(p+home.n*1.5,y+1.2)
        let hit=world.contact(from,from-v(home.n,0)*5)!
        precondition(abs(dot(P(hit.point.x,hit.point.z)-p,home.n)-AbingdonClose.depth)<0.12 && hit.material == .metal)
        precondition(!world.clear(home.point(x,0.5)))
    }
    print("Validated eight Abingdon Close garages")
}
