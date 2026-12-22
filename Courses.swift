import Foundation
import simd

/// Local east/south metres. Each entry anchors a drone on a street, playing field or park route.
/// Drones weave across the incoming segment, never along world axes.
struct Course {
    let name:String, briefing:String
    let start:P, anchors:[P], armour:[Int], rate:Double, sway:Double
    var pitch:Field?=nil
    var garden=false
    var arcade=false
    var market=false
    static func cornmarket()->Course {
        // Leave the pub through the gap between the planters. Follow
        // Cornmarket's bend, then fly back on the near side of the road.
        let line=[P(6.14,15.0),P(-7,12.9),P(-20,10.43),P(-34,7.53),P(-47,4.76),
                  P(-33,5.08),P(-19,7.95),P(-5,10.77),P(6.1,13.2),P(6.1,7.94)]
        return Course(name:"Cornmarket",briefing:"Leave the terrace. Sweep right past the bakery, then turn back to the pub.",
                      start:Birdcage.at(6.12,1.77),anchors:line.map{Birdcage.at($0.x,$0.y)},
                      armour:[2,1,2,2,3,2,2,1,2,3],rate:1.9,sway:1.11,market:true)
    }
    private func marketFlight(_ i:Int,_ travel:P,_ phase:Double)->V {
        let lateral=P(-travel.y,travel.x)
        // Low crossing targets at the ends. A climbing bank signals the
        // turnaround and gives a different sightline on the return leg.
        let turn=i==4 || i==5
        let span=i==9 ? 0.61:sway
        let sweep=span*sin(phase)*(i%2==0 ? 1.0:-1.0)
        let centre=anchors[i]+lateral*sweep+travel*(0.39*cos(phase))
        let lift=turn ? 3.93+1.41*cos(phase):2.43+0.76*sin(2*phase)
        return world.survey.point(centre,lift)
    }
    static func swanWalk()->Course {
        let path=Swan.route
        return Course(name:"Swan Walk",briefing:"Push through both archways. Track low drones under cover and high ones over the lane.",
                      start:path[0],anchors:[path[1],path[2],(path[2]+path[3])/2,path[3],
                          path[4]+(path[5]-path[4])*0.65,path[5],path[6],path[7],P(186.64,61.63)],
                      armour:[1,2,2,2,3,2,2,2,3],rate:1.75,sway:0.68,arcade:true)
    }
    // A lower, narrower oval under the two lintels. Outside the
    // passages alternate sides and rise above the shop signs.
    private func passageFlight(_ i:Int,_ travel:P,_ phase:Double)->V {
        let covered=i==0 || i==1 || i==5 || i==6
        // The fourth station is the pinch point between two projecting
        // shops. Keep the rotor guards above the canopies there.
        let span:Double
        switch i {
        case 3: span=0.12
        case 4,5: span=0.21
        default: span=covered ? 0.28:sway
        }
        let side=sin(phase)*(i%2==0 ? 1.0:-1.0)
        let p=anchors[i]+P(-travel.y,travel.x)*(span*side)+travel*(0.14*cos(phase))
        let height:Double
        if covered {height=(i<2 ? 1.91:1.63)+0.19*cos(phase)}
        else if i==3 {height=4.92+0.38*cos(phase)}
        else if i==8 {height=3.92+1.12*cos(phase)}
        else {height=2.24+0.58*cos(phase)}
        return world.survey.point(p,height)
    }
    /// Distances along the same park paths used in Explore. Only
    /// the two targets on the return across open grass sit off the paths.
    static func crescentCircuit(_ town:Town)->Course {
        let routes=Dictionary(uniqueKeysWithValues:town.roads.compactMap { road in
            road.parkWalk.map{($0,road.points)}
        })
        func at(_ name:String,_ metres:Double)->P {
            let path=routes[name]!
            var remaining=metres
            for (a,b) in zip(path,path.dropFirst()) {
                let d=distance(a,b)
                if remaining<=d {return a+(b-a)*(remaining/d)}
                remaining-=d
            }
            preconditionFailure("Station outside park path: \(name) \(metres)")
        }
        let west=routes["west"]!, east=routes["east"]!
        return Course(name:"Crescent Circuit",briefing:"Follow the path to the pavilion. Turn right and sweep back across the lawn.",
                      start:west.first!,anchors:[at("west",21),at("west",42),at("west",63),west.last!,
                          at("lawn",21),at("terrace",12),at("north",19),P(183,285),P(195,307),
                          at("east",59),at("east",39),at("east",19),east.first!],
                      armour:[1,2,2,2,2,3,2,2,3,2,2,2,3],rate:1.55,sway:2.68,garden:true)
    }

    var simpleFlight:Bool {armour.allSatisfy{$0==1}}
    var distanceMetres:Int {
        Int(zip([start]+anchors,anchors).reduce(0.0){$0+distance($1.0,$1.1)}.rounded())
    }
    var minimumShots:Int {armour.reduce(0,+)}
    func target(_ i:Int,_ seconds:Double)->V {
        let j=min(i,anchors.count-1)
        let phase=seconds*rate+Double(j)*1.13
        let travel=normalize(anchors[j]-(j==0 ? start:anchors[j-1]))
        if market {return marketFlight(j,travel,phase)}
        if arcade {return passageFlight(j,travel,phase)}
        if garden {
            // Fly a vertical figure eight. Keep the low points near the
            // lane centre until the course opens onto the park.
            let open=(3...10).contains(j)
            let side=sin(phase)*(j%2==0 ? 1.0:-1.0)
            let rise=sin(phase*2)
            let depth=cos(phase)*(open ? 1.1:0.46)
            let lateral=P(-travel.y,travel.x)
            let p=anchors[j]+lateral*(side*(open ? sway:1.34))+travel*depth
            return world.survey.point(p,open ? 3.48+1.54*rise:2.52+0.78*rise)
        }
        if pitch != nil {
            // Alternating bank directions. The drone rises through the centre,
            // then returns low on the other side of a tilted oval.
            let lateral=P(-travel.y,travel.x)
            let side=sin(phase)*(j%2==0 ? 1.0:-1.0)
            let climb=cos(phase)
            let p=anchors[j]+lateral*(sway*side)+travel*(0.95*climb)
            return world.survey.point(p,3.38+1.65*climb)
        }
        let weave=simpleFlight ? sin(phase):0.77*sin(phase)+0.23*sin(phase*2.35)
        let p=anchors[j]+P(-travel.y,travel.x)*(weave*sway)
        let lift=simpleFlight ? 0.38:0.72
        return world.survey.point(p,2.4+lift*sin(phase*1.57))
    }
}
let courses=[
    Course(name:"High Street",briefing:"Break sight to interrupt a charge. Sidestep orange pulses.",
           start:spawn,anchors:route,armour:[1,1,1,1,1,1],rate:1.65,sway:1.22),
    Course(name:"Chinnor Road",briefing:"Track the weaving drones above the terraces. Blue rings need extra hits.",
           start:P(713.8,622.58),anchors:[P(735.5,630.1),P(758.2,637.9),P(781.7,647.3),
                 P(803.3,656.9),P(827.0,667.95),P(851.5,679.6),P(873.6,691.26),P(899.1,704.5)],
           armour:[1,1,2,1,2,1,2,2],rate:2.23,sway:1.49),
    Course(name:"Museum Run",briefing:"Push past the museum. Hold the trigger to strip the blue rings.",
           start:P(-314.3,-239.8),anchors:[P(-293.08,-225.3),P(-271.4,-211.5),P(-248.2,-197.0),
                 P(-226.88,-183.68),P(-203.4,-169.4),P(-180.6,-155.6),P(-157.1,-142.3),P(-138.0,-126.5)],
           armour:[1,2,1,2,2,2,2,3],rate:1.89,sway:1.25),
    Course(name:"Lea Park",briefing:"Follow the bend on Cromwell Avenue. Recharge before the final pair.",
           start:P(863.31,-232.48),anchors:[P(862.2,-209.6),P(857.35,-183.83),P(848.34,-162.33),
                 P(835.69,-143.78),P(819.61,-127.44),P(797.49,-108.71),P(777.5,-100.0),
                 P(755.28,-93.72),P(732,-92.05),P(708.59,-93.75)],
           armour:[1,2,2,1,2,1,2,2,3,3],rate:2.08,sway:1.14),
    Course(name:"Business Park",briefing:"Turn west at the loading bays. Keep firing until every core breaks.",
           start:P(686.8,924.8),anchors:[P(692.2,902.2),P(698.93,876.96),P(704.5,851.8),
                 P(709.97,826.46),P(697.42,823.39),P(675.4,818.02),P(651.0,812.05),
                 P(627.7,806.38),P(604.0,800.55)],
           armour:[2,2,3,1,2,2,3,2,3],rate:2.28,sway:1.09),
    Course(name:"Touchline",briefing:"Track the rising drones. Double back through midfield for the last three.",
           start:Field.rugby.at(-43,-19),
           anchors:[P(-21,-20),P(1,-16),P(24,-20),P(42,-8),P(39,15),P(17,21),
                    P(-5,17),P(-27,21),P(-42,5),P(-21,0),P(1,-1),P(23,1)].map{Field.rugby.at($0.x,$0.y)},
           armour:[1,2,2,3,2,2,2,3,2,2,2,3],rate:1.48,sway:2.46,pitch:.rugby),
    Course.crescentCircuit(world.town),
    Course.swanWalk(),
    Course.cornmarket()
]

extension Run {
    var course:Course {courses[courseID]}
    // The test pilot advances from opening to opening, still aiming at
    // the moving target. Do not cut diagonally through the shop returns.
    var passageMove:P? {
        guard course.arcade || course.market else {return nil}
        let station=index==0 ? course.start:course.anchors[index-1]
        let delta=station-position, d=length(delta)
        if d<0.32 {return .zero}
        return P(dot(delta,right),dot(delta,forward))/d
    }
    var core:Int {course.armour[min(index,course.armour.count-1)]-damage}
    static func challenge(_ id:Int)->Run {
        var run=Run()
        run.courseID=id
        guard id != 0 else {return run}
        run.position=run.course.start
        run.floorOffset=world.streetRise(run.position)-0.05
        let delta=run.target-run.eye
        run.yaw=atan2(-delta.x,-delta.z)
        run.pitch=atan2(delta.y,hypot(delta.x,delta.z))
        return run
    }
}

func requestedCourse()->Int {
    guard let i=CommandLine.arguments.firstIndex(of:"--course") else {return 0}
    guard i+1<CommandLine.arguments.count, let n=Int(CommandLine.arguments[i+1]),
          courses.indices.contains(n-1) else {fatalError("Choose a course from 1 to \(courses.count)")}
    return n-1
}

struct CourseRecords {
    static let key="thame.courseBest.v1"
    private(set) var times=[String:Double]()
    mutating func record(_ run:Run)->Bool {
        guard run.result == .clear, run.time>0, run.time<(times[run.course.name] ?? .infinity) else {return false}
        times[run.course.name]=run.time
        return true
    }
    static func load()->CourseRecords {
        CourseRecords(times:UserDefaults.standard.dictionary(forKey:key) as? [String:Double] ?? [:])
    }
    func save() {UserDefaults.standard.set(times,forKey:Self.key)}
}

// A clear shot to the core can still leave a rotor embedded in a
// shopfront. Sample both edges of the banked rotor disc for all yaws.
private func checkRotorPaths(_ c:Course) {
    if c.market {
        // Keep the briefing consistent with the direction at the exit.
        let out=normalize(c.anchors[0]-c.start)
        let right=P(-out.y,out.x)
        precondition(dot(right,c.anchors[1]-c.anchors[0])>10)
        precondition(dot(c.anchors[4]-c.anchors[3],c.anchors[5]-c.anchors[4])<0)
    }
    if c.arcade {
        for k in 1...6 {
            precondition(streetName((Swan.route[k]+Swan.route[k+1])/2)=="SWAN WALK")
        }
    }
    for i in c.anchors.indices {
        for j in 0..<48 {
            let a=c.target(i,Double(j)*Double.pi/(24*c.rate))
            precondition(world.unobstructed(a-V(0,0.44,0),a+V(0,0.44,0)))
            for h in [-0.16,0.22] {
                let centre=a+V(0,h,0)
                for k in 0..<16 {
                    let theta=Double(k)*Double.pi/8
                    let edge=centre+V(cos(theta)*1.18,0,sin(theta)*1.18)
                    precondition(world.unobstructed(centre,edge),"Rotor at station \(i+1) near \(edge)")
                }
            }
        }
    }
    print(c.name,c.distanceMetres,"m,",c.anchors.count,"rotor paths clear")
}

func checkCourses() {
    var picker=CoursePicker(), records=CourseRecords()
    var paused=Run.challenge(4)
    paused.lock=1.81
    let cues=paused.advance(Run.step,Controls(fire:true))
    precondition(cues.contains(.armour) && !cues.contains(.hit) && paused.core==1)
    precondition(paused.index==0 && paused.damageWarning && paused.ammo==11 && !records.record(paused))
    for id in Array(5..<courses.count)+[0] {precondition(picker.browse(1,from:paused).courseID==id)}
    picker.cancel()
    let resumed=picker.start(paused,explore:false)
    precondition(resumed.core==1 && resumed.lock==paused.lock && resumed.time==paused.time)
    precondition(picker.browse(-1,from:resumed).courseID==3)
    let selected=picker.start(resumed,explore:false)
    precondition(selected.courseID==3 && selected.time==0 && selected.position==courses[3].start && picker.preview==nil)
    let quiet=picker.start(selected,explore:true)
    precondition(quiet.exploring && quiet.position==spawn)
    precondition(picker.browse(-1,from:quiet).courseID==courses.count-1 && picker.start(quiet,explore:false).courseID==courses.count-1)

    // Same target goes off screen sooner at higher magnification. Also
    // cover the reverse hemisphere and targets above and below the optic.
    var aim=Run.challenge(5)
    let facing=aim.yaw, level=aim.pitch
    precondition(HUD.turnHint(aim,16.0/9)==nil)
    for sign in [-1.0,1.0] {
        aim.yaw=facing+sign*0.78
        aim.zoom=0
        precondition(HUD.turnHint(aim,16.0/9)==nil)
        aim.zoom=1
        precondition(HUD.turnHint(aim,16.0/9)!.x*sign>0.9)
        aim.yaw=facing+sign*2.7
        precondition(HUD.turnHint(aim,16.0/9)!.x*sign>0.99)
        aim.yaw=facing;aim.pitch=level-sign*0.7
        precondition(HUD.turnHint(aim,16.0/9)!.y*sign>0.99)
        aim.pitch=level
    }

    for (id,c) in courses.enumerated() where id>0 {
        if c.arcade || c.market {checkRotorPaths(c)}
        precondition(c.armour.count==c.anchors.count)
        precondition(c.armour.allSatisfy{(1...3).contains($0)})
        for (i,p) in c.anchors.enumerated() {
            let from=i==0 ? c.start:c.anchors[i-1]
            for j in 0...100 {
                let t=Double(j)*0.01
                let q=from+(p-from)*t
                precondition(world.clear(q),"Blocked route on \(c.name) at \(q)")
                let a=c.target(i,t*16)
                let xy=P(a.x,a.z)
                if let pitch=c.pitch {
                    precondition(pitch.contains(q) && pitch.contains(xy))
                    precondition(a.y-world.survey.height(xy)>1.70)
                }
                precondition(world.clear(xy) && world.unobstructed(world.survey.point(from,1.67),a),
                             "Blocked flight on \(c.name) at \(xy)")
            }
        }
        for hz in [30,60,120,144] {
            var run=Run.challenge(id)
            let driver=ControllerReplay()
            var reloads=0, armour=0, hits=0, launches=0, dodges=0
            for _ in 0..<(hz*58) {
                let input=driver.input(run)
                let passing=run.incoming
                let events=run.advance(1/Double(hz),input)
                if events.contains(.launch) {launches+=1}
                if let bolt=passing,run.incoming==nil && !events.contains(.damage) && bolt.limit>bolt.range {dodges+=1}
                if events.contains(.reload) {reloads+=1}
                if events.contains(.armour) {armour+=1}
                if events.contains(.hit) {hits+=1}
                precondition(world.clear(run.position))
                if run.result != .playing {break}
            }
            if c.market {print("Cornmarket pilot",hz,run.result,run.index,run.shots,run.shield,run.position)}
            if c.garden {
                print("Crescent replay",hz,run.result,run.index,run.position,run.shots,run.shield,c.distanceMetres,"m",launches,"launches",dodges,"dodged")
            }
            if c.pitch != nil {
                print("Pitch run",hz,run.result,run.index,run.shots,run.shield,c.distanceMetres,"m",launches,"launches",dodges,"dodged")
                precondition(dodges>0)
            }
            precondition(run.result == .clear && hits==c.anchors.count && run.shots==c.minimumShots)
            precondition(length(run.target).isFinite)
            precondition(armour+hits==run.shots && reloads==(run.shots-1)/12)
            if hz==30 {
                precondition(records.record(run) && !records.record(run))
                let retry=picker.start(run,explore:false)
                precondition(retry.courseID==id && retry.time==0 && retry.ammo==12 && retry.position==c.start)
            }
            print(String(format:"%@ %d Hz, %d drones, %d hits, reloads %d, %.2f s",c.name,hz,hits,run.shots,reloads,run.time))
        }
    }
}

/// Only commit a different course on Start. Browsing away from a paused run
/// and cancelling must leave the entire simulation, including its timer, intact.
struct CoursePicker {
    private(set) var preview:Run?
    mutating func browse(_ step:Int,from current:Run) -> Run {
        let i=preview?.courseID ?? current.courseID
        let next=(i+step+courses.count)%courses.count
        preview=next==current.courseID && !current.exploring ? nil:Run.challenge(next)
        return preview ?? current
    }
    mutating func cancel() {preview=nil}
    mutating func start(_ current:Run,explore:Bool)->Run {
        defer {cancel()}
        if explore {return current.exploring ? current:Run(exploring:true)}
        if let preview {return preview}
        if current.exploring || current.result != .playing {return .challenge(current.courseID)}
        return current
    }
}
