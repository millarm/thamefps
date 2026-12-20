import Cocoa
import SceneKit
import GameController
import simd

let world=try World(url:Bundle.main.url(forResource:"town",withExtension:"json")!)
let spawn=P(14.09,36.62)
let route=[P(0.76,22.21),P(-9.07,11.59),P(-20.27,-0.52),P(-29.56,-10.56),P(-45.68,-27.99),P(-71.16,-55.52)]
let camera=SCNNode()
camera.camera=SCNCamera()
camera.camera!.zNear=0.035
camera.camera!.zFar=400
camera.camera!.fieldOfView=67
camera.position=sc(world.survey.point(spawn,1.67))
camera.eulerAngles=SCNVector3(0,0.53,0)
world.scene.rootNode.addChildNode(camera)
func box(_ size:V,_ pos:V,_ tint:Int,_ parent:SCNNode){
    let g=SCNBox(width:size.x,height:size.y,length:size.z,chamferRadius:min(0.012,size.y/4))
    g.firstMaterial?.diffuse.contents=color(tint)
    let n=SCNNode(geometry:g); n.position=sc(pos); parent.addChildNode(n)
}
let gun=SCNNode()
camera.addChildNode(gun)
gun.position=sc(V(0.17,-0.16,-0.36))
box(V(0.087,0.11,0.42),.zero,0x26303a,gun)
box(V(0.06,0.07,0.29),V(0,0,-0.31),0x111921,gun)
box(V(0.065,0.12,0.09),V(0,-0.09,-0.07),0x35404a,gun)
for i in -1...1 where i != 0 {box(V(0.01,0.052,0.04),V(Double(i)*0.032,0.08,-0.04),0x101419,gun)}
box(V(0.07,0.009,0.04),V(0,0.106,-0.04),0x161b23,gun)
for i in 0..<8 {box(V(0.07,0.009,0.009),V(0,0.058,-0.08-Double(i)*0.016),0x15181c,gun)}
let drone=SCNNode()
let core=SCNSphere(radius:0.38)
core.firstMaterial?.diffuse.contents=color(0xf14f18)
core.firstMaterial?.emission.contents=color(0xd93609)
drone.geometry=core
for sign in [-1.0,1.0] {
    box(V(0.5,0.13,0.27),V(sign*0.42,0,0),0x192331,drone)
    box(V(0.2,0.05,0.29),V(sign*0.58,0.09,0),0xffb025,drone)
}
world.scene.rootNode.addChildNode(drone)
drone.position=sc(world.survey.point(route[0],2.2))

func confirmedHit(_ eye:V,_ aim:V,_ target:V)->Bool {
    let delta=target-eye
    guard dot(aim,delta)>0, length(cross(aim,delta))<0.44 else {return false}
    return world.unobstructed(eye,target)
}

func streetName(_ p:P)->String {
    var nearest=45.0, name="THAME"
    for r in world.town.roads where !r.name.isEmpty && r.width>=3.5 {
        for (a,b) in zip(r.points,r.points.dropFirst()) {
            let d=b-a
            let t=min(1,max(0,dot(p-a,d)/max(0.001,dot(d,d))))
            let dist=distance(p,a+d*t)
            if dist<nearest {nearest=dist; name=r.name.uppercased()}
        }
    }
    return name
}
func heading(_ yaw:Double)->String {
    let sector=Int((-yaw.truncatingRemainder(dividingBy:2*Double.pi)*4/Double.pi).rounded())
    return ["N","NE","E","SE","S","SW","W","NW"][(sector+8)%8]
}

if CommandLine.arguments.contains("--test") {
    precondition(heading(0)=="N" && heading(-Double.pi/2)=="E" && heading(0.78)=="NW")
    precondition(streetName(spawn)=="CORNMARKET" && streetName(route.last!)=="HIGH STREET")
    precondition(world.town.bays.count==6 && world.town.lots.count>=1)
    precondition(!world.clear(P(-8.76,-13.57)) && !world.clear(P(-12.63,-17.63)))
    precondition(!world.clear(world.town.bays[0].reduce(P.zero,+)/4))
    for b in world.highStreetInfill() {precondition(!world.clear(b.points.reduce(P.zero,+)/4))}

    precondition(world.clear(spawn))
    precondition(!world.clear(.zero) && !world.clear(P(0,-1200)))
    for p in route {precondition(world.clear(p),"Blocked target \(p)")}
    for (a,b) in zip([spawn]+route,route) {
        let eye=world.survey.point(a,1.67), target=world.survey.point(b,2.25)
        let direction=normalize(target-eye)
        precondition(confirmedHit(eye,direction,target),"Blocked shot from \(a) to \(b)")
        precondition(!confirmedHit(eye,-direction,target))
        for j in 0...100 {precondition(world.clear(a+(b-a)*Double(j)/100))}
    }
    let west=world.survey.point(P(-15,8),2),east=world.survey.point(P(15,-8),2)
    precondition(!confirmedHit(west,normalize(east-west),east),"Shot passed through the Town Hall")
    precondition(!confirmedHit(east,normalize(west-east),west))
    precondition(!world.unobstructed(world.survey.point(spawn,1.7),world.survey.point(route[0],-1)))
    print("Validated shots, misses, occlusion, spawn, target positions, boundary, Town Hall collision and \(world.triangles) triangles")
    if CommandLine.arguments.contains("--render") {
        let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
        renderer.scene=world.scene; renderer.pointOfView=camera
        let image=renderer.snapshot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
        let png=NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!
        try png.write(to:URL(fileURLWithPath:"build/street.png"))
        gun.isHidden=true; drone.isHidden=true
        for (name,p,look,fov) in [("hall",P(-34,-13),P(-5,-5),57.0),("market",P(-71.16,-55.52),P(-10,-8),61.0),("parking",P(-69,-61),P(-45,-42),57.0),("cornmarket",P(1,21),P(45,69),57.0)] {
            let dir=normalize(look-p)
            camera.position=sc(world.survey.point(p,1.67))
            camera.eulerAngles=sc(V(name=="hall" ? 0.235:0.09,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=fov
            let shot=renderer.snapshot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try data.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        camera.camera!.fieldOfView=67; camera.eulerAngles.x=0
        gun.isHidden=false; drone.isHidden=false
        if CommandLine.arguments.contains("--profile") {
            var times=[Double]()
            for i in 0..<72 {
                autoreleasepool {
                    let p=spawn+(route.last!-spawn)*(Double(i)/72)
                    camera.position=sc(world.survey.point(p,1.67))
                    camera.eulerAngles.y=0.78
                    let start=CACurrentMediaTime()
                    _=renderer.snapshot(atTime:Double(i+1)/60,with:CGSize(width:1280,height:720),antialiasingMode:.multisampling2X)
                    if i>=12 {times.append((CACurrentMediaTime()-start)*1000)}
                }
            }
            times.sort()
            print(String(format:"720p synchronous snapshots including readback (60 samples): median %.2f ms, p95 %.2f ms",times[30],times[56]))
        }
    }
    exit(0)
}

final class Game: SCNView {
    var keys=Set<UInt16>()
    var exploring=false, previousY=false, previousMenu=false
    var street="CORNMARKET", streetUpdate=0.0
    var player=spawn, yaw=0.53, pitch=0.0, time=0.0, cooldown=0.0, reload=0.0
    var index=0, ammo=12, captured=false, firing=false, aiming=false, running=false
    var last=CACurrentMediaTime(), bob=0.0, previousA=false
    let hud=NSTextField(labelWithString:""), reticle=NSTextField(labelWithString:"+")
    let info=NSTextField(labelWithString:"")
    override var acceptsFirstResponder:Bool {true}
    func setup(){
        scene=world.scene; pointOfView=camera; antialiasingMode = .multisampling2X
        preferredFramesPerSecond=60; isPlaying=true; rendersContinuously=true
        for label in [hud,reticle,info] {
            label.font = .monospacedSystemFont(ofSize:14,weight:.semibold)
            label.textColor = .white; label.alignment = .center
            label.backgroundColor=NSColor.black.withAlphaComponent(0.68)
            label.drawsBackground=true; addSubview(label)
        }
        reticle.drawsBackground=false; reticle.font = .systemFont(ofSize:23,weight:.light)
        Timer.scheduledTimer(withTimeInterval:1/120,repeats:true){[weak self] _ in self?.tick()}
    }
    override func layout(){
        super.layout()
        hud.frame=NSRect(x:0,y:bounds.height-32,width:bounds.width,height:32)
        info.frame=NSRect(x:0,y:0,width:bounds.width,height:26)
        reticle.frame=NSRect(x:bounds.midX-15,y:bounds.midY-15,width:30,height:30)
    }
    func capture(_ on:Bool){
        guard captured != on else {return}
        captured=on
        CGAssociateMouseAndMouseCursorPosition(on ? 0:1)
        if on {NSCursor.hide()} else {NSCursor.unhide(); keys.removeAll(); firing=false; aiming=false}
    }
    func start(explore:Bool=false){
        if explore != exploring || index==route.count || time>=90 {
            exploring=explore
            gun.isHidden=explore; drone.isHidden=explore; reticle.isHidden=explore
            cooldown=0; bob=0; streetUpdate=0; firing=false; aiming=false
            player=spawn; yaw=0.53; pitch=0; index=0; time=0; ammo=12; reload=0
        }
        running=true; capture(true)
    }
    override func keyDown(with e:NSEvent){
        if e.keyCode==53 {running=false; capture(false); return}
        if e.keyCode==36 && !running {start(explore:exploring);return}
        if e.keyCode==14 && !running && !e.isARepeat {start(explore:!exploring);return}
        keys.insert(e.keyCode)
    }
    override func keyUp(with e:NSEvent){keys.remove(e.keyCode)}
    override func mouseMoved(with e:NSEvent){
        guard captured else {return}
        let speed=aiming ? 0.001:0.0022
        yaw-=e.deltaX*speed; pitch-=e.deltaY*speed
    }
    override func mouseDragged(with e:NSEvent){mouseMoved(with:e)}
    override func rightMouseDragged(with e:NSEvent){mouseMoved(with:e)}
    override func mouseDown(with e:NSEvent){if !captured {start(explore:exploring)} else {firing=true}}
    override func mouseUp(with e:NSEvent){firing=false}
    override func rightMouseDown(with e:NSEvent){aiming=true}
    override func rightMouseUp(with e:NSEvent){aiming=false}
    func tick(){
        let now=CACurrentMediaTime(), dt=min(0.04,now-last); last=now
        if window?.isKeyWindow != true {running=false; capture(false);return}
        let pad=GCController.controllers().first?.extendedGamepad
        let a=pad?.buttonA.isPressed ?? false
        let yButton=pad?.buttonY.isPressed ?? false
        let menu=pad?.buttonMenu.isPressed ?? false
        if menu && !previousMenu && running {running=false;capture(false)}
        if a && !previousA && !running {start(explore:exploring)}
        if yButton && !previousY && !running {start(explore:!exploring)}
        previousY=yButton; previousMenu=menu
        previousA=a
        if !running {
            let message=index==route.count ? "CLEAR  /  \(Int(time))s" : time>=90 ? "TIME UP":"THAME    /    HIGH STREET"
            hud.stringValue=exploring ? "EXPLORE    •    CLICK / A   RESUME      E / Y   START CHALLENGE" : message+"    •    CLICK / A   PLAY      E / Y   EXPLORE"
            info.stringValue="WASD move   ⇧ sprint   RMB aim   LMB fire   R reload   Esc pause     |     © OpenStreetMap contributors"
            return
        }
        if !exploring {time+=dt; cooldown-=dt}
        if reload>0 {reload-=dt; if reload<=0 {ammo=12}}
        if (keys.contains(15) || pad?.buttonX.isPressed==true || ammo==0) && ammo<12 && reload<=0 {reload=1.1}
        func stick(_ x:Float?)->Double {let f=Double(x ?? 0);return abs(f)<0.13 ? 0:f}
        let zoom=aiming || pad?.leftTrigger.isPressed==true
        let sensitivity=zoom ? 1.1:2.5
        yaw-=stick(pad?.rightThumbstick.xAxis.value)*dt*sensitivity
        pitch+=stick(pad?.rightThumbstick.yAxis.value)*dt*sensitivity
        pitch=max(-1.4,min(1.4,pitch))
        let forward=P(-sin(yaw),-cos(yaw)), right=P(cos(yaw),-sin(yaw))
        func key(_ n:UInt16)->Double {keys.contains(n) ? 1:0}
        let x=key(2)-key(0)+stick(pad?.leftThumbstick.xAxis.value)
        let y=key(13)-key(1)+stick(pad?.leftThumbstick.yAxis.value)
        let dir=forward*y+right*x
        let sprint=NSEvent.modifierFlags.contains(.shift) || pad?.leftThumbstickButton?.isPressed==true
        let step=dir/max(1,length(dir))*dt*(zoom ? 2.4:sprint ? 7.3:4.6)
        for offset in [P(step.x,0),P(0,step.y)] where world.clear(player+offset){player+=offset}
        bob+=length(step)*1.95
        let eye=world.survey.point(player,1.67+sin(bob*2)*0.025)
        camera.position=sc(eye); camera.eulerAngles=sc(V(pitch,yaw,0))
        camera.camera!.fieldOfView=zoom ? 43:67
        gun.position=sc(V(zoom ? 0:0.17,(zoom ? -0.084:-0.16)-max(0,sin(reload*2.85))*0.24,-0.36+max(0,cooldown)*0.34))
        if exploring {
            if now>=streetUpdate {street=streetName(player);streetUpdate=now+0.35}
            let elevation=world.survey.height(player)+Double(world.survey.elevation[110*311+155])/100
            hud.stringValue="\(street)     •     \(heading(yaw))     •     \(Int(elevation.rounded())) m ODN"
            info.stringValue="Explore     •     Right click to zoom     •     Esc to pause     |     © OpenStreetMap contributors"
            return
        }
        let target=world.survey.point(route[index],2.25+0.38*sin(time*2.1))
        drone.position=sc(target); drone.eulerAngles.y = -atan2(target.x-eye.x,eye.z-target.z)
        let aim=v(forward*cos(pitch),sin(pitch))
        if (firing || pad?.rightTrigger.isPressed==true) && cooldown<=0 && reload<=0 {
            cooldown=0.16; ammo-=1
            NSSound(named:"Tink")?.play()
            if confirmedHit(eye,aim,target) {index+=1; NSSound(named:"Glass")?.play()}
        }
        if index==route.count || time>=90 {running=false;capture(false);return}
        hud.stringValue="THAME    /    HIGH STREET       \(index) / \(route.count) DRONES       \(Int(ceil(90-time)))s       "+(reload>0 ? "RELOADING":"\(ammo) / 12")
        let bearing=dot(right,route[index]-player)
        let arrow=abs(bearing)<1 && dot(forward,route[index]-player)>0 ? "↑":bearing>0 ? "→":"←"
        info.stringValue="\(arrow)  \(Int(distance(player,route[index]))) m      •      Esc pause      |      © OpenStreetMap contributors"
    }
}
let app=NSApplication.shared
app.setActivationPolicy(.regular)
let window=NSWindow(contentRect:NSRect(x:0,y:0,width:1200,height:720),styleMask:[.titled,.closable,.resizable,.miniaturizable],backing:.buffered,defer:false)
window.title="Thame • High Street"
let game=Game(frame:window.contentView!.bounds)
window.contentView=game; game.setup(); window.acceptsMouseMovedEvents=true
window.center(); window.makeKeyAndOrderFront(nil); window.makeFirstResponder(game)
NotificationCenter.default.addObserver(forName:NSWindow.willCloseNotification,object:window,queue:.main){_ in game.capture(false);app.terminate(nil)}
app.activate(ignoringOtherApps:true)
app.run()
