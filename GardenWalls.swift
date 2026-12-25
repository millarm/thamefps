import Foundation
import simd

/// Walls and fences round the gardens beside the main roads, from
/// garden_walls.py. Brick walls follow a measured line. Most fences, the
/// two stone walls and the low rails stand at the back of the pavement or beside
/// the road, which is an estimate. Heights,
/// piers and coping are estimates that follow what was seen from the road.
enum GardenWalls {
    enum Kind:String,Decodable {case brick, fence, stone, rail, steel}
    struct Section:Decodable {let a,b:P, height:Double, kind:Kind}
    static var sections=[Section](), panels=[(P,P,Double)]()
    /// Eye height for the sight test, below the top of a low wall or rail.
    static func eye(_ wall:Section)->Double {
        [.stone:0.7,.steel:0.57,.rail:0.45][wall.kind] ?? min(1.1,wall.height-0.15)
    }
    static func load(_ folder:URL) throws {
        sections=try JSONDecoder().decode([Section].self,from:Data(contentsOf:folder.appendingPathComponent("garden_walls.json")))
    }
}

extension World {
    func gardenWalls() {
        let brick=0x98533d, cap=0x85503d
        for wall in GardenWalls.sections {
            let length=distance(wall.a,wall.b), u=(wall.b-wall.a)/length
            if wall.kind == .fence {
                let shade=[0x7b6a57,0x857460,0x716353][Int(abs(wall.a.x))%3]
                timberFence(wall.a,wall.b,wall.height,shade)
                GardenWalls.panels.append(((wall.a+wall.b)/2,P(-u.y,u.x),1.1))
                continue
            }
            if wall.kind == .rail || wall.kind == .steel {
                lowRail(wall)
                continue
            }
            // Level panels between piers, stepped with the ground.
            let count=max(1,Int((length/2.8).rounded())), run=length/Double(count)
            for i in 0..<count {
                let p=wall.a+u*(run*(Double(i)+0.5))
                let ends=[-0.5,0.5].map{survey.height(p+u*run*$0)-survey.height(p)}
                let low=ends.min()!-0.25, top=wall.height+(ends[0]+ends[1])/2
                parkMesh(p,u) {f in
                    if wall.kind == .stone {
                        f.m.weathered=true
                        f.box(0,0,run+0.02,0.36,low,top-0.06,[0x857a69,0x8b806e,0x7e7464][i%3])
                        f.box(0,0,run+0.02,0.42,top-0.07,top+0.015*sin(Double(i)*1.7),0x9b917e)
                        f.m.weathered=false
                        return
                    }
                    f.box(0,0,run,0.215,low,top-0.075,brick)
                    f.box(0,0,run+0.01,0.25,top-0.075,top,cap)
                    f.box(-run/2,0,0.33,0.33,low,top+0.02,brick)
                    f.box(-run/2,0,0.38,0.38,top+0.02,top+0.07,cap)
                }
                GardenWalls.panels.append((p,P(-u.y,u.x),GardenWalls.eye(wall)))
            }
            barrier(wall.a,wall.b,wall.kind == .stone ? 0.2:0.13)
        }
        let lengths=[GardenWalls.Kind.brick,.stone,.fence,.rail,.steel].map { kind in
            Int(GardenWalls.sections.filter{$0.kind==kind}.reduce(0){$0+distance($1.a,$1.b)})
        }
        print("Beside the main roads: \(lengths[0]) m brick wall, \(lengths[1]) m stone wall, \(lengths[2]) m fence, \(lengths[3]) m timber rail, \(lengths[4]) m steel barrier")
    }

    /// A knee-high timber rail round a green, or a steel barrier beside a road.
    private func lowRail(_ wall:GardenWalls.Section) {
        let steel=wall.kind == .steel, length=distance(wall.a,wall.b), u=(wall.b-wall.a)/length
        let count=max(1,Int((length/(steel ? 3.2:1.8)).rounded())), run=length/Double(count), top=wall.height
        for i in 0..<count {
            let p=wall.a+u*(run*(Double(i)+0.5))
            let ends=[-0.5,0.5].map{survey.height(p+u*run*$0)-survey.height(p)}, slope=(ends[1]-ends[0])/run
            parkMesh(p,u,material:steel ? .metal:.wood) {f in
                // The ends rise and fall with the ground.
                func beam(_ z:Double,_ low:Double,_ high:Double,_ half:Double,_ tint:Int) {
                    func at(_ s:Double,_ side:Double,_ y:Double)->V {f.pos(s*(run/2+0.005),z+side*half,top+slope*s*run/2+y)}
                    let faces=[(at(-1,-1,high),at(-1,1,high),at(1,1,high),at(1,-1,high)),
                               (at(-1,-1,low),at(1,-1,low),at(1,1,low),at(-1,1,low))]
                    for (a,b,c,d) in faces {f.m.quad(a,b,c,d,tint)}
                    for s in [-1.0,1.0] {
                        let (l,r)=(at(-s,s,low),at(s,s,low)), (p,q)=(at(s,s,high),at(-s,s,high))
                        f.m.quad(l,r,p,q,tint)
                        f.m.quad(at(s,s,low),at(s,-s,low),at(s,-s,high),at(s,s,high),tint)
                    }
                }
                if steel {
                    for (low,z) in [(-0.31,0.03),(-0.21,-0.02),(-0.11,0.03)] {beam(z,low,low+0.11,0.025,z>0 ? 0xa4a8a8:0x7f8585)}
                } else {beam(0,-0.1,0,0.045,0x8d7c66)}
                let foot=ends[0]
                if steel {f.box(-run/2,-0.12,0.1,0.14,foot-0.2,foot+top-0.03,0x8b9090)}
                else {f.box(-run/2,0,0.12,0.12,foot-0.2,foot+top-0.09,0x75654f)}
            }
            GardenWalls.panels.append((p,P(-u.y,u.x),GardenWalls.eye(wall)))
        }
        barrier(wall.a,wall.b,steel ? 0.12:0.06)
    }

    /// Upright boards between posts, stepped with the ground.
    func timberFence(_ a:P,_ b:P,_ height:Double,_ board:Int=0x7b6a57) {
        let length=distance(a,b), u=(b-a)/length, steps=max(1,Int(ceil(length/1.83))), run=length/Double(steps)
        for i in 0..<steps {
            parkMesh(a+u*(run*(Double(i)+0.5)),u,material:.wood) { f in
                f.box(0,0,run,0.03,0.12,height,board)
                for k in 0..<Int(run/0.15) {f.box((Double(k)+0.5)*0.15-run/2,0,0.012,0.05,0.12,height,0x5d4f40)}
                f.box(0,0,run,0.05,0,0.14,0x8f8a80)
                f.box(-run/2,0,0.1,0.1,-0.2,height+0.05,0x6b5b4a)
            }
        }
        barrier(a,b,0.05)
        tile(a).offset=0
    }
}

func checkGardenWalls() {
    precondition(GardenWalls.panels.count>200)
    for (p,n,eyes) in GardenWalls.panels {
        precondition(!world.clear(p),"Open garden wall at \(p)")
        let eye=world.survey.height(p)+eyes
        precondition(!world.unobstructed(v(p+n*0.8,eye),v(p-n*0.8,eye)),"See-through garden wall at \(p)")
        precondition(world.streetRise(p)<0.1,"Garden wall on the pavement at \(p)")
    }
    print("Validated \(GardenWalls.panels.count) garden wall panels against walking and sight")
}
