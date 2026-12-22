import Foundation
import simd

/// Local metres in the same east/south projection as town.json.
/// A zero pixel is blocked. Positive costs prefer mapped pedestrian routes.
enum WalkGrid {
    static let width=8000, height=5800, step=0.4
    static let origin=P(-1600,-1140)
    static func point(_ i:Int)->P {origin+P(Double(i%width),Double(i/width))*step}
    static func pixel(_ p:P)->Int {
        let q=((p-origin)/step).rounded(.toNearestOrAwayFromZero)
        return Int(q.y)*width+Int(q.x)
    }
    static func bake() throws {
        let streets=try JSONDecoder().decode(Streets.self,from:Data(contentsOf:
            Bundle.main.url(forResource:"streets",withExtension:"json")!))
        var bytes=Data(count:width*height)
        bytes.withUnsafeMutableBytes { raw in
            let cell=raw.bindMemory(to:UInt8.self)
            func paint(_ poly:[P],_ cost:UInt8) {
                let lo=PKey(simd_max((poly.reduce(poly[0],simd_min)-origin)/step,P.zero).rounded(.down))
                let hi=PKey(simd_min((poly.reduce(poly[0],simd_max)-origin)/step,P(Double(width-1),Double(height-1))).rounded(.up))
                guard lo.x<=hi.x && lo.y<=hi.y else {return}
                for y in lo.y...hi.y {for x in lo.x...hi.x {
                    let i=y*width+x
                    if inside(point(i),poly) {cell[i]=cost}
                }}
            }
            for t in streets.road {paint(t,13)}
            for t in streets.walk {paint(t,10)}
            for t in streets.paths.bed {paint(t,10)}
            for r in world.town.roads where r.width<3.5 {
                for (a,b) in zip(r.points,r.points.dropFirst()) where distance(a,b)>0.01 {
                    let n=normalize(b-a),u=P(n.y,-n.x)*max(0.65,r.width*0.5)
                    paint([a+u,a-u,b-u,b+u],10)
                }
            }
            // Keep water off the route except where a mapped crossing spans it.
            for (a,b) in world.water.audioSegments where distance(a,b)>0.001 {
                let d=normalize(b-a),u=P(d.y,-d.x)*1.95
                let l=a-d*0.45,r=b+d*0.45
                for y in Int((min(l.y,r.y)-origin.y-2)/step)...Int((max(l.y,r.y)-origin.y+2)/step) {
                    for x in Int((min(l.x,r.x)-origin.x-2)/step)...Int((max(l.x,r.x)-origin.x+2)/step) {
                        let i=y*width+x
                        guard x>=0,x<width,y>=0,y<height,cell[i]==0 else {continue}
                        let p=point(i)
                        if inside(p,[l-u,l+u,r+u,r-u]) && Watkins.deck(p)==nil && !Rail.near(p) {cell[i]=255}
                    }
                }
            }
            DispatchQueue.concurrentPerform(iterations:height) { y in
                for i in y*width..<(y+1)*width {
                    let p=point(i)
                    if cell[i]==255 || !world.clear(p) {cell[i]=0;continue}
                    if cell[i]==0 {cell[i]=world.streetLayer(p).1==nil ? 23:11}
                }
            }
            // Discourage grazing corners, without closing narrow passages.
            for i in width+1..<(cell.count-width-1) where cell[i]>0 {
                if cell[i-1]==0 || cell[i+1]==0 || cell[i-width]==0 || cell[i+width]==0 {
                    cell[i]+=13
                }
            }
        }
        let packed=try (bytes as NSData).compressed(using:.lzfse)
        print("Walk grid",bytes.count,"pixels",packed.length,"bytes")
        try packed.write(to:URL(fileURLWithPath:"Walk.lzfse"),options:.atomic)
    }
}

/// The same horizontal position can be on the Phoenix Trail or on a bridge.
struct WalkPoint {
    let p:P
    let upper:Bool
    init(_ p:P,_ upper:Bool=false) {self.p=p;self.upper=upper}
    init(_ run:Run) {self.init(run.position,run.elevated != nil)}
    func reaches(_ end:WalkPoint)->Bool {
        var test=Run(exploring:true)
        test.position=p
        if upper {test.elevated=RoadBridge.nearby(p)}
        let count=max(1,Int(ceil(distance(p,end.p)/0.08)))
        for j in 1...count {
            let q=j==count ? end.p:p+(end.p-p)*(Double(j)/Double(count))
            guard test.takeStep(q) else {return false}
            test.position=q
        }
        return (test.elevated != nil)==end.upper
    }
}

struct FootRoute {
    let stops:[WalkPoint]
    let remaining:[Double]
    init(_ stops:[WalkPoint]) {
        self.stops=stops
        var d=[Double](repeating:0,count:stops.count)
        for j in (1..<stops.count).reversed() {
            d[j-1]=d[j]+distance(stops[j].p,stops[j-1].p)
        }
        remaining=d
    }
}

extension WalkGrid {
    static let map:[UInt8] = {
        guard let url=Bundle.main.url(forResource:"Walk",withExtension:"lzfse"),
              let file=try? NSData(contentsOf:url,options:.mappedIfSafe),
              let data=try? file.decompressed(using:.lzfse),data.length==width*height else {return []}
        return [UInt8](data as Data)
    }()
    private static let layer=width*height
    private static func stop(_ key:Int)->WalkPoint {WalkPoint(point(key%layer),key>=layer)}
    private struct Item {
        let key:Int, cost:Int, score:Int
    }
    private struct Heap {
        var a=[Item]()
        mutating func add(_ item:Item) {
            var j=a.count
            a.append(item)
            while j>0 {
                let k=(j-1)/2
                if a[k].score<=item.score {break}
                a[j]=a[k];j=k
            }
            a[j]=item
        }
        mutating func pop()->Item? {
            guard let first=a.first else {return nil}
            let tail=a.removeLast()
            if !a.isEmpty {
                var j=0
                while j*2+1<a.count {
                    var k=j*2+1
                    if k+1<a.count && a[k+1].score<a[k].score {k+=1}
                    if a[k].score>=tail.score {break}
                    a[j]=a[k];j=k
                }
                a[j]=tail
            }
            return first
        }
    }

    /// The raster accelerates search only. The final legs must also pass the
    /// live movement code. Replan around a rejected link instead of publishing it.
    static func route(from start:WalkPoint,to end:WalkPoint,cancelled:()->Bool={false})->FootRoute? {
        guard !map.isEmpty,world.clear(start.p),world.clear(end.p) else {return nil}
        var avoid=Set<Int>()
        for spacing in [2,1] {
            for _ in 0..<4 {
                if cancelled() {return nil}
                guard let nodes=search(start,end,spacing,avoid,cancelled) else {break}
                var path=[start], i=0
                let full=[start]+nodes.map(stop)+[end]
                while i<full.count-1 {
                    if cancelled() {return nil}
                    var j=min(full.count-1,i+48)
                    while j>i+1 {
                        if smooth(full[i],full[j]) && full[i].reaches(full[j]) {break}
                        j-=1
                    }
                    if j==i+1 && !full[i].reaches(full[j]) {
                        if nodes.isEmpty {return nil}
                        for k in j..<full.count where !full[k-1].reaches(full[k]) {
                            avoid.insert(nodes[min(k-1,nodes.count-1)])
                        }
                        if CommandLine.arguments.contains("--walk-debug") {print("Rejected",spacing,avoid.count,full[i].p,full[j].p)}
                        break
                    }
                    path.append(full[j]);i=j
                }
                if i==full.count-1 {return FootRoute(path)}
            }
        }
        return nil
    }
    private static func smooth(_ a:WalkPoint,_ b:WalkPoint)->Bool {
        let count=max(1,Int(ceil(distance(a.p,b.p)/0.2)))
        var rough=0
        for j in 1..<count {
            let cost=map[pixel(a.p+(b.p-a.p)*(Double(j)/Double(count)))]
            if cost==0 {return false}
            if cost>20 {rough+=1}
        }
        // Keep the walk near paved surfaces and leave room on tight turns.
        return rough<=max(2,count/7) || count<=18
    }
    private static func search(_ start:WalkPoint,_ end:WalkPoint,_ spacing:Int,
                               _ avoid:Set<Int>,_ cancelled:()->Bool)->[Int]? {
        let target=pixel(end.p)
        func estimate(_ i:Int)->Int {
            let x=abs(i%width-target%width),y=abs(i/width-target/width)
            return 18*max(x,y)+7*min(x,y)
        }
        var frontier=Heap(), best=[Int:(cost:Int,previous:Int)]()
        let centre=pixel(start.p)
        for dy in -4...4 {for dx in -4...4 {
            let i=centre+dy*width+dx
            if (i%width)%spacing != 0 || (i/width)%spacing != 0 || map[i]==0 {continue}
            let p=point(i)
            for key in [i,i+layer] {
                if key>=layer && RoadBridge.nearby(p)==nil {continue}
                if avoid.contains(key) || !start.reaches(stop(key)) {continue}
                let cost=Int(distance(p,start.p)/step*13)
                best[key]=(cost,-1)
                frontier.add(Item(key:key,cost:cost,score:cost+estimate(i)))
            }
        }}
        let moves=[1,-1,width,-width,width+1,width-1,1-width,-1-width]
        var work=0
        while let visit=frontier.pop() {
            let key=visit.key,i=key%layer
            guard best[key]?.cost==visit.cost else {continue}
            // The pavement-biased heuristic is deliberately weighted. Seal
            // settled nodes so cheaper backtracks cannot flood the frontier.
            best[key]!.cost = -1
            work+=1
            if work%512==0 && (cancelled() || work>650000) {
                if CommandLine.arguments.contains("--walk-debug") {print("Limit",spacing,work,pixel(end.p))}
                return nil
            }
            if estimate(i)<66 && stop(key).reaches(end) {
                var list=[Int](), k=key
                while k != -1 {list.append(k);k=best[k]!.previous}
                return list.reversed()
            }
            let p=point(i),bridge=RoadBridge.nearby(p)
            for (j,m) in moves.enumerated() {
                let q=i+m*spacing
                if map[q]==0 || map[i+m]==0 {continue}
                var next=q
                if let bridge {
                    let b=bridge.local(point(q))
                    if bridge.over(b) {
                        let a=bridge.local(p)
                        if key>=layer || a.y<bridge.north || a.y>bridge.south {
                            if abs(b.x)>=bridge.half-0.42 {continue}
                            next+=layer
                        } else if abs(b.y-bridge.middle)>bridge.radius-0.44 {continue}
                    }
                }
                let cost=visit.cost+(Int(map[q])+Int(map[i+m]))*spacing*(j<4 ? 10:14)/20
                if cost>=(best[next]?.cost ?? Int.max) || avoid.contains(next) {continue}
                best[next]=(cost,key)
                frontier.add(Item(key:next,cost:cost,score:cost+estimate(q)))
            }
        }
        if CommandLine.arguments.contains("--walk-debug") {print("Exhausted",spacing,work)}
        return nil
    }
}

extension WalkGrid {
    static func audit(_ all:Bool) {
        asyncTest()
        var missed=0,total=0
        walkTest()
        func test(_ a:P,_ b:P,_ tag:String) {
            let time=Date()
            total+=1
            guard let route=route(from:WalkPoint(a),to:WalkPoint(b)) else {
                print("Unavailable",tag,a,b); missed+=1;return
            }
            print("Route",tag,Int(distance(a,b)),Int(route.remaining[0]),route.stops.count,Int(-time.timeIntervalSinceNow*1000),"ms")
            precondition(route.stops.first!.p==a && route.stops.last!.p==b)
            for (p,q) in zip(route.stops,route.stops.dropFirst()) {precondition(p.reaches(q))}
        }
        for (i,s) in viewpoints.enumerated() {
            test(spawn,s.p,"from spawn to "+s.name)
            if all {
                for (j,t) in viewpoints.enumerated() where i != j {
                    test(s.p,t.p,"\(i+1) to \(j+1)")
                }
            }
        }
        test(viewpoints[0].p,Field.football.centre,"pin")
        test(Swan.route.first!,Swan.route.last!,"Swan")
        for b in [RoadBridge.chinnor,RoadBridge.parkRoad] {
            test(b.at(0,b.north-2),b.at(0,b.south+2),"deck")
            test(b.at(-7,b.middle),b.at(7,b.middle),"trail")
        }
        print("Walking routes",total,"unavailable",missed)
        precondition(missed==0)
    }
}

/// Main-thread progress and steering for one walk. A plan is immutable once
/// published. The movement simulation never waits for a search or steers itself.
struct WalkProgress {
    let path:FootRoute
    var next=1
    var last:P
    init(_ path:FootRoute) {
        self.path=path
        last=path.stops[0].p
    }
    func distanceLeft(_ p:P)->Double {
        distance(p,path.stops[next].p)+path.remaining[next]
    }
    var points:[P] {path.stops[next...].map(\.p)}
    mutating func follow(_ current:WalkPoint)->Bool {
        let p=current.p
        if distance_squared(p,last)<0.036 {return true}
        last=p
        let route=path.stops
        // At a bend only switch to a leg that can really be walked.
        // Never advance because a parallel street happens to be nearby.
        while next+1<route.count && distance_squared(p,route[next].p)<5.76 {
            if !current.reaches(route[next+1]) {break}
            next+=1
        }
        let a=route[next-1].p, delta=route[next].p-a
        let t=max(0,min(1,dot(p-a,delta)/max(1e-8,dot(delta,delta))))
        return distance_squared(p,a+t*delta)<10.24 && current.reaches(route[next])
    }
    func guidance(_ run:Run)->(P,String) {
        let p=run.position,route=path.stops
        let d=route[next].p-p
        let direction=P(dot(run.right,d),dot(run.forward,d))/max(0.001,length(d))
        let left=distanceLeft(p)
        var hint="WALK"
        for j in next..<(route.count-1) {
            let span=left-path.remaining[j]
            if span>60 {break}
            let incoming=route[j].p-route[j-1].p, outgoing=route[j+1].p-route[j].p
            let angle=atan2(incoming.x*outgoing.y-incoming.y*outgoing.x,dot(incoming,outgoing))
            if abs(angle)>0.56 {
                hint=(angle>0 ? "RIGHT ":"LEFT ")+"\(max(1,Int(span.rounded()))) m"
                break
            }
        }
        return (direction,"\(Int(left.rounded())) m  ·  "+hint)
    }
}

final class WalkNavigator {
    private let queue:OperationQueue = {
        let q=OperationQueue()
        q.maxConcurrentOperationCount=1
        q.qualityOfService = .userInitiated
        return q
    }()
    private(set) var progress:WalkProgress?
    private(set) var goal:Waypoint?
    private var request:BlockOperation?
    private var failed:P?
    var pending:Bool {request != nil}

    func update(_ run:Run,_ redraw:@escaping ()->Void) {
        let target=run.exploring ? run.waypoint:nil
        if goal != target {
            request?.cancel()
            request=nil;progress=nil;failed=nil;goal=target
        }
        guard let target,request==nil else {return}
        let origin=WalkPoint(run)
        if progress?.follow(origin)==true {return}
        if let failed,distance_squared(failed,origin.p)<25 {return}
        progress=nil
        let job=BlockOperation()
        request=job
        job.addExecutionBlock { [weak self,weak job] in
            guard let job,!job.isCancelled else {return}
            let result=WalkGrid.route(from:origin,to:target.arrival,cancelled:{job.isCancelled})
            DispatchQueue.main.async { [weak self] in
                guard let self, self.request===job,!job.isCancelled else {return}
                self.request=nil
                self.progress=result.map(WalkProgress.init)
                self.failed=result==nil ? origin.p:nil
                redraw()
            }
        }
        queue.addOperation(job)
    }

    /// Synchronous entry for deterministic offscreen snapshots only.
    func showLeg(_ i:Int) {progress!.next=i}
    func preview(_ run:Run) {
        goal=run.waypoint
        progress=goal.flatMap {WalkGrid.route(from:WalkPoint(run),to:$0.arrival)}.map(WalkProgress.init)
        precondition(progress != nil)
    }
}

extension WalkGrid {
    /// Follow the displayed bearing with ordinary movement controls. This
    /// exercises acceleration, collision sliding and corner handoffs together.
    static func walkTest() {
        for i in viewpoints.indices {
            var run=Run(exploring:true)
            run.toggleWaypoint(i)
            var plans=0,frames=0
            var progress:WalkProgress?
            while run.waypoint != nil && frames<26000 && plans<15 {
                if progress?.follow(WalkPoint(run)) != true {
                    let result=route(from:WalkPoint(run),to:WalkPoint(viewpoints[i].p))
                    guard let result else {break}
                    progress=WalkProgress(result)
                    plans+=1
                }
                let (direction,_)=progress!.guidance(run)
                let speed=min(1,distance(run.position,progress!.path.stops[progress!.next].p)*1.75)
                _=run.advance(1.0/60,Controls(move:direction*speed))
                frames+=1
            }
            if run.waypoint != nil {print("Stuck",run.position)}
            precondition(run.waypoint==nil && distance(run.position,viewpoints[i].p)<3)
            print("Walked",viewpoints[i].name,frames,"frames",plans,"plans",distance(run.position,viewpoints[i].p),"metres left",run.waypoint==nil)
        }
    }
}

extension Waypoint {
    // At a two-level crossing the map pin denotes the lower trail in the
    // opening, and the deck on the approaches where there is no path below.
    var arrival:WalkPoint {
        if let bridge=RoadBridge.nearby(point) {
            let q=bridge.local(point)
            if bridge.over(q) && abs(q.y-bridge.middle)>bridge.radius-0.44 {
                return WalkPoint(point,true)
            }
        }
        return WalkPoint(point)
    }
}

extension WalkGrid {
    static func check() {
        // A pin directly below the player on the bridge cannot be collected
        // on the road deck. Descend to the trail before accepting arrival.
        let bridge=RoadBridge.chinnor
        var run=Run(exploring:true)
        run.position=bridge.origin
        run.elevated=bridge
        run.waypoint = .pin(bridge.origin)
        _=run.advance(Run.step,Controls())
        precondition(run.waypoint != nil)
        run.elevated=nil
        _=run.advance(Run.step,Controls())
        precondition(run.waypoint==nil)
        let a=WalkPoint(viewpoints[0].p),b=WalkPoint(Field.football.centre)
        guard let path=route(from:a,to:b) else {preconditionFailure("Missing town walking network")}
        precondition(path.remaining[0]>distance(a.p,b.p)+100 && path.stops.last!.p==b.p)
        let turn=FootRoute([WalkPoint(P(0,0)),WalkPoint(P(0,-12)),WalkPoint(P(10,-12))])
        run.position = .zero
        run.yaw=0
        let (direction,info)=WalkProgress(turn).guidance(run)
        precondition(direction==P(0,1) && info.contains("RIGHT 12 m"))
        print("Verified walking detour, bridge levels and turn guidance")
    }

    static func asyncTest() {
        var run=Run(exploring:true)
        let nav=WalkNavigator()
        func settle() {
            let end=Date(timeIntervalSinceNow:8)
            while nav.pending && Date()<end {
                _=RunLoop.current.run(mode:.default,before:Date(timeIntervalSinceNow:0.01))
            }
            precondition(!nav.pending)
        }
        run.toggleWaypoint(18)
        nav.update(run) {}
        precondition(nav.pending)
        run.toggleWaypoint(7)
        nav.update(run) {}
        settle()
        precondition(nav.progress?.path.stops.last?.p==viewpoints[7].p)
        run.position=viewpoints[3].p
        nav.update(run) {}
        precondition(nav.pending && nav.progress==nil)
        settle()
        precondition(nav.progress?.path.stops.first?.p==run.position)
        run.toggleWaypoint(10)
        nav.update(run) {}
        run.waypoint=nil
        nav.update(run) {}
        precondition(!nav.pending && nav.progress==nil && nav.goal==nil)
        print("Verified route replacement, off-route recovery and cancellation")
    }
}
