import Foundation
import simd

/// The estates south of Jane Morbey Road and Wenman Road, built from about 2010
/// to 2020. The game had only distant scenery here: plain blocks, and few roads.
/// SouthEstateData has a rectangle for every house and garage, and the ground
/// around them. This file draws them. See notes/SouthEstate.md for what is
/// measured, what was seen and what is guessed.
enum SouthEstate {
    typealias Plot=YouensDrive.Plot
    static let white=0xeeeae0, first=9700000000

    // MARK: Reading the data

    static func numbers(_ s:String)->[Double] {s.split(whereSeparator:{$0==" " || $0=="\n"}).map{Double($0)!}}
    static func points(_ a:[Double])->[P] {(0..<a.count/2).map {(i:Int)->P in P(a[i*2],a[i*2+1])}}
    static let land=SouthEstateData.land.map{points(numbers($0))}
    static func holds(_ p:P)->Bool {p.x>40 && p.x<1040 && p.y>820 && p.y<1295 && land.contains{thame_export.inside(p,$0)}}

    /// Ground for the bike: the estate, and the verges that join it to the town.
    static let reach=SouthEstateData.open.map{points(numbers($0))}
    static func opens(_ p:P)->Bool {p.x>20 && p.x<1080 && p.y>780 && p.y<1330 && reach.contains{thame_export.inside(p,$0)}}

    struct House {
        let id:Int, kind:Character, middle:P, width,depth:Double, n:P, wall,tile:Int, upper:Int?, homes,gables:Int, doors:[Double], seed:Int
        /// From the left end as seen from the street, and out from the front.
        func at(_ x:Double,_ z:Double)->P {middle+P(n.y,-n.x)*(x-width/2)+n*(z+depth/2)}
        var plan:[P] {[at(0,0),at(width,0),at(width,-depth),at(0,-depth)]}
    }
    static let houses:[House]=SouthEstateData.houses.split(separator:"\n").enumerated().map {i,line in
        let t=line.split(separator:" "), d=t.dropFirst().prefix(5).map{Double($0)!}, a=d[4] * .pi/180
        return House(id:first+i,kind:t[0].first!,middle:P(d[0],d[1]),width:d[2],depth:d[3],n:P(cos(a),sin(a)),wall:Int(t[6],radix:16)!,tile:Int(t[7],radix:16)!,
                     upper:Int(t[8],radix:16),homes:Int(t[9])!,gables:Int(t[10])!,doors:t[11]=="-" ? []:t[11].split(separator:",").map{Double($0)!},seed:Int(t[12])!)
    }

    // MARK: Joining the town

    /// The scenery that these houses replace.
    static func owns(_ roof:[[V]])->Bool {
        var c=P.zero
        for t in roof {for v in t {c+=P(v.x,v.z)}}
        return holds(c/Double(roof.count*3))
    }
    static func add(_ town:inout Town) {
        for line in SouthEstateData.roads.split(separator:"\n") {
            let t=line.split(separator:";").map(String.init), p=points(numbers(t[2])), m=LocalStreets.along(p,2)[1]
            if town.roads.contains(where:{$0.width>3 && distance(LocalStreets.nearest($0.points,m),m)<2}) {continue}
            town.roads.append(Road(name:t[0].trimmingCharacters(in:.whitespaces),points:p,width:Double(t[1])!,grass:nil,fittedFootway:nil,pavedPath:nil,parkWalk:nil))
        }
    }
    static func fit(_ survey:inout Survey) {
        for h in houses {survey.buildings.append(Building(id:h.id,name:"",points:h.plan,height:h.kind=="G" ? 2.5:5))}
        for i in survey.trees.indices.reversed() where !keeps(P(survey.trees[i].x,survey.trees[i].y)) {
            survey.trees.remove(at:i);survey.radii.remove(at:i);survey.crowns.remove(at:i)
        }
        for (i,p) in points(numbers(SouthEstateData.trees)).enumerated() where !survey.trees.contains(where:{distance(P($0.x,$0.y),p)<5}) {
            survey.trees.append(V(p.x,p.y,5.2+Double(i*7%6)*0.45));survey.radii.append(1.45+Double(i*3%5)*0.14);survey.crowns.append([])
        }
    }
    /// Newly planted, with a clear stem below the crown.
    static let young=Set(points(numbers(SouthEstateData.trees)))
    /// These houses are drawn whole, with their own paths and drives.
    static func clear(_ fronts:inout [Int:Home]) {for h in houses {fronts[h.id]=nil}}
    static let solid:[[P]]=houses.map(\.plan)+[SouthEstateData.road,SouthEstateData.lane,SouthEstateData.drive].flatMap(triangles)
    /// Whether a tree in the older data can stay: not in a house, nor on a road or right beside it.
    static func keeps(_ p:P)->Bool {
        guard opens(p) else {return true}
        let built=houses.contains {(h:House)->Bool in
            let d:P=p-h.middle, across:Double=abs(dot(d,P(h.n.y,-h.n.x))), out:Double=abs(dot(d,h.n))
            return across<h.width/2+1.2 && out<h.depth/2+1.2
        }
        if built {return false}
        // The crown and the lower branches reach over a road that is this close.
        return ![P(0,0),P(1.8,0),P(-1.8,0),P(0,1.8),P(0,-1.8)].contains {(d:P)->Bool in solid.contains{thame_export.inside(p+d,$0)}}
    }
    static func triangles(_ s:String)->[[P]] {
        let p=points(numbers(s))
        return (0..<p.count/3).map {(i:Int)->[P] in Array(p[i*3..<i*3+3])}
    }
    static let hedges=TownHedges.read(SouthEstateData.hedges,false)
    static let plants:[World.Verge]=hedges.flatMap {row->[World.Verge] in
        var all=[World.Verge]()
        TownHedges.steps(row,row.radius<0.6 ? 1.5:2.4) {p,u,run in all.append(World.Verge([p.x,p.y,TownHedges.top(row,p),row.radius,u.x,u.y],alongScale:max(0.5,run*0.56)))}
        return all
    }

    // MARK: Ground

    static func ground(_ w:World) {
        let asphalt=0x505054
        // The barn in the field to the south comes from the distant scenery, which does not stop the bike.
        let barn=[P(536.6,1102.0),P(542.4,1103.2),P(540.2,1111.2),P(534.2,1108.2)]
        for i in 0..<4 {w.barrier(barn[i],barn[(i+1)%4],0.15)}
        for (s,h,tint,kind) in [(SouthEstateData.road,0.05,asphalt,SurfaceKind.asphalt),(SouthEstateData.lane,0.05,0x98675a,.stone),(SouthEstateData.walk,0.115,0x797977,.asphalt),
                                (SouthEstateData.kerb,0.121,0x9c9486,.stone),(SouthEstateData.drive,0.056,0x98675a,.stone),(SouthEstateData.path,0.06,0xaba18e,.stone),(SouthEstateData.foot,0.045,0x88847e,.asphalt)] {
            for t in triangles(s) {pave(w,t,h,tint,kind)}
        }
        let f=numbers(SouthEstateData.fences)
        for i in stride(from:0,to:f.count,by:5) {fence(w,P(f[i],f[i+1]),P(f[i+2],f[i+3]),f[i+4]>0)}
        for row in hedges {
            for (a,b) in zip(row.points,row.points.dropFirst()) where distance(a,b)>0.05 {w.barrier(a,b,row.radius*0.4)}
            TownHedges.steps(row,3) {p,u,run in
                let ends=[-0.5,0.5].map{w.survey.height(p+u*run*$0)-w.survey.height(p)}
                w.parkMesh(p,u,material:.grass) {$0.box(0,0,run+0.05,row.radius*(row.radius<0.6 ? 1.1:0.36),ends.min()!-0.2,TownHedges.top(row,p)*(row.radius<0.6 ? 0.84:0.68),0x35452a)}
                w.tile(p).offset=0
            }
        }
        let l=numbers(SouthEstateData.lamps)
        for i in stride(from:0,to:l.count,by:4) {lamp(w,P(l[i],l[i+1]),P(l[i+2],l[i+3]))}
        let c=numbers(SouthEstateData.cars)
        for i in stride(from:0,to:c.count,by:4) {w.kerbSites.append(KerbCar.Site(p:P(c[i],c[i+1]),u:P(c[i+2],c[i+3])*(i%3==1 ? -1:1),shape:(i/4*2+1)%3))}
    }
    /// LocalStreets.pave stops at the edge of the older ground survey. The
    /// estate goes 150 m beyond it.
    static func pave(_ w:World,_ poly:[P],_ h:Double,_ tint:Int,_ kind:SurfaceKind) {
        var t=poly
        let c=(t[1].x-t[0].x)*(t[2].y-t[0].y)-(t[1].y-t[0].y)*(t[2].x-t[0].x)
        if abs(c)<1e-4 {return}
        if c>0 {t.swapAt(1,2)}
        w.surface(t,h,tint,extended:true)
        let g=[t[0],t[2],t[1]], lo=PKey(floor(t.reduce(t[0],simd_min)/8)), hi=PKey(floor(t.reduce(t[0],simd_max)/8))
        for x in lo.x...hi.x {for y in lo.y...hi.y {w.streetGrid[PKey(x,y),default:[]].insert((g,h,kind),at:0)}}
    }
    static func fence(_ w:World,_ a:P,_ b:P,_ brick:Bool) {
        let n=max(1,Int((distance(a,b)/4).rounded()))
        w.barrier(a,b,0.05)
        for i in 0..<n {
            let p=a+(b-a)*(Double(i)/Double(n)), q=a+(b-a)*(Double(i+1)/Double(n)), m=w.tile(p), l=distance(p,q)
            m.offset=w.survey.height((p+q)/2)
            let f=Front(m,(p+q)/2,q-p), shade=[0x7a5f48,0x85684f,0x6f5743][(i+Int(abs(p.x)))%3]
            if brick {f.box(0,0,l+0.02,0.22,-0.3,1.72,0x9a583f);f.box(0,0,l+0.02,0.27,1.72,1.79,0x84503f)}
            else {f.box(0,0,l,0.05,-0.2,1.74,shade);f.box(l/2,0,0.1,0.1,-0.2,1.82,0x5f4a39);f.box(0,0,l,0.09,1.74,1.78,0x5f4a39)}
            m.offset=0
        }
    }
    /// Plain grey columns with a short arm and a flat head.
    static func lamp(_ w:World,_ p:P,_ towards:P) {
        let m=w.tile(p), f=Front(m,p,P(towards.y,-towards.x)), grey=0x8d9194
        m.offset=w.survey.height(p)
        f.rod(f.pos(0,0,0),f.pos(0,0,1.1),0.075,grey,8);f.rod(f.pos(0,0,1.1),f.pos(0,0,5.6),0.045,grey,8)
        f.rod(f.pos(0,0,5.55),f.pos(0,0.5,5.65),0.03,grey,6);f.box(0,0.72,0.24,0.5,5.6,5.68,0x4a4e50);f.box(0,0.72,0.18,0.4,5.585,5.6,0xe6dfc8)
        m.offset=0
        w.obstacles.append((p,0.08))
    }

    // MARK: Houses

    static func draw(_ b:Building,_ w:World)->Bool {
        guard b.id>=first && b.id<first+houses.count else {return false}
        let h=houses[b.id-first]
        let p=Plot(w,b,h.n,paving:false);p.wall=h.wall;p.tile=h.tile
        switch h.kind {
        case "G":p.lockup()
        case "R":row(h,p)
        case "N":narrow(h,p,w,b)
        case "F":tall(h,p)
        default:detached(h,p)
        }
        return true
    }
    static let paints=[0x232427,0x2b2f36,0x24386b,0x3c4046,0x2f4a3a,0x5e2226,0xe9e6dc]
    static func door(_ s:Shell,_ x:Double,_ paint:Int) {
        s.door(x,0.95,2.1,paint,white,glazed:1.3,light:false,room:.home)
    }
    /// A thin flat canopy on two brackets.
    static func canopy(_ s:Shell,_ x:Double,_ width:Double=1.5) {
        s.f.box(x,0.38,width,0.76,2.32,2.42,white);s.f.box(x,0.38,width+0.06,0.82,2.42,2.46,0x63676b)
        for k in [-1.0,1.0] {s.f.rod(s.f.pos(x+k*(width/2-0.12),0.03,2.0),s.f.pos(x+k*(width/2-0.12),0.55,2.32),0.028,white,6)}
    }
    /// A pitched porch on two posts.
    static func porch(_ s:Shell,_ p:Plot,_ x:Double) {
        s.gable(x-0.95,x+0.95,2.35,3.05,0.1,p.tile,p.wall,boards:white,z:1.0,over:0.1)
        s.face([s.f.pos(x-0.95,0,2.34),s.f.pos(x+0.95,0,2.34),s.f.pos(x+0.95,1.05,2.34),s.f.pos(x-0.95,1.05,2.34)],white,V(0,-1,0))
        for k in [-0.86,0.86] {s.f.box(x+k,0.94,0.11,0.11,-0.4,2.35,white)}
    }
    /// A square bay with a flat lead roof, in white frames on a brick base.
    static func bay(_ s:Shell,_ p:Plot,_ x:Double,_ width:Double) {
        let d=0.55
        s.f.box(x,d/2,width,d,-0.7,0.72,p.wall);s.f.box(x,d/2,width-0.06,d-0.02,0.72,2.3,white)
        s.casement(x,width-0.1,0.8,2.2,width>2 ? 4:3,1,3,white,z:d+0.02)
        s.f.box(x,d/2+0.04,width+0.16,d+0.12,2.3,2.4,white);s.f.box(x,d/2+0.04,width+0.2,d+0.16,2.4,2.45,0x63676b)
    }
    /// Render over the upper part of a gable, with a red diamond of tiles.
    static func render(_ s:Shell,_ l:Double,_ r:Double,_ low:Double,_ eave:Double,_ peak:Double,_ tint:Int,_ z:Double,diamond:Bool) {
        let c=(l+r)/2, a=l+0.06, b=r-0.06
        s.face([s.at(a,-z,low),s.at(b,-z,low),s.at(b,-z,eave),s.at(c,-z,peak-0.09),s.at(a,-z,eave)],tint,s.out)
        s.f.box(c,z,r-l,0.05,low-0.09,low,0x964632)
        if diamond {for i in -2...2 {for k in Set([-1,1].map{$0*(2-abs(i))}) {s.f.panel(c+Double(k)*0.13,z+0.006,0.12,eave+0.45+Double(i)*0.14-0.055,eave+0.45+Double(i)*0.14+0.055,0x964632)}}}
    }
    static func ends(_ p:Plot,_ w:Double,_ d:Double,_ eave:Double) {p.end(0,0,-d,false,eave);p.end(w,0,-d,true,eave)}

    /// Terraces and pairs. Bits of `gables` mark the homes with a front gable.
    static func row(_ h:House,_ p:Plot) {
        let w=p.width, d=p.depth, n=h.homes, u=w/Double(n), eave=5.05, peak=min(eave+d/2*0.82,eave+3.7), k=(peak-eave)/(d/2)
        let up=(0..<n).filter{h.gables>>$0&1==1}
        let s=p.block(0,w,0,-d,eave,peak,gables:up.map{(u*Double($0)+0.02,u*Double($0+1)-0.02)})
        for i in 0..<n {
            let l=u*Double(i), left=i%2==1, x=min(max(h.doors[i],l+0.6),l+u-0.6), gable=up.contains(i), z=gable ? 0.035:0.02
            if gable,let tint=h.upper {render(s,l+0.02,l+u-0.02,2.72,eave,min(peak-0.25,eave+u/2*k),tint,0.024,diamond:h.seed%2==0)}
            if u>5.2 && !gable {for t in [0.27,0.73] {p.upper(s,l+u*t,1.1,eave,z)}} else {p.upper(s,l+u/2,1.65,eave+(gable ? 0.08:0),z)}
            door(s,x,paints[(h.seed/7+(n>2 ? i/2:0))%paints.count])
            let a=left ? x+0.85:l+0.4, b=left ? l+u-0.4:x-0.85
            if b-a>0.9 {p.lower(s,(a+b)/2,min(1.7,b-a),z)}
            if i>0 {s.pipe(l,0,eave-0.35)}
        }
        // One roof covers each pair of doors that stand together.
        for i in stride(from:0,to:n,by:2) {
            let x=h.doors[i], y=i+1<n ? h.doors[i+1]:x
            if h.seed%3==0 {canopy(s,(x+y)/2,y-x+1.5)} else {p.lean(s,x-0.75,y+0.75,0.85,2.36,2.9,brackets:[x-0.68,y+0.68])}
        }
        if h.seed%5==1 && h.middle.x<540 {s.chimney(w/2-0.45,d/2,peak-0.7,peak+0.95,2,width:0.9,brick:h.wall)}
        s.done()
        for i in 0..<n {p.rear(u*Double(i),u*Double(i+1),-d,eave)}
        ends(p,w,d,eave)
    }
    static func detached(_ h:House,_ p:Plot) {
        let w=p.width, d=p.depth, kind=h.seed%4, hip=kind==0 && d<13, eave=5.1, peak=min(eave+d/2*(hip ? 0.7:0.8),eave+3.8), c=w/2
        let k=(peak-eave)/(d/2), wide=min(3.7,w*0.42), mirror=h.seed%8>=4
        let g=kind==1 || kind==3 ? (mirror ? (w-wide,w):(0.0,wide)):nil
        let s=p.block(0,w,0,-d,eave,peak,gables:g.map{[$0]} ?? [],hipped:hip)
        let paint=paints[h.seed/5%paints.count]
        if let g {
            let m=(g.0+g.1)/2, o=mirror ? (w-wide)*0.3:w-(w-wide)*0.3, rise=min(peak-0.25,eave+wide/2*k)
            if let tint=h.upper ?? (h.seed%3==0 ? 0xe9e5d9:nil) {render(s,g.0,g.1,2.72,eave,rise,tint,0.024,diamond:h.seed%2==0)}
            p.upper(s,m,1.6,eave+0.1,0.035)
            if kind==3 {bay(s,p,m,min(2.3,wide-0.9))} else {p.lower(s,m,1.8,0.035)}
            p.upper(s,o,1.2,eave);p.lower(s,o,1.3)
            let x=mirror ? min(w-wide-0.75,c+0.2):max(wide+0.75,c-0.2)
            if w>8.5 {p.upper(s,x,0.7,eave)}
            door(s,x,paint);if kind==3 {canopy(s,x)} else {porch(s,p,x)}
        } else {
            for t in [0.2,0.8] {
                p.upper(s,w*t,1.35,eave)
                if kind==0 {bay(s,p,w*t,min(2.3,w*0.25))} else {p.lower(s,w*t,1.6)}
            }
            if w>7.5 {p.upper(s,c,0.85,eave)}
            door(s,c,paint);if kind==0 {canopy(s,c)} else {porch(s,p,c)}
        }
        s.f.box(c,0.012,w,0.03,2.6,2.68,s.shade(h.wall,0.86))
        s.pipe(0.12,0,eave-0.35)
        if !hip && h.seed%3 != 1 && !(h.middle.x>540 && h.middle.y<1105) {s.chimney(0.35,d/2,peak-0.8,peak+0.9,2,width:0.8,brick:h.wall)}
        s.done();p.rear(0,w,-d,eave);ends(p,w,d,eave)
    }
    /// The ridge runs back from the street, so that the gable is the front.
    static func narrow(_ h:House,_ p:Plot,_ w:World,_ b:Building) {
        let wide=p.width, deep=p.depth, eave=5.1, peak=min(eave+wide/2*0.85,eave+3.8)
        let q=Plot(w,b,P(-h.n.y,h.n.x),paving:false);q.wall=h.wall;q.tile=h.tile
        let r=q.block(0,q.width,0,-q.depth,eave,peak);r.done()
        q.end(0,0,-q.depth,false,eave);q.end(q.width,0,-q.depth,true,eave)
        let s=p.shell(0,wide,0), x=h.doors.first ?? 1.1, left=x<wide/2
        if let tint=h.upper {render(s,0,wide,2.72,eave,peak,tint,0.024,diamond:h.seed%2==0)}
        for t in wide>6.5 ? [0.27,0.73]:[0.5] {p.upper(s,wide*t,1.35,eave,0.035)}
        let a=left ? x+0.9:0.5, e=left ? wide-0.5:x-0.9
        if e-a>1 {if h.seed%3==0 && e-a>2 {bay(s,p,(a+e)/2,min(2.4,e-a))} else {p.lower(s,(a+e)/2,min(1.8,e-a),0.035)}}
        door(s,x,paints[h.seed/5%paints.count]);if h.seed%2==0 {canopy(s,x)} else {p.lean(s,x-0.8,x+0.8,0.85,2.36,2.9,brackets:[x-0.7,x+0.7])}
        s.done();p.rear(0,wide,-deep,eave)
    }
    /// Three floors: the flats on Robin Gibb Road, and the houses with dormers
    /// where Massey Road passes Limmings Lane.
    static func tall(_ h:House,_ p:Plot) {
        let w=p.width, d=p.depth, flats=h.middle.x<400, eave=flats ? 7.75:5.35, peak=min(eave+d/2*(flats ? 0.75:0.98),eave+4.6), n=max(2,Int((w/3.1).rounded()))
        let s=p.block(0,w,0,-d,eave,peak), k=(peak-eave)/(d/2)
        let entrance=n/2
        for i in 0..<n {
            let x=w*(Double(i)+0.5)/Double(n)
            for y in flats ? [0.95,3.6,6.2]:[0.9,3.55] {
                if i==entrance && y<1 {continue}
                if flats {p.window(s,x,1.45,y,y+1.2,lights:2)} else {s.window(x,1.0,y,y+1.45,2,2,white,head:.arch,trim:0x964632,sill:0x98533d)}
            }
            if !flats && (n<4 || i%2==0) {let low=eave+k*0.95+0.1;s.dormer(x,1.35,0.8,low,low+1.1,0xe4e0d6,p.tile,2,2,rise:0.7,deep:2,boards:white)}
        }
        let x=w*(Double(entrance)+0.5)/Double(n)
        door(s,x,0x4a2a22);porch(s,p,x)
        s.f.box(w/2,0.02,w,0.05,2.95,3.05,0x964632)
        if flats {for x in stride(from:3.1,to:w,by:6.2) {s.pipe(x,0,eave-0.35)}} else {s.chimney(0.4,d/2,peak-0.8,peak+1.1,2,width:0.9,brick:h.wall)}
        s.done()
        let r=Shell(p.world,p.id,p.at(w,-d),p.at(0,-d));r.m.offset=p.datum
        for i in 0..<n {for y in flats ? [0.95,3.6,6.2]:[0.95,3.6] {p.window(r,w*(Double(i)+0.5)/Double(n),1.3,y,y+1.2,lights:2)}}
        r.done()
        p.end(0,0,-d,false,flats ? 5.1:eave);p.end(w,0,-d,true,flats ? 5.1:eave)
    }
}
