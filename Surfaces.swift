import Foundation
import simd

enum SurfaceKind:Int,CaseIterable {
    case asphalt, stone, setts, grass, wood, metal, glass, water
    var walkable:Bool {self != .metal && self != .glass && self != .water}

    // Two fragment tones, scale along each local axis, launch speed.
    var debris:(Int,Int,V,Double) {
        switch self {
        case .asphalt:return (0x666466,0x948677,V(1.7,0.42,1.3),0.67)
        case .stone:return (0xd4c4a4,0x94836d,V(2.2,0.52,1.5),0.83)
        case .setts:return (0xabb4be,0x807970,V(1.7,0.57,1.4),0.82)
        case .water:return (0xa5d4cb,0xe3fbff,V(0.61,1.58,0.61),1.06)
        case .grass:return (0x819447,0x614529,V(1.6,0.52,1.3),0.48)
        case .wood:return (0xb48457,0xe6bf8c,V(0.79,1.11,0.71),0.79)
        case .metal:return (0xffb33e,0xffedb5,V(0.84,1.51,0.84),1.25)
        case .glass:return (0xb5eaff,0xefffff,V(1.45,0.72,0.65),1.02)
        }
    }
}

extension World {
    func groundKind(_ p:P)->SurfaceKind {
        if let layer=streetLayer(p).1 {return layer}
        if p.x < -850 && p.y>165 && p.y<410 && Field.all.contains(where:{$0.contains(p)}) {return .grass}
        if ChurchMeadow.grass(p) || Courts.grass(p) {return .grass}
        return turf.vegetated(p) ? .grass:.asphalt
    }
    func footing(_ p:P)->SurfaceKind {
        if Watkins.deck(p) != nil {return .wood}
        if Rail.near(p) {
            let q=Rail.local(p)
            if q.y>=Rail.top && q.y<=1.65 && q.x >= -1.5 && q.x<=16.15 {return .asphalt}
            if q.y>=Rail.bottom && q.y<Rail.top && abs(q.x-Rail.stair(q.y))<1.03 {return .wood}
        }
        return groundKind(p)
    }
}

func checkSurfaces() throws {
    let places:[(P,SurfaceKind)]=[(spawn,.asphalt),(P(-18,-5),.stone),
        (Bazaar.at(9.4,6.7),.setts),(P(405,431),.grass),(P(178,338),.grass),
        (Watkins.point(4.27,0),.wood),(Rail.point(7,0),.asphalt)]
    for (p,kind) in places {
        precondition(world.footing(p)==kind,"Unexpected footing at \(p)")
        let base=world.walkingHeight(p)
        let hit=world.contact(v(p,base+0.53),v(p,base-0.2))
        precondition(hit?.material==kind,"Unexpected hit at \(p) on \(String(describing:hit))")
    }
    // A real walk off the apron and onto the cobbles. Group the same ticks
    // into different display intervals, including a frame with two steps.
    func walk(_ hz:Int,_ start:P,_ direction:P,_ fast:Bool)->[Cue] {
        var run=Run(exploring:true),cues=[Cue]()
        run.position=start
        run.yaw=atan2(-direction.x,-direction.y)
        let input=Controls(move:P(0,1),sprint:fast)
        for _ in 0..<hz {
            cues+=run.advance(1/Double(hz),input)
            _=run.view(input)
        }
        return cues
    }
    let start=Bazaar.at(9,1.15)
    let steps=walk(120,start,Bazaar.n,false)
    precondition(steps.map{$0.sample} == [.step(.stone,0,1),.step(.setts,1,1)])
    let deck=walk(120,Watkins.point(1,0),Watkins.u,true)
    precondition(deck.map{$0.sample} == (0..<4).map{Cue.step(.wood,$0,1)})
    precondition(deck[1].gain>steps[1].gain)
    for hz in [4,30,60,144] {
        precondition(walk(hz,start,Bazaar.n,false)==steps)
        precondition(walk(hz,Watkins.point(1,0),Watkins.u,true)==deck)
    }
    precondition(Set(Cue.samples).count==48 && Cue.samples.last == .scatter(.water,1))
    print("Validated seven surface probes and fixed-tick footsteps at 4–144 Hz")
    if CommandLine.arguments.contains("--render") {try Soundscape.surfaceDemo()}
}
