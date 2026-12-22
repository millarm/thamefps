import AVFoundation
import Foundation
import os
import simd

/// Local metres in the same east/south basis as the camera. Densely
/// digitised bends must not sound louder than long straight reaches.
struct AcousticMap {
    struct Source {
        let p:P, weight:Double, kind:Int
    }
    private var cells=[PKey:[Source]]()
    private static let size=48.0
    private mutating func add(_ p:P,_ weight:Double,_ kind:Int) {
        cells[PKey(floor(p/Self.size)),default:[]].append(Source(p:p,weight:weight,kind:kind))
    }
    private mutating func line(_ a:P,_ b:P,_ kind:Int) {
        let d=distance(a,b)
        guard d>0.001 else {return}
        let n=Int(ceil(d/3))
        for i in 0..<n {add(a+(b-a)*((Double(i)+0.5)/Double(n)),d/Double(n),kind)}
    }
    init(_ world:World) {
        for road in world.town.roads where road.width>=6.8 && !road.name.isEmpty {
            for (a,b) in zip(road.points,road.points.dropFirst()) {line(a,b,0)}
        }
        // Use the rendered reaches, including the surveyed bends at
        // Watkins Bridge and the replacement channel under Phoenix Trail.
        for (a,b) in world.water.audioSegments {line(a,b,1)}
        for (p,r) in world.audibleCrowns {
            add(p,min(1.6,r/3),2)
            // A fixed subset of tree positions carries the calls.
            if (Int(floor(p.x*3))+Int(floor(p.y*7)))%4==0 {add(p,1,3)}
        }
    }

    func levels(_ p:P,_ right:P)->AmbienceMix {
        let cell=PKey(floor(p/Self.size))
        var power=SIMD4<Double>.zero, side=power
        let radius=SIMD4<Double>(48,24,28,40)
        let spread=SIMD4<Double>(13,5,10,14)
        for i in -1...1 {for j in -1...1 {
            guard let points=cells[cell&+PKey(i,j)] else {continue}
            for source in points {
                let k=source.kind, v=source.p-p, d=length(v)
                guard d<radius[k] else {continue}
                let f=1-d/radius[k], t=d/spread[k]
                let amount=source.weight*f*f/(1+t*t)
                power[k]+=amount
                side[k]+=amount*dot(v,right)/max(d,2.4)
            }
        }}
        let gain=power/(power+SIMD4<Double>(11,3.8,2.8,0.42))
        let pan=side/(power+0.001)*SIMD4<Double>(0.62,0.89,0.6,0.95)
        return AmbienceMix(left:SIMD4<Float>(gain*(1-pan).squareRoot()),right:SIMD4<Float>(gain*(1+pan).squareRoot()),air:1)
    }
}

struct AmbienceMix:Sendable {
    // Road, running water, leaves, calls
    var left=SIMD4<Float>.zero, right=SIMD4<Float>.zero, air:Float=0
    var rotor=RotorMix()
    static let quiet=AmbienceMix()
}

/// The game thread publishes layer gains and rotor parameters together.
/// A missed nonblocking read holds the previous mix for one audio block.
final class Ambience {
    private let map=AcousticMap(world)
    private let mailbox=OSAllocatedUnfairLock(initialState:AmbienceMix.quiet)
    let node:AVAudioSourceNode
    let format=AVAudioFormat(standardFormatWithSampleRate:Synthesis.rate,channels:2)!
    init() {
        let voice=OutdoorVoice(), box=mailbox
        node=AVAudioSourceNode(format:format) { _,_,count,list in
            if let mix=box.withLockIfAvailable({$0}) {voice.target=mix}
            let buffers=UnsafeMutableAudioBufferListPointer(list)
            guard buffers.count==2,let l=buffers[0].mData,let r=buffers[1].mData else {return kAudio_ParamError}
            voice.write(l.assumingMemoryBound(to:Float.self),r.assumingMemoryBound(to:Float.self),Int(count))
            return noErr
        }
    }
    func listen(_ run:Run?) {
        var mix=AmbienceMix.quiet
        if let run,run.result == .playing {
            mix=map.levels(run.position,run.right)
            if !run.exploring {
                mix.air=run.damageWarning || run.incoming != nil ? 0.39:0.72
                mix.rotor=RotorMix.track(run)
            }
            if let (_,depth)=PassageSound.at(run.position) {mix.air*=1-0.60*depth}
        }
        mailbox.withLock{ [mix] in $0=mix}
    }
}

// One owner, the AVAudioSourceNode render callback. All phrase tables are
// constructed before the engine starts. No scene queries or file access here.
private final class OutdoorVoice: @unchecked Sendable {
    var target=AmbienceMix.quiet
    private var current=AmbienceMix.quiet
    private let motors=[RotorVoice(),RotorVoice()]
    private var rng=RandomStream(state:41921)
    private var low=SIMD4<Float>.zero, high=SIMD4<Float>.zero, rumble=SIMD4<Float>.zero
    private var spray=SIMD2<Float>.zero, bank=SIMD2<Float>.zero
    private var sheen:Float=0, foliage:Float=0
    private var resonance:Float=0.017
    private var flow:Float=0, froth:Float=0, ripple:Float=0, eddy:Float=0
    private var rustle:Float=0, breeze:Float=0, wash:Float=0
    private var wind:Float=0, drift:Float=0, puff:Float=0
    private var frame=0, chirp=0, cursor = -86640
    private let songs:[[Float]]
    init() {
        var random=RandomStream(state:3971)
        var calls=[[Float]]()
        for take in 0..<8 {
            var phrase=[Float]()
            let base=1470+random.next()*1200
            for note in 0..<(3+take%5) {
                let n=Int(3600+random.next()*5100)
                let pitch=base*(0.82+0.42*random.next())
                let change=note%3==0 ? 1.38:0.69
                var phase=0.0
                for i in 0..<n {
                    let t=Double(i)/Double(n)
                    let hz=pitch*(1+(change-1)*t+0.045*sin(t*16))
                    phase+=hz*2*Double.pi/Synthesis.rate
                    let a=sin(t*Double.pi)
                    phrase.append(Float((sin(phase)+0.18*sin(2*phase))*a*a))
                }
                phrase+=Array(repeating:0,count:Int(1400+random.next()*4700))
            }
            calls.append(phrase)
        }
        songs=calls
    }

    func write(_ left:UnsafeMutablePointer<Float>,_ right:UnsafeMutablePointer<Float>,_ n:Int) {
        if current.air==0 && target.air==0 {
            left.update(repeating:0,count:n);right.update(repeating:0,count:n)
            return
        }
        for i in 0..<n {
            if frame & 63 == 0 {
                // Approx. 65 ms for spatial changes, 24 ms for pause and ducking.
                current.left+=(target.left-current.left)*0.0203
                current.right+=(target.right-current.right)*0.0203
                current.air+=(target.air-current.air)*0.054
                if target.air==0 && current.air<0.0001 {current = .quiet}
                let t=Double(frame)/Synthesis.rate
                wind=Float(0.82+0.22*sin(t*0.67)+0.16*sin(t*1.72+1.9))
                drift=Float(0.56+0.33*sin(t*0.48-0.8)+0.18*sin(t*1.19))
                puff=Float(0.7+0.19*sin(t*2.83)+0.14*sin(t*5.13))
            }
            // Independent air at each ear. The common low band also feeds
            // the distant tyre wash. Remove subsonic energy by subtraction.
            let noise=SIMD4<Float>(Float(rng.next()),Float(rng.next()),Float(rng.next()),Float(rng.next()))*2-1
            high+=(noise-high)*SIMD4<Float>(0.081,0.081,0.148,0.64)
            low+=(high-low)*SIMD4<Float>(0.019,0.019,0.033,0.19)
            rumble+=(low-rumble)*0.006
            let air=(low-rumble)*wind*0.093
            wash+=0.018*(low.z-wash)
            let traffic=((wash-rumble.z)*0.66+(high.z-low.z)*0.052)*drift
            breeze+=0.105*(high.w-breeze)
            rustle+=0.003*(abs(high.x)-rustle)
            foliage+=0.41*(high.w-breeze-foliage)
            let leaves=foliage*wind*(0.041+rustle*0.43)
            // Water has a continuous turbulent bed and short, irregular
            // resonances driven by random impulses at the water surface.
            let white=Float(rng.next())*2-1
            froth+=0.46*(white-froth)
            flow+=0.057*(froth-flow)
            if white>0.9991 {eddy+=0.016; resonance=0.01+0.013*abs(high.z)}
            eddy=eddy*0.995-ripple*resonance
            ripple+=eddy
            sheen+=0.48*(froth-flow-sheen)
            let brook=sheen*0.111*puff+flow*0.136+ripple*0.34
            // Diffuse reflections from the two banks have independent
            // fine detail but share the direct sound's distance envelope.
            spray+=(SIMD2<Float>(noise.x,noise.y)-spray)*0.31
            bank+=(spray-bank)*0.056
            let diffuse=(spray-bank)*(0.013*(current.left.y+current.right.y))
            let bird:Float=cursor<0 ? 0:songs[chirp][cursor]*0.068
            cursor+=1
            if cursor==songs[chirp].count {
                chirp=(chirp+1+Int(rng.next()*6))%songs.count
                cursor = -Int((3.1+8.6*rng.next())*Synthesis.rate)
            }
            let layers=SIMD4<Float>(traffic,brook,leaves,bird)
            left[i]=(air.x+diffuse.x+simd_dot(current.left,layers))*current.air
            right[i]=(air.y+diffuse.y+simd_dot(current.right,layers))*current.air
            frame &+= 1
        }
        // Separate releases prevent a kill on one side from sweeping
        // across the listener when the next target appears on the other.
        for slot in 0...1 {
            motors[slot].write(left,right,n,target.rotor.slot==slot ? target.rotor:RotorMix())
        }
    }
}

func checkAmbience() {
    let map=AcousticMap(world)
    let street=map.levels(spawn,P(1,0))
    let bank=map.levels(Watkins.point(0.35,0),-Watkins.u)
    let reverse=map.levels(Watkins.point(0.35,0),Watkins.u)
    let decking=map.levels(Watkins.point(Watkins.span/2,0),Watkins.u)
    let trail=map.levels(Rail.point(Rail.centre(0),0),Rail.u)
    let park=map.levels(Elms.footway[1],P(1,0))
    for mix in [street,park,bank,reverse,decking,trail] {print("Ambient gains",mix.left,mix.right)}
    precondition(street.left.x>0.3 && street.left.y==0 && bank.left.x==0)
    precondition(bank.left.y>bank.right.y && bank.left==reverse.right && reverse.left==bank.right)
    precondition(decking.left.y+decking.right.y>bank.left.y+bank.right.y)
    precondition(trail.left.y>0.3 && park.left.z+park.right.z>0.16 && world.clear(Elms.footway[1]))
    for stop in viewpoints {
        let mix=map.levels(stop.p,P(1,0))
        for i in 0..<4 {precondition((0...1.42).contains(mix.left[i]) && (0...1.42).contains(mix.right[i]))}
    }
}
