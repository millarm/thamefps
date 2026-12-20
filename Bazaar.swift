import SceneKit
import simd

/// The two shopfronts after Specsavers. Widths come from the shared OSM
/// corners. The extra point in the jeweller's wall separates a side door.
enum Bazaar {
    static let jewels=1038739039, agent=1038739040
    static let left=P(23.53,-5.88), join=P(32.21,0.97), right=P(35.39,3.48)
    static let u=normalize(join-left), n=P(-u.y,u.x)
    static let width=distance(left,join), narrow=distance(join,right)
    static let dormers=[1.86,5.08,8.35]
    static func at(_ x:Double,_ z:Double)->P {left+u*x+n*z}
    static func contains(_ id:Int)->Bool {id==jewels || id==agent}
    static func isFront(_ b:Building,_ a:P,_ c:P)->Bool {
        if b.id==agent {return a==join && c==right}
        if b.id != jewels {return false}
        return a==left && c==b.points[6] || a==b.points[6] && c==join
    }

    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        for id in [jewels,agent] {
            let shop=id==jewels
            let a=shop ? left:join, b=shop ? join:right, t=normalize(b-a)
            let pts=town.buildings.first{$0.id==id}!.points
            precondition(pts.contains(a) && pts.contains(b))
            let old=roofs[id]!, base=shop ? 5.16:6.1
            let datum=survey.height((a+b)/2)-survey.height(pts.reduce(P.zero,+)/Double(pts.count))-base
            func depth(_ p:V)->Double {dot(P(p.x,p.y)-a,P(t.y,-t.x))}
            func across(_ p:V)->Double {dot(P(p.x,p.y)-a,t)+0.124*depth(p)}
            var mesh=old.sectioned(shop ? [2.26,5.48,7.63]:[7.94,11.8],axis:depth)
            if !shop {mesh=mesh.sectioned([1.78],axis:across)}
            let vertices=mesh.vertices.map { p -> V in
                let d=depth(p)
                let h:Double
                if shop {
                    if d<2.26 {h=6.79+d*(9.03-6.79)/2.26}
                    else {h=9.03-(min(5.48,d)-2.26)*0.917}
                } else {
                    h=10.34-abs(across(p)-1.78)*0.851
                }
                let fade=shop ? (d-5.48)/2.15:(d-7.94)/3.86
                let blend=min(1,max(0,fade))
                return V(p.x,p.y,max(0,h+datum)*(1-blend)+p.z*blend)
            }
            roofs[id]=Roof(kind:old.kind,base:base,vertices:vertices,faces:mesh.faces,edges:mesh.edges)
        }
    }

    static func check(_ world:World) {
        let ground=world.survey.height((left+join)/2)
        func roof(_ p:P,_ base:Double)->Double {
            world.contact(v(p,base+15),v(p,base+1))!.point.y-base
        }
        let ridge=roof(at(3.43,-2.26),ground)
        precondition(abs(ridge-9.03)<0.004)
        for x in dormers {
            let top=roof(at(x,-0.36),ground)
            precondition(abs(top-8.175)<0.004)
        }
        let t=normalize(right-join),out=P(-t.y,t.x)
        let base=world.survey.height((join+right)/2)
        let apex=roof(join+t*(1.78-0.124*2)-out*2,base)
        precondition(abs(apex-10.34)<0.004)
        for h in [4.57,7.1] {
            let p=join+t*2.28
            let glass=world.contact(v(p+out*2,base+h),v(p,base+h))!
            precondition(abs(dot(P(glass.point.x,glass.point.z)-p,out)-1.0)<0.005)
        }
        for j in 0...148 {precondition(world.clear(at(0.18+Double(j)*0.1,1.04)))}
        for x in [2.1,5.29,8.05,12.12,14.18] {
            precondition(!world.clear(at(x,0.49)))
            let p=at(x,1.86),y=world.walkingHeight(p)+1.55
            let hit=world.contact(v(p,y),v(at(x,-0.15),y))!
            precondition(hit.material == .glass && abs(dot(P(hit.point.x,hit.point.z)-left,n)-0.362)<0.012)
        }
        for x in [1.73,6.41] {
            let p=at(x,1.02)
            precondition(abs(roof(p,ground)-5.838)<0.003)
            let canopy=world.contact(v(p,ground+1.64),v(p,ground+4))!.point.y-ground
            precondition(abs(canopy-(3.47-0.684*(1.02-0.34)/1.11))<0.003)
        }
        if CommandLine.arguments.contains("--render") {
            var lines=["range,along,depth,height"]
            for i in 0...1 {
                let w=i==0 ? width:narrow
                let plan=world.town.buildings.first{$0.id==(i==0 ? jewels:agent)}!.points
                for j in 0...Int(w*10) {
                    let x=Double(j)*0.1
                    for k in 0...60 {
                        let d=Double(k)*0.1
                        let p=i==0 ? at(x,-d):join+t*x-out*d
                        if !inside(p,plan) {continue}
                        let h=roof(p,i==0 ? ground:base)
                        lines.append("\(i),\(x),\(d),\(h)")
                    }
                }
            }
            try! lines.joined(separator:"\n").write(toFile:"build/bazaar-roofs.csv",atomically:true,encoding:.utf8)
        }
        print("Validated three dormers, both roof ridges, bay, awning, display glass and the pavement at Nos. 110–112")
    }
}

extension World {
    func bazaar(_ b:Building,_ m:Batch,_ h:Double) {
        let shop=b.id==Bazaar.jewels
        let a=shop ? Bazaar.left:Bazaar.join, c=shop ? Bazaar.join:Bazaar.right
        let ground=m.offset
        let f=Front(m,a,c-a)
        let w=distance(a,c)
        m.offset=survey.height((a+c)/2)
        defer {m.offset=ground}
        let view=Front(m,f.point(w/2,shop ? 0.39:0.98),f.u)
        let upper=residential.register(view,5.4,"bazaar/\(b.id)")
        let glass=glazing.register(view,1.54,shop ? "Robert Gatward":"Tim Russ")
        let e=Elevation(f:f,world:self,probe:upper)
        let facade=BazaarFacade(e:e,width:w,glass:glass,id:b.id)
        // The extra 36 cm of the storefront is part of the walking outline.
        var plan=b.points
        for i in plan.indices where abs(dot(plan[i]-a,f.n))<0.015 {plan[i]+=f.n*0.362}
        bazaarPlans[b.id]=plan
        var structure=[(V,V,V,SurfaceKind)]()
        let start=m.vert.count
        f.panel(w/2,0,w,3.02,h+ground-m.offset,shop ? 0xe9e5d9:0x928678)
        if shop {facade.tiledRoof()} else {facade.gable()}
        facade.cases(shop,&structure)
        for i in stride(from:start,to:m.vert.count,by:3) {
            structure.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos),.stone))
        }
        bazaarShell[b.id]=structure
        if shop {facade.jewellery()} else {facade.listings()}
    }
}

private struct BazaarFacade {
    let e:Elevation, width:Double, glass:Int, id:Int
    var f:Front {e.f}
    var m:Batch {e.m}
    let white=0xefece1, cream=0xe9e5d9, blue=0x1f2c51, red=0x9b4832, slate=0x514f57, dark=0x252326
    func tiledRoof() {
        let w=width
        f.box(w/2,0.122,w,0.25,3.07,5.83,cream)
        let lip=5.81
        m.quad(e.pt(0,0.983,lip),e.pt(w,0.983,lip),e.pt(w,0,6.79),e.pt(0,0,6.79),0x854d3d)
        for x in [0,w] {
            m.tri(e.pt(x,0,lip),e.pt(x,0.983,lip),e.pt(x,0,6.79),cream)
        }
        f.box(w/2,0.936,w+0.07,0.184,5.698,5.838,0x514c46)
        f.box(w/2,0.566,w,0.823,5.66,5.713,cream)
        f.box(w-0.536,0.253,1.062,0.02,3.12,5.704,red)
        for x in [0.09,9.52,w-0.081] {e.downpipe(x,0.32,5.75)}
        for (i,x) in [1.71,5.03,8.38].enumerated() {
            e.window(x,0.269,1.153,i==0 ? 3.78:3.37,i==0 ? 4.92:5.29,3,i==0 ? 3:4,white)
        }
        f.box(1.71,0.306,2.025,0.091,5.016,5.444,0x513a3b)
        f.sign("6½ BAZAAR",1.94,0.303,0.368,5.236,white,1.71)
        for x in Bazaar.dormers {
            // The casement and gable stand proud of the sloping roof.
            let z=0.292
            f.box(x,-0.45,1.048,1.479,6.51,7.571,cream)
            e.window(x,z,1.017,6.625,7.443,4,2,white)
            f.box(x,z+0.008,0.066,0.122,6.6,7.517,white)
            f.box(x,z,1.175,0.233,6.524,6.615,slate)
            m.tri(e.pt(x-0.593,z,7.529),e.pt(x+0.593,z,7.529),e.pt(x,z,8.143),white)
            for s in [-1.0,1.0] {
                let a=x+s*0.619
                m.quad(e.pt(a,0.426,7.485),e.pt(a,-1.7,7.485),e.pt(x,-1.7,8.175),e.pt(x,0.426,8.175),0x854d3d)
                e.strip(P(a,7.471),P(x,8.162),0.435,0.108,white)
            }
        }
        for (a,b) in [(0.04,3.19),(3.22,9.44)] {
            let x=(a+b)/2
            m.quad(e.pt(a,0.34,3.47),e.pt(b,0.34,3.47),e.pt(b,1.45,2.786),e.pt(a,1.45,2.786),blue)
            f.box(x,1.46,b-a,0.069,2.54,2.82,blue)
            f.box(x,1.476,b-a,0.073,2.793,2.846,white)
            f.sign("Robert Gatward Jewellers",b-a-0.16,0.167,1.504,2.667,white,x)
            for side in [a+0.033,b-0.033] {
                f.box(side,0.889,0.048,1.16,2.717,2.775,0x4b4844)
            }
        }
        f.box(4.745,0.323,9.48,0.32,3.42,3.516,blue)
    }
    func gable() {
        let w=width
        func y(_ x:Double)->Double {10.34-abs(x-1.78)*0.851}
        let peak=P(1.78,10.34)
        for s in [0.0,w] {
            let foot=P(s,y(s))
            m.quad(e.pt(s,0.28,3.04),e.pt(peak.x,0.28,3.04),e.pt(peak.x,0.28,peak.y),e.pt(s,0.28,foot.y),0x928678)
            m.quad(e.pt(s,0.415,foot.y),e.pt(s,0,foot.y),e.pt(peak.x,0,peak.y),e.pt(peak.x,0.415,peak.y),slate)
            m.quad(e.pt(s,0,3.04),e.pt(s,0.28,3.04),e.pt(s,0.28,foot.y),e.pt(s,0,foot.y),red)
            let x=s==0 ? 0.155:w-0.155
            f.panel(x,0.309,0.304,3.15,foot.y,red)
            for i in 0..<20 {
                f.panel(s==0 ? 0.32:w-0.32,0.326,0.245,3.24+Double(i)*0.251,3.37+Double(i)*0.251,red)
            }
            e.strip(foot,peak,0.431,0.185,white)
            e.strip(foot+P(0,0.094),peak+P(0,0.094),0.445,0.057,slate)
            for j in 0..<14 {
                let t=(Double(j)+0.4)/14
                let p=foot+(peak-foot)*t
                f.circle(p.x,0.413,p.y-0.115,0.081,white)
                f.circle(p.x,0.423,p.y-0.121,0.028,0x806f60)
            }
        }
        let outline=[P(0.79,0.28),P(1.28,0.965),P(2.64,0.965),P(3.13,0.28)]
        let apex=e.pt(1.915,0.252,9.475)
        for (a,b) in zip(outline,outline.dropFirst()) {
            let p=f.point(a.x,a.y),q=f.point(b.x,b.y)
            let side=Front(m,(p+q)/2,q-p)
            let length=distance(p,q)
            let view=e.world.residential.register(side,5.64,"bay112/\(a.x)")
            let face=Elevation(f:side,world:e.world,probe:view)
            side.panel(0,0,length,3.18,8.697,cream)
            for (low,high) in [(3.72,5.507),(6.37,8.206)] {
                face.window(0,0.023,length-0.107,low,high,length>1 ? 2:1,2,white)
            }
            for y in [3.41,5.71,6.11,8.38,8.58] {
                side.box(0,0.023,length+0.052,0.142,y,y+0.093,white)
            }
            m.tri(v(p,8.654),v(q,8.654),apex,slate)
            for j in 1...8 {
                let t=Double(j)/9
                let start=v(p,8.654)*(1-t)+apex*t
                let end=v(q,8.654)*(1-t)+apex*t
                let step=v(side.n*0.016,0.024)
                m.quad(start,end,end+step,start+step,0x736e66)
            }
        }
        f.box(w/2,0.277,w+0.063,0.61,2.638,3.315,cream)
        f.box(w/2,0.303,w+0.143,0.689,3.294,3.378,0x393336)
        f.panel(w/2,0.593,1.58,2.75,3.212,0x732f39)
        f.sign("TIM RUSS & COMPANY",1.451,0.128,0.601,2.953,white,w/2)
        f.box(0.114,0.761,0.056,1.163,4.257,4.302,dark)
        f.box(0.114,0.9,0.071,0.764,3.529,4.173,0x732f39)
        for sign in [-1.0,1.0] {
            let face=Front(m,f.point(0.114,0.9),f.n*sign)
            face.sign("TIM RUSS",0.647,0.155,0.046,3.878,white)
        }
    }

    // Store windows share the measured glass plane with shot contacts.
    var panes:[(Double,Double)] {
        id==Bazaar.jewels ? [(1.116,2.614),(2.62,4.114),(4.36,5.377),(6.65,7.99),(8.0,9.337)]:
                            [(0.113,1.474),(2.575,width-0.108)]
    }
    func cases(_ shop:Bool,_ shell:inout [(V,V,V,SurfaceKind)]) {
        let low=shop ? 0.621:0.596
        let high=shop ? 2.67:2.581
        f.box(width/2,0.123,width,0.287,high,3.205,white)
        for (a,b) in panes {
            let x=(a+b)/2,w=b-a
            f.box(x,0.157,w+0.026,0.371,-0.47,low,shop ? red:cream)
            f.box(x,0.216,w+0.045,0.384,low-0.063,low+0.011,white)
            f.panel(x,-0.451,w,low,high,shop ? 0x453731:0x28272a)
            f.box(x,-0.053,w,0.8,low,low+0.043,0xbfaf91)
            f.box(x,-0.049,w,0.81,high-0.029,high,0x886b49)
            for dx in [a,b] {
                f.box(dx,0.33,0.074,0.127,low,high,white)
                m.wall(f.point(dx,-0.451),f.point(dx,0.298),low,high,0x665442)
            }
            let pane=Front(m,f.point(x,0.188),f.u)
            e.world.glazing.pane(glass,pane,0,w-0.057,low+0.031,high-0.024)
            let p=e.pt(a,0.362,low),q=e.pt(b,0.362,low)
            let r=e.pt(b,0.362,high),s=e.pt(a,0.362,high)
            shell += [(p,q,r,.glass),(r,s,p,.glass)]
        }
        if shop {
            e.door(0.539,0.095,0.842,2.49,dark)
            e.door(10.24,0.083,1.019,2.423,0x303743)
            f.box(4.235,0.132,0.21,0.392,-0.32,2.68,red)
            f.box(9.46,0.116,0.214,0.435,-0.32,2.74,cream)
            f.box(10.222,0.027,1.435,0.055,0.07,3.169,dark)
            f.box(0.532,0.012,1.144,0.032,0.06,3.161,0x33262b)
            f.arch(10.24,0.181,2.495,0.511,0.397,0.056,white)
            for j in 1...7 {
                let t=Double(j)*Double.pi/8
                e.strip(P(10.24,2.495),P(10.24+0.517*cos(t),2.495+0.396*sin(t)),0.172,0.022,white)
            }
        }
        let x=shop ? 6.01:width/2
        f.box(x,0.061,1.167,0.115,0.17,high,white)
        f.panel(x,0.126,0.854,0.543,2.32,0x2d3034)
        let door=Front(m,f.point(x,-0.032),f.u)
        e.world.glazing.pane(glass,door,0,0.83,0.56,2.29)
        let a=e.pt(x-0.415,0.142,0.56),b=e.pt(x+0.415,0.142,0.56)
        let c=e.pt(x+0.415,0.142,2.29),d=e.pt(x-0.415,0.142,2.29)
        shell += [(a,b,c,.glass),(c,d,a,.glass)]
        f.panel(x,0.141,0.371,0.387,0.471,0x503b28)
        f.box(x+0.373,0.198,0.042,0.084,0.943,1.417,0xc0ad8e)
        f.box(x,0.283,1.179,0.444,-0.112,0.217,0x9c8b7b)
    }

    func jewellery() {
        for (k,pair) in panes.enumerated() {
            let (a,b)=pair
            let x=(a+b)/2,w=b-a
            f.box(x,0.035,w,0.544,1.106,1.161,0xb58a4d)
            for j in 0..<4 {
                let at=a+(Double(j)+0.5)*w/4
                f.box(at,-0.026,0.105,0.132,2.58,2.648,0xffedc2)
                for row in 0...1 {
                    let y=row==0 ? 0.673:1.168
                    let cloth=(k+j+row)%3==1 ? 0x282a31:0xe9dec7
                    f.box(at,0.092,w*0.197,0.171,y,y+0.056,cloth)
                    let style=(3*k+j+2*row)%5
                    let metal=style==3 ? 0xd7d3c7:0xccac67
                    if style==0 || style==3 {
                        f.box(at,0.112,0.055,0.06,y+0.05,y+0.229,style==0 ? 0x78462b:metal)
                        f.circle(at,0.155,y+0.149,0.048,metal)
                        f.circle(at,0.158,y+0.149,0.039,style==0 ? 0xffefd0:0x182b48)
                        e.strip(P(at-0.017,y+0.168),P(at,y+0.149),0.161,0.005,metal)
                        e.strip(P(at,y+0.149),P(at+0.025,y+0.158),0.161,0.005,metal)
                        continue
                    }
                    if style==2 {
                        for i in -1...1 {
                            let centre=at+Double(i)*0.064
                            f.box(centre,0.109,0.058,0.088,y+0.056,y+0.095,cloth)
                            f.circle(centre,0.156,y+0.111,0.022,metal)
                            f.circle(centre,0.159,y+0.111,0.014,cloth)
                            f.circle(centre,0.161,y+0.133,0.009,0xc0e1e9)
                        }
                        continue
                    }
                    f.box(at,0.082,w*0.163,0.132,y+0.05,y+0.241,cloth)
                    f.circle(at,0.161,y+0.169,0.056,0xccac67)
                    f.circle(at,0.163,y+0.169,0.044,cloth)
                    f.circle(at,0.166,y+0.107,0.015,style==1 ? 0xffe6a1:0x369683)
                }
            }
        }
    }

    func listings() {
        for (a,b) in panes {
            let w=(b-a)/3
            f.box((a+b)/2,0.343,b-a,0.11,2.162,2.215,white)
            for j in 0..<3 {
                let x=a+(Double(j)+0.5)*w
                f.box(x-w/2,0.343,0.046,0.113,2.217,2.591,white)
                for y in [x-w*0.44,x+w*0.44] {f.panel(y,0.182,0.009,0.622,2.136,white)}
                for k in 0..<5 {
                    let y=0.683+Double(k)*0.289
                    let ink=[0x865848,0xd4c0a3,0xba866b,0xe2d6c1][(j+k)%4]
                    f.panel(x,0.135,w*0.89,y,y+0.259,white)
                    f.panel(x,0.143,w*0.811,y+0.073,y+0.234,0x829eaa)
                    f.panel(x,0.152,w*0.65,y+0.082,y+0.169,ink)
                    let pitch=(j+2*k)%3==1 ? 0.045:0.021
                    m.tri(e.pt(x-w*0.36,0.158,y+0.166),e.pt(x+w*0.36,0.158,y+0.166),e.pt(x,0.158,y+0.166+pitch),0x684338)
                    for dx in [-0.185,0.185] {f.panel(x+dx*w,0.16,0.048,y+0.122,y+0.153,0x384043)}
                    f.panel(x,0.161,w*0.81,y+0.073,y+0.097,0x657747)
                    f.panel(x,0.145,w*0.6,y+0.027,y+0.041,0x604e4a)
                }
            }
        }
    }
}
