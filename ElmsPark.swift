import Foundation
import simd

/// Hedges on the edge of Elms Park. The game finds them only where the lidar
/// is clear, so they come out as scattered bushes. These rows close the gaps.
enum ElmsPark {
    /// Points along the middle of a hedge, each with the height there.
    struct Row {let points:[(x:Double,z:Double,height:Double)], radius:Double}
    static let rows=[
        // The northwest side, from the north corner to the trees behind the courts.
        // It is thin and low by the north corner and level with the parked cars.
        Row(points:[(323.0,350.0,1.9),(317.6,358.0,1.6),(309.2,367.4,2.0),(304.0,374.0,2.5),(299.2,382.0,2.0),(293.0,389.3,2.3),
                    (287.0,395.6,2.8),(279.9,402.8,2.6),(274.8,411.2,2.7),(272.0,416.0,1.9)],radius:1.15),
        Row(points:[(272.0,416.0,1.9),(264.6,424.2,2.3),(255.8,434.0,1.7),(252.0,439.0,2.2)],radius:0.8),
        Row(points:[(252.0,439.0,2.2),(246.0,446.2,3.0),(242.3,451.6,3.2),(238.3,457.2,2.8),(233.8,462.2,2.4),(229.3,467.2,2.8),(226.0,473.0,2.8)],radius:1.2),
        // Behind the gardens on Park Street, under the trees.
        Row(points:[(332.0,340.0,1.8),(336.0,343.0,1.9),(341.8,347.4,2.2),(348.6,355.6,2.0),(355.5,362.0,2.0),(362.0,367.0,2.1),(368.0,371.8,2.2),(373.0,378.0,2.2),(378.0,381.4,2.0),(382.6,383.8,2.0)],radius:0.8)]

    /// The game's single bushes, with those on a row replaced by the whole row.
    /// Anything much taller stays, because it stands out of the hedge.
    static func hedges(_ found:[World.Verge])->[World.Verge] {
        let lines=rows.map{$0.points.map{P($0.x,$0.z)}}
        var all=found.filter {bush in bush.height>3.8 || !lines.contains{distance(LocalStreets.nearest($0,bush.p),bush.p)<2.2}}
        for row in rows {
            for (s,t) in zip(row.points,row.points.dropFirst()) {
                let a=P(s.x,s.z), b=P(t.x,t.z), length=distance(a,b), u=(b-a)/length, count=max(1,Int((length/1.3).rounded()))
                for i in 0..<count {
                    let k=(Double(i)+0.5)/Double(count), p=a+(b-a)*k
                    // Uneven tops, always the same from one export to the next.
                    let height=(s.height+(t.height-s.height)*k)*(1+0.09*sin(p.x*1.7+p.y*0.9))
                    all.append(World.Verge([p.x,p.y,height,row.radius,u.x,u.y],alongScale:0.8))
                    // Lower growth between them reaches the grass.
                    let low=a+(b-a)*((Double(i)+1)/Double(count))
                    for side in [-0.45,0.45] {
                        let q=low+P(-u.y,u.x)*(row.radius*side)
                        all.append(World.Verge([q.x,q.y,height*0.5,row.radius*0.7,u.x,u.y],alongScale:0.7))
                    }
                }
            }
        }
        return all
    }
    /// A dark core closes the view through the leaves, and nobody rides through.
    static func ground(_ w:World) {
        for row in rows {
            for (s,t) in zip(row.points,row.points.dropFirst()) {
                let a=P(s.x,s.z), b=P(t.x,t.z), length=distance(a,b), u=(b-a)/length, count=max(1,Int((length/1.8).rounded(.up))), run=length/Double(count)
                w.barrier(a,b,row.radius*0.4)
                for i in 0..<count {
                    let p=a+u*(run*(Double(i)+0.5)), height=s.height+(t.height-s.height)*(Double(i)+0.5)/Double(count)
                    let ends=[-0.5,0.5].map{w.survey.height(p+u*run*$0)-w.survey.height(p)}
                    w.parkMesh(p,u,material:.grass) {$0.box(0,0,run+0.05,row.radius*0.3,ends.min()!-0.2,height*0.66,0x35452a)}
                    w.tile(p).offset=0
                }
            }
        }
    }
}
