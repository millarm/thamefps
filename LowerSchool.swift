import Cocoa
import simd

/// Lord Williams's Lower School, Towersey Road. x runs east-south-east along
/// the ranges and d towards the south-south-west, in metres. Heights are above
/// 75.39 m. Block edges follow the OSM outlines. Roofs follow the 1 m EA surface.
/// The mapped footprints still control walking, so the walking grid is unchanged.
enum LowerSchool {
    enum Style {case sixties, range, hall, tiled, cabin, phoenix, sports, plain}
    struct Frame {
        let origin:P, u:P
        var w:P {P(-u.y,u.x)}
        func at(_ x:Double,_ d:Double)->P {origin+u*x+w*d}
    }
    static let datum=75.385
    static let main=Frame(origin:P(1100,340),u:normalize(P(0.90990434,0.41481814)))
    static let youth=Frame(origin:main.at(57.75,-27.55),u:normalize(main.u+main.w))
    static func at(_ x:Double,_ d:Double)->P {main.at(x,d)}
    static let phoenix=105273495, sports=105274485, pavilion=105273344

    /// Heights change along one axis. Flat roofs have a single value.
    struct Block {
        let id:Int, x:ClosedRange<Double>, d:ClosedRange<Double>, across:Bool
        let line:[P], floor:Double, style:Style
        var hip=false
        init(_ id:Int,_ x0:Double,_ x1:Double,_ d0:Double,_ d1:Double,_ h:Double,_ floor:Double,_ style:Style) {
            self.id=id;x=x0...x1;d=d0...d1;across=true;line=[P(x0,h),P(x1,h)];self.floor=floor;self.style=style
        }
        init(_ id:Int,_ x0:Double,_ x1:Double,_ d0:Double,_ d1:Double,_ floor:Double,_ style:Style,across:Bool,_ line:[P],hip:Bool=false) {
            self.id=id;x=x0...x1;d=d0...d1;self.across=across;self.line=line;self.floor=floor;self.style=style;self.hip=hip
        }
        var frame:Frame {id==pavilion ? youth:main}
        func level(_ t:Double)->Double {
            for (a,b) in zip(line,line.dropFirst()) where t<=b.x {
                return a.y+(b.y-a.y)*max(0,t-a.x)/(b.x-a.x)
            }
            return line.last!.y
        }
        func top(_ x:Double,_ d:Double)->Double {
            if hip {
                let rise=line[1].y-line[0].y, run=min(line[1].x-line[0].x,across ? self.d.upperBound-self.d.lowerBound:x+1e9)
                let e=min(x-self.x.lowerBound,self.x.upperBound-x,self.d.upperBound-d,id==pavilion ? d-self.d.lowerBound:1e9)
                return line[0].y+rise*min(1,max(0,e)/run)
            }
            return level(across ? x:d)
        }
        /// Profile positions, limited to this block's extent.
        var stops:[Double] {
            let r=across ? x:d
            return [r.lowerBound]+line.map(\.x).filter{$0>r.lowerBound+0.01 && $0<r.upperBound-0.01}+[r.upperBound]
        }
        /// Roof triangles as x, d and height.
        var roof:[[V]] {
            func q(_ a:V,_ b:V,_ c:V,_ e:V)->[[V]] {[[a,b,c],[a,c,e]]}
            let x0=x.lowerBound,x1=x.upperBound,d0=d.lowerBound,d1=d.upperBound
            if hip {
                let low=line[0].y,high=line[1].y,run=line[1].x-line[0].x
                if id==pavilion {
                    let c=V((x0+x1)/2,(d0+d1)/2,high),p=[V(x0,d0,low),V(x1,d0,low),V(x1,d1,low),V(x0,d1,low)]
                    return (0..<4).map{[p[$0],p[($0+1)%4],c]}
                }
                let a=V(x0+run,d0,high),b=V(x1-run,d0,high)
                return q(a,b,V(x1,d1,low),V(x0,d1,low))+[[V(x0,d0,low),a,V(x0,d1,low)],[b,V(x1,d0,low),V(x1,d1,low)]]
            }
            return zip(stops,stops.dropFirst()).flatMap { (s,e)->[[V]] in
                let a=level(s),b=level(e)
                return across ? q(V(s,d0,a),V(e,d0,b),V(e,d1,b),V(s,d1,a)):q(V(x0,s,a),V(x1,s,a),V(x1,e,b),V(x0,e,b))
            }
        }
    }

    private static let north=[P(-57.2,5.0),P(-46.6,4.2),P(-42.8,3.4)]
    private static let link=[P(-43,3.9),P(-31.7,4.55)]
    private static let west=[P(-51.1,4.5),P(-35,3.4)]
    private static let assembly=[P(15.3,7.75),P(20,7.6),P(24,7.2),P(28,7.6),P(34.9,7.75)]
    private static let wings=[P(38.2,3.45),P(43.7,5.3),P(49.6,3.5),P(55.5,5.3),P(61.7,3.35),P(67.6,5.3),P(73,3.45)]
    static let blocks:[Block]=[
        // Former Wenman School range and the two-storey block behind the studio.
        Block(105273340,13.5,51.3,-42.8,-35,0.62,.range,across:false,[P(-42.8,7.45),P(-38.9,7.95),P(-35,7.45)]),
        Block(105273340,-19.5,-3.6,-43,-9.4,0,.sixties,across:true,[P(-19.5,6.2),P(-12,7.4),P(-3.6,6.1)]),
        Block(105273340,-36,-32.1,-44.6,-38.3,9.8,0,.plain),
        Block(105273340,-32.1,-19.5,-51.1,-35,0,.sixties,across:false,west),
        Block(105273340,-33.7,-32.1,-38.3,-35,3.5,0,.plain),
        Block(105273340,-23.8,-12.4,-57,-51.1,0,.sixties,across:false,[P(-57,4.95),P(-51.1,4.55)]),
        Block(105273340,-19.5,0,-51.1,-43,0,.sixties,across:false,[P(-51.1,4.5),P(-43,3.95)]),
        Block(105273340,0,5.3,-46.6,-43,0.3,.sixties,across:false,[P(-46.6,4.2),P(-43,3.95)]),
        Block(105273340,-3.6,8.9,-43,-31.7,0.2,.sixties,across:false,link),
        Block(105273340,8.9,13.5,-43,-36.4,0.4,.sixties,across:false,link),
        Block(105273340,5.3,25.6,-57,-42.8,0.6,.sixties,across:false,north),
        Block(105273340,25.6,39.9,-51.4,-42.8,0.6,.sixties,across:false,north),
        Block(105273340,39.9,51.3,-57.1,-42.8,0.62,.sixties,across:false,north),
        Block(105273340,51.3,59.6,-57.3,-39.2,0.62,.sixties,across:false,[P(-57.3,5.0),P(-46.6,4.2),P(-39.2,4.6)]),
        // Assembly hall, water tank and flat-roofed rooms.
        Block(105272654,15.3,22.9,-19.5,4.4,0.62,.hall,across:true,assembly),
        Block(105272654,22.9,29.2,-17,4.9,0.62,.hall,across:true,assembly),
        Block(105272654,29.2,34.9,-7.8,5.3,0.62,.hall,across:true,assembly),
        Block(105272654,18,21.6,-11,-7.4,10.5,0.62,.plain),
        Block(105272654,10.9,24,4.4,12.4,4.3,0.6,.sixties),
        Block(105272654,24,26.6,4.9,12.4,3.7,0.6,.sixties),
        Block(105272654,17.2,23.5,12.4,19.6,4.35,0.6,.sixties),
        Block(105272654,23.5,28.5,12.4,23.5,3.7,0.6,.sixties),
        Block(105272654,28.5,46.3,11.4,19.6,4.3,0.64,.sixties),
        Block(105272654,15.2,17.2,17,19.6,3.7,0.6,.sixties),
        Block(105272654,15.2,23.5,19.6,23.5,3.7,0.6,.sixties),
        Block(105272654,3.9,15.2,17.8,29.1,0.3,.sixties,across:true,[P(3.9,6.25),P(15.2,5.8)]),
        Block(105272654,15.2,20,23.5,27.9,3.7,0.5,.sixties),
        Block(105272654,18.2,20,27.9,32.7,3.7,0.5,.sixties),
        Block(105272654,20,29.5,23.5,32.7,4.9,0.5,.sixties),
        Block(105272654,28.5,32.7,19.6,23.5,4.0,0.6,.sixties),
        Block(105272654,29.5,32.7,23.5,32.8,3.7,0.6,.sixties),
        Block(105272654,32.7,41.8,19.6,34.1,4.35,0.6,.sixties),
        // Teaching block with a central strip of rooflights.
        Block(105272650,38.8,72.2,-16.1,-1.5,4.5,0.75,.sixties),
        // Pitched brick wings built in the 1990s expansion.
        Block(105272218,52.6,69.6,-1.5,14.5,0.82,.tiled,across:true,[P(52.6,3.7),P(61,6.1),P(69.6,3.55)]),
        Block(105272218,50.9,74.6,14.5,30.9,0.8,.tiled,across:true,[P(50.9,3.55),P(62.3,7.2),P(74.6,3.4)]),
        Block(105272218,50.9,62.6,30.9,40.5,0.8,.tiled,across:true,[P(50.9,3.6),P(62.6,7.2)]),
        Block(105272218,62.6,69,30.9,40.5,0.8,.tiled,across:true,[P(62.6,5.45),P(69,3.6)]),
        Block(105272218,48.5,50.9,36.9,40.5,3.5,0.75,.sixties),
        Block(105272218,38.2,73,40.5,69.4,0.75,.tiled,across:true,wings),
        Block(105272218,38.2,73,69.4,75.2,0.75,.tiled,across:true,[P(0,3.45),P(5.45,5.3)],hip:true),
        Block(pavilion,-6.73,6.73,-6.73,6.73,0.7,.tiled,across:true,[P(0,3.3),P(6.73,5.9)],hip:true),
        Block(phoenix,-23,0,-7,7.2,5.58,-0.12,.phoenix),
        Block(sports,-68.7,-34.1,34.6,64.1,-0.55,.sports,across:false,
              [P(34.6,5.0),P(38.7,6.3),P(41.3,6.92),P(43.7,7.5),P(46.2,8.1),P(48.7,8.6),P(51.5,8.82),
               P(53.9,8.8),P(56.5,8.52),P(59,8.1),P(61.5,7.55),P(64.1,6.9)]),
        // Youth centre, with its raised hall.
        Block(105274482,-64.3,-51.8,-49.5,-30.6,2.9,-0.2,.sixties),
        Block(105274482,-51.8,-47.6,-49.5,-33.9,2.9,-0.15,.sixties),
        Block(105274482,-47.6,-40.5,-49.5,-37.5,-0.1,.sixties,across:true,[P(-47.6,3.2),P(-40.5,3.95)]),
        Block(105274482,-61.8,-52.4,-44.5,-34.5,4.0,-0.2,.plain),
        Block(105274478,-49.5,-42.7,4.2,17.8,-0.35,.plain,across:true,[P(-49.5,2.7),P(-46.1,3.75),P(-42.7,2.7)]),
        Block(331926944,11.1,29.6,62.4,72,3.35,0.1,.cabin),
        Block(331926951,-61.2,-53,-23.2,-15.5,2.62,-0.3,.cabin),
        Block(331926952,-61.2,-53,-11.9,-5.5,2.62,-0.35,.cabin),
        Block(804723605,-41.8,-37.9,-10.1,-0.2,2.4,-0.3,.plain)]
    static let ids=Set(blocks.map(\.id))
    /// The south range's ridge runs back into the three wings.
    static let valleys:[[V]]=[(43.7,49.6,55.5),(55.5,61.7,67.6)].map{[V($0.0,69.4,5.3),V($0.1,63.5,3.45),V($0.2,69.4,5.3)]}
    static func triangles(_ id:Int)->[[V]] {
        let own=blocks.filter{$0.id==id}
        return own.flatMap{$0.roof}+(id==105272218 ? valleys:[])
    }
    static func neighbour(_ b:Block,_ x:Double,_ d:Double)->Double? {
        blocks.filter{($0.id==pavilion)==(b.id==pavilion) && $0.x.contains(x) && $0.d.contains(d)}.map{$0.top(x,d)}.max()
    }

    static func check(_ world:World) throws {
        let y=datum-world.survey.datum
        for (x,d,h) in [(-11.0,0.0,5.58),(-50,52,8.82),(30,-38.9,7.95),(-12,-25,7.4),(16,-15,7.73),
                        (43.7,55,5.3),(61.7,50,3.35),(62.3,20,7.2),(57.75,-27.55,5.9),(36,25,4.35)] {
            let p=at(x,d), hit=world.contact(v(p,y+14),v(p,y+1))
            precondition(!world.clear(p) && hit != nil && abs(hit!.point.y-y-h)<0.12,"School roof \(x) \(d) \(String(describing:hit))")
        }
        for (a,b,h,kind) in [(P(24,-30),P(24,-36),2.6,SurfaceKind.glass),(P(24,-30),P(24,-36),4.8,.metal),
                             (P(-20,12),P(-20,6),3.2,.stone),(P(-30,46),P(-36,46),0.7,.metal)] {
            let hit=world.contact(v(at(a.x,a.y),y+h),v(at(b.x,b.y),y+h))
            precondition(hit?.material==kind,"School wall \(a) \(String(describing:hit))")
        }
        if CommandLine.arguments.contains("--render") {
            let all=ids.sorted().flatMap{id in triangles(id).map{t in t.map{q in
                let p=(id==pavilion ? youth:main).at(q.x,q.y);return [p.x,p.y,q.z+datum]}}}
            try JSONEncoder().encode(all).write(to:URL(fileURLWithPath:"build/lower-school-roofs.json"))
        }
        print("Validated Lord Williams's Lower School: \(blocks.count) blocks, ten roof heights and four wall finishes")
    }
}

extension World {
    /// Paving and tarmac between the buildings.
    func schoolYards() {
        func rect(_ x0:Double,_ x1:Double,_ d0:Double,_ d1:Double,_ tint:Int) {
            let p=LowerSchool.at
            surface([p(x0,d0),p(x1,d0),p(x1,d1),p(x0,d1)],0.024,tint)
        }
        let slabs=0xaba18e, tarmac=0x67696a
        rect(-3.5,13.5,-31.6,-19.6,slabs)
        rect(13.5,47,-34.9,-19.6,slabs)
        rect(0.2,15.1,-19.6,4.3,tarmac)
        rect(29.4,38.7,-19.6,-7.9,tarmac)
        rect(35,38.7,-7.9,11.3,tarmac)
        rect(38.7,52.5,-1.4,11.3,tarmac)
        rect(46.4,50.8,11.3,36.8,tarmac)
        rect(41.9,46.4,19.7,36.8,tarmac)
        rect(3.9,48.4,34.2,40.4,tarmac)
    }

    func lowerSchool(_ b:Building,_ m:Batch) {
        typealias S=LowerSchool
        let blocks=S.blocks.filter{$0.id==b.id}, frame=blocks[0].frame
        m.offset=S.datum-survey.datum
        let brick=0xa45a3d, dark=0x33302f, white=0xe9e8e2, glass=0x344451
        let clay=[0x67564a,0x68544d,0x73574a,0x625047,0x705749]
        var start=m.vert.count, shell=[(V,V,V,SurfaceKind)]()
        func collect(_ kind:SurfaceKind) {
            for j in stride(from:start,to:m.vert.count,by:3) {
                shell.append((V(m.vert[j].pos),V(m.vert[j+1].pos),V(m.vert[j+2].pos),kind))
            }
            start=m.vert.count
        }
        func place(_ q:V)->V {v(frame.at(q.x,q.y),q.z)}
        func up(_ t:[V],_ tint:Int) {
            let a=place(t[0]),b=place(t[1]),c=place(t[2])
            if cross(b-a,c-a).y>0 {m.tri(a,b,c,tint)} else {m.tri(a,c,b,tint)}
        }
        for k in blocks {
            let tiled=k.style == .tiled
            let tint=k.style == .sports ? 0x758087:k.style == .cabin ? 0x8d8f8c:0x6e6f6d
            for t in k.roof {up(t,tiled ? clay[0]:tint)}
            if tiled {
                let faces=k.roof+(k.id==105272218 && k.hip ? S.valleys:[]), low=faces.joined().map(\.z).min()!
                tileCourses(m,Roof(kind:"gable",base:low,vertices:faces.joined().map{let p=frame.at($0.x,$0.y);return V(p.x,p.y,$0.z-low)},
                                   faces:Array(0..<faces.count*3),edges:[]),clay,edge:0x56433d)
            }
            collect(.stone)
            schoolWalls(k,m,frame)
            collect(.stone)
        }

        // A row of framed panes. Heights are relative to the frontage base.
        func panes(_ f:Front,_ x0:Double,_ x1:Double,_ lo:Double,_ hi:Double,_ module:Double,_ ink:Int,_ fill:Int?=nil) {
            let n=max(1,Int(((x1-x0)/module).rounded())), w=(x1-x0)/Double(n)
            f.panel((x0+x1)/2,0.05,x1-x0,lo,hi,fill ?? glass)
            collect(fill==nil ? .glass:.metal)
            for i in 0...n {f.box(x0+Double(i)*w,0.06,0.07,0.09,lo,hi,ink)}
            for y in [lo,hi] {f.box((x0+x1)/2,0.06,x1-x0+0.07,0.1,y-0.035,y+0.035,ink)}
            collect(.metal)
        }
        func door(_ f:Front,_ x:Double,_ w:Double,_ base:Double,_ tint:Int,_ ink:Int) {
            f.box(x,0.05,w+0.14,0.12,base,base+2.2,ink)
            for s in [-1.0,1.0] {
                f.panel(x+s*w/4,0.125,w/2-0.04,base+0.05,base+2.1,tint)
                f.panel(x+s*w/4,0.14,w/4,base+1.1,base+1.9,glass)
            }
            collect(.metal)
        }
        for k in blocks {
            for side in 0..<4 {
                let f=S.front(k,side,m), length=S.length(k,side)
                for run in S.runs(k,side) {
                    let from=run.from, to=run.to
                    // Follow the roof edge with a shallow fascia or gutter.
                    let ink=k.style == .sports ? 0x2f8fb0:k.style == .range ? 0xdcdad2:k.style == .hall ? 0x7f2c36:
                        k.style == .phoenix ? 0x3d434d:k.style == .cabin ? 0xc9cac4:dark
                    let deep=k.style == .sports ? 0.45:k.style == .phoenix ? 0.36:k.style == .hall ? 0.4:0.2
                    for (s,e) in S.cuts(k,side,from,to) {
                        let a=S.height(k,side,s)+0.03, c=S.height(k,side,e)+0.03, z=0.09
                        m.quad(f.pos(s,z,a-deep),f.pos(e,z,c-deep),f.pos(e,z,c),f.pos(s,z,a),ink)
                        m.quad(f.pos(s,z,a),f.pos(e,z,c),f.pos(e,-0.05,c),f.pos(s,-0.05,a),ink)
                        m.quad(f.pos(s,-0.02,a-deep),f.pos(e,-0.02,c-deep),f.pos(e,z,c-deep),f.pos(s,z,a-deep),ink)
                    }
                    collect(.metal)
                    guard run.open else {continue}
                    let base=k.floor, clear=to-from, eave=min(S.height(k,side,from),S.height(k,side,to))-base
                    switch k.style {
                    case .range where side==0:
                        // Two glazed bays either side of a brick stair with red doors.
                        for (x0,x1) in [(2.4,22.8),(28.2,36.6)] {
                            panes(f,x0,x1,base+1.15,base+2.15,1.2,white)
                            panes(f,x0,x1,base+2.2,base+3.15,1.2,white,0x27313a)
                            panes(f,x0,x1,base+3.2,base+4.65,1.2,white,0xa3263a)
                            panes(f,x0,x1,base+4.7,base+5.75,1.2,white)
                            panes(f,x0,x1,base+5.8,base+6.4,1.2,white)
                        }
                        door(f,24.9,1.9,base,0xa3263a,0xa3263a)
                        door(f,4.8,1.9,base,0xd9dcd9,white)
                        for x in [1.9,23.5,27.6,37.2] {f.rod(f.pos(x,0.12,base-0.3),f.pos(x,0.12,base+6.6),0.045,dark)}
                        collect(.metal)
                    case .range,.sixties:
                        guard clear>=2.6 && eave>2.4 else {continue}
                        let bays=max(1,Int(clear/5.4)), pitch=clear/Double(bays), w=min(3.6,pitch-0.9)
                        for j in 0..<bays {
                            let x=from+pitch*(Double(j)+0.5)
                            if clear>13 && j==bays/2 {
                                door(f,x-0.9,1.7,base,0x8f2b3a,white)
                                panes(f,x+0.4,x+1.7,base+1.05,base+2.2,1.3,white)
                            } else {
                                let head=min(2.75,eave-0.42)
                                panes(f,x-w/2,x+w/2,base+1.0,base+head-0.55,1.2,white)
                                panes(f,x-w/2,x+w/2,base+head-0.5,base+head,1.2,white)
                            }
                            if eave>5.9 && (k.style == .range || k.x.upperBound < 0) {
                                panes(f,x-w/2,x+w/2,base+4.0,base+5.0,1.2,white)
                                panes(f,x-w/2,x+w/2,base+5.05,base+5.55,1.2,white)
                            }
                        }
                    case .hall:
                        guard clear>4 else {continue}
                        for j in 0..<Int(clear/6) {
                            let x=from+6*(Double(j)+0.5)
                            panes(f,x-0.8,x+0.8,base+1.1,base+2.5,0.8,white)
                        }
                    case .tiled:
                        guard clear>=2.6 else {continue}
                        let bays=max(1,Int(clear/3.9)), pitch=clear/Double(bays)
                        for j in 0..<bays {
                            let x=from+pitch*(Double(j)+0.5)
                            if clear>13 && j==bays/3 {door(f,x,1.8,base,0x1f4f9c,0x2b4c78);continue}
                            // Ribbed panels fill the wall between window and soffit.
                            for r in 0..<13 {f.box(x-0.96+Double(r)*0.16,0.02,0.1,0.05,base+2.18,base+2.5,0x9b4c38)}
                            collect(.stone)
                            panes(f,x-1,x+1,base+0.95,base+2.12,0.67,0x2f5f86)
                        }
                    case .cabin:
                        let bays=max(1,Int(clear/3.2)), pitch=clear/Double(bays)
                        for j in 0..<bays {
                            let x=from+pitch*(Double(j)+0.5)
                            if side==0 && j==0 {door(f,x,1.0,base+0.25,0x3f6f8f,white)}
                            else {panes(f,x-0.8,x+0.8,base+1.05,base+2.0,0.8,0x4f86a6)}
                        }
                    case .phoenix: phoenixPanels(f,length,side,base,collect)
                        if side==0 {
                            for x in [10.3,12.9] {
                                f.box(x,0.07,1.05,0.14,base+0.1,base+2.3,dark)
                                for (lo,hi) in [(0.25,1.05),(1.2,2.15)] {f.panel(x,0.15,0.72,base+lo,base+hi,glass)}
                            }
                            for x in [9.2,14.1] {f.box(x,0.16,0.26,0.2,base+2.55,base+2.75,0xdfe2df)}
                            collect(.metal)
                        }
                    case .sports:
                        guard side==1 || side==3 else {
                            // Brick piers divide the long side walls.
                            for j in 0...7 {f.box(from+clear*Double(j)/7,0.04,0.34,0.12,base-0.4,base+eave-0.45,brick)}
                            collect(.stone)
                            continue
                        }
                        // Blue sheeting fills the curve above the brickwork.
                        for (s,e) in S.cuts(k,side,from,to) {
                            let a=S.height(k,side,s),c=S.height(k,side,e), line=6.2
                            if min(a,c)<=line {continue}
                            m.quad(f.pos(s,0.04,line),f.pos(e,0.04,line),f.pos(e,0.04,c),f.pos(s,0.04,a),0x3fa0c4)
                            var x=s
                            while x<e {
                                let h=a+(c-a)*(x-s)/(e-s)
                                f.box(x,0.05,0.035,0.05,line,h-0.1,0x3388aa)
                                x+=0.33
                            }
                        }
                        collect(.metal)
                        for x in [4.9,14.6,20.3] {f.panel(x,0.012,0.05,base-0.3,6.2,0x5f3a2d)}
                        if side==1 {
                            door(f,18.3,1.8,base,0x2478b8,0x2478b8)
                            panes(f,22.6,27.0,base+4.05,base+4.75,1.1,0x2f8fb0)
                            f.circle(11,0.1,7.7,0.36,0x2b6f8c)
                            for x in [4.2,25] {f.box(x,0.16,0.4,0.24,base+6.1,base+6.35,dark)}
                        }
                        collect(.metal)
                    case .plain: break
                    }
                }
            }
        }
        if b.id==105272650 {
            for (x,w) in [(48.5,10.5),(62,14.5)] {
                let f=Front(m,S.at(x,-10.2),S.main.u)
                f.box(0,0,w,1.5,4.4,4.75,dark)
                f.box(0,0,w-0.2,1.3,4.75,5.05,0x9fb4bd)
            }
            collect(.glass)
        }
        if b.id==105272218 {
            // Rooflights on the west slope of the wing.
            for d in [18.0,21.5,25,28.5,33,36.5] {
                func q(_ x:Double,_ z:Double)->V {v(S.at(x,z),3.55+(x-50.9)*3.65/11.4+0.07)}
                m.quad(q(56.4,d+0.55),q(57.9,d+0.55),q(57.9,d-0.55),q(56.4,d-0.55),0x9fb4bd)
            }
            collect(.glass)
        }
        if b.id==S.sports || b.id==S.phoenix {
            let f=S.front(blocks[0],b.id==S.phoenix ? 0:1,m)
            f.rod(f.pos(0.1,0.1,-0.8),f.pos(0.1,0.1,5.2),0.05,dark)
        }
        collect(.metal)
        schoolShell[b.id]=shell
        schoolBounds[b.id]=ShotBounds(shell.count){(shell[$0].0,shell[$0].1,shell[$0].2)}
    }

    private func schoolWalls(_ k:LowerSchool.Block,_ m:Batch,_ frame:LowerSchool.Frame) {
        let tint:Int
        switch k.style {
        case .tiled:tint=0x964633
        case .cabin:tint=0xc9c4b4
        case .phoenix:tint=0x494b55
        default:tint=0xa45a3d
        }
        for side in 0..<4 {
            let f=LowerSchool.front(k,side,m)
            for (s,e) in LowerSchool.cuts(k,side,0,LowerSchool.length(k,side)) {
                m.quad(f.pos(s,0,-1.3),f.pos(e,0,-1.3),f.pos(e,0,LowerSchool.height(k,side,e)),f.pos(s,0,LowerSchool.height(k,side,s)),tint)
            }
        }
    }

    /// Coloured panels above a dark brick plinth. The south face follows the
    /// photograph from left to right. The other faces repeat its pattern.
    private func phoenixPanels(_ f:Front,_ length:Double,_ side:Int,_ base:Double,_ collect:(SurfaceKind)->Void) {
        let g=0x4fa36b, w=0xeeeeec, p=0x8465a0
        let rows=[[g,w,p,w,w,p,g,w],[p,g,p,w,g,w,p,g],[w,p,g,w,p,g,w,p]]
        let steps=[0.0,0.13,0.28,0.42,0.565,0.665,0.765,0.90,1.0]
        let levels=[1.12,2.35,3.55,4.4]
        for r in 0..<3 {
            for c in 0..<8 {
                let a=steps[c]*length,b=steps[c+1]*length
                f.box((a+b)/2,0.03,b-a-0.025,0.07,base+levels[r]+0.012,base+levels[r+1]-0.012,rows[r][(c+side*3)%8])
            }
        }
        for j in 0..<Int(length/2.4) {
            let x=(Double(j)+0.5)*length/Double(Int(length/2.4))
            f.box(x,0.02,2.1,0.06,base+4.5,base+5.05,0x2b3038)
        }
        collect(.stone)
    }
}

extension LowerSchool {
    /// Sides are south, east, north and west in the block's own axes. Local x
    /// runs to the right when facing the wall from outside.
    static func front(_ k:Block,_ side:Int,_ m:Batch)->Front {
        let f=k.frame, x0=k.x.lowerBound,x1=k.x.upperBound,d0=k.d.lowerBound,d1=k.d.upperBound
        switch side {
        case 0:return Front(m,f.at(x0,d1),f.u)
        case 1:return Front(m,f.at(x1,d1),-f.w)
        case 2:return Front(m,f.at(x1,d0),-f.u)
        default:return Front(m,f.at(x0,d0),f.w)
        }
    }
    static func length(_ k:Block,_ side:Int)->Double {
        side%2==0 ? k.x.upperBound-k.x.lowerBound:k.d.upperBound-k.d.lowerBound
    }
    static func local(_ k:Block,_ side:Int,_ t:Double,_ out:Double)->P {
        switch side {
        case 0:return P(k.x.lowerBound+t,k.d.upperBound+out)
        case 1:return P(k.x.upperBound+out,k.d.upperBound-t)
        case 2:return P(k.x.upperBound-t,k.d.lowerBound-out)
        default:return P(k.x.lowerBound-out,k.d.lowerBound+t)
        }
    }
    static func height(_ k:Block,_ side:Int,_ t:Double)->Double {
        if k.hip {return k.line[0].y}
        let p=local(k,side,t,0)
        return k.top(p.x,p.y)
    }
    /// Break a wall where its roof changes pitch.
    static func cuts(_ k:Block,_ side:Int,_ from:Double,_ to:Double)->[(Double,Double)] {
        var t=[from,to]
        if k.across==(side%2==0) && !k.hip {
            for s in k.stops {
                let q=side==0 ? s-k.x.lowerBound:side==2 ? k.x.upperBound-s:side==1 ? k.d.upperBound-s:s-k.d.lowerBound
                if q>from+0.01 && q<to-0.01 {t.append(q)}
            }
        }
        t.sort()
        return Array(zip(t,t.dropFirst()))
    }
    /// Lengths of wall that show above whatever adjoins them. Open runs meet the ground.
    static func runs(_ k:Block,_ side:Int)->[(from:Double,to:Double,open:Bool)] {
        let total=length(k,side), n=max(1,Int((total/0.4).rounded())), step=total/Double(n)
        var result=[(from:Double,to:Double,open:Bool)]()
        for i in 0..<n {
            let t=(Double(i)+0.5)*step, p=local(k,side,t,0.3)
            let other=neighbour(k,p.x,p.y)
            if let other,other>height(k,side,t)-0.15 {continue}
            let a=Double(i)*step,b=a+step
            if let last=result.last,abs(last.to-a)<1e-6,last.open==(other==nil) {result[result.count-1].to=b}
            else {result.append((a,b,other==nil))}
        }
        return result
    }
}
