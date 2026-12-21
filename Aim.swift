import Cocoa
import GameController
import simd

/// Keep hardware preferences out of scripted runs, map navigation and movement.
struct AimSettings:Equatable {
    enum Field:Int, CaseIterable {
        case mouse, pad, scoped, zone, mouseY, padY
        var name:String {
            switch self {
            case .mouse:return "Mouse sensitivity"
            case .pad:return "Stick sensitivity"
            case .scoped:return "Aimed sensitivity"
            case .zone:return "Stick dead zone"
            case .mouseY:return "Invert mouse Y"
            case .padY:return "Invert stick Y"
            }
        }
        var toggle:Bool {self == .mouseY || self == .padY}
        var range:ClosedRange<Int> {
            switch self {
            case .mouse,.pad:return 25...200
            case .scoped:return 25...150
            case .zone:return 0...35
            default:return 0...1
            }
        }
        var step:Int {self == .zone || toggle ? 1:5}
    }
    private static let key="thame.aim.v1"
    private var values=[100,100,100,13,0,0]
    subscript(field:Field)->Int {
        get {values[field.rawValue]}
        set {
            let v=min(field.range.upperBound,max(field.range.lowerBound,newValue))
            values[field.rawValue]=Int((Double(v)/Double(field.step)).rounded())*field.step
        }
    }
    static func load(_ defaults:UserDefaults = .standard)->Self {
        var settings=Self()
        if let stored=defaults.array(forKey:key) as? [Int], stored.count==Field.allCases.count {
            for field in Field.allCases {settings[field]=stored[field.rawValue]}
        }
        return settings
    }
    func save(_ defaults:UserDefaults = .standard) {defaults.set(values,forKey:Self.key)}
    var aimed:Double {Double(self[.scoped])/100}
    var deadZone:Double {Double(self[.zone])/100}
    func mouseDelta(_ delta:P,_ zoom:Double)->P {
        let scale=(0.0022-0.0012*zoom)*(Double(self[.mouse])/100)*(1+(aimed-1)*zoom)
        return P(delta.x,self[.mouseY]==1 ? -delta.y:delta.y)*scale
    }
    func stick(_ x:Float,_ y:Float)->P {
        let v=Controls.stick(x,y,curve:1.65,zone:deadZone)
        return P(v.x,self[.padY]==1 ? -v.y:v.y)*(Double(self[.pad])/100)
    }
}

/// Changes are a draft until Apply. The parent menu keeps its course preview.
struct AimEditor {
    var draft:AimSettings
    var field=AimSettings.Field.mouse
    var raw:P?
    var dragging=false
    var repeating:PadAction?
    var repeatAt=0.0
    enum Outcome {case editing, apply, cancel}
    mutating func select(_ delta:Int) {
        let fields=AimSettings.Field.allCases
        field=fields[(field.rawValue+fields.count+delta)%fields.count]
        dragging=false
    }
    mutating func adjust(_ delta:Int) {
        if field.toggle {draft[field]=1-draft[field]}
        else {draft[field]+=field.step*delta}
    }
    // Only numeric fields repeat. Always require a fresh edge after a menu change.
    mutating func poll(_ action:PadAction?,pad:GCExtendedGamepad?,now:Double)->Outcome? {
        if let action {
            let result=command(action)
            if !field.toggle && (action == .courseLeft || action == .courseRight) {
                repeating=action
                repeatAt=now+0.36
            }
            return result
        }
        guard let direction=repeating,let pad,!field.toggle,
              pad.dpad.left.isPressed != pad.dpad.right.isPressed,
              pad.dpad.left.isPressed == (direction == .courseLeft)
        else {repeating=nil;return nil}
        guard now>=repeatAt else {return nil}
        adjust(direction == .courseLeft ? -1:1)
        repeatAt=now+0.075
        return .editing
    }
    mutating func command(_ action:PadAction)->Outcome {
        repeating=nil
        dragging=false
        switch action {
        case .previous:select(-1)
        case .next:select(1)
        case .courseLeft:adjust(-1)
        case .courseRight:adjust(1)
        case .switchMode:draft=AimSettings()
        case .start:return .apply
        case .cancel,.pause,.mark:return .cancel
        default:break
        }
        return .editing
    }
    static func key(_ code:UInt16)->PadAction? {
        switch code {
        case 126:return .previous
        case 125:return .next
        case 123:return .courseLeft
        case 124:return .courseRight
        case 15:return .switchMode
        case 36,76:return .start
        case 48,53:return .cancel
        default:return nil
        }
    }
    // Coordinates in a centred 744 by 458 point panel, including at 800 × 540.
    static func origin(_ size:NSSize)->NSPoint {
        NSPoint(x:floor((size.width-744)/2),y:floor((size.height-458)/2))
    }
    static func row(_ field:AimSettings.Field)->NSRect {
        NSRect(x:24,y:316-43*Double(field.rawValue),width:450,height:41)
    }
    static let buttons:[(PadAction,String,NSRect)]=[
        (.switchMode,"R / Y   DEFAULTS",NSRect(x:24,y:21,width:166,height:38)),
        (.cancel,"ESC / B   CANCEL",NSRect(x:367,y:21,width:167,height:38)),
        (.start,"RETURN / A   APPLY",NSRect(x:546,y:21,width:174,height:38))]
    mutating func pointer(_ p:NSPoint,_ size:NSSize,drag:Bool=false)->Outcome {
        let o=Self.origin(size), q=NSPoint(x:p.x-o.x,y:p.y-o.y)
        if !drag {
            repeating=nil
            dragging=false
            for (action,_,rect) in Self.buttons where rect.contains(q) {return command(action)}
            guard let selected=AimSettings.Field.allCases.first(where:{Self.row($0).contains(q)}) else {return .editing}
            field=selected
            if field.toggle {adjust(1);return .editing}
            dragging=q.x>=206 && q.x<=400
        }
        if dragging {
            let range=field.range
            let t=min(1,max(0,(q.x-214)/178))
            draft[field]=range.lowerBound+Int((t*Double(range.upperBound-range.lowerBound)).rounded())
        }
        return .editing
    }
}

extension HUD {
    var aimButton:NSRect {NSRect(x:30,y:bounds.height-68,width:172,height:38)}
    func drawAim(_ editor:AimEditor) {
        let origin=AimEditor.origin(bounds.size)
        let ink=color(0x101b23), muted=color(0xb2c4cd), rule=color(0x3c545e)
        let settings=editor.draft
        func box(_ rect:NSRect,_ c:NSColor) {c.setFill();rect.fill()}
        func text(_ s:String,_ x:Double,_ y:Double,_ size:Double,_ c:NSColor,_ bold:Bool=false,_ align:Double=0) {
            let font=bold ? NSFont.systemFont(ofSize:size,weight:.semibold):NSFont.monospacedSystemFont(ofSize:size,weight:.medium)
            drawLine(s,font,c,x,y,align,shadow:false)
        }
        box(bounds,ink.withAlphaComponent(0.52))
        drawLine("© OpenStreetMap contributors",NSFont.monospacedSystemFont(ofSize:10,weight:.medium),white,bounds.maxX-16,6,1,shadow:true)
        NSGraphicsContext.saveGraphicsState()
        defer {NSGraphicsContext.restoreGraphicsState()}
        NSGraphicsContext.current!.cgContext.translateBy(x:origin.x,y:origin.y)
        box(NSRect(x:0,y:0,width:744,height:458),ink.withAlphaComponent(0.97))
        box(NSRect(x:30,y:455,width:74,height:3),accent)
        text("Aiming",32,393,32,white,true)
        text("↑ ↓  SELECT     ← →  ADJUST     /     D-PAD",714,405,12,muted,false,1)
        box(NSRect(x:30,y:374,width:684,height:1),rule)
        for f in AimSettings.Field.allCases {
            let row=AimEditor.row(f), y=row.midY, active=editor.field==f
            if active {
                box(row,color(0x213c46))
                box(NSRect(x:row.minX,y:row.minY,width:3,height:row.height),accent)
            }
            text(f.name,37,y-9,15,active ? accent:white,true)
            let value=settings[f]
            if !f.toggle {
                let t=Double(value-f.range.lowerBound)/Double(f.range.upperBound-f.range.lowerBound)
                box(NSRect(x:214,y:y-2,width:178,height:4),rule)
                box(NSRect(x:214,y:y-2,width:178*t,height:4),accent)
                box(NSRect(x:211+178*t,y:y-7,width:6,height:14),active ? white:accent)
            }
            text(f.toggle ? (value==0 ? "OFF":"ON"):"\(value)%",458,y-8,14,active ? accent:white,false,1)
        }
        box(NSRect(x:494,y:101,width:1,height:256),rule)
        let cx=607.0, cy=252.0, radius=66.0
        text("RIGHT STICK",cx,339,12,accent,false,0.5)
        func disc(_ p:P,_ r:Double,_ c:NSColor) {
            c.setFill()
            NSBezierPath(ovalIn:NSRect(x:cx+p.x*radius-r,y:cy+p.y*radius-r,width:2*r,height:2*r)).fill()
        }
        disc(.zero,radius+1,rule)
        disc(.zero,radius,color(0x162732))
        disc(.zero,radius*settings.deadZone,color(0x5f4134))
        box(NSRect(x:cx-radius,y:cy,width:2*radius,height:1),rule)
        box(NSRect(x:cx,y:cy-radius,width:1,height:2*radius),rule)
        if let raw=editor.raw {
            let look=settings.stick(Float(raw.x),Float(raw.y))
            disc(raw/max(1,length(raw)),5,orange)
            disc(look/(Double(settings[.pad])/100),3.7,accent)
            text("INPUT",cx-16,160,11,orange,false,1)
            text("OUTPUT",cx+16,160,11,accent)
            let rates=String(format:"%.0f°/s   AIM %.0f°/s",length(look)*2.9*180/Double.pi,length(look)*1.3*settings.aimed*180/Double.pi)
            text(rates,cx,131,12,white,false,0.5)
        } else {
            text("Connect a controller",cx,145,13,muted,true,0.5)
        }
        box(NSRect(x:30,y:78,width:684,height:1),rule)
        for (action,s,rect) in AimEditor.buttons {
            let apply=action == .start
            box(rect,apply ? accent:color(0x253741))
            text(s,rect.midX,rect.midY-7,12,apply ? ink:white,false,0.5)
        }
    }
}

func checkAimSettings() {
    let suite="thame.tests."+UUID().uuidString, prefs=UserDefaults(suiteName:suite)!
    defer {prefs.removePersistentDomain(forName:suite)}
    let base=AimSettings()
    prefs.set([2,4],forKey:"thame.aim.v1")
    precondition(AimSettings.load(prefs)==base)
    prefs.set([-4,216,83,40,2,-1],forKey:"thame.aim.v1")
    let bounded=AimSettings.load(prefs)
    precondition(AimSettings.Field.allCases.map{bounded[$0]} == [25,200,85,35,1,0])
    var tuned=base
    tuned[.pad]=140;tuned[.scoped]=75;tuned[.zone]=5
    tuned[.mouse]=150;tuned[.mouseY]=1;tuned[.padY]=1
    tuned.save(prefs)
    precondition(AimSettings.load(prefs)==tuned)
    precondition(length(tuned.mouseDelta(P(10,20),1)-P(0.01125,-0.0225))<1e-10)
    precondition(length(base.mouseDelta(P(10,20),0)-P(0.022,0.044))<1e-10)
    precondition(base.stick(0,0.1) == .zero && tuned.stick(0,0.1).y<0)
    precondition(abs(length(tuned.stick(1,1))-1.4)<1e-10)

    let controller=GCController.withExtendedGamepad(),pad=controller.extendedGamepad!
    var editor=AimEditor(draft:tuned), nav=PadNavigation()
    pad.buttonX.setValue(1)
    precondition(nav.poll(pad,running:false,mapOpen:false) == .mark)
    func tick(_ t:Double)->AimEditor.Outcome? {
        editor.poll(nav.poll(pad,running:false,mapOpen:false,editing:true),pad:pad,now:t)
    }
    precondition(tick(0)==nil)
    pad.buttonX.setValue(0)
    pad.dpad.setValueForXAxis(1,yAxis:0)
    precondition(tick(1) == .editing && editor.draft[.mouse]==155)
    precondition(tick(1.3)==nil && tick(1.37) == .editing && editor.draft[.mouse]==160)
    pad.dpad.setValueForXAxis(0,yAxis:0)
    precondition(tick(1.5)==nil && editor.repeating==nil)
    pad.dpad.setValueForXAxis(0,yAxis:1)
    precondition(tick(2) == .editing && editor.field == .padY)
    pad.dpad.setValueForXAxis(-1,yAxis:0)
    precondition(tick(3) == .editing && tick(4)==nil && editor.draft[.padY]==0)
    let size=NSSize(width:800,height:540), origin=AimEditor.origin(size)
    for field in AimSettings.Field.allCases where !field.toggle {
        let y=origin.y+AimEditor.row(field).midY
        _=editor.pointer(NSPoint(x:origin.x+214,y:y),size)
        precondition(editor.draft[field]==field.range.lowerBound)
        _=editor.pointer(NSPoint(x:origin.x+530,y:y),size,drag:true)
        precondition(editor.draft[field]==field.range.upperBound)
    }
    for (i,button) in AimEditor.buttons.enumerated() {
        let result=editor.pointer(NSPoint(x:origin.x+button.2.midX,y:origin.y+button.2.midY),size)
        precondition(result == [AimEditor.Outcome.editing,.cancel,.apply][i] && editor.draft==base)
    }
    precondition(AimSettings.load(prefs)==tuned)
    pad.rightThumbstick.setValueForXAxis(1,yAxis:0)
    for zoom in [0.0,1.0] {
        pad.leftTrigger.setValue(Float(zoom))
        let input=Controls.gamepad(pad,settings:tuned)
        let rate=(zoom==1 ? 1.3*0.75:2.9)*1.4
        for hz in [30,60,120,144,240] {
            var game=Run(exploring:true)
            game.zoom=zoom;game.yaw=0
            for frame in 1...hz {
                _=game.advance(1/Double(hz),input)
                precondition(abs(game.view(input).yaw+rate*Double(frame)/Double(hz))<1e-8)
            }
        }
    }
    print("Validated aiming preferences, slider dragging, held D-pad and hip/aimed turns at 30–240 Hz")
}
