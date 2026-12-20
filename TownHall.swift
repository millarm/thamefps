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
        let turret=pt(0,-9.6)
        block(0,-9.6,2.5,2.5,11.3,15.3,0xebe4d6)
        for x in [-1.21,1.21] {for z in [-10.81,-8.39] {block(x,z,0.17,0.17,11.32,15.4,0x242429)}}
        for h in [12.83,15.18] {block(0,-9.6,2.85,2.85,h,h+0.23,stone)}
        for i in 0..<4 {
            let angle=Double(i)*Double.pi/2
            let normal=across*cos(angle)+along*sin(angle), tangent=P(-normal.y,normal.x)
            let base=turret+normal*1.26
            let center=v(base,14.12)
            let f=Front(m,base,-tangent)
            f.circle(0,-0.005,14.12,1.065,0x161b23)
            for j in 0..<12 {
                let theta=Double(j)*Double.pi/6
                let d=v(tangent*sin(theta),cos(theta))
                let t=v(tangent*cos(theta),-sin(theta))*0.036
                let c=center+v(normal*0.018,0)
                m.quad(c+d*0.74-t,c+d*0.74+t,c+d*0.93+t,c+d*0.93-t,0x19191e)
            }
            for q in [-0.9,-0.3,0.3,0.9] {f.panel(q,0.025,0.4,12.21,12.79,0x303036)}
            for j in 0..<32 {
                func clock(_ k:Int)->V {
                    let t=Double(k)*Double.pi/16
                    return center+v(tangent*(0.92*cos(t)),0.92*sin(t))
                }
                m.tri(center,clock(j),clock(j+1),0xf3e9ce)
            }
            m.wall(base+normal*0.02-tangent*0.035,base+normal*0.02+tangent*0.035,14.1,14.86,0x151819)
            m.wall(base+normal*0.03,base+normal*0.03+tangent*0.54,14.07,14.17,0x151819)
            let left=turret+normal*1.62+tangent*1.62, right=turret+normal*1.62-tangent*1.62
            let l=turret+normal*0.49+tangent*0.49, r=turret+normal*0.49-tangent*0.49
            m.quad(v(left,15.4),v(right,15.4),v(r,16.0),v(l,16.0),slate)
            m.tri(v(l,16),v(r,16),v(turret,19.5),slate)
        }
        block(0,-9.6,0.075,0.075,19.4,20.7,0x292b2e)
        block(0,-9.6,1.35,0.05,20.28,20.34,0x292b2e)
    }
}
