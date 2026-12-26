import Foundation
import simd

/// Paved front gardens in place of lawn, some with a car. See notes/TownFurniture.md.
enum TownDrives {
    /// Streets where most front gardens were noted as paved.
    static let usual:Set<String>=["Mitchell Close","Conduit Hill Rise","Victoria Mead","Cuttle Brook Gardens","Stuart Way","Weldon Way",
        "Charles Drive","Churchill Crescent","Cotmore Gardens","Onslow Drive","Henrietta Road","Windmill Road","Beatrice Gardens",
        "Hunt Road","Charles Jones Road","Roundhead Drive","Pearce Way","Broadwaters Avenue"]
    struct Gate {let p,n:P}
    /// Where a drive meets the pavement. Street furniture and cars keep clear.
    static var gates=[Gate]()

    static func ground(_ w:World) {
        gates=[];var pads=0
        let all=(w.town.buildings+w.survey.buildings).map {b in (b.points,b.points.reduce(P.zero,+)/Double(b.points.count))}
        for (id,home) in w.homes.sorted(by:{$0.key<$1.key}) {
            let l=home.limits
            for j in home.runs.indices {
                var run=home.runs[j]
                let middle=(l[j]+l[j+1])/2, half=(l[j+1]-l[j])/2, places=home.places(id,j), door=middle+places.door
                if home.drives[j] {gates.append(Gate(p:home.point(door,run),n:home.n));continue}
                guard run>=4.6 && run<14 else {continue}
                let front=home.point(middle,run), street=TownTones.nearest(front)
                let often=street.map{usual.contains($0.road.name) && $0.gap<9} ?? false
                let seed=abs(id/7+j*31+Int(abs(home.a.x)))%100
                guard seed<(often ? 72:24) else {continue}
                // The wider side of the front garden, beside the path to the door.
                let left=(l[j]+0.1,door-0.62), right=(door+0.62,l[j+1]-0.1)
                let side=right.1-right.0>left.1-left.0 ? right:left
                let width=min(2.9,side.1-side.0)
                guard width>=2.3 && half>2 else {continue}
                let c=places.door>0 ? side.0+width/2:side.1-width/2
                // The garden ends where the pavement begins.
                run=stride(from:0.5,through:run,by:0.1).first{w.streetLayer(home.point(c,$0)).1 != nil} ?? run
                guard run>=4.4 && run<11 else {continue}
                let edge=[home.point(c+width/2,0.12),home.point(c-width/2,0.12),home.point(c-width/2,run),home.point(c+width/2,run)]
                let near=all.filter{distance($0.1,front)<45}
                let open=stride(from:0.5,through:run-0.4,by:0.5).allSatisfy {z in
                    [-0.5,0,0.5].allSatisfy {k in
                        let p=home.point(c+width*k,z)
                        return w.streetLayer(p).1==nil && w.clear(p) && !Areas.covered(p,0) && !near.contains{inside(p,$0.0)}
                    }
                }
                // It has to lead to a road, not to a path or a green.
                guard open, let s=street, s.gap<s.road.width/2+4,
                      !w.verges.contains(where:{distance($0.p,home.point(c,run/2))<run/2+0.6 && abs(dot($0.p-home.point(c,0),home.u))<width/2+0.5}) else {continue}
                let paint=often ? [0x98675a,0x98675a,0x89796a,0xb1a28e][seed%4]:[0x98675a,0x67696a,0x89796a,0xd3c2a3][seed%4]
                w.surface(edge,0.05,paint);pads+=1
                Areas.cover(edge)
                gates.append(Gate(p:home.point(c,run),n:home.n))
                if run>=5.5 && seed%5<2, !SplitBlocks.openings.values.contains(where:{TownFurniture.gap(home.point(c,run/2+0.15),$0.p,$0.p+$0.n*$0.run)<3.2}), ![-2.0,-1,0,1,2].contains(where:{TownFurniture.onApproach(home.point(c,run/2+0.15+$0),1.3)}) {
                    w.kerbSites.append(KerbCar.Site(p:home.point(c,run/2+0.15),u:seed%2==0 ? home.n:-home.n,shape:seed%3))
                }
            }
        }
        for g in w.garages.values {for j in 0..<g.bays {gates.append(Gate(p:g.centre(j)+g.n*3,n:g.n))}}
        print("Drives: \(pads) paved gardens, \(gates.count) openings, \(w.kerbSites.count) cars so far")
    }
}
