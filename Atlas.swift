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
    Viewpoint("Southern Road Rec",P(-171.75,235),P(-176,230),-0.155)
]

extension Run {
    mutating func toggleWaypoint(_ index:Int) {
        guard exploring && viewpoints.indices.contains(index) else {return}
        waypoint=waypoint==index ? nil:index
    }
    // Project the destination onto the player's horizontal basis, so a
    // target behind the camera remains readable even when looking up.
    var guide:(stop:Viewpoint,metres:Double,direction:P)? {
        guard exploring,let waypoint else {return nil}
        let stop=viewpoints[waypoint],delta=stop.p-position,d=length(delta)
        return (stop,d,d<0.001 ? P(0,1):P(dot(right,delta),dot(forward,delta))/d)
    }
    mutating func travel(to index:Int) {
        guard exploring && viewpoints.indices.contains(index) else {return}
        let stop=viewpoints[index]
        guard world.clear(stop.p) else {return}
        self=Run(exploring:true)
        position=stop.p; floorOffset=world.streetRise(position)-0.05; yaw=stop.yaw; pitch=stop.pitch
    }
}

extension World {
    func edgeDistance(_ p:P)->Double {
        var best=Double.infinity
        var a=town.boundary.last!
        for b in town.boundary {
            let d=b-a
            let t=min(1,max(0,dot(p-a,d)/max(1e-10,dot(d,d))))
            best=min(best,distance_squared(p,a+t*d)); a=b
        }
        return sqrt(best)
    }
}

func checkMap(){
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
    visit.toggleWaypoint(11);timed.toggleWaypoint(11)
    precondition(visit.waypoint==11 && timed.guide==nil)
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
    for size in [NSSize(width:800,height:540),NSSize(width:1024,height:576),
                 NSSize(width:1200,height:720),NSSize(width:1920,height:1080)] {
        let hud=HUD(frame:NSRect(origin:.zero,size:size))
        precondition(hud.mapAction(at:.zero)==nil)
        hud.mapOpen=true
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
        precondition(hud.mapAction(at:centre(hud.markButton)) == .mark)
        precondition(hud.mapAction(at:centre(hud.travelButton)) == .travel)
        precondition(hud.mapAction(at:centre(hud.closeButton)) == .close)
        precondition(hud.mapAction(at:centre(hud.previewRect))==nil)
    }
    print("Validated \(checks) boundary pairs, \(viewpoints.count) exploration stops, challenge travel lock")
}

extension HUD {
    var previewRect:NSRect {
        let w=bounds.width, h=bounds.height
        let width=round(min(424,max(248,min(w*0.29,(h-300)*1.05))))
        let height=round(min(width*0.54,h-417))
        return NSRect(x:w-24-width,y:h-73-height,width:width,height:height)
    }
    func previewViewport(_ size:CGSize)->CGRect {
        let r=previewRect, sx=size.width/bounds.width, sy=size.height/bounds.height
        return CGRect(x:r.minX*sx,y:(bounds.height-r.maxY)*sy,width:r.width*sx,height:r.height*sy).integral
    }
    enum MapAction:Equatable {case preview(Int), mark, travel, close}
    var mapPanel:NSRect {NSRect(x:24,y:87,width:previewRect.minX-44,height:bounds.height-160)}
    var mapScale:Double {min((mapPanel.width-32)/3000,(mapPanel.height-34)/2100)}
    private func point(_ p:P)->NSPoint {
        NSPoint(x:mapPanel.midX+(p.x-30)*mapScale,y:mapPanel.midY-(p.y-84)*mapScale)
    }
    private var stopSpacing:Double {min(47,(previewRect.minY-99)/Double(viewpoints.count-1))}
    func stopRow(_ i:Int)->NSRect {
        let mid=previewRect.minY-27-Double(i)*stopSpacing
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
            for stream in town.streams {
                var points=[P]()
                for (a,b) in zip(stream,stream.dropFirst()) {
                    if let reach=Banks.local.run(a,b) {points+=reach.rows.dropLast().map{$0.centre}}
                    else {points.append(a)}
                }
                if let end=stream.last {points.append(end);stroke(path(points),0x588fb5,1.3)}
            }
            color(0x617078).setFill()
            for b in town.buildings+world.survey.buildings+world.highStreetInfill() {path(b.points,true).fill()}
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
            text("Click a pin or use ↑ ↓ to preview",26,26,13,white)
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
        let marked=state.waypoint==selection
        color(0x29414d).setFill()
        NSBezierPath(roundedRect:markButton,xRadius:7,yRadius:7).fill()
        text(marked ? "Unmark  P / X":"Set waypoint  P / X",markButton.midX,markButton.midY-7,13,marked ? orange:white,true,true)
        text(String(format:"%02d / %02d",selection+1,viewpoints.count),preview.maxX-59,h-52,12,white)
        let gap=stopSpacing
        let highlight=min(36,gap-2)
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
            text(String(format:"%02d",i+1),x+10,y,13,ink)
            text(stop.name,x+40,y-1,gap<22 ? 13:15,ink,true)
            text("\(Int(distance(stop.p,state.position)))m",preview.maxX-50,y,11,ink)
            let rect=NSRect(x:p.x-10,y:p.y-10,width:20,height:20)
            let dot=NSBezierPath(ovalIn:rect)
            color(0x10232f).setFill();dot.fill()
            ink.setStroke();dot.lineWidth=selected ? 2.5:1;dot.stroke()
            text("\(i+1)",p.x,p.y-7,12,ink,true,true)
            if i==state.waypoint {
                orange.setFill()
                NSBezierPath(ovalIn:NSRect(x:p.x+4,y:p.y+4,width:7,height:7)).fill()
                NSBezierPath(ovalIn:NSRect(x:x+29,y:y+5,width:6,height:6)).fill()
            }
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
