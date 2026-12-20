import Foundation
import simd

/// OSM 6763792194, capacity 16. The eastern pavement has a row of
/// transverse hoops, with the three silver ones on a common base.
enum CycleParking {
    // Register the middle dark hoop to the mapped node. The close group
    // uses the photo fit in check_cycles.py. Other gaps are inferred.
    static let stations=[-0.1,1.94,4.0,5.25,6.52,8.05,8.8,9.55]
    static let pole=Hall.point(3.66,11.56), bin=Hall.point(3.135,11.72)
    static let slots=[(1,0x864533,false),(2,0xe7dcb9,true),(3,0x304c64,false),(4,0x26524e,true)]
    static func stand(_ i:Int)->P {Hall.point(i<5 ? 5.85:6.05,stations[i])}
    static func bike(_ i:Int)->P {stand(i)+Hall.across*0.25+Hall.along*0.177}

    static func check(_ world:World) {
        precondition(distance(stand(2),P(4.96,-3.33))<0.015)
        for i in 0..<8 {
            let p=stand(i),y=world.survey.height(p)+world.streetRise(p)
            precondition(!world.clear(p) && world.footing(p) == .stone)
            let top=world.contact(v(p,y+1.25),v(p,y+0.38))!
            precondition(top.material == .metal && abs(top.point.y-y-(i<5 ? 0.795:0.718))<0.004)
            precondition(world.unobstructed(v(p-Hall.along*0.087,y+0.44),v(p+Hall.along*0.087,y+0.44)))
            for d in [-0.414,0.414] {
                let post=p+Hall.across*d
                let hit=world.contact(v(post-Hall.along*0.12,y+0.37),v(post,y+0.37))!
                precondition(hit.material == .metal && abs(length(hit.point-v(post,y+0.37))-0.023)<0.002)
            }
        }
        for (i,_,_) in slots {
            let c=bike(i)
            for x in [-0.515,0.515] {
                let axle=c+Hall.across*x
                let y=world.survey.height(axle)+world.streetRise(axle)
                precondition(!world.clear(axle) && world.footing(axle) == .stone)
                let hit=world.contact(v(axle-Hall.along*0.11,y+0.345),v(axle+Hall.along*0.11,y+0.345))
                precondition(hit?.material == .metal)
                let q=axle+Hall.across*(x<0 ? -0.342:0.342)
                precondition(world.contact(v(q-Hall.along*0.09,y+0.345),v(q+Hall.along*0.09,y+0.345))?.material == .metal)
            }
        }
        for p in [bin,pole] {precondition(!world.clear(p))}
        let floor=world.survey.height(pole)+world.streetRise(pole)
        for h in [1.32,2.54] {
            let hit=world.contact(v(pole+Hall.along*0.49,floor+h),v(pole-Hall.along*0.2,floor+h))
            precondition(hit?.material == .metal)
        }
        let base=world.survey.height(bin)+world.streetRise(bin)
        precondition(world.contact(v(bin,base+1.6),v(bin,base+0.3))?.material == .metal)
        for j in -5...100 {precondition(world.clear(Hall.point(7.46,Double(j)*0.1)))}
        print("Validated Town Hall cycle parking, eight open stands, wheel hubs, tyres and passing clearance")
    }
}

/// Keep triangle tests local to the individual rack, bike or railing.
struct CyclePart {
    let low, high:V
    let faces:[(V,V,V)]
    init(_ batch:Batch,_ start:Int) {
        var lower=V(repeating:Double.infinity),upper = -lower
        var mesh=[(V,V,V)]()
        for i in stride(from:start,to:batch.vert.count,by:3) {
            let a=V(batch.vert[i].pos), b=V(batch.vert[i+1].pos), c=V(batch.vert[i+2].pos)
            lower=simd_min(lower,simd_min(a,simd_min(b,c)))
            upper=simd_max(upper,simd_max(a,simd_max(b,c)))
            mesh.append((a,b,c))
        }
        low=lower;high=upper;faces=mesh
    }
    func intersects(_ a:V,_ b:V)->Bool {
        a.y<=high.y && b.y>=low.y && a.x<=high.x && b.x>=low.x && a.z<=high.z && b.z>=low.z
    }
}

extension World {
    func cycleParking() {
        let steel=0xa9afb6, dark=0x303636, u=Hall.across
        func floor(_ p:P)->Double {survey.height(p)+streetRise(p)}
        func part(_ p:P,_ dir:P,_ draw:(Front)->Void) {
            let m=tile(p), start=m.vert.count
            m.offset=floor(p)
            draw(Front(m,p,dir))
            let item=CyclePart(m,start)
            cycleParts.append(item)
            cycleCeiling=max(cycleCeiling,item.high.y)
            m.offset=0
        }
        for i in 0..<8 {
            let p=CycleParking.stand(i)
            barrier(p-u*0.414,p+u*0.414,0.025)
            part(p,u) {f in
                let ink=i>=5 ? steel:dark
                let height=i<5 ? 0.772:0.695
                f.rod(f.pos(-0.299,0,height),f.pos(0.299,0,height),0.023,ink,10)
                for s in [-1.0,1.0] {
                    let x=0.414*s
                    let bottom=floor(f.point(x,0))-f.m.offset
                    f.rod(f.pos(x,0,bottom-0.014),f.pos(x,0,height-0.115),0.023,ink,10)
                    f.rod(f.pos(x,0,bottom),f.pos(x,0,bottom+0.021),0.051,ink,10)
                    func elbow(_ j:Int)->V {
                        let t=Double(j)*Double.pi/16
                        return f.pos(s*(0.299+0.115*cos(t)),0,height-0.115+0.115*sin(t))
                    }
                    for j in 0..<8 {f.rod(elbow(j),elbow(j+1),0.0234,ink,10)}
                }
            }
        }
        for side in [-0.414,0.414] {
            let p=CycleParking.stand(6)+u*side
            part(p,Hall.along) {f in
                for j in 0..<10 {
                    let x=Double(j)*0.16-0.72
                    let y=floor(f.point(x,0))-f.m.offset
                    f.box(x,0,0.162,0.066,y-0.007,y+0.028,0x888d90)
                }
            }
        }
        // Low back rails and two notices visible in the design code, figure 37.
        for z in [0.09,2.77,5.45,8.13] {
            let c=Hall.point(5.225,z)
            part(c,-Hall.along) {f in
                for x in [-1.32,1.32] {f.box(x,0,0.036,0.041,-0.05,1.105,0x4c5153)}
                for h in [0.26,1.08] {f.box(0,0,2.64,0.034,h,h+0.03,0x63696a)}
                for j in -10...10 {
                    f.box(Double(j)*0.121,0,0.012,0.014,0.282,1.085,0x67696b)
                }
                if z==2.77 || z==8.13 {
                    f.box(0,0.031,0.25,0.017,0.74,1.072,0xece9db)
                    f.panel(0,0.041,0.238,1.012,1.063,0x3e5582)
                    for i in 0..<6 {
                        let h=0.805+Double(i)*0.03
                        f.panel(0,0.043,i%3==0 ? 0.145:0.19,h,h+0.008,0x4d5053)
                    }
                }
            }
        }
        barrier(Hall.point(5.225,-1.23),Hall.point(5.225,9.45),0.025)
        annexFurniture()
        for (i,paint,stepThrough) in CycleParking.slots {
            let p=CycleParking.bike(i)
            barrier(p-u*0.838,p+u*0.838,0.06)
            barrier(p-u*0.38-Hall.along*0.245,p-u*0.38+Hall.along*0.245,0.024)
            let a=floor(p-u*0.515),b=floor(p+u*0.515)
            part(p,u) {f in
                f.m.offset=(a+b)/2
                f.bicycle((b-a)/1.03,paint,stepThrough)
            }
        }
    }

    private func annexFurniture() {
        let pole=CycleParking.pole, bin=CycleParking.bin
        barrier(pole,pole,0.042)
        parkMesh(pole,Hall.across,material:.metal) {f in
            f.m.offset+=streetRise(pole)
            let zinc=0x9ca5a5,white=0xf5f2e7
            f.rod(f.pos(0,0,-0.05),f.pos(0,0,2.86),0.038,zinc,12)
            f.circle(0,0.06,2.54,0.312,white)
            f.circle(0,0.067,2.54,0.296,0x18449a)
            f.panel(0.056,0.075,0.364,2.498,2.582,white)
            f.m.tri(f.pos(-0.253,0.075,2.54),f.pos(-0.059,0.075,2.698),f.pos(-0.059,0.075,2.382),white)
            let back=Front(f.m,pole,-f.u)
            back.circle(0,-0.042,2.54,0.312,0x85898a)
            for h in [2.387,2.663] {f.box(0,0.025,0.48,0.031,h,h+0.028,zinc)}
            f.box(0,0.057,0.565,0.035,2.023,2.208,0x292c2d)
            f.panel(0,0.078,0.543,2.034,2.197,white)
            f.sign("One way",0.48,0.102,0.082,2.115,0x1e2224)
        }
        barrier(bin,bin,0.414)
        parkMesh(bin,Hall.across,material:.metal) {f in
            f.m.offset+=streetRise(bin)
            // Elliptical tapered body and sloped lid at the rear corner.
            func rim(_ j:Int,_ r:Double,_ h:Double,_ tilt:Double)->V {
                let t=Double(j)*Double.pi/16
                return f.pos(0.443*r*cos(t),0.396*r*sin(t),h-tilt*r*sin(t))
            }
            for j in 0..<32 {
                for (a,b,y,h,dy,dh,c) in [(0.8,0.82,-0.03,0.074,0.0,0.0,0x1e2927),
                    (0.82,1,0.074,0.772,0,0.214,0x22463b),(1.035,1.025,0.765,0.843,0.214,0.214,0x387761),
                    (1.025,0.884,0.843,0.872,0.214,0.214,0x478369)] {
                    f.m.quad(rim(j,a,y,dy),rim(j+1,a,y,dy),rim(j+1,b,h,dh),rim(j,b,h,dh),c)
                }
                f.m.tri(rim(j,0.884,0.872,0.214),rim(j+1,0.884,0.872,0.214),f.pos(0,0,0.872),0x92beaa)
            }
            f.box(0,-0.219,0.38,0.092,0.986,1.015,0x1d3430)
        }
    }
}

private extension Front {
    /// Local x increases towards the back wheel. Both axle heights follow
    /// the paving, with the stand on the left of the frame.
    func bicycle(_ slope:Double,_ enamel:Int,_ stepThrough:Bool) {
        let rubber=0x242527, aluminium=0xb3b6b8, chain=0x555453, ink=0x222930
        func p(_ x:Double,_ y:Double,_ z:Double=0)->V {pos(x,z,y+x*slope)}
        func tube(_ a:V,_ b:V,_ r:Double,_ tint:Int) {rod(a,b,r,tint,7)}
        func wheel(_ axle:Double) {
            let y=0.345
            func rim(_ t:Double,_ r:Double,_ z:Double=0)->V {p(axle+r*cos(t),y+r*sin(t),z)}
            // Continuous faceted tyre and bright inset rim. Sharing the
            // profile at each angle avoids cracks between straight chords.
            let section=[(0.298,-0.009),(0.308,-0.014),(0.323,-0.021),(0.339,-0.016),
                         (0.345,0.0),(0.339,0.016),(0.323,0.021),(0.308,0.014),(0.298,0.009)]
            for j in 0..<40 {
                let t=Double(j)*Double.pi/20, e=t+Double.pi/20
                for k in section.indices {
                    let a=section[k],b=section[(k+1)%section.count]
                    m.quad(rim(t,a.0,a.1),rim(e,a.0,a.1),rim(e,b.0,b.1),rim(t,b.0,b.1),
                           k==0 || k>=7 ? aluminium:rubber)
                }
                if stepThrough && j>=3 && j<=17 {
                    m.quad(rim(t,0.362,-0.026),rim(e,0.362,-0.026),rim(e,0.362,0.026),rim(t,0.362,0.026),ink)
                }
            }
            tube(p(axle,y,-0.069),p(axle,y,0.069),0.022,aluminium)
            for j in 0..<24 {
                let t=Double(j)*Double.pi/12, d=j%2==0 ? -1.0:1.0
                rod(p(axle,y,d*0.039),rim(t,0.299),0.00155,0x858b8f,4)
                if j==2 || j==14 {tube(rim(t,0.19),rim(t,0.25),0.007,0xd18d35)}
            }
        }
        wheel(-0.515);wheel(0.515)
        let crank=p(0.084,0.296), seat=p(0.18,0.768)
        let head=p(-0.35,0.771),fork=p(-0.393,0.617)
        tube(crank,seat,0.019,enamel)
        tube(fork,head,0.023,enamel)
        tube(crank,fork,stepThrough ? 0.031:0.021,enamel)
        tube(stepThrough ? p(0.115,0.445):seat,head,0.016,enamel)
        for d in [-1.0,1.0] {
            let rear=p(0.515,0.345,d*0.061)
            tube(rear,seat,0.011,enamel)
            tube(rear,crank,0.012,enamel)
            tube(p(-0.515,0.345,d*0.051),p(-0.423,0.543,d*0.049),0.013,enamel)
            tube(p(-0.423,0.543,d*0.049),fork,0.014,enamel)
            tube(p(-0.39,1.01,0),p(-0.335,1.037,d*0.199),0.011,aluminium)
            tube(p(-0.335,1.037,d*0.199),p(-0.294,1.052,d*0.311),0.017,rubber)
            tube(p(-0.335,1.037,d*0.199),p(-0.355,1.006,d*0.285),0.006,chain)
            let pedal=p(0.084+d*0.124,0.296-d*0.096,d*0.095)
            tube(p(0.084,0.296,d*0.087),pedal,0.011,aluminium)
            tube(pedal,pedal+v(n*(d*0.088),0),0.019,rubber)
            tube(p(0.084,0.296+d*0.083,0.075),p(0.515,0.345+d*0.038,0.075),0.004,chain)
        }
        tube(p(0.084,0.296,-0.09),p(0.084,0.296,0.09),0.024,chain)
        for j in 0..<18 {
            func gear(_ i:Int)->V {
                let t=Double(i)*Double.pi/9
                return p(0.084+0.082*cos(t),0.296+0.082*sin(t),0.075)
            }
            tube(gear(j),gear(j+1),0.008,chain)
            if j%3==0 {tube(gear(j),p(0.084,0.296,0.075),0.006,chain)}
        }
        // The outer end of the prop stand bears on the paving.
        tube(p(0.126,0.307,0.012),p(0.27,0.013,0.228),0.009,ink)
        tube(p(0.251,0.012,0.228),p(0.294,0.012,0.228),0.013,rubber)
        for d in [-1.0,1.0] {
            func cable(_ j:Int)->V {
                let t=Double(j)*0.1
                return p(-0.343-0.085*t-0.09*sin(t*Double.pi),1.015-0.386*t,
                         d*(0.239-0.197*t))
            }
            for i in 0..<10 {rod(cable(i),cable(i+1),0.003,ink,4)}
        }
        tube(head,p(-0.301,0.982),0.013,aluminium)
        tube(p(-0.301,0.982),p(-0.39,1.01),0.016,ink)
        tube(p(-0.4,0.98),p(-0.442,0.98),0.026,0xf1dfae)
        tube(seat,p(0.21,0.925),0.014,aluminium)
        tube(p(0.21,0.845),p(0.25,0.845),0.021,0xb5332c)
        tube(p(-0.39,1.01),p(-0.4,0.98),0.009,ink)
        // Moulded saddle with a narrow nose and flared, rounded rear.
        let saddle=[(0.074,0.006,0.935),(0.094,0.025,0.932),(0.16,0.032,0.928),
                    (0.238,0.077,0.941),(0.278,0.074,0.95),(0.302,0.051,0.957),(0.31,0.003,0.958)]
        for (a,b) in zip(saddle,saddle.dropFirst()) {
            func point(_ q:(Double,Double,Double),_ i:Int)->V {
                let t=Double(i)*Double.pi/5
                return p(q.0,q.2+0.023*sin(t),q.1*cos(t))
            }
            for j in 0..<10 {m.quad(point(a,j),point(a,j+1),point(b,j+1),point(b,j),rubber)}
        }
        // A loop through the rear triangle and around the far upright.
        for i in 0..<24 {
            func loop(_ j:Int)->V {
                let t=Double(j)*Double.pi/12
                return p(0.212+0.118*cos(t),0.52+0.06*sin(t),-0.093+0.152*sin(t))
            }
            tube(loop(i),loop(i+1),0.009,ink)
        }
        tube(p(0.325,0.46,-0.094),p(0.325,0.557,-0.094),0.019,chain)
        if stepThrough {
            for z in [-0.069,0.069] {
                tube(p(0.317,0.746,z),p(0.679,0.746,z),0.009,ink)
                tube(p(0.515,0.345,z),p(0.665,0.746,z),0.008,ink)
                tube(p(0.317,0.746,z),p(0.17,0.725),0.008,ink)
            }
            for j in 0..<6 {
                let x=0.317+Double(j)*0.072
                tube(p(x,0.746,-0.069),p(x,0.746,0.069),0.006,chain)
            }
        }
    }
}
