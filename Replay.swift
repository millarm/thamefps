import SceneKit
import AVFoundation
import simd

/// Offscreen check of a complete run including the same movement, target,
/// equipment, stereo mix and HUD code used in the interactive window.
func benchmark(_ renderer:SCNRenderer) throws {
    var pipe:FileHandle?
    if let i=CommandLine.arguments.firstIndex(of:"--movie") {
        guard i+1<CommandLine.arguments.count,
              let sink=FileHandle(forWritingAtPath:CommandLine.arguments[i+1]) else {throw CocoaError(.fileWriteUnknown)}
        pipe=sink
    }
    defer {try? pipe?.close()}
    let audio=Soundscape(offline:true)
    let size=CGSize(width:1920,height:1080)
    let hud=HUD(frame:NSRect(origin:.zero,size:size))
    hud.running=true
    let id=requestedCourse()
    let controller=id==0 ? nil:ControllerReplay()
    var run=Run.challenge(id), times=[Double](), mixedPeak:Float=0
    var warnings=0, bursts=0
    var output="frame,simulation_s,latency_ms,simulation_audio_ms,scene_readback_ms,hud_ms,shield,cleared\n"
    let format=AVAudioFormat(standardFormatWithSampleRate:Synthesis.rate,channels:2)!
    var settings=format.settings
    settings[AVLinearPCMIsNonInterleaved]=false
    let file=try AVAudioFile(forWriting:URL(fileURLWithPath:"build/replay.wav"),settings:settings)
    for frame in 0..<5400 {
        if run.result != .playing {break}
        try autoreleasepool {
            let input=controller?.input(run) ?? replayInput(&run)
            let delta=run.target-run.eye
            let pan=dot(P(delta.x,delta.z),run.right)/max(1,length(delta))
            let start=CACurrentMediaTime()
            let events=run.advance(1.0/60,input)
            audio.ambience.listen(run)
            audio.play(events,pan:Float(pan),shieldPan:run.shieldPan,listener:run)
            let buffer=try audio.render()
            for channel in 0..<2 {
                let ptr=buffer.floatChannelData![channel]
                for i in 0..<Int(buffer.frameLength) {mixedPeak=max(mixedPeak,abs(ptr[i]))}
            }
            let simulated=CACurrentMediaTime()
            camera.position=sc(run.eye)
            camera.eulerAngles=sc(V(run.pitch,run.yaw,0))
            camera.camera!.fieldOfView=67-24*run.zoom
            equipment.apply(run)
            let image=renderer.daylightShot(atTime:2+run.elapsed,with:size,antialiasingMode:.multisampling2X)
            let rendered=CACurrentMediaTime()
            hud.state=run; hud.running=run.result == .playing
            if frame%20==0 {hud.street=streetName(run.position)}
            let bitmap=hud.composite(image)
            let done=CACurrentMediaTime()
            let ms=(done-start)*1000
            try file.write(from:buffer)
            if let pipe {
                precondition(bitmap.bytesPerRow==1920*4 && bitmap.bitsPerPixel==32)
                let pixels=Data(bytesNoCopy:bitmap.bitmapData!,count:bitmap.bytesPerRow*1080,deallocator:.none)
                try pipe.write(contentsOf:pixels)
                if run.result == .clear {
                    for j in 1...72 {
                        try autoreleasepool {
                            _=run.finishBurst(1.0/60)
                            equipment.apply(run)
                            let end=renderer.daylightShot(atTime:2+run.elapsed+Double(j)/60,with:size,antialiasingMode:.multisampling2X)
                            let frame=hud.composite(end)
                            precondition(frame.bytesPerRow==1920*4 && frame.bitsPerPixel==32)
                            try pipe.write(contentsOf:Data(bytes:frame.bitmapData!,count:frame.bytesPerRow*1080))
                            try file.write(from:audio.render())
                        }
                    }
                }
            }
            times.append(ms)
            output+="\(frame),\(run.time),\(ms),\((simulated-start)*1000),\((rendered-simulated)*1000),\((done-rendered)*1000),\(run.shield),\(run.index)\n"
            var capture:String?
            if events.contains(.warning) {warnings+=1; capture="warning"}
            if events.contains(.hit) {bursts+=1;capture="impact"}
            if run.result == .clear {capture="clear"}
            if let capture {
                try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+capture+".png"))
            }
        }
    }
    precondition(run.result == .clear && bursts==run.course.anchors.count && (id != 0 || warnings>0) && run.shots==run.course.minimumShots)
    precondition(mixedPeak>0.1 && mixedPeak<1)
    try output.write(toFile:"build/profile.csv",atomically:true,encoding:.utf8)
    times.sort()
    let count=times.count
    print(String(format:"1080p offline replay with HUD, audio and readback (%d frames): median %.2f ms, p95 %.2f ms, p99 %.2f ms, %d over 16.67 ms, audio peak %.3f",count,times[count/2],times[count*95/100],times[count*99/100],times.filter{$0>1000/60}.count,mixedPeak))
}

/// Identical poses and input on both sides, sampled at the Mac's measured
/// refresh rate. Export at half speed for inspection without frame blending.
func compareMotion(_ pipe:FileHandle) throws {
    let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
    renderer.scene=world.scene;renderer.pointOfView=camera
    let size=NSSize(width:960,height:960)
    let labels=HUD(frame:NSRect(origin:.zero,size:size))
    let heading=NSFont.systemFont(ofSize:24,weight:.bold)
    let detail=NSFont.monospacedSystemFont(ofSize:18,weight:.medium)
    let input=Controls(look:P(0.27,0)), rate=52.7
    let count=132
    for site in [0,4,8] {
        var run=Run(exploring:true)
        run.travel(to:site)
        run.yaw+=input.look.x*2.9*Double(count)/(2*rate)
        var previous=[run.yaw,run.yaw]
        for frame in 1...count {
            try autoreleasepool {
                _=run.advance(1/rate,input)
                let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1920,pixelsHigh:1080,bitsPerSample:8,
                    samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:7680,bitsPerPixel:32)!
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap)
                color(0x101b23).setFill();NSRect(x:0,y:0,width:1920,height:1080).fill()
                for (i,pose) in [run,run.view(input)].enumerated() {
                    let x=Double(i*960), tint=i==0 ? labels.orange:labels.accent
                    camera.position=sc(pose.eye)
                    camera.eulerAngles=sc(V(pose.pitch,pose.yaw,0))
                    equipment.apply(pose)
                    let image=renderer.daylightShot(atTime:Double(frame)/rate,with:size,antialiasingMode:.multisampling2X)
                    image.draw(in:NSRect(x:x,y:52,width:960,height:960))
                    let angle=(previous[i]-pose.yaw)*180/Double.pi
                    previous[i]=pose.yaw
                    let name=i==0 ? "Fixed steps":"Smoothed camera"
                    labels.drawLine(name,heading,tint,x+28,1032,0,shadow:false)
                    labels.drawLine(String(format:"%.3f° per frame",angle),detail,labels.white,x+932,1034,1,shadow:false)
                }
                color(0x101b23).setFill();NSRect(x:958,y:52,width:4,height:960).fill()
                labels.drawLine(viewpoints[site].name.uppercased(),detail,labels.accent,28,15,0,shadow:false)
                labels.drawLine("52.7 Hz    /    0.5× playback",detail,labels.white,960,15,0.5,shadow:false)
                labels.drawLine("© OpenStreetMap contributors",detail,labels.white,1892,15,1,shadow:false)
                NSGraphicsContext.restoreGraphicsState()
                try pipe.write(contentsOf:Data(bytesNoCopy:bitmap.bitmapData!,count:7680*1080,deallocator:.none))
            }
        }
        print("Rendered",count,"paired views at",viewpoints[site].name)
    }
}

/// Three real-time views of the reserve. Keep the eye on the same walking
/// surface as Explore and use one simulation clock for wind and ripples.
func landscapeFilm(_ pipe:FileHandle,wind:Bool) throws {
    let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
    renderer.scene=world.scene;renderer.pointOfView=camera
    let size=NSSize(width:1920,height:1080)
    let labels=HUD(frame:NSRect(origin:.zero,size:size))
    let heading=NSFont.systemFont(ofSize:22,weight:.semibold)
    let attribution=NSFont.systemFont(ofSize:16)
    var run=Run(exploring:true)
    run.travel(to:3)
    equipment.apply(run)
    let names=wind ? ["THE SWAN  /  UPPER HIGH STREET","PEARCE MEMORIAL GARDENS"]:
                     ["WATKINS BRIDGE","CUTTLE BROOK","PHOENIX TRAIL"]
    for frame in 0..<(240*names.count) {
        try autoreleasepool {
            let time=Double(frame)/60
            let segment=frame/240, phase=Double(frame%240)/239
            if wind {
                world.sunlight.flags.frame(segment==1)
            } else {
                let t=phase*phase*(3-2*phase)
                let p:P, yaw:Double, pitch:Double, fov:Double
                switch segment {
                case 0:
                    p=Watkins.point(0.41+t*8.92,0)
                    yaw=atan2(-Watkins.u.x,-Watkins.u.y)
                    pitch = -0.212+0.06*t
                    fov=59
                case 1:
                    p=Watkins.point(4.33+1.4*t,0)
                    yaw=viewpoints[3].yaw+0.12-0.21*t
                    pitch = -0.28+0.15*t
                    fov=44
                default:
                    p=viewpoints[4].p
                    yaw=viewpoints[4].yaw+0.22-0.46*t
                    pitch=viewpoints[4].pitch-0.09+0.112*t
                    fov=54
                }
                precondition(world.clear(p))
                camera.position=sc(v(p,world.walkingHeight(p)+1.67))
                camera.eulerAngles=sc(V(pitch,yaw,0))
                camera.camera!.fieldOfView=fov
            }
            let image=renderer.daylightShot(atTime:time,with:size,antialiasingMode:.multisampling2X)
            let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1920,pixelsHigh:1080,bitsPerSample:8,
                samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:7680,bitsPerPixel:32)!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap)
            image.draw(in:NSRect(origin:.zero,size:size))
            labels.drawLine(names[segment],heading,labels.white,38,31,0,shadow:true)
            labels.drawLine("© OpenStreetMap contributors",attribution,labels.white,1882,31,1,shadow:true)
            NSGraphicsContext.restoreGraphicsState()
            try pipe.write(contentsOf:Data(bytesNoCopy:bitmap.bitmapData!,count:7680*1080,deallocator:.none))
        }
    }
}

/// Compare shelf detail at the same camera pose without waiting for display
/// refresh. Alternate the order so that no mode always runs first or last.
func profileShelves() throws {
    let device=MTLCreateSystemDefaultDevice()!, queue=device.makeCommandQueue()!
    let renderer=SCNRenderer(device:device,options:nil)
    renderer.scene=world.scene; renderer.pointOfView=camera
    let size=CGSize(width:1920,height:1080)
    let desc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm_srgb,width:1920,height:1080,mipmapped:false)
    desc.storageMode = .private; desc.usage = .renderTarget
    let target=device.makeTexture(descriptor:desc)!
    let nodes=world.scene.rootNode.childNodes.filter{$0.name=="shelf stock"}
    precondition(!nodes.isEmpty)
    let original=nodes.map{$0.geometry!}
    let reduced=original.map { source -> SCNGeometry in
        let g=source.copy() as! SCNGeometry
        let levels=source.levelsOfDetail!
        g.levelsOfDetail=[SCNLevelOfDetail(geometry:levels[0].geometry!,worldSpaceDistance:28),levels[1]]
        return g
    }
    gun.isHidden=true; drone.isHidden=true
    var csv="view,round,mode,gpu_ms\n"
    let modes=["current","early","empty"]
    let orders=[[0,1,2],[2,1,0],[1,2,0],[0,2,1],[2,0,1],[1,0,2]]
    let path=[spawn]+route
    var views=path.indices.dropLast().map { ("route-\($0)",path[$0],path[$0+1]) }
    let pane=HighStreet.point(-7.395,0.174)
    views.append(("shop",pane+HighStreet.n*2.7,pane))
    views.append(("across",pane+HighStreet.n*19,pane))
    for (name,eye,look) in views {
        let d=look-eye
        camera.position=sc(world.survey.point(eye,1.67+world.streetRise(eye)))
        camera.eulerAngles=sc(V(0,atan2(-d.x,-d.y),0))
        world.sunlight.prepare(camera.position)
        var costs=[[Double]](repeating:[],count:3)
        for round in -6..<36 {
            for mode in orders[(round+6)%6] {
                try autoreleasepool {
                    for (i,node) in nodes.enumerated() {
                        node.isHidden=mode==2
                        node.geometry=mode==1 ? reduced[i]:original[i]
                    }
                    SCNTransaction.flush()
                    if round == -1 {
                        let shot=ContactLight.capture.shot(renderer,0,size,.multisampling2X)
                        let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                        try data.write(to:URL(fileURLWithPath:"build/shelves-\(name)-\(modes[mode]).png"))
                    }
                    let command=queue.makeCommandBuffer()!
                    ContactLight.capture.render(renderer,0,CGRect(origin:.zero,size:size),command,target,2)
                    command.commit();command.waitUntilCompleted()
                    let ms=1000*(command.gpuEndTime-command.gpuStartTime)
                    precondition(command.status == .completed && ms>0)
                    if round>=0 {
                        costs[mode].append(ms)
                        csv+="\(name),\(round),\(modes[mode]),\(ms)\n"
                    }
                }
            }
        }
        print("Shelf GPU ms",name,costs.map { values in
            let sorted=values.sorted()
            return (sorted[17]+sorted[18])*0.5
        })
    }
    try csv.write(toFile:"build/shelves.csv",atomically:true,encoding:.utf8)
}
