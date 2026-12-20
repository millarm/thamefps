import SceneKit
import simd

extension World {
    func townHall(_ m:Batch) {
        // Local x runs across the High Street frontage. Local z follows the ridge.
        let along=normalize(P(16.06,15.66)), across=P(along.y,-along.x)
        let origin=P(-1.99,-1.94)
        func pt(_ x:Double,_ z:Double)->P {origin+across*x+along*z}
        let stone=0xd3c2a7, red=0x9b4832, slate=0x454451, glass=0x465465
        func block(_ x:Double,_ z:Double,_ w:Double,_ d:Double,_ y:Double,_ top:Double,_ tint:Int) {
            let p=[pt(x-w/2,z-d/2),pt(x-w/2,z+d/2),pt(x+w/2,z+d/2),pt(x+w/2,z-d/2)]
            for (a,b) in edges(p) {m.wall(a,b,y,top,tint)}
            m.quad(v(p[0],top),v(p[1],top),v(p[2],top),v(p[3],top),tint)
        }
        block(0,0,9.7,22.43,-0.45,8.4,red)
        for h in [0.55,3.8,8.3] {block(0,0,10,22.64,h,h+0.15,stone)}
        for s in [-1.0,1.0] {
            let a=pt(-5.05,s*11.35), b=pt(5.05,s*11.35), peak=v(pt(0,s*11.35),12.65)
            m.tri(v(a,8.4),v(b,8.4),peak,red)
            for x in [-5.05,5.05] {
                let edge=v(pt(x,s*11.4),8.35), ridge=v(pt(0,s*11.4),12.7)
                m.quad(edge,ridge,ridge+V(0,0.27,0),edge+V(0,0.27,0),stone)
            }
            m.quad(v(pt(5.05*s,-11.35),8.45),v(pt(5.05*s,11.35),8.45),v(pt(0,11.35),12.65),v(pt(0,-11.35),12.65),slate)
            for side in [true,false] {
                if !side && s<0 {continue}
                let count=side ? 6:3
                for i in 0..<count {
                    let pos=side ? (Double(i)-2.5)*3.58:Double(i-1)*3.05
                    for level in 0...2 {
                        if level==2 && (side || pos != 0) {continue}
                        let door = !side && pos==0 && level==0
                        let low=door ? 0.08:Double(level)*3.76+0.88
                        let high=Double(level)*3.76+(level==2 ? 2.75:3.12)
                        func face(_ off:Double,_ w:Double,_ y:Double,_ t:Double,_ depth:Double,_ tint:Int){
                            if side {block(s*(4.85+depth),pos+off,0.09,w,y,t,tint)}
                            else {block(pos+off,s*(11.35+depth),w,0.1,y,t,tint)}
                        }
                        let front=side ? Front(m,pt(s*4.85,pos),-along*s) : Front(m,pt(pos,s*11.35),across*s)
                        let rise=level==2 || (side && level==1) ? 0.73:0.31
                        for j in 0..<24 {
                            let t=Double(j)*Double.pi/24, next=Double(j+1)*Double.pi/24
                            m.tri(v(front.point(0,0.12),high),v(front.point(cos(next),0.12),high+rise*sin(next)),v(front.point(cos(t),0.12),high+rise*sin(t)),glass)
                        }
                        front.arch(0,0.185,high,1,rise,0.12,stone)
                        front.arch(0,0.19,high,1.12,rise+0.12,0.13,0x793928)
                        front.arch(0,0.20,high,1.25,rise+0.25,0.085,stone)
                        front.box(0,0.22,0.18,0.10,high+rise+0.14,high+rise+0.39,stone)
                        face(0,2.25,low-0.1,high,0.05,stone)
                        face(0,1.95,low,high,0.11,door ? 0x282534:glass)
                        for offset in [-0.34,0.34] {face(offset,0.1,low,high+rise*0.92,0.18,stone)}
                        face(0,2,high-0.73,high-0.66,0.17,stone)
                        if !door {
                            for q in [-0.66,0,0.66] {face(q,0.027,low,high,0.17,0xcac7bb)}
                            face(0,2,high-1.42,high-1.38,0.17,0xdedacc)
                            face(0,2.04,high-0.03,high+0.025,0.17,stone)
                        }
                        face(0,2.42,low-0.14,low,0.2,stone)
                        if door {
                            for k in [-1.0,1.0] {face(k*1.18,0.24,0,3.8,0.27,stone)}
                            face(0,2.8,3.54,4.12,0.3,stone)
                            front.box(0,0.35,3.2,0.44,3.48,3.64,0xa08c73)
                            front.sign("THAME TOWN HALL",2.5,0.20,0.38,3.87,0x40352c)
                            for k in [-1.0,1.0] {
                                front.box(1.33*k,0.23,0.28,0.35,0,3.5,stone)
                                front.box(1.33*k,0.24,0.44,0.43,0,0.88,red)
                                front.box(1.33*k,0.24,0.44,0.43,3.28,3.48,stone)
                                for j in 0..<3 {
                                    let y=0.25+Double(j)*0.82
                                    front.panel(k*0.32,0.21,0.56,y,y+0.68,0x402931)
                                    front.panel(k*0.32,0.22,0.47,y+0.05,y+0.63,0x241d24)
                                }
                            }
                        }
                    }
                }
            }
        }
        for s in [-1.0,1.0] {
            for z in [-10.94,-7.16,-3.58,0,3.58,7.16,10.94] {
                block(s*4.9,z,0.42,0.46,-0.1,4.34,red)
                block(s*4.9,z,0.49,0.53,4.3,4.47,stone)
                block(s*4.9,z,0.46,0.51,0.44,0.65,stone)
            }
            for z in [-10.72,10.72] {block(s*5.13,z,0.105,0.105,0.05,8.46,0x29282a)}
            block(s*3.86,0,0.86,1.17,8.25,12.55,red)
            block(s*3.86,0,1.01,1.32,12.42,12.75,0x62382b)
            for i in 0..<30 {
                let x=Double(i)*0.326-4.73
                let h=8.27+(5.05-abs(x))*0.85
                block(x,s*11.39,0.115,0.2,h-0.09,h+0.07,stone)
            }
            let f=Front(m,pt(s*4.85,-8.95),-along*s)
            f.box(0,-1.02,3.18,2.24,8.24,9.98,red)
            f.panel(0,0.13,2.56,8.46,9.85,stone)
            for i in [-0.78,0.0,0.78] {f.panel(i,0.15,0.61,8.57,9.72,glass)}
            m.tri(v(f.point(-1.65,0.16),9.98),v(f.point(1.65,0.16),9.98),v(f.point(0,0.16),11.38),red)
            for k in [-1.0,1.0] {
                m.quad(v(f.point(k*1.78,0.25),9.96),v(f.point(k*1.78,-2.61),9.96),v(f.point(0,-2.61),11.45),v(f.point(0,0.25),11.45),slate)
            }
        }
        marketGable(Front(m,pt(0,-11.35),-across))
        let turret=pt(0,-9.6)
        block(0,-9.6,2.5,2.5,11.3,15.3,0x474446)
        block(0,-9.6,2.93,2.93,15.35,15.44,0x242529)
        block(0,-9.6,2.74,2.74,12.76,12.85,0x292a30)
        for x in [-1.21,1.21] {for z in [-10.81,-8.39] {block(x,z,0.17,0.17,11.32,15.4,0x242429)}}
        for h in [12.83,15.18] {block(0,-9.6,2.85,2.85,h,h+0.16,0x675e51)}
        for i in 0..<4 {
            let angle=Double(i)*Double.pi/2
            let normal=across*cos(angle)+along*sin(angle), tangent=P(-normal.y,normal.x)
            let base=turret+normal*1.26
            let center=v(base,14.12)
            let f=Front(m,base,-tangent)
            f.circle(0,-0.005,14.12,1.065,0x161b23)
            for s in [-1.0,1.0] {
                for h in [13.24,15.0] {
                    f.circle(s*0.954,0.013,h,0.109,0xae905a)
                    f.circle(s*0.954,0.019,h,0.066,0x302a27)
                }
                f.box(s*1.125,0.025,0.063,0.09,12.98,15.18,0x937647)
            }
            f.circle(0,0.008,14.12,0.965,0xb0925d)
            f.circle(0,0.011,14.12,0.925,0xe2dfcf)
            f.circle(0,0.014,14.12,0.648,0x35312e)
            f.circle(0,0.016,14.12,0.628,0xf5ebd7)
            let numerals=["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"]
            for j in 0..<12 {
                let theta=Double(j)*Double.pi/6
                let radial=v(-tangent*sin(theta),cos(theta))
                let horizontal=v(-tangent*cos(theta),-sin(theta))
                let origin=center+v(normal*0.021,0)+radial*0.775
                let chars=Array(numerals[j])
                for (i,ch) in chars.enumerated() {
                    let p=origin+horizontal*((Double(i)-Double(chars.count-1)/2)*0.092)
                    func stroke(_ a:Double,_ b:Double) {
                        let top=p+radial*0.1+horizontal*a, low=p-radial*0.1+horizontal*b
                        let w=horizontal*0.014
                        m.quad(top-w,top+w,low+w,low-w,0x252327)
                    }
                    if ch=="I" {stroke(0,0)}
                    else if ch=="V" {stroke(-0.04,0);stroke(0.04,0)}
                    else {stroke(-0.038,0.038);stroke(0.038,-0.038)}
                }
            }
            for q in [-0.9,-0.3,0.3,0.9] {
                f.panel(q,0.025,0.45,12.21,12.75,0x1e2025)
                for k in 0..<5 {
                    let y=12.24+Double(k)*0.103
                    f.box(q,0.048,0.44,0.074,y,y+0.035,0x77716b)
                }
            }
            m.wall(base+normal*0.032-tangent*0.031,base+normal*0.032+tangent*0.031,14.02,14.86,0x151819)
            m.wall(base+normal*0.039,base+normal*0.039+tangent*0.54,14.08,14.16,0x151819)
            f.circle(0,0.055,14.12,0.088,0x24201b)
            f.circle(0,0.061,14.12,0.038,0xc0a363)
            let left=turret+normal*1.62+tangent*1.62, right=turret+normal*1.62-tangent*1.62
            let l=turret+normal*0.49+tangent*0.49, r=turret+normal*0.49-tangent*0.49
            m.quad(v(left,15.4),v(right,15.4),v(r,16.0),v(l,16.0),slate)
            m.tri(v(l,16),v(r,16),v(turret,19.5),slate)
        }
        block(0,-9.6,0.075,0.075,19.4,20.7,0x292b2e)
        for i in 0..<7 {
            let w=0.28*sqrt(1-pow((Double(i)-3)/3.5,2))
            let h=19.42+0.04*Double(i)
            block(0,-9.6,w,w,h,h+0.04,0xac8751)
        }
        for i in 0..<2 {
            let axis=i==0 ? across:along
            let a=turret-axis*0.71, b=turret+axis*0.71
            m.wall(a,b,20.18,20.23,0x292b2e)
            m.tri(v(b,20.08),v(b,20.33),v(b+axis*0.27,20.205),0x292b2e)
            m.wall(a,a+axis*0.23,20.09,20.32,0x292b2e)
        }
        block(0,-9.6,0.12,0.12,20.62,20.74,0xb19159)
    }
}

extension World {
    /// Northwest gable facing the market. The upper central sash and stone
    /// panels are continuous across the line of the eaves.
    func marketGable(_ f:Front) {
        let red=0x9b4832, buff=0xccb698, cream=0xe6d7bf, iron=0x26272b
        let glass=0x465465, shade=0x73432e
        func window(_ x:Double,_ bottom:Double,_ spring:Double,_ rise:Double,_ radius:Double,_ trim:Bool) {
            let frame=trim ? buff:cream
            f.panel(x,0.041,2*radius+0.18,bottom-0.1,spring,shade)
            f.panel(x,0.058,2*radius,bottom,spring,glass)
            for i in 0..<32 {
                func rim(_ j:Int)->V {
                    let a=Double(j)*Double.pi/32
                    return v(f.point(x+radius*cos(a),0.058),spring+rise*sin(a))
                }
                f.m.tri(v(f.point(x,0.058),spring),rim(i+1),rim(i),glass)
            }
            f.arch(x,0.166,spring,radius,rise,0.125,frame)
            f.arch(x,0.135,spring,radius+0.125,rise+0.125,0.095,shade)
            f.arch(x,0.146,spring,radius+0.22,rise+0.22,0.094,buff)
            f.box(x,0.145,0.2,0.19,spring+rise+0.07,spring+rise+0.36,buff)
            for sign in [-1.0,1.0] {
                f.box(x+sign*(radius+0.056),0.098,0.12,0.17,bottom-0.09,spring,frame)
                f.box(x+sign*radius/3,0.113,0.10,0.155,bottom,spring+rise*0.945,frame)
                f.panel(x+sign*radius*2/3,0.112,0.025,bottom,spring+rise*0.755,cream)
            }
            f.panel(x,0.112,0.025,bottom,spring+rise,cream)
            let mid=(bottom+spring)*0.5
            for y in [(bottom+mid)/2,mid,(mid+spring)/2,spring] {
                f.panel(x,0.118,2*radius,y-0.016,y+0.016,cream)
            }
            f.box(x,0.12,2*radius,0.092,mid-0.034,mid+0.034,frame)
            f.box(x,0.14,radius*2+0.43,0.32,bottom-0.132,bottom+0.016,buff)
        }
        for sign in [-1.0,1.0] {
            let x=sign*3.13
            window(x,1.13,2.77,0.22,1.01,false)
            window(x,4.96,6.45,0.23,1.01,false)
            f.box(x,0.075,3.55,0.15,0.79,0.88,0x713823)
            f.box(x,0.085,3.55,0.175,3.83,3.93,shade)
            f.box(x,0.105,3.55,0.21,3.93,4.04,red)
            f.box(x,0.075,3.52,0.14,8.01,8.11,shade)
            for i in 0..<15 {f.box(x+Double(i-7)*0.216,0.11,0.105,0.12,8.10,8.25,buff)}
            // Brick piers with pale bands and tapering stone finials.
            let k=1.41*sign
            f.box(k,0.13,0.38,0.34,4.28,8.68,red)
            for y in [4.57,5.65,6.73,7.81,8.47] {f.box(k,0.145,0.44,0.37,y,y+0.086,buff)}
            f.box(k,0.16,0.52,0.39,8.49,8.68,buff)
            for j in 0..<4 {
                let w=0.36-Double(j)*0.061
                f.box(k,0.17,w,w,8.68+0.18*Double(j),8.86+0.18*Double(j),cream)
            }
            f.box(k,0.22,0.49,0.43,-0.26,1.04,red)
            f.box(k,0.25,0.57,0.53,0.91,1.09,buff)
            f.box(k,0.23,0.25,0.35,1.08,3.48,cream)
            f.box(k,0.23,0.4,0.45,3.36,3.53,buff)
            f.box(k,0.27,0.52,0.51,3.51,3.68,buff)
            // Lamps on the upper sill with swept iron supports.
            f.box(x,0.24,0.105,0.13,4.02,4.72,iron)
            f.box(x,0.41,0.085,0.47,4.56,4.64,iron)
            f.box(x,0.63,0.23,0.22,4.57,4.94,iron)
            f.panel(x,0.749,0.17,4.64,4.88,0xb7bbb0)
            f.box(x,0.63,0.34,0.32,4.94,5.01,iron)
            f.box(x,0.63,0.08,0.08,5.01,5.12,iron)
            f.box(sign*0.952,0.077,0.35,0.105,1.10,1.81,iron)
            f.panel(sign*0.952,0.141,0.31,1.14,1.77,sign<0 ? cream:0xae8054)
            if sign>0 {
                for (i,word) in ["TOWN","HALL","THAME","TOWN","COUNCIL"].enumerated() {
                    f.sign(word,0.266,0.055,0.158,1.63-Double(i)*0.098,0x342920,x)
                }
                continue
            }
            for j in 0..<4 {
                let y=1.27+Double(j)*0.117
                f.panel(sign*0.952,0.151,0.22,y,y+0.02,shade)
            }
        }
        window(0,4.86,6.38,0.18,1.04,true)
        window(0,7.92,9.21,0.62,1.04,true)
        f.box(0,0.138,2.31,0.27,6.57,7.85,buff)
        for i in [-0.71,0.0,0.71] {
            f.panel(i,0.279,0.63,6.71,7.72,0x998365)
            f.panel(i,0.289,0.56,6.76,7.65,0xd7c3a7)
        }
        f.box(0,0.17,2.44,0.36,7.78,7.92,cream)
        f.box(0,0.23,3.25,0.49,3.68,4.64,buff)
        f.box(0,0.265,3.46,0.58,3.68,3.82,0x96846e)
        f.box(0,0.29,3.49,0.62,4.56,4.74,cream)
        f.panel(0,0.491,2.76,3.89,4.49,0x937963)
        f.panel(0,0.502,2.68,3.93,4.45,0xd8c8ac)
        f.sign("THAME TOWN HALL",2.4,0.201,0.521,4.19,0x655643)
        f.arch(0,0.16,2.65,1.08,0.49,0.16,buff)
        f.arch(0,0.13,2.65,1.24,0.65,0.105,shade)
        f.arch(0,0.14,2.65,1.345,0.755,0.09,buff)
        f.panel(0,0.052,1.37,0,2.68,0x13181d)
        f.arch(0,0.085,2.62,0.675,0.21,0.109,cream)
        for side in [-1.0,1.0] {
            f.box(side*0.717,0.08,0.102,0.16,-0.05,2.67,cream)
            f.panel(side*0.317,0.083,0.61,0.06,2.55,0x24364a)
            for j in 0..<3 {
                let y=0.17+Double(j)*0.777
                f.panel(side*0.317,0.092,0.49,y,y+0.66,0x192331)
                f.panel(side*0.317,0.101,0.40,y+0.052,y+0.6,0x26374a)
            }
            f.box(side*0.077,0.12,0.042,0.082,1.03,1.33,0xc3a470)
            f.panel(side*0.977,0.08,0.34,2.02,2.61,cream)
            for k in 0..<3 {
                let y=2.06+Double(k)*0.18
                f.panel(side*0.977,0.092,0.25,y,y+0.134,glass)
            }
        }
        f.box(0,0.27,1.55,0.55,-0.25,0.215,0x84786c)
    }
}
