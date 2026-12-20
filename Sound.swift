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
        var seed:UInt64=UInt64(101+Cue.allCases.firstIndex(of:cue)!)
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
            case .left,.right:
                let k=cue == .left ? 88.0:97.0
                value=(bass*1.6+low*0.17)*exp(-t*24)+0.1*ring(k,45)
                if t>0.065 {value+=low*0.17*exp(-(t-0.065)*28)}
            case .hit:
                value=0.27*ring(984,18)+0.20*ring(1476,17,0.036)+0.9*low*exp(-t*18)+0.19*ring(58,14)
            case .armour:
                value=0.25*ring(382,13)+0.17*ring(1111,24)+0.16*ring(1640,22,0.038)
                value+=0.31*(noise-low)*exp(-t*48)
            case .scatter:
                let age=max(0,t-0.032)
                if t>0.032 {
                    value=0.33*(noise-low)*exp(-age*45)+0.13*ring(2140,19,0.038)
                    value+=0.19*ring(640,43,0.047)+0.15*low*exp(-age*14)
                }
            case .reload:
                value=latch(0.03)+latch(0.23)*0.48+latch(0.68)+latch(0.74)*0.54
                value+=0.12*low*exp(-abs(t-0.38)*12)
            case .ready: value=0.6*latch(0)+0.1*ring(1260,24,0.03)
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
        for cue in Cue.allCases {
            let pcm=samples(cue)
            let peak=pcm.map{abs($0)}.max()!
            precondition(peak>0.04 && peak<1 && pcm.allSatisfy{$0.isFinite})
        }
        print("Validated \(Cue.allCases.count) synthesized audio cues at 48 kHz")
    }
}

final class Soundscape {
    private let engine=AVAudioEngine()
    private var buffers=[Cue:AVAudioPCMBuffer]()
    private var players=[AVAudioPlayerNode]()
    private var next=0
    private var available=false
    var active:Bool {available && engine.isRunning}
    init(offline:Bool=false){
        let format=AVAudioFormat(standardFormatWithSampleRate:Synthesis.rate,channels:1)!
        for cue in Cue.allCases {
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
            case .hit,.warning,.damage,.armour:player.pan=pan
            case .left:player.pan = -0.22
            case .right:player.pan=0.22
            default:player.pan=0
            }
            player.scheduleBuffer(buffers[cue]!,at:nil,options:.interrupts)
            if !player.isPlaying {
                if #available(macOS 27.0,*) {
                    do {try player.playAudio()} catch {print("Audio playback failed: \(error)")}
                } else {player.play()}
            }
        }
    }
}
