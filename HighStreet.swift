import SceneKit
import simd

/// The shop line runs from the supermarket towards the museum. Origin at
/// the join with the twin oriels. The four ridge sections follow the DSM.
enum HighStreet {
    static let grocer=158796971, law=9100000010, daily=9100000009, chemist=9100000007
    static let u=normalize(P(-1,-1)), n=P(-u.y,u.x)
    static let origin=P(9.95,9.95)-n*(27*0.707107*sqrt(2))
    static let lawWidth=(9.95-4.4)*sqrt(2), dailyWidth=7.8*sqrt(2), pharmacyWidth=9.5*sqrt(2)
    static func point(_ x:Double,_ z:Double)->P {origin+u*x+n*z}
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        // Keep the corner shared with the optician and move both flat
        // triangulations together. Retain the mapped rear service yard.
        let moved=[P(5.43,42.08):point(-19.31,0),P(-0.75,35.11):point(-9.97,0),P(-7.53,27.76):origin]
        for id in [grocer,950078066] {
            let i=town.buildings.firstIndex{$0.id==id}!, old=town.buildings[i], r=roofs[id]!
            precondition(r.kind=="flat")
            let vertices=r.vertices.map { v -> V in
                guard let p=moved[P(v.x,v.y)] else {return v}
                return V(p.x,p.y,v.z)
            }
            town.buildings[i]=Building(id:id,name:old.name,points:old.points.map{moved[$0] ?? $0},height:old.height)
            roofs[id]=Roof(kind:r.kind,base:r.base,vertices:vertices,faces:r.faces,edges:r.edges)
        }
    }
    // Record the actual surfaces struck by vertical rays, every 5 cm in
    // depth. check_high_street.py compares these with one-metre DSM cells.
    static func profile(_ world:World,_ shops:[Building]) throws {
        let market=world.town.buildings.first{$0.id==grocer}!
        var lines=["range,along,width,setback,depth,height"]
        for (i,b) in ([market,market]+shops.reversed()).enumerated() {
            let a=b.points[i<2 ? 6+i:3], c=b.points[i<2 ? 7+i:0]
            let centre=b.points.reduce(P.zero,+)/Double(b.points.count)
            let base=world.survey.height(centre)
            let offset=dot(a-origin,u), setback=dot(origin-a,n), width=distance(a,c)
            let span=[6.35,6.35,6.04,5.42,9.7][i]
            for j in 0...Int((span*20).rounded()) {
                let depth=min(span,max(0.001,Double(j)/20))
                let p=(a+c)/2-n*depth
                let hit=world.contact(v(p,base+16),v(p,base+2))!
                lines.append("\(i),\(offset),\(width),\(setback),\(depth),\(hit.point.y-base)")
            }
        }
        try lines.joined(separator:"\n").write(toFile:"build/shop-roofs.csv",atomically:true,encoding:.utf8)
    }
    static func check(_ world:World) {
        let shops=world.highStreetInfill().filter{shop($0.id)}
        precondition(shops.count==3)
        if CommandLine.arguments.contains("--render") {try! profile(world,shops)}
        let widths=[law:lawWidth,daily:dailyWidth,chemist:pharmacyWidth]
        for b in shops {
            let a=b.points[3], c=b.points[0]
            precondition(abs(distance(a,c)-widths[b.id]!)<0.001)
            let centre=b.points.reduce(P.zero,+)/4
            let base=world.survey.height(centre)+world.wallHeight(b)
            let rise=b.id==law ? 0.95:b.id==daily ? 3.09:2.41
            let back=b.id==law ? 3.02:b.id==daily ? 2.71:4.85
            let ridge=(a+c)/2-n*back
            let hit=world.contact(v(ridge,base+6),v(ridge,base-1))!
            precondition(abs(hit.point.y-base-rise)<0.002)
        }
        let grocerFootprint=world.town.buildings.first{$0.id==grocer}!.points
        precondition(distance(grocerFootprint[8],shops.first{$0.id==law}!.points[3])<0.001)
        precondition(grocerFootprint[6]==world.town.buildings.first{$0.id==950078066}!.points[0])
        // Shoot the rail, stem, spear and open sky between the crests
        // from both directions along the pavement. Check depth as well as finish.
        let rail=world.survey.height(point(-9.97/2,0))+5.97
        for sign in [-1.0,1.0] {
            func across(_ z:Double,_ h:Double)->Contact? {
                let p=v(point(-0.86,z),rail+h), step=v(u*sign,0)
                return world.contact(p-step*0.52,p+step*0.52)
            }
            for (z,h) in [(0.56,0.0),(2.028,0.073),(2.384,0.0),(1.03,0.548)] {
                let hit=across(z,h)!
                let depth=dot(P(hit.point.x,hit.point.z)-point(-0.86,z),u)*sign
                precondition(hit.material == .metal && depth < -0.003 && depth > -0.04)
            }
            precondition(across(1.83,0.28)==nil && across(0.52,0.24)==nil)
        }
        print("Validated the grocer’s bracket, metal finials and open gaps in both directions")
        let post=lawWidth+dailyWidth/2-2.48
        precondition(!world.clear(point(post,1.22)) && world.clear(point(post,2.25)))
        for (x,y,depth) in [(lawWidth/2+2.56,1.36,-0.484),(lawWidth/2-1.97,5.25,0.624),
                            (lawWidth/2+1.97,7.44,0.624),(post,1.18,1.46)] {
            let level=x==post ? world.survey.height(point(post,1.22))+world.streetRise(point(post,1.22))+y:world.survey.height(point(x,0))+y
            let hit=world.contact(v(point(x,2.19),level),v(point(x,-1),level))!
            let distance=dot(P(hit.point.x,hit.point.z)-origin,n)
            precondition(abs(distance-depth)<0.003,"High Street hit at \(x) measured \(distance), expected \(depth)")
        }
        let street=world.survey.height(point(lawWidth/2,0))
        for (x,y,z,kind) in [(1.912,1.17,-0.3825,SurfaceKind.metal),(2.304,0.69,-0.484,.glass),
                             (2.304,1.08,-0.486,.wood),(1.075,1.05,0.256,.metal),
                             (1.795,3.70,0.804,.metal),(-0.385,1.9,0.174,.glass),
                             (-3.26,1.56,0.174,.glass),(-2.31,0.77,0.1965,.stone)] {
            let from=v(point(lawWidth/2+x,1.25),street+y)
            let hit=world.contact(from,from-v(n*2,0))!
            if hit.material != kind || abs(distance(hit.point,from)-(1.25-z))>=0.003 {
                print("Office contact mismatch",x,y,z,kind,hit)
                preconditionFailure()
            }
        }
        print("Verified Lightfoots entrance, window glass, metal fittings and stone plinth")
        print("Validated High Street roof ridges, party walls, both projecting bays, entrance recess and postbox")
    }
    static func shop(_ id:Int)->Bool {id==grocer || id==law || id==daily || id==chemist}
}

extension World {
    /// Resolve the short street ranges independently of the depth of the
    /// building plot. Use these same triangles for downward shots.
    func streetRoof(_ b:Building,_ h:Double,_ emit:(V,V,V,Int)->Void) {
        let a=b.points[3], c=b.points[0], back=normalize(b.points[2]-a)
        let law=b.id==HighStreet.law, daily=b.id==HighStreet.daily
        let peak=law ? 0.95:daily ? 3.09:2.41
        let run=law ? 3.02:daily ? 2.71:4.85
        let roof=daily ? 0x854d3d:0x514f57
        let l=v(a,h), r=v(c,h), p=v(a+back*run,h+peak), q=v(c+back*run,h+peak)
        let s=v(b.points[2],h), t=v(b.points[1],h)
        let y=law ? h-0.65:h
        let d=v(a+back*(run*2),y), e=v(c+back*(run*2),y)
        emit(l,r,p,roof);emit(r,q,p,roof)
        emit(p,q,d,roof);emit(d,q,e,roof)
        emit(d,e,s,0x554847);emit(e,t,s,0x554847)
        for (start,mid,end,wall) in [(l,p,d,s),(r,q,e,t)] {
            emit(start,mid,end,0xe6dac4);emit(start,end,wall,0xe6dac4)
        }
    }
    func highStreetFront(_ b:Building,_ f:Front,_ width:Double,_ h:Double) {
        let m=f.m, previous=m.offset
        defer {m.offset=previous}
        m.offset=survey.height(f.origin)
        let eave=h+previous-m.offset
        let name=b.name
        let camera=b.id==HighStreet.chemist ? Front(m,f.point(-3.1,0),f.u):f
        let probe=glazing.register(camera,1.53,name)
        let key=b.id==HighStreet.grocer ? "high/market/\(f.origin.x>0)" : "street/\(b.id)/3"
        let view=residential.register(Front(m,f.point(0,0.5),f.u),4.77,key)
        let row=ShopRange(world:self,f:f,w:width,probe:probe,view:view)
        switch b.id {
        case HighStreet.grocer:row.grocer(eave,f.origin.x>0)
        case HighStreet.law:row.oriels(eave)
        case HighStreet.daily:row.daily(eave)
        default:row.chemist(eave)
        }
    }
}

private struct ShopRange {
    let world:World, f:Front, w:Double, probe:Int, view:Int
    let white=0xeee9dd, ivory=0xe6dac4, charcoal=0x302e30, stone=0xb39f86, lead=0x514f57
    var e:Elevation {Elevation(f:f,world:world,probe:view)}
    func pt(_ x:Double,_ z:Double,_ y:Double)->V {v(f.point(x,z),y)}
    func band(_ x:Double,_ width:Double,_ y:Double,_ depth:Double,_ paint:Int) {
        f.box(x,depth/2,width,depth,y-0.078,y+0.03,paint)
        f.box(x,depth/2,width+0.035,depth+0.076,y+0.03,y+0.093,white)
        f.box(x,depth/2,width+0.07,depth+0.113,y+0.093,y+0.135,charcoal)
    }
    func pediment(_ x:Double,_ z:Double,_ width:Double,_ y:Double,_ height:Double) {
        f.m.tri(pt(x-width/2,z,y),pt(x+width/2,z,y),pt(x,z,y+height),ivory)
        for s in [-1.0,1.0] {
            e.strip(P(x+s*width/2,y),P(x,y+height),z+0.025,0.111,white)
            e.strip(P(x+s*width/2,y+0.064),P(x,y+height+0.064),z+0.038,0.044,lead)
            e.strip(P(x+s*width*0.34,y+0.012),P(x,y+height*0.71),z+0.04,0.035,stone)
        }
    }
    func pier(_ x:Double,_ width:Double,_ y:Double,_ paint:Int) {
        f.box(x,0.052,width,0.256,-0.27,y,paint)
        f.box(x,0.076,width+0.041,0.294,-0.2,0.47,charcoal)
        f.box(x,0.095,width+0.077,0.29,y-0.23,y,paint)
    }
    // A deep, glazed display with a second row behind the window. Keep
    // shelves, top lights and price rails distinct in the reflection.
    func display(_ x:Double,_ width:Double,_ top:Double,_ paint:Int,_ style:Int=0,_ index:Int?=nil) {
        let door=style==1, low=door ? 0.176:0.56
        let rear=door ? -1.84:-1.16
        f.box(x,0.025,width,0.27,-0.29,low,door ? stone:charcoal)
        f.panel(x,rear,width,low,top,0x282624)
        f.box(x,rear/2,width,-rear,low-0.05,low+0.012,0x756f63)
        f.box(x,rear/2,width,-rear,top-0.02,top,0xb7ae9c)
        for s in [-1.0,1.0] {
            let side=x+s*width/2
            f.m.wall(f.point(side,rear),f.point(side,0.14),low,top,0x564f45)
            f.box(side,0.129,0.054,0.16,low,top,paint)
        }
        let count=max(1,Int((width+0.21)/1.03)), pitch=width/Double(count)
        for i in 0..<count {
            let left=x-width/2+Double(i)*pitch
            if i>0 {f.box(left,0.147,0.043,0.064,low,top,paint)}
            world.glazing.pane(index ?? probe,f,left+pitch/2,pitch-0.03,low+0.02,top-0.03)
        }
        f.box(x,-0.65,width*0.76,0.094,top-0.061,top-0.018,0xffefc6)
        if door {
            for s in [-1.0,1.0] {
                f.box(x+s*0.053,0.21,0.028,0.07,0.86,1.48,0xb9b9af)
                f.box(x+s*width*0.24,0.19,width*0.46,0.02,1.07,1.104,0xceccc2)
            }
            f.box(x,0.09,width,0.22,top-0.17,top,0x5b5751)
            f.box(x,-0.58,width*0.96,1.03,low+0.012,low+0.021,0x373534)
            return
        }
        if style==2 {
            f.panel(x,0.013,width,low,top,0x91a0a4)
            f.panel(x,0.045,width*0.69,low+0.13,top-0.19,0xe0dcd2)
            for i in -1...1 {f.panel(x,0.048,width*0.52,1.48+Double(i)*0.188,1.55+Double(i)*0.188,0x687889)}
            return
        }
        let palette=[0xdb9a3e,0x964934,0x829342,0xdedbc0,0x668292,0xa7844b,0x9b3636]
        for j in 0..<3 {
            let y=low+0.22+Double(j)*0.39
            f.box(x,-0.59,width,0.57,y,y+0.046,0x918471)
            f.panel(x,-0.293,width,y+0.021,y+0.053,0xf2e5b7)
            let cols=max(3,Int(width/0.18))
            for k in 0..<cols {
                let col=Double(k)+0.5, centre=x+width*(col/Double(cols)-0.5)
                let seed=Int(abs(x*11))+j*9+k/3
                f.box(centre,-0.47,0.135,0.185,y+0.046,y+0.21+Double(seed%3)*0.043,palette[seed%7])
                f.panel(centre,-0.375,0.119,y+0.114,y+0.159,white)
            }
        }
    }
    func blade(_ x:Double,_ y:Double,_ tint:Int,_ name:String,_ sub:String) {
        f.box(x,0.54,0.04,1.13,y+0.48,y+0.53,charcoal)
        f.box(x,0.694,0.076,0.805,y-0.28,y+0.4,tint)
        f.box(x,0.694,0.083,0.81,y-0.28,y-0.107,white)
        for s in [-1.0,1.0] {
            let side=Front(f.m,f.point(x,0.694),f.n*s)
            side.sign(name,0.73,0.16,0.045,y+0.15,white)
            side.sign(sub,0.49,0.11,0.046,y-0.194,tint)
        }
    }
    // Small illustrated produce panels on the inside of the shop glass.
    // The positions jitter within staggered rows to avoid repeated stripes.
    func produce(_ x:Double,_ width:Double,_ low:Double,_ top:Double,_ mixed:Bool) {
        let cols=max(2,Int(width/0.293)), rows=max(2,Int((top-low)/0.28))
        let step=width/Double(cols), rise=(top-low)/Double(rows)
        let palette=mixed ? [0xde722d,0xc33924,0xce9534,0x85402e,0x97a03a]:[0xd03622,0xb6241e,0xa63721,0xe4492d]
        f.panel(x,0.086,width,low,top,mixed ? 0x422f28:0x17493d)
        for j in 0..<rows {
            for i in 0..<cols {
                let key=Double(i*31+j*19)+x
                let t=Double(i)+0.5+(j%2==0 ? -0.084:0.084)
                let a=x-width/2+(t+0.094*sin(key*3.23))*step
                let b=low+(Double(j)+0.5+0.122*cos(key*6.67))*rise
                let z=0.092+Double((i%2)+2*(j%2))*0.012
                let r=min(step,rise)*(0.392+0.097*cos(key*0.49))
                let paint=palette[Int(abs(5317*sin(key*1.684)))%palette.count]
                f.circle(a,z,b,r,0x642923)
                f.circle(a-r*0.072,z+0.002,b+r*0.071,r*0.89,paint)
                f.circle(a-r*0.44,z+0.004,b+r*0.27,r*0.143,mixed ? 0xe7be68:0xf38b64)
                for k in 0..<4 {
                    let theta=Double(k)*1.57+key
                    let mid=P(a+r*0.12,b+r*0.53)
                    let leaf=P(cos(theta),sin(theta))*r*0.62
                    e.strip(mid,mid+leaf,z+0.006,0.026,k%2==0 ? 0x769439:0x456836)
                }
            }
        }
    }
    func grocer(_ h:Double,_ left:Bool) {
        let half=w/2, top=2.52, roof=left ? h:h+1.52
        let paint=0xe9e5d9
        f.panel(0,0.011,w,2.52,roof,paint)
        f.box(0,0.07,w,0.26,top,3.54,white)
        f.box(0,0.084,w,0.26,3.51,3.61,charcoal)
        f.box(0,0.14,w,0.22,top-0.043,top+0.011,0x9b9083)
        f.sign("Sainsbury’s",w*0.56,0.68,0.223,3.043,0xdd601d)
        for s in [-1.0,1.0] {
            f.box(s*1.41,0.39,0.041,0.43,3.548,3.58,0xbcb8ae)
            pier(s*(half-0.144),0.288,top,white)
        }
        f.box(0,0.61,4.42,0.073,3.513,3.584,0xcac6b9)
        f.box(0,0.07,w+0.083,0.24,roof-0.106,roof+0.03,charcoal)
        e.downpipe(half-0.089,0.104,roof)
        func casement(_ x:Double,_ z:Double,_ width:Double,_ low:Double,_ high:Double,_ panes:Int) {
            f.box(x,z/2,width+0.12,z+0.056,low-0.094,high+0.13,0xddd4c6)
            e.window(x,z+0.045,width,low,high,panes,1,white,white)
            f.box(x,z+0.105,width,0.05,high-0.43,high-0.375,white)
        }
        if left {
            // The broad centre light projects from the roughcast wall.
            for x in [-1.0775,1.0775] {casement(x,0.44,2.155,3.87,5.75,3)}
            band(0,4.49,5.85,0.56,white)
            f.box(0,0.25,4.47,0.55,3.64,3.795,0x514138)
            for s in [-1.0,1.0] {
                casement(s*3.64,0.056,1.18,3.83,5.41,2)
                let x=s*2.35
                f.box(x,-1.27,1.57,1.68,h+0.16,h+1.58,ivory)
                let face=Front(f.m,f.point(x,-0.424),f.u)
                Elevation(f:face,world:world,probe:view).window(0,0.026,1.2,h+0.34,h+1.435,2,2,white)
                f.box(x,-1.26,1.82,1.97,h+1.55,h+1.683,lead)
            }
            f.box(-3.65,-0.36,1.39,0.72,-0.12,top,0xbeb9ab)
            display(-1.92,1.91,top,white,2)
            display(0.52,2.52,top,0x6a6860,1)
            display(3.21,2.24,top,white,2)
            produce(-1.92,1.79,0.57,2.47,true)
            produce(3.21,2.13,0.57,2.47,true)
            for x in [-3.02,-0.84,1.93] {pier(x,0.225,top,white)}
            blade(-half+0.14,2.81,0xd96121,"Sainsbury’s","Thame")
        } else {
            for s in [-1.0,1.0] {
                casement(2.84*s,0.044,2.25,3.77,5.19,3)
                casement(2.84*s,0.053,1.19,6.31,7.53,2)
                display(s*2.41,4.47,top,0x837b70)
            }
            pier(0,0.305,top,white)
            blade(half-0.22,2.81,0xd96121,"Sainsbury’s","Thame")
            f.panel(half-0.51,0.034,0.32,5.74,5.95,0x344354)
            e.chimney(half-0.32,-2.36,roof-0.23,roof+1.98,2)
            let start=f.m.vert.count
            bracket(half-0.86,5.97)
            world.grocerBracket=CornerPart(f.m,start,.metal)
        }
    }
    // Depth along the cantilever and rise above the main bar, in metres.
    // The pair of floral crests and the pendant scroll are visible in
    // the council's 2018 view looking up towards the adjoining oriels.
    func bracket(_ x:Double,_ y:Double) {
        let iron=0x29272a
        func point(_ p:P,_ across:Double=0)->V {pt(x+across,p.x,y+p.y)}
        func bar(_ a:P,_ b:P,_ radius:Double=0.012) {
            f.rod(point(a),point(b),radius,iron,6)
        }
        // Sweep rectangular strip along the centreline. Adjacent spans
        // share their end section even on the inside of a tight curl.
        func forge(_ path:[P],_ width:Double=0.018) {
            func section(_ i:Int)->[V] {
                let t=normalize(path[min(i+1,path.count-1)]-path[max(0,i-1)])
                let d=P(-t.y,t.x)*(width/2)
                let p=path[i]
                return [point(p-d,-0.012),point(p+d,-0.012),point(p+d,0.012),point(p-d,0.012)]
            }
            var prev=section(0)
            f.m.quad(prev[3],prev[2],prev[1],prev[0],iron)
            for i in 1..<path.count {
                let next=section(i)
                for j in 0..<4 {
                    let k=(j+1)%4
                    f.m.quad(prev[j],prev[k],next[k],next[j],iron)
                }
                prev=next
            }
            f.m.quad(prev[0],prev[1],prev[2],prev[3],iron)
        }
        func curl(_ start:P,_ tangent:P,_ radius:Double,_ hand:Double) {
            let normal=P(-tangent.y,tangent.x)*hand
            var path=[P]()
            for i in 0...28 {
                let a=Double(i)*0.292
                let r=radius*exp(-0.215*a)
                path.append(start+normal*(radius-r*cos(a))+tangent*(r*sin(a)))
            }
            forge(path)
        }
        func lance(_ root:P,_ tip:P) {
            let axis=normalize(tip-root), side=P(-axis.y,axis.x)
            let mid=root+(tip-root)*0.37
            let rim=[point(mid+side*0.032),point(mid,0.023),point(mid-side*0.032),point(mid,-0.023)]
            for j in 0..<4 {
                let a=rim[j], b=rim[(j+1)%4]
                f.m.tri(point(root),a,b,iron)
                f.m.tri(point(tip),b,a,iron)
            }
        }
        func flower(_ base:P,_ height:Double) {
            let stem=base+P(0,height)
            bar(base,stem)
            lance(stem,stem+P(0,0.128))
            for s in [-1.0,1.0] {
                let bud=stem+P(s*0.119,0.04)
                let joint=base+P(0,height*0.54)
                forge([joint,joint+P(s*0.046,0.079),bud])
                curl(bud,P(s,0),0.076,-s)
                let end=base+P(0.167*s,0)
                forge([joint,joint+P(0.059*s,-0.072),end])
                curl(end,P(s,0),0.071,s)
            }
        }
        for h in [-0.59,0,1.43] {
            f.box(x,0.032,0.079,0.055,y+h-0.058,y+h+0.058,iron)
        }
        bar(P(0,0),P(2.35,0),0.024)
        bar(P(0,-0.59),P(1.05,0))
        bar(P(0,1.43),P(1.83,0),0.017)
        lance(P(2.32,0),P(2.48,0))
        // Large ring tangent to the brace and the bottom rail.
        let centre=P(1.03,0.274)
        var hoop=[P]()
        for i in 0...48 {
            let a=Double(i)*Double.pi/24
            hoop.append(centre+P(cos(a),sin(a))*centre.y)
        }
        forge(hoop,0.024)
        for s in [-1.0,1.0] {
            // The opposed volutes leave a strip of sky between each
            // pair and the central spear, even at a grazing angle.
            let start=centre+P(s*0.109,0)
            bar(centre,start,0.009)
            curl(start,P(s,0),0.098,s)
            curl(start,P(s,0),0.098,-s)
        }
        bar(P(1.03,0),P(1.03,0.372),0.009)
        lance(P(1.03,0.365),P(1.03,0.482))
        flower(P(1.48,0.274),0.245)
        flower(P(2.028,0),0.251)
        curl(P(2.22,0),P(1,0),0.105,-1)
        for z in [1.03,1.83,2.32] {
            f.box(x,z,0.065,0.039,y-0.036,y+0.036,0x423e3d)
        }
    }
    // Ground floor at 1–3 High Street. The five lights alternate narrow
    // display cases with round-headed windows. The door is offset in the arch.
    func office() {
        let buff=0xc39d69, base=0xa98b65, dark=0x392e24
        let first = -w/2, entrance=2.56
        func part(_ kind:SurfaceKind,_ draw:()->Void) {
            let start=f.m.vert.count
            draw()
            world.officeParts.append(CornerPart(f.m,start,kind))
        }
        func pane(_ x:Double,_ z:Double,_ width:Double,_ low:Double,_ high:Double) {
            let face=Front(f.m,f.point(0,z-0.174),f.u)
            world.glazing.pane(probe,face,x,width,low,high,lowGlare:true)
            let a=pt(x-width/2,z,low+f.m.offset), b=pt(x+width/2,z,low+f.m.offset)
            world.officeParts.append(CornerPart(glassFrom:a,to:b,height:high-low))
        }
        let lights=[(-3.26,0.54),(-2.31,1.04),(-1.35,0.55),(-0.385,1.06),(0.605,0.61)]
        part(.stone) {
            f.box(-1.11,0.067,w-2.22,0.259,-0.23,1.31,buff)
            f.box(-1.11,0.199,w-2.22,0.037,-0.22,0.495,base)
            f.box(-1.11,0.208,w-2.22,0.053,0.474,0.513,stone)
            f.box(-1.21,0.154,5.39,0.211,1.228,1.322,buff)
            f.box(-1.21,0.178,5.39,0.209,1.322,1.364,ivory)
            var left=first
            for (x,width) in lights {
                let edge=x-width/2
                f.box((left+edge)/2,0.06,edge-left,0.326,1.30,3.16,buff)
                left=x+width/2
            }
            f.box((left+1.65)/2,0.051,1.65-left,0.32,-0.22,3.19,buff)
            f.box((3.47-first)/2,0.044,-first-3.47,0.33,-0.22,3.19,buff)
            f.box(-1.11,0.057,w-2.22,0.29,2.994,3.238,buff)
            f.box(entrance,0.02,2.06,0.21,3.035,3.23,buff)
            // Individual wedge stones and the barrel soffit of the recess.
            for i in 0..<24 {
                func arc(_ t:Double,_ dr:Double,_ z:Double)->V {
                    let a=t*Double.pi/24
                    return pt(entrance+(0.91+dr)*cos(a),z,2.19+(0.853+dr)*sin(a))
                }
                let j=Double(i)
                let a=arc(j,0,0.15), b=arc(j+1,0,0.15)
                f.m.quad(a,b,V(b.x,3.16,b.z),V(a.x,3.16,a.z),buff)
                f.m.quad(a,b,arc(j+1,0,-0.67),arc(j,0,-0.67),stone)
                let r=j+0.013, s=j+0.987
                f.m.quad(arc(r,0,0.219),arc(s,0,0.219),arc(s,0.141,0.219),arc(r,0.141,0.219),i%3==0 ? base:buff)
                f.m.quad(arc(r,0,0.219),arc(s,0,0.219),b,a,base)
            }
        }
        for (x,width) in lights {
            let wide=width>0.8
            f.panel(x,-0.032,width+0.02,1.31,3.015,0x211c23)
            if wide {
                // A frosted band obscures the lower half of the two offices.
                f.panel(x,0.012,width,1.36,1.942,0x9b9b8e)
                for i in 0..<4 {
                    let y=1.433+Double(i)*0.064
                    f.panel(x,0.017,width,y,y+0.01,0xd3cfc0)
                }
                f.panel(x,0.021,width,2.257,2.328,0x685346)
            } else {
                for i in 0...1 {
                    let y=1.46+Double(i)*0.441
                    f.panel(x,0.062,width*0.57,y,y+0.353,0x55483b)
                    f.panel(x,0.065,width*0.51,y+0.018,y+0.335,i==0 ? 0xddd4bd:0xb6afa4)
                    f.panel(x,0.069,width*0.38,y+0.213,y+0.301,0x555458)
                    for j in 0..<4 {
                        let bottom=y+0.071+Double(j)*0.031
                        f.panel(x,0.071,width*0.35,bottom,bottom+0.009,0x635a59)
                    }
                }
            }
            pane(x,0.174,width,1.34,3.002)
            part(.wood) {
                for sign in [-1.0,1.0] {
                    f.box(x+sign*(width/2-0.022),0.178,0.045,0.064,1.347,3.018,wide ? white:ivory)
                }
                f.box(x,0.176,width,0.08,1.35,1.395,white)
                f.box(x,0.177,width,0.071,2.97,3.012,dark)
                if wide {
                    f.arch(x,0.212,2.554,width/2-0.066,0.41,0.061,buff)
                    f.box(x,0.184,width,0.052,2.252,2.289,stone)
                } else {
                    f.box(x,0.183,width,0.069,2.376,2.438,white)
                    f.box(x,0.197,width,0.071,2.445,2.556,buff)
                    f.box(x,0.174,width,0.041,2.562,2.601,ivory)
                }
            }
        }
        part(.metal) {
            // Recessed grille, brass nameplate and the blue triangular bell box.
            f.panel(-0.29,0.223,0.573,0.202,0.457,0x201e20)
            for i in 0..<5 {f.box(-0.506+Double(i)*0.108,0.235,0.034,0.031,0.211,0.457,stone)}
            f.box(-0.29,0.24,0.615,0.074,0.45,0.484,base)
            f.box(1.075,0.229,0.577,0.044,0.884,1.134,0x765633)
            f.box(1.075,0.252,0.526,0.008,0.908,1.112,0x624528)
            for s in [-1.0,1.0] {for t in [-1.0,1.0] {f.circle(1.075+s*0.261,0.258,1.01+t*0.102,0.009,ivory)}}
            f.sign("LIGHTFOOTS",0.47,0.08,0.26,1.024,0xf1d599,1.075)
            f.sign("S O L I C I T O R S",0.32,0.037,0.26,0.958,0xe2c194,1.075)
            let x=1.795, bay=0.624
            f.box(x,bay+0.097,0.36,0.17,3.525,3.595,0x222836)
            let shape=[P(x-0.18,3.584),P(x+0.18,3.584),P(x,3.895)]
            for j in 0..<3 {
                let a=shape[j], b=shape[(j+1)%3]
                f.m.quad(pt(a.x,bay+0.015,a.y),pt(b.x,bay+0.015,b.y),pt(b.x,bay+0.18,b.y),pt(a.x,bay+0.18,a.y),0x182b6d)
            }
            f.m.tri(pt(x-0.18,bay+0.18,3.584),pt(x,bay+0.18,3.895),pt(x+0.18,bay+0.18,3.584),0x2257c7)
            f.panel(x,bay+0.182,0.214,3.615,3.641,0x779be7)
        }
        let door=2.304
        part(.wood) {
            f.box(entrance,-0.609,1.76,0.066,0.23,2.414,white)
            f.box(door,-0.553,0.964,0.064,0.268,2.31,ivory)
            for (low,top) in [(0.498,0.968),(1.182,2.12)] {
                f.box(door,-0.514,0.672,0.035,low-0.044,top+0.044,white)
                f.panel(door,-0.493,0.593,low,top,0x372f23)
                f.panel(door,-0.49,0.548,low+0.023,top-0.023,0x494435)
                pane(door,-0.484,0.595,low,top)
            }
            f.box(door,-0.505,0.937,0.038,1,1.15,white)
        }
        part(.metal) {
            f.box(1.912,-0.481,0.124,0.027,0.974,1.368,0x34363a)
            for y in [1.01,1.33] {f.box(1.912,-0.439,0.043,0.079,y,y+0.027,0xad9776)}
            f.box(1.912,-0.398,0.033,0.031,1.01,1.357,0xd1b47e)
            f.box(door,-0.511,0.928,0.023,0.268,0.37,0x777375)
        }
    }
    func oriels(_ h:Double) {
        let entrance=2.56
        f.panel(0,0.008,w,3.15,h,ivory)
        office()
        band(0,w,3.23,0.48,white)
        pediment(0,0.573,1.55,3.35,0.57)
        for x in [-1.97,1.97] {
            let corners=[P(x-1.6,0.009),P(x-1.124,0.624),P(x+1.124,0.624),P(x+1.6,0.009)]
            for i in 0..<3 {
                let a=f.point(corners[i].x,corners[i].y), b=f.point(corners[i+1].x,corners[i+1].y)
                let face=Front(f.m,(a+b)/2,b-a), width=distance(a,b)
                let idx=i==1 ? view:world.residential.register(Front(f.m,face.point(0,0.48),face.u),5.18,"high/oriel/\(x)/\(i)")
                let joinery=Elevation(f:face,world:world,probe:idx)
                for (low,top) in [(4.18,5.93),(7.13,8.52)] {
                    for k in (i==1 ? [-1,0,1]:[0]) {
                        let mid=Double(k)*0.719, wide=i==1 && k==0
                        let span=wide ? 0.794:0.483
                        joinery.window(mid,0.039,span,low,top,1,1,white)
                        face.box(mid,0.121,span,0.042,top-0.448,top-0.389,white)
                        if wide {face.arch(mid,0.147,top-0.427,0.347,0.39,0.071,ivory)}
                    }
                }
                for y in [4.015,6.095,6.957,h-0.18] {
                    face.box(0,0.052,width+0.055,0.151,y-0.059,y+0.038,white)
                }
            }
            pediment(x,0.697,2.45,6.114,0.606)
            e.chimney(x*1.72,-2.14,h-0.06,h+1.466,2)
        }
        band(0,w,h-0.1,0.73,white)
        e.downpipe(-w/2+0.087,0.196,h)
        world.parkMesh(f.origin,f.u){g in
            g.box(entrance,-0.719,1.91,0.163,0.12,3.09,0x695f55)
            g.box(entrance,-0.287,1.93,0.98,0,0.227,stone)
            for s in [-1.0,1.0] {
                g.box(entrance+s*0.971,-0.262,0.119,0.85,0,2.21,stone)
                let x=s*1.97, l=g.point(x-1.6,0), a=g.point(x-1.124,0.624)
                let b=g.point(x+1.124,0.624), r=g.point(x+1.6,0)
                for (p,q) in [(l,a),(a,b),(b,r)] {g.m.wall(p,q,3.31,h,0xf2e9d7)}
                g.m.quad(v(l,3.31),v(a,3.31),v(b,3.31),v(r,3.31),stone)
            }
        }
    }
    func cashpoint(_ x:Double,_ z:Double) {
        f.box(x,z,0.94,0.13,0.68,2.047,0x232328)
        f.sign("CASH",0.59,0.121,z+0.069,1.857,white,x)
        f.panel(x,z+0.071,0.81,0.817,1.714,0x858480)
        f.panel(x-0.093,z+0.076,0.453,1.166,1.494,0x293d54)
        f.box(x+0.264,z+0.106,0.187,0.077,1.297,1.369,0x6ab468)
        f.box(x-0.088,z+0.115,0.373,0.13,1.043,1.084,0x454246)
        f.box(x-0.088,z+0.092,0.389,0.07,0.904,0.985,charcoal)
    }
    func daily(_ h:Double) {
        let green=0x164537, red=0xb52431
        f.panel(0,0.011,w,3.42,h,white)
        for i in -2...2 {e.window(Double(i)*2.437,0.046,0.986,3.971,5.849,3,6,white)}
        band(0,w,3.643,0.21,ivory)
        f.box(0,0.069,w,0.22,h-0.117,h,charcoal)
        f.box(-0.31,0.037,w-0.62,0.28,2.692,3.555,green)
        f.box(-4.42,0.156,1.58,0.126,2.692,3.555,red)
        f.box(-2.89,0.161,1.48,0.114,2.692,3.555,0x782637)
        f.sign("POST",1.01,0.251,0.23,3.283,white,-4.42)
        f.sign("OFFICE",1.18,0.238,0.23,2.972,white,-4.42)
        f.sign("COSTA",1.216,0.229,0.23,3.198,white,-2.89)
        f.sign("COFFEE",0.883,0.115,0.23,2.934,white,-2.89)
        f.m.quad(pt(0.69,0.204,2.692),pt(1.42,0.204,3.555),pt(5.17,0.204,3.555),pt(5.17,0.204,2.692),white)
        f.sign("Morrisons",2.3,0.424,0.226,3.141,green,2.665)
        f.sign("Daily",1.01,0.39,0.226,3.141,0xcd8c33,4.418)
        f.box(-4.332,0.017,1.989,0.21,-0.24,2.72,green)
        cashpoint(-4.37,0.176)
        for (x,width) in [(-2.421,1.81),(-0.589,1.813),(2.817,1.504),(4.415,1.601)] {
            display(x,width,2.71,0x807d72)
            f.panel(x,0.203,width,2.231,2.71,green)
        }
        display(1.191,1.689,2.71,0x807d72,1)
        for s in [-1.0,1.0] {pier(s*(w/2-0.15),0.326,3.56,white)}
        blade(-5.257,3.004,red,"POST","OFFICE")
        produce(-0.61,1.71,0.585,1.55,false)
        produce(4.02,0.871,0.576,2.664,false)
        f.panel(4.845,0.115,0.611,0.58,2.66,green)
        f.panel(4.845,0.124,0.485,0.773,2.32,white)
        for j in 0..<7 {
            let y=1.008+Double(j)*0.164
            f.panel(4.845,0.137,0.36,y,y+0.056,j==5 ? red:green)
        }

    }
    func chemist(_ h:Double) {
        let blue=0x203e84, red=0xb97861
        let other=world.glazing.register(Front(f.m,f.point(3.1,0),f.u),1.53,"Boots")
        let upper=world.residential.register(Front(f.m,f.point(3,0.5),f.u),5.73,"high/pharmacy/right")
        f.panel(0,0.012,w,3.54,h,0x947968)
        for i in -2...2 {
            let x=Double(i)*2.527
            let frame=Elevation(f:f,world:world,probe:i>0 ? upper:view)
            for (lo,hi) in [(4.075,6.122),(6.994,8.843)] {
                f.panel(x,0.027,1.51,lo-0.032,hi+0.244,red)
                if i==0 {
                    f.panel(x,0.033,1.084,lo,hi,0x947968)
                    f.box(x,0.067,1.484,0.19,lo-0.081,lo+0.047,white)
                } else {frame.window(x,0.063,1.175,lo,hi,3,6,white)}
            }
        }
        for i in -3...2 {
            let x=(Double(i)+0.5)*2.527
            f.box(x,0.041,0.231,0.186,3.583,h-0.13,red)
            f.box(x,0.068,0.329,0.22,h-0.379,h-0.19,stone)
        }
        band(0,w,h-0.11,0.32,stone)
        e.chimney(-w/2+0.414,-3.87,h-0.083,h+2.688,3)
        f.box(0,0.054,w,0.29,2.733,3.714,blue)
        for y in [2.763,3.69] {f.box(0,0.104,w,0.267,y-0.046,y+0.022,charcoal)}
        for s in [-1.0,1.0] {
            f.sign(s>0 ? "beauty":"pharmacy",1.77,0.316,0.236,3.234,white,s*2.731)
            let x=s*5.61
            for (size,z,tint) in [(0.622,0.23,0x50ac83),(0.425,0.244,white)] {
                f.panel(x,z,size,3.226-size/6,3.226+size/6,tint)
                f.panel(x,z,size/3,3.226-size/2,3.226+size/2,tint)
            }
            e.downpipe(s*(w/2-0.074),0.14,h)
        }
        f.sign("Boots",1.231,0.466,0.23,3.225,white)
        blade(0,4.876,blue,"Boots","pharmacy")
        for (x,width) in [(-6.377,0.696),(-1.872,1.11),(1.855,1.048),(6.397,0.67)] {
            f.box(x,0.012,width,0.231,-0.23,2.748,red)
        }
        for (x,width,style) in [(-5.058,1.953,0),(-3.248,1.677,1),(0,2.655,2),(3.304,1.835,1),(5.143,1.86,0)] {
            display(x,width,2.741,blue,style,x>0 ? other:probe)
            f.box(x,0.197,width,0.063,2.316,2.395,blue)
            f.panel(x,0.192,width,2.395,2.717,white)
        }
        cashpoint(0,0.228)
    }
}
