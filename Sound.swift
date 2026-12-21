import AVFoundation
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
                case .glass,.metal:preconditionFailure("Unsupported walking surface")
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
                value=latch(0.03)+latch(0.23)*0.48+latch(0.68)+latch(0.74)*0.54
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
            let peak=pcm.map{abs($0)}.max()!
            precondition(peak>0.04 && peak<1 && pcm.allSatisfy{$0.isFinite})
        }
        print("Validated \(Cue.samples.count) synthesized audio cues at 48 kHz")
    }
}

final class Soundscape {
    private let engine=AVAudioEngine()
    let ambience=Ambience()
    private var buffers=[Cue:AVAudioPCMBuffer]()
    private var players=[AVAudioPlayerNode]()
    private var next=0
    private var available=false
    var active:Bool {available && engine.isRunning}
    init(offline:Bool=false){
        let format=AVAudioFormat(standardFormatWithSampleRate:Synthesis.rate,channels:1)!
        for cue in Cue.samples {
            let pcm=Synthesis.samples(cue)
            let count=AVAudioFrameCount(pcm.count)
            let buffer=AVAudioPCMBuffer(pcmFormat:format,frameCapacity:count)!
            buffer.frameLength=count
            pcm.withUnsafeBufferPointer{src in buffer.floatChannelData![0].update(from:src.baseAddress!,count:src.count)}
            buffers[cue]=buffer
        }
        for _ in 0..<12 {
            let node=AVAudioPlayerNode()
            engine.attach(node)
            if #available(macOS 27.0,*) {
                do {try engine.connectNode(node,to:engine.mainMixerNode,format:format)}
                catch {print("Audio connection unavailable: \(error)");return}
            } else {engine.connect(node,to:engine.mainMixerNode,format:format)}
            players.append(node)
        }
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
    func play(_ events:[Cue],pan:Float) {
        guard available && engine.isRunning else {return}
        for cue in events {
            let player=players[next]
            next=(next+1)%players.count
            switch cue {
            case .hit,.warning,.launch,.damage,.armour:player.pan=pan
            case .step:player.pan=cue.left==true ? -0.22:0.22
            default:player.pan=0
            }
            player.volume=cue.gain
            player.scheduleBuffer(buffers[cue.sample]!,at:nil,options:.interrupts)
            if !player.isPlaying {
                if #available(macOS 27.0,*) {
                    do {try player.playAudio()} catch {print("Audio playback failed: \(error)")}
                } else {player.play()}
            }
        }
    }
}

extension Soundscape {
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
