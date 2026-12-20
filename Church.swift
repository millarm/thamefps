import Foundation
import simd

extension World {
    func church(_ m:Batch) {
        let centre=P(-236.8,-391.9)
        let f=Front(m,centre,P(0.9917,0.129))
        let stone=0xb6a993, trim=0xd4c9b2, lead=0x5b6267, glass=0x374043
        func gable(_ frame:Front,_ a:Double,_ b:Double,_ r:Double,_ eave:Double,_ ridge:Double) {
            frame.box((a+b)/2,0,b-a,r*2,-1,eave,stone)
            for x in [a,b] {
                m.tri(v(frame.point(x,-r),eave),v(frame.point(x,r),eave),v(frame.point(x,0),ridge),stone)
            }
            for side in [-1.0,1.0] {
                let z=r*side
                m.quad(v(frame.point(a,z),eave),v(frame.point(b,z),eave),v(frame.point(b,0),ridge),v(frame.point(a,0),ridge),lead)
                frame.box((a+b)/2,z,b-a,0.21,eave-0.18,eave+0.16,trim)
            }
        }
        func lancet(_ face:Front,_ x:Double,_ z:Double,_ bottom:Double,_ spring:Double,_ r:Double,_ bell:Bool=false) {
            for j in 0...1 {
                let radius=r+Double(1-j)*0.15, d=z+0.05+Double(j)*0.035
                let color=j==0 ? trim:glass
                face.panel(x,d,2*radius,bottom,spring,color)
                m.tri(v(face.point(x-radius,d),spring),v(face.point(x+radius,d),spring),v(face.point(x,d),spring+1.35*radius),color)
            }
            face.box(x,z,r*2+0.42,0.35,bottom-0.14,bottom,trim)
            face.panel(x,z+0.115,0.11,bottom,spring+r,trim)
            if bell {
                for h in stride(from:bottom+0.1,to:spring,by:0.21) {face.panel(x,z+0.1,2*r,h,h+0.065,0x756e61)}
            } else {
                for side in [-0.5,0.5] {face.panel(x+r*side,z+0.1,0.07,bottom,spring+r*0.68,trim)}
                face.panel(x,z+0.105,2*r,spring-0.11,spring,trim)
                face.circle(x,z+0.13,spring+r*0.52,r*0.29,trim)
                face.circle(x,z+0.14,spring+r*0.52,r*0.19,glass)
            }
        }
        gable(f,-25.5,-4,8.65,6.1,8.7)
        gable(f,-25.5,-4,4.1,11.1,12.3)
        gable(f,4,22,4.22,8,9.95)
        gable(Front(m,centre,f.n),-12.65,12.65,4.79,8.9,11.7)
        let porch=Front(m,f.point(-15.9,0),f.n)
        gable(porch,8.58,13.16,2.18,4.55,5.85)
        f.panel(-15.9,13.18,2.3,-0.4,3.3,0x49362a)
        f.arch(-15.9,13.2,3.3,1.15,1,0.23,trim)
        f.box(0,0,9.1,9.1,7,25.65,stone)
        f.box(0,0,0.09,0.09,25,30.4,0x82858a)
        for dir in [f.u,-f.u,f.n,-f.n] {
            let face=Front(m,centre,dir)
            for h in [12.4,18.1,24.5,25.6] {face.box(0,4.56,9.5,0.28,h-0.19,h,trim)}
            for i in -3...3 {face.box(Double(i)*1.39,4.48,0.84,0.34,25.6,26.55,stone)}
            for j in [-1.0,1.0] {
                face.box(4.29*j,4.56,0.55,0.5,9,25.55,0xc3b69e)
                lancet(face,j*1.4,4.56,19.1,22.26,0.96,true)
                lancet(face,j*0.68,4.56,12.85,15.2,0.48)
            }
            if abs(dir.x)>0.9 {
                face.circle(0,4.75,17.1,1.71,0xe6bf72)
                face.circle(0,4.78,17.1,1.6,0x1d2b40)
                for i in 0..<12 {
                    let t=Double(i)*Double.pi/6
                    face.circle(1.34*sin(t),4.8,17.1+1.34*cos(t),0.093,0xf5cc75)
                }
                face.panel(0,4.83,0.105,17.1,18.28,0xffdb8b)
                face.panel(-0.45,4.84,0.98,17.05,17.16,0xffdb8b)
                let s=dir.x>0 ? 1.0 : -1.0
                lancet(face,0,12.65,2.2,6.6,2.1)
                for j in [-1.0,1.0] {face.box(4.25*j,12.75,0.75,0.86,-0.65,8.9,trim)}
                for i in 0..<5 {
                    let x = -6.5-Double(i)*4.19
                    lancet(face,s*x,4.1,8.62,10.05,0.65)
                    if i != 2 || s<0 {lancet(face,s*x,8.65,1.54,4.25,1.02)}
                    face.box(s*(x-1.95),8.83,0.54,0.75,-0.6,5.98,0xc4b79e)
                }
                for x in [7.4,11.6,15.8,20.0] {lancet(face,s*x,4.22,2.2,5.55,1.07)}
            } else {
                lancet(face,0,dir.y>0 ? 25.5:22,2.2,6.62,2.1)
            }
        }
        // Illustrative churchyard markers, kept away from mapped paths and walls.
        let paths=town.roads.flatMap { road in
            zip(road.points,road.points.dropFirst()).filter {distance($0.0,centre)<170}
        }
        for i in -15...20 {for j in 0...12 {
            let seed=Double(i*437+j*173)
            if sin(seed)<(-0.57) {continue}
            let p=f.point(Double(i)*2.8+0.27*cos(seed),16+Double(j)*2.95+0.54*sin(seed))
            guard inside(p,town.churchyard) && distance(p,viewpoints[1].p)>2 else {continue}
            if paths.contains(where:{ a,b in
                let d=b-a, t=min(1,max(0,dot(p-a,d)/max(0.001,dot(d,d))))
                return distance_squared(p,a+t*d)<3.8
            }) {continue}
            let marker=Front(m,p,f.n+f.u*0.15*sin(seed))
            let base=survey.height(p)-m.offset, h=base+0.75+0.3*cos(seed)
            let tint=[0xa69e8c,0x847e75,0xbfb8ab,0x78766e][abs(i+j)%4]
            marker.box(0,0,0.55,0.16,base-0.16,h,tint)
            marker.box(0,0,0.41,0.14,h,h+0.09,tint)
            marker.box(0,0,0.71,0.34,base-0.09,base+0.12,tint)
        }}
    }
}
