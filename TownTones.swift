import Foundation
import simd

/// The colours of ordinary brick, tuned in one place. See notes/TownTones.md.
/// The Mac game's brick paints are redder and more even than Thame's brick, and
/// sunlight drives them to orange. Each has a browner paint here. Fronts drawn
/// by the other files in this folder keep the colours that they were given.
enum TownTones {
    /// True while a street file draws, so that its colours stay as they are.
    static var keep=false
    static let bricks:[Int:Int]=[
        0xa65a3f:0x946144,0x9f5340:0x8b5943,0x98533d:0x855540,0xc18961:0xb38a66,0xab7456:0x9f7556,
        0xb06548:0x9d6a4b,0xb97450:0xa77553,0xd5a679:0xc9a57c,0xa9624b:0x966349,0x99553c:0x875740,
        0xb17151:0xa47353,0xbd8561:0xae8663,0xa45a3d:0x926045,0xb57453:0xa57556,0xb47054:0xa47257,
        0xc18765:0xb28867,0xb97861:0xa87a5f,0x9d5740:0x8b5b43,0x9f4f37:0x8d563c,0xa05039:0x8e573e,
        0xad5941:0x9b5f45,0x964632:0x85503a,0x985a43:0x875b46,0x754632:0x6b4a3a]
    /// Upper floors in strong mustard become the brown-buff of pebbledash.
    static let uppers:[Int:Int]=[0xa98c62:0xb3a388,0x9a8867:0xa39a86,0xb58d55:0xb29a78,0xa98660:0xb3a388,0xa98f62:0xb39c7e,0x856849:0x978973]

    /// Streets whose brick was noted as unlike the rest of the town.
    enum Family {case brown,buff,orange}
    static let streets:[String:Family]=[
        "Windmill Road":.brown,"Mitchell Close":.brown,"Moat's Crescent":.brown,"King's Close":.brown,
        "Fleetwood Way":.buff,"Skippon Way":.buff,"Glenham Road":.buff,"Gadge Close":.buff,"Pearce Court":.buff,
        "East Street":.orange,"Chinnor Road":.orange,"Abingdon Close":.orange,"Pearce Way":.orange]
    /// Streets surfaced with brick paving instead of tarmac.
    static let paved:Set<String>=["Offa Place","Hunt Road","Saxon Square","Whittle Road"]

    private static var roads=[Road](), cells=[PKey:Family?]()
    static func start(_ town:Town) {roads=town.roads.filter{!$0.name.isEmpty};cells=[:]}
    static func nearest(_ p:P)->(road:Road,gap:Double)? {
        var best:(road:Road,gap:Double)?
        for r in roads {
            for (a,b) in zip(r.points,r.points.dropFirst()) {
                let d=b-a, t=max(0,min(1,dot(p-a,d)/max(1e-9,length_squared(d)))), gap=distance(p,a+d*t)
                if gap<(best?.gap ?? .infinity) {best=(r,gap)}
            }
        }
        return best
    }
    private static func family(_ p:P)->Family? {
        let key=PKey(floor(p/10))
        if let known=cells[key] {return known}
        let near=nearest((floor(p/10)+0.5)*10).flatMap{$0.gap<45 ? streets[$0.road.name]:nil}
        cells[key]=near
        return near
    }
    static func tone(_ tint:Int,_ a:V)->Int {
        if keep {return tint}
        if let upper=uppers[tint] {return upper}
        guard let brick=bricks[tint] else {return tint}
        let k:SIMD3<Double>
        switch family(P(a.x,a.z)) {
        case .brown:k=[0.94,0.98,1.02]
        case .buff:k=[1.10,1.18,1.22]
        case .orange:k=[1.09,1.0,0.92]
        case nil:return brick
        }
        func part(_ shift:Int,_ k:Double)->Int {min(250,Int(Double(brick>>shift&255)*k))<<shift}
        return part(16,k.x)|part(8,k.y)|part(0,k.z)
    }
    static func road(_ t:[P])->Int {
        guard let near=nearest(t.reduce(P.zero,+)/Double(t.count)), paved.contains(near.road.name), near.gap<near.road.width/2+1.5 else {return 0x505054}
        return 0x98675a
    }
}
