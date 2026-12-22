import Foundation
import simd

/// x increases towards Hazelton Close. d runs across Burgage Place
/// from the garden end of OS OpenMap Local SP feature 3D5A10B9.
enum Burgage {
    static let first=9500001400,oldRow=9000001127
    static let origin=P(-150.95983575,47.94909888),u=normalize(P(-0.3777762,0.92589694)),n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+x*u+d*n}
    // The small building behind the pair uses its own survey axis.
    static let axis=normalize(P(0.21284698,0.97708555)),crossAxis=P(-axis.y,axis.x)
    static func garden(_ x:Double,_ d:Double)->P {P(-137.47793757,51.02875007)+x*axis+d*crossAxis}
    static let runs=[
        CrossKeys.Range(at(4.79,0.27),at(4.79,12.41),7.51,4.92,7.56),
        CrossKeys.Range(at(4.79,12.41),at(4.79,14.95),8.36,3.18,5.75),
        CrossKeys.Range(at(5.96,26.06),at(14.81,26.06),6.92,4.03,7.41),
        CrossKeys.Range(at(14.81,27.39),at(24.21,27.39),6.96,3.99,7.37),
        CrossKeys.Range(at(24.28,34.41),at(32.55,34.41),5.41,2.65,5.29),
        CrossKeys.Range(garden(2.58,7.46),garden(8.42,7.46),7.62,4.93,7.52),
        CrossKeys.Range(garden(3.92,0.21),garden(3.92,3.65),5.19,2.17,3.51)]
    static let doors=[[9.37,11.44],[18.27,20.43]]
    static let lights=[[7.17,13.50],[16.47,22.58]]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        survey.buildings.removeAll{$0.id==oldRow}
        roofs.removeValue(forKey:oldRow)
        for (i,r) in runs.enumerated() {
            town.buildings.append(Building(id:first+i,name:(2...4).contains(i) ? "Hazelton Close":"Burgage Place",
                                           points:r.plan,height:r.eave))
            roofs[first+i]=r.roof
        }
    }
    static var beds:[World.Verge] {
        var beds=[World.Verge]()
        func plant(_ x:Double,_ d:Double,_ h:Double,_ r:Double) {
            let p=at(x,d)
            beds.append(World.Verge([p.x,p.y,h,r,u.x,u.y],alongScale:r*0.83))
        }
        for j in 0...13 {
            let a=Double(j)
            let d=0.74+a*0.83
            if abs(d-5.04)>1.21 && abs(d-8.11)>1.21 {
                plant(9.17,d,0.71+0.22*sin(a*3),0.38)
            }
            plant(0.16,1.31+a*0.77,0.83+0.27*cos(a*3),0.41)
        }
        for (x,d,h,r) in [(6.33,21.76,1.85,0.67),(7.81,21.83,0.86,0.53),(8.44,21.74,1.17,0.35),
                          (13.77,21.77,0.94,0.54),(16.21,23.21,0.69,0.39),(23.58,23.14,1.11,0.48)] {
            plant(x,d,h,r)
        }
        for j in 0...13 {
            let x=Double(j)*0.63
            plant(13.79,1.23+x,0.67+0.17*cos(x*2.7),0.39)
            plant(32.93,19.37+x,0.89+0.22*sin(x*2.3),0.43)
        }
        return beds
    }
    static func check(_ world:World)throws {
        var triangles=[[[V]]](),errors=[String]()
        for (i,r) in runs.enumerated() {
            let g=world.survey.height(r.plan.reduce(.zero,+)/4)
            let roof=world.roofs[first+i]!,points=roof.positions(roof.base,roof.base+g)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{j in (j...j+2).map{points[roof.faces[$0]]}})
            let peak=(r.start+r.end)/2
            let hit=world.contact(v(peak,g+14),v(peak,g+1))
            if abs((hit?.point.y ?? -100)-g-r.peak)>0.09 || world.clear(peak) {errors.append("peak \(i)")}
            func test(_ p:P,_ normal:P,_ y:Double,_ kind:SurfaceKind) {
                let hit=world.contact(v(p+normal*1.1,g+y),v(p-normal*0.26,g+y))
                if hit?.material != kind {errors.append("impact \(i) \(y) \(String(describing:hit?.material))")}
            }
            if i==2 || i==3 {
                let d=i==2 ? 22.60:23.91
                for x in lights[i-2] {
                    test(at(x,d),-n,1.52,.glass)
                    test(at(x,d),-n,4.56,.glass)
                }
                for x in doors[i-2] {
                    test(at(x,d),-n,1.11,.wood)
                    for j in 0...18 where !world.clear(at(x,d-0.44-Double(j)*0.10)) {errors.append("step \(i)-\(j)")}
                }
            }
            if i==0 {
                for d in [2.26,5.04,8.11,10.72] {test(at(8.545,d),u,3.92,.glass)}
                for d in [5.04,8.11] {test(at(8.545,d),u,1.18,.wood)}
            }
            if i==4 {for x in [25.705,28.415,31.125] {test(at(x,31.705),-n,1.24,.wood)}}
        }
        for j in 0...330 where !world.clear(at(-12+Double(j)*0.1,17.13)) {errors.append("lane \(j)")}
        for j in 0...215 where !world.clear(at(26.63,9.12+Double(j)*0.1)) {errors.append("drive \(j)")}
        for j in 0...180 where !world.clear(at(11.25,-2.62+Double(j)*0.1)) {errors.append("return \(j)")}
        for x in [5.04,8.11] {
            for j in 0...31 {
                let pos=at(9.02+Double(j)*0.10,x)
                if !world.clear(pos) || beds.contains(where:{distance(pos,$0.p)<$0.radius+0.5}) {
                    errors.append("court planting \(x) \(j)")
                }
            }
        }
        for j in 0...40 where !world.clear(garden(4.98,-0.23-Double(j)*0.1)) {errors.append("annex \(j)")}
        try JSONEncoder().encode(runs.map{$0.plan}).write(to:URL(fileURLWithPath:"build/burgage-plans.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/burgage-roofs.json"))
        if !errors.isEmpty {print("Burgage failures",errors.prefix(15));preconditionFailure("Burgage")}
        print("Verified Burgage Place roofs, 12 panes, six doors, three garage bays and 909 walking positions")
    }
}

extension World {
    func burgageGround() {
        let p=Burgage.at
        stoneApron(p(8.545,0.11),p(8.545,12.41),p(13.13,12.41),p(13.13,0.11),0x978573)
        stoneApron(p(8.97,12.41),p(8.97,15.46),p(9.46,15.46),p(13.13,12.41),0x978573)
        let q=Burgage.garden
        stoneApron(q(2.94,-5.58),q(2.94,0.21),q(6.39,0.21),q(6.39,-3.39),0x938575)
        stoneApron(p(5.95,21.01),p(5.95,22.6),p(14.81,22.6),p(14.81,20.93),0xb29975)
        stoneApron(p(14.81,20.93),p(14.81,23.91),p(24.21,23.91),p(24.21,18.19),0xb09b82)
        stoneApron(p(24.21,16.99),p(24.21,31.71),p(32.55,31.71),p(32.55,16.69),0x998e7e)
        for x in [7.09,13.67] {
            let a=p(x-0.98,21.17),b=p(x+0.98,21.17)
            barrier(a,b,0.122)
            parkMesh((a+b)/2,Burgage.u) {f in
                f.box(0,0,1.96,0.224,-0.28,0.59,0x985a43)
                for j in -9...9 {f.box(Double(j)*0.104,0,0.099,0.25,0.59,0.72,0x784736)}
            }
        }
    }
    func burgage(_ b:Building,_ m:Batch) {
        let i=b.id-Burgage.first,r=Burgage.runs[i],p=Burgage.at,u=Burgage.u,n=Burgage.n,h=r.eave
        let white=0xece6dc,iron=0x343032,wood=0x71442b,brick=[0x9d5740,0x98533d,0xb97861,0xb47054,0x985a43,0xa65a3f,0x98533d][i]
        let tile=[0x67463f,0x624540,0x6a5246,0x73574c,0x634c44,0x704d41]
        r.roof.draw(m,h,tile[1],brick)
        tileCourses(m,r.roof,tile,edge:0x493932)
        for (a,b) in edges(r.plan) {m.wall(a,b,-0.65,h,brick)}
        func elevation(_ at:P,_ dir:P,_ key:String)->Elevation {
            let f=Front(m,at,dir)
            let idx=residential.register(f,h>3.6 ? 3.03:1.55,"burgage/\(i)-"+key,depth:0.72)
            return Elevation(f:f,world:self,probe:idx)
        }
        func save(_ k:Int,_ kind:SurfaceKind) {burgageParts.append(CornerPart(m,k,kind))}
        func window(_ e:Elevation,_ x:Double,_ y:Double,_ w:Double,_ tall:Double,_ tint:Int,_ z:Double=0.063) {
            let f=e.f,lo=y-tall/2
            e.window(x,z,w,lo,lo+tall,2,1,tint,tint)
            f.box(x,z+0.048,w+0.16,0.195,lo-0.125,lo-0.055,0x815341)
            burgageParts.append(CornerPart(glassFrom:v(f.point(x-w/2,z+0.023),m.offset+lo),
                to:v(f.point(x+w/2,z+0.023),m.offset+lo),height:tall))
        }
        func gutter(_ f:Front,_ width:Double,_ y:Double) {
            f.box(0,0.061,width,0.159,y-0.159,y-0.056,0x653f33)
            f.rod(f.pos(-width/2,0.151,y-0.061),f.pos(width/2,0.151,y-0.061),0.066,iron)
            for x in [-width/2+0.135,width/2-0.135] {
                f.rod(f.pos(x,0.127,-0.25),f.pos(x,0.127,y-0.075),0.046,iron)
                for k in 0...3 {
                    let a=0.41+1.29*Double(k)
                    if a<y {f.box(x,0.124,0.124,0.117,a,a+0.053,iron)}
                }
            }
        }
        func hood(_ f:Front,_ x:Double,_ z:Double,_ y:Double,_ w:Double,_ rise:Double,_ length:Double) {
            let a=f.pos(x,z,y+rise),b=f.pos(x,z-length,y+rise)
            for side in [-1.0,1.0] {
                let c=f.pos(x+side*w,z,y),d=f.pos(x+side*w,z-length,y)
                m.quad(a,b,d,c,tile[0])
                f.rod(a,c,0.071,wood)
                f.rod(c,d,0.055,iron)
                for j in 1...6 {
                    let t=Double(j)/7
                    f.rod(a+(c-a)*t,b+(d-b)*t,0.019,tile[j%tile.count])
                }
            }
            f.rod(a,b,0.061,0x804d3f)
        }
        if i==2 || i==3 {
            let centre=i==2 ? 10.385:19.51,d=i==2 ? 22.60:23.91
            let e=elevation(p(centre,d),-u,"front"),f=e.f
            let rear=elevation(p(centre,d+r.width),u,"rear")
            let length=distance(r.start,r.end)
            gutter(f,length,h);gutter(rear.f,length,h)
            for j in 0...1 {
                let x=centre-Burgage.lights[i-2][j],a=centre-Burgage.doors[i-2][j]
                let casing=i==2 && j==1 ? 0x9fa88c:0x945733
                window(e,x,1.55,0.91,1.04,casing)
                let dormer=m.vert.count
                f.box(x,-0.665,1.25,1.51,h-0.095,5.06,0x52443e)
                m.tri(f.pos(x-0.661,0.095,5.04),f.pos(x+0.661,0.095,5.04),f.pos(x,0.095,5.728),0x433d3d)
                hood(f,x,0.233,5.02,0.744,0.742,1.94)
                save(dormer,.wood)
                window(e,x,4.52,1.048,1.053,casing,0.133)
                let entry=m.vert.count
                e.door(a,0.067,0.898,2.14,i==2 && j==1 ? 0x838974:(j==0 ? 0x85432b:0x5c3326))
                f.box(a,0.216,1.12,0.486,-0.19,0.083,0x877b70)
                // Glazed top lights and the cross rail sit ahead of the
                // generic panelled leaf. Keep the impact at rail height.
                let leaf=i==2 && j==1 ? 0x87967d:(j==0 ? 0x945438:0x64371f)
                f.panel(a,0.121,0.843,1.08,2.117,leaf)
                for k in -1...1 {
                    let t=a+0.237*Double(k)
                    let top=k==0 ? 1.982:1.923
                    f.panel(t,0.131,0.207,1.186,top,0x293137)
                    f.panel(t-0.073,0.134,0.018,1.206,top-0.038,0x556064)
                }
                f.arch(a,0.145,1.895,0.356,0.122,0.033,leaf)
                f.box(a,0.148,0.737,0.05,1.094,1.156,leaf)
                f.box(a,0.149,0.304,0.041,0.895,0.957,0xc3a36a)
                f.circle(a+0.354,0.183,1.038,0.041,0xd3b46d)
                f.box(a+(j==0 ? -0.764:0.764),0.064,0.267,0.116,1.11,1.49,0x9b8270)
                hood(f,a,0.924,2.322,0.879,0.774,0.93)
                f.box(a,0.866,1.585,0.092,2.241,2.333,wood)
                f.box(a,0.866,0.071,0.089,2.302,3.015,wood)
                for side in [-0.625,0.625] {
                    f.box(a+side,0.134,0.103,0.14,1.425,2.369,wood)
                    f.box(a+side,0.469,0.106,0.824,2.213,2.311,wood)
                    f.rod(f.pos(a+side,0.144,1.586),f.pos(a+side,0.814,2.267),0.06,wood)
                }
                save(entry,.wood)
                for side in [-0.38,0.38] {
                    let a=x+side
                    f.box(a,0.139,0.044,0.048,1.056,2.068,casing)
                }
                let garden=rear.f
                window(rear,-x,1.261,1.75,2.067,wood)
                garden.panel(-x,0.125,0.062,0.24,2.25,wood)
                window(rear,-a,1.63,0.514,0.839,wood)
                let k=m.vert.count
                for j in -5...5 {
                    let t=Double(j)*0.111
                    garden.rod(garden.pos(-x+t,-0.51,h+0.554),garden.pos(-x+t,-1.47,h+1.483),0.067,abs(j)==5 ? iron:0x4e5e66)
                }
                save(k,.glass)
                let stack=m.vert.count
                e.chimney(x>0 ? 2.92:-length/2+0.27,-r.width/2,h+2.99,r.peak+0.32,1)
                save(stack,.stone)
            }
            if i==3 {
                for j in 0...12 {
                    let y=0.27+0.15*Double(j)
                    f.box(0,0.071,0.63,0.071,y,y+0.025,wood)
                }
                for j in -2...2 {f.box(0.141*Double(j),0.082,0.022,0.051,0.221,2.11,wood)}
            }
        } else if i==4 {
            let e=elevation(p(28.415,31.705),-u,"bays"),f=e.f
            gutter(f,8.27,h)
            for x in [-2.71,0,2.71] {
                let start=m.vert.count
                f.box(x,0.044,2.45,0.105,-0.23,2.324,0x322622)
                for j in -7...7 {
                    f.box(x+Double(j)*0.155,0.124,0.151,0.066,-0.114,2.264,j%2==0 ? 0x54382d:0x603e31)
                }
                f.box(x,0.175,0.212,0.041,0.944,0.999,iron)
                save(start,.wood)
                for k in -2...2 {window(e,x+Double(k)*0.423,1.921,0.352,0.449,0x53392d,0.165)}
            }
            let side=elevation(p(24.28,34.41),n,"garden")
            window(side,0,1.31,1.44,2.04,wood)
        } else if i==0 {
            for rear in [false,true] {
                let e=elevation(p(rear ? 1.035:8.545,6.34),rear ? n:-n,rear ? "back":"court")
                gutter(e.f,12.14,h)
                for d in [2.26,5.04,8.11,10.72] {
                    let x=rear ? d-6.34:6.34-d
                    window(e,x,3.92,1.188,1.25,white)
                    if d<3 || d>10 {
                        window(e,x,1.48,1.69,1.49,white)
                    } else {
                        let k=m.vert.count
                        e.door(x,0.076,0.964,2.151,rear ? 0x514539:0x374a4b)
                        e.f.box(x,0.34,1.54,0.78,2.27,2.39,0x4c433c)
                        e.f.box(x,0.26,1.18,0.555,-0.192,0.092,0x978c7c)
                        save(k,.wood)
                    }
                }
            }
            let f=elevation(p(4.79,0.27),-u,"end")
            for x in [-1.68,1.68] {window(f,x,3.89,0.84,1.12,white)}
        } else if i==1 {
            let e=elevation(p(4.79,14.95),u,"gable")
            for x in [-2.46,2.46] {window(e,x,1.69,1.39,1.37,white)}
            window(e,0,3.93,1.08,1.15,white)
        } else {
            let q=Burgage.garden,axis=Burgage.axis
            if i==5 {
                for rear in [false,true] {
                    let e=elevation(q(5.5,rear ? 11.27:3.65),rear ? axis:-axis,rear ? "back":"court")
                    gutter(e.f,5.84,h)
                    for x in [-1.39,1.39] {window(e,x,4.02,1.244,1.19,white)}
                    if rear {window(e,0,1.39,2.36,1.66,white)}
                    else {window(e,-1.95,1.43,1.02,1.26,white)}
                }
            } else {
                let e=elevation(q(3.92,0.21),-axis,"entry")
                window(e,1.06,1.29,1.64,1.19,white)
                let k=m.vert.count
                e.door(-1.06,0.07,0.882,2.087,0x3e4955)
                save(k,.wood)
            }
        }
    }
}
