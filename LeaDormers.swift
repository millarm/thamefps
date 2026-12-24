import Foundation
import simd

/// Blocks of four in Lea Park. lea_dormers.py trims their outlines to the
/// main body and measures the two wings in front of it. The sizes average the
/// lidar surface over ten blocks. Doors, windows and colours are estimates.
struct LeaDormers:Decodable {
    struct Wing:Decodable {let x,half:Double, ends:[Double], garage:[Bool]}
    let id:Int, wings:[Wing]
    static let depth=3.0, face=2.15
    static var all=[Int:LeaDormers](), drawn=Set<Int>()
    static func load(_ folder:URL) throws {
        let rows=try JSONDecoder().decode([LeaDormers].self,from:Data(contentsOf:folder.appendingPathComponent("dormers.json")))
        all=Dictionary(uniqueKeysWithValues:rows.map{($0.id,$0)})
        drawn=[]
    }
}

extension World {
    func leaWings(_ home:Home,_ id:Int,_ ground:Double,_ height:Double,_ tiles:Int,_ probe:Int) {
        guard let block=LeaDormers.all[id] else {return}
        LeaDormers.drawn.insert(id)
        // An uneven roof can have its front edge above the rear eaves.
        let lift=[home.a,home.b].compactMap { p in
            roofs[id]?.vertices.filter{distance(P($0.x,$0.y),p)<0.05}.map(\.z).max()
        }.min() ?? 0
        let crown=height+lift
        let brick=home.brick(id), white=0xe9e6dc, dark=0x3d3630, d=LeaDormers.depth, face=LeaDormers.face
        for (k,wing) in block.wings.enumerated() {
            let centre=home.point(wing.x,0), base=survey.height(home.point(wing.x,d))-ground+0.065
            let w=wing.half, head=base+2.5, top=crown+0.02
            func slope(_ z:Double)->Double {head+0.02+(top-head)*(d-z)/d}
            parkMesh(centre,home.u) { f in
                f.m.offset=ground
                f.box(0,d/2,2*w,d,base-0.6,head,brick)
                let l=w+0.14, low=d+0.24
                // The roof climbs from the wing's eaves to the main ones.
                f.m.quad(f.pos(-l,low,slope(low)),f.pos(l,low,slope(low)),f.pos(l,0,top),f.pos(-l,0,top),tiles)
                f.box(0,low-0.02,2*l,0.05,slope(low)-0.17,slope(low)+0.01,white)
                for s in [-1.0,1.0] {
                    let a=f.pos(s*w,0,head-0.01), b=f.pos(s*w,d,head-0.01), c=f.pos(s*w,0,top-0.03)
                    f.m.tri(a,b,c,brick);f.m.tri(a,c,b,brick)
                    // Verge boards follow the slope.
                    let o=f.pos(s*l,low,slope(low)), q=f.pos(s*l,0,top), drop=V(0,0.17,0)
                    f.m.quad(o-drop,q-drop,q,o,white);f.m.quad(o-drop,o,q,q-drop,white)
                }
                // One wide boarded dormer with a level top.
                let e=w-0.72, foot=slope(face)-0.06, roof=crown+0.10
                let board=Areas.colour(Areas.houses[id]?.upperColour)
                f.box(0,face/2,2*e,face,foot,roof-0.1,board ?? white)
                f.box(0,face/2+0.06,2*e+0.28,face+0.12,roof-0.1,roof,dark)
                for y in stride(from:foot+0.24,to:roof-0.14,by:0.17) {f.box(0,face+0.004,2*e,0.008,y-0.006,y+0.006,board.map{$0==0xe9e6dc ? 0xc9c5b8:0x2e2925} ?? 0xc9c5b8)}
                for s in [-1.0,1.0] {
                    let x=s*e*0.5, head=roof-0.24, sill=max(foot+0.42,head-1.25)
                    nelsonSash(f,x,1.62,sill,head,face+0.03,probe,id+k*7+Int(s),lights:3)
                    f.box(x,face+0.05,1.76,0.1,sill-0.07,sill,white)
                }
                for (j,s) in [-1.0,1.0].enumerated() where !wing.garage[j] {
                    let x=s*w*0.5
                    nelsonSash(f,x,2.1,base+0.82,base+2.08,d+0.03,probe,id+k*7+j+3,lights:3)
                    f.box(x,d+0.05,2.24,0.12,base+0.73,base+0.82,white)
                }
            }
            tile(centre).offset=0
            let c=[P(-w,0),P(-w,d),P(w,d),P(w,0)].map{home.point(wing.x+$0.x,$0.y)}
            for (a,b) in zip(c,c.dropFirst()) {barrier(a,b,0.02)}
            for (j,s) in [-1.0,1.0].enumerated() where wing.garage[j] {
                let paint=[0xe0ddd2,0x35496b,0xe0ddd2,0x4a4f52,0xcac6b8][(id+k*3+j)%5]
                parkMesh(home.point(wing.x+s*w*0.5,d),home.u,material:.metal) { f in
                    f.box(0,0.02,2.5,0.05,-0.02,2.16,white)
                    f.box(0,0.04,2.32,0.05,0.04,2.08,paint)
                    for i in 1..<5 {f.box(0,0.068,2.26,0.012,0.415*Double(i)-0.01,0.415*Double(i)+0.01,paint)}
                    f.box(0,0.08,0.13,0.04,0.88,0.94,0x2b2a28)
                }
            }
            if wing.ends[0]>0 {
                let l=wing.ends[0]-d, r=wing.ends[1]-d, steps=max(1,Int(ceil(max(l,r)/1.5)))
                for i in 0..<steps {
                    let s=Double(i)/Double(steps), t=Double(i+1)/Double(steps)
                    surface([home.point(wing.x+w,d+r*s),home.point(wing.x-w,d+l*s),home.point(wing.x-w,d+l*t),home.point(wing.x+w,d+r*t)],
                            0.045,[0x8d7f73,0x9a8a7c,0x77736d,0x857a72][(id+k)%4])
                }
            }
        }
    }
}

func checkLeaDormers(_ world:World) {
    precondition(LeaDormers.all.count>=8 && LeaDormers.drawn.count==LeaDormers.all.count)
    for (id,block) in LeaDormers.all {
        let home=world.homes[id]!, l=distance(home.a,home.b)
        for wing in block.wings {
            // A player meets the wing in front, but can walk into the gap.
            let p=home.point(wing.x,LeaDormers.depth-0.4)
            precondition(!world.clear(p) || !world.clear(home.point(wing.x,LeaDormers.depth+0.1)))
            let y=world.survey.height(p)
            let hit=world.contact(v(p,y+9),v(p,y+0.4))
            precondition(hit != nil && hit!.point.y-y>2.2)
        }
        for z in stride(from:1.2,through:LeaDormers.depth+0.6,by:0.3) {precondition(world.clear(home.point(l/2,z)))}
    }
    print("Validated \(LeaDormers.all.count) Lea Park blocks with dormered wings")
}
