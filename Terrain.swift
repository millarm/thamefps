import SceneKit
import simd

struct Survey: Decodable {
    let elevation:[Int], roofs:[Int:P], buildings:[Building], trees:[V], radii:[Double]
    func sample(_ i:Int, _ j:Int)->Double {
        Double(elevation[j*311+i]-elevation[110*311+155])/100
    }
    // Same diagonal as the rendered ground triangles.
    private static let fine:[Int] = {
        let url=Bundle.main.url(forResource:"trail",withExtension:"json")!
        let samples=try! JSONDecoder().decode([Int].self,from:Data(contentsOf:url))
        precondition(samples.count==101*121)
        return samples
    }()
    var datum:Double {Double(elevation[110*311+155])/100}
    func height(_ p:P)->Double {
        if p.x >= -680 && p.x < -630 && p.y>=470 && p.y<530 {
            let q=(p-P(-680,470))*2
            let i=Int(q.x), j=Int(q.y), k=j*101+i
            let x=q.x-Double(i), y=q.y-Double(j)
            let h=Self.fine
            if x+y<=1 {return ((1-x-y)*Double(h[k])+x*Double(h[k+1])+y*Double(h[k+101]))/2000-datum}
            return ((x+y-1)*Double(h[k+102])+(1-x)*Double(h[k+101])+(1-y)*Double(h[k+1]))/2000-datum
        }
        return coarseHeight(p)
    }
    func coarseHeight(_ p:P)->Double {
        let q=simd_clamp(p/10+P(155,110),.zero,P(310,224))
        let i=min(Int(q.x),309), j=min(Int(q.y),223)
        let x=q.x-Double(i), z=q.y-Double(j)
        if x+z<=1 {return (1-x-z)*sample(i,j)+x*sample(i+1,j)+z*sample(i,j+1)}
        return (x+z-1)*sample(i+1,j+1)+(1-x)*sample(i,j+1)+(1-z)*sample(i+1,j)
    }
    func point(_ p:P,_ rise:Double)->V {v(p,height(p)+rise)}
}

extension World {
    func terrain() {
        for j in 0..<224 {
            for i in 0..<310 {
                let p=P(Double(i-155)*10,Double(j-110)*10)
                let m=tile(p)
                if p.x >= -680 && p.x < -630 && p.y>=470 && p.y<530 {
                    m.pavement=true
                    for k in 0..<20 {for l in 0..<20 {
                        let q=p+P(Double(k),Double(l))*0.5
                        let a=survey.point(q,0), b=survey.point(q+P(0,0.5),0)
                        let c=survey.point(q+P(0.5,0),0),d=survey.point(q+0.5,0)
                        m.tri(a,b,c,0x89935a);m.tri(c,b,d,0x89935a)
                    }}
                    m.pavement=false
                    continue
                }
                let a=survey.point(p,0), b=survey.point(p+P(0,10),0)
                let c=survey.point(p+P(10,0),0), d=survey.point(p+P(10,10),0)
                m.pavement=true
                m.tri(a,b,c,0x89935a); m.tri(c,b,d,0x89935a)
                m.pavement=false
            }
        }
    }

    // Split planar ribbons on the terrain's grid lines, including its diagonals.
    // Vertices on opposite sides of a seam use identical interpolation.
    func ribbon(_ a:P,_ b:P,_ width:Double,_ h:Double,_ tint:Int) {
        let u=normalize(b-a), side=P(-u.y,u.x)*width*0.5
        surface([a-side,a+side,b+side,b-side],h,tint)
    }
    func surface(_ polygon:[P],_ h:Double,_ tint:Int,market:Bool=false,footway:Bool=false) {
        turf.exclude(polygon)
        var pieces=[polygon]
        var planes=[(P,Double)]()
        for axis in [P(1,0),P(0,1),P(1,1)] {
            let proj=polygon.map{dot($0,axis)}
            for cut in stride(from:floor(proj.min()!/10)*10+10,to:proj.max()!,by:10) {planes.append((axis,cut))}
        }
        let lower=polygon.reduce(polygon[0],simd_min), upper=polygon.reduce(polygon[0],simd_max)
        if upper.x > -680 && lower.x < -630 && upper.y>470 && lower.y<530 {
            for axis in [P(1,0),P(0,1),P(1,1)] {
                let lo=max(dot(lower,axis),dot(P(-680,470),axis))
                let hi=min(dot(upper,axis),dot(P(-630,530),axis))
                for k in stride(from:floor(lo*2)+1,to:hi*2,by:1) where Int(k)%20 != 0 {planes.append((axis,k/2))}
            }
        }
        if footway || (market && h>=0.145) {planes+=footwayCuts(polygon.reduce(polygon[0],simd_min),polygon.reduce(polygon[0],simd_max))}
        if market {
            let lo=polygon.reduce(polygon[0],simd_min), hi=polygon.reduce(polygon[0],simd_max)
            if distance_squared(simd_clamp(Crossing.centre,lo,hi),Crossing.centre)<50 {planes+=Crossing.cuts}
        }
        for (axis,cut) in planes {
            var next=[[P]]()
            for poly in pieces {
                let proj=poly.map{dot($0,axis)}
                if proj.min()!<cut && proj.max()!>cut {
                    var lower=[P](), upper=[P]()
                    guard var last=poly.last else {break}
                    for pt in poly {
                        let x=dot(last,axis)-cut, y=dot(pt,axis)-cut
                        if x*y<0 {
                            let intersection=last+(pt-last)*(x/(x-y))
                            lower.append(intersection);upper.append(intersection)
                        }
                        if y<=0 {lower.append(pt)}
                        if y>=0 {upper.append(pt)}
                        last=pt
                    }
                    if lower.count>=3 {next.append(lower)}
                    if upper.count>=3 {next.append(upper)}
                } else {next.append(poly)}
            }
            pieces=next
        }
        for poly in pieces where abs(poly[0].x)<1550 && poly[0].y > -1100 && poly[0].y<1140 {
            let m=tile(poly[0]), p=poly.map{survey.point($0,market ? marketRise($0,h):(footway ? footwayRise($0,h):h))}
            m.pavement=true
            for j in 2..<p.count {m.tri(p[0],p[j-1],p[j],tint)}
            m.pavement=false
        }
    }
    func watercourses(){
        for stream in town.streams {
            for (a,b) in zip(stream,stream.dropFirst()) where distance(a,b)>0.05 {
                guard abs(a.x)<1550 && a.y > -1100 && a.y<1140 else {continue}
                let u=normalize(b-a)
                if a==P(-660.65,510.08) {continue}
                ribbon(a-u*0.74,b+u*0.74,5.6,0.006,0x475f36)
                ribbon(a-u*0.48,b+u*0.48,3.8,0.011,0x416872)
            }
        }
        let a=P(-488.35,377.83), b=P(-479.12,382.29), u=normalize(b-a)
        let f=Front(tile(a),a,u)
        for s in [-1.0,1.0] {
            for j in 0...6 {
                let x=distance(a,b)*Double(j)/6
                let y=survey.height(f.point(x,s))
                f.box(x,s,0.12,0.12,y-0.13,y+1.14,0x655441)
                if j==6 {continue}
                let x2=distance(a,b)*Double(j+1)/6
                for z in [0.48,1.03] {
                    let p=f.point(x,s), q=f.point(x2,s)
                    f.box((x+x2)/2,s,x2-x+0.04,0.11,survey.height(p)+z,survey.height(q)+z+0.09,0x897456)
                }
            }
        }
    }
}
