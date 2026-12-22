import Foundation
import simd

/// East side of North Street. Local x runs east into the yard, d south
/// along the facade, from the north corner of OS feature 8BF7A4F9.
enum GrainStore {
    static let first=9500001100
    static let origin=P(148.12813748,-88.17934146),u=normalize(P(0.99963968,-0.02684226)),n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+u*x+n*d}
    static let bays=[8.90,11.98,16.52,19.30]
    static let levels=[1.71,4.29,6.65]
    static let plans=[
        [at(0.13,6.26),at(0.13,23.84),at(6.68,23.84),at(6.68,18.86),
         at(9.27,18.86),at(9.27,9.12),at(6.68,9.12),at(6.68,6.26)],
        [at(0.74,0.22),at(0.74,4.52),at(8.67,5.63),at(8.67,1.29)]]
    static let roofs:[Roof]={
        // A front ridge with a lower, hipped rear addition. Its central
        // gable projects towards the yard between two recessed balconies.
        let points=plans[0]+[at(3.42,6.26),at(3.42,23.84),at(5.56,13.98),
                             at(9.27,15.61),at(9.27,13.98),at(9.27,12.35)]
        let rise=[0.0,0,0,0,0,0,0,0,2.24,2.24,1.72,0.28,1.39,0.28]
        let main=Roof(kind:"gable",base:7.70,vertices:points.enumerated().map{j,p in V(p.x,p.y,rise[j])},
            faces:[8,0,1,8,1,9,9,2,3,9,3,10,9,10,8,8,10,6,8,6,7,
                   10,3,4,10,4,11,10,11,12,10,12,13,10,13,5,10,5,6],
            edges:[8,0,0,1,1,9,9,2,2,3,3,4,4,11,11,12,12,13,13,5,5,6,6,7,7,8])
        // The small return runs across the warehouse ridge. Its apex
        // moves south towards the yard more quickly than the north eave.
        let smallPoints=plans[1]+[at(0.74,1.83),at(8.67,3.49)]
        let small=Roof(kind:"gable",base:4.29,
            vertices:smallPoints.enumerated().map{j,p in V(p.x,p.y,j<4 ? 0:2.06)},
            faces:[4,1,2,4,2,5,0,4,5,0,5,3],edges:[0,4,4,1,1,2,2,5,5,3,3,0])
        return [main,small]
    }()
    static var beds:[World.Verge] {
        let shrubs=[(9.71,1.27),(10.55,0.94),(11.54,1.11),(12.62,1.37),
                    (15.33,1.31),(16.47,0.9),(17.36,0.94),(18.22,1.25)]
        return shrubs.map {d,h in
            let pos=at(9.72,d)
            return World.Verge([pos.x,pos.y,h,0.44,n.x,n.y],alongScale:0.35)
        }
    }
    static func fit(_ town:inout Town,_ fitted:inout [Int:Roof]) {
        for (i,r) in roofs.enumerated() {
            town.buildings.append(Building(id:first+i,name:i==0 ? "The Old Grain Store":"North Street",points:plans[i],height:r.base))
            fitted[first+i]=r
        }
    }
    static func check(_ world:World)throws {
        var triangles=[[[V]]](),errors=[String]()
        for (i,plan) in plans.enumerated() {
            let g=world.survey.height(plan.reduce(.zero,+)/Double(plan.count))
            let roof=world.roofs[first+i]!,points=roof.positions(roof.base,roof.base+g)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{j in (j...j+2).map{points[roof.faces[$0]]}})
            let peak=i==0 ? at(3.42,12):at(4,2.512)
            let hit=world.contact(v(peak,g+14),v(peak,g+2))
            if abs((hit?.point.y ?? -100)-g-(i==0 ? 9.94:6.35))>0.15 {errors.append("ridge \(i)")}
            if i>0 {continue}
            func test(_ x:Double,_ d:Double,_ y:Double,_ kind:SurfaceKind) {
                let p=at(x,d),dir=x<1 ? -u:u
                let result=world.contact(v(p+dir*0.91,g+y),v(p-dir*0.52,g+y))
                if result?.material != kind {errors.append("\(d)/\(y) \(String(describing:result?.material))")}
            }
            for d in bays {for y in levels {test(0.13,d,y,.glass)}}
            test(0.13,20.70,1.22,.wood)
            test(0.13,10.48,2.96,.metal)
            for d in [10.89,13.99,17.09] {
                for y in levels {test(9.27,d,y,d==13.99 && y==levels[0] ? .wood:.glass)}
            }
        }
        for j in 0...260 {
            let d=Double(j)*0.1
            let x=max(-0.63,min(0.022,0.022-(d-4)*0.32))
            if !world.clear(at(x,d)) {errors.append("pavement \(j)")}
        }
        for j in 0...128 {
            let t=Double(j)/128
            let p=at(17.49-t*0.91,-14.05+t*20.17)
            if !world.clear(p) {errors.append("drive \(j)")}
        }
        for j in 0...66 {
            let t=Double(j)/66
            let p=at(16.58-t*6.49,6.12+t*7.87)
            if !world.clear(p) {errors.append("court \(j)")}
        }
        for p in [at(0.13,20.7),at(1,2),at(9.24,14),at(0.58,25.15)] {
            if world.clear(p) {errors.append("missing wall \(p)")}
        }
        try JSONEncoder().encode(plans).write(to:URL(fileURLWithPath:"build/grain-plans.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/grain-roofs.json"))
        if !errors.isEmpty {print("Grain Store failures",errors.prefix(15));preconditionFailure("Grain Store")}
        print("Verified Old Grain Store and neighbouring ridges, 20 panes, 2 doors, sign, gate, 261 pavement and 196 approach positions")
    }
}

extension World {
    func grainYard() {
        let p=GrainStore.at
        stoneApron(p(9.27,7.88),p(9.27,18),p(12.59,18),p(12.59,7.88),0xb29975)
        stoneApron(p(12.59,7.88),p(12.59,17.66),p(17.16,17.66),p(17.16,7.88),0xb39c7c)
        // The hardstanding and side path join the mapped service road
        // beyond the garage. Keep the two survey trees at its far edge.
        stoneApron(p(9.27,1.28),p(9.27,7.88),p(17.16,7.88),p(19.52,1.28),0xb29975)
        stoneApron(p(15.85,-13.65),p(15.85,1.28),p(19.52,1.28),p(19.33,-13.65),0xa48e74)
        stoneApron(p(6.68,6.88),p(6.68,9.12),p(9.27,9.12),p(9.27,6.88),0x96826b)
        stoneApron(p(6.68,18.86),p(6.68,21.82),p(12.32,21.82),p(12.32,18.86),0xa48e74)
        stoneApron(p(9.27,18),p(9.27,18.86),p(12.32,18.86),p(12.32,18),0xa48e74)
        stoneApron(p(0.13,23.84),p(-0.27,26.49),p(2.57,26.49),p(2.57,23.84),0x8c8173)
        stoneApron(p(2.57,23.84),p(2.57,25.09),p(6.68,25.09),p(6.68,23.84),0x82786b)
        // The narrow southern opening faces an iron gate, not a way
        // through to the courtyard. Keep gaps between bars for rays.
        barrier(p(0.58,23.84),p(0.58,26.67),0.055)
        parkMesh(p(0.58,25.255),GrainStore.n,material:.metal) {f in
            let iron=0x303036
            for x in [-1.4,0.0,1.4] {f.box(x,0,0.066,0.074,-0.24,2.21,iron)}
            for y in [0.23,0.47,1.83,1.98] {f.box(0,0,2.82,0.05,y,y+0.039,iron)}
            for j in -9...9 {
                let x=Double(j)*0.14
                f.box(x,0,0.022,0.029,-0.04,2.068,iron)
                f.rod(f.pos(x,0,2.065),f.pos(x,0,2.148),0.029,0x927c54)
                f.arch(x,0,1.846,0.055,0.093,0.014,iron)
            }
        }
        barrier(p(0.58,26.67),p(2.84,26.67),0.085)
        parkMesh(p(1.71,26.67),GrainStore.u,material:.stone) {f in
            f.box(0,0,2.26,0.17,-0.38,1.94,0x817d76)
            f.box(0,0,2.33,0.235,1.94,2.03,0x656159)
        }
    }
}

extension World {
    func grainStore(_ building:Building,_ m:Batch) {
        let i=building.id-GrainStore.first,p=GrainStore.at,r=GrainStore.roofs[i],h=r.base
        let white=0xeee9df,iron=0x303036,brick=i==0 ? 0xb36343:0xe6dac4,stone=0xc39d69
        let slate=[0x4a4749,0x514f50,0x585457,0x524f52,0x5a5755,0x555154]
        r.draw(m,h,slate[2],brick)
        tileCourses(m,r,slate,edge:0x36333a,slate:true)
        for (a,b) in edges(building.points) {m.wall(a,b,-0.73,h,brick)}
        func save(_ from:Int,_ kind:SurfaceKind) {grainParts.append(CornerPart(m,from,kind))}
        func elevation(_ x:Double,_ d:Double,_ rear:Bool,_ name:String)->Elevation {
            let f=Front(m,p(x,d),rear ? -GrainStore.n:GrainStore.n)
            let idx=residential.register(f,3.98,"grain/"+name,depth:0.73)
            return Elevation(f:f,world:self,probe:idx)
        }
        func sash(_ e:Elevation,_ x:Double,_ y:Double,_ w:Double,_ tall:Double,_ buff:Bool) {
            let f=e.f,lo=y-tall/2,hi=y+tall/2
            let tint=buff ? stone:0x9f4f37
            if buff {
                for side in [-1.0,1.0] {
                    for j in 0..<13 {
                        let shift=Double(j%2)*0.084
                        let level=lo+tall*Double(j)/13
                        f.box(x+side*(w/2+0.078+shift/2),0.027,0.154+shift,0.068,level,level+tall/13-0.007,tint)
                    }
                }
            }
            e.window(x,0.063,w,lo,hi,2,2,white)
            f.box(x,0.101,w+0.227,0.219,lo-0.127,lo-0.041,0x784736)
            if buff {f.panel(x,0.131,w-0.08,hi-0.35,hi-0.314,white)}
            for j in -8...8 {
                let t=Double(j)/8,step=(w+0.376)/17,a=x+step*Double(j)
                let y=hi+0.077-0.089*t*t
                f.box(a,0.046,step-0.006,0.102,y,y+0.196,tint)
            }
            grainParts.append(CornerPart(glassFrom:v(f.point(x-w/2,0.089),m.offset+lo),
                to:v(f.point(x+w/2,0.089),m.offset+lo),height:tall))
        }
        func gutter(_ f:Front,_ width:Double,_ y:Double) {
            f.box(0,0.049,width,0.142,y-0.137,y-0.027,0x473c35)
            f.rod(f.pos(-width/2,0.143,y-0.061),f.pos(width/2,0.143,y-0.061),0.064,iron)
            for x in [-width/2+0.34,width/2-0.34] {
                f.rod(f.pos(x,0.119,-0.28),f.pos(x,0.119,y-0.115),0.048,iron)
                for k in 0...3 {
                    let level=0.4+Double(k)*1.95
                    if level<y {f.box(x,0.12,0.13,0.114,level,level+0.064,iron)}
                }
            }
        }
        if i==1 {
            let e=elevation(0.74,2.37,false,"neighbour"),f=e.f
            for x in [-1.28,-0.18] {
                sash(e,x,1.24,0.664,1.073,false)
                sash(e,x,3.192,0.674,1.184,false)
            }
            let start=m.vert.count
            e.door(0.984,0.083,0.862,2.218,0x385263)
            save(start,.wood)
            f.box(1.11,0.071,1.86,0.174,2.302,2.71,0x314254)
            f.box(1.11,0.17,1.88,0.147,2.676,2.759,0x232836)
            f.box(1.11,0.101,1.94,0.21,4.104,4.231,iron)
            return
        }
        let front=Front(m,p(0.13,15.05),GrainStore.n)
        front.rod(v(p(3.42,6.26),9.94),v(p(3.42,23.84),9.94),0.084,0x6f6251)
        gutter(front,17.58,h)
        for end in [6.26,23.84] {
            let side=Front(m,p(0.13,end),end<10 ? GrainStore.u:-GrainStore.u)
            for j in 0..<77 {
                let y=Double(j)*0.1,wide=j%2==0
                let a=wide ? 0.329:0.177,b=wide ? 0.177:0.329
                front.box(end-15.05+(end<10 ? a:-a)/2,0.019,a,0.048,y,y+0.092,stone)
                side.box((end<10 ? b:-b)/2,0.018,b,0.049,y,y+0.092,stone)
            }
            // Small ventilation slots at the level of the former loft.
            for j in -2...2 {
                let x=(end<10 ? 1.0:-1.0)*(3.29+0.245*Double(j))
                for k in 0..<(3-abs(j)) {
                    let y=7.76+Double(k)*0.26
                    side.panel(x,0.024,0.084,y,y+0.17,0x3c2c2a)
                }
            }
        }
        for (j,d) in GrainStore.bays.enumerated() {
            let e=elevation(0.13,d,false,"street-\(j)")
            for y in GrainStore.levels {sash(e,0,y,0.898,1.323,true)}
            if j==3 {
                let f=e.f,start=m.vert.count
                e.door(1.40,0.106,0.948,2.337,0x596a76)
                for x in [0.856,1.944] {f.box(x,0.143,0.13,0.173,-0.34,2.423,0x74808a)}
                save(start,.wood)
                let cap=m.vert.count
                f.box(1.40,0.351,1.432,0.746,2.379,2.481,0x414854)
                f.box(1.40,0.12,1.474,0.138,2.474,2.625,0x647384)
                for k in -7...7 {f.box(1.40+Double(k)*0.09,0.394,0.036,0.693,2.48,2.526,0x808689)}
                save(cap,.metal)
            }
        }
        let sign=m.vert.count
        front.box(-4.54,0.084,7.15,0.167,2.722,3.207,0x38414d)
        front.box(-4.54,0.172,7.054,0.033,2.754,3.174,0x505b69)
        front.sign("THE OLD GRAIN STORE",6.545,0.261,0.194,2.966,0xb6b8ad,-4.54)
        save(sign,.metal)

        let back=Front(m,p(9.27,13.99),-GrainStore.n)
        for side in [-1.0,1.0] {
            let x=side*4.68
            back.rod(back.pos(x,0.14,0),back.pos(x,0.14,h),0.052,iron)
            // Close the soffit between the projecting verge and the roof.
            let a=back.pos(side*1.63,0,h+0.28),b=back.pos(0,0,h+1.39)
            let lip=v(back.n*0.153,0)
            m.quad(a,b,b+lip,a+lip,iron)
            back.rod(a+lip,b+lip,0.062,iron)
            let c=back.pos(side*4.87,0,h)
            m.quad(a,c,c+lip,a+lip,iron)
            back.rod(a+lip,c+lip,0.068,iron)
            back.box(side*1.662,0.051,0.129,0.117,-0.28,h+0.261,0x98533d)
        }
        for j in -1...1 {
            let e=elevation(9.27,13.99-Double(j)*3.1,true,"court-\(j)")
            for y in GrainStore.levels {
                if j==0 && y<2 {
                    let start=m.vert.count
                    e.door(0,0.081,0.965,2.265,0x392d27)
                    for x in [-0.559,0.559] {e.f.box(x,0.19,0.091,0.149,-0.23,2.38,white)}
                    e.f.box(0,0.19,1.198,0.149,2.357,2.45,white)
                    save(start,.wood)
                    e.f.box(0.73,0.101,0.146,0.087,1.04,1.467,iron)
                } else {sash(e,0,y,1.052,j==0 ? 1.45:1.209,false)}
            }
        }
        for (j,d) in [8.14,19.84].enumerated() {
            let e=elevation(6.68,d,true,"balcony-\(j)"),f=e.f
            let side=j==0 ? 1.0:-1.0
            for y in [2.78,5.395] {
                sash(e,0,y+1.149,1.216,2.037,false)
                let start=m.vert.count
                f.box(0,1.187,1.931,2.46,y-0.186,y,0x797970)
                for k in -7...7 {f.box(Double(k)*0.126,2.37,0.024,0.031,y,y+1.043,iron)}
                f.box(0,2.37,1.937,0.072,y+1.028,y+1.087,iron)
                f.box(side*0.945,1.19,0.046,2.39,y,y+1.529,0x829397)
                save(start,.metal)
            }
            let post=p(9.03,d-side*0.945)
            barrier(post,post,0.062)
            let start=m.vert.count
            f.box(side*0.945,2.35,0.097,0.103,-0.52,6.964,0x565e62)
            save(start,.metal)
        }
    }
}
