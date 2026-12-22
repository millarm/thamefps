import Foundation
import simd

/// Each frontage uses the local bearing of its OpenMap Local outline.
/// Looking from the street, x runs left and d increases into the plot.
enum Mercian {
    static let first=9500001500
    static let u=normalize(P(-0.86377479,0.50387807)),n=P(-u.y,u.x)
    static let westU=normalize(P(-0.86772318,0.49704777)),southU=normalize(P(0.86621021,-0.49967976))
    static func at(_ x:Double,_ d:Double)->P {P(-1011.21075746,-281.35220449)+u*x+n*d}
    static func west(_ x:Double,_ d:Double)->P {P(-1025.52089596,-273.08628391)+westU*x+P(-westU.y,westU.x)*d}
    static func south(_ x:Double,_ d:Double)->P {P(-1090.73505683,-220.37405157)+southU*x+P(-southU.y,southU.x)*d}
    static let runs=[
        CrossKeys.Range(at(0.26,4.61),at(5.36,4.61),7.92,6.48,9.99),
        CrossKeys.Range(at(7.92,0.16),at(7.92,9.48),5.12,6.84,10.44),
        CrossKeys.Range(west(0.10,4.50),west(6.54,4.50),8.10,5.54,8.14),
        CrossKeys.Range(south(4.74,4.49),south(10.91,4.49),8.28,5.43,8.12),
        CrossKeys.Range(at(10.51,16.55),at(16.48,16.55),6.14,2.78,4.55),
        CrossKeys.Range(at(-5.67,16.05),at(0.09,16.05),6.69,2.56,4.74),
        CrossKeys.Range(south(11.2,12.37),south(16.96,12.37),6.16,2.39,4.07),
        CrossKeys.Range(south(1.32,6.595),south(4.74,6.595),5.01,2.58,4.64)]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        survey.buildings.removeAll{$0.id==9000000067}
        roofs.removeValue(forKey:9000000067)
        for (i,r) in runs.enumerated() {
            town.buildings.append(Building(id:first+i,name:"Mercian Road",points:r.plan,height:r.eave))
            roofs[first+i]=r.roof
        }
    }
    static var beds:[World.Verge] {
        var beds=[World.Verge]()
        for (p,t) in [(at,u),(west,westU),(south,southU)] {
            let start=t==u ? 0.41:(t==westU ? 2.96:9.62)
            for j in 0...4 {
                let x=Double(j)*0.34,a=p(start+x,t==u ? -0.51:-0.36)
                beds.append(World.Verge([a.x,a.y,0.73+0.29*cos(4*x),0.36,t.x,t.y],alongScale:0.31))
            }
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
            switch i {
            case 0:
                test(at(1.54,0.65),-n,4.42,.glass)
                test(at(4.45,0.65),-n,1.1,.wood)
            case 1:
                test(at(7.92,0.16),-n,7.56,.glass)
                test(at(6.57,0.16),-n,1.1,.wood)
            case 2: test(west(4.39,0.45),P(westU.y,-westU.x),4.3,.glass)
            case 3: test(south(6.69,0.35),P(southU.y,-southU.x),4.3,.glass)
            default:
                let normal=i<6 ? -n:P(southU.y,-southU.x)
                test(peak+normal*r.width/2+(i==7 ? 0:1.45)*normalize(r.end-r.start),normal,1.14,.metal)
            }
        }
        for (a,b) in [(at(-2.7,-5),at(-2.7,12)),(at(11.9,-4),at(11.9,12.9)),
                      (south(3,-3),south(3,3.5)),(south(12.7,-3),south(12.7,8.8))] {
            for j in 0...170 where !world.clear(a+(b-a)*Double(j)/170) {errors.append("drive \(a) \(j)")}
        }
        try JSONEncoder().encode(runs.map{$0.plan}).write(to:URL(fileURLWithPath:"build/mercian-plans.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/mercian-roofs.json"))
        if !errors.isEmpty {print("Mercian failures",errors.prefix(15));preconditionFailure("Mercian")}
        print("Verified Mercian Road ridges, glazing, doors, four garages and 684 driveway positions")
    }
}

extension World {
    func mercianGround() {
        let p=Mercian.at,q=Mercian.south
        // Follow the sloping kerb on each side, including the flare at
        // the end of the service road between the two north plots.
        func path(_ point:(Double,Double)->P,_ x:Double,_ y:Double,_ a:Double,_ b:Double,_ end:Double,_ tint:Int=0x938b80) {
            stoneApron(point(x,a),point(x,end),point(y,end),point(y,b),tint)
        }
        path(p,10.69,16.38,5.61,5.61,13.48)
        path(p,13.38,16.38,-2.31,-1.69,5.61)
        path(p,-4.32,-0.08,-10.65,-8.57,12.71)
        path(q,11.25,16.8,-3.82,-3.71,9.29)
        path(q,1.34,4.74,-3.05,-3.39,4.09)
        path(q,8.15,9.27,-3.67,-3.76,0.35,0xb7aa93)
        path(Mercian.west,1.73,2.75,-1.22,-0.98,0.45,0xb7aa93)
        path(p,3.8,5.13,-6.67,-6.02,0.65,0xb5a58e)
        path(p,5.95,7.21,-5.62,-5.0,0.16,0xb5a58e)
        let a=p(5.5,-4.8),b=p(5.5,-0.4)
        barrier(a,b,0.117)
        parkMesh((a+b)/2,Mercian.n) {f in
            f.box(0,0,4.4,0.225,-0.41,0.35,0xad5941)
            for j in -20...20 {f.box(Double(j)*0.107,0,0.103,0.24,0.35,0.44,0x985a43)}
        }
    }
    func mercian(_ b:Building,_ m:Batch) {
        let i=b.id-Mercian.first,r=Mercian.runs[i],h=r.eave
        let u=i==2 ? Mercian.westU:(i==3 || i>=6 ? Mercian.southU:Mercian.u)
        let n=P(-u.y,u.x),centre=(r.start+r.end)/2
        let width=i==1 ? r.width:distance(r.start,r.end),depth=i==1 ? distance(r.start,r.end):r.width
        let white=0xeeeae0,iron=0x302f2e,wood=white,brick=[0xad5941,0xb36343,0xa65a3f,0xb36343][i%4]
        let tile=i==2 ? [0x99533d,0x984f35,0xa76043,0x915038]:[0x50494a,0x584f4e,0x615353,0x534c49]
        r.roof.draw(m,h,tile[1],brick)
        tileCourses(m,r.roof,tile,edge:0x493932)
        for (a,b) in edges(r.plan) {m.wall(a,b,-0.65,h,brick)}
        func elevation(_ at:P,_ dir:P,_ key:String)->Elevation {
            let f=Front(m,at,dir)
            let idx=residential.register(f,h>3.6 ? 3.03:1.55,"mercian/\(i)-"+key,depth:0.72)
            return Elevation(f:f,world:self,probe:idx)
        }
        func save(_ k:Int,_ kind:SurfaceKind) {mercianParts.append(CornerPart(m,k,kind))}
        func window(_ e:Elevation,_ x:Double,_ y:Double,_ w:Double,_ tall:Double,_ tint:Int,_ z:Double=0.063) {
            let f=e.f,lo=y-tall/2
            e.window(x,z,w,lo,lo+tall,2,1,tint,tint)
            f.box(x,z+0.048,w+0.16,0.195,lo-0.125,lo-0.055,0x815341)
            mercianParts.append(CornerPart(glassFrom:v(f.point(x-w/2,z+0.023),m.offset+lo),
                to:v(f.point(x+w/2,z+0.023),m.offset+lo),height:tall))
        }
        func gutter(_ f:Front,_ width:Double,_ y:Double) {
            f.box(0,0.061,width,0.159,y-0.159,y-0.056,white)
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
            f.rod(a,b,0.061,tile[1])
        }
        let front=centre-n*depth/2
        if i>=4 {
            let f=Front(m,front,-u)
            gutter(f,width,h)
            for x in (i==7 ? [0.0]:[-width/4,width/4]) {
                let k=m.vert.count
                f.box(x,0.043,2.52,0.12,-0.41,2.19,iron)
                for j in -9...9 {
                    f.box(x+Double(j)*0.129,0.116,0.122,0.043,-0.27,2.09,0x353236)
                }
                f.box(x,0.159,0.213,0.05,0.89,0.95,0xbab9ad)
                save(k,.metal)
            }
            return
        }
        let e=elevation(front,-u,"front"),f=e.f
        let rear=elevation(centre+n*depth/2,u,"rear")
        let sign=i==1 || i==2 ? 1.0:-1.0
        let side=elevation(centre+u*sign*width/2,-n*sign,"side")
        if i != 1 {gutter(f,width,h);gutter(rear.f,width,h)}
        else {gutter(side.f,depth,h)}
        window(side,0.74,4.14,0.74,1.02,white)
        if i==2 {
            let flank=Front(m,centre-u*width/2,n)
            flank.box(0.39,0.043,0.83,0.12,3.54,4.76,white)
            flank.panel(0.39,0.107,0.68,3.61,4.69,0x44484a)
            flank.box(0.39,0.13,0.052,0.061,3.61,4.69,white)
            mercianParts.append(CornerPart(glassFrom:v(flank.point(0.05,0.11),m.offset+3.61),
                to:v(flank.point(0.73,0.11),m.offset+3.61),height:1.08))
        }
        for x in [-1.29,1.29] {
            window(rear,x,4.18,1.22,1.21,white)
            window(rear,x,x<0 ? 1.24:1.55,1.77,x<0 ? 2.04:1.35,white)
        }
        func entry(_ x:Double,_ gable:Bool,_ span:Double,_ shift:Double) {
            let k=m.vert.count
            e.door(x,0.067,0.942,2.19,0x28272a)
            f.box(x,0.14,0.31,0.049,0.91,0.969,0xbba372)
            for t in [-0.46,0.46] {f.box(x+t,0.097,0.063,0.081,-0.09,2.24,white)}
            for j in 0...2 {
                let top=0.095-Double(j)*0.112
                f.box(x,0.223+Double(j)*0.301,1.19,0.32,-0.52,top,0xb9a892)
            }
            let a=x+shift
            f.box(a,0.62,span,0.106,2.27,2.38,white)
            if gable {
                hood(f,a,0.93,2.39,span/2,0.921,1.03)
                f.rod(f.pos(a,0.76,2.32),f.pos(a,0.76,3.24),0.05,white)
            } else {
                let l=a-span/2,r=a+span/2
                m.quad(f.pos(l,0.87,2.39),f.pos(r,0.87,2.39),f.pos(r,0,3.21),f.pos(l,0,3.21),tile[0])
                for j in 0...7 {
                    let z=Double(j)*0.122,y=3.22-z*0.94
                    f.rod(f.pos(l,z,y),f.pos(r,z,y),0.024,tile[j%tile.count])
                }
                f.box(a,0.85,span,0.09,2.26,2.39,white)
            }
            for s in [-1.0,1.0] {
                let t=a+s*(span/2-0.18)
                f.rod(f.pos(t,0.13,1.71),f.pos(t,0.68,2.29),0.054,white)
                if i<2 {f.box(t,0.65,0.089,0.092,-0.27,2.3,white)}
            }
            save(k,.wood)
        }
        if i==0 {
            for x in [-1.5,1.27] {window(e,x,4.42,1.23,1.27,white)}
            window(e,1.27,1.54,1.24,1.61,white)
            entry(-1.64,false,1.66,0)
            let k=m.vert.count
            f.box(0,-0.858,1.53,1.922,5.91,8.06,tile[1])
            m.tri(f.pos(-0.77,0.109,8.05),f.pos(0.77,0.109,8.05),f.pos(0,0.109,8.95),tile[0])
            hood(f,0,0.28,8.06,0.96,1.09,3.25)
            save(k,.stone)
            window(e,0,7.42,1.23,1.17,white,0.177)
        } else if i==1 {
            for x in [-1.06,1.35] {window(e,x,4.53,1.12,1.19,white)}
            window(e,-1.06,1.88,1.13,1.52,white)
            entry(1.35,true,1.79,0)
            let k=m.vert.count
            for j in 0...31 {
                let y=h-0.62+Double(j)*0.135
                let half=min(width/2,(r.peak-y)*width/(2*(r.peak-h)))
                f.box(0,0.027,half*2,0.052,y,y+0.129,tile[j%tile.count])
            }
            for s in [-1.0,1.0] {
                f.rod(f.pos(0,0.115,r.peak),f.pos(2.61*s,0.115,h-0.09),0.099,white)
            }
            save(k,.stone)
            window(e,0,7.56,1.15,1.13,white,0.104)
        } else {
            // The two detached houses have handed bays and different tile colours.
            let s=i==2 ? -1.0:1.0,x=1.57*s
            let k=m.vert.count
            f.box(x,0.161,3.12,0.34,-0.58,h,brick)
            m.tri(f.pos(x-1.56,0.331,h),f.pos(x+1.56,0.331,h),f.pos(x,0.331,h+1.78),brick)
            hood(f,x,0.495,h,1.74,1.93,3.61)
            f.box(x,0.59,2.12,0.63,-0.53,0.82,brick)
            f.box(x,0.62,2.19,0.72,2.23,2.39,white)
            f.box(x,0.64,2.29,0.77,2.39,2.51,tile[1])
            for t in [-1.0,1.0] {
                f.box(x+t,0.612,0.085,0.58,0.81,2.31,white)
                f.box(x+t*1.044,0.608,0.018,0.439,0.91,2.18,0x434546)
            }
            save(k,.stone)
            for t in [-0.47,0.47] {window(e,x+t,4.3,0.565,1.19,white,0.397)}
            for t in [-0.676,0,0.676] {window(e,x+t,1.53,0.668,1.45,white,0.919)}
            window(e,-0.92*s,4.18,0.592,1.12,white)
            window(e,-2.61*s,1.83,0.52,0.48,white)
            entry(-1.04*s,false,2.95,-0.58*s)
        }
    }
}
