import Foundation
import simd

/// No. 4 Cornmarket. The mapped frontage turns slightly at the middle
/// vertex. Positive x follows the shop line, positive z faces the square.
enum Birdcage {
    static let id=950078075
    static let origin=P(47.31,52.43), u=normalize(P(52.05,55.79)-origin), n=P(-u.y,u.x)
    static let width=11.618, tower=4.64, ridge=2.32, cut=1.18
    static func at(_ x:Double,_ z:Double)->P {origin+u*x+n*z}

    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let plan=town.buildings.first{$0.id==id}!.points
        precondition(plan.first==origin && distance(plan.last!,P(52.05,55.79))<0.001)
        let ground=survey.height(plan.reduce(P.zero,+)/Double(plan.count))
        // End the chamfer above the canopy trim, just below the low link.
        let base=3.15+survey.height(at(width/2,0))-ground, datum = -3.15
        // Split the actual plan, including the widened rear range. Narrow
        // transition faces form the steps between the three roof heights.
        let mesh=roofs[id]!.sectioned([ridge,tower,tower+0.02,8.94,8.96],axis:{dot(P($0.x,$0.y)-origin,u)})
            .sectioned([0.82,3.96,7.36,7.49,8.45,11.02],axis:{dot(origin-P($0.x,$0.y),n)})
        let vertices=mesh.vertices.map { p -> V in
            let q=P(p.x,p.y)-origin, x=dot(q,u), d=dot(-q,n)
            let top:Double
            if d>11.02 {top=3.23+(d-11.02)*0.625}
            else if d>8.45 {top=3.23}
            else if d>7.48 {top=3.23+(8.45-d)*0.93}
            else if x<tower+0.01 {top=11.52-abs(x-ridge)*1.15}
            else {
                let higher=x<8.95
                top=(higher ? 8.46:7.45)-abs(max(0.82,d)-3.96)*(higher ? 0.96:0.80)
            }
            return V(p.x,p.y,top+datum)
        }
        roofs[id]=Roof(kind:"gable",base:base,vertices:vertices,faces:mesh.faces,edges:mesh.edges)
    }
}

extension World {
    func birdcage(_ b:Building,_ m:Batch,_ h:Double) {
        let render=0xe9e5d9, oak=0x332a28, iron=0x252327, stone=0x92867a, slate=0x4e5056
        let w=Birdcage.width, g=Birdcage.tower, r=Birdcage.ridge, c=Birdcage.cut
        let f=Front(m,Birdcage.origin,Birdcage.u), side=Front(m,f.origin,Birdcage.n)
        let corner=Front(m,f.point(c/2,-c/2),normalize(f.u+f.n))
        let plan=[f.point(c,0),f.point(0,-c)]+Array(b.points.dropFirst())
        wallPlans[b.id]=plan
        roofs[b.id]!.draw(m,h,0x854d3d,render,customEaves:true)
        for (a,b) in edges(plan) {m.wall(a,b,-0.65,h+0.004,render)}
        m.offset=survey.height(f.point(w/2,0))
        var start=m.vert.count
        func collect(_ material:SurfaceKind) {
            for j in stride(from:start,to:m.vert.count,by:3) {
                birdShell.append((V(m.vert[j].pos),V(m.vert[j+1].pos),V(m.vert[j+2].pos),material))
            }
            start=m.vert.count
        }
        let front=Elevation(f:f,world:self,probe:residential.register(Front(m,f.point(3.35,0.64),f.u),5.18,"bird/front"))
        let lane=Elevation(f:side,world:self,probe:residential.register(Front(m,side.point(-4,0.55),side.u),4.56,"bird/lane"))
        let angle=Elevation(f:corner,world:self,probe:residential.register(corner,1.56,"bird/door"))

        // Timber has a finite depth. Orient the grain down each member,
        // including the inclined braces either side of the leaded glass.
        func beam(_ face:Front,_ a:P,_ b:P,_ z:Double,_ width:Double=0.15,_ depth:Double=0.095) {
            let axis=normalize(b-a), off=P(-axis.y,axis.x)*width*0.5
            func pt(_ p:P,_ d:Double)->V {face.pos(p.x,z+d,p.y)}
            let corners=[a-off,b-off,b+off,a+off]
            m.timber=(pt(a,0),normalize(pt(b,0)-pt(a,0)))
            m.quad(pt(corners[0],depth),pt(corners[1],depth),pt(corners[2],depth),pt(corners[3],depth),oak)
            for (p,q) in edges(corners) {m.quad(pt(p,0),pt(q,0),pt(q,depth),pt(p,depth),oak)}
            m.timber=nil
        }
        func rail(_ face:Front,_ a:Double,_ b:Double,_ z:Double,_ y:Double,_ breadth:Double=0.165) {
            beam(face,P(a,y),P(b,y),z,breadth)
        }
        func upright(_ face:Front,_ x:Double,_ z:Double,_ low:Double,_ top:Double,_ size:Double=0.14) {
            beam(face,P(x,low),P(x,top),z,size)
        }
        let eave=11.52-r*1.15, jet=0.42
        f.box(r-jet/2,jet/2-3.68,g+jet,7.36+jet,6.01,eave,render)
        let l=f.pos(-jet,jet,eave), apex=f.pos(r,jet,11.52), right=f.pos(g,jet,eave)
        m.tri(l,apex,right,render)
        for (a,b) in [(l,apex),(apex,right)] {
            let back=v(f.n*jet,0)
            m.quad(a,b,b-back,a-back,0x854d3d)
            m.quad(a,b,b+v(f.n*0.15,0),a+v(f.n*0.15,0),0x854d3d)
        }
        // The mapped roof ends at x=0. Only add the strip over the jetty.
        let outer=f.pos(-jet,0,eave), inner=f.pos(0,0,eave), run=v(f.n*7.36,0)
        m.quad(outer,inner,inner-run,outer-run,0x854d3d)
        m.tri(outer,inner,f.pos(r,0,11.52),0x854d3d)
        f.rod(f.pos(r,0.61,11.52),f.pos(r,-7.42,11.52),0.096,0x804d3f,9)
        for (a,b,y,peak) in [(g,8.95,5.4456,8.46),(8.95,w,4.938,7.45)] {
            // Small street overhang below the two transverse roof pitches.
            m.quad(f.pos(a,-0.82,y+0.008),f.pos(b,-0.82,y+0.008),f.pos(b,0.21,y-0.09),f.pos(a,0.21,y-0.09),0x854d3d)
            f.rod(f.pos(a,0.21,y-0.12),f.pos(b,0.21,y-0.12),0.082,iron)
            f.rod(f.pos(a,-3.96,peak),f.pos(b,-3.96,peak),0.096,0x884e3e)
        }
        front.chimney(5.37,-3.8,7.3,9.43,2)
        front.chimney(9.74,-3.98,6.6,8.59,2)
        // The lean-to wraps the clipped entrance. The shorter outer edge
        // on the side ties back into the lane beyond the second oriel.
        let outline=[side.pos(-7.3,0.49,2.77),side.pos(-c,0.49,2.77),f.pos(c,0.49,2.77),f.pos(w,0.49,2.77)]
        let upper=[side.pos(-7.3,0,3.24),side.pos(-0.02,0,3.24),f.pos(0.02,0,3.24),f.pos(w,0,3.24)]
        for i in 0..<3 {
            let a=outline[i], b=outline[i+1], down=V(0,0.11,0)
            m.quad(a,b,upper[i+1],upper[i],slate)
            m.quad(a,b,b-down,a-down,iron)
            m.quad(a-down,b-down,upper[i+1]-down,upper[i]-down,oak)
            f.rod(a-down,b-down,0.069,iron)
        }
        // Close the soffit across the diagonal between the two returns.
        m.tri(f.pos(0,0,3.12),f.pos(c,0,3.12),f.pos(0,-c,3.12),oak)
        for (face,a,b) in [(f,c,w),(side,-15.0,-c),(corner,-c*0.707,c*0.707)] {
            face.box((a+b)/2,0.012,b-a,0.05,-0.32,0.41,iron)
        }
        for face in [corner,Front(m,f.point(6.32,0),f.u)] {
            face.box(0,0.11,1.37,0.37,-0.16,0.244,stone)
            face.box(0,0.055,1.24,0.26,0.244,0.33,0xb4a896)
        }
        collect(.stone)

        // Crossed braces on the lower storey, then the jetty and exposed
        // joist ends. Carry both levels around the narrow return.
        for (face,a,b) in [(f,0.0,g),(side,-7.36,0.0)] {
            rail(face,a,b,0.023,3.26,0.21)
            rail(face,a,b,0.027,5.91,0.24)
            let lo=face.u==f.u ? -jet:a
            let hi=face.u==f.u ? b:jet
            rail(face,lo,hi,jet,6.07,0.225)
            rail(face,lo,hi,jet,eave-0.06,0.225)
            let count=Int(round((hi-lo)/0.42))
            for j in 0...count {
                let x=lo+(hi-lo)*Double(j)/Double(count)
                face.box(x,0.264,0.126,0.51,5.81,6.05,oak)
                if j%2==0 {beam(face,P(x,5.81),P(x,5.99),0.09,0.13,0.22)}
            }
        }
        for x in [0.09,1.39,3.24,g-0.09] {upright(f,x,0.026,3.2,5.9,0.205)}
        for (a,b) in [(0.12,1.35),(3.3,4.49)] {
            beam(f,P(a,3.29),P(b,5.87),0.03,0.19)
            beam(f,P(b,3.29),P(a,5.87),0.034,0.19)
        }
        for x in [-jet+0.09,0.28,1.32,3.29,4.02,g-0.09] {upright(f,x,jet,6.08,eave)}
        rail(f,1.3,3.32,jet,7.25)
        upright(f,2.27,jet,6.13,7.26)
        beam(f,P(1.33,6.08),P(-0.17,eave),jet+0.008,0.205)
        beam(f,P(3.3,6.08),P(4.54,eave),jet+0.008,0.205)
        beam(f,P(-jet-0.06,eave-0.05),P(r,11.56),jet+0.05,0.196)
        beam(f,P(r,11.56),P(g+0.06,eave-0.05),jet+0.05,0.196)
        upright(f,r,jet,eave,11.44,0.175)
        for dx in [-1.22,1.12] {beam(f,P(r,eave),P(r+dx,10.15),jet+0.01,0.174)}
        for x in [-7.21,-6.14,-4.43,-3.54,-1.89,-1.27,-0.12] {upright(side,x,0.045,3.24,5.93,0.17)}
        for x in [-7.23,-6.2,-4.14,-3.0,-0.84,0.31] {upright(side,x,jet,6.12,eave)}
        for (a,b) in [(-7.23,-6.2),(-4.14,-3.0),(-0.84,0.31)] {
            beam(side,P(a,6.15),P(b,eave),jet+0.01)
        }
        side.rod(side.pos(-7.43,0.54,eave-0.1),side.pos(0.48,0.54,eave-0.1),0.078,iron)
        for (a,b,top) in [(g,8.95,5.29),(8.95,w,4.79)] {
            for x in [a+0.08,b-0.08] {upright(f,x,0.029,3.25,top)}
            rail(f,a,b,0.023,3.26)
            rail(f,a,b,0.026,top)
            beam(f,P(a+0.15,3.28),P(a+0.82,top),0.031,0.137)
            beam(f,P(b-0.15,3.28),P(b-0.82,top),0.031,0.137)
        }
        front.door(6.32,0.062,1.13,2.54,oak)
        lane.door(-6.34,0.048,1.26,2.52,oak)
        side.box(-6.34,0.06,1.56,0.28,-0.23,0.14,stone)
        for x in [-7.44,-1.39] {
            side.rod(side.pos(x,0.083,0.17),side.pos(x,0.083,2.73),0.065,iron)
            for y in [0.55,2.25] {side.box(x,0.082,0.20,0.15,y,y+0.06,iron)}
        }
        angle.door(0,0.051,1.09,2.56,oak)
        corner.sign("WELCOME",0.76,0.104,0.153,2.34,0xe5d6b7)
        collect(.wood)
        // Projected oriels along the lane. The timber sides, consoles and
        // narrow pointed lights sit above walking height.
        for x in [-5.28,-2.71] {
            side.box(x,0.22,1.39,0.45,3.54,5.62,oak)
            side.box(x,0.24,1.49,0.56,3.51,3.61,iron)
            side.box(x,0.25,1.48,0.53,5.54,5.68,oak)
            for s in [-1.0,1.0] {
                let p=x+s*0.49
                side.rod(side.pos(p,0.028,3.25),side.pos(p,0.43,3.56),0.073,oak)
                side.panel(x+s*0.61,0.456,0.088,3.56,5.56,oak)
            }
        }
        collect(.wood)
        func light(_ e:Elevation,_ x:Double,_ z:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int,_ rows:Int, display:WindowDisplay = .home) {
            collect(.wood)
            // Keep the glass plane separate from the surrounding timber
            // so shots against the opening and mullions sound different.
            let before=m.vert.count
            e.window(x,z,width,low,high,cols,rows,oak,iron,display:display)
            for j in stride(from:before,to:m.vert.count,by:3) {
                let kind:SurfaceKind=j<before+12 ? .glass:.wood
                birdShell.append((V(m.vert[j].pos),V(m.vert[j+1].pos),V(m.vert[j+2].pos),kind))
            }
            start=m.vert.count
            if cols==2 {e.f.box(x,z+0.07,0.079,0.079,low,high,oak)}
        }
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
        light(front,2.31,0.066,1.74,3.54,5.72,2,2)
        lead(f,2.31,0.098,1.74,3.57,5.67)
        f.box(2.31,0.137,1.81,0.086,4.59,4.69,oak)
        light(front,2.29,jet+0.035,1.89,7.28,8.61,2,2)
        lead(f,2.29,jet+0.068,1.89,7.31,8.56)
        light(front,6.83,0.072,2.16,3.72,5.05,4,3)
        light(front,10.26,0.078,1.63,3.56,4.57,4,3)
        for x in [-5.28,-2.71] {
            light(lane,x,0.451,1.21,3.67,5.47,3,3)
            lead(side,x,0.485,1.21,3.7,5.42)
            for j in -1...1 {
                let mid=x+0.35*Double(j)
                side.arch(mid,0.538,5.03,0.173,0.32,0.039,oak)
            }
        }
        for x in [-5.17,-1.92] {light(lane,x,jet+0.017,1.76,7.22,8.53,4,2)}
        light(angle,0,0.114,0.80,1.01,2.17,2,3)
        light(front,6.32,0.131,0.86,1.01,2.29,2,3)
        for (x,width) in [(3.38,2.74),(9.26,3.15)] {
            let view=glazing.register(Front(m,f.point(x,0),f.u),1.68,"The Birdcage")
            light(front,x,0.052,width,0.91,2.55,6,4,display:.restaurant)
            for k in -1...1 {
                let mid=x+Double(k)*width/3
                glazing.pane(view,f,mid,width/3-0.073,0.99,2.49)
                for i in 1...3 {
                    let y=0.93+Double(i)*0.396
                    f.panel(mid,0.18,width/3-0.052,y-0.018,y+0.018,oak)
                }
            }
            f.box(x,0.116,width+0.22,0.27,0.81,0.91,iron)
            for i in [-1.0,1.0] {upright(f,x+i*width/6,0.095,0.91,2.55,0.073)}
            collect(.wood)
        }
        // Pub sign hung perpendicular to the street, readable on both
        // approaches. The brass bars suggest the cage without a logo.
        f.rod(f.pos(4.85,0,5.39),f.pos(4.85,1.39,5.39),0.045,iron)
        f.rod(f.pos(4.85,0,5.02),f.pos(4.85,0.73,5.39),0.032,iron)
        for z in [0.55,1.13] {f.rod(f.pos(4.85,z,5.39),f.pos(4.85,z,5.19),0.02,iron)}
        f.box(4.85,0.84,0.107,0.93,4.04,5.2,0x423629)
        for s in [-1.0,1.0] {
            let sign=Front(m,f.point(4.85,0.84),f.n*s)
            let gold=0xe0b76c
            sign.panel(0,0.056,0.85,4.083,5.155,0x15393a)
            sign.sign("THE",0.26,0.074,0.071,4.46,gold)
            sign.sign("BIRDCAGE",0.74,0.121,0.071,4.27,0xf2e5c4)
            sign.arch(0,0.065,4.87,0.164,0.155,0.021,gold)
            sign.panel(0,0.066,0.39,4.585,4.622,gold)
            for j in -2...2 {sign.panel(Double(j)*0.078,0.066,0.014,4.61,4.88,gold)}
        }
        collect(.metal)
    }
}

extension Birdcage {
    static func check(_ world:World) throws {
        let b=world.town.buildings.first{$0.id==id}!, model=world.roofs[id]!
        let floor=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))+world.survey.datum
        struct Profile:Encodable {let vertices:[V], faces:[Int], base:Double}
        let profile=Profile(vertices:model.vertices,faces:model.faces,base:floor+model.base)
        try JSONEncoder().encode(profile).write(to:URL(fileURLWithPath:"build/bird-roof.json"))
        let y=world.survey.height(at(width/2,0))
        for (x,d,expected) in [(ridge,2.4,11.52),(7.13,3.96,8.46),(10.42,3.96,7.45),(7.42,9.3,3.23)] {
            let p=at(x,-d)
            let hit=world.contact(v(p,y+14),v(p,y+1))!
            precondition(abs(hit.point.y-y-expected)<0.12)
        }
        func hit(_ x:Double,_ h:Double)->SurfaceKind {
            world.contact(v(at(x,1),y+h),v(at(x,-0.5),y+h))!.material
        }
        precondition(hit(3.13,1.52) == .glass && hit(2.31,4.27) == .wood)
        precondition(world.contact(v(at(3,0.81),y+4.4),v(at(6,0.81),y+4.4))?.material == .metal)
        let door=at(cut/2,-cut/2), out=normalize(n-u)
        precondition(world.clear(origin) && !world.clear(door))
        for j in 0...27 {
            let p=door+out*(0.62+Double(j)*0.1)
            precondition(world.clear(p))
        }
        for j in 0...64 {precondition(world.clear(at(-0.88,-Double(j)*0.16)))}
        print("Checked the Birdcage ridges, low link, angled doorway and lane")
    }
}
