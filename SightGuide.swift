import Foundation
import simd

/// A short, straight walk to a firing position. Never steers the player.
/// Keep search work bounded to one probe per HUD refresh.
struct SightGuide {
    enum Hint:Equatable {case stand, move(P)}
    private var course = -1, index = -1, probe=0
    private var last = -1.0, blocked:Double?
    private var goal:P?, origin=P.zero
    private var recheck=0.0

    static func walk(_ r:Run,_ end:P)->Run? {
        var test=r
        let n=max(1,Int(ceil(distance(r.position,end)/0.16)))
        for i in 1...n {
            let p=r.position+(end-r.position)*(Double(i)/Double(n))
            guard test.takeStep(p) else {return nil}
            test.position=p
        }
        test.velocity = .zero
        test.floorOffset=world.streetRise(end)-0.05
        return test
    }

    private static func visible(_ eye:V,_ target:V)->Bool {
        if world.unobstructed(eye,target) {return true}
        let d=target-eye
        let side=V(-d.z,0,d.x)*(0.22/max(0.01,hypot(d.x,d.z)))
        return world.unobstructed(eye,target+side) || world.unobstructed(eye,target-side)
            || world.unobstructed(eye,target+V(0,0.22,0))
            || world.unobstructed(eye,target-V(0,0.22,0))
    }

    mutating func update(_ r:Run)->Hint? {
        guard !r.exploring,r.result == .playing,r.index<r.course.anchors.count,
              distance_squared(r.eye,r.target)<64*64 else {self=SightGuide();return nil}
        if course != r.courseID || index != r.index || r.elapsed<last {
            self=SightGuide();course=r.courseID;index=r.index
        }
        last=r.elapsed
        if Self.visible(r.eye,r.target) {
            blocked=nil;goal=nil;probe=0;return nil
        }
        guard let since=blocked else {blocked=last;return nil}
        guard last-since>0.38 else {return nil}
        if r.lowered>0.6 && world.unobstructed(r.eye+V(0,r.lowered*0.64,0),r.target) {
            goal=nil;probe=0;return .stand
        }
        if let p=goal {
            let travel=p-origin
            let u=min(1,max(0,dot(r.position-origin,travel)/length_squared(travel)))
            if distance_squared(p,r.position)>0.09 && distance_squared(origin+travel*u,r.position)<0.04 && last<recheck {
                return .move(p)
            }
            goal=nil;probe=0
            if distance_squared(p,r.position)>0.09 && distance_squared(p,r.position)<81,
               let test=Self.walk(r,p),world.unobstructed(test.eye,r.target) {
                origin=r.position;goal=p;recheck=last+0.20;return .move(p)
            }
            return nil
        }
        let end:P
        if probe==0 {
            let prev=r.index==0 ? r.course.start:r.course.anchors[r.index-1]
            end=r.position+(prev-r.position)*min(1,8/max(0.01,distance(prev,r.position)))
        } else {
            // Search in town coordinates so looking around cannot rotate
            // the search away from an opening or shift an accepted point.
            let angle=Double((probe-1)%8)*Double.pi/4
            let radius=[1.25,2.75,5.0,8.0][(probe-1)/8]
            end=r.position+P(cos(angle),sin(angle))*radius
        }
        probe=(probe+1)%33
        guard distance_squared(end,r.position)>0.09,let test=Self.walk(r,end),
              world.unobstructed(test.eye,r.target),
              world.unobstructed(test.eye,r.course.target(r.index,last+distance(end,r.position)/4.6)) else {return nil}
        origin=r.position;goal=end;recheck=last+0.20
        return .move(end)
    }

    static func hotel(_ offset:Double)->Run {
        let room=PassageSound.all[0]
        var r=Run.challenge(courses.firstIndex{$0.arcade}!)
        r.index=1
        r.position=room.a-room.axis*1.6+room.normal*offset
        r.floorOffset=world.streetRise(r.position)-0.05
        let delta=r.target-r.eye
        r.yaw=atan2(-delta.x,-delta.z)
        r.pitch=atan2(delta.y,hypot(delta.x,delta.z))
        return r
    }

    static func check() {
        var count=0
        for offset in [-4.0,-3.0,3.0,4.0] {
            var r=hotel(offset),guide=SightGuide()
            guard world.clear(r.position) else {continue}
            precondition(guide.update(r)==nil)
            r.elapsed=0.3
            precondition(guide.update(r)==nil)
            r.elapsed=0.5
            guard case .move(let p)=guide.update(r),let end=walk(r,p) else {continue}
            // Exercise the same stick transform and fixed steps as play.
            var player=r
            let flat=normalize(p-player.position)
            let input=Controls(move:P(dot(flat,player.right),dot(flat,player.forward)))
            for _ in 0..<180 {
                if distance(player.position,p)<0.14 {break}
                _=player.advance(Run.step,input)
            }
            precondition(distance(player.position,p)<0.14)
            precondition(confirmedHit(player.eye,normalize(player.target-player.eye),player.target))
            var reset=guide
            var next=r
            next.index+=1
            precondition(reset.update(next)==nil)
            reset=guide;next=r;next.elapsed=0
            precondition(reset.update(next)==nil)
            r.yaw+=1.3
            precondition(guide.update(r) == .move(p))
            precondition(world.unobstructed(end.eye,end.target) && guide.update(end)==nil)
            precondition(guide.update(r)==nil)
            r.elapsed=1.1
            precondition(guide.update(r) != nil)
            r.exploring=true
            precondition(guide.update(r)==nil)
            count+=1
        }
        print("Checked hotel sightlines",count)
        precondition(count==4)
    }
}
