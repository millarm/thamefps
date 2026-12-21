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
        // Fit the front and back slopes separately. The eastern edge follows
        // the skew party wall beside No. 15 instead of crossing its roof.
        let ridge=10.65, crest = -2.60, lip=7.85, rear = -6.48
        let slate=0xaaa79a
        func edge(_ side:Double,_ z:Double)->Double {
            side<0 ? -span:span+min(0,z)*0.136
        }
        let lc=p(-span,crest,ridge), rc=p(edge(1,crest),crest,ridge)
        m.quad(p(-span,0.2,lip),p(span,0.2,lip),rc,lc,slate)
        m.quad(lc,rc,p(edge(1,rear),rear,7.36),p(-span,rear,7.36),0x514f57)
        for s in [-1.0,1.0] {
            let x=s*span, mid=edge(s,crest), end=edge(s,rear)
            // The fall at the back meets the older longitudinal range.
            m.quad(p(x,0,8.05),p(mid,crest,ridge),p(mid,crest,5.63),p(x,0,5.63),red)
            m.quad(p(mid,crest,ridge),p(end,rear,7.36),p(end,rear,5.63),p(mid,crest,5.63),red)
        }
        rect(-span,edge(1,rear),rear,5.63,7.36,red)
        for (lo,hi) in [(-span,-6.12),(-0.96,1.04),(6.24,span)] {
            f.box((lo+hi)/2,0.124,hi-lo,0.19,7.71,lip,0x594b41)
            f.rod(p(lo,0.234,7.747),p(hi,0.234,7.747),0.066,0x2a292c,10)
        }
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
                // Let the two short ridges fall into the transverse ridge
                // so their backs never leave an open triangular end.
                m.quad(p(x+s*2.52,0,8.19),p(x,0,11.20),p(x,crest,ridge),p(x+s*2.52,crest,7.64),slate)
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
        // The small openings in the ridge cresting show sky between the
        // gables. Keep the caps and pot rims in the impact geometry too.
        let caps=m.vert.count
        f.rod(lc,rc,0.094,0x594f4b,10)
        for i in -10...6 {
            let x=Double(i)*0.21
            f.box(x,crest,0.202,0.097,ridge+0.18,ridge+0.231,0x675349)
            for s in [-1.0,1.0] {
                f.rod(p(x+s*0.095,crest,ridge+0.073),p(x+s*0.05,crest,ridge+0.19),0.025,0x534743,5)
            }
        }
        bankDetails.append(CornerPart(m,caps,.stone))
        for (x,d,top) in [(-6.19,1.63,12.08),(6.20,1.75,12.19)] {
            let stack=m.vert.count
            let z = -d
            f.box(x,z,0.51,0.81,8.17,top-0.39,red)
            for (width,depth,low,high,tint) in [(0.594,0.89,0.74,0.65,deep),(0.639,0.95,0.65,0.51,brick),
                                                (0.672,0.99,0.51,0.405,deep),(0.49,0.80,0.405,0.36,stone)] {
                f.box(x,z,width,depth,top-low,top-high,tint)
            }
            for k in [-0.20,0.20] {
                func pot(_ h:Double)->V {p(x,z+k,top-h)}
                f.rod(pot(0.39),pot(0.27),0.133,0x894637,12)
                f.rod(pot(0.28),pot(0.044),0.105,0x99533d,12)
                f.rod(pot(0.067),pot(0),0.124,0x743c30,12)
                f.rod(pot(0),pot(-0.003),0.083,0x272120,12)
            }
            bankDetails.append(CornerPart(m,stack,.stone))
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

    /// Three display bays on the two slightly angled walls of No. 15.
    /// The photographed car hides most of the stock. All packaging is fictional.
    private func petDisplay(_ f:Front,_ x:Double,_ w:Double,_ y:Double,_ bay:Int) {
        let back = -0.78, oak=0x856649, blue=0x314d6b, paper=0xe7d9bb
        f.panel(x,back,w+0.03,y+0.38,y+2.21,0x302b28)
        for side in [-1.0,1.0] {
            let j=x+side*w/2
            f.m.wall(f.point(j,back),f.point(j,0.17),y+0.39,y+2.21,0x454239)
            f.box(j,0.178,0.036,0.053,y+0.455,y+2.21,blue)
            f.box(x+side*(w/2-0.029),-0.703,0.045,0.075,y+0.48,y+2.14,oak)
        }
        f.box(x,-0.307,w,0.94,y+0.4,y+0.49,oak)
        f.box(x,-0.307,w,0.94,y+2.135,y+2.22,0x292a2a)
        f.box(x,0.173,w,0.064,y+0.443,y+0.496,blue)
        f.box(x,0.17,w,0.067,y+2.112,y+2.158,blue)
        let (stock,flat)=shopBatches(f)
        let inks=[0x476761,0xa44839,0x425878,0xbd863b,0x616d45,0x9b6551]
        func shelf(_ z:Double,_ h:Double) {
            f.box(x,z,w-0.032,0.40,y+h-0.036,y+h,oak)
            f.panel(x,z+0.201,w-0.039,y+h-0.034,y+h-0.025,0xd5bc92)
            for side in [-1.0,1.0] {
                let j=x+side*(w/2-0.032)
                f.box(j,(z-0.54)/2,0.036,z+0.86,y+h-0.062,y+h-0.036,0x514639)
                if h>0.6 {f.rod(f.pos(j,-0.694,y+h-0.22),f.pos(j,z+0.108,y+h-0.052),0.014,0x7f786b)}
            }
            for s in [-0.31,0.31] {
                f.panel(x+w*s,z+0.203,0.087,y+h-0.033,y+h-0.003,paper)
            }
        }
        // A gusseted pouch bulges at the shoulder and closes at a narrow seam.
        func pouch(_ cx:Double,_ z:Double,_ h:Double,_ width:Double,_ height:Double,_ ink:Int,_ cat:Bool) {
            let bottom=y+h, top=bottom+height, d=width*0.27
            func corner(_ i:Int,_ level:Double,_ span:Double,_ depth:Double)->V {
                stock.pos(cx+(i<2 ? -span:span)*width,z+((i==1 || i==2) ? depth:-depth)*d,bottom+level*height)
            }
            for i in 0..<4 {
                let j=(i+1)%4
                let l=corner(i,0.74,0.49,1), r=corner(j,0.74,0.49,1)
                stock.m.quad(corner(i,0,0.46,0.83),corner(j,0,0.46,0.83),r,l,ink)
                stock.m.quad(l,r,corner(j,1,0.44,0.045),corner(i,1,0.44,0.045),ink)
            }
            stock.box(cx,z,width*0.91,0.015,top-0.016,top,paper)
            flat.panel(cx,z+d,width*0.94,bottom,top,ink)
            for a in [stock,flat] {
                a.panel(cx,z+d+0.002,width*0.86,bottom+height*0.17,bottom+height*0.67,paper)
                a.panel(cx,z+d+0.004,width*0.61,bottom+height*0.58,bottom+height*0.63,ink)
            }
            // Small, original animal silhouettes on the packets.
            let mark=cat ? [P(-0.192,0.566),P(-0.074,0.516),P(0.074,0.516),P(0.192,0.566),
                              P(0.148,0.394),P(0,0.339),P(-0.148,0.394)]:
                           [P(-0.244,0.409),P(-0.198,0.512),P(-0.099,0.495),P(0,0.54),
                            P(0.099,0.495),P(0.198,0.512),P(0.244,0.409),P(0.117,0.434),
                            P(0.066,0.342),P(-0.066,0.342),P(-0.117,0.434)]
            func icon(_ p:P)->V {stock.pos(cx+p.x*width,z+d+0.005,bottom+p.y*height)}
            for i in mark.indices {
                stock.m.tri(icon(P(0,0.45)),icon(mark[i]),icon(mark[(i+1)%mark.count]),ink)
            }
            for s in [-1.0,1.0] {
                stock.panel(cx+s*width*0.069,z+d+0.007,width*0.031,bottom+height*0.446,bottom+height*0.472,paper)
            }
            for i in 0..<2 {
                let v=bottom+height*(0.226+Double(i)*0.051)
                stock.panel(cx,z+d+0.004,width*(i==0 ? 0.32:0.51),v,v+0.006,0x776b59)
            }
        }
        func dishes(_ z:Double,_ h:Double) {
            for j in -1...1 {
                let cx=x+Double(j)*w*0.298, ink=inks[j+2], r=w*0.116, level=y+h
                func ring(_ i:Int,_ scale:Double,_ rise:Double)->V {
                    let a=Double(i)*Double.pi/8
                    return stock.pos(cx+cos(a)*r*scale,z+sin(a)*r*scale,level+rise)
                }
                for i in 0..<16 {
                    let j=i+1
                    stock.m.quad(ring(i,1,0),ring(j,1,0),ring(j,0.81,0.11),ring(i,0.81,0.11),ink)
                    stock.m.quad(ring(i,0.81,0.11),ring(j,0.81,0.11),ring(j,0.68,0.11),ring(i,0.68,0.11),paper)
                    stock.m.quad(ring(i,0.68,0.11),ring(j,0.68,0.11),ring(j,0.55,0.03),ring(i,0.55,0.03),0x777777)
                    stock.m.tri(ring(i,0.55,0.03),ring(j,0.55,0.03),stock.pos(cx,z,level+0.03),0x515254)
                }
                flat.panel(cx,z+r*0.91,1.8*r,level,level+0.109,ink)
                flat.panel(cx,z+r*0.92,1.68*r,level+0.096,level+0.11,paper)
            }
        }
        for row in 0..<(bay==1 ? 2:3) {
            let h=0.54+Double(row)*0.495, z = -0.093-Double(row)*0.204
            shelf(z,h)
            if row==1 && bay != 0 {dishes(z,h);continue}
            let count=row==0 ? 4:6, step=w*0.91/Double(count)
            for j in 0..<count {
                let index=(bay*2+row*2+j/2)%inks.count
                let height=(row==0 ? 0.356:0.264)+Double(index%3)*0.032
                pouch(x+(Double(j)-Double(count-1)/2)*step,z,h,step*0.966,height,inks[index],bay==2 || row==1)
            }
        }
        if bay==1 {
            // Leashes hang at a different depth from the bowls below them.
            f.rod(f.pos(x-w/2,-0.36,y+1.967),f.pos(x+w/2,-0.36,y+1.967),0.019,0x9b9285)
            for j in -2...2 {
                let cx=x+Double(j)*w*0.176, ink=inks[j+2]
                let low=y+1.295+Double((j+2)%3)*0.084
                for a in [stock,flat] {
                    a.panel(cx,-0.337,0.043,low,y+1.815,ink)
                    a.panel(cx,-0.331,0.058,low+0.061,low+0.108,0xc0ad89)
                }
                for i in 0..<12 {
                    func loop(_ k:Int)->V {
                        let t=Double(k)*Double.pi/6
                        return stock.pos(cx+0.056*sin(t),-0.339,y+1.894+0.092*cos(t))
                    }
                    stock.rod(loop(i),loop(i+1),0.011,ink,5)
                }
                stock.box(cx,-0.352,0.025,0.023,low-0.052,low,0xb4aea2)
            }
        }
    }

    /// Two OSM edges meet behind the sign. Figure 8 places the end of the
    /// high white range inside this outline, at the chimney, above a lower bay.
    func petFront(_ f:Front,_ width:Double,_ h:Double,_ ground:Double) {
        let m=f.m, paint=0xe6dcc6, dark=0x21242a, teal=0x599a84, cream=0xece9df
        let face=Front(m,Petcare.origin,Petcare.u)
        let base=survey.height(f.origin)-ground
        let probe=glazing.register(f,base+1.5,"Petcare")
        func record(_ start:Int,_ kind:SurfaceKind) {petShell.append(CornerPart(m,start,kind))}
        func pane(_ frame:Front,_ x:Double,_ w:Double,_ low:Double,_ high:Double,_ d:Double) {
            let glass=Front(m,frame.point(x,d-0.174),frame.u)
            if d>0.2 {frame.panel(x,d-0.018,w,low,high,0x29343e)}
            glazing.pane(probe,glass,0,w,low,high)
            let a=v(frame.point(x-w/2,d),low+m.offset)
            petShell.append(CornerPart(glassFrom:a,to:a+v(frame.u*w,0),height:high-low))
        }
        let first=f.origin.x>48
        let left = -width/2
        let right=first ? width/2:(Petcare.end-dot(f.origin-face.origin,face.u))/dot(f.u,face.u)
        let span=right-left
        let start=m.vert.count
        f.box((left+right)/2,0.052,span,0.112,base-0.24,base+0.42,dark)
        f.box((left+right)/2,0.052,span,0.112,base+2.15,base+3.46,dark)
        record(start,.wood)
        let count=first ? 2:1
        for i in 0..<count {
            let pitch=span/Double(count), x=left+(Double(i)+0.5)*pitch
            petDisplay(f,x,pitch-0.17,base,first ? i:2)
            pane(f,x,pitch-0.17,base+0.46,base+2.17,0.174)
            let frame=m.vert.count
            for side in [-1.0,1.0] {
                f.box(x+side*(pitch/2-0.052),0.153,0.104,0.138,base+0.12,base+2.22,0x46494a)
            }
            f.box(x,0.149,pitch-0.1,0.11,base+0.02,base+0.43,0x57595a)
            f.box(x,0.178,pitch,0.18,base+0.38,base+0.47,0x827d73)
            record(frame,.wood)
        }
        if !first {
            // The photograph cuts off at the corner. Keep this return
            // understated and retain the mapped street edge at ground level.
            let x=(right+width/2)/2, w=width/2-right
            let wall=m.vert.count
            f.box(x,0.041,w,0.104,base-0.3,base+3.54,0x928678)
            record(wall,.stone)
            let door=m.vert.count
            f.box(x,0.106,1.13,0.075,base+0.04,base+2.42,0x373837)
            for s in [-1.0,1.0] {
                f.box(x+s*0.531,0.161,0.091,0.12,base+0.02,base+2.45,0x575047)
                for y in [0.24,1.11] {f.box(x+s*0.224,0.146,0.367,0.028,base+y,base+y+0.76,0x494945)}
            }
            f.box(x,0.162,1.2,0.13,base+2.37,base+2.48,0x807566)
            record(door,.wood)
            let hardware=m.vert.count
            f.box(x,0.154,0.322,0.044,base+0.994,base+1.074,0xa08c6b)
            f.panel(x,0.178,0.261,base+1.019,base+1.045,0x292621)
            f.box(x+0.425,0.165,0.075,0.046,base+1.001,base+1.228,0x75654e)
            f.rod(f.pos(x+0.425,0.173,base+1.184),f.pos(x+0.425,0.233,base+1.184),0.022,0xc0ad89)
            f.rod(f.pos(x+0.425,0.233,base+1.184),f.pos(x+0.296,0.233,base+1.184),0.019,0xc0ad89)
            record(hardware,.metal)
            return
        }
        m.offset=survey.height(face.origin)
        defer {m.offset=ground}
        let shell=m.vert.count
        let l = -Petcare.half, r=Petcare.end, centre=(l+r)/2
        // Both pitches begin above the generic rear roof. Close the ends
        // down to the shared shop wall, including the step beside the stack.
        func range(_ a:Double,_ b:Double,_ eave:Double,_ ridge:Double,_ depth:Double,_ rear:Double,_ wall:Int) {
            let w=b-a
            face.box((a+b)/2,-0.072,w,0.46,3.35,eave,wall)
            func p(_ x:Double,_ z:Double,_ y:Double)->V {face.pos(x,z,y)}
            m.quad(p(a,0.25,eave),p(b,0.25,eave),p(b,-depth,ridge),p(a,-depth,ridge),0x514f57)
            m.quad(p(a,-depth,ridge),p(b,-depth,ridge),p(b,-5.7,rear),p(a,-5.7,rear),0x514f57)
            face.panel((a+b)/2,-5.7,w,h-0.24,rear,wall)
            for x in [a,b] {
                m.tri(p(x,0.25,eave),p(x,-depth,ridge),p(x,-5.7,rear),wall)
                m.quad(p(x,0.25,eave),p(x,-5.7,rear),p(x,-5.7,h-0.24),p(x,0.25,h-0.24),wall)
            }
            face.rod(p(a,-depth,ridge),p(b,-depth,ridge),0.075,0x514841)
            face.box((a+b)/2,0.21,w,0.18,eave-0.145,eave-0.04,0x514841)
            face.rod(p(a,0.294,eave-0.035),p(b,0.294,eave-0.035),0.064,0x302f2e)
        }
        range(l,r,8.06,9.52,1.68,6.53,paint)
        range(r,Petcare.half,6.19,8.03,3.06,6.47,0x928678)
        face.box(1.49,-2.28,0.53,0.71,7.44,10.35,0x887f74)
        face.box(1.49,-2.28,0.62,0.79,10.31,10.45,0x494744)
        record(shell,.stone)
        let timber=m.vert.count
        face.box(centre,0.23,r-l,0.26,2.13,3.47,dark)
        face.box(centre,0.191,r-l+0.07,0.398,3.41,3.555,0x453e39)
        face.box(centre,0.292,r-l,0.158,3.31,3.37,0x35312d)
        face.box(-0.88,0.208,2.94,0.147,5.75,6.27,0x2d3051)
        record(timber,.wood)
        // In the council view the lower sign is displaced towards the
        // narrow return. Its centre differs from that of the upper board.
        func paw(_ x:Double,_ d:Double,_ y:Double,_ size:Double,_ colour:Int) {
            func pad(_ x:Double,_ y:Double,_ radius:Double,_ rise:Double) {
                func rim(_ i:Int)->V {
                    let t=Double(i)*Double.pi/10
                    return face.pos(x+radius*cos(t),d,y+rise*sin(t))
                }
                for i in 0..<20 {m.tri(face.pos(x,d,y),rim(i+1),rim(i),colour)}
            }
            pad(x,y,size,size*0.55)
            for k in [-1.0,0,1] {
                pad(x+k*size*0.86,y+size*(0.89-0.18*abs(k)),size*0.36,size*0.23)
            }
        }
        let lettering=NSFont(name:"ChalkboardSE-Bold",size:16)
        let logo = -0.6
        face.sign("PETCARE",1.60,0.365,0.373,2.46,0x72b5a1,logo,font:lettering)
        face.sign("PET SUPPLIES",0.97,0.114,0.373,2.225,0xb2aaa0,logo)
        paw(logo,0.38,2.76,0.262,teal)
        face.sign("PETCARE",1.13,0.26,0.292,5.97,0x639f77,-0.88,font:lettering)
        for side in [-1.0,1.0] {
            paw(-0.88+side*0.785,0.299,5.922,0.158,0x598750)
            face.panel(-0.88+side*1.268,0.29,0.33,5.899,6.029,cream)
            face.panel(-0.88+side*1.268,0.293,0.24,5.933,5.969,0x87655f)
            let x=logo+side*1.63
            let badge=m.vert.count
            face.circle(x,0.374,2.46,0.195,0x918b80)
            face.circle(x,0.38,2.46,0.177,dark)
            face.box(x,0.396,0.471,0.042,2.405,2.515,0x75635d)
            record(badge,.wood)
            face.sign(side<0 ? "FOOD":"TREATS",0.395,0.089,0.419,2.46,cream,x)
        }
        func sash(_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ rail:Double) {
            pane(face,x,width-0.094,low+0.046,high-0.047,0.263)
            let j=m.vert.count
            for s in [-1.0,1.0] {
                face.box(x+s*(width/2-0.029),0.23,0.058,0.165,low,high,cream)
            }
            for y in [low+0.028,rail,high-0.028] {face.box(x,0.236,width,0.16,y-0.029,y+0.029,cream)}
            record(j,.wood)
        }
        for x in [-1.93,0.14] {
            face.box(x,0.18,0.94,0.113,6.35,7.68,0xbfb9af)
            sash(x,0.836,6.405,7.61,7.022)
            face.box(x,0.242,1.045,0.23,6.31,6.405,0xa99e91)
        }
        face.box(-0.875,0.18,1.91,0.124,3.87,5.585,0xd1cdc6)
        for x in [-1.455,-0.875,-0.295] {sash(x,0.586,3.94,5.515,5.115)}
        // The middle casement in figure 8 contains two pale-edged boards.
        // Leave the glazing and the transom in front of this shallow display.
        for side in [-1.0,1.0] {
            let x = -0.875+side*0.112
            face.panel(x,0.249,0.216,3.994,4.478,cream)
            face.panel(x,0.252,0.183,4.015,4.457,side<0 ? 0x445464:0x72594d)
            for j in 0..<3 {
                let y=4.348-Double(j)*0.037
                face.panel(x,0.255,0.125,y,y+0.012,0xb3a38b)
            }
        }
        m.quad(face.pos(-0.41,0.252,5.149),face.pos(-0.086,0.252,5.403),
               face.pos(-0.086,0.252,5.438),face.pos(-0.41,0.252,5.184),0xffdd85)
        face.box(-0.875,0.243,2.005,0.22,3.817,3.924,0xb6ac9c)
        let pipe=m.vert.count
        face.rod(face.pos(l+0.053,0.243,3.53),face.pos(l+0.053,0.243,8.01),0.052,0x323232)
        for y in [3.81,5.75,7.68] {face.box(l+0.053,0.21,0.14,0.17,y,y+0.046,0x454441)}
        face.box(1.04,0.207,0.61,0.124,7.45,7.62,0x6a6965)
        face.panel(1.04,0.273,0.49,7.48,7.57,0xb4ada0)
        record(pipe,.metal)
    }
}

enum Petcare {
    static let a=Bank.right, b=P(45.46,87.03), origin=(a+b)/2, u=normalize(b-a), n=P(-u.y,u.x)
    static let half=distance(a,b)/2, end=1.52
    static func check() {
        let ground=world.survey.height(origin)
        func point(_ x:Double,_ d:Double,_ y:Double)->V {v(origin+u*x+n*d,ground+y)}
        func face(_ x:Double,_ height:Double,_ finish:SurfaceKind,_ depth:Double) {
            let hit=world.contact(point(x,0.83,height),point(x,-0.23,height))!
            if hit.material != finish || distance(hit.point,point(x,depth,height))>=0.004 {
                print("Cornmarket finish mismatch",x,height,hit)
                preconditionFailure()
            }
        }
        for x in [-1.93,0.14] {
            face(x,7.44,.glass,0.263)
            face(x,7.022,.wood,0.316)
        }
        for x in [-1.455,-0.875,-0.295] {face(x,4.76,.glass,0.263)}
        face(1.04,7.51,.metal,0.273)
        face(-1.22,5.83,.wood,0.2815)
        for x in [-2.23,1.03] {face(x,2.46,.wood,0.417)}
        let shop=world.town.buildings.first{$0.id==950078059}!
        for i in 0...1 {
            let a=shop.points[i], b=shop.points[i+1], dir=normalize(b-a)
            let out=P(-dir.y,dir.x)
            if i==1 {
                let low=(end-dot((a+b)/2-origin,u))/dot(dir,u)
                let centre=(a+b)/2+dir*((low+distance(a,b)/2)/2)
                let base=world.survey.height((a+b)/2)
                for (dx,y,d) in [(0.0,1.033,0.178),(0.37,1.184,0.252)] {
                    let p=centre+dir*dx
                    let hit=world.contact(v(p+out*0.88,base+y),v(p,base+y))!
                    let depth=dot(P(hit.point.x,hit.point.z)-p,out)
                    if hit.material != .metal || abs(depth-d)>=0.004 {
                        print("Petcare door hardware",dx,y,hit,depth,d)
                        preconditionFailure()
                    }
                }
            }
            for x in (i==0 ? [0.25,0.75]:[0.24]) {
                let p=a+x*(b-a)
                let base=world.survey.height((a+b)/2)
                for y in [0.7,1.09,1.52,1.94] {
                    let pane=v(p+out*0.174,base+y)
                    for shift in [-0.38,0,0.38] {
                        let eye=v(p+out*0.94+dir*shift,base+y)
                        let hit=world.contact(eye,pane+(pane-eye)*0.43)!
                        precondition(hit.material == .glass && distance(hit.point,pane)<0.004)
                    }
                }
            }
        }
        for (x,d,y) in [(-0.88,1.68,9.595),(2.47,3.06,8.105),(1.49,2.28,10.45)] {
            let hit=world.contact(point(x,-d,13),point(x,-d,5))!
            precondition(abs(hit.point.y-ground-y)<0.018)
        }
        if CommandLine.arguments.contains("--render") {
            print("Sampling No. 15 roof heights")
            var rows=["x,depth,height"]
            // Sample inside the rear edge. At the exact edge a vertical
            // ray can fall outside the Float32 triangle after rounding.
            for j in 0..<57 {
                for i in -34...34 {
                    let x=Double(i)/10, d=(Double(j)+0.5)/10
                    guard let hit=world.contact(point(x,-d,14),point(x,-d,1)) else {
                        print("Missing Cornmarket roof at",x,d)
                        preconditionFailure()
                    }
                    rows.append("\(x),\(d),\(hit.point.y-ground)")
                }
            }
            try! rows.joined(separator:"\n").write(toFile:"build/pet-roof.csv",atomically:true,encoding:.utf8)
        }
        print("Verified two Cornmarket roof ranges, chimney, eight panes with oblique shop impacts, sash rails, sign, lamp, letter plate and lever")
    }
}

func checkBank() {
    BankPavement.check(world)
    Petcare.check()
    precondition(world.bankPlan.count==12 && world.bankShell.count>150)
    precondition(Bank.east+0.324<=Bank.half && Bank.west-Bank.arches[3]>1.4)
    let level=world.survey.height(Bank.centre), door=Bank.arches[3]
    for (x,d,y) in [(-6.19,1.43,12.083),(6.20,1.55,12.193),(0,1.20,9.25),
                    (0,2.60,10.881),(0,3.57,9.8275),(-3.55,1.95,10.7875),(3.64,1.95,10.7875)] {
        let p=Bank.point(x,-d)
        let hit=world.contact(v(p,level+15),v(p,level+6))!
        if abs(hit.point.y-level-y)>0.012 {
            print("Unexpected bank skyline",x,d,hit.point.y-level,y)
            preconditionFailure()
        }
    }
    print("Verified bank chimney pots, cresting, both cross-gables and front and rear pitches")
    if CommandLine.arguments.contains("--render") {
        var rows=["x,depth,height"]
        for j in 0..<65 {
            for i in -66...66 {
                let x=Double(i)/10, d=(Double(j)+0.5)/10
                let p=Bank.point(x,-d)
                let hit=world.contact(v(p,level+15),v(p,level+1))!
                rows.append("\(x),\(d),\(hit.point.y-level)")
            }
        }
        try! rows.joined(separator:"\n").write(toFile:"build/bank-heights.csv",atomically:true,encoding:.utf8)
    }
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
    // The former crest now falls on the pitch behind the surveyed ridge.
    let slope=Petcare.origin-Petcare.n*3.22
    let top=world.contact(v(slope,16),v(slope,4))!
    let expected=9.52-(3.22-1.68)*(9.52-6.53)/(5.7-1.68)
    precondition(abs(top.point.y-world.survey.height(Petcare.origin)-expected)<0.002)
    let refuge=P(63.03,87.91),axis=normalize(P(72,95.02)-P(50.5,75.3))
    precondition(world.clear(refuge))
    for sign in [-1.0,1.0] {precondition(!world.clear(refuge+axis*(sign*1.85)))}
    print("Validated Cornmarket carriage passage, side piers, rear gate, vault and gable")
}

// The small parking plate and litter bin to the right of the carriageway
// in design code figure 8. Depth is estimated from the base and head.
enum BankPavement {
    static let pole=Bank.point(7.071,3.30), bin=Bank.point(6.735,3.24)

    static func install(_ w:World) {
        w.barrier(pole,pole,0.041)
        w.parkMesh(pole,Bank.u,material:.metal) { f in
            f.m.offset+=w.streetRise(pole)
            let steel=0x8c9399, trim=0x474e51
            f.rod(f.pos(0,0,-0.05),f.pos(0,0,2.50),0.035,steel,12)
            f.rod(f.pos(0,0,-0.03),f.pos(0,0,0.136),0.049,trim,12)
            for y in [2.305,2.445] {
                f.box(0,0.04,0.306,0.022,y,y+0.023,trim)
                f.box(0,0,0.088,0.088,y-0.007,y+0.03,steel)
                for x in [-0.061,0.061] {f.box(x,0.022,0.012,0.04,y+0.004,y+0.018,steel)}
            }
            f.box(0,0.061,0.357,0.019,2.259,2.499,trim)
            f.panel(0,0.072,0.341,2.267,2.491,0xeeeede)
            f.panel(-0.109,0.074,0.092,2.375,2.472,0x245d92)
            f.sign("P",0.067,0.079,0.076,2.424,0xffffff,-0.109)
            // Text in this view is unresolved. Preserve the ink distribution
            // without inventing directions or hours of operation.
            for (x,y,width) in [(0.05,2.452,0.173),(0.05,2.412,0.141),
                                (0,2.357,0.245),(0,2.321,0.194),(0,2.296,0.156)] {
                f.panel(x,0.074,width,y,y+0.011,trim)
            }
        }
        w.barrier(bin,bin,0.259)
        w.parkMesh(bin,Bank.u,material:.metal) { f in
            f.m.offset+=w.streetRise(bin)
            let dark=0x1e2526, edge=0x384043
            // Stepped foot, fluted drum, two inset mouths and a spun lid.
            func point(_ j:Int,_ r:Double,_ h:Double)->V {
                let t=Double(j)*Double.pi/16
                return f.pos(sin(t)*r,cos(t)*r,h)
            }
            func band(_ low:Double,_ high:Double,_ a:Double,_ b:Double,_ colour:Int) {
                for j in 0..<32 {
                    f.m.quad(point(j,a,low),point(j+1,a,low),point(j+1,b,high),point(j,b,high),colour)
                }
            }
            band(-0.035,0.09,0.256,0.256,dark)
            band(0.09,0.134,0.256,0.226,edge)
            band(0.134,0.772,0.226,0.238,dark)
            for j in 0..<32 {f.rod(point(j,0.226,0.14),point(j,0.238,0.77),0.006,0x313939,5)}
            band(0.772,0.806,0.241,0.254,edge)
            band(0.806,0.825,0.254,0.254,dark)
            band(0.825,0.825,0.254,0.13,edge)
            band(0.825,1.016,0.13,0.13,0x0d1113)
            for side in [-1.0,1.0] {
                f.box(side*0.185,0,0.08,0.186,0.814,1.025,dark)
                f.box(side*0.13,0,0.047,0.296,0.819,1.017,edge)
            }
            band(1.014,1.014,0.13,0.259,dark)
            band(1.014,1.06,0.259,0.259,edge)
            band(1.06,1.107,0.259,0.215,dark)
            band(1.107,1.146,0.215,0.128,edge)
            for j in 0..<32 {
                f.m.tri(point(j,0.128,1.146),point(j+1,0.128,1.146),f.pos(0,0,1.162),0x41494b)
            }
        }
    }

    static func check(_ w:World) {
        for p in [bin,pole] {
            precondition(!w.clear(p) && w.streetRise(p)>0.14)
        }
        for (p,h,z) in [(pole,2.39,0.072),(pole,1.18,0.035),(bin,0.511,0.239),
                        (bin,0.923,0.13),(bin,1.04,0.259)] {
            let y=w.survey.height(p)+w.streetRise(p)+h
            let hit=w.contact(v(p+Bank.n*0.8,y),v(p,y))!
            precondition(hit.material == .metal && abs(distance(hit.point,v(p,y))-z)<0.009)
        }
        for i in 0...40 {
            precondition(w.clear(Bank.point(Bank.archX,Double(i)*0.12)))
        }
        print("Verified bank parking plate, shaft, fluted bin, mouth, lid and clear passage approach")
    }
}
