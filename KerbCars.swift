import SceneKit
import simd

/// Cars standing along the streets, at positions found in open lidar by
/// kerb_cars.py. Bodies are shared and placed by transform.
struct KerbCar {
    struct Site:Decodable {let p,u:P, shape:Int}
    /// Contact IDs start here, above every individually built car.
    static let first=100000
    /// Full bodies near the player, then a plain shell, then nothing.
    static let near=62.0, margin=6.0, range=430.0
    static let paints=[0x2c2f35,0x8f959b,0xd9dad7,0x24262b,0x3b5878,0x5f646b,0x7d2925,0xb9bdc1]
    static let hulls=(0..<3).map {MotorCar(shape:$0,paint:paints[0],distant:false).hull}
    let p,u,n:P, base:Double, shape,paint:Int
    let x,y,z:V
    init(_ site:Site,_ index:Int,_ survey:Survey,_ rise:Double=0.05) {
        p=site.p;u=normalize(site.u);n=P(-u.y,u.x);shape=site.shape
        paint=(index*5+Int(abs(p.x))+Int(abs(p.y)))%Self.paints.count
        // Rest the four wheels on the drawn road surface.
        let a=u*1.31,b=n*0.768
        let h=[p-a-b,p-a+b,p+a-b,p+a+b].map{survey.height($0)+rise+0.003}
        base=h.reduce(0,+)/4-0.007
        let grade=P((h[2]+h[3]-h[0]-h[1])/5.24,(h[1]+h[3]-h[0]-h[2])/3.072)
        x=normalize(v(u,grade.x))
        y=normalize(cross(v(n,grade.y),x))
        z=cross(x,y)
    }
    var probe:V {v(p,base+1.24)}
    func world(_ q:V)->V {v(p,base)+x*q.x+y*q.y+z*q.z}
    var placement:simd_float4x4 {
        func column(_ q:V,_ w:Float)->SIMD4<Float> {SIMD4(SIMD3<Float>(q),w)}
        return simd_float4x4(column(x,0),column(y,0),column(z,0),column(v(p,base),1))
    }
    func blocks(_ q:P)->Bool {MotorCar.covers(q-p,u)}
    static func detailed(_ distance:Double,_ already:Bool)->Bool {distance<near+(already ? margin:0)}
    /// One reflection serves the cars within 55 m of its first car.
    static func leads(_ cars:[KerbCar])->[Int] {
        var out=[Int]()
        for i in cars.indices where !out.contains(where:{distance(cars[$0].p,cars[i].p)<55}) {out.append(i)}
        return out
    }
    func tile(_ leads:[Int],_ cars:[KerbCar])->Int {
        leads.indices.min{distance_squared(cars[leads[$0]].p,p)<distance_squared(cars[leads[$1]].p,p)}!
    }
    /// Cast the plain shell. Its outline matches the full body closely.
    static func shadows(_ cars:[KerbCar],_ sun:Sunlight) {
        let shells=(0..<3).map {MotorCar(shape:$0,paint:0,distant:true).vertices}
        for group in Dictionary(grouping:cars,by:{PKey(floor($0.p/90))}).values {
            var all=[Vertex]()
            for car in group {
                all += shells[car.shape].map {
                    let q=V($0.pos),n=V($0.normal)
                    return Vertex(pos:SIMD3<Float>(car.world(q)),normal:SIMD3<Float>(car.x*n.x+car.y*n.y+car.z*n.z),rgb:$0.rgb,uv:.zero)
                }
            }
            _=StaticMesh.geometry(all,sunlight:sun)
        }
    }
}

/// Each shape and colour is uploaded once.
final class KerbBodies {
    struct Set {let body:SCNGeometry,panes,cabin,far:SCNGeometry?}
    private var sets=[Int:Set]()
    private let baking:Bool
    private(set) var triangles=0
    init(baking:Bool) {self.baking=baking}
    func set(_ shape:Int,_ paint:Int)->Set {
        let key=shape*100+paint
        if let old=sets[key] {return old}
        let car=MotorCar(shape:shape,paint:KerbCar.paints[paint],distant:false)
        let new:Set
        if baking {
            new=Set(body:StaticMesh.geometry(car.vertices,preserveFaces:true),panes:nil,cabin:nil,far:nil)
        } else {
            var shell=[Vertex](),glass=[Vertex]()
            let centre=SIMD3<Float>(-0.35,1.06,0)
            for i in stride(from:0,to:car.vertices.count,by:3) {
                let a=car.vertices[i],b=car.vertices[i+1],c=car.vertices[i+2]
                if a.uv.x == -3 {
                    let out=dot(cross(b.pos-a.pos,c.pos-a.pos),a.pos-centre)>0
                    glass += out ? [a,b,c]:[a,c,b]
                } else {shell += [a,b,c]}
            }
            car.vertices.removeAll()
            let furniture=car.cabinFurniture()
            let far=MotorCar(shape:shape,paint:KerbCar.paints[paint],distant:true).vertices
            triangles+=(shell.count+glass.count+furniture.count+far.count)/3
            new=Set(body:StaticMesh.geometry(shell,preserveFaces:true),panes:StaticMesh.geometry(glass,preserveFaces:true),
                    cabin:StaticMesh.geometry(furniture),far:StaticMesh.geometry(far,preserveFaces:true))
        }
        sets[key]=new
        return new
    }
}

extension MotorCar {
    /// About 500 triangles with the outline and colours of the full car.
    func silhouette() {
        let estate=id%3==1, sport=id%3==2
        let roof=estate ? 1.57:(sport ? 1.39:1.48), rear=estate ? -1.61:(sport ? -1.04:-1.35)
        let trim=0x171b20, glass=0x182732
        func half(_ x:Double)->Double {0.878-0.169*pow(max(0,(abs(x)-1.65)/0.46),2)}
        func crest(_ x:Double)->Double {0.922-0.052*x-0.042*pow(max(0,x-1.4),2)}
        let cuts=[-2.11,-1.95,-1.65,-0.7,0.3,1.17,1.65,1.95,2.11]
        for (a,b) in zip(cuts,cuts.dropFirst()) {
            for s in [-1.0,1.0] {
                func edge(_ x:Double,_ row:Int)->V {
                    [V(x,0.24,s*(half(x)-0.04)),V(x,0.58,s*half(x)),V(x,crest(x)-0.05,s*(half(x)-0.01)),V(x,crest(x),s*(half(x)-0.067))][row]
                }
                for row in 0..<3 {
                    let out=normalize(V(0,[-0.3,0.05,0.9][row],s))
                    quad(edge(a,row),edge(b,row),edge(b,row+1),edge(a,row+1),paint,1,[out,out,out,out])
                }
            }
            quad(V(a,crest(a),-half(a)+0.067),V(a,crest(a),half(a)-0.067),V(b,crest(b),half(b)-0.067),V(b,crest(b),-half(b)+0.067),paint,1)
        }
        for s in [-1.0,1.0] {
            let x=2.115*s,w=half(2.11)
            quad(V(x,0.24,-w),V(x,0.24,w),V(x,crest(x)-0.02,w-0.05),V(x,crest(x)-0.02,-w+0.05),paint,1)
            box(V(x,0.31,0),V(0.03,0.11,1.3),trim)
            box(V(x,0.43,0),V(0.045,0.111,0.52),s>0 ? 0xefeee6:0xf9bd29)
            for side in [-1.0,1.0] {
                box(V(x-0.06*s,s>0 ? 0.71:0.86,side*0.55),V(0.13,0.12,0.3),s>0 ? 0xc9d4da:0x9a0713,4)
            }
        }
        // Greenhouse: dark glass between painted pillars and roof.
        func cabin(_ x:Double,_ t:Double,_ s:Double)->V {
            V(x,crest(x)+(roof-0.03-crest(x))*t,s*((half(x)-0.055)*(1-t)+0.655*t))
        }
        let base=[-2.01,1.17],top=[rear,0.29]
        for s in [-1.0,1.0] {
            func at(_ r:Double,_ t:Double)->V {
                let low=base[0]+(base[1]-base[0])*r,high=top[0]+(top[1]-top[0])*r
                return cabin(low+(high-low)*t,t,s)
            }
            let strips=[(0.0,0.07,false),(0.07,0.49,true),(0.49,0.53,false),(0.53,0.95,true),(0.95,1.0,false)]
            for (a,b,pane) in strips {
                quad(at(a,0),at(b,0),at(b,0.93),at(a,0.93),pane ? glass:paint,pane ? 2:1)
            }
            quad(at(0,0.93),at(1,0.93),at(1,1),at(0,1),paint,1)
        }
        for i in 0...1 {
            quad(cabin(base[i],0,-1),cabin(base[i],0,1),cabin(top[i],1,1),cabin(top[i],1,-1),glass,2)
        }
        quad(cabin(rear,1,-1),cabin(rear,1,1),cabin(0.29,1,1)+V(0,0.03,0),cabin(0.29,1,-1)+V(0,0.03,0),paint,1)
        for x in [-1.31,1.31] {for s in [-1.0,1.0] {
            func rim(_ k:Int,_ r:Double,_ z:Double)->V {
                let a=Double(k)*Double.pi/5
                return V(x+r*cos(a),0.326+r*sin(a),s*z)
            }
            for k in 0..<10 {
                quad(rim(k,0.33,0.89),rim(k+1,0.33,0.89),rim(k+1,0.21,0.892),rim(k,0.21,0.892),0x1c1d20)
                quad(rim(k,0.21,0.892),rim(k+1,0.21,0.892),rim(k+1,0,0.892),rim(k,0.21,0.892),0x8b8f94,3)
                quad(rim(k,0.326,0.66),rim(k+1,0.326,0.66),rim(k+1,0.33,0.89),rim(k,0.33,0.89),0x1c1d20)
            }
        }}
    }
}

extension World {
    func kerbCars() {
        for (i,site) in kerbSites.enumerated() {
            let car=KerbCar(site,i,survey,streetRise(site.p))
            vehicles.kerb.append(car)
            let lo=PKey(floor((car.p-2.95)/20)),hi=PKey(floor((car.p+2.95)/20))
            for x in lo.x...hi.x {for y in lo.y...hi.y {vehicles.kerbIndex[PKey(x,y),default:[]].append(i)}}
        }
    }
}

func checkKerbCars(_ world:World) {
    let cars=world.vehicles.kerb
    precondition(cars.count>200 && cars.count==world.kerbSites.count)
    var gap=Double.infinity
    for car in cars {
        precondition(!world.clear(car.p) && (0.025...0.19).contains(world.streetRise(car.p)),"Kerbside car off the road at \(car.p)")
        for x in [-1.31,1.31] {for z in [-0.768,0.768] {
            let q=car.world(V(x,0.007,z))
            precondition(abs(q.y-world.survey.height(P(q.x,q.z))-world.streetRise(car.p)-0.003)<0.03,"Kerbside wheel off the road at \(car.p)")
        }}
        // Bodywork stops a shot, and it passes beneath the sills.
        let door=world.contact(car.world(V(0,0.685,1.1)),car.world(V(0,0.685,0)))!
        precondition(distance(door.point,car.world(V(0,0.685,0.88)))<0.02)
        for other in cars where distance(other.p,car.p)>0.01 {gap=min(gap,distance(other.p,car.p))}
        for q in viewpoints.map(\.p)+[spawn] {
            precondition(distance(q,car.p)>3.2,"Kerbside car blocks an Explore stop at \(q)")
        }
    }
    print("Validated \(cars.count) kerbside cars sharing \(KerbCar.leads(cars).count) reflections, closest centres",gap)
}
