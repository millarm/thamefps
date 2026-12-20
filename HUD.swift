import Cocoa
import CoreText
import simd

final class HUD:NSView {
    private(set) var paints=0
    var mapOpen=false, selection=0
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
            fill(0,0,w,h,dark,0.24)
            let left=max(32,w*0.065)
            fill(0,0,w,h*0.36,dark,0.9)
            fill(left,h*0.36-2,84,3,accent)
            let title:String
            switch r.result {
            case .clear:title="Street clear"
            case .depleted:title="Shield depleted"
            case .timeout:title="Time expired"
            case .playing:title=r.exploring ? "Explore Thame":r.time>0 ? "Paused":"High Street"
            }
            label("THAME     /     OXFORDSHIRE",left,h*0.36-35,12,accent)
            label(title,left,h*0.36-93,44,white,true)
            let detail:String
            if r.result != .playing {
                detail=String(format:"%d / %d drones     %.1f s     %d shots",r.index,route.count,r.time,r.shots)
            } else if r.exploring {detail="Walk the town at your own pace."}
            else {detail="Clear six drones in 90 seconds. Break their line of sight to evade a pulse."}
            label(detail,left,h*0.36-121,14,white,true)
            let action=r.exploring || (r.time>0 && r.result == .playing) ? "RESUME":"START"
            label("CLICK / A   "+action,left,50,14,accent)
            label("E / Y   "+(r.exploring ? "CHALLENGE":"EXPLORE"),left+203,50,14,white)
            label("WASD  Move     Shift  Sprint     RMB  Aim   LMB  Fire     R  Reload     Esc  Pause",left,22,11,white)
        } else {
            if r.hurt>0 {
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
            let elevation=world.walkingHeight(r.position)+world.survey.datum
            label("\(heading(r.yaw))    \(Int(elevation.rounded())) m ODN",40,h-65,11,accent)
            if r.exploring {
                let edge=world.edgeDistance(r.position)
                fill(w-232,h-73,207,48,dark,0.76)
                label(edge<25 ? "Town edge  \(Int(edge)) m":"M / D-pad up  Town map",w-128,h-57,14,edge<25 ? orange:white,true,0.5)
            } else {
                fill(w-235,h-73,210,48,dark,0.76)
                label("\(r.index) / \(route.count)  DRONES",w-218,h-57,14,white)
                label("\(Int(ceil(90-r.time)))s",w-39,h-61,23,r.time>75 ? orange:accent,true,1)
                let delta=P(r.target.x,r.target.z)-r.position
                let bearing=atan2(dot(r.right,delta),dot(r.forward,delta))
                let arrow=abs(bearing)<0.12 ? "↑":bearing>0 ? "→":"←"
                label("\(arrow)  \(Int(length(delta))) m",cx,h-54,15,white,true,0.5)
                let danger=r.damageWarning
                if r.lock>0 {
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
                    let radius=7+5*r.kick-4*r.zoom
                    for sign in [-1.0,1.0] {
                        fill(cx+sign*radius-3,cy-1.6,6,3.2,dark,0.74)
                        fill(cx-1.6,cy+sign*radius-3,3.2,6,dark,0.74)
                        fill(cx+sign*radius-2,cy-0.8,4,1.6,white)
                        fill(cx-0.8,cy+sign*radius-2,1.6,4,white)
                    }
                    fill(cx-1.8,cy-1.8,3.6,3.6,dark,0.82)
                    fill(cx-1,cy-1,2,2,accent)
                }
                if r.impact>0 {
                    for a in [-1.0,1.0] {for b in [-1.0,1.0] {
                        let path=NSBezierPath()
                        path.move(to:NSPoint(x:cx+a*7,y:cy+b*7))
                        path.line(to:NSPoint(x:cx+a*14,y:cy+b*14))
                        path.lineWidth=2;orange.setStroke();path.stroke()
                    }}
                }
            }
        }
        label("© OpenStreetMap contributors",w-16,6,10,white,false,1)
    }
}
