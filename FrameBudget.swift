import Foundation

/// Lowers the 3D resolution while a frame's work approaches the display
/// interval, then restores it. The work runs from the start of drawing to the
/// end of the GPU's part, because all of it has to fit in one refresh. The HUD is a separate layer and keeps its own pixels.
struct FrameBudget {
    static let steps=[1.0,0.94,0.88,0.82,0.76]
    static let fixed:Double? = {
        guard let i=CommandLine.arguments.firstIndex(of:"--render-scale"), i+1<CommandLine.arguments.count,
              let s=Double(CommandLine.arguments[i+1]) else {return nil}
        return min(1,max(0.5,s))
    }()
    private(set) var level=0
    private var calm=0, hold=0
    var scale:Double {Self.fixed ?? Self.steps[level]}

    /// Displays faster than 80 Hz aim for every second refresh.
    static func interval(_ period:Double)->Double {
        guard period>0.004 && period<0.1 else {return 1.0/60}
        return period<0.0125 ? period*2:period
    }
    /// Record a finished frame. `drawn` is the scale that produced its cost and
    /// `other` the time before the GPU started, without any deliberate wait.
    mutating func complete(_ gpu:Double,_ period:Double,drawn:Double,other:Double=0) {
        guard gpu>0 && gpu<0.2 else {return}
        let limit=Self.interval(period), total=gpu+max(0,other)
        // Fewer pixels cannot help when the processor takes most of the time.
        // Late frames alone go no lower than 82%, which keeps signs readable.
        let late=total>limit*0.98 && gpu>limit*0.35 && level<3
        hold=max(0,hold-1)
        // Ignore frames submitted before the latest change.
        guard abs(drawn-Self.steps[level])<0.001 else {return}
        if gpu>limit*0.87 || late {
            calm=0
            if hold==0 && level<Self.steps.count-1 {
                level+=gpu>limit*0.97 && level<Self.steps.count-2 ? 2:1
                hold=2
            }
            return
        }
        guard level>0 else {return}
        // Assume all the cost follows pixel count when predicting a rise.
        let ratio=Self.steps[level-1]/Self.steps[level]
        let rise=gpu*ratio*ratio
        calm=rise<limit*0.8 && total-gpu+rise<limit*0.94 ? calm+1:max(0,calm-4)
        if calm>=40 {level-=1;calm=0;hold=2}
    }
    mutating func reset() {self=FrameBudget()}

    static func check() {
        for hz in [52.7,60,120,144.0] {
            let period=1/hz, limit=interval(period)
            // Cost model with a fixed part and a part that follows pixels.
            func cost(_ load:Double,_ s:Double)->Double {limit*load*(0.3+0.7*s*s)}
            var b=FrameBudget(), queue=[(Double,Double)](), changes=0
            func run(_ load:Double,_ frames:Int)->Int {
                var late=0
                for _ in 0..<frames {
                    let s=b.scale
                    queue.append((cost(load,s),s))
                    if queue.count>2 {
                        let (g,d)=queue.removeFirst(), before=b.level
                        b.complete(g,period,drawn:d)
                        if b.level != before {changes+=1}
                    }
                    if cost(load,s)>limit {late+=1}
                }
                return late
            }
            precondition(run(0.6,200)==0 && b.level==0)
            precondition(run(1.12,200)<=5 && b.level>0,"Slow response at \(hz) Hz")
            changes=0
            _=run(1.0,600)
            precondition(changes<=3,"Resolution oscillates at \(hz) Hz: \(changes)")
            _=run(0.5,400)
            precondition(b.level==0,"Resolution not restored at \(hz) Hz")
            // A frame can be late although the GPU alone would fit.
            let before=0.36*limit
            func combat(_ load:Double,_ frames:Int)->Int {
                var late=0
                for _ in 0..<frames {
                    let s=b.scale
                    b.complete(cost(load,s),period,drawn:s,other:before)
                    if before+cost(load,s)>limit {late+=1}
                }
                return late
            }
            precondition(combat(0.70,200)<=8 && b.level>0,"Late combat frames at \(hz) Hz")
            precondition(combat(0.40,400)==0 && b.level==0)
            // Leave the resolution alone when the processor is the cause.
            for _ in 0..<50 {b.complete(limit*0.2,period,drawn:b.scale,other:limit)}
            precondition(b.level==0)
        }
        print("Validated adaptive resolution at 52.7, 60, 120 and 144 Hz")
    }
}
