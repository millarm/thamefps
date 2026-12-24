import Cocoa
import CoreText
import simd

private final class MapBackdrop:NSView {
    override func hitTest(_ point:NSPoint)->NSView? {nil}
}

extension Run {
    /// Keep a clean reticle between automatic pulses, even while fragments
    /// and sparks from a previous impact are still in the world.
    var confirmation:(core:Bool,alpha:Double,spread:Double)? {
        guard !exploring,let burst=bursts.last else {return nil}
        let age=max(0,effectTime-burst.time)
        guard age<0.135 else {return nil}
        let t=max(0,(age-0.065)/0.07)
        return (burst.layer==0,1-t*t*(3-2*t),3*exp(-age*48))
    }
}

final class HUD:NSView {
    /// Project the target centre into the current camera frustum. Behind
    /// the player, use the shorter turn instead of mirroring the projection.
    static func turnHint(_ run:Run,_ aspect:Double)->P? {
        guard !run.exploring && run.result == .playing else {return nil}
        let d=run.target-run.eye, right=v(run.right,0), forward=run.direction
        let up=cross(right,forward)
        let depth=dot(d,forward), x=dot(d,right), y=dot(d,up)
        let half=depth*tan((67-24*run.zoom)*Double.pi/360)
        if depth>0 && abs(x)<=half*aspect && abs(y)<=half {return nil}
        if depth>0 {return normalize(P(x,y))}
        let flat=P(d.x,d.z)
        let yaw=atan2(x,dot(flat,run.forward))
        let aim=P(yaw,atan2(d.y,length(flat))-run.pitch)
        return length_squared(aim)>1e-10 ? normalize(aim):P(1,0)
    }
    private let partialHUD=CommandLine.arguments.contains("--partial-hud") && CommandLine.arguments.contains("--live-profile")
    // Invalidate both ends of a transition. AppKit unions outstanding
    // requests when several simulation updates precede one paint.
    func playRegions(_ next:Run)->[NSRect] {
        let w=bounds.width, h=bounds.height
        guard running, !mapOpen, aimEditor==nil, !next.exploring, !state.exploring,
              state.result == .playing, next.result == .playing,
              next.hurt<=0, state.hurt<=0, w>0, h>0 else {return [bounds]}
        // The top strip includes the extended split panel at the ring road.
        var regions=[NSRect(x:0,y:h-168,width:w,height:168)]
        let turning=Self.turnHint(next,w/h) != nil || Self.turnHint(state,w/h) != nil
        let radius=turning ? max(132,ceil(min(h*0.27,w*0.31))+18):132
        regions.append(NSRect(x:w/2-radius,y:h/2-radius,width:2*radius,height:2*radius).integral)
        if state.shield != next.shield || state.stance != next.stance {
            regions.append(NSRect(x:20,y:22,width:190,height:92))
        }
        if state.ammo != next.ammo || state.reload != next.reload {
            regions.append(NSRect(x:w-208,y:22,width:190,height:64))
        }
        return regions.map{$0.intersection(bounds)}.filter{!$0.isEmpty}
    }

    func play(_ pose:Run) {
        if !partialHUD {needsDisplay=true}
        else {for rect in playRegions(pose) {setNeedsDisplay(rect)}}
        running=true
        state=pose
    }

    private let profilePaint=CommandLine.arguments.contains("--live-profile")
    private var measuredPaints=0, measuredFraction=0.0
    private func recordPaint() {
        guard running, !state.exploring, !mapOpen, bounds.width>0, bounds.height>0 else {return}
        var rects:UnsafePointer<NSRect>?, count=0
        getRectsBeingDrawn(&rects,count:&count)
        guard let rects,count>0 else {return}
        // AppKit can include backing-store padding outside the view.
        let area=UnsafeBufferPointer(start:rects,count:count).reduce(0.0){sum,rect in
            let clipped=rect.intersection(bounds)
            return sum+clipped.width*clipped.height
        }
        measuredFraction+=area/(bounds.width*bounds.height)
        measuredPaints+=1
    }
    func reportPaint() {
        if measuredPaints>0 {
            let percent=100*measuredFraction/Double(measuredPaints)
            print("Combat HUD:",measuredPaints,"paints, mean AppKit dirty area",percent,"%")
        }
    }
    private(set) var paints=0
    var records=CourseRecords()
    var newBest=false
    private var previousBest=CourseRecords()
    @discardableResult func finish(_ run:Run)->Bool {
        previousBest=records
        newBest=records.record(run)
        return newBest
    }
    var browsing=false
    /// Strength of the opening title, and the caption in photo mode.
    var opening:Double?, photo:String?
    var mapOpen=false {
        didSet {mapBackdrop?.isHidden = !mapOpen}
    }
    var pinCursor:P?
    var cursorReady=false, pinError=false
    var selection=0
    private(set) var mapBackdrop:NSView?
    // AppKit maintains the transparent marker layer. A sibling below it
    // holds the static map, leaving the Metal preview visible through both.
    func installMapBackdrop(in host:NSView) {
        let view=MapBackdrop(frame:bounds)
        view.autoresizingMask=[.width,.height]
        let image=CALayer()
        image.actions=["contents":NSNull(),"bounds":NSNull(),"position":NSNull()]
        view.layer=image
        view.wantsLayer=true
        view.isHidden=true
        host.addSubview(view,positioned:.below,relativeTo:self)
        mapBackdrop=view
        drawMap(prepareOnly:true)
    }
    // Populate the Core Text cache for the numbered pins and stop list
    // without changing the visible layers or the current selection.
    func prepareMapLabels() {
        let scratch=NSImage(size:bounds.size)
        scratch.lockFocus()
        drawMap()
        scratch.unlockFocus()
    }
    func cacheMap(_ image:NSImage) {
        mapBase=image
        guard let layer=mapBackdrop?.layer else {return}
        var rect=bounds
        let bitmap=image.cgImage(forProposedRect:&rect,context:nil,hints:nil)!
        layer.contentsScale=CGFloat(bitmap.width)/bounds.width
        layer.contents=bitmap
    }
    var mapBase:NSImage?
    var aimEditor:AimEditor?
    var vibrationAvailable=false, vibrationEnabled=true
    var sight=SightGuide()
    let navigator=WalkNavigator()
    var state=Run(), running=false, street="CORNMARKET"
    let white=color(0xf6f5ee), accent=color(0x87e8e2), orange=color(0xff9d60)
    private struct Key:Hashable {
        let text:String, font:String, size:CGFloat
    }
    private var lines=[Key:CTLine]()

    // Reuse a single immutable layout for measuring and drawing both passes.
    // Keep colours in the CGContext, including when a glyph needs fallback.
    func drawLine(_ text:String,_ font:NSFont,_ ink:NSColor,_ x:Double,_ y:Double,
                  _ alignment:Double,shadow:Bool) {
        let key=Key(text:text,font:font.fontName,size:font.pointSize)
        let line:CTLine
        if let cached=lines[key] {line=cached}
        else {
            let attrs=[kCTFontAttributeName:font as CTFont,
                       kCTForegroundColorFromContextAttributeName:kCFBooleanTrue!] as CFDictionary
            let string=CFAttributedStringCreate(nil,text as CFString,attrs)!
            line=CTLineCreateWithAttributedString(string)
            if lines.count>=512 {lines.removeAll(keepingCapacity:true)}
            lines[key]=line
        }
        let width=alignment==0 ? 0:CTLineGetTypographicBounds(line,nil,nil,nil)
        let ctx=NSGraphicsContext.current!.cgContext
        let baseline=y+ceil(-font.descender)
        let origin=x-width*alignment
        ctx.saveGState()
        let old=ctx.textMatrix
        ctx.textMatrix = .identity
        if shadow {
            ctx.setFillColor(red:0,green:0,blue:0,alpha:0.63)
            ctx.textPosition=CGPoint(x:origin,y:baseline-1)
            CTLineDraw(line,ctx)
        }
        ctx.setFillColor(ink.cgColor)
        ctx.textPosition=CGPoint(x:origin,y:baseline)
        CTLineDraw(line,ctx)
        ctx.textMatrix=old
        ctx.restoreGState()
    }
    override func hitTest(_ point:NSPoint)->NSView? {nil}
    func composite(_ background:NSImage)->NSBitmapImageRep {
        let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:Int(bounds.width),pixelsHigh:Int(bounds.height),bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap)
        background.draw(in:bounds)
        let scale=max(1,min(bounds.width/1280,bounds.height/720))
        let previous=bounds
        bounds.size=NSSize(width:previous.width/scale,height:previous.height/scale)
        NSGraphicsContext.current?.cgContext.scaleBy(x:scale,y:scale)
        draw(bounds)
        bounds=previous
        NSGraphicsContext.restoreGraphicsState()
        return bitmap
    }
    func snapshot(_ background:NSImage,_ name:String) throws {
        let bitmap=composite(background)
        try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
    }
    override func draw(_ dirtyRect:NSRect) {
        paints+=1
        if profilePaint {recordPaint()}
        if !running || state.exploring || state.result != .playing {sight=SightGuide()}
        if let opening {drawOpening(opening);return}
        if let photo {drawPhoto(photo);return}
        if let aimEditor {drawAim(aimEditor);return}
        if mapOpen {drawMap();return}
        let w=bounds.width, h=bounds.height, cx=w/2, cy=h/2
        let r=state
        func fill(_ x:Double,_ y:Double,_ width:Double,_ height:Double,_ c:NSColor,_ a:Double=1) {
            c.withAlphaComponent(a).setFill()
            NSRect(x:x,y:y,width:width,height:height).fill()
        }
        func label(_ value:String,_ x:Double,_ y:Double,_ size:Double,_ tint:NSColor,_ bold:Bool=false,_ align:Double=0){
            let font=bold ? NSFont.systemFont(ofSize:size,weight:.bold):NSFont.monospacedSystemFont(ofSize:size,weight:.medium)
            drawLine(value,font,tint,x,y,align,shadow:true)
        }
        let dark=color(0x101b23)
        if !running {
            fill(0,0,w,h,dark,0.12)
            let button=aimButton
            fill(button.minX,button.minY,button.width,button.height,dark,0.87)
            fill(button.minX,button.minY,3,button.height,accent)
            label("TAB / X   AIMING",button.midX,button.midY-8,13,white,false,0.5)
            let left=max(32,w*0.057), panel=max(208,min(262,h*0.35))
            fill(0,0,w,panel,dark,0.94)
            fill(left,panel-2,84,3,accent)
            let title:String
            switch r.result {
            case .clear:title="Course clear"
            case .depleted:title="Shield depleted"
            case .timeout:title="Time expired"
            case .playing:title=r.exploring ? "Explore Thame":r.time>0 ? "Paused":r.course.name
            }
            let course=r.course
            let context=r.exploring ? "THAME   /   OXFORDSHIRE":
              String(format:"THAME   /   COURSE %02d   OF   %02d",r.courseID+1,courses.count)
            label(context,left,panel-33,12,accent)
            if !r.exploring, let best=records.times[course.name] {
                let fresh=newBest && r.result == .clear && !browsing
                label(String(format:"%@  %.2f s",fresh ? "NEW BEST":"BEST",best),left+267,panel-33,12,fresh ? orange:accent)
            }
            if vibrationAvailable {
                label("V / RB   VIBRATION  "+(vibrationEnabled ? "ON":"OFF"),w-left,panel-33,12,accent,false,1)
            }
            label(title,left,panel-84,40,white,true)
            if r.time==0 && !browsing && !r.exploring && r.result == .playing {
                let size=min(104,w*0.085), wide=NSAttributedString(string:"THAME",attributes:[
                    .font:NSFont.systemFont(ofSize:size,weight:.heavy),.kern:size*0.16]).size().width
                spaced("THAME",size,.heavy,size*0.16,left+(wide-size*0.16)/2,panel+18,white)
            }
            let detail:String
            if r.result != .playing {
                detail=String(format:"%@     %d / %d drones     %.2f s     %d shots",course.name,r.index,course.anchors.count,r.time,r.shots)
                    + (r.result == .clear ? String(format:"     %.0f%% accuracy",100*Double(course.minimumShots)/Double(max(r.shots,1))):"")
            } else if r.exploring {detail="Walk the town at your own pace. Press M for the town map or P for photo mode."}
            else if r.time>0 {detail=String(format:"%@     %d / %d drones     %.1f s left",course.name,r.index,course.anchors.count,90-r.time)}
            else {detail=course.briefing}
            label(detail,left,panel-111,14,white,true)
            let action=r.exploring || (r.time>0 && r.result == .playing) ? "RESUME":r.result == .playing ? "START":"RETRY"
            label("CLICK / A   "+action,left,54,14,accent)
            label("← →   COURSE",left+183,54,14,white)
            label("E / Y   "+(r.exploring ? "CHALLENGE":"EXPLORE"),left+335,54,14,white)
            if browsing {label("ESC / B   BACK",left+512,54,14,orange)}
            label("WASD  Move    Shift  Sprint    C  Crouch    Q / RMB  Aim    Space / LMB  Fire    R  Reload    Esc  Pause",left,22,11,white)
            if !r.exploring {
                if !browsing,!r.splits.isEmpty,r.index==r.splits.count {
                    // Results retain the opponent from before a new record.
                    // A paused or failed run shows only completed legs.
                    let opponent=newBest ? previousBest:records
                    let legs=CourseRecords.legs(r.splits)
                    let best=opponent.splits[course.name].map(CourseRecords.legs)
                    let x=30.0,y=h-238,width=344.0
                    fill(x,y,width,154,dark,0.9)
                    fill(x,y+152,width,2,accent)
                    label("TIME PER DRONE",x+14,y+122,13,white,true)
                    if let gap=opponent.gap(r) {
                        label(CourseRecords.comparison(gap),x+width-14,y+122,12,gap>0 ? orange:accent,false,1)
                    } else {
                        label(String(format:"%.2f s TOTAL",r.splits.last!),x+width-14,y+122,12,accent,false,1)
                    }
                    let step=(width-28)/Double(course.anchors.count)
                    let high=max(legs.max()!,best?.max() ?? 0)
                    let scale=57.0/high
                    let longest=legs.indices.max{legs[$0]<legs[$1]}!
                    for i in course.anchors.indices {
                        let mid=x+14+(Double(i)+0.5)*step,bar=min(step-7,29.0)
                        fill(mid-bar/2,y+50,bar,57,white,0.075)
                        if i<legs.count {
                            let slower=best.map{legs[i]>$0[i]+0.005} ?? false
                            fill(mid-bar/2,y+50,bar,max(1,legs[i]*scale),slower ? orange:accent,0.91)
                            if let best {
                                let tick=y+50+best[i]*scale
                                fill(mid-bar/2-1,tick-2,bar+2,4,dark,0.7)
                                fill(mid-bar/2-1,tick-1,bar+2,2,white)
                            }
                        }
                        label(String(format:"%02d",i+1),mid,y+32,11,i<legs.count ? white:color(0x86979e),false,0.5)
                    }
                    if let best {
                        let loss=legs.indices.max{legs[$0]-best[$0]<legs[$1]-best[$1]}!
                        let delta=legs[loss]-best[loss]
                        fill(x+14,y+16,15,2,white)
                        label("BEST RUN",x+35,y+10,11,white)
                        let note=delta>0.005 ? String(format:"LOST %.2f s ON %02d",delta,loss+1):"NO TIME LOST"
                        label(note,x+width-14,y+10,11,delta>0.005 ? orange:accent,false,1)
                    } else {
                        label(String(format:"LONGEST   %02d    %.2f s",longest+1,legs[longest]),x+14,y+10,11,white)
                    }
                }
                let box=NSRect(x:w-268,y:h-242,width:238,height:212)
                fill(box.minX,box.minY,box.width,box.height,dark,0.86)
                fill(box.minX,box.maxY-2,box.width,2,accent)
                label(course.name.uppercased(),box.minX+14,box.maxY-30,13,white,true)
                label("\(course.distanceMetres) m",box.maxX-12,box.maxY-30,12,accent,false,1)
                let map=box.insetBy(dx:12,dy:39)
                let points=[course.start]+course.anchors
                var bounds=points
                if let field=course.pitch {
                    for x in [-field.half.x,field.half.x] {
                        for z in [-field.half.y,field.half.y] {bounds.append(field.at(x,z))}
                    }
                }
                let low=bounds.reduce(course.start,simd_min), high=bounds.reduce(course.start,simd_max)
                let scale=min((map.width-18)/(high.x-low.x+10),(map.height-18)/(high.y-low.y+10))
                let mid=(low+high)*0.5
                func project(_ p:P)->NSPoint {
                    NSPoint(x:map.midX+(p.x-mid.x)*scale,y:map.midY-(p.y-mid.y)*scale)
                }
                func path(_ line:[P])->NSBezierPath {
                    let stroke=NSBezierPath()
                    stroke.move(to:project(line[0]))
                    for p in line.dropFirst() {stroke.line(to:project(p))}
                    return stroke
                }
                NSGraphicsContext.saveGraphicsState()
                NSBezierPath(rect:map).addClip()
                fill(map.minX,map.minY,map.width,map.height,color(0x1e333d))
                if course.garden {
                    for i in world.town.rough {
                        let lawn=world.town.greens[i]
                        guard inside(Crescent.centre,lawn) else {continue}
                        let extent=path(lawn)
                        extent.close();color(0x30574d).setFill();extent.fill()
                    }
                    color(0x93aa97).setStroke()
                    for road in world.town.roads where road.parkWalk != nil {
                        let walk=path(road.points)
                        walk.lineWidth=max(1,road.width*scale)
                        walk.lineJoinStyle = .round
                        walk.stroke()
                    }
                    color(0x1e433a).setFill()
                    for (t,radius) in zip(world.survey.trees,world.survey.radii) {
                        let p=P(t.x,t.y)
                        guard distance_squared(p,mid)<25000 else {continue}
                        let q=project(p), r=radius*scale
                        NSBezierPath(ovalIn:NSRect(x:q.x-r,y:q.y-r,width:2*r,height:2*r)).fill()
                    }
                }
                color(0x3e5259).setFill()
                for b in world.town.buildings+world.survey.buildings where distance_squared(mid,b.points[0])<170000 {
                    if course.arcade,let pieces=world.swanPlans[b.id] {
                        for piece in pieces {let shape=path(piece);shape.close();shape.fill()}
                    } else {
                        let shape=path(b.points);shape.close();shape.fill()
                    }
                }
                color(0x72828a).setStroke()
                for road in world.town.roads where road.width>=3.5 {
                    let line=path(road.points)
                    line.lineWidth=max(0.7,road.width*scale*0.65)
                    line.stroke()
                }
                if let field=course.pitch {
                    func rectangle(_ end:Double)->[P] {
                        [field.at(-end,-28.7),field.at(end,-28.7),field.at(end,28.7),field.at(-end,28.7)]
                    }
                    let turf=path(rectangle(55))
                    turf.close();color(0x30574d).setFill();turf.fill()
                    color(0x84a99a).setStroke()
                    turf.lineWidth=1;turf.stroke()
                    for x in [-50.0,-28,0,28,50] {
                        let stripe=path([field.at(x,-28.7),field.at(x,28.7)])
                        stripe.lineWidth=0.8;stripe.stroke()
                    }
                }
                accent.setStroke()
                let courseLine=path(points)
                courseLine.lineWidth=2.3;courseLine.lineJoinStyle = .round;courseLine.stroke()
                for (i,p) in points.enumerated() {
                    let q=project(p)
                    let radius:Double=i==0 ? 5:3.3
                    let circle=NSBezierPath(ovalIn:NSRect(x:q.x-radius,y:q.y-radius,width:radius*2,height:radius*2))
                    (i==0 ? orange:accent).setFill();circle.fill()
                    dark.setStroke();circle.lineWidth=1.2;circle.stroke()
                }
                NSGraphicsContext.restoreGraphicsState()
                label("\(course.anchors.count) DRONES",box.minX+13,box.minY+12,12,white)
                label("90 s",box.maxX-13,box.minY+12,12,white,false,1)
                label("\(course.minimumShots) HITS",box.midX+10,box.minY+12,12,accent,false,0.5)
            }
        } else {
            if r.stance>0.15 {
                let y=r.exploring ? 30.0:85.0
                fill(25,y,103,23,dark,0.82)
                fill(25,y,3,23*r.lowered,accent)
                label("CROUCHED",40,y+5,12,accent,true)
            }
            if r.hurt>0 {
                // AppKit y points up. A pulse from behind belongs below the sight.
                if let d=r.shieldDirection {
                    let t=min(1,r.hurt/0.45)
                    let a=atan2(d.y,d.x)*180/Double.pi
                    let radius=min(116.0,h*0.205)+6*(1-t)
                    let centre=NSPoint(x:cx,y:cy)
                    let arc=NSBezierPath()
                    arc.appendArc(withCenter:centre,radius:radius,startAngle:a-21,endAngle:a+21)
                    let fade=min(1,t*1.6)
                    dark.withAlphaComponent(0.8*fade).setStroke()
                    arc.lineWidth=8;arc.stroke()
                    color(0xff5448).withAlphaComponent(fade).setStroke()
                    arc.lineWidth=4;arc.stroke()
                    let notch=NSBezierPath()
                    notch.appendArc(withCenter:centre,radius:radius,startAngle:a-3,endAngle:a+3)
                    white.withAlphaComponent(fade).setStroke()
                    notch.lineWidth=4;notch.stroke()
                }
                for i in 0..<18 {
                    let inset=Double(i)*3
                    let a=r.hurt*0.98*pow(1-Double(i)/18,2)
                    fill(inset,0,3,h,.red,a);fill(w-inset-3,0,3,h,.red,a)
                    fill(0,inset,w,3,.red,a);fill(0,h-inset-3,w,3,.red,a)
                }
            }
            fill(25,h-73,245,48,dark,0.76)
            fill(25,h-73,3,48,accent)
            label(street,40,h-49,14,white,true)
            let elevation=r.walkingBase+world.survey.datum
            label("\(heading(r.yaw))    \(Int(elevation.rounded())) m ODN",40,h-65,11,accent)
            let edge=world.perimeter.nearest(r.position)
            if let edge {
                let bottom=h-(r.exploring ? 73:129), tint=edge.southwest ? orange:accent
                fill(w-232,bottom,207,48,dark,0.88)
                let centre=NSPoint(x:w-206,y:bottom+24)
                let scale=16/max(8,edge.distance)
                let ring=world.town.boundary, closure=world.town.closure
                func project(_ p:P)->NSPoint {
                    let d=(p-r.position)*scale
                    return NSPoint(x:centre.x+dot(d,r.right),y:centre.y+dot(d,r.forward))
                }
                NSGraphicsContext.saveGraphicsState()
                NSBezierPath(rect:NSRect(x:w-228,y:bottom+3,width:44,height:42)).addClip()
                let area=NSBezierPath()
                area.move(to:project(ring[0]))
                for p in ring.dropFirst() {area.line(to:project(p))}
                area.close()
                accent.withAlphaComponent(0.20).setFill();area.fill()
                for sw in [false,true] {
                    let line=NSBezierPath()
                    for i in ring.indices where (closure[0]..<closure[1]).contains(i)==sw {
                        line.move(to:project(ring[i]))
                        line.line(to:project(ring[(i+1)%ring.count]))
                    }
                    if sw {line.setLineDash([5,2],count:2,phase:0)}
                    (sw ? orange:accent).setStroke();line.lineWidth=2;line.stroke()
                }
                let arrow=NSBezierPath()
                arrow.move(to:NSPoint(x:centre.x,y:centre.y+7))
                arrow.relativeLine(to:NSPoint(x:5,y:-12))
                arrow.relativeLine(to:NSPoint(x:-5,y:2))
                arrow.relativeLine(to:NSPoint(x:-5,y:-2))
                arrow.close();dark.setStroke();arrow.lineWidth=3;arrow.stroke();white.setFill();arrow.fill()
                NSGraphicsContext.restoreGraphicsState()
                label(edge.southwest ? "Southwest limit":"Ring road",w-172,bottom+24,14,white,true)
                let metres=edge.distance<0.5 ? "At limit":"\(Int(edge.distance.rounded())) m"
                label(metres+(r.exploring ? " · M / ↑ Map":" · Town edge"),w-172,bottom+8,11,tint)
            } else if r.exploring {
                fill(w-232,h-73,207,48,dark,0.76)
                label("M / D-pad up  Town map",w-128,h-57,14,white,true,0.5)
            }
            if r.exploring {
                if r.nearButton && r.crossing.tick==0 {
                    fill(cx-158,52,316,38,dark,0.84)
                    label("Space / Click / RT   Press crossing button",cx,66,14,white,true,0.5)
                }
                if let guide=r.guide {
                    fill(cx-108,h-73,216,48,dark,0.84)
                    let active=navigator.goal==guide.stop
                    let route=active ? navigator.progress?.guidance(r):nil
                    let d=route?.0 ?? guide.direction,side=P(d.y,-d.x)
                    let arrow=NSBezierPath()
                    for (i,p) in [d*13,-d*10+side*9,-d*5,-d*10-side*9].enumerated() {
                        let q=NSPoint(x:cx-82+p.x,y:h-49+p.y)
                        if i==0 {arrow.move(to:q)} else {arrow.line(to:q)}
                    }
                    arrow.close();orange.setFill();arrow.fill()
                    label(guide.stop.name,cx-58,h-49,14,white,true)
                    let detail=route?.1 ?? (active && navigator.pending ? "Finding route…":"\(Int(guide.metres.rounded())) m   DIRECT")
                    label(detail,cx-58,h-65,11,orange)
                }
            } else {
                fill(w-235,h-73,210,48,dark,0.76)
                label("\(r.index) / \(r.course.anchors.count)  DRONES",w-218,h-57,14,white)
                label("\(Int(ceil(90-r.time)))s",w-39,h-61,23,r.time>75 ? orange:accent,true,1)
                if let stamp=r.splits.last,r.index==r.splits.count,r.time-stamp<2.4 {
                    let gap=records.gap(r),ink=(gap ?? 0)>0 ? orange:accent
                    let bottom=h-(edge==nil ? 104:160)
                    fill(w-235,bottom,210,29,dark,0.86)
                    fill(w-235,bottom,3,29,ink)
                    label(String(format:"SPLIT %02d",r.index),w-222,bottom+7,12,white)
                    let pace=gap.map(CourseRecords.comparison) ?? String(format:"%.2f s",stamp)
                    label(pace,w-38,bottom+7,12,ink,false,1)
                }
                let delta=P(r.target.x,r.target.z)-r.position
                let bearing=atan2(dot(r.right,delta),dot(r.forward,delta))
                let arrow=abs(bearing)<0.12 ? "↑":bearing>0 ? "→":"←"
                if r.courseID>0 {fill(cx-46,h-73,92,48,dark,0.65)}
                label("\(arrow)  \(Int(length(delta))) m",cx,h-54,15,white,true,0.5)
                if r.courseID>0 {
                    let layers=r.course.armour[min(r.index,r.course.armour.count-1)]
                    let span=Double(layers)*19-3
                    for i in 0..<layers {
                        let x=cx-span*0.5+19*Double(i)
                        fill(x-1,h-69,18,6,dark,0.86)
                        if i<r.core {fill(x,h-68,16,4,i==0 ? orange:accent)}
                    }
                }
                if let hint=sight.update(r) {
                    fill(cx-78,h-107,156,30,dark,0.9)
                    switch hint {
                    case .stand:
                        label("STAND FOR VIEW",cx,h-99,12,accent,true,0.5)
                    case .move(let p):
                        let flat=p-r.position, metres=length(flat)
                        let d=P(dot(flat,r.right),dot(flat,r.forward))/metres
                        let side=P(-d.y,d.x), c=P(cx-60,h-92)
                        let path=NSBezierPath()
                        for (i,t) in [c+d*10,c-d*7+side*7,c-d*4,c-d*7-side*7].enumerated() {
                            let q=NSPoint(x:t.x,y:t.y)
                            if i==0 {path.move(to:q)} else {path.line(to:q)}
                        }
                        path.close();accent.setFill();path.fill()
                        label("CLEAR VIEW   \(max(1,Int(metres.rounded()))) m",cx+13,h-99,12,accent,true,0.5)
                    }
                } else if let d=Self.turnHint(r,w/h) {
                    let side=P(-d.y,d.x)
                    let centre=P(cx,cy)+d*min(h*0.27,w*0.31)
                    let arrow=NSBezierPath()
                    for (i,p) in [centre+d*11,centre-d*6+side*10,centre-d*2,centre-d*6-side*10].enumerated() {
                        let q=NSPoint(x:p.x,y:p.y)
                        if i==0 {arrow.move(to:q)} else {arrow.line(to:q)}
                    }
                    arrow.close();arrow.lineJoinStyle = .round
                    dark.setStroke();arrow.lineWidth=4;arrow.stroke()
                    orange.setFill();arrow.fill()
                }
                let danger=r.damageWarning
                let pulse=r.pulseWarning
                let sheltered=r.inCover
                if pulse != nil || danger || sheltered {
                    // Keep the label readable above bright roofs and sky.
                    fill(cx-66,cy+51,132,22,dark,0.87)
                }
                if let warning=pulse {
                    let left=warning.remaining, ink=warning.danger ? orange:accent
                    fill(cx-66,cy+48,132,3,dark,0.8)
                    fill(cx-66*left,cy+48,132*left,3,ink)
                    label(warning.danger ? "SIDESTEP":"PULSE CLEAR",cx,cy+56,12,ink,true,0.5)
                    if let d=warning.bearing {
                        // This arc points back along the fired shot, independent
                        // of the outward arrow for the current target.
                        let a=atan2(d.y,d.x)*180/Double.pi
                        let radius=min(116.0,h*0.205), side=P(-d.y,d.x)
                        let centre=NSPoint(x:cx,y:cy)
                        let arc=NSBezierPath()
                        for s in [-1.0,1.0] {
                            let mid=a+13*s
                            arc.move(to:NSPoint(x:cx+radius*cos((mid-8)*Double.pi/180),y:cy+radius*sin((mid-8)*Double.pi/180)))
                            arc.appendArc(withCenter:centre,radius:radius,startAngle:mid-8,endAngle:mid+8)
                        }
                        arc.lineCapStyle = .round
                        dark.setStroke();arc.lineWidth=7;arc.stroke()
                        orange.setStroke();arc.lineWidth=3;arc.stroke()
                        let base=P(cx,cy)+d*(radius+3), tip=NSBezierPath()
                        for (i,p) in [base-side*6,base+side*6,base-d*10].enumerated() {
                            let q=NSPoint(x:p.x,y:p.y)
                            if i==0 {tip.move(to:q)} else {tip.line(to:q)}
                        }
                        tip.close();tip.lineJoinStyle = .round
                        dark.setStroke();tip.lineWidth=3;tip.stroke()
                        orange.setFill();tip.fill()
                    }
                } else if sheltered {
                    label("IN COVER",cx,cy+56,12,accent,true,0.5)
                    if r.lock>0 {
                        fill(cx-66,cy+48,132,3,dark,0.8)
                        fill(cx-66,cy+48,132*r.lock/2.45,3,accent)
                    }
                } else if r.lock>0 {
                    fill(cx-66,cy+48,132,3,dark,0.8)
                    fill(cx-66,cy+48,132*r.lock/2.45,3,danger ? orange:accent)
                    if danger {label("PULSE INCOMING",cx,cy+56,12,orange,true,0.5)}
                }
                fill(25,27,178,53,dark,0.76)
                label("SHIELD   \(r.shield)",40,54,13,white)
                for j in 0..<5 {fill(40+Double(j)*30,40,26,6,j*20<r.shield ? accent:.darkGray)}
                fill(w-201,27,176,53,dark,0.76)
                if r.reload>0 {
                    label("RECHARGING",w-113,54,13,white,false,0.5)
                    fill(w-185,40,144*(1-r.reload/Run.recharge),5,accent)
                } else {
                    label("PULSE",w-185,46,13,accent)
                    label(String(format:"%02d",r.ammo),w-41,34,32,white,true,1)
                }
                if r.barrelBlocked {
                    fill(cx-52,cy-41,104,21,dark,0.8)
                    label("OBSTRUCTED",cx,cy-36,11,orange,true,0.5)
                    fill(cx-9,cy-2.5,18,5,dark,0.85)
                    fill(cx-8,cy-1.5,16,3,orange)
                } else {
                    // Keep the core visible inside the optic, including during recoil.
                    let radius=7+5*r.kick+6*r.zoom
                    let arms=1-0.82*r.zoom
                    for sign in [-1.0,1.0] {
                        fill(cx+sign*radius-3,cy-1.6,6,3.2,dark,0.74*arms)
                        fill(cx-1.6,cy+sign*radius-3,3.2,6,dark,0.74*arms)
                        fill(cx+sign*radius-2,cy-0.8,4,1.6,white,arms)
                        fill(cx-0.8,cy+sign*radius-2,1.6,4,white,arms)
                    }
                    if r.zoom>0 && r.confirmation==nil {
                        for start in [20.0,110,200,290] {
                            let arc=NSBezierPath()
                            arc.appendArc(withCenter:NSPoint(x:cx,y:cy),radius:radius,startAngle:start,endAngle:start+50)
                            dark.withAlphaComponent(0.72*r.zoom).setStroke()
                            arc.lineWidth=3
                            arc.stroke()
                            accent.withAlphaComponent(0.92*r.zoom).setStroke()
                            arc.lineWidth=1.45
                            arc.stroke()
                        }
                    }
                    fill(cx-1.8,cy-1.8,3.6,3.6,dark,0.82)
                    fill(cx-1,cy-1,2,2,accent)
                }
                if let marker=r.confirmation {
                    // Single strokes for a destroyed core. Split strokes
                    // identify armour even without the cyan/orange cue.
                    let path=NSBezierPath()
                    for a in [-1.0,1.0] {for b in [-1.0,1.0] {
                        func segment(_ start:Double,_ end:Double) {
                            let p=start+marker.spread, q=end+marker.spread
                            path.move(to:NSPoint(x:cx+a*p,y:cy+b*p))
                            path.line(to:NSPoint(x:cx+a*q,y:cy+b*q))
                        }
                        if marker.core {segment(7,15)}
                        else {segment(7,10);segment(13,16)}
                    }}
                    path.lineWidth=4
                    dark.withAlphaComponent(0.82*marker.alpha).setStroke()
                    path.stroke()
                    path.lineWidth=2
                    (marker.core ? orange:accent).withAlphaComponent(marker.alpha).setStroke()
                    path.stroke()
                }
            }
        }
        label("© OpenStreetMap contributors",w-16,6,10,white,false,1)
    }
}

extension HUD {
    /// Compare a retained, partially cleared transparent overlay against a
    /// fresh full paint. Exercise odd window sizes and Retina backing pixels.
    static func checkPlayRegions() {
        for (w,h,scale) in [(801,541,1),(960,540,2),(1920,1080,1)] {
            let frame=NSRect(x:0,y:0,width:w,height:h)
            let live=HUD(frame:frame), reference=HUD(frame:frame)
            let width=w*scale, height=h*scale, bytes=width*height*4
            func canvas()->NSBitmapImageRep {
                NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:width,pixelsHigh:height,bitsPerSample:8,
                    samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:4*width,bitsPerPixel:32)!
            }
            let retained=canvas(), fresh=canvas()
            func paint(_ hud:HUD,_ image:NSBitmapImageRep,_ regions:[NSRect]) {
                NSGraphicsContext.saveGraphicsState()
                defer {NSGraphicsContext.restoreGraphicsState()}
                let context=NSGraphicsContext(bitmapImageRep:image)!
                NSGraphicsContext.current=context
                let cg=context.cgContext
                cg.scaleBy(x:CGFloat(scale),y:CGFloat(scale))
                cg.addRects(regions);cg.clip()
                cg.clear(frame)
                hud.draw(frame)
            }
            var run=Run()
            var partial=0
            for i in 0..<18 {
                switch i {
                case 1:run.yaw+=Double.pi
                case 2:run.yaw-=Double.pi;run.kick=1;run.ammo-=1
                case 3:run.zoom=1;run.kick=0;run.lock=1.8
                case 4:run.barrelBlocked=true;run.reload=0.9
                case 5:run.reload=0.2;run.shield-=20
                case 6:run.reload=0;run.ammo=12;run.barrelBlocked=false
                case 7:run.hurt=0.3;run.impactBearing=P(1,0)
                case 8:run.hurt=0
                case 9:run=Run.challenge(2)
                case 10:run.index=1;run.time=22
                case 11:run.exploring=true
                case 12:run=Run()
                case 13...16:
                    var controls=Controls()
                    controls.crouch=i<16
                    _=run.advance(0.1,controls)
                default:run=Run()
                }
                live.street=i%2==0 ? "HIGH STREET":"CORNMARKET"
                reference.street=live.street
                let regions=live.playRegions(run)
                if regions != [frame] {partial+=1}
                live.state=run;live.running=true
                reference.state=run;reference.running=true
                paint(live,retained,regions);paint(reference,fresh,[frame])
                precondition(memcmp(retained.bitmapData!,fresh.bitmapData!,bytes)==0,
                             "HUD mismatch at \(w)x\(h) @\(scale)x, step \(i)")
            }
            precondition(partial>=12)
            print("Verified HUD redraws",width,height,partial,"partial paints")
        }
    }
}
