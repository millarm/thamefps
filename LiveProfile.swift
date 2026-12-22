import Cocoa
import MetalKit
import SceneKit

/// Metal invokes completion and presentation callbacks on separate queues.
/// Only the main thread adds samples to the list or exports the run.
private final class FrameSample: @unchecked Sendable {
    let start:Double, sampled:Double, simulation:Double
    private let lock=NSLock()
    private var presented=0.0, gpu=0.0, failure=false, delivered=false
    let sunlightUpdates=world.sunlight.updates, sunlightSlides=world.sunlight.slides
    let prepared=world.sunlight.prepared, hits=world.sunlight.hits, immediate=world.sunlight.immediate
    let prefetchGPU=world.sunlight.prefetchGPU, prefetchErrors=world.sunlight.prefetchErrors
    var mapVisible=false, windowVisible=false
    var busyAcquisition=false, direct=false, cadenceProbe=false
    var simulated=0.0, shots=0, bursts=0, cleared=0
    var pollWait=0.0, encoded=0.0, pixels=CGSize.zero, resizeTick=0
    let eye=camera.position, pitch=Double(camera.eulerAngles.x)
    let yaw=Double(camera.eulerAngles.y)
    let site:Int, fixedYaw:Double
    private var end=0.0, notified=0.0
    init(_ start:Double,_ sampled:Double,_ simulation:Double,_ site:Int,_ fixedYaw:Double) {
        self.start=start;self.sampled=sampled;self.simulation=simulation
        self.site=site;self.fixedYaw=fixedYaw
    }
    func timing(_ buffer:MTLCommandBuffer,_ drawable:CAMetalDrawable) {
        buffer.addCompletedHandler { [self] b in
            lock.lock(); defer {lock.unlock()}
            end=b.gpuEndTime
            gpu=b.gpuEndTime-b.gpuStartTime
            failure=b.status == .error
        }
        drawable.addPresentedHandler { [self] d in
            lock.lock();defer {lock.unlock()}
            notified=CACurrentMediaTime()
            presented=d.presentedTime
            delivered=true
        }
        encoded=CACurrentMediaTime()-start
    }
    func read()->(Double,Double,Bool,Bool,Double,Double) {
        lock.lock();defer {lock.unlock()}
        return (presented,gpu,failure,delivered,end,notified)
    }
}

final class LiveProfile {
    private var frames=[FrameSample]()
    var scales=[Double]()
    // Exercise the same travel, simulation, sunlight and presentation paths as
    // normal play. Include the first frame after each long-distance jump.
    private let controller=CommandLine.arguments.contains("--controller-replay") ? ControllerReplay():nil
    private let earlyTaps=CommandLine.arguments.contains("--early-taps")
    private var recoveryPresses=0
    private let rechargeTap=CommandLine.arguments.contains("--recharge-tap")
    private var latchTime:Double?, latchShots=0, latchVerified=false
    private let tapOnly=CommandLine.arguments.contains("--tap-replay")
    private let trackpad=CommandLine.arguments.contains("--trackpad-replay")
    var keyReplay:Bool {trackpad || timedKeys}
    private let timedKeys=CommandLine.arguments.contains("--key-replay")
    private var aimPresses=0,firePresses=0
    private let crouchReplay=CommandLine.arguments.contains("--crouch-replay")
    private var crouchDown=false, sawCrouch=false, stoodUp=false
    private var forwardDown=false
    private var keyChanges=0
    private let flick=CommandLine.arguments.contains("--flick-replay")
    private let markReplay=CommandLine.arguments.contains("--mark-replay")
    private var peakMarks=0, initialYaw:Double?
    private var presses=0
    private let taps=CombatTaps()
    let mapTour=CommandLine.arguments.contains("--map-tour")
    let quickBrowse=CommandLine.arguments.contains("--quick-browse")
    var simulatedAt=0.0
    var mapFrame:Int {frames.count}
    private let probeSpare=CommandLine.arguments.contains("--spare-probe")
    private let probeCadence=CommandLine.arguments.contains("--cadence-probe") || CommandLine.arguments.contains("--spare-probe")
    // Let one display tick pass during each of eight separated waits.
    // The test drives the real pending flag, never the switch itself.
    var holdForRefresh:Bool {
        (probeCadence && (8...64).contains(frames.count) && frames.count%8==0) ||
        (probeSpare && (72...74).contains(frames.count))
    }
    private let tour=CommandLine.arguments.contains("--tour")
    private var sites:[Viewpoint] {Self.tourStops}
    static let tourStops=viewpoints+[
        Viewpoint("Allotments",Allotments.at(150,42.5),Allotments.at(90,46),0),
        Viewpoint("St Joseph's Church",StJosephs.main.at(23,-22),StJosephs.main.at(5,-1),0.12),
        Viewpoint("Barley Hill School",P(399,-66),P(385,-110),0.05),
        Viewpoint("Old Union Way",P(-489.19,-358.89),P(-482.5,-362.5),0.27),
        Viewpoint("Brook woodland",P(-394.75,363.39),P(-395.5,368.5),0.19),
        Viewpoint("Play area",PlayArea.at(23.64,5.2),PlayArea.at(25.24,13.8),0.084),
        Viewpoint("Park footway",P(406.31,419.24),P(367.75,488.5)),
        Viewpoint("Games area",Elms.pitch(9.2,4.4),Elms.pitch(1,6.94),0.086),
        Viewpoint("Park Street",ParkStreet.at(67.2,-10.65),ParkStreet.at(67.2,0),0.294),
        Viewpoint("Old Union",College.at(126,30.15),College.at(65,30.15),0.042),
        Viewpoint("Oxford House",Oxford.at(6,-8.522),Oxford.at(6,4),0.245),
        Viewpoint("Summerbee Court",Summersbee.at(2,-6.8),Summersbee.at(13,1),0.16),
        Viewpoint("Windmill Road",Windmill.at(67.28,-7.3),Windmill.at(62.1,7.93),0.135),
        Viewpoint("Entrance Lodges",Lodges.at(130.62,30.96),Lodges.centres[1],0.125),
        Viewpoint("Priest End",Lodges.at(142.2,76.4),Lodges.at(128,76.4),0.15),
        Viewpoint("Engine House",Seymour.at(16.6,-8.7),Seymour.at(16.6,0),0.21),
        Viewpoint("Seymour Court",Seymour.at(34.56,17.87),Seymour.at(22,25),0.11),
        Viewpoint("East Street",GasAlley.at(1.05,19.65),GasAlley.at(15.8,11.4),0.141),
        Viewpoint("Gas Alley",GasAlley.lane(9.12,0.154),GasAlley.lane(19.12,2.074),-0.109),
        Viewpoint("Cross Keys",CrossKeys.at(-1.12,-13.1),CrossKeys.at(-0.56,0),0.134),
        Viewpoint("Park Court",ParkCourt.at(25.02,19.7),ParkCourt.at(25.54,6.12),0.082),
        Viewpoint("Park Street terrace",ParkCourt.at(-4.81,26.45),ParkCourt.at(-17.8,12),0.131),
        Viewpoint("Westgate Court",Westgate.at(11.16,-15.31),Westgate.at(12.54,0),0.139),
        Viewpoint("Westgate garages",Westgate.at(12.54,24.78),Westgate.at(12.3,11.86),0.195),
        Viewpoint("Cromwell turn",LeaTerrace.at(14,9),LeaTerrace.at(7.5,7.8),0.23),
        Viewpoint("Cromwell drives",LeaTerrace.at(17,45),LeaTerrace.at(8,41.7),0.13),
        Viewpoint("Sharman Beer Court",Sharman.at(24.4,-1.8),Sharman.at(44,0),0.11),
        Viewpoint("Sharman garden",Sharman.at(35,-7.2),Sharman.at(45,5),0.146),
        Viewpoint("Sharman pair",Sharman.at(-1.48,-6.51),Sharman.at(3.9,1.8),0.214),
        Viewpoint("Poplars outbuilding",Sharman.poplars(10,-6),Sharman.poplars(3,3),0.078),
        Viewpoint("Mercian Road",Mercian.at(3,-14),Mercian.at(5,1),0.19),
        Viewpoint("Mercian south",Mercian.south(9,-12),Mercian.south(7,1),0.15),
        Viewpoint("Hazelton Close",Burgage.at(26.346,15.229),Burgage.at(22.58,23.91),0.0935),
        Viewpoint("Burgage Place",Burgage.at(13.45,17.13),Burgage.at(7.36,9.45),0.217),
        Viewpoint("Crescent turning head",Moats.end(28.6,3.8),Moats.end(12.55,6.6),0.15),
        Viewpoint("Moat’s Crescent",Moats.at(0.52,-10.07),Moats.at(6.31,0),0.18),
        Viewpoint("Michaelis Road",Michaelis.at(-3.82,22.69),Michaelis.at(6.26,7.68),0.23),
        Viewpoint("Old Grain Store",GrainStore.at(-6.61,21.14),GrainStore.at(0.13,15.23),0.28),
        Viewpoint("Grain Store yard",GrainStore.at(16.89,12.61),GrainStore.at(9.27,13.99),0.209),
        Viewpoint("Wellington Street",Wellington.at(8.396,16.688),Wellington.at(5.704,6.688),0.17),
        Viewpoint("Corbetts Way",Corbetts.south.at(9.808,-15.098),Corbetts.south.at(12.544,0),0.18),
        Viewpoint("Corbetts green",Corbetts.north.at(6.11,-19.14),Corbetts.north.at(6.73,-8.51),0.19),
        Viewpoint("Western Bypass",P(-952.39,-618.90),P(-1110,-570),-0.025),
        Viewpoint("Wenman Road",P(1088,1098.8),P(1110,1180),-0.06)
    ]
    private let courseID=requestedCourse()
    private var site = -1
    private var siteStarts=[Int]()
    private let sweep=2.4
    // Send events directly to the keyboard reader, never to the desktop.
    // The opening sidestep begins and ends inside a single physics tick.
    func driveKeys(_ keys:WalkingKeys,_ buttons:inout DesktopButtons,_ run:inout Run,_ input:inout Controls,from start:Double,to end:Double) {
        func send(_ key:UInt16,_ down:Bool,_ time:Double) {
            let text=key==8 ? "c":key==2 ? "d":"w"
            let event=NSEvent.keyEvent(with:down ? .keyDown:.keyUp,location:.zero,
                modifierFlags:[],timestamp:time,windowNumber:0,context:nil,
                characters:text,charactersIgnoringModifiers:text,isARepeat:false,keyCode:key)!
            keys.receive(event)
            keyChanges+=1
        }
        if frames.isEmpty {
            send(2,true,start+(end-start)*0.25)
            send(2,false,start+(end-start)*0.75)
        } else if forwardDown != (input.move.y>0) {
            forwardDown.toggle()
            send(13,forwardDown,(start+end)/2)
        }
        if crouchDown != input.crouch {
            crouchDown.toggle()
            send(8,crouchDown,(start+end)/2)
        }
        input.crouch=false
        input.move = .zero
        if trackpad {
            if buttons.keyAim != input.aim {
                buttons.receive(DesktopButtons.event(DesktopButtons.aimKey,input.aim,end),&run)
                if input.aim {aimPresses+=1}
                keyChanges+=1
            }
            if buttons.keyFire != input.fire {
                buttons.receive(DesktopButtons.event(DesktopButtons.fireKey,input.fire,end),&run)
                if input.fire {firePresses+=1}
                keyChanges+=1
            }
            input.aim=false
            input.fire=false
            buttons.apply(to:&input)
        }
    }
    func controls(_ run:inout Run)->Controls {
        guard tour else {
            if frames.isEmpty && courseID != 0 {
                run=Run.challenge(courseID)
                print("Live course",run.course.name)
            }
            if markReplay {
                peakMarks=max(peakMarks,run.marks.count)
                if run.elapsed<2.35 {
                    // Sweep the road across the sight, then let the player
                    // see the whole row while the empty cell recharges.
                    if initialYaw==nil {initialYaw=run.yaw}
                    let yaw=initialYaw!+0.38*(min(run.elapsed,1.8)-0.9)
                    run.turn(P(run.yaw-yaw,-0.65-run.pitch))
                    return Controls(fire:run.shots<12)
                }
            }
            let low=crouchReplay && run.elapsed>=0.13 && run.elapsed<0.73
            if crouchReplay {
                if run.stance==1 {sawCrouch=true}
                if sawCrouch && run.stance==0 {stoodUp=true}
                controller?.pad.leftShoulder.setValue(low ? 1:0)
            }
            if let controller {
                if tapOnly {
                    taps.bind(controller.pad)
                    let pending=run.pendingFire
                    taps.apply(Controls.gamepad(controller.pad),to:&run)
                    if rechargeTap && !pending && run.pendingFire && run.reload>Run.step+1e-10 {
                        latchTime=run.elapsed+run.reload
                        latchShots=run.shots
                        print("Released trigger received before recharge finished, ms",run.reload*1000)
                    }
                    if !pending && run.pendingFire && run.cooldown>Run.step {
                        recoveryPresses+=1
                    }
                }
                return controller.input(run,tapOnly:tapOnly,early:earlyTaps,rechargeTap:rechargeTap)
            }
            var input=replayInput(&run)
            input.crouch=low
            if flick && input.fire {
                input.fire=false
                if run.cooldown<=0 && run.reload<=0 && run.ammo>0 && !run.pendingFire {
                    run.mousePress()
                    // A horizontal drag and a release before the next poll.
                    run.turn(P(presses%2==0 ? 0.19 : -0.19,0.07))
                    precondition(!confirmedHit(run.eye,run.direction,run.target))
                    presses+=1
                }
            }
            return input
        }
        if site<0 || run.elapsed>=sweep {
            site+=1
            siteStarts.append(frames.count)
            let stop=sites[site]
            run=Run(exploring:true)
            if site<viewpoints.count {run.travel(to:site)}
            else {
                run.position=stop.p
                run.floorOffset=world.streetRise(stop.p)-0.05
                run.yaw=stop.yaw
                run.pitch=stop.pitch
            }
            precondition(run.position==stop.p && world.clear(run.position))
        }
        return Controls(look:P(2*Double.pi/(sweep*2.9),0))
    }
    // Synthetic main-queue deliveries probe event starvation without posting
    // input to the user's desktop. No polling or timer in ordinary gameplay.
    private var probe:DispatchSourceTimer?
    private var deliveries=[(Double,Double)]()
    private func startProbe() {
        let timer=DispatchSource.makeTimerSource(flags:.strict,queue:DispatchQueue(label:"uk.thame.probe",qos:.userInteractive))
        timer.schedule(deadline:.now(),repeating:.milliseconds(4))
        timer.setEventHandler { [weak self] in
            let sent=CACurrentMediaTime()
            DispatchQueue.main.async { [weak self] in self?.deliveries.append((sent,CACurrentMediaTime())) }
        }
        probe=timer
        timer.resume()
    }
    private var warmup=0, finished=false
    private var begin=0.0
    static let fullHD=CGSize(width:1920,height:1080)
    let targetSize:CGSize?=CommandLine.arguments.contains("--full-hd") ? LiveProfile.fullHD:nil
    private let resizeTest=CommandLine.arguments.contains("--resize-test")
    private let resizeSweep=CommandLine.arguments.contains("--resize-sweep")
    private var sweepTick=0
    // Drive the window from the display clock, independently of submissions.
    // Two return trips from the original size, changing it on every tick.
    func displayTick() {
        guard resizeSweep, frames.count>=28, !finished, sweepTick<120 else {return}
        sweepTick+=1
        let k=CGFloat(30-abs(30-sweepTick%60))
        hud.window!.setContentSize(CGSize(width:1200-10*k,height:720-5*k))
    }
    private var resizeCount=0
    private var resolution=CGSize.zero
    private var failures=0, busy=0
    func busyTick() {if !frames.isEmpty && !finished {busy+=1}}
    private var activity:NSObjectProtocol?
    private let hud:HUD
    let verifyFrame=CommandLine.arguments.contains("--verify-frame") || CommandLine.arguments.contains("--verify-overlay")
    private var pixels:MTLBuffer?
    private var opening:(MTLBuffer,Int,Int)?
    private let verifyOverlay=CommandLine.arguments.contains("--verify-overlay")
    private var overlay:CGImage?
    private var imageWidth=0,imageHeight=0
    init(_ hud:HUD) {
        self.hud=hud
        if CommandLine.arguments.contains("--event-probe") {startProbe()}
        if probeSpare {
            precondition(!CommandLine.arguments.contains("--shared-transaction") &&
                         !CommandLine.arguments.contains("--streak-only"))
        }
        if probeCadence {
            precondition(!CommandLine.arguments.contains("--inline-wait") && !resizeTest && !resizeSweep)
            print("Synthetic acquisition probe active. Exclude this run from normal gameplay measurements.")
        }
        precondition(!mapTour || !tour)
        precondition(!markReplay || (courseID==0 && !tour && !mapTour && controller==nil && !keyReplay && !flick),
                     "Use --mark-replay alone on the opening course")
        precondition(!quickBrowse || (mapTour && !verifyFrame),
                     "Use --quick-browse with --map-tour and no frame capture")
        precondition(!crouchReplay || ((keyReplay || controller != nil) && !mapTour && !tour),
                     "Use --crouch-replay with --key-replay or --controller-replay on a combat course")
        precondition(!keyReplay || (controller==nil && !tour && !mapTour),
                     "Use --key-replay on a mouse combat course")
        precondition(!trackpad || !flick,"Use --trackpad-replay separately from --flick-replay")
        precondition(!flick || (controller==nil && !tour && !mapTour),
                     "Use --flick-replay on a mouse combat course")
        precondition(!rechargeTap || tapOnly,"Use --recharge-tap with --controller-replay --tap-replay")
        precondition(!earlyTaps || (tapOnly && courseID != 0),
                     "Use --early-taps with --tap-replay on a course with armoured drones")
        precondition(!tapOnly || (controller != nil && !tour && !mapTour),
                     "Use --tap-replay with --controller-replay on a combat course")
        precondition(!(resizeTest && resizeSweep) && (!(resizeTest || resizeSweep) || (targetSize==nil && !tour && !mapTour)),
                     "Choose one resize test with a native-resolution course")
        precondition(!verifyOverlay || mapTour,"Overlay capture requires --map-tour")
        if controller != nil && !tour {print("Using a writable extended gamepad snapshot for combat")}
        activity=ProcessInfo.processInfo.beginActivity(options:[.userInitiated,.latencyCritical],reason:"Thame frame timing")
        let timeout=tour ? Double(sites.count)*sweep+12:(courses[courseID].garden ? 65:45)
        DispatchQueue.main.asyncAfter(deadline:.now()+timeout) {[weak self] in
            guard let self, !self.finished else {return}
            print("Live profile did not finish in \(timeout) seconds. Submitted \(self.frames.count) frames.")
            exit(2)
        }
    }
    func missingDrawable() {failures+=1}
    func ready(_ now:Double)->Bool {
        if warmup==0 {begin=now}
        warmup+=1
        return !finished && warmup>35 && now-begin>1.0
    }
    func record(_ start:Double,_ sampled:Double,_ run:Run,_ buffer:MTLCommandBuffer,_ drawable:CAMetalDrawable,_ cadence:DrawableCadence,_ pollWait:Double) {
        if verifyOverlay && frames.count==5 {
            // Verify the live render on the opening tick, before any
            // selection changes. The startup pass never uses a drawable.
            precondition(hud.mapOpen && hud.selection==0)
            let t=drawable.texture
            let rect=hud.previewViewport(CGSize(width:t.width,height:t.height))
            let w=Int(rect.width), h=Int(rect.height), bytes=w*h*4
            let copy=t.device.makeBuffer(length:bytes,options:.storageModeShared)!
            let encoder=buffer.makeBlitCommandEncoder()!
            encoder.copy(from:t,sourceSlice:0,sourceLevel:0,
                         sourceOrigin:MTLOrigin(x:Int(rect.minX),y:Int(rect.minY),z:0),
                         sourceSize:MTLSize(width:w,height:h,depth:1),to:copy,
                         destinationOffset:0,destinationBytesPerRow:w*4,destinationBytesPerImage:bytes)
            encoder.endEncoding()
            opening=(copy,w,h)
        }
        if verifyFrame && (mapTour ? frames.count==3*48+22:warmup==20) {
            if mapTour && verifyOverlay {
                // Capture the actual two AppKit layers. Read the Metal preview
                // separately below. Avoid a PNG encode inside the display tick.
                let base=hud.mapBackdrop!, front=hud.layer!
                precondition(hud.mapOpen && !base.isHidden && base.frame==hud.frame)
                precondition(base.layer!.contents != nil && hud.selection==3)
                let ctx=CGContext(data:nil,width:Int(hud.bounds.width),height:Int(hud.bounds.height),
                                  bitsPerComponent:8,bytesPerRow:0,space:CGColorSpace(name:CGColorSpace.sRGB)!,
                                  bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
                base.layer!.render(in:ctx)
                front.render(in:ctx)
                overlay=ctx.makeImage()
            }
            let t=drawable.texture
            imageWidth=t.width;imageHeight=t.height
            let bytes=t.width*t.height*4
            pixels=t.device.makeBuffer(length:bytes,options:.storageModeShared)
            let encoder=buffer.makeBlitCommandEncoder()!
            encoder.copy(from:t,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(),
                         sourceSize:MTLSize(width:t.width,height:t.height,depth:1),to:pixels!,
                         destinationOffset:0,destinationBytesPerRow:t.width*4,destinationBytesPerImage:bytes)
            encoder.endEncoding()
        }
        guard !finished,run.elapsed>0 else {return}
        if keyReplay && frames.isEmpty {
            let expected=0.5*7.3*(1-exp(-18*Run.step))
            precondition(distance(run.velocity,run.right*expected)<0.00001,"Lost opening key tap")
        }
        let item=FrameSample(start,sampled,run.elapsed+(tour ? Double(site)*sweep:0),site,run.yaw)
        item.timing(buffer,drawable)
        item.pollWait=pollWait
        item.simulated=simulatedAt-sampled
        if rechargeTap {controller?.tapBeforeLatch(run)}
        if let latchTime,!latchVerified && run.elapsed>=latchTime-1e-9 {
            let firedAt=run.elapsed-(Run.pulseInterval-run.cooldown)
            precondition(run.shots==latchShots+1 && run.ammo==11 && abs(firedAt-latchTime)<1e-8)
            latchVerified=true
        }
        item.shots=run.shots
        item.bursts=run.bursts.count
        item.cleared=run.index
        frames.append(item)
        let actual=CGSize(width:drawable.texture.width,height:drawable.texture.height)
        item.mapVisible=hud.mapOpen
        item.windowVisible=hud.window?.occlusionState.contains(.visible)==true
        item.cadenceProbe=probeCadence
        item.busyAcquisition=cadence.missed;item.direct=cadence.direct
        if probeSpare && frames.count==76 {
            precondition(cadence.spare && frames[72...74].allSatisfy{$0.direct && $0.busyAcquisition})
            print("Verified three controlled direct waits and timed spare activation")
        }
        item.pixels=actual
        item.resizeTick=sweepTick
        if let requested=targetSize, actual != requested {
            print("Wrong Metal drawable size, expected \(requested), received \(actual) at frame \(frames.count)")
            exit(4)
        }
        if resizeTest || resizeSweep {
            let view=hud.window!.contentView!
            let pixels=view.convertToBacking(view.bounds).size
            precondition(actual==CGSize(width:pixels.width.rounded(),height:pixels.height.rounded()),
                         "Metal texture does not match the live window backing")
            if actual != resolution && resolution != .zero {
                resizeCount+=1
                print("Verified resized drawable",actual)
            }
            // Change the test window only after the current presentation is
            // scheduled. Check every later frame against the new backing.
            if resizeTest && frames.count%28==0 && frames.count<=18*28 {
                let k=CGFloat((frames.count/28-1)%4)
                DispatchQueue.main.async {
                    view.window?.setContentSize(CGSize(width:854+80*k,height:560+44*k))
                }
            }
        }
        resolution=actual
        if mapTour ? frames.count==48*(viewpoints.count+1) : (tour ? (site==sites.count-1 && run.elapsed>=sweep) : run.result != .playing) {
            finished=true
            DispatchQueue.main.asyncAfter(deadline:.now()+0.55) {self.report(run)}
        }
    }
    private func report(_ run:Run) {
        if probeCadence {
            precondition(frames.count>65 && stride(from:8,through:64,by:8).allSatisfy{frames[$0].busyAcquisition})
            if !CommandLine.arguments.contains("--streak-only") && !CommandLine.arguments.contains("--shared-transaction") {
                precondition(frames[65].direct)
            }
        }
        if resizeSweep {
            precondition(sweepTick==120 && resizeCount>0 && resolution==frames[0].pixels)
            print("Verified \(resizeCount) drawable changes across \(sweepTick) resize ticks")
        }
        if resizeTest {precondition(resizeCount==18,"Incomplete drawable resize test")}
        hud.reportPaint()
        world.sunlight.mirror.report()
        print("HUD paint calls including warm-up: \(hud.paints)")
        if mapTour && verifyOverlay {
            precondition(hud.mapBackdrop!.isHidden && overlay != nil)
            do {try NSBitmapImageRep(cgImage:overlay!).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/map-overlay.png"))}
            catch {print(error);exit(3)}
        }
        func capture(_ pixels:MTLBuffer,_ imageWidth:Int,_ imageHeight:Int)->CGImage {
            let data=Data(bytes:pixels.contents(),count:pixels.length)
            let info=CGBitmapInfo.byteOrder32Little.union(CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedFirst.rawValue))
            return CGImage(width:imageWidth,height:imageHeight,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:imageWidth*4,
                           space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:info,provider:CGDataProvider(data:data as CFData)!,
                           decode:nil,shouldInterpolate:false,intent:.defaultIntent)!
        }
        if verifyOverlay {
            guard let (buffer,w,h)=opening else {fatalError("Missing opening map frame")}
            let bitmap=NSBitmapImageRep(cgImage:capture(buffer,w,h))
            do {try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/map-opening.png"))}
            catch {print(error);exit(3)}
        }
        if let pixels {
            let cg=capture(pixels,imageWidth,imageHeight)
            if let overlay {
                let ctx=CGContext(data:nil,width:imageWidth,height:imageHeight,bitsPerComponent:8,bytesPerRow:0,
                                  space:CGColorSpace(name:CGColorSpace.sRGB)!,
                                  bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
                let area=CGRect(x:0,y:0,width:imageWidth,height:imageHeight)
                ctx.draw(cg,in:area)
                ctx.draw(overlay,in:area)
                do {try NSBitmapImageRep(cgImage:ctx.makeImage()!).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/map-composite.png"))}
                catch {print(error);exit(3)}
            }
            do {try NSBitmapImageRep(cgImage:cg).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/live-frame.png"))}
            catch {print(error);exit(3)}
        }
        let start=frames[0].start
        var output="frame,simulation_s,draw_s,encode_ms,gpu_ms,presented_s,draw_to_present_ms,interval_ms,callback,error,sunlight_updates,acquire_ms,sample_to_present_ms,sample_interval_ms,gpu_end_s,notified_s,site,fixed_yaw_rad,camera_yaw_rad,width_px,height_px,resize_tick,sunlight_slides,sunlight_prepared,sunlight_hits,sunlight_immediate,prefetch_gpu_ms,prefetch_errors,busy_acquisition,direct_presentation,cadence_probe,map_visible,simulation_ms,shots,active_bursts,drones_cleared,poll_wait_ms,camera_east_m,camera_south_m,camera_height_m,camera_pitch_rad,street,window_visible\n"
        var delivered=[Double](), gpu=[Double](), latency=[Double](), response=[Double](), cadence=[Double](), errors=0, skipped=0, pending=0
        var hidden=0, hiddenSkipped=0
        var mapIntervals=[Double]()
        for (i,s) in frames.enumerated() {
            let (time,cost,error,callback,end,notified)=s.read()
            let interval=time>0 && !delivered.isEmpty ? (time-delivered.last!)*1000:0
            if !s.windowVisible {
                hidden+=1
                if time<=0 && callback {hiddenSkipped+=1}
            }
            if mapTour {mapIntervals.append(interval)}
            if error {errors+=1}
            if cost>0 {gpu.append(cost*1000)}
            if time>0 {delivered.append(time);latency.append(1000*(time-s.start))}
            else if callback {skipped+=1} else {pending+=1}
            let wait=(s.sampled-s.start)*1000
            let sampleTime=time>0 ? (time-s.sampled)*1000:0
            let period=i>0 ? (s.sampled-frames[i-1].sampled)*1000:0
            if time>0 {response.append(sampleTime)}
            if i>0 {cadence.append(period)}
            // Resolve names after the replay so the lookup cannot delay a frame.
            let street=streetName(P(Double(s.eye.x),Double(s.eye.z))).replacingOccurrences(of:"\"",with:"\"\"")
            output+="\(i),\(s.simulation),\(s.start-start),\(s.encoded*1000),\(cost*1000),\(time>0 ? time-start:0),\(time>0 ? (time-s.start)*1000:0),\(interval),\(callback),\(error),\(s.sunlightUpdates),\(wait),\(sampleTime),\(period),\(end-start),\(notified-start),\(s.site),\(s.fixedYaw),\(s.yaw),\(Int(s.pixels.width)),\(Int(s.pixels.height)),\(s.resizeTick),\(s.sunlightSlides),\(s.prepared),\(s.hits),\(s.immediate),\(s.prefetchGPU*1000),\(s.prefetchErrors),\(s.busyAcquisition),\(s.direct),\(s.cadenceProbe),\(s.mapVisible),\(s.simulated*1000),\(s.shots),\(s.bursts),\(s.cleared),\(s.pollWait*1000),"
            output+="\(s.eye.x),\(s.eye.z),\(s.eye.y),\(s.pitch),\"\(street)\",\(s.windowVisible)\n"
        }
        let path=mapTour ? "build/map-tour.csv":(tour ? "build/tour.csv":"build/live.csv")
        do {try output.write(toFile:path,atomically:true,encoding:.utf8)}
        catch {print(error);exit(3)}
        if quickBrowse {
            print("Continuous browsing, one selection every six frames, reversing halfway")
        } else if mapTour {
            for i in 0...viewpoints.count {
                let base=48*i
                func interval(_ t:Int)->String {
                    let ms=mapIntervals[base+t]
                    return ms>0 ? String(format:"%.2f ms",ms):"not presented"
                }
                let name=i==viewpoints.count ? "Cancel":viewpoints[i].name
                let redraws=frames[base+28].sunlightUpdates-frames[base+27].sunlightUpdates
                if i<viewpoints.count {precondition(redraws==0)}
                print("\(name) open \(interval(5)), preview \(interval(i==0 ? 18:12)), exit \(interval(28)), exit redraws \(redraws)")
            }
        } else if tour {
            print("Live Explore sweep at \(Int(resolution.width)) × \(Int(resolution.height))")
            for i in sites.indices {
                let start=siteStarts[i], end=i+1<sites.count ? siteStarts[i+1]:frames.count
                let samples=frames[start..<end].map{$0.read().0}.filter{$0>0}
                let intervals=zip(samples,samples.dropFirst()).map{($1-$0)*1000}.sorted()
                guard intervals.count>1 else {print("No measurements at \(sites[i].name)");exit(2)}
                let fps=Double(intervals.count)/(samples.last!-samples.first!)
                let transition=i==0 ? 0:(samples[0]-frames[start-1].read().0)*1000
                print(String(format:"%@, frames %d, %.2f fps, interval p95 %.2f ms, worst %.2f ms, entry %.2f ms",sites[i].name,samples.count,fps,intervals[intervals.count*95/100],intervals.last!,transition))
            }
        } else {
            print("Live Metal run: \(Int(resolution.width)) × \(Int(resolution.height)), \(run.index) drones, \(run.shots) shots, \(run.shield) shield.")
        }
        print("Window not visible at submission:",hidden,"frames,",hiddenSkipped,"skipped")
        print("Display ticks while a drawable was pending: \(busy)")
        print("Submitted \(frames.count), presented \(delivered.count), skipped \(skipped), missing callbacks \(pending), unavailable drawables \(failures), Metal errors \(errors).")
        func summary(_ name:String,_ times:[Double]) {
            guard !times.isEmpty else {return}
            let values=times.sorted(), n=times.count
            print(String(format:"%@ ms: median %.2f, p95 %.2f, p99 %.2f, max %.2f",name,values[n/2],values[n*95/100],values[n*99/100],values.last!))
        }
        summary("Drawable and pass setup",frames.map{($0.sampled-$0.start-$0.pollWait)*1000})
        summary("Deferred input wait",frames.filter{$0.pollWait>0}.map{$0.pollWait*1000})
        summary("Input sampling interval",cadence)
        summary("Sample to presentation",response)
        summary("Simulation and encoding",frames.map{($0.encoded-($0.sampled-$0.start))*1000})
        summary("GPU",gpu)
        summary("Draw to presentation",latency)
        if delivered.count>1 {
            let intervals=zip(delivered,delivered.dropFirst()).map{($1-$0)*1000}
            summary("Presentation interval",intervals)
            let fps=Double(intervals.count)/(delivered.last!-delivered.first!)
            print(String(format:"%.2f presented fps, %d intervals over 25 ms.",fps,intervals.filter{$0>25}.count))
            let used=scales.suffix(frames.count)
            print("Scene scale: "+Set(used).sorted(by:>).map{s in String(format:"%.0f%% for %d frames",s*100,used.filter{$0==s}.count)}.joined(separator:", "))
        }
        if let probe {
            probe.cancel()
            let presentation=frames.map{$0.read().0}
            var events="sent_s,received_s,frame\n", i=0
            var dispatch=[Double](), lag=[Double](), total=[Double]()
            for (sent,received) in deliveries where sent>=frames[0].sampled {
                while i<frames.count && frames[i].sampled<received {i+=1}
                if i==frames.count {break}
                events+="\(sent-start),\(received-start),\(i)\n"
                dispatch.append(1000*(received-sent))
                lag.append(1000*(frames[i].sampled-sent))
                if presentation[i]>0 {total.append(1000*(presentation[i]-sent))}
            }
            do {try events.write(toFile:"build/events.csv",atomically:true,encoding:.utf8)}
            catch {print(error);exit(3)}
            summary("Main dispatch",dispatch)
            summary("Probe to poll",lag)
            summary("Probe to display",total)
        }
        if let activity {ProcessInfo.processInfo.endActivity(activity)}
        if crouchReplay {
            precondition(sawCrouch && stoodUp && run.stance==0)
            print("Verified crouch and return to standing during live play")
        }
        if keyReplay {
            precondition(keyChanges>2 && run.result == .clear)
            print("Verified opening half-tick sidestep and",keyChanges,"timed key events")
        }
        if trackpad {
            precondition(aimPresses>0 && firePresses>0 && run.shots>=run.course.minimumShots)
            print("Verified keyboard aim and fire, Q presses",aimPresses,"Space presses",firePresses,
                  "shots",run.shots)
        }
        if flick {
            print("Mouse presses followed by off-target drags",presses,"shots",run.shots)
            precondition(presses==run.shots && presses>0)
        }
        if tapOnly,let controller {
            if rechargeTap {
                precondition(controller.swapTap && latchVerified)
                print("Verified one pulse on the recharge completion tick")
            }
            if earlyTaps {
                print("Fresh taps received with more than one recovery tick left",recoveryPresses)
                precondition(recoveryPresses>0)
            }
            print("Between-poll trigger taps",controller.sentTaps,"shots",run.shots)
            precondition(controller.sentTaps==run.shots && run.shots>0)
        }
        if markReplay {
            print("Peak concurrent surface marks",peakMarks)
            precondition(peakMarks>=12 && run.marks.isEmpty)
        }
        let completed=mapTour ? (frames.count==48*(viewpoints.count+1) && run.exploring && !hud.mapOpen) : tour ? (siteStarts.count==sites.count && run.exploring):(run.result == .clear && run.index==run.course.anchors.count && run.shots==run.course.minimumShots+(markReplay ? 12:0))
        // A callback with presentedTime == 0 reports a discarded frame.
        // Leave the trace on disk for diagnosis but fail the profile.
        let allPresented=delivered.count==frames.count && delivered.count>100 && failures==0 && errors==0
        exit(completed && allPresented && hud.paints>100 && (!verifyFrame || pixels != nil) ? 0:2)
    }
}
