import SceneKit
import simd

struct Survey: Decodable {
    let elevation:[Int], roofs:[Int:P], buildings:[Building], trees:[V]
    func sample(_ i:Int, _ j:Int)->Double {
        Double(elevation[j*311+i]-elevation[110*311+155])/100
    }
    // Same diagonal as the rendered ground triangles.
    func height(_ p:P)->Double {
        let q=simd_clamp(p/10+P(155,110),.zero,P(310,220))
        let i=min(Int(q.x),309), j=min(Int(q.y),219)
        let x=q.x-Double(i), z=q.y-Double(j)
        if x+z<=1 {return (1-x-z)*sample(i,j)+x*sample(i+1,j)+z*sample(i,j+1)}
        return (x+z-1)*sample(i+1,j+1)+(1-x)*sample(i,j+1)+(1-z)*sample(i+1,j)
    }
    func point(_ p:P,_ rise:Double)->V {v(p,height(p)+rise)}
}

extension World {
    func terrain() {
        for j in 0..<220 {
            for i in 0..<310 {
                let p=P(Double(i-155)*10,Double(j-110)*10)
                let m=tile(p)
                let a=survey.point(p,0), b=survey.point(p+P(0,10),0)
                let c=survey.point(p+P(10,0),0), d=survey.point(p+P(10,10),0)
                m.tri(a,b,c,0x89935a); m.tri(c,b,d,0x89935a)
            }
        }
    }

    // Split planar ribbons on the terrain's grid lines, including its diagonals.
    // Vertices on opposite sides of a seam use identical interpolation.
    func ribbon(_ a:P,_ b:P,_ width:Double,_ h:Double,_ tint:Int) {
        let u=normalize(b-a), side=P(-u.y,u.x)*width*0.5
        surface([a-side,a+side,b+side,b-side],h,tint)
    }
    func surface(_ polygon:[P],_ h:Double,_ tint:Int) {
        var pieces=[polygon]
        for axis in [P(1,0),P(0,1),P(1,1)] {
            var next=[[P]]()
            for var poly in pieces {
                let proj=poly.map{dot($0,axis)}
                let start=floor(proj.min()!/10)*10+10
                for cut in stride(from:start,to:proj.max()!,by:10){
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
                    poly=upper
                }
                if poly.count>=3 {next.append(poly)}
            }
            pieces=next
        }
        for poly in pieces where abs(poly[0].x)<1550 && abs(poly[0].y)<1100 {
            let m=tile(poly[0]), p=poly.map{survey.point($0,h)}
            m.pavement=true
            for j in 2..<p.count {m.tri(p[0],p[j-1],p[j],tint)}
            m.pavement=false
        }
    }
    func tree(_ p:P,_ h:Double,_ seed:Int) {
        let m=tile(p), base=survey.height(p)
        let r=min(h*0.34,4.7)
        let palette=[0x495f32,0x657739,0x526c39,0x788647,0x416039]
        func ring(_ j:Int,_ count:Int,_ radius:Double,_ level:Double)->V {
            let angle=Double(j%count)*2*Double.pi/Double(count)
            return v(p+P(cos(angle),sin(angle))*radius,base+level)
        }
        for j in 0..<6 {
            m.quad(ring(j,6,0.19,-0.1),ring(j,6,0.11,h*0.62),ring(j+1,6,0.11,h*0.62),ring(j+1,6,0.19,-0.1),0x554435)
        }
        let bands=[(0.09,0.31),(0.80,0.42),(1.0,0.65),(0.75,0.85),(0.05,1.0)]
        func leaf(_ j:Int,_ k:Int)->V {
            let weight=sin(Double(seed+(j%11)*37+k*13))
            return ring(j,11,r*bands[k].0*(1+0.16*weight),h*(bands[k].1+0.04*weight))
        }
        for j in 0..<11 {
            for k in 0..<4 {
                m.quad(leaf(j,k),leaf(j,k+1),leaf(j+1,k+1),leaf(j+1,k),palette[(seed+j*3+k)%5])
            }
        }
    }
}
