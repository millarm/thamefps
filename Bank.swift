import SceneKit
import simd

/// OSM way 950078058. Local +x points along the shop row toward No. 15.
enum Bank {
    static let id=950078058
    static let left=P(60.37,100.70), right=P(50.35,91.80)
    static let u=normalize(right-left), n=P(-u.y,u.x)
    static let centre=(left+right)/2, half=distance(left,right)/2
    static let sashes=[-5.0,-2.085,0.19,2.38,5.16]
    static let archX=4.78, radius=1.235, spring=2.57, depth=4.75
    static let west=archX-radius, east=archX+radius
    static func point(_ x:Double,_ z:Double)->P {centre+u*x+n*z}
    static func passage(_ p:P)->Bool {
        let q=p-centre
        return abs(dot(q,u)-archX)<radius && dot(q,n) <= 0 && dot(q,n) >= -depth
    }
    static func footprint(_ b:Building)->[P] {
        precondition(b.points[0]==left && b.points[1]==right)
        return [left,point(west,0),point(west,-depth),point(east,-depth),point(east,0)]+b.points.dropFirst()
    }
}

extension World {
    func bankFront(_ m:Batch,_ b:Building) {
        bankPlan=Bank.footprint(b)
        let ground=m.offset
        m.offset=survey.height(Bank.centre)
        defer {m.offset=ground}
        let f=Front(m,Bank.centre,Bank.u)
        let red=0x9e503d, deep=0x793d32, brick=0xa65440, buff=0xd4bf9e
        let stone=0xb9a68c, dark=0x2a292c, glass=0x344451, trim=0xe6dcc8
        let span=Bank.half, c=Bank.archX, r=Bank.radius, spring=Bank.spring, end = -Bank.depth
        func p(_ x:Double,_ z:Double,_ y:Double)->V {v(f.point(x,z),y)}
        func rect(_ a:Double,_ b:Double,_ z:Double,_ low:Double,_ high:Double,_ tint:Int) {
            f.panel((a+b)/2,z,b-a,low,high,tint)
        }
        let start=m.vert.count
        rect(-span,c-r,0,-0.6,8.05,red)
        rect(c+r,span,0,-0.6,8.05,red)
        // The masonry, vault and shut rear gate share triangles with shot traces.
        for j in 0..<32 {
            func rim(_ k:Int,_ z:Double)->V {
                let a=Double(k)*Double.pi/32
                return p(c+r*cos(a),z,spring+r*sin(a))
            }
            let a=rim(j,0),b=rim(j+1,0)
            m.quad(a,b,V(b.x,8.05,b.z),V(a.x,8.05,a.z),red)
            m.quad(a,b,rim(j+1,end),rim(j,end),0x58453a)
        }
        for x in [c-r,c+r] {m.wall(f.point(x,0),f.point(x,end),-0.42,spring,0x773f31)}
        rect(c-r,c+r,end,-0.52,4.1,0x25231f)
        // Transverse ridge and full-width front slope above the older fitted hip.
        let ridge=10.96
        for s in [-1.0,1.0] {
            let z=s<0 ? -6.48:0.0
            m.quad(p(-span,z,8.05),p(span,z,8.05),p(span,-3.22,ridge),p(-span,-3.22,ridge),0x514f57)
            m.tri(p(s*span,0,8.05),p(s*span,-3.22,ridge),p(s*span,-6.48,8.05),red)
            m.wall(f.point(s*span,0),f.point(s*span,-6.48),6.87,8.05,red)
        }
        rect(-span,span,-6.48,6.88,8.05,red)
        for side in [-1.0,1.0] {
            let x=side*3.48
            let profile:[P]=[P(0,11.86),P(0.75,11.42),P(0.66,11.30),P(0.66,10.72),P(0.89,10.53),P(1.47,10.53),P(1.47,10.19),P(1.83,10.12),P(1.99,9.97),P(2.12,9.70),P(2.34,9.48),P(2.61,9.40),P(2.61,8.03)]
            for s in [-1.0,1.0] {
                for (a,b) in zip(profile,profile.dropFirst()) {
                    let ax=x+a.x*s,bx=x+b.x*s
                    let l=p(ax,0.055,a.y),q=p(bx,0.055,b.y)
                    m.quad(l,q,p(bx,0.055,7.99),p(ax,0.055,7.99),red)
                    m.quad(l,q,p(bx,-0.33,b.y),p(ax,-0.33,a.y),stone)
                    m.quad(l,q,p(bx,-0.33,8),p(ax,-0.33,8),deep)
                    m.quad(p(ax,0.108,a.y),p(bx,0.108,b.y),p(bx,0.108,b.y+0.078),p(ax,0.108,a.y+0.078),buff)
                }
                m.quad(p(x+s*2.52,0,8.19),p(x,0,11.20),p(x,-3.38,11.20),p(x+s*2.52,-3.38,8.19),0x514f57)
            }
        }
        for i in stride(from:start,to:m.vert.count,by:3) {
            bankShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos)))
        }
        // Cut stone and brick wedge courses. A wider projecting keystone
        // distinguishes the crown of the arch from the radial joints.
        func voussoirs(_ x:Double,_ y:Double,_ radius:Double,_ thickness:Double,_ count:Int,_ z:Double) {
            f.arch(x,z,y,radius-0.035,radius-0.035,thickness+0.082,deep)
            for i in 0..<count {
                let key=i==count/2, d=z+(key ? 0.063:0.019)
                let outer=radius+thickness+(key ? 0.11:0)
                func pt(_ k:Double,_ dist:Double)->V {
                    let t=Double.pi*k/Double(count)
                    return p(x+dist*cos(t),d,y+dist*sin(t))
                }
                let a=Double(i)+0.021,b=Double(i+1)-0.021
                m.quad(pt(a,radius),pt(b,radius),pt(b,outer),pt(a,outer),key ? trim:i%2==0 ? buff:brick)
            }
        }
        func roundHead(_ x:Double,_ y:Double,_ w:Double,_ z:Double,_ tint:Int) {
            for i in 0..<24 {
                func arc(_ k:Int)->V {
                    let t=Double(k)*Double.pi/24
                    return p(x+w*cos(t),z,y+w*sin(t))
                }
                m.tri(p(x,z,y),arc(i),arc(i+1),tint)
            }
        }
        func rosette(_ x:Double,_ y:Double,_ z:Double) {
            f.circle(x,z,y,0.169,0x9c8062)
            for i in 0..<8 {
                let a=Double(i)*Double.pi/4
                f.circle(x+cos(a)*0.103,z+0.008,y+sin(a)*0.103,0.043,0xe2ccaa)
            }
            f.circle(x,z+0.016,y,0.06,stone)
        }
        for (a,b) in [(-6.66,-5.95),(-5.11,1.398),(2.882,3.54)] {
            f.box((a+b)/2,0.058,b-a,0.12,0.13,0.71,deep)
            f.box((a+b)/2,0.098,b-a,0.12,0.65,0.76,stone)
        }
        f.box(0,0.066,span*2,0.19,4.35,4.85,deep)
        f.box(0,0.108,9.42,0.158,4.38,4.83,stone)
        for y in [4.32,4.84,8.0] {f.box(0,0.117,span*2,0.153,y,y+0.058,0x795b49)}
        // Historic fascia as photographed in the council design code.
        for x in [-2.32,2.32] {f.sign("LLOYDS BANK",2.57,0.222,0.202,4.605,0x194439,x)}
        let probe=glazing.register(f,1.65,"13–14 Cornmarket")
        for (i,x) in [-4.94,-2.14,0.0,2.14,4.78].enumerated() {
            let outside=i==0 || i==4
            let w=outside ? r:0.741, y=outside ? spring:2.93
            voussoirs(x,y,w,0.324,outside ? 17:11,0.092)
            for s in [-1.0,1.0] {
                f.box(x+s*(w+0.12),0.065,0.236,0.13,0.13,y,brick)
                f.box(x+s*(w+0.137),0.122,0.304,0.167,y-0.18,y+0.012,stone)
            }
            if !outside {
                let door=i==3, low=door ? 0.16:1.04
                f.panel(x,0.06,2*w,low,y,dark)
                f.panel(x,0.077,w*1.79,low+0.08,y-0.1,door ? 0x362a23:glass)
                roundHead(x,y,w,0.061,dark)
                roundHead(x,y,w-0.1,0.073,glass)
                f.arch(x,0.09,y,0.286,0.286,0.042,dark)
                for s in [-1.0,1.0] {
                    let t=V(0.023*Bank.u.x,0,0.023*Bank.u.y)
                    let a=p(x+0.21*s,0.107,y+0.2),b=p(x+0.47*s,0.107,y+0.47)
                    m.quad(a-t,a+t,b+t,b-t,dark)
                }
                if door {
                    for s in [-1.0,1.0] {
                        for y0 in [0.35,1.46] {
                            f.panel(x+s*0.306,0.099,0.487,y0,y0+0.97,0x211c1a)
                            f.panel(x+s*0.306,0.107,0.416,y0+0.04,y0+0.93,0x453126)
                        }
                        f.box(x+s*0.119,0.179,0.038,0.071,1.03,1.38,0xc3a372)
                    }
                    f.box(x,0.24,1.54,0.48,0.01,0.22,stone)
                } else {
                    glazing.pane(probe,f,x,1.302,low+0.09,y-0.1)
                    f.box(x,0.122,w*2.08,0.201,low-0.09,low+0.013,stone)
                }
            }
            if i==0 {
                for s in [-1.0,1.0] {
                    let cx=x+s*0.59, lo=s<0 ? 0.16:1.11
                    f.panel(cx,0.056,0.824,lo,2.446,dark)
                    roundHead(cx,2.446,0.412,0.065,dark)
                    voussoirs(cx,2.446,0.414,0.158,9,0.081)
                    if s>0 {glazing.pane(probe,f,cx,0.73,lo+0.065,2.409)}
                }
            }
            let sx=Bank.sashes[i], sy=6.977
            let width=i==2 ? 0.844:1.185
            f.panel(sx,0.058,width+0.15,5.25,sy,0x4c403b)
            f.panel(sx,0.081,width,5.32,sy,trim)
            f.panel(sx,0.096,width-0.125,5.38,sy-0.08,glass)
            f.box(sx,0.116,width,0.05,6.14,6.195,trim)
            f.box(sx,0.137,width+0.23,0.251,5.216,5.335,stone)
            if i==2 {f.box(sx,0.12,1.08,0.16,sy,sy+0.24,buff)}
            else {
                roundHead(sx,sy,width/2+0.038,0.067,buff)
                voussoirs(sx,sy,width/2+0.042,0.305,11,0.092)
                rosette(sx,sy+0.27,0.17)
                for s in [-1.0,1.0] {
                    f.box(sx+s*0.88,0.111,0.24,0.141,6.14,sy,deep)
                    f.box(sx+s*0.88,0.137,0.274,0.155,6.11,6.37,stone)
                }
            }
        }
        for (i,x) in Bank.sashes.enumerated() {
            glazing.pane(probe,f,x,i==2 ? 0.704:1.04,5.384,6.886)
        }
        for s in [-1.0,1.0] {
            let x=s*3.48
            f.box(x,0.093,0.21,0.126,7.99,10.64,deep)
            f.box(x,0.097,1.18,0.134,10.36,11.38,brick)
            for k in [-1.0,1.0] {
                f.box(x+k*1.41,0.128,0.18,0.232,8.05,10.58,deep)
                f.box(x+k*1.41,0.141,0.23,0.254,10.55,10.69,stone)
            }
            f.circle(x,0.19,9.28,0.544,deep)
            for i in 0..<16 {
                func ray(_ j:Int,_ size:Double)->V {
                    let a=Double(j)*Double.pi/8
                    return p(x+cos(a)*size,0.197,9.28+sin(a)*size)
                }
                m.quad(ray(i,0.266),ray(i+1,0.266),ray(i+1,0.508),ray(i,0.508),i%2==0 ? buff:red)
            }
            f.circle(x,0.206,9.28,0.276,0x211c1b)
            f.circle(x,0.213,9.28,0.229,glass)
            for k in [-1.0,1.0] {
                let t=v(Bank.u*0.019,0)
                let a=p(x-0.179,0.225,9.28+k*0.18),b=p(x+0.179,0.225,9.28-k*0.18)
                m.quad(a-t,a+t,b+t,b-t,stone)
            }
            f.box(s*5.96,-3.02,0.562,0.84,8.16,11.73,red)
            f.box(s*5.96,-3.02,0.67,0.96,11.59,11.83,deep)
            for k in [-0.19,0.19] {f.box(s*5.96,-3.02+k,0.218,0.202,11.81,12.19,0x924e39)}
            f.box(s*1.14,0.238,0.073,0.098,0.12,5.38,dark)
            f.box(s*0.82,0.212,0.077,0.095,5.64,8.14,dark)
            let a=p(s*1.14,0.231,5.36),b=p(s*0.82,0.231,5.66),t=V(0,0.058,0)
            m.quad(a-t,b-t,b+t,a+t,dark)
            f.box(s*(span-0.065),0.103,0.111,0.127,0,8.0,dark)
        }
        let ribs=m.vert.count
        for s in [-1.0,1.0] {
            f.box(c+s*(r-0.045),end/2,0.09,-end,0.07,0.39,0x433832)
            for d in [-0.28,-2.36,-4.57] {
                f.box(c+s*(r-0.051),d,0.102,0.22,0.14,spring,0x65372c)
                f.box(c+s*(r-0.085),d,0.17,0.274,spring-0.146,spring,0x76614b)
            }
        }
        for d in [-0.28,-2.36,-4.57] {
            f.arch(c,d,spring,r-0.11,r-0.11,0.137,0x604634)
            f.arch(c,d-0.15,spring,r-0.11,r-0.11,0.137,0x604634)
            for j in 0..<24 {
                func vault(_ k:Int,_ z:Double)->V {
                    let a=Double(k)*Double.pi/24
                    return p(c+cos(a)*(r-0.11),z,spring+sin(a)*(r-0.11))
                }
                m.quad(vault(j,d),vault(j+1,d),vault(j+1,d-0.15),vault(j,d-0.15),0x433126)
            }
        }
        // The narrow pier faces can obstruct the weapon even when the
        // centre of the optic has a clear line through the passage.
        for i in stride(from:ribs,to:m.vert.count,by:3) {
            bankShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos)))
        }
        // Terracotta console brackets and projecting keystones below the attic.
        for x in [-6.25,-3.49,-0.97,1.27,3.75,6.31] {
            f.box(x,0.139,0.29,0.156,6.1,7.87,deep)
            f.box(x,0.19,0.31,0.165,6.24,6.51,stone)
            for k in -2...2 {
                f.panel(x+Double(k)*0.051,0.277,0.022,6.27,6.47,0x776451)
            }
            f.box(x,0.177,0.387,0.206,6.5,6.59,buff)
            f.box(x,0.162,0.343,0.186,7.84,8.0,stone)
        }
        for x in [-4.94,-2.14,0.0,2.14,4.78] {
            let outer=abs(x)>3, y=outer ? spring+r:2.93+0.741
            f.box(x,0.175,0.17,0.096,y+0.015,y+0.386,stone)
            f.circle(x,0.231,y+0.26,0.066,0x89745d)
            f.circle(x,0.238,y+0.26,0.041,buff)
        }
        // Darken the sheltered passage and the lower masonry with a gradient.
        // Floor shading is baked in contactMap.
        for i in start..<m.vert.count {
            let vert=m.vert[i], pos=V(vert.pos)
            let local=P(pos.x,pos.z)-Bank.centre
            let depth=max(0,-dot(local,Bank.n))
            let inVault=abs(dot(local,Bank.u)-c)<r+0.05 && pos.y-m.offset<4.2
            let floor=max(0,1-(pos.y-m.offset)/3.3)
            let shade=Float(max(0.31,1-floor*0.074-(inVault ? min(0.56,depth*0.17):0)))
            if shade<1 {
                m.vert[i]=Vertex(pos:vert.pos,normal:vert.normal,rgb:vert.rgb*shade,uv:vert.uv)
            }
        }
        // A short, shaded carriageway. The internal boundary is an estimate.
        for j in 0..<16 {
            let x=c-r+(Double(j)+0.5)*r/8
            f.panel(x,end+0.018,r/8-0.009,0,3.98,j%3==0 ? 0x3e3731:0x38332e)
        }
        for y in [0.42,1.49,2.52] {f.box(c,end+0.05,2*r,0.071,y,y+0.106,0x181a1b)}
        f.box(c,end+0.063,0.062,0.115,0,3.8,0x171719)
        // surface() uses absolute elevations, unlike the façade batch.
        m.offset=0
        surface([f.point(c-r,0),f.point(c-r,end),f.point(c+r,end),f.point(c+r,0)],0.163,0x57534c)
    }

    /// Two short edges make up the slightly bowed front of number 15.
    /// The shop windows follow those edges. The upper render bridges them.
    func petFront(_ f:Front,_ width:Double,_ h:Double,_ ground:Double) {
        let base=survey.height(f.origin)-ground
        let paint=0xe5e1d8, dark=0x21242a, teal=0x569881
        let probe=glazing.register(f,base+1.5,"Petcare")
        f.box(0,0.052,width,0.112,base-0.24,base+3.46,dark)
        for k in [-1.0,1.0] {
            let x=width*0.246*k
            f.panel(x,0.132,width*0.449,base+0.424,base+2.17,0x263336)
            glazing.pane(probe,f,x,width*0.445,base+0.43,base+2.165)
            f.box(x,0.178,width*0.465,0.18,base+0.3,base+0.413,0x4c4947)
        }
        guard f.origin.x>48 else {return}
        let a=P(50.35,91.8),b=P(45.46,87.03),face=Front(f.m,(a+b)/2,normalize(b-a))
        let m=f.m, length=distance(a,b), half=length/2
        let start=m.vert.count
        m.offset=survey.height(face.origin)
        defer {m.offset=ground}
        func p(_ x:Double,_ z:Double,_ y:Double)->V {v(face.point(x,z),y)}
        face.box(0,-0.072,length,0.46,3.35,8.05,paint)
        m.quad(p(-half,0.25,8.05),p(half,0.25,8.05),p(half,-3.22,9.52),p(-half,-3.22,9.52),0x514f57)
        m.quad(p(-half,-3.22,9.52),p(half,-3.22,9.52),p(half,-6.14,7.36),p(-half,-6.14,7.36),0x514f57)
        face.panel(0,-6.14,length,h-0.24,7.37,paint)
        for s in [-1.0,1.0] {
            let x=half*s
            m.tri(p(x,0.25,8.05),p(x,-3.22,9.52),p(x,-6.14,7.36),paint)
            m.quad(p(x,0.25,8.05),p(x,-6.14,7.36),p(x,-6.14,h-0.24),p(x,0.25,h-0.24),paint)
        }
        for i in stride(from:start,to:m.vert.count,by:3) {
            petShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos)))
        }
        face.box(0,0.24,length,0.14,7.98,8.09,0x423e39)
        face.box(half-0.43,-2.61,0.619,0.76,8.53,10.36,0x94897c)
        face.box(half-0.43,-2.61,0.758,0.91,10.26,10.46,0x514841)
        face.box(0,0.23,length,0.26,2.21,3.34,dark)
        face.box(0,0.191,length,0.398,3.28,3.418,0x453e39)
        face.sign("Petcare",3.42,0.497,0.373,2.637,teal)
        face.circle(0,0.38,3.083,0.119,teal)
        for k in [-0.12,0,0.12] {face.circle(k,0.387,3.231-abs(k)*0.43,0.054,teal)}
        face.box(0,0.208,4.27,0.147,5.86,6.41,0x2d3051)
        face.sign("Petcare",2.5,0.305,0.292,6.124,teal)
        for side in [-1.0,1.0] {
            let x=side*1.52
            face.circle(x,0.299,6.114,0.105,teal)
            for k in [-0.104,0,0.104] {face.circle(x+k,0.301,6.255-abs(k)*0.43,0.039,teal)}
            face.box(x,0.177,1.23,0.139,6.48,7.78,0xbfb9af)
            face.panel(x,0.251,1.15,6.51,7.748,0xf2eee6)
            face.panel(x,0.265,1.01,6.592,7.652,0x344451)
            face.panel(x,0.28,1.12,7.13,7.19,paint)
            face.box(x,0.242,1.37,0.196,6.415,6.52,0xa99e91)
        }
        face.box(0,0.181,2.72,0.148,3.81,5.55,0xd1cdc6)
        for x in [-0.849,0,0.849] {
            face.panel(x,0.266,0.806,3.86,5.48,0xf4eee2)
            face.panel(x,0.276,0.712,3.925,5.41,0x344451)
            face.panel(x,0.287,0.767,5.035,5.103,paint)
        }
        face.box(0,0.243,2.88,0.22,3.734,3.839,0xb6ac9c)
    }

}

func checkBank() {
    precondition(world.bankPlan.count==12 && world.bankShell.count>150)
    let centre=Bank.archX
    for i in -19...20 {precondition(world.clear(Bank.point(centre,Double(i)*0.215)))}
    precondition(!world.clear(Bank.point(centre,-4.62)))
    precondition(!world.clear(Bank.point(centre-1.18,-2)))
    precondition(!world.clear(Bank.point(2.14,-0.01)))
    let eye=world.survey.point(Bank.point(centre,1.81),1.71)
    let inside=world.survey.point(Bank.point(centre,-2.55),1.71)
    precondition(world.unobstructed(eye,inside))
    let gate=world.contact(eye,world.survey.point(Bank.point(centre,-6),1.71))!
    precondition(abs(dot(P(gate.point.x,gate.point.z)-Bank.centre,Bank.n)+Bank.depth)<0.002)
    let vault=world.contact(inside,inside+V(0,5,0))!
    precondition(abs(vault.point.y-world.survey.height(Bank.centre)-Bank.radius-Bank.spring)<0.002)
    let ribEye=world.survey.point(Bank.point(centre,-2.43),1.71)
    let rib=world.contact(ribEye,ribEye+V(0,5,0))!
    precondition(abs(vault.point.y-rib.point.y-0.11)<0.002)
    let edge=world.survey.point(Bank.point(Bank.east-0.052,0.64),1.71)
    let pier=world.contact(edge,edge-v(Bank.n*2,0))!
    precondition(abs(distance(edge,pier.point)-0.81)<0.002)
    let gable=world.contact(v(Bank.point(3.48,3),10),v(Bank.point(3.48,-1),10))
    precondition(gable != nil)
    var visit=Run(exploring:true)
    visit.position=Bank.point(centre,1.6)
    visit.yaw=atan2(Bank.n.x,Bank.n.y)
    for _ in 0..<200 {_=visit.advance(Run.step,Controls(move:P(0,1)))}
    precondition(dot(visit.position-Bank.centre,Bank.n)<(-4.3) && world.clear(visit.position))
    let shopCentre=P(47.905,89.415),shopNormal=normalize(P(4.77,-4.89))
    let ridge=shopCentre-shopNormal*3.22
    let top=world.contact(v(ridge,16),v(ridge,4))!
    precondition(abs(top.point.y-world.survey.height(shopCentre)-9.52)<0.002)
    let refuge=P(63.03,87.91),axis=normalize(P(72,95.02)-P(50.5,75.3))
    precondition(world.clear(refuge))
    for sign in [-1.0,1.0] {precondition(!world.clear(refuge+axis*(sign*1.85)))}
    print("Validated Cornmarket carriage passage, side piers, rear gate, vault and gable")
}

extension World {
    /// Unmarked crossing with a refuge, OSM node 1133965976.
    func bankIsland() {
        let centre=P(63.03,87.91), along=normalize(P(72,95.02)-P(50.5,75.3))
        let across=P(-along.y,along.x)
        for side in [-1.0,1.0] {
            let base=centre+along*(1.85*side)
            let m=tile(base)
            let f=Front(m,base,-across*side)
            var kerb=[P]()
            for i in 0..<24 {
                let t=Double(i)*Double.pi/12
                kerb.append(f.point(0.58*cos(t),sin(t)*0.82))
            }
            surface(kerb,0.188,0xb7af9e)
            for (a,b) in edges(kerb) {
                m.quad(survey.point(a,0.05),survey.point(b,0.05),survey.point(b,0.188),survey.point(a,0.188),0x797267)
            }
            m.offset=survey.height(base)+0.188
            f.box(0,0,0.38,0.295,0,0.16,0x262525)
            f.box(0,0,0.31,0.18,0.14,1.15,0x262525)
            f.box(0,0.08,0.403,0.078,0.2,1.125,0xf6b225)
            f.circle(0,0.129,0.899,0.182,0xf4eee2)
            f.circle(0,0.136,0.899,0.165,0x17569f)
            func arrow(_ x:Double,_ y:Double)->V {v(f.point(x,0.145),0.899+y)}
            m.quad(arrow(0.096,0.064),arrow(0.064,0.096),arrow(-0.085,-0.053),arrow(-0.053,-0.085),0xf5ebd7)
            m.tri(arrow(-0.094,-0.094),arrow(0.04,-0.094),arrow(-0.094,0.04),0xf5ebd7)
            m.offset=0
            obstacles.append((base,0.24))
            addCover(base,0.24,1.34)
        }
    }
}
