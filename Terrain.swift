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
        // A crown is made of overlapping irregular lobes along radial boughs.
        func crown(_ pos:V,_ width:Double,_ rise:Double,_ index:Int) {
            let count=7
            func knot(_ j:Int,_ level:Int)->V {
                let key=Double(j%count)*2*Double.pi/Double(count)+Double(index)*2.399
                let latitude=Double(level)*Double.pi/4
                let radius=sin(latitude)*width*(1+0.19*sin(key*4+Double(seed+level)))
                return pos+V(radius*cos(key),rise*cos(latitude),radius*sin(key))
            }
            for j in 0..<count {
                for k in 0..<4 {
                    let tint=palette[(index+seed+k/3)%palette.count]
                    m.quad(knot(j,k),knot(j+1,k),knot(j+1,k+1),knot(j,k+1),tint)
                }
            }
        }
        crown(v(p,base+h*0.68),r*0.74,h*0.31,0)
        for i in 1...9 {
            let a=Double(i)*2.399+Double(seed)
            let dir=P(cos(a),sin(a))
            let q=p+dir*r*(0.62+0.13*sin(a*7))
            let level=base+h*(0.4+Double(i)*0.045)
            let branch=v(q,level), start=v(p,level-0.19*h)
            let side=v(P(-dir.y,dir.x),0)*0.105
            m.tri(start-side,start+side,branch,0x51402c)
            m.tri(start-V(0,0.12,0),start+V(0,0.12,0),branch,0x493a2e)
            crown(branch,r*(0.43+0.10*cos(a*3)),h*(0.16+0.04*sin(a)),i)
        }
    }

    func watercourses(){
        for stream in town.streams {
            for (a,b) in zip(stream,stream.dropFirst()) where distance(a,b)>0.05 {
                guard abs(a.x)<1550 && abs(a.y)<1100 else {continue}
                let u=normalize(b-a)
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
