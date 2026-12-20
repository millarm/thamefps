import Foundation
import simd

struct Paving:Decodable {
    let stone,bitumen,road,kerbs,walls:[[P]]
}

extension World {
    func streetRise(_ p:P)->Double {
        for (tri,h) in streetGrid[PKey(floor(p/8))] ?? [] {
            let a=tri[0], b=tri[1], c=tri[2]
            func side(_ q:P,_ r:P)->Double {(r.x-q.x)*(p.y-q.y)-(r.y-q.y)*(p.x-q.x)}
            if side(a,b) >= -1e-8 && side(b,c) >= -1e-8 && side(c,a) >= -1e-8 {return h}
        }
        return 0.05
    }
    func marketSurfaces(_ paving:Paving) {
        for (triangles,rise,tint) in [(paving.stone,0.161,0xaba18e),(paving.bitumen,0.161,0x797977),(paving.road,0.066,0x505054)] {
            for tri in triangles {
                let lo=PKey(floor(tri.reduce(tri[0],simd_min)/8))
                let hi=PKey(floor(tri.reduce(tri[0],simd_max)/8))
                for i in lo.x...hi.x {for j in lo.y...hi.y {streetGrid[PKey(i,j),default:[]].append((tri,rise))}}
                surface([tri[0],tri[2],tri[1]],rise,tint)
            }
        }
        // Split vertical returns on exactly the same terrain seams as their tops.
        func face(_ a:P,_ b:P,_ bottom:Double,_ top:Double,_ paint:Int) {
            var cuts=[0.0,1.0]
            for axis in [P(1,0),P(0,1),P(1,1)] {
                let x=dot(a,axis), y=dot(b,axis)
                for k in stride(from:floor(min(x,y)/10)*10+10,to:max(x,y),by:10) {cuts.append((k-x)/(y-x))}
            }
            cuts.sort()
            for (s,t) in zip(cuts,cuts.dropFirst()) {
                let p=a+(b-a)*s,q=a+(b-a)*t
                tile(p).quad(survey.point(p,bottom),survey.point(q,bottom),survey.point(q,top),survey.point(p,top),paint)
            }
        }
        for ring in paving.walls {
            for (a,b) in zip(ring,ring.dropFirst()) {face(a,b,0,0.161,0x665c4d)}
        }
        for line in paving.kerbs {
            // Intersect neighbouring gutter offsets at each change of direction.
            let normals=zip(line,line.dropFirst()).map { a,b in normalize(P(a.y-b.y,b.x-a.x)) }
            let joins=line.indices.map { i -> P in
                let l=normals[max(0,i-1)], r=normals[min(normals.count-1,i)]
                return (l+r)/max(0.5,1+dot(l,r))
            }
            for iLine in normals.indices {
                let a=line[iLine], b=line[iLine+1]
                let u=normalize(b-a), n=P(-u.y,u.x), span=distance(a,b)
                let count=max(1,Int((span/0.91).rounded())), step=span/Double(count)
                for (width,h,tint) in [(0.302,0.069,0x3e3b39),(0.097,0.071,0x272829)] {
                    surface([a,a+joins[iLine]*width,b+joins[iLine+1]*width,b],h,tint)
                }
                for i in 0..<count {
                    let p=a+u*(Double(i)*step+0.006), q=p+u*(step-0.012)
                    let paint=[0x978e7e,0x9c9486,0x8c867b,0x948e84,0xa39b8d][(i+Int(abs(a.x)))%5]
                    face(p+n*0.017,q+n*0.017,0.063,0.15,0x696155)
                    ribbon(p-n*0.088,q-n*0.088,0.178,0.168,paint)
                    tile(p).quad(survey.point(p+n*0.017,0.15),survey.point(q+n*0.017,0.15),survey.point(q,0.168),survey.point(p,0.168),0xb9ae98)
                    if count>10 && i%18==6 {
                        let c=(p+q)/2+n*0.231
                        ribbon(c-u*0.28,c+u*0.28,0.388,0.073,0x232422)
                        ribbon(c-u*0.247,c+u*0.247,0.328,0.075,0x101212)
                        for j in -5...5 {
                            let s=c+u*(Double(j)*0.043)
                            ribbon(s-n*0.17,s+n*0.17,0.022,0.077,0x514c44)
                        }
                        ribbon(c-u*0.25,c+u*0.25,0.025,0.079,0x514c44)
                    }
                }
            }
        }
    }
}

func checkMarket() {
    for p in [spawn]+route {precondition(world.streetRise(p)==0.066)}
    for p in [P(-14.29,-16.38),P(-8.76,-13.57),P(-5.15,7.75),P(-24,4)] {
        precondition(world.streetRise(p)==0.161,"Missing raised paving at \(p)")
    }
    let p=P(-18,-5)
    let hit=world.contact(world.survey.point(p,1.2),world.survey.point(p,-0.5))!
    precondition(abs(hit.point.y-world.survey.height(p)-0.161)<0.004)
    var walk=Run(exploring:true)
    walk.position=P(-23,-5);walk.yaw = -Double.pi/2
    for _ in 0..<120 {
        let old=walk.floorOffset
        _=walk.advance(Run.step,Controls(move:P(0,1)))
        precondition(abs(walk.floorOffset-old)<0.016)
    }
    precondition(walk.position.x > -19 && abs(walk.floorOffset-0.111)<0.001)
    for _ in 0..<150 {_=walk.advance(Run.step,Controls(move:P(0,-1)))}
    precondition(walk.position.x < -23 && abs(walk.floorOffset-0.016)<0.001)
    print("Validated High Street paving, challenge carriageway and pavement impact height")
}
