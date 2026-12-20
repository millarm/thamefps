import SceneKit
import simd

/// Grade II K6 on the market side of the hall. Local +z faces out of
/// the door. The square base follows the hall rather than the road.
enum Kiosk {
    // Node 9344997012 lands partly in the projecting sill. Move the
    // rear panel just clear of the sill and the pier beside the door.
    static let mapped=P(-8.95,-11.69)
    static let centre=Hall.point(2.26,-12.17), u = -Hall.across, n = -Hall.along
    static let half=0.455, glass=0.429, pitch=0.218, low=0.222
    static let axes=[u,n,-n]
    static let panes=[(-0.257,0.101),(0.0,0.372),(0.257,0.101)]
    static func point(_ x:Double,_ z:Double)->P {centre+u*x+n*z}
    static func height(_ x:Double,_ z:Double)->Double {
        2.54-0.105*(x*x+z*z)/(half*half)
    }
}

extension World {
    func townHallKiosk() {
        let c=Kiosk.centre, h=Kiosk.half, base=survey.height(c)+streetRise(c)
        let red=0xb62220, lip=0xc83227, dark=0x791b1b
        let m=tile(c)
        m.offset=base
        defer {m.offset=0}
        let front=Front(m,c,Kiosk.u)
        // The small inner disc also anchors the baked contact shade. The
        // four barriers give the player the actual corner clearances.
        obstacles.append((c,0.395))
        let corners=[Kiosk.point(-h,-h),Kiosk.point(-h,h),Kiosk.point(h,h),Kiosk.point(h,-h)]
        for (a,b) in edges(corners) {barrier(a,b,0)}
        let key=PKey(floor(c/20))
        // All the kiosk fits inside this one spatial cell. Only index the
        // structural pieces and glazing, omitting small applied mouldings.
        func shell(_ draw:()->Void) {
            let start=m.vert.count
            draw()
            for i in stride(from:start,to:m.vert.count,by:3) {
                let a=V(m.vert[i].pos), b=V(m.vert[i+1].pos), d=V(m.vert[i+2].pos)
                parkShell[key,default:[]].append((a,b,d,.metal))
            }
        }
        shell {
            front.box(0,0,0.91,0.91,-0.018,0.062,0x353238)
            front.box(0,0,0.89,0.89,0.062,Kiosk.low,red)
            front.box(0,-0.419,0.89,0.072,0.19,2.035,dark)
            for x in [-0.39,0.39] {for z in [-0.39,0.39] {
                front.box(x,z,0.13,0.13,0.059,2.046,red)
            }}
            front.box(0,0,0.91,0.91,1.966,2.33,red)
            // Sample the same shallow dome for the visible skin and hits.
            func roof(_ i:Int,_ j:Int)->V {
                let x=h*Double(i)/5, z=h*Double(j)/5
                return front.pos(x,z,Kiosk.height(x,z))
            }
            for i in -5..<5 {for j in -5..<5 {
                m.quad(roof(i,j),roof(i+1,j),roof(i+1,j+1),roof(i,j+1),red)
            }}
        }
        for axis in Kiosk.axes + [-Kiosk.u] {
            let f=Front(m,c,axis)
            shell {
                for j in -5..<5 {
                    let x=h*Double(j)/5, y=h*Double(j+1)/5
                    m.quad(f.pos(x,h,2.33),f.pos(y,h,2.33),
                           f.pos(y,h,Kiosk.height(y,h)),f.pos(x,h,Kiosk.height(x,h)),red)
                }
            }
            f.kioskHeader()
            if axis == -Kiosk.u {continue}
            // A single transparent plane per face for impacts. Recess it
            // behind the iron bars so a rail hit strikes metal first.
            let glass=Front(m,c+f.n*(Kiosk.glass-0.174),axis)
            let probe=glazing.register(glass,1.46,"Town Hall K6")
            let a=f.pos(-0.325,Kiosk.glass,Kiosk.low), b=f.pos(0.325,Kiosk.glass,Kiosk.low)
            let d=f.pos(0.325,Kiosk.glass,1.966), e=f.pos(-0.325,Kiosk.glass,1.966)
            parkShell[key,default:[]].append((a,b,d,.glass))
            parkShell[key,default:[]].append((a,d,e,.glass))
            shell {
                for i in 0...8 {
                    let y=Kiosk.low+Double(i)*Kiosk.pitch
                    f.box(0,0.43,0.66,0.047,y-0.014,y+0.014,red)
                    if i==8 {continue}
                    for (x,w) in Kiosk.panes {
                        glazing.pane(probe,glass,x,w,y+0.013,y+Kiosk.pitch-0.013)
                    }
                }
                for x in [-0.316,-0.196,0.196,0.316] {
                    f.box(x,0.428,0.021,0.042,0.218,1.974,red)
                }
            }
            for s in [-1.0,1.0] {
                f.box(s*0.326,0.452,0.026,0.024,0.164,2.014,lip)
                f.box(s*0.43,0.455,0.013,0.011,0.065,2.02,0x98211e)
            }
            f.box(0,0.448,0.69,0.034,0.171,0.208,lip)
            f.box(0,0.45,0.71,0.038,1.977,2.014,lip)
        }
        front.kioskDoor()
        front.kioskCabinet()
    }
}

private extension Front {
    func kioskHeader() {
        box(0,0.455,0.942,0.053,2.026,2.066,0x8c1c18)
        box(0,0.462,0.947,0.05,2.062,2.088,0xd1362c)
        box(0,0.458,0.754,0.027,2.099,2.288,0x781917)
        panel(0,0.475,0.702,2.12,2.266,0xe2d8be)
        sign("TELEPHONE",0.644,0.109,0.48,2.193,0x302728)
        // Raised red crown under the curved eaves, suggested in relief.
        let bright=0xd74432
        box(0,0.458,0.135,0.021,2.306,2.322,bright)
        for k in -2...2 {
            let x=Double(k)*0.033
            rod(pos(x*0.84,0.466,2.321),pos(x,0.466,2.348),0.006,bright)
            circle(x,0.474,2.349,0.009,bright)
        }
        for s in [-1.0,1.0] {
            rod(pos(s*0.067,0.466,2.352),pos(s*0.041,0.466,2.371),0.005,bright)
            rod(pos(s*0.041,0.466,2.371),pos(0,0.466,2.361),0.005,bright)
        }
        rod(pos(0,0.466,2.35),pos(0,0.466,2.397),0.005,bright)
        panel(0,0.474,0.021,2.381,2.389,bright)
        for j in -5..<5 {
            func lip(_ i:Int)->V {
                let x=Kiosk.half*Double(i)/5
                return pos(x,0.459,Kiosk.height(x,Kiosk.half)-0.011)
            }
            rod(lip(j),lip(j+1),0.014,0x931c1b)
        }
    }

    func kioskDoor() {
        for x in [-0.392,0.392] {panel(x,0.457,0.008,0.063,2.02,0x471919)}
        for y in [0.26,1.01,1.79] {box(0.39,0.462,0.028,0.026,y,y+0.105,0x841d19)}
        box(-0.363,0.46,0.035,0.019,1.06,1.317,0x754b2d)
        for y in [1.093,1.284] {
            rod(pos(-0.364,0.46,y),pos(-0.364,0.514,y),0.012,0xb38a51)
        }
        rod(pos(-0.364,0.514,1.093),pos(-0.364,0.514,1.284),0.014,0xd6ac6a,10)
    }

    func kioskCabinet() {
        // The interior is an interpretation of the reported AED conversion.
        box(0,-0.36,0.705,0.035,0.25,1.978,0x752323)
        box(0,-0.235,0.537,0.205,0.931,1.548,0x6a831f)
        box(0,-0.118,0.548,0.054,0.958,1.536,0xc0c83b)
        panel(0,-0.087,0.435,1.157,1.461,0x235b40)
        sign("AED",0.231,0.105,-0.08,1.368,0xfbfbdf)
        for i in 0..<4 {panel(0,-0.087,0.174,1.015+0.023*Double(i),1.024+0.023*Double(i),0x526323)}
        box(0.232,-0.072,0.023,0.042,1.194,1.306,0x393e2f)
        for y in [0.412,0.59,0.758] {box(0,-0.337,0.615,0.017,y,y+0.016,0x521b19)}
    }
}

func checkKiosk() {
    let c=Kiosk.centre, base=world.survey.height(c)+world.streetRise(c)
    precondition(distance(c,Kiosk.mapped)<0.42)
    precondition(world.clear(P(-8.76,-13.57)))
    for i in 0...12 {precondition(world.clear(Hall.point(0,-12.45-Double(i)*0.25)))}
    var walk=Run(exploring:true)
    walk.position=Kiosk.point(0,2.7)
    walk.yaw=atan2(Kiosk.n.x,Kiosk.n.y)
    for _ in 0..<120 {_=walk.advance(Run.step,Controls(move:P(0,1)))}
    let gap=dot(walk.position-c,Kiosk.n)-Kiosk.half
    precondition(world.clear(walk.position) && gap>=0.339 && gap<0.39)
    func hit(_ axis:P,_ x:Double,_ h:Double)->Contact {
        let n=P(-axis.y,axis.x)
        return world.contact(v(c+axis*x+n*0.78,base+h),v(c+axis*x,base+h))!
    }
    for axis in Kiosk.axes {
        let normal=P(-axis.y,axis.x)
        for i in 0..<8 {
            let y=Kiosk.low+Double(i)*Kiosk.pitch
            for (x,_) in Kiosk.panes {
                let h=y+Kiosk.pitch/2
                let glass=hit(axis,x,h)
                precondition(glass.material == .glass && dot(glass.normal,v(normal,0))>0.999)
                precondition(distance(glass.point,v(c+axis*x+normal*Kiosk.glass,base+h))<0.001)
            }
            precondition(hit(axis,0,y).material == .metal)
            precondition(hit(axis,0.196,y+0.08).material == .metal)
        }
        precondition(hit(axis,-0.39,1.25).material == .metal)
        precondition(!world.clear(c+normal*0.77) && world.clear(c+normal*0.83))
    }
    precondition(hit(-Kiosk.u,0,1.31).material == .metal)
    for x in [0.0,0.182,-0.364] {
        let p=Kiosk.point(x,0.182)
        let roof=world.contact(v(p,base+3),v(p,base+2))!
        precondition(roof.material == .metal && abs(roof.point.y-base-Kiosk.height(x,0.182))<0.001)
    }
    let a=Kiosk.point(-0.74,0.74), b=Kiosk.point(0.74,0.74)
    precondition(world.unobstructed(v(a,base+1.23),v(b,base+1.23)))
    print("Validated 72 K6 panes, iron bars, rear panel, dome and pavement clearance")
}
