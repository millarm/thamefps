import Foundation
import simd

/// OS OpenMap Local SP BE7253E5-9912-41B9-B0C7-59BE8F66EF3C.
/// x increases towards the service lane, d towards the back garden.
enum Moats {
    static let first=9500001300
    static let origin=P(391.12766245,-19.55569236),u=normalize(P(-0.82842801,0.56009556)),n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+x*u+d*n}
    static let upper=[1.15,3.8,6.38,10.32,12.62]
    static let main=CrossKeys.Range(at(2.32,4.15),at(14.03,4.15),8.02,5.16,8.10)
    static let side=CrossKeys.Range(at(0,4.28),at(2.32,4.28),7.76,5.21,8.06)
    // The pair by the turning head has a different axis. v runs along
    // the front towards the north, t towards the garage on the west.
    static let west=normalize(P(-0.9999992,0.00126581)),north=P(-west.y,west.x)
    static func end(_ t:Double,_ v:Double)->P {P(443.60282674,-5.02062103)+west*t+north*v}
    static let pair=CrossKeys.Range(end(8.71,0.43),end(8.71,12.76),7.68,5.36,8.18)
    static let back=[end(2.58,6.42),end(2.58,12.76),end(4.87,12.76),end(4.87,6.42)]
    static let link=[end(2.58,12.76),end(2.58,16.23),end(8.55,16.23),end(12.55,13.07),end(12.55,12.76)]
    static func low(_ plan:[P],_ h:Double)->Roof {
        let points=plan.map{V($0.x,$0.y,0)}
        return Roof(kind:"shed",base:h,vertices:points,
            faces:(2..<plan.count).flatMap{[0,$0-1,$0]},
            edges:plan.indices.flatMap{[$0,($0+1)%plan.count]})
    }
    static let plans=[main.plan,side.plan,
        [at(0,-1.96),at(0,0.4),at(2.32,0.4),at(2.32,0.14),at(5.12,0.14),at(5.12,-1.96)],
        [at(0,8.16),at(0,11.86),at(7.84,11.86),at(7.84,8.16)],
        [at(11.62,8.16),at(11.62,9.86),at(13.89,9.86),at(13.89,8.16)],pair.plan,back,link]
    static let roofs:[Roof]={
        func lean(_ i:Int,_ base:Double,_ slope:Double)->Roof {
            let plan=plans[i],start=i==2 ? -1.96:8.16
            var faces=[Int](),rim=[Int]()
            for j in plan.indices {
                rim += [j,(j+1)%plan.count]
                if j>=2 {faces += [0,j-1,j]}
            }
            return Roof(kind:"shed",base:base,vertices:plan.map{q in
                let t=dot(q-origin,n)-start
                return V(q.x,q.y,max(0,slope>0 ? t*slope:((i==3 ? 3.70:1.70)-t)*(-slope)))
            },faces:faces,edges:rim)
        }
        return [main.roof,side.roof,lean(2,2.52,0.46),lean(3,2.82,-0.196),lean(4,2.31,-0.22),pair.roof,low(back,2.94),low(link,2.95)]
    }()
    static func fit(_ town:inout Town,_ fitted:inout [Int:Roof]) {
        for (i,p) in plans.enumerated() {
            town.buildings.append(Building(id:first+i,name:"Moat’s Crescent",points:p,height:roofs[i].base))
            fitted[first+i]=roofs[i]
        }
    }
    static var beds:[World.Verge] {
        var beds=[World.Verge]()
        func plant(_ x:Double,_ d:Double,_ h:Double,_ r:Double,_ axis:P) {
            let p=at(x,d)
            beds.append(World.Verge([p.x,p.y,h,r,axis.x,axis.y],alongScale:r*0.94))
        }
        for j in 0...9 {
            let a=Double(j)
            plant(-0.54,-5.27+a*0.46,1.08+0.12*cos(a*1.7),0.38,n)
            plant(8.42,-5.75+a*0.51,0.84+0.17*cos(a),0.38,n)
        }
        for j in 0...5 {plant(8.91+Double(j)*0.43,-5.51,0.69,0.32,u)}
        for j in 0...10 {plant(0.58+Double(j)*0.62,12.89,0.84+0.4*sin(Double(j)),0.43,u)}
        for x in [0.42,1.15] {plant(x,-4.95,2.14+0.63*x,0.59,n)}
        for j in 0...13 {
            let t=Double(j)*0.382
            plantEnd(13.73+t,6.17,0.96+0.29*cos(t*3),0.34)
            plantEnd(13.73+t,7.18,0.69+0.32*cos(t*4),0.33)
        }
        func plantEnd(_ x:Double,_ d:Double,_ h:Double,_ r:Double) {
            let p=end(x,d)
            beds.append(World.Verge([p.x,p.y,h,r,west.x,west.y],alongScale:r))
        }
        for j in 0...12 {plantEnd(8.68+Double(j)*0.64,-3.32,1.34,0.55)}
        for j in 0...19 {plantEnd(0.7,0.51+Double(j)*0.76,0.67+0.36*cos(Double(j)),0.47)}
        plantEnd(13.11,0.69,2.27,0.51)
        return beds
    }
    static func check(_ world:World)throws {
        var triangles=[[[V]]](),errors=[String]()
        for (i,plan) in plans.enumerated() {
            let g=world.survey.height(plan.reduce(.zero,+)/Double(plan.count))
            let roof=world.roofs[first+i]!,points=roof.positions(roof.base,roof.base+g)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{j in (j...j+2).map{points[roof.faces[$0]]}})
            let peak=[at(6,4.15),at(1,4.28),at(3,-1),at(4,10),at(12.5,9),end(8.71,6.77),end(3.21,9.4),end(6,14.6)][i]
            let hit=world.contact(v(peak,g+14),v(peak,g+1))
            if abs((hit?.point.y ?? -100)-g-[8.10,8.06,2.962,3.185,2.499,8.18,2.94,2.95][i])>0.08 {errors.append("roof \(i)")}
            func test(_ x:Double,_ d:Double,_ y:Double,_ material:SurfaceKind) {
                let hit=world.contact(v(at(x,d-1),g+y),v(at(x,d+0.3),g+y))
                if hit?.material != material {errors.append("front \(x) \(y) \(String(describing:hit?.material))")}
            }
            if i==0 {
                for x in upper.dropFirst() {test(x,0.14,4.32,.glass)}
                for x in [6.38,10.32] {test(x,0.14,1.52,.glass)}
                test(12.67,0.14,1.21,.metal)
            }
            if i==1 {test(1.15,0.4,4.32,.glass)}
            if i==5 {
                for d in [1.965,4.36,8.83,11.225] {
                    for y in [1.46,4.32] {
                        let hit=world.contact(v(end(13.61,d),g+y),v(end(12.4,d),g+y))
                        let kind:SurfaceKind = y<2 && (d<3 || d>10) ? .wood:.glass
                        if hit?.material != kind {errors.append("turning head \(d) \(y)")}
                    }
                }
            }
            if i==2 {test(3.89,-1.96,1.05,.wood);test(1.92,-1.96,1.77,.glass)}
        }
        for j in 0...211 where !world.clear(at(-4+Double(j)*0.09,-6.84)) {errors.append("walk \(j)")}
        for j in 0...330 where !world.clear(at(16.9,-8+Double(j)*0.1)) {errors.append("lane \(j)")}
        for j in 0...42 where !world.clear(at(3.89,-6.68+Double(j)*0.1)) {errors.append("door \(j)")}
        for p in [at(4,-1.91),at(10,-5.86),at(12.6,0.21),at(4,11.7)] where world.clear(p) {errors.append("wall \(p)")}
        for k in 0...160 {
            let t=Double(k)/160
            let pos=end(28.6-15.31*t,3.8-1.835*t)
            if !world.clear(pos) {errors.append("drive \(k)")}
        }
        for pos in [end(8.28,7.5),end(7.83,-1.23),end(16.6,6.62)] where world.clear(pos) {errors.append("gate")}
        try JSONEncoder().encode(plans).write(to:URL(fileURLWithPath:"build/moats-plans.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/moats-roofs.json"))
        if !errors.isEmpty {print("Moats failures",errors.prefix(15));preconditionFailure("Moats")}
        print("Verified Moat’s Crescent roofs, 14 windows, three doors, garage and 747 walking positions")
    }
}

extension World {
    func moatsGarden() {
        let p=Moats.at
        stoneApron(p(-0.09,-5.85),p(-0.09,-1.96),p(5.12,-1.96),p(5.12,-6.01),0xb29975)
        stoneApron(p(5.12,-6.01),p(5.12,0.14),p(8.18,0.14),p(8.18,-6.1),0xb29975)
        stoneApron(p(11.53,-6.2),p(11.53,0.14),p(14.65,0.14),p(14.65,-6.31),0x9b8b77)
        stoneApron(p(8.71,-1.03),p(8.71,0.14),p(11.53,0.14),p(11.53,-1.03),0x96826b)
        let q=Moats.end
        // Shared hardstanding and the two drives beyond the turning head.
        stoneApron(q(12.55,0.43),q(12.55,12.76),q(17.18,12.76),q(17.18,0.43),0x897e70)
        stoneApron(q(17.18,3.98),q(17.18,12.76),q(27.15,5.41),q(27.15,2.07),0x897e70)
        stoneApron(q(7.84,-3.15),q(7.84,0.43),q(17.18,0.43),q(17.18,-3.15),0x948975)
        stoneApron(q(17.18,-3.15),q(17.18,3.98),q(27.15,2.07),q(24.28,0.52),0x948975)
        let a1=q(7.83,-3.08),a2=q(7.83,0.43)
        barrier(a1,a2,0.072)
        parkMesh((a1+a2)/2,-Moats.north,material:.wood) {f in
            for j in -11...11 {
                let x=Double(j)*0.151
                f.box(x,0,0.148,0.075,-0.29,1.81,j%2==0 ? 0xbe9662:0xb28958)
            }
            for x in [-1.71,0,1.71] {f.box(x,0,0.106,0.147,-0.24,1.91,0x624f3c)}
            for y in [0.19,1.47,1.77] {f.box(0,0.053,3.48,0.064,y,y+0.078,0x9d784f)}
        }
        let b1=q(13.23,6.62),b2=q(18.88,6.62)
        barrier(b1,b2,0.069)
        parkMesh((b1+b2)/2,Moats.west,material:.wood) {f in
            for j in -3...3 {
                let x=Double(j)*0.93
                f.box(x,0,0.094,0.113,-0.25,1.29,0x434a4d)
            }
            for y in [0.23,0.65,1.12] {f.box(0,0,5.65,0.064,y,y+0.069,0x41494b)}
        }
        let a=p(8.34,-5.86),b=p(11.34,-5.86)
        barrier(a,b,0.127)
        parkMesh((a+b)/2,Moats.u) {f in
            f.box(0,0,3,0.245,-0.27,0.69,0xa45a3d)
            f.box(0,0,3,0.29,0.69,0.77,0x854637)
            for x in [-1.46,1.46] {
                f.box(x,0,0.36,0.36,-0.28,1.07,0xa65440)
                f.box(x,0,0.41,0.41,1.07,1.16,0xad8d70)
            }
        }
        let c=p(-0.56,-5.15),e=p(-0.56,0)
        barrier(c,e,0.07)
        parkMesh((c+e)/2,Moats.n,material:.wood) {f in
            for j in -17...17 {
                let x=Double(j)*0.147
                f.box(x,0,0.144,0.059,-0.32,1.69+0.014*cos(x*8),j%2==0 ? 0x806454:0x735647)
            }
            for x in [-2.49,0,2.49] {f.box(x,0,0.11,0.14,-0.22,1.78,0x56493d)}
        }
    }
    func moats(_ b:Building,_ m:Batch) {
        let i=b.id-Moats.first,p=Moats.at,r=Moats.roofs[i],u=Moats.u
        let white=0xeee9df,iron=0x312f30,brick=i==2 ? 0xb47054:0xa65a3f
        let tiles=[0x67564a,0x68544d,0x73574a,0x625047,0x705749]
        r.draw(m,r.base,tiles[0],brick)
        tileCourses(m,r,tiles,edge:0x56433d)
        for (a,b) in edges(b.points) {m.wall(a,b,-0.71,r.base,brick)}
        func elevation(_ x:Double,_ d:Double,_ dir:P,_ key:String)->Elevation {
            let f=Front(m,p(x,d),dir)
            let idx=residential.register(f,i<2 ? 3.8:1.59,"moats/\(i)-"+key,depth:0.73)
            return Elevation(f:f,world:self,probe:idx)
        }
        func casement(_ e:Elevation,_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ cols:Int,_ z:Double=0.065) {
            let f=e.f,lo=y-h/2,hi=y+h/2
            e.window(x,z,w,lo,hi,cols,1,white)
            f.box(x,z+0.065,w+0.17,0.186,lo-0.123,lo-0.054,0xb6aaa0)
            let a=w/Double(cols)
            f.panel(x+(cols==1 ? 0:a*0.5*Double(cols-1)),z+0.061,a-0.052,hi-0.38,hi-0.327,white)
            moatsParts.append(CornerPart(glassFrom:v(f.point(x-w/2,z+0.024),m.offset+lo),
                to:v(f.point(x+w/2,z+0.024),m.offset+lo),height:h))
        }
        func gutter(_ f:Front,_ width:Double,_ side:Double) {
            let h=r.base
            f.box(0,0.055,width,0.127,h-0.139,h-0.035,0x736359)
            f.rod(f.pos(-width/2,0.14,h-0.04),f.pos(width/2,0.14,h-0.04),0.068,iron)
            f.rod(f.pos(side,0.113,-0.26),f.pos(side,0.113,h-0.07),0.046,iron)
            for y in [0.39,1.88,3.57,4.83] where y<h {f.box(side,0.108,0.128,0.136,y,y+0.044,iron)}
        }
        if i>=5 {
            let q=Moats.end
            func view(_ t:Double,_ v:Double,_ dir:P,_ name:String)->Elevation {
                let f=Front(m,q(t,v),dir)
                let idx=residential.register(f,i==5 ? 3.84:1.55,"moats/\(i)-"+name,depth:0.73)
                return Elevation(f:f,world:self,probe:idx)
            }
            if i==5 {
                let e=view(12.55,6.595,-Moats.north,"front"),f=e.f
                gutter(f,12.33,0.042)
                let rear=view(4.87,6.595,Moats.north,"rear")
                gutter(rear.f,12.33,-5.97)
                for s in [-1.0,1.0] {
                    let door=s*4.63,bay=s*2.235
                    casement(e,door,4.32,1.18,1.21,2)
                    casement(e,bay,4.32,1.76,1.21,2)
                    casement(rear,door,4.13,1.13,1.18,2)
                    casement(rear,bay,4.13,1.76,1.18,2)
                    let start=m.vert.count
                    f.box(bay,0.23,2.18,0.49,-0.41,2.318,brick)
                    f.box(bay,0.27,2.41,0.61,2.318,2.417,white)
                    f.box(bay,0.27,2.48,0.64,2.417,2.458,0x51483c)
                    f.box(door,0.21,1.53,0.48,2.306,2.39,white)
                    f.box(door,0.21,1.61,0.53,2.39,2.447,0x51483c)
                    f.box(door,0.19,1.17,0.4,-0.26,0.119,0x999086)
                    e.chimney(bay,-3.84,7.63,8.91,s>0 ? 1:2)
                    moatsParts.append(CornerPart(m,start,.stone))
                    casement(e,bay,1.51,1.99,1.47,3,0.522)
                    f.panel(bay,0.586,1.87,1.904,1.947,white)
                    let k=m.vert.count
                    f.box(door,0.071,1.086,0.156,-0.085,2.27,white)
                    let tint=s>0 ? 0x304057:0xe6e1d8
                    f.panel(door,0.172,0.903,0.128,2.194,tint)
                    for a in -1...1 {
                        let x=door+Double(a)*0.252
                        for j in 0...2 {
                            let lo=1.124+Double(j)*0.317
                            f.panel(x,0.183,0.202,lo,lo+0.261,0x273136)
                        }
                        f.box(x,0.182,0.198,0.048,0.291,0.784,tint)
                    }
                    f.box(door,0.201,0.33,0.051,0.938,1.012,0xc0a063)
                    f.circle(door+0.371,0.213,1.064,0.042,0xb1986f)
                    moatsParts.append(CornerPart(m,k,.wood))
                }
                casement(rear,-2.16,1.41,2.08,1.51,3)
                let side=view(8.71,0.43,-Moats.west,"gable")
                for x in [1.32,2.17] {casement(side,x,4.21,0.42,0.91,1)}
            } else {
                let e=view(2.58,i==6 ? 9.59:14.495,Moats.north,"return")
                if i==6 {
                    for j in -2...2 {casement(e,Double(j)*1.11,1.57,1.067,1.77,2)}
                } else {
                    casement(e,0,1.57,1.51,1.13,2)
                    let front=view(10.55,14.65,normalize(q(12.55,13.07)-q(8.55,16.23)),"link")
                    casement(front,0,1.68,1.31,0.91,2)
                }
                for (a,b) in edges(b.points) {
                    let f=Front(m,(a+b)/2,normalize(b-a))
                    f.box(0,0.028,distance(a,b),0.102,r.base-0.16,r.base+0.03,0x514c44)
                }
            }
            return
        }
        if i==0 {
            let e=elevation(8.175,0.14,-u,"front"),f=e.f
            gutter(f,11.71,0.042)
            for (j,x) in Moats.upper.enumerated() where j>0 {
                casement(e,8.175-x,4.32,[0,1.23,1.72,1.71,1.18][j],1.28,j==2 || j==3 ? 3:2)
            }
            for x in [1.795,-2.145] {
                let start=m.vert.count
                f.box(x,0.19,2.29,0.399,-0.34,2.405,brick)
                f.box(x,0.256,2.44,0.536,2.405,2.507,0x635952)
                f.box(x,0.247,2.51,0.562,2.507,2.562,0x453e39)
                moatsParts.append(CornerPart(m,start,.stone))
                casement(e,x,1.54,2.102,1.54,3,0.443)
                f.panel(x,0.51,2.02,1.948,1.994,white)
            }
            let start=m.vert.count
            let a=8.175-12.67
            f.box(a,0.04,2.55,0.113,-0.24,2.49,white)
            f.panel(a,0.111,2.29,-0.075,2.29,0xbab9ac)
            for j in 0...19 {
                let y=Double(j)*0.112
                f.box(a,0.13,2.264,0.039,y,y+0.099,0xe4e1d7)
            }
            f.box(a,0.176,0.23,0.064,1.071,1.121,iron)
            moatsParts.append(CornerPart(m,start,.metal))
            let back=elevation(8.175,8.16,u,"rear")
            gutter(back.f,11.71,5.73)
            for x in [-4.3,-1.87,1.93,4.47] {casement(back,x,4.19,1.48,1.22,2)}
            casement(back,1.72,1.48,1.95,1.38,3)
            let side=elevation(14.03,4.15,-Moats.n,"side")
            casement(side,-0.27,4.01,0.99,1.15,2)
            casement(side,1.46,1.69,0.83,0.91,1)
            let door=m.vert.count
            side.door(-1.99,0.074,0.91,2.22,0x43524e)
            moatsParts.append(CornerPart(m,door,.wood))
        } else if i==1 {
            let e=elevation(1.16,0.4,-u,"front")
            gutter(e.f,2.32,-1.088)
            casement(e,0,4.32,1.23,1.21,2)
            let side=elevation(0,4.28,Moats.n,"side")
            casement(side,-1.12,4.09,0.78,1.17,1)
            casement(side,1.39,1.54,1.22,1.24,2)
        } else if i==2 {
            let e=elevation(2.56,-1.96,-u,"porch"),f=e.f
            gutter(f,5.12,2.463)
            casement(e,0.64,1.77,1.04,0.83,1)
            let door=m.vert.count,a = -1.33
            f.box(a,0.052,1.11,0.122,-0.17,2.267,white)
            f.panel(a,0.125,0.94,0.104,2.168,0xe1e0d9)
            for j in 0...3 {
                let h=0.513+Double(j)*0.422
                f.box(a+0.121,0.137,0.27,0.047,h,h+0.27,0xc3bdb3)
                f.panel(a+0.121,0.166,0.205,h+0.032,h+0.237,0x323839)
            }
            f.box(a,0.15,0.389,0.046,0.294,0.359,0x534c42)
            f.box(a-0.372,0.162,0.05,0.08,0.912,1.19,0xc6bba1)
            f.box(a,0.211,1.22,0.424,-0.19,0.098,0x88817b)
            moatsParts.append(CornerPart(m,door,.wood))
        } else {
            let e=elevation(i==3 ? 3.92:12.755,i==3 ? 11.86:9.86,u,"garden")
            gutter(e.f,i==3 ? 7.84:2.27,i==3 ? -3.76:1.02)
            if i==3 {
                for x in [-2.41,0,2.41] {casement(e,x,1.48,1.97,1.46,3)}
            } else {casement(e,0,1.42,1.74,1.31,3)}
        }
    }
}
