import Foundation
import simd

/// One active drone. Even a maximum-range miss expires before the next charge.
struct Incoming {
    static let offset=V(0,0.16,0)
    let origin:V, direction:V, launched:Double, speed:Double
    let range:Double, limit:Double, stop:Contact?
    init(_ source:V,_ eye:V,_ time:Double) {
        origin=source
        launched=time
        let delta=eye-Self.offset-source
        range=length(delta)
        direction=range>1e-8 ? delta/range:V(0,-1,0)
        speed=min(48,max(5,range/0.24))
        // Town geometry is static. Include the short run-out beyond the aim point.
        let end=range+min(11,speed*0.36)
        stop=world.contact(source,source+direction*end)
        limit=stop.map{distance(source,$0.point)} ?? end
    }
    func travel(_ time:Double)->Double {min(limit,max(0,time-launched)*speed)}
    func point(_ metres:Double)->V {origin+direction*metres}
}

extension Run {
    mutating func advanceIncoming(_ previousEye:V,_ cues:inout [Cue]) {
        guard let bolt=incoming else {return}
        let a=bolt.travel(elapsed-Self.step), b=bolt.travel(elapsed)
        let fraction=min(1,(b-a)/(bolt.speed*Self.step))
        let from=previousEye-Incoming.offset
        let motion=(eye-previousEye)*fraction
        // Sweep in the moving shield's frame. Stop both trajectories at the
        // same sub-tick instant when a wall truncates this segment.
        let relative=bolt.point(a)-from
        let step=bolt.direction*(b-a)-motion
        let t=max(0,min(1,-dot(relative,step)/max(1e-12,length_squared(step))))
        if length_squared(relative+step*t)<=0.42*0.42 &&
            world.unobstructed(bolt.point(a),from+motion*t) {
            incoming=nil
            shield=max(0,shield-20)
            hurt=0.45
            cues.append(.damage)
            if shield==0 {result = .depleted; cues.append(.failure)}
        } else if b>=bolt.limit {
            incoming=nil
            if let hit=bolt.stop {
                splash=hit.point+hit.normal*0.035
                splashTime=0.13
                let d=distance(eye,hit.point)
                if d<45 {cues.append(.scatter(hit.material,Float(1/(1+0.062*d))))}
            }
        }
    }
}

func chargedRun()->Run {
    var run=Run()
    let delta=run.target-run.eye
    run.yaw=atan2(-delta.x,-delta.z)
    run.pitch=asin(normalize(delta).y)
    run.lock=2.449
    return run
}

func checkIncoming() {
    var launch=chargedRun()
    let events=launch.advance(Run.step,Controls())
    precondition(events == [.launch] && launch.shield==100 && launch.lock==0)
    let bolt=launch.incoming!
    print("High Street launch",bolt.range,bolt.limit,bolt.range/bolt.speed)
    for hz in [30,60,120,144] {
        for moving in [false,true] {
            var run=launch, damage=0
            let input=Controls(move:moving ? P(1,0):.zero)
            for _ in 0..<hz*2 {
                let cues=run.advance(1/Double(hz),input)
                damage+=cues.filter{$0 == .damage}.count
                if cues.contains(.damage) {
                    precondition(run.elapsed>=bolt.launched+(bolt.range-0.45)/bolt.speed)
                }
                _=run.view(input)
            }
            precondition(run.incoming==nil && damage==(moving ? 0:1) && run.shield==(moving ? 100:80))
        }
    }
    // A real glazed shopfront separates a synthetic launch and shield.
    var behind=Run()
    behind.position=Bazaar.at(8.05,-1.6)
    let source=world.survey.point(Bazaar.at(8.05,3.8),1.58)
    let shot=Incoming(source,behind.eye,0)
    precondition(shot.limit<shot.range && shot.stop?.material == .glass)
    behind.incoming=shot
    let contact=behind.advance(0.25,Controls())
    precondition(contact.contains{$0.strike == .glass} && behind.shield==100 && behind.incoming==nil)
    var close=Run()
    close.incoming=Incoming(close.eye-Incoming.offset,close.eye,0)
    precondition(close.advance(Run.step,Controls()).contains(.damage))
    var counter=launch
    precondition(counter.advance(Run.step,Controls(fire:true)).contains(.hit))
    precondition(counter.incoming != nil && counter.index==1)
    for _ in 0..<4 {_=counter.advance(0.25,Controls())}
    precondition(counter.shield==80)
    print("Validated launched pulses, side dodges at four frame rates, cover, point blank and return fire")
}
