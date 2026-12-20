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
            audio.play(events,pan:Float(pan))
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
                    for _ in 0..<72 {
                        try pipe.write(contentsOf:pixels)
                        try file.write(from:audio.render())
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
