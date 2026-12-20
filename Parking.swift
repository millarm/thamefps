import simd
import SceneKit

extension World {
    func parking(){
        // Ear clipping keeps concave edges intact before projecting to terrain.
        func area(_ a:P,_ b:P,_ c:P)->Double {
            (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)
        }
        for lot in town.lots {
            var poly=lot
            if edges(poly).reduce(0.0,{$0+area(.zero,$1.0,$1.1)})<0 {poly.reverse()}
            while poly.count>=3 {
                var found=false
                for i in poly.indices {
                    let a=poly[(i+poly.count-1)%poly.count],b=poly[i],c=poly[(i+1)%poly.count]
                    guard area(a,b,c)>0 else {continue}
                    if poly.contains(where:{p in p != a && p != b && p != c &&
                        area(a,b,p)>=0 && area(b,c,p)>=0 && area(c,a,p)>=0}) {continue}
                    surface([a,c,b],0.034,0x67696a)
                    poly.remove(at:i);found=true;break
                }
                if !found {break}
            }
        }
        for (i,bay) in town.bays.enumerated() {
            for (a,b) in edges(bay) {ribbon(a,b,0.09,0.054,0xe4ddca)}
            if i==2 || i==5 {continue}
            let centre=bay.reduce(P.zero,+)/Double(bay.count)
            let axis=normalize(bay[2]-bay[1])*(i%2==0 ? 1.0 : -1.0)
            parkedCar(centre,axis,[0x48586b,0x963c37,0x555555,0xe5e4dc,0x213d52][i%5])
        }
    }
    func parkedCar(_ p:P,_ d:P,_ paint:Int) {
        let m=tile(p), f=Front(m,p,d)
        m.offset=survey.height(p)+0.04
        defer {m.offset=0}
        for x in [-1.34,-0.65,0,0.65,1.34] {obstacles.append((p+d*x,0.83))}
        for x in [-1.34,-0.65,0,0.65,1.34] {
            addCover(p+d*x,0.83,abs(x)<1 ? 1.48:1.0,0.16)
        }
        let glass=0x344656, dark=0x161b22
        f.box(0,0,4.05,1.65,0.2,0.59,dark)
        f.box(0,0,4.17,1.74,0.34,0.77,paint)
        let profile:[(Double,Double,Double)]=[(-2.08,0.74,0.86),(-1.91,1.0,0.84),(-1.38,1.44,0.69),
            (-1.12,1.51,0.67),(0.37,1.47,0.66),(1.2,0.94,0.84),(1.92,0.84,0.86),(2.08,0.69,0.86)]
        func pt(_ i:Int,_ side:Double)->V {
            let (x,y,w)=profile[i]
            return v(f.point(x,w*side),y)
        }
        for j in 0..<profile.count-1 {
            m.quad(pt(j,-1),pt(j,1),pt(j+1,1),pt(j+1,-1),j==1 || j==4 ? glass:paint)
            for s in [-1.0,1.0] {
                m.quad(pt(j,s),pt(j+1,s),v(f.point(profile[j+1].0,0.87*s),0.73),v(f.point(profile[j].0,0.87*s),0.73),paint)
            }
        }
        for s in [-1.0,1.0] {
            func window(_ x:Double,_ h:Double)->V {v(f.point(x,(0.903-0.296*(h-0.76))*s),h)}
            m.quad(window(-1.78,0.93),window(-1.31,1.39),window(-0.49,1.42),window(-0.49,0.93),glass)
            m.quad(window(-0.39,0.93),window(-0.39,1.42),window(0.38,1.4),window(1.05,0.93),glass)
            f.box(0.83,s*0.94,0.23,0.2,0.92,1.05,paint)
            let side=Front(m,f.point(0,s*0.88),d*s)
            for x in [-1.05,0.07] {
                side.box(x,0.015,0.17,0.035,0.79,0.825,0x1e2224)
            }
            side.panel(0,0.012,3.8,0.41,0.448,0x1d2123)
            for x in [-1.33,1.33] {
                side.circle(x,0,0.33,0.34,dark)
                for j in 0..<24 {
                    let t=Double(j)*Double.pi/12, t1=Double(j+1)*Double.pi/12
                    func edge(_ angle:Double,_ z:Double)->V {
                        v(side.point(x+cos(angle)*0.34,z),0.33+sin(angle)*0.34)
                    }
                    m.quad(edge(t,0),edge(t1,0),edge(t1,-0.22),edge(t,-0.22),dark)
                }
                side.circle(x,0.015,0.33,0.223,0x92979a)
                side.circle(x,0.025,0.33,0.147,0x34383b)
                side.circle(x,0.035,0.33,0.075,0xbec1bb)
            }
            let end=Front(m,f.point(2.09*s,0),-f.n*s)
            end.panel(0,0.006,0.55,0.43,0.56,s>0 ? 0xedece7:0xe9bd3f)
            for x in [-0.62,0.62] {end.panel(x,0.012,0.39,0.58,0.74,s>0 ? 0xf3eddd:0xb62421)}
        }
    }
}
