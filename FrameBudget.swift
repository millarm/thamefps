import Foundation

/// Lowers the 3D resolution while GPU time approaches the display interval,
/// then restores it. The HUD is a separate layer and keeps its own pixels.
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
    /// Record a finished frame. `drawn` is the scale that produced its cost.
    mutating func complete(_ gpu:Double,_ period:Double,drawn:Double) {
        guard gpu>0 && gpu<0.2 else {return}
        let limit=Self.interval(period)
        hold=max(0,hold-1)
        // Ignore frames submitted before the latest change.
        guard abs(drawn-Self.steps[level])<0.001 else {return}
        if gpu>limit*0.87 {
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
        calm=gpu*ratio*ratio<limit*0.8 ? calm+1:0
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
        }
        print("Validated adaptive resolution at 52.7, 60, 120 and 144 Hz")
    }
}
