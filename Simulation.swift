import Foundation
import simd

struct Controls {
    var move=P.zero, look=P.zero
    var sprint=false, aim=false, fire=false, reload=false, crouch=false
    var aimScale=1.0
    static func stick(_ x:Float?,_ y:Float?,curve:Double,zone:Double=0.13)->P {
        let v=P(Double(x ?? 0),Double(y ?? 0)), radius=length(v)
        guard radius>zone else { return .zero }
        return v/radius * pow((min(radius,1)-zone)/(1-zone),curve)
    }
}

/// AppKit timestamps and the render clock are in seconds of system uptime.
/// Keep edges until a full physics step consumes them. Previewing a partial
/// step must not move that boundary or consume a short press twice.
final class WalkingKeys {
    private struct Edge {
        let time:Double
        let movement:P, crouch:Bool
    }
    private var held=Set<UInt16>()
    private var edges=[Edge]()
    private var movement=P.zero, crouch=false

    func clear() {
        held.removeAll()
        edges.removeAll(keepingCapacity:true)
        movement = .zero;crouch=false
    }
    func change(_ key:UInt16,_ down:Bool,at time:Double) {
        guard key==0 || key==1 || key==2 || key==13 || key==8 else {return}
        guard held.contains(key) != down else {return}
        if down {held.insert(key)} else {held.remove(key)}
        func value(_ code:UInt16)->Double {held.contains(code) ? 1:0}
        let vector=P(value(2)-value(0),value(13)-value(1))
        edges.append(Edge(time:max(edges.last?.time ?? time,time),movement:vector,crouch:held.contains(8)))
    }
    func controls(_ pad:Controls,ending end:Double,duration:Double,consume:Bool)->Controls {
        var result=pad
        var state=movement, low=crouch
        if let first=edges.first,first.time<=end,duration>0 {
            var cursor=end-duration, total=P.zero, count=0
            // Normalise each interval separately. A short diagonal must
            // cover the same distance as a cardinal press of equal length.
            func direction(_ keys:P)->P {
                let v=pad.move+keys
                return v/max(1,length(v))
            }
            for edge in edges {
                if edge.time>end {break}
                let next=max(cursor,edge.time)
                total+=direction(state)*(next-cursor)
                cursor=next
                state=edge.movement;low=edge.crouch
                count+=1
            }
            result.move=(total+direction(state)*(end-cursor))/duration
            if consume {
                movement=state;crouch=low
                edges.removeFirst(count)
            }
        } else {result.move+=state}
        result.crouch=pad.crouch || low
        return result
    }
}

enum Cue: Hashable {
    case pulse, hit, reload, ready, warning, damage, success, failure, armour, launch
    case step(SurfaceKind,Int,Float), scatter(SurfaceKind,Float)

    var sample:Cue {
        switch self {
        case let .step(kind,take,_):return .step(kind,take,1)
        case let .scatter(kind,_):return .scatter(kind,1)
        default:return self
        }
    }
    var gain:Float {
        switch self {
        case let .step(_,_,gain),let .scatter(_,gain):return gain
        default:return 1
        }
    }
    var left:Bool? {
        if case let .step(_,take,_) = self {return take%2==0}
        return nil
    }
    var strike:SurfaceKind? {
        if case let .scatter(kind,_) = self {return kind}
        return nil
    }
    // Preserve the original seeds of the weapon, UI and drone voices.
    static let samples:[Cue] = {
        var list:[Cue]=[.pulse,.hit,.reload,.ready,.step(.asphalt,0,1),.step(.asphalt,1,1),
                         .warning,.damage,.success,.failure,.scatter(.stone,1),.armour]
        for kind in SurfaceKind.allCases where kind != .water {
            if kind != .stone {list.append(.scatter(kind,1))}
            if kind.walkable {
                for i in 0..<6 where kind != .asphalt || i>=2 {list.append(.step(kind,i,1))}
            }
        }
        list.append(.launch)
        list.append(.scatter(.water,1))
        return list
    }()
}
enum ResultState { case playing, clear, timeout, depleted }

/// The reticle defines the shot. Trace to the near face of the drone's
/// hit volume, so cover alongside or behind the ray cannot intercept it.
enum PulseTrace {
    case drone(V), surface(Contact), miss(V)
    static let radius=0.44, reach=150.0

    init(_ eye:V,_ direction:V,_ centre:V) {
        let delta=centre-eye
        let along=dot(delta,direction)
        let halfChordSquared=Self.radius*Self.radius-length_squared(cross(direction,delta))
        let entry=along>0 && halfChordSquared>0 ? max(0,along-sqrt(halfChordSquared)):Double.infinity
        let end=eye+direction*min(entry,Self.reach)
        if entry>0,let contact=world.contact(eye,end) {
            self = .surface(contact)
        } else if entry<=Self.reach {
            self = .drone(end)
        } else {
            self = .miss(end)
        }
    }
}

func confirmedHit(_ eye:V,_ aim:V,_ target:V)->Bool {
    if case .drone=PulseTrace(eye,aim,target) {return true}
    return false
}

struct Run {
    static let recharge=1.1, pulseInterval=0.158, flashDuration=0.046
    var sprinting=0.0, obstruction=0.0
    var barrelBlocked=false
    static let step=1.0/120.0
    var elevated:RoadBridge?
    var crossing=Pelican()
    var exploring=false
    var waypoint:Waypoint?
    var courseID=0, damage=0
    var position=spawn, velocity=P.zero
    var yaw=0.53, pitch=0.0, time=0.0, bob=0.0, strideDistance=0.0
    var zoom=0.0, kick=0.0, flash=0.0, impact=0.0, hurt=0.0
    var ammo=12, index=0, shield=100, shots=0
    var cooldown=0.0, reload=0.0, elapsed=0.0, lock=0.0, grace=0.0
    private(set) var splits=[Double]()
    var result=ResultState.playing
    var bursts=[Breakup](), settling=0.0
    var hitPoint=V.zero, beamStart=V.zero, beamEnd=V.zero, splash=V.zero
    var incoming:Incoming?
    // Preserve the launch bearing through a kill or target handoff.
    var impactBearing=P.zero
    var shieldPan:Float=0
    var shieldDirection:P? {
        guard hurt>0 && length_squared(impactBearing)>0 else {return nil}
        return P(dot(right,impactBearing),dot(forward,impactBearing))
    }
    var splashTime=0.0
    var marks=[PulseMark]()
    var surfaceHit:Contact?
    var scatter=0.0
    var footIndex=0, pendingFire=false, pendingReload=false
    // A drag can arrive after mouse-down while Metal is waiting for the
    // next drawable. Only the leading shot belongs to the press direction.
    private(set) var mouseAim:P?
    // Only a new physical press can reserve the next pulse. Repeated
    // polls of a held button must never schedule a shot after release.
    static let tapWindow=5*step
    private var reservedPulse=false, reloadDown=false
    private var inTapWindow:Bool {
        // The last five steps of a real 132-tick recharge include a
        // small subtraction residual. Use the same tolerance as advance.
        let recovery=max(reload,cooldown)
        return recovery>0 && recovery<=Self.tapWindow+1e-10
    }
    mutating func triggerPress() {
        pendingFire=true
        reservedPulse = !exploring && inTapWindow && (ammo>0 || reload>0)
    }
    mutating func mousePress() {
        if !exploring && mouseAim==nil {mouseAim=P(yaw,pitch)}
        triggerPress()
    }
    mutating func cancelTaps() {
        reservedPulse=false
        pendingFire=false
        pendingReload=false
        mouseAim=nil
    }
    var remainder=0.0
    var forward:P {P(-sin(yaw),-cos(yaw))}
    var right:P {P(cos(yaw),-sin(yaw))}
    var floorOffset=0.016
    private(set) var stance=0.0
    var lowered:Double {stance*stance*(3-2*stance)}
    var eye:V {v(position,walkingBase+1.67+floorOffset-lowered*0.64+sin(bob*2)*0.023*(1-0.56*lowered)*min(1,length(velocity)/4))}
    var direction:V {v(forward*cos(pitch),sin(pitch))}
    var target:V {course.target(index,elapsed)}
    var damageWarning:Bool {lock>=1.55}
    mutating func turn(_ delta:P){
        yaw-=delta.x
        pitch=max(-1.4,min(1.4,pitch+delta.y))
    }
    mutating func advance(_ dt:Double,_ input:Controls,walking:WalkingKeys?=nil,until now:Double=0)->[Cue] {
        var cues=[Cue]()
        guard result == .playing else {return cues}
        remainder+=max(0,min(dt,0.25))
        pendingFire = pendingFire || input.fire
        // A held X is one request, including across a full cell or a
        // completed recharge. A released callback tap has its own latch.
        pendingReload = pendingReload || (input.reload && !reloadDown)
        reloadDown=input.reload
        while remainder+1e-10>=Self.step && result == .playing {
            remainder-=Self.step
            let tick=walking?.controls(input,ending:now-remainder,duration:Self.step,consume:true) ?? input
            update(tick,&cues)
            if reservedPulse && result == .playing {pendingReload=false}
            else {cancelTaps()}
        }
        return cues
    }
    // Resolve the fraction between the latest 120 Hz tick and the
    // display sample. Only the copy moves. It cannot emit footsteps,
    // fire a shot, deal damage or advance the authoritative clock.
    func view(_ input:Controls)->Run {
        guard result == .playing && remainder>1e-10 else {return self}
        let fraction=min(1,remainder/Self.step)
        var pose=self
        _=pose.move(input)
        let interpolated=position+(pose.position-position)*fraction
        pose.position=interpolated==position || world.clear(interpolated) ? interpolated:position
        pose.yaw=yaw+(pose.yaw-yaw)*fraction
        pose.pitch=pitch+(pose.pitch-pitch)*fraction
        pose.floorOffset=floorOffset+(pose.floorOffset-floorOffset)*fraction
        pose.zoom=zoom+(pose.zoom-zoom)*fraction
        pose.stance=stance+(pose.stance-stance)*fraction
        pose.sprinting=sprinting+(pose.sprinting-sprinting)*fraction
        pose.bob=bob+(pose.bob-bob)*fraction
        pose.elapsed+=remainder
        // Advance only continuous presentation. Ammo, firing and latch
        // events remain authoritative on the next completed step.
        pose.kick*=exp(-22*remainder)
        pose.flash=max(0,flash-remainder)
        pose.hurt=max(0,hurt-remainder)
        pose.cooldown=max(0,cooldown-remainder)
        pose.reload=max(0,reload-remainder)
        if !exploring {
            pose.updateClearance()
            pose.obstruction=obstruction+(pose.obstruction-obstruction)*fraction
            // A partial pose can warn about a new obstruction. Only
            // a confirmed physics step can release the safety.
            pose.barrelBlocked=barrelBlocked || pose.barrelBlocked
        }
        return pose
    }
    private mutating func move(_ input:Controls)->Double {
        let dt=Self.step
        let desiredZoom:Double=input.aim && reload<=0 && !barrelBlocked ? 1:0
        zoom+=(desiredZoom-zoom)*(1-exp(-dt*21))
        turn(input.look*(dt*(2.9-1.6*zoom)*(1+(input.aimScale-1)*zoom)))
        let requested=forward*input.move.y+right*input.move.x
        // The same continuous pose drives aiming, cover and incoming shots.
        stance=input.crouch ? min(1,stance+dt/0.20):max(0,stance-dt/0.24)
        let sprint=input.sprint && stance==0 && !input.crouch
        let walk=(sprint ? 7.3:4.6)*(1-zoom)+2.4*zoom
        let speed=walk+lowered*((2.15-0.75*zoom)-walk)
        let desired=requested/max(1,length(requested))*speed
        velocity+=(desired-velocity)*(1-exp(-dt*(length(desired)<0.01 ? 26:18)))
        if length_squared(velocity)<0.00001 {velocity = .zero}
        let before=position
        if let slide=world.perimeter.slide(position,velocity,dt) {
            if takeStep(slide.point) {position=slide.point;velocity=slide.velocity}
            else {velocity = .zero}
        } else {
            for axis in 0...1 where velocity[axis] != 0 {
                var next=position
                next[axis]+=velocity[axis]*dt
                if takeStep(next) {position=next} else {velocity[axis]=0}
            }
        }
        let rise=elevated.map {abs($0.local(position).x)>$0.kerb ? Streets.raised:0.05} ?? world.streetRise(position)
        floorOffset+=(rise-0.05-floorOffset)*(1-exp(-dt*20))
        let metres=distance(position,before)
        let running=sprint && !input.aim && !input.fire && !pendingFire && reload<=0 && cooldown<=0 && metres/dt>4.65
        sprinting+=((running ? 1.0:0.0)-sprinting)*(1-exp(-dt*(running ? 9:25)))
        bob+=metres*1.95*(1+0.38*lowered)
        return metres
    }
    private mutating func update(_ input:Controls,_ cues:inout [Cue]) {
        let dt=Self.step
        elapsed+=dt
        let previousEye=incoming==nil ? V.zero:eye
        let metres=move(input)
        strideDistance+=metres*(1+0.38*lowered)
        if strideDistance>=1.58 {
            strideDistance-=1.58
            // Alternate around the body centre, at the exact simulation
            // tick that crosses the stride threshold, including in Explore.
            let foot=position+right*(footIndex%2==0 ? -0.105:0.105)
            let gain=Float(min(1,0.31+metres/dt*0.095)*(1-0.36*lowered))
            cues.append(.step(elevated != nil ? .asphalt:world.footing(foot),footIndex,gain))
            footIndex=(footIndex+1)%6
        }
        if exploring {
            crossing.update(input.fire || pendingFire,buttonSide)
            if let waypoint,distance_squared(position,waypoint.point)<9,
               WalkPoint(self).reaches(waypoint.arrival) {self.waypoint=nil}
            return
        }
        // Use the authoritative eye after movement, never an old position
        // or a cached visibility result. Test all three muzzle probes in
        // the press direction even when the new view has cleared a wall.
        var pressPose:Run?
        if let aim=mouseAim, aim != P(yaw,pitch) {
            var press=self
            press.yaw=aim.x
            press.pitch=aim.y
            press.updateClearance()
            pressPose=press
        }
        updateClearance()
        time+=dt
        if time>=90-1e-8 {result = .timeout; cues.append(.failure); return}
        let now=elapsed
        coolMarks()
        bursts.removeAll{now-$0.time >= $0.duration}
        cooldown=cooldown<=dt+1e-10 ? 0:cooldown-dt
        kick*=exp(-dt*22); flash=max(0,flash-dt)
        scatter=max(0,scatter-dt)
        impact=max(0,impact-dt); hurt=max(0,hurt-dt)
        splashTime=max(0,splashTime-dt)
        advanceIncoming(previousEye,&cues)
        if result != .playing {return}
        grace=max(0,grace-dt)
        if reload>0 {
            reload=max(0,reload-dt)
            if reload<1e-8 {reload=0; ammo=12; cues.append(.ready)}
        }
        if (pendingReload || ammo==0) && ammo<12 && reload==0 {
            reload=Self.recharge; cues.append(.reload)
        }
        let dronePosition=target
        let clearBore = !(pressPose?.barrelBlocked ?? barrelBlocked)
        // Starting a new recharge cancels a cooldown reservation.
        // On the ready step, consume the pending edge below even though
        // there is no remaining recovery to carry into the next step.
        reservedPulse = reservedPulse && inTapWindow && clearBore
        if (input.fire || pendingFire) && cooldown<=0 && reload==0 && clearBore {
            ammo-=1; shots+=1; cooldown=Self.pulseInterval; flash=Self.flashDuration; kick=1
            // The camera may have turned into cover after the press.
            // Keep the original bore clearance for the launch transform.
            var shot=self
            if let press=pressPose {
                shot.yaw=press.yaw
                shot.pitch=press.pitch
                shot.obstruction=press.obstruction
            }
            let shotDirection=shot.direction
            beamStart=WeaponPose(shot).launch(eye,shotDirection,v(shot.right,0))
            cues.append(.pulse)
            surfaceHit=nil
            switch PulseTrace(eye,shotDirection,dronePosition) {
            case .drone(let point):
                hitPoint=point;beamEnd=point;scatter=0
                impact=0.19
                bursts.append(Breakup(self))
                if core>1 {
                    damage+=1
                    cues.append(.armour)
                    return
                }
                splits.append(time)
                damage=0; index+=1; lock=0; grace=0.65
                cues.append(.hit)
                if index==course.anchors.count {result = .clear; cues.append(.success)}
                return
            case .miss(let end):
                beamEnd=end
            case .surface(let strike):
                recordMark(strike,shotDirection)
                surfaceHit=strike
                beamEnd=strike.point
                scatter=0.145
                let range=distance(eye,beamEnd)
                if range<45 {cues.append(.scatter(strike.material,Float(1/(1+0.062*range))))}
            }
        }
        if grace>0 {return}
        // An occluded camera must never be charged through a gap below
        // eye level. A clear view over a planter can still mask the shield.
        if distance_squared(eye,dronePosition)<32*32 && canBeTargeted(from:dronePosition) {
            let previous=lock
            lock+=dt
            if previous<1.55 && damageWarning {cues.append(.warning)}
            if lock>=2.45 {
                incoming=Incoming(dronePosition,eye,elapsed)
                lock=0
                cues.append(.launch)
            }
        } else {lock=max(0,lock-dt*3)}
    }
}

func replayInput(_ run:inout Run)->Controls {
    let delta=run.target-run.eye
    let flat=P(delta.x,delta.z)
    let yaw=atan2(-flat.x,-flat.y), pitch=atan2(delta.y,length(flat))
    run.turn(P(run.yaw-yaw,pitch-run.pitch))
    if let move=run.passageMove {
        return Controls(move:move,aim:move == .zero,fire:move == .zero && run.zoom>0.8)
    }
    let close=length(flat)<(run.courseID==0 ? 11:17)
    return Controls(move:P(0,close ? 0:1),sprint:true,aim:close,fire:close && run.zoom>0.8)
}

private func checkPulseTrace() {
    // At each signal, put an artificial target just beyond the post.
    // Interchange the line through its centre and the line past its edge.
    for sign in [-1.0,1.0] {
        let post=Crossing.post(sign)
        let ground=world.survey.height(post)+world.streetRise(post)
        let start=v(post-Crossing.along*2.4,ground+1.49)
        let straight=v(Crossing.along,0)
        let hidden=start+straight*4
        let visible=hidden+v(Crossing.across*0.36,0)
        let edge=normalize(visible-start)
        precondition(world.unobstructed(start,visible) && !world.unobstructed(start,hidden))
        guard case .surface(let pole)=PulseTrace(start,straight,visible),
              case .drone(let hit)=PulseTrace(start,edge,hidden) else {
            fatalError("Signal post and exposed drone edge resolved in the wrong order")
        }
        precondition(pole.material == .metal && abs(distance(start,pole.point)-2.332)<0.002)
        let beside=v(Crossing.across*0.095,0)
        precondition(world.unobstructed(start+beside,hidden+beside))
        for side in [-1.0,1.0] {
            let face=Crossing.along*side
            for lens in 0..<3 {
                let h=ground+2.46+0.37*Double(lens)
                let light=world.contact(v(post+face,h),v(post,h))!
                precondition(light.material == .glass && distance(light.point,v(post+face*0.269,h))<0.001)
                // The dark 405 mm bezel stands 5 mm proud of the white surround.
                for (offset,depth) in [(0.19,0.251),(0.213,0.246)] {
                    let edge=post+Crossing.across*offset
                    let rim=world.contact(v(edge+face,h),v(edge,h))!
                    precondition(rim.material == .metal && distance(rim.point,v(edge+face*depth,h))<0.001)
                }
            }
        }
        precondition(abs(distance(hidden,hit)-PulseTrace.radius)<1e-8)
        precondition(distance(normalize(hit-start),edge)<1e-8)
        // The centre can be behind cover even when the front is exposed.
        let overlap=pole.point+straight*0.12
        guard case .drone(let front)=PulseTrace(start,straight,overlap) else {fatalError("Lost front hit")}
        precondition(distance(front,overlap-straight*PulseTrace.radius)<1e-8)
        let up=V(0,1,0)
        for offset in [0.4399,0.4401] {
            let target=start+up*4+v(Crossing.across*offset,0)
            precondition(confirmedHit(start,up,target)==(offset<PulseTrace.radius))
        }
        guard case .miss(let end)=PulseTrace(start,up,start+up*151) else {fatalError("Pulse range")}
        precondition(distance(end,start+up*150)<1e-8)
        precondition(!confirmedHit(start,up,start-up*4))
    }
    print("Validated both crossing posts, exposed drone edges, front hits, grazing misses and range")
}

private func checkMousePress() {
    // Reach a real line of sight on High Street, then compare exactly the
    // same turn before and after the click, including sub-tick delivery.
    var ready=Run()
    for _ in 0..<1200 {
        let input=replayInput(&ready)
        if input.fire {break}
        _=ready.advance(Run.step,input)
    }
    precondition(confirmedHit(ready.eye,ready.direction,ready.target))
    for hz in [30.0,52.7,60,120,144,240] {
        let drag=P(0.26,-0.36)
        var away=ready
        away.turn(drag)
        let look=away.direction
        precondition(!confirmedHit(away.eye,look,away.target))
        var hit=ready
        hit.mousePress()
        hit.turn(drag)
        away.mousePress()
        away.turn(-drag)
        repeat {
            _=hit.advance(1/hz,Controls())
            _=away.advance(1/hz,Controls())
            precondition(distance(hit.view(Controls()).direction,look)<1e-8)
        } while hit.shots==0 && hit.elapsed-ready.elapsed<0.1
        precondition(hit.shots==1 && hit.index==1 && hit.mouseAim==nil)
        precondition(hit.hitPoint==hit.beamEnd && hit.surfaceHit==nil)
        precondition(distance(normalize(hit.beamEnd-hit.eye),ready.direction)<0.001)
        precondition(away.shots==1 && away.index==0 && away.surfaceHit != nil)
        precondition(distance(normalize(away.beamEnd-away.eye),look)<0.001)
        _=hit.advance(0.18,Controls(fire:true))
        precondition(hit.shots==2 && distance(normalize(hit.beamEnd-hit.eye),look)<0.001)
    }
    // A real pulse leaves 0.04133 s after fourteen recovery ticks.
    // The following press must fire once on tick nineteen, never earlier.
    for rate in [30.0,52.7,60,120,144,240] {
        var next=ready
        next.turn(P(0,-0.43))
        _=next.advance(Run.step,Controls(fire:true))
        _=next.advance(14*Run.step,Controls())
        let press=next.direction
        next.mousePress()
        next.turn(P(0.35,0))
        var pulses=0
        while next.elapsed-ready.elapsed<0.4 {
            pulses+=next.advance(1/rate,Controls()).filter{$0 == .pulse}.count
            if next.elapsed-ready.elapsed<20*Run.step-1e-8 {precondition(next.shots==1)}
        }
        precondition(pulses==1 && next.shots==2 && !next.pendingFire && next.mouseAim==nil)
        precondition(distance(normalize(next.beamEnd-next.eye),press)<0.001)
    }
    var early=ready
    early.cooldown=Run.tapWindow+0.001
    early.mousePress()
    _=early.advance(0.1,Controls())
    precondition(early.shots==0 && !early.pendingFire)
    var repeated=ready
    repeated.cooldown=Run.tapWindow
    repeated.mousePress()
    _=repeated.advance(4*Run.step,Controls())
    precondition(repeated.shots==0 && repeated.pendingFire)
    repeated.mousePress()
    _=repeated.advance(Run.step,Controls())
    precondition(repeated.shots==1 && !repeated.pendingFire)
    var stopped=ready
    stopped.cooldown=Run.tapWindow
    stopped.mousePress()
    _=stopped.advance(Run.step,Controls())
    stopped.cancelTaps()
    _=stopped.advance(0.2,Controls())
    precondition(stopped.shots==0 && stopped.mouseAim==nil)
    var charging=ready
    charging.ammo=5
    charging.cooldown=Run.tapWindow
    charging.mousePress()
    _=charging.advance(Run.step,Controls(reload:true))
    precondition(!charging.pendingFire && charging.reload>0 && charging.shots==0)
    var corner=coverApproach(Bank.east-0.164,0.45)
    corner.cooldown=Run.tapWindow
    corner.mousePress()
    _=corner.advance(Run.step,Controls())
    corner.turn(P(.pi,0))
    _=corner.advance(0.2,Controls())
    precondition(corner.shots==0 && !corner.pendingFire)
    print("Validated late taps at 30–240 Hz, recovery timing, aim, pause, recharge and cover")
    var blocked=coverApproach(Bank.east-0.164,0.45)
    blocked.mousePress()
    blocked.turn(P(.pi,0))
    _=blocked.advance(Run.step,Controls())
    precondition(!blocked.barrelBlocked && blocked.shots==0 && blocked.mouseAim==nil)
    var cancelled=ready
    cancelled.mousePress()
    cancelled.cancelTaps()
    cancelled.turn(P(0,-0.4))
    _=cancelled.advance(Run.step,Controls(fire:true))
    precondition(cancelled.index==0 && cancelled.shots==1)
    print("Validated mouse press and drag ordering at 30–240 Hz, held fire, muzzle clearance and cancellation")
}

private func checkRechargePress() {
    // Exercise both the automatic empty-cell path and a manual swap.
    // The test advances the real timer through all 132 subtractions.
    for remaining in [0,5] {
        var game=Run()
        game.pitch = -0.65
        game.ammo=remaining
        let start=game.advance(Run.step,Controls(reload:remaining>0))
        precondition(start.contains(.reload) && game.reload==Run.recharge)
        for _ in 0..<126 {_=game.advance(Run.step,Controls())}
        var tooSoon=game
        tooSoon.mousePress()
        let early=tooSoon.advance(0.13,Controls())
        precondition(early.contains(.ready) && !early.contains(.pulse) && !tooSoon.pendingFire)
        _=game.advance(Run.step,Controls())
        precondition(abs(game.reload-Run.tapWindow)<1e-10)
        for rate in [30.0,52.7,60,120,144,240] {
            var next=game
            let direction=next.direction
            next.mousePress()
            next.turn(P(0.49,0.24))
            var events=[Cue]()
            while next.elapsed-game.elapsed<0.24 {
                events+=next.advance(1/rate,Controls())
                if next.reload>0 {precondition(next.shots==0 && next.pendingFire)}
            }
            precondition(events.filter{$0 == .ready || $0 == .pulse} == [.ready,.pulse])
            precondition(next.shots==1 && next.ammo==11 && !next.pendingFire && next.mouseAim==nil)
            precondition(abs(next.marks[0].time-game.elapsed-Run.tapWindow)<1e-9)
            precondition(distance(normalize(next.beamEnd-next.eye),direction)<0.001)
        }
        var interrupted=game
        interrupted.mousePress()
        _=interrupted.advance(Run.step,Controls())
        interrupted.cancelTaps()
        _=interrupted.advance(0.1,Controls())
        precondition(interrupted.shots==0 && interrupted.ammo==12 && interrupted.mouseAim==nil)
        var corner=coverApproach(Bank.east-0.164,0.45)
        corner.ammo=remaining
        corner.reload=game.reload
        corner.mousePress()
        _=corner.advance(Run.step,Controls())
        corner.turn(P(.pi,0))
        _=corner.advance(0.1,Controls())
        precondition(!corner.pendingFire && corner.shots==0 && corner.ammo==12)
    }
    print("Verified fresh taps on manual and empty-cell recharges at 30–240 Hz, first ready tick, aim, cover and pause")
}

private func checkReloadHold() {
    for rate in [10.0,30,52.7,60,120,144,240] {
        for remaining in [0,5,12] {
            var game=Run(), cues=[Cue]()
            game.ammo=remaining
            game.pitch = -0.65
            let held=Controls(fire:true,reload:true)
            // A full cell should fire immediately. A partial or empty
            // one should recharge once, then keep firing through the hold.
            while game.elapsed < (remaining==12 ? 0.41:1.51) {
                cues+=game.advance(1/rate,held)
            }
            let swaps=remaining==12 ? 0:1
            precondition(cues.filter{$0 == .reload}.count==swaps && cues.filter{$0 == .ready}.count==swaps)
            precondition(game.shots>=3 && game.ammo==12-game.shots && game.reload==0)
            _=game.advance(Run.step/2,Controls())
            let again=game.advance(Run.step,Controls(reload:true))
            precondition(again.contains(.reload))
        }
    }
    print("Verified single reload per hold through full, partial and empty cells at 10–240 Hz")
}

/// Actual automatic-fire cadence on the first two-layer Business Park
/// target. The same 19th tick can be either a destruction or a clean miss.
func checkConfirmation(_ capture:((Run,String)throws->Void)?=nil) rethrows {
    var shot=Run.challenge(4)
    shot.zoom=1
    let fire=Controls(aim:true,fire:true)
    let strike=shot.advance(Run.step,fire)
    precondition(strike.contains(.armour) && shot.confirmation?.core==false)
    try capture?(shot,"armour")
    for tick in 1...16 {
        _=shot.advance(Run.step,fire)
        precondition(shot.shots==1 && shot.confirmation != nil)
        if tick==6 {try capture?(shot,"settled")}
        if tick==12 {try capture?(shot,"fade")}
        if tick==16 {
            // The preview crosses the marker deadline before the next
            // simulation tick, without advancing shot or effect state.
            let pose=shot.advance(Run.step*0.5,fire)
            precondition(pose.isEmpty && shot.view(fire).confirmation==nil && shot.confirmation != nil)
            _=shot.advance(Run.step*0.5,fire)
        }
    }
    _=shot.advance(Run.step,fire)
    precondition(shot.confirmation==nil && shot.shots==1 && shot.impact>0)
    try capture?(shot,"clear")
    var miss=shot
    miss.pitch = -0.5
    let next=miss.advance(Run.step,fire)
    precondition(next.contains(.pulse) && miss.shots==2 && miss.index==0 && miss.core==1)
    precondition(miss.impact>0 && miss.confirmation==nil && miss.surfaceHit != nil)
    try capture?(miss,"miss")
    _=replayInput(&shot)
    let kill=shot.advance(Run.step,fire)
    precondition(kill.contains(.hit) && shot.shots==2 && shot.index==1 && shot.confirmation?.core==true)
    try capture?(shot,"core")
    print("Validated armour, fade, clean next-pulse miss and core confirmation at full fire rate")
}

func playtest(){
    checkConfirmation()
    checkPulseTrace()
    checkMousePress()
    checkRechargePress()
    checkReloadHold()
    precondition(Controls.stick(0.06,0.05,curve:1) == .zero)
    precondition(abs(length(Controls.stick(1,1,curve:1.55))-1)<0.0001)
    var quiet=Run(exploring:true)
    for _ in 0..<400 {_=quiet.advance(0.25,Controls(fire:true))}
    precondition(quiet.result == .playing && quiet.time==0 && quiet.ammo==12 && quiet.shield==100)
    var loss=Run()
    var events=[Cue]()
    for _ in 0..<60 {events+=loss.advance(0.25,Controls())}
    precondition(loss.result == .depleted && events.filter{$0 == .damage}.count==5 && events.contains(.warning))
    var timeout=Run()
    timeout.position=P(-71.16,-55.52)
    for _ in 0..<360 {_=timeout.advance(0.25,Controls())}
    precondition(timeout.result == .timeout && timeout.shield==100)
    var miss=Run()
    miss.pitch = -0.75
    for _ in 0..<8 {_=miss.advance(0.25,Controls(fire:true))}
    precondition(miss.shots==12 && miss.ammo==0 && miss.reload>0 && miss.index==0)
    for _ in 0..<5 {_=miss.advance(0.25,Controls())}
    precondition(miss.ammo==12 && miss.reload==0)
    var reference=P.zero
    for rate in [30,60,120,144] {
        var run=Run()
        var history=[Cue]()
        for frame in 0..<(rate*50) {
            if run.result != .playing {break}
            let input=replayInput(&run)
            history+=run.advance(1/Double(rate),input)
            precondition(world.clear(run.position))
            if frame==rate-1 {
                if rate==30 {reference=run.position}
                precondition(distance(run.position,reference)<0.1)
            }
        }
        print("Replay \(rate) Hz: \(run.index) drones, \(run.shots) shots, \(run.shield) shield, \(String(format:"%.2f",run.time)) s")
        precondition(CourseRecords.valid(run.splits,run.course,run.time))
        precondition(run.result == .clear && run.shots==6 && history.contains(.success) && history.contains{$0.left==true} && history.contains{$0.left==false})
    }
}

func checkWalkingKeys() {
    let keys=WalkingKeys(), step=Run.step, zero=Controls()
    func sample(_ end:Double,_ length:Double,_ consume:Bool=true)->P {
        keys.controls(zero,ending:end,duration:length,consume:consume).move
    }
    // Beyond 2^23 seconds of uptime, a round trip through host time
    // shortens the artificial opening tick by about half a nanosecond.
    let now=8_416_078.0
    var opening=Run.challenge(2)
    keys.change(2,true,at:now-0.75*step)
    keys.change(2,false,at:now-0.25*step)
    _=opening.advance(step,Controls(sprint:true),walking:keys,until:now)
    precondition(opening.elapsed==step && opening.remainder==0)
    precondition(distance(opening.velocity,opening.right*(0.5*7.3*(1-exp(-18*step))))<0.00001)
    keys.clear()
    let start=1000.0
    keys.change(13,true,at:start+step*0.25)
    keys.change(13,true,at:start+step*0.31)
    keys.change(13,false,at:start+step*0.75)
    for _ in 0..<2 {
        precondition(distance(sample(start+step/2,step/2,false),P(0,0.5))<1e-8)
    }
    precondition(distance(sample(start+step,step),P(0,0.5))<1e-8)
    precondition(sample(start+step*2,step) == .zero)
    keys.change(13,true,at:start+step*2)
    keys.change(2,true,at:start+step*2)
    keys.change(13,false,at:start+step*2.5)
    keys.change(2,false,at:start+step*2.5)
    precondition(distance(sample(start+step*3,step),normalize(P(1,1))*0.5)<1e-8)
    keys.change(0,true,at:start+step*3)
    let stick=Controls(move:P(1,0))
    precondition(keys.controls(stick,ending:start+step*4,duration:step,consume:true).move == .zero)
    keys.change(2,true,at:start+step*5)
    keys.clear()
    precondition(sample(start+step*6,step) == .zero)
    // The W tap fits between polls at 30 Hz. D overlaps it and is
    // followed by a reversal, all during a single stalled 100 ms frame.
    let events:[(Double,UInt16,Bool)]=[(0.004,13,true),(0.015,2,true),(0.022,13,false),
        (0.046,2,false),(0.049,0,true),(0.065,0,false)]
    var reference:Run?
    for rate in [10.0,30,52.7,60,120,144,240] {
        let taps=WalkingKeys()
        var game=Run(exploring:true), t=0.0, i=0
        while t<0.2 {
            let next=min(0.2,t+1/rate)
            while i<events.count && events[i].0<=next {
                let (time,key,down)=events[i]
                taps.change(key,down,at:start+time)
                i+=1
            }
            _=game.advance(next-t,zero,walking:taps,until:start+next)
            let preview=taps.controls(zero,ending:start+next,duration:game.remainder,consume:false)
            precondition(world.clear(game.view(preview).position))
            t=next
        }
        precondition(distance(game.position,spawn)>0.03 && game.shots==0)
        if let reference {
            precondition(distance(game.position,reference.position)<1e-8)
            precondition(distance(game.velocity,reference.velocity)<1e-8)
        } else {reference=game}
    }
    print("Validated timed WASD taps, overlaps, release, cancellation and partial steps from 10 to 240 Hz")
}

func checkViewMotion() {
    // At incommensurate refresh rates two and three physics steps used to
    // alternate on successive frames. A steady stick should turn at a
    // constant angular rate even when a frame contains no complete tick.
    for rate in [52.7,60,90,120,144,240] {
        let input=Controls(look:P(0.65,0))
        var run=Run(exploring:true)
        let start=run.yaw, dt=1/rate, angle=input.look.x*2.9*dt
        var shown=start, integer=start, original=0.0, residual=0.0
        for frame in 1...Int(rate*2) {
            _=run.advance(dt,input)
            let pose=run.view(input)
            original=max(original,abs(integer-run.yaw-angle))
            residual=max(residual,abs(shown-pose.yaw-angle))
            precondition(abs(pose.elapsed-Double(frame)*dt)<1e-8)
            precondition(abs(pose.yaw-(start-angle*Double(frame)))<1e-8)
            integer=run.yaw;shown=pose.yaw
        }
        precondition(residual<1e-8)
        print(String(format:"%.1f Hz steady pan, peak angular step error %.4f° to %.4f°",rate,original*180/Double.pi,residual*180/Double.pi))
    }
    var tap=Run()
    let half=Run.step*0.5, trigger=Controls(move:P(0,1),aim:true,fire:true)
    precondition(tap.advance(half,trigger).isEmpty)
    let preview=tap.view(trigger)
    precondition(preview.ammo==12 && preview.shots==0 && preview.flash==0 && preview.zoom>0)
    precondition(tap.elapsed==0 && tap.zoom==0 && tap.position==spawn && tap.pendingFire)
    let events=tap.advance(half,trigger)
    precondition(events.filter{$0 == .pulse}.count==1 && tap.shots==1 && tap.ammo==11)
    precondition(distance(preview.position,(spawn+tap.position)*0.5)<1e-8)
    var corner=coverApproach(Bank.east-0.164,0.45)
    _=corner.advance(half,trigger)
    precondition(corner.view(trigger).barrelBlocked && corner.shots==0)
    for _ in 0..<90 {
        _=corner.advance(1/52.7,trigger)
        let pose=corner.view(trigger)
        precondition(world.clear(pose.position) && pose.ammo==corner.ammo && pose.shots==corner.shots)
    }
}
