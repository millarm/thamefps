import AVFoundation
import simd

/// Calculate propagation on the game thread. The mixer receives only
/// sample offsets and gains, never a scene or collision mesh.
struct PassageSound {
    let a:P, axis:P, normal:P, span:Double, half:Double
    init(_ a:P,_ b:P,_ half:Double) {
        self.a=a;axis=normalize(b-a);normal=P(-axis.y,axis.x)
        span=distance(a,b);self.half=half
    }
    static let all:[PassageSound] = {
        var list=[PassageSound(Swan.route[1],Swan.route[2],1.64),
                  PassageSound(Swan.route[5],Swan.route[6],1.75),
                  PassageSound(Greyhound.entry,Greyhound.exit,1.75),
                  PassageSound(Bank.point(Bank.archX,0),Bank.point(Bank.aisle(-Bank.depth),-Bank.depth),Bank.radius),
                  PassageSound(BellLane.point(1.22,0),BellLane.point(1.22,-BellLane.depth),1.06)]
        for plan in world.drivePlans.values {
            for r in plan.runs {list.append(PassageSound(r.a,r.b,r.half))}
        }
        return list
    }()
    static func at(_ p:P)->(PassageSound,Float)? {
        for room in all {
            let v=p-room.a,d=dot(v,room.axis),edge=min(d,room.span-d)
            if edge<=0 || abs(dot(v,room.normal))>=room.half {continue}
            let t=Float(min(1,edge/1.35))
            return (room,t*t*(3-2*t))
        }
        return nil
    }
    struct Taps {
        var delays=SIMD8<Int32>.zero
        var left=SIMD8<Float>.zero,right=SIMD8<Float>.zero
        var tail=0
        mutating func add(_ i:Int,_ metres:Double,_ amplitude:Float,_ pan:Float) {
            let delay=max(1,Int((metres*Synthesis.rate/343).rounded()))
            delays[i]=Int32(delay)
            left[i]=amplitude*(1-max(0,pan))
            right[i]=amplitude*(1+min(0,pan))
            tail=max(tail,delay)
        }
    }
    static func reflections(_ run:Run)->Taps {
        var taps=Taps()
        guard let (room,wet)=at(run.position) else {return taps}
        let eye=run.eye
        guard let ceiling=world.contact(eye,eye+V(0,4,0)) else {return taps}
        let up=distance(ceiling.point,eye)
        let side=dot(run.position-room.a,room.normal)
        let pan=Float(dot(room.normal,run.right))*0.76
        let l=room.half+side,r=room.half-side
        // Image sources for the ceiling and the two side walls. Later
        // arrivals use the round trip across the full width and height.
        let width=l+r, height=up+eye.y-run.walkingBase-run.floorOffset
        taps.add(0,2*up,wet*0.135,0)
        taps.add(1,2*l,wet*Float(0.26/(1+l*0.55)),-pan)
        taps.add(2,2*r,wet*Float(0.26/(1+r*0.55)),pan)
        taps.add(3,2*hypot(up,l),wet*0.081,-pan)
        taps.add(4,2*hypot(up,r),wet*0.081,pan)
        taps.add(5,2*width,wet*0.056,0)
        taps.add(6,2*hypot(width,height),wet*0.043,pan*0.55)
        taps.add(7,4*hypot(width,height),wet*0.026,-pan*0.55)
        return taps
    }
}

struct RotorMix:Sendable {
    var gain=SIMD2<Float>.zero
    var pitch:Float=1, bright:Float=1
    var slot=0
    static func track(_ run:Run)->RotorMix {
        guard !run.exploring, run.result == .playing else {return RotorMix()}
        let eye=run.eye,target=run.target,d=distance(eye,target)
        guard d<48 else {return RotorMix()}
        let dir=(target-eye)/max(d,0.1), flat=P(dir.x,dir.z)
        let clear=world.unobstructed(eye,target)
        let pan=Float(dot(flat,run.right))*0.87
        let rear=max(0,-dot(flat,run.forward))
        let speed=(run.course.target(run.index,run.elapsed+0.01)-target)*100
        let approach=dot(run.velocity,flat)-dot(dir,speed)
        let pitch=Float(343/(343-max(-30,min(30,approach))))
        let gain=Float(min(1,(48-d)/12)/(1+d*d/131))*(clear ? 0.066:0.018)
        let level=gain*(run.damageWarning || run.incoming != nil ? 0.48:1)
        return RotorMix(gain:level*SIMD2<Float>(1-pan,1+pan).squareRoot(),pitch:pitch,
                        bright:clear ? Float(1-0.64*rear):0.06,slot:run.index&1)
    }
}

/// Each of the two rendered rotors has three double-ended blades at
/// 48 radians/s. Interpolate a periodic table of blade-pass harmonics.
/// The second rotor drifts slightly to avoid a stationary pure tone.
final class RotorVoice {
    private let wave:[SIMD2<Float>]
    private var a:Float=0,b:Float=467
    private var gain=SIMD2<Float>.zero
    private var speed:Float=1,bright:Float=1
    private var wash:Float=0
    private var random=RandomStream(state:71827)
    init() {
        wave=(0...2048).map { i in
            let p=Double(i)*Double.pi/1024
            let low=0.16*sin(p)+0.29*sin(3*p+0.2)+0.19*sin(4*p)
            let high=0.14*sin(7*p)+0.082*sin(11*p+0.7)+0.051*sin(19*p)
            return SIMD2<Float>(Float(low),Float(high))
        }
    }
    private func sample(_ p:Float)->SIMD2<Float> {
        let i=Int(p)
        return wave[i]+(wave[i+1]-wave[i])*(p-Float(i))
    }
    func write(_ l:UnsafeMutablePointer<Float>,_ r:UnsafeMutablePointer<Float>,_ n:Int,_ mix:RotorMix) {
        if gain == .zero && mix.gain == .zero {return}
        let step=Float(2048*6*48/(2*Double.pi*Synthesis.rate))
        for i in 0..<n {
            gain+=(mix.gain-gain)*0.0016
            speed+=(mix.pitch-speed)*0.001
            bright+=(mix.bright-bright)*0.0018
            let w=sample(a)+sample(b)
            wash+=0.12*(Float(random.next())*2-1-wash)
            let motor=0.49*(w.x+bright*w.y)+bright*wash*(0.18+0.12*w.x)
            l[i]+=gain.x*motor;r[i]+=gain.y*motor
            a+=step*speed;b+=step*speed*1.0063
            if a>=2048 {a-=2048}
            if b>=2048 {b-=2048}
        }
        if mix.gain == .zero && max(gain.x,gain.y)<0.000001 {gain = .zero;wash=0}
    }
}

extension Soundscape {
    static func checkAcoustics() throws {
        let rooms=PassageSound.all
        precondition(rooms.count==13 && PassageSound.at(spawn)==nil)
        for room in rooms {
            var walk=Run(exploring:true)
            walk.position=room.a+room.axis*(room.span/2)
            walk.floorOffset=world.streetRise(walk.position)-0.05
            let taps=PassageSound.reflections(walk)
            guard taps.tail>0 else {
                print("Missing ceiling return",walk.position)
                preconditionFailure("Covered passage")
            }
            precondition(taps.delays[1]==taps.delays[2] && taps.delays[0]>0)
        }
        let hotel=rooms[0],rear=rooms[1]
        var run=Run.challenge(courses.firstIndex{$0.arcade}!)
        let origin=run.position
        let delta=run.target-run.eye
        run.yaw=atan2(-delta.z,delta.x)
        let right=RotorMix.track(run)
        precondition(right.gain.y>2*right.gain.x)
        run.yaw+=Double.pi
        let left=RotorMix.track(run)
        precondition(abs(left.gain.x-right.gain.y)<0.00001)
        run.velocity=normalize(P(delta.x,delta.z))*6
        let toward=RotorMix.track(run)
        run.velocity *= -1
        precondition(toward.pitch>right.pitch && RotorMix.track(run).pitch<right.pitch)
        run.velocity = .zero
        run.lock=1.6
        precondition(RotorMix.track(run).gain.x<left.gain.x*0.5)
        run.lock=0
        run.exploring=true
        precondition(RotorMix.track(run).gain == .zero)
        run.exploring=false
        // Walk parallel to the street, looking at the drone through
        // the adjacent hotel wing. Find a solid sightline close to it.
        run.index=1
        var hidden:P?
        for i in 1...24 {
            let p=hotel.a-hotel.axis*1.6+hotel.normal*(Double(i)*0.28)
            run.position=p
            if world.clear(p) && RotorMix.track(run).bright<0.1 {hidden=p;break}
        }
        precondition(hidden != nil)
        print("Verified",rooms.count,"passage centres, motor direction, occlusion, Doppler, warning ducking and Explore")
        guard CommandLine.arguments.contains("--render") || CommandLine.arguments.contains("--acoustics") else {return}
        let sound=Soundscape(offline:true)
        precondition(sound.active)
        var settings=sound.ambience.format.settings
        settings[AVLinearPCMIsNonInterleaved]=false
        let file=try AVAudioFile(forWriting:URL(fileURLWithPath:"build/acoustics.wav"),settings:settings)
        var peak:Float=0
        for segment in 0..<14 {
            let room=segment==3 ? rear:hotel
            run.position=room.a+room.axis*(room.span/2)+room.normal*0.65
            run.floorOffset=world.streetRise(run.position)-0.05
            run.yaw=atan2(-room.axis.x,-room.axis.y)+(segment==2 ? Double.pi:0)
            if segment>=8 {
                run.index=segment==10 ? 1:0
                run.position=segment==10 ? hidden!:origin
                let t=run.target-run.eye
                run.yaw=atan2(-t.z,t.x)+(segment==9 ? Double.pi:0)
                run.lock=segment==11 ? 1.65:0
                run.exploring=segment==12
                sound.ambience.listen(segment==13 ? nil:run)
            } else {
                let dry=segment==0 || segment==4 || segment==6
                let cue:Cue=segment<4 ? .pulse:segment<6 ? .step(.stone,0,1):.warning
                if !dry {
                    let taps=PassageSound.reflections(run)
                    print("Passage returns",segment,taps.delays)
                }
                sound.play([cue],pan:0,listener:dry ? nil:run)
            }
            for _ in 0..<60 {
                let buffer=try sound.render()
                for ch in 0..<2 {
                    let ptr=buffer.floatChannelData![ch]
                    for j in 0..<800 {precondition(ptr[j].isFinite);peak=max(peak,abs(ptr[j]))}
                }
                try file.write(from:buffer)
            }
        }
        precondition(peak<1 && file.length==672000)
        print("Passage audio peak",peak)
        let pilot=ControllerReplay()
        var game=Run.challenge(run.courseID)
        let action=try AVAudioFile(forWriting:URL(fileURLWithPath:"build/swan-combat.wav"),settings:settings)
        var frames=0
        while game.result == .playing && frames<1800 {
            let input=pilot.input(game)
            let d=game.target-game.eye
            let pan=Float(dot(P(d.x,d.z),game.right)/max(1,length(d)))
            let events=game.advance(1.0/60,input)
            sound.ambience.listen(game)
            sound.play(events,pan:pan,shieldPan:game.shieldPan,listener:game)
            try action.write(from:sound.render())
            frames+=1
        }
        precondition(game.result == .clear && game.shots==19)
        for _ in 0..<90 {try action.write(from:sound.render())}
        print("Swan combat stereo",frames,"frames",game.shots,"shots")
    }
}
