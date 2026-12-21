import Foundation
import simd

/// Southwest playing fields. The long axis is positive towards the
/// second short edge. Coordinates are metres east and south of Town Hall.
struct Field {
    let way:Int, centre:P, u:P, half:P
    var n:P {P(-u.y,u.x)}
    func at(_ x:Double,_ z:Double)->P {centre+u*x+n*z}
    // Keep a run-off strip around the translated football lines.
    var turfHalf:P {way==Field.football.way ? P(53,35):half}
    func contains(_ p:P)->Bool {
        let q=p-centre
        return abs(dot(q,u))<=turfHalf.x && abs(dot(q,n))<=turfHalf.y
    }
    static let football=Field(way:1452032639,centre:P(-1168.975,350.25),u:normalize(P(97.57,22.45)),half:P(50.06,34.13))
    static let rugby=Field(way:1452032640,centre:P(-915.896,325.226),u:normalize(P(-33.68,105.035)),half:P(55.15,28.85))
    static let hockey=Field(way:97418063,centre:P(-1027.682,239.216),u:normalize(P(-62.79,-90.8)),half:P(55.2,34.97))
    static let square=Field(way:1452032641,centre:P(-1247.117,253.29),u:normalize(P(17.19,18.49)),half:P(12.62,17.41))
    static let all=[football,rugby,hockey,square]
    // The pair of raised bars in the 2022 first returns are offset from
    // the centreline of the later mapped outline.
    static func goal(_ sign:Double)->P {football.at(-1.6+sign*50.3,2.1)}
}

extension World {
    func playingFields() {
        for field in Field.all {
            let at=field.at, h=field.turfHalf
            let hockey=field.way==Field.hockey.way, cricket=field.way==Field.square.way
            let count=hockey ? 1:(cricket ? 8:16)
            for i in 0..<count {
                let x=h.x*(2*Double(i)/Double(count)-1), x2=x+2*h.x/Double(count)
                let paint=hockey ? 0x448568:(cricket ? 0x899453:(i%2==0 ? 0x638445:0x688948))
                surface([at(x,-h.y),at(x2,-h.y),at(x2,h.y),at(x,h.y)],0.014,paint)
            }
            func line(_ a:P,_ b:P,_ width:Double=0.11) {
                ribbon(at(a.x,a.y),at(b.x,b.y),width,0.026,0xdad7be)
            }
            func arc(_ c:P,_ r:Double,_ a:Double,_ b:Double) {
                let count=max(12,Int(ceil((b-a)*r/0.55)))
                var prev=c+P(cos(a),sin(a))*r
                for i in 1...count {
                    let t=a+(b-a)*Double(i)/Double(count), q=c+P(cos(t),sin(t))*r
                    line(prev,q)
                    prev=q
                }
            }
            func outline(_ x:Double,_ z:Double,_ c:P = .zero) {
                for s in [-1.0,1.0] {
                    line(c+P(-x,s*z),c+P(x,s*z))
                    line(c+P(s*x,-z),c+P(s*x,z))
                }
            }
            if cricket {
                surface([at(-11.45,-1.525),at(11.45,-1.525),at(11.45,1.525),at(-11.45,1.525)],0.021,0xb7a66f)
                for s in [-1.0,1.0] {
                    line(P(s*10.06,-1.32),P(s*10.06,1.32),0.065)
                    line(P(s*8.84,-1.83),P(s*8.84,1.83),0.065)
                    for k in [-1.0,1.0] {line(P(s*8.84,k*1.32),P(s*11.28,k*1.32),0.065)}
                }
            } else if hockey {
                outline(45.7,27.5)
                for x in [-22.8,0,22.8] {line(P(x,-27.5),P(x,27.5),0.075)}
                for s in [-1.0,1.0] {
                    line(P(s*31.07,-1.83),P(s*31.07,1.83))
                    for k in [-1.0,1.0] {
                        let corner=P(45.7*s,1.83*k)
                        let angle=atan2(k,-s)
                        arc(corner,14.63,angle-Double.pi/4,angle+Double.pi/4)
                    }
                    line(P(s*39.3,-0.085),P(s*39.3,0.085),0.17)
                    hockeyGoal(at(s*45.7,0),field.u*s)
                }
                fieldFence(field)
            } else if field.way==Field.rugby.way {
                outline(55,28.7)
                line(P(0,-28.7),P(0,28.7))
                for s in [-1.0,1.0] {
                    for x in [28.0,50.0] {line(P(s*x,-28.7),P(s*x,28.7))}
                    for x in [10.0,45.0] {
                        for i in -3...3 {
                            let z=Double(i)*8.5
                            line(P(s*x,z-2.5),P(s*x,z+2.5))
                        }
                    }
                    for z in [13.7,23.7] {
                        for i in -5...5 {
                            let x=Double(i)*9
                            line(P(x-2.5,s*z),P(x+2.5,s*z))
                        }
                    }
                    fieldGoal(at(s*50,0),field.u*s,2.8,3,vertical:9.5)
                }
            } else {
                let c=P(-1.6,2.1)
                outline(50.3,32,c)
                line(c+P(0,-32),c+P(0,32))
                arc(c,9.15,0,2*Double.pi)
                line(c-P(0.1,0),c+P(0.1,0),0.20)
                for s in [-1.0,1.0] {
                    let end=c+P(s*50.3,0)
                    for d in [5.5,16.5] {
                        let w=3.66+d
                        for z in [-w,w] {line(end+P(0,z),end+P(-s*d,z))}
                        line(end+P(-s*d,-w),end+P(-s*d,w))
                    }
                    let spot=end-P(s*11,0), angle=s<0 ? 0.0:Double.pi
                    line(spot-P(0.1,0),spot+P(0.1,0),0.20)
                    let a=acos(5.5/9.15)
                    arc(spot,9.15,angle-a,angle+a)
                    for k in [-1.0,1.0] {
                        let t=atan2(-k,-s)
                        arc(end+P(0,k*32),1,t-Double.pi/4,t+Double.pi/4)
                    }
                    fieldGoal(Field.goal(s),field.u*s,3.715,2.44)
                }
            }
        }
    }

    private func fieldGoal(_ p:P,_ back:P,_ w:Double,_ high:Double,vertical:Double?=nil) {
        let axis=P(back.y,-back.x), white=0xe6e5db
        let r=0.055
        parkMesh(p,axis,material:.metal) {f in
            for x in [-w,w] {
                let foot=f.point(x,0), low=survey.height(foot)-survey.height(p)
                barrier(foot,foot,r)
                f.rod(f.pos(x,0,low-0.06),f.pos(x,0,vertical ?? (high+r)),r,white,10)
            }
            f.rod(f.pos(-w,0,high+r),f.pos(w,0,high+r),r,white,10)
        }
    }

    // The box projects out of play behind the back-line. Keep the centre
    // of the goal mouth open, with physical rebounds on the rigid boards.
    private func hockeyGoal(_ p:P,_ back:P) {
        let axis=P(back.y,-back.x), white=0xeeeae2, board=0x303935
        let a=p-axis*1.855, b=p+axis*1.855
        barrier(a,a+back*1.27,0.036)
        barrier(b,b+back*1.27,0.036)
        barrier(a+back*1.27,b+back*1.27,0.035)
        parkMesh(p,axis,material:.metal) { f in
            for s in [-1.0,1.0] {
                let x=s*1.855
                f.box(x,0,0.05,0.07,-0.05,2.14,white)
                f.box(x,0.65,0.05,1.24,-0.034,0.474,board)
                f.rod(f.pos(x,0,2.155),f.pos(x,0.96,2.155),0.019,board)
                f.rod(f.pos(x,0.96,2.155),f.pos(x,1.27,0.46),0.019,board)
            }
            f.box(0,0,3.76,0.07,2.14,2.19,white)
            f.box(0,1.27,3.76,0.056,-0.035,0.474,board)
            f.rod(f.pos(-1.855,0.96,2.155),f.pos(1.855,0.96,2.155),0.019,board)
        }
        // Thin cords catch the light but allow pulses through the mesh.
        let m=tile(p), f=Front(m,p,axis)
        m.offset=survey.height(p)
        defer {m.offset=0}
        func cord(_ a:V,_ b:V,_ d:V) {m.quad(a,b,b+d,a+d,0x444c43)}
        let dx=v(axis*0.006,0), up=V(0,0.006,0)
        for i in 0...58 {
            let x=3.71*(Double(i)/58-0.5)
            let top=f.pos(x,0.96,2.155)
            cord(f.pos(x,1.27,0.46),top,dx)
            cord(top,f.pos(x,0,2.155),dx)
        }
        for i in 1..<27 {
            let t=Double(i)/27, y=0.46+1.695*t, z=1.27-0.31*t
            cord(f.pos(-1.855,z,y),f.pos(1.855,z,y),up)
            for x in [-1.855,1.855] {cord(f.pos(x,0,y),f.pos(x,z,y),up)}
        }
        for i in 1..<16 {
            let z=Double(i)*0.06
            cord(f.pos(-1.855,z,2.155),f.pos(1.855,z,2.155),v(back*0.006,0))
            for x in [-1.855,1.855] {cord(f.pos(x,z,0.46),f.pos(x,z,2.155),v(back*0.006,0))}
        }
    }

    private func fieldFence(_ pitch:Field) {
        let h=pitch.half, at=pitch.at, green=0x28453d
        func run(_ a:P,_ b:P) {
            let count=Int(ceil(distance(a,b)/3))
            barrier(a,b,0.05)
            for i in 0..<count {
                let p=a+(b-a)*Double(i)/Double(count), q=a+(b-a)*Double(i+1)/Double(count)
                let w=distance(p,q), rise=survey.height(q)-survey.height(p)
                parkMesh(p,q-p,material:.metal) {f in
                    f.box(0,0,0.076,0.076,-0.05,3.74,green)
                    if i==count-1 {f.box(w,0,0.076,0.076,rise-0.05,rise+3.74,green)}
                    for k in 1..<26 {
                        let t=Double(k)/26
                        f.panel(w*t,0,0.008,rise*t+0.07,rise*t+3.69,green)
                    }
                    for k in 0...18 {
                        let y=0.07+Double(k)*0.20, thickness=k%6==0 ? 0.041:0.008
                        f.m.quad(v(p,y),v(q,y+rise),v(q,y+rise+thickness),v(p,y+thickness),green)
                    }
                }
            }
        }
        for s in [-1.0,1.0] {
            run(at(-h.x,s*h.y),at(-1.35,s*h.y))
            run(at(1.35,s*h.y),at(h.x,s*h.y))
            run(at(s*h.x,-h.y),at(s*h.x,h.y))
            for x in [-39.0,0,39.0] {
                let p=at(x,s*(h.y+1.5))
                barrier(p,p,0.12)
                parkMesh(p,pitch.u*s,material:.metal) {f in
                    f.rod(f.pos(0,0,-0.06),f.pos(0,0,12.2),0.10,0x71777a,10)
                    f.box(0,0,2.3,0.115,11.98,12.11,green)
                    for k in [-0.84,0,0.84] {
                        f.box(k,0,0.67,0.35,12.1,12.61,green)
                        f.box(k,-0.185,0.58,0.04,12.15,12.56,0xb5c3c4)
                    }
                }
            }
        }
    }
}

func checkFields() throws {
    for f in Field.all {
        let p=f.centre
        precondition(world.clear(p) && world.footing(p) == .grass)
        for s in [-1.0,1.0] {
            for z in [-f.half.y,f.half.y] {
                precondition(inside(f.at(s*f.half.x,z),world.town.boundary))
            }
            if f.way==Field.square.way {continue}
            let rugby=f.way==Field.rugby.way, ball=f.way==Field.football.way
            let goal=ball ? Field.goal(s):f.at(s*(rugby ? 50:45.7),0)
            let w=ball ? 3.715:(rugby ? 2.8:1.855), h=ball ? 2.44:(rugby ? 3:2.14)
            let y=world.survey.height(goal)
            func shot(_ x:Double,_ z:Double)->Contact? {
                let centre=v(goal+f.n*x,y+z)
                return world.contact(centre-v(f.u,0),centre+v(f.u,0))
            }
            precondition(!world.clear(goal+f.n*w) && world.clear(goal))
            precondition(shot(w,1.3)?.material == .metal && shot(-w,1.3)?.material == .metal)
            precondition(shot(0,h+(ball || rugby ? 0.055:0.025))?.material == .metal && shot(0,h-0.18)==nil)
        }
    }
    let h=Field.hockey
    for s in [-1.0,1.0] {
        let goal=h.at(s*45.7,0), y=world.survey.height(goal)+0.25
        let board=world.contact(v(goal,y),v(goal+h.u*(2*s),y))
        precondition(board?.material == .metal && !world.clear(goal+h.u*(1.27*s)))
        precondition(world.clear(h.at(0,s*h.half.y)) && !world.clear(h.at(4,s*h.half.y)))
    }
    if CommandLine.arguments.contains("--render") {
        let polygons=Field.all.map{f in [-1.0,1.0].flatMap{s in [f.at(s*f.half.x,s*f.half.y),f.at(s*f.half.x,-s*f.half.y)]}}
        try JSONEncoder().encode(polygons).write(to:URL(fileURLWithPath:"build/fields.json"))
    }
    print("Validated four playing surfaces, six goals, open goal mouths and both hockey gates")
}
