import SceneKit
import simd

enum Hall {
    static let id=220669954
    // Compromise between the central DSM section and the three fixed
    // photographic views. Distances are relative to the market paving datum.
    static let eave=9.03, ridge=12.24, halfRoof=5.05
    static func roofHeight(_ x:Double)->Double {
        ridge-(ridge-eave)*abs(x)/halfRoof
    }
    static let along=normalize(P(16.06,15.66)), across=P(along.y,-along.x)
    static let origin=P(-1.99,-1.94)
    static func point(_ x:Double,_ z:Double)->P {origin+across*x+along*z}
    // The chimney positions use the southeast view in hall_camera.py.
    static let stackFace=4.75, stackZ=4.36, stackTop=12.10, vent=9.54
    // Two intermediate vertices in way 220669954 mark the change from
    // the high hall to the single-storey rear extension.
    static let dormerZ = -8.95, dormerHalf=1.59
    static let rear=8.34, end=11.215, parapet=3.12
}

extension World {
    func townHall(_ m:Batch) {
        // Local x runs across the High Street frontage. Local z follows the ridge.
        let along=Hall.along, across=Hall.across, pt=Hall.point
        let stone=0xd3c2a7, red=0x9b4832, slate=0x454451
        func block(_ x:Double,_ z:Double,_ w:Double,_ d:Double,_ y:Double,_ top:Double,_ tint:Int) {
            let p=[pt(x-w/2,z-d/2),pt(x-w/2,z+d/2),pt(x+w/2,z+d/2),pt(x+w/2,z-d/2)]
            for (a,b) in edges(p) {m.wall(a,b,y,top,tint)}
            m.quad(v(p[0],top),v(p[1],top),v(p[2],top),v(p[3],top),tint)
        }
        // Save the structural triangles before attaching fine trim. The
        // surveyed generic roof covers the annex and would block shots in air.
        func structure(_ draw:()->Void) {
            let start=m.vert.count
            draw()
            for i in stride(from:start,to:m.vert.count,by:3) {
                hallShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos)))
            }
        }
        let mid=(Hall.rear-Hall.end)/2, length=Hall.end+Hall.rear
        structure {
            block(0,mid,9.7,length,-0.45,Hall.eave,red)
            block(0,(Hall.rear+Hall.end)/2,9.7,Hall.end-Hall.rear,-0.45,2.98,0x964633)
            block(0,9.78,9.86,3.01,2.98,Hall.parapet,0x907963)
        }
        block(0,mid,9.99,length+0.21,3.8,3.95,0x754537)
        let eave=Hall.eave, ridge=Hall.ridge, half=Hall.halfRoof
        let near=Hall.dormerZ-Hall.dormerHalf, far=Hall.dormerZ+Hall.dormerHalf
        for s in [-1.0,1.0] {
            let z=s<0 ? -11.35:Hall.rear+0.13
            block(0,z-s*0.118,9.99,0.187,eave-0.15,eave,stone)
            let a=pt(-half,z), b=pt(half,z)
            structure {
                m.tri(v(a,eave),v(b,eave),v(pt(0,z),ridge),red)
                // Recess the eaves behind the sash instead of passing a
                // continuous slate sheet through the lower row of glass.
                func pitch(_ start:Double,_ end:Double,_ width:Double) {
                    let h=Hall.roofHeight(width)
                    m.quad(v(pt(width*s,start),h),v(pt(width*s,end),h),
                           v(pt(0,end),ridge),v(pt(0,start),ridge),slate)
                }
                pitch(-11.35,near,half)
                pitch(near,far,4.85)
                pitch(far,Hall.rear+0.13,half)
            }
            // Bed and projecting lip on the two raking cornices. The tooth
            // course follows the same pitch as the slate all the way up.
            for x in [-half,half] {
                let edge=v(pt(x,z+s*0.05),eave-0.14), peak=v(pt(0,z+s*0.05),ridge-0.14)
                let back=v(-along*s*0.185,0)
                for (lo,hi,out,tint) in [(0.0,0.056,0.025,0x9f907c),
                                        (0.056,0.171,0.0,stone),(0.171,0.22,0.055,0xe1d2b9)] {
                    let foot=v(along*s*out,lo), rise=V(0,hi-lo,0)
                    let p=edge+foot, q=peak+foot, depth=back-v(along*s*out,0)
                    m.quad(p,q,q+rise,p+rise,tint)
                    m.quad(p+rise,q+rise,q+rise+depth,p+rise+depth,0xa7947b)
                    m.quad(p,p+rise,p+rise+depth,p+depth,tint)
                    m.quad(p+depth,q+depth,q,p,0x806c59)
                }
            }
            for i in 0..<30 {
                let x=(Double(i)-14.5)*0.326
                let h=Hall.roofHeight(x)-0.14
                block(x,z+0.04*s,0.115,0.2,h-0.162,h+0.018,stone)
            }
            let side=Front(m,pt(s*4.85,mid),-along*s)
            hallSide(side)
            for k in [-1.0,1.0] {
                let x=k*(length/2-0.11)
                side.box(x,0.145,0.102,0.114,0.04,eave-0.32,0x29282a)
                side.rod(side.pos(x,0.145,eave-0.34),side.pos(x,0.254,eave-0.19),0.059,0x29282a,10)
                side.rod(side.pos(x,0.254,eave-0.20),side.pos(x,0.254,eave-0.076),0.069,0x383538,10)
                for h in [0.42,3.63,5.14,7.53] {side.box(x,0.153,0.142,0.148,h,h+0.069,0x3e3935)}
            }
            // Keep the large masonry, slate planes and triangular dormer
            // cheeks in the shot mesh. Thin applied trim is decorative.
            let chimney=Front(m,pt(s*Hall.stackFace,Hall.stackZ),-along*s)
            let dormer=Front(m,pt(s*4.85,Hall.dormerZ),-along*s)
            structure {
                hallStack(chimney)
                dormer.box(0,-1.02,2*Hall.dormerHalf,2.24,8.24,9.98,red)
                m.tri(dormer.pos(-1.65,0.16,9.98),dormer.pos(1.65,0.16,9.98),dormer.pos(0,0.16,11.38),red)
                for k in [-1.0,1.0] {
                    m.quad(dormer.pos(k*1.78,0.25,9.96),dormer.pos(k*1.78,-3.65,9.96),
                           dormer.pos(0,-3.65,11.45),dormer.pos(0,0.25,11.45),slate)
                    m.quad(chimney.pos(k*1.42,-0.36,8.81),chimney.pos(k*1.42,-2.36,8.81),
                           chimney.pos(0,-2.36,10.36),chimney.pos(0,-0.36,10.36),slate)
                }
            }
            hallDormer(dormer)
            hallStackTrim(chimney)
        }
        hallRear(Front(m,pt(0,Hall.rear+0.13),across))
        hallAnnex(Front(m,pt(0,Hall.end),across))
        marketGable(Front(m,pt(0,-11.35),-across))
        let turret=pt(0,-9.6)
        structure {block(0,-9.6,2.5,2.5,11.3,15.3,0x474446)}
        block(0,-9.6,2.93,2.93,15.35,15.44,0x242529)
        block(0,-9.6,2.74,2.74,12.76,12.85,0x292a30)
        for x in [-1.21,1.21] {for z in [-10.81,-8.39] {block(x,z,0.17,0.17,11.32,15.4,0x242429)}}
        for h in [12.83,15.18] {block(0,-9.6,2.85,2.85,h,h+0.16,0x675e51)}
        for i in 0..<4 {
            let angle=Double(i)*Double.pi/2
            let normal=across*cos(angle)+along*sin(angle), tangent=P(-normal.y,normal.x)
            let base=turret+normal*1.26
            let f=Front(m,base,-tangent)
            let dialStart=m.vert.count
            hallClockTrim(f)
            for q in [-0.9,-0.3,0.3,0.9] {
                f.panel(q,0.025,0.49,11.97,12.31,0xbcb9ad)
                f.panel(q,0.025,0.49,12.31,12.75,0x1e2025)
                for k in 0..<2 {
                    let y=12.36+Double(k)*0.195
                    f.box(q,0.048,0.44,0.074,y,y+0.035,0x77716b)
                }
            }
            // Taper the hands towards their tips, with a counterweight
            // under the minute pinion. The four faces show the same time.
            f.m.quad(f.pos(-0.035,0.035,13.97),f.pos(0.035,0.035,13.97),
                     f.pos(0.014,0.035,15.005),f.pos(-0.014,0.035,15.005),0x151819)
            f.circle(0,0.041,13.965,0.047,0x151819)
            f.m.quad(f.pos(0.044,0.045,14.076),f.pos(0.044,0.045,14.164),
                     f.pos(-0.48,0.045,14.144),f.pos(-0.48,0.045,14.096),0x151819)
            f.m.tri(f.pos(-0.46,0.045,14.063),f.pos(-0.46,0.045,14.177),f.pos(-0.61,0.045,14.12),0x151819)
            f.circle(0,0.055,14.12,0.088,0x24201b)
            f.circle(0,0.061,14.12,0.038,0xc0a363)
            hallDetails.append(CornerPart(m,dialStart,.metal))
            // Flared lead apron, tapered square lantern and rolled seams.
            let profile=[(1.62,15.4),(1.02,15.66),(0.77,15.99),(0.60,16.30),
                         (0.50,16.45),(0.345,18.27),(0.21,20.05)]
            func corner(_ j:Int,_ side:Double)->V {
                let (r,y)=profile[j]
                return v(turret+(normal+tangent*side)*r,y)
            }
            for j in 1..<profile.count {
                let a=corner(j-1,1), b=corner(j-1,-1), c=corner(j,-1), d=corner(j,1)
                structure {m.quad(a,b,c,d,j<5 ? slate:0x77777b)}
                f.rod(a,d,0.029,0x444349)
                if j>=4 {f.rod(c,d,0.021,0x504f50)}
            }
        }
        structure {block(0,-9.6,0.55,0.55,20.02,20.13,0x38373b)}
        let vaneStart=m.vert.count
        hallVane(Front(m,turret,P(0,1)))
        hallDetails.append(CornerPart(m,vaneStart,.metal))
    }
}

extension World {
    // Tom Bastin's west view shows the N/S bar broadside and the E/W bar
    // nearly end-on. Use map north independently of the hall footprint.
    private func hallVane(_ f:Front) {
        let iron=0x262831
        func post(_ y:Double,_ top:Double,_ r:Double) {
            f.rod(f.pos(0,0,y),f.pos(0,0,top),r,iron,12)
        }
        post(20.1,20.63,0.135)
        post(20.92,23.60,0.035)
        // Turned base, egg finial and pin head.
        let profile=[(20.12,0.27),(20.22,0.22),(20.34,0.16),(20.44,0.15),
                     (20.52,0.19),(20.68,0.226),(20.82,0.226),(20.98,0.174),
                     (21.07,0.088),(21.09,0.03)]
        for j in 1..<profile.count {
            func point(_ i:Int,_ k:Int)->V {
                let (h,r)=profile[i], a=Double(k)*Double.pi/8
                return f.pos(r*cos(a),r*sin(a),h)
            }
            for k in 0..<16 {
                f.m.quad(point(j-1,k),point(j-1,k+1),point(j,k+1),point(j,k),0x595557)
            }
        }
        post(23.52,23.65,0.075)
        post(22.18,22.33,0.077)
        for bar in [f,Front(f.m,f.origin,P(1,0))] {
            bar.rod(bar.pos(-0.88,0,22.26),bar.pos(0.88,0,22.26),0.025,iron)
            for k in [-1.0,1.0] {
                func trace(_ path:[P],_ radius:Double) {
                    for (a,b) in zip(path,path.dropFirst()) {
                        bar.rod(bar.pos(k*a.x,0,a.y),bar.pos(k*b.x,0,b.y),radius,iron,5)
                    }
                }
                trace([P(0,22.10),P(0.09,21.87),P(0.28,21.66),P(0.34,21.54),
                       P(0.30,21.42),P(0.20,21.39),P(0.12,21.45),P(0.14,21.53),
                       P(0.20,21.54)],0.022)
                trace([P(0,21.10),P(0.12,21.55),P(0.09,21.88),P(0.16,22.01),
                       P(0.23,21.99),P(0.22,21.91),P(0.17,21.90)],0.019)
            }
        }
        // Open iron letters, with thickness so they read from either side.
        func letter(_ bar:Front,_ x:Double,_ points:[P]) {
            for (a,b) in zip(points,points.dropFirst()) {
                bar.rod(bar.pos(x+a.x,0,22.26+a.y),bar.pos(x+b.x,0,22.26+b.y),0.023,iron,6)
            }
        }
        let e=Front(f.m,f.origin,P(1,0))
        letter(f,-0.89,[P(-0.07,-0.11),P(-0.07,0.11),P(0.07,-0.11),P(0.07,0.11)])
        letter(f,0.89,[P(0.07,0.10),P(-0.06,0.10),P(-0.08,0.03),P(0.07,-0.03),P(0.06,-0.10),P(-0.08,-0.10)])
        letter(e,0.89,[P(0.07,0.10),P(-0.07,0.10),P(-0.07,-0.10),P(0.07,-0.10)])
        letter(e,0.89,[P(-0.07,0),P(0.05,0)])
        letter(e,-0.89,[P(-0.12,0.11),P(-0.06,-0.11),P(0,0.04),P(0.06,-0.11),P(0.12,0.11)])
        // Fixed pennant with a forked tail. Its hidden profile is inferred.
        let blade=Front(f.m,f.origin,normalize(P(-0.88,0.47)))
        func p(_ x:Double,_ y:Double)->V {blade.pos(x,0,y)}
        blade.rod(p(-0.74,22.94),p(0.77,22.94),0.032,iron)
        f.m.quad(p(-0.57,22.77),p(-0.57,23.11),p(0.12,23.17),p(0.12,22.71),iron)
        f.m.tri(p(-0.57,22.94),p(-0.81,23.17),p(-0.16,23.14),iron)
        f.m.tri(p(-0.57,22.94),p(-0.81,22.71),p(-0.16,22.74),iron)
        f.m.tri(p(0.53,22.81),p(0.53,23.07),p(0.81,22.94),iron)
        let curl=[p(0.06,22.96),p(0.13,23.19),p(0.24,23.27),
                  p(0.34,23.24),p(0.36,23.15),p(0.30,23.11),p(0.25,23.16)]
        for (a,b) in zip(curl,curl.dropFirst()) {blade.rod(a,b,0.023,iron,5)}
    }

    private func hallClockTrim(_ f:Front) {
        let iron=0x20232b, trim=0x494647
        f.panel(0,-0.006,2.29,12.97,15.19,0xd3cfc2)
        // Eight braces run out from each bezel into the pale case.
        for j in 0..<8 {
            let a=Double(j)*Double.pi/4
            let d=v(f.u*cos(a),-sin(a))*0.065
            let r=v(f.u*sin(a),cos(a))
            let p=f.pos(0,0.001,14.12)+r*0.99
            let q=f.pos(0,0.001,14.12)+r*(j%2==0 ? 1.14:1.52)
            f.m.quad(p-d,p+d,q+d,q-d,iron)
        }
        f.circle(0,0.007,14.12,1.035,iron)
        f.circle(0,0.012,14.12,0.928,0xf0eee4)
        func rim(_ j:Int,_ r:Double,_ z:Double)->V {
            let a=Double(j)*Double.pi/60
            return f.pos(sin(a)*r,z,14.12+cos(a)*r)
        }
        for j in 0..<120 {
            func band(_ r:Double,_ z:Double,_ inner:Double,_ front:Double,_ tint:Int) {
                f.m.quad(rim(j,r,z),rim(j+1,r,z),rim(j+1,inner,front),rim(j,inner,front),tint)
            }
            band(1.049,0.002,1.019,0.062,trim)
            band(1.019,0.062,0.954,0.062,iron)
            band(0.954,0.062,0.914,0.012,trim)
            band(0.853,0.019,0.804,0.019,iron)
            band(0.571,0.019,0.514,0.019,iron)
            if j%2==0 {
                let a=Double(j)*Double.pi/60
                let d=v(f.u*cos(a),-sin(a))*(j%10==0 ? 0.023:0.012)
                let p=rim(j,0.845,0.023), q=rim(j,0.921,0.023)
                f.m.quad(p-d,p+d,q+d,q-d,iron)
            }
            if j%10==0 {
                // Twelve broad hour bars with shoulders at the inner ring.
                f.m.quad(rim(j-2,0.55,0.021),rim(j+2,0.55,0.021),
                         rim(j+1,0.65,0.021),rim(j-1,0.65,0.021),iron)
                f.m.quad(rim(j-1,0.65,0.021),rim(j+1,0.65,0.021),
                         rim(j+1,0.815,0.021),rim(j-1,0.815,0.021),iron)
            }
        }
        for s in [-1.0,1.0] {
            f.box(s*1.155,0.048,0.092,0.112,12.99,15.19,iron)
        }
        // Shadow line and individual brackets beneath the flared roof.
        f.box(0,0.134,2.81,0.26,15.26,15.35,iron)
        for j in -6...6 {
            f.box(Double(j)*0.207,0.113,0.083,0.224,15.14,15.27,0x423e39)
        }
        f.box(0,0.039,2.61,0.136,11.86,11.97,iron)
        for j in -2...2 {
            let x=0.595*Double(j)
            f.box(x,0.045,0.113,0.112,11.93,12.79,0x464344)
            f.box(x,0.06,0.155,0.146,12.68,12.77,0x81796a)
        }
    }

    // The stone sweeps up into the square stack. Use a continuous profile
    // for the skyline and the shot mesh instead of stepped courses.
    private func hallStack(_ f:Front) {
        let red=0x9b4832
        f.box(0,-0.33,2.67,0.68,8.39,9.34,red)
        f.box(0,-0.37,0.76,0.81,9.31,Hall.stackTop-0.16,red)
        f.box(0,-0.37,0.89,0.92,Hall.stackTop-0.18,Hall.stackTop-0.06,0x704638)
        f.box(0,-0.37,0.94,0.97,Hall.stackTop-0.06,Hall.stackTop,0x655b4e)
        for k in [-1.0,1.0] {
            for j in 0..<12 {
                func p(_ i:Int,_ depth:Double,_ lift:Double=0)->V {
                    let t=Double(i)*Double.pi/24
                    return f.pos(k*(1.335-0.965*sin(t)),depth,9.33+1.05*(1-cos(t))+lift)
                }
                for z in [0.01,-0.67] {
                    let a=p(j,z), b=p(j+1,z)
                    f.m.quad(a,b,V(b.x,9.32,b.z),V(a.x,9.32,a.z),red)
                }
                let tint=[0x887d66,0x817863,0x786f5b][j/4]
                for z in [0.066,-0.72] {
                    f.m.quad(p(j,z),p(j+1,z),p(j+1,z,0.115),p(j,z,0.115),tint)
                }
                f.m.quad(p(j,0.066,0.115),p(j+1,0.066,0.115),
                         p(j+1,-0.72,0.115),p(j,-0.72,0.115),tint)
            }
        }
    }

    private func hallStackTrim(_ f:Front) {
        for k in [-1.0,1.0] {
            f.box(k*1.30,-0.33,0.24,0.83,9.26,9.38,0x837961)
            f.box(k*0.43,-0.33,0.17,0.84,10.30,10.48,0x8c8066)
            f.box(k*0.38,0.051,0.068,0.072,10.46,Hall.stackTop-0.18,0x793d2b)
        }
        f.circle(0,0.050,Hall.vent,0.331,0x7d5037)
        f.circle(0,0.057,Hall.vent,0.303,0xc0ad8e)
        f.circle(0,0.063,Hall.vent,0.227,0x222326)
        for i in -2...2 {
            let x=0.066*Double(i), h=sqrt(0.047-x*x)
            f.panel(x,0.069,0.015,Hall.vent-h,Hall.vent+h,0x52493e)
        }
        // Lead soakers cover the junction behind each curved shoulder.
        for k in [-1.0,1.0] {
            func flashing(_ t:Double,_ z:Double)->V {
                f.pos(k*1.42*t,z,10.39-1.55*t)
            }
            f.m.quad(flashing(0,-0.76),flashing(1,-0.76),flashing(1,-0.93),flashing(0,-0.93),0x6a6b6d)
        }
        f.rod(f.pos(0,-0.72,10.36),f.pos(0,-2.36,10.36),0.073,0x656467)
    }

    private func hallDormer(_ f:Front) {
        let buff=0xc6b495, ivory=0xe0d5be, lead=0x605e5c
        // Three recessed sashes with a common lintel, projecting sill and
        // stone corbels. The proportions are estimated from street views.
        f.panel(0,0.129,2.67,8.49,9.89,0x463d36)
        for i in -1...1 {
            let x=Double(i)*0.811
            f.panel(x,0.147,0.69,8.61,9.75,0x374658)
            f.panel(x,0.151,0.61,9.22,9.68,0x526275)
            for s in [-1.0,1.0] {f.box(x+s*0.321,0.17,0.046,0.06,8.57,9.76,ivory)}
            f.panel(x,0.184,0.024,8.62,9.73,ivory)
            for y in [8.86,9.17,9.45,9.71] {
                f.box(x,0.184,0.64,0.041,y,y+(y==9.17 ? 0.054:0.025),ivory)
            }
        }
        for i in [-1.5,-0.5,0.5,1.5] {
            f.box(i*0.811,0.18,0.144,0.16,8.51,9.84,buff)
            f.box(i*0.811,0.196,0.186,0.17,9.69,9.79,0xb39f81)
        }
        f.box(0,0.183,2.69,0.21,9.76,9.91,buff)
        f.box(0,0.183,2.81,0.25,9.89,9.96,0x826d54)
        f.box(0,0.202,2.79,0.29,8.50,8.63,buff)
        f.box(0,0.207,2.87,0.31,8.47,8.52,0x6a5948)
        for x in [-1.19,0.0,1.19] {
            f.box(x,0.221,0.205,0.27,8.25,8.48,buff)
            f.box(x,0.175,0.135,0.2,8.13,8.29,0xa18a6b)
        }
        for k in [-1.0,1.0] {
            func slope(_ t:Double,_ z:Double,_ h:Double)->V {
                f.pos(k*1.78*t,z,11.45-1.49*t+h)
            }
            // Stagger the short slate courses and darken the exposed lips.
            let tones=[0x686967,0x57595b,0x626264,0x52545a,0x747270,0x5d5c59,0x696767]
            for j in 0..<10 {
                let t=Double(j)*0.1
                for i in 0..<13 {
                    let z=0.25-Double(i)*0.31+Double(j%2)*0.155
                    let a=min(z,0.25), b=max(z-0.303,-3.65)
                    if a<=b {continue}
                    let ink=tones[(i*3+j*5+i*j)%tones.count]
                    f.m.quad(slope(t,a,0.009),slope(t,b,0.009),
                             slope(t+0.098,b,0.032),slope(t+0.098,a,0.032),ink)
                }
            }
            f.m.quad(slope(0,0.28,-0.12),slope(1,0.28,-0.12),
                     slope(1,0.28,0.052),slope(0,0.28,0.052),0x897c67)
            f.rod(slope(0,0.274,0.052),slope(1,0.274,0.052),0.041,lead)
            let x=k*1.64
            f.box(x,0.166,0.251,0.28,9.84,10.08,0x887a61)
            f.box(x,0.166,0.295,0.32,10.06,10.13,buff)
            f.rod(f.pos(x,0.166,10.12),f.pos(x,0.166,10.24),0.058,0x83735b)
            for j in 0..<8 {
                func ball(_ i:Int,_ a:Int)->V {
                    let lat=Double(i-4)*Double.pi/8, lon=Double(a)*Double.pi/6
                    let r=0.132*cos(lat)
                    return f.pos(x+r*cos(lon),0.166+r*sin(lon),10.32+0.132*sin(lat))
                }
                for a in 0..<12 {
                    f.m.quad(ball(j,a),ball(j,a+1),ball(j+1,a+1),ball(j+1,a),0x827960)
                }
            }
        }
        f.rod(f.pos(0,0.31,11.48),f.pos(0,-3.65,11.48),0.071,lead,12)
    }

    // Market side, based on the council survey cover and photograph 17.
    // The kiosk clears the left pedestal by a few centimetres.
    private func marketGable(_ f:Front) {
        let red=0x9b4832, buff=0xccb698, cream=0xe6d7bf, iron=0x26272b
        let shade=0x73432e, drip=0x857663, bronze=0x967349
        let pos=f.pos
        // Build projecting elliptical rings, with radial mortar joints.
        func ring(_ x:Double,_ h:Double,_ w:Double,_ rise:Double,_ thick:Double,
                  _ z:Double,_ tint:Int,_ stones:Int=0) {
            let count=stones==0 ? 32:stones
            for i in 0..<count {
                let t=Double(i)*Double.pi/Double(count)
                let end=Double(i+1)*Double.pi/Double(count)-(stones==0 ? 0:0.008)
                func p(_ a:Double,_ d:Double,_ depth:Double)->V {
                    pos(x+(w+d)*cos(a),depth,h+(rise+d)*sin(a))
                }
                let accent=stones>0 && abs(i-count/2)%6==0
                let face=accent ? z+0.026:z
                let a=p(t,0,face), b=p(end,0,face), c=p(end,thick,face), d=p(t,thick,face)
                let ink=accent ? cream:tint
                f.m.quad(a,b,c,d,ink)
                f.m.quad(a,p(t,0,0.01),p(end,0,0.01),b,accent ? buff:ink)
                f.m.quad(c,p(end,thick,0.01),p(t,thick,0.01),d,ink)
                if accent {
                    f.m.quad(a,d,p(t,thick,z),p(t,0,z),buff)
                    f.m.quad(b,c,p(end,thick,z),p(end,0,z),buff)
                }
            }
        }
        // Keep the principal stonework in the shot mesh, excluding the
        // small ornamental leaves, light brackets and lettering.
        func solid(_ draw:()->Void) {
            let start=f.m.vert.count
            draw()
            for i in stride(from:start,to:f.m.vert.count,by:3) {
                hallShell.append((V(f.m.vert[i].pos),V(f.m.vert[i+1].pos),V(f.m.vert[i+2].pos)))
            }
        }
        func rosette(_ x:Double,_ z:Double,_ y:Double,_ r:Double) {
            for j in 0..<8 {
                let a=Double(j)*Double.pi/4
                func leaf(_ t:Double,_ k:Double,_ d:Double)->V {
                    pos(x+cos(t)*k*r,z+r*d,y+sin(t)*k*r)
                }
                let mid=leaf(a,0.56,0.41), tip=leaf(a,1,0.13)
                for s in [-0.36,0.36] {
                    let edge=leaf(a+s,0.61,0)
                    f.m.tri(mid,edge,tip,s<0 ? cream:buff)
                    f.m.tri(mid,edge,leaf(a,0,0.24),s<0 ? buff:drip)
                }
            }
            f.rod(pos(x,z,y),pos(x,z+r*0.49,y),r*0.21,cream)
        }
        for sign in [-1.0,1.0] {
            let x=sign*3.16, k=1.56*sign
            for (bottom,spring) in [(1.13,2.38),(4.96,6.12)] {
                hallWindow(f,x,bottom,spring,0.20,1.01,false,true)
                // Straight lintel under the segmental brick arch.
                f.box(x,0.067,2.231,0.188,spring-0.034,spring+0.094,buff)
                ring(x,spring,1.111,0.108,0.126,0.181,0x96432f,22)
                ring(x,spring,1.237,0.234,0.064,0.204,buff)
                f.box(x,0.178,0.217,0.11,spring+0.106,spring+0.312,buff)
            }
            f.box(x,-0.043,3.37,0.224,0.79,0.87,shade)
            f.box(x,0.04,3.37,0.362,3.83,3.93,shade)
            f.box(x,0.054,3.37,0.399,3.93,4.01,drip)
            f.box(x,0.018,3.37,0.315,Hall.eave-0.44,Hall.eave-0.34,shade)
            for i in 0..<15 {f.box(x+Double(i-7)*0.216,0.11,0.105,0.12,Hall.eave-0.35,Hall.eave-0.15,buff)}
            f.box(k,0.075,0.45,0.42,4.28,8.68,red)
            for y in [4.57,5.51,6.36,7.24,8.04] {
                f.box(k,0.116,0.48,0.425,y,y+0.094,buff)
                f.box(k,0.153,0.525,0.391,y+0.087,y+0.119,cream)
            }
            f.box(k,0.16,0.55,0.43,8.23,8.54,buff)
            rosette(k,0.376,8.385,0.13)
            f.box(k,0.16,0.64,0.51,8.54,8.65,drip)
            f.box(k,0.16,0.59,0.48,8.65,8.73,buff)
            for j in 0..<4 {
                func corner(_ i:Int,_ r:Double,_ h:Double)->V {
                    let a=Double(i)*Double.pi/2+Double.pi/4
                    return pos(k+r*cos(a),0.19+r*sin(a),h)
                }
                f.m.quad(corner(j,0.267,8.73),corner(j+1,0.267,8.73),
                         corner(j+1,0.088,10.02),corner(j,0.088,10.02),cream)
            }
            f.box(k,0.19,0.169,0.169,9.98,10.06,buff)
            // Bullnose plinth, round shaft and leaf capital.
            solid {
                f.box(k,0.108,0.442,0.458,-0.26,1.08,red)
                f.box(k,0.121,0.462,0.451,0.36,0.437,0x99624a)
                f.box(k,0.12,0.473,0.47,1.03,1.19,drip)
                f.rod(pos(k,0.226,1.17),pos(k,0.226,3.28),0.145,cream,16)
                f.box(k,0.198,0.39,0.426,3.33,3.68,buff)
            }
            barrier(f.point(k,0.127),f.point(k,0.16),0.259)
            for (h,r) in [(1.165,0.203),(1.205,0.176),(3.225,0.172),(3.265,0.192),(3.307,0.211)] {
                f.rod(pos(k,0.226,h),pos(k,0.226,h+0.042),r,h==1.165 ? drip:buff,16)
            }
            rosette(k,0.412,3.51,0.162)
            for dx in [-0.137,0.0,0.137] {rosette(k+dx,0.414,3.356,0.058)}
            f.box(k,0.233,0.48,0.534,3.67,3.77,drip)
            f.box(k,0.245,0.546,0.592,3.77,3.836,buff)
            f.box(k,0.237,0.39,0.561,3.836,4.652,cream)
            f.box(k,0.251,0.491,0.595,4.63,4.707,drip)
            // Split scrolls rise above the sill, with a floodlight on a short arm.
            for s in [-1.0,1.0] {
                func scroll(_ i:Int)->V {
                    let a=Double(i)*Double.pi/14
                    return pos(x+s*(0.206-0.206*cos(a)),0.395,4.69+0.218*sin(a))
                }
                for i in 0..<14 {f.rod(scroll(i),scroll(i+1),0.016,iron,5)}
            }
            f.rod(pos(x,0.39,3.87),pos(x,0.39,4.75),0.032,iron)
            for h in [4.04,4.58] {
                f.box(x,0.163,0.196,0.101,h-0.064,h+0.056,iron)
                f.rod(pos(x,0.17,h),pos(x,0.445,h),0.041,iron)
            }
            f.rod(pos(x,0.389,4.1),pos(x-0.299,0.409,4.14),0.023,iron)
            f.box(x-0.34,0.41,0.207,0.143,4.098,4.241,iron)
            f.panel(x-0.34,0.483,0.175,4.125,4.217,0xd4d8d6)
            hallFlowers(f,x,reach:0.412,depth:0.395,top:4.69,rim:3.88,seed:sign<0 ? 174:907)
            let a=sign*1.081
            f.box(a,0.023,0.484,0.263,1.68,2.532,buff)
            f.box(a,0.121,0.412,0.128,1.819,2.454,cream)
            f.panel(a,0.187,0.327,1.862,2.411,0x263344)
            f.panel(a,0.191,0.023,1.862,2.411,cream)
            for y in [2.043,2.226] {f.panel(a,0.193,0.33,y,y+0.022,cream)}
            f.box(a,0.09,0.505,0.259,1.781,1.829,cream)
            for dx in [-0.136,0.0,0.136] {rosette(a+dx,0.155,1.714,0.061)}
            f.box(a,0.04,0.401,0.212,0.925,1.642,iron)
            f.panel(a,0.149,0.363,0.948,1.614,sign<0 ? 0xe6ecef:bronze)
            if sign>0 {
                for (i,word) in ["TOWN","HALL","THAME","TOWN","COUNCIL"].enumerated() {
                    f.sign(word,0.309,i<2 ? 0.102:0.069,0.16,1.518-Double(i)*0.119,0x302319,a)
                }
                for dx in [-0.152,0.152] {for y in [0.978,1.588] {f.circle(a+dx,0.154,y,0.012,cream)}}
            } else {
                for j in 0..<13 {
                    let y=1.014+Double(j)*0.042
                    f.panel(a,0.154,j%4==0 ? 0.194:0.277,y,y+0.012,j%4==0 ? 0x315879:0x8292a3)
                }
            }
        }
        hallWindow(f,0,4.79,6.01,0.12,1.04,true,true)
        hallWindow(f,0,7.51,8.48,0.63,1.04,true,true)
        f.box(0,0.082,2.42,0.351,6.16,7.45,buff)
        for i in [-0.784,0.0,0.784] {
            f.panel(i,0.262,0.699,6.276,7.361,0x998365)
            f.panel(i,0.269,0.628,6.315,7.299,0xd7c3a7)
        }
        f.box(0,0.17,2.49,0.36,7.421,7.52,cream)
        solid {f.box(0,0.17,3.24,0.56,3.61,4.63,buff)}
        f.box(0,0.23,3.34,0.526,3.712,3.803,drip)
        f.box(0,0.242,3.49,0.56,4.581,4.695,cream)
        f.panel(0,0.453,2.76,3.854,4.541,0x937963)
        f.panel(0,0.465,2.68,3.903,4.488,0xd8c8ac)
        f.sign("THAME TOWN HALL",2.4,0.201,0.472,4.19,0x655643)
        // Removable inclined flagstaffs in the summer frontage view.
        // Leave the sockets occupied but the poles undressed.
        for side in [-1.0,1.0] {
            let start=f.m.vert.count, x=1.56*side
            let foot=pos(x,0.39,4.68), tip=pos(x,2.77,5.73)
            let axis=normalize(tip-foot)
            f.box(x,0.41,0.19,0.20,4.68,4.76,iron)
            f.rod(foot,foot+axis*0.31,0.061,iron,10)
            f.rod(foot+axis*0.29,tip,0.032,iron,10)
            f.rod(tip-axis*0.073,tip,0.042,0x897e68,10)
            f.rod(tip,tip+axis*0.056,0.051,0xe3dcc4,10)
            hallDetails.append(CornerPart(f.m,start,.metal))
        }
        let light=f.m.vert.count
        f.box(3.16,0.114,0.23,0.24,7.66,7.81,iron)
        f.box(3.16,0.25,0.664,0.196,7.64,7.865,0x333333)
        f.panel(3.16,0.35,0.576,7.705,7.837,0x9ca5a1)
        f.box(3.16,0.281,0.693,0.252,7.85,7.882,0x504f4a)
        hallDetails.append(CornerPart(f.m,light,.metal))
        // Recessed fan head, stepped archivolt and radial brick relieving arch.
        ring(0,2.37,0.745,0.124,0.078,0.194,cream)
        ring(0,2.37,0.823,0.202,0.051,0.139,drip)
        ring(0,2.37,0.874,0.253,0.071,0.196,buff)
        ring(0,2.37,0.945,0.324,0.135,0.108,0xab5537,36)
        ring(0,2.42,1.243,0.441,0.167,0.144,0x98422b,37)
        ring(0,2.42,1.41,0.608,0.072,0.205,buff)
        f.panel(0,0.011,1.506,0,2.381,0x13181d)
        // The entire doorway is within one 20 m contact cell.
        let key=PKey(floor(f.origin/20))
        func surface(_ x:Double,_ z:Double,_ half:Double,_ y:Double,_ h:Double,_ kind:SurfaceKind) {
            let a=pos(x-half,z,y+f.m.offset), b=pos(x+half,z,y+f.m.offset)
            let up=V(0,h-y,0)
            parkShell[key,default:[]].append(contentsOf:[(a,b,b+up,kind),(a,b+up,a+up,kind)])
        }
        surface(0,0.045,0.741,0.159,2.37,.wood)
        for side in [-1.0,1.0] {
            surface(side*1.081,0.187,0.164,1.862,2.411,.glass)
            surface(side*1.081,0.149,0.2,0.925,1.642,side>0 ? .metal:.glass)
        }
        for i in 0..<24 {
            func head(_ j:Int)->V {
                let a=Double(j)*Double.pi/24
                return pos(0.75*cos(a),0.017,2.37+0.129*sin(a))
            }
            f.m.tri(pos(0,0.017,2.37),head(i),head(i+1),0x1a2535)
        }
        for side in [-1.0,1.0] {
            solid {f.box(side*0.787,0.028,0.086,0.332,1.045,2.37,cream)}
            f.box(side*0.787,0.015,0.086,0.305,-0.15,1.045,red)
            f.panel(side*0.361,0.028,0.701,0.145,2.351,0x253851)
            for j in 0..<3 {
                let y=0.231+Double(j)*0.699
                for s in [-1.0,1.0] {
                    let x=side*0.361+s*0.149
                    f.panel(x,0.033,0.26,y,y+0.588,0x111e32)
                    f.panel(x,0.045,0.211,y+0.021,y+0.557,0x263958)
                }
            }
            f.rod(pos(side*0.077,0.085,1.03),pos(side*0.077,0.085,1.29),0.018,0xc3a470)
            for y in [1.046,1.274] {f.rod(pos(side*0.077,0.04,y),pos(side*0.077,0.088,y),0.021,bronze)}
        }
        f.box(0,0.126,1.55,0.51,-0.25,0.215,0x84786c)
        barrier(f.point(-1.57,0),f.point(1.57,0),0.168)
    }

}

extension World {
    func hallWindow(_ f:Front,_ x:Double,_ bottom:Double,_ spring:Double,_ rise:Double,_ radius:Double,_ trim:Bool,_ market:Bool=false) {
        let buff=0xccb698, cream=0xe6d7bf, shade=0x73432e, glass=0x465465
        let frame=trim ? buff:cream
        f.panel(x,0.041,2*radius+0.18,bottom-0.1,spring,shade)
        f.panel(x,0.058,2*radius,bottom,spring,glass)
        let curved = !market || trim
        if curved {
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
        }
        let crown=curved ? rise:0
        for sign in [-1.0,1.0] {
            f.box(x+sign*(radius+0.056),0.098,0.12,0.17,bottom-0.09,spring,frame)
            f.box(x+sign*radius/3,0.113,0.10,0.155,bottom,spring+crown*0.945,frame)
            f.panel(x+sign*radius*2/3,0.112,0.025,bottom,spring+crown*0.755,cream)
        }
        f.panel(x,0.112,0.025,bottom,spring+crown,cream)
        let mid=(bottom+spring)*0.5
        for y in market ? [mid,(mid+spring)/2,spring]:[(bottom+mid)/2,mid,(mid+spring)/2,spring] {
            f.panel(x,0.118,2*radius,y-0.016,y+0.016,cream)
        }
        f.box(x,0.12,2*radius,0.092,mid-0.034,mid+0.034,frame)
        f.box(x,0.14,radius*2+0.43,0.32,bottom-0.132,bottom+0.016,buff)
    }

    // Council condition survey, photographs 15–16. Group the two storeys
    // around one outward capture per bay, with separate physical surfaces.
    private func hallSash(_ f:Front,_ probe:Int,_ upper:Bool) {
        let r=upper ? 1.13:1.16, low=upper ? 5.08:1.07
        let spring=upper ? 6.96:2.95, rise=upper ? 0.63:0.35
        let rail=upper ? 6.47:2.20
        let sash=0xe6e5de, stone=0xc8b69d, glass=0x465465, m=f.m
        var start=m.vert.count
        func collect(_ kind:SurfaceKind) {
            hallDetails.append(CornerPart(m,start,kind))
            start=m.vert.count
        }
        func arch(_ a:Double,_ d:Double,_ z:Double)->V {
            f.pos((r+d)*cos(a),z,spring+(rise+d)*sin(a))
        }
        f.panel(0,0.043,2*r,low,spring,glass)
        for i in 0..<32 {
            let a=Double(i)*Double.pi/32, b=Double(i+1)*Double.pi/32
            m.tri(f.pos(0,0.043,spring),arch(b,0,0.043),arch(a,0,0.043),glass)
        }
        collect(.glass)
        windows.add(residential.probes[probe],probe,f,0,2*r,low,spring+rise,23,
                    inset:0.045,display:.hall,archRise:rise)

        // The narrow white rails sit behind chamfered sandstone mullions.
        let pitch=2*r/3
        for i in -1...1 {
            let x=Double(i)*pitch
            let head=spring+rise*sqrt(1-(x/r)*(x/r))
            f.box(x,0.061,0.024,0.029,low,head,sash)
            for s in [-1.0,1.0] {
                let t=x+s*(pitch/2-(Double(i)*s>0 ? 0.02:0.069))
                f.box(t,0.06,0.038,0.034,low,spring+rise*sqrt(1-(t/r)*(t/r)),sash)
            }
        }
        f.box(0,0.071,2*r,0.041,low,low+0.052,sash)
        f.box(0,0.073,2*r,0.045,rail-0.034,rail+0.034,sash)
        if !upper {
            for y in [low+(rail-low)/3,low+2*(rail-low)/3,(rail+spring)/2,spring] {
                f.box(0,0.059,2*r,0.024,y-0.012,y+0.012,sash)
            }
        } else {
            // The two fine rails are visible below the broad meeting rail
            // in the unobstructed southeast bay of the Komoot view.
            for y in [5.43,5.92] {
                f.box(0,0.061,2*r,0.024,y-0.011,y+0.011,sash)
            }
            for i in [-5,-3,-1,1,3,5] {
                let x=Double(i)*r/6
                f.box(x,0.061,0.018,0.02,rail,spring+rise*sqrt(1-(x/r)*(x/r)),sash)
            }
        }
        f.arch(0,0.077,spring,r-0.041,rise-0.041,0.046,sash)
        collect(.wood)
        for s in [-1.0,1.0] {
            f.box(s*(r+0.057),0.087,0.12,0.174,low-0.04,spring,stone)
            let x=s*r/3, h=spring+rise*sqrt(8.0/9)
            f.box(x,0.083,0.107,0.127,low,h,stone)
            f.box(x,0.146,0.084,0.037,low,h,0xd7c8b1)
            f.box(s*(r+0.168),0.082,0.29,0.172,spring-0.068,spring+0.067,stone)
        }
        // Recessed brick voussoirs, lime joints, projecting key and drip.
        f.arch(0,0.157,spring,r,rise,0.079,stone)
        f.arch(0,0.121,spring,r+0.079,rise+0.079,0.207,0xbaa48a)
        f.arch(0,0.143,spring,r+0.264,rise+0.264,0.04,stone)
        for i in 0..<43 {
            let a=(Double(i)+0.047)*Double.pi/43, b=(Double(i)+0.953)*Double.pi/43
            let face=[0x94452f,0x9b4832,0xa54e37,0x91452f][i%4]
            m.quad(arch(a,0.079,0.124),arch(b,0.079,0.124),
                   arch(b,0.265,0.124),arch(a,0.265,0.124),face)
        }
        for i in 0..<32 {
            let a=Double(i)*Double.pi/32, b=Double(i+1)*Double.pi/32
            m.quad(arch(a,0,0.037),arch(b,0,0.037),arch(b,0,0.157),arch(a,0,0.157),stone)
        }
        f.box(0,0.11,0.151,0.158,spring+rise+0.057,spring+rise+0.322,stone)
        f.box(0,0.12,2*r+0.39,0.283,low-0.122,low-0.036,0xaa9881)
        f.box(0,0.119,2*r+0.42,0.304,low-0.059,low+0.007,stone)
        collect(.stone)
    }

    func hallSide(_ f:Front) {
        let buff=0xccb698, red=0x9b4832
        let street=dot(f.u,Hall.along)>0 ? "cornmarket":"buttermarket"
        for i in -2...2 {
            let bay=Front(f.m,f.point(Double(i)*3.91,0),f.u)
            let probe=residential.register(bay,4.12,"hall/\(street)/\(i+2)")
            hallSash(bay,probe,false)
            hallSash(bay,probe,true)
        }
        for i in 1...4 {
            let x=(Double(i)-2.5)*3.91
            let start=f.m.vert.count
            f.box(x,0.103,0.65,0.26,-0.05,4.89,red)
            f.box(x,0.139,0.776,0.321,-0.075,0.496,0x964633)
            f.box(x,0.134,0.716,0.285,0.496,0.58,0x9e503d)
            f.box(x,0.14,0.735,0.331,3.8,3.95,buff)
            f.box(x,0.151,0.837,0.348,3.935,4.003,0xa79276)
            f.box(x,0.129,0.711,0.321,4.79,4.92,buff)
            f.box(x,0.145,0.826,0.361,4.906,4.988,0xa79276)
            hallDetails.append(CornerPart(f.m,start,.stone))
            if i==1 || i==4 {
                hallLamp(f,x,4.29)
                if street=="cornmarket" {
                    hallFlowers(f,x,reach:0.46,depth:0.467,top:4.91,rim:3.61,seed:i==1 ? 631:327)
                }
            }
        }
        f.box(0,0.088,19.65,0.18,4.93,5.04,buff)
        // The string course stops at each reveal.
        for i in -2...2 {
            for s in [-1.0,1.0] {
                f.box(Double(i)*3.91+s*1.55,0.062,0.81,0.123,6.96,7.03,buff)
            }
        }
        let dormer=dot(Hall.point(0,Hall.dormerZ)-f.origin,f.u)
        let h=Hall.eave
        for (a,b) in [(-9.985,dormer-Hall.dormerHalf),(dormer+Hall.dormerHalf,9.985)] {
            let x=(a+b)*0.5
            f.box(x,0.064,b-a,0.162,h-0.15,h,buff)
            // Half-round gutter just below the slate. Return the lip
            // against each stop end, clear of the dormer and stack vents.
            func trough(_ x:Double,_ j:Int,_ r:Double)->V {
                let t=Double(j)*Double.pi/8
                return f.pos(x,0.254+r*cos(t),h-0.024-r*sin(t))
            }
            for j in 0..<8 {
                f.m.quad(trough(a,j,0.084),trough(b,j,0.084),
                         trough(b,j+1,0.084),trough(a,j+1,0.084),0x353330)
                for end in [a,b] {
                    f.m.tri(trough(end,j,0.084),trough(end,j+1,0.084),trough(end,0,0),0x454347)
                }
            }
            f.rod(trough(a,0,0.084),trough(b,0,0.084),0.011,0x4a4645,8)
            let clips=Int(ceil((b-a)/1.15))
            for i in 0..<clips {
                let at=a+(b-a)*(Double(i)+0.5)/Double(clips)
                f.box(at,0.164,0.041,0.224,h-0.13,h-0.103,0x29282a)
                for j in 0..<8 {
                    f.m.quad(trough(at-0.021,j,0.091),trough(at+0.021,j,0.091),
                             trough(at+0.021,j+1,0.091),trough(at-0.021,j+1,0.091),0x252326)
                }
            }
            f.box(x,0.16,b-a,0.15,h-0.24,h-0.13,buff)
            for i in -42...42 {
                let tooth=Double(i)*0.229
                if tooth>a+0.055 && tooth<b-0.055 {
                    f.box(tooth,0.113,0.11,0.13,h-0.39,h-0.23,buff)
                }
            }
        }
    }

    // Two hanging bowls per double scroll. Only the metalwork goes into
    // the shot index. Let the trailing stems hang clear of the string course.
    private func hallFlowers(_ f:Front,_ x:Double,reach:Double,depth z:Double,top:Double,rim h:Double,seed:UInt32) {
        let depth=z+0.28
        for side in [-1.0,1.0] {
            let centre=x+side*reach, start=f.m.vert.count
            let tip=f.pos(centre,z,top), hook=f.pos(centre,depth,top)
            f.rod(tip,hook,0.016,0x26272b,6)
            f.rod(hook,f.pos(centre,depth,top-0.09),0.009,0x26272b,5)
            f.hangingBowl(f.pos(centre,depth,top-0.09),centre,depth,h)
            hallDetails.append(CornerPart(f.m,start,.metal))
            f.petunias(at:f.pos(centre,depth,h),seed:seed+(side<0 ? 0:93),
                        whiteFraction:0.17,stems:46)
        }
    }

    private func hallLamp(_ f:Front,_ x:Double,_ h:Double,_ wall:Double=0.233) {
        let iron=0x26272b, start=f.m.vert.count
        for y in [h-0.08,h+0.55] {
            f.box(x,wall,0.147,0.053,y-0.075,y+0.075,iron)
            f.rod(f.pos(x,wall,y),f.pos(x,0.49,y),0.033,iron)
        }
        f.rod(f.pos(x,0.467,h-0.21),f.pos(x,0.467,h+0.773),0.032,iron)
        for s in [-1.0,1.0] {
            func curl(_ i:Int)->V {
                let a=Double(i)*Double.pi/16
                return f.pos(x+s*0.23*(1-cos(a)),0.467,h+0.62+0.184*sin(a))
            }
            for i in 0..<16 {f.rod(curl(i),curl(i+1),0.016,iron,5)}
        }
        f.rod(f.pos(x,0.468,h+0.027),f.pos(x-0.29,0.49,h+0.07),0.026,iron)
        f.box(x-0.324,0.497,0.226,0.14,h+0.015,h+0.163,iron)
        f.panel(x-0.324,0.57,0.187,h+0.04,h+0.14,0xd2d4d0)
        hallDetails.append(CornerPart(f.m,start,.metal))
    }

    // Southeast elevation facing the crossing. Three separate lights in
    // the tall central opening, with a blind panel below the sill.
    func hallRear(_ f:Front) {
        let buff=0xd0bda0, cream=0xe6d7bf, red=0x9b4832
        for s in [-1.0,1.0] {
            let x=s*1.92
            f.box(x,0.027,0.42,0.42,3.11,8.49,red)
            for y in [4.57,5.63,6.71,7.79,8.41] {f.box(x,0.038,0.49,0.46,y,y+0.093,buff)}
            f.box(x,0.068,0.56,0.51,8.42,8.59,buff)
            for j in 0..<13 {
                let w=0.38-Double(j)*0.021
                f.box(x,0.115,w,0.24,8.59+Double(j)*0.16,8.76+Double(j)*0.16,cream)
            }
            f.box(s*3.48,-0.029,2.88,0.29,Hall.eave-0.42,Hall.eave-0.29,0x713823)
            for i in 0..<13 {f.box(s*(2.18+0.22*Double(i)),0.089,0.11,0.137,Hall.eave-0.32,Hall.eave-0.16,buff)}
            hallLamp(f,s*3.56,4.29,0.0)
        }
        f.arch(0,0.12,8.23,1.64,1.25,0.153,cream)
        f.arch(0,0.097,8.23,1.81,1.42,0.11,0x743c2e)
        f.box(0,0.142,0.19,0.18,9.43,9.77,buff)
        f.box(0,0.096,3.65,0.21,6.19,6.34,buff)
        for j in -1...1 {
            let x=Double(j)*1.07
            let h=j==0 ? 8.44:8.31
            f.panel(x,0.041,1.06,6.31,h,cream)
            f.panel(x,0.052,0.86,6.36,h-0.1,0x465465)
            f.arch(x,0.154,h-0.06,0.444,0.142,0.094,buff)
            f.box(x,0.142,0.119,0.137,h+0.04,h+0.25,cream)
            for s in [-1.0,1.0] {
                f.box(x+s*0.484,0.125,0.116,0.18,6.31,h,buff)
                f.panel(x+s*0.144,0.068,0.029,6.36,h-0.1,cream)
            }
            for y in [6.82,7.29,7.79] {f.panel(x,0.076,0.9,y,y+0.039,cream)}
            f.box(x,0.114,0.94,0.12,7.73,7.81,buff)
        }
        f.panel(0,0.021,3.22,5.05,6.08,buff)
        f.panel(0,0.034,3.05,5.13,6.00,red)
        f.box(0,0.068,3.55,0.17,4.78,4.92,0x713823)
    }

    func hallAnnex(_ f:Front) {
        let buff=0xceba9d, cream=0xe7d9c3
        f.box(0,0.057,9.77,0.13,2.81,2.92,0x784632)
        f.box(0,0.094,9.82,0.16,2.96,3.072,buff)
        for i in -2...2 {
            let x=Double(i)*1.86
            if abs(i)==1 || i==2 {
                hallWindow(f,x,1.32,2.11,0.185,0.64,false)
                continue
            }
            let w=i==0 ? 1.28:1.04
            f.panel(x,0.023,w+0.14,0.095,2.155,0x422f28)
            f.arch(x,0.07,2.155,w/2+0.044,0.145,0.14,0x773b2d)
            f.arch(x,0.08,2.155,w/2+0.184,0.285,0.026,buff)
            for j in 0..<10 {
                let t=(Double(j)-4.5)/5
                let h=2.15+0.146*sqrt(1-t*t)
                f.panel(x+t*w/2,0.031,w/10-0.008,0.134,h,j%3==0 ? 0x224583:0x264f91)
            }
            if i==0 {
                for j in -2...2 {
                    let k=x+Double(j)*0.235
                    f.panel(k,0.043,0.195,1.93,2.14,0x435769)
                    f.panel(k,0.051,0.02,1.93,2.14,cream)
                }
                f.box(0,0.065,0.036,0.071,0.14,2.24,0x173565)
            }
            f.box(x+w*0.34,0.075,0.054,0.079,1.01,1.16,0xb6a073)
            f.box(x,0.08,w+0.12,0.18,0.085,0.158,0xab9f8c)
        }
        for s in [-1.0,1.0] {
            let g=Front(f.m,f.point(s*4.85,-1.44),-f.n*s)
            if s>0 {
                // Buttermarket side, visible behind the bike stands in
                // figure 37 of the design code. The door faces the lane.
                hallWindow(g,-0.644,1.36,2.1,0.18,0.457,false)
                let door=0.635
                g.panel(door,0.047,0.82,0.085,2.15,0x182338)
                g.arch(door,0.058,2.15,0.39,0.111,0.137,0x803e30)
                g.arch(door,0.074,2.15,0.527,0.248,0.047,buff)
                for i in -4...4 {
                    let t=Double(i)*0.21
                    g.panel(door+t*0.395,0.052,0.08,0.142,2.15+0.111*sqrt(1-t*t),i%2==0 ? 0x203050:0x233555)
                }
                g.box(door-0.298,0.082,0.052,0.061,1.02,1.16,0xb4a581)
            } else {
                hallWindow(g,0,1.36,2.1,0.18,0.66,false)
            }
            g.box(0,0.071,2.9,0.145,2.95,3.07,buff)
            g.box(s*1.11,0.092,0.096,0.104,0.1,3.08,0x323336)
        }
    }
}

func checkHall() {
    let point=Hall.point
    let level=world.survey.height(.zero)
    func ray(_ x:Double,_ z:Double,_ y:Double)->V {v(point(x,z),level+y)}
    for z in [-5.0,-2.0,1.0] {
        for j in -9...9 {
            let x=Double(j)*0.5
            let hit=world.contact(ray(x,z,16),ray(x,z,8))
            precondition(hit != nil && distance(hit!.point,ray(x,z,Hall.roofHeight(x)))<0.003)
        }
    }
    for x in [-1.56,1.56] {
        let y=4.68+1.05*0.5, z = -11.35-1.58
        precondition(world.contact(ray(x-0.17,z,y),ray(x+0.17,z,y))?.material == .metal)
        precondition(world.unobstructed(ray(x-0.17,z,y-0.18),ray(x+0.17,z,y-0.18)))
    }
    precondition(world.contact(ray(-3.16,-12,7.75),ray(-3.16,-11.4,7.75))?.material == .metal)
    print("Validated Town Hall flagstaffs, upper light and both pitches at 57 slate contacts")
    for side in [-1.0,1.0] {
        for arm in [-1.0,1.0] {
            let x=side*3.16+arm*0.412
            let market=world.contact(ray(x,-12.62,3.80),ray(x,-11.6,3.80))
            precondition(market?.material == .metal && distance(market!.point,ray(x,-12.233,3.80))<0.005)
            let z=(Hall.rear-Hall.end)/2+side*5.865+arm*0.46
            let corn=world.contact(ray(-6.2,z,3.53),ray(-5.3,z,3.53))
            precondition(corn?.material == .metal && distance(corn!.point,ray(-5.805,z,3.53))<0.005)
            // Below the bowl, trailing flowers leave the ray unobstructed.
            precondition(world.contact(ray(x,-12.62,3.61),ray(x,-11.6,3.61))==nil)
        }
    }
    print("Validated eight hanging bowls and open space beneath the Town Hall baskets")
    // Fire from just outside each reveal, clear of the shelter and racks.
    for side in [-1.0,1.0] {
        func strike(_ along:Double,_ h:Double,_ depth:Double,_ kind:SurfaceKind) {
            let from=ray(side*5.49,along,h), to=ray(side*4.68,along,h)
            let hit=world.contact(from,to)
            guard let hit,hit.material==kind,distance(hit.point,ray(side*(4.85+depth),along,h))<0.005 else {
                print("Unexpected Hall strike",side,along,h,kind,depth,String(describing:hit))
                preconditionFailure()
            }
        }
        let mid=(Hall.rear-Hall.end)/2
        for i in -2...2 {
            let centre=mid+Double(i)*3.91
            for y in [1.32,2.38,3.105,5.87,7.19] {strike(centre+0.12,y,0.043,.glass)}
            strike(centre,1.32,0.0755,.wood)
            strike(centre+1.16/3,1.71,0.1645,.stone)
            strike(centre+0.12,2.2,0.0955,.wood)
        }
        for i in [-1.5,-0.5,0.5,1.5] {
            strike(mid+i*3.91,0.31,0.2995,.stone)
            // The outer centre lines are behind iron lighting brackets.
            strike(mid+i*3.91-side*0.145,4.36,0.233,.stone)
        }
        for i in [-1.5,1.5] {strike(mid+i*3.91,4.39,0.499,.metal)}
    }
    print("Validated both Town Hall elevations, including sash bars, glass, mullions, pier feet and lighting brackets")
    for k in [-1.0,1.0] {
        func facade(_ z:Double,_ h:Double)->V? {
            world.contact(ray(k*7,z,h),ray(k*3.4,z,h))?.point
        }
        precondition(distance(facade(-8.95,9.12)!,ray(k*4.95,-8.95,9.12))<0.015)
        precondition(distance(facade(-8.95,10.84)!,ray(k*5.01,-8.95,10.84))<0.015)
        precondition(facade(-7.52,10.84)==nil)
        let stack=facade(Hall.stackZ,11.86)!
        precondition(distance(stack,ray(k*(Hall.stackFace+0.035),Hall.stackZ,11.86))<0.015)
        precondition(facade(Hall.stackZ,Hall.stackTop+0.05)==nil && facade(5.18,11.86)==nil)
        precondition(facade(5.18,9.48) != nil && facade(5.18,10.24)==nil)
    }
    for s in [-1.0,1.0] {
        let x=1.56*s
        let hit=world.contact(ray(x,-12.7,1.63),ray(x,-11,1.63))!
        precondition(distance(hit.point,ray(x,-11.721,1.63))<0.004)
        precondition(!world.clear(point(x,-11.9)) && world.clear(point(x,-13.1)))
    }
    for (x,y,kind) in [(0.23,1.51,SurfaceKind.wood),(-1.081,1.26,.metal),(1.081,1.29,.glass),(-1.136,1.95,.glass)] {
        let strike=world.contact(ray(x,-13.6,y),ray(x,-11,y))
        precondition(strike?.material==kind)
    }
    print("Validated market columns, door, council plaque, notice case and sidelight")
    print("Validated both Town Hall dormers, sloping gables and chimney shoulders")
    let top=world.contact(ray(0,10,9),ray(0,10,1))!
    let upper=world.contact(ray(0,16,5.5),ray(0,5,5.5))!
    let lower=world.contact(ray(0,16,1.5),ray(0,5,1.5))!
    precondition(abs(top.point.y-level-Hall.parapet)<0.02)
    precondition(distance(upper.point,ray(0,Hall.rear,5.5))<0.03)
    precondition(distance(lower.point,ray(0,Hall.end,1.5))<0.03)
    precondition(world.unobstructed(ray(-6,10,4),ray(6,10,4)))
    precondition(!world.unobstructed(ray(-6,10,2),ray(6,10,2)))
    for k in [-1.0,1.0] {
        for along in [true,false] {
            func hit(_ h:Double)->Contact? {
                let x=along ? 0:k*4, z=along ? k*4:0
                return world.contact(ray(x,z-9.6,h),ray(0,-9.6,h))
            }
            precondition(hit(14.12)?.material == .metal)
            for (height,radius) in [(16.45,0.50),(18.27,0.345),(19.16,0.2775)] {
                let impact=hit(height)!
                precondition(abs(distance(impact.point,ray(0,-9.6,height))-radius)<0.005)
            }
            precondition(hit(20.78)?.material == .metal && hit(22.26)?.material == .metal)
            precondition(hit(23.74)==nil)
        }
    }
    precondition(world.unobstructed(ray(-4,-9.16,19.16),ray(4,-9.16,19.16)))
    print("Validated four dial strikes, tapered spire, finial, compass bars and clear sky")
    precondition(world.clear(point(0,12)) && !world.clear(point(0,11.3)))
    print("Validated Town Hall rear setback, parapet, lower and upper walls and shot clearance")
}
