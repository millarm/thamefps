import Foundation
import simd

extension World {
    /// Front elevation of the former County Court at 79 High Street. The
    /// entrance elevation runs from the first to last mapped vertex.
    func museum(_ b:Building,_ m:Batch) {
        let a=b.points[0], end=b.points.last!
        let f=Front(m,(a+end)/2,end-a)
        let earth=survey.height(f.origin)
        m.offset=earth
        let red=0xb36343, orange=0xc16a43, dark=0x5c3c39, stone=0xb3a38b
        let white=0xefe9db, glass=0x344451, iron=0x27262b, slate=0x514f57
        func p(_ x:Double,_ z:Double,_ y:Double)->V {v(f.point(x,z),y)}
        func hip(_ left:Double,_ right:Double,_ front:Double,_ back:Double,_ low:Double,_ high:Double,_ along:Bool) {
            let a=p(left,front,low), b=p(right,front,low), c=p(right,back,low), d=p(left,back,low)
            let x=(left+right)/2,z=(front+back)/2
            let l=along ? p(left+2.35,z,high):p(x,front-2.6,high)
            let r=along ? p(right-2.35,z,high):p(x,back+2.6,high)
            if along {
                m.quad(a,b,r,l,slate);m.quad(c,d,l,r,slate)
                m.tri(a,l,d,slate);m.tri(b,c,r,slate)
            } else {
                m.quad(b,c,r,l,slate);m.quad(d,a,l,r,slate)
                m.tri(a,b,l,slate);m.tri(d,r,c,slate)
            }
        }
        // Three roof masses, including the higher former courtroom behind
        // the street range. The projecting east wing follows the OS outline.
        for (u,w) in edges(b.points) where u != end {m.wall(u,w,-0.65,4.35,0x964f3a)}
        f.box(0.1,-13.55,13.55,18.3,4.28,4.4,slate)
        f.box(-2.01,-13.18,9.25,15.92,4.32,6.41,red)
        hip(-6.72,2.7,-5.1,-21.35,6.42,8.85,false)
        f.box(5.83,-11.6,6.52,11.44,4.31,4.59,red)
        hip(2.45,9.18,-5.72,-17.48,4.59,5.91,false)
        hip(2.42,7.12,-17.38,-23.05,4.4,5.18,true)
        let centre = -0.75
        f.box(centre,-2.61,13.03,5.22,-0.5,5.32,red)
        hip(-7.43,5.93,0.31,-5.47,5.33,6.55,true)
        f.box(centre,-2.58,8.9,0.14,6.52,6.60,0x423e42)
        for (x,z,top) in [(-6.49,-1.92,7.67),(5.09,-1.87,7.83),(0.5,-5.12,8.01),(2.42,-5.13,8.07)] {
            f.box(x,z,0.57,0.82,5.25,top,0xa3593b)
            for (drop,w) in [(0.57,0.67),(0.39,0.76),(0.14,0.87)] {
                f.box(x,z,w,w+0.29,top-drop,top-drop+0.115,drop<0.2 ? stone:dark)
            }
            f.box(x,z,0.31,0.38,top,top+0.13,0x7d5037)
        }
        for (y,width,depth,tint) in [(0.24,0.085,0.13,dark),(4.92,0.08,0.11,dark),(5.1,0.14,0.19,orange),(5.27,0.106,0.31,iron)] {
            f.box(centre,0.05,13.16,depth,y,y+width,tint)
        }
        for j in 0..<54 {
            f.box(-7.12+Double(j)*0.24,0.14,0.13,0.145,4.99,5.11,red)
        }
        for j in 0..<38 {
            let x = -6.94+Double(j)*0.332
            f.panel(x,0.021,0.14,4.55,4.77,dark)
            f.panel(x,0.026,0.27,4.62,4.70,dark)
        }
        for x in [-7.0,-3.93,2.39,5.48] {
            f.box(x,0.065,0.86,0.22,-0.3,5.22,red)
            for j in 0..<12 {
                let y=Double(j)*0.425
                f.box(x,0.164,0.92,0.16,y,y+0.37,0xb96c49)
                f.box(x,0.167,0.92,0.17,y+0.37,y+0.397,0x87452d)
            }
            f.box(x,0.19,1,0.24,4.93,5.11,dark)
            f.box(x,0.19,1.08,0.33,5.09,5.23,orange)
        }
        // Deep voussoirs, a pale timber fanlight and recessed sash glazing.
        func opening(_ x:Double,_ door:Bool) {
            let y=3.31, r=0.635
            let low=door ? 0.39:1.55
            func rim(_ i:Int,_ radius:Double,_ z:Double)->V {
                let t=Double(i)*Double.pi/32
                return p(x+radius*cos(t),z,y+radius*sin(t))
            }
            for i in 0..<32 {
                m.tri(p(x,0.048,y),rim(i+1,r,0.048),rim(i,r,0.048),door ? white:0x20262e)
                m.quad(rim(i,r,0.045),rim(i+1,r,0.045),rim(i+1,r,0.235),rim(i,r,0.235),0x6a392a)
                m.quad(rim(i,r,0.235),rim(i+1,r,0.235),rim(i+1,1.03,0.235),rim(i,1.03,0.235),[0xbf6741,0xb75937,0xc7794b][i%3])
                m.quad(rim(i,1.03,0.235),rim(i+1,1.03,0.235),rim(i+1,1.03,0.02),rim(i,1.03,0.02),0xa45638)
            }
            f.arch(x,0.246,y,1.03,1.03,0.042,0x983f2c)
            f.arch(x,0.083,y,0.542,0.542,0.077,white)
            f.arch(x,0.084,y,0.37,0.37,0.032,white)
            for i in [11,21] {
                m.quad(rim(i,0.37,0.086),rim(i+1,0.37,0.086),rim(i+1,0.55,0.086),rim(i,0.55,0.086),white)
            }
            f.box(x,0.253,0.21,0.095,4.09,4.86,orange)
            f.box(x,0.25,0.29,0.108,4.71,4.89,orange)
            for side in [-1.0,1.0] {
                f.box(x+side*0.845,0.095,0.39,0.27,-0.34,y,red)
                f.box(x+side*0.845,0.146,0.48,0.33,3.10,3.26,stone)
                f.box(x+side*0.845,0.19,0.51,0.35,3.25,3.32,0xcab792)
                f.box(x+side*0.84,0.176,0.46,0.23,2.82,2.89,stone)
                f.box(x+side*0.594,0.059,0.085,0.07,low,y,door ? iron:white)
            }
            f.panel(x,0.058,1.11,low,y,door ? 0x242123:glass)
            f.panel(x,0.092,1.22,y-0.085,y+0.015,white)
            if door {
                for s in [-1.0,1.0] {
                    for (bottom,top) in [(0.54,1.22),(1.36,1.81),(1.98,3.10)] {
                        f.panel(x+0.276*s,0.074,0.436,bottom,top,0x141318)
                        f.panel(x+0.276*s,0.085,0.378,bottom+0.04,top-0.04,0x2d2929)
                    }
                    f.box(x+0.081*s,0.114,0.046,0.083,1.54,1.77,0xcba364)
                }
                for j in 0..<3 {
                    let top=0.39-Double(j)*0.14
                    f.box(x,0.26+Double(j)*0.34,1.72,0.355,-0.37,top,0x81796e)
                }
                return
            }
            for offset in [-0.29,0.0,0.29] {f.panel(x+offset,0.086,0.026,low,y,white)}
            for h in [1.57,2.19,2.47,2.73] {f.panel(x,0.092,1.18,h,h+0.045,white)}
            f.box(x,0.18,1.46,0.37,1.42,1.56,stone)
            f.panel(x,0.102,0.77,2.79,3.20,white)
            f.sign("THAME",0.67,0.15,0.122,3.074,iron,x)
            f.sign("museum",0.66,0.14,0.122,2.902,iron,x)
            for s in [-1.0,1.0] {
                f.panel(x,0.021,1.05,0.86+s*0.16,0.945+s*0.16,dark)
                f.panel(x+s*0.49,0.022,0.073,0.70,1.09,dark)
            }
        }
        for x in [-5.47,-1.97,0.51,3.94] {opening(x,x == -1.97)}
        for x in [-6.65,5.07] {
            f.box(x,0.31,0.093,0.11,-0.17,5.34,iron)
            for y in [0.59,2.37,4.83] {f.box(x,0.31,0.147,0.15,y,y+0.095,iron)}
        }
        f.box(centre,0.055,2.65,0.53,5.34,5.59,0x736356)
        f.box(centre,0.106,2.29,0.42,5.58,5.89,stone)
        f.sign("COUNTY COURT",2.05,0.151,0.34,5.746,0x5b5047,centre)
        for side in [-1.0,1.0] {
            for j in 0..<4 {
                f.circle(centre+side*(0.39+Double(j)*0.13),0.22,6.09-Double(j)*0.06,0.18,stone)
            }
        }
        f.circle(centre,0.24,6.19,0.397,0x8c7c68)
        f.circle(centre,0.26,6.19,0.334,stone)
        f.box(centre,0.25,0.063,0.08,5.92,6.77,0x847668)
        f.panel(centre,0.32,0.46,6.17,6.24,0x847668)
        f.circle(centre,0.27,6.76,0.085,iron)
        // Recessed side entrance, noticeboard and raised planters.
        f.box(6.53,-1.38,1.43,2.85,-0.4,4.38,0x914931)
        f.box(6.52,-0.58,1.54,1.47,4.37,4.48,slate)
        f.panel(6.51,0.076,0.99,-0.06,2.51,white)
        f.panel(6.51,0.091,0.89,0,2.38,iron)
        f.circle(6.51,0.067,2.49,0.47,iron)
        f.arch(6.51,0.094,2.48,0.43,0.43,0.055,white)
        f.panel(6.51,0.11,0.9,2.41,2.47,white)
        f.panel(6.51,0.12,0.35,1.17,1.56,white)
        f.circle(6.51,0.12,3.21,0.14,0xf3dcb1)
        let board=2.27
        for sign in [-1.0,1.0] {
            f.box(board+sign*0.74,0.65,0.104,0.108,-0.37,2.21,iron)
            f.circle(board+sign*0.74,0.723,2.22,0.057,0xc7a767)
        }
        f.box(board,0.65,1.41,0.13,0.83,2.18,iron)
        f.sign("THAME MUSEUM",1.24,0.114,0.74,2.055,white,board)
        for j in 0..<4 {
            let x=board-0.49+Double(j%2)*0.65+0.16
            let y=0.93+Double(j/2)*0.509
            f.panel(x,0.731,0.57,y,y+0.476,white)
            f.panel(x,0.743,0.47,y+0.19,y+0.414,[0x89503e,0x788c94,0x88816c,0x556b71][j])
        }
        obstacles.append((f.point(board,0.65),0.48))
        for x in [-5.42,0.44,4.06] {
            f.box(x,1.37,2.14,0.88,-0.54,0.18,red)
            f.box(x,1.37,2.21,0.94,0.16,0.235,stone)
            f.box(x,1.37,2.03,0.79,0.23,0.244,0x46382a)
            for i in -1...1 {obstacles.append((f.point(x+Double(i)*0.65,1.37),0.43))}
            for i in 0..<155 {
                let a=Double(i)*2.399
                let base=f.point(x+sin(a)*0.92,1.37+cos(a*3.1)*0.31)
                let end=base+P(sin(a),cos(a))*0.105
                let y=0.46+0.147*cos(a*7)
                m.tri(v(base-f.u*0.048,0.23),v(base+f.u*0.048,0.23),v(end,y),[0x52603c,0x74774f,0x646e53,0x766780][i%4])
            }
        }
        m.offset=0
        surface([f.point(-9,-0.1),f.point(8.7,-0.1),f.point(8.7,8.5),f.point(-9,8.5)],0.016,0xa79d91)
    }
}

func checkMuseum() {
    let b=world.town.buildings.first{$0.id==1355446716}!
    let a=b.points.first!, c=b.points.last!
    let f=Front(Batch(),(a+c)/2,c-a)
    precondition(abs(distance(a,c)-14.55)<0.05 && f.n.y>0.8)
    let stop=viewpoints[2]
    let aim=P(-sin(stop.yaw),-cos(stop.yaw))
    precondition(dot(aim,normalize(f.origin-stop.p))>0.99)
    for x in [-5.42,0.44,4.06] {precondition(!world.clear(f.point(x,1.37)))}
    precondition(!world.clear(f.point(2.27,0.65)))
    for i in 0...80 {
        precondition(world.clear(f.point(-1.97,0.55+Double(i)*0.1)))
    }
    precondition(!world.clear(f.point(-1.97,-0.5)))
    let eye=world.survey.point(stop.p,1.67)
    precondition(world.unobstructed(eye,world.survey.point(f.point(0,0.5),2.2)))
    precondition(!world.unobstructed(eye,world.survey.point(f.point(0,-2.0),2.2)))
    print("Validated museum frontage, entrance approach, planters, noticeboard and sightline")
}
