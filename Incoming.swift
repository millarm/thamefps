import Foundation
import simd

/// One active drone. Even a maximum-range miss expires before the next charge.
struct Incoming {
    static let shieldRadius=0.42
    static let offset=V(0,0.16,0)
    let origin:V, direction:V, launched:Double, speed:Double
    let range:Double, limit:Double, stop:Contact?
    init(_ source:V,_ eye:V,_ time:Double) {
        origin=source
        launched=time
        let delta=eye-Self.offset-source
        range=length(delta)
        direction=range>1e-8 ? delta/range:V(0,-1,0)
        speed=min(48,max(5,range/0.24))
        // Town geometry is static. Include the short run-out beyond the aim point.
        let end=range+min(11,speed*0.36)
        stop=world.contact(source,source+direction*end)
        limit=stop.map{distance(source,$0.point)} ?? end
    }
    // Check only ticks which can actually overlap the stationary shield.
    // Use the same start-of-tick visibility ray as the moving damage sweep.
    func threatens(_ centre:V,_ travelled:Double,_ along:Double)->Bool {
        let radius=Self.shieldRadius
        let perpendicular=distance_squared(centre,point(along))
        guard perpendicular<=radius*radius else {return false}
        let half=sqrt(max(0,radius*radius-perpendicular))
        let entry=max(travelled,along-half), exit=min(limit,along+half)
        guard entry<=exit else {return false}
        // With the centre on the unobstructed part of the launch ray the
        // original static-world trace already establishes visibility.
        if perpendicular<1e-14 && along>=travelled && along<limit {return true}
        let stride=speed*Run.step
        var a=max(0,ceil(entry/stride)-1)*stride
        repeat {
            if world.unobstructed(point(a),centre) {return true}
            a+=stride
        } while a<=exit && a<limit
        return false
    }
    func travel(_ time:Double)->Double {min(limit,max(0,time-launched)*speed)}
    func point(_ metres:Double)->V {origin+direction*metres}
}

extension Run {
    func canBeTargeted(from source:V)->Bool {
        let view=eye
        return world.unobstructed(view,source) && world.unobstructed(source,view-Incoming.offset)
    }
    // Reporting protection is only appropriate before launch. A pulse
    // already in flight may approach from a different direction.
    var inCover:Bool {
        guard !exploring,result == .playing,incoming==nil,grace<=0,lowered>0.5 else {return false}
        let source=target
        return distance_squared(eye,source)<32*32 && !canBeTargeted(from:source)
    }
    struct PulseWarning {
        let remaining:Double, danger:Bool, bearing:P?
    }

    /// Intersect the remaining, cover-clipped segment with the shield at
    /// its displayed position. Re-evaluate on every pose, including a
    /// reversal back into the beam. Never extrapolate the player's input.
    var pulseWarning:PulseWarning? {
        guard !exploring,result == .playing,let bolt=incoming else {return nil}
        let travelled=bolt.travel(elapsed)
        guard travelled<bolt.limit else {return nil}
        let centre=eye-Incoming.offset
        let along=dot(centre-bolt.origin,bolt.direction)
        let danger=bolt.threatens(centre,travelled,along)
        // A retreating player can still be hit past the initial aim point.
        let end=min(bolt.limit,danger ? max(along,travelled):bolt.range)
        guard danger || travelled<end else {return nil}
        let source=P(-bolt.direction.x,-bolt.direction.z)
        var bearing:P?
        if danger && length_squared(source)>1e-8 {
            let d=normalize(source)
            bearing=P(dot(right,d),dot(forward,d))
        }
        return PulseWarning(remaining:1-travelled/max(1e-8,end),danger:danger,bearing:bearing)
    }

    mutating func advanceIncoming(_ previousEye:V,_ cues:inout [Cue]) {
        guard let bolt=incoming else {return}
        let a=bolt.travel(elapsed-Self.step), b=bolt.travel(elapsed)
        let fraction=min(1,(b-a)/(bolt.speed*Self.step))
        let from=previousEye-Incoming.offset
        let motion=(eye-previousEye)*fraction
        // Sweep in the moving shield's frame. Stop both trajectories at the
        // same sub-tick instant when a wall truncates this segment.
        let relative=bolt.point(a)-from
        let step=bolt.direction*(b-a)-motion
        let t=max(0,min(1,-dot(relative,step)/max(1e-12,length_squared(step))))
        if length_squared(relative+step*t)<=Incoming.shieldRadius*Incoming.shieldRadius &&
            world.unobstructed(bolt.point(a),from+motion*t) {
            incoming=nil
            shield=max(0,shield-20)
            hurt=0.45
            let approach=P(-bolt.direction.x,-bolt.direction.z)
            impactBearing=length_squared(approach)>1e-8 ? normalize(approach):.zero
            shieldPan=Float(dot(right,impactBearing))
            cues.append(.damage)
            if shield==0 {result = .depleted; cues.append(.failure)}
        } else if b>=bolt.limit {
            incoming=nil
            if let hit=bolt.stop {
                recordMark(hit,bolt.direction,incoming:true)
                splash=hit.point+hit.normal*0.035
                splashTime=0.13
                let d=distance(eye,hit.point)
                if d<45 {cues.append(.scatter(hit.material,Float(1/(1+0.062*d))))}
            }
        }
    }
}

func chargedRun()->Run {
    var run=Run()
    let delta=run.target-run.eye
    run.yaw=atan2(-delta.x,-delta.z)
    run.pitch=asin(normalize(delta).y)
    run.lock=2.449
    return run
}

/// A real firing position at the open end of the terrace.
func marketCover() -> Run {
    var run=Run.challenge(courses.firstIndex{$0.market}!)
    run.position=Birdcage.at(0.84,4.25)
    run.floorOffset=world.streetRise(run.position)-0.05
    let d=run.target-run.eye
    run.yaw=atan2(-d.x,-d.z)
    run.pitch=atan2(d.y,hypot(d.x,d.z))
    return run
}

private func checkMarketCover() {
    let stand=marketCover()
    for j in 0...44 {
        let z=5.93-min(1,Double(j)/28)*1.68
        let x=0.04+max(0,Double(j-28))*0.05
        precondition(world.clear(Birdcage.at(x,z)))
    }
    precondition(world.clear(stand.position))
    for hz in [30,60,120,144,240] {
        let dt=1/Double(hz)
        var run=stand
        run.lock=1.65
        for _ in 0..<hz {_=run.advance(dt,Controls(crouch:true))}
        let peek=world.unobstructed(run.target,run.eye)
        let hit=world.contact(run.target,run.eye-Incoming.offset)
        precondition(peek && hit?.material == .wood && run.shield==100 && run.lock==0)
        precondition(run.barrelBlocked && run.inCover)
        var flying=run
        flying.incoming=Incoming(run.target,run.eye,run.elapsed)
        precondition(!flying.inCover)
        for _ in 0..<hz {_=run.advance(dt,Controls())}
        precondition(run.lock>0.6 && !run.barrelBlocked && !run.inCover)
    }
    // A close pane cuts the flight less than one shield radius away.
    // The projected sphere overlaps the pane, but the shot stays outside.
    var glass=Run()
    glass.position=Bakery.at(13.45,0.37)
    glass.floorOffset=world.streetRise(glass.position)-0.05
    let source=v(Bakery.at(13.45,0.06),glass.eye.y-Incoming.offset.y)
    let bolt=Incoming(source,glass.eye,0)
    precondition(world.clear(glass.position) && bolt.stop?.material == .glass)
    precondition(bolt.range-bolt.limit<Incoming.shieldRadius)
    glass.incoming=bolt
    for _ in 0..<24 where glass.incoming != nil {
        precondition(glass.pulseWarning?.danger==false)
        _=glass.advance(Run.step,Controls())
    }
    precondition(glass.shield==100 && glass.incoming==nil && glass.marks.last?.hit.material == .glass)
    print("Verified close glass warning and terrace cover at five display rates")
}

func checkIncoming() {
    checkMarketCover()
    var launch=chargedRun()
    let events=launch.advance(Run.step,Controls())
    precondition(events == [.launch] && launch.shield==100 && launch.lock==0)
    let bolt=launch.incoming!
    precondition(launch.pulseWarning?.danger==true)
    var probe=launch
    let across=probe.right
    for (offset,unsafe) in [(0.419,true),(0.421,false),(-0.43,false),(-0.41,true),(0.0,true)] {
        probe.position=launch.position+across*offset
        precondition(probe.pulseWarning?.danger==unsafe)
    }
    probe.position=launch.position-launch.forward*1.3
    probe.elapsed=bolt.launched+(bolt.range+0.1)/bolt.speed
    precondition(probe.pulseWarning?.danger==true)
    probe.position=launch.position+across
    precondition(probe.pulseWarning==nil)
    probe=launch;probe.result = .clear
    precondition(probe.pulseWarning==nil)
    // During the High Street sidestep the signal post briefly masks
    // the camera but leaves a clear path to the lower aim point.
    var crossing=launch, maskedTicks=0
    for _ in 1..<150 {
        let previous=crossing.lock
        _=crossing.advance(Run.step,Controls(move:P(1,0)))
        if !world.unobstructed(crossing.eye,crossing.target) &&
            world.unobstructed(crossing.target,crossing.eye-Incoming.offset) {
            maskedTicks+=1
            precondition(crossing.lock<=previous)
        }
    }
    precondition(maskedTicks>0 && abs(crossing.lock-101*Run.step)<1e-8)
    print("High Street launch",bolt.range,bolt.limit,bolt.range/bolt.speed)
    for hz in [30,60,120,144] {
        for moving in [false,true] {
            var run=launch, damage=0
            let input=Controls(move:moving ? P(1,0):.zero)
            for _ in 0..<hz*2 {
                let cues=run.advance(1/Double(hz),input)
                damage+=cues.filter{$0 == .damage}.count
                if cues.contains(.damage) {
                    precondition(run.elapsed>=bolt.launched+(bolt.range-0.45)/bolt.speed)
                }
                _=run.view(input)
            }
            precondition(run.incoming==nil && damage==(moving ? 0:1) && run.shield==(moving ? 100:80))
        }
    }
    // A real glazed shopfront separates a synthetic launch and shield.
    var behind=Run()
    behind.position=Bazaar.at(8.05,-1.6)
    let source=world.survey.point(Bazaar.at(8.05,3.8),1.58)
    let shot=Incoming(source,behind.eye,0)
    precondition(shot.limit<shot.range && shot.stop?.material == .glass)
    behind.incoming=shot
    precondition(behind.pulseWarning?.danger==false)
    let contact=behind.advance(0.25,Controls())
    precondition(contact.contains{$0.strike == .glass} && behind.shield==100 && behind.incoming==nil)
    precondition(behind.marks.count==1 && behind.marks[0].incoming && behind.marks[0].hit.material == .glass)
    var close=Run()
    close.incoming=Incoming(close.eye-Incoming.offset,close.eye,0)
    precondition(close.advance(Run.step,Controls()).contains(.damage))
    precondition(close.shieldDirection==nil && close.shieldPan==0)
    for hz in [30,60,120,144,240] {
        var turned=launch
        // Destroy the shooter, turn before impact, then face the old launch point.
        precondition(turned.advance(Run.step,Controls(fire:true)).contains(.hit))
        let yaw=turned.yaw
        for (shift,d) in [(0.0,P(0,1)),(0.5,P(1,0)),(1.0,P(0,-1)),(-0.5,P(-1,0))] {
            turned.yaw=yaw+shift*Double.pi
            precondition(distance(turned.pulseWarning!.bearing!,d)<0.001)
        }
        turned.yaw=yaw+Double.pi/2
        for _ in 0..<hz where turned.shield==100 { _=turned.advance(1/Double(hz),Controls()) }
        precondition(turned.shield==80 && turned.shieldPan>0.999)
        for (shift,d) in [(0.0,P(0,1)),(0.5,P(1,0)),(1.0,P(0,-1)),(-0.5,P(-1,0))] {
            turned.yaw=yaw+shift*Double.pi
            precondition(distance(turned.shieldDirection!,d)<0.001)
        }
        let sample=turned.hurt
        turned.remainder=Run.step/2
        precondition(abs(turned.view(Controls()).hurt-sample+Run.step/2)<1e-8)
        for _ in 0..<2 {_=turned.advance(0.25,Controls())}
        precondition(turned.shieldDirection==nil)
    }
    for hz in [30,60,120,144,240] {
        var dodge=launch, cleared=false
        let input=Controls(move:P(1,0))
        for _ in 0..<hz {
            _=dodge.advance(1/Double(hz),input)
            let pose=dodge.view(input)
            if let warning=pose.pulseWarning {
                if !warning.danger {cleared=true;precondition(warning.bearing==nil)}
                else {precondition(!cleared && warning.bearing != nil)}
            }
        }
        precondition(cleared && dodge.shield==100 && dodge.pulseWarning==nil)
    }
    print("Verified pulse warnings for return to path, retreat, clipped flight and dodges at 30–240 Hz")
    print("Verified shield bearing through shooter destruction, turns and fade at five display rates")
    var counter=launch
    precondition(counter.advance(Run.step,Controls(fire:true)).contains(.hit))
    precondition(counter.incoming != nil && counter.index==1)
    for _ in 0..<4 {_=counter.advance(0.25,Controls())}
    precondition(counter.shield==80)
    print("Validated launched pulses, side dodges at four frame rates, cover, point blank and return fire")
}
