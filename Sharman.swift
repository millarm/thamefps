import Foundation
import simd

/// Survey axes for the two low courts either side of the access lane,
/// and the separate garden outbuilding near The Poplars.
enum Sharman {
    static let first=9500001700,replaced:Set<Int>=[9000001133,9000001207]
    static let u=normalize(P(0.20063363,-0.97966634)),n=P(-u.y,u.x)
    static let axis=normalize(P(0.73361176,0.67956882)),along=P(-axis.y,axis.x)
    static func at(_ x:Double,_ d:Double)->P {P(-133.77482087,264.25837222)+x*u+d*n}
    static func poplars(_ x:Double,_ d:Double)->P {P(274.06422927,280.78129393)+x*axis+d*along}

    /// Each section retains its two eave heights. In particular the
    /// steep continuous roof on the pair falls a storey at the back.
    struct Wing {
        let start,end:P
        let left,right,low,high,peak:Double
        init(_ start:P,_ end:P,_ left:Double,_ right:Double,_ low:Double,_ high:Double,_ peak:Double) {
            self.start=start;self.end=end;self.left=left;self.right=right
            self.low=low;self.high=high;self.peak=peak
        }
        var t:P {normalize(end-start)}
        var normal:P {P(-t.y,t.x)}
        var plan:[P] {[start-normal*left,start+normal*right,end+normal*right,end-normal*left]}
        var base:Double {min(low,high)}
        var roof:Roof {
            var v=zip(plan+[start,end],[low,high,high,low,peak,peak]).map{V($0.x,$0.y,$1-base)}
            // Keep the rise exact even for the short, shallow garden range.
            for i in v.indices where abs(v[i].z)<0.00001 {v[i].z=0}
            return Roof(kind:"gable",base:base,vertices:v,faces:[4,1,2,4,2,5,0,4,5,0,5,3],
                        edges:[0,4,4,1,1,2,2,5,5,3,3,0])
        }
    }
    static let runs=[
        Wing(at(0.19,4.38),at(8.06,4.38),4.15,6.29,4.68,2.9,8.12),
        Wing(at(-16.42,3.02),at(-10.69,3.02),3.83,3.83,2.96,2.96,6.07),
        Wing(at(-10.69,3.97),at(-5.17,3.97),3.82,3.82,2.91,2.91,6.02),
        Wing(at(32.08,-33.68),at(32.08,-10.07),4.72,5.15,5.81,5.46,9.64),
        Wing(at(36.8,-24.39),at(50.05,-24.39),4.89,3.39,5.42,6.29,9.10),
        Wing(at(36.8,-18.14),at(50.05,-18.14),2.86,5.14,6.94,5.26,9.24),
        Wing(at(70.91,-21),at(70.91,-12.1),4.34,4.11,5.36,5.55,8.79),
        Wing(at(56.46,-13),at(56.46,10.35),4.44,4.44,5.51,5.51,9.16),
        Wing(at(26.89,13.68),at(33.86,13.68),3.33,2.22,3.05,3.93,5.70),
        Wing(at(33.86,13.98),at(60.90,13.98),3.63,1.92,5.05,6.41,7.94),
        Wing(poplars(2.755,0.05),poplars(2.755,12.25),2.71,2.71,2.46,2.46,3.544),
        Wing(at(73.52,-33.46),at(73.52,-21),3.98,4.0,4.58,4.56,7.88),
        Wing(at(50.05,-21.52),at(59.61,-21.52),7.76,8.52,5.57,5.33,10.96),
        Wing(at(59.61,-24.06),at(69.52,-24.06),5.22,3.06,5.27,6.73,9.02),
        Wing(at(59.61,-18.21),at(66.8,-18.21),2.79,5.21,6.91,5.01,9.14)]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        survey.buildings.removeAll{replaced.contains($0.id)}
        for id in replaced {roofs.removeValue(forKey:id)}
        for (i,r) in runs.enumerated() {
            town.buildings.append(Building(id:first+i,name:i==10 ? "Garden outbuilding":"Sharman Beer Court",points:r.plan,height:r.base))
            roofs[first+i]=r.roof
        }
    }
    static var beds:[World.Verge] {
        var beds=[World.Verge]()
        func plant(_ x:Double,_ d:Double,_ h:Double,_ radius:Double) {
            let p=at(x,d)
            beds.append(World.Verge([p.x,p.y,h,radius,u.x,u.y],alongScale:0.83))
        }
        for j in 0..<12 {
            let a=Double(j)
            plant(12.81,-5.7+0.71*a,0.74+0.26*cos(a*1.3),0.38)
            plant(-16.94,-6.76+0.86*a,0.89+0.13*sin(a*2.7),0.52)
            plant(47.91+0.22*sin(a),-8.72+0.36*a,0.66+0.19*cos(a*1.8),0.41)
        }
        for j in 0..<8 {
            let a=Double(j)
            plant(37.18+a*0.49,0.59+0.16*sin(3*a),1.31+0.26*cos(a*2.2),0.37)
            plant(38.08+a*0.47,-8.13,0.64+0.31*cos(a*3.1),0.37)
            plant(28.32+a*0.66,7.63,0.66+0.19*sin(a*1.7),0.41)
        }
        for (x,d) in [(-15.53,-1.47),(-12.39,-1.46),(-11.62,-1.49),(-10.06,-0.58),
                      (-6.74,-0.57),(-6.01,-0.52),(8.64,8.62),(-0.49,8.32),(45.56,8.91),
                      (41.3,9.08),(51.19,-8.31),(50.93,5.26),(49.99,5.21),(28.51,-9.31)] {
            plant(x,d,x<0 ? 0.81:0.97,x<0 ? 0.36:0.52)
        }
        return beds
    }
    static func check(_ world:World)throws {
        var triangles=[[[V]]](),errors=[String]()
        for (i,r) in runs.enumerated() {
            let g=world.survey.height(r.plan.reduce(.zero,+)/4)
            let roof=world.roofs[first+i]!,points=roof.positions(roof.base,roof.base+g)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{j in (j...j+2).map{points[roof.faces[$0]]}})
            let peak=(r.start+r.end)/2+(i==12 ? r.t*2.7:P.zero)
            let hit=world.contact(v(peak,g+15),v(peak,g+1))
            if abs((hit?.point.y ?? -100)-g-r.peak)>0.09 || world.clear(peak) {errors.append("peak \(i)")}
            func test(_ p:P,_ normal:P,_ y:Double,_ kind:SurfaceKind) {
                let hit=world.contact(v(p+normal*0.94,g+y),v(p-normal*0.19,g+y))
                if hit?.material != kind {errors.append("impact \(i) \(y) \(String(describing:hit?.material))")}
            }
            if i==0 {
                for x in [2.13,6.12] {
                    test(at(x,0.23),-n,1.57,.glass)
                    test(at(x,0.23),-n,4.58,.glass)
                }
                test(at(0.19,4.32),-u,1.07,.wood)
                test(at(8.06,4.32),u,1.07,.wood)
            } else if i==1 || i==2 {
                test(peak-r.normal*r.left,-n,1.07,.wood)
            } else if i==10 {
                test(poplars(2.755,0.05),-along,1.21,.wood)
                test(poplars(5.465,3.04),axis,1.59,.glass)
            }
        }
        for probe in world.residential.probes where probe.name.hasPrefix("sharman/") {
            let p=P(probe.centre.x,probe.centre.z)
            if runs.contains(where:{inside(p,$0.plan)}) {errors.append("interior reflection "+probe.name)}
        }
        func route(_ a:P,_ b:P) {
            for j in 0...200 {
                let p=a+(b-a)*Double(j)/200
                if !world.clear(p) {errors.append("walk \(a) \(j)")}
            }
        }
        route(at(-1.51,-7),at(-1.51,11.56))
        route(at(9.49,-5.9),at(9.49,12))
        route(at(20.3,-2.61),at(49.8,-2.61))
        route(at(34.85,-8.9),at(34.85,8.2))
        route(at(44.2,-9.8),at(44.2,8.8))
        route(poplars(-1.67,-1.61),poplars(6.87,-1.61))
        try JSONEncoder().encode(runs.map{$0.plan}).write(to:URL(fileURLWithPath:"build/sharman-plans.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/sharman-roofs.json"))
        if !errors.isEmpty {print("Sharman failures",errors.prefix(15));preconditionFailure("Sharman and Poplars")}
        print("Verified fifteen ridges, six glazed openings, four residential doors, timber gates and 1206 walking samples")
    }
}

extension World {
    func sharmanGround() {
        let p=Sharman.at,u=Sharman.u
        func path(_ a:Double,_ b:Double,_ l:Double,_ r:Double,_ colour:Int=0x938b80) {
            stoneApron(p(a,l),p(a,r),p(b,r),p(b,l),colour)
        }
        // Block paving in front of the stepped pair and the access lane.
        path(-16.41,-5.17,-7.33,-1.86,0x897362)
        path(-16.41,-10.69,-1.86,-0.81,0xa59a8a)
        path(-10.69,-5.17,-1.86,0.15,0xa59a8a)
        path(-0.49,0.19,3.55,5.08)
        path(8.06,13.74,3.55,5.08)
        for j in 0...13 {
            let a=Double(j)*0.37-15.91
            for b in [a,a+5.73] {
                let t=p(b,-1.89)
                parkMesh(t,u) {f in f.box(0,0,0.359,0.108,0.138,0.161,0xb6ab99)}
            }
        }
        // Loop round the raised bed. Four shaded paths branch off to
        // the surrounding entrances. Keep the centre line unobstructed.
        path(22.38,33.47,-3.78,-1.36)
        path(33.47,45.52,-5.58,4.73)
        path(45.52,52.02,-3.78,-1.36)
        path(33.47,36.03,-10.07,-5.58)
        path(26.93,33.47,-10.07,-8.51)
        path(42.97,45.52,-13,-5.58)
        path(33.47,36.03,4.73,10.35)
        path(42.97,45.52,4.73,10.35)
        path(36.8,42.97,-13,-10.63)
        path(45.52,52.02,-13,-10.63)
        path(49.68,52.02,-10.63,-3.78)
        path(49.68,52.02,-1.36,8.35)
        path(45.52,52.02,8.35,10.35)
        path(36.03,42.97,8.35,10.35)
        path(26.89,33.47,8.35,10.35)
        path(28.72,30.01,4.73,8.35)
        path(28.72,33.47,3.54,4.73)
        path(31.99,33.47,-1.36,3.54)
        path(22.39,26.93,-13.21,-11.89)
        path(22.71,26.93,-27.38,-26.05)
        for j in 0..<18 {
            let x=25.09+Double(j)*0.81
            if (j%3)==0 {
                let t=p(x,-35.24)
                barrier(t,t,0.061)
                parkMesh(t,u,material:.wood) {f in
                    f.box(0,0,0.103,0.1,-0.12,0.51,0x58412b)
                    f.box(1.21,0,2.43,0.081,0.394,0.486,0x745238)
                }
            }
        }
        let planter=p(38.91,0.64)
        barrier(p(36.96,0.64),p(40.86,0.64),0.768)
        parkMesh(planter,u) {f in
            f.box(0,0,4.76,1.51,-0.31,0.59,0x985a43)
            f.box(0,0,4.64,1.4,0.585,0.65,0x49382d)
            for s in [-1.0,1.0] {
                f.box(0,0.74*s,4.88,0.14,0.59,0.69,0xb6a993)
                f.box(2.36*s,0,0.157,1.39,0.59,0.69,0xb6a993)
            }
        }
        for (x,d,dir) in [(39.0,1.99,u),(40.02,-4.88,u)] {
            let q=p(x,d)
            barrier(q-dir*0.87,q+dir*0.87,0.265)
            parkMesh(q,dir,material:.wood) {f in f.bench(0,0)}
        }
        let seat=p(2.02,-0.293)
        barrier(seat-u*0.69,seat+u*0.69,0.25)
        parkMesh(seat,-u,material:.metal) {f in
            let iron=0x302a29
            for x in [-0.664,0.664] {
                for z in [-0.18,0.18] {f.rod(f.pos(x,z,0),f.pos(x,z,0.64),0.026,iron)}
                f.rod(f.pos(x,-0.21,0.641),f.pos(x,0.21,0.641),0.027,iron)
                f.rod(f.pos(x,-0.18,0.47),f.pos(x,-0.243,0.926),0.024,iron)
            }
            for j in 0...6 {f.box(0,Double(j)*0.071-0.21,1.404,0.056,0.415,0.448,iron)}
            for j in 0...12 {
                let x=Double(j-6)*0.108
                f.rod(f.pos(x,-0.188,0.452),f.pos(x,-0.23,1.02-0.23*x*x),0.014,iron)
                f.rod(f.pos(x-0.055,-0.23,1.02-0.23*(x-0.055)*(x-0.055)),
                      f.pos(x+0.055,-0.23,1.02-0.23*(x+0.055)*(x+0.055)),0.023,iron)
            }
        }
        for (x,d) in [(29.17,-6.11),(41.98,3.86),(47.21,-4.37),(-4.83,-3.11)] {
            let q=p(x,d),iron=0x292a28
            barrier(q,q,0.087)
            parkMesh(q,u,material:.metal) {f in
                f.rod(f.pos(0,0,-0.19),f.pos(0,0,3.44),0.047,iron)
                f.rod(f.pos(0,0,0),f.pos(0,0,0.67),0.087,iron)
                for s in [-1.0,1.0] {
                    var last=f.pos(0,0,3.01)
                    for j in 1...9 {
                        let t=Double(j)*Double.pi/9
                        let next=f.pos(s*0.27*(1-cos(t)),0,3.01+sin(t)*0.32)
                        f.rod(last,next,0.022,iron);last=next
                    }
                    f.rod(last,last-V(0,0.19,0),0.095,iron)
                    f.box(0.54*s,0,0.23,0.23,2.81,2.89,iron)
                    f.box(0.54*s,0,0.165,0.165,2.61,2.81,0xe3dbc2)
                }
            }
        }
        let q=Sharman.poplars
        stoneApron(q(0.49,-2.62),q(0.49,0.05),q(5.03,0.05),q(5.03,-2.62),0x8a8172)
    }

    func sharman(_ b:Building,_ m:Batch) {
        let i=b.id-Sharman.first,r=Sharman.runs[i],p=Sharman.at,u=Sharman.u,n=Sharman.n
        let wood=0x3e2620,iron=0x292628,brick=i==10 ? 0x985a43:(i%2==0 ? 0x9d5740:0xa65a3f)
        let tiles=i<3 || i==10 ? [0x655041,0x685141,0x6a5849,0x544538]:[0x965643,0x8f4e3b,0x97543c,0x884735]
        let roof=r.roof,mid=(r.start+r.end)/2,len=distance(r.start,r.end)
        roof.draw(m,r.base,tiles[0],brick)
        tileCourses(m,roof,tiles,edge:0x5f3d33)
        for (a,b) in edges(r.plan) {m.wall(a,b,-0.94,r.base,brick)}
        func face(_ pos:P,_ t:P,_ name:String)->Elevation {
            let f=Front(m,pos,t)
            let idx=residential.register(f,i==10 ? 1.52:2.63,"sharman/\(i)-"+name,depth:0.72)
            return Elevation(f:f,world:self,probe:idx)
        }
        func save(_ k:Int,_ kind:SurfaceKind) {sharmanParts.append(CornerPart(m,k,kind))}
        func pane(_ e:Elevation,_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ z:Double=0.077) {
            let f=e.f,a=y-h/2
            e.window(x,z,w,a,a+h,w<0.7 ? 1:(w>1.49 ? 3:2),1,wood,wood)
            f.box(x,z+0.07,w+0.127,0.19,a-0.123,a-0.043,0x4e3025)
            let count=i==0 && y>4 ? 0:Int(w/0.115)
            for j in 0..<count {
                f.box(x+(Double(j)-Double(count-1)/2)*0.115,z-0.025,0.111,0.093,a+h+0.06,a+h+0.249,j%3==0 ? 0x8c4c35:0x985a43)
            }
            sharmanParts.append(CornerPart(glassFrom:v(f.point(x-w/2,z+0.028),m.offset+a),
                to:v(f.point(x+w/2,z+0.028),m.offset+a),height:h))
        }
        func gutter(_ f:Front,_ h:Double,_ width:Double,_ breaks:[Double]=[]) {
            let bounds=[-width/2]+breaks+[width/2]
            for j in stride(from:0,to:bounds.count,by:2) {
                let l=bounds[j],q=bounds[j+1]
                f.box((l+q)/2,0.086,q-l,0.19,h-0.125,h-0.03,wood)
                f.rod(f.pos(l,0.18,h-0.052),f.pos(q,0.18,h-0.052),0.062,iron)
            }
            for x in [-width/2+0.187,width/2-0.187] {
                f.rod(f.pos(x,0.125,-0.18),f.pos(x,0.125,h-0.044),0.048,iron)
                for j in 0...4 {
                    let y=0.37+Double(j)*1.24
                    if y<h {f.box(x,0.117,0.141,0.142,y,y+0.048,iron)}
                }
            }
        }
        func door(_ e:Elevation,_ x:Double,_ hood:Bool) {
            let f=e.f,k=m.vert.count
            e.door(x,0.081,0.931,2.181,wood)
            f.box(x,0.237,1.18,0.514,-0.43,0.15,0xb4a697)
            for s in [-1.0,1.0] {
                f.panel(x+s*0.19,0.137,0.27,1.05,2.046,0x363b3e)
                f.panel(x+s*0.19-0.104,0.139,0.02,1.07,2.025,0x737271)
            }
            f.box(x,0.151,0.318,0.035,0.856,0.927,0xb0905a)
            f.circle(x-0.714,0.107,2.094,0.114,0xe4c99b)
            if hood {
                f.box(x,0.41,1.63,0.879,2.326,2.442,wood)
                for j in 0...5 {
                    let z=Double(j)*0.142,y=2.789-0.43*z
                    f.box(x,z,1.69,0.155,y-0.081,y+0.019,tiles[j%tiles.count])
                }
                for t in [-0.59,0.59] {f.rod(f.pos(x+t,0.105,1.93),f.pos(x+t,0.623,2.361),0.05,wood)}
            }
            save(k,.wood)
        }
        func gable(_ e:Elevation,_ x:Double,_ bottom:Double,_ half:Double,_ rise:Double,_ depth:Double) {
            let f=e.f,k=m.vert.count
            f.box(x,-0.36,half*2,0.91,bottom-0.33,bottom+0.41,brick)
            let a=f.pos(x,0.104,bottom+0.41+rise),b=f.pos(x,-depth,bottom+0.41+rise)
            m.tri(f.pos(x-half,0.104,bottom+0.41),f.pos(x+half,0.104,bottom+0.41),a,brick)
            for s in [-1.0,1.0] {
                let c=f.pos(x+s*half,0.104,bottom+0.41),d=f.pos(x+s*half,-depth,bottom+0.41)
                m.quad(a,b,d,c,tiles[0])
                f.rod(a,c,0.065,wood)
                f.rod(c,d,0.053,iron)
                for j in 1...9 {
                    let t=Double(j)/10
                    f.rod(a+(c-a)*t,b+(d-b)*t,0.022,tiles[j%tiles.count])
                }
            }
            f.rod(a,b,0.072,tiles[1])
            save(k,.stone)
        }
        if i==4 || i==5 || i==13 || i==14 {
            // Split the long elevations at the central cross-gable so
            // reflections on both sides use a nearby street sample.
            let outer=i==4 || i==13
            let dir=outer ? -u:u,offset=outer ? -r.left:r.right
            for j in 0...1 {
                let pos=mid+r.normal*offset+dir*((j==0 ? -1.0:1.0)*len/4)
                let e=face(pos,dir,j==0 ? "a":"b")
                gutter(e.f,outer ? r.low:r.high,len/2,i<6 && j==0 ? [-2.38,2.38]:[])
                let count=len>11 ? 2:1
                for k in 0..<count {
                    let x=(Double(k)+0.5-Double(count)/2)*len/(2*Double(count))
                    pane(e,x,4.22,1.53,1.28)
                    if k==1 {door(e,x,true)}
                    else {pane(e,x,1.46,1.56,1.46)}
                }
                if (i==4 || i==5) && j==0 {
                    let x=0.0
                    gable(e,x,5.43,2.38,2.56,4.53)
                    pane(e,x,6.37,1.48,1.21,0.177)
                }
            }
            return
        }
        // Clip the openings, gutter and reflection origin to the exposed
        // portion of each wall. The west side of wing 6 is a party wall.
        let aLen=i==3 ? 4.4:(i==9 ? 18.16:len)
        let bLen=i==11 ? 4.18:(i==12 ? 1.97:len)
        let a=face(r.start+r.t*(aLen/2)-r.normal*r.left,-r.t,"a")
        let b=i==6 ? a:face(r.start+r.t*(bLen/2)+r.normal*r.right,r.t,"b")
        gutter(a.f,r.low,aLen,i==0 ? [-2.975,-1.015,1.015,2.975]:(i==9 ? [0.44,3.16]:[]))
        if i != 6 {gutter(b.f,r.high,bLen,i==3 ? [-2.83,2.83]:(i==7 ? [-1.18,4.24]:[]))}
        if i==0 {
            for x in [2.13,6.12] {
                let c=4.125-x
                gable(a,c,4.68,0.98,1.04,2.03)
                pane(a,c,4.58,1.24,1.43,0.15)
                pane(a,c,1.57,1.27,1.36)
                pane(b,-c,1.33,1.78,1.86)
            }
            a.f.rod(a.f.pos(0,0.137,-0.17),a.f.pos(0,0.137,4.64),0.047,iron)
            for s in [-1.0,1.0] {
                let e=face(p(s<0 ? 0.19:8.06,4.32),-n*s,s<0 ? "left":"right")
                door(e,0,true)
                pane(e,0,4.67,0.51,0.94)
                pane(e,-2.61*s,1.57,0.758,1.17)
                e.f.rod(e.f.pos(0.13,0.08,6.48),e.f.pos(0.13,0.63,6.79),0.032,iron)
                e.f.circle(0.13,0.644,6.81,0.363,0x514d48)
                e.f.rod(e.f.pos(0.13,0.69,6.75),e.f.pos(0.26,0.92,6.56),0.031,iron)
            }
        } else if i==1 || i==2 {
            door(a,0,false)
            for x in [-1.62,1.58] {pane(a,x,1.61,0.93,1.121)}
            a.f.box(-0.88,0.096,0.432,0.141,0.616,1.293,0xd4d0c8)
            pane(b,1.31,1.22,1.92,2.08)
            pane(b,-1.13,1.51,1.23,1.12)
            let f=b.f
            for j in 0...1 {
                let x=0.82+Double(j)*0.46
                let l=f.pos(x-0.228,-1.93,r.high+1.671),q=f.pos(x+0.228,-1.93,r.high+1.671)
                let t=f.pos(x-0.228,-2.83,r.high+2.403),v=f.pos(x+0.228,-2.83,r.high+2.403)
                m.quad(l,q,v,t,0x526372)
                f.rod(l,t,0.032,iron);f.rod(q,v,0.032,iron)
                f.rod(l,q,0.039,iron);f.rod(t,v,0.039,iron)
            }
        } else if i==10 {
            for x in [-3.11,0,3.11] {
                pane(a,x,1.59,1.31,0.78)
                pane(b,x,1.59,1.31,0.78)
            }
            for s in [-1.0,1.0] {
                let f=Front(m,s<0 ? r.start:r.end,Sharman.axis*s),k=m.vert.count
                f.box(0,0.048,3.31,0.121,-0.33,2.23,0x291e1a)
                for j in -9...9 {f.box(Double(j)*0.163,0.126,0.157,0.058,-0.22,2.157,j%2==0 ? 0x594334:0x624939)}
                for q in [-1.0,1.0] {
                    f.rod(f.pos(q*0.06,0.178,0.25),f.pos(q*1.48,0.178,1.925),0.061,0x44332a)
                    for y in [0.247,1.94] {f.box(q*0.81,0.18,1.51,0.064,y,y+0.117,0x493932)}
                }
                f.box(0,0.222,0.26,0.05,1.041,1.118,iron)
                save(k,.wood)
            }
        } else {
            var sides=[(a,r.low,aLen)]
            if i != 6 {sides.append((b,r.high,bLen))}
            for (e,h,span) in sides {
                let count=i==8 ? 2:max(1,Int((span/4.41).rounded()))
                for j in 0..<count {
                    let x=(Double(j)+0.5)*span/Double(count)-span/2
                    if span<2.1 {
                        for y in [1.57,4.077] {pane(e,x,y,0.94,1.21)}
                        continue
                    }
                    if h>4.5 {pane(e,x,4.077,1.421,1.24)}
                    if j%3==0 {door(e,x,true)}
                    else {pane(e,x,1.351,1.78,1.82)}
                }
            }
            if i==3 || i==6 || i==11 {
                let f=face(i==6 ? r.end:r.start,i==6 ? u:-u,"end")
                for x in [-1.84,1.84] {
                    pane(f,x,1.566,1.44,1.28)
                    pane(f,x,4.191,1.44,1.28)
                }
                pane(f,0,i==11 ? 6.05:6.63,1.04,1.25)
                if i==3 {
                    gable(b,0,5.46,2.83,3.18,4.94)
                    b.f.box(0,0.173,2.228,0.299,5.71,7.88,0x723e2e)
                    pane(b,0,6.87,1.74,1.61,0.368)
                }
            } else if i==7 {
                gable(b,1.53,5.51,2.71,2.92,4.54)
                pane(b,1.53,6.65,1.85,1.53,0.168)
            } else if i==9 {
                gable(a,1.8,5.05,1.36,1.50,2.82)
                pane(a,1.8,5.53,1.22,1.07,0.168)
            }
            if i==12 {
                let cap=Front(m,mid,u),k=m.vert.count
                cap.box(0,0,2.22,2.22,9.6,11.02,brick)
                cap.box(0,0,2.39,2.39,10.92,11.11,wood)
                let ring=[P(-1.22,-1.22),P(-1.22,1.22),P(1.22,1.22),P(1.22,-1.22)]
                for (a,b) in edges(ring) {
                    m.tri(cap.pos(a.x,a.y,11.11),cap.pos(b.x,b.y,11.11),cap.pos(0,0,12.42),tiles[0])
                }
                save(k,.stone)
            }
            if i==7 || i==9 {
                let e=i==7 ? b:a
                for x in [-8.05,8.05] {e.chimney(x,-3.04,6.18,9.28,2)}
            }
        }
    }
}
