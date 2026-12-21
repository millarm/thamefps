import Foundation
import simd

/// OSM 40409824. x increases along the frontage towards the south end,
/// depth increases away from the footpath. Front.n points back to the path.
enum PlayArea {
    static let start=P(352.09,522.89), end=P(327.68,568.10)
    static let u=normalize(end-start), n=P(-u.y,u.x)
    static let span=distance(start,end), depth=25.82, gate=27.32
    static func at(_ x:Double,_ d:Double)->P {start+u*x-n*d}
    static let lower=3.685, lowerHalf=0.55
    static let tower=at(24.4,13.8)
    // Fit to five visible uprights in the opening photograph. The rear
    // corner and the hidden deck outline assume a regular hexagon.
    static let hub=tower+u*0.089+n*0.284, deck=2.12
    static let posts:[P]=(0..<6).map { i in
        let a=0.498+Double(i)*Double.pi/3
        return hub+(u*cos(a)+n*sin(a))*1.085
    }
    static func tube(_ t:Double)->V {
        let a=(posts[2]+posts[3])*0.5
        let along=normalize(posts[2]-posts[3])
        let out=P(-along.y,along.x)
        let b=at(20.84,10.28)
        // Cubic Hermite curve preserves the mouth and its apron while
        // making the top perpendicular to the new entrance plate.
        let k=min(1,max(0,t)), w=k*k*(3-2*k)
        let p=a+(b-a)*w
        let start=out*(2.84*t*(1-k)*(1-k))
        let end=(n*7.04-u*2.84)*((t-1)*k*k)
        let q=p+start+end
        return v(q,(deck+0.46)*(1-w)+0.88*w)
    }
    static let timber=0xc59658, red=0xad2831, blue=0x287299, steel=0xa9afb6
    static let dark=0x373a40, ivory=0xd6d5c9
}

private extension Front {
    func pole(_ x:Double,_ z:Double,_ h:Double) {
        rod(pos(x,z,-0.22),pos(x,z,0.42),0.049,PlayArea.steel)
        rod(pos(x,z,0.25),pos(x,z,h),0.077,PlayArea.timber,10)
        rod(pos(x,z,h),pos(x,z,h+0.082),0.079,PlayArea.dark,10)
    }
    // Exposed edges and through openings in the castle panels. Extrude
    // horizontal strips around each hole so strikes use the same reveal.
    func piercedPanel(_ x:Double,_ z:Double,_ w:Double,_ y:Double,_ high:Double,_ aperture:[P]) {
        let paint=PlayArea.ivory, edge=0xb9b8ae, d=0.031
        m.contactFinish(.metal)
        func pt(_ q:P,_ side:Double)->V {pos(x+q.x,z+side*d,y+q.y)}
        func strip(_ a:P,_ b:P,_ c:P,_ e:P) {
            for s in [-1.0,1.0] {m.quad(pt(a,s),pt(b,s),pt(c,s),pt(e,s),paint)}
            m.quad(pt(b,-1),pt(b,1),pt(c,1),pt(c,-1),edge)
            m.quad(pt(a,-1),pt(a,1),pt(e,1),pt(e,-1),edge)
        }
        let first=aperture.first!,last=aperture.last!
        box(x,z,w,d*2,y,y+first.y,paint)
        box(x,z,w,d*2,y+last.y,y+high,paint)
        for s in [-1.0,1.0] {
            for (a,b) in zip(aperture,aperture.dropFirst()) {
                strip(P(s*w/2,a.y),P(s*a.x,a.y),P(s*b.x,b.y),P(s*w/2,b.y))
            }
            for h in [0.072,high-0.085] {
                let p=x+s*(w/2-0.065)
                rod(pos(p,z-0.041,y+h),pos(p,z+0.041,y+h),0.024,PlayArea.dark,10)
                for side in [-1.0,1.0] {
                    let head=Front(m,point(p,z+side*0.042),u*side)
                    head.circle(0,0,y+h,0.023,PlayArea.dark)
                    head.circle(0,0.001,y+h,0.01,PlayArea.steel)
                }
            }
        }
        for i in -1...1 {
            box(x+Double(i)*w*0.38,z,w*0.24,2*d,y+high,y+high+0.081,paint)
        }
        m.contactFinish(.wood)
    }
    func crenel(_ x:Double,_ z:Double,_ w:Double,_ y:Double) {
        piercedPanel(x,z,w,y,0.69,[P(0.026,0.14),P(0.047,0.161),P(0.047,0.55),P(0.026,0.571)])
    }
    func mainTower() {
        let red=PlayArea.red, wood=PlayArea.timber, dark=PlayArea.dark
        let deck=PlayArea.deck, centre=PlayArea.hub
        let posts=PlayArea.posts
        for i in posts.indices {
            let a=posts[i], b=posts[(i+1)%6]
            let f=Front(m,(a+b)*0.5,a-b)
            m.contactFinish(.metal)
            f.rod(v(a,-0.19),v(a,0.28),0.041,PlayArea.steel,10)
            f.rod(v(a,4.157),v(a,4.236),0.066,dark,12)
            m.contactFinish(.wood)
            f.rod(v(a,0.164),v(a,4.16),0.064,wood,12)
            m.tri(v(centre,deck),v(a,deck),v(b,deck),0x926038)
            m.tri(v(centre,deck-0.09),v(b,deck-0.09),v(a,deck-0.09),0x744c32)
            m.wall(a,b,deck-0.09,deck,wood)
            if i != 1 {f.crenel(0,0,1.012,3.376)}
            func boards(_ count:Int,_ bottom:Double,_ step:Double) {
                for j in 0..<count {
                    let y=bottom+Double(j)*step
                    f.box(0,0,1.01,0.059,y,y+step-0.008,wood)
                }
            }
            switch i {
            case 0:
                boards(7,1.406,0.137)
                boards(3,0.184,0.115)
                f.box(0,0.052,1.0,0.186,0.525,0.563,0xdfb774)
                m.contactFinish(.metal)
                for y in [0.697,1.224] {f.rod(f.pos(-0.54,0,y),f.pos(0.54,0,y),0.019,red)}
            case 1:
                f.balcony()
            case 2:
                // The tube meets the flat side panel at a circular opening.
                m.contactFinish(.metal)
                func ring(_ j:Int,_ outer:Bool,_ z:Double)->V {
                    let t=Double(j)*Double.pi/16
                    let r=outer ? 0.502/max(abs(cos(t)),abs(sin(t))):0.45
                    return f.pos(r*cos(t),z,deck+0.46+r*sin(t))
                }
                for j in 0..<32 {
                    for z in [-0.023,0.023] {
                        m.quad(ring(j,false,z),ring(j,true,z),ring(j+1,true,z),ring(j+1,false,z),0x494e54)
                    }
                    for edge in [false,true] {
                        m.quad(ring(j,edge,-0.023),ring(j,edge,0.023),ring(j+1,edge,0.023),ring(j+1,edge,-0.023),dark)
                    }
                }
                for s in [-1.0,1.0] {
                    for y in [2.217,2.994] {f.circle(s*0.422,0.025,y,0.024,0x151719)}
                }
            case 3,4:
                boards(5,0.20,0.144)
                f.box(0,0,1.01,0.064,0.92,1.97,0x292c2e)
                for s in [-1.0,1.0] {
                    f.box(0.21*s,0,0.28,0.048,2.52,2.92,0xb7b6ac)
                    m.contactFinish(.metal)
                    for x in [-0.154,0.154] {
                        f.rod(f.pos(0.21*s+x,0,2.4),f.pos(0.21*s+x,0,3.02),0.017,PlayArea.steel)
                    }
                    for y in [2.4,3.02] {
                        f.rod(f.pos(0.21*s-0.154,0,y),f.pos(0.21*s+0.154,0,y),0.017,PlayArea.steel)
                    }
                }
            default:
                boards(6,2.13,0.14)
                m.contactFinish(.metal)
                for j in 0...6 {
                    let y=0.356+0.252*Double(j)
                    f.rod(f.pos(-0.542,0,y),f.pos(0.542,0,y),0.022,red)
                }
            }
        }
        m.contactFinish(.wood)
        rod(v(centre,0.175),v(centre,4.02),0.056,wood,10)
        rod(v(posts[2],4.012),v(posts[5],4.012),0.062,wood,12)
        m.contactFinish(.metal)
        rod(v(centre,4.02),v(centre,4.1),0.059,dark,10)
        rod(v(centre,0),v(centre,0.2),0.039,PlayArea.steel,8)
        rod(v(centre,0.63),v(posts[1],0.63),0.02,red)
    }
    func balcony() {
        let red=PlayArea.red, dark=PlayArea.dark
        let y=PlayArea.deck
        m.contactFinish(.metal)
        box(0,0,0.999,0.058,1.578,1.991,PlayArea.ivory)
        for x in [-0.426,0.426] {
            for h in [1.636,1.938] {circle(x,0.032,h,0.021,dark)}
        }
        box(0.229,0.035,0.178,0.012,1.811,1.941,0xd4d3cd)
        box(0.304,0.047,0.123,0.018,1.714,1.874,0x64666a)
        func rail(_ i:Int,_ h:Double)->V {
            let t=Double(i)/11
            return pos((t-0.5)*1.084,0.128*sin(Double.pi*t),h)
        }
        for i in 0..<11 {
            for h in [y,y+1.129] {rod(rail(i,h),rail(i+1,h),0.027,red,10)}
            if i>0 {rod(rail(i,y),rail(i,y+1.129),0.0145,red,8)}
        }
        let pivot=pos(-0.13,0.154,3.453)
        rod(pos(-0.13,0.154,3.071),pivot,0.041,0xc0beba,12)
        rod(pivot,pivot+V(0,0.02,0),0.055,dark,12)
        let axis=normalize(v(u*0.81+n*0.5,0.30))
        rod(pivot-axis*0.135,pivot+axis*0.143,0.061,dark,12)
        rod(pivot+axis*0.13,pivot+axis*0.163,0.069,0x161d21,12)
        rod(pivot-axis*0.166,pivot-axis*0.128,0.074,0x1d232c,12)
    }
    func castle() {
        mainTower()
        let red=PlayArea.red, wood=PlayArea.timber, dark=PlayArea.dark
        do {
            let x=PlayArea.lower, y=1.48
            let h=y+0.98, half=PlayArea.lowerHalf
            m.contactFinish(.wood)
            for s in [-1.0,1.0] {
                for t in [-1.0,1.0] {pole(x+s*half,t*0.72,h)}
                box(x,0.72*s,2*half+0.02,0.098,y-0.18,y,wood)
                box(x+half*s,0,0.096,1.46,y-0.18,y,wood)
            }
            box(x,0,2*half+0.08,1.51,y-0.082,y,dark)
            crenel(x,-0.71,2*half-0.11,y+0.12)
            for j in 0..<4 {
                let t=0.27+Double(j)*0.154
                box(x,-0.7,2*half-0.07,0.056,t,t+0.145,wood)
            }
            crenel(x,0.72,2*half-0.10,y+0.13)
            piercedPanel(x,0.72,2*half-0.10,0.28,0.89,[P(0.109,0.134),P(0.172,0.206),
                P(0.221,0.335),P(0.221,0.513),P(0.157,0.602),P(0.042,0.665)])
            // Grab rails curl around the two open ends of the deck.
            m.contactFinish(.metal)
            for side in [-1.0,1.0] {
                for depth in [-0.66,0.66] {
                    var last=pos(x+side*half,depth,1.76)
                    for j in 0...12 {
                        let a=Double(j)*Double.pi/12
                        let next=pos(x+side*(half+0.045+0.19*sin(a)),depth,1.99-0.23*cos(a))
                        rod(last,next,0.023,PlayArea.steel,10)
                        last=next
                    }
                    rod(last,pos(x+side*half,depth,2.22),0.023,PlayArea.steel,10)
                }
            }
            rod(pos(x+half,-0.72,2.17),pos(x+half,0.72,2.17),0.028,red)
            for j in 0...3 {
                let t=0.31+Double(j)*0.28
                rod(pos(x-half,-0.82,t),pos(x+half,-0.82,t),0.031,red)
            }
        }
        m.contactFinish(.metal)
        // The red overhead climber is an oval with transverse grips.
        let left=1.03,right=PlayArea.lower-PlayArea.lowerHalf
        let mid=(left+right)*0.5, radius=(right-left)*0.5
        func rim(_ j:Int)->V {
            let a=Double(j)*Double.pi/16
            return pos(mid+radius*cos(a),0.59*sin(a),2.72)
        }
        for j in 0..<32 {rod(rim(j),rim(j+1),0.031,red,9)}
        for j in 1...7 {rod(rim(j*2),rim(32-j*2),0.021,red)}
        for s in [-1.0,1.0] {
            rod(v(PlayArea.posts[s<0 ? 5:0],2.72),rim(s<0 ? 20:12),0.028,red)
            rod(pos(right,s*0.72,2.72),rim(s<0 ? 28:4),0.028,red)
            rod(pos(right,s*0.72,2.40),pos(right,s*0.72,2.97),0.057,wood,10)
            rod(pos(right,s*0.72,2.97),pos(right,s*0.72,3.04),0.059,dark,10)
        }
        tubeSlide()
        flume()
    }
    func tubeSlide() {
        // Sweep circular sections perpendicular to a curved centreline.
        // Leave the bottom run open and add a rim at its lip.
        let centre=PlayArea.tube
        func p(_ t:Double,_ j:Int,_ r:Double)->V {
            let dir=normalize(centre(t+0.001)-centre(t-0.001))
            let side=normalize(cross(dir,V(0,1,0))),up=cross(side,dir)
            let a=Double(j)*Double.pi/16
            return centre(t)+(side*cos(a)+up*sin(a))*r
        }
        for i in 0..<26 {
            let a=Double(i)/26,b=Double(i+1)/26
            for j in 0..<32 {
                m.quad(p(a,j,0.472),p(b,j,0.472),p(b,j+1,0.472),p(a,j+1,0.472),PlayArea.steel)
                m.quad(p(a,j,0.45),p(b,j,0.45),p(b,j+1,0.45),p(a,j+1,0.45),0x777e84)
                if i%4==0 {
                    let t=a
                    m.quad(p(t,j,0.45),p(t,j,0.5),p(t,j+1,0.5),p(t,j+1,0.45),0x67696b)
                    m.quad(p(t,j,0.5),p(t+0.005,j,0.5),p(t+0.005,j+1,0.5),p(t,j+1,0.5),0x7d848a)
                }
            }
        }
        // A rolled rim around the circular outlet flows into a flattened
        // apron. Across the lip the metal folds down to the safety mat.
        let end=centre(1), exit=normalize(-u*2.84+n*7.04)
        let across=P(-exit.y,exit.x)
        func lip(_ k:Int,_ j:Int)->V {
            let t=Double(k)/15, a=Double(j)*Double.pi/16
            let flat=end+v(exit*1.12+across*(0.51*cos(a)),-0.625+0.108*(1+sin(a)))
            return p(1,j,0.45)*(1-t)+flat*t+V(0,-0.039*sin(t*Double.pi),0)
        }
        for j in 0..<32 {
            m.quad(p(1,j,0.45),p(1,j,0.472),p(1,j+1,0.472),p(1,j+1,0.45),PlayArea.steel)
            rod(p(1,j,0.46),p(1,j+1,0.46),0.016,PlayArea.steel,8)
        }
        for k in 0..<15 {
            for j in 16..<32 {
                m.quad(lip(k,j),lip(k+1,j),lip(k+1,j+1),lip(k,j+1),PlayArea.steel)
            }
            for j in [16,32] {rod(lip(k,j),lip(k+1,j),0.014,PlayArea.steel,8)}
        }
        for j in 16..<32 {
            let a=lip(15,j), b=lip(15,j+1)
            m.quad(a,b,V(b.x,-0.07,b.z),V(a.x,-0.07,a.z),PlayArea.steel)
        }
        // The four curved plates sit outside the mouth on a timber frame.
        let mount=centre(0.976)
        let frame=Front(m,P(mount.x,mount.z),-across)
        m.contactFinish(.wood)
        for s in [-1.0,1.0] {
            frame.pole(0.54*s,0,1.69)
        }
        frame.rod(frame.pos(-0.54,0,1.48),frame.pos(0.54,0,1.48),0.062,PlayArea.timber,10)
        m.contactFinish(.metal)
        for s in [-1.0,1.0] {
            for up in [-1.0,1.0] {
                func plate(_ j:Int,_ outer:Bool,_ z:Double)->V {
                    let a=(0.24+Double(j)*0.097)
                    let r=outer ? 0.585+0.126*sin(Double(j)*Double.pi/10):0.478
                    return frame.pos(s*r*cos(a),z,mount.y+up*r*sin(a))
                }
                for j in 0..<10 {
                    for z in [0.068,0.102] {
                        m.quad(plate(j,false,z),plate(j,true,z),plate(j+1,true,z),plate(j+1,false,z),PlayArea.dark)
                    }
                    for outer in [true,false] {
                        m.quad(plate(j,outer,0.068),plate(j,outer,0.102),plate(j+1,outer,0.102),plate(j+1,outer,0.068),0x242833)
                    }
                }
                for j in [0,10] {
                    m.quad(plate(j,false,0.068),plate(j,true,0.068),plate(j,true,0.102),plate(j,false,0.102),PlayArea.dark)
                }
                for j in [1,5,9] {
                    let a=0.24+Double(j)*0.097
                    frame.circle(s*0.548*cos(a),0.105,mount.y+up*0.548*sin(a),0.02,0x15181b)
                }
            }
        }
    }
    func flume() {
        // Leave the deck towards the side, then turn the run-out towards
        // the gate. Sweep a steel bed with two solid rounded side cheeks.
        func p(_ i:Int,_ x:Double,_ y:Double)->V {
            let t=Double(i)/32
            let slope=normalize(P(2.28-3.54*t,1.94+2.52*t))
            let height=1.48-1.19*t*t*(3-2*t)-0.073*sin(4*Double.pi*t)*sin(Double.pi*t)
            return pos(4.15+2.28*t-1.77*t*t-x*slope.y,1.94*t+1.26*t*t+x*slope.x,height+y)
        }
        m.contactFinish(.metal)
        for i in 0..<32 {
            for y in [0.0,-0.047] {
                m.quad(p(i,-0.50,y),p(i,0.50,y),p(i+1,0.50,y),p(i+1,-0.50,y),PlayArea.steel)
            }
            for s in [-1.0,1.0] {
                let left=0.46*s,right=0.525*s
                let h=0.105+0.094*max(0,1-Double(i)/7)
                let top=0.105+0.094*max(0,1-Double(i+1)/7)
                for x in [left,right] {
                    m.quad(p(i,x,-0.13),p(i,x,h),p(i+1,x,top),p(i+1,x,-0.13),PlayArea.dark)
                }
                m.quad(p(i,left,h),p(i,right,h),p(i+1,right,top),p(i+1,left,top),PlayArea.dark)
                m.quad(p(i,left,-0.13),p(i,right,-0.13),p(i+1,right,-0.13),p(i+1,left,-0.13),PlayArea.dark)
                rod(p(i,s*0.492,h),p(i+1,s*0.492,top),0.032,PlayArea.dark,8)
            }
        }
        for i in [0,32] {
            m.quad(p(i,-0.46,0),p(i,0.46,0),p(i,0.46,-0.047),p(i,-0.46,-0.047),PlayArea.steel)
            for s in [-1.0,1.0] {
                let h=i==0 ? 0.199:0.105
                m.quad(p(i,0.46*s,h),p(i,0.525*s,h),p(i,0.525*s,-0.13),p(i,0.46*s,-0.13),PlayArea.dark)
            }
        }
        for x in [-0.42,0.42] {rod(p(31,x,-0.55),p(31,x,0),0.052,PlayArea.steel)}
    }
}

private extension Front {
    func pyramid() {
        let post=pos(0,0,4.87)
        rod(pos(0,0,-0.16),post,0.101,PlayArea.steel)
        rod(post,post+V(0,0.19,0),0.135,PlayArea.red)
        func node(_ i:Int,_ level:Int)->V {
            let t=Double(level)/9, k=(1-t)*3.19+0.07
            let a=Double(i)*Double.pi/4
            return pos(cos(a)*k,sin(a)*k,0.21+t*4.6)
        }
        for i in 0..<8 {
            let ink=i%2==0 ? PlayArea.red:0x39464d
            rod(node(i,0),post,0.027,ink,5)
            for j in 0..<9 {
                let a=node(i,j),b=node(i+1,j)
                let mid=(a+b)/2-V(0,0.133,0)
                rod(a,mid,0.017,ink,4)
                rod(mid,b,0.017,ink,4)
                if j<6 {
                    rod(mid,(node(i,j+1)+node(i+1,j+1))/2-V(0,0.133,0),0.013,PlayArea.dark,4)
                }
                if j==2 || j==5 {rod(a,pos(0,0,a.y),0.019,PlayArea.red,4)}
            }
        }
    }
    func carousel() {
        let red=PlayArea.red
        rod(pos(0,0,-0.2),pos(0,0,2.52),0.098,PlayArea.steel,10)
        rod(pos(0,0,2.44),pos(0,0,2.64),0.192,PlayArea.dark,12)
        for i in 0..<6 {
            let t=Double(i)*Double.pi/3,axis=u*cos(t)+n*sin(t)
            let tip=pos(0,0,2.45)+v(axis*1.98,0)
            rod(pos(0,0,2.45),tip,0.049,red)
            let h=i%2==0 ? 0.62:1.55
            let base=tip-V(0,2.45-h,0)
            rod(tip,base,0.021,PlayArea.dark)
            let w=v(P(-axis.y,axis.x),0)
            if i%2==0 {
                rod(base,base+V(0,0.085,0),0.19,0x344351,12)
                rod(base+V(0,0.09,0),base+V(0,0.54,0),0.071,red)
            } else {
                rod(base-w*0.19,base+w*0.19,0.042,red)
            }
        }
    }
    func swings(_ basket:Bool) {
        let blue=PlayArea.blue
        for sign in [-1.0,1.0] {
            for s in [-1.0,1.0] {
                rod(pos(sign*2.33,s*1.18,-0.21),pos(sign*2.08,0,2.53),0.083,PlayArea.timber)
            }
        }
        rod(pos(-2.2,0,2.56),pos(2.2,0,2.56),0.076,blue)
        for x in basket ? [0.0]:[-0.99,0.99] {
            for sign in [-1.0,1.0] {
                let top=pos(x+sign*(basket ? 1.29:0.38),0,2.47)
                rod(top,top+V(0,0.16,0),0.066,PlayArea.steel)
                for s in [-1.0,1.0] {
                    rod(top,pos(x+sign*(basket ? 0.47:0.26),s*(basket ? 0.47:0.12),0.58),0.015,PlayArea.dark,5)
                }
            }
            if basket {
                for j in 0..<24 {
                    func edge(_ k:Int)->V {
                        let t=Double(k)*Double.pi/12
                        return pos(cos(t)*0.67,sin(t)*0.67,0.58)
                    }
                    rod(edge(j),edge(j+1),0.062,PlayArea.dark)
                    m.tri(edge(j),edge(j+1),pos(0,0,0.405),0x48515b)
                }
            } else {box(x,0,0.595,0.297,0.49,0.574,PlayArea.dark)}
        }
    }
    func smallFort() {
        for x in [-1.83,1.83] {
            for s in [-0.71,0.71] {
                for d in [-0.69,0.69] {pole(x+s,d,2.61)}
                box(x,s,1.43,0.07,0.76,0.9,PlayArea.timber)
            }
            box(x,0,1.46,1.42,0.81,0.89,PlayArea.dark)
            crenel(x,-0.69,1.3,1.09)
            if x<0 {crenel(x,0.69,1.3,1.11)}
            for s in [-1.0,1.0] {
                let a=pos(x-0.8,0,2.6),b=pos(x+0.8,0,2.6)
                m.tri(a,b,pos(x,0,3.37),PlayArea.ivory)
                m.quad(pos(x-0.88,s*0.83,2.45),pos(x+0.88,s*0.83,2.45),pos(x+0.88,0,3.36),pos(x-0.88,0,3.36),0x4b514c)
            }
        }
        for x in [-1.83,1.83] {
            for z in [-0.825,0.825] {
                m.tri(pos(x-0.85,z,2.46),pos(x+0.85,z,2.46),pos(x,z,3.36),PlayArea.ivory)
            }
        }
        for j in -5...5 {box(Double(j)*0.2,0,0.188,1.29,0.77,0.857,PlayArea.timber)}
        for s in [-0.635,0.635] {
            rod(pos(-1.14,s,1.75),pos(1.14,s,1.75),0.036,PlayArea.red)
            for j in -6...6 {rod(pos(Double(j)*0.172,s,0.83),pos(Double(j)*0.172,s,1.75),0.021,PlayArea.red)}
        }
        for s in [-0.38,0.38] {rod(pos(1.83+s,0.71,1.025),pos(1.83+s,2.96,0.32),0.086,PlayArea.dark)}
        m.quad(pos(1.44,0.69,0.91),pos(2.22,0.69,0.91),pos(2.22,2.97,0.245),pos(1.44,2.97,0.245),PlayArea.steel)
    }
}

extension World {
    private func hopscotch() {
        let paint=[0xc3443c,0x378785,0x9ca453,0xc3443c,0x378785,0x96629c,0xc3443c,0x3886a4,0x9da74e,0xc3443c]
        let white=0xefe9dc
        func stroke(_ p:P,_ q:P,_ width:Double,_ ink:Int) {
            ribbon(PlayArea.at(PlayArea.gate+p.x,p.y),PlayArea.at(PlayArea.gate+q.x,q.y),width,0.055,ink)
        }
        let digits=["abcedf","bc","abged","abgcd","fgbc","afgcd","afegcd","abc","abcdefg","abcdfg"]
        let bars:[Character:(P,P)]=["a":(P(-1,2),P(1,2)),"b":(P(1,2),P(1,0)),"c":(P(1,0),P(1,-2)),"d":(P(-1,-2),P(1,-2)),"e":(P(-1,-2),P(-1,0)),"f":(P(-1,0),P(-1,2)),"g":(P(-1,0),P(1,0))]
        var number=1
        for (row,count) in [1,1,2,1,2,1,2].enumerated() {
            for j in 0..<count {
                let centre=P(count==1 ? 0:(j==0 ? -0.293:0.293),3.29+Double(row)*0.566)
                let box=[P(-0.26,-0.25),P(0.26,-0.25),P(0.26,0.25),P(-0.26,0.25)]
                for (a,b) in edges(box) {stroke(centre+a,centre+b,0.042,paint[number-1])}
                let text=String(number)
                for (k,c) in text.enumerated() {
                    let p=centre+P(text.count==1 ? 0:(k==0 ? -0.119:0.075),0)
                    for segment in digits[c.wholeNumberValue!] {
                        let (a,b)=bars[segment]!
                        stroke(p+a*0.072,p+b*0.072,0.034,white)
                    }
                }
                number+=1
            }
        }
    }

    func playground() {
        let at=PlayArea.at, u=PlayArea.u, d=PlayArea.depth, w=PlayArea.span
        func fence(_ a:P,_ b:P) {
            let count=Int(ceil(distance(a,b)/2.21))
            barrier(a,b,0.052)
            for j in 0..<count {
                let p=a+(b-a)*Double(j)/Double(count), q=a+(b-a)*Double(j+1)/Double(count)
                let span=distance(p,q)
                parkMesh(p,q-p) { f in
                    let dy=survey.height(q)-survey.height(p)
                    f.box(0,0,0.075,0.075,-0.14,1.19,0x34473e)
                    if j==count-1 {f.box(span,0,0.075,0.075,dy-0.14,dy+1.19,0x34473e)}
                    for k in 0...13 {
                        let x=(Double(k)+0.5)*span/14, y=dy*x/span
                        f.panel(x,0,0.016,y+0.067,y+1.07,0x3f5844)
                    }
                    for h in [0.14,1.02] {
                        f.m.quad(v(p,h),v(q,h+dy),v(q,h+dy+0.048),v(p,h+0.048),0x34473e)
                    }
                }
            }
        }
        fence(at(0,0),at(PlayArea.gate-0.98,0))
        fence(at(PlayArea.gate+0.98,0),at(w,0))
        fence(at(0,0),at(0,d))
        fence(at(w,0),at(w,d))
        fence(at(0,d),at(w,d))
        let black=0x38393a, blue=0x467c93, green=0x788c64
        // Layered convex mats follow the terrain. Use a single fan per
        // ellipse so no triangle crosses its perimeter on the grid seams.
        func mat(_ x:Double,_ z:Double,_ rx:Double,_ rz:Double,_ inset:Double=0.73) {
            let layers=[(0.0,0.046,black),(inset,0.052,blue),(inset+0.49,0.058,green)]
            for (r,h,ink) in layers where r<min(rx,rz) {
                let ring=(0..<48).map {j -> P in
                    let t=Double(j)*Double.pi/24
                    return at(x+(rx-r)*cos(t),z+(rz-r)*sin(t))
                }
                surface(ring,h,ink)
            }
        }
        ribbon(at(PlayArea.gate,-1.59),at(PlayArea.gate,7.88),1.81,0.045,0xa39c8b)
        ribbon(at(7,7),at(45,7),1.45,0.043,black)
        for (x,z) in [(7.36,17.1),(15.56,11.7),(26.1,13.8),(30.42,11.42),(36.2,9.7),(41.8,13.81)] {
            ribbon(at(x,7),at(x,z),1.42,0.044,black)
        }
        for (x,z) in [(15.93,21.04),(24.74,21.88),(33.53,21.58)] {
            ribbon(at(x,20.87),at(x,z+0.1),1.36,0.044,black)
        }
        ribbon(at(7.36,17.1),at(15.93,20.87),1.36,0.042,black)
        ribbon(at(15.93,20.87),at(33.53,20.87),1.36,0.042,black)
        ribbon(at(33.53,20.87),at(41.8,13.81),1.36,0.042,black)
        hopscotch()
        mat(26.1,13.8,6.58,4.01)
        mat(21.33,10.41,1.83,2.94,1.83)
        mat(29.67,11.42,1.94,2.83,1.94)
        mat(15.56,11.7,3.65,3.67)
        mat(7.36,17.1,4.93,4.93)
        mat(15.93,21.04,3.52,3.61)
        mat(33.53,21.58,3.66,3.59)
        mat(41.8,13.81,5.88,4.56)
        mat(36.2,9.7,2.73,2.73,0.49)
        mat(24.74,21.88,3.47,1.93,0.44)
        parkMesh(at(36.2,9.7),u) { f in
            let axis=f.pos(0,0,0)
            f.rod(axis,axis+V(0,0.116,0),1.23,PlayArea.steel,36)
            for j in 0..<18 {
                let t=Double(j)*Double.pi/9
                f.rod(f.pos(0,0,0.116),f.pos(cos(t)*1.21,sin(t)*1.21,0.116),0.009,PlayArea.dark,4)
            }
            for x in [-0.76,0.76] {
                for j in 0..<16 {
                    func rail(_ i:Int)->V {
                        let t=Double(i)*Double.pi/16
                        return f.pos(x,cos(t)*0.59,0.113+0.91*sin(t))
                    }
                    f.rod(rail(j),rail(j+1),0.034,PlayArea.red)
                }
                f.box(x,0,0.39,0.83,0.41,0.48,PlayArea.dark)
            }
        }
        barrier(at(36.2,9.7),at(36.2,9.7),1.2)
        parkMesh(at(24.74,21.88),u) { f in
            f.rod(f.pos(0,0,-0.24),f.pos(0,0,0.7),0.16,PlayArea.steel)
            f.rod(f.pos(-2.2,0,0.44),f.pos(2.2,0,0.91),0.086,PlayArea.blue)
            for s in [-1.0,1.0] {
                let h=0.74+s*0.211
                f.box(s*2.0,0,0.49,0.31,h,h+0.06,PlayArea.dark)
                for z in [-0.143,0.143] {f.rod(f.pos(s*1.63,z,h-0.05),f.pos(s*1.63,z,h+0.34),0.031,PlayArea.blue)}
                f.rod(f.pos(s*1.63,-0.22,h+0.34),f.pos(s*1.63,0.22,h+0.34),0.03,PlayArea.blue)
            }
        }
        barrier(at(22.54,21.88),at(26.94,21.88),0.18)
        parkMesh(PlayArea.tower,u,material:.wood) {$0.castle()}
        for (a,b) in edges(PlayArea.posts) {barrier(a,b,0.082)}
        barrier(PlayArea.hub,PlayArea.hub,0.99)
        for (x,z,r) in [(24.4+PlayArea.lower,13.8,0.84),(15.56,11.7,1.82),(7.36,17.1,2.86)] {
            barrier(at(x-0.37,z),at(x+0.37,z),r)
        }
        for i in 0..<12 {
            let a=PlayArea.tube(Double(i)/12), b=PlayArea.tube(Double(i+1)/12)
            barrier(P(a.x,a.z),P(b.x,b.z),0.54)
        }
        barrier(at(20.84,10.28),at(20.42,9.24),0.525)
        barrier(at(28.55,13.8),at(29.2475,12.515),0.57)
        barrier(at(29.2475,12.515),at(29.06,10.6),0.61)
        parkMesh(at(7.36,17.1),u) {$0.pyramid()}
        parkMesh(at(15.56,11.7),u) {$0.carousel()}
        parkMesh(at(41.8,13.81),u) {$0.smallFort()}
        barrier(at(39.35,13.81),at(44.23,13.81),0.78)
        barrier(at(43.63,13.12),at(43.63,10.84),0.45)
        for (x,z) in [(15.93,21.04),(33.53,21.58)] {
            parkMesh(at(x,z),u) {$0.swings(x>20)}
            for s in [-2.27,2.27] {barrier(at(x+s,z-1.11),at(x+s,z+1.11),0.105)}
            if x>20 {barrier(at(x,z),at(x,z),0.65)}
            else {for dx in [-0.99,0.99] {barrier(at(x+dx,z),at(x+dx,z),0.24)}}
        }
        for p in [P(339.78,551.98),P(342.75,546.34)] {
            parkMesh(p,-u) {$0.bench(0,0)}
            barrier(p-u*0.86,p+u*0.86,0.27)
        }
    }
}

func checkPlayground() {
    let at=PlayArea.at, gate=PlayArea.gate
    let mapped=[P(352.09,522.89),P(374.82,535.11),P(350.4,580.32),P(327.68,568.1),P(339.11,546.93)]
    let fitted=[at(0,0),at(0,PlayArea.depth),at(PlayArea.span,PlayArea.depth),at(PlayArea.span,0),at(gate,0)]
    for (a,b) in zip(mapped,fitted) {precondition(distance(a,b)<0.065)}
    var walk=Run(exploring:true)
    walk.position=at(gate,-2.14)
    walk.yaw=atan2(PlayArea.n.x,PlayArea.n.y)
    for _ in 0..<241 {_=walk.advance(Run.step,Controls(move:P(0,1)))}
    precondition(distance(walk.position,at(gate,6.7))<0.24)
    for i in 0...102 {
        let p=at(Double(i)*0.5,-2)
        precondition(world.clear(p),"Elms footway blocked at \(p)")
    }
    for p in [at(8,0),at(7.36,17.1),at(24.4,13.8),at(15.56,11.7),at(33.53,21.58),at(36.2,9.7),at(41.8,13.81),at(21.34,9.4)] {
        precondition(!world.clear(p))
    }
    checkCastle()
    let mast=at(7.36,17.1)
    let top=world.contact(world.survey.point(mast,7),world.survey.point(mast,2))!
    precondition(abs(top.point.y-world.survey.height(mast)-5.06)<0.004)
    let middle=PlayArea.tube(0.5), slide=P(middle.x,middle.z)
    let metal=world.contact(world.survey.point(slide,5),world.survey.point(slide,0.4))!
    let height=metal.point.y-world.survey.height(PlayArea.tower)
    precondition(metal.material == .metal && height>middle.y+0.45 && height<middle.y+0.65)
    for x in [PlayArea.gate,11.0] {
        let p=at(x,-1),q=at(x,1)
        precondition(world.unobstructed(world.survey.point(p,1.8),world.survey.point(q,1.8)))
        precondition(world.unobstructed(world.survey.point(p,0.17),world.survey.point(q,0.17)) == (x==gate))
    }
    print("Validated playground corners, entrance walk, path clearance, equipment, tower slide, pyramid and fence")
}

private func checkCastle() {
    let base=world.survey.height(PlayArea.tower)
    let posts=PlayArea.posts
    for p in posts {
        print("Checking castle upright",p)
        let cap=world.contact(v(p,base+5),v(p,base+3.9))!
        precondition(cap.material == .metal && abs(cap.point.y-base-4.236)<0.002)
        precondition(!world.clear(p))
        let d=normalize(p-PlayArea.hub)
        let hit=world.contact(v(p+d*0.18,base+1.17),v(p,base+1.17))!
        precondition(hit.material == .wood)
    }
    print("Checking the circular slide entrance")
    let lipCentre=(posts[2]+posts[3])*0.5
    let outward=normalize(lipCentre-PlayArea.hub)
    for (h,clear) in [(2.32,true),(2.58,true),(2.97,true),(3.06,false)] {
        let origin=v(lipCentre-outward*0.12,base+h)
        let end=v(lipCentre+outward*0.12,base+h)
        precondition(world.unobstructed(origin,end)==clear)
    }
    print("Checking the balcony")
    let face=(posts[1]+posts[2])*0.5
    let normal=normalize(face-PlayArea.hub), tangent=normalize(posts[1]-posts[2])
    for i in 1...10 {
        let p=face+tangent*((Double(i)/11-0.5)*1.084)
        let hit=world.contact(v(p+normal*0.24,base+2.55),v(p-normal*0.1,base+2.55))!
        precondition(hit.material == .metal)
    }
    for i in 0...10 {
        // The end posts are wider than the rail bars. At each end of
        // the run test both the post and the actual remaining opening.
        let shift=i==0 ? 0.024:(i==10 ? -0.024:0.0)
        let gap=face+tangent*(((Double(i)+0.5)/11-0.5)*1.084+shift)
        precondition(world.unobstructed(v(gap+normal*0.24,base+2.55),v(gap-normal*0.1,base+2.55)))
        if i==0 || i==10 {
            let post=gap-tangent*shift
            precondition(!world.unobstructed(v(post+normal*0.24,base+2.55),v(post-normal*0.1,base+2.55)))
        }
    }
    print("Checking the timber deck")
    let floorPoint=(face+PlayArea.hub)*0.5
    let platform=world.contact(v(floorPoint,base+2.78),v(floorPoint,base+1.8))!
    precondition(platform.material == .wood && abs(platform.point.y-base-PlayArea.deck)<0.002)
    print("Verified six castle posts and caps, timber floor, eleven open rail gaps and tube entrance")
    func local(_ x:Double,_ z:Double,_ h:Double)->V {
        v(PlayArea.tower+PlayArea.u*x+PlayArea.n*z,base+h)
    }
    for (x,y) in [(0.0,0.735),(0.15,0.735),(-0.15,0.735),(0.0,1.96)] {
        precondition(world.unobstructed(local(PlayArea.lower+x,1.25,y),local(PlayArea.lower+x,0.27,y)))
    }
    for (x,y) in [(0.31,0.735),(-0.31,0.735),(0.09,1.96),(-0.09,1.96)] {
        let q=world.contact(local(PlayArea.lower+x,1.25,y),local(PlayArea.lower+x,0.27,y))!
        precondition(q.material == .metal && distance(q.point,local(PlayArea.lower+x,0.751,y))<0.002)
    }
    let flume=PlayArea.at(29.2475,12.515)
    let chute=world.contact(v(flume,base+1.6),v(flume,base))!
    precondition(!world.clear(PlayArea.at(29.06,10.6)) && world.clear(PlayArea.at(29.06,9.43)))
    precondition(!world.clear(flume) && chute.material == .metal && abs(chute.point.y-base-0.885)<0.012)
    let dir=normalize(-PlayArea.u*2.84+PlayArea.n*7.04)
    let exit=PlayArea.at(20.84,10.28)+dir*1.12
    precondition(!world.clear(exit) && world.clear(exit+dir*1.08))
    let lip=world.contact(v(exit+dir*0.3,base+0.152),v(exit-dir*0.2,base+0.152))!
    precondition(lip.material == .metal && distance(lip.point,v(exit,base+0.152))<0.002)
    let floor=world.contact(v(exit-dir*0.56,base+1.25),v(exit-dir*0.56,base))!
    precondition(floor.material == .metal && abs(floor.point.y-base-0.304)<0.012)
    print("Verified castle slot, lower aperture, side strikes, steel slide apron, lip and walking clearance")
}
