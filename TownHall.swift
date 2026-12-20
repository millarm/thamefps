import SceneKit
import simd

extension World {
    func townHall(_ m:Batch) {
        // Local x runs across the High Street frontage. Local z follows the ridge.
        let along=normalize(P(16.06,15.66)), across=P(along.y,-along.x)
        let origin=P(-1.99,-1.94)
        func pt(_ x:Double,_ z:Double)->P {origin+across*x+along*z}
        let stone=0xe6cfaa, red=0xa44932, slate=0x454451, glass=0x344452
        func block(_ x:Double,_ z:Double,_ w:Double,_ d:Double,_ y:Double,_ top:Double,_ tint:Int) {
            let p=[pt(x-w/2,z-d/2),pt(x-w/2,z+d/2),pt(x+w/2,z+d/2),pt(x+w/2,z-d/2)]
            for (a,b) in edges(p) {m.wall(a,b,y,top,tint)}
            m.quad(v(p[0],top),v(p[1],top),v(p[2],top),v(p[3],top),tint)
        }
        block(0,0,9.7,22.43,0,8.4,red)
        for h in [0.55,3.8,4.05,7.96,8.3] {block(0,0,10,22.64,h,h+0.15,stone)}
        for s in [-1.0,1.0] {
            let a=pt(-5.05,s*11.35), b=pt(5.05,s*11.35), peak=v(pt(0,s*11.35),12.65)
            m.tri(v(a,8.4),v(b,8.4),peak,red)
            for x in [-5.05,5.05] {
                let edge=v(pt(x,s*11.4),8.35), ridge=v(pt(0,s*11.4),12.7)
                m.quad(edge,ridge,ridge+V(0,0.27,0),edge+V(0,0.27,0),stone)
            }
            m.quad(v(pt(5.05*s,-11.35),8.45),v(pt(5.05*s,11.35),8.45),v(pt(0,11.35),12.65),v(pt(0,-11.35),12.65),slate)
            for side in [true,false] {
                let count=side ? 7:3
                for i in 0..<count {
                    let pos=Double(i-count/2)*(side ? 3.08:3.05)
                    for level in 0...2 {
                        if level==2 && (side || pos != 0) {continue}
                        let door = !side && pos==0 && level==0
                        let low=door ? 0.08:Double(level)*3.76+0.88
                        let high=Double(level)*3.76+(level==2 ? 2.95:3.35)
                        func face(_ off:Double,_ w:Double,_ y:Double,_ t:Double,_ depth:Double,_ tint:Int){
                            if side {block(s*(4.85+depth),pos+off,0.09,w,y,t,tint)}
                            else {block(pos+off,s*(11.35+depth),w,0.1,y,t,tint)}
                        }
                        face(0,2.25,low-0.1,high+0.12,0.05,stone)
                        face(0,1.95,low,high,0.11,door ? 0x283532:glass)
                        for offset in [-0.34,0.34] {face(offset,0.1,low,high,0.18,stone)}
                        face(0,2,high-0.85,high-0.77,0.17,stone)
                        face(0,2.42,low-0.14,low,0.2,stone)
                        if door {
                            for k in [-1.0,1.0] {face(k*1.18,0.24,0,3.8,0.27,stone)}
                            face(0,2.8,3.54,4.12,0.3,stone)
                        }
                    }
                }
            }
        }
        let turret=pt(0,-9.6)
        block(0,-9.6,2.5,2.5,11.3,15.3,0x64594e)
        for h in [12.83,15.18] {block(0,-9.6,2.85,2.85,h,h+0.23,stone)}
        for i in 0..<4 {
            let angle=Double(i)*Double.pi/2
            let normal=across*cos(angle)+along*sin(angle), tangent=P(-normal.y,normal.x)
            let base=turret+normal*1.26
            let center=v(base,14.12)
            for j in 0..<32 {
                func clock(_ k:Int)->V {
                    let t=Double(k)*Double.pi/16
                    return center+v(tangent*(0.92*cos(t)),0.92*sin(t))
                }
                m.tri(center,clock(j),clock(j+1),0xf3e9ce)
            }
            m.wall(base+normal*0.02-tangent*0.035,base+normal*0.02+tangent*0.035,14.1,14.86,0x151819)
            m.wall(base+normal*0.03,base+normal*0.03+tangent*0.54,14.07,14.17,0x151819)
            m.tri(v(turret+normal*1.55+tangent*1.55,15.4),v(turret+normal*1.55-tangent*1.55,15.4),v(turret,19.5),slate)
        }
        block(0,-9.6,0.075,0.075,19.4,20.7,0x292b2e)
    }
}
