import CoreHaptics
import GameController
import QuartzCore

/// Pick one envelope per display poll. A shot that hits a drone has its
/// own follow-through, and losing shield overrides any simultaneous shot.
enum Rumble:CaseIterable {
    case shot, armour, kill, reload, ready, warning, damage, release, seated

    static func feedback(_ events:[Cue],_ previous:Double=0,_ remaining:Double=0)->Self? {
        if events.contains(.damage) {return .damage}
        if events.contains(.hit) {return .kill}
        if events.contains(.armour) {return .armour}
        if events.contains(.pulse) {return .shot}
        if events.contains(.warning) {return .warning}
        if events.contains(.reload) {return .reload}
        if events.contains(.ready) {return .ready}
        // Crossings follow the simulated timer, so pausing also pauses
        // the haptics. Combat and shield warnings always take priority.
        for (t,effect) in [(WeaponPose.unlatch,Self.release),(WeaponPose.reseat,Self.seated)] {
            let at=Run.recharge*(1-t)
            if previous>at && remaining<=at {return effect}
        }
        return nil
    }

    func pattern() throws ->CHHapticPattern {
        func beat(_ start:Double,_ duration:Double,_ strength:Float,_ edge:Float)->CHHapticEvent {
            CHHapticEvent(eventType:.hapticContinuous,parameters:[
                CHHapticEventParameter(parameterID:.hapticIntensity,value:strength),
                CHHapticEventParameter(parameterID:.hapticSharpness,value:edge)
            ],relativeTime:start,duration:duration)
        }
        let beats:[CHHapticEvent]
        switch self {
        case .shot: beats=[beat(0,0.041,0.52,0.82)]
        case .armour: beats=[beat(0,0.041,0.52,0.82),beat(0.066,0.03,0.32,1)]
        case .kill: beats=[beat(0,0.041,0.52,0.82),beat(0.055,0.071,0.44,0.23)]
        case .release: beats=[beat(0,0.022,0.21,0.97)]
        case .seated: beats=[beat(0,0.044,0.37,0.43)]
        case .reload: beats=[beat(0,0.055,0.24,0.22)]
        case .ready: beats=[beat(0,0.028,0.3,0.94)]
        case .warning: beats=[beat(0,0.035,0.2,0.55),beat(0.11,0.035,0.2,0.55)]
        case .damage: beats=[beat(0,0.078,0.91,0.32),beat(0.078,0.104,0.43,0.11)]
        }
        return try CHHapticPattern(events:beats,parameters:[])
    }

    static func check() throws {
        for effect in allCases {
            let duration=try effect.pattern().duration
            precondition(duration>0 && duration<0.2)
            if effect != .damage {precondition(duration<Run.pulseInterval)}
        }
        precondition(feedback([.step(.asphalt,0,1),.launch])==nil)
        precondition(feedback([.ready,.pulse,.armour]) == .armour)
        precondition(feedback([.damage,.pulse,.hit]) == .damage)
        var shot=chargedRun()
        precondition(feedback(shot.advance(Run.step,Controls(fire:true))) == .kill)
        var blocked=coverApproach(Bank.east-0.164,0.45)
        precondition(feedback(blocked.advance(Run.step,Controls(fire:true)))==nil)
        for hz in [10.0,30,52.7,60,120,144,240] {
            var run=Run(), clicks=[Rumble]()
            run.ammo=3
            for i in 0...Int(hz*1.35) {
                let previous=run.reload
                let events=run.advance(1/hz,Controls(reload:i==0))
                if let feedback=feedback(events,previous,run.reload) {clicks.append(feedback)}
            }
            precondition(clicks == [.reload,.release,.seated,.ready])
        }
        precondition(feedback([.warning],0.84,0.8) == .warning)
        precondition(feedback([.damage],0.44,0.4) == .damage)
        let virtual=GCController.withExtendedGamepad()
        let rumble=ControllerRumble()
        precondition(virtual.haptics==nil)
        rumble.bind(virtual)
        rumble.play([.damage])
        rumble.bind(nil)
        print("Verified nine controller patterns, latch timing at 10–240 Hz, cue priority and blocked trigger silence")
    }
}

/// All engine calls, including synchronous startup, stay off the frame
/// thread. Packet deadlines prevent a slow connection from replaying old hits.
final class ControllerRumble {
    static let preference="Thame.disableVibration"
    private weak var device:GCController?
    private var bound=false
    private let queue=DispatchQueue(label:"Thame.controller.feedback",qos:.userInteractive)
    private var engine:CHHapticEngine?
    private var players=[Rumble:CHHapticPatternPlayer]()

    func bind(_ controller:GCController?,finish:Bool=false) {
        guard device !== controller || (controller==nil && bound) else {return}
        device=controller
        let haptics=controller?.haptics
        bound=haptics != nil
        queue.async { [self] in
            if finish,let current=engine {
                // A results screen may start on the very tick of the last hit.
                // A retry can bind another engine while this deadline is pending.
                queue.asyncAfter(deadline:.now()+0.20) { [self] in
                    if engine === current {stop()}
                }
                return
            }
            stop()
            guard let haptics,let next=haptics.createEngine(withLocality:.default) else {return}
            engine=next
            next.playsHapticsOnly=true
            next.resetHandler={ [weak self,weak next] in self?.invalidate(next) }
            next.stoppedHandler={ [weak self,weak next] _ in self?.invalidate(next) }
            prepare(next)
        }
    }

    private func invalidate(_ source:CHHapticEngine?) {
        queue.async { [weak self] in
            guard let self,let source,self.engine === source else {return}
            self.players.removeAll()
        }
    }
    private func prepare(_ current:CHHapticEngine) {
        do {
            try current.start()
            for effect in Rumble.allCases {
                players[effect]=try current.makePlayer(with:effect.pattern())
            }
        } catch {stop()}
    }
    private func stop() {
        players.removeAll()
        engine?.stop(completionHandler:nil)
        engine=nil
    }
    func play(_ events:[Cue],_ previous:Double=0,_ remaining:Double=0) {
        guard bound,let effect=Rumble.feedback(events,previous,remaining) else {return}
        let deadline=CACurrentMediaTime()+0.065
        queue.async { [self] in
            guard let engine else {return}
            if players.isEmpty {prepare(engine)}
            guard CACurrentMediaTime()<deadline else {return}
            do {try players[effect]?.start(atTime:CHHapticTimeImmediate)}
            catch {players.removeAll()}
        }
    }
}
