import Foundation
import simd

/// Churchill Crescent keeps its concrete slab carriageway. The surface was
/// seen from the street; slab length, joint width and colour are estimates.
struct ConcreteRoad {
    static let tint=0xaca391, joint=0x625c52
    static let slab=4.6, half=3.1
    let line:[P], quads:[[P]]
    let chainage:[Double]

    init(_ roads:[Road]) {
        // Three mapped ways meet end to end. The longest is the loop itself,
        // and the two short ones join it to Kingsey Road.
        let loop=roads.filter{$0.name=="Churchill Crescent"}.max{$0.points.count<$1.points.count}!
        line=loop.points
        var s=[0.0]
        for (a,b) in zip(line,line.dropFirst()) {s.append(s.last!+distance(a,b))}
        chainage=s
        let n=zip(line,line.dropFirst()).map { a,b -> P in let u=normalize(b-a);return P(-u.y,u.x)}
        let side=line.indices.map { i -> P in
            let l=n[max(0,i-1)], r=n[min(n.count-1,i)]
            return (l+r)/max(0.7,1+dot(l,r))*Self.half
        }
        let points=line
        quads=n.indices.map{[points[$0]-side[$0],points[$0+1]-side[$0+1],points[$0+1]+side[$0+1],points[$0]+side[$0]]}
    }
    /// Cut a convex polygon into the parts inside and outside the strip.
    func split(_ polygon:[P])->(inside:[[P]],outside:[[P]]) {
        let lo=polygon.reduce(polygon[0],simd_min), hi=polygon.reduce(polygon[0],simd_max)
        var inner=[[P]](), rest=[polygon]
        for q in quads {
            let a=q.reduce(q[0],simd_min), b=q.reduce(q[0],simd_max)
            if a.x>hi.x || b.x<lo.x || a.y>hi.y || b.y<lo.y {continue}
            var outside=[[P]]()
            for piece in rest {
                var core=piece
                for i in 0..<4 where !core.isEmpty {
                    let p=q[i], d=q[(i+1)%4]-p, normal=P(-d.y,d.x)
                    let (keep,drop)=Self.cut(core,normal,dot(normal,p))
                    if !drop.isEmpty {outside.append(drop)}
                    core=keep
                }
                if !core.isEmpty {inner.append(core)}
            }
            rest=outside
        }
        return (inner,rest)
    }
    private static func cut(_ poly:[P],_ n:P,_ k:Double)->([P],[P]) {
        var keep=[P](), drop=[P](), a=poly.last!
        for b in poly {
            let x=dot(n,a)-k, y=dot(n,b)-k
            if x*y<0 {let m=a+(b-a)*(x/(x-y));keep.append(m);drop.append(m)}
            if y>=0 {keep.append(b)}
            if y<=0 {drop.append(b)}
            a=b
        }
        func solid(_ p:[P])->[P] {
            guard p.count>2 else {return []}
            var area=0.0
            for i in p.indices {let c=p[i]-p[0], d=p[(i+1)%p.count]-p[0];area+=c.x*d.y-c.y*d.x}
            return abs(area)>1e-6 ? p:[]
        }
        return (solid(keep),solid(drop))
    }
    /// Position and heading at a distance along the loop.
    func at(_ s:Double)->(P,P) {
        let i=max(0,min(line.count-2,(chainage.firstIndex{$0>s} ?? chainage.count-1)-1))
        let u=normalize(line[i+1]-line[i])
        return (line[i]+u*(s-chainage[i]),u)
    }
}

extension World {
    func concreteJoints(_ road:ConcreteRoad) {
        let length=road.chainage.last!, count=Int(length/ConcreteRoad.slab)
        for i in 1..<count {
            let (p,u)=road.at(length*Double(i)/Double(count)), n=P(-u.y,u.x)*2.66
            ribbon(p-n,p+n,0.024,0.055,ConcreteRoad.joint)
        }
        for (a,b) in zip(road.line,road.line.dropFirst()) {ribbon(a,b,0.02,0.055,ConcreteRoad.joint)}
    }
}

func checkConcrete(_ world:World) {
    let road=ConcreteRoad(world.town.roads), length=road.chainage.last!
    precondition((240...330).contains(length),"Churchill Crescent length \(length)")
    var walks=0
    for s in stride(from:8.0,to:length-8,by:4) {
        let (p,u)=road.at(s), n=P(-u.y,u.x)
        precondition(world.streetRise(p)==0.05 && world.streetRise(p+n*2.4)==0.05 && world.streetRise(p-n*2.4)==0.05,"Crescent carriageway at \(p)")
        for side in [n,-n] where world.streetRise(p+side*3.5)==Streets.raised {walks+=1}
    }
    // Side streets and paths interrupt the pavement in a few places.
    precondition(Double(walks)>1.7*(length-16)/4,"Crescent pavements \(walks)")
    print("Checked \(Int(length)) m of concrete carriageway and its two pavements")
}
