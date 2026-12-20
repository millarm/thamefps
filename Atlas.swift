import Cocoa
import simd

struct Viewpoint {
    let name:String, p:P, yaw:Double, pitch:Double
    init(_ name:String,_ p:P,_ toward:P,_ pitch:Double=0.035){
        self.name=name;self.p=p;self.pitch=pitch
        yaw=atan2(p.x-toward.x,p.y-toward.y)
    }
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
    Viewpoint("Lea Park",P(828.208,-137.152),P(829.069,-120.457),0.127)
]

extension Run {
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
    func drawMap(prepareOnly:Bool=false) {
        let h=bounds.height
        let preview=previewRect
        let panel=NSRect(x:24,y:87,width:preview.minX-44,height:h-160)
        let scale=min((panel.width-32)/3000,(panel.height-34)/2100)
        func point(_ p:P)->NSPoint {
            NSPoint(x:panel.midX+(p.x-30)*scale,y:panel.midY-(p.y-84)*scale)
        }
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
                stroke(path(road.points),road.width>=6 ? 0xede2c9:road.width>=3 ? 0xa2b4b8:0x5d7979,max(0.45,road.width*scale))
            }
            NSGraphicsContext.restoreGraphicsState()
            stroke(border,0x80cec7,2)
            let closure=path(Array(town.boundary[town.closure[0]...town.closure[1]]))
            stroke(closure,0x152631,3.8)
            closure.setLineDash([6,3],count:2,phase:0)
            stroke(closure,0xf5ac72,2.4)
            text("THAME",26,h-58,30,white,true)
            text("OXFORDSHIRE   /   TOWN MAP",160,h-50,12,accent)
            text("N ↑",panel.minX+17,panel.maxY-32,15,white)
            let barX=panel.minX+19, barY=panel.minY+19
            white.setFill();NSRect(x:barX,y:barY,width:scale*250,height:2).fill()
            text("250 m",barX,barY+6,10,white)
            text("EXPLORE",x,h-52,13,accent)
            text("▲  Your position",26,62,11,orange)
            text("━━  Road boundary",162,62,11,accent)
            text("┄┄  Southwest closure",307,62,11,orange)
            text("↑ ↓  Select     Return / A  Travel     M / B  Close",26,26,13,white)
            text("© OpenStreetMap contributors",x,26,10,white)
            base.unlockFocus()
            cacheMap(base)
        }
        if prepareOnly {return}
        if mapBackdrop==nil {mapBase?.draw(in:bounds)}
        text(String(format:"%02d / %02d",selection+1,viewpoints.count),preview.maxX-59,h-52,12,white)
        let gap=min(47,(preview.minY-99)/Double(viewpoints.count-1))
        let highlight=min(36,gap-2)
        let player=point(state.position)
        var markers=[NSPoint]()
        for (i,stop) in viewpoints.enumerated() {
            let anchor=point(stop.p), selected=i==selection, y=preview.minY-35-Double(i)*gap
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
            text(stop.name,x+40,y-1,15,ink,true)
            text("\(Int(distance(stop.p,state.position)))m",preview.maxX-50,y,11,ink)
            let rect=NSRect(x:p.x-10,y:p.y-10,width:20,height:20)
            let dot=NSBezierPath(ovalIn:rect)
            color(0x10232f).setFill();dot.fill()
            ink.setStroke();dot.lineWidth=selected ? 2.5:1;dot.stroke()
            text("\(i+1)",p.x,p.y-7,12,ink,true,true)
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
