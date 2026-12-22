import Foundation
import simd

/// Michaelis Road, OS OpenMap Local SP C102ADA4-1389-4944-98C3-4B18F736E000.
/// x climbs the slope towards the footpath. d faces the common lawn.
enum Michaelis {
    static let first=9500001200
    static let origin=P(-557.5544565,-288.663862),u=normalize(P(0.83532749,-0.54975266)),n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+u*x+n*d}
    static let ranges=[
        CrossKeys.Range(at(2.17,0),at(2.17,7.11),4.34,7.42,9.34),
        CrossKeys.Range(at(4.34,3.31),at(7.23,3.31),6.62,5.48,8.82),
        CrossKeys.Range(at(7.23,3.31),at(15.05,3.31),6.62,5.67,9.01),
        CrossKeys.Range(at(15.05,3.31),at(17.94,3.31),6.62,5.88,9.22),
        CrossKeys.Range(at(20.11,0),at(20.11,7.11),4.34,7.28,9.20)]
    static let doors=[5.76,12.95,16.52]
    static let centres=[2.17,5.76,10.05,16.52,20.11]
    static let steps=[0.13,-0.15,0.06,0.24,-0.04]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        // The newer lawn view and EA raster show low planting here.
        // Remove the inferred 4 m tree, including its trunk collision.
        for j in survey.trees.indices.reversed() {
            let t=survey.trees[j]
            if distance(P(t.x,t.y),at(-0.76,20.92))<0.08 {
                survey.trees.remove(at:j)
                survey.radii.remove(at:j)
                survey.crowns.remove(at:j)
            }
        }
        for (i,r) in ranges.enumerated() {
            town.buildings.append(Building(id:first+i,name:"Michaelis Road",points:r.plan,height:r.eave))
            roofs[first+i]=r.roof
        }
    }
    static var beds:[World.Verge] {
        var result=[World.Verge]()
        for j in 0...44 {
            let x=0.28+Double(j)*0.49
            if doors.contains(where:{abs($0-x)<1.02}) {continue}
            let p=at(x,x<4.34 || x>17.94 ? 7.59:7.13)
            result.append(World.Verge([p.x,p.y,0.58+0.07*sin(5*x),0.38,u.x,u.y],alongScale:0.34))
        }
        for j in 0...10 {
            let p=at(22.84,0.45+Double(j)*0.62)
            result.append(World.Verge([p.x,p.y,0.83,0.47,n.x,n.y],alongScale:0.4))
        }
        for j in 0...13 {
            let x=4.4+Double(j)*0.63
            let pos=at(x,12.37-0.045*x)
            let h=[0.72,0.89,0.56,0.43,0.61,1.04,0.56][j%7]
            result.append(World.Verge([pos.x,pos.y,h,0.52,u.x,u.y],alongScale:0.47))
        }
        let low=at(-0.76,20.92)
        result.append(World.Verge([low.x,low.y,0.54,0.77,u.x,u.y],alongScale:0.74))
        return result
    }
    static func check(_ world:World)throws {
        var triangles=[[[V]]](),errors=[String]()
        for (i,r) in ranges.enumerated() {
            let g=world.survey.height(r.plan.reduce(.zero,+)/4)
            let roof=world.roofs[first+i]!,points=roof.positions(roof.base,roof.base+g)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{j in (j...j+2).map{points[roof.faces[$0]]}})
            let peak=r.start+(r.end-r.start)*0.61
            let hit=world.contact(v(peak,g+15),v(peak,g+2))
            if abs((hit?.point.y ?? -100)-g-r.peak)>0.18 {errors.append("peak \(i)")}
            let d=i==0 || i==4 ? 7.11:6.62
            func test(_ x:Double,_ y:Double,_ kind:SurfaceKind) {
                let h=g+y+steps[i]
                let hit=world.contact(v(at(x,d+1.4),h),v(at(x,d-0.31),h))
                if hit?.material != kind {errors.append("bay \(x) \(y) \(String(describing:hit?.material))")}
            }
            test(centres[i],4.24,.glass)
            if i==0 || i==4 {test(centres[i],6.92,.glass)}
            if i%2==0 {for side in [-0.51,0.51] {test(centres[i]+side,1.42,.glass)}}
            if (1...3).contains(i) {
                let x=doors[i-1]
                test(x,1.04,.wood)
                if world.clear(at(x,6.51)) {errors.append("threshold \(i)")}
                for k in 0...22 where !world.clear(at(x,7.1+Double(k)*0.1)) {errors.append("entry \(i) \(k)")}
            }
        }
        for j in 0...236 where !world.clear(at(Double(j)*0.1,8.64)) {errors.append("path \(j)")}
        try JSONEncoder().encode(ranges.map{$0.plan}).write(to:URL(fileURLWithPath:"build/michaelis-plans.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/michaelis-roofs.json"))
        if !errors.isEmpty {print("Michaelis failures",errors.prefix(15));preconditionFailure("Michaelis")}
        print("Verified Michaelis Road ridges, 13 windows, 3 doors and 306 approach positions")
    }
}

extension World {
    func michaelisPath() {
        let p=Michaelis.at
        stoneApron(p(-0.29,8),p(-0.29,9.25),p(24.23,9.25),p(24.23,8),0xb29975)
        for x in Michaelis.doors {
            stoneApron(p(x-0.73,6.62),p(x-0.73,8),p(x+0.73,8),p(x+0.73,6.62),0xb29975)
        }
    }
    func michaelis(_ b:Building,_ m:Batch) {
        let i=b.id-Michaelis.first,r=Michaelis.ranges[i],p=Michaelis.at,u=Michaelis.u
        let white=0xeee9df,iron=0x303036,brick=0xad5941,buff=0xd6bb90
        let tiles=[0x75463a,0x70423a,0x795044,0x68423a,0x815246]
        let end=i==0 || i==4,d=end ? 7.11:6.62,h=r.eave,step=Michaelis.steps[i]
        let width=end ? 4.34:distance(r.start,r.end),x=Michaelis.centres[i]
        r.roof.draw(m,h,tiles[0],brick)
        tileCourses(m,r.roof,tiles)
        for (a,b) in edges(b.points) {m.wall(a,b,-0.74,h,brick)}
        func elevation(_ f:Front,_ name:String)->Elevation {
            let idx=residential.register(f,3.9,"michaelis/\(i)-"+name,depth:0.75)
            return Elevation(f:f,world:self,probe:idx)
        }
        func sash(_ e:Elevation,_ a:Double,_ y:Double,_ w:Double,_ tall:Double,_ z:Double=0.066) {
            let f=e.f,lo=y-tall/2+step,hi=lo+tall
            e.window(a,z,w,lo,hi,2,2,white)
            f.box(a,z+0.023,w+0.19,0.18,lo-0.121,lo-0.039,buff)
            for k in -6...6 {
                let dx=(w+0.14)/13
                f.box(a+Double(k)*dx,z-0.04,dx-0.006,0.066,hi+0.037,hi+0.218,0x964f3a)
            }
            michaelisParts.append(CornerPart(glassFrom:v(f.point(a-w/2,z+0.024),m.offset+lo),
                to:v(f.point(a+w/2,z+0.024),m.offset+lo),height:tall))
        }
        for rear in [false,true] {
            let f=Front(m,p(x,rear ? 0:d),rear ? -u:u)
            let e=elevation(f,rear ? "rear":"front")
            let centre=i==2 ? (rear ? -1.09:1.09):0.0
            f.box(centre,0.013,width,0.061,step+2.55,step+2.74,buff)
            if end {
                for s in [-1.0,1.0] {
                    f.rod(f.pos(s*2.23,0.093,h-0.11),f.pos(0,0.093,r.peak),0.088,white)
                    f.box(s*2.04,0.08,0.31,0.16,h-0.22,h+0.015,white)
                }
                sash(e,0,6.92,0.66,1.08)
            } else {
                f.box(centre,0.077,width,0.17,h-0.168,h-0.052,white)
                f.rod(f.pos(centre-width/2,0.16,h-0.04),f.pos(centre+width/2,0.16,h-0.04),0.068,iron)
            }
            let pipe=centre+(i<2 ? -1.0:1.0)*(width/2-0.083)
            f.rod(f.pos(pipe,0.104,-0.32),f.pos(pipe,0.104,h-0.09),0.047,iron)
            sash(e,0,4.24,end ? 1.08:(i==2 ? 1.54:0.77),end ? 1.19:1.05)
            if i%2==0 {
                for s in [-0.51,0.51] {sash(e,s,1.42,0.76,1.43)}
            }
            if end {continue}
            let a=i==2 ? (rear ? -2.90:2.90):0.0
            if i==2 {sash(e,a,4.24,0.78,1.05)}
            if rear {sash(e,a,1.42,1.03,1.37);continue}
            let start=m.vert.count
            e.door(a,0.091,0.94,2.14+step,i==3 ? 0x273b37:0x39485c)
            f.box(a,0.205,1.27,0.43,step-0.22,step+0.042,0x998e7e)
            f.box(a,0.42,1.61,0.88,step+2.25,step+2.38,white)
            f.box(a,0.42,1.69,0.94,step+2.38,step+2.434,0x4c4946)
            for s in [-0.61,0.61] {
                f.box(a+s,0.15,0.108,0.21,step+1.72,step+2.27,white)
                f.rod(f.pos(a+s,0.18,step+1.77),f.pos(a+s,0.69,step+2.26),0.062,white)
                f.box(a+s*1.35,0.113,0.136,0.19,step+1.59,step+1.82,iron)
                f.panel(a+s*1.35,0.217,0.091,step+1.63,step+1.775,0xffe6af)
            }
            michaelisParts.append(CornerPart(m,start,.wood))
        }
        if i==2 {
            let f=Front(m,p(x,5.87),u),e=elevation(f,"dormer")
            let start=m.vert.count
            f.box(0,-0.864,1.278,1.73,6.31,7.88,0xaaa69e)
            f.box(0,-0.84,1.47,1.94,7.88,7.985,white)
            f.box(0,-0.84,1.53,2,7.985,8.05,0x4a4642)
            michaelisParts.append(CornerPart(m,start,.metal))
            sash(e,0,7.19,1.018,1.01)
            let stack=m.vert.count
            for a in [-2.64,4.87] {e.chimney(a,-2.56,8.18,10.03,2)}
            michaelisParts.append(CornerPart(m,stack,.stone))
        }
        if end {
            let f=Front(m,p(i==0 ? 0:22.28,3.555),i==0 ? Michaelis.n:-Michaelis.n)
            f.box(0,0.015,d,0.063,step+2.55,step+2.74,buff)
            f.box(0,0.09,d,0.196,h-0.18,h-0.048,white)
            f.rod(f.pos(-d/2,0.18,h-0.04),f.pos(d/2,0.18,h-0.04),0.068,iron)
            if i==4 {
                let e=elevation(f,"bay"),start=m.vert.count
                f.box(0,0.244,3.24,0.50,-0.47,2.24,brick)
                f.box(0,0.307,3.49,0.655,2.21,2.31,white)
                m.quad(f.pos(-1.75,0.66,2.31),f.pos(1.75,0.66,2.31),f.pos(1.13,0,3.06),f.pos(-1.13,0,3.06),tiles[1])
                for s in [-1.0,1.0] {m.tri(f.pos(1.75*s,0,2.31),f.pos(1.75*s,0.66,2.31),f.pos(1.13*s,0,3.06),tiles[2])}
                michaelisParts.append(CornerPart(m,start,.stone))
                for a in [-1.02,0,1.02] {sash(e,a,1.46,0.91,1.36,0.55)}
            }
        }
    }
}
