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
    var time=0.0
    for arg in args where arg != "--finish" {
        // at:12 draws the views that follow it 12 seconds into the scene clock.
        if arg.hasPrefix("at:") {time=Double(arg.dropFirst(3)) ?? 0;continue}
        let part=arg.split(separator:":")
        let n=part.count==2 ? part[1].split(separator:",").compactMap{Double($0)}:[]
        guard n.count==7 else {throw CocoaError(.keyValueValidation)}
        let p=P(n[0],n[1]), d=P(n[2],n[3])-p
        try autoreleasepool {
            camera.position=sc(world.survey.point(p,n[4]))
            camera.eulerAngles=sc(V(n[5],atan2(-d.x,-d.y),0))
            camera.camera!.fieldOfView=n[6]
            let shot=renderer.daylightShot(atTime:time,with:CGSize(width:1200,height:675),antialiasingMode:.multisampling4X)
            let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try data.write(to:URL(fileURLWithPath:"build/\(part[0]).png"))
        }
        print("Rendered",part[0],"standing on clear ground:",world.clear(p))
    }
}
