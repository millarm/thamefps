import SceneKit
import simd

/// Existing street range in the Fields letting photograph, before the
/// proposed alterations in P25/S0868/FUL. x increases towards Costa.
enum Cooperative {
    static let store=158796972, north=9100000006, coffee=9100000005
    static let start=HighStreet.lawWidth+HighStreet.dailyWidth+HighStreet.pharmacyWidth
    static let origin=HighStreet.point(start,1.74)
    static let u=normalize(HighStreet.u+HighStreet.n*0.055), n=P(-u.y,u.x)
    static let ranges=[
        Range(id:store,a:0,b:10.46,eave:9.41,run:4.4,peak:11.42,back:7.22,drop:9.73),
        Range(id:store,a:10.46,b:21.75,eave:7.02,run:3.45,peak:10.31,back:7.62,drop:6.55),
        Range(id:north,a:21.75,b:31.85,eave:9.02,run:3.90,peak:10.43,back:7.71,drop:8.26),
        Range(id:coffee,a:34.36,b:42.61,eave:5.34,run:3.15,peak:7.57,back:5.53,drop:5.21)
    ]
    static func point(_ x:Double,_ z:Double)->P {origin+u*x+n*z}
    static func bay(_ x:Double,_ z:Double)->P {
        let along=x+13.34
        return point(along,8.05-along*0.016+z-1.19)
    }
    static func contains(_ id:Int)->Bool {id==store || id==north || id==coffee}
    struct Range {
        let id:Int, a,b,eave,run,peak,back,drop:Double
        var mid:Double {(a+b)/2}
        var width:Double {b-a}
        var shift:Double {id==Cooperative.coffee ? -0.84:0}
        func p(_ x:Double,_ z:Double)->P {Cooperative.point(mid+x,shift+z)}
        var infill:Building {
            let d=id==Cooperative.north ? 10.74:11.74
            let l=width/2
            // The western wall of No. 8 faces the passage to Southern Road.
            let rear=id==Cooperative.north ? P(-51.47,-5.22):p(-l,-d)
            return Building(id:id,name:id==Cooperative.north ? "Funeralcare":"Costa",
                            points:[p(l,0),p(l,-d),rear,p(-l,0)],height:id==Cooperative.north ? 3.8:5.2)
        }
    }
    static func check(_ world:World) {
        let buildings=world.town.buildings+world.highStreetInfill()
        let storePlan=buildings.first{$0.id==store}!.points
        precondition(storePlan[7]==ranges[2].infill.points[3] && storePlan[8]==ranges[2].infill.points[2])
        for j in -99...40 {
            let p=point(33.07,Double(j)*0.1)
            precondition(world.clear(p),"Passage obstructed at \(p)")
        }
        for i in -18...10 {
            for z in [1.48,4.02] {precondition(world.streetRise(bay(Double(i)/2,z))==0.066)}
        }
        let centre=point(8.64,2.88)
        let y=world.walkingHeight(centre)+1.59
        let hit=world.contact(v(centre+u*1.82+n,y),v(centre+u*1.82-n,y))!
        precondition(abs(dot(P(hit.point.x,hit.point.z)-centre,n)+0.647)<0.001)
        precondition(!world.clear(centre+u*2.812) && world.clear(centre+n*0.553))
        for i in -35...35 {precondition(world.clear(centre+u*(Double(i)/10)-n*1.779))}
        var lines=["range,along,width,setback,depth,height"]
        for (i,r) in ranges.enumerated() {
            let base=world.survey.height(r.p(0,0))
            func height(_ d:Double)->Double {
                let p=r.p(0,-d)
                return world.contact(v(p,base+16),v(p,base+2))!.point.y-base
            }
            precondition(abs(height(r.run)-r.peak)<0.002)
            let y=base+r.eave-0.18
            let hit=world.contact(v(r.p(0,1.5),y),v(r.p(0,-1),y))!
            precondition(distance(hit.point,v(r.p(0,0),y))<0.003)
            if CommandLine.arguments.contains("--render") {
                for j in 0...Int(ceil(r.back*20)) {
                    let d=min(r.back,max(0.001,Double(j)/20))
                    lines.append("\(i),\(r.a),\(r.width),\(-r.shift),\(d),\(height(d))")
                }
            }
        }
        if lines.count>1 {try! lines.joined(separator:"\n").write(toFile:"build/parade-roofs.csv",atomically:true,encoding:.utf8)}
        print("Validated four roofs and front walls at 6–9 High Street and 13.9 m of alley clearance")
    }
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        let i=town.buildings.firstIndex{$0.id==store}!, old=town.buildings[i], r=roofs[store]!
        let changes=[old.points[6]:origin,old.points[7]:point(21.75,0)]
        func move(_ p:P)->P {changes[p] ?? p}
        let vertices=r.vertices.map{v -> V in
            // The generated gable has an extra vertex on the front edge.
            // Retain its fractional position when the two corners move.
            let edge=old.points[7]-old.points[6], q=P(v.x,v.y)-old.points[6]
            let t=dot(q,edge)/length_squared(edge)
            let p=t>=0 && t<=1 && length(q-edge*t)<0.001 ? point(21.75*t,0):move(P(v.x,v.y))
            // The street roof replaces the near end of the estimated gable.
            let scale=min(1,max(0,(-dot(p-origin,n)-8)/7))
            return V(p.x,p.y,v.z*scale)
        }
        town.buildings[i]=Building(id:store,name:old.name,points:old.points.map(move),height:old.height)
        roofs[store]=Roof(kind:r.kind,base:r.base,vertices:vertices,faces:r.faces,edges:r.edges)
    }
}

extension World {
    /// Shared by the render mesh and shot tracing. Close the gable ends
    /// down to the lower rear range, including the step at each party wall.
    func cooperativeRoof(_ b:Building,_ base:Double,_ emit:(V,V,V,Int)->Void) {
        for r in Cooperative.ranges where r.id==b.id {
            let ground=survey.height(r.p(0,0))
            let half=r.width/2
            let roof=r.id==Cooperative.north ? 0x514f57:0x854d3d
            let wall=r.id==Cooperative.coffee ? 0xe9e5d9:0xa45a3d
            var profile=[(0.0,ground+r.eave),(r.run,ground+r.peak),(r.back,ground+r.drop)]
            if b.id != Cooperative.store {profile.append((distance(b.points[0],b.points[1]),base))}
            for i in 1..<profile.count {
                let (d,y)=profile[i-1], (t,h)=profile[i]
                func corner(_ side:Double,_ depth:Double,_ z:Double)->V {
                    if i==3 && depth==t {return v(b.points[side<0 ? 2:1],z)}
                    return v(r.p(side*half,-depth),z)
                }
                let a=corner(-1,d,y), c=corner(1,d,y), l=corner(-1,t,h), q=corner(1,t,h)
                let paint=i==3 ? 0x514f57:roof
                emit(a,c,l,paint);emit(c,q,l,paint)
                for s in [-1.0,1.0] {
                    let top=corner(s,d,y), end=corner(s,t,h)
                    let low=corner(s,d,base), last=corner(s,t,base)
                    emit(top,end,low,wall);emit(end,last,low,wall)
                }
            }
            if b.id==Cooperative.store {
                let d=r.back, y=ground+r.drop
                let l=r.p(-half,-d), q=r.p(half,-d)
                emit(v(l,y),v(q,y),v(l,base),wall);emit(v(q,y),v(q,base),v(l,base),wall)
            }
        }
    }
    func cooperative(_ b:Building,_ m:Batch,_ ground:Double,_ height:Double) {
        m.offset=0
        cooperativeRoof(b,ground+height){a,c,d,t in m.tri(a,c,d,t)}
        defer {m.offset=ground}
        for (i,r) in Cooperative.ranges.enumerated() where r.id==b.id {
            let f=Front(m,r.p(0,0),Cooperative.u)
            m.offset=survey.height(f.origin)
            let probe=glazing.register(f,1.52,["Former Co-op","Former Co-op","Funeralcare","Costa"][i])
            let key=i==0 ? "street/158796972/6":i==1 ? "high/coop/7":"street/\(b.id)/3"
            let upper=residential.register(Front(m,f.point(0,0.87),f.u),5.41,key)
            let row=Parade(f:f,e:Elevation(f:f,world:self,probe:upper),probe:probe,r:r)
            switch i {
            case 0:row.dormers()
            case 1:row.middle()
            case 2:row.bay()
            default:row.cafe()
            }
        }
    }
}

private struct Parade {
    let f:Front, e:Elevation, probe:Int, r:Cooperative.Range
    let brick=0xa45a3d, red=0xb36343, white=0xe9e5d9, cream=0xefe3cb
    let dark=0x29272b, frame=0x6a6964, grey=0x83827e, slate=0x514f57
    var w:Double {r.width}
    func front(_ lower:Int,_ upper:Int,_ divide:Double) {
        f.panel(0,0,w,-0.41,divide,lower)
        f.panel(0,0,w,divide,r.eave,upper)
        f.box(0,0.088,w,0.26,r.eave-0.123,r.eave+0.026,dark)
        e.downpipe(w/2-0.082,0.18,r.eave)
    }
    func fascia(_ y:Double,_ width:Double,_ x:Double,_ color:Int) {
        f.box(x,0.11,width,0.25,y-0.36,y+0.36,color)
        f.box(x,0.161,width+0.04,0.34,y+0.346,y+0.418,grey)
        f.box(x,0.15,width+0.02,0.305,y-0.42,y-0.35,dark)
    }
    func pane(_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ trim:Int) {
        f.panel(x,0.034,width+0.055,low-0.031,high+0.051,dark)
        for s in [-1.0,1.0] {
            f.box(x+s*width/2,0.126,0.069,0.166,low,high,trim)
        }
        for y in [low,high] {f.box(x,0.122,width+0.07,0.172,y-0.039,y+0.039,trim)}
        e.world.glazing.pane(probe,f,x,width-0.059,low+0.026,high-0.031)
    }
    func letting(_ x:Double,_ width:Double,_ variant:Int) {
        pane(x,width,0.282,2.733,frame)
        let tint=[0x4c5f49,0x972332,0x5a715d,0x823329][variant%4]
        f.panel(x,0.076,width-0.074,0.415,2.272,tint)
        f.box(x,0.132,width,0.127,2.266,2.324,frame)
        f.panel(x,0.115,width-0.074,0.424,0.605,0x28262a)
        f.sign("HIGH STREET   /   THAME",width*0.69,0.073,0.124,0.51,cream,x)
        if variant%3==0 {
            f.sign("To Let",width*0.66,0.325,0.121,1.751,cream,x)
            f.sign("Retail premises",width*0.78,0.174,0.121,1.403,cream,x)
            f.panel(x,0.115,width*0.65,1.213,1.236,cream)
        } else {
            let radius=min(0.667,width*0.343)
            f.circle(x,0.112,1.471,radius,cream)
            f.circle(x,0.117,1.471,radius-0.035,tint)
            f.sign(["","SHOP","DINE",""][variant%3],radius*1.63,0.269,0.121,1.465,cream,x)
        }
        // Segmental arches with a soldier course and darker joints.
        f.arch(x,0.096,2.732,width/2,0.109,0.194,0x944c35)
        for j in -8...8 {
            let t=Double(j)/8
            e.strip(P(x+t*width/2,2.732+0.109*(1-t*t)),P(x+t*(width/2+0.061),2.921+0.109*(1-t*t)),0.101,0.014,0xd4b68b)
        }
    }
    func former(_ count:Int,_ pitch:Double) {
        fascia(3.622,w-0.29,0,white)
        f.sign("The co-operative",4.16,0.258,0.254,3.632,0x353439)
        for j in 0..<count {
            let x=(Double(j)-Double(count-1)/2)*pitch
            letting(x,1.922,j+count)
            if j>0 {f.box(x-pitch/2,0.165,0.08,0.42,3.211,3.909,cream)}
        }
        f.box(0,0.069,w,0.167,-0.13,0.212,0x5b5149)
    }
    func dormers() {
        front(brick,brick,3.96)
        former(3,2.81)
        for i in -1...1 {
            let x=Double(i)*2.806
            f.box(x,0.131,1.507,0.372,4.104,9.457,dark)
            for y in [4.23,6.412] {
                f.panel(x,0.332,1.321,y,y+2.035,0x505664)
                for k in -7...7 {
                    f.panel(x+Double(k)*0.084,0.339,0.017,y+0.026,y+2.02,0x454954)
                }
                f.box(x,0.348,1.34,0.097,y-0.057,y+0.018,0x373c42)
            }
            f.box(x,-0.983,1.499,2.678,8.52,10.342,0x8c8b87)
            e.window(x,0.386,1.277,8.821,10.209,1,2,grey)
            f.box(x,0.387,1.493,0.129,8.587,8.782,0x626367)
            for z in [0.384,-2.36] {
                f.m.tri(e.pt(x-0.752,z,10.351),e.pt(x+0.752,z,10.351),e.pt(x,z,10.811),grey)
            }
            for s in [-1.0,1.0] {
                let edge=x+s*0.92
                f.m.quad(e.pt(edge,0.516,10.321),e.pt(x,0.516,10.881),e.pt(x,-3.66,10.881),e.pt(edge,-2.571,10.321),slate)
                e.strip(P(edge,10.321),P(x,10.881),0.519,0.09,dark)
            }
        }
        f.panel(-w/2+0.412,0.045,0.498,3.809,4.517,0x91877c)
        f.panel(-w/2+0.412,0.058,0.401,3.851,4.462,0xb6ab99)
    }
    func middle() {
        front(red,red,4.051)
        former(4,2.592)
        for i in 0..<4 {
            let x=(Double(i)-1.5)*2.588
            e.window(x,0.054,0.988,4.157,6.102,1,2,grey)
            f.box(x,0.131,1.113,0.253,4.022,4.133,cream)
            for j in -3...3 {f.box(x+Double(j)*0.141,0.24,0.024,0.025,4.139,4.876,frame)}
            f.box(x,0.23,1.02,0.056,4.841,4.903,grey)
        }
        for side in [-1.0,1.0] {
            let g=Front(f.m,f.point(side*(w/2-0.074),0),-f.n)
            let edge=Elevation(f:g,world:e.world,probe:e.probe)
            edge.strip(P(0,7.081),P(r.run,10.489),0,0.298,brick)
            edge.strip(P(0,7.238),P(r.run,10.646),0,0.071,stone)
        }
    }
    let stone=0xaca394
    func bay() {
        front(brick,white,3.416)
        for x in [-3.418,-1.167] {
            for y in [4.353,7.182] {e.window(x,0.062,0.981,y,y+1.414,1,2,grey)}
        }
        f.box(2.897,0.274,3.539,0.579,3.413,9.147,white)
        for y in [4.195,7.074] {e.window(2.897,0.614,2.96,y,y+1.506,3,2,white)}
        f.m.tri(e.pt(1.11,0.57,9.117),e.pt(4.683,0.57,9.117),e.pt(2.897,0.57,10.364),white)
        for s in [-1.0,1.0] {
            let x=2.897+s*1.911
            f.m.quad(e.pt(x,0.69,9.11),e.pt(2.897,0.69,10.426),e.pt(2.897,-3.46,10.426),e.pt(x,-0.05,9.11),slate)
            e.strip(P(x,9.113),P(2.897,10.426),0.69,0.091,frame)
        }
        letting(-2.569,3.331,0)
        fascia(2.846,4.712,2.467,0x9ca5c3)
        f.sign("The co-operative",2.231,0.224,0.254,2.842,0x2d3051,1.436)
        f.sign("funeralcare",1.615,0.196,0.254,2.841,cream,3.808)
        for (x,width,low) in [(0.711,0.88,0.564),(1.777,1.163,0.166),(3.593,2.379,0.56)] {
            pane(x,width,low,2.403,grey)
            f.box(x,0.142,width,0.129,2.095,2.137,grey)
            f.box(x,0.074,width,0.164,0.032,low,grey)
            if low<0.3 {
                f.box(x-0.308,0.221,0.081,0.079,0.92,1.246,stone)
            } else {
                for j in 0..<Int(width/0.088) {f.panel(x-width/2+0.084+Double(j)*0.086,0.071,0.063,low,2.061,0xcac0ad)}
                f.panel(x,0.116,width*0.767,1.09,1.863,cream)
                f.panel(x,0.129,width*0.665,1.34,1.783,0x577a69)
            }
        }
    }
    func cafe() {
        front(white,white,3.19)
        for x in [-2.397,1.189] {e.window(x,0.053,1.174,3.887,4.947,2,2,dark)}
        fascia(2.855,6.081,-0.671,0x7b2633)
        f.sign("C O S T A",2.481,0.311,0.26,2.887,cream,-0.671)
        f.box(-0.671,0.314,6.269,0.687,3.144,3.276,dark)
        for (x,width,low) in [(-2.767,1.654,0.71),(-1.164,1.334,0.187),(0.199,1.168,0.712),(1.597,1.413,0.712)] {
            pane(x,width,low,2.384,dark)
            f.box(x,0.088,width,0.216,0.011,low,dark)
            if low>0.5 {
                f.panel(x,0.064,width*0.93,0.744,1.103,0x684433)
                f.box(x,0.113,0.017,0.024,2.033,2.417,dark)
                f.box(x,0.115,0.244,0.074,1.963,2.069,0xc39859)
                f.panel(x,0.159,0.213,1.938,1.969,0xffdda5)
            }
        }
        e.door(3.277,0.071,1.034,2.201,0x3e4544)
        e.chimney(-3.646,-2.804,6.723,8.285,2)
        let world=e.world
        let post=r.p(-4.95,0.54)
        world.barrier(post,post,0.067)
        world.parkMesh(post,f.u){g in
            g.box(0,0,0.112,0.112,0.04,1.069,dark)
            for y in [0.27,0.916,1.047] {g.box(0,0,0.145,0.145,y,y+0.053,frame)}
            g.box(0,0,0.136,0.136,0.858,0.909,cream)
        }
        // Keep a gap directly in front of the café entrance.
        for x in [-2.982,0.542,2.136,3.456] {
            let at=r.p(x,1.017)
            world.barrier(at,at,0.335)
            world.parkMesh(at,f.u){g in
                g.m.offset=world.survey.height(at)+world.streetRise(at)
                g.box(0,0,0.069,0.069,-0.05,0.745,frame)
                for i in 0..<18 {
                    func edge(_ j:Int,_ y:Double,_ radius:Double)->V {
                        let t=Double(j)*Double.pi/9
                        return v(g.point(cos(t)*radius,sin(t)*radius),y)
                    }
                    g.m.tri(v(at,0.776),edge(i,0.776,0.358),edge(i+1,0.776,0.358),cream)
                    g.m.quad(edge(i,0.776,0.358),edge(i+1,0.776,0.358),edge(i+1,0.721,0.358),edge(i,0.721,0.358),grey)
                    g.m.tri(v(at,0.091),edge(i,0.023,0.263),edge(i+1,0.023,0.263),dark)
                }
            }
        }
    }
}
