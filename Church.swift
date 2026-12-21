import Foundation
import simd

enum StMary {
    static let id=97558663
    static let centre=P(-236.8,-391.9), axis=normalize(P(0.9917,0.129))
    static let south=P(-axis.y,axis.x)
    static let porch = -14.88
    static func point(_ x:Double,_ z:Double)->P {centre+axis*x+south*z}
}

extension World {
    private func registerChurchCover(_ p:P,_ r:Double,_ h:Double?=nil) {
        if let h {addCover(p,r,h)}
        let reach=r+0.32
        let lo=PKey(floor((p-reach)/20)), hi=PKey(floor((p+reach)/20))
        for x in lo.x...hi.x {for y in lo.y...hi.y {
            churchCover[PKey(x,y),default:[]].append((p,reach))
        }}
    }
    func church(_ m:Batch) {
        let centre=StMary.centre
        let f=Front(m,centre,StMary.axis)
        let stone=0xb6a993, trim=0xd4c9b2, lead=0x5b6267, glass=0x374043
        let first=m.vert.count
        // Model the two transept arms independently. They are offset on the plan.
        func gable(_ frame:Front,_ a:Double,_ b:Double,_ r:Double,_ eave:Double,_ ridge:Double) {
            frame.box((a+b)/2,0,b-a,r*2,-1,eave,stone)
            for x in [a,b] {
                m.tri(v(frame.point(x,-r),eave),v(frame.point(x,r),eave),v(frame.point(x,0),ridge),stone)
            }
            for side in [-1.0,1.0] {
                let z=r*side
                m.quad(v(frame.point(a,z),eave),v(frame.point(b,z),eave),v(frame.point(b,0),ridge),v(frame.point(a,0),ridge),lead)
                frame.box((a+b)/2,z,b-a,0.24,eave-0.18,eave+0.18,trim)
            }
        }
        gable(Front(m,f.point(0,1.37),f.u),-25.22,-4,8.69,6.52,7.88)
        gable(f,-25.22,-4,4.14,11.44,12.1)
        gable(Front(m,f.point(0,-0.33),f.u),4,21.85,4.24,8.47,9.52)
        gable(Front(m,f.point(0.885,0),f.n),0,12.33,4.885,10.06,11.89)
        gable(Front(m,f.point(-0.615,0),f.n),-12.77,0,4.735,10.06,11.89)
        f.box(0,0,9.1,9.1,7,19.03,stone)
        f.box(0,0,9.1,9.1,24.98,25.9,stone)

        let c=StMary.porch
        for side in [-1.0,1.0] {
            f.box(c+side*1.72,12.33,0.98,4.54,-1,3.8,stone)
        }
        f.box(c,12.33,4.42,4.54,3.8,6.12,stone)
        f.box(c,12.33,4.54,4.66,6.12,6.27,trim)
        f.box(c+1.01,12.36,0.45,3.32,-0.28,0.43,stone)
        f.box(c+1.01,12.36,0.51,3.38,0.43,0.53,trim)
        // Each side of the pointed arch is a circular arc through spring and crown.
        func archHeight(_ x:Double,_ radius:Double,_ rise:Double)->Double {
            let d=(rise*rise-radius*radius)/(2*radius)
            return sqrt(max(0,(radius+d)*(radius+d)-pow(abs(x)+d,2)))
        }
        func curve(_ face:Front,_ x:Double,_ z:Double,_ h:Double,_ r:Double,_ rise:Double,_ i:Int)->V {
            let t=Double(i)/12-1
            return v(face.point(x+t*r,z),h+archHeight(t*r,r,rise))
        }
        func mould(_ face:Front,_ x:Double,_ z:Double,_ h:Double,_ r:Double,_ rise:Double,_ width:Double,_ tint:Int) {
            func pt(_ i:Int,_ d:Double)->V {curve(face,x,z,h,r+d,rise+d,i)}
            for i in 0..<24 {m.quad(pt(i,0),pt(i+1,0),pt(i+1,width),pt(i,width),tint)}
        }
        for i in 0..<24 {
            for z in [10.08,14.6] {
                let p=curve(f,c,z,2.1,1.23,1.52,i),q=curve(f,c,z,2.1,1.23,1.52,i+1)
                m.quad(p,q,V(q.x,3.8,q.z),V(p.x,3.8,p.z),stone)
            }
            m.quad(curve(f,c,10.08,2.1,1.23,1.52,i),curve(f,c,10.08,2.1,1.23,1.52,i+1),
                   curve(f,c,14.6,2.1,1.23,1.52,i+1),curve(f,c,14.6,2.1,1.23,1.52,i),0x98907e)
        }
        // Pierced bell stage. The inner screen, sloping sill, jambs and
        // stepped archivolts occupy different depths in the wall.
        func bells(_ face:Front) {
            let outer=4.55, back=3.96, bottom=19.03, spring=22.93
            let radius=0.98, rise=1.19, offset=1.39
            face.panel(0,outer,2*(offset-radius),bottom,24.98,stone)
            for s in [-1.0,1.0] {
                let x=s*offset, side=offset+radius
                face.panel(s*(side+outer)/2,outer,outer-side,bottom,24.98,stone)
                face.panel(x,back,2*radius,bottom,spring,0x211e1a)
                func pt(_ dx:Double,_ z:Double,_ y:Double)->V {v(face.point(x+dx,z),y)}
                m.quad(pt(-radius,outer,bottom),pt(-radius,back,bottom+0.12),
                       pt(radius,back,bottom+0.12),pt(radius,outer,bottom),0x978770)
                for edge in [-radius,radius] {
                    m.quad(pt(edge,back,bottom),pt(edge,outer,bottom),
                           pt(edge,outer,spring),pt(edge,back,spring),0x91836f)
                    face.box(x+edge*0.91,4.29,0.12,0.24,bottom,spring,0xc0ad8e)
                    face.box(x+edge*1.10,4.59,0.19,0.18,spring-0.09,spring+0.05,0xa09279)
                }
                for k in 0..<24 {
                    func arch(_ j:Int,_ z:Double)->V {curve(face,x,z,spring,radius,rise,j)}
                    let p=arch(k,outer),q=arch(k+1,outer)
                    m.quad(p,q,V(q.x,24.98,q.z),V(p.x,24.98,p.z),stone)
                    m.quad(p,arch(k,back),arch(k+1,back),q,0x8e816e)
                    m.tri(pt(0,back,spring),arch(k,back),arch(k+1,back),0x201e1c)
                }
                mould(face,x,4.57,spring,radius,rise,0.112,0xc9bb9f)
                mould(face,x,4.63,spring,radius+0.112,rise+0.112,0.05,0x978977)
                mould(face,x,4.67,spring,radius+0.162,rise+0.162,0.063,trim)
                mould(face,x,4.40,spring,radius-0.146,rise-0.14,0.138,0xbcaa8e)
                for h in stride(from:bottom+0.15,to:spring,by:0.14) {
                    m.quad(pt(-radius,4.06,h),pt(radius,4.06,h),pt(radius,3.98,h+0.079),pt(-radius,3.98,h+0.079),0x534b40)
                }
                // Two tiers of paired openings with a narrow stone transom.
                face.box(x,4.29,0.155,0.29,bottom,23.41,0xb7a890)
                face.box(x,4.455,0.073,0.049,bottom,23.43,trim)
                face.box(x,4.285,1.82,0.29,21.03,21.17,0xc4b598)
                for level in [20.51,22.69] {
                    for j in [-1.0,1.0] {
                        let cx=x+j*0.455
                        mould(face,cx,4.425,level,0.38,0.44,0.093,trim)
                        for edge in [-1.0,1.0] {
                            face.box(cx+edge*0.38,4.39,0.09,0.145,level-0.12,level+0.045,0xcabda7)
                        }
                    }
                }
                for j in [-1.0,1.0] {
                    mould(face,x+j*0.225,4.43,23.13,0.18,0.40,0.064,0xc8b89e)
                }
            }
            if dot(face.u,f.u)>0.99 {
                face.panel(3.35,4.56,0.26,22.41,23.11,0x50493d)
                face.box(3.35,4.58,0.34,0.12,23.1,23.19,0xc6b89d)
            }
        }
        for dir in [f.u,-f.u,f.n,-f.n] {
            let face=Front(m,centre,dir)
            bells(face)
            if dir.x>0.9 || dir.y < -0.9 {face.circle(0,4.729,17.24,1.655,0x222431)}
            for i in -2...2 {
                let x=Double(i)*2.02
                face.box(x,4.43,1.05,0.42,25.9,26.8,stone)
                face.box(x,4.43,1.15,0.51,26.8,26.92,trim)
            }
        }
        // North-east stair turret. The octagon overlaps the crossing and
        // the two roofs at its foot. Dimensions estimated from two east views.
        let stair=f.point(5.10,-5.34)
        func octagon(_ j:Int,_ r:Double,_ h:Double)->V {
            let a=(Double(j)+0.5)*Double.pi/4
            return v(stair+(f.u*cos(a)+f.n*sin(a))*r,h)
        }
        let courses:[(Double,Double,Int)]=[
            (-0.8,1.92,stone),(9.65,1.92,trim),(9.77,1.99,trim),(9.87,1.87,stone),
            (13.58,1.87,trim),(13.69,1.93,trim),(13.81,1.81,stone),
            (18.87,1.81,trim),(19.00,1.87,trim),(19.10,1.74,stone),
            (21.95,1.74,trim),(22.10,1.83,0x897d6d),(22.19,1.84,stone),
            (22.68,1.84,trim),(22.77,1.87,trim)]
        for j in 0..<8 {
            for (p,q) in zip(courses,courses.dropFirst()) {
                m.quad(octagon(j,p.1,p.0),octagon(j+1,p.1,p.0),octagon(j+1,q.1,q.0),octagon(j,q.1,q.0),p.2)
            }
            m.tri(octagon(j,1.87,22.77),octagon(j+1,1.87,22.77),v(stair,22.77),lead)
            let a=Double(j)*Double.pi/4
            let side=Front(m,stair,f.u*sin(a)-f.n*cos(a))
            side.box(0,1.51,0.82,0.39,22.74,23.28,stone)
            side.box(0,1.51,0.90,0.47,23.28,23.40,trim)
            if j==0 || j==7 {
                for (y,r) in [(5.1,1.92),(11.3,1.87),(14.6,1.81),(17.65,1.81),(20.95,1.74)] {
                    let z=r*cos(Double.pi/8)
                    side.panel(0,z+0.013,0.142,y-0.42,y+0.42,0x292621)
                    side.box(0,z,0.33,0.115,y-0.495,y-0.42,trim)
                    side.box(0,z,0.33,0.115,y+0.42,y+0.49,trim)
                }
            }
        }
        registerChurchCover(stair,1.86)
        // The narrow metal cross stands behind the eastern merlons.
        let east=Front(m,f.point(21.85,-0.33),-f.n)
        f.box(0.13,0.20,0.134,0.134,25.86,31.91,0x444749)
        f.box(0.13,0.20,0.124,1.58,31.11,31.24,0x444749)
        // Plain chancel parapet with a raking string course, coping and
        // two offset stages of corner buttressing below the window.
        for s in [-1.0,1.0] {
            for (h,w,d,tint) in [(8.39,0.12,0.36,0x897f6e),(8.51,0.37,0.27,stone),(8.88,0.11,0.39,trim)] {
                f.box(13.71,-0.33+s*4.24,16.58,d,h,h+w,tint)
                func edge(_ x:Double,_ z:Double,_ y:Double)->V {
                    v(east.point(s*x,z),y+(4.24-x)*(1.05/4.24))
                }
                let a=d/2
                m.quad(edge(0,a,h),edge(4.24,a,h),edge(4.24,a,h+w),edge(0,a,h+w),tint)
                m.quad(edge(0,a,h+w),edge(4.24,a,h+w),edge(4.24,-a,h+w),edge(0,-a,h+w),tint)
                m.quad(edge(0,-a,h),edge(4.24,-a,h),edge(4.24,-a,h+w),edge(0,-a,h+w),tint)
            }
            let x=s*3.90
            for (y,h,w,d) in [(-0.85,3.04,0.88,0.88),(3.04,6.11,0.75,0.69)] {
                east.box(x,d*0.5,w,d,y,h,stone)
                east.box(x,d*0.5,w+0.10,d+0.10,h,h+0.09,0xbfb198)
                let l=v(east.point(x-w/2,d),h+0.09),r=v(east.point(x+w/2,d),h+0.09)
                let rise=v(-f.u*d,h>4 ? 0.72:0.21)
                m.quad(l,r,r+rise,l+rise,0x9b907e)
                for p in [l,r] {m.tri(p,p+rise,p-v(f.u*d,0),stone)}
                f.box(21.47,-0.33+s*(4.24+d*0.33),0.77,d*0.66,y,h,stone)
                f.box(21.47,-0.33+s*(4.24+d*0.33),0.86,d*0.66+0.10,h,h+0.09,trim)
            }
            registerChurchCover(east.point(x,0.44),0.54)
            registerChurchCover(east.point(s*4.55,-0.38),0.47)
        }
        east.box(0,0.04,0.126,0.16,9.98,10.93,trim)
        east.box(0,0.04,0.52,0.16,10.53,10.65,trim)
        // Keep the structural triangles for sightlines and impacts. Fine tracery is cosmetic.
        for i in stride(from:first,to:m.vert.count,by:3) {
            churchShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos)))
        }
        for z in [10.23,12.33,14.51] {
            for s in [-1.0,1.0] {f.box(c+s*1.2,z,0.12,0.19,-0.35,2.15,trim)}
            mould(f,c,z+0.11,2.1,1.13,1.42,0.13,trim)
        }
        for z in [11.27,13.43] {
            for side in [-1.0,1.0] {
                let rib=Front(m,f.point(c,z),normalize(f.u+f.n*side*0.86))
                mould(rib,0,0,2.08,1.57,1.42,0.12,trim)
            }
            f.box(c,z,0.31,0.31,3.36,3.63,0xa69574)
        }
        // Lay the flags on the same interpolated terrain as the walking surface.
        func floorPoint(_ x:Double,_ z:Double,_ rise:Double)->V {
            let p=f.point(c+x,z)
            return v(p,survey.height(p)-m.offset+rise)
        }
        m.quad(floorPoint(-1.24,10.05,0.07),floorPoint(-1.24,14.95,0.07),
               floorPoint(1.24,14.95,0.07),floorPoint(1.24,10.05,0.07),0x6a655b)
        for row in 0..<8 {for column in 0..<4 {
            let x=Double(column)*0.615-1.23, z=10.06+Double(row)*0.61
            m.quad(floorPoint(x,z,0.084),floorPoint(x,z+0.599,0.084),
                   floorPoint(x+0.604,z+0.599,0.084),floorPoint(x+0.604,z,0.084),
                   [0xa59c8d,0xaaa090,0xa39a87,0x999381][(column*11+row*7+row/3)%4])
        }}
        for i in 0..<16 {
            let x=(Double(i)-7.5)*0.132
            let a=x-0.065, b=x+0.065
            m.quad(v(f.point(c+a,10.11),-0.35),v(f.point(c+b,10.11),-0.35),
                   v(f.point(c+b,10.11),1.99+archHeight(b,1.06,1.38)),
                   v(f.point(c+a,10.11),1.99+archHeight(a,1.06,1.38)),i%2==0 ? 0x4b3324:0x593d29)
        }
        mould(f,c,10.21,1.99,1.06,1.38,0.1,trim)
        for s in [-1.0,1.0] {
            f.box(c+s*1.1,10.15,0.09,0.12,-0.2,1.99,trim)
            f.circle(c+s*0.19,10.19,1.1,0.094,0x241e1b)
            f.circle(c+s*0.19,10.21,1.1,0.056,0xa18553)
            f.circle(c+s*0.19,10.22,1.1,0.035,0x221f1a)
            for h in [0.52,1.65] {
                for j in 0..<4 {
                    f.circle(c+s*(0.39+Double(j)*0.17),10.18,h+0.026,0.014,0x8c836a)
                }
                for d in [-1.0,1.0] {
                    let x=c+s*0.42
                    m.tri(v(f.point(x,10.178),h+0.02),v(f.point(x+s*0.13,10.178),h+0.02),
                          v(f.point(x-s*0.13,10.178),h+0.025+d*0.16),0x231f1e)
                }
                f.box(c+s*0.66,10.14,0.78,0.055,h,h+0.056,0x231f1e)
                f.circle(c+s*0.27,10.18,h+0.03,0.07,0x231f1e)
            }
            f.box(c+s*1.35,14.64,0.25,0.23,-0.5,2.14,trim)
        }
        mould(f,c,14.75,2.1,1.23,1.52,0.21,trim)
        mould(f,c,14.78,2.1,1.49,1.78,0.07,0x988a73)
        f.box(c,14.61,4.5,0.24,3.97,4.09,trim)
        f.panel(c,14.63,0.76,4.2,5.32,0x645b4c)
        for k in 0..<24 {
            let a=curve(f,c,14.63,5.32,0.38,0.53,k), b=curve(f,c,14.63,5.32,0.38,0.53,k+1)
            m.tri(v(f.point(c,14.63),5.32),a,b,0x645b4c)
            m.quad(a,b,curve(f,c,14.84,5.32,0.38,0.53,k+1),curve(f,c,14.84,5.32,0.38,0.53,k),0x928369)
        }
        // Paired shafts and finials frame the shadowed carved niche.
        for s in [-1.0,1.0] {
            f.box(c+s*0.43,14.72,0.1,0.24,4.26,5.32,0xb4a282)
            f.box(c+s*0.52,14.70,0.11,0.23,4.17,5.68,0xbcae94)
            f.box(c+s*0.51,14.82,0.051,0.068,4.31,5.68,trim)
            for h in [4.23,5.29,5.64] {
                f.box(c+s*0.51,14.74,0.175,0.31,h,h+0.06,trim)
            }
            for k in 0..<4 {
                func point(_ i:Int)->V {
                    v(f.point(c+s*0.51+(i<2 ? -0.07:0.07),14.74+(i==0 || i==3 ? -0.09:0.09)),5.70)
                }
                m.tri(point(k),point((k+1)%4),v(f.point(c+s*0.51,14.74),6.02),trim)
            }
            mould(f,c+s*0.222,14.855,5.31,0.136,0.164,0.05,trim)
            f.box(c+s*2.08,14.62,0.26,0.27,4.09,6.17,stone)
            f.box(c+s*2.08,14.64,0.33,0.33,5.97,6.10,trim)
            f.box(c+s*1.41,14.67,0.44,0.29,2.035,2.134,0xa69883)
        }
        mould(f,c,14.85,5.32,0.38,0.53,0.084,trim)
        mould(f,c,14.87,5.32,0.464,0.614,0.045,0x988875)
        mould(f,c,14.87,5.47,0.17,0.24,0.051,trim)
        f.box(c,14.77,0.09,0.14,5.94,6.21,0xc0ad8e)
        f.circle(c,14.86,6.12,0.10,trim)
        f.box(c,14.71,0.76,0.33,4.07,4.19,0xa69a81)
        f.box(c,14.75,0.94,0.4,4.19,4.29,trim)
        // Coped porch parapet, with the small cross above the niche.
        for i in -2...2 {
            let x=c+Double(i)*0.98
            f.box(x,14.43,0.57,0.33,6.27,6.56,stone)
            f.box(x,14.43,0.63,0.39,6.56,6.64,trim)
        }
        f.box(c,14.43,0.12,0.14,6.64,7.15,0x948977)
        f.box(c,14.43,0.48,0.14,6.92,7.04,0x948977)
        for dx in [-0.20,0,0.20] {
            f.circle(c+dx,14.51,dx==0 ? 7.14:6.98,0.092,0xb8ab94)
        }
        // Tapered carved figure in the upper niche.
        let profile=[(4.29,0.255),(4.38,0.22),(4.82,0.135),(4.97,0.19),(5.05,0.077),
                     (5.12,0.115),(5.22,0.103),(5.29,0.04),(5.30,0.0)]
        func carving(_ i:Int,_ j:Int)->V {
            let a=Double(i)*Double.pi/12, (y,base)=profile[j]
            let r=base*(j<3 ? 1+0.094*cos(9*a):1)
            return v(f.point(c+r*cos(a),14.79+r*sin(a)),y)
        }
        for i in 0..<24 {for j in 0..<profile.count-1 {
            m.quad(carving(i,j),carving(i+1,j),carving(i+1,j+1),carving(i,j+1),trim)
        }}
        for s in [-1.0,1.0] {
            f.circle(c+s*0.046,14.99,4.91,0.052,trim)
            m.tri(v(f.point(c+s*0.16,14.91),4.97),v(f.point(c+s*0.15,14.93),4.75),v(f.point(c,15),4.91),0xb8ac95)
        }
        func window(_ face:Front,_ x:Double,_ z:Double,_ bottom:Double,_ spring:Double,_ r:Double,_ lights:Int) {
            let rise=r*(lights==5 ? 0.94:1.26)
            let shade=glass
            let border=min(0.135,r*0.23)
            face.panel(x,z+0.035,2*r,bottom,spring,shade)
            let mid=v(face.point(x,z+0.035),spring)
            for i in 0..<24 {
                m.tri(mid,curve(face,x,z+0.035,spring,r,rise,i),curve(face,x,z+0.035,spring,r,rise,i+1),shade)
            }
            mould(face,x,z+0.09,spring,r,rise,border,trim)
            mould(face,x,z+0.12,spring,r+border,rise+border,border*0.34,0x948978)
            for side in [-1.0,1.0] {
                face.box(x+side*(r+border/2),z+0.055,border,0.12,bottom,spring,trim)
            }
            face.box(x,z,r*2+border*3.1,0.34,bottom-border,bottom,trim)
            let w=2*r/Double(lights)
            for i in 1..<lights {
                let t=Double(i)*w-r
                face.box(x+t,z+0.084,0.078,0.085,bottom,spring+archHeight(t,r,rise),trim)
            }
            if lights>1 {
                for i in 0..<lights {
                    let t=(Double(i)+0.5)*w-r
                    mould(face,x+t,z+0.092,spring-0.1*w,w*0.46,w*0.58,0.055,trim)
                }
                face.panel(x,z+0.076,r*2,spring-0.15*w,spring-0.09*w,trim)
            }
            if lights>=3 {
                for i in 1..<lights {
                    let t=Double(i)*w-r
                    let y=spring+archHeight(t,r,rise)*0.63
                    face.circle(x+t,z+0.14,y,w*0.23,trim)
                    face.circle(x+t,z+0.15,y,w*0.147,glass)
                }
            }
            if lights>=3 {
                for h in stride(from:bottom+0.46,to:spring-0.1,by:0.46) {face.panel(x,z+0.047,2*r,h,h+0.019,0x948875)}
            }
        }
        for s in [-1.0,1.0] {window(f,c+s*1.14,14.6,4.36,5.25,0.21,1)}
        // Five pointed lights, a central wheel with ten petals, and paired
        // quatrefoils on the east wall. All profiles use the local wall plane.
        let sill=3.31, spring=5.86, radius=2.025, rise=2.48
        east.panel(0,0.038,2*radius,sill,spring,glass)
        for i in 0..<24 {
            m.tri(v(east.point(0,0.038),spring),curve(east,0,0.038,spring,radius,rise,i),
                  curve(east,0,0.038,spring,radius,rise,i+1),glass)
        }
        for (z,w,depth,tint) in [(0.064,0.0,0.081,0x978668),(0.094,0.081,0.094,trim),(0.132,0.175,0.052,0xb7a58b)] {
            mould(east,0,z,spring,radius+w,rise+w,depth,tint)
            for s in [-1.0,1.0] {east.box(s*(radius+w+depth/2),z*0.5,depth,z,sill,spring,tint)}
        }
        east.box(0,0.083,4.62,0.35,sill-0.18,sill,trim)
        east.box(0,0.043,7.40,0.17,sill-0.31,sill-0.18,0xa29680)
        for j in -2...2 {
            let x=0.81*Double(j)
            let top=spring-0.19
            let peak=j==0 ? 0.488:(abs(j)==1 ? 0.785:0.681)
            mould(east,x,0.113,top,0.35,peak,0.101,0xcbb998)
            if j<2 {
                east.box(x+0.405,0.089,0.116,0.107,sill,top,0xc2b194)
                east.box(x+0.405,0.151,0.048,0.032,sill,top,trim)
            }
            for i in 1...4 {
                let h=sill+Double(i)*0.51
                east.panel(x,0.047,0.704,h,h+0.019,0x202126)
            }
        }
        func rosette(_ x:Double,_ h:Double,_ r:Double,_ petals:Int) {
            func point(_ a:Double,_ d:Double,_ z:Double)->V {
                v(east.point(x+d*cos(a),z),h+d*sin(a))
            }
            for i in 0..<120 {
                let a=Double(i)*Double.pi/60,b=Double(i+1)*Double.pi/60
                func ring(_ u:Double,_ w:Double,_ z:Double,_ colour:Int) {
                    m.quad(point(a,u,z),point(b,u,z),point(b,u+w,z),point(a,u+w,z),colour)
                }
                ring(r,0.085,0.13,0xb4a287)
                ring(r+0.019,0.036,0.153,trim)
                func lobe(_ angle:Double,_ extra:Double)->V {
                    let k=pow(abs(cos(Double(petals)*angle/2)),0.72)
                    return point(angle,r*(0.62+0.38*k)+extra,0.145)
                }
                m.quad(lobe(a,0),lobe(b,0),lobe(b,0.033),lobe(a,0.033),0xd2c3a9)
                if petals>4 {ring(r*0.48,0.024,0.15,0xb5ab96)}
            }
        }
        rosette(0,7.18,0.916,10)
        for s in [-1.0,1.0] {rosette(s*1.309,6.77,0.391,4)}
        // Draw the dial in its own radial coordinates. Stroke widths stay
        // constant as the letters rotate around the dial.
        func dial(_ face:Front) {
            let y=17.24, gold=0xf5d481
            func point(_ angle:Double,_ t:Double,_ r:Double,_ depth:Double)->V {
                v(face.point(r*sin(angle)+t*cos(angle),depth),y+r*cos(angle)-t*sin(angle))
            }
            for i in 0..<96 {
                let a=Double(i)*Double.pi/48,b=Double(i+1)*Double.pi/48
                m.quad(point(a,0,1.66,4.54),point(b,0,1.66,4.54),
                       point(b,0,1.66,4.715),point(a,0,1.66,4.715),0x252326)
                m.quad(point(a,0,1.66,4.715),point(b,0,1.66,4.715),
                       point(b,0,1.62,4.73),point(a,0,1.62,4.73),0x94816a)
            }
            func line(_ a:Double,_ x:Double,_ h:Double,_ u:Double,_ k:Double,_ width:Double,_ depth:Double=4.747) {
                let n=normalize(P(h-k,u-x))*width/2
                m.quad(point(a,x+n.x,h+n.y,depth),point(a,x-n.x,h-n.y,depth),
                       point(a,u-n.x,k-n.y,depth),point(a,u+n.x,k+n.y,depth),gold)
            }
            for i in 0..<60 {
                let angle=Double(i)*Double.pi/30
                let size=i%5==0 ? 0.035:0.022
                let t=point(angle,0,1.548,4.75)
                func stud(_ k:Int)->V {
                    let a=Double(k)*Double.pi/4
                    return t+v(face.u*(cos(a)*size),sin(a)*size)
                }
                for k in 0..<8 {m.tri(t,stud(k+1),stud(k),gold)}
            }
            for (i,label) in ["XII","I","II","III","IIII","V","VI","VII","VIII","IX","X","XI"].enumerated() {
                let a=Double(i)*Double.pi/6
                let advances=label.map{$0=="I" ? 0.122:0.218}
                var pen = -advances.reduce(0,+)/2
                for (j,letter) in label.enumerated() {
                    let x=pen+advances[j]/2, w=letter=="I" ? 0.0:0.084
                    pen+=advances[j]
                    line(a,x-w,1.435,letter=="V" ? x:x+w,1.012,0.049)
                    if letter != "I" {line(a,x+w,1.435,letter=="V" ? x:x-w,1.012,0.028)}
                    for k in w==0 ? [0.0]:[-w,w] {
                        line(a,x+k-0.049,1.435,x+k+0.049,1.435,0.029)
                        if letter != "V" {line(a,x+k-0.049,1.012,x+k+0.049,1.012,0.029)}
                    }
                }
            }
            // Fixed hands, matching the time shown in Geograph 3990900.
            for (a,r,d) in [(-Double.pi/6,1.43,4.78),(Double.pi*23/72,0.94,4.81)] {
                line(a,0,-0.15,0,r*0.70,0.075,d)
                m.quad(point(a,0,r*0.54,d),point(a,-0.106,r*0.71,d),
                       point(a,0,r,d),point(a,0.106,r*0.71,d),gold)
            }
            face.circle(0,4.83,y,0.132,gold)
            face.circle(0,4.84,y,0.056,0x73593b)
        }
        f.box(2.2,0,0.092,0.092,25,31.8,0xe8e5de)
        for dir in [f.u,-f.u,f.n,-f.n] {
            let face=Front(m,centre,dir)
            for h in [12.4,19.03,25.31] {
                face.box(0,4.56,9.36,0.22,h-0.16,h,0xc3b69e)
                face.box(0,4.555,9.28,0.15,h-0.23,h-0.16,0x857a69)
            }
            face.box(0,4.46,9.22,0.27,25.87,25.98,trim)
            window(face,0,4.56,12.76,13.97,1.09,3)
            if dir.x>0.9 || dir.y < -0.9 {dial(face)}
            if abs(dir.x)>0.9 {
                let s=dir.x>0 ? 1.0 : -1.0
                let end=s>0 ? 12.33:12.77, dx=s>0 ? 0.885:0.615
                window(face,dx,end,2.18,6.83,2.13,5)
                for j in [-1.0,1.0] {
                    face.box(dx+4.18*j,end+0.12,0.75,0.78,-0.65,8.9,stone)
                    for h in [0.56,3.8,6.3,8.9] {face.box(dx+4.18*j,end+0.12,0.85,0.92,h,h+0.17,trim)}
                    let p=v(face.point(dx+j*4.92,end+0.06),10.02), q=v(face.point(dx,end+0.06),11.91)
                    m.quad(p,q,q+V(0,0.26,0),p+V(0,0.26,0),trim)
                }
                face.panel(dx,end+0.055,0.16,9.89,10.87,0x4f4a44)
                let aisle=s>0 ? 10.06:7.32
                for i in 0..<5 {
                    let x = -6.48-Double(i)*4.2
                    window(face,s*x,4.14,8.59,10.16,0.68,2)
                    if i != 2 || s<0 {window(face,s*x,aisle,1.52,4.15,1.04,3)}
                    face.box(s*(x-1.95),aisle+0.09,0.54,0.59,-0.6,5.98,0xc4b79e)
                    for h in [0.68,3.52,5.98] {face.box(s*(x-1.95),aisle+0.1,0.65,0.68,h,h+0.14,trim)}
                }
                for i in 0..<12 {face.box(s*(-5.2-Double(i)*1.78),4.09,0.96,0.35,11.46,12.05,stone)}
                for x in (s>0 ? [8.05,12.95,17.85]:[7.6,11.6,15.6,19.6]) {
                    window(face,s*x,s>0 ? 3.91:4.57,2.18,5.48,s>0 ? 1.03:0.48,s>0 ? 3:1)
                }
            } else if dir.y>0 {
                window(face,0,25.22,2.2,6.53,2.12,5)
            } else {
                window(face,-8.56,5.77,2.2,6.27,2.21,5)
                window(face,9.34,4.12,2.2,6.27,2.04,5)
                for (x,z,w) in [(-8.1,5.77,8.52),(8.64,4.12,8.29)] {
                    face.box(x,z,w,0.28,9.80,9.98,0x897d6d)
                    face.box(x,z,w,0.32,9.98,10.16,trim)
                    face.box(x,z+0.07,w,0.13,7.44,7.56,0xaa9b85)
                }
            }
        }
        // Roadside stretch of the west churchyard boundary, ending before the gate.
        let start=town.churchyard.last!, end=town.churchyard[0]
        let wall=Front(m,start,end-start)
        let count=Int(ceil(distance(start,end)/0.23)), step=distance(start,end)/Double(count)
        for i in 0..<count {
            let x=(Double(i)+0.5)*step, p=wall.point(x,0)
            let base=survey.height(p)-m.offset
            m.weathered=true
            wall.box(x,0,step+0.002,0.36,base-0.18,base+0.84,0x837369)
            // Individual worn coping bricks over a continuous mortar bed.
            wall.box(x,0,step+0.002,0.398,base+0.83,base+0.926,0x998e7e)
            let wear=sin(43.1*Double(i))
            let depth=0.212+0.004*wear, top=base+0.949+0.005*wear
            let clay=[0x894e3d,0x90614e,0x764c40,0x915c4c,0x834f41,0x835949][i%6]
            let half=step*0.5-0.004
            let profile=[(-depth,base+0.84),(-depth,top-0.019),(-depth+0.018,top),
                         (depth-0.019,top),(depth,top-0.015),(depth,base+0.84)]
            for (a,b) in zip(profile,profile.dropFirst()) {
                let l=v(wall.point(x-half,a.0),a.1), r=v(wall.point(x+half,a.0),a.1)
                let j=v(wall.point(x-half,b.0),b.1), k=v(wall.point(x+half,b.0),b.1)
                m.quad(l,j,k,r,clay)
                m.tri(v(wall.point(x-half,0),base+0.84),j,l,clay)
                m.tri(v(wall.point(x+half,0),base+0.84),r,k,clay)
            }
            m.weathered=false
            if i%2==0 {registerChurchCover(p,0.2,0.95)}
        }
        // Figure 55 places the shaft on the pavement, outside the coping.
        let lamp=wall.point(1.45,0.34)
        let churchDatum=m.offset
        parkMesh(lamp,wall.u,material:.metal) {post in
            let iron=0x303935, rim=0x454c46
            func turned(_ z:Double,_ profile:[(Double,Double)],_ colour:Int) {
                for (a,b) in zip(profile,profile.dropFirst()) {
                    func point(_ i:Int,_ ring:(Double,Double))->V {
                        let t=Double(i)*Double.pi/8
                        return post.pos(ring.1*cos(t),z+ring.1*sin(t),ring.0)
                    }
                    for i in 0..<16 {
                        post.m.quad(point(i,a),point(i,b),point(i+1,b),point(i+1,a),colour)
                    }
                }
            }
            turned(0,[(0.08,0.105),(0.21,0.105),(0.26,0.08),(0.84,0.075),
                      (0.9,0.055),(4.38,0.039),(4.44,0.022)],iron)
            for y in [0.21,0.81,0.9,4.35] {
                let r=y>4 ? 0.057:0.095
                turned(0,[(y-0.032,r*0.68),(y-0.02,r),(y+0.02,r),(y+0.032,r*0.68)],rim)
            }
            // The arm bows towards the garden before returning over the path.
            func arm(_ i:Int)->V {
                let t=Double(i)/24, u=1-t
                let z = -0.02*u*u*t-1.42*u*t*t+0.12*t*t*t
                return post.pos(0,z,4.43+0.6*t+0.11*sin(t*Double.pi))
            }
            for i in 0..<24 {post.rod(arm(i),arm(i+1),0.022,iron,10)}
            turned(0.12,[(4.76,0.147),(4.81,0.147),(4.91,0.095),(4.96,0.036),
                          (5.06,0.025),(5.12,0)],iron)
            turned(0.12,[(4.75,0.157),(4.78,0.157),(4.79,0.14)],rim)
            post.m.contactFinish(.glass)
            turned(0.12,[(4.61,0),(4.64,0.073),(4.69,0.112),(4.76,0.126)],0xdedbc7)
        }
        m.offset=churchDatum
        registerChurchCover(lamp,0.105)
        // Illustrative churchyard markers, kept away from mapped paths and walls.
        let paths=town.roads.flatMap { road in
            zip(road.points,road.points.dropFirst()).filter {distance($0.0,centre)<170}
        }
        let stems=canopySamples.map{P($0.x,$0.y)}.filter{distance_squared($0,centre)<10000}
        // The closer rows are lower and more tightly spaced in figure 55.
        // Approximate their rhythm only. No names or inscriptions.
        let foreground:[(Double,Double,Double)] = [
            (-10.66,52.08,0.52),(-10.47,53.66,0.48),(-10.2,55.28,0.41),
            (-9.93,58.41,0.47),(-9.72,59.15,0.57),(-9.4,60.03,0.47),
            (-7.34,51.73,0.61),(-7.26,54.9,0.53),(-7.72,56.78,0.58),
            (-5.81,56.28,0.53),(-3.94,54.3,0.61),(-1.1,51.32,0.67)]
        let close=foreground.map{f.point($0.0,$0.1)}
        var markers=[(P,Double,Int,Int,Double)]()
        for (i,p) in close.enumerated() {
            markers.append((p,Double(i)*37,i+1,[1,3,0,0,1,5][i%6],foreground[i].2))
        }
        for i in -15...20 {for j in 0...18 {
            let seed=Double(i*437+j*173)
            if sin(seed)<(-0.57) {continue}
            let p=f.point(Double(i)*2.8+0.27*cos(seed),16+Double(j)*2.95+0.54*sin(seed))
            if close.contains(where:{distance_squared(p,$0)<1.44}) {continue}
            markers.append((p,seed,abs(i+j),abs(3*i+7*j)%6,0.75+0.3*cos(seed)))
        }}
        // Continue the rows seen on both sides of the eastern path.
        // Leave the church perimeter and the path junctions accessible.
        for i in 0..<13 {for j in -9...5 {
            let seed=Double(i*173+j*61+42)
            if sin(seed) < -0.47 {continue}
            let x=12.4+Double(i)*2.86+0.27*cos(seed)
            let z=Double(j)*2.73+0.31*sin(seed)
            if x<25.5 && abs(z)<8.5 {continue}
            let p=f.point(x,z)
            markers.append((p,seed,abs(i+j),abs(i*5+j*3)%6,0.772+0.252*cos(seed)))
        }}
        for (p,seed,index,kind,h) in markers {
            guard inside(p,town.churchyard) && distance(p,viewpoints[1].p)>2 else {continue}
            if stems.contains(where:{distance_squared(p,$0)<1.21}) {continue}
            let wallDistance=dot(p-start,wall.n)
            if dot(p-start,wall.u)>0 && wallDistance > -1.35 {continue}
            if paths.contains(where:{ a,b in
                let d=b-a, t=min(1,max(0,dot(p-a,d)/max(0.001,dot(d,d))))
                return distance_squared(p,a+t*d)<3.8
            }) {continue}
            let radius=0.26+0.05*sin(seed*3.1)
            parkMesh(p,f.n+f.u*0.21*sin(seed)) {marker in
                let m=marker.m, first=marker.m.vert.count
                m.weathered=true
                let tint=[0x86847d,0x93806a,0xb7b2a7,0x706f6b][index%4]
                marker.box(0,0,radius*2,0.16,-0.16,h,tint)
                if kind<4 {
                    let rise=kind==0 ? 0.075:0.19
                    func rim(_ k:Int,_ side:Double)->V {
                        let a=Double(k)*Double.pi/8
                        return v(marker.point(radius*cos(a),side*0.08),h+rise*sin(a))
                    }
                    for k in 0..<8 {
                        for side in [-1.0,1.0] {m.tri(v(marker.point(0,side*0.08),h),rim(k,side),rim(k+1,side),tint)}
                        m.quad(rim(k,-1),rim(k+1,-1),rim(k+1,1),rim(k,1),tint)
                    }
                } else {
                    marker.box(0,0,radius*1.52,0.14,h,h+0.09,tint)
                    marker.box(0,0,radius*2.35,0.34,-0.09,0.12,tint)
                }
                m.weathered=false
                // Subtle settlement about the foot. parkMesh indexes the
                // rotated triangles for impacts after this closure returns.
                let pivot=v(p,m.offset)
                let tilt=simd_quatd(angle:0.115*sin(seed*1.73),axis:v(marker.u,0))
                let list=simd_quatd(angle:0.063*sin(seed*2.7),axis:v(marker.n,0))
                let rotation=tilt*list
                for i in first..<m.vert.count {
                    let old=m.vert[i]
                    let pt=pivot+rotation.act(V(old.pos)-pivot)
                    let n=rotation.act(V(old.normal))
                    m.vert[i]=Vertex(pos:SIMD3<Float>(pt),normal:SIMD3<Float>(n),rgb:old.rgb,uv:old.uv)
                }
            }
            registerChurchCover(p,kind<4 ? radius:radius*1.175)
        }
        m.offset=churchDatum
    }
}

func checkChurch() {
    let c=StMary.porch
    func at(_ z:Double)->P {StMary.point(c,z)}
    var visit=Run(exploring:true)
    visit.position=at(16)
    visit.yaw=atan2(StMary.south.x,StMary.south.y)
    for _ in 0..<220 {_=visit.advance(Run.step,Controls(move:P(0,1)))}
    let depth=dot(visit.position-StMary.centre,StMary.south)
    print("Porch entry reached \(depth) m from crossing")
    precondition(depth<10.7 && depth>10.3 && world.clear(visit.position))
    precondition(!world.clear(StMary.point(c+1,12)) && !world.clear(StMary.point(c-1.7,13)))
    let eye=world.survey.point(at(15.8),1.67), inner=world.survey.point(at(11.25),1.67)
    precondition(world.unobstructed(eye,inner))
    let door=world.contact(eye,world.survey.point(at(8.7),1.67))!
    precondition(abs(dot(P(door.point.x,door.point.z)-StMary.centre,StMary.south)-10.06)<0.02)
    let ceiling=world.contact(inner,inner+V(0,5,0))!
    precondition(abs(ceiling.point.y-door.point.y-1.95)<0.5)
    let tower=world.contact(world.survey.point(StMary.centre,34),world.survey.point(StMary.centre,19))!
    precondition(abs(tower.point.y-world.survey.height(StMary.centre)-25.9)<0.5)
    let church=world.town.buildings.first{$0.id==StMary.id}!
    let datum=world.survey.height(church.points.reduce(P.zero,+)/Double(church.points.count))
    func depthAt(_ x:Double,_ h:Double)->Double {
        let start=v(StMary.point(x,7),datum+h)
        let hit=world.contact(start,v(StMary.point(x,3.5),datum+h))!
        return dot(P(hit.point.x,hit.point.z)-StMary.centre,StMary.south)
    }
    precondition(abs(depthAt(0,17.24)-4.729)<0.002)
    precondition(abs(depthAt(0,21.6)-4.55)<0.002)
    for x in [-1.39,1.39] {
        precondition(abs(depthAt(x,21.6)-4.4795)<0.002)
        for edge in [-0.45,0.45] {
            precondition((3.95...4.07).contains(depthAt(x+edge,21.6)))
            precondition(abs(depthAt(x+edge,21.1)-4.43)<0.002)
        }
    }
    precondition(abs(depthAt(0,26.51)-4.64)<0.002)
    precondition(world.unobstructed(v(StMary.point(1,7),datum+26.51),v(StMary.point(1,3.5),datum+26.51)))
    func eastHit(_ x:Double,_ z:Double,_ y:Double)->Double {
        let start=v(StMary.point(x,z),datum+y)
        let hit=world.contact(start,v(StMary.point(0,z),datum+y))!
        return dot(P(hit.point.x,hit.point.z)-StMary.centre,StMary.axis)
    }
    precondition(abs(eastHit(8,0,17.24)-4.729)<0.002)
    precondition(abs(eastHit(9,-5.34,16)-(5.1+1.81*cos(Double.pi/8)))<0.003)
    precondition(!world.clear(StMary.point(6.75,-5.34)))
    for s in [-1.0,1.0] {
        let z = -0.33+s*3.90
        precondition(abs(eastHit(25,z,1.87)-22.73)<0.003)
        precondition(abs(eastHit(25,z,4.71)-22.54)<0.003)
        precondition(!world.clear(StMary.point(22.8,z)))
    }
    let north=world.contact(v(StMary.point(0,-8),datum+17.24),v(StMary.point(0,0),datum+17.24))!
    precondition(abs(dot(P(north.point.x,north.point.z)-StMary.centre,StMary.south)+4.55)<0.002)
    print("Verified east dial, north wall, stair turret and both chancel buttresses")
    print("Validated south dial, recessed belfry, mullions, transoms and battlements")
    let wall=(world.town.churchyard.last!+world.town.churchyard[0])/2
    precondition(!world.clear(wall) && world.clear(StMary.point(-18.9,47.5)))
    let edge=normalize(world.town.churchyard[0]-world.town.churchyard.last!)
    let across=P(-edge.y,edge.x)
    let lamp=world.town.churchyard.last!+1.45*edge+0.34*across
    precondition(!world.clear(lamp) && world.clear(lamp+across*0.65))
    func strike(_ z:Double,_ h:Double)->SurfaceKind? {
        let p=v(lamp+across*z,world.survey.height(lamp)+h)
        return world.contact(p-v(edge,0)*0.45,p+v(edge,0)*0.45)?.material
    }
    precondition(strike(0,2.4) == .metal && strike(0.12,4.69) == .glass)
    precondition(strike(0.12,4.83) == .metal && strike(0,4.69)==nil)
    for t in [0.25,1.45,7,13,19] {
        let q=world.town.churchyard.last!+edge*t+across*0.5
        precondition(world.streetRise(q)==Streets.raised)
    }
    let marker=StMary.point(-9.93,58.41)
    let top=world.contact(world.survey.point(marker,1.4),world.survey.point(marker,0.1))!
    precondition(!world.clear(marker) && abs(top.point.y-world.survey.height(marker)-0.545)<0.002)
    print("Validated Church Road lamp shaft, lantern, shade and open arm")
    let hit=world.contact(world.survey.point(wall,2),world.survey.point(wall,0.2))!
    precondition(abs(hit.point.y-world.survey.height(wall)-0.95)<0.12)
    for t in world.canopySamples {
        let p=P(t.x,t.y)
        if distance_squared(p,StMary.centre)>10000 {continue}
        for (marker,_) in world.churchCover[PKey(floor(p/20))] ?? [] {
            if distance_squared(marker,wall)>110 {precondition(distance_squared(marker,p)>=1.21)}
        }
    }
    var eastern=Set<P>()
    for group in world.churchCover.values {
        for (p,_) in group {
            let d=p-StMary.centre
            if dot(d,StMary.axis)>24 && dot(d,StMary.south)<14.1 {eastern.insert(p)}
        }
    }
    precondition(eastern.count>45)
    var pathChecks=0
    for road in world.town.roads {
        for (a,b) in zip(road.points,road.points.dropFirst()) {
            let n=max(1,Int(ceil(distance(a,b)*4)))
            for i in 0..<n {
                let p=a+(b-a)*Double(i)/Double(n), d=p-StMary.centre
                if (25...46).contains(dot(d,StMary.axis)) && abs(dot(d,StMary.south))<22 {
                    precondition(world.clear(p))
                    pathChecks+=1
                }
            }
        }
    }
    precondition(pathChecks>100)
    print("Verified",eastern.count,"eastern markers and",pathChecks,"churchyard path samples")
    print("Validated St Mary’s porch route, bench, jamb, door, vault, tower, roadside wall and marker spacing")
}
