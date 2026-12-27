import Cocoa
import SceneKit
import simd

/// Render named viewpoints without running the test suite.
/// Each argument after --look is name:x,z,targetX,targetZ,eye,pitch,fov.
func lookAround(_ args:[String]) throws {
    let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
    renderer.scene=world.scene; renderer.pointOfView=camera
    gun.isHidden=true;drone.isHidden=true
    ContactLight.finishShots=CommandLine.arguments.contains("--finish")
    var time=0.0, pan=(0.0,0.0)
    for arg in args where arg != "--finish" {
        // at:12 draws the views that follow it 12 seconds into the scene clock.
        if arg.hasPrefix("at:") {time=Double(arg.dropFirst(3)) ?? 0;continue}
        let part=arg.split(separator:":")
        // steady:16,0.76 combines 16 frames drawn at 76% size. pan:1.2,0.05
        // turns by 1.2 degrees and walks 5 cm in each of those frames.
        if part.count==2 && (part[0]=="steady" || part[0]=="pan") {
            let n=part[1].split(separator:",").compactMap{Double($0)}
            if part[0]=="steady" {ContactLight.shotFrames=Int(n[0]);ContactLight.shotScale=n.count>1 ? n[1]:1;ContactLight.shotStep=1.0/60}
            else {pan=(n[0]*Double.pi/180,n[1])}
            continue
        }
        let n=part.count==2 ? part[1].split(separator:",").compactMap{Double($0)}:[]
        guard n.count==7 else {throw CocoaError(.keyValueValidation)}
        let p=P(n[0],n[1]), d=P(n[2],n[3])-p
        try autoreleasepool {
            camera.position=sc(world.survey.point(p,n[4]))
            camera.eulerAngles=sc(V(n[5],atan2(-d.x,-d.y),0))
            camera.camera!.fieldOfView=n[6]
            let way=normalize(d), rest=camera.eulerAngles, spot=camera.position
            ContactLight.approach={back in
                let k=Double(back)
                camera.eulerAngles=SCNVector3(rest.x,rest.y+CGFloat(pan.0*k),rest.z)
                camera.position=SCNVector3(spot.x-CGFloat(way.x*pan.1*k),spot.y,spot.z-CGFloat(way.y*pan.1*k))
            }
            let shot=renderer.daylightShot(atTime:time,with:CGSize(width:1200,height:675),antialiasingMode:.multisampling4X)
            let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try data.write(to:URL(fileURLWithPath:"build/\(part[0]).png"))
        }
        print("Rendered",part[0],"standing on clear ground:",world.clear(p))
    }
}

/// Moments from a fight in the finished picture, for judging the effects.
func lookAtCombat() throws {
    let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
    renderer.scene=world.scene;renderer.pointOfView=camera
    ContactLight.finishShots=true
    // --rolling draws every step, so that blended frames look as they do in play.
    ContactLight.rolling=CommandLine.arguments.contains("--rolling")
    let size=CGSize(width:1200,height:675), hud=HUD(frame:NSRect(origin:.zero,size:size))
    hud.running=true
    func lead(_ run:Run) {
        guard ContactLight.rolling else {return}
        autoreleasepool {
            camera.position=sc(run.eye);camera.eulerAngles=sc(V(run.pitch,run.yaw,0));camera.camera!.fieldOfView=67-24*run.zoom
            equipment.apply(run)
            _=renderer.daylightShot(atTime:run.elapsed,with:size,antialiasingMode:.multisampling2X)
        }
    }
    func take(_ run:Run,_ name:String) throws {
        try autoreleasepool {
            camera.position=sc(run.eye)
            camera.eulerAngles=sc(V(run.pitch,run.yaw,0))
            camera.camera!.fieldOfView=67-24*run.zoom
            equipment.apply(run)
            hud.state=run;hud.street=streetName(run.position)
            try hud.snapshot(renderer.daylightShot(atTime:run.elapsed,with:size,antialiasingMode:.multisampling4X),"combat-"+name)
        }
    }
    for armour in [false,true] {
        var run=sampleShot(armour)
        for i in 0...48 {
            _=run.advance(Run.step,Controls(fire:i==0));lead(run)
            if [0,6,18,42].contains(i) {try take(run,(armour ? "armour-":"hull-")+String(i))}
        }
    }
    var wall=sampleShot(false)
    wall.turn(P(0.35,-0.10))
    for i in 0...12 {
        _=wall.advance(Run.step,Controls(fire:i==0));lead(wall)
        if i==0 || i==8 {try take(wall,"wall-"+String(i))}
    }
    var hit=chargedRun()
    _=hit.advance(Run.step,Controls())
    for i in 0..<120 where hit.shield==100 {
        _=hit.advance(Run.step,Controls());lead(hit)
        if i==12 {try take(hit,"bolt")}
    }
    try take(hit,"hurt")
    print("Rendered combat pictures")
}

/// Moments from the opening flight in the finished picture.
func lookAtOpening() throws {
    let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
    renderer.scene=world.scene;renderer.pointOfView=camera
    ContactLight.finishShots=true
    let size=CGSize(width:1200,height:675), hud=HUD(frame:NSRect(origin:.zero,size:size))
    var flight=Opening(Run())
    equipment.apply(Run(exploring:true))
    for t in [0.0,2.5,5,8,10,12,13.5,15] {
        flight.time=t
        let pose=flight.pose(t)
        camera.position=sc(pose.eye);camera.eulerAngles=sc(V(pose.pitch,pose.yaw,0));camera.camera!.fieldOfView=67
        hud.opening=t<15 ? flight.title:nil
        if t==15 {equipment.apply(Run())}
        try autoreleasepool {
            try hud.snapshot(renderer.daylightShot(atTime:t,with:size,antialiasingMode:.multisampling4X),"opening-\(Int(t*10))")
        }
    }
    print("Rendered opening pictures")
}
