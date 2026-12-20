import Cocoa
import SceneKit
import GameController

final class Game: SCNView {
    private var keys=Set<UInt16>()
    private var run=Run()
    private var captured=false, firing=false, aiming=false, running=false
    private var previousA=false, previousY=false, previousMenu=false
    private var last=CACurrentMediaTime(), streetUpdate=0.0
    private let hud=HUD()
    private let sounds=Soundscape()

    override var acceptsFirstResponder:Bool {true}
    func setup(){
        scene=world.scene; pointOfView=camera; antialiasingMode = .multisampling2X
        preferredFramesPerSecond=60; isPlaying=true; rendersContinuously=true
        hud.frame=bounds; hud.autoresizingMask=[.width,.height]; addSubview(hud)
        let timer=Timer(timeInterval:Run.step,repeats:true){[weak self] _ in self?.tick()}
        RunLoop.main.add(timer,forMode:.common)
    }
    func capture(_ on:Bool){
        guard captured != on else {return}
        captured=on
        CGAssociateMouseAndMouseCursorPosition(on ? 0:1)
        if on {NSCursor.hide()} else {NSCursor.unhide(); keys.removeAll(); firing=false; aiming=false}
    }
    private var prevUp=false, prevDown=false, prevB=false
    func toggleMap(travel:Bool=false){
        guard running && run.exploring else {return}
        if travel && hud.mapOpen {run.travel(to:hud.selection);streetUpdate=0}
        hud.mapOpen.toggle()
        keys.removeAll();firing=false;aiming=false;run.velocity = .zero
        hud.state=run;hud.needsDisplay=true
    }
    func selectStop(_ delta:Int){
        hud.selection=(hud.selection+viewpoints.count+delta)%viewpoints.count
        hud.needsDisplay=true
    }
    func pause(){
        hud.mapOpen=false
        running=false; capture(false)
        hud.running=false; hud.state=run; hud.needsDisplay=true
    }
    func start(explore:Bool){
        if explore != run.exploring || run.result != .playing {
            run=Run(exploring:explore)
            streetUpdate=0
        }
        last=CACurrentMediaTime()
        running=true; capture(true)
    }
    override func keyDown(with e:NSEvent){
        if e.keyCode==46 && !e.isARepeat {toggleMap();return}
        if hud.mapOpen {
            switch e.keyCode {
            case 126: selectStop(-1)
            case 125: selectStop(1)
            case 36: toggleMap(travel:true)
            case 53: toggleMap()
            default: break
            }
            return
        }
        if e.keyCode==53 {pause();return}
        if e.keyCode==36 && !running {start(explore:run.exploring);return}
        if e.keyCode==14 && !running && !e.isARepeat {start(explore:!run.exploring);return}
        if running {
            keys.insert(e.keyCode)
            if e.keyCode==15 {run.pendingReload=true}
        }
    }
    override func keyUp(with e:NSEvent){keys.remove(e.keyCode)}
    override func mouseMoved(with e:NSEvent){
        guard captured && !hud.mapOpen else {return}
        run.turn(P(e.deltaX,-e.deltaY)*(0.0022-0.0012*run.zoom))
    }
    override func mouseDragged(with e:NSEvent){mouseMoved(with:e)}
    override func rightMouseDragged(with e:NSEvent){mouseMoved(with:e)}
    override func mouseDown(with e:NSEvent){
        if !captured {start(explore:run.exploring)}
        else if !hud.mapOpen {firing=true;run.pendingFire=true}
    }
    override func mouseUp(with e:NSEvent){firing=false}
    override func rightMouseDown(with e:NSEvent){aiming = !hud.mapOpen}
    override func rightMouseUp(with e:NSEvent){aiming=false}
    func tick(){
        let now=CACurrentMediaTime(), dt=now-last;last=now
        if window?.isKeyWindow != true {if running {pause()}; return}
        let pad=GCController.controllers().first?.extendedGamepad
        let a=pad?.buttonA.isPressed ?? false
        let y=pad?.buttonY.isPressed ?? false
        let menu=pad?.buttonMenu.isPressed ?? false
        if menu && !previousMenu && running {pause()}
        if a && !previousA && !running {start(explore:run.exploring)}
        if y && !previousY && !running {start(explore:!run.exploring)}
        let up=pad?.dpad.up.isPressed ?? false, down=pad?.dpad.down.isPressed ?? false
        let b=pad?.buttonB.isPressed ?? false
        if hud.mapOpen {
            if b && !prevB {toggleMap()}
            else if a && !previousA {toggleMap(travel:true)}
            else if up && !prevUp {selectStop(-1)}
            else if down && !prevDown {selectStop(1)}
        } else if up && !prevUp {toggleMap()}
        prevUp=up;prevDown=down;prevB=b
        previousA=a;previousY=y;previousMenu=menu
        guard running && !hud.mapOpen else {return}
        func key(_ n:UInt16)->Double {keys.contains(n) ? 1:0}
        let left=Controls.stick(pad?.leftThumbstick.xAxis.value,pad?.leftThumbstick.yAxis.value,curve:1.15)
        let look=Controls.stick(pad?.rightThumbstick.xAxis.value,pad?.rightThumbstick.yAxis.value,curve:1.65)
        let input=Controls(move:left+P(key(2)-key(0),key(13)-key(1)),look:look,
                           sprint:NSEvent.modifierFlags.contains(.shift) || pad?.leftThumbstickButton?.isPressed==true,
                           aim:aiming || pad?.leftTrigger.isPressed==true,
                           fire:firing || pad?.rightTrigger.isPressed==true,
                           reload:keys.contains(15) || pad?.buttonX.isPressed==true)
        let delta=run.target-run.eye
        let pan=dot(P(delta.x,delta.z),run.right)/max(1,length(delta))
        let events=run.advance(dt,input)
        sounds.play(events,pan:Float(pan))
        SCNTransaction.begin();SCNTransaction.animationDuration=0
        camera.position=sc(run.eye)
        camera.eulerAngles=sc(V(run.pitch,run.yaw,0))
        camera.camera!.fieldOfView=67-24*run.zoom
        equipment.apply(run)
        SCNTransaction.commit()
        if now>=streetUpdate {hud.street=streetName(run.position);streetUpdate=now+0.35}
        hud.running=true;hud.state=run;hud.needsDisplay=true
        if run.result != .playing {pause()}
    }
}
