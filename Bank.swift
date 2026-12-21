import SceneKit
import simd

/// OSM way 950078058. Local +x points along the shop row toward No. 15.
enum Bank {
    static let id=950078058
    static let left=P(60.37,100.70), right=P(50.35,91.80)
    static let u=normalize(right-left), n=P(-u.y,u.x)
    static let centre=(left+right)/2, half=distance(left,right)/2
    static let sashes=[-5.0,-2.085,0.19,2.38,5.16]
    // Figure 8 of the design code, back-projected at the outer arch courses.
    static let arches=[-4.91,-1.96,0.19,2.36,5.14]
    static let gables=[-3.55,3.64]
    static let archX=arches[4], radius=1.235, spring=2.57, depth=4.75
    static let west=archX-radius, east=archX+radius
    static func point(_ x:Double,_ z:Double)->P {centre+u*x+n*z}
    // The party wall recedes 1.60 m along the frontage in 11.76 m.
    // Allow a slightly shallower skew for the unsurveyed inner lining.
    static let party=P(43.74,101.66)
    static func aisle(_ z:Double)->Double {archX+z*0.095}
    static func passage(_ p:P)->Bool {
        let q=p-centre
        return abs(dot(q,u)-aisle(dot(q,n)))<radius && dot(q,n) <= 0 && dot(q,n) >= -depth
    }
    static func footprint(_ b:Building)->[P] {
        precondition(b.points[0]==left && b.points[1]==right)
        let back=aisle(-depth)
        precondition(b.points[2]==party && inside(point(back+radius+0.12,-depth),b.points))
        return [left,point(west,0),point(back-radius,-depth),point(back+radius,-depth),point(east,0)]+b.points.dropFirst()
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
        let back=Bank.aisle(end)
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
                return p(Bank.aisle(z)+r*cos(a),z,spring+r*sin(a))
            }
            let a=rim(j,0),b=rim(j+1,0)
            m.quad(a,b,V(b.x,8.05,b.z),V(a.x,8.05,a.z),red)
            m.quad(a,b,rim(j+1,end),rim(j,end),0x58453a)
        }
        for x in [c-r,c+r] {m.wall(f.point(x,0),f.point(x-c+back,end),-0.42,spring,0x773f31)}
        rect(back-r,back+r,end,-0.52,4.1,0x25231f)
        // Transverse ridge and full-width front slope above the older fitted hip.
        let ridge=10.96
        for s in [-1.0,1.0] {
            let z=s<0 ? -6.48:0.0
            m.quad(p(-span,z,8.05),p(span,z,8.05),p(span,-3.22,ridge),p(-span,-3.22,ridge),0x514f57)
            m.tri(p(s*span,0,8.05),p(s*span,-3.22,ridge),p(s*span,-6.48,8.05),red)
            m.wall(f.point(s*span,0),f.point(s*span,-6.48),6.87,8.05,red)
        }
        rect(-span,span,-6.48,6.88,8.05,red)
        for x in Bank.gables {
            let profile:[P]=[P(0,11.86),P(0.84,11.42),P(0.73,11.30),P(0.73,10.72),P(0.89,10.53),P(1.47,10.53),P(1.47,10.19),P(1.69,10.17),P(1.84,10.12),P(1.96,10.03),P(2.04,9.91),P(2.13,9.72),P(2.24,9.57),P(2.37,9.48),P(2.49,9.44),P(2.61,9.43),P(2.61,8.03)]
            for s in [-1.0,1.0] {
                for (a,b) in zip(profile,profile.dropFirst()) {
                    let ax=x+a.x*s,bx=x+b.x*s
                    let l=p(ax,0.055,a.y),q=p(bx,0.055,b.y)
                    m.quad(l,q,p(bx,0.055,7.99),p(ax,0.055,7.99),red)
                    m.quad(l,q,p(bx,-0.33,b.y),p(ax,-0.33,a.y),stone)
                    m.quad(l,q,p(bx,-0.33,8),p(ax,-0.33,8),deep)
                    m.quad(p(ax,0.108,a.y+0.078),p(bx,0.108,b.y+0.078),p(bx,-0.33,b.y+0.078),p(ax,-0.33,a.y+0.078),stone)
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
            // Carved fan panels flank a raised flower in the tympanum.
            let base=y-0.246
            f.arch(x,z,base,0.536,0.504,0.047,0x927c63)
            f.arch(x,z+0.011,base,0.49,0.46,0.043,trim)
            f.box(x,z,1.21,0.095,base-0.063,base+0.015,stone)
            for s in [-1.0,1.0] {
                let a=p(x+s*0.246,z+0.012,base+0.058)
                let b=p(x+s*0.464,z+0.012,base+0.058)
                let c=p(x+s*0.324,z+0.012,base+0.314)
                m.tri(a,b,c,0x8e785f)
                let d=p(x+s*0.332,z+0.052,base+0.128)
                m.tri(a,b,d,buff);m.tri(a,c,d,stone);m.tri(b,c,d,trim)
            }
            f.circle(x,z+0.012,y,0.224,stone)
            f.circle(x,z+0.018,y,0.196,0x79614b)
            func petal(_ i:Double,_ radius:Double,_ depth:Double)->V {
                let a=i*Double.pi/5
                return p(x+cos(a)*radius,z+depth,y+sin(a)*radius)
            }
            for i in 0..<10 {
                let a=Double(i)
                let l=petal(a-0.4,0.12,0.021),r=petal(a+0.4,0.12,0.021)
                let tip=petal(a,0.188,0.033),root=petal(a,0.031,0.035),mid=petal(a,0.133,0.079)
                m.tri(l,tip,mid,buff);m.tri(mid,tip,r,stone)
                m.tri(l,mid,root,trim);m.tri(mid,r,root,buff)
            }
            f.circle(x,z+0.083,y,0.051,trim)
        }
        for (a,b) in [(-6.66,-5.92),(-5.08,1.619),(3.101,Bank.west)] {
            f.box((a+b)/2,0.058,b-a,0.12,0.13,0.71,deep)
            f.box((a+b)/2,0.098,b-a,0.12,0.65,0.76,stone)
        }
        f.box(0,0.066,span*2,0.19,4.35,4.85,deep)
        f.box(0,0.108,9.42,0.158,4.38,4.83,stone)
        for y in [4.32,4.84,8.0] {f.box(0,0.117,span*2,0.153,y,y+0.058,0x795b49)}
        // Historic fascia as photographed in the council design code.
        for x in [-2.01,2.39] {f.sign("LLOYDS BANK",2.57,0.222,0.202,4.605,0x194439,x)}
        let probe=glazing.register(f,1.65,"13–14 Cornmarket")
        for (i,x) in Bank.arches.enumerated() {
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
                f.panel(x,0.077,w*1.79,low+0.08,y-0.1,door ? 0x161b1c:glass)
                roundHead(x,y,w,0.061,dark)
                roundHead(x,y,w-0.1,0.073,glass)
                f.arch(x,0.09,y,0.286,0.286,0.042,dark)
                for s in [-1.0,1.0] {
                    let t=V(0.023*Bank.u.x,0,0.023*Bank.u.y)
                    let a=p(x+0.21*s,0.107,y+0.2),b=p(x+0.47*s,0.107,y+0.47)
                    m.quad(a-t,a+t,b+t,b-t,dark)
                }
                if door {
                    bankDoors(f,x,probe)
                } else {
                    bankDisplay(f,x,i==2)
                    bankPane(probe,f,x,1.302,low+0.09,y-0.1)
                    f.box(x,0.122,w*2.08,0.201,low-0.09,low+0.013,stone)
                }
            }
            if i==0 {
                for s in [-1.0,1.0] {
                    let cx=x+s*0.59, lo=s<0 ? 0.16:1.11
                    f.panel(cx,0.056,0.824,lo,2.446,dark)
                    roundHead(cx,2.446,0.412,0.065,dark)
                    voussoirs(cx,2.446,0.414,0.158,9,0.081)
                    if s>0 {bankPane(probe,f,cx,0.73,lo+0.065,2.409)}
                }
            }
            let sx=Bank.sashes[i], sy=6.977
            let width=i==2 ? 0.844:1.185
            f.panel(sx,0.058,width+0.15,5.25,sy,0x4c403b)
            f.panel(sx,0.081,width,5.32,sy,trim)
            f.panel(sx,0.096,width-0.125,5.38,sy-0.08,glass)
            // Project the meeting rail and stiles beyond the reflective surface.
            f.box(sx,0.188,width,0.049,6.14,6.192,trim)
            f.box(sx,0.18,width,0.046,5.339,5.403,trim)
            for side in [-1.0,1.0] {
                f.box(sx+side*(width/2-0.035),0.148,0.071,0.103,5.36,sy,trim)
            }
            f.box(sx,0.137,width+0.23,0.251,5.216,5.335,stone)
            if i==2 {f.box(sx,0.12,1.08,0.16,sy,sy+0.24,buff)}
            else {
                roundHead(sx,sy,width/2+0.038,0.067,buff)
                voussoirs(sx,sy,width/2+0.042,0.305,11,0.092)
                rosette(sx,sy+0.286,0.17)
                for s in [-1.0,1.0] {
                    f.box(sx+s*0.88,0.111,0.24,0.141,6.14,sy,deep)
                    f.box(sx+s*0.88,0.137,0.274,0.155,6.11,6.37,stone)
                }
            }
        }
        for (i,x) in Bank.sashes.enumerated() {
            bankPane(probe,f,x,i==2 ? 0.704:1.04,5.384,6.886)
        }
        for x in Bank.gables {
            let s:Double=x<0 ? -1:1
            // Stepped pediment, paired stone shoulders and the brick attic spine.
            f.box(x,0.093,0.21,0.126,7.99,11.33,deep)
            for k in [-1.0,1.0] {
                let a=x+k*0.81
                m.quad(p(x,0.192,11.92),p(a,0.192,11.50),p(a,0.192,11.34),p(x,0.192,11.76),buff)
                m.quad(p(x,0.192,11.76),p(a,0.192,11.34),p(a,0.095,11.34),p(x,0.095,11.76),0x89705c)
                let j=x+k*0.643
                f.box(j,0.126,0.149,0.131,10.58,11.39,stone)
                f.box(j,0.144,0.234,0.171,11.21,11.35,buff)
                f.box(j,0.137,0.197,0.152,10.54,10.68,buff)
            }
            f.box(x,0.097,1.18,0.134,10.36,11.38,brick)
            for k in [-1.0,1.0] {
                f.box(x+k*1.41,0.128,0.18,0.232,8.05,10.58,deep)
                f.box(x+k*1.41,0.141,0.23,0.254,10.55,10.69,stone)
            }
            let eye=x<0 ? 9.38:9.45
            f.circle(x,0.19,eye,0.544,deep)
            for i in 0..<16 {
                func ray(_ j:Int,_ size:Double)->V {
                    let a=Double(j)*Double.pi/8
                    return p(x+cos(a)*size,0.197,eye+sin(a)*size)
                }
                m.quad(ray(i,0.266),ray(i+1,0.266),ray(i+1,0.508),ray(i,0.508),i%2==0 ? buff:red)
            }
            f.circle(x,0.206,eye,0.276,0x211c1b)
            f.circle(x,0.213,eye,0.229,glass)
            for k in [-1.0,1.0] {
                let t=v(Bank.u*0.019,0)
                let a=p(x-0.179,0.225,eye+k*0.18),b=p(x+0.179,0.225,eye-k*0.18)
                m.quad(a-t,a+t,b+t,b-t,stone)
            }
            f.box(x,0.17,0.339,0.165,8.05,eye-0.503,stone)
            for k in -1...1 {
                f.box(x+Double(k)*0.086,0.254,0.041,0.037,8.119,eye-0.565,0x826a56)
            }
            f.box(x,0.205,0.407,0.168,8.016,8.122,buff)
            f.box(s*5.96,-3.02,0.562,0.84,8.16,11.73,red)
            f.box(s*5.96,-3.02,0.67,0.96,11.59,11.83,deep)
            for k in [-0.19,0.19] {f.box(s*5.96,-3.02+k,0.218,0.202,11.81,12.19,0x924e39)}
            // The right downpipe runs to the left of the plaque, with
            // the bend above the fascia. Keep its barrel clear of the sign.
            let pipe=m.vert.count, x=s>0 ? 1.153:-0.9, upper=0.19+s*0.82
            let a=p(x,0.248,5.36), b=p(upper,0.248,5.66)
            f.rod(p(x,0.248,0.126),a,0.046,dark,10)
            f.rod(a,b,0.046,dark,10)
            f.rod(b,p(upper,0.248,8.14),0.046,dark,10)
            for h in [0.46,2.184,4.117,5.325,5.695,7.77] {
                let cx=h<5.5 ? x:upper
                f.rod(p(cx,0.248,h-0.034),p(cx,0.248,h+0.034),0.058,0x222226,10)
                f.box(cx,0.13,0.048,0.206,h-0.019,h+0.019,dark)
            }
            bankDetails.append(CornerPart(m,pipe,.metal))
            f.box(s*(span-0.065),0.103,0.111,0.127,0,8.0,dark)
        }
        let ribs=m.vert.count
        func lining(_ x:Double,_ z:Double,_ width:Double,_ depth:Double,_ y:Double,_ top:Double,_ tint:Int) {
            func corner(_ i:Double,_ j:Double)->P {
                let d=z+j*depth/2
                return f.point(Bank.aisle(d)+x+i*width/2,d)
            }
            let a=corner(-1,-1), b=corner(-1,1), e=corner(1,-1), g=corner(1,1)
            for (p,q) in [(a,b),(b,g),(g,e),(e,a)] {m.wall(p,q,y,top,tint)}
            m.quad(v(a,top),v(b,top),v(g,top),v(e,top),tint)
            m.quad(v(e,y),v(g,y),v(b,y),v(a,y),tint)
        }
        for s in [-1.0,1.0] {
            lining(s*(r-0.045),end/2,0.09,-end,0.07,0.39,0x433832)
            for d in [-0.28,-2.36,-4.57] {
                lining(s*(r-0.051),d,0.102,0.22,0.14,spring,0x65372c)
                lining(s*(r-0.085),d,0.17,0.274,spring-0.146,spring,0x76614b)
            }
        }
        for d in [-0.28,-2.36,-4.57] {
            for z in [d,d-0.15] {f.arch(Bank.aisle(z),z,spring,r-0.11,r-0.11,0.137,0x604634)}
            for j in 0..<24 {
                func vault(_ k:Int,_ z:Double)->V {
                    let a=Double(k)*Double.pi/24
                    return p(Bank.aisle(z)+cos(a)*(r-0.11),z,spring+sin(a)*(r-0.11))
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
        for x in Bank.arches {
            let outer=abs(x)>3, y=outer ? spring+r:2.93+0.741
            f.box(x,0.175,0.214,0.096,y+0.015,y+0.415,stone)
            for k in -1...1 {
                f.panel(x+Double(k)*0.059,0.226,0.023,y+0.037,y+0.204,0x776451)
            }
            f.box(x,0.194,0.248,0.107,y+0.359,y+0.409,buff)
            f.circle(x,0.231,y+0.26,0.066,0x89745d)
            f.circle(x,0.238,y+0.26,0.041,buff)
        }
        // Darken the sheltered passage and the lower masonry with a gradient.
        // Floor shading is baked in contactMap.
        for i in start..<m.vert.count {
            let vert=m.vert[i], pos=V(vert.pos)
            let local=P(pos.x,pos.z)-Bank.centre
            let depth=max(0,-dot(local,Bank.n))
            let inVault=abs(dot(local,Bank.u)-Bank.aisle(-depth))<r+0.05 && pos.y-m.offset<4.2
            let floor=max(0,1-(pos.y-m.offset)/3.3)
            let shade=Float(max(0.31,1-floor*0.074-(inVault ? min(0.56,depth*0.17):0)))
            if shade<1 {
                m.vert[i]=Vertex(pos:vert.pos,normal:vert.normal,rgb:vert.rgb*shade,uv:vert.uv)
            }
        }
        // A short, shaded carriageway. The internal boundary is an estimate.
        for j in 0..<16 {
            let x=back-r+(Double(j)+0.5)*r/8
            f.panel(x,end+0.018,r/8-0.009,0,3.98,j%3==0 ? 0x3e3731:0x38332e)
        }
        for y in [0.42,1.49,2.52] {f.box(back,end+0.05,2*r,0.071,y,y+0.106,0x181a1b)}
        f.box(back,end+0.063,0.062,0.115,0,3.8,0x171719)
        // surface() uses absolute elevations, unlike the façade batch.
        m.offset=0
        surface([f.point(c-r,0),f.point(back-r,end),f.point(back+r,end),f.point(c+r,0)],0.163,0x57534c)
    }

    /// Two short edges make up the slightly bowed front of number 15.
    // Figure 8 shows a dark transom on the left and a pale suspended
    // display on the right. Keep all the papers behind the glass plane.
    private func bankDisplay(_ f:Front,_ x:Double,_ pale:Bool) {
        let start=f.m.vert.count
        for s in [-1.0,1.0] {
            f.box(x+s*0.684,0.135,0.071,0.134,1.055,2.93,0x322c29)
        }
        f.box(x,0.142,1.386,0.13,1.056,1.135,0x302a27)
        f.box(x,0.142,1.386,0.13,2.831,2.928,0x302a27)
        bankDetails.append(CornerPart(f.m,start,.wood))
        if !pale {
            f.panel(x,0.088,1.294,1.14,2.825,0x151d20)
            f.box(x,0.124,1.29,0.058,2.262,2.335,0x393430)
            for i in 0..<13 {
                let h=2.345+Double(i)*0.036
                f.box(x,0.114,1.276,0.031,h,h+0.026,0x504843)
            }
            return
        }
        f.panel(x,0.093,1.29,1.139,2.825,0x729056)
        f.panel(x,0.097,1.23,1.183,2.8,0xc3cf9c)
        for dx in [-0.547,0.0,0.547] {
            f.rod(f.pos(x+dx,0.14,1.135),f.pos(x+dx,0.14,2.837),0.008,0x58544b,5)
        }
        for i in 0..<4 {
            let cx=x+(i%2==0 ? -0.272:0.272), h=i<2 ? 1.316:2.022
            f.box(cx,0.127,0.507,0.015,h,h+0.664,0x7d847d)
            f.panel(cx,0.137,0.485,h+0.011,h+0.653,0xf5f2e7)
            f.panel(cx,0.14,0.406,h+0.54,h+0.603,0x2a624c)
            for j in 0..<(5+i) {
                let y=h+0.476-Double(j)*0.049
                let width=0.246+Double((j*7+i)%5)*0.036
                f.panel(cx-0.197+width/2,0.141,width,y,y+0.013,0x717870)
            }
            for s in [-1.0,1.0] {
                for y in [h+0.038,h+0.626] {
                    f.box(cx+s*0.255,0.147,0.05,0.016,y,y+0.021,0x474945)
                }
            }
        }
    }

    private func bankDoors(_ f:Front,_ x:Double,_ probe:Int) {
        let m=f.m, oak=0x342923, steel=0xadb4af
        var start=m.vert.count
        f.box(x,0.141,1.435,0.128,2.276,2.347,oak)
        f.box(x,0.141,1.435,0.128,2.82,2.933,oak)
        f.box(x,0.139,0.067,0.137,0.212,2.28,oak)
        for side in [-1.0,1.0] {
            let cx=x+side*0.332
            f.box(x+side*0.665,0.137,0.137,0.143,0.22,2.84,oak)
            f.box(cx,0.145,0.596,0.113,0.22,0.96,oak)
            f.panel(cx,0.205,0.492,0.296,0.891,0x211c1a)
            f.panel(cx,0.208,0.438,0.329,0.858,0x46312a)
            f.box(cx,0.15,0.589,0.12,0.945,1.029,0x291e1a)
        }
        bankDetails.append(CornerPart(m,start,.wood))
        bankPane(probe,f,x,1.192,2.347,2.82)
        start=m.vert.count
        for side in [-1.0,1.0] {
            let cx=x+side*0.315, pull=x+side*0.67
            bankPane(probe,f,cx,0.562,1.029,2.276)
            // Small notices on the inner face of each door light.
            f.panel(cx,0.156,0.21,1.32,1.615,0xe2dfd1)
            for j in 0..<5 {
                let h=1.56-Double(j)*0.039
                f.panel(cx,0.159,j==0 ? 0.163:0.126,h,h+0.012,0x37534a)
            }
            for h in [1.052,1.394] {
                f.rod(f.pos(pull,0.196,h),f.pos(pull,0.296,h),0.022,steel,9)
            }
            f.rod(f.pos(pull,0.29,1.039),f.pos(pull,0.29,1.408),0.019,steel,9)
        }
        let plate=x-0.925
        f.box(plate,0.148,0.262,0.067,1.419,2.044,0x153f34)
        for j in 0..<6 {
            let h=1.916-Double(j)*0.066
            f.panel(plate,0.184,j==0 ? 0.227:0.154,h,h+0.016,0xe1ddc2)
        }
        bankDetails.append(CornerPart(m,start,.metal))
        f.box(x,0.24,1.54,0.48,0.01,0.22,0xb9a68c)
    }

    private func bankPane(_ probe:Int,_ f:Front,_ x:Double,_ width:Double,_ low:Double,_ high:Double) {
        glazing.pane(probe,f,x,width,low,high)
        let a=v(f.point(x-width/2,0.174),f.m.offset+low)
        bankDetails.append(CornerPart(glassFrom:a,to:a+v(f.u*width,0),height:high-low))
    }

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
    precondition(Bank.east+0.324<=Bank.half && Bank.west-Bank.arches[3]>1.4)
    let level=world.survey.height(Bank.centre), door=Bank.arches[3]
    func impact(_ x:Double,_ h:Double,_ finish:SurfaceKind,_ depth:Double) {
        let hit=world.contact(v(Bank.point(x,0.81),level+h),v(Bank.point(x,-0.1),level+h))!
        let offset=dot(P(hit.point.x,hit.point.z)-Bank.centre,Bank.n)
        precondition(hit.material==finish && abs(offset-depth)<0.004,"Bank impact at \(x), \(h): \(hit.material), \(offset)")
    }
    for x in Bank.sashes {impact(x,5.86,.glass,0.174)}
    for x in [Bank.arches[0]+0.59,Bank.arches[1],Bank.arches[2],door-0.315,door+0.315] {
        impact(x,1.72,.glass,0.174)
    }
    impact(door,2.61,.glass,0.174)
    impact(door,1.35,.wood,0.2075)
    for dx in [-0.124,0,0.124] {impact(door-0.925+dx,1.76,.metal,0.1815)}
    for x in [-0.9,1.153] {impact(x,1.76,.metal,0.294)}
    for side in [-1.0,1.0] {impact(door+side*0.67,1.22,.metal,0.309)}
    print("Validated 11 bank panes, door centre, wall plaque, downpipes and both metal pulls")
    let centre=Bank.archX
    for i in -19...20 {precondition(world.clear(Bank.point(centre,Double(i)*0.215)))}
    precondition(!world.clear(Bank.point(centre,-4.62)))
    precondition(!world.clear(Bank.point(Bank.aisle(-2)-1.18,-2)))
    precondition(!world.clear(Bank.point(2.14,-0.01)))
    for z in [-0.65,-1.7,-3.3,-4.26] {
        let x=Bank.aisle(z),mid=world.survey.point(Bank.point(x,z),1.67)
        for side in [-1.0,1.0] {
            let face=Bank.point(x+side*Bank.radius,z)
            precondition(Bank.passage(face-Bank.u*side*0.01) && !Bank.passage(face+Bank.u*side*0.01))
            let hit=world.contact(mid,mid+v(Bank.u*side*1.6,0))!
            precondition(distance(P(hit.point.x,hit.point.z),face)<0.002)
        }
    }
    let eye=world.survey.point(Bank.point(centre,1.81),1.71)
    let inside=world.survey.point(Bank.point(Bank.aisle(-2.55),-2.55),1.71)
    precondition(world.unobstructed(eye,inside))
    let gate=world.contact(eye,world.survey.point(Bank.point(centre,-6),1.71))!
    precondition(abs(dot(P(gate.point.x,gate.point.z)-Bank.centre,Bank.n)+Bank.depth)<0.002)
    let vault=world.contact(inside,inside+V(0,5,0))!
    precondition(abs(vault.point.y-world.survey.height(Bank.centre)-Bank.radius-Bank.spring)<0.002)
    let ribEye=world.survey.point(Bank.point(Bank.aisle(-2.43),-2.43),1.71)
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
