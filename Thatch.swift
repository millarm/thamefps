import Foundation
import simd

enum Thatch {
    static let id=153916967
    static let reed=0x675039
    static var cottages=0
    static let dormers=[12.48,17.1,24.45]
    // Blend between the five roof surveys without losing the deep eyebrow
    // above each attic window. Distances run from the tiled end of the pub.
    static func profile(_ x:Double)->(ridge:Double,eave:Double,lift:Double) {
        func ease(_ t:Double)->Double {
            let a=min(1,max(0,t))
            return a*a*(3-2*a)
        }
        let a=ease((x-16.05)/1.52), b=ease((x-19.42)/1.84)
        let d=dormers.map{abs(x-$0)}.min()!
        let ridge=7.26-0.78*a-1.24*b+0.034*sin(x*1.63)
        let edge=3.62-0.19*a-0.44*b+0.04*sin(x*2.7)+0.02*sin(x*5)
        return (ridge,edge,(1.12-0.15*b)*(1-ease((d-0.47)/0.88)))
    }
}

extension World {
    func thatch(_ b:Building,_ m:Batch) {
        let f=Front(m,b.points[1],b.points[0]-b.points[1])
        let end=distance(b.points[1],b.points[0])
        m.offset=0
        let apron=[f.point(0,0),f.point(0,2.52),f.point(end,2.52),f.point(end,0)]
        let rise=Streets.raised-0.003
        surface(apron,rise,0x797977,footway:true)
        for tri in [[apron[0],apron[2],apron[1]],[apron[0],apron[3],apron[2]]] {
            let lo=PKey(floor(tri.reduce(tri[0],simd_min)/8))
            let hi=PKey(floor(tri.reduce(tri[0],simd_max)/8))
            for i in lo.x...hi.x {for j in lo.y...hi.y {streetGrid[PKey(i,j),default:[]].append((tri,rise,.stone))}}
        }
        m.offset=survey.height(f.point(14,0))
        let white=0xe9e5d9, oak=0x2d2624, trim=0xf8f5e9, reed=0x675039, tile=0x854d3d
        let iron=0x27262b, wine=0x662737
        let p=f.pos
        var start=m.vert.count
        func retain(_ kind:SurfaceKind = .stone) {
            for i in stride(from:start,to:m.vert.count,by:3) {
                thatchShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos),kind))
            }
            start=m.vert.count
        }
        for (l,r,e,h) in [(0.0,4.28,4.94,7.68),(4.28,10.05,3.75,6.70)] {
            let left=l==0 ? -0.75:l
            m.wall(f.point(l,0),f.point(r,0),-0.45,e,white)
            m.wall(f.point(r,-6.76),f.point(left,-6.76),-0.45,e,white)
            for x in [l,r] {
                let back=x==0 ? left:x
                m.wall(f.point(x,0),f.point(back,-6.76),-0.45,e,white)
                m.tri(p(x,0,e),p((x+back)/2,-3.38,h),p(back,-6.76,e),white)
            }
            for z in [0.19,-6.95] {
                let a=z>0 ? l:left
                m.quad(p(a,z,e-0.13),p(r,z,e-0.13),p(r,-3.38,h),p((left+l)/2,-3.38,h),tile)
                f.box((a+r)/2,z,r-a,0.07,e-0.21,e-0.12,oak)
            }
            f.rod(p((left+l)/2,-3.38,h),p(r,-3.38,h),0.065,tile)
        }
        let g=7.02
        f.box(g,-0.43,1.53,1.42,3.56,4.94,white)
        m.tri(p(g-0.78,0.28,4.93),p(g+0.78,0.28,4.93),p(g,0.28,5.75),white)
        for d in [-1.0,1.0] {
            m.quad(p(g,0.35,5.8),p(g+d*0.91,0.35,4.86),p(g+d*0.91,-2.62,4.86),p(g,-2.62,5.8),tile)
            f.rod(p(g,0.35,5.8),p(g+d*0.91,0.35,4.86),0.061,oak)
            f.rod(p(g,0.31,4.93),p(g+d*0.47,0.31,5.23),0.031,oak)
        }
        f.box(g,0.31,0.062,0.045,4.89,5.74,oak)
        retain()

        func section(_ x:Double)->[V] {
            let (h,e,w)=Thatch.profile(x)
            let y=e+w
            return [p(x,0,y-0.24),p(x,0.47,y-0.24),p(x,0.56,y-0.14),p(x,0.54,y),
                    p(x,0.31,y+0.16),p(x,-0.45,e+(h-e)*0.245+w*0.76),
                    p(x,-1.62,e+(h-e)*0.535+w*0.28),p(x,-2.88,h-0.38),
                    p(x,-2.9,h-0.29),p(x,-3.27,h-0.02),p(x,-3.5,h),
                    p(x,-3.71,h-0.07),p(x,-4.04,h-0.35),p(x,-4.05,h-0.43),
                    p(x,-7.16,e),p(x,-7.13,e-0.22),p(x,-6.76,e-0.22)]
        }
        var a=section(9.98)
        for i in 1...144 {
            let c=section(9.98+(end-9.98)*Double(i)/144)
            for j in 0..<(a.count-1) {m.quad(a[j],c[j],c[j+1],a[j+1],reed)}
            for j in [0,a.count-1] {
                var bottom=a[j],other=c[j]
                bottom.y = -0.47;other.y = -0.47
                m.quad(bottom,other,c[j],a[j],white)
            }
            if i==1 || i==144 {
                let r=i==1 ? a:c
                let base=(r[0]+r.last!)/2
                for j in 0..<(r.count-1) {m.tri(base,r[j],r[j+1],j==0 || j==15 || i==1 ? reed:white)}
                m.quad(p(i==1 ? 9.98:end,0,-0.47),r[0],r.last!,p(i==1 ? 9.98:end,-6.76,-0.47),white)
            }
            a=c
        }
        retain()
        for (x,z,top) in [(3.72,-3.83,9.64),(17.65,-3.55,7.89)] {
            f.box(x,z,0.94,0.82,5.48,top-0.6,0x964633)
            for (h,w) in [(0.68,1.03),(0.54,1.12),(0.39,1.03)] {
                f.box(x,z,w,w-0.12,top-h,top-h+0.16,0x9b4832)
            }
            for d in [-0.24,0.24] {f.box(x+d,z,0.43,0.58,top-0.25,top,0x854d3d)}
        }
        retain()
        f.box(14.1,0.016,28.2,0.057,-0.32,0.33,oak)
        f.box(12.37,0.031,16.18,0.079,2.25,2.4,oak)
        f.box(24.34,0.03,7.77,0.07,2.25,2.36,oak)
        for x in [5.36,8.48,9.82,11.59,13.4,14.58,16.0,18.02,20.44] {
            let h=x<10 ? 3.63:Thatch.profile(x).eave+Thatch.profile(x).lift-0.18
            f.box(x,0.035,0.135,0.087,0.23,h,oak)
        }
        for x in [5.74,6.13,6.49,7.76,8.9,9.33,10.27,10.79,11.16,14.05,15.78,17.93,19.1,21.9,23.5,25.39,26.98,28.23] {
            let h=x<10 ? 3.61:Thatch.profile(x).eave+Thatch.profile(x).lift-0.18
            f.box(x,0.023,0.061,0.066,2.35,h,oak)
        }
        for x in [6.43,7.51,10.29,10.95,12.12,12.52,12.93,16.62,17.45] {
            f.box(x,0.024,0.066,0.064,0.31,x>10 && x<11.5 ? 2.26:0.96,oak)
        }
        for x in Thatch.dormers {
            let e=Thatch.profile(x).eave
            f.box(x,0.043,1.29,0.089,e-0.29,e-0.15,oak)
            for d in [-0.62,0.62] {f.box(x+d,0.036,0.088,0.083,e-0.25,e+0.72,oak)}
        }
        f.box(4.31,0.034,0.092,0.08,0.26,3.6,oak)
        f.box(16.95,0.028,1.94,0.068,3.04,3.13,oak)
        f.box(17.06,0.029,0.065,0.074,2.35,3.16,oak)
        f.box(6.99,0.034,1.57,0.055,3.01,3.08,oak)
        f.box(5.76,0.037,0.84,0.05,3.32,3.4,oak)
        f.box(12.49,0.042,1.71,0.057,2.97,3.06,oak)
        for x in [12.26,12.74] {f.box(x,0.032,0.065,0.054,3.04,3.36,oak)}
        for (x,c) in [(9.16,0xb37437),(15.31,trim)] {
            f.box(x,0.044,0.93,0.104,0.08,2.22,c)
            for j in 1...6 {f.panel(x-0.465+Double(j)*0.133,0.099,0.009,0.16,2.15,x<10 ? 0x805026:0xcecbbf)}
            f.box(x,0.15,1.02,0.32,0.04,0.19,0x807265)
            f.box(x-0.355,0.125,0.043,0.07,1.04,1.26,iron)
        }
        retain(.wood)
        let front=residential.register(Front(m,f.point(14.16,0),f.u),2.6,"street/153916967/1")
        let west=Front(m,(b.points[0]+b.points[3])/2,b.points[3]-b.points[0])
        let side=residential.register(west,2.4,"street/153916967/0")
        func lights(_ x:Double,_ z:Double,_ w:Double,_ low:Double,_ top:Double,_ cols:Int,_ rows:Int,_ flank:Bool=false) {
            let face=flank ? west:f, probe=flank ? side:front
            face.box(x,z-0.036,w+0.07,0.07,low-0.05,top+0.05,oak)
            retain(.wood)
            face.panel(x,z,w,low,top,0x344451)
            windows.add(residential.probes[probe],probe,face,x,w,low,top,Int(x*10+top*3),inset:z+0.006,pub:true)
            retain(.glass)
            for j in 0...cols {
                let width=j==0 || j==cols ? 0.058:(j*2==cols ? 0.042:0.024)
                face.box(x+w*(Double(j)/Double(cols)-0.5),z+0.017,width,0.034,low,top,trim)
            }
            for j in 0...rows {
                let y=low+(top-low)*Double(j)/Double(rows)
                face.box(x,z+0.018,w+0.05,0.039,y-0.015,y+0.015,trim)
            }
            face.box(x,z,w+0.126,0.155,low-0.079,low,trim)
            start=m.vert.count
        }
        lights(2.06,0.096,1.37,0.71,2.53,4,4)
        lights(2.06,0.096,1.53,3.55,4.71,3,2)
        lights(g,0.369,1.35,3.77,4.89,3,2)
        lights(6.91,0.275,2.82,0.79,2.13,9,3)
        lights(9.16,0.115,0.27,1.61,1.95,1,1)
        lights(15.31,0.12,0.69,1.07,2.03,3,4)
        for x in Thatch.dormers {
            let e=Thatch.profile(x).eave
            lights(x,0.097,1.08,e-0.12,e+(x>20 ? 0.55:0.72),4,3)
            lights(x,0.105,x>20 ? 1.16:1.39,1.01,2.04,x>20 ? 2:4,x>20 ? 2:3)
        }
        lights(0,0.205,1.33,1.03,2.03,4,3,true)
        f.box(6.91,0.148,2.99,0.32,2.16,2.25,oak)
        f.box(6.91,0.137,2.96,0.26,0.36,0.71,white)
        f.box(15.31,0.167,1.29,0.38,2.12,2.22,trim)
        f.box(8.51,0.106,0.5,0.076,1.45,1.98,oak)
        f.panel(8.51,0.147,0.42,1.49,1.93,trim)
        for j in 0..<8 {f.panel(8.51,0.151,0.29,1.55+Double(j)*0.04,1.56+Double(j)*0.04,0x938776)}
        for (i,s) in ["SCHEDULED","ANCIENT BUILDING","CIRCA 1550"].enumerated() {
            f.sign(s,1.04,0.088,0.012,2.78-Double(i)*0.118,oak,12.48)
        }
        f.box(2.14,0.067,2.95,0.114,2.64,3.4,oak)
        f.panel(2.14,0.13,2.86,2.69,3.35,wine)
        f.sign("T H E   T H A T C H",2.32,0.21,0.139,3.025,trim,2.14)
        retain(.wood)
        let sign=Front(m,f.point(15.34,1.12),f.n)
        sign.box(0,0,0.93,0.08,2.53,3.72,oak)
        retain(.wood)
        for d in [-1.0,1.0] {
            let face=Front(m,sign.origin,f.n*d)
            face.panel(0,0.043,0.865,2.565,3.68,wine)
            face.sign("THE THATCH",0.713,0.103,0.049,3.04,trim)
            for i in -3...3 {
                let x=Double(i)*0.099
                face.panel(x,0.049,0.093,3.15,3.26-Double(abs(i))*0.013,0xd7bf99)
                face.panel(x,0.052,0.026,3.17,3.20,wine)
            }
            face.panel(0,0.05,0.757,3.128,3.14,trim)
        }
        start=m.vert.count
        sign.rod(sign.pos(-1.12,0,3.82),sign.pos(0.57,0,3.82),0.026,iron)
        sign.rod(sign.pos(-1.12,0,3.25),sign.pos(-0.41,0,3.82),0.022,iron)
        for d in [-1.0,1.0] {
            sign.box(d*0.35,0,0.024,0.035,3.71,3.85,iron)
            func curl(_ j:Int)->V {
                let t=Double(j)*0.32, r=0.24-0.008*Double(j)
                return sign.pos(d*(0.24-r*cos(t)),0,3.83+r*sin(t)+0.004*Double(j))
            }
            for j in 0..<21 {sign.rod(curl(j),curl(j+1),0.014,iron,5)}
        }
        retain(.metal)
        // Low flower troughs fit within the collision margin along the wall.
        for x in [4.85,8.34,10.43,13.94,19.01,25.79] {
            f.box(x,0.16,0.74,0.27,0.105,0.42,0x59483b)
            f.box(x,0.16,0.77,0.30,0.38,0.44,0x403936)
            retain(.wood)
            for i in 0..<72 {
                let t=Double(i)*2.39996+x
                let base=f.point(x+0.315*sin(5*t),0.17+0.078*cos(t))
                let tip=base+f.u*0.095*cos(t)+f.n*0.09*sin(t)
                let y=0.56+0.12*cos(3*t)
                let dx=f.u*(0.039*sin(t))+f.n*(0.036*cos(t))
                m.tri(v(base-dx,0.438),v(base+dx,0.438),v(tip,y),[0x455b35,0x61753a,0x809143,0x36472a][i%4])
                if i%4==0 {
                    let flower=i%8==0 ? 0xede8cf:0x977cad
                    m.quad(v(tip-dx,y),v(tip,y+0.028),v(tip+dx,y),v(tip,y-0.026),flower)
                }
            }
            start=m.vert.count
        }
    }
}

func checkThatch() {
    let b=world.town.buildings.first{$0.id==Thatch.id}!
    let f=Front(Batch(),b.points[1],b.points[0]-b.points[1])
    let ground=world.survey.height(f.point(14,0))
    for (x,h) in [(1.8,7.68),(5.5,6.7),(12.48,7.26),(18.9,6.48),(24.45,5.24)] {
        let q=f.point(x,-3.42)
        let hit=world.contact(v(q,ground+12),v(q,ground+3))!
        precondition(abs(hit.point.y-ground-h)<0.14)
    }
    for (x,y,kind) in [(12.37,4.04,SurfaceKind.glass),(9.12,1.3,.wood),(6.74,1.5,.glass),(24.31,1.6,.glass)] {
        let hit=world.contact(v(f.point(x,2),ground+y),v(f.point(x,-1),ground+y))!
        precondition(hit.material==kind)
    }
    for x in [5.0,12.5,17.1,24.45] {
        let q=f.point(x,0.64)
        precondition(world.clear(q) && world.footing(q) == .stone)
    }
    let board=world.contact(v(f.point(14,1.12),ground+3.1),v(f.point(16,1.12),ground+3.1))!
    precondition(board.material == .wood)
    precondition(world.unobstructed(v(f.point(5,1.12),ground+1.68),v(f.point(26,1.12),ground+1.68)))
    print("Validated The Thatch roof steps, attic and street glazing, entrance and footway")
}

extension Roof {
    /// A reed coat over the surveyed slopes. The coat thickness, the depth
    /// of the eaves and the ridge band are estimates from street views.
    func thatchTrim(_ f:Front,_ height:Double) {
        Thatch.cottages+=1
        let points=positions(height,height), rim=overhang(points)
        let coat=V(0,0.24,0), edge=V(0,0.40,0), reed=Thatch.reed
        // The usual overhang is 0.23 m. Reed eaves reach about twice as far.
        let outer=points.indices.map{points[$0]+(rim[$0]-points[$0])*1.9}
        let top=points.indices.map{outer[$0]+coat}
        for i in stride(from:0,to:faces.count,by:3) {
            f.m.tri(top[faces[i]],top[faces[i+2]],top[faces[i+1]],reed)
        }
        for i in stride(from:0,to:edges.count,by:2) {
            let a=edges[i], b=edges[i+1]
            f.m.quad(top[a],top[b],top[b]-edge,top[a]-edge,reed)
            f.m.quad(points[a]-V(0,0.16,0),points[b]-V(0,0.16,0),top[b]-edge,top[a]-edge,0x41362f)
        }
        for (start,end) in ridgeRuns() {
            let a=top[start], b=top[end], axis=normalize(b-a)
            // The band lies along both slopes, so find the fall on each side.
            for i in stride(from:0,to:faces.count,by:3) {
                let c=(0..<3).map{faces[i+$0]}
                guard c.contains(start) || c.contains(end) else {continue}
                let n=cross(top[c[1]]-top[c[0]],top[c[2]]-top[c[0]])
                guard length(n)>1e-6, abs(dot(normalize(n),axis))<0.05 else {continue}
                var fall=normalize(cross(axis,normalize(n)))
                if fall.y>0 {fall = -fall}
                guard fall.y < -0.2 else {continue}
                let up=V(0,0.09,0), l=a+up, r=b+up, down=fall*0.55
                f.m.quad(l,r,r+down,l+down,reed)
                f.m.quad(r,l,l+down,r+down,reed)
                f.m.quad(l+down,r+down,r+down-up,l+down-up,0x4a3b2c)
                f.m.quad(r+down,l+down,l+down-up,r+down-up,0x4a3b2c)
            }
        }
    }
}
