import SceneKit
import simd

enum Hall {
    static let id=220669954
    static let along=normalize(P(16.06,15.66)), across=P(along.y,-along.x)
    static let origin=P(-1.99,-1.94)
    static func point(_ x:Double,_ z:Double)->P {origin+across*x+along*z}
    // The chimney positions use the southeast view in hall_camera.py.
    static let stackFace=4.75, stackZ=4.36, stackTop=12.10, vent=9.54
    // Two intermediate vertices in way 220669954 mark the change from
    // the high hall to the single-storey rear extension.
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
            block(0,mid,9.7,length,-0.45,8.4,red)
            block(0,(Hall.rear+Hall.end)/2,9.7,Hall.end-Hall.rear,-0.45,2.98,0x964633)
            block(0,9.78,9.86,3.01,2.98,Hall.parapet,0x907963)
        }
        for h in [3.8,8.3] {block(0,mid,9.99,length+0.21,h,h+0.15,h>8 ? stone:0x754537)}
        for s in [-1.0,1.0] {
            let z=s<0 ? -11.35:Hall.rear+0.13
            let a=pt(-5.05,z), b=pt(5.05,z), peak=v(pt(0,z),12.65)
            structure {
                m.tri(v(a,8.4),v(b,8.4),peak,red)
                m.quad(v(pt(5.05*s,-11.35),8.45),v(pt(5.05*s,Hall.rear+0.13),8.45),
                       v(pt(0,Hall.rear+0.13),12.65),v(pt(0,-11.35),12.65),slate)
            }
            for x in [-5.05,5.05] {
                let edge=v(pt(x,z+s*0.05),8.35), ridge=v(pt(0,z+s*0.05),12.7)
                let rise=V(0,0.27,0), back=v(-along*s*0.185,0)
                m.quad(edge,ridge,ridge+rise,edge+rise,stone)
                m.quad(edge+rise,ridge+rise,ridge+rise+back,edge+rise+back,0x998e7e)
                m.quad(edge,edge+rise,edge+rise+back,edge+back,0xae9e87)
                m.quad(edge+back,ridge+back,ridge+rise+back,edge+rise+back,0xb6a892)
            }
            for i in 0..<30 {
                let x=Double(i)*0.326-4.73
                let h=8.27+(5.05-abs(x))*0.85
                block(x,z+0.04*s,0.115,0.2,h-0.09,h+0.07,stone)
            }
            let side=Front(m,pt(s*4.85,mid),-along*s)
            hallSide(side)
            for k in [-1.0,1.0] {
                let x=k*(length/2-0.11)
                side.box(x,0.145,0.102,0.114,0.04,8.52,0x29282a)
                for h in [0.42,3.63,5.14,7.53] {side.box(x,0.153,0.142,0.148,h,h+0.069,0x3e3935)}
            }
            // Keep the large masonry, slate planes and triangular dormer
            // cheeks in the shot mesh. Thin applied trim is decorative.
            let chimney=Front(m,pt(s*Hall.stackFace,Hall.stackZ),-along*s)
            let dormer=Front(m,pt(s*4.85,-8.95),-along*s)
            structure {
                hallStack(chimney)
                dormer.box(0,-1.02,3.18,2.24,8.24,9.98,red)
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
            hallClockTrim(f)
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
            let left=turret+normal*1.62+tangent*1.62, right=turret+normal*1.62-tangent*1.62
            let l=turret+normal*0.49+tangent*0.49, r=turret+normal*0.49-tangent*0.49
            structure {
                m.quad(v(left,15.4),v(right,15.4),v(r,16.0),v(l,16.0),slate)
                m.tri(v(l,16),v(r,16),v(turret,19.5),0x716f71)
            }
            f.rod(v(left,15.41),v(l,16.015),0.032,0x37363a)
            f.rod(v(l,16.015),v(turret,19.51),0.026,0x444349)
            f.rod(v(l,16.015),v(r,16.015),0.03,0x4b4945)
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
    // Raised rim and divided minute track around the four clock faces.
    // The finer applied metalwork is interpreted from the street views.
    private func hallClockTrim(_ f:Front) {
        let iron=0x20232b, brass=0xb29665, trim=0x494647
        func rim(_ j:Int,_ r:Double,_ z:Double)->V {
            let a=Double(j)*Double.pi/60
            return f.pos(sin(a)*r,z,14.12+cos(a)*r)
        }
        for j in 0..<120 {
            f.m.quad(rim(j,1.049,-0.016),rim(j+1,1.049,-0.016),
                     rim(j+1,1.019,0.062),rim(j,1.019,0.062),trim)
            f.m.quad(rim(j,1.019,0.062),rim(j+1,1.019,0.062),
                     rim(j+1,0.954,0.062),rim(j,0.954,0.062),iron)
            f.m.quad(rim(j,0.954,0.062),rim(j+1,0.954,0.062),
                     rim(j+1,0.918,0.011),rim(j,0.918,0.011),brass)
            if j%2==0 {
                let a=Double(j)*Double.pi/60
                let d=v(f.u*cos(a),-sin(a))*(j%10==0 ? 0.014:0.007)
                let p=rim(j,j%10==0 ? 0.862:0.886,0.024), q=rim(j,0.925,0.024)
                f.m.quad(p-d,p+d,q+d,q-d,iron)
            }
        }
        for s in [-1.0,1.0] {
            for y in [13.24,15.0] {
                f.circle(s*0.954,0.028,y,0.029,brass)
            }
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

    /// Northwest gable facing the market. The upper central sash and stone
    /// panels are continuous across the line of the eaves.
    func marketGable(_ f:Front) {
        let red=0x9b4832, buff=0xccb698, cream=0xe6d7bf, iron=0x26272b
        let glass=0x465465, shade=0x73432e
        for sign in [-1.0,1.0] {
            let x=sign*3.13
            hallWindow(f,x,1.13,2.77,0.22,1.01,false)
            hallWindow(f,x,4.96,6.45,0.23,1.01,false)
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
        hallWindow(f,0,4.86,6.38,0.18,1.04,true)
        hallWindow(f,0,7.92,9.21,0.62,1.04,true)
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

extension World {
    func hallWindow(_ f:Front,_ x:Double,_ bottom:Double,_ spring:Double,_ rise:Double,_ radius:Double,_ trim:Bool) {
        let buff=0xccb698, cream=0xe6d7bf, shade=0x73432e, glass=0x465465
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

    func hallSide(_ f:Front) {
        let buff=0xccb698, red=0x9b4832
        for i in -2...2 {
            let x=Double(i)*3.91
            hallWindow(f,x,1.07,2.95,0.35,1.16,false)
            hallWindow(f,x,5.08,7.02,0.66,1.13,true)
            for s in [-1.0,1.0] {
                f.box(x+s*1.35,0.09,0.32,0.15,6.92,7.043,buff)
                f.box(x+s*1.32,0.09,0.23,0.15,2.87,2.963,buff)
            }
        }
        for i in 1...4 {
            let x=(Double(i)-2.5)*3.91
            f.box(x,0.103,0.46,0.26,-0.05,4.2,red)
            f.box(x,0.127,0.58,0.32,3.98,4.24,buff)
            f.box(x,0.124,0.51,0.29,0.64,0.75,buff)
            if i==1 || i==4 {hallLamp(f,x,4.29)}
        }
        f.box(0,0.088,19.65,0.18,4.93,5.04,buff)
        f.box(0,0.062,19.64,0.123,6.96,7.03,buff)
        f.box(0,0.21,19.97,0.17,8.39,8.56,0x353330)
        for i in -42...42 {
            f.box(Double(i)*0.229,0.113,0.11,0.13,8.17,8.32,buff)
        }
    }

    private func hallLamp(_ f:Front,_ x:Double,_ h:Double) {
        let iron=0x26272b
        f.box(x,0.128,0.13,0.38,h-0.1,h+0.03,iron)
        f.box(x,0.128,0.13,0.38,h+0.31,h+0.42,iron)
        f.box(x,0.31,0.112,0.16,h-0.18,h+0.58,iron)
        f.box(x,0.56,0.066,0.64,h+0.46,h+0.53,iron)
        f.box(x,0.84,0.24,0.24,h+0.01,h+0.41,iron)
        f.box(x,0.84,0.265,0.265,h+0.072,h+0.35,0xc3b899)
        for s in [-0.12,0.12] {f.box(x+s,0.97,0.023,0.028,h+0.05,h+0.39,iron)}
        f.box(x,0.84,0.335,0.32,h+0.36,h+0.43,iron)
        f.box(x,0.84,0.064,0.064,h-0.063,h+0.03,iron)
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
            f.box(s*3.48,-0.029,2.88,0.29,8.03,8.16,0x713823)
            for i in 0..<13 {f.box(s*(2.18+0.22*Double(i)),0.089,0.11,0.137,8.13,8.29,buff)}
            hallLamp(f,s*3.56,4.29)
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
    print("Validated both Town Hall dormers, sloping gables and chimney shoulders")
    let top=world.contact(ray(0,10,9),ray(0,10,1))!
    let upper=world.contact(ray(0,16,5.5),ray(0,5,5.5))!
    let lower=world.contact(ray(0,16,1.5),ray(0,5,1.5))!
    precondition(abs(top.point.y-level-Hall.parapet)<0.02)
    precondition(distance(upper.point,ray(0,Hall.rear,5.5))<0.03)
    precondition(distance(lower.point,ray(0,Hall.end,1.5))<0.03)
    precondition(world.unobstructed(ray(-6,10,4),ray(6,10,4)))
    precondition(!world.unobstructed(ray(-6,10,2),ray(6,10,2)))
    for h in [14.1,17.0] {
        precondition(!world.unobstructed(ray(-4,-9.6,h),ray(4,-9.6,h)))
    }
    precondition(world.clear(point(0,12)) && !world.clear(point(0,11.3)))
    print("Validated Town Hall rear setback, parapet, lower and upper walls and shot clearance")
}
