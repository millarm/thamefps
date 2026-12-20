import Foundation
import simd

struct MuseumApproach {
    struct Tread {
        let x,z,width,depth,top:Double
    }
    let origin,u,n:P
    let level:Double
    static let main=(0..<3).map { j in
        Tread(x:-1.97,z:0.26+Double(j)*0.34,width:1.72,depth:0.355,top:0.39-Double(j)*0.14)
    }
    static let side=(0..<4).map { j in
        Tread(x:6.51,z:0.24+Double(j)*0.30,width:1.07,depth:0.313,top:0.56-Double(j)*0.14)
    }
    static let steps=main+side
    func rise(_ p:P,_ survey:Survey)->Double? {
        let z=dot(p-origin,n)
        guard z>=0 && z<2.12 else {return nil}
        let x=dot(p-origin,u)
        guard x > -7.3 && x<7.3 else {return nil}
        for t in Self.steps where abs(t.x-x)<=t.width/2 && abs(t.z-z)<=t.depth/2 {
            return level+t.top-survey.height(p)
        }
        return 0.016
    }
}

extension World {
    /// Front elevation of the former County Court at 79 High Street. The
    /// entrance elevation runs from the first to last mapped vertex.
    func museum(_ b:Building,_ m:Batch) {
        let a=b.points[0], end=b.points.last!
        let f=Front(m,(a+end)/2,end-a)
        let earth=survey.height(f.origin)
        m.offset=earth
        museumApproach=MuseumApproach(origin:f.origin,u:f.u,n:f.n,level:earth)
        func steps(_ treads:[MuseumApproach.Tread]) {
            for t in treads {
                f.box(t.x,t.z,t.width,t.depth,-0.37,t.top,0x81796e)
                f.panel(t.x,t.z+t.depth/2+0.002,t.width,t.top-0.032,t.top,0xb7aa94)
            }
        }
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
        // The council's 2024 condition report, appendix B photos 4–6,
        // shows a lead deck with standing seams and a central roof lantern.
        var start=m.vert.count
        func retain(_ kind:SurfaceKind = .stone) {
            for i in stride(from:start,to:m.vert.count,by:3) {
                museumShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos),kind))
            }
            start=m.vert.count
        }
        for (u,w) in edges(b.points) where u != end {m.wall(u,w,-0.65,4.35,0x964f3a)}
        f.box(0.1,-13.55,13.55,18.3,4.28,4.4,slate)
        f.box(-0.74,-7.42,7.88,5.91,4.23,5.48,red)
        hip(-4.77,3.28,-4.58,-10.48,5.48,6.37,true)
        let cx = -2.09, cz = -16.46
        let deck=7.11, sill=7.27, eave=8.39, ridge=8.85
        let half=1.28, length=3.12
        let lead=0x68676a, flashing=0x898783, cap=0xaca38c, frame=0xd6d9cd
        f.box(cx,cz,9.20,12.88,4.32,deck-0.09,0x964f3a)
        retain()
        f.box(cx,cz,9.21,12.88,deck-0.09,deck,lead)
        retain(.metal)
        for side in [-1.0,1.0] {
            f.box(cx+side*4.48,cz,0.24,12.9,deck,deck+0.29,0x928979)
            f.box(cx+side*4.48,cz,0.29,12.94,deck+0.29,deck+0.36,cap)
            f.box(cx,cz+side*6.32,8.75,0.24,deck,deck+0.29,0x928979)
            f.box(cx,cz+side*6.32,8.75,0.29,deck+0.29,deck+0.36,cap)
        }
        retain()
        for i in -10...10 {
            let z=cz+Double(i)*0.593
            f.box(cx,z,8.74,0.048,deck-0.01,deck+0.061,0x494849)
            f.box(cx,z,8.74,0.041,deck+0.06,deck+0.074,flashing)
        }
        f.box(cx,cz,2*half+0.16,2*length+0.16,deck,sill,flashing)
        retain(.metal)
        // The central ridge runs away from the High Street. The glass
        // is diffuse, with ten bays along each pitch and four end panes.
        for side in [-1.0,1.0] {
            let x=cx+side*half, endZ=cz+side*length
            for i in 0..<10 {
                let z=cz-length+Double(i)*length*0.2
                let z1=z+length*0.2
                m.quad(p(x,z,sill),p(x,z1,sill),p(x,z1,eave),p(x,z,eave),[0x91a3a5,0x8e9da0,0x94a6aa][i%3])
                m.quad(p(x,z,eave),p(cx,z,ridge),p(cx,z1,ridge),p(x,z1,eave),[0xb4bdc3,0xaab5bd,0xadbabe][i%3])
            }
            f.panel(cx,endZ,2*half,sill,eave,0x879a9e)
            m.tri(p(cx-half,endZ,eave),p(cx+half,endZ,eave),p(cx,endZ,ridge),0x9caeb2)
        }
        retain(.glass)
        for side in [-1.0,1.0] {
            let x=cx+side*half, endZ=cz+side*length
            for i in 0...10 {
                let z=cz-length+Double(i)*length*0.2
                f.box(x,z,0.061,0.055,sill,eave+0.04,frame)
                let l=p(x,z,eave+0.04), r=p(cx,z,ridge+0.04)
                let w=v(f.n*0.032,0)
                m.quad(l-w,l+w,r+w,r-w,frame)
                for k in [-1.0,1.0] {
                    let d=w*k, low=V(0,0.055,0)
                    m.quad(l+d,r+d,r+d-low,l+d-low,0x747c7e)
                }
            }
            for i in -1...1 {
                f.box(cx+Double(i)*half/2,endZ,0.047,0.061,sill,ridge-abs(Double(i))*0.23,frame)
            }
            for y in [sill,eave] {
                f.box(x,cz,0.076,2*length+0.08,y-0.031,y+0.031,frame)
                f.box(cx,endZ,2*half,0.076,y-0.031,y+0.031,frame)
            }
        }
        f.box(cx,cz,0.085,2*length+0.08,ridge,ridge+0.065,frame)
        retain(.metal)
        // The short high-level sash in photograph 16 sits below the coping.
        for x in [cx-3,cx+3] {
            f.panel(x,cz+6.46,1.47,5.82,6.62,white)
            f.panel(x,cz+6.47,1.33,5.90,6.54,glass)
            for s in [-1.0,1.0] {f.panel(x+s*0.39,cz+6.48,0.045,5.90,6.54,white)}
            f.box(x,cz+6.52,1.6,0.21,5.72,5.82,stone)
        }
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
        retain()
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
            for i in 0..<3 {
                let l=Double(i)-1.5,r=l+0.97
                m.quad(p(x+l*0.064,0.279,4.10),p(x+r*0.064,0.279,4.10),
                       p(x+r*0.116,0.323,4.90),p(x+l*0.116,0.323,4.90),i==1 ? 0xb95b32:orange)
            }
            for side in [-1.0,1.0] {
                m.quad(p(x+side*0.096,0.279,4.10),p(x+side*0.174,0.323,4.90),
                       p(x+side*0.174,0,4.90),p(x+side*0.096,0,4.10),0x914931)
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
                    f.box(x+0.276*s,0.114,0.097,0.044,1.612,1.657,0x645341)
                }
                steps(MuseumApproach.main)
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
        // A simplified low relief of the arms above the old court. The
        // photo resolves the oval, scrolls and supporters, not their carving.
        let worn=0x93806a, pale=0xcabda6
        func relief(_ x:Double,_ z:Double,_ y:Double,_ rx:Double,_ ry:Double,_ depth:Double,_ tint:Int) {
            func pt(_ i:Int,_ j:Int)->V {
                let t=Double(i)*Double.pi/8, a=Double(j)*Double.pi/8
                return p(centre+x+rx*cos(t)*cos(a),z+depth*sin(a),y+ry*sin(t)*cos(a))
            }
            for i in 0..<16 {for j in 0..<4 {
                m.quad(pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1),tint)
            }}
        }
        f.box(centre,0.055,2.77,0.54,5.34,5.58,0x736356)
        f.box(centre,0.05,2.86,0.61,5.31,5.37,0x9e998c)
        f.box(centre,0.106,2.53,0.42,5.58,5.89,stone)
        f.box(centre,0.106,2.47,0.46,5.86,5.93,pale)
        f.sign("COUNTY COURT",2.18,0.179,0.34,5.731,0x675644,centre)
        retain()
        for side in [-1.0,1.0] {
            relief(side*0.72,0.15,5.99,0.48,0.155,0.16,worn)
            relief(side*0.79,0.22,6.035,0.35,0.122,0.17,stone)
            relief(side*0.49,0.18,6.22,0.157,0.31,0.19,stone)
            relief(side*0.47,0.21,6.46,0.145,0.129,0.19,worn)
            relief(side*0.42,0.34,6.43,0.086,0.062,0.073,pale)
            for s in [-1.0,1.0] {
                f.rod(p(centre+side*0.47+s*0.06,0.25,6.52),p(centre+side*0.47+s*0.10,0.26,6.65),0.032,worn)
            }
            f.rod(p(centre+side*0.62,0.32,5.98),p(centre+side*0.32,0.34,6.21),0.054,pale)
        }
        relief(0,0.24,6.26,0.387,0.445,0.16,worn)
        relief(0,0.31,6.26,0.335,0.395,0.133,pale)
        relief(0,0.38,6.26,0.292,0.345,0.088,worn)
        for i in 0..<28 {
            let a=Double(i)*Double.pi/14
            f.circle(centre+0.316*cos(a),0.401,6.26+0.373*sin(a),0.017,stone)
        }
        for i in 0..<4 {
            let x=centre+(i%2==0 ? -0.119:0.119), y=i<2 ? 6.14:6.38
            for j in -1...1 {
                f.rod(p(x-0.058,0.465,y+Double(j)*0.061),p(x+0.058,0.465,y+Double(j)*0.061+0.021),0.019,stone)
            }
        }
        for (y,r,t) in [(6.70,0.23,stone),(6.77,0.176,worn),(6.84,0.14,stone)] {
            f.rod(p(centre,0.2,y-0.045),p(centre,0.2,y+0.038),r,t,12)
        }
        relief(0,0.18,6.97,0.132,0.106,0.11,worn)
        relief(-0.09,0.21,7.08,0.059,0.085,0.059,stone)
        start=m.vert.count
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
        steps(MuseumApproach.side)
        for s in [-1.0,1.0] {
            f.box(6.51+s*0.305,0.124,0.18,0.025,0.94,1.11,s<0 ? 0x385278:0x9c5847)
        }
        f.box(5.5,0.283,0.35,0.032,3.76,3.94,white)
        retain()
        let board=2.27
        for sign in [-1.0,1.0] {
            f.box(board+sign*0.74,0.65,0.104,0.108,-0.37,2.21,iron)
            f.circle(board+sign*0.74,0.723,2.22,0.057,0xc7a767)
        }
        f.box(board,0.65,1.41,0.13,0.83,2.18,iron)
        f.arch(board,0.728,2.15,0.62,0.21,0.038,0x876c45)
        for i in 0..<16 {
            func crown(_ j:Int)->V {
                let a=Double(j)*Double.pi/16
                return p(board+0.635*cos(a),0.723,2.15+0.218*sin(a))
            }
            m.tri(p(board,0.723,2.15),crown(i),crown(i+1),iron)
        }
        f.circle(board,0.74,2.242,0.077,white)
        f.sign("THAME MUSEUM",1.24,0.114,0.74,2.055,white,board)
        for s in [-1.0,1.0] {
            let x=board+0.326*s
            f.panel(x,0.731,0.571,0.928,1.943,0x878786)
            f.box(board+0.74*s,0.65,0.14,0.136,0.72,0.79,0xac8c58)
            for j in 0..<2 {
                let y=0.965+Double(j)*0.486
                f.panel(x,0.74,0.51,y,y+0.435,0xe3e0d5)
                let ink=s<0 ? (j==0 ? 0x9a6849:0x557485):(j==0 ? 0x7d8660:0x733e35)
                f.panel(x,0.746,0.466,y+0.372,y+0.408,ink)
                f.panel(x-0.099,0.747,0.266,y+0.147,y+0.35,ink)
                for k in 0..<7 {
                    let h=y+0.039+Double(k)*0.042
                    f.panel(x+(k<3 ? 0:0.144),0.752,k<3 ? 0.437:0.142,h,h+0.013,0x5d5652)
                }
            }
        }
        retain(.metal)
        obstacles.append((f.point(board,0.65),0.48))
        for x in [-5.42,0.44,4.06] {
            f.box(x,1.37,2.14,0.88,-0.54,0.18,red)
            f.box(x,1.37,2.21,0.94,0.16,0.235,stone)
            f.box(x,1.37,2.03,0.79,0.23,0.244,0x46382a)
            retain()
            for i in -1...1 {obstacles.append((f.point(x+Double(i)*0.65,1.37),0.43))}
            for i in 0..<390 {
                let a=Double(i)*2.399
                let base=f.point(x+sin(a)*0.92,1.37+cos(a*3.1)*0.31)
                let end=base+P(sin(a),cos(a))*0.105
                let y=0.49+0.095*cos(a*7)+0.055*sin(a*3.1)
                m.tri(v(base-f.u*0.022,0.23),v(base+f.u*0.022,0.23),v(end,y),[0x435234,0x707348,0x636e4c,0x59613d,0x78667d][i%5])
            }
            start=m.vert.count
        }
        m.offset=0
        surface([f.point(-9,-0.1),f.point(8.7,-0.1),f.point(8.7,8.5),f.point(-9,8.5)],0.016,0xaba18e)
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
    let ground=world.survey.height(f.origin)
    for t in MuseumApproach.steps {
        let q=f.point(t.x,t.z)
        let floor=world.survey.height(q)+world.streetRise(q)
        precondition(abs(floor-ground-t.top)<0.0001 && world.footing(q) == .stone)
        let hit=world.contact(v(q,floor+0.65),v(q,floor-0.11))!
        precondition(abs(hit.point.y-floor)<0.002 && hit.material == .stone)
    }
    for x in [-1.97,6.51] {
        var previous=ground
        for j in stride(from:150,through:35,by:-1) {
            let q=f.point(x,Double(j)/100)
            let floor=world.walkingHeight(q)+world.streetRise(q)
            precondition(world.clear(q) && floor-previous<0.145 && floor-previous > -0.025)
            previous=floor
        }
    }
    for (x,z,level,kind) in [(-2.09,-16.46,8.915,SurfaceKind.metal),(-1.45,-16.2,8.62,.glass),
                              (-5.46,-16.2,7.11,.metal),(-5.46,-16.46,7.184,.metal),
                              (-6.57,-15.7,7.47,.stone),(-0.75,-2.58,6.60,.stone)] {
        let q=f.point(x,z)
        let hit=world.contact(v(q,ground+12),v(q,ground+3))!
        precondition(abs(hit.point.y-ground-level)<0.002 && hit.material==kind,"Museum roof contact at \(x), \(z): \(hit)")
    }
    let from=v(f.point(-6.25,-16.2),ground+7.82)
    let to=v(f.point(1.7,-16.2),ground+7.82)
    let side=world.contact(from,to)!
    precondition(side.material == .glass && abs(length(side.point-from)-2.88)<0.002)
    precondition(world.unobstructed(from+V(0,1.3,0),to+V(0,1.3,0)))
    print("Validated museum gallery deck, parapet, lead seams, glass lantern, ridge and clear air")
    print("Validated museum frontage, entrance approach, planters, noticeboard and sightline")
}
