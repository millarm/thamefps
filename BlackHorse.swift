import Foundation
import simd

/// OSM way 587863718. Positive x follows Cornmarket towards the bank.
/// On the return along Rooks Lane, depth increases away from Cornmarket.
enum BlackHorse {
    static let id=587863718, corner=P(81.23,112.73), end=P(70.89,107.88)
    static let width=distance(corner,end), u=normalize(end-corner), n=P(-u.y,u.x)
    static let bays=[2.17,4.81,7.51,10.14]
    static let entry=4.81, opening=0.635, signX=6.86
    static func at(_ x:Double,_ z:Double)->P {corner+u*x+n*z}

    // Resolve the street hip and the long perpendicular ridge separately.
    // Split the actual plan, including the step alongside the rear court.
    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let plan=town.buildings.first{$0.id==id}!.points
        precondition(plan.first==corner && plan.last==end)
        let old=roofs[id]!, ground=survey.height(plan.reduce(P.zero,+)/Double(plan.count))
        func x(_ p:V)->Double {dot(P(p.x,p.y)-corner,u)}
        func d(_ p:V)->Double {dot(corner-P(p.x,p.y),n)}
        let mesh=old.sectioned([3.35,6.7,13,16,21.8,23.5,26.8],axis:d)
            .sectioned([3.35,4.28,6.7,8.1],axis:x)
            .sectioned([0],axis:{x($0)-d($0)})
            .sectioned([6.7],axis:{x($0)+d($0)})
        let datum=survey.height(at(width/2,0))-ground-old.base
        let vertices=mesh.vertices.map { p -> V in
            let a=x(p), depth=d(p)
            let front=7.21-abs(depth-3.35)*0.49
            let lane=7.21-abs(a-3.35)*0.49
            let back=7.69-abs(a-4.28)*0.76
            let lean=max(2.84,3.55-max(0,a-7)*0.16)
            // The plane nearest the corner governs the outside hip.
            // Behind both ridges the higher plane forms the inside valley.
            let cross:Double
            if depth<3.35 {cross=a<3.35 ? min(front,lane):front}
            else {cross=a<3.35 ? lane:max(front,lane)}
            let turn=min(1,max(0,(depth-13)/3))
            let pitched=cross+(back-cross)*turn
            let wing=max(lean,pitched-max(0,a-6.7)*0.28*min(1,max(0,(depth-5)/2)))
            let shed=max(2.61,4.38-abs(a-4.28)*0.71)
            let fade=min(1,max(0,(depth-21.8)/1.7))
            let rise=wing+(shed-wing)*fade
            return V(p.x,p.y,max(0,rise+datum))
        }
        roofs[id]=Roof(kind:old.kind,base:old.base,vertices:vertices,faces:mesh.faces,edges:mesh.edges)
    }

    static func check(_ world:World) throws {
        let b=world.town.buildings.first{$0.id==id}!
        let roof=world.roofs[id]!, mid=at(width/2,0)
        let y=world.survey.height(mid)
        func require(_ condition:Bool,_ line:Int = #line) {
            if !condition {print("Black Horse geometry mismatch at line",line);fatalError()}
        }
        for i in 0...21 {
            let p=at(0.35+Double(i)*0.504,0.87)
            require(world.clear(p) && world.streetRise(p)>0.12)
        }
        for i in 0...92 {
            let p=at(-0.49,-0.5*Double(i))
            require(world.clear(p) && world.streetRise(p)>0.12)
        }
        for x in bays {
            let ray=world.contact(v(at(x+0.12,2),y+4.24),v(at(x+0.12,-1),y+4.24))!
            require(ray.material == .glass && abs(dot(P(ray.point.x,ray.point.z)-corner,n)-0.06)<0.005)
        }
        require(signX+0.065 < bays[2]-0.495)
        let hood=at(bays[1],0.56)
        let hit=world.contact(v(hood,y+5),v(hood,y+1))!
        require(abs(hit.point.y-y-3.01)<0.01)
        // A ray must pass through the old wall plane to reach the door.
        for (x,height,depth,kind) in [(0.0,1.15,-0.3135,SurfaceKind.wood),
                                      (0.0,1.86,-0.302,.glass),
                                      (0.0,0.29,0.103,.stone),
                                      (0.0,1.323,-0.249,.metal),
                                      (0.724,1.49,0.187,.metal),
                                      (0.466,1.223,-0.207,.metal),
                                      (0.78,1.21,0.117,.wood),
                                      (1.42,1.37,0.0,.stone)] {
            let start=at(entry+x,2), end=at(entry+x,-0.6)
            let contact=world.contact(v(start,y+height),v(end,y+height))!
            let measured=dot(P(contact.point.x,contact.point.z)-corner,n)
            print("Black Horse entrance",x,height,measured,contact.material)
            require(contact.material==kind && abs(measured-depth)<0.004)
        }
        let crest=at(8.43,-3.35)
        let ridge=world.contact(v(crest,y+12),v(crest,y+3))!
        // The vertical trace hits the rounded cap before the tile planes.
        print("Black Horse ridge cap height",ridge.point.y-y)
        require(abs(ridge.point.y-y-7.318)<0.01)
        let slope=at(8.43,-2.85)
        let tile=world.contact(v(slope,y+12),v(slope,y+3))!
        require(abs(tile.point.y-y-6.965)<0.015)
        struct Profile:Encodable {let vertices:[V], faces:[Int], base:Double, eye:Double}
        let floor=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))+world.survey.datum
        let profile=Profile(vertices:roof.vertices,faces:roof.faces,base:floor+roof.base,
                            eye:world.survey.height(at(5.71,13.4))+1.67-y)
        try JSONEncoder().encode(profile).write(to:URL(fileURLWithPath:"build/horse-roof.json"))
        print("Checked the Black Horse hip, entrance hood, four sash bays and both pavements")
    }
}

extension World {
    func blackHorse(_ b:Building,_ m:Batch,_ h:Double) {
        let render=0xe9e5d9, green=0x505953, dark=0x272927, white=0xecebe3
        let w=BlackHorse.width, ground=m.offset
        let f=Front(m,BlackHorse.corner,BlackHorse.u)
        let side=Front(m,BlackHorse.corner,BlackHorse.n)
        roofs[b.id]!.draw(m,h,0x854d3d,render)
        let door=BlackHorse.entry, half=BlackHorse.opening
        for (a,c) in edges(b.points) where a != BlackHorse.end {m.wall(a,c,-1.15,h,render)}
        m.offset=survey.height(f.point(w/2,0))
        let frontView=Front(m,f.point(w/2,0.55),f.u)
        let laneView=Front(m,side.point(-7,0),side.u)
        let e=Elevation(f:f,world:self,probe:residential.register(frontView,4.25,"horse/front"))
        let lane=Elevation(f:side,world:self,probe:residential.register(laneView,3.6,"horse/lane"))
        var start=m.vert.count
        func collect(_ kind:SurfaceKind) {
            for j in stride(from:start,to:m.vert.count,by:3) {
                horseShell.append((V(m.vert[j].pos),V(m.vert[j+1].pos),V(m.vert[j+2].pos),kind))
            }
            start=m.vert.count
        }
        let left=door-half, right=door+half
        f.panel(left/2,0,left,-1.15,h+ground-m.offset,render)
        f.panel((right+w)/2,0,w-right,-1.15,h+ground-m.offset,render)
        f.panel(door,0,2*half,2.69,h+ground-m.offset,render)
        f.box(door,-0.15,2*half,0.506,-0.43,0.388,green)
        f.box(door,-0.15,2*half,0.539,0.388,0.416,0x89857a)
        f.box(door,-0.154,2*half,0.348,2.66,2.703,green)
        for x in [left,right] {
            m.wall(f.point(x,-0.365),f.point(x,0),0.38,2.69,green)
        }
        func band(_ face:Front,_ a:Double,_ b:Double,_ top:Double) {
            let x=(a+b)/2, width=b-a
            if a==0 {
                face.box(left/2,0.013,left,0.046,-0.42,0.625,green)
                face.box((right+w)/2,0.013,w-right,0.046,-0.42,0.625,green)
            } else {face.box(x,0.013,width,0.046,-0.42,0.625,green)}
            face.box(x,0.068,width,0.142,top-0.18,top-0.075,dark)
            face.rod(face.pos(a,0.166,top-0.07),face.pos(b,0.166,top-0.07),0.073,dark,10)
            for i in 0..<Int(width/0.43) {
                face.box(a+0.25+Double(i)*0.43,0.115,0.064,0.206,top-0.224,top-0.133,green)
            }
        }
        band(f,0,w,5.57)
        band(side,-13,0,5.47)
        for x in [-12.95,-3.82] {
            side.rod(side.pos(x,0.092,0.0),side.pos(x,0.092,5.42),0.044,green,8)
        }
        for x in [0.43,w-0.17] {f.rod(f.pos(x,0.104,-0.1),f.pos(x,0.104,5.47),0.054,green,10)}
        f.box(4.66,0.078,7.27,0.186,2.95,3.075,green)
        f.box(4.66,0.106,7.31,0.229,3.074,3.134,dark)
        side.rod(side.pos(-15,0.058,3.04),side.pos(0,0.058,3.04),0.036,dark)
        f.rod(f.pos(3.35,-3.35,7.218),f.pos(w,-3.35,7.218),0.105,0x885137,10)
        f.rod(f.pos(3.35,-3.35,7.218),f.pos(3.35,-12.95,7.218),0.105,0x885137,10)
        f.rod(f.pos(0,0,5.568),f.pos(3.35,-3.35,7.218),0.112,0xa26b46,10)
        e.chimney(5.55,-4.76,5.27,8.02,2)
        e.chimney(2.1,-13.6,5.11,7.86,1)
        collect(.stone)
        func window(_ elevation:Elevation,_ x:Double,_ width:Double,_ bottom:Double,_ top:Double,_ cols:Int,_ upper:Bool) {
            let face=elevation.f
            elevation.window(x,0.048,width,bottom,top,cols,upper ? 4:1,white,white,display:upper ? .home:.restaurant)
            face.box(x,0.123,width+0.19,0.212,bottom-0.102,bottom-0.01,green)
            if !upper {
                face.box(x,0.12,width+0.146,0.18,top,top+0.088,dark)
                // Narrow dark glazing bars within each pale casement.
                for j in 0..<cols {
                    let centre=x+width*((Double(j)+0.5)/Double(cols)-0.5)
                    face.panel(centre,0.111,0.017,bottom+0.04,top-0.058,dark)
                }
                for j in 1...4 {
                    let y=bottom+(top-bottom)*Double(j)/5
                    face.panel(x,0.11,width-0.143,y-0.009,y+0.009,dark)
                }
                for i in 1..<cols {
                    face.box(x+width*(Double(i)/Double(cols)-0.5),0.112,0.083,0.084,bottom,top,white)
                }
            }
        }
        for x in BlackHorse.bays {window(e,x,0.99,3.73,5.12,4,true)}
        for x in [2.17,7.51,10.14] {window(e,x,x>9 ? 0.99:1.75,1.08,2.56,x>9 ? 2:3,false)}
        for x in [-4.65,-7.51,-11.45] {
            window(lane,x,0.95,3.7,5.04,4,true)
            window(lane,x,0.97,1.07,2.49,2,false)
        }
        collect(.glass)
        // Recessed painted door with nine glazed lights and two fielded panels.
        let paint=0x202523, brass=0xb69859
        f.box(door,0.036,1.56,0.145,2.574,2.704,green)
        f.box(door,-0.352,1.273,0.077,0.412,2.67,paint)
        for sign in [-1.0,1.0] {
            f.box(door+sign*0.571,-0.303,0.126,0.089,0.41,2.66,0x191d1b)
            let x=door+sign*0.237
            f.box(x,-0.304,0.413,0.034,0.507,1.209,0x141716)
            f.box(x,-0.286,0.352,0.026,0.541,1.175,paint)
            f.box(door+sign*0.724,0.046,0.185,0.142,0.13,2.77,green)
            f.box(door+sign*0.735,0.059,0.208,0.173,0.14,0.649,green)
            f.box(door+sign*0.78,0.082,0.186,0.194,2.604,2.72,dark)
        }
        for (z,w,depth,bottom,top,colour) in [
            (0.44,2.02,0.96,2.687,2.736,dark),
            (0.44,1.965,0.944,2.735,2.849,green),
            (0.44,2.01,0.976,2.848,2.88,dark),
            (0.44,2.08,1.016,2.879,2.962,green),
            (0.44,2.14,1.046,2.961,3.01,dark)] {
            f.box(door,z,w,depth,bottom,top,colour)
        }
        for i in [-1,1] {
            f.box(door+Double(i)*0.157,-0.29,0.027,0.041,1.438,2.48,paint)
        }
        for y in [1.435,1.781,2.127,2.473] {f.box(door,-0.29,0.974,0.05,y-0.017,y+0.017,paint)}
        collect(.wood)
        f.panel(door,-0.302,0.944,1.435,2.473,0x41494b)
        collect(.glass)
        f.box(door,-0.281,0.263,0.064,1.282,1.355,brass)
        f.panel(door,-0.246,0.217,1.292,1.308,0x39362b)
        f.rod(f.pos(door+0.466,-0.31,1.223),f.pos(door+0.466,-0.207,1.223),0.042,brass,12)
        f.box(door+0.724,0.145,0.105,0.079,1.413,1.755,dark)
        for y in [1.49,1.667] {f.circle(door+0.724,0.187,y,0.035,brass)}
        collect(.metal)
        for sign in [-1.0,1.0] {
            let x=door+sign*0.78
            for i in 0..<12 {
                func pt(_ j:Int)->V {
                    let t=Double(j)*Double.pi/24
                    return f.pos(x,0.75-0.62*cos(t),2.045+0.66*sin(t))
                }
                f.rod(pt(i),pt(i+1),0.064,green,7)
            }
            f.box(door+sign*1.14,0.086,0.36,0.101,1.48,1.986,dark)
            f.panel(door+sign*1.14,0.145,0.293,1.53,1.946,0xe7dfca)
        }
        lane.door(-9.24,0.044,0.96,2.49,green)
        collect(.wood)
        f.plainHip(w,false)
        side.plainHip(13,true)
        // The lane sign, hanging board and flowers are small finish details.
        for i in 0..<6 {
            let y=1.606+Double(i)*0.053
            for x in [door-1.14,door+1.14] {
                f.panel(x,0.15,i==5 ? 0.16:0.226,y,y+0.012,0x746451)
            }
        }
        side.panel(-1.54,0.095,1.02,1.41,1.64,dark)
        side.sign("ROOKS LANE",0.931,0.143,0.103,1.528,white,-1.54)
        for (label,x,y) in [("THE",-3.03,4.86),("BLACK",-2.24,4.30),("HORSE",-1.38,3.72)] {
            side.sign(label,1.38,0.32,0.11,y,0x423e35,x)
        }
        let bracket=BlackHorse.signX
        f.box(bracket,0.04,0.109,0.118,4.76,5.385,dark)
        // The paired narrow picture lights hang clear of both faces.
        for sign in [-1.0,1.0] {
            let lamp=bracket+sign*0.213
            f.rod(f.pos(bracket,0.15,4.696),f.pos(lamp,0.15,4.696),0.014,dark)
            f.rod(f.pos(lamp,0.15,4.696),f.pos(lamp,1.291,4.696),0.025,dark)
            f.box(lamp,0.742,0.052,0.985,4.67,4.684,0xcac5b9)
        }
        f.rod(f.pos(bracket,0,4.96),f.pos(bracket,1.46,4.96),0.034,dark)
        f.rod(f.pos(bracket,0.065,5.41),f.pos(bracket,1.38,4.96),0.025,green)
        for z in [0.26,1.28] {f.rod(f.pos(bracket,z,4.68),f.pos(bracket,z,4.97),0.017,dark)}
        f.box(bracket,0.77,0.103,1.22,3.44,4.75,dark)
        for sign in [-1.0,1.0] {
            let board=Front(m,f.point(bracket,0.77),f.n*sign)
            board.panel(0,0.056,1.137,3.48,4.706,0xb7b455)
            board.sign("BLACK HORSE",1.034,0.127,0.063,3.683,white)
            board.horseMark()
        }
        // Four wrought-iron scrolls sit above the projecting board.
        for j in 0..<4 {
            let z=0.18+Double(j)*0.377
            let y=5.39-0.325*z
            func curl(_ k:Int)->V {
                let t=Double(k)/22, r=0.142-0.119*t, a=t*7.7
                return f.pos(bracket,z+r*sin(a),y+0.14-r*cos(a))
            }
            for k in 0..<22 {f.rod(curl(k),curl(k+1),0.014,green,5)}
        }
        for x in [0.98,3.32,6.37,8.68] {
            f.rod(f.pos(x,0,2.52),f.pos(x,0.23,2.52),0.019,dark,6)
            f.rod(f.pos(x,0.23,2.44),f.pos(x,0.23,2.54),0.072,dark,10)
            f.rod(f.pos(x,0.23,2.382),f.pos(x,0.23,2.44),0.049,0xecd9ba,10)
        }
        for x in [2.17,7.51] {
            f.box(x,0.208,1.82,0.32,0.929,1.112,0x343936)
            for j in 0..<8 {f.flowers(x-0.765+Double(j)*0.22,0.246,1.116,j)}
        }
        for (face,x) in [(f,0.56),(f,3.54),(f,9.17),(f,11.31),(side,-0.68)] {
            face.horseBasket(x,Int(abs(x)*18))
        }
        m.offset=ground
    }
}

private extension Front {
    // Propagate courses across the two street-facing slopes. Each course
    // terminates at the diagonal hip and has an exposed lower edge.
    func plainHip(_ length:Double,_ lane:Bool) {
        let palette=[0x724935,0x825640,0x684431,0x80503b,0x8c5a43,0x93664b,0x64503b]
        let step=3.35/34, pitch=0.49
        func pt(_ x:Double,_ d:Double,_ lift:Double)->V {
            let span=max(d,x)
            return pos(lane ? -span:span,-d,7.21+(d-3.35)*pitch+lift)
        }
        for row in 0..<34 {
            let d=Double(row)*step, back=d+step+0.002
            for i in 0...Int(length/0.173)+1 {
                let x=(Double(i)-0.5*Double(row%2))*0.173
                let l=x+0.0015, r=min(length,x+0.171)
                if r<=d || l>=r {continue}
                let seed=i*739+row*2791+i*row*73
                let lift=0.025+Double(seed%9)*0.0007
                let a=pt(l,d,lift), b=pt(r,d,lift)
                let c=pt(r,back,0.008), q=pt(l,back,0.008)
                let colour=palette[(seed^(seed>>4))%palette.count]
                m.quad(a,b,c,q,colour)
                m.quad(pt(l,d,0),pt(r,d,0),b,a,0x432d24)
            }
        }
    }

    /// Reared forelegs, arched neck and trailing tail, drawn in sign space.
    func horseMark() {
        let ink=0x202923
        func patch(_ ring:[P]) {
            let c=ring.reduce(P.zero,+)/Double(ring.count)
            func p(_ q:P)->V {pos(q.x,0.07,4.15+q.y)}
            for (a,b) in edges(ring) {m.tri(p(c),p(a),p(b),ink)}
        }
        patch([P(-0.2,0.09),P(-0.07,0.14),P(0.10,0.086),P(0.18,0.032),
               P(0.182,-0.063),P(0.104,-0.124),P(-0.024,-0.085),P(-0.154,-0.065)])
        patch([P(-0.21,0.282),P(-0.133,0.314),P(-0.035,0.245),P(0.028,0.10),
               P(-0.124,-0.057),P(-0.206,0.037),P(-0.178,0.183)])
        patch([P(-0.193,0.29),P(-0.294,0.215),P(-0.337,0.15),P(-0.301,0.122),
               P(-0.202,0.165),P(-0.127,0.218),P(-0.206,0.368)])
        func stroke(_ line:[P],_ thickness:Double) {
            for (a,b) in zip(line,line.dropFirst()) {
                let t=normalize(P(a.y-b.y,b.x-a.x))*thickness
                patch([a-t,a+t,b+t,b-t])
            }
        }
        stroke([P(-0.146,0.028),P(-0.305,0.007),P(-0.326,-0.112)],0.022)
        stroke([P(-0.09,-0.03),P(-0.235,-0.078),P(-0.21,-0.183)],0.019)
        stroke([P(0.104,-0.05),P(0.04,-0.158),P(0.135,-0.293)],0.025)
        stroke([P(0.15,0),P(0.191,-0.138),P(0.265,-0.266)],0.02)
        stroke([P(0.13,0.032),P(0.239,0.061),P(0.301,-0.058),P(0.366,-0.098)],0.026)
    }
}

extension Front {
    func horseBasket(_ x:Double,_ seed:Int) {
        let iron=0x383633
        rod(pos(x,0,2.963),pos(x,0.574,2.963),0.014,iron)
        rod(pos(x,0.05,2.737),pos(x,0.413,2.963),0.012,iron)
        let centre=pos(x,0.513,2.295)
        func rim(_ i:Int,_ j:Int)->V {
            let angle=Double(i)*Double.pi/10
            let radius=[0.107,0.138,0.167,0.187,0.202,0.215,0.218][j]
            return centre+v(u*cos(angle)+n*sin(angle),0)*radius+V(0,0.037*Double(j),0)
        }
        for i in 0..<20 {
            for j in 0..<6 {
                let colour=[0x865027,0xb07439,0x995c2e,0xc3894a][(j+2*i+seed)%4]
                m.quad(rim(i,j),rim(i+1,j),rim(i+1,j+1),rim(i,j+1),colour)
            }
            rod(rim(i,6),rim(i+1,6),0.012,0x885631,5)
            m.tri(centre,rim(i,0),rim(i+1,0),0x6d4527)
        }
        for i in [0,7,13] {rod(pos(x,0.513,2.963),rim(i,6),0.007,iron,5)}
        for j in 0..<3 {
            let a=Double(j)*2.094
            flowers(x+0.076*cos(a),0.513+0.076*sin(a),2.509,seed+7*j)
        }
    }
    func flowers(_ x:Double,_ z:Double,_ y:Double,_ seed:Int) {
        for j in 0..<23 {
            let a=Double(j+seed)*2.39996, d=v(u*sin(a)+n*cos(a),0)
            let tip=pos(x,z,y)+d*(0.107+Double(j%5)*0.026)+V(0,0.053+0.085*sin(a*5),0)
            let stem=pos(x,z,y-0.043), w=cross(d,V(0,0.053,0))
            let ink=[0x495b27,0x6a7735,0x304320][j%3]
            m.quad(stem,tip-w,tip+d*0.074,tip+w,ink)
            if j%3 != 0 {
                let tint=[0xe8c05c,0xcc4571,0xf5ebca,0x952447][(j+seed)%4]
                rod(tip,tip+d*0.058,0.031,tint,5)
            }
        }
    }
}
