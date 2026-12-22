import Foundation
import simd

/// Two rows facing the service lane. Local coordinates run along
/// and perpendicular to the long side of the northern OS polygon.
enum SwanLane {
    static let first=9500001800
    static let old:Set<Int>=[9000001037,9000001039]
    static let u=normalize(P(0.909,0.418)), n=P(u.y,-u.x)
    static func at(_ x:Double,_ d:Double)->P {P(177.54,63.46)+x*u+d*n}
    // Start and end on the ridge, then distances and heights at each
    // eave. Both roof normals point out into the shared court.
    static let runs=[
        Sharman.Wing(at(-4.93,1.24),at(-4.93,5.75),3.32,2.79,4.54,4.95,7.25),
        Sharman.Wing(at(-4.86,5.75),at(-4.86,10.16),3.39,5.91,4.81,2.60,7.61),
        Sharman.Wing(at(-4.88,10.16),at(-4.88,14.55),3.37,5.93,4.85,2.73,7.65),
        Sharman.Wing(at(-1.35,22.88),at(3.54,22.88),3.43,5.90,4.68,2.73,7.70),
        Sharman.Wing(at(3.54,22.97),at(7.96,22.97),3.34,3.32,4.45,4.82,7.26),
        Sharman.Wing(at(7.96,21.80),at(12.76,21.80),3.64,2.33,4.23,5.43,7.34)]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        survey.buildings.removeAll{old.contains($0.id)}
        for id in old {roofs.removeValue(forKey:id)}
        for (i,r) in runs.enumerated() {
            town.buildings.append(Building(id:first+i,name:"Swan Walk",points:r.plan,height:r.base))
            roofs[first+i]=r.roof
        }
    }
    static var beds:[World.Verge] {
        var result=[World.Verge]()
        for r in runs {
            let base=(r.start+r.end)/2+r.normal*(r.right+0.54)
            for x in [0.23,0.73,1.23] {
                let p=base+r.t*x
                result.append(World.Verge([p.x,p.y,0.69+0.11*cos(p.x*3),0.32,r.t.x,r.t.y],alongScale:0.91))
            }
        }
        return result
    }
    static func check(_ world:World)throws {
        var triangles=[[[V]]]()
        for (i,r) in runs.enumerated() {
            let centre=r.plan.reduce(.zero,+)/4, g=world.survey.height(centre)
            let roof=world.roofs[first+i]!,points=roof.positions(roof.base,roof.base+g)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{j in (j...j+2).map{points[roof.faces[$0]]}})
            let peak=(r.start+r.end)/2
            let hit=world.contact(v(peak,g+14),v(peak,g+1))
            precondition(abs((hit?.point.y ?? -100)-g-r.peak)<0.10 && !world.clear(centre))
            let front=peak+r.normal*r.right
            // The first north door faces the west gable across a 2.43 m
            // gap. Turn into the shared path before reaching that wall.
            let turn=i==3 ? 1.39:2.16
            for k in 0...12 {
                let t=Double(k)/12
                let p=front-r.t*0.99+r.normal*(0.6+(turn-0.6)*t)
                guard world.clear(p), !beds.contains(where:{distance($0.p,p)<0.76}),
                      abs(world.streetRise(p)-0.137)<0.001 else {
                    print("Swan door approach",i,k,p,world.clear(p),world.streetRise(p))
                    preconditionFailure("Swan entrance obstructed")
                }
            }
            for (x,material) in [(-0.99,SurfaceKind.wood),(0.73,.glass)] {
                let p=front+r.t*x
                let h=world.contact(v(p+r.normal*1.1,g+1.32),v(p-r.normal*0.1,g+1.32))
                precondition(h?.material==material,"Swan lane opening \(i) \(x)")
            }
        }
        for (a,b) in [(at(3.2,0),at(3.2,15.2)),(at(0.2,15.59),at(11,15.59)),(Swan.route[7],at(3.2,3))] {
            for j in 0...100 {
                let p=a+(b-a)*Double(j)/100
                precondition(world.clear(p),"Swan lane path \(p)")
            }
        }
        try JSONEncoder().encode(runs.map{$0.plan}).write(to:URL(fileURLWithPath:"build/swan-lane-plans.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/swan-lane-roofs.json"))
        print("Verified six Swan lane ridges, six glazed openings, six doors and 303 walking samples")
    }
}

extension World {
    func swanLaneGround() {
        let p=SwanLane.at
        // Clip the pale edging to the western asphalt edge in streets.json.
        // Include each change of direction and each break in the house line.
        let edge=[P(4.45364,1.24),P(4.678415,2.508571),P(5.753707,5.75),
                  P(5.825938,5.967737),P(6.052311,6.429549),P(8.344303,9.689428),
                  P(8.718437,10.16),P(11.73015,13.948027),P(12.030876,14.55),P(13.244825,16.98)]
        for (a,b) in zip(edge,edge.dropFirst()) {
            let x:Double=a.y<5.75 ? -2.14:(a.y<14.55 ? 1.05:-1.35)
            let count=Int(ceil(distance(a,b)/0.82))
            stoneApron(p(x,a.y),p(a.x-0.18,a.y),p(b.x-0.18,b.y),p(x,b.y),0x897f73)
            for j in 0..<count {
                let t=(b-a)/Double(count), c=a+t*Double(j),d=c+t
                stoneApron(p(c.x-0.18,c.y),p(c.x+0.002,c.y),p(d.x+0.002,d.y),p(d.x-0.18,d.y),
                           j%2==0 ? 0xb4a99a:0xaa9e8e)
                let e=p(c.x+0.002,c.y),other=p(d.x+0.002,d.y)
                tile(e).quad(survey.point(e,0.137),survey.point(other,0.137),
                             survey.point(other,0.008),survey.point(e,0.008),0x766c61)
            }
        }
        stoneApron(p(3.54,16.98),p(12.76,16.98),p(12.76,19.47),p(3.54,19.47),0x897f73)
        stoneApron(p(3.54,19.47),p(7.96,19.47),p(7.96,19.65),p(3.54,19.65),0x897f73)
        for (i,r) in SwanLane.runs.enumerated() {
            let base=(r.start+r.end)/2+r.normal*r.right
            let left=base-r.t*0.99
            parkMesh(base+r.t*0.73,r.t) {f in
                f.box(0,0.52,1.86,0.85,0.09,0.217,0x4d402b)
                f.box(0,0.94,1.97,0.116,0.09,0.278,0x985a43)
                for x in [-0.936,0.936] {f.box(x,0.51,0.116,0.86,0.09,0.279,0x985a43)}
            }
            let count=i==3 ? 3:4
            for j in 0..<count {
                let p=left+r.normal*(Double(j)*0.46+0.57)
                parkMesh(p,r.t) {f in
                    for x in [-0.283,0.283] {f.box(x,0,0.55,0.447,0.105,0.153,0xb6ab98)}
                }
            }
        }
    }
    func swanLane(_ b:Building,_ m:Batch) {
        let i=b.id-SwanLane.first,r=SwanLane.runs[i],roof=r.roof
        let mid=(r.start+r.end)/2, width=distance(r.start,r.end)
        let brick=[0x985a43,0x9d5740,0x99553c,0x98533d,0xa65a3f,0x9f5340][i]
        let tiles=[0x754c3a,0x734534,0x724636,0x7d503e],iron=0x302d2c,sash=0xe6dfcd
        let colour=[0x284344,0x374850,0x5b3931,0x40513d,0x3e474f,0x314448][i]
        roof.draw(m,r.base,tiles[0],brick)
        tileCourses(m,roof,tiles,edge:0x543a31)
        for (a,b) in edges(r.plan) {m.wall(a,b,-0.83,r.base,brick)}
        func face(_ p:P,_ t:P,_ name:String)->Elevation {
            let f=Front(m,p,t)
            let j=residential.register(f,2.12,"swan-lane/\(i)-"+name,depth:0.67)
            return Elevation(f:f,world:self,probe:j)
        }
        func window(_ e:Elevation,_ x:Double,_ y:Double,_ w:Double,_ h:Double) {
            let f=e.f
            e.window(x,0.063,w,y,y+h,w>1.4 ? 3:2,2,sash)
            f.box(x,0.12,w+0.17,0.21,y-0.123,y-0.049,0xb49f81)
            let count=Int(w/0.115)
            for k in 0...count {
                f.box(x+(Double(k)-Double(count)/2)*0.115,0.032,0.109,0.084,y+h+0.056,y+h+0.221,k%3==0 ? 0x834632:0x924936)
            }
            swanLaneParts.append(CornerPart(glassFrom:v(f.point(x-w/2,0.084),m.offset+y),
                                            to:v(f.point(x+w/2,0.084),m.offset+y),height:h))
        }
        for side in [1.0,-1.0] {
            let front=side>0,h=front ? r.high:r.low
            let e=face(mid+r.normal*(front ? r.right:-r.left),r.t*side,front ? "court":"rear")
            let f=e.f
            window(e,0.73,0.83,1.56,1.27)
            if h>4.1 {
                window(e,0.72,3.01,1.32,1.02)
                window(e,-0.99,3.14,0.77,0.89)
            }
            let start=m.vert.count
            e.door(-0.99,0.07,0.91,2.16,front ? colour:0x594236)
            f.box(-0.99,0.199,1.10,0.41,-0.29,0.177,0xb0a494)
            for x in [-1.17,-0.81] {
                f.panel(x,0.116,0.272,1.16,1.98,0x324143)
                f.panel(x-0.088,0.119,0.028,1.21,1.93,0x687b82)
            }
            f.box(-0.99,0.132,0.33,0.038,0.897,0.978,0xbf995b)
            if front {
                for j in 0...4 {
                    let z=Double(j)*0.125,y=2.537-0.36*z
                    f.box(-0.99,z,1.43,0.14,y-0.085,y,tiles[j%4])
                }
                for x in [-1.54,-0.44] {f.rod(f.pos(x,0.09,1.91),f.pos(x,0.53,2.30),0.042,0x523d2e)}
                f.box(-0.24,0.116,0.157,0.157,1.76,1.99,0xe3c699)
                f.box(-0.24,0.12,0.21,0.21,1.985,2.034,iron)
            }
            swanLaneParts.append(CornerPart(m,start,.wood))
            let metal=m.vert.count
            f.box(0,0.072,width,0.159,h-0.154,h-0.025,0x49332b)
            f.rod(f.pos(-width/2,0.155,h-0.077),f.pos(width/2,0.155,h-0.077),0.062,iron)
            f.rod(f.pos(width/2-0.15,0.115,-0.09),f.pos(width/2-0.15,0.115,h-0.05),0.049,iron)
            swanLaneParts.append(CornerPart(m,metal,.metal))
        }
        if i%3 != 1 {
            let start=i%3==0
            let e=face(start ? r.start:r.end,start ? r.normal:-r.normal,"gable")
            window(e,0,3.45,1.13,1.27)
            window(e,0,0.87,1.34,1.25)
            for (x,y) in [(-r.left,r.low),(r.right,r.high)] {
                let sign=start ? 1.0:-1.0
                e.f.rod(e.f.pos(0,0.048,r.peak),e.f.pos(x*sign,0.048,y),0.074,0x53392b)
            }
        }
    }
}
