import SceneKit
import Cocoa
import simd

struct Viewpoint {
    let name:String, p:P, yaw:Double, pitch:Double
    init(_ name:String,_ p:P,_ toward:P,_ pitch:Double=0.035){
        self.name=name;self.p=p;self.pitch=pitch
        yaw=atan2(p.x-toward.x,p.y-toward.y)
    }
}
private func pubPoint(_ x:Double,_ z:Double)->P {
    let a=P(-202.49,-160.59),u=normalize(P(-226.71,-175.27)-a)
    return a+u*x+P(-u.y,u.x)*z
}
let viewpoints=[
    Viewpoint("Town Hall",P(-34,-13),P(-5,-5),0.22),
    Viewpoint("St Mary’s Church",P(-261.69,-347.24),P(-236.8,-391.9),0.16),
    Viewpoint("Thame Museum",P(-189.58,-164.08),P(-187.52,-174.47),0.18),
    Viewpoint("Cuttle Brook",P(-483.35,380.25),P(-474.97,362.49),-0.16),
    Viewpoint("Phoenix Trail",Rail.point(6.6,-19.8),Rail.point(6.73,-5),0.012),
    Viewpoint("Elms Park",Elms.gate(-1.06,7.88),Elms.gate(0,0),0.015),
    Viewpoint("Business Park",P(709.97,826.46),P(673.2,797.1),0.04),
    Viewpoint("Cornmarket",Bank.point(1.3,17.4),Bank.centre,0.213),
    Viewpoint("Bell Lane",BellLane.point(5.8,14.2),BellLane.point(2.7,0),0.157),
    Viewpoint("Chinnor Road",P(730.731,634.651),P(743.524,627.672),0.127),
    Viewpoint("Lea Park",P(828.208,-137.152),P(829.069,-120.457),0.127),
    Viewpoint("Pearce Gardens",Pearce.at(-6.01,5.83),Pearce.centre,0.212),
    Viewpoint("The Thatch",pubPoint(10.9,13.4),pubPoint(14.24,0),0.154),
    Viewpoint("Greyhound Walk",Greyhound.at(-4.3),Greyhound.at(4),0.125),
    Viewpoint("Ireton Court",P(261.45,-460.67),P(278.2,-448.1),-0.058),
    Viewpoint("Southern Road Rec",P(-171.75,235),P(-176,230),-0.155),
    Viewpoint("Chinnor Bridge",P(976.22,797.46),P(995.93,802.25),0.074),
    Viewpoint("Upper High Street",P(127.07,126.5),P(153.95,101.88),0.043),
    Viewpoint("Playing Fields",Field.hockey.at(29,7),Field.hockey.at(45.7,0),-0.042),
    Viewpoint("Church Meadow",P(-163,-286),P(-178,-316),0.03),
    Viewpoint("Tennis Courts",P(874,454),P(886,432),-0.092)
]

// Use the original mapped recreation outlines for both the HUD and map.
// Pick by an interior point so an import can reorder the polygons.
enum SportsPlaces {
    static let grounds:[(name:String,outline:[P],fill:Int)]=[
        ("CHURCH MEADOW",P(-79,-341.5),0x386750),
        ("TENNIS COURTS",P(905,461),0x318880),
        ("BOWLING GREEN",P(844.6,425.7),0x51865b)
    ].map { name,point,fill in
        let matches=world.town.greens.filter{inside(point,$0)}
        precondition(matches.count==1,"Expected a single mapped outline for "+name)
        return (name,matches[0],fill)
    }
    static func name(_ p:P)->String? {
        guard (p.x < 10 && p.y < -250) || (p.x>815 && p.y>395 && p.y<500) else {return nil}
        return grounds.first{inside(p,$0.outline)}?.name
    }
}

enum Waypoint:Equatable {
    case stop(Int), pin(P)
    var point:P {
        switch self {
        case .stop(let i):return viewpoints[i].p
        case .pin(let p):return p
        }
    }
    var name:String {
        switch self {
        case .stop(let i):return viewpoints[i].name
        case .pin:return "Dropped pin"
        }
    }
}

extension Run {
    mutating func toggleWaypoint(_ index:Int) {
        guard exploring && viewpoints.indices.contains(index) else {return}
        waypoint=waypoint == .stop(index) ? nil:.stop(index)
    }
    // A pin guides a walk. Never use an arbitrary point as a spawn.
    // Reject the exterior before searching for a nearby clear foot position.
    mutating func dropPin(_ p:P)->Bool {
        guard exploring,inside(p,world.town.boundary) else {return false}
        if world.clear(p) {waypoint = .pin(p);return true}
        for radius in 1...8 {
            let count=radius*8
            for i in 0..<count {
                let t=Double(i)*2*Double.pi/Double(count)
                let q=p+Double(radius)*P(cos(t),sin(t))
                if world.clear(q) {waypoint = .pin(q);return true}
            }
        }
        return false
    }
    // Project the destination onto the player's horizontal basis, so a
    // target behind the camera remains readable even when looking up.
    var guide:(stop:Waypoint,metres:Double,direction:P)? {
        guard exploring,let waypoint else {return nil}
        let delta=waypoint.point-position,d=length(delta)
        return (waypoint,d,d<0.001 ? P(0,1):P(dot(right,delta),dot(forward,delta))/d)
    }
    mutating func travel(to index:Int) {
        guard exploring && viewpoints.indices.contains(index) else {return}
        let stop=viewpoints[index]
        guard world.clear(stop.p) else {return}
        self=Run(exploring:true)
        position=stop.p; floorOffset=world.streetRise(position)-0.05; yaw=stop.yaw; pitch=stop.pitch
    }
}

struct TownEdge {
    struct Segment {
        let a,unit,inward:P, span:Double, southwest:Bool
        func along(_ p:P)->Double {dot(p-a,unit)}
        func gap(_ p:P)->Double {distance(p,a+unit*min(span,max(0,along(p))))}
    }
    private var cells=[PKey:[Segment]]()
    private static func cell(_ p:P)->PKey {PKey(Int(floor(p.x/48)),Int(floor(p.y/48)))}

    init(_ town:Town){
        let ring=town.boundary
        for i in ring.indices {
            let a=ring[i], b=ring[(i+1)%ring.count], u=normalize(b-a)
            let section=Segment(a:a,unit:u,inward:P(-u.y,u.x),span:distance(a,b),
                                southwest:(town.closure[0]..<town.closure[1]).contains(i))
            let lo=Self.cell(simd_min(a,b)-P(repeating:25))
            let hi=Self.cell(simd_max(a,b)+P(repeating:25))
            for x in lo.x...hi.x {for y in lo.y...hi.y {cells[PKey(x,y),default:[]].append(section)}}
        }
    }

    func nearest(_ p:P)->(distance:Double,southwest:Bool)? {
        guard let local=cells[Self.cell(p)] else {return nil}
        var best=25.0, southwest=false
        for edge in local {
            let d=edge.gap(p)
            if d<best {best=d; southwest=edge.southwest}
        }
        return best<25 ? (best,southwest):nil
    }

    // Sweep one tick, keeping motion along the boundary independent of the
    // order of the world axes. At a second contact stop short of the corner.
    func slide(_ p:P,_ velocity:P,_ dt:Double)->(point:P,velocity:P)? {
        guard velocity != .zero, let local=cells[Self.cell(p)],
              local.contains(where:{$0.gap(p)<=length(velocity)*dt+1e-5}) else {return nil}
        var start=p, v=velocity, remaining=dt
        for pass in 0...1 {
            var hit:Segment?, first=remaining
            for edge in local {
                let approach = -dot(v,edge.inward)
                guard approach>1e-10 else {continue}
                let gap=dot(start-edge.a,edge.inward)
                guard gap >= -1e-9, gap<=first*approach else {continue}
                let t=max(0,gap/approach), along=edge.along(start+v*t)
                if along >= -1e-9 && along<=edge.span+1e-9 {hit=edge; first=t}
            }
            guard let edge=hit else {return (start+v*remaining,v)}
            start+=v*first+edge.inward*0.00001
            if pass==1 {return (start,.zero)}
            remaining-=first
            v=edge.unit*dot(v,edge.unit)
        }
        return (start,v)
    }
}

func checkEdgeMotion(){
    precondition(world.perimeter.nearest(spawn)==nil)
    precondition(world.perimeter.nearest(Rail.point(7.5,-0.75))?.southwest==true)
    precondition(world.perimeter.nearest(world.town.boundary[0])?.southwest==false)
    for hz in [30,60,120,144] {
        for q in [-0.5,0,0.5] {
            var r=Run(exploring:true)
            r.position=Rail.point(7.5,-0.75)
            r.yaw=atan2(-Rail.n.x,-Rail.n.y)
            let initial=r.position
            for _ in 0..<hz {
                _=r.advance(1/Double(hz),Controls(move:P(q,1)))
                precondition(world.clear(r.position))
            }
            let delta=r.position-initial
            precondition(abs(dot(delta,Rail.n)-0.75)<0.001)
            precondition(abs(dot(delta,Rail.u)+3.90*q)<0.03)
            for _ in 0..<24 {_=r.advance(Run.step,Controls(move:P(0,-1),sprint:true))}
            precondition(dot(r.position-initial,Rail.n)<0)
        }
    }
}

func checkMap(){
    checkEdgeMotion()
    let perimeter=world.town.boundary
    let area=edges(perimeter).reduce(0.0){$0+$1.0.x*$1.1.y-$1.0.y*$1.1.x}/2
    precondition(area>3_540_000 && area<3_565_000)
    var checks=0
    for (a,b) in edges(perimeter) {
        let d=normalize(b-a), inward=P(-d.y,d.x)
        for t in [0.1,0.5,0.9] {
            let mid=a+(b-a)*t
            precondition(!world.clear(mid-inward*0.025))
            precondition(inside(mid+inward*0.025,perimeter))
            let start=mid+inward*0.025
            let hit=world.perimeter.slide(start,d*3-inward*6,Run.step)!
            precondition(inside(hit.point,perimeter) && distance(hit.velocity,d*3)<1e-7)
            precondition(abs(world.perimeter.nearest(start)!.distance-0.025)<1e-5)
            checks+=1
        }
    }
    for p in [P(-1450,150),P(15,-940),P(1400,36),P(1270,1070),P(-500,580),P(365,870)] {
        precondition(!world.clear(p))
    }
    var visit=Run(exploring:true), timed=Run()
    for i in viewpoints.indices {
        visit.travel(to:i);timed.travel(to:i)
        precondition(visit.position==viewpoints[i].p && world.clear(visit.position) && timed.position==spawn)
    }
    for stop in viewpoints.suffix(2) {
        precondition(streetName(stop.p)==stop.name.uppercased())
        // Keep the arrival radius on the playable side of the fence.
        for j in 0..<24 {
            let a=Double(j)*Double.pi/12
            let q=stop.p+P(cos(a),sin(a))*3
            precondition(world.clear(q) && streetName(q)==stop.name.uppercased(),"Arrival at "+stop.name)
        }
    }
    precondition(streetName(P(844.6,425.7))=="BOWLING GREEN")
    precondition(SportsPlaces.name(spawn)==nil)
    visit.toggleWaypoint(11);timed.toggleWaypoint(11)
    precondition(visit.waypoint == .stop(11) && timed.guide==nil)
    visit.toggleWaypoint(11)
    precondition(visit.guide==nil)
    visit.toggleWaypoint(11)
    for yaw in [0.0,Double.pi/2,Double.pi,Double.pi*1.5] {
        visit.yaw=yaw
        for direction in [P(0,1),P(1,0),P(0,-1),P(-1,0)] {
            visit.position=viewpoints[11].p-visit.forward*direction.y*11-visit.right*direction.x*11
            let guide=visit.guide!
            precondition(abs(guide.metres-11)<0.001 && distance(guide.direction,direction)<0.001)
        }
    }
    visit.position=viewpoints[11].p
    _=visit.advance(Run.step,Controls())
    precondition(visit.guide==nil)
    visit.toggleWaypoint(3);visit.travel(to:1)
    precondition(visit.guide==nil)
    // Walking pins never relocate the player and never survive fast travel.
    let goal=Field.goal(-1), post=goal+Field.football.n*3.715
    let original=visit.position
    precondition(!timed.dropPin(goal) && timed.guide==nil)
    precondition(visit.dropPin(goal) && visit.waypoint == .pin(goal) && visit.position==original)
    precondition(!visit.dropPin(P(-500,580)) && visit.waypoint == .pin(goal))
    precondition(!world.clear(post) && visit.dropPin(post))
    let snapped=visit.waypoint!.point
    precondition(world.clear(snapped) && distance(snapped,post)<=1.01)
    visit.toggleWaypoint(0)
    precondition(visit.waypoint == .stop(0))
    precondition(visit.dropPin(goal))
    visit.travel(to:viewpoints.count-1)
    precondition(visit.guide==nil && world.clear(visit.position))
    let nearby=visit.position+P(2.5,0)
    precondition(visit.dropPin(nearby))
    _=visit.advance(Run.step,Controls())
    precondition(visit.guide==nil)
    print("Validated custom pin replacement, arrival, exterior rejection, goalpost snap and challenge lock")
    for size in [NSSize(width:800,height:540),NSSize(width:1024,height:576),
                 NSSize(width:1200,height:720),NSSize(width:1920,height:1080)] {
        let hud=HUD(frame:NSRect(origin:.zero,size:size))
        precondition(hud.mapAction(at:.zero)==nil)
        hud.mapOpen=true
        precondition(hud.stopRow(0).height>=13.5 && hud.stopRow(0).maxY<hud.previewRect.minY)
        precondition(hud.stopRow(viewpoints.count-1).minY>hud.travelButton.maxY)
        func centre(_ r:NSRect)->NSPoint {NSPoint(x:r.midX,y:r.midY)}
        for stop in viewpoints {
            hud.state.position=stop.p
            let pins=hud.mapMarkers()
            for i in viewpoints.indices {
                precondition(hud.mapPanel.insetBy(dx:10,dy:10).contains(pins[i]))
                precondition(hud.mapAction(at:pins[i]) == .preview(i))
                precondition(hud.mapAction(at:centre(hud.stopRow(i))) == .preview(i))
                for j in 0..<i {precondition(hypot(pins[i].x-pins[j].x,pins[i].y-pins[j].y)>=22)}
            }
        }
        for target in [spawn,Field.hockey.centre,Field.football.centre,Field.rugby.centre] {
            precondition(distance(hud.mapLocation(hud.point(target))!,target)<1e-8)
        }
        precondition(hud.mapLocation(centre(hud.previewRect))==nil)
        hud.movePinCursor(P(1,1),1.0/60)
        precondition(hud.pinCursor==nil)
        hud.movePinCursor(.zero,1.0/60)
        hud.movePinCursor(P(0.5,0.5),1.0/60)
        let shift=hud.pinCursor!-hud.state.position
        precondition(shift.x>0 && abs(shift.x+shift.y)<1e-8)
        for _ in 0..<150 {hud.movePinCursor(P(1,1),0.05)}
        precondition(hud.mapPanel.contains(hud.point(hud.pinCursor!)))
        precondition(hud.mapAction(at:centre(hud.markButton)) == .mark)
        precondition(hud.mapAction(at:centre(hud.travelButton)) == .travel)
        precondition(hud.mapAction(at:centre(hud.closeButton)) == .close)
        precondition(hud.mapAction(at:centre(hud.previewRect))==nil)
    }
    print("Validated \(checks) boundary pairs, \(viewpoints.count) exploration stops, challenge travel lock")
}

extension HUD {
    private var compactStops:Bool {bounds.height<640}
    var previewRect:NSRect {
        let w=bounds.width, h=bounds.height
        let width=round(min(424,max(248,min(w*0.29,(h-300)*1.05))))
        let height=round(min(width*0.54,h-417))
        return NSRect(x:w-24-width,y:h-(compactStops ? 63:73)-height,width:width,height:height)
    }
    func previewViewport(_ size:CGSize)->CGRect {
        let r=previewRect, sx=size.width/bounds.width, sy=size.height/bounds.height
        return CGRect(x:r.minX*sx,y:(bounds.height-r.maxY)*sy,width:r.width*sx,height:r.height*sy).integral
    }
    enum MapAction:Equatable {case preview(Int), mark, travel, close}
    var mapPanel:NSRect {NSRect(x:24,y:87,width:previewRect.minX-44,height:bounds.height-160)}
    var mapScale:Double {min((mapPanel.width-32)/3000,(mapPanel.height-34)/2100)}
    func mapLocation(_ q:NSPoint)->P? {
        guard mapPanel.contains(q) else {return nil}
        return P(30,84)+P(q.x-mapPanel.midX,mapPanel.midY-q.y)/mapScale
    }
    func movePinCursor(_ stick:P,_ dt:Double) {
        guard mapOpen else {return}
        // Ignore the look input that was held while opening the map.
        if stick == .zero {cursorReady=true;return}
        guard cursorReady else {return}
        let start=pinCursor ?? state.waypoint?.point ?? state.position
        let travel=stick*min(0.05,dt)*min(390,mapPanel.width*0.56)
        let old=point(start), q=NSPoint(x:old.x+travel.x,y:old.y+travel.y)
        let r=mapPanel.insetBy(dx:8,dy:8)
        pinCursor=mapLocation(NSPoint(x:min(r.maxX,max(q.x,r.minX)),y:min(r.maxY,max(q.y,r.minY))))
        pinError=false
        needsDisplay=true
    }
    func point(_ p:P)->NSPoint {
        NSPoint(x:mapPanel.midX+(p.x-30)*mapScale,y:mapPanel.midY-(p.y-84)*mapScale)
    }
    private var firstStopY:Double {previewRect.minY-(compactStops ? 18:27)}
    private var stopSpacing:Double {min(47,(firstStopY-(compactStops ? 61:72))/Double(viewpoints.count-1))}
    func stopRow(_ i:Int)->NSRect {
        let mid=firstStopY-Double(i)*stopSpacing
        return NSRect(x:previewRect.minX,y:mid-stopSpacing/2,width:previewRect.width,height:stopSpacing)
    }
    var markButton:NSRect {NSRect(x:travelButton.minX-174,y:16,width:166,height:32)}
    var travelButton:NSRect {NSRect(x:previewRect.maxX-248,y:16,width:136,height:32)}
    var closeButton:NSRect {NSRect(x:travelButton.maxX+8,y:16,width:previewRect.maxX-travelButton.maxX-8,height:32)}
    func mapMarkers()->[NSPoint] {
        let panel=mapPanel
        let player=point(state.position)
        var markers=[NSPoint]()
        for (i,stop) in viewpoints.enumerated() {
            let anchor=point(stop.p)
            // Keep the closely spaced High Street stops legible at window scale.
            var p=anchor
            switch i {
            case 2:p.x-=16;p.y+=5
            case 8:p.x+=8;p.y+=13
            case 7:p.x+=15;p.y-=7
            case 18:p.y+=23
            default:break
            }
            // The player can be standing exactly on the numbered stop.
            // Find the closest free label position, retaining the true anchor.
            func free(_ q:NSPoint)->Bool {
                if hypot(player.x-q.x,player.y-q.y)<22 {return false}
                return !markers.contains{hypot(q.x-$0.x,q.y-$0.y)<22}
            }
            if !free(p) {
                search: for radius in [23.0,33.0,46.0] {
                    for j in 0..<12 {
                        let angle=Double(j)*Double.pi/6
                        let q=NSPoint(x:anchor.x-radius*cos(angle),y:anchor.y+radius*sin(angle))
                        if panel.insetBy(dx:12,dy:12).contains(q) && free(q) {
                            p=q;break search
                        }
                    }
                }
            }
            markers.append(p)
        }
        return markers
    }
    func mapAction(at q:NSPoint)->MapAction? {
        guard mapOpen else {return nil}
        if markButton.contains(q) {return .mark}
        if travelButton.contains(q) {return .travel}
        if closeButton.contains(q) {return .close}
        for i in viewpoints.indices where stopRow(i).contains(q) {return .preview(i)}
        for (i,p) in mapMarkers().enumerated() where hypot(p.x-q.x,p.y-q.y)<=11 {
            return .preview(i)
        }
        return nil
    }
    func drawMap(prepareOnly:Bool=false) {
        let h=bounds.height,preview=previewRect,panel=mapPanel,scale=mapScale
        func text(_ s:String,_ x:Double,_ y:Double,_ size:Double,_ ink:NSColor,_ strong:Bool=false,_ centre:Bool=false){
            let font=strong ? NSFont.systemFont(ofSize:size,weight:.semibold):NSFont.monospacedSystemFont(ofSize:size,weight:.medium)
            drawLine(s,font,ink,x,y,centre ? 0.5:0,shadow:false)
        }
        func path(_ pts:[P],_ closed:Bool=false)->NSBezierPath {
            let g=NSBezierPath()
            g.move(to:point(pts[0]))
            for p in pts.dropFirst() {g.line(to:point(p))}
            if closed {g.close()}
            return g
        }
        func stroke(_ line:NSBezierPath,_ tint:Int,_ width:Double) {
            color(tint).setStroke(); line.lineWidth=width;line.lineJoinStyle = .round;line.stroke()
        }
        let x=preview.minX
        // A selection changes the marker, list and 3D view only. Keep the
        // thousands of static building outlines in a resolution-aware image.
        if mapBase?.size != bounds.size {
            let base=NSImage(size:bounds.size)
            base.lockFocus()
            let town=world.town
            let border=path(town.boundary,true)
            let mask=NSBezierPath(rect:bounds)
            let opening=NSBezierPath(roundedRect:preview,xRadius:10,yRadius:10)
            mask.append(opening)
            mask.windingRule = .evenOdd
            color(0x0d1a24).setFill();mask.fill()
            color(0x40585e).setStroke();opening.lineWidth=1;opening.stroke()
            color(0x152631).setFill();NSBezierPath(roundedRect:panel,xRadius:10,yRadius:10).fill()
            NSGraphicsContext.saveGraphicsState()
            border.addClip()
            color(0x233640).setFill();border.fill()
            color(0x285346).setFill()
            for green in town.greens {path(green,true).fill()}
            for ground in SportsPlaces.grounds {
                let area=path(ground.outline,true)
                color(ground.fill).setFill()
                area.fill()
                stroke(area,0x93b9a2,0.75)
            }
            for field in Field.all {
                let h=field.half, at=field.at
                let area=path([at(-h.x,-h.y),at(h.x,-h.y),at(h.x,h.y),at(-h.x,h.y)],true)
                color(field.way==Field.hockey.way ? 0x318880:0x46795c).setFill()
                area.fill()
                stroke(area,0x93b9a2,0.75)
                stroke(path([at(0,-h.y),at(0,h.y)]),0x93b9a2,0.65)
            }
            for stream in town.streams {
                var points=[P]()
                for (a,b) in zip(stream,stream.dropFirst()) {
                    if let reach=Banks.local.run(a,b) {points+=reach.rows.dropLast().map{$0.centre}}
                    else {points.append(a)}
                }
                if let end=stream.last {points.append(end);stroke(path(points),0x588fb5,1.3)}
            }
            color(0x617078).setFill()
            for b in town.buildings+world.survey.buildings+world.highStreetInfill() {
                path(b.points,true).fill()
                guard let home=world.homes[b.id] else {continue}
                if let wing=home.wing {path(wing.plan(home),true).fill()}
                if let i=Cromwell.ids.firstIndex(of:b.id) {path(Cromwell.plan(home,i),true).fill()}
            }
            for road in town.roads {
                stroke(path(road.points),road.grass==true ? 0x54735c:road.width>=6 ? 0xede2c9:road.width>=3 ? 0xa2b4b8:0x5d7979,max(0.45,road.width*scale))
            }
            let works=path(SouthernWorks.fence,true)
            color(0xa86847).setFill();works.fill()
            stroke(works,0xf5ac72,1.15)
            NSGraphicsContext.restoreGraphicsState()
            stroke(border,0x80cec7,2)
            let closure=path(Array(town.boundary[town.closure[0]...town.closure[1]]))
            stroke(closure,0x152631,3.8)
            closure.setLineDash([6,3],count:2,phase:0)
            stroke(closure,0xf5ac72,2.4)
            text("THAME",26,h-58,30,white,true)
            text(panel.maxX<556 ? "OXFORDSHIRE":"OXFORDSHIRE   /   TOWN MAP",160,h-50,12,accent)
            text("N ↑",panel.minX+17,panel.maxY-32,15,white)
            let barX=panel.minX+19, barY=panel.minY+19
            white.setFill();NSRect(x:barX,y:barY,width:scale*250,height:2).fill()
            text("250 m",barX,barY+6,10,white)
            text("EXPLORE",x,h-52,13,accent)
            text("▲  Your position",26,62,11,orange)
            text("━━  Road boundary",162,62,11,accent)
            text("┄┄  Southwest closure",307,62,11,orange)
            text("■  Works",466,62,11,orange)

            text("© OpenStreetMap contributors",panel.maxX-174,h-50,10,white)
            for (r,title,fill,ink) in [(travelButton,"Travel  ↵ / A",accent,color(0x10232f)),
                                      (closeButton,"Close  M / B",color(0x29414d),white)] {
                fill.setFill()
                NSBezierPath(roundedRect:r,xRadius:7,yRadius:7).fill()
                text(title,r.midX,r.midY-7,13,ink,true,true)
            }
            base.unlockFocus()
            cacheMap(base)
        }
        if prepareOnly {return}
        if mapBackdrop==nil {mapBase?.draw(in:bounds)}
        let marked=state.waypoint == .stop(selection)
        let hint=pinError ? "Choose open ground inside the map" :
            pinCursor != nil ? "P / X   Drop pin     ↑ ↓   Browse stops":"Right-click or use right stick to pin"
        text(hint,26,36,12,pinError ? orange:white,true)
        text(state.waypoint == nil ? "Select a stop with a click or ↑ ↓":"Delete / Y   Clear waypoint",26,18,11,accent)

        color(0x29414d).setFill()
        NSBezierPath(roundedRect:markButton,xRadius:7,yRadius:7).fill()
        text(pinCursor != nil ? "Drop pin  P / X":marked ? "Unmark  P / X":"Set waypoint  P / X",markButton.midX,markButton.midY-7,13,marked ? orange:white,true,true)
        text(String(format:"%02d / %02d",selection+1,viewpoints.count),preview.maxX-59,h-52,12,white)
        let gap=stopSpacing
        let highlight=min(36,gap-2)
        let walk=navigator.goal==state.waypoint ? navigator.progress:nil
        if let walk {
            let line=path([state.position]+walk.points)
            line.lineCapStyle = .round
            stroke(line,0x0c202a,5)
            stroke(line,0xffa45b,2.7)
        } else if let target=state.waypoint?.point {
            let leader=path([state.position,target])
            leader.setLineDash([3,5],count:2,phase:0)
            stroke(leader,0xff9d60,1.4)
        }
        if let target=state.waypoint {
            let length=walk?.distanceLeft(state.position) ?? distance(target.point,state.position)
            let mode=walk != nil ? "WALK":navigator.pending ? "FINDING ROUTE":"DIRECT"
            let info=navigator.pending ? mode:"\(Int(length.rounded())) m   "+mode
            let chip=NSRect(x:panel.maxX-141,y:panel.maxY-39,width:128,height:26)
            color(0x10232f).setFill()
            NSBezierPath(roundedRect:chip,xRadius:6,yRadius:6).fill()
            text(info,chip.midX,chip.midY-7,12,orange,true,true)
        }
        let markers=mapMarkers()
        for (i,stop) in viewpoints.enumerated() {
            let anchor=point(stop.p),p=markers[i],selected=i==selection,y=stopRow(i).midY-8
            if p != anchor {
                let leader=NSBezierPath()
                leader.move(to:anchor);leader.line(to:p)
                stroke(leader,0x10232f,3)
                stroke(leader,selected ? 0x80cec7:0xffffff,1.3)
            }
            let ink=selected ? accent:white
            if selected {
                color(0x223843).setFill()
                NSBezierPath(roundedRect:NSRect(x:x,y:y+8-highlight/2,width:preview.width,height:highlight),xRadius:6,yRadius:6).fill()
            }
            text(String(format:"%02d",i+1),x+10,y,gap<16 ? 12:13,ink)
            text(stop.name,x+40,y-1,gap<16 ? 12:gap<22 ? 13:15,ink,true)
            let metres=state.waypoint == .stop(i) ? walk?.distanceLeft(state.position):nil
            text("\(Int(metres?.rounded() ?? distance(stop.p,state.position)))m",preview.maxX-50,y,11,metres==nil ? ink:orange)
            let rect=NSRect(x:p.x-10,y:p.y-10,width:20,height:20)
            let dot=NSBezierPath(ovalIn:rect)
            color(0x10232f).setFill();dot.fill()
            ink.setStroke();dot.lineWidth=selected ? 2.5:1;dot.stroke()
            text("\(i+1)",p.x,p.y-7,12,ink,true,true)
            if state.waypoint == .stop(i) {
                orange.setFill()
                NSBezierPath(ovalIn:NSRect(x:p.x+4,y:p.y+4,width:7,height:7)).fill()
                NSBezierPath(ovalIn:NSRect(x:x+29,y:y+5,width:6,height:6)).fill()
            }
        }
        if case .pin(let target)=state.waypoint {
            let q=point(target)
            let pin=NSBezierPath()
            pin.move(to:q)
            pin.line(to:NSPoint(x:q.x-6,y:q.y+9))
            pin.line(to:NSPoint(x:q.x+6,y:q.y+9))
            pin.close()
            pin.appendOval(in:NSRect(x:q.x-7,y:q.y+6,width:14,height:14))
            stroke(pin,0x10232f,3)
            orange.setFill();pin.fill()
            color(0x10232f).setFill()
            NSBezierPath(ovalIn:NSRect(x:q.x-3,y:q.y+10,width:6,height:6)).fill()
        }
        if let location=pinCursor {
            let q=point(location)
            let cursor=NSBezierPath(ovalIn:NSRect(x:q.x-7,y:q.y-7,width:14,height:14))
            for s in [-1.0,1.0] {
                cursor.move(to:NSPoint(x:q.x+4*s,y:q.y));cursor.line(to:NSPoint(x:q.x+12*s,y:q.y))
                cursor.move(to:NSPoint(x:q.x,y:q.y+4*s));cursor.line(to:NSPoint(x:q.x,y:q.y+12*s))
            }
            stroke(cursor,0x10232f,4);stroke(cursor,pinError ? 0xff9d60:0xffffff,1.6)
        }
        let p=point(state.position)
        let arrow=NSBezierPath()
        for (i,v) in [state.forward*11,-state.forward*7-state.right*6,-state.forward*4,-state.forward*7+state.right*6].enumerated() {
            let q=NSPoint(x:p.x+v.x,y:p.y-v.y)
            if i==0 {arrow.move(to:q)} else {arrow.line(to:q)}
        }
        arrow.close();stroke(arrow,0x0f1920,3);orange.setFill();arrow.fill()
    }
}

func renderLimits(_ renderer:SCNRenderer) throws {
    let pose=camera.transform, fov=camera.camera!.fieldOfView
    defer {
        camera.transform=pose
        camera.camera!.fieldOfView=fov
        equipment.apply(Run())
    }
    let ring=world.town.boundary, u=normalize(ring[1]-ring[0])
    let road=(ring[0]+ring[1])*0.5+P(-u.y,u.x)*2.7
    let hud=HUD(frame:NSRect(x:0,y:0,width:1024,height:576))
    hud.running=true
    for (name,p,d) in [("bridge",Rail.point(7.5,-0.01),Rail.u),("road",road,u),("trail",Rail.point(6.6,-19.8),Rail.n)] {
        var run=Run(exploring:name != "road")
        run.position=p;run.floorOffset=world.streetRise(p)-0.05
        run.yaw=atan2(-d.x,-d.y)
        camera.position=sc(run.eye)
        camera.eulerAngles=sc(V(run.pitch,run.yaw,0))
        camera.camera!.fieldOfView=67
        equipment.apply(run)
        hud.state=run;hud.street=streetName(p)
        let image=renderer.daylightShot(atTime:0,with:hud.bounds.size,antialiasingMode:.multisampling4X)
        try hud.snapshot(image,"edge-"+name)
    }
    for stop in LiveProfile.tourStops.suffix(2) {
        precondition(world.clear(stop.p))
        var view=Run(exploring:true)
        view.position=stop.p;view.pitch=stop.pitch;view.yaw=stop.yaw
        camera.position=sc(view.eye);camera.eulerAngles=sc(V(view.pitch,view.yaw,0))
        camera.camera!.fieldOfView=51
        equipment.apply(view)
        let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
        let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
        try png.write(to:URL(fileURLWithPath:"build/fringe-"+(stop.p.x<0 ? "west":"south")+".png"))
    }
    for (label,p,aim) in [("west",P(1196,1073),P(1098,1104)),
                          ("east",P(1073,1098.2),P(1148,1096)),
                          ("homes",P(973,1068),P(948,1098))] {
        precondition(world.clear(p))
        var view=Run(exploring:true)
        view.position=p;view.yaw=atan2(p.x-aim.x,p.y-aim.y)
        camera.position=sc(view.eye);camera.eulerAngles=sc(V(-0.035,view.yaw,0))
        camera.camera!.fieldOfView=43
        equipment.apply(view)
        let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:640),antialiasingMode:.multisampling4X)
        let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
        try png.write(to:URL(fileURLWithPath:"build/wenman-"+label+".png"))
    }
    // Approximate views looking back along the left lane at the two
    // Geograph stations. The supplied grid references are off the road.
    let poses:[(String,Int,Double,Double,Double,Double,Double,CGFloat,CGFloat)]=[
        ("4097009",21,0.17,1.392,1.362,0.08026,0.03281,27.754,900),
        ("3021386",24,0.145,1.943,1.409,-0.10479,-0.02489,35.543,800)
    ]
    for (name,i,t,lateral,eye,yaw,pitch,fov,width) in poses {
        let forward=normalize(ring[i]-ring[i+1]), left=P(forward.y,-forward.x)
        let p=ring[i]+(ring[i+1]-ring[i])*t+left*lateral
        precondition(world.clear(p))
        var view=Run(exploring:true)
        view.position=p;view.yaw=atan2(-forward.x,-forward.y)+yaw
        view.floorOffset=eye-1.67
        camera.position=sc(view.eye)
        camera.eulerAngles=sc(V(pitch,view.yaw,0))
        camera.camera!.fieldOfView=fov
        equipment.apply(view)
        let shot=renderer.daylightShot(atTime:0,with:CGSize(width:width,height:600),antialiasingMode:.multisampling4X)
        let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
        try png.write(to:URL(fileURLWithPath:"build/bypass-"+name+".png"))
    }
}
