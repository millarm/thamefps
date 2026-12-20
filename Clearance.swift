import SceneKit
import simd

/// Keep the physical reach of the weapon independent of its camera-space scale.
/// The bore is 0.918 m forward in the ready pose. Probe the centre, right edge
/// and lower hand guard so a clear eye ray alone cannot fire around a jamb.
extension Run {
    mutating func updateClearance() {
        let start=eye, ahead=direction, side=v(right,0), up=cross(side,ahead)
        let reach=1.18
        var distanceAhead=reach
        // Fixed envelope across hip and optic transitions avoids a feedback loop
        // where lowering the weapon clears the very obstacle that lowered it.
        for offset in [V.zero,side*0.15-up*0.14,side*0.045-up*0.215] {
            let end=start+(ahead+offset/0.918)*reach
            if let strike=world.contact(start,end) {
                distanceAhead=min(distanceAhead,dot(strike.point-start,ahead))
            }
        }
        let x=min(1,max(0,(reach-distanceAhead)/0.56))
        let desired=x*x*(3-2*x)
        obstruction+=(desired-obstruction)*(1-exp(-Self.step*(desired>obstruction ? 29:21)))
        // Enter immediately, even after a fast mouse turn. A small release
        // margin keeps walking bob from repeatedly engaging the safety.
        if distanceAhead<0.92 {barrelBlocked=true}
        else if distanceAhead>0.97 && obstruction<0.34 {barrelBlocked=false}
    }
}

func coverApproach(_ x:Double,_ z:Double)->Run {
    var run=Run()
    run.position=Bank.point(x,z)
    run.yaw=atan2(Bank.n.x,Bank.n.y)
    run.floorOffset=world.streetRise(run.position)-0.05
    return run
}

func checkClearance() {
    // At the outer corner the centre ray passes into the arch, but the
    // right-hand side of the ready weapon overlaps the stonework.
    var corner=coverApproach(Bank.east-0.164,0.45)
    precondition(world.clear(corner.position))
    precondition(world.unobstructed(corner.eye,corner.eye+corner.direction*2))
    let offAxis=corner.eye+corner.direction*0.918+v(corner.right*0.15,-0.14)
    let jamb=world.contact(corner.eye,offAxis)!
    precondition(abs(dot(P(jamb.point.x,jamb.point.z)-Bank.centre,Bank.n)+0.17)<0.002)
    let denied=corner.advance(Run.step,Controls(aim:true,fire:true))
    precondition(corner.barrelBlocked && corner.shots==0 && corner.flash==0 && denied.isEmpty)
    for _ in 0..<45 {_=corner.advance(Run.step,Controls(aim:true,fire:true))}
    precondition(corner.ammo==12 && corner.zoom<0.01 && corner.obstruction>0.98)
    equipment.apply(corner)
    let lowered=equipment.muzzle.convertPosition(SCNVector3Zero,to:camera)
    precondition(lowered.y < -0.07 && lowered.z > -0.215)
    precondition(equipment.outgoing.isHidden && equipment.muzzle.isHidden)
    // A denied click is never queued for later. Moving into the centre of
    // the passage restores aim and a new shot strikes the closed gate.
    for _ in 0..<62 {_=corner.advance(Run.step,Controls(move:P(-1,0),aim:true))}
    precondition(!corner.barrelBlocked && corner.shots==0 && corner.zoom>0.98 && corner.obstruction<0.001)
    let allowed=corner.advance(Run.step,Controls(aim:true,fire:true))
    precondition(allowed.contains(.pulse) && allowed.contains{$0.strike != nil} && corner.ammo==11)
    precondition(abs(dot(P(corner.beamEnd.x,corner.beamEnd.z)-Bank.centre,Bank.n)+Bank.depth)<0.002)
    // Remain locked while pushing into a wall, then recover after turning away.
    for hz in [30,60,120,144] {
        var run=coverApproach(1.4,2.4)
        for _ in 0..<hz {_=run.advance(1/Double(hz),Controls(move:P(0,1),sprint:true))}
        precondition(run.barrelBlocked && run.obstruction>0.99 && world.clear(run.position))
        run.ammo=4
        var cues=[Cue]()
        for _ in 0..<(hz*2) {cues+=run.advance(1/Double(hz),Controls(aim:true,fire:true,reload:true))}
        precondition(run.ammo==12 && run.shots==0 && cues.filter{$0 == .ready}.count==1)
        run.turn(P(Double.pi,0))
        for _ in 0..<hz/2 {_=run.advance(1/Double(hz),Controls(aim:true))}
        precondition(!run.barrelBlocked && run.zoom>0.99 && run.obstruction<0.001)
    }
    var booth=Run()
    booth.position=Kiosk.point(0,1.14)
    booth.yaw=atan2(Kiosk.n.x,Kiosk.n.y)
    _=booth.advance(Run.step,Controls(fire:true))
    precondition(world.clear(booth.position) && booth.barrelBlocked && booth.shots==0)
    var free=Run(exploring:true)
    free.position=booth.position;free.yaw=booth.yaw
    _=free.advance(0.25,Controls(aim:true,fire:true))
    precondition(!free.barrelBlocked && free.obstruction==0 && free.shots==0)
    equipment.apply(Run())
    print("Validated blind-side jamb, gate impact, wall approach, turn recovery, recharge and telephone box clearance")
}

func renderClearance(_ renderer:SCNRenderer,_ hud:HUD) throws {
    var run=coverApproach(Bank.east-0.164,0.45)
    for frame in 0...108 {
        let input=Controls(move:frame>=46 && frame<91 ? P(-1,0):.zero,aim:true,fire:frame==37 || frame==106)
        _=run.advance(Run.step,input)
        guard let name=[37:"cover-blocked",56:"cover-lift",103:"cover-ready",108:"cover-pulse"][frame] else {continue}
        camera.position=sc(run.eye)
        camera.eulerAngles=sc(V(run.pitch,run.yaw,0))
        camera.camera!.fieldOfView=67-24*run.zoom
        equipment.apply(run)
        hud.state=run;hud.street=streetName(run.position)
        let shot=renderer.daylightShot(atTime:run.elapsed,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
        try hud.snapshot(shot,name)
    }
    hud.street=streetName(spawn)
    camera.position=sc(Run().eye)
    camera.eulerAngles=sc(V(0,Run().yaw,0))
    camera.camera!.fieldOfView=67
    equipment.apply(Run())
}
