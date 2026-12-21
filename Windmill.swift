import simd
import Foundation

/// Eastern Summersbee Court block, OS FEEB0FC5-0C73-4980-B0F2-473F097114FD.
/// Share the courtyard survey axes so both sides of the garden line up.
enum Windmill {
    static let source=9000001274, first=9500000200
    static let at=Summersbee.at
    struct Section {
        let plan:[P],roof:Roof
        init(_ points:[V],_ count:Int,_ faces:[Int],_ base:Double) {
            let v=points.map{q -> V in
                let p=at(q.x,q.y)
                return V(p.x,p.y,q.z-base)
            }
            plan=v.prefix(count).map{P($0.x,$0.y)}
            roof=Roof(kind:"hip",base:base,vertices:v,faces:faces,
                      edges:(0..<count).flatMap{[$0,($0+1)%count]})
        }
    }
    // Perimeter first, then the interior ridges. The low perimeter
    // of the stair lies outside the main east range.
    static let sections=[
        Section([V(34.97,-7.18,5.4),V(58,-7.18,5.4),V(58,-1.65,8.08),
                 V(58,3.15,5.39),V(32.96,3.15,5.39),V(32.96,-1.65,8.08),
                 V(32.96,-3.18,7.34),V(34.97,-3.18,7.34)],
                8,[0,1,7, 7,1,2, 6,7,2, 6,2,5, 5,2,3, 5,3,4],5.39),
        Section([V(53.55,-1.65,5.46),V(58.09,-1.65,8.37),V(62.49,-1.65,5.46),
                 V(62.05,29.52,5.46),V(57.48,29.52,8.22),V(53.11,29.52,5.46)],
                6,[0,1,5,5,1,4,1,2,3,1,3,4],5.46),
        Section([V(52.39,-15.08,5.48),V(62.48,-15.08,5.48),V(62.48,-1.65,5.48),
                 V(52.39,-1.65,5.48),V(54.65,-13.21,6.83),V(60.32,-13.21,6.83),
                 V(60.32,-1.65,6.83),V(54.65,-1.65,6.83)],
                4,[0,1,5,0,5,4,1,2,6,1,6,5,0,4,7,0,7,3,4,5,6,4,6,7,3,7,6,3,6,2],5.48),
        Section([V(37.88,0,5.34),V(44.82,0,5.34),V(44.82,11.86,5.34),
                 V(37.88,11.86,5.34),V(41.35,0,7.14),V(41.35,8.48,7.14)],
                4,[0,4,5,0,5,3,4,1,2,4,2,5,3,5,2],5.34),
        Section([V(41.35,0,7.02),V(57.9,0,7.02),V(57.9,5.42,7.02),
                 V(57.9,8.35,5.37),V(41.35,8.35,5.37),V(41.35,5.42,7.02)],
                6,[0,1,2,0,2,5,5,2,3,5,3,4],5.37),
        Section([V(50.24,21,2.77),V(53.9,21,5.85),V(53.9,23.66,5.85),V(50.24,23.66,2.77)],
                4,[0,1,2,0,2,3],2.77)]
    static func fit(_ survey:inout Survey,_ roofs:inout [Int:Roof]) {
        let i=survey.buildings.firstIndex{$0.id==source}!
        survey.buildings.remove(at:i)
        roofs.removeValue(forKey:source)
        survey.buildings.insert(contentsOf:sections.enumerated().map {j,s in
            roofs[first+j]=s.roof
            return Building(id:first+j,name:"Summersbee Court",points:s.plan,height:s.roof.base)
        },at:i)
    }
    struct Frontage {
        let part:Int,a:P,b:P,bays:[Double],door:Int,band:Bool
        init(_ i:Int,_ x:Double,_ d:Double,_ end:Double,_ far:Double,_ offsets:[Double],_ entry:Int = -1,_ stripe:Bool=false) {
            part=i;a=at(x,d);b=at(end,far);bays=offsets;door=entry;band=stripe
        }
    }
    static let elevations=[
        Frontage(0,34.97,-7.18,34.97,-3.18,[3.17],-1,true),
        Frontage(0,32.96,-3.18,32.96,3.15,[3.75],0),
        Frontage(0,52.39,-7.18,34.97,-7.18,[1.76,4.1,7.94,11.64,14.4],2),
        Frontage(0,32.96,3.15,37.88,3.15,[2.52]),
        Frontage(1,53.41,8.35,53.23,21,[1.16,3.05,5.62,8.84],-1),
        Frontage(1,53.20,23.66,53.11,29.52,[1.1,4.26]),
        Frontage(1,62.05,29.52,62.49,-1.65,[1.63,4.91,7.2,10.03,13,16.3,18.42,21.89,24.77,27,29.3],5),
        Frontage(2,62.48,-1.65,62.48,-15.08,[1.91,4.79,8.25,11.7]),
        Frontage(2,62.48,-15.08,52.39,-15.08,[2.4,5.3,8.14]),
        Frontage(2,52.39,-15.08,52.39,-7.18,[2,5.4]),
        Frontage(3,37.88,3.15,37.88,11.86,[2.13,5.86],-1,true),
        Frontage(3,37.88,11.86,44.82,11.86,[5.59],-1,true),
        Frontage(4,44.82,8.35,53.41,8.35,[1.74,4.87,7.18],0)]
    static func check(_ world:World)throws {
        var triangles=[[V]]()
        for (i,s) in sections.enumerated() {
            let centre=s.plan.reduce(P.zero,+)/Double(s.plan.count)
            let base=s.roof.base
            let pts=s.roof.positions(base,world.survey.height(centre)+base)
            for k in stride(from:0,to:s.roof.faces.count,by:3) {
                triangles.append(s.roof.faces[k...k+2].map{pts[$0]})
            }
            precondition(!world.clear(centre) && world.roofs[first+i] != nil)
        }
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/windmill-roofs.json"))
        try JSONEncoder().encode(sections.map(\.plan)).write(to:URL(fileURLWithPath:"build/windmill.json"))
        for j in [0,1,4,6,8,11,12] {
            let e=elevations[j],t=normalize(e.b-e.a),out=P(-t.y,t.x)
            let p=e.a+t*e.bays[0],s=sections[e.part]
            let floor=world.survey.height(s.plan.reduce(P.zero,+)/Double(s.plan.count))
            for h in [1.61,4.16] {
                precondition(world.contact(v(p+out*0.68,floor+h),v(p-out,floor+h))?.material == .glass,"Windmill pane \(j)")
            }
        }
        for j in 0...210 {
            let p=at(67.19+Double(j)*0.0028,-13+Double(j)*0.2)
            precondition(world.clear(p),"Windmill pavement \(j)")
        }
        for j in 0...50 {precondition(world.clear(at(27.1+Double(j)*0.1,0.57)))}
        for z in [-0.79,1.93] {
            let post=at(30.84,z)
            precondition(!world.clear(post))
            let y=world.survey.height(post)+1.55
            let hit=world.contact(v(post-Summersbee.u*0.63,y),v(post+Summersbee.u*0.28,y))
            precondition(hit?.material == .wood)
        }
        print("Verified both floors at seven Windmill Road windows, 211 footway and 51 entrance positions")
    }
}

extension World {
    func windmillFlats(_ b:Building,_ m:Batch) {
        let i=b.id-Windmill.first,roof=Windmill.sections[i].roof,brick=0xd5a679
        let white=0xeeeae0,iron=0x353330,clay=0x765040
        let pts=roof.positions(roof.base,roof.base)
        roof.draw(m,roof.base,0x64534a,brick,customEaves:true)
        tileCourses(m,roof,[0x675349,0x68544d,0x624f48,0x715950,0x635048,0x6a544b])
        let at=Windmill.at
        let g=Front(m,b.points[0],Summersbee.u)
        for (a,c) in edges(b.points) {m.wall(c,a,-0.8,roof.base,brick)}
        for (a,c) in [(0,[(2,5)]),(1,[(1,4)]),(3,[(4,5),(5,2),(5,3)])] where a==i {
            for (p,q) in c {g.rod(pts[p],pts[q],0.083,clay,8)}
        }
        if i==0 {
            for (p,q) in [(0,7),(7,6),(6,5),(5,4)] {g.rod(pts[p],pts[q],0.095,white,6)}
            let f=Front(m,at(32.96,0.57),Summersbee.n)
            for j in 0..<4 {f.box(-1.9,0.022,j==2 ? 0.39:0.21,0.045,6.32+0.21*Double(j),6.49+0.21*Double(j),0xa87a5a)}
            // The brackets carry the outer verge above the recessed
            // end. Follow both changes in pitch all the way to the apex.
            let outer=V(-Summersbee.u.x*0.76,0,-Summersbee.u.y*0.76)
            for (l,r) in [(6,5),(5,4)] {
                let a=pts[l],b=pts[r],c=b+outer,d=a+outer
                let low=V(0,0.12,0)
                m.quad(a,b,c,d,0x64534a)
                m.quad(d-low,c-low,b-low,a-low,0xcdc6b6)
                m.quad(c,d,d-low,c-low,white)
                m.quad(a,d,d-low,a-low,white)
                m.quad(c,b,b-low,c-low,white)
            }
            for d in [-2.87,-1.92] {
                let top=7.95-abs(d+1.65)*0.484
                f.rod(f.pos(d-0.57,0.06,top-0.95),f.pos(d-0.57,0.67,top-0.06),0.042,white)
                f.rod(f.pos(d-0.57,0.67,top-0.06),f.pos(d-0.57,0.01,top-0.06),0.042,white)
            }
            for (x,d) in [(44.5,-1.7),(52.5,-1.7)] {windmillChimney(m,at(x,d),7.88)}
        }
        if i==1 {
            for (p,q) in [(3,4),(4,5)] {g.rod(pts[p],pts[q],0.092,white,6)}
            for d in [11.15,19.5] {windmillChimney(m,at(58.09-0.019*d,d),8.06)}
        }
        if i==5 {
            let stair=Front(m,at(50.24,22.33),Summersbee.n)
            for t in [-1.12,-0.42,0.43] {stair.box(t,0.087,0.083,0.13,0,2.72,iron)}
            stair.box(0,0.16,2.91,0.28,2.59,2.76,iron)
            stair.box(0,0.32,1.56,0.55,0.12,0.71,0x393736)
            let side=Front(m,at(52.07,23.66),Summersbee.u)
            side.box(0.94,0.06,0.85,0.15,0.16,4.7,white)
            for y in [0.26,2.39] {side.panel(0.94,0.155,0.7,y,y+1.96,0x526272)}
            side.box(0.16,0.2,0.48,0.38,0.12,1.13,0x9b2b26)
            side.box(0.16,0.396,0.29,0.03,0.77,0.96,0xd1c9a6)
        }
        for (j,e) in Windmill.elevations.enumerated() where e.part==i {
            let f=Front(m,(e.a+e.b)/2,e.b-e.a),span=distance(e.a,e.b)
            let probe=residential.register(f,3.5,"windmill/\(j)",depth:0.75)
            f.box(0,0.018,span,0.04,-0.36,0.21,0x754632)
            if e.band {f.box(0,0.021,span,0.05,2.67,2.87,clay)}
            if ![0,1].contains(j) {
                f.box(0,0.088,span,0.204,5.27,5.42,white)
                f.rod(f.pos(-span/2,0.214,5.36),f.pos(span/2,0.214,5.36),0.067,iron)
            }
            let pipe=span/2-0.11
            f.rod(f.pos(pipe,0.087,-0.26),f.pos(pipe,0.087,5.31),0.049,iron)
            for (k,t) in e.bays.enumerated() {
                let x=t-span/2
                for level in 0...1 {
                    let door=k==e.door && level==0
                    let width=door ? 1.87:((j==12 && k==0) || (j==6 && k%3==0) ? 1.68:1.13)
                    let low=door ? 0.15:0.93+Double(level)*2.65,high=2.24+Double(level)*2.65
                    f.box(x,0.046,width+0.13,0.104,low-0.047,high+0.059,white)
                    f.box(x,0.085,width+0.19,0.15,low-0.12,low-0.042,clay)
                    let count=width>1.5 && !door ? 3:2
                    let unit=width/Double(count)
                    for q in 0..<count {
                        let cx=x-width/2+(Double(q)+0.5)*unit
                        f.panel(cx,0.103,unit-0.064,low,high,0x43525b)
                        windows.add(residential.probes[probe],probe,f,cx,unit-0.064,low,high,37*j+level*3+k,inset:0.109,door:door)
                    }
                    if door {
                        for t in [-0.865,0.0,0.865] {
                            f.box(x+t,0.137,t==0 ? 0.114:0.14,0.064,low,high,white)
                        }
                        f.box(x,0.137,width,0.071,low,low+0.19,white)
                        f.box(x,0.137,width,0.071,1.98,2.065,white)
                        f.box(x,0.137,width,0.071,0.98,1.062,white)
                        f.box(x,0.184,0.04,0.049,0.96,1.23,iron)
                        if j==1 {windmillPorch(f,x)}
                    } else {
                        if j==4 || j==6 {f.box(x,0.12,width,0.035,high-0.32,high-0.26,white)}
                        for r in -5...5 {f.box(x+Double(r)*width/11,0.018,width/11-0.01,0.042,high+0.06,high+0.26,clay)}
                    }
                    windmillParts.append(CornerPart(glassFrom:v(f.point(x-width/2,0.109),m.offset+low),
                        to:v(f.point(x+width/2,0.109),m.offset+low),height:high-low))
                }
            }
        }
    }
    private func windmillChimney(_ m:Batch,_ p:P,_ y:Double) {
        let f=Front(m,p,Summersbee.u)
        f.box(0,0,0.67,0.6,y-0.84,y+0.67,0xc18961)
        f.box(0,0,0.74,0.67,y+0.64,y+0.73,0x806252)
        f.box(0,0,0.81,0.73,y+0.73,y+0.82,0x978a7b)
        f.rod(f.pos(0,0,y+0.82),f.pos(0,0,y+1.14),0.105,0x49453d)
    }
    private func windmillPorch(_ f:Front,_ x:Double) {
        let white=0xe9e6d9,start=f.m.vert.count
        f.box(x,1.15,3.08,2.36,2.46,2.61,white)
        let a=f.pos(x,0,3.43),b=f.pos(x,0.93,3.43)
        for s in [-1.0,1.0] {
            let t=x+1.36*s
            f.box(t,2.12,0.145,0.145,-0.22,2.51,white)
            obstacles.append((f.point(t,2.12),0.103))
            let c=f.pos(x+1.62*s,0,2.63),d=f.pos(x+1.62*s,2.39,2.63)
            f.m.quad(a,b,d,c,0x63534b)
            f.rod(c,d,0.064,0x3c3934)
            f.rod(b,d,0.057,0x775c50)
        }
        f.m.tri(b,f.pos(x-1.62,2.39,2.63),f.pos(x+1.62,2.39,2.63),0x6c5a51)
        f.box(x,2.33,3.21,0.13,2.56,2.67,0x383633)
        windmillParts.append(CornerPart(f.m,start,.wood))
        // White-glazed leaves, intercom and canopy returns.
        for s in [-1.0,1.0] {
            f.box(x+1.095*s,0.43,0.22,0.86,-0.05,2.46,0xd5a679)
            for t in [0.19,0.64] {
                f.box(x+t*s,0.136,0.083,0.064,0.26,1.99,white)
            }
            f.box(x+s*0.12,0.218,0.045,0.068,1.03,1.34,0x59544b)
            let z=0.93
            f.rod(f.pos(x+s*1.36,2.11,2.23),f.pos(x+s*1.07,2.11,2.49),0.047,white)
            f.box(x+s*1.09,z-0.054,0.235,0.063,1.01,1.36,0x3e4444)
            for j in 0..<4 {
                let h=1.09+0.054*Double(j)
                f.box(x+s*1.09,z-0.018,0.12,0.016,h,h+0.017,0xaca8a0)
            }
        }
        f.box(x-1.71,0.046,0.68,0.067,1.73,1.99,white)
        for j in 0..<3 {f.box(x-1.71,0.086,0.49-Double(j)*0.045,0.01,1.79+Double(j)*0.05,1.811+Double(j)*0.05,0x506273)}
    }
}

extension Windmill {
    // Beds flank the west entrance. Leave the paving and the public
    // footway free of stems, including at the approach from the north.
    static var beds:[World.Verge] {
        var result=[World.Verge]()
        for (x,d,h) in [(30.37,-2.16,0.64),(31.41,-2.16,0.86),(32.18,-2.38,0.76),
                        (30.92,2.86,0.83),(31.78,2.92,1.22),(35.1,3.98,0.74),
                        (38.19,-8.25,0.68),(39.45,-8.25,0.81),(40.65,-8.25,0.76),
                        (48.89,-8.18,0.78),(50.04,-8.18,1.05),(51.25,-8.18,0.89),
                        (44.9,12.41,0.87),(48.98,9.33,0.71)] {
            let p=at(x,d)
            result.append(World.Verge([p.x,p.y,h,0.45,Summersbee.u.x,Summersbee.u.y]))
        }
        return result
    }
}

extension World {
    func windmillApproach() {
        let at=Windmill.at
        stoneApron(at(26.9,-3.23),at(28.5,-3.23),at(28.5,-4.18),at(26.9,-3.34),0xb5ab96)
        stoneApron(at(62.23,12.61),at(62.23,14.01),at(66.67,14.01),at(66.67,12.61),0xb5ab96)
        stoneApron(at(43.7,-12.58),at(43.7,-7.18),at(45.2,-7.18),at(45.2,-13.41),0xb5ab96)
        for (x,d) in [(29.51,-0.64),(29.51,1.89),(28.89,5.63)] {
            let p=at(x,d),m=tile(p),f=Front(m,p,Summersbee.u),start=m.vert.count
            m.offset=survey.height(p)
            f.rod(f.pos(0,0,-0.06),f.pos(0,0,0.95),0.073,0x34363b,10)
            f.rod(f.pos(0,0,0.82),f.pos(0,0,0.92),0.076,0xbbb6a9,10)
            f.rod(f.pos(0,0,0.94),f.pos(0,0,1.02),0.061,0x45464b,10)
            windmillParts.append(CornerPart(m,start,.metal))
            obstacles.append((p,0.073))
            m.offset=0
        }
        for (x,d) in [(31.8,-1.37),(32.31,-1.69),(31.52,2.22),(37.73,12.28),(44.18,12.31)] {
            let p=at(x,d),m=tile(p),f=Front(m,p,Summersbee.u)
            m.offset=survey.height(p)
            f.rod(f.pos(0,0,-0.01),f.pos(0,0,0.33),0.188,0x824936,12)
            f.rod(f.pos(0,0,0.29),f.pos(0,0,0.38),0.224,0xb76849,12)
            f.flowers(0,0,0.52,Int(x*91))
            m.offset=0
        }
    }
}
