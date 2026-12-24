import GameController
import simd

/// Shared mapping for hardware and writable Apple controller snapshots.
extension Controls {
    static func gamepad(_ pad:GCExtendedGamepad?,settings:AimSettings=AimSettings())->Controls {
        guard let pad else {return Controls()}
        let left=stick(pad.leftThumbstick.xAxis.value,pad.leftThumbstick.yAxis.value,curve:1.15)
        let right=settings.stick(pad.rightThumbstick.xAxis.value,pad.rightThumbstick.yAxis.value)
        return Controls(move:left,look:right,sprint:pad.leftThumbstickButton?.isPressed==true,
                        aim:pad.leftTrigger.isPressed,fire:pad.rightTrigger.isPressed,reload:pad.buttonX.isPressed,crouch:pad.leftShoulder.isPressed,aimScale:settings.aimed)
    }
}

/// The default GameController handler queue and the game's polls both run
/// on main. Keep one edge per action until a poll, even if release has
/// already reached the device. A polled hold can precede its callback.
final class CombatButton {
    private weak var button:GCControllerButtonInput?
    private var polledDown=false, pending=false
    private(set) var changes=0

    init(_ input:GCControllerButtonInput) {
        button=input
        input.pressedChangedHandler={ [weak self] _,_,down in
            guard let self else {return}
            self.changes+=1
            if !down {self.polledDown=false}
            else if !self.polledDown {self.pending=true}
        }
    }
    deinit {button?.pressedChangedHandler=nil}

    func take(held:Bool,releasedOnly:Bool=true)->Bool {
        if held {polledDown=true}
        defer {pending=false}
        return pending && (!held || !releasedOnly)
    }
}

/// A new controller or a break in play ends the lifetime of both handlers.
/// Old queued callbacks hold only weak references to the retired buttons.
final class CombatTaps {
    private weak var pad:GCExtendedGamepad?
    private var trigger:CombatButton?, reload:CombatButton?
    private var firing=false

    func bind(_ next:GCExtendedGamepad?) {
        guard next !== pad || (next==nil && trigger != nil) else {return}
        firing=false
        trigger=nil
        reload=nil
        pad=next
        if let next {
            trigger=CombatButton(next.rightTrigger)
            reload=CombatButton(next.buttonX)
        }
    }
    func apply(_ input:Controls,to run:inout Run) {
        let tap=trigger?.take(held:input.fire)==true
        if tap || (input.fire && !firing) {run.triggerPress()}
        firing=input.fire
        // A release and a second X press may both arrive between two
        // held polls. The callback then supplies the otherwise hidden edge.
        if reload?.take(held:input.reload,releasedOnly:false)==true {run.pendingReload=true}
    }

    static func check() {
        let device=GCController.withExtendedGamepad(), taps=CombatTaps()
        let pad=device.extendedGamepad!
        var game=Run()
        taps.bind(pad)
        func drain(_ count:Int) {
            let end=Date().addingTimeInterval(0.5)
            while taps.trigger!.changes+taps.reload!.changes<count && Date()<end {
                _=RunLoop.main.run(mode:.default,before:Date().addingTimeInterval(0.002))
            }
            precondition(taps.trigger!.changes+taps.reload!.changes==count)
        }
        func poll(_ dt:Double)->[Cue] {
            let controls=Controls.gamepad(pad)
            taps.apply(controls,to:&game)
            return game.advance(dt,controls)
        }
        // Both edges occur between polls. A fractional tick must not
        // discard the shot or turn the tap into a sustained burst.
        pad.rightTrigger.setValue(1);pad.rightTrigger.setValue(0)
        drain(2)
        precondition(!pad.rightTrigger.isPressed && poll(Run.step/2).isEmpty)
        precondition(poll(Run.step/2).contains(.pulse))
        _=poll(0.2)
        precondition(game.shots==1 && game.ammo==11)
        pad.buttonX.setValue(1);pad.buttonX.setValue(0)
        drain(4)
        precondition(!pad.buttonX.isPressed && poll(Run.step).contains(.reload))
        // Poll a hold before its asynchronous edge callback. A late
        // release must not create another shot after the cooldown.
        game=Run()
        pad.rightTrigger.setValue(1)
        precondition(poll(0.2).filter{$0 == .pulse}.count==2)
        pad.rightTrigger.setValue(0)
        drain(6)
        _=poll(0.2)
        precondition(game.shots==2)
        // A tap denied at a corner expires on the next physics step.
        game=coverApproach(Bank.east-0.164,0.45)
        pad.rightTrigger.setValue(1);pad.rightTrigger.setValue(0)
        drain(8)
        _=poll(Run.step)
        precondition(game.barrelBlocked && game.shots==0 && !game.pendingFire)
        // Drop queued callbacks across pause and reattachment.
        pad.rightTrigger.setValue(1);pad.rightTrigger.setValue(0)
        taps.bind(nil)
        precondition(pad.rightTrigger.pressedChangedHandler==nil && pad.buttonX.pressedChangedHandler==nil)
        taps.bind(pad)
        pad.buttonX.setValue(1);pad.buttonX.setValue(0)
        drain(2)
        game=Run()
        _=poll(Run.step)
        precondition(game.shots==0)
        taps.bind(nil)
        // A short tap during the last five recovery ticks survives a
        // released poll. Holding then releasing cannot queue a third shot.
        taps.bind(pad)
        game=Run()
        game.cooldown=Run.tapWindow
        pad.rightTrigger.setValue(1);pad.rightTrigger.setValue(0)
        drain(2)
        _=poll(4*Run.step)
        precondition(game.shots==0 && game.pendingFire)
        _=poll(Run.step)
        precondition(game.shots==1 && !game.pendingFire)
        pad.rightTrigger.setValue(1)
        drain(3)
        _=poll(19*Run.step)
        _=poll(15*Run.step)
        pad.rightTrigger.setValue(0)
        drain(4)
        _=poll(0.1)
        precondition(game.shots==2 && !game.pendingFire)
        pad.rightTrigger.setValue(1)
        drain(5)
        game.cooldown=Run.tapWindow
        _=poll(Run.step)
        pad.rightTrigger.setValue(0)
        drain(6)
        _=poll(0.1)
        precondition(game.shots==3 && !game.pendingFire)
        taps.bind(nil)
        // A released tap, delivered solely by the callback, survives a
        // fractional frame and four more ticks on an empty battery.
        game=Run()
        game.ammo=0
        game.reload=Run.tapWindow
        taps.bind(pad)
        pad.rightTrigger.setValue(1);pad.rightTrigger.setValue(0)
        drain(2)
        _=poll(Run.step/2)
        _=poll(3.5*Run.step)
        precondition(game.pendingFire && game.shots==0 && !pad.rightTrigger.isPressed)
        let ready=poll(Run.step)
        precondition(ready.filter{$0 == .ready || $0 == .pulse} == [.ready,.pulse])
        _=poll(0.2)
        precondition(game.shots==1 && game.ammo==11 && !game.pendingFire)
        // Releasing an older hold in the same window cannot reserve fire.
        game=Run()
        game.ammo=0
        game.reload=Run.tapWindow+Run.step
        pad.rightTrigger.setValue(1)
        drain(3)
        _=poll(Run.step)
        pad.rightTrigger.setValue(0)
        drain(4)
        _=poll(0.2)
        precondition(game.shots==0 && !game.pendingFire && game.ammo==12)
        taps.bind(nil)
        // A held X must not recharge a second time when the trigger
        // fires on the ready tick. Then release and press between polls.
        game=Run()
        game.ammo=3
        taps.bind(pad)
        pad.buttonX.setValue(1)
        pad.rightTrigger.setValue(1)
        drain(2)
        precondition(poll(Run.step/2).isEmpty)
        precondition(poll(Run.step/2).contains(.reload))
        for _ in 0..<6 {_=poll(0.2)}
        precondition(game.shots==1 && game.ammo==11 && game.reload==0)
        pad.buttonX.setValue(0);pad.buttonX.setValue(1)
        drain(4)
        precondition(poll(Run.step).contains(.reload))
        pad.buttonX.setValue(0);pad.rightTrigger.setValue(0)
        drain(6)
        taps.bind(nil)
        print("Verified held controller reload, continuous fire and rapid X re-press")
        // An Explore trigger tap operates the local button, with no shot.
        game=Pelican.approach(-1)
        taps.bind(pad)
        pad.rightTrigger.setValue(1);pad.rightTrigger.setValue(0)
        drain(2)
        _=poll(Run.step/2)
        precondition(game.pendingFire && game.crossing.tick==0)
        _=poll(Run.step/2)
        precondition(game.crossing.tick==1 && game.shots==0 && game.crossing.side == -1)
        taps.bind(nil)
        print("Validated gamepad taps between polls, held trigger, corner denial, crossing request and handler lifetime")
    }
}

/// A test driver with access only to the gamepad. It cannot change the run,
/// snap the camera to a target, or move faster than the mapped stick limits.
final class ControllerReplay {
    private let controller=GCController.withExtendedGamepad()
    var pad:GCExtendedGamepad {controller.extendedGamepad!}
    private(set) var sentTaps=0
    private var requestedSwap=false
    private(set) var swapTap=false
    // Send this edge after the simulation has advanced. The tap reaches
    // the next poll while the recorded number of recovery steps remains.
    func tapBeforeLatch(_ run:Run) {
        guard requestedSwap && !swapTap && run.reload>0 && run.reload<=Run.tapWindow+1e-10 else {return}
        swapTap=true
        tap()
    }
    private func tap() {
        pad.rightTrigger.setValue(1)
        pad.rightTrigger.setValue(0)
        sentTaps+=1
    }
    private var launchTime = -1.0, escape=P.zero
    func input(_ run:Run,tapOnly:Bool=false,early:Bool=false,rechargeTap:Bool=false)->Controls {
        let delta=run.target-run.eye,flat=P(delta.x,delta.z)
        let yaw=atan2(dot(flat,run.right),dot(flat,run.forward))
        let pitch=atan2(delta.y,length(flat))-run.pitch
        let passage=run.passageMove
        let close=passage.map{$0 == .zero} ?? (length(flat)<(run.courseID==0 ? 11:17))
        let offset=P(yaw,pitch)
        // Proportional steering with the same acceleration curve and
        // radial dead zone a physical thumbstick passes through.
        let error=length(offset)
        let radius=min(1,0.13+0.87*pow(error*8.6,1/1.65))
        let steering=error>0.0001 ? offset*(radius/error):P.zero
        pad.rightThumbstick.setValueForXAxis(Float(steering.x),yAxis:Float(steering.y))
        let dodgeCentre=run.course.garden ? Crescent.centre:run.course.pitch?.centre
        if let passage {
            pad.leftThumbstick.setValueForXAxis(Float(passage.x),yAxis:Float(passage.y))
        } else if let centre=dodgeCentre,let bolt=run.incoming,bolt.travel(run.elapsed)<bolt.range+2 {
            // Strafe toward open ground on the visible pulse. Hold the same
            // world direction even when tracking the next drone mid-turn.
            if launchTime != bolt.launched {
                launchTime=bolt.launched
                let normal=P(-bolt.direction.z,bolt.direction.x)
                let side=length_squared(normal)>1e-10 ? normalize(normal):run.right
                escape=dot(side,centre-run.position)>0 ? side:-side
            }
            pad.leftThumbstick.setValueForXAxis(Float(dot(escape,run.right)),yAxis:Float(dot(escape,run.forward)))
        } else {
            pad.leftThumbstick.setValueForXAxis(0,yAxis:close || abs(yaw)>0.42 ? 0:1)
        }
        let sprint:Bool
        if run.course.market && run.index>0 {
            // Release sprint before the turn. Braking and aim settling
            // still go through the ordinary fixed-step movement controls.
            sprint=distance(run.position,run.course.anchors[run.index-1])>2.25
        } else {sprint = !close && passage==nil}
        pad.leftThumbstickButton?.setValue(sprint ? 1:0)
        pad.leftTrigger.setValue(close ? 1:0)
        let aligned=close && run.zoom>0.8 && error<(run.course.garden ? 0.014:0.028)
        if tapOnly {
            let input=Controls.gamepad(pad)
            precondition(!input.fire)
            // Start the manual swap while tracking a target. Both X
            // and the subsequent trigger press pass through callbacks.
            if rechargeTap && aligned && run.shots>0 && !requestedSwap {
                requestedSwap=true
                pad.buttonX.setValue(1);pad.buttonX.setValue(0)
                return input
            }
            let normal=aligned && run.cooldown<=(early ? Run.tapWindow:0) && run.ammo>0 && run.reload<=0
            // Do not send an ordinary trigger edge between pressing X
            // and the simulation starting the swap on its next step.
            let waitingForSwap=requestedSwap && !swapTap
            if normal && !waitingForSwap && !run.pendingFire {
                // Both edges occur after this poll, before the next one.
                // Only the asynchronous handler can carry the shot over.
                tap()
            }
            return input
        }
        pad.rightTrigger.setValue(aligned ? 1:0)
        return Controls.gamepad(pad)
    }
}

func checkController() {
    CombatTaps.check()
    let driver=ControllerReplay(),pad=driver.pad
    pad.leftThumbstick.setValueForXAxis(0.06,yAxis:0.03)
    pad.leftShoulder.setValue(1)
    precondition(Controls.gamepad(pad).crouch)
    pad.leftShoulder.setValue(0)
    precondition(!Controls.gamepad(pad).crouch)
    pad.rightThumbstick.setValueForXAxis(-0.02,yAxis:0.11)
    let rest=Controls.gamepad(pad)
    precondition(rest.move == .zero && rest.look == .zero && !rest.fire && !rest.aim)
    pad.leftThumbstick.setValueForXAxis(-0.6,yAxis:0.8)
    pad.rightThumbstick.setValueForXAxis(0.8,yAxis:-0.6)
    pad.leftThumbstickButton?.setValue(1)
    pad.buttonX.setValue(1)
    let action=Controls.gamepad(pad)
    precondition(distance(action.move,P(-0.6,0.8))<0.0001 && distance(action.look,P(0.8,-0.6))<0.0001)
    precondition(action.reload && action.sprint && !action.aim && !action.fire)
    var partial=Run()
    partial.ammo=5
    precondition(partial.advance(1.0/60,action).contains(.reload))
    pad.buttonX.setValue(0)
    for hz in [30,60,120,144] {
        var run=Run()
        run.yaw+=0.71
        run.pitch = -0.22
        var sprint=false, aim=false
        for _ in 0..<(hz*40) {
            let input=driver.input(run)
            _=run.advance(1/Double(hz),input)
            sprint=sprint || run.sprinting>0.7
            aim=aim || run.zoom>0.8
            if run.result != .playing {break}
        }
        print("Controller snapshot at \(hz) Hz, \(run.index) drones in \(run.shots) shots, \(run.shield) shield, \(String(format:"%.2f",run.elapsed)) s")
        precondition(run.result == .clear && run.shots==6 && sprint && aim)
    }
}

enum PadAction:Hashable {
    case start, switchMode, pause, vibration, openMap, cancel, travel, mark, clearMark, previous, next, courseLeft, courseRight, photo
}

/// Resolve menu edges before applying movement. Holding A across a resume
/// or D-pad up across opening the map must not trigger a second action.
struct PadNavigation {
    private var held=Set<PadAction>()
    mutating func poll(_ pad:GCExtendedGamepad?,running:Bool,mapOpen:Bool,editing:Bool=false)->PadAction? {
        guard let pad else {held.removeAll();return nil}
        var down=Set<PadAction>()
        if pad.rightShoulder.isPressed {down.insert(.vibration)}
        if pad.buttonX.isPressed {down.insert(.mark)}
        if pad.buttonA.isPressed {down.insert(.start)}
        if pad.buttonY.isPressed {down.insert(.switchMode)}
        if pad.buttonMenu.isPressed {down.insert(.pause)}
        if pad.buttonB.isPressed {down.insert(.cancel)}
        if pad.dpad.up.isPressed {down.insert(.previous)}
        if pad.dpad.down.isPressed {down.insert(.next)}
        if pad.dpad.left.isPressed {down.insert(.courseLeft)}
        if pad.dpad.right.isPressed {down.insert(.courseRight)}
        let pressed=down.subtracting(held)
        held=down
        if !running {
            if pressed.contains(.cancel) {return .cancel}
            if pressed.contains(.mark) {return .mark}
            if editing {
                if pressed.contains(.pause) {return .pause}
                if pressed.contains(.previous) {return .previous}
                if pressed.contains(.next) {return .next}
            }
            if pressed.contains(.courseLeft) {return .courseLeft}
            if pressed.contains(.courseRight) {return .courseRight}
            if pressed.contains(.switchMode) {return .switchMode}
            if pressed.contains(.vibration) {return .vibration}
            return pressed.contains(.start) ? .start:nil
        }
        if pressed.contains(.pause) {return .pause}
        if mapOpen {
            if pressed.contains(.cancel) {return .cancel}
            if pressed.contains(.start) {return .travel}
            if pressed.contains(.switchMode) {return .clearMark}
            if pressed.contains(.mark) {return .mark}
            if pressed.contains(.previous) {return .previous}
            if pressed.contains(.next) {return .next}
        } else if pressed.contains(.previous) {return .openMap}
        else if pressed.contains(.next) {return .photo}
        return nil
    }
}

func checkPadNavigation() {
    let source=GCController.withExtendedGamepad(),pad=source.extendedGamepad!
    var nav=PadNavigation()
    func action(_ running:Bool,_ map:Bool)->PadAction? {
        nav.poll(pad,running:running,mapOpen:map)
    }
    pad.rightShoulder.setValue(1)
    precondition(action(false,false) == .vibration && action(false,false)==nil)
    pad.rightShoulder.setValue(0)
    precondition(action(false,false)==nil)
    pad.rightShoulder.setValue(1)
    precondition(action(true,false)==nil && action(false,false)==nil)
    pad.rightShoulder.setValue(0)
    pad.buttonY.setValue(1)
    precondition(action(true,true) == .clearMark && action(true,true)==nil)
    pad.buttonY.setValue(0)
    pad.buttonX.setValue(1)
    precondition(action(true,true) == .mark && action(true,true)==nil && action(true,false)==nil)
    pad.buttonX.setValue(0)
    precondition(action(true,false)==nil)
    pad.dpad.setValueForXAxis(1,yAxis:0)
    precondition(action(false,false) == .courseRight && action(false,false)==nil)
    pad.dpad.setValueForXAxis(-1,yAxis:0)
    precondition(action(false,false) == .courseLeft && action(true,false)==nil)
    pad.dpad.setValueForXAxis(0,yAxis:0)
    pad.buttonB.setValue(1)
    precondition(action(false,false) == .cancel)
    pad.buttonB.setValue(0)
    pad.buttonY.setValue(1)
    precondition(action(false,false) == .switchMode)
    pad.buttonY.setValue(0)
    pad.dpad.setValueForXAxis(0,yAxis:1)
    precondition(action(true,false) == .openMap && action(true,true)==nil)
    pad.dpad.setValueForXAxis(0,yAxis:-1)
    precondition(action(true,true) == .next && action(true,true)==nil)
    pad.dpad.setValueForXAxis(0,yAxis:1)
    precondition(action(true,true) == .previous)
    pad.buttonA.setValue(1)
    precondition(action(true,true) == .travel && action(true,false)==nil)
    pad.buttonA.setValue(0)
    pad.dpad.setValueForXAxis(0,yAxis:0)
    pad.buttonB.setValue(1)
    precondition(action(true,true) == .cancel)
    pad.buttonMenu.setValue(1)
    pad.buttonA.setValue(1)
    precondition(action(true,false) == .pause && action(false,false)==nil)
    pad.buttonA.setValue(0)
    precondition(action(false,false)==nil)
    pad.buttonA.setValue(1)
    precondition(action(false,false) == .start)
    precondition(nav.poll(nil,running:true,mapOpen:false)==nil)
    print("Validated gamepad mode, map, selection, cancel, travel, pause, resume and held buttons")
}
