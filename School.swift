import Cocoa
import simd

/// Schools built from measured blocks. x and d are metres along and across each
/// site's main axis, with d increasing towards the south. Heights are above the
/// site datum. The mapped footprints still control walking.
enum School {
    enum Style {case sixties, range, hall, tiled, cabin, phoenix, sports, plain, victorian, band, modern, science, slate, link, stone, umber, barley, church, steel}
    enum Shape {case profile, hip, hipped, pyramid, corner}
    struct Frame {
        let origin:P, u:P
        var w:P {P(-u.y,u.x)}
        func at(_ x:Double,_ d:Double)->P {origin+u*x+w*d}
    }
    struct Site {
        let name:String, datum:Double, main:Frame, blocks:[Block]
        var turned=[Int:Frame](), extra=[Int:[[V]]](), outlines=[Int:[P]]()
        func frame(_ id:Int)->Frame {turned[id] ?? main}
        func triangles(_ id:Int)->[[V]] {blocks.filter{$0.id==id}.flatMap{$0.roof}+(extra[id] ?? [])}
        func points(_ id:Int)->[P]? {outlines[id]?.map{frame(id).at($0.x,$0.y)}}
        /// Files for check_schools.py: roofs, then any outlines that replace the map.
        func save(_ name:String) throws {
            try export().write(to:URL(fileURLWithPath:"build/\(name)-school-roofs.json"))
            let plans=Dictionary(uniqueKeysWithValues:outlines.keys.map{(String($0),points($0)!.map{[$0.x,$0.y]})})
            try JSONEncoder().encode(plans).write(to:URL(fileURLWithPath:"build/\(name)-school-outlines.json"))
        }
        /// Roof triangles as map x, map z and height above sea level.
        func export() throws->Data {
            try JSONEncoder().encode(Set(blocks.map(\.id)).sorted().flatMap{id in triangles(id).map{t in t.map{q in
                let p=frame(id).at(q.x,q.y);return [p.x,p.y,q.z+datum]}}})
        }
    }
    /// Replace mapped outlines that do not match the survey. The flat mesh
    /// keeps the roof area checks and wall height consistent with the new plan.
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        for site in sites {for (id,plan) in site.outlines {
            let i=town.buildings.firstIndex{$0.id==id}!, points=site.points(id)!
            let low=site.blocks.filter{$0.id==id}.map{k in k.line.map(\.y).min()!-k.floor}.min()!
            town.buildings[i]=Building(id:id,name:town.buildings[i].name,points:points,height:low)
            let xs=Set(plan.map(\.x)).sorted(), ds=Set(plan.map(\.y)).sorted()
            var vertices=points.map{V($0.x,$0.y,0)}, faces=[Int]()
            for (a,b) in zip(xs,xs.dropFirst()) {
                for (c,d) in zip(ds,ds.dropFirst()) where inside(P((a+b)/2,(c+d)/2),plan) {
                    let k=vertices.count
                    for q in [P(a,c),P(b,c),P(b,d),P(a,d)] {let p=site.frame(id).at(q.x,q.y);vertices.append(V(p.x,p.y,0))}
                    faces += [k,k+1,k+2,k,k+2,k+3]
                }
            }
            roofs[id]=Roof(kind:"flat",base:low,vertices:vertices,faces:faces,edges:(0..<plan.count).flatMap{[$0,($0+1)%plan.count]})
        }}
    }
    static let sites=[LowerSchool.site,UpperSchool.site,JohnHampden.site,BarleyHill.site,StJosephs.site]
    static let lookup=Dictionary(uniqueKeysWithValues:sites.enumerated().flatMap{(i,s) in Set(s.blocks.map(\.id)).map{($0,i)}})
    static func site(_ id:Int)->Site {sites[lookup[id]!]}

    /// Heights change along one axis. Flat roofs have a single value.
    struct Block {
        let id:Int, x:ClosedRange<Double>, d:ClosedRange<Double>, across:Bool
        let line:[P], floor:Double, style:Style
        var shape=Shape.profile
        init(_ id:Int,_ x0:Double,_ x1:Double,_ d0:Double,_ d1:Double,_ h:Double,_ floor:Double,_ style:Style) {
            self.id=id;x=x0...x1;d=d0...d1;across=true;line=[P(x0,h),P(x1,h)];self.floor=floor;self.style=style
        }
        init(_ id:Int,_ x0:Double,_ x1:Double,_ d0:Double,_ d1:Double,_ floor:Double,_ style:Style,across:Bool,_ line:[P],shape:Shape = .profile) {
            self.id=id;x=x0...x1;d=d0...d1;self.across=across;self.line=line;self.floor=floor;self.style=style;self.shape=shape
        }
        func level(_ t:Double)->Double {
            for (a,b) in zip(line,line.dropFirst()) where t<=b.x {
                return a.y+(b.y-a.y)*max(0,t-a.x)/(b.x-a.x)
            }
            return line.last!.y
        }
        func top(_ px:Double,_ pd:Double)->Double {
            let x0=x.lowerBound,x1=x.upperBound,d0=d.lowerBound,d1=d.upperBound
            let low=line[0].y, rise=line[1].y-low
            switch shape {
            case .profile:return level(across ? px:pd)
            case .hip:return low+rise*min(1,max(0,min(px-x0,x1-px,d1-pd))/(line[1].x-line[0].x))
            case .hipped:return low+rise*min(1,max(0,min(px-x0,x1-px,pd-d0,d1-pd))/(line[1].x-line[0].x))
            case .pyramid:
                return low+rise*max(0,min(1-abs(px-(x0+x1)/2)*2/(x1-x0),1-abs(pd-(d0+d1)/2)*2/(d1-d0)))
            // The high inner corner is north-east when across is true, otherwise north-west.
            case .corner:
                let s=(px-x0)/(x1-x0)
                return low+rise*max(0,min(across ? s:1-s,(d1-pd)/(d1-d0)))
            }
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
            let low=line[0].y,high=line[1].y,run=line[1].x-line[0].x
            switch shape {
            case .pyramid:
                let c=V((x0+x1)/2,(d0+d1)/2,high),p=[V(x0,d0,low),V(x1,d0,low),V(x1,d1,low),V(x0,d1,low)]
                return (0..<4).map{[p[$0],p[($0+1)%4],c]}
            case .corner:
                let top=V(across ? x1:x0,d0,high), far=V(across ? x0:x1,d1,low)
                return [[top,V(across ? x0:x1,d0,low),far],[top,far,V(across ? x1:x0,d1,low)]]
            case .hip:
                let a=V(x0+run,d0,high),b=V(x1-run,d0,high)
                return q(a,b,V(x1,d1,low),V(x0,d1,low))+[[V(x0,d0,low),a,V(x0,d1,low)],[b,V(x1,d0,low),V(x1,d1,low)]]
            case .hipped:
                // The ridge follows the longer axis. Its run is half the shorter one.
                let long=x1-x0>d1-d0, m=(x0+x1)/2, n=(d0+d1)/2
                let a=long ? V(x0+run,n,high):V(m,d0+run,high), b=long ? V(x1-run,n,high):V(m,d1-run,high)
                let p=[V(x0,d0,low),V(x1,d0,low),V(x1,d1,low),V(x0,d1,low)]
                return long ? q(p[0],p[1],b,a)+q(p[2],p[3],a,b)+[[p[1],p[2],b],[p[3],p[0],a]]:
                    q(p[1],p[2],b,a)+q(p[3],p[0],a,b)+[[p[0],p[1],a],[p[2],p[3],b]]
            case .profile:
                return zip(stops,stops.dropFirst()).flatMap { (s,e)->[[V]] in
                    let a=level(s),b=level(e)
                    return across ? q(V(s,d0,a),V(e,d0,b),V(e,d1,b),V(s,d1,a)):q(V(x0,s,a),V(x1,s,a),V(x1,e,b),V(x0,e,b))
                }
            }
        }
    }
    static func neighbour(_ b:Block,_ x:Double,_ d:Double)->Double? {
        let site=site(b.id), frame=site.frame(b.id).origin
        return site.blocks.filter{site.frame($0.id).origin==frame && $0.x.contains(x) && $0.d.contains(d)}.map{$0.top(x,d)}.max()
    }

    /// Sides are south, east, north and west in the block's own axes. Local x
    /// runs to the right when facing the wall from outside.
    static func front(_ k:Block,_ side:Int,_ m:Batch)->Front {
        let f=site(k.id).frame(k.id), x0=k.x.lowerBound,x1=k.x.upperBound,d0=k.d.lowerBound,d1=k.d.upperBound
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
        let p=local(k,side,t,0)
        return k.top(p.x,p.y)
    }
    /// Break a wall where its roof changes pitch.
    static func cuts(_ k:Block,_ side:Int,_ from:Double,_ to:Double)->[(Double,Double)] {
        var t=[from,to]
        if k.across==(side%2==0) && k.shape == .profile {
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

extension World {
    func school(_ b:Building,_ m:Batch) {
        typealias S=School
        let site=S.site(b.id), blocks=site.blocks.filter{$0.id==b.id}, frame=site.frame(b.id)
        m.offset=site.datum-survey.datum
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
            let pitched=Set(k.line.map(\.y)).count>1
            let tiled=[.tiled,.victorian,.slate,.stone,.church].contains(k.style) || k.style == .barley && pitched
            let tiles=[.slate,.stone,.church].contains(k.style) ? [0x54575a,0x4d5154,0x5b5e5f,0x505355,0x575a5b]:k.style == .victorian ? [0x6d5243,0x745646,0x66493b,0x7a5c49,0x6f503f]:clay
            let tint=k.style == .sports ? 0x758087:k.style == .cabin ? 0x8d8f8c:k.style == .science ? 0x4a545c:k.style == .modern ? 0x8f989b:0x6e6f6d
            for t in k.roof {up(t,tiled ? tiles[0]:tint)}
            if tiled {
                let faces=k.roof+(k.shape == .hip ? site.extra[k.id] ?? []:[]), low=faces.joined().map(\.z).min()!
                tileCourses(m,Roof(kind:"gable",base:low,vertices:faces.joined().map{let p=frame.at($0.x,$0.y);return V(p.x,p.y,$0.z-low)},
                                   faces:Array(0..<faces.count*3),edges:[]),tiles,edge:0x56433d)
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
                    if k.style == .church {continue}
                    // Follow the roof edge with a shallow fascia or gutter.
                    let ink=k.style == .sports ? 0x2f8fb0:k.style == .range ? 0xdcdad2:k.style == .hall ? 0x7f2c36:
                        k.style == .phoenix ? 0x3d434d:k.style == .cabin ? 0xc9cac4:k.style == .modern || k.style == .link ? 0xe2e4e0:k.style == .science ? 0x30383e:dark
                    let deep=k.style == .sports ? 0.45:k.style == .phoenix ? 0.36:k.style == .steel ? 0.42:k.style == .hall ? 0.4:0.2
                    for (s,e) in S.cuts(k,side,from,to) {
                        let a=S.height(k,side,s)+0.03, c=S.height(k,side,e)+0.03, z=0.09
                        m.quad(f.pos(s,z,a-deep),f.pos(e,z,c-deep),f.pos(e,z,c),f.pos(s,z,a),ink)
                        m.quad(f.pos(s,z,a),f.pos(e,z,c),f.pos(e,-0.05,c),f.pos(s,-0.05,a),ink)
                        m.quad(f.pos(s,-0.02,a-deep),f.pos(e,-0.02,c-deep),f.pos(e,z,c-deep),f.pos(s,z,a-deep),ink)
                    }
                    collect(.metal)
                    guard run.open else {continue}
                    let q=S.local(k,side,(from+to)/2,1), ground=survey.height(frame.at(q.x,q.y))-m.offset
                    let base=ground>k.floor+0.35 ? ground+0.05:k.floor, clear=to-from, eave=min(S.height(k,side,from),S.height(k,side,to))-base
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
                    case .victorian:
                        if side==0 && UpperSchool.photographed(k) {continue}
                        guard clear>=2.4 && eave>2.2 else {continue}
                        let bays=max(1,Int(clear/3.6)), pitch=clear/Double(bays)
                        for j in 0..<bays {
                            let x=from+pitch*(Double(j)+0.5)
                            stoneWindow(f,x,1.6,base+0.8,base+min(2.7,eave-0.35),3,collect)
                            if eave>6 {stoneWindow(f,x,1.6,base+4.3,base+5.6,3,collect)}
                        }
                    case .stone:
                        if JohnHampden.photographed(k,side) {continue}
                        guard clear>=2.4 && eave>2.2 else {continue}
                        let bays=max(1,Int(clear/3.4)), pitch=clear/Double(bays)
                        for j in 0..<bays {
                            let x=from+pitch*(Double(j)+0.5)
                            schoolSash(f,x,1.0,base+1.05,base+min(3.0,eave-0.35),3,6,collect)
                        }
                    case .barley:
                        guard clear>=2.2 && eave>2 else {continue}
                        // White casements in red surrounds, repeated upstairs on the tall block.
                        let red=0x8e3038, bays=max(1,Int(clear/3.8)), pitch=clear/Double(bays), w=min(2.2,pitch-0.8)
                        func casement(_ x:Double,_ lo:Double,_ hi:Double) {
                            f.box(x,0.012,w+0.2,0.05,lo-0.1,hi+0.1,red)
                            panes(f,x-w/2,x+w/2,lo,hi-0.42,1.1,white)
                            panes(f,x-w/2,x+w/2,hi-0.38,hi,1.1,white)
                        }
                        for j in 0..<bays {
                            let x=from+pitch*(Double(j)+0.5)
                            if clear>11 && j==bays/2 {door(f,x,1.7,base,red,white)}
                            else {casement(x,base+0.95,base+min(2.35,eave-0.35))}
                            if eave>5.5 {casement(x,base+3.75,base+5.15)}
                        }
                    case .steel:
                        // Dark framed glazing from floor to fascia, with brick between.
                        guard clear>=2.6 && eave>2.2 else {continue}
                        let bays=max(1,Int(clear/5.2)), pitch=clear/Double(bays), w=pitch-1.3, black=0x25282b
                        for j in 0..<bays {
                            let x=from+pitch*(Double(j)+0.5), head=eave-0.48
                            panes(f,x-w/2,x+w/2,base+0.15,base+0.85,1.2,black)
                            panes(f,x-w/2,x+w/2,base+0.9,base+head-0.5,1.2,black)
                            panes(f,x-w/2,x+w/2,base+head-0.45,base+head,1.2,black)
                        }
                    case .church: break
                    case .umber:
                        guard clear>=2.6 && eave>2.2 else {continue}
                        // Tall white windows wrap the corners below a pale spandrel.
                        let green=0x3f7f6e, head=min(3.0,eave-0.5)
                        func light(_ a:Double,_ b:Double) {
                            panes(f,a,b,base+0.75,base+1.55,0.75,white,green)
                            panes(f,a,b,base+1.6,base+head-0.45,0.75,white)
                            panes(f,a,b,base+head-0.4,base+head,0.75,white)
                            f.box((a+b)/2,0.03,b-a,0.05,base+head+0.05,base+eave-0.16,0xdfddd4)
                            collect(.metal)
                        }
                        if clear<5 {light((from+to)/2-min(0.9,clear/2-0.3),(from+to)/2+min(0.9,clear/2-0.3));continue}
                        light(from+0.05,from+1.7);light(to-1.7,to-0.05)
                        let bays=Int((clear-4.4)/4.2), pitch=(clear-4.4)/Double(max(1,bays))
                        for j in 0..<bays {
                            let x=from+2.2+pitch*(Double(j)+0.5)
                            if bays>1 && j==bays/2 {door(f,x,1.7,base,0x2f5f50,white)} else {light(x-1.2,x+1.2)}
                        }
                    case .slate:
                        guard clear>=2.4 else {continue}
                        let bays=max(1,Int(clear/4.2)), pitch=clear/Double(bays)
                        for j in 0..<bays {
                            let x=from+pitch*(Double(j)+0.5)
                            if clear>10 && j==bays/2 {door(f,x,1.7,base,0x35506e,white)}
                            else {panes(f,x-1,x+1,base+0.95,base+2.15,0.7,white)}
                        }
                    case .band,.modern:
                        if side==0 && UpperSchool.photographed(k) {continue}
                        guard clear>=2.4 && eave>2.2 else {continue}
                        let frames=k.style == .band ? white:0x59626a
                        for (lo,hi) in [(0.9,2.3),(4.1,5.5)] where hi<eave-0.3 {
                            let bays=max(1,Int(clear/7)), pitch=clear/Double(bays)
                            for j in 0..<bays {
                                let x=from+pitch*(Double(j)+0.5), w=min(6.2,pitch-0.8)
                                if lo<1 && clear>9 && j==bays/2 {
                                    door(f,x-w/2+0.9,1.7,base,0x3b4d63,frames)
                                    if w>3.4 {panes(f,x-w/2+2.1,x+w/2,base+lo,base+hi,1.1,frames)}
                                } else {panes(f,x-w/2,x+w/2,base+lo,base+hi,1.1,frames)}
                            }
                        }
                    case .link:
                        // Glazed corridor with red panels under the sills.
                        panes(f,from+0.15,to-0.15,base+0.1,base+0.85,1.15,white,0xa3263a)
                        panes(f,from+0.15,to-0.15,base+0.9,base+1.75,1.15,white)
                        panes(f,from+0.15,to-0.15,base+1.8,base+min(2.75,eave-0.3),1.15,white)
                    case .science: scienceWall(f,k,side,from,to,base,eave,panes,collect)
                    case .plain: break
                    }
                }
            }
        }
        if b.id==105272650 {
            for (x,w) in [(48.5,10.5),(62,14.5)] {
                let f=Front(m,LowerSchool.at(x,-10.2),LowerSchool.main.u)
                f.box(0,0,w,1.5,4.4,4.75,dark)
                f.box(0,0,w-0.2,1.3,4.75,5.05,0x9fb4bd)
            }
            collect(.glass)
        }
        if b.id==105272218 {
            // Rooflights on the west slope of the wing.
            for d in [18.0,21.5,25,28.5,33,36.5] {
                func q(_ x:Double,_ z:Double)->V {v(LowerSchool.at(x,z),3.55+(x-50.9)*3.65/11.4+0.07)}
                m.quad(q(56.4,d+0.55),q(57.9,d+0.55),q(57.9,d-0.55),q(56.4,d-0.55),0x9fb4bd)
            }
            collect(.glass)
        }
        if b.id==LowerSchool.sports || b.id==LowerSchool.phoenix {
            let f=S.front(blocks[0],b.id==LowerSchool.phoenix ? 0:1,m)
            f.rod(f.pos(0.1,0.1,-0.8),f.pos(0.1,0.1,5.2),0.05,dark)
        }
        if b.id==StJosephs.church {stJosephs(m,collect)}
        if b.id==JohnHampden.house {johnHampden(m,collect)}
        if site.name==UpperSchool.site.name {upperSchool(b,m,panes,collect)}
        collect(.metal)
        schoolShell[b.id]=shell
        schoolBounds[b.id]=ShotBounds(shell.count){(shell[$0].0,shell[$0].1,shell[$0].2)}
    }

    private func schoolWalls(_ k:School.Block,_ m:Batch,_ frame:School.Frame) {
        let tint:Int, low=k.floor-2.2
        switch k.style {
        case .tiled:tint=0x964633
        case .cabin:tint=0xc9c4b4
        case .phoenix:tint=0x494b55
        case .stone:tint=0xc39d69
        case .church:tint=0x985a43
        case .steel:tint=0x754632
        case .umber:tint=0x6b4c44
        case .victorian:tint=0xa45a3d
        case .modern:tint=0x985a43
        default:tint=0xa45a3d
        }
        for side in 0..<4 {
            let f=School.front(k,side,m)
            for (s,e) in School.cuts(k,side,0,School.length(k,side)) {
                m.quad(f.pos(s,0,low),f.pos(e,0,low),f.pos(e,0,School.height(k,side,e)),f.pos(s,0,School.height(k,side,s)),tint)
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
