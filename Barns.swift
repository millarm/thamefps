import Foundation
import simd

/// Thame Barns Centre. East along the courtyard, depth north from its entrance.
/// The datum is the survey height at the centroid of the original OSM nodes.
enum Barns {
    static let id=1120776796, origin=P(-256,-290), axis=normalize(P(1,0.032))
    static let normal=P(-axis.y,axis.x)
    static func at(_ x:Double,_ d:Double)->P {origin+axis*x-normal*d}
    static let outline=[P(1.72,21),P(1.72,25.65),P(46.85,25.65),P(46.85,2.77),
                        P(40.55,2.77),P(40.55,19.5),P(17.8,19.5),P(17.8,1.15),
                        P(9.1,1.15),P(9.1,21)]
    static let plan=outline.map{at($0.x,$0.y)}
    static let centre=plan.reduce(P.zero,+)/Double(plan.count)
    struct Range {
        let start,end,left,ridge,right,eave,peak:Double
        let transverse:Bool
        func point(_ x:Double,_ d:Double)->P {transverse ? Barns.at(d,x):Barns.at(x,d)}
        func height(_ x:Double)->Double {
            peak-(peak-eave)*abs(x-ridge)/(x<ridge ? ridge-left:right-ridge)
        }
    }
    static let ranges=[
        Range(start:1.15,end:15.36,left:9.1,ridge:13.53,right:17.8,eave:2.39,peak:6.02,transverse:false),
        Range(start:15.36,end:25.65,left:9.1,ridge:13.33,right:17.8,eave:3.14,peak:7.31,transverse:false),
        Range(start:2.77,end:25.65,left:40.55,ridge:43.7,right:46.85,eave:2.47,peak:5.43,transverse:false),
        Range(start:17.8,end:40.55,left:19.5,ridge:22.21,right:25.65,eave:2.21,peak:4.67,transverse:true),
        Range(start:1.72,end:9.1,left:21,ridge:23.91,right:25.65,eave:2.62,peak:5.05,transverse:true)
    ]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let index=town.buildings.firstIndex{$0.id==id}!, old=town.buildings[index]
        let level=survey.height(old.points.reduce(P.zero,+)/Double(old.points.count))
        town.buildings[index]=Building(id:id,name:old.name,points:plan,height:7.31)
        var vertices=[V](), faces=[Int](), rim=[Int]()
        // Split each eave wherever the next range meets it. Shared ends
        // form vertical steps, not ramps interpolating across a courtyard.
        for r in ranges {
            let cuts=[r.start,r.end]+(r.transverse ? []:[19.5,21].filter{$0>r.start && $0<r.end})
            let stations=cuts.sorted()
            for (a,b) in zip(stations,stations.dropFirst()) {
                for (x,y) in [(r.left,r.ridge),(r.ridge,r.right)] {
                    let i=vertices.count
                    for (t,d) in [(x,a),(x,b),(y,b),(y,a)] {
                        let p=r.point(t,d)
                        vertices.append(V(p.x,p.y,r.height(t)-2))
                    }
                    faces += r.transverse ? [i,i+2,i+1,i,i+3,i+2]:[i,i+1,i+2,i,i+2,i+3]
                    // Only perimeter edges contribute to the footprint audit.
                    for k in 0..<4 {
                        let l=i+k, h=i+(k+1)%4
                        let m=(vertices[l]+vertices[h])/2, p=P(m.x,m.y)
                        for (a,b) in edges(plan) {
                            let s=dot(p-a,b-a)/length_squared(b-a)
                            if distance(p,a+(b-a)*min(1,max(0,s)))<0.0001 {rim += [l,h];break}
                        }
                    }
                }
            }
        }
        roofs[id]=Roof(kind:"gable",base:2+level-survey.height(centre),vertices:vertices,faces:faces,edges:rim)
    }
}

extension World {
    func barns(_ m:Batch,_ h:Double) {
        let b=Barns.self, boards=0x2d2926, dark=0x1d1b1c, brick=0xa05d40, stone=0xb6a993
        let clay=0x854d3d, metal=0x323336
        let datum=m.offset+h-2
        var start=m.vert.count
        func collect(_ kind:SurfaceKind,_ glass:Bool=false) {
            if m.vert.count>start {barnParts.append(CornerPart(m,start,kind,glass))}
            start=m.vert.count
        }
        roofs[b.id]!.draw(m,h,clay,boards,customEaves:true)
        collect(.stone)
        m.offset=datum
        for (i,r) in b.ranges.enumerated() {
            func vertex(_ x:Double,_ d:Double,_ y:Double)->V {v(r.point(x,d),y)}
            let f=Front(m,r.point(r.left,r.start),r.point(r.right,r.start)-r.point(r.left,r.start))
            f.rod(vertex(r.ridge,r.start,r.peak),vertex(r.ridge,r.end,r.peak),0.112,0x714431,10)
            for x in [r.left,r.right] {
                let s=x==r.left ? -1.0:1.0
                let lip=x+s*0.205
                m.quad(vertex(x,r.start,r.eave),vertex(x,r.end,r.eave),
                       vertex(lip,r.end,r.eave-0.166),vertex(lip,r.start,r.eave-0.166),clay)
                f.rod(vertex(lip,r.start,r.eave-0.18),vertex(lip,r.end,r.eave-0.18),0.073,metal,9)
            }
            // The higher hall meets the low barn with an exposed gable.
            // Close both ends of each volume down to the shared wall datum.
            for d in [r.start,r.end] {
                for (x,y) in [(r.left,r.ridge),(r.ridge,r.right)] {
                    m.quad(vertex(x,d,1.98),vertex(y,d,1.98),vertex(y,d,r.height(y)),vertex(x,d,r.height(x)),boards)
                    f.rod(vertex(x,d,r.height(x)),vertex(y,d,r.height(y)),0.072,0x56372e)
                }
            }
            if i==1 {
                for (d,x) in [(16.54,16.64),(18.3,15.87),(20.36,15.87),(22.55,15.87)] {
                    for (w,offset,tint) in [(0.402,0.045,dark),(0.333,0.062,0x617381)] {
                        func pt(_ s:Double,_ t:Double)->V {
                            vertex(x+s*w,d+t*w,r.height(x+s*w)+offset)
                        }
                        m.quad(pt(-1,-1),pt(-1,1),pt(1,1),pt(1,-1),tint)
                    }
                }
            }
            collect(.stone)
        }
        func face(_ x:Double,_ d:Double,_ a:Double,_ t:Double)->Front {
            Front(m,b.at(x,d),b.at(a,t)-b.at(x,d))
        }
        func wall(_ f:Front,_ width:Double,_ top:Double,_ plinth:Double,_ vertical:Bool=false) {
            f.box(width/2,-0.051,width,0.102,-1.1,plinth,brick)
            f.box(width/2,0.012,width,0.098,plinth-0.082,plinth,0x714335)
            collect(.stone)
            f.panel(width/2,0.003,width,plinth,top,boards)
            m.timber=(f.pos(0,0,plinth),vertical ? V(0,1,0):v(f.u,0))
            let span=vertical ? width:top-plinth
            let count=Int(ceil(span/0.176)), w=span/Double(count)
            for i in 0..<count {
                let x=Double(i)*w, ink=[0x302b28,0x322d2a,0x292525,0x37302d,0x2e2b2a][i%5]
                if vertical {
                    f.panel(x+w/2,0.027,w-0.009,plinth,top,ink)
                } else {
                    m.quad(f.pos(0,0.039,plinth+x),f.pos(width,0.039,plinth+x),
                           f.pos(width,0.011,plinth+x+w-0.008),f.pos(0,0.011,plinth+x+w-0.008),ink)
                }
            }
            m.timber=nil
            for x in [0.064,width-0.064] {f.box(x,0.051,0.121,0.074,plinth,top,dark)}
            collect(.wood)
        }
        let main=face(17.8,1.15,17.8,25), entry=face(17.8,19.5,40.55,19.5)
        let east=face(40.55,19.5,40.55,2.77), west=face(9.1,21,9.1,1)
        let rear=face(46.85,25.65,1.72,25.65), right=face(46.85,2.77,46.85,25.65)
        let gable=face(9.1,1.15,17.8,1.15), far=face(40.55,2.77,46.85,2.77)
        let shed=face(1.72,21,9.1,21)
        wall(entry,22.75,2.21,0.38,true)
        wall(main,14.21,2.39,0.78)
        wall(face(17.8,15.36,17.8,19.5),4.14,3.14,0.58)
        wall(east,16.73,2.47,0.54)
        wall(west,5.64,3.14,0.57)
        wall(face(9.1,15.36,9.1,1.15),14.21,2.39,0.74)
        wall(gable,8.7,2.39,0.84)
        wall(far,6.3,2.47,0.59)
        wall(shed,7.38,2.62,0.46)
        wall(face(1.72,25.65,1.72,21),4.65,2.62,0.45)
        for (x,width,y) in [(46.85,6.3,2.47),(40.55,22.75,2.21),(17.8,8.7,3.14),(9.1,7.38,2.62)] {
            wall(face(x,25.65,x-1,25.65),width,y,0.52)
        }
        wall(right,22.88,2.47,0.52)
        for (f,w,mid,top,peak) in [(gable,8.7,4.43,2.39,6.02),(far,6.3,3.15,2.47,5.43),
                                   (rear,6.3,3.15,2.47,5.43),(face(17.8,25.65,9.1,25.65),8.7,4.47,3.14,7.31)] {
            for j in 0..<Int((peak-top)/0.174) {
                let y=top+Double(j)*0.174, factor=(peak-y)/(peak-top)
                f.box(mid+(w/2-mid)*factor,0.025,w*factor,0.059,y,y+0.152,0x332d29)
            }
            for x in [0.0,w] {f.rod(f.pos(x,0.09,top),f.pos(mid,0.09,peak),0.085,dark)}
            f.box(mid,0.072,0.125,0.073,top,peak-0.05,boards)
            collect(.wood)
        }
        func view(_ side:Front,_ x:Double,_ name:String)->Elevation {
            let at=Front(m,side.point(x,0.22),side.u)
            return Elevation(f:side,world:self,probe:residential.register(at,1.63,"barns/"+name))
        }
        let hall=view(main,9,"hall"), centre=view(entry,7,"entrance"), rooms=view(east,8,"rooms")
        let garden=view(west,10,"west"), back=view(rear,23,"north"), flank=view(right,11,"east")
        func light(_ e:Elevation,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int) {
            collect(.wood)
            e.window(x,0.081,width,low,high,cols,2,0x382d24,0x654730)
            collect(.wood,true)
        }
        for (e,xs) in [(hall,[1.45,3.55,7.8,10.05,12.26]),(garden,[2.32,7.17,11.31,13.87,18.3]),
                       (rooms,[1.64,4.27,8.71,10.98,15.03]),(flank,[1.75,5.51,7.74,11.85,15.91,20.84])] {
            for x in xs {
                let bottom=survey.height(e.f.point(x,0))-datum
                light(e,x,0.91,bottom+0.87,min(1.984,bottom+1.83),2)
            }
        }
        for x in [9.07,11.63,16.3,18.67,23.14,25.72] {light(back,x,1.34,0.8,1.81,3)}
        for x in [8.52,10.96,15.4,18.52,21.13] {light(centre,x,0.85,0.86,1.82,2)}
        for (e,x) in [(hall,5.74),(hall,16.83),(rooms,6.35),(rooms,13.01),(garden,9.23),(flank,18.33),(back,13.84)] {
            e.door(x,0.074,1.08,2.095,0x433226)
            collect(.wood)
        }
        for (f,w) in [(gable,8.7),(far,6.3),(shed,7.38)] {
            f.box(w/2,0.083,2.75,0.125,-0.4,2.31,dark)
            for i in 0..<18 {
                f.panel(w/2+(Double(i)-8.5)*0.14,0.154,0.132,-0.18,2.18,0x443329)
            }
            for s in [-1.0,1.0] {
                for y in [0.87,1.95] {f.box(w/2+s*0.94,0.172,0.7,0.038,y,y+0.056,metal)}
                f.box(w/2+s*0.084,0.177,0.045,0.064,1.17,1.37,metal)
            }
            f.box(w/2,0.142,2.95,0.231,2.18,2.32,boards)
            collect(.wood)
        }
        for (f,x) in [(gable,4.43),(far,3.15)] {
            f.panel(x,0.143,1.1,3.11,4.14,dark)
            for j in 0..<9 {
                let y=3.12+Double(j)*0.114
                f.box(x,0.162,1.04,0.091,y,y+0.063,0x513f33)
            }
            collect(.wood)
        }
        entry.box(4.5,0.079,2.52,0.16,-0.3,2.102,dark)
        for j in 0...1 {
            let x=3.95+Double(j)*1.1
            entry.box(x,0.173,1.08,0.075,0.12,2.036,j==0 ? 0xb6752d:0x493423)
            light(Elevation(f:Front(m,entry.point(0,0.15),entry.u),world:self,probe:centre.probe),x,0.81,0.78,1.95,1)
            entry.box(x+0.354,0.291,0.062,0.083,0.97,1.21,0xcba465)
        }
        entry.box(6.34,0.091,1.01,0.082,1.02,1.38,0xc8ab73)
        entry.sign("BARNS",0.76,0.123,0.136,1.272,0x332920,6.34)
        entry.sign("CENTRE",0.76,0.115,0.136,1.121,0x332920,6.34)
        entry.circle(6.34,0.148,1.699,0.135,0xf6e6c6)
        gable.box(4.37,0.099,3.74,0.118,2.48,2.98,0x23252a)
        gable.sign("THAME BARNS CENTRE",3.42,0.213,0.169,2.731,0xe9dabc,4.37)
        collect(.wood)
        for (f,x,y) in [(entry,1.2,2.04),(entry,14.18,2.04),(east,3.13,2.31),(east,16.31,2.31),
                        (main,0.21,2.22),(main,13.94,2.22),(west,6.31,2.22),(right,14.21,2.31)] {
            f.rod(f.pos(x,0.149,-0.26),f.pos(x,0.21,y),0.057,metal)
            collect(.metal)
        }
        // The narrow strip west of the barn is a walled yard in the
        // surface survey. Keep its long spine open down to the little shed.
        func barrier(_ f:Front,_ x:Double,_ z:Double,_ width:Double,_ depth:Double) {
            barnBarriers.append([f.point(x-width/2,z-depth/2),f.point(x+width/2,z-depth/2),
                                 f.point(x+width/2,z+depth/2),f.point(x-width/2,z+depth/2)])
        }
        let boundary=face(0,20.93,0,2.03)
        boundary.box(9.45,0,18.9,0.34,-0.4,1.89,stone)
        for j in 0..<36 {
            let x=0.2625+Double(j)*0.525
            boundary.box(x,0,0.518,0.408,1.89,1.97+0.014*cos(x*8),0x9b8a72)
        }
        barrier(boundary,9.45,0,18.9,0.36)
        collect(.stone)
        // The grain of the court paths follows the same terrain triangles
        // as player movement. Keep the centre of the lawn uncovered.
        m.offset=0
        func path(_ x:Double,_ d:Double,_ end:Double,_ depth:Double,_ tint:Int=0xb9a68b) {
            let p=b.at(x,d), q=b.at(end,d), r=b.at(end,depth), s=b.at(x,depth)
            for t in [[p,r,q],[p,s,r]] {
                let lo=PKey(floor(t.reduce(t[0],simd_min)/8)),hi=PKey(floor(t.reduce(t[0],simd_max)/8))
                for i in lo.x...hi.x {for j in lo.y...hi.y {
                    streetGrid[PKey(i,j),default:[]].append((t,0.066,.stone))
                }}
                surface(Array(t.reversed()),0.066,tint,road:true)
            }
        }
        path(0.18,0.7,9.1,21,0x88847e)
        path(9.1,0.53,17.8,1.15,0x88847e)
        path(17.8,0.7,40.55,3.19)
        path(17.8,3.19,23.65,13.11)
        path(17.8,13.11,20.77,17.51)
        // Quarter-circle paving follows the brick edging, tangent to both paths.
        path(20.77,13.11,23.62,17.51,0xaba18e)
        path(23.62,16.01,26.8,17.51,0xaba18e)
        for i in 0..<38 {
            let a=Double(i)*Double.pi/76, t=Double(i+1)*Double.pi/76
            let x=23.62+3.1*cos(t), last=23.62+3.1*cos(a)
            path(x,16.01-3.1*sin((a+t)/2),last,16.01,0xaba18e)
        }
        path(26.8,15.83,38.46,17.51)
        path(17.8,17.51,40.55,19.5)
        path(38.46,3.19,40.55,17.51)
        let court=Front(m,b.origin,b.axis)
        func level(_ x:Double,_ d:Double)->Double {survey.height(b.at(x,d))-datum}
        m.offset=datum
        let cx=24.06, cd=14.75, seatBase=level(cx,cd)
        // Low round brick seat with a segmented timber cap.
        var seatPlan=[P]()
        for j in 0..<32 {
            func pt(_ k:Int,_ rad:Double,_ y:Double)->V {
                let a=Double(k)*Double.pi/16
                return court.pos(cx+rad*cos(a),-cd+rad*sin(a),seatBase+y)
            }
            m.quad(pt(j,0.864,-0.16),pt(j+1,0.864,-0.16),pt(j+1,0.864,0.49),pt(j,0.864,0.49),brick)
            m.quad(pt(j,0.92,0.49),pt(j+1,0.92,0.49),pt(j+1,0.92,0.584),pt(j,0.92,0.584),0xb5926d)
            m.tri(pt(j,0.92,0.584),pt(j+1,0.92,0.584),pt(0,0,0.584),0xcfb188)
            let a=pt(j,0.86,0)
            seatPlan.append(P(a.x,a.z))
        }
        barnBarriers.append(seatPlan)
        collect(.stone)
        for (f,len) in [(face(21.79,4.02,21.79,15.91),11.89),(face(21.79,4.02,27,4.02),4.77),
                        (face(28.64,4.02,38,4.02),9.16)] {
            let y=level(21.79,4.02)
            f.box(len/2,0,len,0.27,-0.28,y+0.51,brick)
            f.box(len/2,0,len,0.305,y+0.51,y+0.582,0x754536)
            barrier(f,len/2,0,len,0.27)
            collect(.stone)
        }
        for (s,len) in [(face(22.07,13.17,22.07,17),3.29),(face(24.68,16.71,27.7,16.71),2.71)] {
            s.box(len/2,0,len,0.414,seatBase+0.47,seatBase+0.576,0xcbb594)
            for x in [0.15,len/2,len-0.15] {s.box(x,0,0.22,0.38,-0.18,seatBase+0.47,brick)}
            barrier(s,len/2,0,len,0.414)
            collect(.wood)
        }
        // Rose walk, rail bench and timber arch as seen from the courtyard.
        for x in [26.65,28.55] {
            court.box(x,-4.02,0.153,0.153,0,2.77,0x815b3b)
            barrier(court,x,-4.02,0.153,0.153)
        }
        court.box(27.6,-4.02,2.74,0.208,2.66,2.84,0x926e4c)
        collect(.wood)
        let seat=face(30.42,15.73,31,15.73)
        let y=level(30.42,15.73)
        for j in 0..<6 {
            let z=Double(j)*0.085-0.212
            seat.box(0,z,2.21,0.043,y+0.486,y+0.52,metal)
        }
        for x in [-1.04,0.0,1.04] {
            for z in [-0.23,0.23] {seat.rod(seat.pos(x,z,y-0.06),seat.pos(x,z,y+0.503),0.021,metal)}
            seat.rod(seat.pos(x,-0.23,y+0.503),seat.pos(x,-0.349,y+0.943),0.019,metal)
        }
        for j in 0...4 {
            let t=Double(j)/4
            seat.rod(seat.pos(-1.04,-0.23-0.119*t,y+0.503+0.44*t),seat.pos(1.04,-0.23-0.119*t,y+0.503+0.44*t),0.015,metal)
        }
        barrier(seat,0,0,2.16,0.49)
        collect(.metal)
        // Curved soldier course around the paved seating area.
        for j in 0..<38 {
            func edge(_ k:Double,_ radius:Double)->V {
                let t=Double.pi*k/76
                let p=b.at(23.62+radius*cos(t),16.01-radius*sin(t))
                return v(p,survey.height(p)-datum+0.086)
            }
            let a=Double(j), end=a+0.949
            m.quad(edge(a,3.04),edge(end,3.04),edge(end,3.19),edge(a,3.19),j%3==0 ? 0x9b543d:0x934734)
        }
        let leaves=[0x3e5a29,0x566e31,0x2d491e,0x536331,0x34522c]
        func sprig(_ root:V,_ seed:Int,_ scale:Double) {
            for j in 0..<13 {
                let t=Double(seed*17+j)*2.39996
                let branch=V(sin(t),0.44+cos(t*3),cos(t))*scale
                let w=V(branch.z,0,-branch.x)*0.43
                let mid=root+branch*0.56
                let tip=root+branch-V(0,0.22*scale,0)
                m.quad(root,mid-w,tip,mid+w,leaves[(seed+j)%5])
                m.tri(mid-w,mid+w,mid+V(0,scale*0.22,0),leaves[(seed+j+1)%5])
            }
        }
        func bloom(_ centre:V,_ seed:Int,_ radius:Double) {
            let t=Double(seed)*2.39996
            let axis=normalize(V(0.82*sin(t),0.59+0.45*cos(t*3),0.72))
            let u=normalize(cross(axis,V(0,1,0))), w=cross(axis,u)
            let ink=[0xd4234e,0xf04663,0xea7086,0xc41c45,0xf582a4,0xe83965,0xffdbd7][seed%7]
            for j in 0..<6 {
                let a=Double(j)*Double.pi/3+t
                let r=(u*cos(a)+w*sin(a))*radius
                let side=cross(axis,r)*0.54
                let cup=centre+r*0.72+axis*radius*0.31
                m.quad(centre,cup-side,centre+r+axis*radius*0.54,cup+side,ink)
            }
            let mid=centre+axis*radius*0.25
            m.tri(mid-u*radius*0.29,mid+w*radius*0.3,mid+u*radius*0.29,0xffcc79)
        }
        // Tall hollyhock spikes rise above the denser red and pink roses.
        for j in 0..<47 {
            let x=25.56+Double(j)*0.264, seed=Double(j)*2.39996
            let d=18.72+0.24*cos(seed), low=level(x,d)
            let base=court.pos(x,-d,low), head=court.pos(x+0.19*sin(seed),-d+0.29,low+0.94+0.35*sin(seed*1.72))
            court.rod(base,head,0.018,0x493e24,5)
            for k in 0..<8 {
                let t=Double(k+1)/8, a=seed+Double(k)*2.4
                let stem=base+(head-base)*t, branch=V(cos(a),0.5,sin(a))*0.218
                sprig(stem+branch,j*8+k,0.235)
                if k>2 {bloom(stem+branch*1.56,j*5+k,0.071+0.016*sin(a))}
            }
            if j%5==1 {
                let tip=head+V(0.085,0.83,0.06)
                court.rod(head,tip,0.012,0x49602e,5)
                for k in 0..<9 {
                    let t=Double(k)/9, a=t*24
                    bloom(head+(tip-head)*t+V(cos(a),0,sin(a))*0.053,j+k,0.067-0.032*t)
                }
            }
        }
        for (i,x) in [26.65,28.55].enumerated() {
            let y=level(x,4.02)
            court.box(x,-4.02,0.42,0.47,y,y+0.42,0x746e64)
            court.box(x,-4.02,0.48,0.52,y+0.41,y+0.48,0xb2aba0)
            for j in 0..<30 {
                let a=Double(j)*1.725
                let root=court.pos(x+0.128*sin(a),-4.02+0.126*cos(a),y+0.47+Double(j)*0.071)
                sprig(root,41+j+i,0.153)
                if j%4==0 {bloom(root+V(0,0.05,0.12),j+3,0.048)}
            }
        }
        barrier(court,32.96,-4.58,8.48,0.54)
        for j in 0..<22 {
            let x=28.98+Double(j)*0.379
            for k in 0..<5 {
                let root=court.pos(x,-4.58+0.22*cos(Double(k+j)),0.29+Double(k)*0.19+0.16*sin(x*3))
                sprig(root,j+k,0.42)
            }
        }

    }
}

extension Barns {
    static func check(_ world:World) throws {
        let roof=world.roofs[id]!, y=world.survey.height(centre)+roof.base-2
        struct Profile:Encodable {let points:[P], vertices:[V], faces:[Int], base:Double}
        let model=Profile(points:plan,vertices:roof.vertices,faces:roof.faces,base:y+2+world.survey.datum)
        try JSONEncoder().encode(model).write(to:URL(fileURLWithPath:"build/barns-roof.json"))
        for r in ranges {
            let at=r.point(r.ridge,(r.start+r.end)/2)
            let hit=world.contact(v(at,y+10),v(at,y+1))
            precondition(abs((hit?.point.y ?? -100)-y-r.peak-0.11)<0.015)
        }
        // Two formerly blocked sight lines through the west yard and the
        // courtyard arch. Verify both movement and projectile clearance.
        for (x,from,to) in [(4.1,2.1,19.5),(27.6,1.3,15.2)] {
            for j in 0...45 {precondition(world.clear(at(x,from+(to-from)*Double(j)/45)))}
            precondition(world.unobstructed(v(at(x,from),y+1.6),v(at(x,to),y+1.6)))
        }
        for (x,d) in [(0.0,12.5),(24.06,14.75),(30.42,15.73),(26.65,4.02),(21.79,9.5)] {
            precondition(!world.clear(at(x,d)))
        }
        func strike(_ x:Double,_ d:Double,_ h:Double,_ end:Double)->SurfaceKind? {
            world.contact(v(at(x,d),y+h),v(at(x,end),y+h))?.material
        }
        precondition(strike(21.54,16.9,1.18,19.8) == .glass)
        precondition(strike(30.42,14.0,world.survey.height(at(30.42,15.73))-y+0.50,16.7) == .metal)
        precondition(strike(26.65,3,1.5,5) == .wood)
        precondition(world.streetLayer(at(30.42,16.51)).1 == .stone)
        print("Verified five Barns Centre ridges, yard and arch traversal, entry glass and garden cover")
    }
}
