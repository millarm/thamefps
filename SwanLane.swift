import Foundation
import simd

/// Two rows facing the service lane. Local coordinates run along
/// and perpendicular to the long side of the northern OS polygon.
enum SwanLane {
    static let east=9000001036
    static let eastAxis=normalize(P(30.86,21.89))
    static func across(_ x:Double,_ d:Double)->P {
        P(200.23,66.53)+eastAxis*x+P(eastAxis.y,-eastAxis.x)*d
    }
    // Registered OS outline with the EA ridge running along the lane.
    // The turn into the long rear wing leaves a valley at the inside corner.
    static let eastern:[V]=[
        V(8.70,9.21,5.51),V(8.70,18.19,5.38),V(0.92,18.19,5.29),
        V(0.92,1.35,5.29),V(38.69,1.35,5.30),V(38.69,9.21,5.29),
        V(5.04,18.19,8.01),V(5.04,1.35,7.63),V(5.04,5.73,7.98),
        V(28.6,5.73,7.98),V(38.69,4.94,7.32),V(28.6,1.35,5.29),V(28.6,9.21,5.60),
        V(8.70,1.35,5.29),V(30.2,4.94,7.34),V(30.2,9.21,5.29),V(30.2,1.35,5.29)]
    static let eastPlan=eastern.prefix(6).map{across($0.x,$0.y)}
    static let eastRoof:Roof = {
        let v=eastern.map{q -> V in
            let p=across(q.x,q.y)
            return V(p.x,p.y,q.z-5.29)
        }
        let faces=[2,3,7, 2,7,8, 2,8,6, 6,8,0, 6,0,1,
                   8,7,13, 8,13,11, 8,11,9, 8,9,12, 8,12,0,
                   9,11,16, 9,16,14, 9,14,15, 9,15,12,
                   14,16,4, 14,4,10, 14,10,5, 14,5,15]
        return Roof(kind:"cross",base:5.29,vertices:v,faces:faces,
                    edges:[0,1,1,6,6,2,2,3,3,7,7,13,13,11,11,16,16,4,4,10,10,5,5,15,15,12,12,0])
    }()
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
        Sharman.Wing(at(7.96,21.80),at(12.76,21.80),3.64,3.25,4.23,4.67,7.34)]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        let j=survey.buildings.firstIndex{$0.id==east}!
        survey.buildings[j]=Building(id:east,name:"",points:eastPlan,height:eastRoof.base)
        roofs[east]=eastRoof
        survey.buildings.removeAll{old.contains($0.id)}
        for id in old {roofs.removeValue(forKey:id)}
        for (i,r) in runs.enumerated() {
            town.buildings.append(Building(id:first+i,name:"Swan Walk",points:r.plan,height:r.base))
            roofs[first+i]=r.roof
        }
    }
    static var beds:[World.Verge] {
        var result=[World.Verge]()
        for r in runs.prefix(4) {
            let base=(r.start+r.end)/2+r.normal*(r.right+0.54)
            for x in [0.23,0.73,1.23] {
                let p=base+r.t*x
                result.append(World.Verge([p.x,p.y,0.69+0.11*cos(p.x*3),0.32,r.t.x,r.t.y],alongScale:0.91))
            }
        }
        for p in [at(10.55,13.89),at(10.89,13.93),at(11.25,14.01),at(11.59,14.12),
                  at(11.93,14.27),at(12.27,14.47),at(12.6,14.79),at(12.9,15.2)] {
            result.append(World.Verge([p.x,p.y,1.69+0.07*sin(p.x*3),0.29,u.x,u.y],alongScale:0.31))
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
            let probes:[(Double,SurfaceKind)]=i==4 ? [(-0.99,.wood),(1.05,.glass)] :
                i==5 ? [(-0.99,.glass),(1.06,.glass)]:[(-0.99,.wood),(0.73,.glass)]
            for (x,material) in probes {
                let p=front+r.t*x
                let h=world.contact(v(p+r.normal*1.1,g+1.36),v(p-r.normal*0.1,g+1.36))
                if h?.material != material {print("Lane opening",i,x,material,String(describing:h))}
                precondition(h?.material==material)
            }
        }
        for (a,b) in [(at(3.2,0),at(3.2,15.2)),(at(0.2,15.59),at(11,15.59)),(Swan.route[7],at(3.2,3))] {
            for j in 0...100 {
                let p=a+(b-a)*Double(j)/100
                precondition(world.clear(p),"Swan lane path \(p)")
            }
        }
        for i in [4,5] {
            let r=runs[i],g=world.survey.height(r.plan.reduce(.zero,+)/4)
            for x in [-1.045,1.065] {
                let p=(r.start+r.end)/2+r.normal*r.right+r.t*x
                let h=world.contact(v(p+r.normal*1.1,g+4),v(p-r.normal*0.1,g+4))
                if h?.material != .glass {print("Lane dormer",i,x,String(describing:h))}
                precondition(h?.material == .glass)
            }
        }
        let edge=at(12.76,17.55), y=world.survey.height(edge)
        // Check the soil and rim geometry from above, even where leaves
        // overlap the containers. Walk across the clear middle of the patio.
        for (c,h) in [(at(10.00,17.675),0.496),(at(12.07,18.16),0.492),(at(12.27,17.01),0.355)] {
            let g=world.survey.height(c)
            let hit=world.contact(v(c,g+1.15),v(c,g))
            guard !world.clear(c),hit?.material == .stone,abs((hit?.point.y ?? -100)-g-h)<0.008 else {
                print("Planter contact",c,g,String(describing:hit))
                preconditionFailure("Swan Walk garden")
            }
        }
        let lattice=at(10.13,17.884),height=world.survey.height(lattice)+0.276+0.154*6+0.1195
        let slat=world.contact(v(lattice-n*0.41,height),v(lattice+n*0.02,height))
        precondition(slat?.material == .wood)
        for k in 0...45 {precondition(world.clear(at(10.83+Double(k)*0.016,16.76)))}
        print("Verified three planter impacts, lattice timber and patio crossing")
        precondition(!world.clear(edge) && world.clear(edge-u*0.79))
        precondition(!world.unobstructed(v(edge-u,y+1),v(edge+u,y+1)))
        precondition(world.unobstructed(v(edge-u,y+2.3),v(edge+u,y+2.3)))
        let base=world.survey.height(eastPlan.reduce(.zero,+)/6)
        let roof=world.roofs[east]!
        let pts=roof.positions(roof.base,roof.base+base)
        let tris=stride(from:0,to:roof.faces.count,by:3).map{j in (j...j+2).map{pts[roof.faces[$0]]}}
        for (x,d,h) in [(5.04,14.0,8.0),(21,5.73,7.98),(5.04,5.73,7.98)] {
            let p=across(x,d)
            let hit=world.contact(v(p,base+14),v(p,base+1))
            precondition(abs((hit?.point.y ?? -100)-base-h)<0.08 && !world.clear(p))
        }
        for j in 0...100 {
            let p=across(-6.30+Double(j)*0.068,9.77)
            precondition(world.clear(p) && abs(world.streetRise(p)-0.137)<0.001)
        }
        try JSONEncoder().encode(eastPlan).write(to:URL(fileURLWithPath:"build/swan-east-plan.json"))
        try JSONEncoder().encode(tris).write(to:URL(fileURLWithPath:"build/swan-east-roof.json"))
        try JSONEncoder().encode(runs.map{$0.plan}).write(to:URL(fileURLWithPath:"build/swan-lane-plans.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/swan-lane-roofs.json"))
        print("Verified six Swan lane ridges, four dormers, ground openings, garden wall and 303 walking samples")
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
        stoneApron(p(3.54,16.98),p(12.76,16.98),p(12.76,18.55),p(3.54,18.55),0x897f73)
        stoneApron(p(3.54,18.55),p(7.96,18.55),p(7.96,19.65),p(3.54,19.65),0x897f73)
        swanGarden()
        for (i,r) in SwanLane.runs.prefix(4).enumerated() {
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
            if front && i>=4 {
                swanGables(e,i,width,h)
                continue
            }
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

extension World {
    /// Match the paired casements and coped garden wall in the end
    /// terrace photographs. The upper windows interrupt the eaves.
    private func swanGables(_ e:Elevation,_ i:Int,_ width:Double,_ h:Double) {
        let f=e.f,m=e.m,dark=0x2d2929,render=0xf2e9d7,iron=0x363335
        let half=width/2
        func pane(_ x:Double,_ z:Double,_ w:Double,_ a:Double,_ b:Double,_ columns:Int) {
            e.window(x,z,w,a,b,columns,1,dark,dark)
            swanLaneParts.append(CornerPart(glassFrom:f.pos(x-w/2,z+0.021,m.offset+a),
                                           to:f.pos(x+w/2,z+0.021,m.offset+a),height:b-a))
        }
        let start=m.vert.count
        f.box(0,0.026,width-0.007,0.063,2.38,h,render)
        // A flat arch with upright engineering brick voussoirs.
        for x in [-1.045,1.065] {
            for j in -9...9 {
                let t=Double(j)/9,y=2.312-0.069*t*t
                let triple=i==5 && x>0
                let centre=triple ? 1.26:x, pitch=triple ? 0.091:0.105
                f.box(centre+Double(j)*pitch,0.053,pitch-0.006,0.081,y,y+0.216,j%3==0 ? 0x564744:0x493f3c)
            }
        }
        if i==5 {
            // Shallow sheltered return. The small casement faces out
            // while the leaf faces sideways into the entrance.
            f.box(-1.22,0.019,1.87,0.064,0.12,2.25,render)
            for x in [-half+0.118,-0.23] {f.box(x,0.302,0.235,0.632,0.09,2.36,0x985a43)}
            f.box(-1.17,0.327,2.38,0.64,2.23,2.364,0x493e36)
            f.box(-1.17,0.348,2.37,0.64,2.36,2.402,0x564744)
            f.box(-1.17,0.33,2.22,0.69,0.038,0.175,0xa56951)
            f.box(-0.355,0.332,0.041,0.53,0.19,2.165,dark)
            f.box(-0.38,0.391,0.049,0.093,0.97,1.017,0xaaa18c)
        }
        swanLaneParts.append(CornerPart(m,start,.stone))
        if i==4 {
            let k=m.vert.count
            e.door(-0.99,0.08,1.06,2.18,0x343233)
            f.box(-0.99,0.198,1.18,0.4,-0.14,0.174,0xb7a58d)
            swanLaneParts.append(CornerPart(m,k,.wood))
            pane(1.065,0.083,1.61,0.225,2.196,2)
        } else {
            pane(-1.13,0.077,0.862,1.154,2.056,2)
            pane(1.26,0.075,1.34,1.007,2.149,3)
            f.box(1.26,0.117,1.44,0.167,0.896,0.973,0x9d5740)
        }
        for x in [-1.045,1.065] {
            let k=m.vert.count
            let foot=h+0.19,apex=foot+0.48
            f.box(x,-0.07,1.246,0.394,3.246,foot,render)
            let a=f.pos(x,0.185,apex),b=f.pos(x,-1.23,apex)
            m.tri(f.pos(x-0.64,0.136,foot),f.pos(x+0.64,0.136,foot),a,render)
            for sign in [-1.0,1.0] {
                let c=f.pos(x+sign*0.759,0.185,foot-0.069)
                let d=f.pos(x+sign*0.759,-1.23,foot-0.069)
                m.quad(a,b,d,c,0x804632)
                f.rod(a,c,0.061,dark)
                f.rod(c,d,0.046,iron)
                for j in 1...5 {
                    let t=Double(j)/6
                    f.rod(a+(c-a)*t,b+(d-b)*t,0.024,0x804934)
                }
            }
            f.rod(a,b,0.071,0x975e43)
            f.box(x,0.16,1.33,0.19,3.211,3.299,0xd3c5a5)
            swanLaneParts.append(CornerPart(m,k,.stone))
            pane(x,0.153,1.145,3.354,foot-0.058,2)
        }
        let k=m.vert.count
        for (a,b) in [(-half,-1.75),(-0.34,0.36),(1.77,half)] {
            f.rod(f.pos(a,0.136,h-0.056),f.pos(b,0.136,h-0.056),0.065,iron)
        }
        for x in [-half+0.073,0.146,half-0.073] {
            f.rod(f.pos(x,0.115,h-0.05),f.pos(x,0.115,0.083),0.038,iron)
            for j in 0...3 {
                let y=0.46+1.18*Double(j)
                f.box(x,0.101,0.115,0.119,y,y+0.052,iron)
            }
        }
        swanLaneParts.append(CornerPart(m,k,.metal))
    }
    private func swanGarden() {
        let p=SwanLane.at
        let curve=[p(12.76,18.55),p(12.76,16.9),p(12.71,16.24),p(12.54,15.65),
                   p(12.24,15.13),p(11.82,14.74),p(11.28,14.46),p(10.73,14.32),p(10.14,14.30)]
        for (a,b) in zip(curve,curve.dropFirst()) {
            barrier(a,b,0.092)
            parkMesh((a+b)/2,b-a) {f in
                let l=distance(a,b)
                f.box(0,0,l+0.039,0.184,0,1.666,0xe9e5d9)
                f.box(0,0,l+0.045,0.194,0.06,0.241,0x9d5740)
                let count=Int(ceil(l/0.119))
                for j in 0..<count {
                    let w=l/Double(count)
                    f.box((Double(j)+0.5)*w-l/2,0,w+0.001,0.221,1.663,1.78,j%3==0 ? 0x51413e:0x5a4a43)
                }
            }
        }
        swanPlanting(curve)
        // Stone flags meet the curved wall and the step in the party line.
        for j in 0..<8 {
            let d=14.58+0.62*Double(j)
            let end=[11.15,12.07,12.42,12.61,12.65,12.65,12.65,7.96][j]
            let a=j==7 ? 3.54:4.24
            let count=Int(ceil((end-a)/0.67)),w=(end-a)/Double(count)
            for k in 0..<count {
                let x=a+w*Double(k)
                let tint=[0xa99a84,0xa79784,0xa99b86,0xb0a18a][(j*7+k*3+j*k)%4]
                let back=j==6 ? 18.545:(j==7 ? 19.63:d+0.607)
                surface([p(x,d),p(x+w-0.012,d),p(x+w-0.012,back),p(x,back)],0.145,tint)
            }
        }
        // Link the opposite entrance to the eastern edge of the road.
        let point=SwanLane.across
        stoneApron(point(-6.675,8.92),point(0.92,8.92),point(0.92,10.5391),point(-6.233,10.5391),0xa29584)
        stoneApron(point(-6.233,10.5391),point(0.92,10.5391),point(0.92,10.62),point(-6.232,10.62),0xa29584)
    }
}

extension World {
    /// Courtyard planting seen looking east along the last two casements.
    /// Pots and lattice receive impacts. Leaves are permeable like the hedges.
    private func swanPlanting(_ wall:[P]) {
        let p=SwanLane.at,u=SwanLane.u
        let box=p(10.00,17.675), tub=p(12.07,18.16), urn=p(12.27,17.01)
        barrier(box-u*0.117,box+u*0.117,0.154)
        parkMesh(box,u) {f in
            f.box(0,0,0.502,0.303,0.124,0.46,0x514f50)
            f.box(0,0,0.54,0.343,0.146,0.185,0x696768)
            f.box(0,0,0.548,0.352,0.438,0.487,0x716d69)
            f.box(0,0,0.494,0.301,0.486,0.496,0x423221)
            for x in [-0.217,0.217] {f.box(x,0.152,0.021,0.019,0.186,0.436,0x696763)}
            for side in [-1.0,1.0] {
                f.rod(f.pos(side*0.244,0,0.318),f.pos(side*0.269,0,0.318),0.065,0x656260,10)
            }
            f.rod(f.pos(0,0.15,0.316),f.pos(0,0.171,0.316),0.066,0x74706b,10)
            f.rod(f.pos(0,0.17,0.316),f.pos(0,0.19,0.316),0.038,0x56514e,8)
        }
        for (c,r,h,ink) in [(tub,0.269,0.392,0x353639),(urn,0.221,0.24,0x877254)] {
            barrier(c,c,r)
            parkMesh(c,u) {f in
                func ring(_ j:Int,_ size:Double,_ y:Double)->V {
                    let t=Double(j)*Double.pi/10
                    return f.pos(sin(t)*r*size,cos(t)*r*size,0.138+h*y)
                }
                let profile=[P(0.636,0),P(0.89,0.43),P(0.958,0.87),P(1.038,0.88),P(1.038,1),P(0.91,1),P(0.902,0.904)]
                for j in 0..<20 {
                    for (a,b) in zip(profile,profile.dropFirst()) {
                        f.m.quad(ring(j,a.x,a.y),ring(j+1,a.x,a.y),ring(j+1,b.x,b.y),ring(j,b.x,b.y),ink)
                    }
                    f.m.tri(ring(j,0.902,0.904),ring(j+1,0.902,0.904),ring(0,0,0.904),0x433425)
                    if c==tub {
                        f.rod(ring(j,0.68,0.05),ring(j,0.91,0.43),0.012,0x474648,4)
                        f.rod(ring(j,0.91,0.43),ring(j,0.969,0.87),0.012,0x474648,4)
                    }
                }
            }
        }
        parkMesh(p(10.13,17.884),u,material:.wood) {f in
            for sign in [-1.0,1.0] {
                f.box(sign*0.113,0,0.023,0.056,0.26,2.24,0x9c8668)
                for j in 0..<12 {
                    let y=0.276+Double(j)*0.154
                    f.rod(f.pos(sign*0.107,sign*0.012,y),f.pos(-sign*0.107,sign*0.012,y+0.239),0.019,0xc3b192,4)
                }
            }
        }
        let m=tile(box)
        func at(_ q:P,_ y:Double)->V {survey.point(q,y)}
        let f=Front(m,box,u)
        let ink=[0x334422,0x65772f,0x506326,0x8a923e,0x384d29,0x737f39,0x526132]
        // Fold each leaf along its midrib. Vary directions deterministically
        // so all six reflection faces and the sunlight pass see the same plant.
        func tuft(_ centre:V,_ span:V,_ count:Int,_ seed:Int,_ size:Double) {
            for j in 0..<count {
                let t=Double(seed)*7.156+Double(j)*2.399963, a=t*3.71+Double(seed)*0.491
                let d=V(cos(t),cos(a),sin(t))
                let o=centre+d*span*(0.73+0.26*sin(7.23*t))
                let spread=V(cos(a),0,sin(a))*size
                let tip=V(-sin(a),0.61*cos(t)-0.37,cos(a))*size*1.76
                let mid=o+tip*0.49+V(0,size*0.24,0)
                let l=o+tip*0.39-spread*0.54,r=l+spread*1.08
                let tint=ink[(j+seed)%ink.count]
                m.quad(o,l,o+tip,mid,tint);m.quad(o,mid,o+tip,r,tint)
            }
        }
        func branch(_ path:[V],_ radius:Double) {
            for (a,b) in zip(path,path.dropFirst()) {f.rod(a,b,radius,0x5c4832,5)}
        }
        for (j,c) in [box-u*0.109,box+u*0.113,tub].enumerated() {
            Front(m,c,u).flowers(0,0,0.519+survey.height(c),j+4)
        }
        let stem=at(urn,0.344)
        for i in 0..<7 {
            let t=Double(i)*2.4
            let tip=stem+V(0.153*cos(t),0.47+0.177*sin(t*4.77),0.146*sin(t))
            branch([stem,stem+(tip-stem)*0.44+V(0.036,0,-0.058),tip],0.012)
            tuft(tip,V(0.085,0.11,0.081),29,i,0.044)
        }
        let base=p(10.68,18.14)
        Front(m,base,u).box(0,0,0.533,0.554,survey.height(base)+0.128,survey.height(base)+0.166,0x443626)
        for j in 0...3 {
            tuft(at(base+u*(0.12*Double(j)-0.18),0.254),V(0.08,0.079,0.144),38,j,0.061)
            let off=Double(j)*0.022
            branch([at(base+u*off,0.159),at(p(10.5+off,18.02+0.07*cos(52*off)),0.74+1.6*off),
                    at(p(10.21+off,17.82+0.04*sin(76*off)),1.28+0.14*cos(68*off)),at(p(10.04+off,17.82),2.13)],0.012)
        }
        for i in 0..<18 {
            let t=Double(i)/17
            let end=at(p(9.03+2.35*t,17.72+0.107*cos(27*t)),2.29+0.076*sin(46*t))
            branch([at(p(10.13,17.81),1.75),at(p(10.0+0.32*t,17.8),2.175),end],0.01)
            tuft(end,V(0.178,0.147,0.183),46,i,0.052)
        }
        branch([at(p(12.36,16.05),0.147),at(p(12.52,16.02),0.719),at(p(12.31,15.6),1.86)],0.024)
        for i in 0..<18 {
            let t=Double(i)/17
            let point=t<0.33 ? p(12.36+0.48*t,16.05-0.09*t):p(12.52-0.313*(t-0.33),16.02-0.63*(t-0.33))
            tuft(at(point,0.18+1.66*t),V(0.031,0.062,0.034),8,i,0.041)
        }
        // A rounded crown rises behind the coping in the reverse view.
        for i in 0..<17 {
            let t=Double(i)*2.4
            let c=at(p(13.13+0.29*cos(t),17.26+0.353*sin(t)),1.87+0.35*cos(t*4.1))
            tuft(c,V(0.264,0.255,0.258),106,i,0.073)
        }
        for (i,pair) in zip(wall,wall.dropFirst()).enumerated() {
            let (a,b)=pair
            let n=Int(ceil(distance(a,b)/0.123))
            for j in 0..<(n+(i==wall.count-2 ? 2:0)) {
                let c=a+(b-a)*Double(j)/Double(n)
                let s=i*61+j
                tuft(at(c,1.849+0.054*cos(Double(s))),V(0.146,0.126,0.178),47,s,0.065)
                if i>=6 {
                    for k in 0..<8 {
                        let phase=Double(37*s+k)*1.78
                        let centre=c+u*(0.04*sin(phase))+SwanLane.n*(0.029*cos(phase))
                        tuft(at(centre,1.63-Double(k)*0.17+0.064*sin(7*phase)),
                             V(0.181,0.149,0.205),65,37*s+k,0.079)
                    }
                }
            }
        }
    }
}
