import GameController
import simd

/// Shared mapping for hardware and writable Apple controller snapshots.
extension Controls {
    static func gamepad(_ pad:GCExtendedGamepad?)->Controls {
        guard let pad else {return Controls()}
        let left=stick(pad.leftThumbstick.xAxis.value,pad.leftThumbstick.yAxis.value,curve:1.15)
        let right=stick(pad.rightThumbstick.xAxis.value,pad.rightThumbstick.yAxis.value,curve:1.65)
        return Controls(move:left,look:right,sprint:pad.leftThumbstickButton?.isPressed==true,
                        aim:pad.leftTrigger.isPressed,fire:pad.rightTrigger.isPressed,reload:pad.buttonX.isPressed)
    }
}

/// A test driver with access only to the gamepad. It cannot change the run,
/// snap the camera to a target, or move faster than the mapped stick limits.
final class ControllerReplay {
    private let controller=GCController.withExtendedGamepad()
    var pad:GCExtendedGamepad {controller.extendedGamepad!}
    func input(_ run:Run)->Controls {
        let delta=run.target-run.eye,flat=P(delta.x,delta.z)
        let yaw=atan2(dot(flat,run.right),dot(flat,run.forward))
        let pitch=atan2(delta.y,length(flat))-run.pitch
        let close=length(flat)<(run.courseID==0 ? 11:17)
        let offset=P(yaw,pitch)
        // Proportional steering with the same acceleration curve and
        // radial dead zone a physical thumbstick passes through.
        let error=length(offset)
        let radius=min(1,0.13+0.87*pow(error*8.6,1/1.65))
        let steering=error>0.0001 ? offset*(radius/error):P.zero
        pad.rightThumbstick.setValueForXAxis(Float(steering.x),yAxis:Float(steering.y))
        pad.leftThumbstick.setValueForXAxis(0,yAxis:close || abs(yaw)>0.42 ? 0:1)
        pad.leftThumbstickButton?.setValue(close ? 0:1)
        pad.leftTrigger.setValue(close ? 1:0)
        pad.rightTrigger.setValue(close && run.zoom>0.8 && error<0.028 ? 1:0)
        return Controls.gamepad(pad)
    }
}

func checkController() {
    let driver=ControllerReplay(),pad=driver.pad
    pad.leftThumbstick.setValueForXAxis(0.06,yAxis:0.03)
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
    case start, switchMode, pause, openMap, cancel, travel, mark, previous, next, courseLeft, courseRight
}

/// Resolve menu edges before applying movement. Holding A across a resume
/// or D-pad up across opening the map must not trigger a second action.
struct PadNavigation {
    private var held=Set<PadAction>()
    mutating func poll(_ pad:GCExtendedGamepad?,running:Bool,mapOpen:Bool)->PadAction? {
        guard let pad else {held.removeAll();return nil}
        var down=Set<PadAction>()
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
            if pressed.contains(.courseLeft) {return .courseLeft}
            if pressed.contains(.courseRight) {return .courseRight}
            if pressed.contains(.switchMode) {return .switchMode}
            return pressed.contains(.start) ? .start:nil
        }
        if pressed.contains(.pause) {return .pause}
        if mapOpen {
            if pressed.contains(.cancel) {return .cancel}
            if pressed.contains(.start) {return .travel}
            if pressed.contains(.mark) {return .mark}
            if pressed.contains(.previous) {return .previous}
            if pressed.contains(.next) {return .next}
        } else if pressed.contains(.previous) {return .openMap}
        return nil
    }
}

func checkPadNavigation() {
    let source=GCController.withExtendedGamepad(),pad=source.extendedGamepad!
    var nav=PadNavigation()
    func action(_ running:Bool,_ map:Bool)->PadAction? {
        nav.poll(pad,running:running,mapOpen:map)
    }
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
