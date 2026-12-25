import Foundation
import simd

enum ChurchCorner {
    static let brick=9000000173, alms=9000000174, stand=313068304
    static let houses=[brick,alms]
    static let a=P(-301.57,-237.71), u=normalize(P(6.93,4.25)), n=P(-u.y,u.x)
    static func fit(_ roofs:inout [Int:Roof],_ survey:Survey) {
        roofs.removeValue(forKey:stand) // open pavilion, modelled separately
        for b in survey.buildings where houses.contains(b.id) {
            let pts=b.points, old=roofs[b.id]!
            let origin=b.id==alms ? pts[2]:pts[0]
            let street=b.id==alms ? pts[3]-origin:pts[1]-origin
            let along=b.id==alms ? normalize(origin-pts[1]):n
            let across=P(along.y,-along.x)
            let ground=survey.height(pts.reduce(P.zero,+)/Double(pts.count))
            let base=2.75+survey.height(origin+street/2)-ground
            func depth(_ p:V)->Double {dot(origin-P(p.x,p.y),along)}
            func x(_ p:V)->Double {dot(P(p.x,p.y)-origin,across)}
            let mesh:Roof
            if b.id==alms {
                mesh=old.sectioned([2.25],axis:x).sectioned([25.3,26.25],axis:depth)
            } else {
                mesh=old.sectioned([2.74,4,5.48,7.1],axis:depth)
                    .sectioned([0.5,5.66],axis:{x($0)+0.045*depth($0)})
            }
            let vertices=mesh.vertices.map { p -> V in
                let d=depth(p), w=x(p)
                let y:Double
                if b.id==alms {
                    let gable=6.76-abs(w-2.25)*1.02
                    y=gable+(3.22-gable)*min(1,max(0,(d-25.3)/0.95))
                } else {
                    let cross=6.09-abs(d-2.74)*0.613
                    let back=5.85-abs(w+0.045*d-5.66)*0.551
                    y=d<3 ? cross:max(3,max(cross,back))
                }
                return V(p.x,p.y,y-2.75)
            }
            roofs[b.id]=Roof(kind:"gable",base:base,vertices:vertices,faces:mesh.faces,edges:mesh.edges)
        }
    }
}

// Cull the individual window bays and ironwork panels before tracing rays.
struct CornerPart {
    var lo=V(repeating:1e6), hi=V(repeating:-1e6)
    var faces=[(V,V,V,SurfaceKind)]()
    func intersects(_ a:V,_ b:V)->Bool {
        lo.x<=b.x && lo.y<=b.y && lo.z<=b.z && hi.x>=a.x && hi.y>=a.y && hi.z>=a.z
    }
    /// Vertical pane, including angled returns, independent of decorative stock.
    init(glassFrom a:V,to b:V,height:Double) {
        let up=V(0,height,0)
        faces=[(a,b,b+up,.glass),(a,b+up,a+up,.glass)]
        lo=simd_min(a,b);hi=simd_max(a,b)+up
    }
    init(_ m:Batch,_ start:Int,_ kind:SurfaceKind,_ glazed:Bool=false) {
        for j in stride(from:start,to:m.vert.count,by:3) {
            let a=V(m.vert[j].pos), b=V(m.vert[j+1].pos), c=V(m.vert[j+2].pos)
            lo=simd_min(lo,simd_min(a,simd_min(b,c)))
            hi=simd_max(hi,simd_max(a,simd_max(b,c)))
            faces.append((a,b,c,glazed && j<start+12 ? .glass:kind))
        }
    }
}

extension World {
    func churchCorner(_ b:Building,_ m:Batch,_ h:Double) {
        let alms=b.id==ChurchCorner.alms, p=b.points
        let wall=alms ? 0xe8e5da:0xa45b41, clay=0x774736
        let oak=0x272326, iron=0x302f2e, sash=0xeee9da
        roofs[b.id]!.draw(m,h,clay,wall,customEaves:true)
        for (a,c) in edges(p) {m.wall(a,c,-1.15,h,wall)}
        let f=alms ? Front(m,p[2],p[3]-p[2]):Front(m,p[0],p[1]-p[0])
        m.offset=survey.height(f.point(alms ? 2.25:4.065,0))
        var start=m.vert.count
        func collect(_ kind:SurfaceKind = .wood,_ glazed:Bool=false) {
            if m.vert.count>start {cornerParts.append(CornerPart(m,start,kind,glazed))}
            start=m.vert.count
        }
        func view(_ side:Front,_ x:Double,_ name:String)->Elevation {
            let here=Front(m,side.point(x,0.12),side.u)
            return Elevation(f:side,world:self,probe:residential.register(here,3.04,"corner/"+name))
        }
        func light(_ e:Elevation,_ x:Double,_ z:Double,_ w:Double,_ lo:Double,_ hi:Double,_ cols:Int,_ rows:Int) {
            collect()
            e.window(x,z,w,lo,hi,cols,rows,alms ? oak:sash,alms ? oak:sash)
            collect(.wood,true)
        }
        if !alms {
            let east=Front(m,p[1],p[2]-p[1]), west=Front(m,p[0],p[0]-p.last!)
            let face=view(f,4,"brick"), lane=view(east,23,"road"), yard=view(west,-27,"back")
            func sashBay(_ e:Elevation,_ x:Double,_ y:Double,_ w:Double) {
                light(e,x,0.028,w,y,y+1.23,3,4)
                e.f.box(x,0.071,w+0.2,0.154,y-0.1,y-0.045,0xd4c4a8)
                for i in -5...5 {
                    let span=(w+0.18)/11, j=Double(i)
                    e.strip(P(x+j*span,y+1.27),P(x+j*span*1.12,y+1.47),0.049,span-0.009,i%2==0 ? 0x834534:0x934e3b)
                }
                collect(.stone)
            }
            for (s,len,top) in [(f,8.13,4.38),(east,47.7,4.39),(west,-55.5,2.95)] {
                s.box(len/2,0.021,abs(len),0.06,-0.5,0.365,0x443a35)
                s.box(len/2,0.08,abs(len),0.18,top-0.145,top,0x55382c)
                s.rod(s.pos(0,0.19,top),s.pos(len,0.19,top),0.067,iron)
                collect(.metal)
            }
            for x in [1.52,4.0,6.53] {
                sashBay(face,x,2.78,1.04)
                if x != 4 {sashBay(face,x,0.84,1.24)}
            }
            face.door(4,0.05,1.01,2.24,0x314641)
            for (j,x) in [1.57,4.18,8.72,12.12,16.58,20.45,22.94,27.18,29.73,33.86,37.4,41.51,45.21].enumerated() {
                sashBay(lane,x,2.76,1.02)
                sashBay(lane,x,0.84,j%3==0 ? 1.33:1.04)
            }
            for (i,x) in [5.67,7.17,14.48,24.51,31.52].enumerated() {
                lane.door(x,0.038,0.96,2.14,[0x303c49,0x52332f,0x30443d][i%3])
                east.box(x,0.14,1.28,0.32,2.17,2.26,sash)
                collect()
            }
            for j in 0..<12 {sashBay(yard,-2.1-Double(j)*4.48,0.91,1.27)}
            for x in [0.24,10.43,18.75,26.1,35.88,47.42] {
                east.rod(east.pos(x,0.115,0.19),east.pos(x,0.18,4.4),0.053,iron)
                collect(.metal)
            }
            for x in [6.43,18.76,28.46,39.67] {lane.chimney(x,-2.57,4.91,6.69,3);collect(.stone)}
            return
        }
        let face=view(f,2.25,"gable")
        let lane=view(Front(m,p[2],p[2]-p[1]),-14,"church")
        let yard=view(Front(m,p[3],p[0]-p[3]),14,"garden")
        // Narrow diamond leading, clipped to each opening.
        func lead(_ face:Front,_ x:Double,_ z:Double,_ width:Double,_ low:Double,_ high:Double) {
            let left=x-width/2+0.078, right=x+width/2-0.078
            for sign in [-1.0,1.0] {
                for j in -12...12 {
                    let y=(low+high)*0.5+Double(j)*0.21
                    let a=max(left,x+(sign>0 ? low-y:y-high)/1.53)
                    let b=min(right,x+(sign>0 ? high-y:y-low)/1.53)
                    if b-a>0.015 {
                        let shift=P(0,0.008)
                        let p=P(a,y+(a-x)*1.53*sign), q=P(b,y+(b-x)*1.53*sign)
                        func pt(_ v:P)->V {face.pos(v.x,z,v.y)}
                        m.quad(pt(p-shift),pt(q-shift),pt(q+shift),pt(p+shift),iron)
                    }
                }
            }
        }
        // Projecting first floor, exposed joists and scalloped bargeboards.
        f.box(2.25,0.157,4.5,0.34,2.52,4.48,wall)
        m.tri(f.pos(0,0.327,4.48),f.pos(4.5,0.327,4.48),f.pos(2.25,0.327,6.76),wall)
        for x in [0.09,0.91,3.52,4.41] {
            f.box(x,0.042,0.135,0.112,0.19,2.55,oak)
            f.box(x,0.361,0.135,0.092,2.51,4.49,oak)
        }
        f.box(2.25,0.046,4.5,0.13,-0.45,0.32,oak)
        f.box(2.25,0.365,4.56,0.14,2.46,2.67,oak)
        f.box(2.25,0.37,4.64,0.12,4.32,4.52,oak)
        f.box(2.25,0.37,2.54,0.11,5.48,5.62,oak)
        f.box(2.25,0.37,0.14,0.11,4.44,6.77,oak)
        for j in 0...10 {f.box(0.1+0.43*Double(j),0.237,0.135,0.5,2.32,2.49,oak)}
        for s in [-1.0,1.0] {
            face.strip(P(2.25+s*1.14,2.59),P(2.25+s*2.18,4.31),0.417,0.154,oak)
            let tip=P(2.25,6.87), end=P(2.25+s*2.56,4.25)
            face.strip(tip,end,0.511,0.207,oak)
            m.quad(f.pos(tip.x,0.53,tip.y),f.pos(end.x,0.53,end.y),f.pos(end.x,-0.12,end.y),f.pos(tip.x,-0.12,tip.y),clay)
            for i in 1...14 {
                let t=tip+(end-tip)*Double(i)/15
                let base=P(t.x-s*0.063,t.y-0.084)
                face.strip(base,base+P(-s*0.085,-0.086),0.502,0.064,oak)
                face.strip(base+P(-s*0.074,-0.075),base+P(-s*0.105,-0.107),0.505,0.12,oak)
            }
        }
        f.rod(f.pos(2.25,0.45,6.4),f.pos(2.25,0.45,7.36),0.041,oak)
        f.box(2.25,0.094,1.29,0.23,-0.16,0.86,wall)
        f.box(2.25,0.1,1.34,0.247,-0.2,0.32,oak)
        for (z,y,top) in [(0.188,0.86,2.27),(0.695,3.04,4.46)] {
            f.box(2.25,z-0.16,1.35,0.326,y-0.065,top,oak)
            light(face,2.25,z+0.016,1.28,y,top,2,1)
            f.box(2.25,z+0.074,1.26,0.057,top-0.43,top-0.37,oak)
            lead(f,2.25,z+0.06,1.28,y>2 ? y+0.04:top-0.37,top-0.07)
            for s in [-1.0,1.0] {
                let side=Front(m,f.point(2.25+s*0.683,z-0.155),-s*f.n)
                side.panel(0,0,0.262,y+0.07,top-0.08,0x40515a)
                side.box(0,0.018,0.3,0.045,top-0.43,top-0.37,oak)
                f.box(2.25+s*0.46,z-0.11,0.114,0.364,y-0.237,y-0.067,oak)
            }
        }
        f.box(2.25,0.574,1.57,0.538,4.46,4.56,oak)
        m.quad(f.pos(1.46,0.86,4.56),f.pos(3.04,0.86,4.56),f.pos(2.61,0.325,4.91),f.pos(1.89,0.325,4.91),clay)
        for s in [-1.0,1.0] {
            let x=2.25+s*0.79
            m.tri(f.pos(x,0.86,4.56),f.pos(x,0.325,4.56),f.pos(2.25+s*0.36,0.325,4.91),clay)
        }
        collect()
        for (e,s) in [(lane,-1.0),(yard,1.0)] {
            let side=e.f
            for y in [0.28,1.14,2.44,4.32] {
                side.box(s*12.69,0.032,25.39,0.102,y<0.3 ? -0.5:y,y+0.112,oak)
            }
            side.rod(side.pos(0,0.16,4.43),side.pos(s*25.39,0.16,4.43),0.065,iron)
            for j in 0...8 {
                let x=s*Double(j)*3.16
                side.box(x,0.057,0.135,0.104,0.12,4.47,oak)
                if j<8 {
                    let step=s*(j%2==0 ? 1.0:-1.0)
                    let a=j%2==0 ? x:x+s*3.16
                    e.strip(P(a,2.51),P(a+step*1.18,4.37),0.114,0.103,oak)
                }
                collect()
            }
            for d in [1.73,7.86,14.18,20.44] {
                light(e,s*d,0.098,1.1,1.2,2.34,2,3)
                if s<0 {light(e,s*d,0.099,0.91,2.83,4.19,2,3)}
            }
            for d in [8.98,18.95] {
                side.rod(side.pos(s*d,0.154,0.2),side.pos(s*d,0.154,4.49),0.049,iron)
            }
            collect(.metal)
        }
        for d in [4.67,11.06,17.38,23.7] {
            yard.door(d,0.135,0.94,2.22,oak)
            yard.f.box(d,0.41,1.42,0.86,2.24,2.35,oak)
            yard.f.box(d-0.67,0.22,0.17,0.2,1.85,2.1,0xe3ce96)
            yard.f.box(d-0.67,0.22,0.22,0.24,2.1,2.17,iron)
            collect()
        }
        for d in [4.07,12.41,21.6] {yard.chimney(d,-2.14,5.45,7.39,3);collect(.stone)}
        for x in [1.73,7.86,14.18,20.44] {
            let s=yard.f
            s.box(x,-0.37,1.51,1.04,4.19,5.29,wall)
            m.tri(s.pos(x-0.77,0.155,5.27),s.pos(x+0.77,0.155,5.27),s.pos(x,0.155,6.17),wall)
            for sign in [-1.0,1.0] {
                let a=x+sign*0.915
                m.quad(s.pos(x,0.31,6.22),s.pos(a,0.31,5.21),s.pos(a,-0.82,5.21),s.pos(x,-1.81,6.22),clay)
                yard.strip(P(x,6.22),P(a,5.21),0.32,0.122,oak)
            }
            s.box(x,0.17,0.1,0.094,5.17,6.55,oak)
            light(yard,x,0.172,1.42,3.35,5.23,3,4)
        }
        let far=P(-271.98,-219.25), gate=Front(m,p[3],far-p[3]), width=distance(far,p[3])
        let stone=0xb3a389
        for x in [1.56,3.32,width-0.32] {
            gate.box(x,0,0.435,0.49,-0.42,2.34,stone)
            for (w,y) in [(0.577,0.38),(0.563,2.21),(0.656,2.34),(0.497,2.43),(0.332,2.51)] {
                gate.box(x,0,w,w,y-0.08,y+0.024,0xc3b89f)
            }
            collect(.stone)
        }
        for (l,r) in [(0.0,1.56),(3.32,width)] {
            gate.box((l+r)/2,0,r-l,0.32,-0.57,0.89,stone)
            gate.box((l+r)/2,0,r-l,0.39,0.86,0.98,0xcebea6)
            collect(.stone)
        }
        for y in [1.07,1.82] {gate.box(width/2,0,width,0.07,y,y+0.044,iron)}
        gate.box(2.44,0,1.72,0.08,0.21,0.31,iron)
        for i in 1..<74 {
            let x=Double(i)*width/74
            gate.rod(gate.pos(x,0,(x>1.56 && x<3.32) ? 0.28:0.94),gate.pos(x,0,1.93),0.018,iron,5)
            if i%9==0 {collect(.metal)}
        }
        collect(.metal)
        cornerBarriers.append([gate.point(0,-0.2),gate.point(width,-0.2),gate.point(width,0.2),gate.point(0,0.2)])
        for j in 0..<18 {
            let x=Double(j)*0.82+0.91
            yard.f.box(x,1.63,0.84,0.62,-0.36,0.48+0.04*sin(x),j%2==0 ? 0x475621:0x475d2a)
            if j%2==1 {yard.f.flowers(x,1.66,0.5,17+j)}
        }
    }

    func bandstand(_ m:Batch,_ c:P) {
        let f=Front(m,c,ChurchCorner.u), iron=0x203932, gold=0xc6a15c, zinc=0x526c61
        // The narrow garden walk fans out into a paved apron under the canopy.
        // Ground surfaces follow terrain, independently of the level ironwork.
        let level=m.offset
        m.offset=0
        func path(_ a:P,_ b:P,_ d:P,_ e:P) {
            for tri in [[a,b,d],[a,d,e]] {
                let lo=PKey(floor(tri.reduce(tri[0],simd_min)/8))
                let hi=PKey(floor(tri.reduce(tri[0],simd_max)/8))
                for i in lo.x...hi.x {for j in lo.y...hi.y {
                    streetGrid[PKey(i,j),default:[]].append((tri,0.071,.asphalt))
                }}
                surface(Array(tri.reversed()),0.071,0x857f73)
            }
        }
        path(f.point(-4.38,-4.1),f.point(4.35,-4.1),f.point(4.35,4.1),f.point(-4.38,4.1))
        path(f.point(-1.68,4.1),f.point(1.63,4.1),f.point(0.27,26.8),f.point(-3.64,26.8))
        m.offset=level
        var start=m.vert.count
        func collect() {
            cornerParts.append(CornerPart(m,start,.metal))
            start=m.vert.count
        }
        func at(_ i:Int,_ r:Double,_ y:Double)->V {
            let a=(Double(i)-0.5)*Double.pi/4
            return f.pos(sin(a)*r,cos(a)*r,y)
        }
        let profile:[(Double,Double,Int)]=[(3.52,3.04,iron),(3.58,3.17,iron),(3.53,3.24,zinc),
            (2.99,3.33,zinc),(2.35,3.51,zinc),(1.89,3.74,zinc),(1.61,4.02,zinc),
            (1.46,4.34,iron),(1.49,4.45,gold),(1.44,4.54,zinc),(1.36,4.91,zinc),
            (1.2,5.25,zinc),(0.96,5.53,zinc),(0.68,5.72,zinc),(0.27,5.85,iron),(0.01,5.9,iron)]
        for i in 0..<8 {
            let a=at(i,3,0), b=at(i+1,3,0)
            let p=P(a.x,a.z), q=P(b.x,b.z), bay=Front(m,p,q-p), w=distance(p,q)
            for ((r,y,t),(s,h,_)) in zip(profile,profile.dropFirst()) {
                m.quad(at(i,r,y),at(i+1,r,y),at(i+1,s,h),at(i,s,h),t)
                f.rod(at(i,r,y),at(i,s,h),0.025,iron,5)
            }
            m.tri(at(i,3.52,3.04),at(i+1,3.52,3.04),v(c,3.22),0x897e68)
            collect()
            f.rod(a,at(i,3,3.15),0.058,iron,10)
            for (r,lo,hi) in [(0.136,-0.23,0.19),(0.09,0.18,0.96),(0.115,0.96,1.04),(0.081,2.64,2.79),(0.124,2.79,3.07)] {
                f.rod(at(i,3,lo),at(i,3,hi),r,iron,10)
                f.rod(at(i,3,hi),at(i,3,hi+0.035),r+0.012,gold,10)
            }
            cornerBarriers.append([bay.point(-0.1,-0.1),bay.point(0.1,-0.1),bay.point(0.1,0.1),bay.point(-0.1,0.1)])
            collect()
            if i%4 != 0 {
                bay.box(w/2,0,w,0.066,0.14,0.98,iron)
                bay.box(w/2,0,w,0.113,0.97,1.045,0x151f1b)
                for j in 0...8 {bay.box(w*Double(j)/8,0,0.027,0.085,0.18,0.92,0x31443b)}
                cornerBarriers.append([p,q])
            }
            bay.box(w/2,0,w,0.106,2.93,3.11,iron)
            for s in [-1.0,1.0] {
                func arc(_ j:Int)->V {
                    let t=Double(j)*Double.pi/20
                    return bay.pos(w/2+s*(w/2-0.64+0.64*cos(t)),0,2.34+0.62*sin(t))
                }
                for j in 0..<10 {
                    bay.rod(arc(j),arc(j+1),0.033,iron)
                    if j%2==1 {bay.rod(arc(j),bay.pos((1+s)*w/2,0,2.95),0.018,iron)}
                }
            }
            for j in 0..<12 {
                let x=(Double(j)+0.5)*w/12
                bay.rod(bay.pos(x-0.08,0,2.95),bay.pos(x,0,2.841),0.019,iron)
                bay.rod(bay.pos(x,0,2.841),bay.pos(x+0.08,0,2.95),0.019,iron)
            }
            collect()
        }
        f.rod(v(c,5.81),v(c,6.99),0.039,iron)
        for y in [5.93,6.21,6.81] {f.rod(v(c,y),v(c,y+0.103),0.089,gold,10)}
        f.rod(f.pos(-0.53,0,6.55),f.pos(0.56,0,6.55),0.023,iron)
        m.tri(f.pos(0.69,0,6.55),f.pos(0.39,0,6.68),f.pos(0.39,0,6.42),gold)
        f.panel(-0.41,0,0.27,6.44,6.66,iron)
        collect()
    }
}

extension ChurchCorner {
    static func check(_ world:World) throws {
        struct Profile:Encodable {let vertices:[V], faces:[Int], base:Double}
        for b in world.survey.buildings where houses.contains(b.id) {
            let model=world.roofs[b.id]!
            let level=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))+world.survey.datum
            let export=Profile(vertices:model.vertices,faces:model.faces,base:level+model.base)
            try JSONEncoder().encode(export).write(to:URL(fileURLWithPath:"build/corner-\(b.id).json"))
            let i=b.id==alms ? 2:0
            let f=Front(Batch(),b.points[i],b.points[i+1]-b.points[i])
            let ground=world.survey.height((b.points[i]+b.points[i+1])/2)
            func hit(_ x:Double,_ h:Double)->Contact? {
                world.contact(f.pos(x,1.3,ground+h),f.pos(x,-0.2,ground+h))
            }
            if b.id==alms {
                precondition(hit(2.48,3.54)?.material == .glass)
                precondition(hit(0.92,1.38)?.material == .wood)
            } else {
                precondition(hit(1.42,1.61)?.material == .glass)
                precondition(hit(4,0.65)?.material == .wood)
                for (x,d,y) in [(3.1,2.74,6.09),(5.66-0.045*14,14.0,5.85)] {
                    let p=f.point(x,-d)
                    let roof=world.contact(v(p,ground+10),v(p,ground+2))
                    precondition(abs((roof?.point.y ?? -100)-ground-y)<0.035)
                }
            }
        }
        let plan=world.town.buildings.first{$0.id==stand}!.points
        let c=plan.reduce(P.zero,+)/Double(plan.count), ground=world.survey.height(c)
        let post=c+u*(3*sin(Double.pi/8))+n*(3*cos(Double.pi/8))
        precondition(!world.clear(post) && world.clear(c) && world.streetLayer(c).1 == .asphalt)
        for i in -8...8 {precondition(world.clear(c+n*(Double(i)*0.46)))}
        precondition(world.unobstructed(v(c+n*4,ground+1.6),v(c-n*4,ground+1.6)))
        for (start,end) in [(v(post+n,ground+1.6),v(post-n,ground+1.6)),
                            (v(c,ground+0.6),v(c+u*4,ground+0.6)),(v(c,ground+1),v(c,ground+8))] {
            precondition(world.contact(start,end)?.material == .metal)
        }
        print("Verified Church Road roof ridges, window and door contacts and open bandstand bays")
    }
}

extension ChurchCorner {
    // Follow the generated road edge, including the four facets of the return.
    // The survey controls the street alignment. Paint lengths and occupancy
    // are visual estimates from the oblique High Street photograph.
    static let turn=P(-288.75655,-227.94104)
    static let along=normalize(P(-272.68854,-260.32361)-turn)
    static let intoRoad=P(along.y,-along.x)
    static let cars:[(Double,Double,Int)]=[(10.86,1.12,0x21232a),(16.72,1.26,0x38414a),
                                         (22.52,1.19,0x243650),(28.65,1.15,0x545353)]
    static func position(_ x:Double,_ d:Double)->P {a+u*x-n*d}
}

extension World {
    func churchParking() {
        for (d,offset,colour) in ChurchCorner.cars {
            let p=ChurchCorner.turn+ChurchCorner.along*d+ChurchCorner.intoRoad*offset
            parkedCar(p,ChurchCorner.along,colour,0.05)
        }
    }

    func churchPavement(_ data:Streets) {
        let c=ChurchCorner.self
        let high=P(-284.2567,-223.55106), lane=P(-272.68854,-260.32361)
        guard let found=data.walls.first(where:{$0.contains(high)}), let first=found.firstIndex(of:high) else {
            preconditionFailure("Church Road kerb moved")
        }
        // The outline may start at any corner. Begin just before this one.
        let loop=found.first==found.last ? Array(found.dropLast()):found, from=(first%loop.count+loop.count-1)%loop.count
        let ring=Array(loop[from...]+loop[..<from]), i=1
        guard let j=ring.firstIndex(of:lane), j>i else {preconditionFailure("Church Road kerb moved")}
        let street=normalize(ring[i-1]-high)
        let points=[high+street*10.4]+Array(ring[i..<j])+[c.turn+c.along*32.5]
        let normal=zip(points,points.dropFirst()).map { a,b -> P in
            let d=normalize(b-a)
            return P(d.y,-d.x)
        }
        let joins=points.indices.map { j -> P in
            let a=normal[max(0,j-1)], b=normal[min(j,normal.count-1)]
            return (a+b)/(1+dot(a,b))
        }
        for j in normal.indices {
            let p=points[j], q=points[j+1]
            func strip(_ lo:Double,_ hi:Double,_ y:Double,_ colour:Int,_ start:Double=0,_ end:Double=1) {
                func point(_ f:Double,_ offset:Double)->P {
                    let side=joins[j]+(joins[j+1]-joins[j])*f
                    return p+(q-p)*f+side*offset
                }
                surface([point(start,lo),point(end,lo),point(end,hi),point(start,hi)],y,colour,road:true)
            }
            strip(0,0.084,0.054,0x3e3b39)
            strip(0.091,0.17,0.058,0xcdb469)
            strip(0.247,0.326,0.058,0xcdb469)
            // Individual kerbstones and their recessed bedding joints.
            let span=distance(p,q)
            let count=max(1,Int((span/0.912).rounded()))
            for k in 0..<count {
                let fraction=Double(k)/Double(count)
                strip(-0.155,0,0.158,0x3e3b39,fraction,fraction+0.013/span)
                let tint=[0xa39b8d,0x9c9486,0xb2aba0,0x978e7e][(k+j)%4]
                strip(-0.152,0,0.157,tint,fraction+0.013/span,Double(k+1)/Double(count))
            }
        }
        // Patches and inset two-leaf utility cover just behind the radius.
        // Narrow rims leave the surrounding pavement at the normal walk height.
        func pad(_ x:Double,_ d:Double,_ w:Double,_ depth:Double,_ y:Double,_ tint:Int) {
            let p=c.position(x,d), r=c.u*w/2, s=c.n*depth/2
            surface([p-r-s,p-r+s,p+r+s,p+r-s],y,tint,road:true)
        }
        pad(17.67,-1.56,2.13,1.31,0.151,0x8c867b)
        pad(17.67,-1.56,1.79,0.82,0.154,0x3e3b39)
        for side in [-1.0,1.0] {
            let x=17.67+side*0.442
            pad(x,-1.56,0.865,0.781,0.157,0xaba18e)
            for s in [-1.0,1.0] {
                for t in [-1.0,1.0] {
                    pad(x+s*0.28,-1.56+t*0.192,0.058,0.096,0.16,0x3e3b39)
                }
            }
        }
        for i in 0..<24 {
            let d=0.25+Double(i)*0.961
            let p=c.turn+c.along*(d+1.64)-c.intoRoad*0.194
            let edge=p+c.intoRoad*max(0,(6.3-d)*0.109)
            ribbon(edge,p-c.intoRoad*0.61,0.014,0.152,0x3e3b39,road:true)
            ribbon(p-c.intoRoad*0.61,p-c.intoRoad*0.61+c.along*0.961,0.014,0.152,0x3e3b39,road:true)
        }
    }
}
