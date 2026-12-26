import SceneKit
import simd

/// The playable ground grid is unchanged. The wider grid shares every
/// vertex on its rim and continues past the fog cutoff on all four sides.
struct Fringe:Decodable {
    let ground:[Int], groves:[SIMD4<Double>], roofs:[[[V]]]
    static let scrub:[SIMD4<Double>] = {
        if CommandLine.arguments.contains("--no-scrub") {return []}
        let url=Bundle.main.url(forResource:"scrub",withExtension:"json")!
        return try! JSONDecoder().decode([SIMD4<Double>].self,from:Data(contentsOf:url))
    }()
    static let local:Fringe = {
        let url=Bundle.main.url(forResource:"fringe",withExtension:"json")!
        let f=try! JSONDecoder().decode(Fringe.self,from:Data(contentsOf:url))
        precondition(f.ground.count==371*276)
        return f
    }()
    func height(_ p:P,_ datum:Double)->Double {
        let q=simd_clamp(p/10+P(185,127),.zero,P(370,275))
        let i=min(Int(q.x),369), j=min(Int(q.y),274)
        let x=q.x-Double(i), z=q.y-Double(j), k=j*371+i
        func y(_ n:Int)->Double {Double(ground[n])/100-datum}
        if x+z<=1 {return (1-x-z)*y(k)+x*y(k+1)+z*y(k+371)}
        return (x+z-1)*y(k+372)+(1-x)*y(k+371)+(1-z)*y(k+1)
    }
}

extension World {
    func outskirts(){
        // The unpaired edges of each gabled roof are its outer walls.
        // Keep these scenery-only buildings out of collision and navigation.
        for (index,roof) in (Fringe.local.roofs+Wenman.local.roofs).enumerated() where !SouthEstate.owns(roof) {
            let origin=roof[0][0], m=tile(P(origin.x,origin.z))
            if EastLanes.near(P(origin.x,origin.z)) {continue}
            let base=V(0,survey.datum,0)
            var outline=[V:Set<V>]()
            for triangle in roof {
                let a=triangle[0]-base,b=triangle[1]-base,c=triangle[2]-base
                m.tri(a,b,c,index%5==1 ? 0x854d3d:0x514f57)
                for (p,q) in [(a,b),(b,c),(c,a)] {
                    if outline[q]?.remove(p)==nil {outline[p,default:[]].insert(q)}
                }
            }
            let wall=[0xb47054,0x985a43,0xc18961,0xe3dac4][index%4]
            for (a,ends) in outline {
                for b in ends {
                    let p=P(a.x,a.z), q=P(b.x,b.z)
                    let floor=min(survey.height(p),survey.height(q))-0.6
                    m.quad(v(p,floor),v(q,floor),b,a,wall)
                    if p.x>690 && p.x<1070 && p.y>980 && p.y<1310 {
                        Wenman.local.decorate(self,m,a,b,index)
                        continue
                    }
                    let length=distance(p,q)
                    guard length>2.6 else {continue}
                    let u=(q-p)/length, out=P(-u.y,u.x)*0.035
                    let count=max(1,Int(length/3.5))
                    let top=min(a.y,b.y)-0.58
                    for i in 0..<count {
                        let centre=p+(q-p)*((Double(i)+0.5)/Double(count))+out
                        let low=survey.height(centre)
                        for y in stride(from:top,through:low+1.6,by:-2.85) {
                            m.wall(centre-u*0.62,centre+u*0.62,y-1.11,y,0x344551)
                        }
                    }
                }
            }
        }
    }
}

struct Survey: Decodable {
    let elevation:[Int], roofs:[Int:P]
    var trees:[V], radii:[Double], crowns:[[Int]]
    var buildings:[Building]
    func sample(_ i:Int, _ j:Int)->Double {
        Double(elevation[j*311+i]-elevation[110*311+155])/100
    }
    // Same diagonal as the rendered ground triangles.
    var datum:Double {Double(elevation[110*311+155])/100}
    private static let trail:[Int] = {
        let url=Bundle.main.url(forResource:"trail",withExtension:"json")!
        let samples=try! JSONDecoder().decode([Int].self,from:Data(contentsOf:url))
        precondition(samples.count==101*121)
        return samples
    }()
    private static let yard:[Int] = {
        let url=Bundle.main.url(forResource:"yard",withExtension:"json")!
        let samples=try! JSONDecoder().decode([Int].self,from:Data(contentsOf:url))
        precondition(samples.count==46*86)
        return samples
    }()
    private static let chinnor:[Int] = {
        let url=Bundle.main.url(forResource:"chinnor",withExtension:"json")!
        let samples=try! JSONDecoder().decode([Int].self,from:Data(contentsOf:url))
        precondition(samples.count==141*121)
        return samples
    }()
    private static let parkRoad:[Int] = {
        let url=Bundle.main.url(forResource:"parkroad",withExtension:"json")!
        let samples=try! JSONDecoder().decode([Int].self,from:Data(contentsOf:url))
        precondition(samples.count==141*121)
        return samples
    }()
    static let patches=[(P(-680,470),P(-630,530),0.5),(P(-510,340),P(-450,420),0.5),
                        (P(680,810),P(770,980),2.0),(P(960,770),P(1030,830),0.5),
                        (P(550,690),P(620,750),0.5),
                        (P(-390,160),P(-340,210),0.5),(P(-930,-360),P(-800,-260),1.0)]
    static func patch(_ p:P)->Int? {
        for (i,pair) in patches.enumerated() {
            let (lo,hi,_)=pair
            if p.x>=lo.x && p.x<hi.x && p.y>=lo.y && p.y<hi.y {return i}
        }
        return nil
    }
    func height(_ p:P)->Double {
        if let id=Self.patch(p) {
            let (lo,hi,step)=Self.patches[id], width=Int((hi.x-lo.x)/step)+1
            let q=(p-lo)/step
            let i=Int(q.x), j=Int(q.y), k=j*width+i
            let x=q.x-Double(i), y=q.y-Double(j)
            let h:[Int]
            switch id {
            case 0:h=Self.trail
            case 1:h=Banks.local.elevation
            case 2:h=Self.yard
            case 3:h=Self.chinnor
            case 4:h=Self.parkRoad
            default:h=Wetlands.local.patches[id-5]
            }
            if x+y<=1 {return ((1-x-y)*Double(h[k])+x*Double(h[k+1])+y*Double(h[k+width]))/2000-datum}
            return ((x+y-1)*Double(h[k+width+1])+(1-x)*Double(h[k+width])+(1-y)*Double(h[k+1]))/2000-datum
        }
        return coarseHeight(p)
    }
    func coarseHeight(_ p:P)->Double {
        if abs(p.x)>1550 || p.y < -1100 || p.y>1140 {
            return Fringe.local.height(p,datum)
        }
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
        for j in -17..<258 {
            for i in -30..<340 {
                let p=P(Double(i-155)*10,Double(j-110)*10)
                let m=tile(p)
                if let id=Survey.patch(p) {
                    let step=Survey.patches[id].2, count=Int(10/step)
                    m.pavement=true
                    for k in 0..<count {for l in 0..<count {
                        let q=p+P(Double(k),Double(l))*step
                        let a=survey.point(q,0), b=survey.point(q+P(0,step),0)
                        let c=survey.point(q+P(step,0),0),d=survey.point(q+step,0)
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
    func ribbon(_ a:P,_ b:P,_ width:Double,_ h:Double,_ tint:Int,road:Bool=false) {
        let u=normalize(b-a), side=P(-u.y,u.x)*width*0.5
        surface([a-side,a+side,b+side,b-side],h,tint,road:road)
    }
    func surface(_ polygon:[P],_ h:Double,_ tint:Int,market:Bool=false,footway:Bool=false,extended:Bool=false,road:Bool=false,grade:((P)->Double)?=nil,waterFace:((V,V,V)->Void)?=nil) {
        turf.exclude(polygon)
        var pieces=[polygon]
        var planes=[(P,Double)]()
        for axis in [P(1,0),P(0,1),P(1,1)] {
            let proj=polygon.map{dot($0,axis)}
            for cut in stride(from:floor(proj.min()!/10)*10+10,to:proj.max()!,by:10) {planes.append((axis,cut))}
        }
        let lower=polygon.reduce(polygon[0],simd_min), upper=polygon.reduce(polygon[0],simd_max)
        for (start,end,step) in Survey.patches where upper.x>start.x && lower.x<end.x && upper.y>start.y && lower.y<end.y {
            for axis in [P(1,0),P(0,1),P(1,1)] {
                let lo=max(dot(lower,axis),dot(start,axis))
                let hi=min(dot(upper,axis),dot(end,axis))
                for k in stride(from:floor(lo/step)+1,to:hi/step,by:1) where Int(k)%Int(10/step) != 0 {planes.append((axis,k*step))}
            }
        }
        if footway || (market && h>=0.145) {planes+=footwayCuts(polygon.reduce(polygon[0],simd_min),polygon.reduce(polygon[0],simd_max))}
        if market {
            if h==SettLane.bed || h==SettLane.paint {planes+=SettLane.cuts}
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
        for poly in pieces where extended || (abs(poly[0].x)<1550 && poly[0].y > -1100 && poly[0].y<1140) {
            let m=tile(poly[0]), p=poly.map{q in
                if let grade {return survey.point(q,grade(q))}
                let rise=market ? marketRise(q,h):(footway ? footwayRise(q,h):h)
                return road ? survey.roadPoint(q,rise):survey.point(q,rise)
            }
            m.pavement=true
            for j in 2..<p.count {
                m.tri(p[0],p[j-1],p[j],tint)
                waterFace?(p[0],p[j-1],p[j])
            }
            m.pavement=false
        }
    }
    func watercourses(){
        for stream in town.streams {
            for (a,b) in zip(stream,stream.dropFirst()) where distance(a,b)>0.05 {
                guard abs(a.x)<1550 && a.y > -1100 && a.y<1140 else {continue}
                let u=normalize(b-a)
                if a==P(-660.65,510.08) {continue}
                if let run=Banks.local.run(a,b) {
                    channel(run)
                    continue
                }
                ribbon(a-u*0.74,b+u*0.74,5.6,0.006,0x475f36)
                let spacing=distance(a,P(-483,380))<75 || Rail.near(a) ? 3.2:18.0
                let face=water.reach(survey.point(a,0.011),survey.point(b,0.011),spacing:spacing)
                let l=a-u*0.48,r=b+u*0.48,side=P(-u.y,u.x)*1.9
                surface([l-side,l+side,r+side,r-side],0.011,0x416872,waterFace:face)
            }
        }
        watkinsBridge()
        reservePond()
    }
}

struct Banks:Decodable {
    struct Section:Decodable {
        let centre:P, normal:P, radius:Double, level:Double, blend:Double
        init(from decoder:Decoder) throws {
            let v=try [Double](from:decoder)
            precondition(v.count==7)
            centre=P(v[0],v[1]); normal=P(v[2],v[3])
            radius=v[4];level=v[5];blend=v[6]
        }
    }
    struct Reach:Decodable {let a:P,b:P,rows:[Section]}
    let elevation:[Int], runs:[Reach]
    static let local:Banks = {
        let data=try! Data(contentsOf:Bundle.main.url(forResource:"banks",withExtension:"json")!)
        let result=try! JSONDecoder().decode(Banks.self,from:data)
        precondition(result.elevation.count==121*161 && result.runs.count==4)
        return result
    }()
    // A lidar peak identifies a crown, which can overhang the channel.
    // Root the stem just above the nearer lip while retaining the peak.
    func root(_ crown:P)->P {
        guard Survey.patch(crown)==1 else {return crown}
        var nearest:Section?, best=Double.infinity
        for reach in runs {
            for row in reach.rows {
                let d=distance_squared(crown,row.centre)
                if d<best {nearest=row;best=d}
            }
        }
        guard let row=nearest, sqrt(best)<row.radius+0.6 else {return crown}
        let sign=dot(crown-row.centre,row.normal)<0 ? -1.0:1.0
        return row.centre+row.normal*(sign*(row.radius+0.84))
    }
    func run(_ a:P,_ b:P)->Reach? {runs.first{$0.a==a && $0.b==b}}
}

extension World {
    func channel(_ run:Banks.Reach) {
        let rows=run.rows
        func surfacePoint(_ row:Banks.Section,_ shift:Double)->V {
            let p=row.centre+row.normal*shift
            let ground=survey.height(p)+0.011
            return v(p,ground+(row.level-survey.datum-ground)*row.blend)
        }
        // Follow the measured depression with the reflection cameras.
        let centres=rows.map{surfacePoint($0,0)}
        let face=water.reach(centres.first!,centres.last!,spacing:2.6) { t in
            let i=t*Double(centres.count-1), j=min(Int(i),centres.count-2)
            return centres[j]+(centres[j+1]-centres[j])*(i-Double(j))
        }
        var rng=RandomStream(state:UInt64(-run.a.x*1000))
        for (a,b) in zip(rows,rows.dropFirst()) {
            let m=tile(a.centre)
            // Carry the sheet under the bank so the terrain cuts the shoreline.
            let r=a.radius+a.blend*0.68, s=b.radius+b.blend*0.68
            turf.exclude([a.centre-a.normal*a.radius,a.centre+a.normal*a.radius,
                          b.centre+b.normal*b.radius,b.centre-b.normal*b.radius])
            for i in -10..<10 {
                let t=Double(i)*0.1
                let l=surfacePoint(a,t*r), h=surfacePoint(a,(t+0.1)*r)
                let j=surfacePoint(b,(t+0.1)*s), k=surfacePoint(b,t*s)
                face(l,h,j);face(j,k,l)
                m.quad(l,h,j,k,0x416872)
            }
            // Clumps of sedge vary with distance along each bank. Leaf tips
            // turn out over the water. Keep the deck and approaches clear.
            for side in [-1.0,1.0] {
                let n=a.normal*side, along=P(-n.y,n.x)
                let phase=sin(a.centre.y*0.83+side*2)+cos(a.centre.x*2.7+side)
                let density=0.56+0.22*phase
                for _ in 0..<4 where rng.next()<density {
                    let p=a.centre+n*(a.radius-0.18+rng.next()*0.79)+along*(rng.next()-0.5)*0.28
                    if abs(dot(p-Watkins.a,Watkins.n))<1.28 {continue}
                    let root=survey.point(p,-0.05)
                    let height=(0.24+0.78*rng.next())*density+0.16
                    let palette=[0x556731,0x7d803b,0x586730,0x768637,0x47582a,0x88784c]
                    for _ in 0..<16 {
                        let angle=rng.next()*6.283185
                        let u=P(cos(angle),sin(angle))
                        let w=v(P(-u.y,u.x),0)*(0.007+rng.next()*0.012)
                        let base=root+v(u,0)*rng.next()*0.083
                        let h=height*(0.51+0.58*rng.next())
                        let lean=v(u-n*0.37,0)*(h*(0.16+0.53*rng.next()))
                        let mid=base+lean*0.16+V(0,h*0.51,0)
                        let crest=base+lean*0.55+V(0,h*0.84-length(lean)*0.17,0)
                        let tip=base+lean+V(0,h-length(lean)*0.48,0)
                        let tint=palette[Int(rng.next()*6)]
                        m.quad(base-w,base+w,mid+w,mid-w,tint)
                        let narrow=w*0.62
                        m.quad(mid-w,mid+w,crest+narrow,crest-narrow,tint)
                        m.tri(crest-narrow,crest+narrow,tip,tint)
                    }
                }
            }
        }
    }
}
