import SceneKit
import simd

/// A hit stores the outgoing drone's pose, independently of target selection.
/// Rendering samples analytic arcs so the pieces stay in sync during a slow
/// frame, a pause, or a replay with a different display refresh rate.
struct Breakup {
    struct Arc {
        let start:Double, origin:V, velocity:V
        func position(_ age:Double)->V {
            let t=age-start
            return origin+velocity*t-V(0,4.905*t*t,0)
        }
    }
    // A render-only cache shared by snapshots of the same impact. Polling a
    // pose can extend the path, but never changes an earlier position.
    final class Piece {
        private(set) var arcs:[Arc]
        private(set) var sweptTo=0.0
        let spin:V
        let radius:Double
        init(_ p:V,_ velocity:V,_ spin:V,_ radius:Double) {
            self.spin=spin
            self.radius=radius
            let first=Arc(start:0,origin:p,velocity:velocity)
            arcs=[first]
        }
        private func sweep(through age:Double) {
            guard radius>0 && age>sweptTo && sweptTo<Breakup.lifetime else {return}
            // Sweep short chords against the same street geometry as shots.
            // Offset the lower support point for the landing. A rebound
            // sheds both normal and tangential speed.
            var time=sweptTo, arc=arcs.last!
            let foot=V(0,radius,0)
            // Keep the original chord boundaries even if the display
            // samples an intermediate pose or skips several chords.
            while time<min(age,Breakup.lifetime) {
                let end=min(Breakup.lifetime,time+0.09)
                let a=arc.position(time)-foot, b=arc.position(end)-foot
                guard let hit=world.contact(a,b) else {time=end;continue}
                let f=distance(a,hit.point)/max(1e-8,distance(a,b))
                time+=(end-time)*min(1,f)
                let incoming=arc.velocity-V(0,9.81*(time-arc.start),0)
                let n=hit.normal, along=dot(incoming,n)
                let out=(incoming-along*n)*0.63-0.31*along*n
                let landing=hit.point+foot+n*0.004
                if arcs.count>=3 || length(out)<0.48 {
                    arcs.append(Arc(start:time,origin:landing,velocity:.zero))
                    time=Breakup.lifetime
                    break
                }
                arc=Arc(start:time,origin:landing,velocity:out)
                arcs.append(arc)
            }
            sweptTo=time
        }
        func pose(_ age:Double)->(V,Double) {
            sweep(through:age)
            let i=arcs.lastIndex{$0.start<=age} ?? 0
            let arc=arcs[i]
            var rotation=age
            if i>0 {
                rotation=arcs[1].start+0.34*(age-arcs[1].start)
                if arc.velocity == .zero {
                    return (arc.origin,rotation-0.34*(age-arc.start))
                }
            }
            return (arc.position(age),rotation)
        }
    }

    static let lifetime=1.18
    static let capacity=Int(ceil(lifetime/Run.pulseInterval))
    static let offsets=[V.zero,V(0,0.22,0),V(-0.79,0.08,0),V(0.79,0.08,0)]
    let time:Double, origin:V, attitude:simd_quatd, layer:Int
    let parts:[Piece]
    var duration:Double {layer==0 ? Self.lifetime:0.31}
    init(_ run:Run) {
        time=run.elapsed
        origin=run.target
        layer=run.core-1
        let yaw=atan2(run.eye.x-origin.x,run.eye.z-origin.z)
        let y=simd_quatd(angle:yaw,axis:V(0,1,0))
        let x=simd_quatd(angle:0.04*sin(time*4),axis:V(1,0,0))
        let z=simd_quatd(angle:0.11*cos(time*1.65),axis:V(0,0,1))
        let q=y*x*z
        attitude=q
        let dt=Run.step
        let drift=(origin-run.course.target(run.index,time-dt))/dt
        var fragments=[Piece]()
        if layer==0 {
            let impulses=[V(0,-0.75,-1.7),V(0.74,2.58,-0.77),V(-3.04,1.35,-1.1),V(3.13,0.74,-2.14)]
            let spins=[V(4,3,-2),V(-7,1,4),V(1,-2,7),V(-2,3,-8)]
            for (i,p) in Self.offsets.enumerated() {
                let radius=[0.272,0.105,0.198,0.198][i]
                fragments.append(Piece(origin+q.act(p),drift+q.act(impulses[i]),spins[i],radius))
            }
        } else {
            // The outgoing shield is an energy ring, with no solid debris.
            let r=0.226+Double(layer-1)*0.064
            for i in 0..<12 {
                let a=Double(i)*Double.pi/6
                let u=V(cos(a),sin(a),0), k=Double((i*7)%11)
                let point=origin+q.act(u*r+V(0,0,0.354))
                let speed=u*(2.5+k*0.25)+V(0,0,0.19*k-0.91)
                fragments.append(Piece(point,drift+q.act(speed),V(3+k,-8+k,7-k),0))
            }
        }
        parts=fragments
    }
}

extension Run {
    var effectTime:Double {elapsed+settling}
    /// The result screen can finish a burst without moving the player,
    /// advancing the course, consuming input or modifying the score.
    mutating func finishBurst(_ dt:Double)->Bool {
        guard result != .playing && (!bursts.isEmpty || !marks.isEmpty) else {return false}
        let step=max(0,dt)
        settling+=step
        coolMarks()
        scatter=max(0,scatter-step)
        splashTime=max(0,splashTime-step)
        kick*=exp(-22*step)
        impact=max(0,impact-step)
        cooldown=max(0,cooldown-step)
        flash=max(0,flash-step)
        let now=effectTime
        bursts.removeAll{now-$0.time >= $0.duration}
        return true
    }
}

/// Share the drone meshes and finishes between all impacts. The pool holds
/// the maximum possible overlap at full auto. No nodes are created on hit.
final class BreakupDisplay {
    private let roots=(0..<Breakup.capacity).map{_ in SCNNode()}
    private var sets=[[SCNNode]]()
    private var fans=[[SCNNode]]()
    private var rings=[[SCNNode]]()
    private var flares=[SCNNode]()

    func install(_ kit:Equipment,_ scene:SCNScene,_ falloff:CGImage) {
        let shells=Breakup.offsets.map{_ in SCNNode()}
        for child in kit.drone.childNodes where child.geometry != nil {
            let p=child.position
            let i=abs(p.x)>0.33 ? (p.x<0 ? 2:3):(p.y>0.20 ? 1:0)
            let copy=child.clone()
            copy.position=sc(V(p.x,p.y,p.z)-Breakup.offsets[i])
            shells[i].addChildNode(copy)
        }
        world.sunlight.debris.capture(shells[0],Array(shells.dropFirst())+kit.rotors)
        let group=SCNNode()
        for shell in shells {rigidGroup(shell);group.addChildNode(shell)}
        SCNTransaction.flush()
        world.sunlight.lightEquipment(group)
        let chip=SCNNode()
        box(V(0.04,0.123,0.038),.zero,0x63eaff,chip,true)
        for root in roots {
            root.isHidden=true
            scene.rootNode.addChildNode(root)
            let bodies=shells.map{$0.clone()}
            let blades=kit.rotors.map{$0.clone()}
            for (i,fan) in blades.enumerated() {
                fan.position=SCNVector3Zero
                rigidGroup(fan)
                bodies[i+2].addChildNode(fan)
            }
            for b in bodies {root.addChildNode(b)}
            sets.append(bodies)
            fans.append(blades)
            let shards=(0..<12).map{_ in chip.clone()}
            for s in shards {root.addChildNode(s)}
            rings.append(shards)
            let material=SCNMaterial()
            material.lightingModel = .constant
            material.diffuse.contents=falloff
            material.multiply.contents=color(0xff8c32)
            material.blendMode = .add
            material.writesToDepthBuffer=false
            let plane=SCNPlane(width:1,height:1)
            plane.firstMaterial=material
            let glow=SCNNode(geometry:plane)
            glow.constraints=[SCNBillboardConstraint()]
            glow.castsShadow=false
            glow.renderingOrder=5
            root.addChildNode(glow)
            flares.append(glow)
        }
    }

    func display(_ run:Run) {
        world.sunlight.debris.stopFollowing()
        for (i,root) in roots.enumerated() {
            guard !run.exploring && i<run.bursts.count else {
                if !root.isHidden {root.isHidden=true}
                continue
            }
            let burst=run.bursts[i], age=max(0,run.effectTime-burst.time)
            root.isHidden=age>=burst.duration
            if root.isHidden {continue}
            let solid=burst.layer==0
            for b in sets[i] {b.isHidden = !solid}
            for s in rings[i] {s.isHidden=solid}
            let life=age/burst.duration
            let fade=min(1,(1-life)/(solid ? 0.22:0.72))
            let nodes=solid ? sets[i]:rings[i]
            for (j,piece) in burst.parts.enumerated() {
                let node=nodes[j], (p,t)=piece.pose(age)
                let spin=simd_quatd(angle:length(piece.spin)*t,axis:normalize(piece.spin))
                let base=solid ? burst.attitude:burst.attitude*simd_quatd(angle:Double(j)*Double.pi/6,axis:V(0,0,1))
                node.position=sc(p)
                node.simdOrientation=simd_quatf(vector:SIMD4<Float>((base*spin).vector))
                node.scale=sc(V(repeating:solid ? 1:fade))
                node.opacity=fade
            }
            let glow=flares[i]
            glow.isHidden = !solid || age>=0.15
            if !glow.isHidden {
                glow.position=sc(burst.origin+burst.attitude.act(V(0,0,0.42)))
                glow.scale=sc(V(repeating:1.55+age*8))
                glow.opacity=pow(1-age/0.15,2)
            }
            if solid {
                let angle=burst.time*48+12*(1-exp(-4*age))
                fans[i][0].eulerAngles.y=angle
                fans[i][1].eulerAngles.y = -angle
                world.sunlight.debris.follow(nodes+fans[i],burst.origin-V(0,1.1,0),fade)
            }
        }
    }
    var visible:Int {roots.filter{!$0.isHidden}.count}
}

private func sampleShot(_ armour:Bool)->Run {
    var run=Run.challenge(armour ? 1:0)
    if armour {
        run.index=2
        let a=run.course.anchors
        run.position=a[2]+normalize(a[1]-a[2])*7
    } else {run.position=P(2.6,28)}
    precondition(world.clear(run.position))
    _=replayInput(&run)
    return run
}

func checkBreakup() {
    defer {equipment.apply(Run())}
    // The effect follows the point under the reticle. The fragment
    // assembly must continue to separate about the original drone pivot.
    for armour in [false,true] {
        for x in [-0.32,0.32] {
            var edge=sampleShot(armour)
            let direction=normalize(edge.target-edge.eye+v(edge.right*x,0))
            edge.yaw=atan2(-direction.x,-direction.z)
            edge.pitch=asin(direction.y)
            let events=edge.advance(Run.step,Controls(fire:true))
            precondition(events.contains(armour ? .armour:.hit))
            let centre=edge.bursts[0].origin
            precondition(abs(distance(edge.hitPoint,centre)-PulseTrace.radius)<1e-8)
            precondition(abs(length(cross(centre-edge.eye,direction))-abs(x))<0.03)
            precondition(distance(normalize(edge.beamEnd-edge.eye),direction)<1e-8)
            equipment.apply(edge)
            let sparks=equipment.sparks.worldPosition
            precondition(distance(V(sparks.x,sparks.y,sparks.z),edge.beamEnd)<0.0001)
        }
    }
    print("Validated left and right edge shots on armour and hull, spark origin and fragment pivot")
    var run=sampleShot(false)
    let target=run.target
    let events=run.advance(Run.step,Controls(fire:true))
    precondition(events.contains(.hit) && run.index==1 && run.bursts.count==1)
    let burst=run.bursts[0]
    precondition(burst.layer==0 && burst.parts.count==4 && distance(burst.origin,target)<0.05)
    precondition(distance(run.target,burst.origin)>10)
    let body=burst.parts[0]
    for part in burst.parts {
        let start=part.arcs[0]
        let eager=Breakup.Piece(start.origin,start.velocity,part.spin,part.radius)
        _=eager.pose(Breakup.lifetime)
        precondition(part.sweptTo==0 && part.arcs.count==1)
        for age in [0.01,0.09,0.38,0.27,0.94,Breakup.lifetime,0.47] {
            let (p,r)=part.pose(age), (q,s)=eager.pose(age)
            precondition(p==q && r==s)
            if age==0.01 {precondition(part.sweptTo==0.09)}
        }
        precondition(part.arcs.count==eager.arcs.count)
        for (a,b) in zip(part.arcs,eager.arcs) {
            precondition(a.start==b.start && a.velocity==b.velocity && a.origin==b.origin)
        }
    }
    precondition(body.arcs.count>1)
    let bounce=body.arcs[1]
    precondition(bounce.velocity.y>0)
    let p=P(bounce.origin.x,bounce.origin.z)
    let clearance=bounce.origin.y-world.survey.height(p)-world.streetRise(p)
    precondition(abs(clearance-body.radius)<0.015)
    for part in burst.parts {
        for j in 0..<140 {
            let (point,angle)=part.pose(Double(j)*Run.step)
            let xz=P(point.x,point.z)
            precondition(angle.isFinite && point.y>world.survey.height(xz))
        }
    }
    equipment.apply(run)
    precondition(equipment.breakup.visible==1)
    var shield=sampleShot(true)
    let chip=shield.advance(Run.step,Controls(fire:true))
    precondition(chip.contains(.armour) && shield.index==2 && shield.bursts.first?.parts.count==12)
    for _ in 0..<19 {
        _=replayInput(&shield)
        _=shield.advance(Run.step,Controls(fire:true))
    }
    precondition(shield.bursts.map(\.layer)==[1,0] && shield.index==3)
    equipment.apply(shield)
    precondition(equipment.breakup.visible==2)
    equipment.apply(Run(exploring:true))
    precondition(equipment.breakup.visible==0)
    for _ in 0..<5 {_=shield.advance(0.25,Controls())}
    precondition(shield.bursts.isEmpty)
    var final=Run()
    while final.result == .playing {
        let input=replayInput(&final)
        _=final.advance(1.0/60,input)
    }
    precondition(final.result == .clear && !final.bursts.isEmpty)
    let score=final.time, count=final.shots, pos=final.position
    for _ in 0..<72 {_=final.finishBurst(1.0/60)}
    precondition(final.bursts.isEmpty && final.time==score && final.position==pos && final.shots==count)
    print("Verified drone separation, road rebound, overlapping armour and core hits, expiry and frozen result score")
}

func renderBreakup(_ renderer:SCNRenderer) throws {
    let pose=camera.transform, field=camera.camera!.fieldOfView
    defer {
        camera.transform=pose
        camera.camera!.fieldOfView=field
        equipment.apply(Run())
    }
    for armour in [false,true] {
        var run=sampleShot(armour)
        camera.position=sc(run.eye)
        camera.eulerAngles=sc(V(run.pitch-0.045,run.yaw,0))
        camera.camera!.fieldOfView=42
        let frames=armour ? [0,11,25,40]:[0,6,26,62,99,150]
        for j in 0...frames.last! {
            if j>0 {_=run.advance(Run.step,Controls(fire:j==1))}
            guard frames.contains(j) else {continue}
            equipment.apply(run)
            gun.isHidden=true
            let shot=renderer.daylightShot(atTime:run.elapsed,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
            let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            let name=armour ? "armour":"breakup"
            try data.write(to:URL(fileURLWithPath:"build/\(name)-\(j).png"))
        }
    }
}
