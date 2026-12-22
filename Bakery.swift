import Foundation
import simd

/// OSM 950078076 combines the low rendered wing and the former bank.
enum Bakery {
    static let id=950078076
    static let origin=P(28.48,36.71), corner=P(40.29,49.92), end=P(43.78,50.11)
    static let u=normalize(corner-origin), n=P(-u.y,u.x)
    static let split=8.39, width=distance(origin,corner), bed=3.16
    static let windows=[9.42,11.67,13.63,15.63]
    static let dormers=[11.74,13.63,15.55]
    static func at(_ x:Double,_ z:Double)->P {origin+x*u+z*n}
    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let plan=town.buildings.first{$0.id==id}!.points
        precondition(plan.last==origin && plan[10]==corner && plan[8]==end)
        func x(_ p:V)->Double {dot(P(p.x,p.y)-origin,u)}
        func d(_ p:V)->Double {dot(origin-P(p.x,p.y),n)}
        // Hip intersections run diagonally. Split both the triangle soup
        // and the collision rim before assigning the two eave heights.
        var mesh=roofs[id]!.sectioned([3.8,5.02,split-0.02,split,10.52,12.41,16.18,18.42],axis:x)
        mesh=mesh.sectioned([2.52,3.55,4.02,5.1,6.14,6.98,7.88,9.54,10.95],axis:d)
        mesh=mesh.sectioned([split,12.84],axis:{x($0)-d($0)})
        mesh=mesh.sectioned([19.77,20.2],axis:{x($0)+d($0)})
        let ground=survey.height(plan.reduce(P.zero,+)/Double(plan.count))
        let base=survey.height(at(13,0))+bed-ground
        let vertices=mesh.vertices.map { p -> V in
            let a=x(p), z=d(p)
            let top:Double
            if a<split-0.01 {
                // A low flat back and a higher return meet the short clay pitch.
                let front=3.24+min(1.12*z,2.8224-2.67*(z-2.52))
                let rear=min(6.18,bed+max(0,a-3.8)*2.46,bed+max(0,z-2.35)*2.5,
                             bed+max(0,7.16-z)*3.0)
                top=max(bed,front,rear)
            } else {
                // The second ridge returns perpendicular to the street.
                let hip=8.12+0.79*max(0,min(4.02,z,a-split,20.2-a,9.17-z))
                let rear=min(10.73,10.73-0.72*max(0,12.41-a,a-16.18),7.8+0.39*z)
                top=max(hip,min(rear,8.12+max(0,z-4.02)*1.12))
            }
            return V(p.x,p.y,top-bed)
        }
        roofs[id]=Roof(kind:"hip",base:base,vertices:vertices,faces:mesh.faces,edges:mesh.edges)
    }
}

extension World {
    func bakery(_ b:Building,_ m:Batch,_ h:Double) {
        let roof=roofs[b.id]!, pts=roof.positions(h,h)
        let red=0x9e503d, stone=0xd4b68e, light=0xe7d6b7, white=0xeee9dc, black=0x292a2c
        let f=Front(m,Bakery.origin,Bakery.u)
        let entry=Front(m,Bakery.corner,Bakery.end-Bakery.corner)
        let side=Front(m,Bakery.end,b.points[7]-Bakery.end)
        func station(_ p:V)->Double {dot(P(p.x,p.z)-f.origin,f.u)}
        for j in stride(from:0,to:roof.faces.count,by:3) {
            let a=pts[roof.faces[j]], c=pts[roof.faces[j+1]], d=pts[roof.faces[j+2]]
            let x=station((a+c+d)/3)
            m.tri(a,d,c,x<Bakery.split-0.02 ? 0x854d3d:x<Bakery.split ? red:0x4e5056)
        }
        for j in stride(from:0,to:roof.edges.count,by:2) {
            let a=pts[roof.edges[j]], c=pts[roof.edges[j+1]]
            let tint=station((a+c)/2)<Bakery.split ? 0xe9e5d9:red
            let facade=abs(dot(P(a.x,a.z)-f.origin,f.n))<0.001 && abs(dot(P(c.x,c.z)-f.origin,f.n))<0.001
            let sill=facade && tint==red ? 3.16 : -0.65
            m.quad(V(a.x,sill,a.z),V(c.x,sill,c.z),c,a,tint)
        }
        m.offset=survey.height(Bakery.at(13,0))
        var start=m.vert.count
        func collect(_ kind:SurfaceKind,_ glass:Bool=false) {
            bakeryParts.append(CornerPart(m,start,kind,glass))
            start=m.vert.count
        }
        func elevation(_ face:Front,_ x:Double,_ y:Double,_ key:String)->Elevation {
            let view=Front(m,face.point(x,0.22),face.u)
            return Elevation(f:face,world:self,probe:residential.register(view,y,"bakery/"+key))
        }
        let front=elevation(f,13.56,5.63,"front")
        let angle=elevation(entry,1.75,5.6,"door")
        let lane=elevation(side,2.95,5.66,"lane")
        let wing=elevation(f,6.17,1.58,"wing")
        let display=glazing.register(Front(m,f.point(13.13,0),f.u),1.67,"Gail’s")
        func pipe(_ face:Front,_ x:Double,_ h:Double) {
            face.rod(face.pos(x,0.205,0.04),face.pos(x,0.205,h),0.053,black,10)
            for y in stride(from:0.6,to:h,by:1.55) {face.box(x,0.139,0.154,0.246,y,y+0.064,black)}
            face.box(x,0.206,0.264,0.234,h-0.42,h-0.15,black)
            collect(.metal)
        }
        f.box(4.18,0.023,8.35,0.10,-0.31,0.36,0x35312d)
        f.box(4.18,0.107,8.35,0.245,3.12,3.26,black)
        for k in 0..<18 {f.box(0.21+Double(k)*0.46,0.11,0.073,0.18,3.0,3.14,black)}
        wing.door(4.68,0.069,0.94,2.28,white)
        collect(.wood)
        wing.window(4.68,0.112,0.72,1.02,2.13,2,2,white)
        collect(.wood,true)
        wing.window(7.08,0.042,1.52,0.92,2.60,6,3,white)
        collect(.wood,true)
        pipe(f,8.14,3.19)
        let w=Bakery.width
        func bands(_ face:Front,_ left:Double,_ right:Double) {
            let mid=(left+right)/2, span=right-left
            for (y,z,d,height,tint) in [(0.01,0.047,0.12,0.47,stone),(1.04,0.056,0.13,0.08,light),
                (3.41,0.09,0.21,0.71,light),(4.13,0.14,0.34,0.11,stone),(4.25,0.17,0.39,0.075,0x897768),
                (6.63,0.028,0.078,0.22,stone),(7.54,0.055,0.13,0.11,stone),
                (7.68,0.105,0.23,0.16,white),(7.93,0.165,0.36,0.12,white),(8.05,0.188,0.42,0.09,black)] {
                face.box(mid,z,span+z*0.68,d,y,y+height,tint)
            }
            for x in stride(from:left+0.21,to:right,by:0.388) {face.box(x,0.19,0.116,0.22,7.826,7.934,white)}
            collect(.stone)
        }
        bands(f,Bakery.split,w);bands(entry,0,3.495);bands(side,0,5.95)
        for (face,x) in [(f,8.65),(f,10.05),(f,17.42),(side,0.31)] {
            for j in 0..<5 {
                let y=4.62+Double(j)*0.526
                face.box(x,0.044,0.49,0.103,y,y+0.258,stone)
            }
        }
        collect(.stone)
        func sash(_ e:Elevation,_ x:Double,_ width:Double,_ key:Bool=true) {
            let face=e.f
            e.window(x,0.066,width,4.82,6.53,width>0.85 ? 2:1,2,white)
            collect(.wood,true)
            for j in 1..<(width>0.85 ? 6:3) {
                let xx=x+width*(Double(j)/Double(width>0.85 ? 6:3)-0.5)
                face.panel(xx,0.129,0.014,5.73,6.49,white)
            }
            for y in [5.94,6.17,6.39] {face.panel(x,0.128,width-0.08,y,y+0.014,white)}
            face.box(x,0.128,0.068,0.054,4.87,6.52,white)
            collect(.wood)
            if key {
                for j in -1...1 {
                    let k=Double(j), y=7.04-abs(k)*0.11
                    face.m.quad(face.pos(x+k*0.064-0.031,0.142,6.54),face.pos(x+k*0.064+0.031,0.142,6.54),
                                face.pos(x+k*0.112+0.054,0.142,y),face.pos(x+k*0.112-0.054,0.142,y),stone)
                }
                collect(.stone)
            }
        }
        let xs=Bakery.windows
        var pier=Bakery.split-0.01
        f.panel((pier+w)/2,0,w-pier,-0.65,1.12,red)
        for (i,x) in xs.enumerated() {
            sash(front,x,i==0 ? 0.63:1.12)
            let width=1.09
            if x-width/2>pier {f.panel((pier+x-width/2)/2,0,x-width/2-pier,1.12,3.16,red)}
            pier=x+width/2
            if i==3 {f.panel((pier+w)/2,0,w-pier,1.12,3.16,red)}
            displayCase(f,x,i)
            collect(.wood)
            glazing.pane(display,f,x,width,1.12,3.14)
            bakeryParts.append(CornerPart(glassFrom:v(f.point(x-width/2,0.174),m.offset+1.12),
                                          to:v(f.point(x+width/2,0.174),m.offset+1.12),height:2.02))
            for s in [-1.0,1.0] {f.box(x+s*0.56,0.158,0.065,0.108,1.09,3.19,white)}
            for y in [1.09,2.29,3.15] {f.box(x,0.18,1.18,0.103,y,y+0.066,white)}
            for j in -2...2 {f.panel(x+Double(j)*0.19,0.201,0.019,2.34,3.15,white)}
            for y in [2.56,2.81] {f.panel(x,0.20,width,y,y+0.018,white)}
            collect(.wood)
        }
        // A shallow three-sided bay sits over the entrance. Keep each
        // pane in its own plane so its reflection and shot normal turn
        // towards the adjacent street even at the edge of the glass.
        let cheeks=[(0.61,0.02),(1.26,0.365),(2.24,0.365),(2.89,0.02)]
        for ((x,z),(xx,zz)) in zip(cheeks,cheeks.dropFirst()) {
            let a=entry.point(x,z), b=entry.point(xx,zz)
            let face=Front(m,a,b-a), length=distance(a,b)
            let bay=Elevation(f:face,world:self,probe:angle.probe)
            let mid=length/2, width=length-0.18
            for (bottom,top,depth,tint) in [(4.17,4.24,0.098,stone),(4.24,4.54,0.042,red),
                                             (4.54,4.62,0.106,stone),(4.62,6.69,0.029,stone)] {
                face.box(mid,depth/2-0.055,length+depth*0.32,depth+0.11,bottom,top,tint)
            }
            for y in [4.17,6.69] {
                m.quad(v(entry.point(x,-0.01),y),v(a,y),v(b,y),v(entry.point(xx,-0.01),y),stone)
            }
            collect(.stone)
            bay.window(mid,0.056,width,4.67,6.47,1,2,white)
            collect(.wood,true)
            for s in [-1.0,1.0] {
                face.panel(mid+s*width/6,0.11,0.014,5.6,6.46,white)
            }
            for y in [5.82,6.05,6.28] {face.panel(mid,0.11,width-0.1,y,y+0.014,white)}
            collect(.wood)
        }
        for x in [2.01,4.44] {
            sash(lane,x,1.18)
            lane.window(x,0.072,1.2,1.13,3.1,2,2,white)
            collect(.wood,true)
        }
        for x in [10.94,16.73] {pipe(f,x,8.08)}
        for x in [1.17,5.51] {pipe(side,x,8.06)}
        // Two separate fabric awnings with hinged support arms.
        for j in 0...1 {
            let left=8.45+Double(j)*4.62, right=left+4.54, mid=(left+right)/2
            let cloth=0xb02135
            for k in 0..<10 {
                let l=left+Double(k)*0.454, r=l+0.454
                m.quad(f.pos(l,0.20,3.52),f.pos(l,1.44,3.05),f.pos(r,1.44,3.05),f.pos(r,0.20,3.52),k%2==0 ? cloth:0xb62436)
            }
            f.box(mid,1.44,4.54,0.028,2.84,3.06,cloth)
            f.box(mid,1.46,4.54,0.024,3.034,3.062,white)
            f.sign(j==0 ? "BAKERY":"3 CORNMARKET",0.76,0.079,1.464,2.945,white,mid+(j==0 ? -1.88:1.76))
            for x in [left+0.13,right-0.13] {
                f.rod(f.pos(x,0.12,2.97),f.pos(x,1.43,3.036),0.017,0x424045)
                f.rod(f.pos(x,0.12,3.45),f.pos(x,1.43,3.036),0.021,0x555152)
            }
            collect(.metal)
        }
        f.sign("GAIL’S",1.94,0.31,0.224,3.82,0x85232c,13.02)
        entry.sign("GAIL’S",1.35,0.24,0.232,3.78,0x85232c,1.75)
        entry.box(1.75,0.094,1.96,0.201,0.08,3.42,stone)
        for x in [0.76,2.74] {
            entry.box(x,0.163,0.33,0.34,0.05,3.43,stone)
            entry.box(x,0.205,0.43,0.42,0.03,0.54,0xb29975)
            for (y,width,z,high) in [(0.54,0.416,0.399,0.61),(0.61,0.382,0.376,0.69),
                                     (3.28,0.414,0.416,3.36),(3.36,0.447,0.435,3.43),
                                     (4.003,0.474,0.556,4.09),(4.09,0.521,0.584,4.17)] {
                entry.box(x,z/2,width,z,y,high,light)
            }
            for s in [-1.0,1.0] {
                entry.box(x+s*0.139,0.342,0.032,0.027,0.695,3.278,0xc3a17a)
                entry.circle(x+s*0.125,0.371,3.227,0.074,0x89694e)
                entry.circle(x+s*0.125,0.373,3.227,0.052,light)
                entry.circle(x+s*0.125,0.375,3.227,0.029,0xa58361)
            }
            // Four convex flutes on each scroll bracket. The projecting
            // lip carries the angled sill of the brick bay above.
            for j in 0...3 {
                let centre=x+Double(2*j-3)*0.051
                func rib(_ i:Int,_ k:Int)->V {
                    let t=Double(i)/8, a=Double(k)*Double.pi/4
                    let z=0.396+0.109*t+0.041*cos(t*2*Double.pi)
                    return entry.pos(centre-0.048*cos(a),z+0.048*sin(a),3.42+t*0.598)
                }
                for i in 0..<8 {for k in 0..<4 {
                    m.quad(rib(i,k),rib(i,k+1),rib(i+1,k+1),rib(i+1,k),0xcca881)
                }}
            }
            entry.box(x,0.266,0.39,0.229,3.42,4.01,0x937255)
            for i in 0..<8 {
                let a=Double(i)*Double.pi/4
                entry.circle(x+0.065*cos(a),0.361,3.061+0.072*sin(a),0.034,0xb18a63)
            }
            entry.circle(x,0.367,3.061,0.049,light)
            for j in 0..<3 {entry.circle(x,0.359,2.89+Double(j)*0.047,0.016+0.005*Double(j),0x96765a)}
        }
        // The small shield is visible in the street photos. Its heraldry
        // is indistinct, so use inset fields without invented lettering.
        func shield(_ width:Double,_ z:Double,_ tint:Int) {
            let p=entry.pos(1.75,z,3.047)
            let outline=[(-1.0,1.0),(1.0,1.0),(0.91,-0.31),(0.63,-0.82),(0.0,-1.15),
                         (-0.63,-0.82),(-0.91,-0.31),(-1.0,1.0)].map { x,y in
                entry.pos(1.75+x*width,z,3.047+y*width*1.14)
            }
            for (a,b) in zip(outline,outline.dropFirst()) {m.tri(p,b,a,tint)}
        }
        shield(0.151,0.212,white)
        shield(0.117,0.216,0x52757b)
        entry.panel(1.75,0.219,0.014,2.927,3.176,0xd7b972)
        entry.panel(1.75,0.22,0.218,3.078,3.093,0xd7b972)
        entry.box(1.75,0.184,1.53,0.154,2.538,2.61,0xab8764)
        entry.box(1.75,0.17,1.61,0.166,2.61,2.659,light)
        collect(.stone)
        entry.box(1.75,0.218,1.47,0.069,0.02,2.58,white)
        entry.panel(1.75,0.259,1.18,0.28,2.36,0xded6c3)
        for y in [0.42,1.33] {
            entry.box(2.05,0.268,0.43,0.025,y,y+0.72,0xb7af9f)
            entry.panel(2.05,0.285,0.385,y+0.031,y+0.69,white)
        }
        entry.panel(2.03,0.29,0.21,1.61,1.88,0x6a6862)
        for x in [1.15,1.75,2.35] {entry.box(x,0.262,0.065,0.055,0.22,2.41,white)}
        collect(.wood)
        entry.panel(1.46,0.269,0.46,0.36,2.32,0x344451)
        windows.add(residential.probes[angle.probe],angle.probe,entry,1.46,0.46,0.36,2.32,38,inset:0.272,display:.restaurant)
        collect(.glass)
        entry.rod(entry.pos(1.67,0.31,0.99),entry.pos(1.67,0.31,1.46),0.019,0x96794b)
        collect(.metal)
        // The clipped corner continues above the roof as a brick parapet.
        let crown=[(0.39,-0.443),(1.18,0.04),(2.32,0.04),(3.11,-0.443)]
        for ((x,z),(xx,zz)) in zip(crown,crown.dropFirst()) {
            let a=entry.point(x,z), b=entry.point(xx,zz)
            let wall=Front(m,a,b-a), span=distance(a,b)
            wall.box(span/2,-0.143,span+0.013,0.286,8.09,9.31,red)
            wall.box(span/2,-0.131,span+0.056,0.362,9.31,9.464,stone)
            wall.box(span/2,-0.125,span+0.088,0.413,9.464,9.51,0x806b57)
        }
        for x in [0.50,3.0] {entry.box(x,-0.91,0.24,0.94,8.1,9.31,red)}
        collect(.stone)
        for x in Bakery.dormers {
            f.box(x,-1.47,1.21,1.68,8.46,9.89,0xbdb9ae)
            f.box(x,-1.42,1.32,1.84,9.89,9.97,0x605e5a)
            f.box(x,-0.58,1.29,0.16,9.82,9.9,white)
            collect(.stone)
            front.window(x,-0.611,1.11,8.66,9.79,4,4,white)
            collect(.wood,true)
        }
        // Long return dormer facing the Birdcage, behind the end stack.
        side.box(3.49,-1.62,3.54,1.71,8.48,9.91,0xccc6b7)
        side.box(3.49,-1.55,3.71,1.89,9.91,10.01,0x59575a)
        side.box(3.49,-0.688,3.65,0.154,9.84,9.925,white)
        collect(.stone)
        for x in [2.35,3.49,4.63] {
            lane.window(x,-0.755,1.01,8.68,9.8,3,4,white)
            collect(.wood,true)
        }
        let diamond=entry.pos(1.75,0.052,8.69)
        m.quad(diamond-V(0,0.164,0),diamond+v(entry.u*0.126,0),
               diamond+V(0,0.164,0),diamond-v(entry.u*0.126,0),light)
        collect(.stone)
        // The small projecting sign is visible on the approach from
        // the Town Hall, just beyond the joint with the low white wing.
        let blade=Front(m,f.point(8.54,0.829),f.n)
        blade.box(0,0,1.036,0.081,3.495,4.061,0x947b63)
        for s in [-1.0,1.0] {
            let face=Front(m,blade.origin,blade.u*s)
            face.panel(0,0.042,0.998,3.517,4.04,white)
            face.sign("G A I L’S",0.857,0.16,0.047,3.793,0x8c2930)
        }
        collect(.wood)
        f.box(8.54,0.824,0.071,1.263,4.112,4.166,black)
        for z in [0.431,1.22] {f.box(8.54,z,0.028,0.038,4.058,4.117,black)}
        collect(.metal)
        for (x,z,top) in [(8.98,-3.12,11.87),(19.73,-2.89,11.92)] {
            f.box(x,z,0.79,0.77,8.24,top,red)
            f.box(x,z,0.96,0.94,top-0.36,top-0.26,stone)
            f.box(x,z,1.02,0.99,top-0.13,top,0x826954)
            for s in [-1.0,1.0] {f.box(x+0.19*s,z,0.23,0.23,top,top+0.42,0x995640)}
            collect(.stone)
        }
        for x in [10.54,14.67] {bakeryTable(f,x)}
    }

    private func displayCase(_ f:Front,_ x:Double,_ index:Int) {
        let m=f.m
        f.panel(x,-1.3,1.12,1.1,3.19,0x332a27)
        for s in [-1.0,1.0] {f.box(x+s*0.559,-0.576,0.035,1.48,1.1,3.18,0x614d42)}
        for y in [1.12,3.13] {f.box(x,-0.576,1.11,1.48,y,y+0.056,0x443832)}
        for y in [1.41,1.85,2.29] {
            f.box(x,-1.05,1.08,0.36,y,y+0.048,0x896854)
            f.panel(x,-0.853,1.06,y-0.032,y-0.01,0xe3ad68)
        }
        // Shallow racks of oval loaves behind the reflective shop glass.
        for row in 0...2 {
            let count=3+(row+index)%2
            let z=row==0 ? -0.12:-1.04
            let y=[1.29,1.55,1.99][row]
            if row==0 {f.box(x,z,1.02,0.36,1.177,1.216,0x8c6242)}
            for j in 0..<count {
                let centre=x+0.94*((Double(j)+0.5)/Double(count)-0.5)
                let radius=0.412/Double(count)
                func ring(_ level:Double,_ k:Int)->V {
                    let a=Double(k)*Double.pi/4
                    return f.pos(centre+radius*cos(a)*cos(level),z+0.12*sin(a)*cos(level),y+0.094*sin(level))
                }
                for k in 0..<8 {
                    for (bottom,top,tint) in [(-0.88,0.28,0x985026),(0.28,0.97,0xcd853d),(0.97,1.57,0xe3b66b)] {
                        m.quad(ring(bottom,k),ring(bottom,k+1),ring(top,k+1),ring(top,k),tint)
                    }
                }
            }
        }
        f.rod(f.pos(x,-0.58,2.41),f.pos(x,-0.58,3.15),0.012,0x191714)
        f.rod(f.pos(x,-0.58,2.34),f.pos(x,-0.58,2.46),0.083,0xffd18c,10)
    }

    private func bakeryTable(_ f:Front,_ x:Double) {
        let m=f.m, start=m.vert.count, z=0.71, iron=0x262525
        let p=f.point(x,z), ground=survey.height(p)+streetRise(p)-m.offset
        func rod(_ a:Double,_ b:Double,_ c:Double,_ d:Double,_ e:Double,_ h:Double,_ r:Double=0.013) {
            f.rod(f.pos(x+a,z+b,ground+c),f.pos(x+d,z+e,ground+h),r,iron)
        }
        rod(0,0,0,0,0,0.72,0.031)
        rod(0,0,0,0,0,0.037,0.207)
        rod(0,0,0.72,0,0,0.759,0.328)
        for s in [-1.0,1.0] {
            let a=0.584*s
            for b in [-0.19,0.19] {
                rod(a-0.18*s,b,0,a+0.19*s,b,0.45)
                rod(a+0.18*s,b,0,a-0.18*s,b,0.45)
                rod(a+0.18*s,b,0.43,a+0.25*s,b,0.862)
            }
            for j in 0...4 {f.box(x+a+Double(j-2)*0.073,z,0.064,0.399,ground+0.44,ground+0.47,iron)}
            for j in 0...2 {
                let y=ground+0.68+Double(j)*0.066
                f.box(x+a+s*(0.219+Double(j)*0.01),z,0.025,0.408,y,y+0.058,iron)
            }
        }
        bakeryParts.append(CornerPart(m,start,.metal))
        barrier(f.point(x-0.61,z),f.point(x+0.61,z),0.29)
    }
}

extension Bakery {
    static func check(_ world:World) throws {
        let b=world.town.buildings.first{$0.id==id}!, model=world.roofs[id]!
        let floor=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))+world.survey.datum
        struct Profile:Encodable {let vertices:[V], faces:[Int], base:Double}
        let profile=Profile(vertices:model.vertices,faces:model.faces,base:floor+model.base)
        try JSONEncoder().encode(profile).write(to:URL(fileURLWithPath:"build/bakery-roof.json"))
        let y=world.survey.height(at(13,0))
        for (x,z,top) in [(3.3,2.52,6.0624),(13.5,4.5,11.2958),(14.6,1.35,9.1865)] {
            let p=at(x,-z),hit=world.contact(v(p,y+14),v(p,y+1))!
            precondition(abs(hit.point.y-y-top)<0.05)
        }
        for x in windows {
            let hit=world.contact(v(at(x,2),y+1.94),v(at(x,-1),y+1.94))
            precondition(hit?.material == .glass)
            let p=at(x,1)
            precondition(world.clear(at(x,1.7)) && !world.clear(at(x,-0.1)))
            precondition(world.contact(v(p,y+4.4),v(p,y+2.6))?.material == .metal)
        }
        for x in [10.54,14.67] {
            let p=at(x,0.71), floor=world.survey.height(p)+world.streetRise(p)
            precondition(!world.clear(p))
            let hit=world.contact(v(p,floor+1.1),v(p,floor+0.45))!
            precondition(hit.material == .metal && abs(hit.point.y-floor-0.759)<0.001)
        }
        for i in 0...90 {precondition(world.clear(at(8.5+Double(i)*0.1,1.72)))}
        let q=(corner+end)/2, out=normalize(P(corner.y-end.y,end.x-corner.x))
        let along=normalize(end-corner)
        for (x,z,turn) in [(0.935,0.1925,0.345/0.65),(1.75,0.365,0.0),(2.565,0.1925,-0.345/0.65)] {
            let p=corner+along*x+out*z
            let normal=normalize(out-turn*along)
            let hit=world.contact(v(p+normal*1.1,y+5.23),v(p-normal*0.15,y+5.23))!
            precondition(hit.material == .glass && dot(hit.normal,v(normal,0))>0.99999)
            precondition(abs(dot(hit.point-v(p,y+5.23),v(normal,0))-0.068)<0.001)
        }
        let bracket=corner+along*0.811
        let hit=world.contact(v(bracket+out,y+3.69),v(bracket,y+3.69))!
        precondition(hit.material == .stone && dot(hit.point-v(bracket,y),v(out,0))>0.44)
        for sign in [-1.0,1.0] {
            let origin=at(8.54+sign*0.75,0.83), target=at(8.54,0.83)
            let hit=world.contact(v(origin,y+3.72),v(target,y+3.72))!
            precondition(hit.material == .wood)
            precondition(world.contact(v(origin,y+4.14),v(target,y+4.14))?.material == .metal)
        }
        print("Verified three bakery bay glass planes, stone bracket, blade and rail")
        precondition(world.clear(q+out) && !world.clear(q-out*0.1))
        print("Verified 3 Cornmarket roof step, four display panes, awnings and corner approach")
    }
}
