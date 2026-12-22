import Foundation
import simd

struct Wetlands: Decodable {
    let rings:[[P]], level:Double, patches:[[Int]]
    static let local:Wetlands = {
        let url=Bundle.main.url(forResource:"wetlands",withExtension:"json")!
        let w=try! JSONDecoder().decode(Wetlands.self,from:Data(contentsOf:url))
        precondition(w.rings.count==3 && w.patches.map(\.count)==[101*101,131*101])
        return w
    }()
    static func nearPond(_ p:P)->Bool {
        p.x > -376 && p.x < -358 && p.y>170 && p.y<192
    }
    static func blocks(_ p:P)->Bool {
        guard nearPond(p) else {return false}
        let rim=local.rings[0]
        if inside(p,rim) {return true}
        for (a,b) in edges(rim) {
            let d=b-a
            let foot=a+d*min(1,max(0,dot(p-a,d)/dot(d,d)))
            if distance_squared(p,foot)<0.32*0.32 {return true}
        }
        return false
    }
}

extension World {
    func reservePond() {
        let area=Wetlands.local, rim=area.rings[0], y=area.level-survey.datum
        let face=water.reach(v(P(-367,174),y),v(P(-367,188),y),spacing:3.5,flowing:false)
        turf.exclude(rim)
        let centre=P(-367,181), m=tile(centre)
        for (a,b) in edges(rim) {
            // The mapped perimeter is star-shaped about this point.
            let p=v(centre,y),q=v(a,y),r=v(b,y)
            precondition(cross(q-p,r-p).y>0)
            m.tri(p,q,r,0x354835)
            face(p,q,r)
            // Close the gap between the level surface and the recessed
            // bed with a narrow strip of damp earth. Share end vertices.
            let count=Int(ceil(distance(a,b)/0.17))
            func bank(_ point:P)->(V,V) {
                let outward=normalize(point-centre)
                let spread=0.28+0.07*sin(point.x*5+point.y*3)
                let land=point+outward*spread
                let lip=v(point,y+0.009)
                return (lip,survey.point(land,-0.009))
            }
            var prev=bank(a)
            for k in 1...count {
                let next=bank(a+(b-a)*(Double(k)/Double(count)))
                let mud=[0x554931,0x51442d,0x584d33,0x615535][k%4]
                m.quad(prev.0,prev.1,next.1,next.0,mud)
                prev=next
            }
        }
        // Interrupted rush clumps with bowed blades. The density is an
        // interpretation of the wet fringe, not surveyed individual stems.
        for (i,p) in rim.enumerated() {
            let q=rim[(i+1)%rim.count]
            let n=normalize(centre-p)
            for k in 0..<Int(distance(p,q)*9) {
                let t=Double(k)/9, phase=Double(i*101+k)*2.39996
                let base=p+normalize(q-p)*t+n*(0.23+0.38*sin(phase))
                guard sin(base.x*1.7+base.y*0.64)+cos(base.y*1.5)>0.1 else {continue}
                let root=survey.point(base,-0.025)
                for j in 0..<7 {
                    let a=phase+Double(j)*2.39996
                    let axis=P(cos(a),sin(a)), side=P(-axis.y,axis.x)*0.018
                    let h=0.63+0.26*sin(phase*7)+0.13*cos(a*3)
                    let start=root+v(axis*0.065,0)
                    let mid=start+v(axis*0.09,h*0.64)
                    let tip=mid+v(axis*0.16,h*0.36)
                    let tint=[0x69783b,0x818e44,0x596c35,0xa7a35c][(i+j+k)%4]
                    m.quad(start-v(side,0),start+v(side,0),mid+v(side,0),mid-v(side,0),tint)
                    m.tri(mid-v(side,0),mid+v(side,0),tip,tint)
                }
            }
        }
    }
}

func checkWetlands() {
    let w=Wetlands.local, y=w.level-world.survey.datum+0.006
    precondition(abs(w.level-62.95)<0.01)
    let centre=P(-367,181)
    for (a,b) in edges(w.rings[0]) {
        let mid=(a+b)*0.5, u=normalize(centre-mid)
        let wet=mid+u*0.02, dry=mid-u*0.85
        precondition(!world.clear(wet) && !Wetlands.blocks(dry))
        let hit=world.contact(v(wet,y+0.7),v(wet,y-0.4))
        precondition(hit?.material == .water && abs(hit!.point.y-y)<0.0001)
        let ground=world.survey.height(dry)
        let bank=world.contact(v(dry,ground+0.35),v(dry,ground-0.4))
        precondition(bank != nil && bank!.material != .water)
    }
    for p in [P(-900,-325),P(-843,-294)] {
        // The default grass contact plane is 5 cm above the terrain mesh.
        let bottom=world.survey.height(p)+0.05
        precondition(world.clear(p) && world.footing(p) == .grass)
        let hit=world.contact(v(p,bottom+1),v(p,bottom-0.5))
        precondition(hit?.material == .grass && abs(hit!.point.y-bottom)<0.002)
    }
    let north=WalkPoint(P(-368,168.56)), south=WalkPoint(P(-367,192))
    precondition(!north.reaches(south))
    guard let path=WalkGrid.route(from:north,to:south) else {preconditionFailure("Missing pond detour")}
    precondition(path.remaining[0]>distance(north.p,south.p)+2)
    for (a,b) in zip(path.stops,path.stops.dropFirst()) {precondition(a.reaches(b))}
    print("Pond detour",path.remaining[0],"metres")
    var run=Run(exploring:true)
    run.recordMark(Contact(point:v(centre,y),normal:V(0,1,0),material:.water),V(0,-1,0))
    precondition(run.marks.isEmpty)
    print("Validated pond water and dry bank contacts along all \(w.rings[0].count) edges and both grass basins")
}
