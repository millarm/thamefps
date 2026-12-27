import SceneKit
import simd

struct RandomStream {
    var state:UInt64
    mutating func next()->Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double(state >> 32)/4294967296.0
    }
}

// One shared leaf spray. Branches break up the silhouette at medium distances,
// individual leaves form the ragged outer edge at close range.
private func spray()->CGImage {
    let c=CGContext(data:nil,width:768,height:768,bitsPerComponent:8,bytesPerRow:0,
                    space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    var rng=RandomStream(state:41)
    c.setLineCap(.round)
    // Keep leaf shape and colour independent of the fork sequence.
    var detail=RandomStream(state:1839)
    func leaf(_ base:P,_ angle:Double,_ size:Double,_ tone:Double) {
        let along=P(cos(angle),sin(angle))*size, across=P(-along.y,along.x)
        let half=0.185+detail.next()*0.119,fold=detail.next()*0.15-0.075
        let luminance=tone*(0.78+detail.next()*0.39)
        let hue=detail.next()*0.13
        func pt(_ u:Double,_ w:Double)->CGPoint {
            let q=base+along*u+across*w
            return CGPoint(x:q.x,y:q.y)
        }
        let start=pt(0,0),tip=pt(1,fold),centre=pt(0.55,-fold*0.71)
        for side in [-1.0,1.0] {
            let lit=side*across.y>0
            let l=luminance*(lit ? 1.12:0.87)
            c.setFillColor(red:l*(0.58+hue),green:l*0.82,blue:l*(0.39-hue*0.55),alpha:1)
            c.move(to:start)
            c.addCurve(to:tip,control1:pt(0.23,side*half*1.36),control2:pt(0.58,side*half*0.96))
            c.addQuadCurve(to:start,control:centre)
            c.fillPath()
        }
        c.setStrokeColor(red:luminance*0.84,green:luminance*0.95,blue:luminance*0.5,alpha:0.71)
        c.setLineWidth(0.74)
        c.move(to:start);c.addQuadCurve(to:tip,control:centre);c.strokePath()
    }
    func shoot(_ p:P,_ angle:Double,_ tone:Double) {
        let dir=P(cos(angle),sin(angle))
        let end=p+dir*(15+detail.next()*12)
        c.setStrokeColor(red:0.33,green:0.31,blue:0.15,alpha:1)
        c.setLineWidth(1.34)
        c.move(to:CGPoint(x:p.x,y:p.y));c.addLine(to:CGPoint(x:end.x,y:end.y));c.strokePath()
        for i in 0..<4 {
            let turn=(i%2==0 ? 1.0:-1.0)*(1.32-0.22*Double(i)+detail.next()*0.4)
            let root=p+(end-p)*(0.12+0.236*Double(i))
            leaf(root,angle+turn,14+detail.next()*11,tone)
        }
        leaf(end,angle+detail.next()*0.4-0.2,15+detail.next()*8,tone)
    }
    func branch(_ p:P,_ angle:Double,_ size:Double,_ depth:Int){
        let dir=P(cos(angle),sin(angle))
        let end=p+dir*size
        c.setStrokeColor(red:0.31,green:0.255,blue:0.17,alpha:1)
        c.setLineWidth(0.7+size*0.044)
        c.move(to:CGPoint(x:p.x,y:p.y));c.addLine(to:CGPoint(x:end.x,y:end.y));c.strokePath()
        if depth>0 {
            for j in -1...1 {
                branch(end-dir*size*rng.next()*0.32,angle+Double(j)*0.84+0.58*(rng.next()-0.5),size*(0.59+0.22*rng.next()),depth-1)
            }
        } else {
            // Retain the original branch placements. The earlier twelve
            // leaves used one tone draw and six samples per leaf.
            for _ in 0..<73 {_=rng.next()}
            let tone=0.325+detail.next()*0.34+0.30*end.y/768
            let spread=0.65+detail.next()*0.74
            shoot(end,angle-spread,tone)
            shoot(end-dir*size*0.31,angle+spread,tone*0.91)
        }
    }
    for i in 0..<18 {
        branch(P(384,375),Double(i)*2.399,78+49*rng.next(),4)
    }
    for _ in 0..<192 {
        let angle=detail.next()*6.283, r=153*sqrt(detail.next())
        shoot(P(384,375)+P(cos(angle),sin(angle))*r,angle,0.45+0.29*detail.next())
    }
    return c.makeImage()!
}

private struct Sprays {
    var vertices=[Vertex]()
    mutating func add(_ centre:V,_ axis:V,_ up:V,_ tint:SIMD3<Float>) {
        let normal=SIMD3<Float>(0,1,0)
        let a=Vertex(pos:SIMD3<Float>(centre-axis-up),normal:normal,rgb:tint,uv:[0,1])
        let b=Vertex(pos:SIMD3<Float>(centre+axis-up),normal:normal,rgb:tint,uv:[1,1])
        let c=Vertex(pos:SIMD3<Float>(centre+axis+up),normal:normal,rgb:tint,uv:[1,0])
        let d=Vertex(pos:SIMD3<Float>(centre-axis+up),normal:normal,rgb:tint,uv:[0,0])
        vertices.append(contentsOf:[a,b,c,c,d,a])
    }
    mutating func mesh(_ material:SCNMaterial, at origin:V,sunlight:Sunlight?=nil)->SCNGeometry {
        // SceneKit selects LOD from the node location. Keep every patch local.
        for i in vertices.indices {
            let item=vertices[i]
            vertices[i]=Vertex(pos:item.pos-SIMD3<Float>(origin),normal:item.normal,rgb:item.rgb,uv:item.uv)
        }
        let geometry=StaticMesh.geometry(vertices,sunlight:sunlight,origin:origin,foliage:true)
        geometry.materials=[material]
        return geometry
    }
}

extension World {
    var canopySamples:[SIMD4<Double>] {
        precondition(survey.trees.count==survey.radii.count)
        return town.trees.map{SIMD4<Double>($0.x,$0.y,9,3.24)} + zip(survey.trees,survey.radii).map{SIMD4<Double>($0.0,$0.1)}
    }
    private func stem(_ bark:Batch,_ phase:Double,_ sides:Int,_ a:V,_ b:V,_ start:Double,_ end:Double) {
        let d=normalize(b-a)
        let x=normalize(cross(d,abs(d.x)>0.88 ? V(0,0,1):V(1,0,0))), z=cross(d,x)
        func radial(_ i:Int)->V {
            let angle=phase+Double(i)*2*Double.pi/Double(sides)
            return x*cos(angle)+z*sin(angle)
        }
        for i in 0..<sides {
            let u=radial(i), w=radial(i+1)
            bark.quad(a+u*start,a+w*start,b+w*end,b+u*end,0x524638)
        }
    }

    // Spread uneven buttresses into the ground. The upper rings follow
    // the same lean as the bases of the eight survey-directed branches.
    private func trunk(_ m:Batch,_ base:V,_ head:V,_ radius:Double,_ phase:Double,_ solid:Bool) {
        let count=solid ? 10:5, bark=0x524638
        let up=V(0,1,0), axis=head-base
        let collar=base+axis*(radius*2.7/axis.y)
        func ring(_ j:Int)->(V,V,V,V) {
            let i=j%count
            let a=phase+Double(i)*2*Double.pi/Double(count)
            let radial=V(cos(a),0,sin(a))*radius
            let ridge=solid && i%2==0
            let flare=ridge ? 2.45+0.36*sin(3*a):1.23
            let shoulder=ridge ? 1.53+0.18*cos(5*a):1.07
            let foot=base+radial*flare-up*(0.14+radius*0.38)
            let knee=base+radial*shoulder+up*radius*(ridge ? 0.81:0.38)
            return (foot,knee,collar+radial*(1+0.066*sin(a*3)),head+radial*0.44)
        }
        let first=m.vert.count
        var a=ring(0)
        for i in 1...count {
            let b=ring(i)
            if solid {
                m.quad(a.0,a.1,b.1,b.0,bark)
                m.quad(a.1,a.2,b.2,b.1,bark)
            } else {m.quad(a.0,a.2,b.2,b.0,bark)}
            m.quad(a.2,a.3,b.3,b.2,bark)
            a=b
        }
        guard solid else {return}
        // Join the shading across the ridges without rounding the cut end.
        var normals=[SIMD3<Float>:SIMD3<Float>]()
        for v in m.vert[first...] {normals[v.pos,default:.zero]+=v.normal}
        for i in first..<m.vert.count {
            let v=m.vert[i]
            m.vert[i]=Vertex(pos:v.pos,normal:normalize(normals[v.pos]!),rgb:v.rgb,uv:v.uv)
        }
        for i in 1...count {
            let b=ring(i)
            m.tri(head,b.3,a.3,bark)
            a=b
        }
    }

    // Figure 55 shows pruned heads on stout forks, with daylight between
    // them. Keep the lower forks clear of the path.
    private func pollardedTree(_ m:Batch,_ head:V,_ height:Double,_ radius:Double,
                               _ colour:SIMD3<Float>,_ phase:Double,_ rng:inout RandomStream,
                               _ near:inout Sprays,_ far:inout Sprays) {
        let lift=height*0.36, vertical=V(0,1,0)
        let tint=colour*SIMD3<Float>(0.73,0.86,0.86)
        let crotch=head-vertical*0.12
        stem(m,phase,7,crotch-vertical*0.16,head,0.082,0.145)
        for i in 0..<5 {
            let a=phase+Double(i)*2*Double.pi/5+rng.next()*0.32
            let out=V(cos(a),0,sin(a)), side=V(-out.z,0,out.x)
            let reach=radius*(0.47+0.21*rng.next())
            let elbow=head+out*reach*0.6+vertical*lift*0.13
            let knuckle=head+out*reach+vertical*lift*(0.24+0.16*rng.next())
            stem(m,a,6,crotch,elbow,0.094,0.065)
            stem(m,a,6,elbow-0.045*out,knuckle,0.067,0.102)
            stem(m,a,6,knuckle,knuckle+vertical*0.11,0.102,0.056)
            let top=head+vertical*lift*(0.72+0.3*rng.next())
            let half=(top.y-knuckle.y)*0.5
            let mid=knuckle+vertical*half
            let light=Float(0.82-0.18*out.x+0.1*out.z)
            let across=side*radius*0.61
            far.add(mid,across,vertical*half,tint*light)
            near.add(mid,across,vertical*half,tint*light*0.68)
            for j in -1...1 {
                let d=out*(j==0 ? -0.65:0.42)+side*Double(j)*0.58
                let tip=knuckle+d*radius*0.35+vertical*half*(0.52+0.35*rng.next())
                stem(m,a,4,knuckle,tip,0.032,0.012)
                let axis=normalize(cross(d,vertical))*radius*0.37
                let up=vertical*((top.y-tip.y)*0.51)+d*0.125
                let tone=tint*light*Float(0.85+0.41*rng.next())
                near.add(tip+up*0.92,axis,up,tone)
                near.add(tip,axis*1.04,vertical*half*1.12+d*0.18,tone*0.68)
            }
        }
    }

    // Broadleaf clumps occupy lidar gaps between the dominant crowns.
    // A shared stool forks into uneven, outward leaning stems. The sprays
    // wrap the terminal twigs rather than crossing at one flat centre.
    private func coppice(_ t:SIMD4<Double>,_ near:inout Sprays,_ far:inout Sprays) {
        let p=P(t.x,t.y), h=t.z, r=t.w, base=survey.point(p,0)
        let bark=tile(p), width=min(0.26,0.023*h)
        let first=bark.vert.count
        defer {registerTrunk(p,width,bark,first)}
        var rng=RandomStream(state:UInt64(abs(Int(t.x*12345+t.y*117))))
        let phase=rng.next()*6.283
        let tint=SIMD3<Float>(0.74,0.87,0.63)*Float(0.8+rng.next()*0.32)
        func wood(_ a:V,_ b:V,_ start:Double,_ end:Double) {
            stem(bark,phase,5,a,b,start,end)
        }
        let lean=V(cos(phase),0,sin(phase))*width
        let fork=base+lean*0.89+V(0,min(2.1,h*(0.1+rng.next()*0.16)),0)
        let foot=base-V(0,0.23,0)
        wood(foot,fork,width*1.29,width*0.84)
        for k in 0..<5 {
            let a=phase+Double(k)*1.257+0.24*rng.next()
            let end=base+V(cos(a),-0.44,sin(a))*width*(2.2+1.6*rng.next())
            wood(base+lean*0.28+V(0,width*(1.9+rng.next()),0),end,width*0.91,0.024)
        }
        let count=3+Int(rng.next()*3)
        for i in 0..<count {
            let angle=phase+(Double(i)+rng.next()*0.36)*6.283/Double(count)
            let dir=V(cos(angle),0,sin(angle)), side=V(-dir.z,0,dir.x)
            let rise=i==0 ? 1:0.66+rng.next()*0.32
            let reach=r*(i==0 ? 0.21:0.38+rng.next()*0.2)
            let joint=base+dir*(reach*(0.23+rng.next()*0.39))+side*width*(rng.next()-0.5)+V(0,h*rise*0.51,0)
            let top=base+dir*reach+V(0,h*rise*0.72,0)
            wood(fork-V(0,width*(0.38+1.1*rng.next()),0),joint,width*0.67,width*0.38)
            wood(joint,top,width*0.39,width*0.14)
            let light=Float(0.74+0.29*rise-0.18*dir.x+0.09*dir.z)
            let up=dir*(r*0.14)+V(0,h*rise*0.34,0)
            near.add(top,side*r*0.79,up,tint*light)
            near.add(top,dir*r*0.69,up,tint*light*0.86)
            far.add(top,side*r*1.04,up*1.15,tint*light)
            for sign in [-1.0,1.0] {
                let tip=joint+dir*r*(0.39+rng.next()*0.18)+side*r*sign*0.24+V(0,h*rise*(0.02+rng.next()*0.18),0)
                wood(joint,tip,width*0.26,0.008)
                near.add(tip,(side-dir*sign*0.43)*r*0.52,dir*r*0.21+V(0,h*rise*0.22,0),tint*light*0.71)
            }
        }
    }

    // Eight survey sectors run clockwise from east. Keep a narrow central
    // leader and the same large boughs in both levels of detail. Only the
    // smaller sprays disappear when SceneKit switches the patch at distance.
    private func matureTree(_ profile:[Int],_ m:Batch,_ base:V,_ lean:V,
                            _ h:Double,_ radius:Double,_ trunk:Double,
                            _ tint:SIMD3<Float>,_ rng:inout RandomStream,
                            _ near:inout Sprays,_ far:inout Sprays) {
        precondition(profile.count==16)
        let centre=base+lean
        let tint=tint*SIMD3<Float>(0.81,1.04,1.17)
        let phase=rng.next()*Double.pi
        for j in 0..<3 {
            let a=phase+Double(j)*Double.pi/3
            let side=V(cos(a),0,sin(a))
            let axis=side*radius*(0.65+0.13*rng.next())
            let up=V(-sin(a)*0.12,1,cos(a)*0.12)*h*0.394
            let at=centre+V(0,h*0.646,0)
            let tone=tint*Float(0.65+0.21*rng.next())
            near.add(at,axis,up,tone)
            far.add(at,axis,up,tone)
        }
        for j in 0..<8 {
            let reach=Double(profile[2*j])*0.01
            let top=Double(profile[2*j+1])*0.01
            let a=Double(j)*Double.pi/4+(rng.next()-0.5)*0.18
            let dir=V(cos(a),0,sin(a)), side=V(-dir.z,0,dir.x)
            let depth=0.205+0.072*rng.next()
            let level=max(0.365,top-depth)
            let at=centre+dir*(reach*0.62)+V(0,h*level,0)
            let foot=max(0.14,level-0.243)
            let start=base+lean*min(1,foot/0.64)+V(0,h*foot,0)
            // Keep the fitted crown centres fixed while staggering the
            // forks. Vary bend and sweep without consuming leaf RNG.
            let elbow=start+(at-start)*(0.4+0.085*sin(a*3+phase))
                     + side*(reach*0.066*cos(a+phase))+V(0,h*0.041*sin(a*2+phase),0)
            let r=trunk*0.31
            stem(m,a,3,start,elbow+normalize(elbow-start)*r*0.55,trunk*0.46,r)
            stem(m,a,3,elbow-normalize(at-elbow)*r*0.55,at,r,trunk*0.093)
            let axis=(side+dir*(rng.next()-0.5))*(reach*(0.56+0.12*rng.next()))
            let up=V(0,h*depth,0)+dir*(reach*(0.08+0.12*rng.next()))
            let light=Float(0.69+0.47*(top-0.72)-0.25*dir.x+0.14*dir.z+0.15*rng.next())
            near.add(at,axis,up,tint*light)
            far.add(at,axis,up,tint*light)
            // A second plane along the limb keeps the shoulder rounded
            // when the first spray is seen edge on, even in the far mesh.
            let outer=at+dir*reach*0.024-up*0.07
            let radial=(dir+side*0.18)*reach*0.486
            let lift=V(0,h*depth*0.936,0)-side*reach*0.078
            near.add(outer,radial,lift,tint*(light+0.037))
            far.add(outer,radial,lift,tint*(light+0.037))
            let small=at+up*(rng.next()-0.5)+dir*reach*0.207
            near.add(small,axis*0.61,up*0.545,tint*(light+0.13))
        }
    }

    // A trimmed garden hedge. Small leaf cards lie over the two faces and the
    // flat top. Each leans a little, so the cut surface still has depth.
    private func clip(_ base:V,_ axis:V,_ across:V,_ length:Double,_ h:Double,
                      _ rng:inout RandomStream,_ near:inout Sprays,_ far:inout Sprays) {
        let half=0.27, rows=max(2,Int((h/0.25).rounded())), columns=max(2,Int((length/0.2).rounded()))
        let tint=SIMD3<Float>(0.60,0.74,0.47)
        let lift=V(0,1,0)
        func card(_ at:V,_ s:V,_ t:V,_ out:V,_ light:Double) {
            func jitter(_ k:Double)->Double {(rng.next()-0.5)*k}
            let turn=jitter(2.4), a=s*cos(turn)+t*sin(turn), b=t*cos(turn)-s*sin(turn)
            let size=0.245+0.075*rng.next()
            near.add(at+s*jitter(0.12)+t*jitter(0.12)+out*jitter(0.09),(a+out*jitter(0.75))*size,(b+out*jitter(0.75))*size,
                     tint*Float(light*(0.86+0.30*rng.next())))
        }
        for side in [-1.0,1.0] {
            let out=across*side
            for i in 0..<rows {
                let level=(Double(i)+0.45)/Double(rows)*0.94
                // Hedges are cut slightly narrower at the top.
                let face=base+out*(half*(1.04-0.1*level))+V(0,h*level,0)
                for j in 0..<columns {
                    let x=((Double(j)+0.5)/Double(columns)-0.5)*length
                    card(face+axis*x,axis,lift,out,0.60+0.38*level)
                }
            }
            far.add(base+out*half+V(0,h*0.52,0),axis*length*0.72,lift*h*0.56,tint*0.85)
        }
        for j in 0..<columns {for k in [-0.62,0.0,0.62] {
            let x=((Double(j)+0.5)/Double(columns)-0.5)*length
            card(base+axis*x+across*(half*k)+V(0,h-0.14,0),axis,across,lift,1.12)
        }}
        far.add(base+V(0,h-0.05,0),axis*length*0.72,across*half*1.2,tint*1.1)
    }

    // Broad sprays along and across the hedge carry its silhouette in both
    // LODs. Near the player, break the outline into uneven, forked shoots.
    private func roadside(_ hedge:Verge,_ near:inout Sprays,_ far:inout Sprays) {
        let p=hedge.p, h=hedge.height, r=hedge.radius
        let axis=v(hedge.axis,0), across=V(-axis.z,0,axis.x)
        let along=axis*hedge.alongScale
        let base=survey.point(p,0)
        var rng=RandomStream(state:UInt64(abs(Int(p.x*8911+p.y*391))))
        let tint=SIMD3<Float>(0.72,0.82,0.58)*Float(0.78+0.38*rng.next())
        if let length=hedge.clipped {
            clip(base,axis,across,length,h,&rng,&near,&far)
            let wood=tile(p),first=wood.vert.count,width=min(0.09,h*0.026)
            stem(wood,0,4,base-V(0,0.18,0),base+V(0,h*0.28,0),width,width*0.58)
            if inside(p,town.boundary) {registerTrunk(p,width,wood,first)}
            return
        }
        let up=V(0,h*0.56,0), centre=base+V(0,h*0.46,0)
        for axis in [along*1.52,across*r*1.08,(along*1.45+across*r)*0.74] {
            near.add(centre,axis,up,tint*0.65)
            far.add(centre,axis,up,tint*0.88)
        }
        let wood=tile(p)
        let first=wood.vert.count
        let width=min(0.09,h*0.026)
        let fork=base+V(0,h*0.28,0)
        stem(wood,0,4,base-V(0,0.18,0),fork,width,width*0.58)
        for k in 0..<8 {
            let angle=(Double(k)+rng.next()*0.45)*Double.pi/4
            let offset=along*cos(angle)*1.02+across*sin(angle)*r*0.71
            let rise=0.25+rng.next()*0.27+(k%2==0 ? 0.23:0)
            let tip=base+offset+V(0,h*rise,0)
            let side=across*cos(angle)*r-along*sin(angle)*1.37
            let light=Float(0.44+rise*0.81-0.18*offset.x+0.09*offset.z)
            let spray=offset*0.22+V(0,h*(0.25+0.09*rng.next()),0)
            near.add(tip,side*0.66,spray,tint*light)
            near.add(tip,offset*0.57,spray,tint*light*0.87)
            if k%2==0 {
                stem(wood,angle,3,fork,tip,width*0.58,0.008)
                far.add(tip,side*0.72,spray,tint*light)
            }
        }
        if inside(p,town.boundary) {
            registerTrunk(p,width,wood,first)
        }
    }

    // Beyond the verge use a shared silhouette at both distances, with
    // extra lateral shoots on the closest tier. No gameplay collision.
    private func grove(_ t:SIMD4<Double>,_ near:inout Sprays,_ far:inout Sprays) {
        let p=P(t.x,t.y), h=t.z, r=t.w, root=survey.point(p,0)
        var rng=RandomStream(state:UInt64(abs(Int(t.x*1231+t.y*7181))))
        let tint=SIMD3<Float>(0.67,0.79,0.6)*Float(0.73+rng.next()*0.43)
        let phase=rng.next()*6.283
        let half=h*(h>7 ? 0.39:0.54)
        let centre=root+V(0,h-half*0.94,0)
        if h>5 {
            let m=tile(p), top=centre+V(0,h*0.05,0)
            for u in [V(1,0,0),V(0,0,1)] {
                let d=u*min(0.31,h*0.017), foot=root-V(0,0.2,0)
                m.quad(foot-d,foot+d,top+d*0.4,top-d*0.4,0x514639)
            }
        }
        for i in 0..<3 {
            let a=phase+Double(i)*Double.pi/3
            let axis=V(cos(a),0,sin(a))*r*1.14
            let up=V(-sin(a)*0.16,1,cos(a)*0.16)*half
            let tone=tint*Float(0.81+rng.next()*0.28)
            far.add(centre,axis,up,tone)
            near.add(centre,axis,up,tone*0.85)
        }
        for i in 0..<6 {
            let a=phase+Double(i)*Double.pi/3
            let dir=V(cos(a),0,sin(a))
            let level=rng.next()*0.88-0.44
            let tip=centre+dir*r*0.64+V(0,level*half,0)
            let side=V(-dir.z,0,dir.x)*r
            let light=Float(0.88+0.38*level-0.17*dir.x)
            near.add(tip,side*0.66,(dir*0.27+V(0,1,0))*half*0.56,tint*light)
        }
    }

    func vegetation(){
        let leaves=SCNMaterial()
        leaves.lightingModel = .constant;leaves.isDoubleSided=true
        let image=spray()
        sunlight.setSpray(image)
        leaves.diffuse.contents=image; leaves.diffuse.mipFilter = .linear
        leaves.diffuse.maxAnisotropy=2
        leaves.blendMode = .replace
        sunlight.bind(leaves)
        leaves.shaderModifiers=[.surface:"""
        #pragma arguments
        texture2d<float> sunNear;
        texture2d<float> sunFar;
        #pragma body
        // A projected spray can be narrow because of its angle or
        // because it follows a tall bough. Measure both before discarding
        // any lanes. The ratio is area divided by squared axis lengths.
        float2 dx=dfdx(_surface.diffuseTexcoord),dy=dfdy(_surface.diffuseTexcoord);
        float area=abs(dx.x*dy.y-dx.y*dy.x);
        float axes=dot(dx,dx)+dot(dy,dy);
        // Cut the silhouette before SceneKit attenuates fog by opacity.
        // Partial texture coverage must not darken fully obscured trees.
        if (_surface.diffuse.a < 0.43) { discard_fragment(); }
        // Seen along its plane, a cluster of leaves can turn into a
        // narrow streak. Reveal the crossing sprays in small, stable
        // patches anchored to this branch. Leave distant coverage alone.
        float range2=dot(_surface.position,_surface.position);
        if (range2<400.0) {
            if (area<0.39*axes) {
                float2 st=_surface.diffuseTexcoord*36.0;
                float2 f=fract(st);
                f=f*f*(3.0-2.0*f);
                float2 cell=floor(st);
                float4 hash=fract((cell.x+float4(0,1,0,1))*0.1031+(cell.y+float4(0,0,1,1))*0.3717);
                hash=fract(hash*(hash+33.33)*17.83);
                float value=mix(mix(hash.x,hash.y,f.x),mix(hash.z,hash.w,f.x),f.y);
                float keep=smoothstep(0.218,0.39,area/max(axes,1e-14));
                if (value>mix(keep,1.0,smoothstep(100.0,400.0,range2))) discard_fragment();
            }
        }
        _surface.diffuse.a = 1.0;
        // Translucent foliage retains skylight inside the crown.
        float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1.0)).xyz;
        float2 camera=scn_frame.inverseViewTransform[3].xz;
        float2 coord=p.xz+float2(1.38,-0.77)*p.y;
        float2 delta=abs(coord-camera);
        float dist=max(delta.x,delta.y);
        constexpr sampler leafSample(coord::normalized,filter::nearest,address::repeat);
        float shade=0.0;
        \(Daylight.dapple)
        if (dist<46.0) {
            float2 uv=coord/128.0+0.5;
            shade=\(Daylight.leafShade("sunNear.sample(leafSample,uv).r-p.y","0.12,0.65"));
        }
        if (dist>36.0 && dist<189.0) {
            float2 uv=coord/512.0+0.5;
            float outer=\(Daylight.leafShade("sunFar.sample(leafSample,uv).r-p.y","0.36,1.1"));
            shade=mix(shade,outer,smoothstep(36.0,46.0,dist))*(1.0-smoothstep(165.0,189.0,dist));
        }
        half through=half(saturate(dot(p-scn_frame.inverseViewTransform[3].xyz,float3(-0.7380,0.5348,0.4118))*rsqrt(range2)));
        through*=through;through*=through*half(\(Daylight.leafGlow)*(1.0-shade));
        _surface.diffuse.rgb*=mix(\(Daylight.sun(1.28,1.21,1.05)),\(Daylight.sky(0.52,0.64,0.76)),shade)
            +float3(through*half3(1.5,1.05,0.28));
        """,.fragment:"""
        #pragma opaque
        #pragma body
        _output.color.a = 1.0;
        """]
        // Only nearby trees move. Wind on every tree in view slowed fights.
        var swaying:SCNMaterial?
        if let sway=Life.sway {
            swaying=(leaves.copy() as! SCNMaterial)
            sunlight.bind(swaying!)
            swaying!.shaderModifiers![.geometry]=sway
        }
        undergrowth(leaves)
        let copse=Set(woodland)
        precondition(survey.crowns.count==survey.trees.count)
        let all=canopySamples+woodland
        var shapes=[SIMD4<Double>:[Int]]()
        for (tree,profile) in zip(all.dropFirst(town.trees.count),survey.crowns) where !profile.isEmpty {
            shapes[tree]=profile
        }
        var mature=0
        var clumps=0
        let patches=Dictionary(grouping:all){PKey(floor(P($0.x,$0.y)/54))}
        let strips=Dictionary(grouping:verges){PKey(floor($0.p/54))}
        let scrub=Set(Fringe.scrub)
        let groves=Dictionary(grouping:Fringe.local.groves+Fringe.scrub){PKey(floor(P($0.x,$0.y)/54))}
        for key in Set(patches.keys).union(strips.keys).union(groves.keys) {
            let trees=patches[key] ?? []
            var near=Sprays(), far=Sprays()
            for t in trees {
                let crown=P(t.x,t.y), surveyedHeight=t.z
                if SouthernWorks.contains(crown) || !(SouthEstate.keeps(crown) || SouthEstate.young.contains(crown)) {continue}
                if let bridge=RoadBridge.nearby(crown) {
                    let q=bridge.local(crown)
                    // Returns on the elevated road include parapets and poles.
                    if bridge.origin==RoadBridge.parkRoad.origin && abs(q.x)<5.1+t.w*0.85 {continue}
                    if abs(q.x)<5.2 || (q.y>3 && q.y<13 && abs(q.x)<5.1+t.w*0.84) {continue}
                }
                let p=Rec.root(Banks.local.root(Trunks.root(crown))), ground=survey.height(p)
                let lean=v(crown-p,0)
                if Rail.near(p) {
                    let q=Rail.local(p)
                    if Rail.keepOpen(p) || (q.y < 0 && q.y > -21 && abs(q.x-Rail.stair(q.y))<1.18+1.5*t.w) {continue}
                }
                if inside(p,town.boundary) && !clear(p) {continue}
                if copse.contains(t) {
                    audibleCrowns.append((crown,t.w))
                    coppice(t,&near,&far)
                    clumps+=1
                    continue
                }
                let m=tile(p)
                // Pollarded trees flank the diagonal churchyard path in design-code figure 55.
                let local=p-StMary.centre
                let east=dot(local,StMary.axis), south=dot(local,StMary.south)
                let westRow=(31...41).contains(east+south) && (21...53).contains(south)
                // Geograph 3877459 and 3877470 show the eastern path rows
                // as pollards too. Use the measured bases and the same
                // in-leaf season as the approach from Church Road.
                let eastRow=(6...46).contains(east) && ((south<21 && (31...52).contains(east+south) && south>3) ||
                    (south < -0.5 && (26...43).contains(east*0.78-south)))
                let pollard=surveyedHeight<5 && (westRow || eastRow)
                // The freshly cut skyline in figure 55 is lower than the
                // lidar envelope. Retain the measured variation between trees.
                let cut=eastRow ? 2.90:(east < -11 ? 2.78:(east < -6 ? 2.92:2.39))
                let h=pollard ? cut+(surveyedHeight-3.7)*0.43:surveyedHeight
                let radius=pollard ? min(east < -11 ? 0.91:1.04,t.w*0.85):t.w
                audibleCrowns.append((crown,radius))
                let trunkWidth=pollard ? 0.14:min(0.33,h*0.018)
                // The garden photograph shows a clear stem below the small
                // tree beside the Summersbee Court terrace.
                let gardenTree=distance_squared(p,Summersbee.at(31.7,18.1))<0.04
                // The young Corbetts street trees stand directly in
                // walkable forecourts, including two below six metres.
                let forecourt=Corbetts.stems.contains(crown) || SouthEstate.young.contains(crown)
                let solid=gardenTree || pollard || forecourt || (h>=6 && inside(p,town.boundary))
                let first=m.vert.count
                defer {if solid {registerTrunk(p,trunkWidth,m,first)}}
                var rng=RandomStream(state:UInt64(abs(Int(t.x*12345+t.y*117))))
                let tint=SIMD3<Float>(Float(0.61+rng.next()*0.38),Float(0.67+0.29*rng.next()),Float(0.65+0.4*rng.next()))
                let angle=rng.next()*6.283
                let base=v(p,ground), head=base+lean+V(0,h*0.64,0)
                trunk(m,base,head,trunkWidth,angle,solid)
                if pollard {
                    pollardedTree(m,head,h,radius,tint,angle,&rng,&near,&far)
                    continue
                }
                // Keep the measured tree and its crown above the shopping walk.
                let walk=forecourt || gardenTree || distance_squared(p,P(12.44,-48.89))<0.01
                if !walk,let profile=shapes[t] {
                    matureTree(profile,m,base,lean,h,radius,trunkWidth,tint,&rng,&near,&far)
                    mature+=1
                    continue
                }
                let half=forecourt ? (h-1.89)*0.51:h*(walk ? 0.32:(h<7 ? 0.56:0.43))
                let centre=base+lean+V(0,h-half*0.91,0)
                for j in 0..<3 {
                    let a=angle+Double(j)*Double.pi/3
                    let axis=V(cos(a),0,sin(a))*radius*1.17
                    let up=V(-sin(a)*0.19,1,cos(a)*0.19)*half
                    near.add(centre,axis,up,tint*0.69)
                    far.add(centre,axis,up,tint)
                }
                for j in 0..<10 {
                    let a=angle+Double(j)*2.399
                    let dir=V(cos(a),0,sin(a))
                    let side=V(-dir.z,0,dir.x)
                    let level=Double(j)*0.128-0.58
                    let reach=radius*(0.53+0.21*rng.next())*sqrt(1-level*level)
                    let tip=centre+dir*reach+V(0,level*half,0)
                    let rise=max(h*0.15,tip.y-ground-h*0.23)
                    let start=base+lean*min(1,rise/(h*0.64))+V(0,rise,0)
                    if solid {
                        stem(m,a,3,start,tip,trunkWidth*0.45,trunkWidth*0.065)
                    } else {
                        let w=side*trunkWidth*0.52
                        m.tri(start-w,start+w,tip,0x4d402c)
                    }
                    let light=Float(0.76+0.51*level-0.28*dir.x+0.1*dir.z)
                    near.add(tip,side*radius*(0.48+0.22*rng.next()),(dir*0.46+V(0,1,0))*half*0.48,tint*light)
                }
            }
            for hedge in strips[key] ?? [] {
                roadside(hedge,&near,&far)
            }
            for tree in groves[key] ?? [] where SouthEstate.keeps(P(tree.x,tree.y)) {
                let p=P(tree.x,tree.y)
                if scrub.contains(tree) {
                    audibleCrowns.append((p,tree.w))
                    // Only use trunk collision for substantial stems in play.
                    // Low brush and the scenery across the limit stay permeable.
                    if tree.z>5 && inside(p,town.boundary) && clear(p) {
                        coppice(tree,&near,&far)
                        continue
                    }
                }
                grove(tree,&near,&far)
            }
            if near.vertices.isEmpty {continue}
            let origin=v(P(key)*54+27,0)
            let g=near.mesh(leaves,at:origin,sunlight:sunlight)
            var levels=[SCNLevelOfDetail(geometry:far.mesh(leaves,at:origin),worldSpaceDistance:97)]
            if let swaying {
                // The patches are 54 m wide, so one whose middle is 75 m away
                // has nothing inside the distance where the wind fades out.
                let still=g.copy() as! SCNGeometry
                still.materials=[leaves];g.materials=[swaying]
                levels.insert(SCNLevelOfDetail(geometry:still,worldSpaceDistance:75),at:0)
            }
            g.levelsOfDetail=levels
            let node=SCNNode(geometry:g)
            node.position=sc(origin)
            node.castsShadow=false
            scene.rootNode.addChildNode(node)
            triangles+=near.vertices.count/3
        }
        print("Rendered \(mature) directionally fitted crowns")
        print("Placed \(clumps) of \(woodland.count) woodland clusters")
    }
}

extension World {
    // Shared local obstacle index. Duplicate trunks into neighbouring cells
    // only where the player's radius can reach across the cell boundary.
    func registerTrunk(_ p:P,_ radius:Double,_ mesh:Batch,_ first:Int) {
        let shell=TreeShell(p,mesh,first)
        // The ray walker samples at most 50 cm apart, so a short clip
        // through a cell corner must also be found in the adjacent cell.
        let a=PKey(floor((P(shell.lo.x,shell.lo.z)-0.5)/20))
        let b=PKey(floor((P(shell.hi.x,shell.hi.z)+0.5)/20))
        for x in a.x...b.x {for y in a.y...b.y {
            treeShells[PKey(x,y),default:[]].append(shell)
        }}
        let reach=radius+0.32
        let lo=PKey(floor((p-reach)/20)), hi=PKey(floor((p+reach)/20))
        for x in lo.x...hi.x {for y in lo.y...hi.y {
            trunks[PKey(x,y),default:[]].append((p,reach))
        }}
    }

    private func undergrowth(_ material:SCNMaterial) {
        var rng=RandomStream(state:1947)
        var cover=[PKey:Sprays]()
        let paths=town.roads.flatMap { road in
            zip(road.points,road.points.dropFirst()).compactMap { a,b -> (P,P,Double)? in
                guard min(a.x,b.x)<(-300) && max(a.y,b.y)>0 && distance(a,b)>0.1 else {return nil}
                return (a,b,road.width/2)
            }
        }
        func strip(_ line:[P],_ bank:Bool) {
            for (a,b) in zip(line,line.dropFirst()) where distance(a,b)>0.1 {
                if bank && Banks.local.run(a,b) != nil {continue}
                let u=normalize(b-a), n=P(-u.y,u.x)
                for d in stride(from:0.0,to:distance(a,b),by:0.49) {
                    let p=a+u*d
                    guard p.x < -320 && p.x > -1190 && p.y>0 && p.y<630 else {continue}
                    if bank && !inside(p,town.boundary) {continue}
                    for s in [-1.0,1.0] {
                        let density=0.62+0.22*sin(d*0.68+a.x)+0.13*cos(p.y*0.78)
                        let shift=(bank ? 1.83:1.75)+rng.next()*1.25
                        let q=p+n*shift*s+u*(rng.next()-0.5)*0.45
                        if Rail.near(q) && Rail.keepOpen(q) {continue}
                        if bank && paths.contains(where:{ a,b,w in
                            let v=b-a, t=min(1,max(0,dot(q-a,v)/dot(v,v)))
                            return distance_squared(q,a+t*v)<(w+0.34)*(w+0.34)
                        }) {continue}
                        let h=(0.44+rng.next()*1.5)*density
                        let r=0.43+h*0.34
                        let tint=SIMD3<Float>(0.50+Float(rng.next())*0.32,0.64+Float(rng.next())*0.33,0.58)
                        // Leave the map and its approach clear. Consume the
                        // plant's random draws first to keep the rest of the
                        // trail unchanged. Stream banks have separate reeds.
                        if !bank && BrookBoard.sites.contains(where:{ board in
                            let delta=q-board.p, depth=dot(delta,board.n)
                            return abs(dot(delta,board.u))<0.92+r && depth > -r && depth<2.8+r
                        }) {continue}
                        let centre=survey.point(q,h*0.37)
                        let key=PKey(floor(q/42))
                        for axis in [u,n] {
                            cover[key,default:Sprays()].add(centre,v(axis*r,0),v(n*s*0.16,h*0.61),tint)
                        }
                        if bank && rng.next()<0.52 {
                            let m=tile(q)
                            for _ in 0..<10 {
                                let foot=q-n*s*0.28+P(rng.next()-0.5,rng.next()-0.5)*0.5
                                let base=survey.point(foot,-0.05)
                                let tip=base+V(0.35*rng.next()-0.18,h*(0.75+rng.next()),0.35*rng.next()-0.18)
                                m.tri(base-v(u,0)*0.025,base+v(u,0)*0.025,tip,0x69783d)
                            }
                        }
                    }
                }
            }
        }
        // Broken cover on the steep railway cutting and low, arching
        // branches over the channel, based on the reserve-side photograph.
        // Individual compound shoots break up the clipped outline of the
        // hedge cards near the stair. Keep this detail within the cutting.
        var growth=RandomStream(state:9185)
        func shoot(_ m:Batch,_ start:V,_ end:V,_ size:Double) {
            let axis=normalize(end-start)
            let across=normalize(cross(axis,abs(axis.x)>0.88 ? V(0,0,1):V(1,0,0)))
            let lateral=cross(axis,across)
            let w=across*0.004
            m.tri(start-w,start+w,end,0x645129)
            let palette=[0x697843,0x526132,0x85924f,0x687537,0x4c6036]
            for j in 0..<9 {
                let t=Double(j)*0.084+0.27, angle=Double(j)*2.86+growth.next()*0.55
                let side=across*cos(angle)+lateral*sin(angle)
                let stem=start+(end-start)*t
                let span=size*(0.71+growth.next()*0.49)
                let tip=stem+(side+axis*0.56)*span-V(0,span*0.41,0)
                let mid=(stem+tip)*0.5+V(0,span*0.24,0)
                let wing=normalize(cross(side,axis))*span*0.31
                m.quad(stem,mid-wing,tip,mid+wing,palette[Int(growth.next()*5)])
            }
        }
        var brook=RandomStream(state:81953)
        func sprayAt(_ p:P,_ centre:V,_ size:Double,_ h:Double) {
            let a=brook.next()*6.28, axis=P(cos(a),sin(a))
            let tint=SIMD3<Float>(0.53,0.64,0.56)*Float(0.71+0.52*brook.next())
            for d in [axis,P(-axis.y,axis.x)] {
                cover[PKey(floor(p/42)),default:Sprays()].add(centre,v(d*size,0),v(axis*size*0.19,h),tint)
            }
        }
        for _ in 0..<2900 {
            let z = -4.58-brook.next()*18, x = -6+brook.next()*28
            let p=Rail.point(x,z), gap=abs(x-Rail.stair(z)), bank=abs(x-Rail.centre(z))
            if gap<1.17 || bank<2.77 || survey.height(p)+survey.datum<62.65 {continue}
            let h=(0.21+brook.next()*0.57)*(0.81+0.3*cos(x*1.6+z*0.43))
            sprayAt(p,survey.point(p,h*0.28),min(gap-0.98,0.32+h*0.48),h*0.61)
            if gap<4.2 && gap>1.46 {
                for _ in 0..<3 {
                    let a=growth.next()*6.28, axis=P(cos(a),sin(a))
                    let start=survey.point(p,h*0.34)
                    let end=survey.point(p+axis*0.31,h*(1.04+growth.next()*0.61))
                    shoot(tile(p),start,end,0.095)
                }
            }
        }
        let root=Rail.point(15.74,-13.6)
        let bark=tile(root), limbs=Batch()
        func limb(_ a:V,_ b:V,_ width:Double,_ depth:Int) {
            let d=normalize(b-a), side=normalize(cross(d,abs(d.y)>0.98 ? V(1,0,0):V(0,1,0))), up=cross(d,side)
            func ring(_ j:Int)->V {
                let t=Double(j)*Double.pi*0.4
                return (side*cos(t)+up*sin(t))*width
            }
            for j in 0..<5 {
                let p=ring(j), q=ring(j+1)
                limbs.quad(a+p,a+q,b+q*0.66,b+p*0.66,0x44392f)
            }
            if depth<3 {
                let size=0.24+brook.next()*0.33, h=0.18+brook.next()*0.23
                if depth==2 {sprayAt(root,b,size*0.74,h*0.48)}
                else {
                    for _ in 0..<4 {
                        let angle=growth.next()*6.283
                        let direction=d+side*cos(angle)+up*sin(angle)
                        shoot(bark,b,b+direction*size*0.67,0.12)
                    }
                }
            }
            if depth==0 {return}
            for sign in [-1.0,1.0] {
                let direction=d+side*sign*(0.23+brook.next()*0.48)+up*(brook.next()-0.45)
                var tip=b+direction*distance(a,b)*0.68
                tip.y=max(tip.y,66.78-survey.datum)
                limb(b,tip,width*0.65,depth-1)
            }
        }
        let fork=v(root,66.87-survey.datum)
        limb(survey.point(root,-0.23),fork,0.24,0)
        for i in 0..<6 {
            let p=Rail.point(13.87+brook.next(),-16.5+Double(i)*1.12)
            limb(fork,v(p,67.42+brook.next()*1.34-survey.datum),0.109,5)
        }
        registerTrunk(root,0.24,limbs,0)
        bark.vert.append(contentsOf:limbs.vert)
        // Fallen leaves on the gravel approach, concentrated at the edges.
        for j in 0..<640 {
            let z = -13.6-brook.next()*7.8
            let x=Rail.stair(z)+(j%2==0 ? 1.0:-1.0)*sqrt(brook.next())*1.18
            let p=Rail.point(x,z), a=brook.next()*6.28, d=P(cos(a),sin(a))
            let side=P(-d.y,d.x)*0.021, axis=d*(0.02+0.052*brook.next())
            let c=survey.point(p,0.057+0.009*brook.next())
            bark.quad(c-v(axis,0),c-v(side,0),c+v(axis,0.015),c+v(side,0.008),[0x967243,0x675342,0xaca17b,0x544731][j%4])
        }
        var hedge=RandomStream(state:4197)
        // Dense planting along the Park Street entrance in the council's
        // site appraisal. Keep the path and the iron gates clear.
        for side in [-1.0,1.0] {
            for j in 0..<46 {
                let d=0.68+Double(j)*0.39
                let p=Elms.gate(side*(4.1+hedge.next()*0.16),-d)
                let h=0.85+0.35*hedge.next()+0.41*sin(d*0.68)+min(0.85,d*0.06)
                let key=PKey(floor(p/42))
                for u in [Elms.u,Elms.n] {
                    cover[key,default:Sprays()].add(survey.point(p,h*0.37),v(u*0.78,0),v(u*0.12,h*0.73),SIMD3<Float>(0.53,0.68,0.56))
                }
            }
        }
        // Clipped planting and the low beds visible in the garden photographs.
        var pearce=RandomStream(state:488787571)
        for (a,b,h) in Pearce.beds {
            let axis=normalize(b-a), side=P(-axis.y,axis.x)
            for x in stride(from:0.0,to:distance(a,b),by:0.145) {
                let p=a+axis*x+side*(pearce.next()-0.5)*0.27
                let height=h*(0.94+0.12*pearce.next())
                let top=survey.point(p,height*0.86)
                cover[PKey(floor(p/42)),default:Sprays()].add(top,v(axis*0.51,0.04),v(side*0.49,0.08),SIMD3<Float>(0.72,0.8,0.43))
                for u in [axis,side] {
                    let tint=SIMD3<Float>(0.78,0.83,0.42)*Float(0.75+0.25*pearce.next())
                    cover[PKey(floor(p/42)),default:Sprays()].add(survey.point(p,height*0.47),v(u*0.48,0),v(u*0.026,height*0.64),tint)
                }
            }
        }
        // The post-installation review describes hedge planting on two
        // sides. The opening photograph shows a continuous hedge at the rear.
        for (a,b) in [(PlayArea.at(0,26.13),PlayArea.at(51.5,26.13)),
                      (PlayArea.at(-0.31,0),PlayArea.at(-0.31,26.13))] {
            let axis=normalize(b-a), side=P(-axis.y,axis.x)
            for x in stride(from:0.0,to:distance(a,b),by:0.34) {
                let p=a+axis*x+side*(hedge.next()-0.5)*0.27
                let h=2.15+0.16*sin(x*0.86)+0.28*hedge.next()
                let tint=SIMD3<Float>(0.49,0.69,0.49)*Float(0.86+0.22*hedge.next())
                for u in [axis,side] {
                    cover[PKey(floor(p/42)),default:Sprays()].add(survey.point(p,h*0.41),v(u*0.84,0),v(axis*0.06,h*0.64),tint)
                }
            }
        }
        for stream in town.streams {strip(stream,true)}
        for path in town.roads where path.name=="Phoenix Trail" {strip(path.points,false)}
        // Broken borders below windows, inside the setback and away from
        // paired front paths. These low shrubs are visual cover only.
        var gardens=RandomStream(state:81628)
        for id in homes.keys.sorted() {
            let home=homes[id]!, limits=home.limits
            for j in home.runs.indices where home.runs[j]>3.6 {
                let seed=id+j*37
                if seed%5==1 {continue}
                let width=limits[j+1]-limits[j]
                let x=(limits[j]+limits[j+1])/2+home.places(id,j).main
                let size=min(1.46,0.16*width), height=0.36+gardens.next()*0.57
                let free = !Areas.covered(home.point(x,0.95),0)
                for d in stride(from:-size,to:size,by:0.27) {
                    let p=home.point(x+d,0.62+gardens.next()*0.36)
                    let h=height*(0.66+gardens.next()*0.5)
                    let colour=SIMD3<Float>(0.62,0.76,0.49)*Float(0.78+gardens.next()*0.36)
                    for axis in [home.u,home.n] where free {
                        cover[PKey(floor(p/42)),default:Sprays()].add(survey.point(p,h*0.42),v(axis*0.47,0),v(axis*0.09,h*0.66),colour)
                    }
                }
            }
        }
        // Return clusters occupy the surveyed garden, including the spaces
        // between the small decorative borders and the pavement. Each site's
        // radius comes from clearance to paving, tree stems and buildings.
        var plants=RandomStream(state:48201)
        var hedged=Set<Int>()
        for (i,t) in gardenReturns.enumerated() where !t.joins.isEmpty {
            hedged.insert(i)
            hedged.formUnion(t.joins)
        }
        for (i,t) in gardenReturns.enumerated() {
            let p=P(t.x,t.z), base=survey.point(p,0)
            if LeaTerrace.onDrive(p) || TudorShrubs.at(p) || Areas.covered(p,t.radius*0.6) {
                // Keep the random sequence stable for all later gardens.
                for _ in 0..<7 {_=plants.next()}
                continue
            }
            let key=PKey(floor(p/42))
            let h=t.height, r=t.radius, start=plants.next()*Double.pi
            // A pulse reaching the ground is consistent with an open
            // understory. Keep the densest foliage aloft on taller plants.
            let openness=min(1,t.gap/h)*min(1,max(0,h-1))
            let depth=min(r*2.08,h*(1.07-0.61*openness))
            let centre=base+V(0,h-depth*0.54,0)
            let cool=Float(0.5+0.5*sin(p.x*0.52+p.y*0.27))
            let autumn=Float(max(0,sin(p.x*0.81-p.y*0.45)-0.73)*2.8)
            let colour=SIMD3<Float>(0.62-0.31*cool,0.64-0.11*cool,0.62+0.72*cool)
            let tint=(colour+SIMD3<Float>(0.48,-0.27,-0.28)*autumn)*Float(0.74+0.34*plants.next())
            let fork=base+V(cos(start)*r*0.13,(h-depth)*0.66,sin(start)*r*0.13)
            let woody=h-depth>0.08
            if woody {stem(tile(p),start,4,base-V(0,0.11,0),fork,0.022*h,0.014*h)}
            for k in 0..<3 {
                let a=start+Double(k)*Double.pi/3
                let d=V(cos(a),0,sin(a)), u=V(-d.z,0,d.x)
                cover[key,default:Sprays()].add(centre,u*(r*0.89),d*(r*0.12)+V(0,depth*0.45,0),tint*0.60)
            }
            for k in 0..<6 {
                let a=start+Double(k)*Double.pi/3
                let d=V(cos(a),0,sin(a)), u=V(-d.z,0,d.x)
                let level=k==0 ? 0.70:0.31+0.37*plants.next()
                let at=base+d*(r*0.40)+V(0,h-depth*(1-level),0)
                let up=d*(r*0.21)+V(0,depth*0.30,0)
                let light=Float(0.52+0.82*level-0.13*d.x)
                cover[key,default:Sprays()].add(at,u*(r*0.68),up,tint*light)
                if woody && k%2==0 {stem(tile(p),a,3,fork,at,0.012*h,0.004)}
            }
            if hedged.contains(i) {
                for k in 0..<3 {
                    let a=start+Double(k)*Double.pi/3
                    let u=V(cos(a),0,sin(a))
                    let y=h*(0.30+0.046*sin(start+Double(k)*2.1))
                    cover[key,default:Sprays()].add(base+V(0,y,0),u*min(0.61,0.94*r),V(0,h*0.32,0),tint*0.67)
                }
            }
            // Continue a level clipped hedge across adjacent return cells.
            for j in t.joins {
                let other=gardenReturns[j]
                if Areas.covered(P(other.x,other.z),other.radius*0.6) {continue}
                let end=survey.point(P(other.x,other.z),0)
                let mid=(base+end)*0.5, axis=(end-base)*0.81
                let side=normalize(V(axis.z,0,-axis.x))
                let rise=min(h,other.height)
                for k in 0..<4 {
                    let sign=k%2==0 ? 1.0:-1.0
                    let level=k<2 ? 0.32:0.64
                    let at=mid+side*(sign*0.23)+V(0,rise*level,0)
                    let up=side*(sign*0.08)+V(0,rise*0.33,0)
                    cover[key,default:Sprays()].add(at,axis,up,tint*Float(level+0.28))
                }
            }
        }
        // The bank below the warehouse and the low hedge between Units 6 and 7.
        var shrubs=RandomStream(state:22174)
        for b in Office.blocks {
            for j in -52...20 {
                let bank=b.front(15.7+shrubs.next()*1.14,Double(j)*0.3)
                var plants=[(bank,0.62+shrubs.next()*1.13)]
                if b.unit==5 && abs(j)<15 {
                    plants.append((b.front(Double(j)*0.293,0.75),0.65+shrubs.next()*0.32))
                }
                for (p,h) in plants {
                    let tint=SIMD3<Float>(0.62,0.72,0.43)*Float(0.62+shrubs.next()*0.58)
                    for axis in [b.u,b.n] {
                        cover[PKey(floor(p/42)),default:Sprays()].add(survey.point(p,h*0.43),v(axis*0.66,0),v(axis*0.09,h*0.62),tint)
                    }
                }
            }
        }
        // The banks crowd the trail at the bridge portals. Leave the
        // lower landing and the open path clear of the leaf cards.
        var cutting=RandomStream(state:40405024)
        for _ in 0..<2300 {
            let x=(5.65+cutting.next()*16.0)*(cutting.next()>0.5 ? 1:-1)
            let z=(2.32+cutting.next()*4.6)*(cutting.next()>0.5 ? 1:-1)
            let p=RoadBridge.chinnor.at(x,z)
            if x>0 && z<0 && abs(dot(p-Chinnor.turn,Chinnor.lower.side))<1.9 {continue}
            let h=(0.24+cutting.next()*0.87)*(1+0.25*sin(x*1.5+z))
            sprayAt(p,survey.point(p,h*0.36),0.33+h*0.38,h*0.63)
        }
        var bank=RandomStream(state:105280857)
        for _ in 0..<2650 {
            let x=(5.48+bank.next()*17)*(bank.next()>0.5 ? 1:-1)
            let z=(2.54+bank.next()*5.4)*(bank.next()>0.5 ? 1:-1)
            // Keep the south-eastern spur out of the brambles.
            if x>17 && z>0 {continue}
            let p=RoadBridge.parkRoad.at(x,z), h=0.36+bank.next()*1.04
            sprayAt(p,survey.point(p,h*0.38),0.34+h*0.37,h*0.64)
        }
        for (key,var patch) in cover {
            let origin=v(P(key)*42+21,0)
            let g=patch.mesh(material,at:origin,sunlight:sunlight)
            g.levelsOfDetail=[SCNLevelOfDetail(geometry:nil,worldSpaceDistance:116)]
            let node=SCNNode(geometry:g)
            node.position=sc(origin)
            node.castsShadow=false
            scene.rootNode.addChildNode(node)
            triangles+=patch.vertices.count/3
        }
    }
}
