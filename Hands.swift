import SceneKit
import simd

private let graphite=0x20272c, leather=0x343b3c, pad=0x485052, cuff=0x171f25
private let jacket=0x384744, seam=0x59645b, safety=0xdb7836

/// A smoothly tapered, elliptical sweep through section centres. Radii are in
/// metres. Parallel-transport the section frame to avoid pinching at bends.
@discardableResult
private func sweep(_ parent:SCNNode,_ tint:Int,_ knots:[(V,Double,Double)],_ guide:V=V(0,1,0),_ fabric:Bool=false)->SCNNode {
    let count=fabric ? 40:16
    var points=[V](), normals=[V](), indices=[Int32]()
    // Duplicate the last column so the wrap never interpolates backwards.
    // Distance along the sweep keeps stitches the same size across joints.
    var uv=[CGPoint](), along=0.0
    var radial=guide
    for i in knots.indices {
        let t=normalize(knots[min(knots.count-1,i+1)].0-knots[max(0,i-1)].0)
        radial=normalize(radial-t*dot(t,radial))
        let lateral=cross(t,radial)
        let (p,a,b)=knots[i]
        if i>0 {along+=distance(p,knots[i-1].0)}
        for j in 0...count {
            uv.append(CGPoint(x:Double(j)/Double(count),y:along))
            let angle=Double(j)*2*Double.pi/Double(count)
            let v=radial*cos(angle)*a+lateral*sin(angle)*b
            var fold=0.0
            if fabric {
                // Bias folds across the sleeve, with unequal gather on
                // opposite sides. Leave the cuff and its rolled seam flush.
                let gather=min(1,max(0,(p.z-0.085)/0.039))
                let diagonal=p.z*103+2.7*sin(angle+4*p.z)+0.87*sin(3*angle-7*p.z)
                let bunch=0.6+0.4*cos(2*angle-23*p.z)
                fold=gather*(0.0032*cos(diagonal)*bunch+0.0013*sin(6*angle+28*p.z)
                    - 0.003*pow(0.5+0.5*cos(diagonal+2.2),5))
            }
            points.append(p+v+normalize(v)*fold)
            normals.append(normalize(radial*cos(angle)/a+lateral*sin(angle)/b))
            if i>0 && j<count {
                let x=Int32((i-1)*(count+1)+j), y=x+1, d=Int32(count+1)
                indices += [x,y,x+d,y,y+d,x+d]
            }
        }
    }
    if fabric {
        // Use the deformed cloth, including the wrap, for the light response.
        let stride=count+1
        for i in knots.indices {
            for j in 0...count {
                let left=i*stride+(j+count-1)%count, right=i*stride+(j+1)%count
                let low=max(0,i-1)*stride+j, high=min(knots.count-1,i+1)*stride+j
                normals[i*stride+j]=normalize(cross(points[right]-points[left],points[high]-points[low]))
            }
        }
    }
    let last=Int32(points.count-count-1)
    for i in 1..<(count-1) {
        let k=Int32(i)
        indices += [0,k+1,k,last,last+k,last+k+1]
    }
    let g=SCNGeometry(sources:[SCNGeometrySource(vertices:points.map(sc)),SCNGeometrySource(normals:normals.map(sc)),
                               SCNGeometrySource(textureCoordinates:uv)],
                      elements:[SCNGeometryElement(indices:indices,primitiveType:.triangles)])
    let node=part(g,.zero,tint,parent)
    let m=g.firstMaterial!
    m.specular.contents=color(fabric ? 0x171b1b:0x353c3e)
    m.shininess=fabric ? 0.1:0.31
    m.isDoubleSided=true
    if fabric {
        m.shaderModifiers=[.surface:"""
        #pragma body
        float2 clothUV=_surface.diffuseTexcoord;
        float2 st=float2(clothUV.x*0.34,clothUV.y);
        float2 twill=float2(st.x+st.y,st.x-st.y)*540.0;
        float2 atten=1.0-smoothstep(float2(0.15),float2(0.58),fwidth(twill));
        float2 fibres=cos(twill*6.2831853)*atten;
        float across=abs(fract(clothUV.x*2.0+0.32)-0.5)*0.17;
        float aa=clamp(fwidth(across),0.0001,0.003);
        float tape=1.0-smoothstep(0.004-aa,0.004+aa,across);
        float edge=1.0-smoothstep(0.00015,0.00046+aa,abs(across-0.00265));
        float dash=smoothstep(-0.15,0.26,cos(clothUV.y*1570.796));
        float stitch=edge*mix(dash,0.5,smoothstep(0.001,0.003,fwidth(clothUV.y)));
        float soft=cos(st.y*101.0+2.8*sin(clothUV.x*6.2831853+st.y*4.0));
        float3 cloth=_surface.diffuse.rgb*(0.94+0.091*fibres.x+0.066*fibres.y+0.12*soft);
        _surface.diffuse.rgb=cloth*(1.0-0.36*tape)+float3(0.078,0.082,0.063)*stitch;
        """]
    } else if tint==leather || tint==pad {
        m.shaderModifiers=[.surface:"""
        #pragma body
        float2 st=_surface.diffuseTexcoord;
        float panel=cos(6.2831853*(st.x-0.09));
        float edge=abs(panel-0.15);
        float filterWidth=max(0.01,fwidth(panel));
        float inset=smoothstep(-filterWidth,filterWidth,panel-0.15);
        float piping=1.0-smoothstep(0.02,0.07+filterWidth,edge);
        float seamMask=1.0-smoothstep(0.01,0.055+filterWidth,abs(panel-0.34));
        float pitch=st.y/0.004;
        float stitch=smoothstep(-0.45,0.1,cos(6.2831853*pitch));
        float detail=1.0-smoothstep(0.14,0.75,fwidth(pitch));
        float rib=cos(12.56637*pitch)*detail*inset;
        _surface.diffuse.rgb*=0.86+0.38*inset-0.39*piping+0.075*rib;
        _surface.diffuse.rgb+=float3(0.12,0.115,0.10)*seamMask*mix(0.42,stitch,detail);
        _surface.specular.rgb*=1.0-0.42*inset;
        """]
    }
    return node
}

private func digit(_ root:SCNNode,_ path:[V],_ radius:Double,_ tint:Int=leather) {
    var sections=[(V,Double,Double)]()
    for (i,p) in path.enumerated() {
        let width=radius*(1-0.18*Double(i)/Double(path.count))
        sections.append((p,width,width*0.94))
    }
    let tip=path.last!, dir=normalize(tip-path[path.count-2])
    sections.append((tip+dir*radius*0.54,radius*0.64,radius*0.63))
    sections.append((tip+dir*radius*0.84,radius*0.23,radius*0.21))
    sweep(root,tint,sections,V(0,0,1))
}

/// Three fixed lengths from the base of the thumb to the contact pad.
/// The distal joint sets pad orientation. Solve the other two about the
/// outward-facing knuckle so the glove wraps over the release switch.
final class SupportThumb {
    static let seat=V(0,-0.129,-0.111)
    static let tilt=simd_quatd(angle:0.17,axis:V(1,0,0))
    static let travel=0.004
    static let radius=0.012
    static let face=V(-0.045,0.003,-0.017)
    static func button(_ press:Double)->V {
        seat+tilt.act(face+V(travel*press,0,0))
    }
    private let origin=V(-0.082,-0.035,0.045)
    let lengths=[0.043,0.037,0.026]
    let links=[SCNNode(),SCNNode(),SCNNode()]
    init(_ root:SCNNode) {
        for (i,node) in links.enumerated() {
            root.addChildNode(node)
            let l=lengths[i], r=[0.019,0.015,Self.radius][i]
            sweep(node,leather,[
                (V(-0.009,0,0),r*0.49,r*0.52),
                (V(0,0,0),r*1.04,r),
                (V(l*0.48,0,0),r,r*1.04),
                (V(l*0.79,0,0),r*0.92,r*0.96),
                (V(l,0,0),i==2 ? r:r*0.91,r*0.93),
                (V(l+0.006,0,0),r*0.77,r*0.72),
                (V(l+0.010,0,0),r*0.32,r*0.33)],V(0,1,0))
            // Raised dorsal reinforcement with a break at each joint.
            sweep(node,pad,[
                (V(l*0.10,-r*0.85,0),0.002,r*0.43),
                (V(l*0.32,-r*0.95,0),0.003,r*0.63),
                (V(l*0.73,-r*0.92,0),0.0026,r*0.58),
                (V(l*0.90,-r*0.82,0),0.001,r*0.36)])
            rigidGroup(node)
        }
    }

    func apply(_ open:Double,_ cell:Double,_ press:Double) {
        let grip=1-open-cell
        let pinch=Self.face+V(Self.travel*press-Self.radius,0,0)
        let end=V(-0.054,0.006,-0.038)*grip+V(-0.093,0.013,-0.040)*open+pinch*cell
        let distal=normalize(V(0.18,-0.10,-1)*grip+V(0.07,0.24,-1)*open+V(0,-0.29,-1)*cell)
        let joint=end-distal*lengths[2]
        let axis=normalize(joint-origin), d=distance(joint,origin)
        let pole=V(-0.52,0.87,0.36)
        let outward=normalize(pole-axis*dot(axis,pole))
        let a=lengths[0], b=lengths[1]
        let along=(d*d+a*a-b*b)/(2*d)
        let knuckle=origin+axis*along+outward*sqrt(max(0,a*a-along*along))
        let points=[origin,knuckle,joint,end]
        for (i,link) in links.enumerated() {
            let x=normalize(points[i+1]-points[i])
            let z=normalize(cross(x,V(1,0,0)))
            let basis=simd_double3x3(columns:(x,cross(z,x),z))
            link.position=sc(points[i])
            link.simdOrientation=simd_quatf(vector:SIMD4<Float>(simd_quatd(basis).vector))
        }
    }

    func point(_ i:Int,_ t:Double,in space:SCNNode)->V {
        let q=links[i].convertPosition(sc(V(lengths[i]*t,0,0)),to:space)
        return V(q.x,q.y,q.z)
    }
}

/// Articulate each gloved finger about its knuckles. The short overlapping
/// ends close the seam at a bent joint without scaling any finger segment.
private final class GripRig {
    private var fingers=[[SCNNode]]()
    let thumb:SupportThumb
    private var pressure = -1.0
    var fingersForInspection:[SCNNode] {fingers.map{$0[0]}}
    private(set) var progress = -1.0
    static let wrist=V(-0.096,-0.053,0.054)

    init(_ root:SCNNode) {
        thumb=SupportThumb(root)
        for j in 0..<4 {
            let i=Double(j), z=i*0.023-0.035
            var joints=[SCNNode]()
            var anchor=V(-0.016,-0.057,z)
            let lengths=[0.027,0.026,0.027-0.001*i,0.025-0.001*i]
            for (k,d) in lengths.enumerated() {
                let r=(0.012-0.00055*i)*(1-Double(k)*0.042)
                let piece=sweep(joints.last ?? root,leather,[
                    (V(-r*0.81,0,0),r*0.52,r*0.5),
                    (V(-r*0.32,0,0),r*0.96,r*0.94),
                    (V(0.003,0,0),r,r*0.97),
                    (V(d*0.68,0,0),r*0.96,r*0.92),
                    (V(d,0,0),r*0.91,r*0.89),
                    (V(d+r*0.67,0,0),r*0.56,r*0.52),
                    (V(d+r*0.86,0,0),r*0.17,r*0.16)],V(0,0,1))
                piece.position=sc(anchor)
                anchor=V(d,0,0)
                joints.append(piece)
            }
            fingers.append(joints)
        }
    }

    func apply(_ reach:Double,_ press:Double) {
        func ease(_ a:Double,_ b:Double)->Double {
            let t=min(1,max(0,(reach-a)/(b-a)))
            return t*t*(3-2*t)
        }
        let phase=ease(0.002,0.29)+ease(0.79,0.999)
        let open=1-abs(phase-1), cell=max(0,phase-1)
        guard phase != progress || pressure != press else {return}
        thumb.apply(open,cell,press)
        pressure=press
        guard phase != progress else {return}
        progress=phase
        let angles=[0.02-0.08*cell,0.43-0.22*cell,1.10+0.07*cell,1.68+0.12*cell]
        for (j,joints) in fingers.enumerated() {
            let i=Double(j)
            let curl=pow(open,1+i*0.12)
            var last=0.0
            for (k,node) in joints.enumerated() {
                let direction=angles[k]*(1-curl)+(-0.19+0.18*Double(k))*curl
                let spread=k==0 ? (1.5-i)*0.064*open:0
                node.eulerAngles=sc(V(0,spread,direction-last))
                last=direction
            }
        }
    }

    func fingertip(_ index:Int,_ weapon:SCNNode)->V {
        let q=fingers[index].last!.convertPosition(sc(V(0.025-Double(index)*0.001,0,0)),to:weapon)
        return V(q.x,q.y,q.z)
    }
}

private func glove(_ support:Bool)->SCNNode {
    let root=SCNNode()
    if support {
        sweep(root,leather,[
            (V(-0.102,-0.054,0.060),0.032,0.035),
            (V(-0.080,-0.047,0.040),0.035,0.043),
            (V(-0.058,-0.046,0.019),0.034,0.052),
            (V(-0.036,-0.052,0.006),0.025,0.053),
            (V(-0.013,-0.057,0),0.016,0.046)])
        for j in 0..<4 {
            let z=Double(j)*0.023-0.035
            box(V(0.018,0.006,0.016),V(-0.029,-0.074,z),graphite,root)
        }
        for j in 0..<3 {
            box(V(0.008,0.008,0.026),V(-0.085-0.005*Double(j),-0.022-0.009*Double(j),0.051),graphite,root).eulerAngles.y=0.52
        }
    } else {
        sweep(root,leather,[(V(0.105,-0.101,0.095),0.034,0.035),
                            (V(0.076,-0.095,0.08),0.045,0.038),
                            (V(0.051,-0.096,0.065),0.052,0.032),
                            (V(0.032,-0.096,0.049),0.047,0.018)])
        for i in 0..<3 {
            let y = -0.084-Double(i)*0.023
            digit(root,[V(0.044,y,0.042),V(0.033,y,0.009),V(0.011,y,-0.001),V(-0.019,y,0.002),V(-0.032,y,0.023)],0.012)
        }
        digit(root,[V(0.068,-0.075,0.088),V(0.024,-0.069,0.106),V(-0.021,-0.066,0.090),V(-0.034,-0.06,0.065)],0.017)
    }
    rigidGroup(root)
    return root
}

private func sleeve()->SCNNode {
    let root=SCNNode()
    func ring(_ tint:Int,_ stations:[(Double,Double)],_ cloth:Bool=false) {
        var profile=[(V,Double,Double)]()
        for (a,b) in zip(stations,stations.dropFirst()) {
            let steps=cloth ? Int(ceil((b.0-a.0)/0.004)):1
            for i in 0..<steps {
                let t=Double(i)/Double(steps), r=a.1+(b.1-a.1)*t
                profile.append((V(0,0,a.0+(b.0-a.0)*t),r*0.9,r))
            }
        }
        let end=stations.last!
        profile.append((V(0,0,end.0),end.1*0.90,end.1))
        sweep(root,tint,profile,V(0,1,0),cloth)
    }
    ring(jacket,[(0.034,0.039),(0.061,0.045),(0.085,0.049),(0.097,0.046),
                 (0.111,0.055),(0.126,0.05),(0.149,0.058),(0.165,0.053),
                 (0.213,0.062),(0.246,0.059),(0.266,0.066),(0.313,0.062),(0.38,0.07)],true)
    ring(cuff,[(-0.021,0.034),(0,0.044),(0.042,0.046),(0.056,0.043)])
    ring(pad,[(0.007,0.045),(0.014,0.048),(0.035,0.048),(0.043,0.046)])
    ring(safety,[(0.011,0.048),(0.015,0.0485)])
    ring(seam,[(0.079,0.048),(0.083,0.05),(0.086,0.048)])
    box(V(0.048,0.011,0.033),V(0,0.043,0.024),cuff,root)
    for i in 0..<3 {
        box(V(0.004,0.002,0.017),V(-0.012+Double(i)*0.01,0.049,0.025),i==0 ? safety:pad,root)
    }
    rigidGroup(root)
    return root
}

/// The pad follows the front face of the hinged lever. Solve the two
/// proximal joints in the horizontal plane, keeping the last joint across
/// the lever. Uncurl only once the fingertip has cleared the guard.
final class TriggerFinger {
    let lever=SCNNode()
    private let links=[SCNNode(),SCNNode(),SCNNode()]
    private let lengths=[0.041,0.034,0.020]
    private let base=V(0.047,-0.0625,0.038)
    private let pivot=V(0,-0.0488,-0.0165)
    init(_ glove:SCNNode) {
        lever.position=sc(pivot)
        for (i,node) in links.enumerated() {
            glove.addChildNode(node)
            let l=lengths[i], r=0.0105-Double(i)*0.00075
            sweep(node,leather,[
                (V(-0.006,0,0),r*0.52,r*0.58),
                (V(0,0,0),r,r),
                (V(l*0.38,0,0),r*1.03,r),
                (V(l*0.82,0,0),r*0.95,r),
                (V(l,0,0),r*0.92,r*0.94),
                (V(l+0.005,0,0),r*0.74,r*0.72),
                (V(l+0.008,0,0),r*0.28,r*0.27)],V(0,0,1))
        }
        apply(0,0)
    }
    func apply(_ press:Double,_ release:Double) {
        let angle=0.22+0.38*press
        lever.eulerAngles.x = -angle
        let z=pivot.z+(pivot.y-base.y)*tan(angle)-(0.0045+0.009)/cos(angle)
        let dx=base.x-0.014, dz=base.z-z
        let a=lengths[0], b=lengths[1]
        let bend=acos(min(1,max(-1,(dx*dx+dz*dz-a*a-b*b)/(2*a*b))))
        let proximal=atan2(dx,dz)-atan2(b*sin(bend),a+b*cos(bend))
        func blend(_ from:Double,_ to:Double,_ start:Double,_ end:Double)->Double {
            let t=min(1,max(0,(release-start)/(end-start)))
            return from+(to-from)*t*t*(3-2*t)
        }
        let angles=[blend(proximal,-0.34,0,0.48)+blend(0,0.20,0.66,1),
                    blend(proximal+bend,0.03,0.31,0.9),
                    blend(.pi/2,0.18,0.39,1)]
        var p=base
        for (i,node) in links.enumerated() {
            node.position=sc(p)
            node.eulerAngles.y = .pi/2+angles[i]
            p-=V(sin(angles[i]),0,cos(angles[i]))*lengths[i]
        }
    }

    func point(_ link:Int,_ fraction:Double,in weapon:SCNNode)->V {
        let q=links[link].convertPosition(sc(V(lengths[link]*fraction,0,0)),to:weapon)
        return V(q.x,q.y,q.z)
    }
}

final class Hands {
    let index:TriggerFinger
    let support=glove(true), firing=glove(false), left=sleeve(), right=sleeve()
    private let rig:GripRig
    var thumb:SupportThumb {rig.thumb}
    var fingerPose:Double {rig.progress}
    func fingertip(_ index:Int,_ weapon:SCNNode)->V {rig.fingertip(index,weapon)}
    let grip=V(0,-0.008,-0.248)
    init(_ weapon:SCNNode) {
        index=TriggerFinger(firing)
        rig=GripRig(support)
        for node in [support,firing,left,right] {weapon.addChildNode(node)}
    }
    func pose(_ weapon:SCNNode,_ reach:Double,_ pull:Double,_ press:Double) {
        // Keep the glove on the cell during its release and return stroke.
        let cell=SupportThumb.seat+V(0,-0.066*pull,-0.011*pull)
        let swing=4*reach*(1-reach)
        rig.apply(reach,press)
        // Lower first, then bring the fingertips across underneath the
        // heel of the cell before closing the grip.
        let lateral=0.062*swing*swing
        let palm=grip+(cell-grip)*reach+V(-lateral,-0.115*swing,0)
        support.position=sc(palm)
        support.eulerAngles=sc(V(0.17*reach,-0.15*swing,-0.16*swing))
        func arm(_ node:SCNNode,_ wrist:V,_ elbow:V) {
            let q=weapon.convertPosition(sc(elbow),from:weapon.parent)
            let toward=V(q.x,q.y,q.z)-wrist
            node.position=sc(wrist)
            node.simdOrientation=simd_quatf(from:SIMD3<Float>(0,0,1),to:normalize(SIMD3<Float>(toward)))
        }
        let wrist=support.convertPosition(sc(GripRig.wrist),to:weapon)
        arm(left,V(wrist.x,wrist.y,wrist.z),V(-0.24,-0.36,-0.24))
        arm(right,V(0.098,-0.104,0.088),V(0.36,-0.305,-0.13))
    }
}

extension Hands {
    /// Compare the finger in a fixed side view. SceneKit can return a
    /// valid image with a solid magenta mesh when a shader fails to build.
    func checkTriggerProfile(_ image:NSBitmapImageRep,_ ready:NSBitmapImageRep,_ phase:String) {
        precondition(image.pixelsWide==1024 && image.pixelsHigh==576 && image.bitsPerSample==8)
        precondition(!image.isPlanar && image.samplesPerPixel==ready.samplesPerPixel)
        var changed=0, fallback=0
        for y in 265..<325 {
            let p=image.bitmapData!+y*image.bytesPerRow, q=ready.bitmapData!+y*ready.bytesPerRow
            for x in 350..<685 {
                let i=x*image.samplesPerPixel
                if p[i]>240 && p[i+1]<15 && p[i+2]>240 {fallback+=1}
                if abs(Int(p[i+1])-Int(q[i+1]))>6 {changed+=1}
            }
        }
        print("Trigger \(phase) changed \(changed) pixels, \(fallback) fallback pixels")
        precondition(fallback==0)
        if phase=="pull" {precondition(changed>300)}
        if phase=="return" {precondition(changed<150)}
        if phase=="index" {precondition(changed>2500)}
    }

    /// Compare matched Metal frames. Joint transforms alone cannot catch a
    /// mesh rejected by the material pipeline.
    func checkFingerVisibility(_ image:NSImage, capture:()->NSImage) {
        let moving=rig.fingersForInspection
        for node in moving {node.isHidden=true}
        let control=capture()
        for node in moving {node.isHidden=false}
        let a=NSBitmapImageRep(data:image.tiffRepresentation!)!
        let b=NSBitmapImageRep(data:control.tiffRepresentation!)!
        precondition(a.bitsPerSample==8 && a.samplesPerPixel==b.samplesPerPixel && !a.isPlanar && !b.isPlanar)
        let pixels=a.bitmapData!, reference=b.bitmapData!
        var changed=0
        for y in 0..<a.pixelsHigh {
            let p=pixels+y*a.bytesPerRow, q=reference+y*b.bytesPerRow
            for x in 0..<a.pixelsWide {
                let i=x*a.samplesPerPixel
                if abs(Int(p[i+1])-Int(q[i+1]))>10 {changed+=1}
            }
        }
        print("Visible support fingers cover \(changed) changed pixels")
        precondition(changed>600)
    }
}
