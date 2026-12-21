import simd
import Foundation

// OSM 488787571, facing Upper High Street. The straight section of
// footway 587863722 sets the transverse axis of the memorial garden.
enum Pearce {
    static let centre=P(276.91,264.98)
    static let u=normalize(P(276.08,260.40)-P(281.83,265.49)), n=P(-u.y,u.x)
    static let beds:[(P,P,Double)]=[-1.0,1.0].flatMap { (s:Double) -> [(P,P,Double)] in
        [(at(s*2.97,-1.69),at(s*2.97,1.6),0.63),
         (at(s*3,1.55),at(s*5.31,1.55),0.54),
         (at(s*1.72,7.99),at(s*5.52,7.99),0.32)]
    }
    static func at(_ x:Double,_ z:Double)->P {centre+u*x+n*z}
}

private extension Front {
    // Widths are apothems. Flat faces line up with the plaques on the
    // square base and the three forward faces of the octagonal drum.
    func courses(_ sides:Int,_ rings:[(Double,Double,Int)]) {
        let angle=Double.pi/Double(sides)
        func corner(_ j:Int,_ level:Int)->V {
            let (y,r,_)=rings[level], t=Double(j*2-1)*angle
            return pos(r*sin(t)/cos(angle),r*cos(t)/cos(angle),y)
        }
        let last=rings.count-1
        for j in 0..<sides {
            for i in 0..<last {
                m.quad(corner(j,i),corner(j+1,i),corner(j+1,i+1),corner(j,i+1),rings[i].2)
            }
            m.tri(pos(0,0,rings[last].0),corner(j,last),corner(j+1,last),rings[last].2)
        }
    }

    func memorialStone() {
        let light=0xd6cfc0, stone=0xc8beac, shade=0xa99e8d, edge=0xefe6d5
        for i in 0..<4 {
            let y=0.075+Double(i)*0.141,r=1.938-Double(i)*0.248
            courses(4,[(y-0.01,r-0.008,shade),(y+0.12,r,stone),(y+0.141,r-0.016,stone)])
        }
        courses(4,[(0.638,0.939,shade),(0.694,0.939,stone),(0.712,0.878,light),
                   (1.783,0.751,stone),(1.935,0.581,light),(2.21,0.524,shade),(2.293,0.426,stone)])
        courses(8,[(2.292,0.432,shade),(2.343,0.433,light),(2.385,0.392,stone),
                   (2.43,0.38,light),(2.876,0.38,shade),(2.902,0.398,stone),
                   (2.935,0.414,edge),(2.962,0.447,shade),(2.994,0.447,light),
                   (3.03,0.377,stone),(3.076,0.255,light),(3.107,0.211,stone)])
        courses(8,[(3.106,0.207,shade),(3.151,0.207,light),(3.169,0.189,light),
                   (3.471,0.187,shade),(3.494,0.192,edge),(3.52,0.175,light),
                   (4.72,0.16,shade),(4.728,0.16,stone),(5.38,0.15,light),
                   (5.411,0.159,shade),(5.43,0.151,light),(6.775,0.136,stone),
                   (6.808,0.161,light),(6.856,0.161,edge),(6.876,0.14,light)])
        for k in 0..<8 {
            let t=Double(k)*Double.pi/4
            let f=Front(m,origin,u*cos(t)-n*sin(t))
            for x in [-0.058,0.058] {
                f.box(x,0.185,0.011,0.014,3.187,3.398,edge)
            }
            f.arch(0,0.193,3.391,0.052,0.058,0.011,edge)
            for j in 0..<4 {
                let a=Double(j)*Double.pi/2
                f.circle(cos(a)*0.024,0.191,3.266+sin(a)*0.024,0.021,shade)
            }
            f.circle(0,0.193,3.266,0.015,edge)
            if k==0 || k==1 || k==7 {
                f.m.contactFinish(.metal)
                f.box(0,0.388,0.268,0.019,2.452,2.843,0x453e39)
                f.panel(0,0.399,0.243,2.467,2.829,0x303436)
                if k==0 {f.sign("1939 – 1945",0.206,0.032,0.402,2.749,0xb7aa86)}
                for j in 0..<12 {
                    let y=2.501+Double(j)*0.018
                    f.panel(0,0.401,0.143+Double((j*7+k)%6)*0.008,y,y+0.004,0x756f60)
                }
                f.m.contactFinish(.stone)
            }
        }
        // Second band of shallow carving below the wheel.
        for j in 0..<8 {
            let t=Double(j)*Double.pi/4
            let f=Front(m,origin,u*cos(t)-n*sin(t))
            f.arch(0,0.154,5.58,0.047,0.043,0.009,shade)
            f.panel(0,0.155,0.115,5.661,5.68,shade)
            f.panel(0,0.155,0.122,5.686,5.703,light)
        }
        // Open stone wheel. Each quadrant retains a real opening, with
        // a separate projecting wreath on the street face.
        let cy=6.273
        box(0,0,1.178,0.243,cy-0.124,cy+0.124,light)
        for s in [-1.0,1.0] {
            box(0.578*s,0,0.063,0.289,cy-0.153,cy+0.153,stone)
            box(0.608*s,0,0.025,0.276,cy-0.136,cy+0.136,edge)
        }
        func arc(_ radius:Double,_ z:Double,_ i:Int)->V {
            let t=Double(i)*Double.pi/32
            return pos(radius*cos(t),z,cy+radius*sin(t))
        }
        let lip=[(0.351,-0.072),(0.351,0.072),(0.365,0.09),(0.442,0.09),
                 (0.458,0.074),(0.458,-0.074),(0.443,-0.09),(0.365,-0.09),(0.351,-0.072)]
        for i in 0..<64 {
            for j in 0..<lip.count-1 {
                let (r,z)=lip[j],(b,w)=lip[j+1]
                m.quad(arc(r,z,i),arc(r,z,i+1),arc(b,w,i+1),arc(b,w,i),j==0 ? shade:(j==2 ? light:stone))
            }
            if i%2==0 {
                rod(arc(0.147,0.164,i),arc(0.174,0.172,i+3),0.018,stone,6)
                rod(arc(0.152,0.168,i),arc(0.131,0.18,i+3),0.015,edge,6)
            }
        }
        circle(0,0.155,cy,0.178,shade)
        circle(0,0.157,cy,0.111,stone)
        // The legible place names on the left return in the July 2026 view.
        let side=Front(m,origin,n)
        let places=[("SOMME",0.0,1.535),("MONS",-0.263,1.409),("ARRAS",0.263,1.409),
                    ("MARNE",-0.263,1.284),("ITALY",0.263,1.284),("YPRES",-0.263,1.159),
                    ("EAST AFRICA",0.263,1.159),("INDIAN FRONTIER",0.0,1.03)]
        for (text,x,y) in places {
            side.sign(text,0.45,0.051,0.895-0.1185*(y-0.712),y,0x514f47,x)
        }
        m.contactFinish(.metal)
        box(0,0.948,1.57,0.019,0.647,0.698,0x41403a)
        // Battered faces carry the two front panels. Keep the names
        // unlettered until there is a verified transcription.
        func plaque(_ lo:Double,_ hi:Double,_ a:Double,_ b:Double,_ width:Double) {
            func panelAt(_ margin:Double,_ d:Double,_ tint:Int) {
                let slope=(a-b)/(hi-lo),r=width-margin
                let z=a-margin*slope+d,w=b+margin*slope+d
                m.quad(pos(-r,z,lo+margin),pos(r,z,lo+margin),pos(r,w,hi-margin),pos(-r,w,hi-margin),tint)
            }
            panelAt(0,0.004,0x393432)
            panelAt(0.017,0.007,0x8c7854)
            panelAt(0.024,0.009,0x343839)
            for x in [-width+0.04,width-0.04] {
                circle(x,a+0.012,lo+0.043,0.01,0xb49c67)
                circle(x,b+0.029,hi-0.043,0.01,0xb49c67)
            }
        }
        plaque(0.776,1.741,0.875,0.762,0.661)
        plaque(1.973,2.182,0.585,0.544,0.489)
        sign("1914  –  1918",0.49,0.062,0.798,1.605,0xbaaa84)
        for i in 0..<4 {
            let y=2.026+Double(i)*0.034
            panel(0,0.597-(y-1.973)*0.196,0.698+0.051*Double(i%3),y,y+0.009,0x827a69)
        }
        for i in -1...1 {
            let x=Double(i)*0.399
            if i != 0 {
                let q=x*0.5
                m.quad(pos(q,0.878,0.862),pos(q+0.004,0.878,0.862),pos(q+0.004,0.806,1.477),pos(q,0.806,1.477),0x88795d)
            }
            // Fine raised lines suggest the columns of the original casting.
            for j in 0..<23 {
                let y=0.861+Double(j)*0.0279,z=0.886-(y-0.776)*0.117
                let w=0.218+Double((j*7+i*3+12)%9)*0.011
                panel(x-0.152+w/2,z,w,y,y+0.006,0x766e5b)
            }
        }
    }
}

extension World {
    func pearceGarden() {
        let at=Pearce.at, u=Pearce.u
        let stone=0xb6a993
        // The mapped footway remains open on three sides.
        surface([at(-2.51,-2.36),at(-2.51,2.39),at(2.51,2.39),at(2.51,-2.36)],0.06,0xaba18e)
        for x in [-1.75,-0.875,0,0.875,1.75] {barrier(at(x,-1.82),at(x,1.82),0.19)}
        for z in [-1.8,1.8] {barrier(at(-1.83,z),at(1.83,z),0.18)}
        parkMesh(Pearce.centre,u) {f in
            f.box(0,0,3.954,3.954,-0.19,0.083,0x998e7c)
            f.memorialStone()
            f.m.contactFinish(.stone)
            for x in [-1.928,1.928] {for z in [-1.928,1.928] {
                f.box(x,z,0.233,0.233,0.04,0.841,0xcac0ad)
                f.box(x,z,0.251,0.251,0.84,0.89,0xe1d6c1)
                f.box(x,z,0.214,0.214,0.89,0.928,0xcac0ad)
            }}
        }
        // Coping follows the mapped garden edge. Short sections follow grade.
        func wall(_ a:P,_ b:P,_ high:Double,_ depth:Double) {
            let axis=normalize(b-a),count=Int(ceil(distance(a,b)/1.35)),delta=(b-a)/Double(count)
            barrier(a,b,depth/2)
            for i in 0..<count {
                let p=a+(Double(i)+0.5)*delta
                parkMesh(p,axis) {f in
                    let w=length(delta)
                    f.box(0,0,w,depth,-0.23,high-0.098,stone)
                    f.box(0,0,w-0.008,depth+0.092,high-0.098,high,0x998e7c)
                }
            }
        }
        wall(P(288.53,282.49),P(221.93,226.28),2.14,0.367)
        wall(at(-5.96,9.49),at(5.96,9.49),0.563,0.308)
        // A poppy wreath on the upper step, as in the oblique photograph.
        let wreath=Front(tile(Pearce.centre),Pearce.centre,u)
        wreath.m.offset=survey.height(Pearce.centre)
        for j in 0..<48 {
            let t=Double(j)*Double.pi/24
            let x=0.351*cos(t),z=1.054+0.086*sin(t)
            let y=0.655+0.006*cos(7*t)
            wreath.rod(wreath.pos(x,z,0.632),wreath.pos(x,z,y),0.049,0x35442c,7)
            wreath.rod(wreath.pos(x,z,y),wreath.pos(x,z,y+0.023),0.043,j%3==0 ? 0x9b1920:0xc52c32,7)
            wreath.circle(x,z+0.044,y+0.013,0.011,0x231e21)
        }
        wreath.m.offset=0
        // Separate paving slabs and a low information lectern.
        let q=at(-0.15,7.37)
        barrier(q-u*0.83,q+u*0.83,0.31)
        parkMesh(q,u,material:.metal) {f in
            for i in -6...6 {
                let x=Double(i)*0.127
                f.rod(f.pos(x,0,0.12),f.pos(x,0,0.871),0.014,0x242726)
            }
            for x in [-0.845,0.845] {f.box(x,0,0.046,0.075,0,0.919,0x1e2221)}
            for y in [0.085,0.192,0.828] {f.box(0,0,1.735,0.04,y,y+0.037,0x212527)}
            func page(_ w:Double,_ d:Double,_ y:Double,_ tint:Int) {
                f.m.quad(f.pos(-w,-d,y+d*0.45),f.pos(w,-d,y+d*0.45),f.pos(w,d,y-d*0.45),f.pos(-w,d,y-d*0.45),tint)
            }
            page(0.913,0.311,0.966,0x212528)
            page(0.88,0.284,0.973,0xd4c9ac)
            func printLine(_ x:Double,_ z:Double,_ w:Double,_ d:Double,_ tint:Int) {
                func q(_ a:Double,_ b:Double)->V {f.pos(a,b,0.976-b*0.45)}
                f.m.quad(q(x,z),q(x+w,z),q(x+w,z+d),q(x,z+d),tint)
            }
            printLine(-0.818,-0.23,1.636,0.038,0x6a5842)
            for column in 0...2 {
                let x=Double(column)*0.561-0.823
                for j in 0..<16 {
                    let z=Double(j)*0.024-0.155
                    printLine(x,z,0.47-Double((j*3+column)%7)*0.017,0.007,0x716955)
                }
            }
        }
        surface([at(-1.4,6.6),at(-1.4,8.11),at(1.1,8.11),at(1.1,6.6)],0.063,0xaba18e)
        // The two commemorative silhouettes stand behind the side beds.
        for s in [-1.0,1.0] {
            let p=at(s*4.68,-0.73)
            barrier(p-u*0.211,p+u*0.211,0.038)
            parkMesh(p,u,material:.metal) {f in
                let ink=0x1d2023
                func part(_ a:Double,_ b:Double,_ y:Double,_ c:Double,_ d:Double,_ h:Double) {
                    f.m.quad(f.pos(a,0,y),f.pos(b,0,y),f.pos(d,0,h),f.pos(c,0,h),ink)
                }
                f.circle(0,0,1.575,0.114,ink)
                part(-0.06,0.063,1.397,-0.074,0.067,1.544)
                part(-0.155,0.155,1.331,-0.055,0.054,1.436)
                part(-0.128,0.123,0.95,-0.155,0.155,1.336)
                for d in [-1.0,1.0] {
                    let k=d*0.087
                    part(k-0.052,k+0.052,0.01,k-0.065,k+0.068,0.824)
                    part(k-0.056,k+0.098,0,k-0.047,k+0.05,0.074)
                    part(d*0.182,d*0.248,1.06,d*0.081,d*0.155,1.335)
                    part(d*0.099,d*0.14,0.932,d*0.181,d*0.247,1.066)
                }
                if s<0 {
                    f.circle(-0.091,0,1.626,0.069,ink)
                    part(-0.226,0.226,0.548,-0.117,0.121,0.99)
                } else {
                    f.box(0,0,0.272,0.018,1.609,1.65,ink)
                    part(-0.165,0.154,0.774,-0.115,0.123,1.034)
                }
                for x in [-0.13,0.13] {f.box(x,0.47,0.019,0.021,0,0.36,ink)}
                f.box(0,0.474,0.412,0.023,0.151,0.399,s<0 ? 0x474440:0xcac9b9)
                if s>0 {f.sign("LEST WE FORGET",0.344,0.037,0.489,0.326,ink)}
            }
        }
        // Low flower borders either side of the interpretation panel.
        for s in [-1.0,1.0] {
            let a=at(s*1.44,8.69),b=at(s*5.61,8.69)
            ribbon(a,b,0.78,0.043,0x554433)
            for i in 0..<76 {
                let p=a+(b-a)*Double(i)/76+Pearce.n*(0.264*sin(Double(i)*2.399))
                let batch=tile(p)
                let f=Front(batch,p,u)
                let h=0.16+0.055*cos(Double(i)*1.733)
                let y=survey.height(p)
                let tint=[0xa33b57,0xe9ddd3,0x84598a,0xc84846,0x875698][i%5]
                f.rod(f.pos(0,0,y+0.03),f.pos(0,0,y+h),0.007,0x465831,4)
                for j in 0..<5 {
                    let t=Double(j)*Double.pi*0.4
                    f.m.tri(f.pos(0,0,y+h),f.pos(0.074*cos(t),0.074*sin(t),y+h+0.036),
                            f.pos(0.073*cos(t+1.23),0.073*sin(t+1.23),y+h+0.032),tint)
                }
            }
        }
        let mast=at(-6.52,-0.75)
        barrier(mast,mast,0.065)
        parkMesh(mast,u,material:.metal) {f in
            f.rod(f.pos(0,0,0),f.pos(0,0,7.02),0.047,0xe6e1d3,12)
            f.rod(f.pos(0.078,0,0.89),f.pos(0.078,0,6.97),0.005,0xa39e92)
            f.rod(f.pos(0,0,7.02),f.pos(0,0,7.114),0.064,0xb59146)
        }
        let cloth=Front(tile(mast),mast,u)
        let height=survey.height(mast)+6.96
        func flag(_ x:Double,_ y:Double)->V {
            let t=x*8+y*1.6
            return cloth.pos(-0.045-x*1.39,x*0.135*sin(t),height-y*0.739-x*(0.283+0.088*cos(t)))
        }
        cloth.m.unionFlag(flag)
    }
}

func checkPearce() {
    let at=Pearce.at,g=world.survey.height(Pearce.centre)
    func point(_ x:Double,_ z:Double,_ h:Double)->V {v(at(x,z),g+h)}
    precondition(!world.clear(Pearce.centre))
    for (x,y,kind) in [(0.0,1.31,SurfaceKind.metal),(0,2.61,.metal),(0,4.52,.stone),
                       (0,6.273,.stone),(0.413,6.273,.stone)] {
        let hit=world.contact(point(x,1.85,y),point(x,-1.7,y))!
        precondition(hit.material==kind)
    }
    let top=world.contact(point(0,0,7.5),point(0,0,5))!
    precondition(abs(top.point.y-g-6.876)<0.001)
    for s in [-1.0,1.0] {for t in [-1.0,1.0] {
        let x=s*0.212,h=6.273+t*0.218
        precondition(world.unobstructed(point(x,0.7,h),point(x,-0.7,h)))
        precondition(!world.clear(at(s*1.928,t*1.928)))
    }}
    let path=[P(292.15,258.16),P(286.48,265.20),P(285.69,265.86),P(284.73,266.25),
              P(283.70,266.31),P(282.7,266.05),P(281.83,265.49),P(276.08,260.40),
              P(275.39,259.63),P(274.98,258.69),P(274.87,257.66),P(275.10,256.66),
              P(275.63,255.77),P(281.62,248.46)]
    for (a,b) in zip(path,path.dropFirst()) {
        for j in 0...48 {precondition(world.clear(a+(b-a)*Double(j)/48))}
    }
    for i in 0..<4 {
        let z=1.85-Double(i)*0.248
        let hit=world.contact(point(0.63,z,1.1),point(0.63,z,-0.03))!
        precondition(abs(hit.point.y-g-0.216-Double(i)*0.141)<0.001)
    }
    print("Validated Pearce Memorial Gardens footway, four steps, plaques, shaft, wheel openings and cross height")
}


extension Batch {
    /// Normalised coordinates from the top of the hoist to the lower fly.
    func unionFlag(_ flag:(Double,Double)->V) {
        for i in 0..<64 {for j in 0..<32 {
            let x=Double(i)/64,y=Double(j)/32
            let a=(x+1/128.0)*2-1,b=y+1/64.0-0.5
            let diagonal=abs(abs(b)-abs(a)*0.5)
            let red=abs(a)<0.103 || abs(b)<0.098 || (diagonal<0.064 && (a*b>0)==(abs(b)>abs(a)*0.5))
            let white=abs(a)<0.157 || abs(b)<0.151 || diagonal<0.106
            quad(flag(x,y),flag(x+1/64.0,y),flag(x+1/64.0,y+1/32.0),flag(x,y+1/32.0),
                         red ? 0xbc2336:(white ? 0xe7e2d9:0x24355b))
        }}
    }
}
