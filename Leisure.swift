import Cocoa
import simd

/// X runs to the right in the entrance photograph. Depth runs into the pool hall.
/// Heights in the section schedule are relative to the 73.40 m entrance datum.
enum Leisure {
    static let id=97417352, origin=P(-967.50,163.68), datum=73.40
    static let u=normalize(P(-0.824,0.5667)), inward=P(u.y,-u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+x*u+d*inward}
    // x limits, front and rear depths, heights at the two ends of the span.
    static let sections:[[Double]]=[
        [-20.6,-12.6,1.35,12.7,3.38,4.52],[-15.8,-12.6,22,49,4.08,4.52],
        [-12.6,-5,1.35,49,4.52,5.55],[-5,1,1.35,49,5.55,6.20],
        [1,6,1.35,49,6.20,6.66],[6,12.6,1.35,49,6.66,6.98],
        [1,13,-3.3,1.35,3.95,3.95],[13,16,-5.7,1.35,4,4],
        [16,27,-8.4,1.35,3.88,3.88],[27,39,-8.4,-1.7,3.88,3.88],[39,51,-8.4,1.35,3.88,3.88],
        [12.6,23,1.35,29,6.98,6.92],[12.6,23,29,37.4,3.75,3.75],
        [23,27,1.35,37.4,6.92,8.21],[27,39,1.35,37.4,8.21,8.21],
        [27,39,-1.7,1.35,8.21,8.21],[39,51,1.35,3.8,3.88,3.88],
        [39,51,3.8,37.4,7.56,7.30]]
    static let outline=[at(-20.6,1.35),at(1,1.35),at(1,-3.3),at(13,-3.3),
        at(13,-5.7),at(16,-5.7),at(16,-8.4),at(51,-8.4),at(51,37.4),
        at(12.6,37.4),at(12.6,49),at(-15.8,49),at(-15.8,22),
        at(-12.6,22),at(-12.6,12.7),at(-20.6,12.7)]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let i=town.buildings.firstIndex{$0.id==id}!
        let centre=outline.reduce(P.zero,+)/Double(outline.count)
        let base=datum-survey.datum-survey.height(centre)+3.38
        town.buildings[i]=Building(id:id,name:town.buildings[i].name,points:outline,height:base)
        var points=[V](), faces=[Int](), border=[Int]()
        for s in sections {
            let k=points.count
            for (p,h) in [(at(s[0],s[2]),s[4]),(at(s[1],s[2]),s[5]),
                          (at(s[1],s[3]),s[5]),(at(s[0],s[3]),s[4])] {
                points.append(V(p.x,p.y,h-3.38))
            }
            faces += [k,k+2,k+1,k,k+3,k+2]
        }
        for (a,b) in edges(outline) {
            for p in [a,b] {
                let j=points.indices.filter{points[$0].x==p.x && points[$0].y==p.y}.max{points[$0].z<points[$1].z}!
                border.append(j)
            }
        }
        roofs[id]=Roof(kind:"flat",base:base,vertices:points,faces:faces,edges:border)
    }

    static func check(_ world:World) throws {
        let y=datum-world.survey.datum
        let roof=world.roofs[id]!
        let vertices=roof.vertices.map{V($0.x,$0.y,$0.z+datum+3.38)}
        let triangles=stride(from:0,to:roof.faces.count,by:3).map{Array(roof.faces[$0..<$0+3]).map{vertices[$0]}}
        if CommandLine.arguments.contains("--render") {
            try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/leisure-roof.json"))
        }
        for (x,d,h) in [(0.0,12.0,6.09167),(30,14,8.21),(19,-4,3.88),(44,18,7.45167),(18,33,3.75)] {
            let p=at(x,d)
            let hit=world.contact(v(p,y+11),v(p,y+2))
            precondition(!world.clear(p) && hit != nil && abs(hit!.point.y-y-h)<0.04)
        }
        for (x,d,h,kind) in [(10.45,-3.3,1.44,SurfaceKind.glass),(19.0,-8.4,1.7,.glass),
                             (4.6,-3.3,0.56,.stone),(14.3,-5.7,0.79,.stone)] {
            let hit=world.contact(v(at(x,d-0.7),y+h),v(at(x,d+0.2),y+h))
            precondition(hit?.material==kind,"Leisure contact at \(x) \(String(describing:hit))")
        }
        precondition(world.clear(at(10.4,-5.6)) && !world.clear(at(11.94,-10.3)))
        precondition(world.footing(at(10,-8)) == .stone)
        print("Validated Thame Leisure Centre roof sections, lobby, glazing, forecourt and bench")
    }
}

extension World {
    func leisureGround() {
        let p=Leisure.at
        stoneApron(p(-1,-12.7),p(51.5,-12.7),p(51.5,1.4),p(-1,1.4),0xaba493)
        let a=p(-1,-16.57),b=p(51.5,-16.57)
        ribbon(a,b,8.22,0.061,0x626264,road:true)
        for d in [-12.96,-13.16] {ribbon(p(-1,d),p(51.5,d),0.087,0.088,0xdaba63)}
        for i in 0..<7 {
            let d = -13.49-Double(i)*1.01
            ribbon(p(8.7,d),p(11.9,d),0.50,0.093,0xe3e1d4)
        }
        for x in [11.94,15.92] {barrier(p(x-1,-10.3),p(x+1,-10.3),0.25)}
        for (x,d) in [(12.83,-7.55),(8.32,-11.7),(6.25,-11.7),(8.2,-4.97),(3.4,-4.97),(12.65,-4.97)] {
            barrier(p(x,d),p(x,d),x==8.32 ? 0.19:0.065)
        }
    }

    func leisureCentre(_ m:Batch) {
        let p=Leisure.at, u=Leisure.u
        m.offset=Leisure.datum-survey.datum
        let brick=0x964633, pale=0xe8e5da, zinc=0x56616b, dark=0x293137
        var start=m.vert.count
        func collect(_ kind:SurfaceKind) {
            for j in stride(from:start,to:m.vert.count,by:3) {
                leisureShell.append((V(m.vert[j].pos),V(m.vert[j+1].pos),V(m.vert[j+2].pos),kind))
            }
            start=m.vert.count
        }
        for (i,s) in Leisure.sections.enumerated() {
            let corners=[p(s[0],s[2]),p(s[1],s[2]),p(s[1],s[3]),p(s[0],s[3])]
            let h=[s[4],s[5],s[5],s[4]]
            let top=zip(corners,h).map{v($0,$1)}
            m.quad(top[0],top[1],top[2],top[3],0x758087)
            for j in 0..<4 {
                let k=(j+1)%4
                let tint=(i==6 || (i==0 && j==0)) ? pale:brick
                m.quad(v(corners[j],-2.7),v(corners[k],-2.7),top[k],top[j],tint)
                let lip=v(normalize((corners[j]+corners[k])-(corners[(j+2)%4]+corners[(k+2)%4]))*0.026,0)
                m.quad(top[j]+lip-V(0,0.13,0),top[k]+lip-V(0,0.13,0),
                       top[k]+lip+V(0,0.06,0),top[j]+lip+V(0,0.06,0),zinc)
            }
        }
        collect(.stone)
        func front(_ x:Double,_ d:Double,_ axis:P)->Front {Front(m,p(x,d),axis)}
        func probe(_ f:Front,_ x:Double,_ y:Double,_ name:String)->Int {
            residential.register(Front(m,f.point(x,0),f.u),y,"leisure/"+name,depth:0.62)
        }
        func glass(_ f:Front,_ id:Int,_ x:Double,_ w:Double,_ lo:Double,_ hi:Double,_ count:Int) {
            let pitch=w/Double(count)
            f.box(x,0.055,w+0.12,0.11,lo-0.065,hi+0.065,zinc)
            collect(.metal)
            for j in 0..<count {
                let a=x-w/2+pitch*(Double(j)+0.5)
                f.panel(a,0.123,pitch-0.068,lo,hi,0x263e48)
                windows.add(residential.probes[id],id,f,a,pitch-0.068,lo,hi,j+id,inset:0.132,display:.reception)
            }
            collect(.glass)
        }
        let lobby=front(0,-3.3,u), entrance=probe(lobby,8.8,2,"entry")
        glass(lobby,entrance,4.07,0.88,1.04,2.38,1)
        glass(lobby,entrance,6.56,1.36,1.04,2.50,1)
        glass(lobby,entrance,10.96,2.48,0.09,2.18,2)
        glass(lobby,entrance,7.93,6.02,3.05,3.89,5)
        // Painted block joints and a small wall light by the sliding doors.
        for j in 1...11 {
            let y=Double(j)*0.229
            lobby.panel(8.13,0.006,9.64,y,y+0.009,0xb6b9b4)
            for k in 0..<20 {
                let x=3.45+Double(k)*0.464+Double(j%2)*0.23
                lobby.panel(x,0.006,0.009,y-0.22,y,0xb6b9b4)
            }
        }
        lobby.circle(6.54,0.054,2.666,0.11,0xdedbc8)
        lobby.box(3.21,0.42,0.25,1.12,-0.65,4.59,pale)
        lobby.box(10.96,0.145,2.57,0.09,2.17,2.66,0x27812b)
        lobby.sign("THAME LEISURE CENTRE",2.32,0.27,0.2,2.38,0xffffff,10.96)
        lobby.sign("WELCOME TO",1.3,0.117,0.2,2.58,0xffffff,10.96)
        for x in [10.33,11.59] {lobby.box(x,0.148,1.12,0.04,0.15,0.31,0xb9c3c0)}
        for j in 0..<18 {
            lobby.circle(9.86+Double(j)*0.128,0.155,1.04,0.023,0xd9e4dd)
        }
        for x in [3.4,8.2,12.65] {
            lobby.box(x,1.67,0.107,0.107,-0.4,2.87,dark)
            lobby.rod(lobby.pos(x,1.67,2.29),lobby.pos(x,0.98,2.81),0.044,dark)
        }
        lobby.box(8.14,0.88,9.78,1.86,2.78,2.9,0x929e9f)
        for j in 0...8 {lobby.box(3.39+Double(j)*1.18,0.91,0.06,1.75,2.73,2.79,zinc)}
        lobby.box(8.14,1.83,9.88,0.16,2.74,2.99,zinc)
        lobby.box(7.98,0.12,9.57,0.23,3.92,4.09,zinc)
        collect(.metal)
        let hall=front(0,-8.4,u), ribbonView=probe(hall,32,1.72,"wing")
        for j in 0..<12 {
            let x=16.48+Double(j)*2.85
            glass(hall,ribbonView,x+0.65,2.27,1.46,2.06,2)
            hall.box(x+0.65,0.035,2.84,0.10,2.17,2.34,0xb5ada0)
            if j%3==0 {
                hall.box(x+0.64,0.065,0.49,0.09,2.72,3.08,0xb1b5b4)
                for k in 0..<5 {hall.panel(x+0.64,0.121,0.42,2.75+Double(k)*0.06,2.78+Double(k)*0.06,zinc)}
            }
        }
        hall.box(33.5,0.06,35.04,0.16,3.81,4.01,zinc)
        hall.box(26,0.22,12.4,0.14,2.40,3.55,0xe6e5dd)
        hall.sign("THAME LEISURE CENTRE",10.9,0.68,0.30,2.98,0x487541,26)
        for x in [16.4,23.5,36.4,47.6] {hall.rod(hall.pos(x,0.18,-0.5),hall.pos(x,0.18,3.81),0.068,dark)}
        let corner=front(0,-5.7,u)
        corner.box(14.55,0.02,2.93,0.1,3.92,4.12,zinc)
        glass(corner,ribbonView,14.58,2.16,1.49,2.06,2)
        corner.box(14.55,0.041,2.98,0.08,2.16,2.32,0xc0b5a7)
        corner.box(14.38,0.09,0.47,0.07,2.79,3.12,0xc8cac4)
        for k in 0..<5 {corner.panel(14.38,0.14,0.4,2.81+Double(k)*0.06,2.84+Double(k)*0.06,zinc)}
        let back=front(0,1.35,u)
        back.box(12.15,0.6,0.83,0.49,4.21,4.86,0xc2bdb2)
        back.circle(12.08,0.86,4.53,0.258,dark)
        for j in 0..<7 {back.panel(12.08,0.871,0.42,4.35+Double(j)*0.056,4.37+Double(j)*0.056,zinc)}
        for j in 0..<8 {
            let x=3.5+Double(j)*0.96
            back.box(x,0.09,0.94,0.1,4.0,5.68,0x59656e)
            back.box(x,0.17,0.91,0.083,4.11,5.58,0x456473)
        }
        m.tri(back.pos(10.5,0.04,4.12),back.pos(13,0.04,4.12),back.pos(13,0.04,6.18),0x38596b)
        back.rod(back.pos(10.5,0.09,4.12),back.pos(13,0.09,6.18),0.079,zinc)
        for x in [17.6,18.3] {back.rod(back.pos(x,-1,6.8),back.pos(x,-1,7.87),0.145,zinc)}
        collect(.metal)
        // The tall pool strip is inferred from the surveyed hall and its glazing.
        let pool=front(-15.8,49,-Leisure.inward)
        let poolView=probe(pool,13,1.9,"pool")
        for i in 0..<9 {glass(pool,poolView,1.76+Double(i)*2.84,2.61,-0.63,3.16,2)}
        let rear=front(12.6,49,-u), rearView=probe(rear,13,2.8,"south")
        for i in 0..<9 {glass(rear,rearView,2+Double(i)*3,2.52,0.02,3.25,2)}
        for i in 0..<6 {
            let x=1.5+Double(i)*4.91
            rear.rod(rear.pos(x,0.22,-2.0),rear.pos(x,0.22,3.59),0.073,zinc)
        }
        rear.box(14.2,0.13,28.35,0.31,3.38,3.51,zinc)
        let annex=front(-20.6,1.35,u), annexView=probe(annex,4,1.65,"annex")
        glass(annex,annexView,4,7.05,0.5,2.9,6)
        for (side,wall,w) in [(0,front(51,-8.4,Leisure.inward),46.0),(1,front(51,37.4,-u),38.4)] {
            for j in 0...Int(w/4) {
                let x=Double(j)*4
                wall.box(x,0.055,0.29,0.17,-2.1,side==0 && x<13 || side==1 && x>28 ? 3.84:6.84,brick)
            }
            wall.box(7.4,0.085,2.62,0.16,-1.72,1.92,0x42545b)
            for j in 0..<12 {wall.panel(7.4,0.174,2.5,-0.99+Double(j)*0.23,-0.96+Double(j)*0.23,zinc)}
        }
        collect(.stone)
        leisureFurniture(m)
        collect(.metal)
    }
    private func leisureFurniture(_ m:Batch) {
        let p=Leisure.at, u=Leisure.u
        let steel=0x32383c, green=0x469529
        func base(_ x:Double,_ d:Double)->Front {
            let a=p(x,d)
            m.offset=survey.height(a)+0.137
            return Front(m,a,u)
        }
        let board=base(12.83,-7.55)
        board.rod(board.pos(0,0,0),board.pos(0,0,4.31),0.075,0x596068)
        board.box(0,0.12,1.28,0.10,2.22,4.39,green)
        for (text,y,h) in [("THAME",4.19,0.174),("LEISURE CENTRE",3.98,0.171),("Gym",3.76,0.13),
                           ("Swimming Pool",3.53,0.13),("Group Exercise",3.30,0.13),
                           ("Sports Hall",3.07,0.13),("Cafe",2.84,0.13)] {
            board.sign(text,1.18,h,0.18,y,0xffffff)
        }
        for x in [11.94,15.92] {
            let seat=base(x,-10.3)
            for s in [-0.62,0.62] {
                seat.rod(seat.pos(s,0,-0.05),seat.pos(s,0,0.46),0.042,steel)
                seat.box(s,0,0.12,0.45,0.385,0.437,steel)
            }
            for j in -5...5 {
                let t=Double(j)*0.043, y=0.46+t*t*0.57
                seat.box(0,t,2.1,0.032,y-0.032,y,steel)
            }
        }
        let bin=base(8.32,-11.7)
        bin.box(0,0,0.37,0.37,0,0.95,green)
        bin.box(0,0,0.29,0.29,0.95,1.08,steel)
        bin.panel(0,0.19,0.22,0.73,0.86,steel)
        let post=base(6.25,-11.7)
        post.rod(post.pos(0,0,0),post.pos(0,0,1.05),0.072,steel,10)
        post.rod(post.pos(0,0,0.89),post.pos(0,0,0.95),0.078,0xe5e4d7,10)
    }
}
