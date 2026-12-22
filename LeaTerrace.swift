import Foundation
import simd

/// Southern bend in Cromwell Avenue. x points to the road and d runs
/// along the three rows from the corner of OS feature BAA3B760.
enum LeaTerrace {
    static let first=9500001600,replaced:Set<Int>=[9000000470,9000000475]
    static let u=normalize(P(0.76207071,0.64749381)),n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {P(843.76817388,-187.64087456)+x*u+d*n}
    static let runs=[
        CrossKeys.Range(at(3.47,0.1),at(3.47,4.32),6.94,5.03,7.82),
        CrossKeys.Range(at(4.47,4.32),at(4.47,13.63),7.04,5.25,8.11),
        CrossKeys.Range(at(6.26,20.54),at(6.26,24.45),7.38,4.94,8.08),
        CrossKeys.Range(at(6.84,24.45),at(6.84,29.24),8.06,5.41,8.65),
        CrossKeys.Range(at(3.74,32.13),at(3.74,51.93),8.36,5.21,6.90)]
    static let bays=[[2.21],[6.62,11.29],[22.49],[26.845],[34.605,39.555,44.505,49.455]]
    static let wall=[6.94,7.99,9.95,10.87,7.92]
    static func projection(_ i:Int)->Double {i==4 ? 1.95:(i==1 ? 1.62:1.39)}
    static func porchWidth(_ i:Int)->Double {i==4 ? 3.33:(i==1 ? 1.88:1.58)}
    static let porches:[[P]] = {
        var plans=[[P]]()
        for (i,row) in bays.enumerated() {
            for (j,d) in row.enumerated() {
                let s=i==4 && j%2==0 ? -1.0:1.0
                let side=d+(i==4 ? 0.96:-0.35)*s,other=side-porchWidth(i)*s
                let x=wall[i],z=x+projection(i)
                plans.append([at(x,side),at(x,other),at(z,other),at(z,side)])
            }
        }
        return plans
    }()
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        survey.buildings.removeAll{replaced.contains($0.id)}
        for id in replaced {roofs.removeValue(forKey:id)}
        for (i,r) in runs.enumerated() {
            town.buildings.append(Building(id:first+i,name:"Cromwell Avenue",points:r.plan,height:r.eave))
            roofs[first+i]=r.roof
        }
    }
    // Low lidar returns include objects on the drives and part of the
    // old garage fronts. Retain the planted strips outside the paving.
    static func onDrive(_ p:P)->Bool {
        let q=p-at(0,0),x=dot(q,u),d=dot(q,n)
        return x>7.89 && x<17.9 && d>32.1 && d<51.96
    }
    static var beds:[World.Verge] {
        var beds=[World.Verge]()
        for (x,d,r,h) in [(14.15,32.19,0.45,1.22),(11.15,39.8,0.52,0.97),
                          (11.93,39.7,0.59,1.03),(12.71,39.8,0.56,1.02),(10.32,39.73,0.43,0.51),
                          (9.62,3.8,0.42,0.71),(8.64,7.97,0.38,0.63),(11.81,10.04,0.33,0.49),
                          (13.16,25.79,0.66,1.66),(14.03,25.78,0.51,1.48),(12.48,25.78,0.48,1.28),
                          (13.83,28.76,0.51,1.08),(14.57,28.8,0.46,0.83),(15.46,28.79,0.53,1.19)] {
            let p=at(x,d)
            beds.append(World.Verge([p.x,p.y,h,r,u.x,u.y],alongScale:r))
        }
        for j in 0...8 {
            let p=at(10.2+Double(j)*0.81,51.91)
            beds.append(World.Verge([p.x,p.y,0.92+0.21*sin(Double(j)*1.32),0.46,u.x,u.y]))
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
                let hit=world.contact(v(p+normal*0.78,g+y),v(p-normal*0.16,g+y))
                if hit?.material != kind {errors.append("impact \(i) \(y) \(String(describing:hit?.material))")}
            }
            for (j,d) in bays[i].enumerated() {
                let s=i==4 && j%2==0 ? -1.0:1.0
                let x=wall[i],edge=projection(i)
                test(at(x,d+0.97*s),u,4.2,.glass)
                test(at(x+edge*0.5,d+(i==4 ? 0.96:-0.35)*s),n*s,1.03,.wood)
                if i==4 {test(at(x+edge,d-1.126*s),u,j%2==0 ? 1.15:1.55,j%2==0 ? .metal:.glass)}
                if world.clear(at(x+edge*0.51,d-0.8*s)) {errors.append("porch \(i)-\(j)")}
                for k in 0...45 {
                    let p=at(x+edge*0.5+Double(k)*0.1,d+(i==4 ? 1.51:0.31)*s)
                    if !world.clear(p) {errors.append("door approach \(i)-\(j)-\(k)")}
                }
            }
        }
        let driveBeds=beds.filter{onDrive($0.p)}
        for d in [33.095,35.73,41.065,43.0,45.63,50.965] {
            for j in 0...68 {
                let p=at(10.3+Double(j)*0.095,d)
                if !world.clear(p) || driveBeds.contains(where:{distance(p,$0.p)<$0.radius+0.32}) ||
                    world.streetLayer(p).1 != .stone {errors.append("paving \(d) \(j)")}
            }
        }
        for d in [16.1,30.74] {
            for j in 0...200 where !world.clear(at(-1+Double(j)*0.1,d)) {errors.append("lane \(d) \(j)")}
        }
        try JSONEncoder().encode(porches).write(to:URL(fileURLWithPath:"build/lea-porches.json"))
        try JSONEncoder().encode(runs.map{$0.plan}).write(to:URL(fileURLWithPath:"build/lea-plans.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/lea-roofs.json"))
        if !errors.isEmpty {print("Lea terrace failures",errors.prefix(15));preconditionFailure("Cromwell Avenue")}
        print("Verified five Cromwell ridges, nine doorways and porches, glazing, garage and 1230 walking positions")
    }
}

extension World {
    func leaTerraceGround() {
        let p=LeaTerrace.at
        func strip(_ a:Double,_ b:Double,_ x:Double,_ end:Double,_ endB:Double,_ tone:Int) {
            stoneApron(p(x,a),p(x,b),p(endB,b),p(end,a),tone)
        }
        for (i,row) in LeaTerrace.bays.enumerated() {
            let x=LeaTerrace.wall[i]
            for (j,d) in row.enumerated() {
                if i==4 {
                    let ends=[17.23,17.74,17.69,17.31,16.96]
                    let tone=[0x867c6f,0x948677,0x9e9387,0xa4846d][j]
                    let a=d-2.475,b=d+2.475
                    func edge(_ y:Double)->Double {ends[j]+(ends[j+1]-ends[j])*(y-a)/4.95}
                    if j==1 {
                        strip(a,38.98,x,ends[j],edge(38.98),tone)
                        strip(38.98,40.55,x,9.92,9.92,tone)
                        strip(40.55,b,x,edge(40.55),ends[j+1],tone)
                    } else {
                        let lo=j==0 ? 32.77:a,hi=j==3 ? 51.19:b
                        strip(lo,hi,x,edge(lo),edge(hi),tone)
                    }
                } else if i==3 {
                    for k in 0...10 {
                        let a=x+Double(k)*0.55
                        strip(d-0.17,d+0.66,a,a+0.535,a+0.535,0xb7ac98)
                    }
                } else {
                    let w=i==1 && j==1 ? 1.81:0.55
                    let end=i==2 ? 16.19:10.18+d*0.319
                    let slope=i==2 ? 0.108:0.319
                    strip(d+0.27-w,d+0.27+w,x,end+(0.27-w)*slope,end+(0.27+w)*slope,0x998e7e)
                }
            }
        }
    }
    func leaTerrace(_ b:Building,_ m:Batch) {
        let i=b.id-LeaTerrace.first,r=LeaTerrace.runs[i],h=r.eave
        let u=LeaTerrace.u,n=LeaTerrace.n,centre=(r.start+r.end)/2
        let white=0xece9df,iron=0x383435,brick=[0x985a43,0xa65a3f,0xad5941,0x9d5740,0x928678][i]
        let tile=[0x554940,0x67564a,0x63554d,0x50443e,0x645249]
        r.roof.draw(m,h,tile[1],brick)
        tileCourses(m,r.roof,tile,edge:0x493932)
        for (a,b) in edges(r.plan) {m.wall(a,b,-0.65,h,brick)}
        func elevation(_ at:P,_ dir:P,_ key:String)->Elevation {
            let f=Front(m,at,dir)
            let idx=residential.register(f,3.05,"lea/\(i)-"+key,depth:0.72)
            return Elevation(f:f,world:self,probe:idx)
        }
        func save(_ k:Int,_ kind:SurfaceKind) {leaTerraceParts.append(CornerPart(m,k,kind))}
        let e=elevation(centre+u*r.width/2,-n,"front"),f=e.f
        let rear=elevation(centre-u*r.width/2,n,"rear")
        let span=distance(r.end,r.start)
        for a in [f,rear.f] {
            a.box(0,0.087,span,0.201,h-0.166,h-0.022,white)
            a.rod(a.pos(-span/2,0.194,h-0.045),a.pos(span/2,0.194,h-0.045),0.069,iron)
            for x in [-span/2+0.106,span/2-0.106] {
                a.rod(a.pos(x,0.127,-0.3),a.pos(x,0.127,h-0.048),0.054,iron)
            }
        }
        func window(_ el:Elevation,_ x:Double,_ y:Double,_ w:Double,_ tall:Double,_ z:Double=0.081) {
            let a=el.f,lo=y-tall/2,cols=w>1.24 ? 3:(w>0.72 ? 2:1)
            el.window(x,z,w,lo,lo+tall,cols,1,white,white)
            if cols>1 {
                let t=x+(cols==2 ? -w/4:0)
                a.box(t,z+0.069,w/Double(cols),0.051,lo+tall-0.26,lo+tall-0.197,white)
            }
            leaTerraceParts.append(CornerPart(glassFrom:v(a.point(x-w/2,z+0.023),m.offset+lo),
                to:v(a.point(x+w/2,z+0.023),m.offset+lo),height:tall))
        }
        func boards(_ x:Double,_ z:Double,_ w:Double,_ low:Double,_ top:Double) {
            f.panel(x,z,w,low,top,0xe6e1d7)
            for y in stride(from:low+0.14,to:top,by:0.145) {
                f.box(x,z+0.006,w,0.017,y-0.017,y,0xbcb7ac)
            }
        }
        for (j,d) in LeaTerrace.bays[i].enumerated() {
            let wide=i==4,s=wide && j%2==0 ? -1.0:1.0
            let x=dot(LeaTerrace.at(LeaTerrace.wall[i],d)-f.origin,-n)
            let depth=LeaTerrace.projection(i),side=x+(wide ? -0.96:0.35)*s
            let w=LeaTerrace.porchWidth(i),c=side+w*s/2
            let a=x-(i==1 ? 1.17:0.97)*s,upper=i==1 ? 4.244:h-0.889
            if wide {boards(x-0.92*s,0.029,3.04,2.52,h-0.16)}
            window(e,a,upper,wide ? 1.78:(i==1 ? 1.69:1.53),1.19)
            window(e,x+(i==1 ? 1.27:1.12)*s,upper,wide ? 1.39:1.03,1.17)
            window(e,wide ? x-1.74*s:a,i==1 ? 1.72:1.55,wide ? 1.20:(i==1 ? 1.68:1.51),1.24)
            window(rear,-a,4.14,1.48,1.17)
            window(rear,-x-1.09*s,4.03,0.88,1.05)
            window(rear,-a,1.25,1.75,2.08)
            window(rear,-x-1.08*s,1.56,1.33,1.16)
            let k=m.vert.count
            f.box(c,depth/2,w,depth,-0.51,2.38,brick)
            let l=c-w/2-0.084,t=c+w/2+0.084
            if wide {
                f.box(c,depth/2,w+0.12,depth+0.18,2.38,2.57,0x44403d)
                f.box(c,depth+0.086,w+0.13,0.051,2.38,2.46,white)
            } else {
                for q in [c-w/2,c+w/2] {
                    m.tri(f.pos(q,0,2.36),f.pos(q,depth,2.36),f.pos(q,0,2.989),brick)
                    f.rod(f.pos(q,0,3.01),f.pos(q,depth+0.13,2.38),0.066,white)
                }
                m.quad(f.pos(l,depth+0.124,2.38),f.pos(t,depth+0.124,2.38),
                       f.pos(t,0,3.019),f.pos(l,0,3.019),tile[0])
                for a in 0...8 {
                    let z=Double(a)*(depth+0.124)/8,y=3.032-Double(a)*0.08
                    f.rod(f.pos(l,z,y),f.pos(t,z,y),0.026,tile[a%tile.count])
                }
                f.box(c,depth+0.1,w+0.16,0.105,2.29,2.38,white)
                f.rod(f.pos(l,depth+0.16,2.35),f.pos(t,depth+0.16,2.35),0.048,iron)
                f.rod(f.pos(l+0.11,depth+0.09,-0.15),f.pos(l+0.11,depth+0.09,2.36),0.045,white)
            }
            save(k,.stone)
            let door=Front(m,f.point(side,depth/2),u*s)
            let leaf=Elevation(f:door,world:self,probe:e.probe)
            let start=m.vert.count
            let colour=wide ? white:[0x283d35,0x263e34,white,0x6a3933,0xede6d9][i+j]
            leaf.door(0,0.064,0.89,2.16,colour)
            for t in [-0.49,0.49] {door.box(t,0.106,0.088,0.109,-0.05,2.23,white)}
            door.box(0,0.11,1.08,0.113,2.15,2.24,white)
            door.panel(0,0.119,0.47,1.29,1.98,0x39464b)
            door.box(0,0.127,0.035,0.04,1.29,1.98,colour)
            door.box(0,0.127,0.47,0.04,1.61,1.66,colour)
            door.box(0,0.246,1.133,0.502,-0.34,0.102,0x8c7661)
            save(start,.wood)
            let meter=wide ? x-0.418*s:c+0.32
            f.box(meter,depth+0.061,0.42,0.134,0.36,1.021,0xd7d3c7)
            f.box(meter,depth+0.135,0.352,0.029,0.404,0.972,0xe7e2d6)
            f.rod(f.pos(meter,depth+0.07,-0.19),f.pos(meter,depth+0.07,0.39),0.033,0x756861)
            if wide {
                window(e,meter,1.768,0.461,0.59,depth+0.058)
                let bay=x+1.126*s
                if j==0 || j==2 {
                    let start=m.vert.count
                    f.box(bay,depth+0.07,2.248,0.143,-0.39,2.227,0x35312e)
                    for a in 0...12 {
                        let y=Double(a)*0.19-0.314
                        f.box(bay,depth+0.155,2.132,0.068,y,y+0.179,j==0 ? 0x7faba2:0xe4e1d6)
                    }
                    f.box(bay,depth+0.218,0.181,0.048,1.024,1.083,iron)
                    save(start,.metal)
                } else {
                    if j==3 {boards(bay,depth+0.032,2.127,0.12,2.258)}
                    window(e,bay,1.55,1.801,1.12,depth+0.078)
                }
            } else if i==1 && j==1 {
                f.rod(f.pos(0.23+x,0.08,3.04),f.pos(0.23+x,0.43,3.39),0.032,iron)
                f.circle(x+0.23,0.445,3.47,0.236,0x515459)
                f.circle(x+0.23,0.45,3.47,0.211,0x616567)
                f.rod(f.pos(x+0.23,0.48,3.39),f.pos(x+0.36,0.68,3.31),0.029,iron)
            }
        }
    }
}
