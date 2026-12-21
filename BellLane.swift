import SceneKit
import simd

/// Frames run left to right as seen from the road. Coordinates are measured
/// from the first point on each frontage, not the centroid of its land parcel.
enum BellLane {
    static let croft=9000000263, house=152495463, jetty=152665091, bay=152495183, inn=152665475
    static let faces=[croft:(3,4),house:(0,5),jetty:(5,6),bay:(3,0),inn:(8,9)]
    static let bayOutline=[P(2.24,0.04),P(2.62,0.55),P(4.06,0.55),P(4.44,0.04)]
    static let origin=P(-149.89,-126.5), axis=normalize(P(-5.93,-3.32))
    static let out=P(-axis.y,axis.x)
    static let left=0.16, right=2.28, depth=4.32
    static func point(_ x:Double,_ z:Double)->P {origin+axis*x+out*z}
    static func passage(_ p:P)->Bool {
        let q=p-origin
        return dot(q,axis)>left && dot(q,axis)<right && dot(q,out)<0 && dot(q,out) > -depth
    }
}

struct Elevation {
    let f:Front
    let world:World
    let probe:Int
    var m:Batch {f.m}
    let sash=0xe6e1d3, black=0x292527, pane=0x344451, lead=0x4c4945
    func pt(_ x:Double,_ z:Double,_ y:Double)->V {v(f.point(x,z),y)}
    func strip(_ a:P,_ b:P,_ z:Double,_ width:Double,_ tint:Int) {
        let n=normalize(P(a.y-b.y,b.x-a.x))*width*0.5
        func p(_ q:P)->V {pt(q.x,z,q.y)}
        m.quad(p(a-n),p(a+n),p(b+n),p(b-n),tint)
    }
    func window(_ x:Double,_ z:Double,_ w:Double,_ low:Double,_ high:Double,_ cols:Int,_ rows:Int,_ casing:Int,_ bars:Int=0xe6e1d3,display:WindowDisplay = .home) {
        let jamb=min(0.086,w*0.08)
        f.panel(x,z,w+0.07,low-0.045,high+0.04,0x211e21)
        f.panel(x,z+0.012,w,low,high,pane)
        let view=world.residential.probes[probe]
        let seed=Int(x*137+low*47)+Int(abs(f.origin.x)*13)
        world.windows.add(view,probe,f,x,w-2*jamb,low+0.018,high-0.044,abs(seed),inset:z+0.021,display:display)
        for side in [-1.0,1.0] {
            f.box(x+side*(w-jamb)/2,z+0.042,jamb,0.085,low,high,casing)
        }
        f.box(x,z+0.047,w+0.14,0.176,low-0.08,low+0.018,casing)
        f.box(x,z+0.038,w+0.05,0.09,high-0.044,high+0.031,casing)
        for i in 1..<cols {
            let at=x+w*(Double(i)/Double(cols)-0.5)
            f.panel(at,z+0.052,i*2==cols ? 0.041:0.023,low,high,bars)
        }
        for i in 1..<rows {
            let at=low+(high-low)*Double(i)/Double(rows)
            f.panel(x,z+0.056,w-jamb,at-0.014,at+(i*2==rows ? 0.046:0.012),bars)
        }
    }
    func door(_ x:Double,_ z:Double,_ width:Double,_ top:Double,_ tint:Int) {
        f.panel(x,z,width+0.16,-0.23,top+0.09,black)
        f.panel(x,z+0.02,width,0.13,top,tint)
        for side in [-1.0,1.0] {
            f.box(x+side*(width/2+0.042),z+0.05,0.096,0.101,-0.18,top+0.1,black)
            for i in 0..<3 {
                let h=[0.28,0.96,top-0.43][i], end=[0.86,top-0.53,top-0.11][i]
                let mid=x+side*width*0.235
                f.panel(mid,z+0.037,width*0.38,h,end,0x19191b)
                f.panel(mid,z+0.043,width*0.32,h+0.043,end-0.041,tint)
            }
        }
        f.box(x,z+0.1,width+0.145,0.26,0.025,0.174,0x898171)
        f.circle(x+width*0.394,z+0.065,1.035,0.041,0xc1a366)
        f.box(x,z+0.06,0.245,0.042,0.842,0.904,0xb79a66)
    }
    func chimney(_ x:Double,_ z:Double,_ low:Double,_ high:Double,_ pots:Int) {
        f.box(x,z,0.67,0.71,low,high,0x93553e)
        for y in [high-0.32,high-0.09] {f.box(x,z,0.75,0.79,y,y+0.096,0x7d4838)}
        for i in 0..<pots {
            let c=x+0.295*(Double(i)-Double(pots-1)/2)
            for j in 0..<10 {
                func pot(_ k:Int,_ r:Double,_ h:Double)->V {
                    let a=Double(k)*Double.pi/5
                    return pt(c+r*cos(a),z+r*sin(a),h)
                }
                for (r,y,h) in [(0.117,high,high+0.44),(0.14,high+0.44,high+0.52)] {
                    m.quad(pot(j,r,y),pot(j+1,r,y),pot(j+1,r,h),pot(j,r,h),0x91482d)
                }
            }
        }
    }
    // Figure 33 resolves roughly 30 courses across the central strip
    // of the photo. The fitted 4.59 m slope gives a 107 mm exposed gauge.
    // These are finish surfaces. Keep the two roof planes for ray tests.
    func plainTiles(_ w:Double) {
        let run=3.36, rise=3.12, length=hypot(run,rise)
        let rows=43, columns=55
        let gauge=length/Double(rows), width=w/Double(columns)
        let palette=[0x86513c,0x71443a,0x815042,0x95624b,0x996953,0x774938,0x855140,0x916155]
        var seed:UInt64=83931
        func sample()->Double {
            seed=seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 32)/4294967296.0
        }
        func surface(_ x:Double,_ d:Double,_ height:Double)->V {
            let z=0.19+(rise*height-run*d)/length
            return pt(x,z,4.39+(rise*d+run*height)/length)
        }
        for row in 0..<rows {
            let d=Double(row)*gauge
            let stagger=Double(row%2)*0.5
            for i in 0..<(columns+row%2) {
                let x=(Double(i)-stagger)*width
                let l=max(0,x+0.0017), r=min(w,x+width-0.0017)
                let toe=d-0.003+sample()*0.006+0.003*sin(4*x+Double(row))
                let depth=0.020+0.009*sample()
                let a=surface(l,toe,depth), b=surface(r,toe,depth+0.003*sample())
                let c=surface(r,d+gauge+0.004,0.006), e=surface(l,d+gauge+0.004,0.006)
                let tint=palette[Int(sample()*Double(palette.count))]
                m.quad(a,b,c,e,tint)
                m.quad(surface(l,toe,0.001),surface(r,toe,0.001),b,a,0x4a3027)
            }
        }
        // Dark rainwater goods just under the leading edge and along
        // the right post. Saddle clips stand proud of the pipe.
        f.box(w/2,0.249,w+0.061,0.115,4.312,4.403,0x262525)
        f.box(w-0.055,0.198,0.079,0.089,0.095,4.34,0x292627)
        for y in [0.34,2.38,4.14] {f.box(w-0.055,0.203,0.107,0.106,y,y+0.048,0x433d36)}
    }
    func croft(_ w:Double) {
        let cream=0xe9e5d9, oak=0x393330, clay=0x593a30, eave=4.39
        let left=4.275,right=5.205
        for (a,b) in [(0.0,left),(right,w)] {
            f.panel((a+b)/2,0.012,b-a,-0.6,eave,cream)
            f.box((a+b)/2,0.038,b-a,0.069,-0.57,0.92,0x302d2d)
        }
        f.panel(4.74,0.012,right-left,2.32,eave,cream)
        for x in [left,right] {
            f.box(x,0.018,0.063,0.24,0.07,2.42,oak)
        }
        f.box(4.74,0.018,0.93,0.24,2.32,2.42,oak)
        f.box(4.74,0.036,0.93,0.36,0.035,0.171,0x96846e)
        for (x,y) in [(0.12,0.24),(1.51,1.76),(2.21,2.38),(2.93,3.04),(4.33,4.35),(5.18,5.25),(7.52,7.58),(9.21,9.21)] {
            let low=x==7.52 ? 0.68:(x==2.93 ? 2.46:0.64)
            strip(P(x,low),P(y,x==7.52 ? 2.46:eave),0.085,0.112,oak)
        }
        for (a,b,y) in [(0.1,w,2.46),(0.1,5.17,3.54),(1.45,2.25,1.64),(2.15,5.2,4.32)] {
            f.box((a+b)/2,0.048,b-a,0.089,y-0.052,y+0.039,oak)
        }
        // Individual brick ends run up to the oak spines. Clip each
        // diagonal bed and stagger the short joints on alternate rows.
        let terracotta=[0x8c4c38,0xa65c42,0x985e49,0x87523b,0xb57148,0x864532]
        func infill(_ a:Double,_ b:Double,_ low:Double,_ high:Double,_ pitch:Double) {
            let mid=(a+b)/2
            f.panel(mid,0.077,b-a,low,high,0x947a62)
            for sign in [-1.0,1.0] {
                let half=(b-a)/2, slope=pitch
                let length=hypot(1,slope)
                let dx=0.221/length
                for j in -8...20 {
                    let y=low+Double(j)*0.079*length
                    for k in -1...4 {
                        let start=(Double(k)+Double(abs(j)%2)*0.5)*dx
                        var l=max(0,start), r=min(half,start+dx-0.007)
                        if pitch != 0 {
                            let lo=(low-y)/slope, hi=(high-y)/slope
                            l=max(l,min(lo,hi));r=min(r,max(lo,hi))
                        } else if y<low || y>high {continue}
                        guard r>l+0.006 else {continue}
                        let u=mid+sign*l, v=mid+sign*r
                        let tone=abs(j*11+k*5+Int(sign)*3+Int(a*10))%terracotta.count
                        strip(P(u,y+slope*l),P(v,y+slope*r),0.081,0.068,terracotta[tone])
                    }
                }
            }
        }
        for (a,b) in [(2.31,2.94),(4.39,5.16)] {
            infill(a,b,2.52,3.47,1.0)
            infill(a,b,3.6,4.29,0)
        }
        infill(3.07,3.44,2.52,3.19,0)
        infill(3.44,3.85,2.52,3.19,-1)
        infill(3.85,4.27,2.52,3.19,0)
        for x in [3.44,3.85] {f.box(x,0.102,0.053,0.073,2.46,3.22,oak)}
        strip(P(0.78,2.46),P(0.83,3.2),0.105,0.103,oak)
        for x in [3.05,4.32,5.21] {f.box(x,0.097,0.097,0.12,2.46,4.31,oak)}
        for x in [2.81,6.36] {window(x,0.127,1.12,0.97,2.31,4,4,black)}
        for x in [1.00,3.79,7.29] {
            window(x,0.121,1.39,3.21,4.18,6,3,black,0x534e49)
            for sign in [-1.0,1.0] {f.box(x+sign*0.218,0.19,0.052,0.065,3.22,4.18,sash)}
            f.panel(x,0.212,0.036,3.23,4.17,sash)
            f.panel(x,0.214,0.44,3.73,3.77,sash)
        }
        door(4.74,-0.124,0.93,2.32,0x201e20)
        f.sign("Nº 83",0.47,0.148,0.153,1.65,black,3.79)
        let ridge=7.51
        for (z,y) in [(0.19,eave),(-6.83,4.56)] {
            m.quad(pt(0,z,y),pt(w,z,y),pt(w,-3.17,ridge),pt(0,-3.17,ridge),z>0 ? clay:0x854d3d)
            f.box(w/2,z,w+0.04,0.135,y-0.079,y+0.039,0x433832)
        }
        for x in [0.0,w] {
            m.tri(pt(x,0.19,eave),pt(x,-3.17,ridge),pt(x,-6.83,4.56),cream)
            f.box(x,0.12,0.09,0.117,-0.12,4.4,black)
        }
        // Half-round ridge tiles with fine mortar joints.
        f.box(w/2,-3.17,w+0.04,0.138,ridge-0.055,ridge+0.067,0x806454)
        for i in 0..<31 {
            let start=Double(i)*w/31, finish=start+w/31-0.006
            func rim(_ x:Double,_ k:Int)->V {
                let t=Double(k)*Double.pi/8
                return pt(x,-3.17+0.079*cos(t),ridge-0.006+0.079*sin(t))
            }
            for k in 0..<8 {
                m.quad(rim(start,k),rim(start,k+1),rim(finish,k+1),rim(finish,k),[0xa36446,0x995937,0xb46a48,0xa66345][i%4])
            }
        }
        chimney(3.06,-3.6,6.1,8.48,1)
        chimney(6.48,-4.1,5.87,8.44,2)
    }
    func downpipe(_ x:Double,_ z:Double,_ top:Double) {
        for j in 0..<10 {
            func rim(_ k:Int,_ y:Double)->V {
                let t=Double(k)*Double.pi/5
                return pt(x+0.057*cos(t),z+0.057*sin(t),y)
            }
            m.quad(rim(j,0.12),rim(j+1,0.12),rim(j+1,top),rim(j,top),0x302d2b)
        }
        for y in stride(from:0.36,to:top,by:1.55) {
            f.box(x,z,0.138,0.145,y,y+0.041,0x423e38)
        }
        f.box(x,z,0.195,0.19,top-0.18,top,black)
    }
    func georgian(_ w:Double,_ h:Double) {
        let stucco=0xe6dac4, stone=0xefe6d5
        f.panel(w/2,0.015,w,-0.5,h,stucco)
        f.box(w/2,0.038,w,0.094,-0.46,0.52,0x443d37)
        for (y,d) in [(h-0.69,0.29),(h-0.53,0.43),(h-0.43,0.34),(h+0.12,0.24)] {
            f.box(w/2,0.048,w+0.18,d,y,y+0.124,stone)
        }
        f.box(w/2,0,w,0.25,h-0.4,h+0.12,stucco)
        for x in [w*0.205,w*0.50,w*0.769] {
            for (lo,hi) in [(0.8,2.77),(3.21,5.19),(6.37,7.36)] {
                if lo<1 && x==w*0.5 {continue}
                let width=lo>6 ? 1.09:1.19
                window(x,0.075,width,lo,hi,4,lo>6 ? 2:4,stone,0xbeb9a7)
                for side in [-1.0,1.0] {f.box(x+side*(width/2+0.09),0.087,0.13,0.135,lo-0.09,hi+0.1,stone)}
                f.box(x,0.13,width+0.53,0.232,hi+0.08,hi+0.19,stone)
                if hi<6 {
                    for side in [-1.0,1.0] {f.box(x+side*0.566,0.156,0.152,0.21,hi-0.15,hi+0.08,0xcebda6)}
                }
            }
        }
        door(w/2,0.07,1.28,2.63,0x363b3e)
        for side in [-1.0,1.0] {
            f.box(w/2+side*0.91,0.151,0.25,0.26,0.14,2.95,stone)
            f.box(w/2+side*1.36,0.27,0.155,0.17,1.82,2.21,black)
            f.panel(w/2+side*1.36,0.364,0.116,1.86,2.17,0xe3cca0)
        }
        f.box(w/2,0.18,2.39,0.41,2.94,3.126,stone)
    }
    func gable(_ a:Double,_ b:Double,_ apex:Double,_ z:Double,_ depth:Double,_ h:Double,_ top:Double,_ tint:Int,_ roof:Int) {
        let tip=pt(apex,z,top), peak=pt(apex,z-depth,top)
        m.tri(pt(a,z,h),pt(b,z,h),tip,tint)
        m.tri(pt(a,z-depth,h),pt(b,z-depth,h),peak,tint)
        for x in [a,b] {
            m.quad(pt(x,z,h),pt(x,z-depth,h),peak,tip,roof)
            strip(P(x,h),P(apex,top),z+0.055,0.125,black)
            m.quad(pt(x,z,h-0.085),pt(x,z,h+0.078),pt(apex,z,top+0.08),pt(apex,z,top-0.083),black)
        }
    }
    func overhang(_ w:Double,_ h:Double) {
        let ochre=0xd6b777, oak=0x362b25, l=BellLane.left,r=BellLane.right,d=BellLane.depth
        let head=2.74
        for (a,b) in [(0.0,l),(r,w)] {f.panel((a+b)/2,0,b-a,-0.6,head,ochre)}
        for x in [l,r] {m.wall(f.point(x,0),f.point(x,-d),-0.62,head,0x8c785f)}
        m.quad(pt(l,0,head),pt(r,0,head),pt(r,-d,head),pt(l,-d,head),0x554331)
        f.panel((l+r)/2,-d,r-l,-0.61,head,0x3e322a)
        for j in 0..<12 {
            let width=(r-l)/12
            f.panel(l+(Double(j)+0.5)*width,0.012-d,width-0.012,-0.45,head,0x544235)
        }
        for y in [0.52,1.93] {f.box((l+r)/2,0.043-d,r-l,0.076,y,y+0.13,oak)}
        for z in [-0.32,-1.69,-3.06] {f.box((l+r)/2,z,r-l,0.14,head-0.125,head,oak)}
        let side=Front(m,f.point(r,-2.14),f.n)
        doorOnFlank(side)
        for x in [l,r] {
            f.box(x,-d/2,0.068,d,0.05,0.33,0x51483e)
            f.box(x,-d/2,0.118,d,head-0.18,head,oak)
            f.box(x,0.05,0.125,0.18,-0.43,head,oak)
            let sign=x==l ? 1.0 : -1.0
            strip(P(x,head-0.51),P(x+sign*0.45,head),0.096,0.11,oak)
        }
        f.box(w/2,0.12,w,0.41,head,h,ochre)
        f.box(w/2,0.205,w,0.421,head-0.08,head+0.081,oak)
        f.box(w/2,0.225,w,0.425,head+0.081,head+0.114,0x58412b)
        f.panel((w+r)/2,0.031,w-r,-0.44,0.47,0x857663)
        downpipe(w-0.068,0.414,h+0.035)
        downpipe(0.062,0.445,h+0.035)
        f.panel(5.75,0.058,0.21,0.29,0.483,0x3c3934)
        window(4.77,0.065,1.4,1.08,2.45,4,5,sash)
        window(4.49,0.379,1.52,3.62,5.03,4,6,sash)
        window(0.99,0.379,0.87,3.56,4.43,2,1,sash,sash)
        gable(1.72,w,4.16,0.336,6.12,h,7.74,ochre,0x854d3d)
        m.quad(pt(0,0.359,h),pt(1.72,0.359,h),pt(4.16,-2.59,7.74),pt(0,-2.59,7.74),0x854d3d)
        m.quad(pt(0,-2.59,7.74),pt(4.16,-2.59,7.74),pt(4.16,-5.7,h),pt(0,-5.7,h),0x854d3d)
        f.box(0.87,0.33,1.78,0.166,h-0.12,h+0.012,black)
        chimney(2.13,-2.8,6.15,8.86,1)
    }
    func doorOnFlank(_ side:Front) {
        side.panel(0,0.023,1.17,-0.3,2.3,black)
        side.panel(0,0.049,0.98,0.14,2.21,0x574535)
        side.panel(0,0.066,0.84,1.08,2.12,pane)
        side.box(0,0.091,0.038,0.05,1.08,2.12,sash)
        for y in [1.4,1.79] {side.box(0,0.091,0.86,0.05,y,y+0.03,sash)}
    }
    func brickBay(_ w:Double,_ h:Double) {
        let red=0x9b5137
        f.panel(w/2,0.01,w,-0.5,h,red)
        f.panel(w/2,0.029,w,-0.5,0.43,black)
        // The cross-gable only covers the upper sash. A short slate
        // slope returns to the party wall above the entrance.
        gable(1.38,w-0.28,w*0.574,0.094,5.52,h,8.26,red,0x514f57)
        m.quad(pt(0,0.116,h),pt(1.38,0.116,h),pt(w*0.574,-2.61,8.26),pt(0,-2.61,8.26),0x514f57)
        f.box(0.69,0.12,1.4,0.146,h-0.117,h+0.026,black)
        downpipe(w-0.105,0.145,h)
        f.box(w-0.164,0.11,0.31,0.149,h-0.124,h+0.018,black)
        window(3.20,0.165,0.73,6.24,7.28,1,1,sash)
        window(3.17,0.084,1.89,3.48,5.17,1,2,sash)
        for side in [-1.0,1.0] {f.box(3.17+side*0.456,0.14,0.084,0.062,3.49,5.12,sash)}
        f.arch(3.17,0.116,5.19,0.998,0.137,0.132,0x7d422e)
        door(1.17,0.095,0.869,2.46,0x853a24)
        f.panel(1.17,0.152,0.81,2.21,2.438,0x28413b)
        f.box(1.17,0.163,0.94,0.077,2.145,2.212,black)
        let outline=BellLane.bayOutline
        for (a,b) in zip(outline,outline.dropFirst()) {
            let p=f.point(a.x,a.y),q=f.point(b.x,b.y)
            let side=Front(m,(p+q)/2,q-p), span=distance(p,q)
            side.box(0,-0.052,span,0.108,-0.23,0.97,black)
            side.box(0,-0.052,span,0.108,0.97,2.96,sash)
            side.box(0,0.026,span,0.14,1.008,1.096,0xcac5bb)
            side.box(0,0.024,span,0.145,2.771,2.845,0xd3cfc5)
            // Each return looks along the High Street in a different direction.
            let i=world.residential.register(side,1.65,"bell/bay/\(a.x)")
            Elevation(f:side,world:world,probe:i).window(0,0.025,span-0.076,1.10,2.67,1,2,sash)
            side.box(0,0,span+0.095,0.194,2.95,3.09,lead)
            m.tri(v(p,3.09),v(q,3.09),pt(3.34,0,3.28),lead)
        }
        f.box(2.55,0.076,5.07,0.16,3.03,3.146,black)
        chimney(4.03,-2.93,5.06,9.37,2)
    }
    func inn(_ w:Double,_ h:Double) {
        f.panel(w/2,0.015,w,-0.41,h,0xe6d9c0)
        f.box(w/2,0.068,w,0.14,-0.3,0.41,black)
        for x in [1.32,5.15,9.42] {
            window(x,0.095,1.52,0.74,2.25,4,4,black,lead)
            f.box(x,0.185,1.77,0.21,2.28,2.41,black)
            gable(x-0.84,x+0.84,x,0.125,1.72,h,h+0.99,0xe6d9c0,0x554847)
            window(x,0.187,0.88,h-0.63,h+0.32,2,2,black)
        }
        for x in [3.19,7.23] {door(x,0.056,1.085,2.35,0x402c23)}
        f.box(w/2,0.096,w,0.23,2.49,2.61,black)
    }
}

extension World {
    func bellFront(_ b:Building,_ m:Batch,_ a:P,_ end:P,_ h:Double)->Bool {
        guard let (i,j)=BellLane.faces[b.id] else {return false}
        let p=b.points[i],q=b.points[j]
        let main=(a==p && end==q) || (a==q && end==p)
        let neighbour=b.id==BellLane.croft && (a==b.points[2] && end==p || end==b.points[2] && a==p)
        guard main || neighbour else {return false}
        let first=m.vert.count, ground=m.offset
        let f=Front(m,neighbour ? b.points[2]:p,neighbour ? p-b.points[2]:q-p)
        let w=distance(a,end)
        let view=Front(m,f.point(w/2,b.id==BellLane.bay ? 0.58:0),f.u)
        let probe=residential.register(view,3.0,"bell/\(b.id)/\(main)")
        let facade=Elevation(f:f,world:self,probe:probe)
        if neighbour {
            // The OS outline combines the cottage with the taller brick range.
            f.box(w*0.67,-3.04,w*0.66,6.08,-0.52,8.29,0xa45b41)
            f.box(w*0.67,-0.01,w*0.66,0.24,8.24,8.37,0x684338)
            for x in [9.07,12.41,15.77,19.65] {
                for y in [1.01,3.54,6.23] {facade.window(x,0.082,1.31,y,y+1.57,2,2,0xd7bd97)}
            }
            facade.door(21.54,0.083,0.91,2.4,0x304337)
            f.panel(w*0.17,0,w*0.34,-0.56,h,0xa56145)
            for x in [1.5,4.7] {facade.window(x,0.062,1.3,1.04,2.65,3,3,0xe5d6c1)}
        } else {
            switch b.id {
            case BellLane.croft:facade.croft(w)
            case BellLane.house:facade.georgian(w,h)
            case BellLane.jetty:
                precondition(p==BellLane.origin && dot(f.u,BellLane.axis)>0.99999)
                jettyPlan=b.points
                let l=BellLane.left,r=BellLane.right,d=BellLane.depth
                jettyPlan.insert(contentsOf:[f.point(l,0),f.point(l,-d),f.point(r,-d),f.point(r,0)],at:j)
                facade.overhang(w,h)
                m.offset=0
                surface([f.point(l,0),f.point(l,-d),f.point(r,-d),f.point(r,0)],0.148,0x69625b)
                m.offset=ground
            case BellLane.bay:
                precondition(i==b.points.count-1 && j==0)
                bayPlan=b.points+BellLane.bayOutline.map {f.point($0.x,$0.y)}
                facade.brickBay(w,h)
            default:facade.inn(w,h)
            }
        }
        // Keep local shot tests restricted to the parcel the ray enters.
        var shell=bellShell[b.id] ?? []
        for i in stride(from:first,to:m.vert.count,by:3) where !m.vert[i].isPaving {
            shell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos)))
        }
        bellShell[b.id]=shell
        if main && b.id==BellLane.croft {facade.plainTiles(w)}
        return true
    }
}

func checkBellLane() {
    precondition(world.bellShell.count==5)
    let middle=(BellLane.left+BellLane.right)/2
    func at(_ z:Double)->P {BellLane.point(middle,z)}
    for j in -38...25 {precondition(world.clear(at(Double(j)/10)))}
    let eye=world.survey.point(at(1.7),1.71)
    let inside=world.survey.point(at(-2.2),1.71)
    precondition(world.unobstructed(eye,inside))
    let gate=world.contact(eye,world.survey.point(at(-5),1.71))!
    let depth=dot(P(gate.point.x,gate.point.z)-BellLane.origin,BellLane.out)
    precondition(abs(depth+BellLane.depth)<0.03)
    let ceiling=world.contact(inside,inside+V(0,5,0))!
    precondition(ceiling.point.y>inside.y+0.6 && ceiling.point.y<inside.y+1.4)
    var visit=Run(exploring:true)
    visit.position=at(2.2)
    visit.yaw=atan2(BellLane.out.x,BellLane.out.y)
    for _ in 0..<191 {_=visit.advance(Run.step,Controls(move:P(0,1)))}
    precondition(dot(visit.position-BellLane.origin,BellLane.out) < -3.8 && world.clear(visit.position))
    let bay=world.town.buildings.first{$0.id==BellLane.bay}!
    let along=normalize(bay.points[0]-bay.points[3])
    let centre=bay.points[3]+along*3.34, outward=P(-along.y,along.x)
    precondition(!world.clear(centre+outward*0.68) && world.clear(centre+outward*1.05))
    let glass=world.contact(world.survey.point(centre+outward*2,1.6),world.survey.point(centre,1.6))!
    precondition(dot(P(glass.point.x,glass.point.z)-centre,outward)>0.54)
    let cottage=world.survey.buildings.first{$0.id==BellLane.croft}!
    let mid=(cottage.points[3]+cottage.points[4])/2
    let u=normalize(cottage.points[4]-cottage.points[3]),n=P(-u.y,u.x)
    for p in [mid+n*0.54,centre+outward*1.05,at(0.52)] {
        precondition(abs(world.streetRise(p)-Streets.raised)<0.001)
    }
    // Shoot into the bare plaster below the sill at the edge of No. 24.
    let masonry=BellLane.point(5.96,0)
    let eyeLevel=world.survey.height(masonry)+1.55
    let strike=world.contact(v(masonry+BellLane.out,eyeLevel),v(masonry-BellLane.out,eyeLevel))!
    precondition(abs(dot(P(strike.point.x,strike.point.z)-masonry,BellLane.out))<0.003)
    let ridge=mid-n*3.17
    let roof=world.contact(world.survey.point(ridge,13),world.survey.point(ridge,3))!
    let ground=world.survey.height(cottage.points.reduce(P.zero,+)/Double(cottage.points.count))
    precondition(abs(roof.point.y-ground-7.583)<0.01)
    let door=cottage.points[3]+u*4.74
    let panel=world.contact(v(door+n*1.0,ground+1.16),v(door-n*0.4,ground+1.16))!
    precondition(abs(dot(P(panel.point.x,panel.point.z)-door,n)+0.104)<0.003)
    print("Validated Croft Cottage ridge, recessed door, Bell Lane paving, projecting bay, carriageway approach, headroom and rear gate")
}
