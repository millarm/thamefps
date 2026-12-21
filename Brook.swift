import Cocoa
import SceneKit
import simd

struct BrookBoard {
    let id:Int, name:String, p:P, u:P
    var n:P {P(-u.y,u.x)}
    // Move the Spring Path board 36 cm back from the path centreline
    // because the generated path extends beyond the mapped point.
    static let sites=[
        BrookBoard(id:5592539848,name:"Spring Path",p:P(-486.314,12.496),u:normalize(P(1,-0.008))),
        BrookBoard(id:5592540370,name:"Phoenix Trail",p:P(-665.204,497.838),u:normalize(P(0.981,0.194))),
        BrookBoard(id:5615082704,name:"Playing fields",p:P(-290.844,180.113),u:normalize(P(1,-0.021)))
    ]

    func install(_ world:World) {
        world.barrier(p-u*0.68,p+u*0.68,0.085)
        world.parkMesh(p,u,material:.wood) { f in
            let oak=0x9d7954
            for x in [-0.68,0.68] {
                f.m.timber=(f.pos(x,0,0),V(0,1,0))
                f.box(x,0,0.124,0.144,-0.28,1.947,oak)
                f.box(x,0,0.139,0.16,1.945,1.974,0x765737)
            }
            f.m.timber=(f.pos(0,0,0.893),v(u,0))
            for y in [0.858,1.761] {f.box(0,0,1.24,0.113,y,y+0.091,oak)}
            f.box(0,-0.016,1.24,0.058,0.945,1.765,0x72583d)
            f.box(0,0,1.576,0.216,1.85,1.884,0x69492d)
            f.box(0,0,1.532,0.162,1.884,1.91,oak)
            f.m.timber=nil
            f.m.contactFinish(.metal)
            f.box(0,0.027,1.212,0.035,0.951,1.759,0x294638)
            for x in [-0.68,0.68] {
                for y in [0.903,1.806] {
                    f.rod(f.pos(x,-0.08,y),f.pos(x,0.077,y),0.019,0x4e473e,12)
                    f.rod(f.pos(x,0.078,y),f.pos(x,0.087,y),0.012,0xb2aa96,6)
                }
            }
            let panel=SCNPlane(width:1.188,height:0.792)
            let ink=SCNMaterial()
            ink.diffuse.contents=printMap(world.town)
            ink.diffuse.mipFilter = .linear
            ink.diffuse.maxAnisotropy=8
            ink.lightingModel = .lambert
            panel.materials=[ink]
            panel.levelsOfDetail=[SCNLevelOfDetail(geometry:nil,worldSpaceDistance:60)]
            let node=SCNNode(geometry:panel)
            node.position=sc(f.pos(0,0.047,f.m.offset+1.355))
            node.eulerAngles.y=atan2(n.x,n.y)
            node.castsShadow=false
            f.m.labels.append(node)
        }
    }

    // One pixel per metre in the north-up map. Generate the artwork at
    // startup from the same boundary, paths and fitted banks as Explore.
    private func printMap(_ town:Town)->CGImage {
        let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1440,pixelsHigh:960,
            bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        defer {NSGraphicsContext.restoreGraphicsState()}
        NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap)
        let paper=0xfffae9, pine=0x143f35, grass=0xb3ce80, blue=0x236b91, red=0xc2341e, trail=0xa9602e
        func rect(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ ink:Int) {
            color(ink).setFill();NSRect(x:x,y:y,width:w,height:h).fill()
        }
        func text(_ s:String,_ x:Double,_ y:Double,_ size:Double,_ ink:Int,_ weight:NSFont.Weight = .semibold) {
            (s as NSString).draw(at:NSPoint(x:x,y:y),withAttributes:[.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:color(ink)])
        }
        func dot(_ x:Double,_ y:Double,_ r:Double,_ ink:Int) {
            color(ink).setFill()
            NSBezierPath(ovalIn:NSRect(x:x-r,y:y-r,width:r*2,height:r*2)).fill()
        }
        func map(_ a:P)->NSPoint {NSPoint(x:935+a.x,y:606-a.y)}
        func path(_ points:[P])->NSBezierPath {
            let line=NSBezierPath()
            line.move(to:map(points[0]))
            for a in points.dropFirst() {line.line(to:map(a))}
            line.lineCapStyle = .round
            line.lineJoinStyle = .round
            return line
        }
        func stroke(_ line:NSBezierPath,_ w:Double,_ ink:Int) {
            color(ink).setStroke();line.lineWidth=w;line.stroke()
        }
        rect(0,0,1440,960,paper)
        rect(0,826,1440,134,pine)
        text("Cuttle Brook",36,842,81,paper,.bold)
        text("LOCAL NATURE RESERVE",900,872,37,0xe3edbc)
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect:NSRect(x:32,y:48,width:804,height:748)).addClip()
        rect(32,48,804,748,0xe9e5d2)
        let reserve=path(town.greens[12])
        reserve.close()
        color(grass).setFill();reserve.fill()
        stroke(reserve,4,0x719454)
        for b in town.buildings where distance_squared(b.points[0],P(-500,180))<580*580 {
            color(0xd0cbb8).setFill();path(b.points).fill()
        }
        for stream in town.streams {
            var points=[P]()
            for (a,b) in zip(stream,stream.dropFirst()) {
                if let reach=Banks.local.run(a,b) {points+=reach.rows.dropLast().map{$0.centre}}
                else {points.append(a)}
            }
            if let end=stream.last {points.append(end);stroke(path(points),9,blue)}
        }
        for r in town.roads {
            let line=path(r.points)
            let phoenix=r.name=="Phoenix Trail"
            stroke(line,phoenix ? 11:max(3,r.width),phoenix ? trail:0xffffff)
        }
        NSGraphicsContext.saveGraphicsState()
        reserve.addClip()
        for r in town.roads where r.name != "Phoenix Trail" {
            stroke(path(r.points),4,pine)
        }
        NSGraphicsContext.restoreGraphicsState()
        for site in Self.sites {
            let a=map(site.p)
            dot(a.x,a.y,12,paper);dot(a.x,a.y,8,pine)
        }
        let here=map(p)
        dot(here.x,here.y,23,paper);dot(here.x,here.y,18,red);dot(here.x,here.y,6,paper)
        NSGraphicsContext.restoreGraphicsState()
        rect(55,69,100,6,pine)
        for x in [55.0,150] {rect(x,70,5,12,pine)}
        text("100 m",55,84,21,pine)
        text("N ↑",741,730,33,pine)
        text("YOU ARE HERE",881,745,29,red,.bold)
        text(name,880,663,56,pine,.bold)
        rect(881,640,507,3,0xbaac8d)
        for (i,item) in [("Nature reserve",grass),("Cuttle Brook",blue),("Paths",pine),("Phoenix Trail",trail)].enumerated() {
            let y=555-Double(i)*74
            rect(885,y+15,64,i==0 ? 20:9,item.1)
            text(item.0,981,y,35,pine)
        }
        rect(881,298,507,3,0xbaac8d)
        text("Explore Thame",881,228,41,pine,.bold)
        text("Follow the brook between",881,170,32,pine,.regular)
        text("Spring Path and the trail.",881,126,32,pine,.regular)
        text("© OpenStreetMap contributors",881,50,24,pine)
        return bitmap.cgImage!
    }

    static func check(_ world:World) {
        for s in sites {
            let base=world.survey.height(s.p)
            func ray(_ x:Double,_ y:Double)->Contact? {
                let centre=s.p+s.u*x
                return world.contact(v(centre+s.n*0.29,base+y),v(centre-s.n*0.29,base+y))
            }
            print("Reserve board",s.id,s.p,"approach",world.clear(s.p+s.n*1.1))
            precondition(inside(s.p,world.town.boundary) && !world.clear(s.p) && world.clear(s.p+s.n*1.1))
            var walk=Run(exploring:true)
            walk.position=s.p+s.n*1.1
            walk.yaw=atan2(s.n.x,s.n.y)
            for _ in 0..<72 {
                _=walk.advance(Run.step,Controls(move:P(0,1)))
                precondition(world.clear(walk.position))
            }
            let gap=dot(walk.position-s.p,s.n)
            precondition(gap>=0.424 && gap<0.47)
            for _ in 0..<36 {_=walk.advance(Run.step,Controls(move:P(0,-1)))}
            precondition(dot(walk.position-s.p,s.n)>1.2)
            precondition(ray(0,1.32)?.material == .metal && ray(0,0.58)==nil)
            for side in [-0.68,0.68] {precondition(ray(side,0.6)?.material == .wood)}
        }
    }
}
