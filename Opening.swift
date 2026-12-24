import Cocoa
import SceneKit
import simd

/// The camera flight that opens the game: over the roofs of the town and down
/// into the place where the first challenge starts. Any key, click or
/// controller button ends it. It does not run when macOS is set to reduce
/// motion, or with --no-opening. The route is invented and avoids buildings.
struct Opening {
    private struct Key {let at:Double, back:Double, side:Double, height:Double}
    static let length=15.0
    static var wanted:Bool {
        !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion && !CommandLine.arguments.contains("--no-opening")
    }
    // Metres behind and to the right of the first pose, and above the ground.
    private static let keys=[Key(at:0,back:410,side:-150,height:112),Key(at:4,back:265,side:-70,height:84),
                             Key(at:8,back:128,side:-14,height:52),Key(at:11.6,back:38,side:0,height:21),
                             Key(at:15,back:0,side:0,height:0)]
    private let finish:Run
    var time=0.0
    init(_ run:Run) {finish=run}
    var done:Bool {time>=Self.length}

    private func place(_ k:Key)->V {
        if k.back==0 {return finish.eye}
        let p=finish.position-finish.forward*k.back+finish.right*k.side
        return V(p.x,finish.eye.y-1.67+k.height,p.y)
    }
    func pose(_ clock:Double)->(eye:V,yaw:Double,pitch:Double) {
        let ks=Self.keys, t=min(max(0,clock),Self.length)
        let i=max(1,ks.firstIndex{$0.at>=t} ?? ks.count-1)
        // A cubic through the points, with no speed at either end.
        func slope(_ j:Int)->V {
            if j==0 || j==ks.count-1 {return .zero}
            return (place(ks[j+1])-place(ks[j-1]))/(ks[j+1].at-ks[j-1].at)
        }
        let a=place(ks[i-1]), b=place(ks[i]), h=ks[i].at-ks[i-1].at, u=(t-ks[i-1].at)/h
        let u2=u*u, u3=u2*u
        let first=(2*u3-3*u2+1)*a+(u3-2*u2+u)*h*slope(i-1)
        let eye=first+(3*u2-2*u3)*b+(u3-u2)*h*slope(i)
        // Watch the middle of the town, then settle on the first view.
        let end=finish.eye+finish.direction*45
        let s=min(1,max(0,(t-6)/8)), blend=s*s*(3-2*s)
        let look=V(0,finish.eye.y+6,0)*(1-blend)+end*blend
        let d=normalize(look-eye)
        return (eye,atan2(-d.x,-d.z),asin(d.y))
    }
    /// Strength of the title over the picture.
    var title:Double {min(1,max(0,(time-0.8)/1.4))*min(1,max(0,(Self.length-0.4-time)/1.4))}

    static func check() {
        let run=Run(), flight=Opening(run)
        var last=flight.pose(0)
        for i in 1...900 {
            let next=flight.pose(length*Double(i)/900)
            let p=P(next.eye.x,next.eye.z)
            precondition(world.contact(last.eye,next.eye)==nil,"The opening flight meets something at \(p)")
            precondition(next.eye.y-world.survey.point(p,0).y>1.2)
            precondition(distance(last.eye,next.eye)<1.1)
            last=next
        }
        precondition(distance(last.eye,run.eye)<1e-6 && abs(last.pitch-run.pitch)<1e-6 && abs(cos(last.yaw-run.yaw)-1)<1e-9)
        precondition(flight.title==0)
        print("Validated opening flight clearance, speed and final pose")
    }
}

/// A free camera for taking pictures while exploring. The player stays put.
struct PhotoCamera {
    static let reach=80.0, ceiling=60.0
    let origin:V
    var eye:V, yaw:Double, pitch:Double, field=60.0
    init(_ run:Run) {origin=run.eye;eye=run.eye;yaw=run.yaw;pitch=run.pitch}
    mutating func turn(_ d:P) {
        yaw-=d.x*field/67
        pitch=min(1.5,max(-1.5,pitch+d.y*field/67))
    }
    mutating func zoom(_ amount:Double) {field=min(85,max(18,field*exp(-amount)))}
    mutating func move(_ way:V,_ dt:Double,fast:Bool) {
        guard length_squared(way)>1e-6 else {return}
        let forward=V(-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch)), right=V(cos(yaw),0,-sin(yaw))
        let along=forward*way.z+right*way.x+V(0,way.y,0)
        let step=along*min(dt,0.1)*(fast ? 14:4.5)
        guard length_squared(step)>1e-12 else {return}
        var next=eye+step
        let out=P(next.x-origin.x,next.z-origin.z)
        if length(out)>Self.reach {
            let edge=out*(Self.reach/length(out))
            next.x=origin.x+edge.x;next.z=origin.z+edge.y
        }
        let ground=world.survey.point(P(next.x,next.z),0).y
        next.y=min(ground+Self.ceiling,max(ground+0.35,next.y))
        // Stay a hand's breadth from walls and roofs.
        let travel=next-eye
        guard length(travel)>1e-6,world.contact(eye,next+normalize(travel)*0.25)==nil else {return}
        eye=next
    }

    static func check() {
        var run=Run(exploring:true)
        run.position=spawn
        var c=PhotoCamera(run)
        for _ in 0..<900 {c.move(V(0,1,0),0.05,fast:true)}
        precondition(c.eye.y-world.survey.point(P(c.eye.x,c.eye.z),0).y<=ceiling+1e-6)
        for _ in 0..<900 {c.move(V(1,0,1),0.05,fast:true)}
        precondition(hypot(c.eye.x-c.origin.x,c.eye.z-c.origin.z)<=reach+1e-6)
        for _ in 0..<900 {c.move(V(0,-1,0),0.05,fast:false)}
        precondition(c.eye.y-world.survey.point(P(c.eye.x,c.eye.z),0).y>=0.35-1e-6)
        c.zoom(9);precondition(c.field==18);c.zoom(-9);precondition(c.field==85)
        print("Validated photo camera height, reach and zoom")
    }

    /// Save a picture with the credit that the map data requires.
    static func save(_ picture:NSImage) throws->URL {
        let size=picture.size
        let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:Int(size.width),pixelsHigh:Int(size.height),bitsPerSample:8,
                                    samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap)
        picture.draw(in:NSRect(origin:.zero,size:size))
        let shade=NSShadow();shade.shadowColor=NSColor.black.withAlphaComponent(0.7);shade.shadowBlurRadius=4
        let text=NSAttributedString(string:"© OpenStreetMap contributors",attributes:[
            .font:NSFont.systemFont(ofSize:size.height/72,weight:.medium),.foregroundColor:NSColor.white,.shadow:shade])
        text.draw(at:NSPoint(x:size.width-text.size().width-size.height/60,y:size.height/90))
        NSGraphicsContext.restoreGraphicsState()
        let folder=FileManager.default.urls(for:.picturesDirectory,in:.userDomainMask)[0].appendingPathComponent("Thame")
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        let stamp=DateFormatter();stamp.locale=Locale(identifier:"en_US_POSIX");stamp.dateFormat="yyyy-MM-dd HH.mm.ss.SSS"
        let url=folder.appendingPathComponent("Thame \(stamp.string(from:Date())).png")
        guard let data=bitmap.representation(using:.png,properties:[:]) else {throw CocoaError(.fileWriteUnknown)}
        try data.write(to:url,options:.withoutOverwriting)
        return url
    }
}

extension HUD {
    func drawOpening(_ strength:Double) {
        guard strength>0 else {return}
        let h=bounds.height, cx=bounds.width/2, size=min(150,bounds.width*0.115)
        let ink=NSColor.white.withAlphaComponent(strength)
        spaced("THAME",size,.heavy,size*0.20,cx,h*0.56,ink)
        color(0x62e6ee).withAlphaComponent(strength).setFill()
        NSRect(x:cx-42,y:h*0.56-14,width:84,height:3).fill()
        spaced("OXFORDSHIRE",size*0.17,.semibold,size*0.085,cx,h*0.56-34-size*0.17,ink)
        spaced("PRESS ANY KEY",12,.medium,3,cx,46,ink)
        spaced("© OpenStreetMap contributors",10,.medium,0,cx,14,ink)
    }
    func drawPhoto(_ note:String) {
        guard !note.isEmpty else {return}
        spaced(note,12,.medium,0.6,bounds.width/2,22,.white)
    }
    /// Centred text with letter spacing.
    func spaced(_ text:String,_ size:Double,_ weight:NSFont.Weight,_ gap:Double,_ x:Double,_ y:Double,_ ink:NSColor) {
        let shade=NSShadow()
        shade.shadowColor=NSColor.black.withAlphaComponent(0.45*ink.alphaComponent)
        shade.shadowBlurRadius=max(3,size*0.10);shade.shadowOffset=NSSize(width:0,height:-max(1,size*0.02))
        let line=NSAttributedString(string:text,attributes:[.font:NSFont.systemFont(ofSize:size,weight:weight),.kern:gap,.foregroundColor:ink,.shadow:shade])
        line.draw(at:NSPoint(x:x-(line.size().width-gap)/2,y:y))
    }
}
