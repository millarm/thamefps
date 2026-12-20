import SceneKit
import simd

/// Local east/south axes from the four slopes of each LiDAR roof.
/// The last two dimensions are the ridge level (ODN) and pitch gradient.
struct Office {
    static let blocks=[
        Office(5,720.142,866.180,0.23024,83.565,0.4142),
        Office(3,712.724,897.931,0.23257,84.135,0.4153),
        Office(1,702.541,941.391,0.23109,83.900,0.4165)
    ]
    let unit:Int, centre:P, u:P, n:P, ridge:Double, slope:Double
    let half=13.96, depth=7.46
    var id:Int {220455262-unit/2}
    init(_ first:Int,_ x:Double,_ z:Double,_ angle:Double,_ y:Double,_ pitch:Double) {
        unit=first; centre=P(x,z); u=P(cos(angle),sin(angle)); n=P(-u.y,u.x)
        ridge=y; slope=pitch
    }
    func front(_ x:Double,_ z:Double)->P {centre+u*x+n*(depth+z)}
    func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let i=town.buildings.firstIndex{$0.id==id}!
        let pts=[front(-half,-2*depth),front(half,-2*depth),front(half,0),front(-half,0)]
        let rise=depth*slope, eave=ridge-survey.datum-survey.height(centre)-rise
        town.buildings[i]=Building(id:id,name:town.buildings[i].name,points:pts,height:eave+rise)
        var vertices=pts.map{V($0.x,$0.y,0)}
        for p in [centre-u*(half-depth),centre+u*(half-depth)] {vertices.append(V(p.x,p.y,rise))}
        roofs[id]=Roof(kind:"hip",base:eave,vertices:vertices,
            faces:[0,1,5,0,5,4,1,2,5,2,3,4,2,4,5,3,0,4],edges:[0,1,1,2,2,3,3,0])
    }
}

extension World {
    func officeWall(_ office:Office,_ f:Front,_ width:Double,_ h:Double) {
        let long=width>20, main=f.n.y>0.9, split=office.unit==5
        let side=main ? "front":long ? "back":f.n.x<0 ? "west":"east"
        let frame=0x652f3b, dark=0x392c2b, half=width/2
        let floor=survey.height(office.front(0,0.6))-f.m.offset
        let belt=floor+2.72
        f.panel(0,0.009,width,floor-0.44,floor+0.15,0x99553c)
        f.panel(0,0.012,width,belt,belt+0.2,0x984f3b)
        let courses=Int(width/0.106)
        for i in 0..<courses {
            f.panel(-half+Double(i)*width/Double(courses),0.015,0.009,belt,belt+0.2,0xc78e74)
        }
        let lip=h-0.31
        f.box(0,0.35,width+1.40,0.7,lip-0.11,lip,0x65554a)
        f.box(0,0.715,width+1.44,0.095,lip-0.08,lip+0.03,dark)
        func edge(_ x:Double,_ z:Double,_ y:Double)->V {v(f.point(x,z),y)}
        f.m.quad(edge(-half,0,h),edge(-half-0.7,0.7,lip),edge(half+0.7,0.7,lip),edge(half,0,h),0x494850)
        let probes=[-1.0,1.0].map { s in
            residential.register(Front(f.m,f.point(s*half*0.52,0),f.u),3.35,"office/\(office.unit)/\(side)/\(s)")
        }
        func window(_ x:Double,_ w:Double,_ panes:Int,_ low:Double,_ high:Double,_ door:Bool=false) {
            let step=w/Double(panes), probe=probes[x<0 ? 0:1]
            f.box(x,0.026,w+0.09,0.07,low-0.03,high+0.04,dark)
            f.box(x,0.093,w+0.13,0.19,low-0.053,low+0.022,frame)
            f.box(x,0.082,w+0.05,0.06,high-0.052,high+0.01,frame)
            for i in 0...panes {
                let left=x-w/2+Double(i)*step
                f.box(left,0.09,0.068,0.085,low,high,frame)
                if i==panes {continue}
                let cx=left+step/2
                f.panel(cx,0.066,step-0.05,low,high,0x394754)
                windows.add(residential.probes[probe],probe,f,cx,step-0.061,low+0.02,high-0.046,
                    Int((cx+20)*100)+office.unit+Int(low*20),inset:0.073,office:true)
            }
            if door {
                for y in [0.79,2.1] {f.box(x,0.107,w,0.087,low+y,low+y+0.07,frame)}
                for s in [-1.0,1.0] {f.box(x+s*0.077,0.171,0.035,0.096,low+0.87,low+1.15,0xb7b8ad)}
            }
        }
        let drain=long ? (split ? 6.96:6.27):0
        for x in long ? [-drain,drain]:[0] {
            f.box(x,0.09,0.096,0.099,floor-0.4,lip,dark)
            f.box(x,0.38,0.103,0.67,lip-0.18,lip-0.08,dark)
            for y in [0.27,3.54,5.97] {f.box(x,0.09,0.135,0.145,y,y+0.05,0x54423a)}
        }
        for s in [-1.0,1.0] {
            if !long {
                for d in [1.56,4.95] {
                    window(s*d,0.79,1,floor+0.94,belt-0.04)
                    window(s*d,0.79,1,h-2.17,h-0.78)
                }
                continue
            }
            let upper=split ? [1.52,4.88,9.04,12.4]:[1.28,4.24,7.69,11.21]
            for (i,d) in upper.enumerated() {
                let count=(split ? i==0 || i==3:i>=1) ? 3:2
                let head=min(floor+6.37,h-0.71)
                window(s*d,0.82*Double(count)-0.07,count,head-1.36,head)
            }
            let lower=split ? [1.92,3.96,9.96,12.0]:[5.24,6.97,8.70,10.43,12.16]
            for d in lower {window(s*d,0.78,1,floor+0.94,belt-0.05)}
            for d in split ? [5.82,8.10]:[1.83] {
                window(s*d,main ? (split ? 1.65:2.48):1.03,main ? (split ? 2:3):1,floor+0.035,belt-0.03,true)
            }
            if !main {continue}
            let numbers=split ? [4.57,9.38]:[8.02]
            for (i,d) in numbers.enumerated() {
                let number=office.unit+(split ? (s<0 ? 1-i:2+i):(s<0 ? 0:1))
                f.sign(String(number),0.54,0.82,0.058,belt+0.78,0x165ca2,s*d)
            }
            if !split && s>0 {
                f.box(4.36,0.083,0.4,0.16,floor+0.38,floor+0.97,0x53463f)
                f.box(4.36,0.15,0.36,0.08,floor+0.4,floor+0.94,0xddd8c6)
                f.box(4.55,0.057,0.035,0.046,floor+0.17,belt,0x64574c)
                f.box(5.42,0.057,1.77,0.046,floor+0.16,floor+0.198,0x64574c)
            }
            let light=s*(split ? 5.76:6.01)
            f.box(light,0.09,0.21,0.18,3.19,3.39,dark)
            f.box(light,0.15,0.163,0.143,3.22,3.37,0xf5ebca)
        }
    }

    func officeCanopy(_ block:Office) {
        let base=survey.height(block.front(0,0.6))
        parkMesh(block.front(0,0),block.u) { f in
            f.m.offset=base
            let metal=0x43332e
            for x in [-2.89,0,2.89] {
                f.box(x,1.87,0.106,0.106,-0.23,2.91,metal)
                f.box(x,1.87,0.143,0.143,-0.22,0.12,0x514b44)
                barrier(f.point(x-0.04,1.87),f.point(x+0.04,1.87),0.053)
            }
            f.box(0,1.21,6.94,2.42,2.86,2.98,metal)
            f.box(0,2.42,7.02,0.094,2.92,3.03,0x544339)
            // Stepped courses wrap the hips, with a separate cap down each arris.
            for i in 0..<9 {
                let t=Double(i)/9, r=Double(i+1)/9
                func pt(_ s:Double,_ a:Double,_ b:Double,_ y:Double=0)->V {
                    v(f.point(s*3.48*(1-a),b*2.46*(1-a)),3.0+1.48*a+y)
                }
                let tile=[0x554847,0x514f57,0x554847][i%3]
                f.m.quad(pt(-1,t,1),pt(1,t,1),pt(1,r,1,0.036),pt(-1,r,1,0.036),tile)
                f.m.quad(pt(-1,r,1),pt(1,r,1),pt(1,r,1,0.036),pt(-1,r,1,0.036),metal)
                for s in [-1.0,1.0] {
                    f.m.quad(pt(s,r,0),pt(s,r,1),pt(s,r,1,0.036),pt(s,r,0,0.036),metal)
                    f.m.quad(pt(s,t,0),pt(s,t,1),pt(s,r,1,0.036),pt(s,r,0,0.036),tile)
                    f.m.quad(pt(s,t,1,0.018),pt(s,t,0.94,0.08),pt(s,r,0.94,0.08),pt(s,r,1,0.018),0x776157)
                }
            }
        }
    }
}

extension World {
    func officeCourt(_ b:Office) {
        let p=b.front
        func strip(_ l:Double,_ r:Double,_ a:Double,_ z:Double,_ h:Double,_ tint:Int) {
            surface([p(l,a),p(l,z),p(r,z),p(r,a)],h,tint)
        }
        strip(14.03,20,-14.9,6.6,0.038,0x89935a)
        if b.unit != 5 {officeCanopy(b)}
        if b.unit==1 {
            strip(-13.95,13.95,0,3.54,0.035,0x98675a)
            return
        }
        strip(-14,14,0,1.36,0.036,0x89935a)
        strip(-14,14,1.36,6.21,0.033,0x797977)
        strip(-14,14,1.3,1.43,0.051,0x978e7e)
        strip(-14,14,6.18,6.28,0.05,0x978e7e)
        strip(-15.53,14.4,6.29,10.68,0.077,0x98675a)
        for s in [-1.0,1.0] {
            let start=b.unit==5 ? s*6.92:0.0
            let path=b.unit==5 ? 2.11:3.26
            if b.unit==5 || s>0 {strip(start-path,start+path,0,6.29,0.056,0x98675a)}
            for i in 0...4 {
                let x=s*(b.unit==5 ? 2.14+Double(i)*2.65:3.29+Double(i)*2.53)
                if abs(x-start)<path {continue}
                ribbon(p(x,1.44),p(x,6.16),0.093,0.052,0xe1dfd3)
                ribbon(p(x-0.23,6.11),p(x+0.23,6.11),0.089,0.052,0xe1dfd3)
            }
        }
        if b.unit==3 {
            strip(-15.42,-13.21,0,6.27,0.045,0x89935a)
            // Painted wheelchair symbol in the first bay east of the canopy.
            func mark(_ x:Double,_ z:Double)->P {p(4.56+x,5.18+z)}
            func line(_ a:P,_ c:P) {ribbon(a,c,0.095,0.054,0xdec575)}
            var prev=mark(-0.04,0.51)
            for i in 1...19 {
                let t=Double(i)*Double.pi/12
                let q=mark(-0.04-0.39*sin(t),0.12+0.39*cos(t))
                line(prev,q); prev=q
            }
            line(mark(-0.08,-0.41),mark(0.01,0.09))
            line(mark(0.01,0.09),mark(0.34,0.09))
            line(mark(0.34,0.09),mark(0.47,0.37))
            line(mark(0.47,0.37),mark(0.61,0.31))
            line(mark(-0.05,-0.14),mark(0.25,-0.14))
            ribbon(mark(-0.19,-0.57),mark(0.02,-0.57),0.21,0.054,0xdec575)
            let pole=p(-14.21,4.87)
            parkMesh(pole,b.u) { f in
                f.box(0,0,0.081,0.081,-0.16,4.94,0x58463a)
                f.box(0,0,0.129,0.129,-0.16,0.43,0x423930)
                func globe(_ i:Int,_ j:Int)->V {
                    let lat=Double(i)*Double.pi/8, angle=Double(j)*Double.pi/6
                    let r=0.246*sin(lat)
                    return v(f.point(r*cos(angle),r*sin(angle)),5.13+0.246*cos(lat))
                }
                for i in 0..<8 {for j in 0..<12 {
                    f.m.quad(globe(i,j),globe(i,j+1),globe(i+1,j+1),globe(i+1,j),0xe8e3cc)
                }}
            }
            barrier(pole-b.u*0.02,pole+b.u*0.02,0.065)
        }
    }
}

func checkOffices() {
    precondition(world.residential.probes.filter{$0.name.hasPrefix("office/")}.count==24)
    for b in Office.blocks {
        let p=b.front, ground=world.survey.height(p(0,0.6))
        let ridge=b.ridge-world.survey.datum
        let hit=world.contact(v(b.centre,ridge+2),v(b.centre,ridge-2))!
        precondition(abs(hit.point.y-ridge)<0.001)
        for x in [-10.0,0,10] {
            let wall=world.contact(v(p(x,0.91),ground+1.6),v(p(x,-0.6),ground+1.6))!
            precondition(distance(wall.point,v(p(x,0),ground+1.6))<0.001)
        }
        if b.unit==5 {continue}
        for x in [-2.89,0,2.89] {
            precondition(!world.clear(p(x,1.87)))
            let post=world.contact(v(p(x,2.72),ground+1.61),v(p(x,1.43),ground+1.61))!
            precondition(distance(post.point,v(p(x,1.923),ground+1.61))<0.001)
        }
        for x in [-1.5,1.5] {
            precondition(world.clear(p(x,1.87)))
            precondition(world.unobstructed(v(p(x,2.72),ground+1.61),v(p(x,0.43),ground+1.61)))
            precondition(!world.unobstructed(v(p(x,1.1),ground+1.61),v(p(x,1.1),ground+4.8)))
        }
    }
    print("Validated three office ridges, six posts, canopy openings and \(world.windows.officeCount) office panes")
}
