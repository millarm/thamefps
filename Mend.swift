import Cocoa
import simd

/// No. 12 Cornmarket. Local x increases towards the former bank. The side
/// entrance is closed. Only the tiled recess in front of the shop is open.
enum Mend {
    static let id=950078057
    static let left=P(68.80,105.81), right=Bank.left
    static let u=normalize(right-left), n=P(-u.y,u.x), width=distance(left,right)
    static let shop=6.30, door=6.13, inset=1.02
    static let mouth=0.82, rear=0.59, outside=3.31
    static func reveal(_ side:Double,_ t:Double)->P {
        at(door+side*(mouth+(rear-mouth)*t),0.174-(inset+0.174)*t)
    }
    static func at(_ x:Double,_ z:Double)->P {left+u*x+n*z}
    static func plan(_ b:Building)->[P] {
        precondition(b.points.first==left && b.points.last==right)
        return b.points+[reveal(1,0),reveal(1,1),reveal(-1,1),reveal(-1,0)]
    }

    static func check(_ world:World) {
        let ground=world.survey.height(at(width/2,0))
        for i in 0...18 {
            let p=at(0.35+0.5*Double(i),0.69)
            precondition(world.clear(p) && world.streetLayer(p).1 == .stone)
        }
        for i in -5...19 {precondition(world.clear(at(door,Double(i)*0.1)))}
        precondition(!world.clear(at(door,-0.8)) && !world.clear(at(door-0.52,-0.32)))
        for (x,z,kind) in [(1.12,-0.05,SurfaceKind.wood),(4.1,0.174,.glass),
                           (door,-inset,.glass),(8.44,0.174,.glass)] {
            let hit=world.contact(v(at(x,2),ground+1.4),v(at(x,-2),ground+1.4))!
            precondition(hit.material==kind && abs(dot(P(hit.point.x,hit.point.z)-left,n)-z)<0.012)
        }
        for side in [-1.0,1.0] {
            for i in 1...9 {
                let t=0.05+Double(i)*0.09, edge=reveal(side,t)
                let centre=at(door,0.174-(inset+0.174)*t)
                let hit=world.contact(v(centre,ground+1.52),v(edge+u*side*0.4,ground+1.52))!
                precondition(hit.material == .glass && distance(hit.point,v(edge,ground+1.52))<0.003)
                if i<=6 {
                    precondition(world.clear(centre+u*side*0.22))
                    precondition(!world.clear(edge-u*side*0.21))
                }
            }
        }
        let grip=world.contact(v(at(door-0.398,1),ground+1.05),v(at(door-0.398,-2),ground+1.05))!
        precondition(grip.material == .metal && abs(dot(P(grip.point.x,grip.point.z)-left,n)+0.927)<0.002)
        print("Verified 18 angled display contacts, both sides of the splayed approach and the door pull")
        let p=at(6.6,-3.55)
        let ridge=world.contact(v(p,ground+12),v(p,ground+6))!
        precondition(abs(ridge.point.y-ground-8.24)<0.015)
        print("Verified No. 12 Cornmarket shop recess, plank gate, glass and front ridge")
    }
}

extension World {
    func mendFront(_ m:Batch,_ h:Double) {
        let ground=m.offset, w=Mend.width, mid=Mend.door, shop=Mend.shop
        m.offset=survey.height(Mend.at(w/2,0))
        defer {m.offset=ground}
        let f=Front(m,Mend.left,Mend.u)
        let brick=0x9e503d, white=0xece9df, iron=0x2a2927
        let top=5.84
        let view=Front(m,f.point(w/2,0),f.u)
        let upper=residential.register(view,4.2,"street/950078057/0")
        let e=Elevation(f:f,world:self,probe:upper)
        let probe=glazing.register(Front(m,f.point(shop,0),f.u),1.52,"Mr Mend Shoe Repairs")
        var start=m.vert.count
        func collect(_ kind:SurfaceKind) {
            for i in stride(from:start,to:m.vert.count,by:3) {
                mendShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos),kind))
            }
            start=m.vert.count
        }
        let depth=3.55
        f.box(3.84,-depth,0.81,0.58,7.63,9.34,brick)
        f.box(3.84,-depth,0.94,0.70,9.27,9.43,0x674039)
        for x in [3.63,4.05] {f.rod(f.pos(x,-depth,9.42),f.pos(x,-depth,9.84),0.126,0x935e46,12)}
        f.panel(w/2,0,w,2.88,h+ground-m.offset,brick)
        f.box(w/2,0.065,w,0.20,top-0.16,top-0.06,0x442f2b)
        f.rod(f.pos(0,0.16,top-0.06),f.pos(w,0.16,top-0.06),0.073,iron,12)
        f.rod(f.pos(0.13,0.133,0),f.pos(0.13,0.133,top-0.05),0.056,iron,10)
        for x in [2.41,7.19] {
            for (dx,span) in [(-0.74,0.51),(0,0.97),(0.74,0.51)] {
                e.window(x+dx,0.047,span,3.54,5.16,1,2,white)
                f.box(x+dx,0.124,span,0.046,4.29,4.36,white)
                for side in [-1.0,1.0] {
                    f.box(x+dx+side*(span/2-0.044),0.127,0.046,0.043,4.21,4.34,white)
                }
            }
            f.box(x,0.103,2.21,0.21,3.43,3.53,0xc0ad90)
            for i in -9...9 {
                let b=Double(i)*0.113
                m.quad(f.pos(x+b-0.054,0.02,5.21),f.pos(x+b+0.054,0.02,5.21),
                       f.pos(x+b*1.12+0.06,0.02,5.46),f.pos(x+b*1.12-0.06,0.02,5.46),
                       i%3==0 ? 0x834333:0xb26249)
            }
        }
        for (x,span) in [(0.14,0.28),(2.67,0.34),(w-0.105,0.21)] {f.panel(x,0,span,-0.42,2.91,brick)}
        f.panel(1.39,0,2.23,2.62,2.93,brick)
        collect(.stone)
        f.box(1.39,-0.127,2.24,0.154,-0.22,2.63,0x30271f)
        for x in [0.31,1.39,2.47] {f.box(x,0,0.084,0.13,-0.12,2.62,0x433830)}
        collect(.wood)
        for i in 0..<18 {
            f.panel(0.37+Double(i)*0.12,-0.043,0.114,0.09,2.57,i%3==0 ? 0x50443a:0x493a32)
        }
        for x in [0.56,2.22] {
            for y in [0.43,2.14] {f.box(x,0.018,0.56,0.036,y,y+0.063,iron)}
        }
        f.box(shop,0.075,7.02,0.21,2.39,2.96,white)
        f.box(shop,0.143,7.12,0.32,2.946,3.042,0x544943)
        f.sign("Mr MEND Shoe Repairs",4.34,0.345,0.193,2.655,0xb3221b,5.03,font:NSFont.systemFont(ofSize:16,weight:.bold))
        f.sign("KEY CUTTING",1.77,0.145,0.193,2.71,iron,8.48)
        f.sign("WATCH REPAIRS",1.77,0.10,0.193,2.556,iron,8.48)
        f.box(shop,-0.47,6.94,1.35,2.35,2.407,white)
        let landingY=survey.height(f.point(mid,0.17))+0.173
        let landing=[Mend.reveal(-1,0),Mend.reveal(1,0),Mend.reveal(1,1),Mend.reveal(-1,1)]
        for key in Set(landing.map{PKey(floor($0/8))}) {
            porchFloors[key,default:[]].append((landing,landingY))
        }
        let floorY=landingY-m.offset
        f.box(mid,-0.51,1.67,1.37,-0.32,floorY,0x844636)
        for i in 0..<6 {
            for j in -2...2 {
                let z=0.074-0.199*Double(i), x=mid+Double(j)*0.328
                f.box(x,z,0.321,0.192,floorY,floorY+0.004,(i+j)%2==0 ? 0x985442:0x9f5945)
            }
        }
        // A shallow view past the door to the service counter. These
        // details are behind the closed glass and have no collision.
        f.panel(mid,-2.74,2.14,-0.27,2.38,0x43332a)
        f.box(mid,-1.93,2.12,1.84,0.07,0.17,0x584036)
        f.box(mid,-2.36,1.81,0.51,0.15,0.994,0x5c3122)
        f.box(mid,-2.36,1.91,0.61,0.993,1.052,0xb0875a)
        f.box(mid+0.243,-2.34,0.306,0.209,1.05,1.247,iron)
        for side in [-1.0,1.0] {
            m.wall(f.point(mid+side*0.57,-1.03),f.point(mid+side*1.07,-2.74),0.14,2.35,0x453533)
        }
        for j in 0..<3 {
            let y=1.325+Double(j)*0.244
            f.box(mid,-2.598,1.86,0.205,y,y+0.039,0x8e7158)
            for i in -3...3 {
                let x=mid+Double(i)*0.236
                f.box(x,-2.584,0.221,0.17,y+0.04,y+0.202,[0x503b28,0x253035,0x703d26][(i+j+3)%3])
                f.panel(x,-2.496,0.085,y+0.093,y+0.14,0xc0ad8e)
            }
        }
        start=m.vert.count
        for side in [-1.0,1.0] {
            let a=Mend.reveal(side,0), b=Mend.reveal(side,1)
            let jamb=Front(m,(a+b)/2,(a-b)*side)
            let span=distance(a,b)
            jamb.box(0,-0.06,span,0.12,-0.18,0.594,brick)
            jamb.box(0,0,span,0.105,0.586,0.65,white)
            jamb.box(0,0,span,0.086,2.28,2.35,white)
            f.box(mid+side*0.548,-1.038,0.095,0.112,0.14,2.36,white)
            collect(.wood)
            jamb.panel(0,0,span,0.64,2.33,0x253136)
            collect(.glass)
            // Lettered posters on the opaque side returns share the
            // underlying glass contact plane.
            jamb.panel(0,0.004,0.46,0.83,2.11,0xac2d21)
            let services=side<0 ? ["SHOES","KEYS","WATCHES"]:["SOLES","HEELS","BELTS"]
            for (i,label) in services.enumerated() {
                jamb.sign(label,0.397,0.087,0.009,1.81-Double(i)*0.317,white)
            }
            for y in [1.01,1.34,1.66,1.98] {jamb.panel(0,0.006,0.343,y,y+0.009,0xe6b099)}
            start=m.vert.count
        }
        f.box(mid,-1.019,1.00,0.064,0.16,0.355,0x504d47)
        f.box(mid,-1.019,1.00,0.064,2.253,2.355,iron)
        for side in [-1.0,1.0] {f.box(mid+side*0.478,-1.018,0.048,0.059,0.35,2.26,iron)}
        for y in [0.959,1.331] {
            f.rod(f.pos(mid-0.398,-1.026,y),f.pos(mid-0.398,-0.948,y),0.021,0xb39b64,8)
        }
        f.rod(f.pos(mid-0.398,-0.948,0.91),f.pos(mid-0.398,-0.948,1.38),0.021,0xc6a271,12)
        collect(.metal)
        func glass(_ x:Double,_ span:Double,_ z:Double,_ low:Double,_ high:Double) {
            glazing.pane(probe,Front(m,f.point(0,z-0.174),f.u),x,span,low,high,lowGlare:true)
            func point(_ side:Double,_ y:Double)->V {f.pos(x+side*span/2,z,y+m.offset)}
            let a=point(-1,low), b=point(1,low), c=point(1,high), d=point(-1,high)
            mendShell += [(a,b,c,.glass),(a,c,d,.glass)]
        }
        glass(mid,1.01,-Mend.inset,0.17,2.35)
        f.box(mid+0.21,-1.003,0.318,0.012,1.285,1.597,white)
        f.panel(mid+0.21,-0.994,0.303,1.502,1.585,0x9e261e)
        f.sign("REPAIRS",0.243,0.053,-0.991,1.545,white,mid+0.21)
        for i in 0...3 {
            let y=1.32+Double(i)*0.046
            f.panel(mid+0.21,-0.993,i==0 ? 0.14:0.238,y,y+0.012,iron)
        }
        start=m.vert.count
        for side in [-1.0,1.0] {
            let inner=mid+side*Mend.mouth, outer=shop+side*Mend.outside
            let x=(inner+outer)/2, span=abs(outer-inner)
            f.box(x,-0.38,span,1.02,-0.29,0.586,brick)
            f.box(x,0.155,span+0.06,0.19,0.552,0.646,white)
            f.panel(x,-0.89,span,0.52,2.36,0x27292a)
            for s in [-1.0,1.0] {
                f.box(x+s*span/2,0.119,0.101,0.17,0.54,2.38,white)
                if s==side {m.wall(f.point(outer,0.16),f.point(outer,-0.89),0.55,2.38,iron)}
            }
            glass(x,span,0.174,0.63,2.35)
            collect(.stone)
            f.cobblerDisplay(x,span,side<0)
            start=m.vert.count
        }
    }
}

private extension Front {
    /// Build a low shoe from successive cross-sections along its length.
    /// The upper narrows at the waist, then rises to the padded heel.
    func oxford(_ x:Double,_ z:Double,_ y:Double,_ leather:Int) {
        let sections:[(Double,Double,Double)]=[
            (-0.162,0.011,0.036),(-0.15,0.042,0.052),(-0.112,0.059,0.063),
            (-0.048,0.06,0.068),(0.023,0.05,0.119),(0.071,0.045,0.128),
            (0.117,0.047,0.108),(0.144,0.038,0.11),(0.152,0.009,0.098)]
        func point(_ i:Int,_ j:Int)->V {
            let (dx,r,h)=sections[i], a=Double(j)*Double.pi/8
            return pos(x+dx,z+r*cos(a),y+0.021+(h-0.021)*sin(a))
        }
        for i in 0..<sections.count-1 {
            for j in 0..<8 {
                m.quad(point(i,j),point(i+1,j),point(i+1,j+1),point(i,j+1),
                       i>=5 && j>=2 && j<6 ? 0x1d1510:leather)
            }
            for j in [0,8] {
                let a=point(i,j), b=point(i+1,j)
                m.quad(a,b,b-V(0,0.02,0),a-V(0,0.02,0),0x241e1a)
                rod(a,b,0.003,0xb38a5b,4)
            }
        }
        for i in [0,sections.count-1] {
            for j in 1..<8 {m.tri(point(i,0),point(i,j),point(i,j+1),leather)}
        }
        for i in 0..<4 {
            let dx=Double(i)*0.013
            rod(pos(x-0.027+dx,z-0.022,y+0.082+dx*0.7),
                pos(x-0.023+dx,z+0.022,y+0.085+dx*0.7),0.003,0x211c18,4)
        }
    }

    func cobblerDisplay(_ x:Double,_ span:Double,_ shoes:Bool) {
        let black=0x20201f, cream=0xede2c9, brass=0xd5a052
        box(x,-0.318,span-0.101,0.855,0.572,0.651,black)
        if shoes {
            // Shoe-care bottles along the left edge, stepped boxes on the right.
            for j in 0..<7 {
                let c=x-0.983+Double(j)*0.104
                let h=0.89+0.027*Double(j%3)
                rod(pos(c,-0.02,0.652),pos(c,-0.02,h),0.043,black,10)
                rod(pos(c,-0.02,0.723),pos(c,-0.02,h-0.025),0.044,
                    [0xd34927,0xd38730,0x71624c,0x394550][j%4],10)
                rod(pos(c,-0.02,h),pos(c,-0.02,h+0.048),0.039,cream,10)
            }
            for j in 0..<3 {
                let c=x+0.118+Double(j)*0.347
                for i in 0...j {
                    let y=0.65+Double(i)*0.152
                    box(c,-0.322,0.331,0.235,y,y+0.144,i==0 ? 0x344c6e:cream)
                    box(c,-0.322,0.34,0.244,y+0.125,y+0.152,0xbb9367)
                    panel(c,-0.202,0.119,y+0.04,y+0.099,0xd1c4a4)
                }
                oxford(c,-0.321,0.802+Double(j)*0.152,[0x74422b,0x282320,0xad5729][j])
            }
            for j in 0..<4 {
                oxford(x-0.152+Double(j)*0.34,0.016,0.652,[0x905331,0x292124,0x6a2c20,0x202737][j])
            }
            box(x-0.43,-0.576,1.14,0.136,0.659,1.63,0x59241d)
            for i in 0..<5 {
                let c=x-0.891+Double(i)*0.222
                box(c,-0.49,0.128,0.042,0.94,1.58,i%2==0 ? 0x3c271c:0x201e1b)
                box(c,-0.46,0.146,0.034,1.413,1.518,brass)
                panel(c,-0.44,0.107,1.431,1.499,black)
            }
        } else {
            // Brass blanks hang from hooks on a dark pegboard.
            let rack=x+0.671
            box(rack,-0.458,0.941,0.104,0.674,2.273,black)
            for i in 0..<7 {
                let y=1.114+0.168*Double(i)
                box(rack,-0.39,0.88,0.037,y,y+0.016,0x666660)
                for j in 0..<8 {
                    if (i*3+j*5)%11==0 {continue}
                    let c=rack-0.364+Double(j)*0.104, metal=(i+j)%3==0 ? 0xb9bfc2:brass
                    rod(pos(c,-0.41,y),pos(c,-0.288,y),0.008,0xbeb9a9,5)
                    box(c,-0.317,0.019,0.009,y-0.114,y-0.025,metal)
                    box(c+0.013,-0.317,0.012,0.009,y-0.114,y-0.086,metal)
                    circle(c,-0.31,y-0.023,0.031,metal)
                    circle(c,-0.307,y-0.019,0.013,black)
                }
            }
            // Watch cabinet with individual straps, bezels, dials and hands.
            let caseX=x-0.686
            box(caseX,-0.338,1.041,0.093,0.67,2.20,0x18272a)
            for sign in [-1.0,1.0] {box(caseX+sign*0.518,-0.205,0.035,0.25,0.66,2.24,0x75786e)}
            box(caseX,-0.203,1.087,0.29,2.133,2.24,cream)
            sign("WATCHES",0.706,0.078,-0.055,2.187,black,caseX)
            for i in 0..<4 {
                let y=0.766+0.333*Double(i)
                box(caseX,-0.179,1.011,0.236,y,y+0.019,0x72908c)
                for j in 0..<5 {
                    let c=caseX+Double(j-2)*0.186, cy=y+0.169
                    let light=(j+i)%2==0
                    box(c,-0.165,0.038,0.045,y+0.047,y+0.274,[0x603824,black,0x89887d][(j+i)%3])
                    box(c,-0.208,0.114,0.054,y+0.02,y+0.266,0x333632)
                    rod(pos(c,-0.158,cy),pos(c,-0.126,cy),0.041,light ? brass:0xc9c9c4,16)
                    circle(c,-0.124,cy,0.033,light ? cream:0x232e36)
                    let ink=light ? black:cream
                    let hour=Double(5*i+j)*Double.pi/6
                    for (a,r) in [(hour,0.017),(hour*3+0.65,0.026)] {
                        rod(pos(c,-0.12,cy),pos(c+r*sin(a),-0.12,cy+r*cos(a)),0.003,ink,4)
                    }
                }
            }
            for i in 0..<6 {
                let c=x-0.058+0.209*Double(i)
                box(c,-0.075,0.196,0.198,0.651,0.868,[0x8e3524,0x302523,0x464e68][i%3])
                panel(c,0.028,0.133,0.694,0.816,cream)
                circle(c,0.032,0.755,0.042,black)
            }
        }
    }
}
