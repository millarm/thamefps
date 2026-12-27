import Cocoa
import SceneKit
import GameController
import MetalKit

// SceneKit exposes time as a float in its shaders. Keep the high-precision
// host timestamps for input and presentation, and subtract before narrowing.
struct SceneClock {
    let origin:Double
    func elapsed(_ host:Double)->Double {host-origin}
}

/// Count separate waits which each span a refresh. One long GPU stall,
/// however many display callbacks it blocks, is only one observation.
struct DrawableCadence {
    private var recent:UInt64=0
    private(set) var missed=false, direct=false
    private var directWaits=0
    private(set) var spare=false
    private var lastMap=false, followingOpening=false
    private(set) var openingWaits=0
    // A slow opening holds one of the two drawables. The next acquisition
    // spans a tick. Count that wait only once, even if the player immediately
    // closes the map or the display link fires several times while pending.
    mutating func submitted(mapOpen:Bool) {
        // Count completed acquisitions, not ticks spent waiting for one.
        if direct && !spare {
            directWaits=((directWaits<<1) | (missed ? 1:0)) & 15
            spare=directWaits.nonzeroBitCount>=3
        }
        if followingOpening && !direct {
            openingWaits=((openingWaits<<1) | (missed ? 1:0)) & 7
        }
        followingOpening=mapOpen && !lastMap
        lastMap=mapOpen
    }
    mutating func busy() {missed=true}
    mutating func begin(streakOnly:Bool=false,windowOnly:Bool=false)->Bool {
        guard !direct else {missed=false;return false}
        recent=(recent<<1) | (missed ? 1:0)
        missed=false
        // An uninterrupted half-rate sequence is only one possible failure.
        // Several short bursts also cost refreshes, even if they rarely
        // span eight acquisitions in a row. Expire old observations.
        let delayed=streakOnly ? (recent & 255)==255:recent.nonzeroBitCount>=8
        let openings = !windowOnly && !streakOnly && openingWaits.nonzeroBitCount>=2
        guard delayed || openings else {return false}
        direct=true
        return true
    }
    // With two frames still unseen, borrow the third texture only just
    // before the next expected retirement. Never queue a fourth draw.
    static func deferPoll(_ outstanding:Int,_ period:Double,_ phase:Double)->Bool {
        if outstanding != 2 {return outstanding>2}
        return !(period>=0.015 && period<=0.021 && phase>=period-0.004 && phase<period)
    }
    static func check() {
        // Unlike a long GPU stall, independent slow openings may be many
        // seconds apart. Also exercise a fast close during the second wait.
        var map=DrawableCadence(), old=DrawableCadence()
        for (i,slow) in [true,false,false,false,true,false,true].enumerated() {
            for j in 0..<90 {
                if j==1 && slow {for _ in 0..<4 {map.busy();old.busy()}}
                if j==11 {map.busy();old.busy()}
                map.submitted(mapOpen:j==0 || (j<20 && i<6))
                old.submitted(mapOpen:j==0 || (j<20 && i<6))
                precondition(map.begin()==(i==6 && j==1))
                precondition(!old.begin(windowOnly:true))
            }
        }
        precondition(map.direct && map.openingWaits==5 && !old.direct)
        var test=DrawableCadence()
        for _ in 0..<20 {test.busy()}
        precondition(!test.begin())
        for _ in 0..<6 {test.busy();precondition(!test.begin())}
        for _ in 0..<64 {precondition(!test.begin())}
        for _ in 0..<7 {test.busy();precondition(!test.begin())}
        test.busy()
        precondition(test.begin() && test.direct)
        for _ in 0..<16 {test.busy();precondition(!test.begin())}
        for (i,slow) in [true,true,false,false,true,false,true,true].enumerated() {
            if slow {for _ in 0..<8 {test.busy()}}
            test.submitted(mapOpen:false)
            precondition(test.spare==(i==7))
            precondition(!test.begin())
        }
        precondition(test.spare && !map.spare)
        for period in [1.0/60,0.019] {
            precondition(!deferPoll(1,period,0) && !deferPoll(2,period,period-0.002))
            precondition(deferPoll(2,period,period-0.005) && deferPoll(2,period,period))
            precondition(deferPoll(3,period,period-0.002))
        }
        precondition(deferPoll(2,1.0/120,0.007) && deferPoll(2,1.0/30,0.032))
        var burst=DrawableCadence(),control=DrawableCadence(),sparse=DrawableCadence()
        for i in 0..<320 {
            if i%10==0 {sparse.busy()}
            precondition(!sparse.begin())
            if i%8==0 {burst.busy();control.busy()}
            precondition(burst.begin()==(i==56) && !control.begin(streakOnly:true))
        }
        for i in 0..<8 {control.busy();precondition(control.begin(streakOnly:true)==(i==7))}
    }
}

/// Spend a small part of measured spare time on fresher controls. Budget
/// for scene updates and encoding as well as GPU execution. All state
/// belongs to the main thread, including completions delivered to it.
struct InputTiming {
    private var costs=[Double]()
    private var index=0, previous=0.0, period=0.0
    private var budget=0.0
    mutating func complete(_ seconds:Double) {
        guard seconds.isFinite && seconds>0 else {reset();return}
        if costs.count<16 {costs.append(seconds)}
        else {costs[index]=seconds;index=(index+1)%16}
    }
    mutating func reset() {self=InputTiming()}
    mutating func tick(_ now:Double) {
        let dt=now-previous
        if dt<0.015 || dt>0.021 || (period>0 && abs(dt-period)>0.002) {
            reset()
        } else {
            period=period==0 ? dt:period*0.9+dt*0.1
        }
        previous=now
    }
    // Use the last simulated pose only. Reading the controller early here
    // would defeat the purpose of late sampling. Allow for a small turn
    // into the target during the next refresh.
    static func nearShot(_ run:Run)->Bool {
        guard run.result == .playing, !run.exploring, run.ammo>0,
              run.reload<=0.025,run.cooldown<=0.025,
              run.sprinting<0.25 || run.zoom>0.1 || run.pendingFire else {return false}
        let delta=run.target-run.eye, direction=run.direction
        let along=dot(delta,direction)
        let radius=PulseTrace.radius+0.035*along
        return along>0 && along<=PulseTrace.reach+PulseTrace.radius &&
               length_squared(cross(direction,delta))<=radius*radius
    }
    mutating func delay(_ acquired:Double,nearShot:Bool=false)->Double {
        // Leave 3 ms for scheduling jitter and workload changes. Don't
        // defer a drawable which already took most of a refresh to get.
        guard costs.count==16,period>0,acquired>=0,acquired<0.42*period else {
            budget=0;return 0
        }
        // First impact frames add scene updates and fragment draws which
        // the rolling cost can miss after a long approach.
        let margin=period-costs.max()!-0.003-(nearShot ? acquired+0.003:0)
        budget=max(0,min(0.0025,budget+0.00025,margin))
        return budget>=0.0005 ? budget:0
    }
    static func check() {
        var t=InputTiming()
        func step(_ i:Int,_ cost:Double=0.009)->Double {
            t.tick(1+Double(i)*0.019)
            t.complete(cost)
            return t.delay(0.003)
        }
        for i in 0..<16 {precondition(step(i)==0)}
        for i in 16..<25 {precondition(step(i)<=0.0025)}
        precondition(step(25)==0.0025 && t.delay(0.014)==0)
        precondition(step(26,0.017)==0)
        for i in 27...41 {precondition(step(i)==0)}
        for i in 42...52 {_=step(i)}
        precondition(t.delay(0.001)==0.0025)
        precondition(t.delay(0.005,nearShot:true)==0)
        var shot=Run()
        _=replayInput(&shot)
        precondition(nearShot(shot))
        shot.sprinting=1
        precondition(!nearShot(shot))
        shot.zoom=0.25
        precondition(nearShot(shot))
        shot.cooldown=0.1
        precondition(!nearShot(shot))
        shot.cooldown=0
        shot.yaw+=Double.pi
        precondition(!nearShot(shot))
        t.tick(2.5)
        precondition(t.delay(0.001)==0)
        for i in 1...40 {
            t.tick(2.5+Double(i)/120);t.complete(0.003)
            precondition(t.delay(0.001)==0)
        }
    }
}

extension WalkingKeys {
    func receive(_ event:NSEvent) {
        guard !event.isARepeat else {return}
        change(event.keyCode,event.type == .keyDown,at:event.timestamp)
    }
}

/// Independent sources keep a key release from cancelling a held mouse
/// button. Only the leading edge of their union captures the sight.
struct DesktopButtons {
    static let aimKey:UInt16=12, fireKey:UInt16=49
    private(set) var keyAim=false,keyFire=false
    private var mouseFire=false
    var mouseAim=false
    private var firing:Bool {keyFire || mouseFire}
    mutating func receive(_ event:NSEvent,_ run:inout Run) {
        let down=event.type == .keyDown
        guard !down || (!event.isARepeat && !event.modifierFlags.contains(.command)) else {return}
        switch event.keyCode {
        case Self.aimKey:keyAim=down
        case Self.fireKey:
            if down && !firing {run.mousePress()}
            keyFire=down
        default:break
        }
    }
    mutating func fireButton(_ down:Bool,_ run:inout Run) {
        if down && !firing {run.mousePress()}
        mouseFire=down
    }
    func apply(to input:inout Controls) {
        input.aim=input.aim || mouseAim || keyAim
        input.fire=input.fire || firing
    }

    // Feed the same AppKit event reader without posting to the desktop.
    static func event(_ key:UInt16,_ down:Bool,_ time:Double,repeatKey:Bool=false,
                      flags:NSEvent.ModifierFlags=[])->NSEvent {
        let text=key==aimKey ? "q":" "
        return NSEvent.keyEvent(with:down ? .keyDown:.keyUp,location:.zero,
            modifierFlags:flags,timestamp:time,windowNumber:0,context:nil,
            characters:text,charactersIgnoringModifiers:text,isARepeat:repeatKey,keyCode:key)!
    }
    static func check() {
        var buttons=DesktopButtons(),run=Run()
        func key(_ k:UInt16,_ down:Bool) {buttons.receive(event(k,down,1),&run)}
        func input()->Controls {
            var c=Controls()
            buttons.apply(to:&c)
            return c
        }
        buttons.receive(event(aimKey,true,1,flags:.command),&run)
        buttons.receive(event(fireKey,true,1,repeatKey:true),&run)
        precondition(!input().aim && !input().fire && !run.pendingFire)
        key(aimKey,true)
        _=run.advance(0.21,input())
        precondition(run.zoom>0.9)
        buttons.mouseAim=true
        key(aimKey,false)
        precondition(input().aim)
        buttons.mouseAim=false
        precondition(!input().aim)
        key(fireKey,true)
        _=run.advance(Run.step,input())
        precondition(run.shots==1 && !run.pendingFire)
        buttons.fireButton(true,&run)
        key(fireKey,false)
        precondition(!run.pendingFire && input().fire)
        _=run.advance(0.18,input())
        precondition(run.shots==2)
        key(fireKey,true)
        buttons.fireButton(false,&run)
        precondition(input().fire && !run.pendingFire)
        key(fireKey,false)
        _=run.advance(0.21,input())
        precondition(run.shots==2)
        key(fireKey,true)
        key(aimKey,true)
        buttons=DesktopButtons()
        run.cancelTaps()
        _=run.advance(0.2,input())
        precondition(run.shots==2 && !input().aim && !input().fire)
        var pad=Controls(aim:true,fire:true)
        buttons.apply(to:&pad)
        precondition(pad.aim && pad.fire)
        for hz in [30.0,52.7,60,120,144,240] {
            run=Run()
            _=replayInput(&run)
            let sight=run.direction
            key(fireKey,true)
            run.turn(P(0.36,-0.23))
            key(fireKey,false)
            for _ in 0..<Int(hz/4) {_=run.advance(1/hz,input())}
            precondition(run.shots==1 && run.index==1 && !run.pendingFire)
            precondition(distance(normalize(run.beamEnd-run.eye),sight)<0.001)
        }
        for sign in [-1.0,1.0] {
            run=Pelican.approach(sign)
            key(fireKey,true)
            key(fireKey,false)
            _=run.advance(Run.step,input())
            precondition(run.crossing.tick==1 && run.crossing.side==sign && run.shots==0)
        }
        print("Verified Q and Space, mixed mouse holds, cancellation, six sub-frame tap replays and both crossing buttons")
    }
}

final class Game: MTKView {
    private let sceneClock=SceneClock(origin:CACurrentMediaTime())
    // Let AppKit continue delivering mouse and keyboard events while the
    // compositor owns the drawable pool. Only the drawable wait leaves the main
    // thread. Never queue another wait behind a stalled frame.
    private let acquisition=DispatchQueue(label:"uk.thame.drawable",qos:.userInteractive)
    private var pending=false, closed=false
    private var heldForProbe:(()->Void)?
    private var outstanding=0, poolGeneration=0
    private var presentationWait:Double?
    private var lastPresentation=0.0
    private var resizeSince:Double?
    private var inlineWait=false, keepTransaction=false, streakOnly=false, windowOnly=false
    private var cadence=DrawableCadence()
    private var inputTiming=InputTiming()
    private var immediateInput=false
    private var scheduledPoll:(()->Void)?
    private var pollID=0
    private var clock:CADisplayLink!
    private var lighting:ContactLight!
    private var renderer:SCNRenderer!
    private var budget=FrameBudget()
    private var queue:MTLCommandQueue!
    private var profile:LiveProfile?
    private var testing=false
    private let walking=WalkingKeys()
    private var run=Run()
    private var picker=CoursePicker()
    private var captured=false, running=false
    private var opening:Opening?, photo:PhotoCamera?, photoKeys=Set<UInt16>(), notice=0.0, shutter=false
    private let openingTest=CommandLine.arguments.contains("--time-opening")
    private var openingFrames=[Double](), rehearsal=0, standing=P.zero
    private var buttons=DesktopButtons()
    private var navigation=PadNavigation()
    private let taps=CombatTaps()
    private var aim=AimSettings()
    private func editAim() {
        guard !running && profile==nil else {return}
        hud.aimEditor=AimEditor(draft:aim)
        hud.needsDisplay=true
    }
    private func updateAim(_ result:AimEditor.Outcome) {
        if result == .apply,let editor=hud.aimEditor {
            aim=editor.draft
            aim.save()
        }
        if result != .editing {hud.aimEditor=nil}
        hud.needsDisplay=true
    }
    private var last=CACurrentMediaTime(), streetUpdate=0.0
    private let hud=HUD()
    private var browseStep=1, hoverStop:Int?
    private var previewHint:P? {
        guard hud.mapOpen else {return nil}
        let adjacent=(hud.selection+browseStep+viewpoints.count)%viewpoints.count
        return viewpoints[hoverStop ?? adjacent].p
    }
    private let sounds=Soundscape()
    private let rumble=ControllerRumble()
    private func toggleVibration() {
        guard !running,hud.vibrationAvailable else {return}
        hud.vibrationEnabled.toggle()
        UserDefaults.standard.set(!hud.vibrationEnabled,forKey:ControllerRumble.preference)
        hud.needsDisplay=true
    }

    override var acceptsFirstResponder:Bool {true}
    func setup(profileMode:Bool){
        guard let device,let commands=device.makeCommandQueue() else {fatalError("Thame needs a Metal device")}
        queue=commands
        lighting=ContactLight(device)
        StaticMesh.prepare(commands)
        if !profileMode {
            aim = .load()
            hud.records = .load()
            hud.vibrationEnabled = !UserDefaults.standard.bool(forKey:ControllerRumble.preference)
        }
        renderer=SCNRenderer(device:device,options:nil)
        renderer.scene=world.scene;renderer.pointOfView=camera
        colorPixelFormat = .bgra8Unorm_srgb
        depthStencilPixelFormat = .depth32Float
        // Combining frames smooths edges better than extra samples do.
        sampleCount=SteadyPicture.on && Finish.live || !device.supportsTextureSampleCount(2) ? 1:2
        preferredFramesPerSecond=60
        hud.wantsLayer=true; hud.frame=bounds; hud.autoresizingMask=[.width,.height]; addSubview(hud)
        hud.installMapBackdrop(in:self)
        if profileMode {
            immediateInput=CommandLine.arguments.contains("--immediate-input")
            inlineWait=CommandLine.arguments.contains("--inline-wait")
            windowOnly=CommandLine.arguments.contains("--window-only")
            streakOnly=CommandLine.arguments.contains("--streak-only")
            profile=LiveProfile(hud)
            if profile!.verifyFrame {framebufferOnly=false}
            print("Profiling \(device.name), \(sampleCount)× MSAA, audio engine running: \(sounds.active), connected controllers: \(GCController.controllers().count)")
        }
        isPaused=true
        enableSetNeedsDisplay=false
        // This view bypasses MTKView.draw(). Drive the backing size ourselves
        // so resizing or moving between Retina and 1x screens stays sharp.
        autoResizeDrawable=false
        let surface=layer as! CAMetalLayer
        surface.presentsWithTransaction=true
        keepTransaction=profileMode && CommandLine.arguments.contains("--shared-transaction")
        surface.maximumDrawableCount=2
        TextureBinding.install(device)
        let start=CACurrentMediaTime()
        prepareMap()
        if profileMode {print("Initial preview setup ms",(CACurrentMediaTime()-start)*1000)}
        clock=displayLink(target:self,selector:#selector(drawFrame))
        clock.preferredFrameRateRange=CAFrameRateRange(minimum:30,maximum:60,preferred:60)
        clock.add(to:.main,forMode:.common)
        if !profileMode && Opening.wanted {
            opening=Opening(run)
            hud.opening=0
            equipment.apply(Run(exploring:true))
            look(opening!.pose(0),67)
        }
    }
    // The map's first view looks back towards the Town Hall from the
    // opposite side of the market. Let SceneKit prepare those draws before
    // the first interactive frame. Never present the temporary attachment.
    private func prepareMap() {
        let size=hud.previewViewport(renderSize).size
        guard size.width>0,size.height>0,let work=queue.makeCommandBuffer() else {return}
        let descriptor=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:colorPixelFormat,
            width:Int(size.width),height:Int(size.height),mipmapped:false)
        descriptor.storageMode = .private
        descriptor.usage = .renderTarget
        guard let target=queue.device.makeTexture(descriptor:descriptor) else {return}
        let transform=camera.simdTransform, field=camera.camera!.fieldOfView
        var preview=Run(exploring:true)
        preview.travel(to:hud.selection)
        display(preview)
        work.label="Initial Town Hall preview"
        world.sunlight.prepare(camera.position,into:work)
        lighting.render(renderer,sceneClock.elapsed(CACurrentMediaTime()),
                        CGRect(origin:.zero,size:size),work,target,sampleCount,finished:Finish.live)
        work.commit()
        // The first transparent, sunlit housing otherwise compiles a
        // SceneKit pipeline during combat. Draw the same pooled geometry,
        // including both opacity states, into the unpresented attachment.
        var shot=Run()
        _=replayInput(&shot)
        _=shot.advance(Run.step,Controls(fire:true))
        // Cornmarket opens on an armoured drone close to the initial
        // camera. Prepare the separate shard finish without crossing town.
        var poses=[(shot,0.05),(shot,0.98)]
        if let market=courses.firstIndex(where:{$0.market}) {
            var armour=Run.challenge(market)
            _=armour.advance(Run.step,Controls(fire:true))
            poses.append((armour,0.05))
            poses.append((armour,0.18))
        }
        for (pose,age) in poses {
            guard let pass=queue.makeCommandBuffer() else {break}
            var preview=pose
            preview.settling=age
            display(preview)
            pass.label="Prepare falling drone parts"
            world.sunlight.prepare(camera.position,into:pass)
            lighting.render(renderer,sceneClock.elapsed(CACurrentMediaTime()),
                            CGRect(origin:.zero,size:size),pass,target,sampleCount,finished:Finish.live)
            pass.commit()
        }
        display(run)
        camera.simdTransform=transform
        camera.camera!.fieldOfView=field
        hud.prepareMapLabels()
    }
    func lostFocus() {
        if profile == nil && running {pause()}
    }
    func shutdown() {rumble.bind(nil);taps.bind(nil);closed=true; scheduledPoll=nil; heldForProbe=nil; clock.invalidate(); capture(false)}

    private var renderSize:CGSize {
        if let fixed=profile?.targetSize {return fixed}
        let pixels=convertToBacking(bounds).size
        return CGSize(width:pixels.width.rounded(),height:pixels.height.rounded())
    }
    @objc func drawFrame() {
        guard !closed else {return}
        profile?.displayTick()
        inputTiming.tick(CACurrentMediaTime())
        if let poll=scheduledPoll {
            // A delayed main queue can put the next display tick ahead
            // of the timer. Release the acquired drawable exactly once.
            scheduledPoll=nil
            poll()
            return
        }
        beginFrame()
    }
    private func beginFrame() {
        guard !pending else {
            cadence.busy()
            profile?.busyTick()
            if let release=heldForProbe {
                heldForProbe=nil
                release()
            }
            return
        }
        let now=CACurrentMediaTime()
        guard let surface=layer as? CAMetalLayer else {profile?.missingDrawable();return}
        let size=renderSize
        guard size.width>0 && size.height>0 else {return}
        // Changing the texture pool invalidates already submitted images.
        // Leave the previous size in place until the compositor retires it.
        // Keep processing AppKit events and coalesce changes to the latest
        // backing size. A hidden or disconnected display may stop callbacks.
        if (drawableSize != size || surface.drawableSize != size) && outstanding>0 {
            let since=resizeSince ?? now
            resizeSince=since
            if now-since<0.125 {return}
            // Late callbacks from an abandoned pool must not affect
            // retirement of textures at the new size.
            poolGeneration+=1
            outstanding=0
        }
        resizeSince=nil
        if drawableSize != size {drawableSize=size}
        if surface.drawableSize != size {surface.drawableSize=size}
        // Keep the HUD and game in one transaction unless the compositor
        // repeatedly holds a drawable past the next refresh. Change the
        // presentation path only between waits and keep display sync on.
        if keepTransaction {cadence=DrawableCadence()}
        else if cadence.begin(streakOnly:streakOnly,windowOnly:windowOnly) {
            surface.presentsWithTransaction=false
            if profile != nil {
                let reason=cadence.openingWaits.nonzeroBitCount>=2 && !windowOnly && !streakOnly
                    ? "two delayed map openings":"eight busy acquisitions"
                print("Switched to direct Metal presentation after "+reason)
            }
        }
        if cadence.spare {
            let expanding=surface.maximumDrawableCount==2
            let wait=expanding ? outstanding>0 : DrawableCadence.deferPoll(
                outstanding,clock.targetTimestamp-clock.timestamp,now-lastPresentation)
            if wait {
                // A disconnected screen can leave the old callbacks pending.
                // Apply the same retirement limit as a live resize.
                let since=presentationWait ?? now
                presentationWait=since
                if now-since<0.125 {return}
                poolGeneration+=1
                outstanding=0
                lastPresentation=0
            }
            presentationWait=nil
            if expanding {
                surface.maximumDrawableCount=3
                if profile != nil {print("Enabled timed third drawable after three delayed direct acquisitions")}
            }
        }
        if inlineWait {renderFrame(surface.nextDrawable(),now);return}
        pending=true
        acquisition.async { [weak self] in
            autoreleasepool {
                let drawable=surface.nextDrawable()
                DispatchQueue.main.async { [weak self] in
                    guard let self,!self.closed else {return}
                    if self.profile?.holdForRefresh==true && !self.cadence.missed {
                        self.heldForProbe={ [weak self] in self?.acquired(drawable,surface,size,now) }
                    } else {
                        self.acquired(drawable,surface,size,now)
                    }
                }
            }
        }
    }
    private func acquired(_ drawable:CAMetalDrawable?,_ surface:CAMetalLayer,_ size:CGSize,_ now:Double) {
        pending=false
        // A live resize can replace the backing store while we wait.
        // Retry on the next display tick without advancing the game.
        guard surface === layer, surface.drawableSize==size,renderSize==size else {return}
        let ready=CACurrentMediaTime()
        if running && !run.exploring && !immediateInput && !hud.mapOpen && !cadence.missed,
           let drawable {
            let delay=inputTiming.delay(ready-now,nearShot:InputTiming.nearShot(run))
            if delay>0 {
                pollID+=1
                let id=pollID
                let timer=DispatchSource.makeTimerSource(flags:.strict,queue:acquisition)
                scheduledPoll={ [weak self] in
                    timer.cancel()
                    guard let self else {return}
                    self.scheduledPoll=nil
                    guard !self.closed, surface === self.layer, surface.drawableSize==size,
                          self.renderSize==size else {self.inputTiming.reset();return}
                    self.renderFrame(drawable,now,pollWait:CACurrentMediaTime()-ready)
                }
                // Enqueue the poll from the worker only when it is due.
                // A main-queue timer can run ahead of input callbacks that
                // arrived while the main run loop was asleep.
                timer.setEventHandler { [weak self] in
                    DispatchQueue.main.async { [weak self] in
                        guard let self,self.pollID==id else {return}
                        self.scheduledPoll?()
                    }
                }
                timer.schedule(deadline:.now()+delay,leeway:.nanoseconds(0))
                timer.resume()
                return
            }
        } else {inputTiming.reset()}
        renderFrame(drawable,now)
    }
    private func renderFrame(_ acquired:CAMetalDrawable?,_ now:Double,pollWait:Double=0) {
        guard !closed else {return}
        guard let drawable=acquired else {profile?.missingDrawable();return}
        guard let buffer=queue.makeCommandBuffer() else {profile?.missingDrawable();return}
        let target=drawable.texture
        let size=CGSize(width:target.width,height:target.height)
        let sampled=CACurrentMediaTime()
        if let profile {
            if profile.ready(sampled) {
                // Keep the synthetic opening tick exact. At long uptimes,
                // subtracting it from host time and then subtracting back
                // can round below the fixed-step threshold.
                let duration=testing ? sampled-last:Run.step
                if !testing {testing=true;running=true;last=sampled-duration}
                if profile.mapTour {
                    exerciseMap(profile.mapFrame,sampled)
                } else {
                    var input=profile.controls(&run)
                    if profile.keyReplay {
                        profile.driveKeys(walking,&buttons,&run,&input,from:last,to:sampled)
                    }
                    simulate(sampled,duration,input,walking:profile.keyReplay ? walking:nil)
                    if profile.mapFrame==0 {precondition(run.elapsed>=Run.step,"Opening replay tick was lost")}
                }
                last=sampled
                profile.simulatedAt=CACurrentMediaTime()
            }
        } else {tick(sampled)}
        let time=sceneClock.elapsed(sampled)
        world.sunlight.prepare(camera.position,into:buffer,previewHint:previewHint,time:time)
        let viewport=hud.mapOpen ? hud.previewViewport(size):CGRect(origin:.zero,size:size)
        let scale=hud.mapOpen ? 1:budget.scale, period=clock.targetTimestamp-clock.timestamp
        lighting.render(renderer,time,viewport,buffer,target,sampleCount,scale:scale,finished:Finish.live)
        profile?.scales.append(scale)
        let fighting=running && !run.exploring && run.result == .playing
        buffer.addCompletedHandler { [weak self] b in
            // In a fight a late frame matters more than a few pixels.
            let cost=b.gpuEndTime-b.gpuStartTime, other=fighting ? b.gpuEndTime-now-pollWait-cost:0
            DispatchQueue.main.async { [weak self] in
                guard let self,!self.closed,!self.hud.mapOpen else {return}
                self.budget.complete(cost,period,drawn:scale,other:other)
            }
        }
        let generation=poolGeneration
        outstanding+=1
        if running && !run.exploring && !immediateInput && !inlineWait {
            buffer.addCompletedHandler { [weak self] b in
                let cost=b.gpuEndTime-sampled
                DispatchQueue.main.async { [weak self] in
                    guard let self,!self.closed,self.poolGeneration==generation else {return}
                    self.inputTiming.complete(cost)
                }
            }
        }
        drawable.addPresentedHandler { [weak self] displayed in
            let presented=displayed.presentedTime
            DispatchQueue.main.async { [weak self] in
                guard let self, self.poolGeneration==generation else {return}
                self.outstanding-=1
                self.lastPresentation=max(self.lastPresentation,presented)
                // Reuse a deferred tick immediately. A resize still needs
                // every old-size presentation to finish before proceeding.
                if !self.closed && (self.presentationWait != nil ||
                                    (self.outstanding==0 && self.resizeSince != nil)) {
                    self.beginFrame()
                }
            }
        }
        cadence.submitted(mapOpen:hud.mapOpen)
        profile?.record(now,sampled,run,buffer,drawable,cadence,pollWait)
        defer {world.sunlight.prefetch()}
        if cadence.direct {
            buffer.present(drawable)
            buffer.commit()
            return
        }
        // Present inside the same Core Animation transaction as the AppKit
        // overlay. Wait only for scheduling, leaving GPU work asynchronous.
        buffer.commit()
        buffer.waitUntilScheduled()
        drawable.present()
    }
    // Exercise the same selection, cancellation and confirmation actions
    // used by both keyboard and controller. Keep every transition in the trace.
    private func exerciseMap(_ frame:Int,_ now:Double) {
        let index=frame/48, step=frame%48
        if frame==0 {run=Run(exploring:true)}
        if profile?.quickBrowse==true {
            let end=48*(viewpoints.count+1)-5
            if frame==5 {toggleMap()}
            if frame>=11 && frame<end && (frame-5)%6==0 {
                selectStop(frame<end/2 ? 1:-1)
            }
            if frame==end {toggleMap(travel:true)}
            if hud.mapOpen {
                let p=viewpoints[hud.selection].p
                precondition(run.position==spawn && hud.state.position==spawn)
                precondition(distance(P(Double(camera.position.x),Double(camera.position.z)),p)<0.001)
            } else {
                simulate(now,now-last,Controls())
                precondition(run.position==(frame<end ? spawn:viewpoints[hud.selection].p))
            }
            return
        }
        let previous=index==0 ? spawn:viewpoints[index-1].p
        if step==5 {toggleMap()}
        if step==12 {
            if index>0 && index<viewpoints.count {
                let row=hud.stopRow(index)
                mapClick(index%2==0 ? hud.mapMarkers()[index]:NSPoint(x:row.midX,y:row.midY))
                precondition(hud.selection==index)
            } else {selectStop(1)}
        }
        if step==18 && index==0 {selectStop(-1)}
        if step==28 {
            let button=index<viewpoints.count ? hud.travelButton:hud.closeButton
            mapClick(NSPoint(x:button.midX,y:button.midY))
            precondition(!hud.mapOpen)
        }
        if index==viewpoints.count {
            if step==32 || step==41 {toggleMap()}
            if step==33 {
                pinClick(hud.point(P(-500,580)))
                precondition(hud.mapOpen && hud.pinError && run.waypoint==nil)
                hud.pinCursor=nil;hud.pinError=false
            }
            if step==36 || step==45 {
                let button=hud.markButton
                mapClick(NSPoint(x:button.midX,y:button.midY))
                precondition(!hud.mapOpen && run.waypoint==(step==36 ? .stop(hud.selection):nil))
            }
        }
        if hud.mapOpen {
            precondition(run.position==previous && hud.state.position==previous)
            let p=viewpoints[hud.selection].p
            precondition(distance(P(Double(camera.position.x),Double(camera.position.z)),p)<0.001)
        } else {
            simulate(now,now-last,Controls())
            let place=step>=28 && index<viewpoints.count ? viewpoints[index].p:previous
            precondition(run.position==place && distance(P(Double(camera.position.x),Double(camera.position.z)),place)<0.001)
        }
    }
    func capture(_ on:Bool){
        guard captured != on else {return}
        captured=on
        CGAssociateMouseAndMouseCursorPosition(on ? 0:1)
        if on {NSCursor.hide()} else {
            NSCursor.unhide()
            clearInput()
        }
    }
    private func clearInput() {
        walking.clear()
        buttons=DesktopButtons()
    }
    func toggleMap(travel:Bool=false){
        guard running && run.exploring && photo==nil else {return}
        if travel && hud.mapOpen {run.travel(to:hud.selection);streetUpdate=0}
        hoverStop=nil
        hud.pinCursor=nil;hud.pinError=false;hud.cursorReady=false
        hud.mapOpen.toggle()
        updateWalk()
        if hud.mapOpen {
            sounds.ambience.listen(nil)
            taps.bind(nil)
            run.cancelTaps()
        }
        if profile==nil {capture(!hud.mapOpen)}
        if hud.mapOpen {showDestination()} else {display(run)}
        clearInput()
        run.velocity = .zero
        hud.state=run;hud.needsDisplay=true
    }
    private func showDestination() {
        var preview=run
        preview.travel(to:hud.selection)
        display(preview)
    }
    func selectStop(_ delta:Int){
        hud.pinCursor=nil;hud.pinError=false
        hoverStop=nil
        if abs(delta)==1 {browseStep=delta}
        hud.selection=(hud.selection+viewpoints.count+delta)%viewpoints.count
        showDestination()
        hud.needsDisplay=true
    }
    func browse(_ direction:Int){
        guard !running else {return}
        let shown=picker.browse(direction,from:run)
        display(shown)
        hud.browsing=picker.preview != nil
        hud.state=shown
        hud.needsDisplay=true
    }
    func pause(finish:Bool=false){
        if photo != nil {photo=nil;hud.photo=nil;photoKeys=[];display(run)}
        rumble.bind(nil,finish:finish)
        sounds.ambience.listen(nil)
        taps.bind(nil)
        run.cancelTaps()
        if picker.preview != nil {
            picker.cancel()
            hud.browsing=false
            display(run)
        }
        if hud.mapOpen {display(run)}
        hud.mapOpen=false
        running=false; capture(false)
        hud.running=false; hud.state=run; hud.needsDisplay=true
    }
    func start(explore:Bool){
        run=picker.start(run,explore:explore)
        hud.browsing=false
        hud.newBest=false
        streetUpdate=0
        last=CACurrentMediaTime()
        running=true; capture(true)
    }
    private func look(_ pose:(eye:V,yaw:Double,pitch:Double),_ field:Double) {
        SCNTransaction.begin();SCNTransaction.animationDuration=0
        camera.position=sc(pose.eye)
        camera.eulerAngles=sc(V(pose.pitch,pose.yaw,0))
        camera.camera!.fieldOfView=field
        SCNTransaction.commit()
    }
    /// Drive photo mode through the real key and mouse handlers.
    private func rehearse() {
        defer {rehearsal+=1}
        func key(_ code:UInt16,_ down:Bool=true) {
            let e=DesktopButtons.event(code,down,ProcessInfo.processInfo.systemUptime)
            if down {keyDown(with:e)} else {keyUp(with:e)}
        }
        switch rehearsal {
        case 1:
            precondition(hud.opening==nil && !running)
            opening=Opening(run);hud.opening=0;key(1)
            precondition(opening==nil && !running && hud.opening==nil,"Any key must skip the flight")
        case 3:start(explore:true);capture(false)
        case 10:
            standing=run.position
            key(35);precondition(photo != nil && hud.photo != nil)
            key(13);key(49)
        case 70:
            key(13,false);key(49,false)
            precondition(photo!.eye.y>run.eye.y+2 && run.position==standing,"The photo camera must move and the player must not")
            PhotoCamera.folder=URL(fileURLWithPath:"build/photos")
            key(36)
            precondition(hud.photo!.hasPrefix("SAVED"),hud.photo!)
        case 75:key(35);precondition(photo==nil && hud.photo==nil && running)
        case 80:
            key(35);pause()
            precondition(photo==nil && hud.photo==nil && !running)
            print("Validated skipping the flight, photo movement, saving and leaving")
            fflush(stdout)
            NSApp.terminate(nil)
        default:break
        }
    }
    private func endOpening() {
        guard opening != nil else {return}
        opening=nil
        hud.opening=nil;hud.needsDisplay=true
        display(run)
    }
    private func fly(_ dt:Double) {
        // A slow first frame must not skip part of the flight.
        opening!.time+=min(dt,0.05)
        if openingTest {openingFrames.append(dt)}
        if opening!.done {
            endOpening()
            if openingTest {
                let sorted=openingFrames.dropFirst(5).sorted()
                print(String(format:"Opening flight %d frames, %.2f fps, p95 %.1f ms, worst %.1f ms",sorted.count,
                             Double(sorted.count)/sorted.reduce(0,+),sorted[sorted.count*95/100]*1000,sorted.last!*1000))
                fflush(stdout)
                rehearsal=0
            }
            return
        }
        look(opening!.pose(opening!.time),67)
        let strength=(opening!.title*20).rounded()/20
        if hud.opening != strength {hud.opening=strength;hud.needsDisplay=true}
    }
    private static let photoHint="WASD  MOVE     SPACE / C  UP AND DOWN     SCROLL  ZOOM     RETURN / CLICK  SAVE     P  LEAVE"
    private func togglePhoto() {
        guard profile==nil && running && run.exploring && !hud.mapOpen else {return}
        photoKeys=[]
        clearInput();run.cancelTaps()
        photo=photo==nil ? PhotoCamera(run):nil
        hud.photo=photo==nil ? nil:Self.photoHint
        notice=0
        hud.needsDisplay=true
        if photo==nil {last=CACurrentMediaTime();display(run)} else {taps.bind(nil)}
    }
    private func takePhoto() {
        let shape=renderSize, scale=max(1,2560/max(1,shape.width))
        let size=CGSize(width:(shape.width*scale).rounded(),height:(shape.height*scale).rounded())
        ContactLight.finishShots=Finish.live
        defer {ContactLight.finishShots=false}
        do {
            let url=try PhotoCamera.save(ContactLight.capture.shot(renderer,sceneClock.elapsed(CACurrentMediaTime()),size,.multisampling4X))
            hud.photo="SAVED IN PICTURES / THAME AS  "+url.lastPathComponent
        } catch {hud.photo="THE PICTURE COULD NOT BE SAVED"}
        notice=2.5
        hud.needsDisplay=true
        last=CACurrentMediaTime()
    }
    private func frame(_ dt:Double,_ pad:GCExtendedGamepad?) {
        let input=Controls.gamepad(pad,settings:aim)
        func held(_ k:UInt16)->Double {photoKeys.contains(k) ? 1:0}
        let up=held(49)-held(8)+(pad?.rightShoulder.isPressed==true ? 1:0)-(pad?.leftShoulder.isPressed==true ? 1:0)
        photo!.turn(input.look*(2.2*min(dt,0.1)))
        photo!.move(V(input.move.x+held(2)-held(0),up,input.move.y+held(13)-held(1)),dt,
                    fast:NSEvent.modifierFlags.contains(.shift) || input.sprint)
        photo!.zoom((Double(pad?.rightTrigger.value ?? 0)-Double(pad?.leftTrigger.value ?? 0))*min(dt,0.1))
        look((photo!.eye,photo!.yaw,photo!.pitch),photo!.field)
        if notice>0 {
            notice-=dt
            if notice<=0 {hud.photo=Self.photoHint;hud.needsDisplay=true}
        }
    }
    override func scrollWheel(with e:NSEvent) {
        if photo != nil {photo!.zoom(Double(e.scrollingDeltaY)*(e.hasPreciseScrollingDeltas ? 0.004:0.05))}
    }
    override func keyDown(with e:NSEvent){
        if profile != nil {if e.keyCode==53 {NSApp.terminate(nil)};return}
        if opening != nil {if !e.isARepeat {endOpening()};return}
        if photo != nil {
            if e.isARepeat {return}
            switch e.keyCode {
            case 35,53:togglePhoto()
            case 36:takePhoto()
            default:photoKeys.insert(e.keyCode)
            }
            return
        }
        if hud.aimEditor != nil {
            if let action=AimEditor.key(e.keyCode), !e.isARepeat || (125...126).contains(e.keyCode)
                || ((123...124).contains(e.keyCode) && !hud.aimEditor!.field.toggle) {
                let outcome=hud.aimEditor!.command(action)
                updateAim(outcome)
            }
            return
        }
        if e.keyCode==48 && !running && !e.isARepeat {editAim();return}
        if e.keyCode==9 && !running && !e.isARepeat {toggleVibration();return}
        if e.keyCode==46 && !e.isARepeat {toggleMap();return}
        if e.keyCode==35 && !e.isARepeat && running && run.exploring && !hud.mapOpen {togglePhoto();return}
        if hud.mapOpen {
            switch e.keyCode {
            case 126: selectStop(-1)
            case 125: selectStop(1)
            case 35: if !e.isARepeat {markStop()}
            case 51,117: clearMark()
            case 36: toggleMap(travel:true)
            case 53: toggleMap()
            default: break
            }
            return
        }
        if e.keyCode==53 {pause();return}
        if !running && !e.isARepeat && (e.keyCode==123 || e.keyCode==124) {
            browse(e.keyCode==123 ? -1:1);return
        }
        if e.keyCode==36 && !running {start(explore:picker.preview==nil && run.exploring);return}
        if e.keyCode==14 && !running && !e.isARepeat {start(explore:picker.preview != nil || !run.exploring);return}
        if running {
            walking.receive(e)
            buttons.receive(e,&run)
            if e.keyCode==15 && !e.isARepeat {run.pendingReload=true}
        }
    }
    override func keyUp(with e:NSEvent){
        photoKeys.remove(e.keyCode)
        walking.receive(e)
        buttons.receive(e,&run)
    }
    override func mouseMoved(with e:NSEvent){
        if hud.mapOpen && profile==nil {
            let point=hud.convert(e.locationInWindow,from:nil)
            if case .preview(let i)=hud.mapAction(at:point),i != hud.selection {hoverStop=i}
            else {hoverStop=nil}
            return
        }
        guard captured && !hud.mapOpen else {return}
        if photo != nil {photo!.turn(aim.mouseDelta(P(e.deltaX,-e.deltaY),0));return}
        run.turn(aim.mouseDelta(P(e.deltaX,-e.deltaY),run.zoom))
    }
    override func mouseDragged(with e:NSEvent){
        if hud.aimEditor != nil {
            let p=hud.convert(e.locationInWindow,from:nil)
            let outcome=hud.aimEditor!.pointer(p,hud.bounds.size,drag:true)
            updateAim(outcome)
        } else {mouseMoved(with:e)}
    }
    override func rightMouseDragged(with e:NSEvent){mouseMoved(with:e)}
    private func markStop() {
        guard hud.mapOpen else {return}
        if let cursor=hud.pinCursor {
            guard run.dropPin(cursor) else {hud.pinError=true;hud.needsDisplay=true;return}
        } else {run.toggleWaypoint(hud.selection)}
        toggleMap()
    }
    private func updateWalk() {
        hud.navigator.update(run) { [weak self] in self?.hud.needsDisplay=true }
    }
    private func clearMark() {
        guard hud.mapOpen else {return}
        run.waypoint=nil
        updateWalk()
        hud.pinCursor=nil;hud.pinError=false
        hud.state=run;hud.needsDisplay=true
    }
    private func pinClick(_ p:NSPoint) {
        guard let location=hud.mapLocation(p) else {return}
        hud.pinCursor=location
        markStop()
    }
    private func mapClick(_ p:NSPoint) {
        switch hud.mapAction(at:p) {
        case .mark:markStop()
        case .preview(let i):selectStop(i-hud.selection)
        case .travel:toggleMap(travel:true)
        case .close:toggleMap()
        case nil:break
        }
    }
    override func mouseDown(with e:NSEvent){
        if profile != nil {return}
        if opening != nil {endOpening();return}
        if photo != nil {takePhoto();return}
        if hud.mapOpen {
            let point=hud.convert(e.locationInWindow,from:nil)
            if e.modifierFlags.contains(.control) {pinClick(point)} else {mapClick(point)}
            return
        }
        if !running {
            let p=hud.convert(e.locationInWindow,from:nil)
            if hud.aimEditor != nil {
                let outcome=hud.aimEditor!.pointer(p,hud.bounds.size)
                updateAim(outcome)
                return
            }
            if hud.aimButton.contains(p) {editAim();return}
        }
        if !captured {start(explore:picker.preview==nil && run.exploring)}
        else if !hud.mapOpen {buttons.fireButton(true,&run)}
    }
    override func mouseUp(with e:NSEvent){buttons.fireButton(false,&run);hud.aimEditor?.dragging=false}
    override func rightMouseDown(with e:NSEvent){
        guard profile==nil && photo==nil else {return}
        if hud.mapOpen {pinClick(hud.convert(e.locationInWindow,from:nil))}
        else if captured {buttons.mouseAim=true}
    }
    override func rightMouseUp(with e:NSEvent){buttons.mouseAim=false}
    func tick(_ now:Double){
        let dt=now-last;last=now
        if openingTest && opening==nil {rehearse()}
        if window?.isKeyWindow != true && !openingTest {
            hud.aimEditor?.repeating=nil
            if running {pause()}
            return
        }
        let controller=GCController.controllers().first(where:{$0.extendedGamepad != nil})
        let pad=controller?.extendedGamepad
        let available=controller?.haptics != nil
        if hud.vibrationAvailable != available {
            hud.vibrationAvailable=available
            hud.needsDisplay=true
        }
        if hud.mapOpen {hud.movePinCursor(Controls.gamepad(pad).look,dt)}
        let action=navigation.poll(pad,running:running,mapOpen:hud.mapOpen,editing:hud.aimEditor != nil)
        if opening != nil {
            if action != nil {endOpening()} else {fly(dt)}
            return
        }
        if photo != nil {
            switch action {
            case .photo:togglePhoto()
            case .pause:pause()
            default:
                if pad?.buttonA.isPressed==true && !shutter {takePhoto()}
                frame(dt,pad)
            }
            shutter=pad?.buttonA.isPressed==true
            return
        }
        if hud.aimEditor != nil {
            let raw=pad.map{P(Double($0.rightThumbstick.xAxis.value),Double($0.rightThumbstick.yAxis.value))}
            if raw != hud.aimEditor!.raw {hud.aimEditor!.raw=raw;hud.needsDisplay=true}
            if let outcome=hud.aimEditor!.poll(action,pad:pad,now:now) {
                updateAim(outcome)
            }
            return
        }
        switch action {
        case .pause:pause()
        case .vibration:toggleVibration()
        case .start:start(explore:picker.preview==nil && run.exploring)
        case .switchMode:start(explore:picker.preview != nil || !run.exploring)
        case .openMap:toggleMap()
        case .photo:togglePhoto()
        case .cancel:if hud.mapOpen {toggleMap()} else {pause()}
        case .courseLeft:browse(-1)
        case .courseRight:browse(1)
        case .travel:toggleMap(travel:true)
        case .mark:if running {markStop()} else {editAim()}
        case .clearMark:clearMark()
        case .previous:selectStop(-1)
        case .next:selectStop(1)
        case nil:break
        }
        if !running && picker.preview==nil && run.finishBurst(dt) {display(run)}
        guard running && !hud.mapOpen else {return}
        rumble.bind(!run.exploring && hud.vibrationEnabled && available ? controller:nil)
        taps.bind(pad)
        var input=Controls.gamepad(pad,settings:aim)
        taps.apply(input,to:&run)
        input.sprint=input.sprint || NSEvent.modifierFlags.contains(.shift)
        buttons.apply(to:&input)
        simulate(now,dt,input,walking:walking)
    }
    private func display(_ run:Run) {
        SCNTransaction.begin();SCNTransaction.animationDuration=0
        camera.position=sc(run.eye)
        camera.eulerAngles=sc(V(run.pitch,run.yaw,0))
        camera.camera!.fieldOfView=67-24*run.zoom
        equipment.apply(run)
        SCNTransaction.commit()
    }
    func simulate(_ now:Double,_ dt:Double,_ input:Controls,walking:WalkingKeys?=nil) {
        let delta=run.target-run.eye
        let pan=dot(P(delta.x,delta.z),run.right)/max(1,length(delta))
        let previousReload=run.reload
        let events=run.advance(dt,input,walking:walking,until:now)
        sounds.play(events,pan:Float(pan),shieldPan:run.shieldPan,listener:run)
        rumble.play(events,previousReload,run.reload)
        let preview=walking?.controls(input,ending:now,duration:run.remainder,consume:false) ?? input
        let pose=run.view(preview)
        sounds.ambience.listen(pose)
        display(pose)
        if now>=streetUpdate {hud.street=streetName(pose.position);streetUpdate=now+0.35}
        if run.exploring || hud.navigator.goal != nil {updateWalk()}
        hud.play(pose)
        if run.result != .playing {
            if profile==nil && hud.finish(run) {hud.records.save()}
            pause(finish:true)
        }
    }
}
