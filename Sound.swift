import AVFoundation
import os
import Foundation

/// Original, deterministic PCM effects. No external sound library or system alerts.
enum Synthesis {
    static let rate=48000.0
    static func samples(_ cue:Cue)->[Float] {
        let duration:Double
        switch cue {
        case .success,.failure: duration=1.18
        case .reload: duration=0.93
        case .hit,.damage: duration=0.54
        default: duration=0.35
        }
        var seed:UInt64=UInt64(101+Cue.samples.firstIndex(of:cue)!)
        var low=0.0, bass=0.0
        var output=[Float](repeating:0,count:Int(rate*duration))
        let tau=2*Double.pi
        for i in output.indices {
            let t=Double(i)/rate
            seed=seed &* 6364136223846793005 &+ 1442695040888963407
            let noise=Double(seed>>32)/2147483648-1
            low+=0.21*(noise-low); bass+=0.047*(low-bass)
            func ring(_ hz:Double,_ decay:Double,_ delay:Double=0)->Double {
                let x=t-delay
                return x<0 ? 0:sin(tau*hz*x)*exp(-x*decay)*min(1,x*850)
            }
            func latch(_ d:Double)->Double {
                let x=t-d
                return x<0 ? 0:0.45*(noise-low)*exp(-x*88)+0.23*ring(1750,70,d)+0.32*ring(420,85,d)
            }
            var value=0.0
            switch cue {
            case .pulse:
                let sweep=sin(tau*(70*t+5.4*(1-exp(-t*82))))
                value=0.62*sweep*exp(-t*23)+0.85*low*exp(-t*19)
                value+=0.25*ring(1350,66)+0.20*latch(0.048)+0.35*bass*exp(-t*8)
                if i>3936 {value+=0.13*Double(output[i-3936])}
            case let .step(kind,take,_):
                // Heel, then a smaller toe contact. Vary pitch, spacing and
                // noise independently so each foot has three distinct takes.
                let k=Double(take), toe=0.057+0.004*k
                let heel=exp(-t*31), roll=t>toe ? exp(-(t-toe)*36):0
                let body=0.16*ring(83+k*3,34)+bass*(1.36*heel+0.64*roll)
                let scuff=(low-bass)*(heel+0.63*roll)
                let grit=(noise-low)*(heel+0.32*roll)
                switch kind {
                case .asphalt:
                    value=body+0.32*scuff+0.062*grit
                case .stone:
                    value=body+0.26*scuff+0.10*grit+0.11*ring(725+13*k,61)
                    value+=0.082*ring(1210+17*k,82,toe)
                case .setts:
                    value=body+0.39*scuff+0.085*grit+0.11*ring(480+9*k,47)
                    value+=0.28*latch(0.018+k*0.001)+0.14*latch(toe+0.015)
                case .grass:
                    let swish=exp(-abs(t-0.084-k*0.005)*18)
                    value=body*0.68+0.19*scuff+swish*(0.23*(low-bass)+0.043*noise)
                    value+=0.042*(noise-low)*exp(-abs(t-0.15+0.008*k)*91)
                case .wood:
                    value=body*0.86+0.24*scuff+0.19*ring(155+3*k,18)
                    value+=0.11*ring(349+7*k,29)+0.09*ring(223+4*k,30,toe)
                case .glass,.metal,.water:preconditionFailure("Unsupported walking surface")
                }
            case .hit:
                value=0.27*ring(984,18)+0.20*ring(1476,17,0.036)+0.9*low*exp(-t*18)+0.19*ring(58,14)
            case .armour:
                value=0.25*ring(382,13)+0.17*ring(1111,24)+0.16*ring(1640,22,0.038)
                value+=0.31*(noise-low)*exp(-t*48)
            case let .scatter(kind,_):
                let age=t-0.032
                if age>0 {
                    let crack=(noise-low)*exp(-age*45)
                    let thud=bass*exp(-age*23)
                    switch kind {
                    case .asphalt:value=0.22*crack+1.25*thud+0.32*low*exp(-age*18)
                    case .stone,.setts:
                        value=0.33*crack+0.13*ring(2140,19,0.038)+0.19*ring(640,43,0.047)
                        value+=0.15*low*exp(-age*14)+0.14*latch(kind == .stone ? 0.083:0.061)
                    case .water:
                        value=0.86*thud+0.29*(noise-low)*exp(-age*18)+0.4*low*exp(-age*9)
                        value+=0.12*ring(515,38,0.073)+0.09*ring(782,47,0.101)
                    case .grass:value=1.44*thud+0.58*low*exp(-age*16)+0.081*crack
                    case .wood:
                        value=0.26*crack+0.29*ring(274,22,0.032)+0.18*ring(558,31,0.034)+0.67*thud
                    case .metal:
                        value=0.29*crack+0.23*ring(1190,10,0.032)+0.13*ring(2013,14,0.033)
                        value+=0.072*ring(3465,23,0.035)
                    case .glass:
                        value=0.23*crack+0.14*ring(2795,13,0.032)+0.11*ring(4203,19,0.033)
                        value+=0.15*ring(949,18,0.032)
                    }
                }
            case .reload:
                let release=Run.recharge*WeaponPose.unlatch, seat=Run.recharge*WeaponPose.reseat
                value=latch(0.03)+latch(release)*0.62+latch(seat)+latch(0.748)*0.54
                value+=0.12*ring(2190,113,release)+0.21*ring(237,71,seat)
                value+=0.12*low*exp(-abs(t-0.38)*12)
            case .ready: value=0.6*latch(0)+0.1*ring(1260,24,0.03)
            case .launch:
                let sweep=sin(tau*(124*t+24*(1-exp(-t*32))))
                value=(0.39*sweep+0.64*low)*exp(-t*16)*min(1,t*900)
                value+=0.12*ring(890,31)
            case .warning: value=0.15*(ring(734,23)+ring(734,23,0.14))
            case .damage:
                value=0.52*sin(tau*(46*t+2.6*(1-exp(-t*52))))*exp(-t*9)+low*exp(-t*11)
            case .success: value=0.17*(ring(440,5)+ring(554.37,5,0.12)+ring(659.25,5,0.24)+ring(880,5,0.36))
            case .failure: value=0.19*(ring(293.66,5)+ring(220,4,0.14)+ring(146.83,4,0.32))
            }
            output[i]=Float(tanh(value)*min(1,t*1200,(duration-t)*55))
        }
        return output
    }
    static func validate(){
        for cue in Cue.samples {
            let pcm=samples(cue)
            if cue == .reload {
                for t in [WeaponPose.unlatch,WeaponPose.reseat] {
                    let k=Int(t*Run.recharge*rate)
                    let before=pcm[k-480..<k].map{abs($0)}.max()!
                    let after=pcm[k..<k+480].map{abs($0)}.max()!
                    precondition(after>0.22 && after>before*4)
                }
            }
            let peak=pcm.map{abs($0)}.max()!
            precondition(peak>0.04 && peak<1 && pcm.allSatisfy{$0.isFinite})
        }
        print("Validated \(Cue.samples.count) synthesized audio cues at 48 kHz")
    }
}

/// The game publishes each tick's sounds together. The render callback
/// owns all cursors and never waits on the game thread. Each slot holds
/// the latest request for that voice, matching round-robin interruption.
private final class Effects {
    static let count=12
    struct Voice {
        var clip = -1, offset=0
        var echoes=PassageSound.Taps()
        var left:Float=0, right:Float=0
    }
    struct Requests {
        var slots=Array(repeating:Voice(),count:Effects.count)
        var next=0
    }
    let pending=OSAllocatedUnfairLock(initialState:Requests())
    private let clips=Cue.samples.map(Synthesis.samples)
    // Prefilter reflected paths once, outside the render callback.
    private lazy var reflected=clips.map { pcm -> [Float] in
        var state:Float=0
        return pcm.map { sample in
            state+=0.38*(sample-state)
            return state
        }
    }
    init() {_ = reflected.count}
    private let indices=Dictionary(uniqueKeysWithValues:Cue.samples.enumerated().map {($1,$0)})
    private var playing=Array(repeating:Voice(),count:Effects.count)

    func schedule(_ events:[Cue],_ pan:Float,_ shieldPan:Float,_ echoes:PassageSound.Taps) {
        pending.withLock { requests in
            for cue in events {
                let x:Float
                switch cue {
                case .damage:x=max(-1,min(1,shieldPan))
                case .hit,.warning,.launch,.armour:x=max(-1,min(1,pan))
                case .step:x=cue.left==true ? -0.22:0.22
                default:x=0
                }
                // Keep centre gain at unity, attenuate the far ear only.
                requests.slots[requests.next]=Voice(clip:indices[cue.sample]!,
                    left:cue.gain*(1-max(x,0)),right:cue.gain*(1+min(x,0)))
                switch cue {
                case .pulse,.step,.reload:
                    requests.slots[requests.next].echoes=echoes
                default:break
                }
                requests.next=(requests.next+1)%Self.count
            }
        }
    }

    func write(_ left:UnsafeMutablePointer<Float>,_ right:UnsafeMutablePointer<Float>,_ frames:Int) {
        _=pending.withLockIfAvailable { requests in
            for i in 0..<Self.count where requests.slots[i].clip>=0 {
                playing[i]=requests.slots[i]
                requests.slots[i].clip = -1
            }
        }
        left.update(repeating:0,count:frames)
        right.update(repeating:0,count:frames)
        for i in 0..<Self.count where playing[i].clip>=0 {
            let voice=playing[i], pcm=clips[voice.clip]
            let n=max(0,min(frames,pcm.count-voice.offset))
            for j in 0..<n {
                let sample=pcm[voice.offset+j]
                left[j]+=sample*voice.left
                right[j]+=sample*voice.right
            }
            let taps=voice.echoes
            if taps.tail>0 {
                let bounced=reflected[voice.clip]
                for k in 0..<8 {
                    let start=voice.offset-Int(taps.delays[k])
                    let first=max(0,-start),end=min(frames,pcm.count-start)
                    if first>=end {continue}
                    let l=taps.left[k]*voice.left,r=taps.right[k]*voice.right
                    for j in first..<end {
                        let sample=bounced[start+j]
                        left[j]+=sample*l
                        right[j]+=sample*r
                    }
                }
            }
            playing[i].offset+=frames
            if playing[i].offset>=pcm.count+taps.tail {playing[i].clip = -1}
        }
    }
}

final class Soundscape {
    private let engine=AVAudioEngine()
    let ambience=Ambience()
    private let effects=Effects()
    private var available=false
    var active:Bool {available && engine.isRunning}
    init(offline:Bool=false){
        let source=AVAudioSourceNode(format:ambience.format) { [effects] _,_,count,list in
            let channels=UnsafeMutableAudioBufferListPointer(list)
            guard channels.count==2,let l=channels[0].mData,let r=channels[1].mData else {return kAudio_ParamError}
            effects.write(l.assumingMemoryBound(to:Float.self),r.assumingMemoryBound(to:Float.self),Int(count))
            return noErr
        }
        engine.attach(source)
        if #available(macOS 27.0,*) {
            do {try engine.connectNode(source,to:engine.mainMixerNode,format:ambience.format)}
            catch {print("Audio connection unavailable: \(error)");return}
        } else {engine.connect(source,to:engine.mainMixerNode,format:ambience.format)}
        engine.attach(ambience.node)
        if #available(macOS 27.0,*) {
            do {try engine.connectNode(ambience.node,to:engine.mainMixerNode,format:ambience.format)}
            catch {print("Ambience connection unavailable: \(error)")}
        } else {engine.connect(ambience.node,to:engine.mainMixerNode,format:ambience.format)}
        engine.mainMixerNode.outputVolume=0.67
        if offline {
            let stereo=AVAudioFormat(standardFormatWithSampleRate:Synthesis.rate,channels:2)!
            do {try engine.enableManualRenderingMode(.offline,format:stereo,maximumFrameCount:800)}
            catch {print(error);return}
        } else if engine.outputNode.outputFormat(forBus:0).channelCount==0 {return}
        do {try engine.start();available=true}
        catch {print("Audio output unavailable: \(error)")}
    }
    func render() throws -> AVAudioPCMBuffer {
        let buffer=AVAudioPCMBuffer(pcmFormat:engine.manualRenderingFormat,frameCapacity:800)!
        let status=try engine.renderOffline(800,to:buffer)
        precondition(status == .success && buffer.frameLength==800)
        return buffer
    }
    func play(_ events:[Cue],pan:Float,shieldPan:Float?=nil,listener:Run?=nil) {
        guard available && !events.isEmpty else {return}
        effects.schedule(events,pan,shieldPan ?? pan,listener.map(PassageSound.reflections) ?? PassageSound.Taps())
    }
}

extension Soundscape {
    /// Exercise the first simultaneous shot and impact after one second
    /// on the menu. A started voice must stay silent until scheduled.
    static func checkVoiceStart() throws {
        let sound=Soundscape(offline:true)
        precondition(sound.active)
        func peaks(_ block:AVAudioPCMBuffer)->[Float] {
            (0..<2).map { channel in
                let samples=UnsafeBufferPointer(start:block.floatChannelData![channel],count:Int(block.frameLength))
                return samples.reduce(Float.zero) {max($0,abs($1))}
            }
        }
        for _ in 0..<60 {
            let quiet=peaks(try sound.render())
            precondition(quiet.allSatisfy{$0<0.00001})
        }
        sound.play([.pulse,.hit],pan:1)
        let block=try sound.render(), attack=peaks(block)
        // The pulse is centred. The hard-right hit must add a distinct
        // signal to the right channel in this same block.
        let stereo=block.floatChannelData!
        precondition((0..<Int(block.frameLength)).contains {abs(stereo[1][$0]-stereo[0][$0])>0.01})
        precondition(attack.allSatisfy{$0>0.01 && $0<1})
        let pulse=Synthesis.samples(.pulse), hit=Synthesis.samples(.hit)
        for i in 0..<Int(block.frameLength) {
            precondition(abs(stereo[0][i]-0.67*pulse[i])<0.00001)
            precondition(abs(stereo[1][i]-0.67*(pulse[i]+hit[i]))<0.00001)
        }
        let separate=Soundscape(offline:true)
        separate.play([.hit,.damage],pan:-1,shieldPan:1)
        let mixed=try separate.render(), damage=Synthesis.samples(.damage)
        for i in 0..<Int(mixed.frameLength) {
            precondition(abs(mixed.floatChannelData![0][i]-0.67*hit[i])<0.00001)
            precondition(abs(mixed.floatChannelData![1][i]-0.67*damage[i])<0.00001)
        }
        print("Verified independent stereo placement of simultaneous return fire and shield loss")
        print("Validated 12 idle voices and first-block pulse and hit mix",attack)
    }

    /// Record the real stereo mixer with enough separation to hear both the
    /// leading attack and the decay. This also exercises voice reuse.
    static func surfaceDemo() throws {
        let sound=Soundscape(offline:true)
        precondition(sound.active)
        var settings=sound.engine.manualRenderingFormat.settings
        settings[AVLinearPCMIsNonInterleaved]=false
        let file=try AVAudioFile(forWriting:URL(fileURLWithPath:"build/surfaces.wav"),settings:settings)
        var samples=[Cue]()
        for kind in SurfaceKind.allCases where kind.walkable {
            for i in 0..<6 {samples.append(.step(kind,i,0.83))}
        }
        for kind in SurfaceKind.allCases {samples.append(.scatter(kind,1))}
        var peak:Float=0
        for cue in samples {
            sound.play([cue],pan:0)
            var energy=[0.0,0.0]
            for _ in 0..<24 {
                let b=try sound.render()
                for channel in 0..<2 {
                    let ptr=b.floatChannelData![channel]
                    for i in 0..<Int(b.frameLength) {
                        let value=ptr[i]
                        peak=max(peak,abs(value))
                        energy[channel]+=Double(value*value)
                    }
                }
                try file.write(from:b)
            }
            precondition(energy.min()!>0.01)
            if let left=cue.left {
                precondition(energy[left ? 0:1]>energy[left ? 1:0]*1.15)
            } else {precondition(abs(energy[0]-energy[1])<0.001)}
        }
        precondition(peak<1 && file.length==Int64(samples.count*24*800))
        print("Stereo surface demo \(samples.count) voices, peak \(peak), \(file.length) frames")
    }
}

extension Soundscape {
    static func outdoorDemo() throws {
        let sound=Soundscape(offline:true)
        precondition(sound.active)
        var settings=sound.engine.manualRenderingFormat.settings
        settings[AVLinearPCMIsNonInterleaved]=false
        let file=try AVAudioFile(forWriting:URL(fileURLWithPath:"build/outdoors.wav"),settings:settings)
        var run=Run(exploring:true)
        var peak:Float=0
        for segment in 0..<8 {
            for i in 0..<240 {
                switch segment {
                case 0:run.position=spawn
                case 1:run.position=Elms.footway[1]
                case 2,3:
                    run.position=Watkins.point(0.35,0)
                    run.yaw=atan2(-Watkins.n.x,-Watkins.n.y)+(segment==2 ? 0:Double.pi)
                case 4:
                    run.position=Watkins.point(0.35+(Watkins.span-0.7)*Double(i)/239,0)
                    run.yaw=atan2(-Watkins.n.x,-Watkins.n.y)
                case 5:run.position=Rail.point(Rail.centre(0),0)
                case 6:
                    run.exploring=false
                    run.lock=i<60 ? 0:1.55
                    if i==60 {sound.play([.warning],pan:0)}
                default:break
                }
                sound.ambience.listen(segment==7 ? nil:run)
                let buffer=try sound.render()
                for ch in 0..<2 {
                    let ptr=buffer.floatChannelData![ch]
                    for j in 0..<800 {
                        precondition(ptr[j].isFinite)
                        peak=max(peak,abs(ptr[j]))
                        if segment==7 && i>60 {precondition(abs(ptr[j])<0.000001)}
                    }
                }
                try file.write(from:buffer)
            }
        }
        print("Outdoor stereo mix peak",peak)
        precondition(peak>0.04 && peak<1 && file.length==1536000)
    }
}
