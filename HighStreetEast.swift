import SceneKit
import simd

/// Nos. 107–109, measured southeast along the northeast side of High Street.
/// Short sections of each long parcel rise above the rear service ranges.
enum EastRow {
    static let pharmacy=1038739038, hardware=1038739041, optician=1038739043
    static let ids=[pharmacy,hardware,optician]
    static let corners=[P(3.72,-21.53),P(11.31,-15.53),P(18.5,-9.85),P(23.53,-5.88)]
    static let u=normalize(corners[3]-corners[0]), n=P(-u.y,u.x)
    static func at(_ x:Double,_ z:Double)->P {corners[0]+u*x+n*z}
    // Horizontal depth, height above pavement terrain. A narrow parapet
    // precedes the roof. The last station returns to the generated mesh.
    static let profiles:[[P]]=[
        [P(0,9.43),P(0.23,9.43),P(0.27,8.66),P(3.12,9.25),P(5.5,7.53),P(9.2,0)],
        [P(0,10.22),P(0.24,10.22),P(0.27,9.98),P(3.71,11.79),P(5.06,11.73),P(8.63,9.81),P(11.3,0)],
        [P(0,8.66),P(0.24,8.66),P(0.28,8.34),P(2.07,9.72),P(5.65,6.12),P(7.7,0)]
    ]
    static func brick(_ id:Int)->Int {id==pharmacy ? 0xe9e5d9:id==hardware ? 0x928678:0xa45b41}

    /// Cut both the triangular roof and its boundary along the same depth
    /// planes. All inserted points on a shared edge use the same height.
    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        for (index,id) in ids.enumerated() {
            let plan=town.buildings.first{$0.id==id}!.points
            let a=corners[index], b=corners[index+1], tangent=normalize(b-a)
            precondition(plan.contains(a) && plan.contains(b))
            let back=P(tangent.y,-tangent.x)
            // The ground at the rear of 109 is higher than at its door.
            // Keep the roof datum below the low end of the front pitch.
            let old=roofs[id]!, base=id==optician ? 5.34:max(5.85,old.base)
            let ground=survey.height(plan.reduce(P.zero,+)/Double(plan.count))
            let offset=survey.height((a+b)/2)-ground-base
            let profile=profiles[index]
            func depth(_ p:V)->Double {dot(P(p.x,p.y)-a,back)}
            let source=old.positions(base,0).map{V($0.x,$0.z,$0.y)}
            var vertices=[V](), faces=[Int](), rim=[Int]()
            func append(_ p:V)->Int {
                let t=depth(p)
                var value=p
                for (i,pair) in zip(profile,profile.dropFirst()).enumerated() where t<=pair.1.x {
                    let k=max(0,(t-pair.0.x)/(pair.1.x-pair.0.x))
                    let end=i==profile.count-2 ? p.z:pair.1.y+offset
                    value.z=max(0,(pair.0.y+offset)*(1-k)+end*k)
                    break
                }
                vertices.append(value)
                return vertices.count-1
            }
            let cuts=profile.dropFirst().map(\.x)
            for i in stride(from:0,to:old.faces.count,by:3) {
                var rest=old.faces[i...i+2].map{source[$0]}
                func add(_ poly:[V]) {
                    guard poly.count>=3 else {return}
                    let indices=poly.map(append)
                    for j in 2..<indices.count {faces += [indices[0],indices[j-1],indices[j]]}
                }
                for d in cuts {
                    guard var p=rest.last else {break}
                    var front=[V](), rear=[V]()
                    for q in rest {
                        let x=depth(p)-d, y=depth(q)-d
                        if x*y<0 {
                            let s=p+(q-p)*(x/(x-y))
                            front.append(s);rear.append(s)
                        }
                        if y<=0 {front.append(q)}
                        if y>=0 {rear.append(q)}
                        p=q
                    }
                    add(front)
                    rest=rear
                }
                add(rest)
            }
            for i in stride(from:0,to:old.edges.count,by:2) {
                let p=source[old.edges[i]], q=source[old.edges[i+1]]
                let x=depth(p), y=depth(q)
                var ts=[0.0,1.0]
                for d in cuts where (x-d)*(y-d)<0 {ts.append((d-x)/(y-x))}
                let path=ts.sorted().map{append(p+(q-p)*$0)}
                for (a,b) in zip(path,path.dropFirst()) {rim += [a,b]}
            }
            roofs[id]=Roof(kind:old.kind,base:base,vertices:vertices,faces:faces,edges:rim)
        }
    }

    static func check(_ world:World) {
        var lines=["range,along,width,setback,depth,height"]
        for (i,id) in ids.enumerated() {
            let a=corners[i], b=corners[i+1], mid=(a+b)/2
            let t=normalize(b-a), outward=P(-t.y,t.x)
            let base=world.survey.height(mid)
            func hit(_ d:Double)->Double {
                let q=mid-outward*d
                return world.contact(v(q,base+15),v(q,base+3))!.point.y-base
            }
            for p in profiles[i].dropLast() {
                let actual=hit(max(p.x,0.001))
                precondition(abs(actual-p.y)<0.004,"Roof station \(id) at \(p) returned \(actual)")
            }
            if id==hardware {
                for x in [-distance(a,b)/2+0.24,distance(a,b)/2-0.57] {
                    let p=mid+t*x-outward*3.69
                    let pot=world.contact(v(p,base+15),v(p,base+10))!
                    precondition(abs(pot.point.y-base-12.91)<0.002)
                }
            }
            let y=base+6.21
            let wall=world.contact(v(mid+outward*1.6,y),v(mid-outward,y))!
            precondition(distance(wall.point,v(mid,y))<0.003)
            precondition(world.clear(mid+outward*0.68) && !world.clear(mid+outward*0.19))
            if CommandLine.arguments.contains("--render") {
                for j in 0...[107,172,153][i] {
                    let d=max(0.001,Double(j)*0.05)
                    lines.append("\(i),\(dot(a-corners[0],u)),\(distance(a,b)),0,\(d),\(hit(d))")
                }
            }
        }
        if lines.count>1 {try! lines.joined(separator:"\n").write(toFile:"build/east-roofs.csv",atomically:true,encoding:.utf8)}
        print("Validated High Street 107–109 parapets, slopes, upper wall contacts and pavement clearance")
    }
}

extension World {
    /// Extend the existing glazed stock displays up to the parapets using
    /// the distinct opening patterns in the three Historic England records.
    func eastFront(_ b:Building,_ f:Front,_ width:Double,_ h:Double,_ ground:Double) {
        let no=EastRow.ids.firstIndex(of:b.id)!
        let base=survey.height(f.origin)-ground
        let paint=EastRow.brick(b.id), cream=0xf0ede2, iron=0x343032
        f.panel(0,0,width,base+2.6,h,paint)
        shop(b,f,width,h,ground)
        let m=f.m
        m.offset+=base
        defer {m.offset=ground}
        let top=EastRow.profiles[no][0].y
        let i=residential.register(f,4.76,"east/\(107+no)")
        let e=Elevation(f:f,world:self,probe:i)
        let half=width/2
        f.box(0,0.008,width+0.026,0.217,top-0.058,top+0.019,0x64584d)
        if no==0 {
            f.box(0,0.057,width,0.21,8.52,8.694,0xd5cfbf)
            f.box(0,0.067,width,0.257,8.683,8.764,cream)
        } else if no==1 {
            f.panel(0,0.024,width,8.95,9.164,0xa45b41)
            for x in [-half+0.135,-1.17,1.59,half-0.135] {
                f.panel(x,0.021,0.244,3.3,top-0.06,0x9b5137)
            }
        }
        let spacing=2.92
        let xs=no==2 ? [-1.17,1.28]:(no==1 ? [-2.42,0.16,2.77]:[-spacing,0,spacing])
        for x in xs {
            for j in 0...1 {
                let w=[1.29,1.16,1.18][no]
                let low=j==0 ? [3.75,3.77,3.394][no]:[6.62,7.13,5.84][no]
                let high=j==0 ? [5.59,5.98,4.91][no]:[7.94,8.51,7.41][no]
                if no==0 {
                    f.box(x,0.056,w+0.275,0.123,low-0.11,high+0.14,0xcac1ae)
                    for side in [-1.0,1.0] {
                        f.box(x+side*(w/2+0.068),0.127,0.133,0.093,low-0.03,high+0.1,cream)
                    }
                    f.box(x,0.139,w+0.35,0.119,high+0.06,high+0.155,cream)
                } else {
                    if no==1 {
                        for s in [-1.0,1.0] {
                            f.panel(x+s*(w/2+0.083),0.03,0.17,low-0.065,high+0.13,0x9b5137)
                        }
                    }
                    // Splayed brick heads with a slight rise towards the key.
                    func voussoir(_ t:Double,_ outer:Bool)->V {
                        let y=high+0.039+(outer ? 0.284:0.067*(1-t*t))
                        return e.pt(x+t*(w/2+(outer ? 0.247:0.089)),0.052,y)
                    }
                    for k in 0..<13 {
                        let l=Double(2*k)/13-1, r=l+1.88/13
                        m.quad(voussoir(l,false),voussoir(r,false),voussoir(r,true),voussoir(l,true),
                               [0x964633,0x9b5137,0xa45b41][k%3])
                    }
                }
                let z=no==0 ? 0.116:0.039
                e.window(x,z,w,low,high,no==1 ? 1:3,no==1 ? 2:(no==0 && j==1 ? 3:4),cream)
                f.box(x,z+0.078,w+0.22,0.239,low-0.116,low-0.052,0xe2dacf)
            }
        }
        let pipe=half-0.139
        f.box(pipe,0.134,0.089,0.104,3.22,top-0.2,iron)
        for y in [3.54,5.72,7.88,top-0.33] {
            f.box(pipe,0.13,0.149,0.15,y,y+0.068,iron)
        }
        if no==1 {
            let start=m.vert.count
            for x in [-half+0.24,half-0.57] {
                f.box(x,-3.69,0.61,1.08,11.02,12.41,0x9b5137)
                f.box(x,-3.69,0.72,1.21,12.32,12.52,0x6a483d)
                for k in -1...1 {
                    let z = -3.69+Double(k)*0.327
                    f.box(x,z,0.207,0.209,12.52,12.87,0x934932)
                    f.box(x,z,0.242,0.239,12.83,12.91,0x713b2c)
                }
            }
            for j in stride(from:start,to:m.vert.count,by:3) {
                eastStacks.append((V(m.vert[j].pos),V(m.vert[j+1].pos),V(m.vert[j+2].pos)))
            }
        }
        // Ribbed pilasters, hanging panels and the separate residential
        // entrance at the left of the hardware shop.
        let trim=[cream,0x144255,0x4c5a5a][no]
        for side in [-1.0,1.0] {
            let x=side*(half-0.193)
            f.box(x,0.265,0.357,0.157,0.07,2.64,trim)
            for j in -2...2 {
                f.box(x+Double(j)*0.055,0.348,0.029,0.034,0.43,2.45,trim)
            }
            f.box(x,0.268,0.398,0.242,2.41,2.56,trim)
            f.box(x,0.264,0.393,0.216,0.11,0.419,trim)
        }
        if no==1 {
            let x = -half+0.821
            f.box(x,0.202,1.017,0.102,0.12,2.59,0x132129)
            f.box(x,0.263,0.864,0.068,0.164,2.49,0x2d4d59)
            for j in 0...2 {
                let y=0.312+Double(j)*0.681
                f.panel(x,0.305,0.66,y,y+0.554,j==2 ? 0x263542:0x1c3744)
            }
            f.box(x+0.314,0.336,0.061,0.086,1.113,1.182,0xc5a771)
        }
        if no>0 {
            let x=no==1 ? -half+0.37:half-0.354
            let tint=no==1 ? 0x144255:0x16706a
            f.box(x,0.541,0.05,1.174,4.32,4.384,iron)
            f.box(x,0.68,0.088,0.79,3.47,4.28,tint)
            for s in [-1.0,1.0] {
                let side=Front(m,f.point(x,0.68),f.n*s)
                side.sign(no==1 ? "Robert Dyas":"Specsavers",0.717,0.145,0.053,3.878,no==1 ? 0xaecd60:cream)
            }
        }
    }
}

extension Front {
    /// Two shallow illuminated racks inside each optician's window.
    func spectacles(_ x:Double,_ w:Double,_ y:Double,_ rear:Double) {
        let shade=[0x3e3337,0x765741,0x463c3d,0x263244]
        let z=rear*0.22
        for sign in [-1.0,1.0] {
            let at=x+sign*w*0.229
            panel(at,z-0.032,w*0.417,y+0.19,y+1.606,0xbec5be)
            panel(at,z-0.026,w*0.405,y+1.415,y+1.587,0x16706a)
            for k in 0..<6 {
                let h=y+0.33+Double(k)*0.188
                box(at,z+0.022,w*0.404,0.093,h-0.046,h-0.03,0xedece4)
                for j in -1...1 {
                    let centre=at+Double(j)*w*0.124
                    let tint=shade[(k+j+1)%4]
                    panel(centre,z+0.08,0.152,h+0.009,h+0.021,tint)
                    for s in [-1.0,1.0] {
                        let cx=centre+s*0.035
                        panel(cx,z+0.081,0.062,h-0.025,h+0.02,tint)
                        panel(cx,z+0.082,0.05,h-0.018,h+0.013,k==4 ? 0x49514d:0x9aafb3)
                    }
                }
            }
        }
        box(x,z,w*0.95,0.24,y+0.096,y+0.195,0x405352)
    }

    /// Larger boxed appliances, paint tins and wire shelf edges.
    func hardwareDisplay(_ x:Double,_ w:Double,_ y:Double,_ rear:Double,_ bay:Int) {
        let palette=[0x8c3941,0xc0c8cc,0x417588,0x436a51,0xbba785]
        for j in 0...2 {
            let h=y+0.177+Double(j)*0.488, z=rear*(0.29+Double(j)*0.145)
            box(x,z,w,0.321,h,h+0.041,0xc0b29d)
            for k in 0...2 {
                let cx=x+(Double(k)-1)*w*0.305
                let t=palette[(bay+k+2*j)%5]
                if (bay+j)%3==0 {
                    for side in [-1.0,1.0] {
                        let c=cx+side*0.104
                        box(c,z,0.186,0.181,h+0.044,h+0.28,t)
                        box(c,z,0.197,0.193,h+0.271,h+0.294,0xb4bdc3)
                        panel(c,z+0.094,0.163,h+0.096,h+0.21,0xdedbc3)
                        panel(c,z+0.095,0.142,h+0.137,h+0.163,t)
                    }
                } else {
                    box(cx,z,w*0.283,0.269,h+0.046,h+0.419,t)
                    panel(cx,z+0.137,w*0.277,h+0.077,h+0.349,0xdedbd0)
                    panel(cx,z+0.14,w*0.16,h+0.109,h+0.26,t)
                    panel(cx,z+0.14,w*0.204,h+0.284,h+0.316,0x45535d)
                }
                panel(cx,z+0.168,0.104,h-0.01,h+0.047,0xe4cc76)
            }
            for d in [0.061,0.111] {panel(x,z+0.174,w,h+d,h+d+0.008,0xb1b1a5)}
        }
    }
}
