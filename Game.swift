import Cocoa
import SceneKit
import GameController
import MetalKit

final class Game: MTKView {
    private var clock:CADisplayLink!
    private var depth:MTLTexture?, multisample:MTLTexture?
    private var renderer:SCNRenderer!
    private var queue:MTLCommandQueue!
    private var profile:LiveProfile?
    private var testing=false
    private var keys=Set<UInt16>()
    private var run=Run()
    private var captured=false, firing=false, aiming=false, running=false
    private var previousA=false, previousY=false, previousMenu=false
    private var last=CACurrentMediaTime(), streetUpdate=0.0
    private let hud=HUD()
    private let sounds=Soundscape()

    override var acceptsFirstResponder:Bool {true}
    func setup(profileMode:Bool){
        guard let device,let commands=device.makeCommandQueue() else {fatalError("Thame needs a Metal device")}
        queue=commands
        renderer=SCNRenderer(device:device,options:nil)
        renderer.scene=world.scene;renderer.pointOfView=camera
        colorPixelFormat = .bgra8Unorm_srgb
        depthStencilPixelFormat = .depth32Float
        sampleCount=device.supportsTextureSampleCount(2) ? 2:1
        preferredFramesPerSecond=60
        hud.wantsLayer=true; hud.frame=bounds; hud.autoresizingMask=[.width,.height]; addSubview(hud)
        if profileMode {
            profile=LiveProfile(hud)
            if profile!.verifyFrame {framebufferOnly=false}
            print("Profiling \(device.name), \(sampleCount)× MSAA, audio engine running: \(sounds.active), connected controllers: \(GCController.controllers().count)")
        }
        isPaused=true
        enableSetNeedsDisplay=false
        if profileMode && CommandLine.arguments.contains("--full-hd") {
            autoResizeDrawable=false
            drawableSize=CGSize(width:1920,height:1080)
        }
        let surface=layer as! CAMetalLayer
        surface.presentsWithTransaction=false
        surface.maximumDrawableCount=2
        clock=displayLink(target:self,selector:#selector(drawFrame))
        clock.preferredFrameRateRange=CAFrameRateRange(minimum:30,maximum:60,preferred:60)
        clock.add(to:.main,forMode:.common)
    }
    func lostFocus() {
        if profile == nil && running {pause()}
    }
    func shutdown() {clock.invalidate(); capture(false)}

    // Allocate attachments only when the backing pixel dimensions change.
    private func renderPass(_ target:MTLTexture)->MTLRenderPassDescriptor {
        if depth?.width != target.width || depth?.height != target.height {
            func attachment(_ format:MTLPixelFormat)->MTLTexture {
                let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:target.width,height:target.height,mipmapped:false)
                d.storageMode = .private
                d.usage = .renderTarget
                d.sampleCount=sampleCount
                if sampleCount>1 {d.textureType = .type2DMultisample}
                return target.device.makeTexture(descriptor:d)!
            }
            depth=attachment(depthStencilPixelFormat)
            multisample=sampleCount>1 ? attachment(colorPixelFormat):nil
        }
        let pass=MTLRenderPassDescriptor()
        let color=pass.colorAttachments[0]!
        color.texture=multisample ?? target
        color.loadAction = .clear
        color.storeAction=sampleCount>1 ? .multisampleResolve:.store
        if sampleCount>1 {color.resolveTexture=target}
        pass.depthAttachment.texture=depth
        pass.depthAttachment.loadAction = .clear
        pass.depthAttachment.storeAction = .dontCare
        pass.depthAttachment.clearDepth=1
        return pass
    }
    @objc func drawFrame() {
        let now=CACurrentMediaTime()
        guard let drawable=(layer as? CAMetalLayer)?.nextDrawable(),let buffer=queue.makeCommandBuffer() else {profile?.missingDrawable();return}
        let target=drawable.texture
        let pass=renderPass(target)
        let size=CGSize(width:target.width,height:target.height)
        if let profile {
            if profile.ready(now) {
                if !testing {testing=true;running=true;last=now-Run.step}
                let input=profile.controls(&run)
                simulate(now,now-last,input)
                last=now
            }
        } else {tick()}
        world.sunlight.prepare(camera.position,into:buffer)
        renderer.render(atTime:now,viewport:CGRect(origin:.zero,size:size),commandBuffer:buffer,passDescriptor:pass)
        profile?.record(now,run,buffer,drawable)
        buffer.present(drawable)
        buffer.commit()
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
        if profile != nil {if e.keyCode==53 {NSApp.terminate(nil)};return}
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
        if profile != nil {return}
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
        simulate(now,dt,input)
    }
    func simulate(_ now:Double,_ dt:Double,_ input:Controls) {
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
