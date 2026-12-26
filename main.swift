import Cocoa
import SceneKit
import GameController
import simd

let world=try autoreleasepool {try World(url:Bundle.main.url(forResource:"town",withExtension:"json")!)}
if CommandLine.arguments.contains("--bake-cars") || CommandLine.arguments.contains("--bake-water") || CommandLine.arguments.contains("--bake-glass") || CommandLine.arguments.contains("--bake-homes") {exit(0)}
let spawn=Crossing.centre
if CommandLine.arguments.contains("--bake-walk") {try WalkGrid.bake();exit(0)}
if CommandLine.arguments.contains("--walk-test") {WalkGrid.audit(CommandLine.arguments.contains("--all-pairs"));exit(0)}
let route=[P(0.76,22.21),P(-9.07,11.59),P(-20.27,-0.52),P(-29.56,-10.56),P(-45.68,-27.99),P(-71.16,-55.52)]
let camera=SCNNode()
camera.camera=SCNCamera()
camera.camera!.zNear=0.035
camera.camera!.zFar=World.farPlane
camera.camera!.fieldOfView=67
camera.position=sc(world.survey.point(spawn,1.67))
camera.eulerAngles=SCNVector3(0,0.53,0)
world.scene.rootNode.addChildNode(camera)
let crossingLights=CrossingLights(world)
let equipment=Equipment(camera,world.scene)
let gun=equipment.weapon, drone=equipment.drone

func streetName(_ p:P)->String {
    if let name=SportsPlaces.name(p) {return name}
    if distance_squared(p,Swan.route[3])<625 && Swan.contains(p) {return "SWAN WALK"}
    for (field,name) in zip(Field.all,["FOOTBALL PITCH","RUGBY PITCH","HOCKEY PITCH","CRICKET SQUARE"]) where field.contains(p) {
        return name
    }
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

if let i=CommandLine.arguments.firstIndex(where:{["--brook-film","--wind-film"].contains($0)}) {
    guard i+1<CommandLine.arguments.count,
          let pipe=FileHandle(forWritingAtPath:CommandLine.arguments[i+1]) else {throw CocoaError(.fileWriteUnknown)}
    try landscapeFilm(pipe,wind:CommandLine.arguments[i]=="--wind-film")
    try pipe.close()
    exit(0)
}

if let i=CommandLine.arguments.firstIndex(of:"--compare-motion") {
    guard i+1<CommandLine.arguments.count,
          let pipe=FileHandle(forWritingAtPath:CommandLine.arguments[i+1]) else {throw CocoaError(.fileWriteUnknown)}
    try compareMotion(pipe)
    try pipe.close()
    exit(0)
}

// Paired native and supersampled views on the same daylight path as gameplay.
if CommandLine.arguments.contains("--grain-study") {
    let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
    renderer.scene=world.scene; renderer.pointOfView=camera
    gun.isHidden=true;drone.isHidden=true
    let mode=CommandLine.arguments.contains("--point-grain") ? "point":"filtered"
    for (name,p,forward,rise,pitch) in [
        ("mat",PlayArea.at(16.7,7),PlayArea.u,1.61,-0.57),
        ("close",PlayArea.at(16.7,7),PlayArea.u,0.78,-1.34),
        ("bank",Bank.point(2.2,5.4),-Bank.n,1.67,0.085),
        ("park",PlayArea.at(20.37,4.91),normalize(PlayArea.at(24.39,13.8)-PlayArea.at(20.37,4.91)),1.4,-0.22)
    ] {
        for phase in 0...1 {
            let at=p+P(-forward.y,forward.x)*(0.007*Double(phase))
            camera.position=sc(world.survey.point(at,rise))
            camera.eulerAngles=sc(V(pitch,atan2(-forward.x,-forward.y),0))
            camera.camera!.fieldOfView=57
            for scale in [1,3] {
                try autoreleasepool {
                    let size=CGSize(width:800*scale,height:480*scale)
                    let image=renderer.daylightShot(atTime:0,with:size,antialiasingMode:.multisampling2X)
                    let data=NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                    try data.write(to:URL(fileURLWithPath:"build/grain-\(mode)-\(name)-\(phase)-\(scale).png"))
                }
            }
        }
    }
    exit(0)
}

if let i=CommandLine.arguments.firstIndex(of:"--export-garages") {try GarageMouth.export(CommandLine.arguments[i+1]);exit(0)}
if let i=CommandLine.arguments.firstIndex(of:"--export-outlines") {try Outlines.export(world,CommandLine.arguments[i+1]);exit(0)}
if CommandLine.arguments.contains("--look-opening") {try lookAtOpening();exit(0)}
if CommandLine.arguments.contains("--look-combat") {try lookAtCombat();exit(0)}
if let i=CommandLine.arguments.firstIndex(of:"--look") {try lookAround(Array(CommandLine.arguments.dropFirst(i+1)));exit(0)}
if CommandLine.arguments.contains("--acoustics") {try Soundscape.checkAcoustics();exit(0)}
if CommandLine.arguments.contains("--cost-study") {costStudy();exit(0)}
if CommandLine.arguments.contains("--profile-shelves") {try profileShelves();exit(0)}
if CommandLine.arguments.contains("--test") {
    Synthesis.validate()
    checkAmbience()
    try Soundscape.checkAcoustics()
    HUD.checkPlayRegions()
    SightGuide.check()
    checkMap()
    WalkGrid.check()
    DrawableCadence.check()
    InputTiming.check()
    FrameBudget.check()
    DesktopButtons.check()
    checkElms()
    try checkFields()
    checkRecreation()
    checkSolar()
    checkOverhead()
    checkGrounds()
    try LowerSchool.check(world)
    try UpperSchool.check(world)
    try JohnHampden.check(world)
    try BarleyHill.check(world)
    try StJosephs.check(world)
    try Allotments.check(world)
    checkSouthernWorks()
    checkPearce()
    checkPlayground()
    checkPlaySpots()
    checkGardenWalls()
    world.checkDoorPaths()
    world.checkFurniture()
    checkSteps()
    Crescent.check(world)
    try ParkStreet.check(world)
    try College.check(world)
    try Oxford.check(world)
    try Summersbee.check(world)
    try CrossKeys.check(world)
    try ParkCourt.check(world)
    try Westgate.check(world)
    try LeaTerrace.check(world)
    try SwanLane.check(world)
    try Sharman.check(world)
    try Mercian.check(world)
    try Burgage.check(world)
    try Moats.check(world)
    try Michaelis.check(world)
    try GrainStore.check(world)
    try Wellington.check(world)
    try Corbetts.check(world)
    try GasAlley.check(world)
    try Seymour.check(world)
    try Lodges.check(world)
    try Windmill.check(world)
    precondition(streetName(P(210,391))=="MAYS FIELD")
    checkRail()
    checkChinnor()
    checkWatkins()
    checkHall()
    CycleParking.check(world)
    checkHallStop()
    BusStop.check(world)
    BrookBoard.check(world)
    StreetLight.check(world)
    world.sunlight.checkRegistration()
    if CommandLine.arguments.contains("--check-sunlight") {world.sunlight.checkScroll()}
    checkMuseum()
    checkThatch()
    checkChurch()
    try ReflectionAtlas.checkCapture()
    checkRoofs()
    checkHomes()
    checkFrontages(world)
    checkOutbuildings(world)
    checkKerbCars(world)
    checkAnnexes(world)
    checkWings(world)
    checkMapleRoad(world)
    checkConcrete(world)
    checkStockRoad(world)
    checkNelsonStreet(world)
    checkAbingdonClose(world)
    checkOldRows(world)
    checkSplitBlocks(world)
    checkBlockDoors(world)
    checkWorks(world)
    checkLeaDormers(world)
    checkAreas(world)
    checkStAndrewsCourt(world)
    checkMarston()
    Cromwell.check(world)
    Weldon.check(world)
    checkBlake(world)
    Arnold.check(world)
    checkFootpathLinks()
    checkFittedFootways()
    checkGarages()
    world.turf.check(world)
    try BookRow.check(world)
    try Deli.check(world)
    try Nightingale.check(world)
    checkContacts()
    try checkSurfaces()
    checkWetlands()
    try Leisure.check(world)
    checkMarks()
    try Soundscape.checkVoiceStart()
    checkEquipment()
    checkBreakup()
    world.sunlight.moving.checkMotion()
    world.sunlight.flags.checkMotion()
    checkClearance()
    checkStance()
    let stems=world.trunks.values.flatMap{$0}
    precondition(stems.count>2000)
    for (p,_) in stems {precondition(!world.clear(p))}
    for p in [P(-483,380),P(-649,504),P(-262,-347)] {
        let group=world.survey.trees.filter{distance(P($0.x,$0.y),p)<50}
        precondition(group.count>=20 && group.contains{$0.z>=12})
    }
    let centres=Set(stems.map{$0.0})
    checkTreeShells(centres)
    precondition(world.woodland.count>400 && world.woodland.allSatisfy{centres.contains(P($0.x,$0.y)) || !world.clear(P($0.x,$0.y))})
    print("Validated tree collisions and canopy coverage at the brook, trail and churchyard")
    checkMarket()
    checkStreets()
    checkRetail()
    Pelican.check()
    Cooperative.check(world)
    Greyhound.check(world)
    Swan.check(world)
    EastRow.check(world)
    SwanRow.check(world)
    UpperRow.check(world)
    UpperNorth.check(world)
    Bazaar.check(world)
    SettLane.check(world)
    MarketSeats.check(world)
    checkBank()
    Mend.check(world)
    try BlackHorse.check(world)
    try SixBells.check(world)
    try ChurchCorner.check(world)
    try Barns.check(world)
    try BellsRow.check(world)
    try Bertie.check(world)
    try BertieCourt.check(world)
    try Bakery.check(world)
    try Birdcage.check(world)
    checkPassages(world)
    checkBellLane()
    playtest()
    checkIncoming()
    checkWalkingKeys()
    checkViewMotion()
    checkController()
    checkAimSettings()
    checkCourses()
    checkPadNavigation()
    Opening.check()
    PhotoCamera.check()
    try Rumble.check()
    precondition(heading(0)=="N" && heading(-Double.pi/2)=="E" && heading(0.78)=="NW")
    precondition(streetName(spawn)=="CORNMARKET" && streetName(route.last!)=="HIGH STREET")
    checkCars()
    checkOffices()
    precondition(!world.town.lots.isEmpty)
    checkParking()
    precondition(!world.clear(Kiosk.centre) && !world.clear(P(-12.63,-17.63)))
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
        try ReflectionAtlas.checkJoins()
        try SwanRow.export(world)
        let shopShell=world.swanShell[Swan.rear]!.map {a,b,c in [a,b,c].map {V($0.x,$0.z,$0.y+world.survey.datum)}}
        try JSONEncoder().encode(shopShell).write(to:URL(fileURLWithPath:"build/swan-walk.json"))
        let hotel=world.swanShell[Swan.hotel]!.map {a,b,c in [a,b,c].map {V($0.x,$0.z,$0.y+world.survey.datum)}}
        try JSONEncoder().encode(hotel).write(to:URL(fileURLWithPath:"build/swan-shell.json"))
        try Soundscape.outdoorDemo()
        let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
        renderer.scene=world.scene; renderer.pointOfView=camera
        let rotation=camera.eulerAngles, place=camera.position, originalFov=camera.camera!.fieldOfView
        let equipmentHidden=gun.isHidden, targetHidden=drone.isHidden
        gun.isHidden=true
        drone.isHidden=true
        for (name,x,z,target,pitch,fov) in [
            ("nightingale",3.55,11.8,3.55,0.215,43.0),
            ("nightingale-shop",3.45,5.5,3.45,0.025,50.0),
            ("nightingale-row",-3.01,11.216,3.162,0.16984,41.396)] {
            let photo=name=="nightingale-row"
            let p=Nightingale.at(x,z), d=Nightingale.at(target,0)-p
            precondition(world.clear(p))
            let base=world.survey.height(Nightingale.at(Nightingale.w/2,0))
            camera.position=sc(photo ? v(p,base+1.50):world.survey.point(p,1.67+world.streetRise(p)))
            camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
            camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:photo ? CGSize(width:1700,height:1204):CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try data.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for (name,x,z,tx,tz,pitch,fov) in [
            ("deli-front",4.0,13.8,4.0,0.0,0.218,43.0),
            ("deli-corner",-5.613,2.8013,0.0437,0.0,0.05414,41.827),
            ("deli-door",-1.56,0.42,0.71,-0.79,-0.13,61.0),
            ("pump-lane",-1.23,-8.5,-1.23,1.0,0.086,64.0),
            ("deli-awning",7.44,2.34,2.1,0.13,0.02,59.0)] {
            let p=Deli.at(x,z), d=Deli.at(tx,tz)-p
            print("Deli camera",name,world.clear(p))
            precondition(world.clear(p))
            let photo=name=="deli-corner"
            let height=world.survey.height(Deli.at(4,0))+1.521
            camera.position=sc(photo ? v(p,height):world.survey.point(p,1.67+world.streetRise(p)))
            camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
            camera.camera!.fieldOfView=fov
            let size=photo ? CGSize(width:1920,height:1080):CGSize(width:1280,height:800)
            let shot=renderer.daylightShot(atTime:0,with:size,antialiasingMode:.multisampling4X)
            let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try data.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for (name,x,z,tx,pitch,fov) in [
            ("book-row",10.05,16.75,10.05,0.128,56.0),
            ("book-front",2.96,12.7,2.96,0.219,43.0),
            ("book-shop",4.87,6.08,4.87,0.064,47.0),
            ("book-glass",7.43,2.49,7.23,-0.076,53.0),
            ("book-jackets",7.27,0.766,7.27,-0.057,49.0),
            ("book-entry",4.84,2.22,4.84,-0.12,61.0),
            ("book-east",11.3202,4.90571,6.1702,0.319384,51.046),
            ("coral",17.1,14.4,16.9,0.134,39.0)] {
            let p=BookRow.at(x,z), d=BookRow.at(tx,0)-p
            print("Bookshop camera",name,world.clear(p))
            precondition(world.clear(p))
            let photo=name=="book-east"
            let height=world.survey.height(BookRow.at(4,0))+1.376
            camera.position=sc(photo ? v(p,height):world.survey.point(p,1.67+world.streetRise(p)))
            camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),photo ? 0.121068:0))
            camera.camera!.fieldOfView=fov
            let size=photo ? CGSize(width:1600,height:1200):CGSize(width:1280,height:800)
            let shot=renderer.daylightShot(atTime:0,with:size,antialiasingMode:.multisampling4X)
            let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try data.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        camera.eulerAngles=rotation
        camera.position=place
        camera.camera!.fieldOfView=originalFov
        gun.isHidden=equipmentHidden
        drone.isHidden=targetHidden
        let image=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
        let png=NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!
        try png.write(to:URL(fileURLWithPath:"build/street.png"))
        let hud=HUD(frame:NSRect(x:0,y:0,width:1024,height:576))
        try hud.snapshot(image,"menu")
        let controls=HUD(frame:NSRect(x:0,y:0,width:800,height:540))
        controls.aimEditor=AimEditor(draft:AimSettings())
        try controls.snapshot(image,"aim-compact")
        hud.aimEditor=AimEditor(draft:AimSettings(),field:.zone,raw:P(0.61,0.48))
        hud.aimEditor!.draft[.pad]=140
        hud.aimEditor!.draft[.scoped]=75
        hud.aimEditor!.draft[.padY]=1
        try hud.snapshot(image,"aim-stick")
        hud.aimEditor=nil
        for offset in [-4.0,4.0] {
            var r=SightGuide.hotel(offset)
            let panel=HUD(frame:hud.bounds)
            panel.running=true;panel.street=streetName(r.position)
            _=panel.sight.update(r)
            r.elapsed=0.5
            guard case .move(let p)=panel.sight.update(r) else {preconditionFailure("Hotel cue")}
            let name=offset<0 ? "west":"east"
            for step in ["approach","turn","open"] {
                if step=="turn" {r.yaw+=Double.pi}
                if step=="open" {
                    r=SightGuide.walk(r,p)!
                    let d=r.target-r.eye
                    r.yaw=atan2(-d.x,-d.z);r.pitch=atan2(d.y,hypot(d.x,d.z))
                }
                panel.state=r
                camera.position=sc(r.eye);camera.eulerAngles=sc(V(r.pitch,r.yaw,0))
                equipment.apply(r)
                let view=renderer.daylightShot(atTime:r.elapsed,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
                try panel.snapshot(view,"sight-"+name+"-"+step)
            }
        }
        let lines=Dictionary(uniqueKeysWithValues:courses.map{($0.name,[$0.start]+$0.anchors)})
        try JSONEncoder().encode(lines).write(to:URL(fileURLWithPath:"build/courses.json"))
        for id in courses.indices where id>0 {
            let r=Run.challenge(id)
            camera.camera!.fieldOfView=67
            camera.position=sc(r.eye)
            camera.eulerAngles=sc(V(r.pitch,r.yaw,0))
            equipment.apply(r)
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
            let menu=HUD(frame:NSRect(x:0,y:0,width:1024,height:576))
            menu.state=r;menu.browsing=true
            try menu.snapshot(shot,"course-\(id+1)")
            menu.running=true;menu.street=streetName(r.position)
            try menu.snapshot(shot,"start-\(id+1)")
            if r.course.pitch != nil {
                for (name,yaw,pitch) in [("left",-1.45,0.0),("right",1.45,0.0),("up",0.0,-0.75)] {
                    var off=r
                    off.yaw+=yaw;off.pitch+=pitch
                    camera.eulerAngles=sc(V(off.pitch,off.yaw,0))
                    equipment.apply(off)
                    menu.state=off
                    let view=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
                    try menu.snapshot(view,"touchline-"+name)
                }
                menu.state=r
            }
            if id==4 || r.course.pitch != nil || r.course.garden || r.course.arcade || r.course.market {
                let prefix=r.course.market ? "market-run-":r.course.arcade ? "walk-":id==4 ? "course-":r.course.garden ? "circuit-":"touchline-"
                let compact=HUD(frame:NSRect(x:0,y:0,width:800,height:540))
                compact.state=r;compact.browsing=true
                try compact.snapshot(shot,prefix+"compact")
                var run=r
                let driver=ControllerReplay()
                var frames=Set<String>()
                var checkpoint:(Run,NSImage)?
                while run.result == .playing && run.time<58 {
                    let input=driver.input(run)
                    let events=run.advance(1.0/60,input)
                    let frame:String
                    if run.result == .clear {frame="win"}
                    // Wait for the next aim press. Zoom still lingers on
                    // the preceding kill while the pilot starts walking.
                    else if r.course.market && input.aim && !input.fire && run.zoom>0.71,
                            let site=[1:"bakery",5:"return",9:"pub"][run.index], !frames.contains(site) {frame=site}
                    else if r.course.arcade && input.aim && !input.fire && run.zoom>0.68,
                            let site=[1:"hotel",3:"shops",4:"turn",6:"passage",8:"lane"][run.index], !frames.contains(site) {frame=site}
                    else if r.course.garden && run.zoom>0.79,
                            let site=[5:"pavilion",8:"lawn",12:"finish"][run.index], !frames.contains(site) {frame=site}
                    else if events.contains(.armour) {frame="armour"}
                    else if run.reload>0.48 && run.reload<0.54 {frame="recharge"}
                    else if !r.course.arcade && run.index==4 && run.zoom>0.79 {frame="turn"}
                    else {continue}
                    if frame.isEmpty || !frames.insert(frame).inserted {continue}
                    camera.position=sc(run.eye)
                    camera.eulerAngles=sc(V(run.pitch,run.yaw,0))
                    camera.camera!.fieldOfView=67-24*run.zoom
                    equipment.apply(run)
                    let view=renderer.daylightShot(atTime:run.elapsed,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
                    menu.browsing=false;menu.state=run;menu.running=run.result == .playing
                    if run.result != .playing {menu.finish(run)}
                    menu.street=streetName(run.position)
                    try menu.snapshot(view,prefix+frame)
                    if r.course.garden && frame=="win" {
                        for (name,gap) in [("ahead",-0.65),("behind",0.42)] {
                            compact.browsing=false
                            compact.state=run
                            compact.records = .sample(run,gap)
                            compact.finish(run)
                            precondition(compact.newBest == (gap<0))
                            try compact.snapshot(view,"pace-"+name)
                        }
                    }
                    if id==4 && frame=="turn" {
                        checkpoint=(run,view)
                        let split=HUD(frame:NSRect(x:0,y:0,width:1024,height:576))
                        split.state=run
                        split.street=menu.street
                        try split.snapshot(view,"pace-paused")
                        split.running=true
                        try split.snapshot(view,"pace-live")
                    }
                    if id==4 && frame=="win",let (partial,image)=checkpoint {
                        let hud=HUD(frame:NSRect(x:0,y:0,width:1024,height:576))
                        hud.street=streetName(partial.position)
                        hud.state=partial
                        hud.running=true
                        for (name,gap) in [("ahead",-1.7),("behind",1.7)] {
                            hud.records = .sample(run,gap)
                            precondition(hud.records.gap(partial)!*gap>0)
                            try hud.snapshot(image,"pace-live-"+name)
                        }
                        hud.state.time=partial.splits.last!+2.5
                        try hud.snapshot(image,"pace-expired")
                    }
                }
            }
        }
        camera.position=sc(world.survey.point(spawn,1.67))
        camera.eulerAngles=SCNVector3(0,0.53,0)
        camera.camera!.fieldOfView=67
        equipment.apply(Run())

        hud.running=true
        try hud.snapshot(image,"gameplay")
        hud.mapOpen=true; hud.state=Run(exploring:true)
        func mapShot(_ overlay:HUD,_ name:String) throws {
            var preview=overlay.state
            preview.travel(to:overlay.selection)
            camera.position=sc(preview.eye)
            camera.eulerAngles=sc(V(preview.pitch,preview.yaw,0))
            equipment.apply(preview)
            let rect=overlay.previewRect
            let window=renderer.daylightShot(atTime:0,with:rect.size,antialiasingMode:.multisampling2X)
            let backdrop=NSImage(size:overlay.bounds.size)
            backdrop.lockFocus()
            window.draw(in:rect)
            backdrop.unlockFocus()
            try overlay.snapshot(backdrop,name)
        }
        for i in viewpoints.indices {
            hud.selection=i
            let name=i==0 ? "map":(i==3 ? "map-brook":"map-stop-\(i+1)")
            try mapShot(hud,name)
        }
        let smallMap=HUD(frame:NSRect(x:0,y:0,width:800,height:540))
        smallMap.running=true;smallMap.state=hud.state;smallMap.mapOpen=true
        smallMap.selection=viewpoints.count-1
        try mapShot(smallMap,"map-compact")
        smallMap.state.toggleWaypoint(11)
        smallMap.selection=11
        smallMap.navigator.preview(smallMap.state)
        try mapShot(smallMap,"map-marked")
        smallMap.state.travel(to:0)
        smallMap.selection=7
        try mapShot(smallMap,"map-centre")
        precondition(smallMap.state.dropPin(Field.football.centre))
        smallMap.navigator.preview(smallMap.state)
        try mapShot(smallMap,"map-pin")
        smallMap.pinCursor=Field.rugby.centre
        try mapShot(smallMap,"map-cursor")
        camera.position=sc(world.survey.point(spawn,1.67))
        camera.eulerAngles=SCNVector3(0,0.53,0)
        equipment.apply(Run())
        hud.mapOpen=false
        let guideHUD=HUD(frame:hud.bounds)
        guideHUD.state=Run(exploring:true)
        guideHUD.state.toggleWaypoint(11)
        guideHUD.navigator.preview(guideHUD.state)
        guideHUD.running=true
        camera.position=sc(guideHUD.state.eye)
        camera.eulerAngles=sc(V(0,guideHUD.state.yaw,0))
        equipment.apply(guideHUD.state)
        let guideView=renderer.daylightShot(atTime:0,with:hud.bounds.size,antialiasingMode:.multisampling2X)
        try guideHUD.snapshot(guideView,"waypoint")
        guideHUD.state.toggleWaypoint(15)
        guideHUD.navigator.preview(guideHUD.state)
        let walking=guideHUD.navigator.progress!
        let stops=walking.path.stops
        for j in 1..<(stops.count-1) {
            let d=stops[j].p-stops[j-1].p
            let next=stops[j+1].p-stops[j].p
            guard length(d)>6,dot(normalize(d),normalize(next))<0.7 else {continue}
            var visit=guideHUD.state
            visit.position=stops[j].p-normalize(d)*min(length(d),11)
            visit.yaw=atan2(-d.x,-d.y)
            visit.floorOffset=world.streetRise(visit.position)-0.05
            guideHUD.state=visit
            guideHUD.navigator.showLeg(j)
            guideHUD.street=streetName(visit.position)
            camera.position=sc(visit.eye)
            camera.eulerAngles=sc(V(0,visit.yaw,0))
            let corner=renderer.daylightShot(atTime:0,with:hud.bounds.size,antialiasingMode:.multisampling2X)
            try guideHUD.snapshot(corner,"waypoint-turn")
            break
        }
        camera.position=sc(world.survey.point(spawn,1.67))
        camera.eulerAngles=SCNVector3(0,0.53,0)
        equipment.apply(Run())
        try renderSurfaces(renderer,hud)
        try renderClearance(renderer,hud)
        try renderLimits(renderer)
        try renderIncoming(renderer)
        try renderMovingLight(renderer)
        try renderBreakup(renderer)
        var sight=Run()
        sight.zoom=1
        let delta=sight.target-sight.eye
        sight.yaw=atan2(-delta.x,-delta.z); sight.pitch=asin(normalize(delta).y)
        camera.eulerAngles=sc(V(sight.pitch,sight.yaw,0));camera.camera!.fieldOfView=43
        equipment.apply(sight)
        let view=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
        try NSBitmapImageRep(data:view.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/aim.png"))
        hud.state=sight
        try hud.snapshot(view,"sights")
        // Hold the camera, target and weapon still to isolate lens transmission.
        equipment.pane.isHidden=true
        let bare=renderer.daylightShot(atTime:0,with:hud.bounds.size,antialiasingMode:.multisampling4X)
        try NSBitmapImageRep(data:bare.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/aim-bare.png"))
        equipment.pane.isHidden=false
        for rounds in [0,3,7,11] {
            var partial=sight
            partial.ammo=rounds
            equipment.apply(partial)
            let gauge=renderer.daylightShot(atTime:0,with:hud.bounds.size,antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:gauge.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/aim-\(rounds).png"))
        }
        var aimedShot=sight
        _=aimedShot.advance(Run.step,Controls(aim:true,fire:true))
        precondition(aimedShot.shots==1 && aimedShot.kick>0)
        equipment.apply(aimedShot)
        hud.state=aimedShot
        let recoil=renderer.daylightShot(atTime:0,with:hud.bounds.size,antialiasingMode:.multisampling4X)
        try hud.snapshot(recoil,"sights-recoil")
        // A common lens image isolates the indication from the moving
        // drone, spark shower and recoil during an automatic burst.
        try checkConfirmation { state, name in
            hud.state=state
            try hud.snapshot(view,"confirm-"+name)
            hud.state.bursts.removeAll()
            try hud.snapshot(view,"plain-"+name)
        }
        var pulse=Run()
        pulse.pitch = -0.21
        camera.camera!.fieldOfView=67
        camera.eulerAngles=sc(V(pulse.pitch,pulse.yaw,0))
        for frame in 0...12 {
            _=pulse.advance(Run.step,Controls(fire:frame==0))
            equipment.apply(pulse)
            if frame==2 || frame==9 {
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
                hud.state=pulse
                try hud.snapshot(shot,"pulse-\(frame)")
            }
        }
        // Turn either way immediately after one High Street shot. The
        // camera has left the impact by the first draw.
        for sign in [-1.0,1.0] {
            var drag=Run()
            drag.pitch = -0.21
            drag.mousePress()
            drag.turn(P(0.31*sign,0.07))
            for tick in 0...6 {
                _=drag.advance(Run.step,Controls())
                if tick != 0 && tick != 2 && tick != 4 && tick != 6 {continue}
                camera.position=sc(drag.eye)
                camera.eulerAngles=sc(V(drag.pitch,drag.yaw,0))
                equipment.apply(drag)
                hud.state=drag
                let shot=renderer.daylightShot(atTime:drag.elapsed,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
                try hud.snapshot(shot,"tracer-\(sign<0 ? "left":"right")-\(tick)")
                // Isolate only the beam. The contact can still glow
                // after the outgoing trace has disappeared.
                let hidden=equipment.outgoing.isHidden
                precondition(hidden == (drag.flash<=0))
                equipment.outgoing.isHidden=true
                let base=renderer.daylightShot(atTime:drag.elapsed,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
                try hud.snapshot(base,"no-beam-\(sign<0 ? "left":"right")-\(tick)")
                equipment.outgoing.isHidden=hidden
            }
        }
        camera.position=sc(pulse.eye)
        camera.eulerAngles=sc(V(pulse.pitch,pulse.yaw,0))
        // A fixed profile isolates joint movement from viewmodel recoil.
        camera.camera!.fieldOfView=35
        var action=Run()
        var readyProfile:NSBitmapImageRep?
        let phases=[0:"ready",2:"pull",19:"return",48:"index"]
        for tick in 0...48 {
            if tick>0 {_=action.advance(Run.step,Controls(fire:tick==1,reload:tick==21))}
            guard let phase=phases[tick] else {continue}
            equipment.apply(action)
            gun.simdOrientation=simd_quatf(angle:-1.52,axis:SIMD3<Float>(0,1,0))
            gun.simdPosition=SIMD3<Float>(-0.01,0.061,-0.26)
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
            let profile=NSBitmapImageRep(data:shot.tiffRepresentation!)!
            if tick==0 {readyProfile=profile}
            equipment.hands.checkTriggerProfile(profile,readyProfile!,phase)
            let png=profile.representation(using:.png,properties:[:])!
            try png.write(to:URL(fileURLWithPath:"build/trigger-\(phase).png"))
        }
        // An orthogonal side view places all three rows of cell windows
        // in frame. Only the simulated ammunition varies between shots.
        for remaining in 0...12 {
            var charge=Run()
            charge.ammo=remaining
            equipment.apply(charge)
            gun.simdOrientation=simd_quatf(angle:-Float.pi/2,axis:SIMD3<Float>(0,1,0))
            gun.simdPosition=SIMD3<Float>(-0.1016,0.077,-0.36)
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
            let image=NSBitmapImageRep(data:shot.tiffRepresentation!)!
            try image.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/cell-\(remaining).png"))
        }
        var animation=Run()
        animation.ammo=3
        camera.camera!.fieldOfView=67
        camera.eulerAngles=sc(V(animation.pitch,animation.yaw,0))
        var reloadEvents=[Cue]()
        for frame in 0...134 {
            reloadEvents+=animation.advance(Run.step,Controls(reload:frame==0))
            equipment.apply(animation)
            if [0,8,14,18,24,28,31,34,52,79,83,90,103,113,121,133].contains(frame) {
                let shot=renderer.daylightShot(atTime:Double(frame)/120,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
                hud.state=animation
                try hud.snapshot(shot,"charge-\(frame)")
                if [14,28,31,34,52,83,90,103].contains(frame) {
                    // Left flank in profile. The fixed camera makes the
                    // button travel and forearm motion independently visible.
                    gun.simdOrientation=simd_quatf(angle:Float.pi/2,axis:SIMD3<Float>(0,1,0))
                    gun.simdPosition=SIMD3<Float>(0.118,0.149,-0.34)
                    let close=renderer.daylightShot(atTime:Double(frame)/120,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
                    let png=NSBitmapImageRep(data:close.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                    try png.write(to:URL(fileURLWithPath:"build/thumb-\(frame).png"))
                }
                // Inspect the grip from below. Keep all hand transforms and
                // the cell latch in their normal weapon-local coordinates.
                let side=simd_quatf(angle:-1.48,axis:SIMD3<Float>(0,1,0))
                let underside=simd_quatf(angle:-0.74,axis:SIMD3<Float>(1,0,0))
                gun.simdOrientation=underside*side
                gun.simdPosition=SIMD3<Float>(-0.18,0.085,-0.53)
                let detail=renderer.daylightShot(atTime:Double(frame)/120,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
                if frame==14 || frame==52 {
                    equipment.hands.checkFingerVisibility(detail) {
                        renderer.daylightShot(atTime:Double(frame)/120,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X)
                    }
                }
                try NSBitmapImageRep(data:detail.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/grip-\(frame).png"))
                equipment.apply(animation)
            }
        }
        precondition(reloadEvents.filter{$0 == .reload}.count==1 && reloadEvents.filter{$0 == .ready}.count==1 && animation.ammo==12)
        for _ in 0...60 {_=animation.advance(Run.step,Controls(move:P(0,1),sprint:true))}
        camera.position=sc(animation.eye)
        equipment.apply(animation)
        hud.state=animation
        try hud.snapshot(renderer.daylightShot(atTime:1.75,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling2X),"sprint")
        equipment.apply(Run())
        gun.isHidden=true; drone.isHidden=true
        for (name,field,x,z,rise,aim,tilt) in [
            ("hockey",Field.hockey,29.0,7.0,1.68,45.7,-0.042),
            ("football",Field.football,-38.0,7.0,1.68,-51.9,-0.036),
            ("scrub-south",Field.rugby,43.0,12.0,1.67,96.0,0.015),
            ("scrub-west",Field.football,-12.0,-27.0,1.67,-12.0,0.016),
            ("rugby",Field.rugby,31.0,-7.0,1.7,50.0,0.098),
            ("cricket",Field.square,-12.1,1.4,1.62,6.0,-0.21),
            ("fields",Field.hockey,-122.0,-12.0,99.0,0.0,-0.746)] {
            let p=field.at(x,z), d=field.at(aim,0)-p
            if rise<2 {precondition(world.clear(p))}
            camera.position=sc(world.survey.point(p,rise))
            camera.eulerAngles=sc(V(tilt,atan2(-d.x,-d.y),0))
            camera.camera!.fieldOfView=53
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for (name,p,look) in [("roofs",P(-107,60),P(-24,-29)),("terraces",P(215,20),P(320,-62)),("estate",P(738,876),P(877,869)),("business-park",P(722,1010),P(674,870))] {
            let dir=normalize(look-p)
            camera.position=sc(world.survey.point(p,75))
            camera.eulerAngles=sc(V(-0.56,atan2(-dir.x,-dir.y),0));camera.camera!.fieldOfView=51
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1280,height:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for (name,x,z,target,pitch) in [("bertie-unit",14.6,10.6,14.6,0.158),
                                        ("bertie-pair",85.0,10.6,85.0,0.158),
                                        ("bertie-lights",120.3,10.6,120.3,0.158),
                                        ("bertie-glazed",56.99,10.6,56.99,0.158),
                                        ("bertie-parking",103.1,13.4,103.1,0.115),
                                        ("bertie-west",106.3,12.7,79.8,0.106),
                                        ("bertie-east",74.2,9.3,96.4,0.106)] {
            let p=Bertie.at(x,z), d=Bertie.at(target,0)-p
            precondition(world.clear(p))
            camera.position=sc(world.survey.point(p,1.67))
            camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
            camera.camera!.fieldOfView=51
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1280,height:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for (name,x,z,target,depth,pitch) in [("bertie-court",-3.0,12.6,14.2,0.0,0.068),
                                               ("bertie-gable",33.1,10.2,24.3,0.0,0.162),
                                               ("bertie-cabin",-21.5,14.1,-10.0,9.0,0.015)] {
            let p=BertieCourt.at(x,z), d=BertieCourt.at(target,depth)-p
            precondition(world.clear(p))
            camera.position=sc(world.survey.point(p,1.67))
            camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
            camera.camera!.fieldOfView=53
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1280,height:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        // Matched views on the same opening, for parallax checks.
        let houseID=766732854
        let row=world.homes[houseID]!
        // Residential panes follow the shop slots. Geometry added elsewhere
        // in town may change the ordering of the reflection cameras.
        let houseKey=128+world.residential.probes.firstIndex{$0.name==String(houseID)}!
        for (id,name,shift,z) in [(9000000464,"lea-entry",1.24,2.77),(9000000464,"lea-door",0.0,1.6),
                                  (766732854,"chinnor-door",-0.54,2.38),(766732758,"chinnor-step",0.68,2.41)] {
            let home=world.homes[id]!, x=home.splits[0]*0.763
            let p=home.point(x+shift,z), dir=normalize(home.point(x,id==9000000464 ? -0.63:0)-p)
            precondition(world.clear(p))
            camera.position=sc(world.survey.point(p,1.59))
            camera.eulerAngles=sc(V(-0.141,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=64
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:768),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        let centre=row.splits[0]*0.276
        // A target behind the player can only reach the camera via glass.
        // Shift its centre along the frontage and compare with an empty pane.
        for (name,mid,n) in [("home",row.point(centre,0.058),row.n),
                             ("shop",HighStreet.point(-7.395,0.174),HighStreet.n)] {
            let axis=P(n.y,-n.x), y=world.survey.height(mid)+1.55
            let eye=v(mid+n*2.7,y)
            camera.position=sc(eye)
            camera.eulerAngles=sc(V(0,atan2(n.x,n.y),0))
            camera.camera!.fieldOfView=36
            for (tag,shift) in [("left",-0.65),("right",0.65),("blocked",0.65),("clear",0)] {
                // Add a temporary collision cylinder behind the eye, on
                // the segment from the mirror to the right-hand pose.
                let saved=world.cover
                defer {world.cover=saved}
                if tag=="blocked" {world.addCover(mid+n*4.3+axis*0.55,0.5,4)}
                let mirror=world.sunlight.mirror
                let before=mirror.passes, savedClears=mirror.reused
                drone.isHidden=tag=="clear"
                drone.position=sc(v(mid+n*5.7+axis*shift,y+0.18))
                drone.eulerAngles=sc(V(0,atan2(-n.x,-n.y),0.11))
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:768),antialiasingMode:.multisampling4X)
                let visible=tag=="left" || tag=="right"
                precondition(mirror.keys==(visible ? [name=="home" ? houseKey:2]:[]))
                let reuse=tag=="clear" && !CommandLine.arguments.contains("--always-clear-mirror")
                precondition(mirror.passes==before+(reuse ? 0:1) && mirror.reused==savedClears+(reuse ? 1:0))
                print("Mirror",name,tag,mirror.keys)
                let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                try data.write(to:URL(fileURLWithPath:"build/mirror-\(name)-\(tag).png"))
            }
        }
        equipment.apply(Run())
        drone.isHidden=true
        gun.isHidden=true
        for (name,shift) in [("sash-left",-0.65),("sash-centre",0.0),("sash-right",0.65)] {
            let p=row.point(centre+shift,2.4)
            precondition(world.clear(p))
            camera.position=sc(world.survey.point(p,1.58))
            camera.eulerAngles=sc(V(0,atan2(row.n.x,row.n.y),0))
            camera.camera!.fieldOfView=51
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:768),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for (id,name,x,z,target) in [
            (766732854,"chinnor",1.3,10.6,11.3),(766732758,"chinnor-detail",6.4,6.6,8.5),
            (804674813,"queens",19.0,7.3,15.4),(9000000464,"lea-park",3.3,12.5,14.4),
            (9000000159,"webster",15.5,17.4,22.0),(9000001302,"coombe",11.0,17.1,17.0),
            (9000001241,"maple-gardens",8.0,17.4,12.0),(9000000572,"croft-gardens",3.0,11.5,8.0),
            (9000001350,"windmill",5.5,10.2,8.8),(9000001241,"maple",2.0,11.9,5.3)] {
            let home=world.homes[id]!,p=home.point(x,z), dir=normalize(home.point(target,0)-p)
            precondition(world.clear(p),"Obstructed housing view \(name)")
            camera.position=sc(world.survey.point(p,1.77))
            camera.eulerAngles=sc(V(0.127,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=53
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        // A 32 px sideways step at the target wall. These surfaces are
        // vertical and oblique to both grid axes, with three finishes.
        let laneAxis=normalize(SixBells.left-P(-295.92,-206.27))
        for (label,face,axis) in [
            ("pub",SixBells.left-laneAxis*1.6,laneAxis),
            ("terrace",BellsRow.start+BellsRow.u*15.05,BellsRow.u),
            ("loading",Bertie.at(78.48,0.023),Bertie.u),
            ("old",Hall.point(-4.85,-1.4375),Hall.along),
            ("house",row.point(row.splits[0]/2,0.009),row.u),
            ("render",BellLane.point(5.96,0),BellLane.axis)] {
            let n=P(-axis.y,axis.x)
            for i in 0...1 {
                let step=2.2*tan(49*Double.pi/360)*32/800
                let p=face+n*1.1+axis*(Double(i)*step)
                let y=world.survey.height(face)+(label=="old" ? 0.54:1.59)
                camera.position=sc(v(p,y))
                camera.eulerAngles=sc(V(0,atan2(n.x,n.y),0))
                camera.camera!.fieldOfView=49
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
                try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/wall-\(label)-\(i).png"))
            }
        }
        // A grazing view across the island. Compare the same physical
        // joints at native and triple resolution on both sides of a step.
        let across=normalize(P(5,-2))
        for phase in 0...1 {
            let p=P(-23,-5)+across*(Double(phase)*0.041)
            camera.position=sc(world.survey.point(p,1.67))
            camera.eulerAngles=sc(V(-0.39,atan2(-across.x,-across.y),0))
            camera.camera!.fieldOfView=64
            for scale in [1,3] {
                let size=CGSize(width:900*scale,height:600*scale)
                let shot=renderer.daylightShot(atTime:0,with:size,antialiasingMode:.multisampling2X)
                let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                try png.write(to:URL(fileURLWithPath:"build/flags-\(phase)-\(scale).png"))
            }
        }
        // The 1.6 m overhead view spans 800 pixels vertically. Translate
        // exactly 32 pixels at the nominal surface for registration checks.
        for (label,origin) in [("road",spawn),("yard",Bertie.at(103.775,4.6)),("lot",P(100,-171)),("path",P(102,-169)),("stone",P(-18,-5)),("setts",Bazaar.at(9.4,6.7))] {
            for i in 0...1 {
                let step=3.2*tan(57*Double.pi/360)*32/800
                camera.position=sc(world.survey.point(origin+P(Double(i)*step,0),world.streetRise(origin)+1.6))
                camera.eulerAngles=sc(V(-Double.pi/2,0,0))
                camera.camera!.fieldOfView=57
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
                try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/registration-\(label)-\(i).png"))
            }
        }
        let blades=world.scene.rootNode.childNode(withName:"Ground blades",recursively:false)!
        let lea=world.homes[9000000464]!
        let seam=P(178,338.041)
        for (label,p,time,off) in [
            ("meadow",seam-P(0.00005,0),0.0,false),
            ("meadow-bare",seam-P(0.00005,0),0.0,true),
            ("meadow-wind",seam-P(0.00005,0),1.25,false),
            ("meadow-step",seam+P(0.00005,0),0.0,false),
            ("verge",P(401,430),0.0,false),("verge-bare",P(401,430),0.0,true),
            ("street-blades",spawn,0.0,false),("street-bare",spawn,0.0,true)] {
            blades.isHidden=off
            camera.position=sc(world.survey.point(p,1.67))
            let meadow=label.hasPrefix("meadow"), street=label.hasPrefix("street")
            camera.eulerAngles=sc(V(street ? -1.32:(meadow ? -0.42:-0.61),meadow ? -2.263:(street ? 0.53:-0.7854),0))
            camera.camera!.fieldOfView=57
            let image=renderer.daylightShot(atTime:time,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+label+".png"))
        }
        blades.isHidden=false
        do {
            // Centre the frame on the same row as the Fields letting photo.
            let p=Cooperative.point(15.27,23.5)
            camera.position=sc(v(p,world.survey.height(Cooperative.point(15.27,0))+4.67))
            camera.eulerAngles=sc(V(0,atan2(Cooperative.n.x,Cooperative.n.y),0))
            camera.camera!.fieldOfView=53.64
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:840,height:528),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/parade-photo.png"))
        }
        do {
            // Compare the two real merchandise meshes from the same angle.
            let nodes=world.scene.rootNode.childNodes.filter{$0.name=="shelf stock"}
            let full=nodes.map{$0.geometry!}
            let flat=full.map{$0.levelsOfDetail!.first!.geometry!}
            precondition(!nodes.isEmpty)
            let shop=Petcare.origin-Petcare.u*0.945
            let target=P(7.5,-18.53)
            for (prefix,eye,dir,pitch,fov) in [
                ("stock",target+normalize(P(-6,7.59))*6.2,normalize(P(6,-7.59)),-0.027,31.0),
                ("pet-display",shop+Petcare.n*4.12,-Petcare.n,-0.05,35.0),
                ("pet-side",shop+Petcare.n*3.13-Petcare.u*2.35,normalize(Petcare.u*2.35-Petcare.n*3.13),-0.048,39.0)
            ] {
                camera.position=sc(world.survey.point(eye,1.58))
                camera.eulerAngles=sc(V(pitch,atan2(-dir.x,-dir.y),0))
                camera.camera!.fieldOfView=fov
                for name in ["full","flat","empty"] {
                    for (i,node) in nodes.enumerated() {
                        node.geometry=name=="flat" ? flat[i]:full[i]
                        node.isHidden=name=="empty"
                    }
                    let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:512),antialiasingMode:.multisampling4X)
                    try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+prefix+"-"+name+".png"))
                }
            }
            for node in nodes {node.isHidden=false}
        }
        let hatch=world.vehicles.cars[0]
        func beside(_ x:Double,_ z:Double)->P {hatch.p+hatch.u*x+hatch.n*z}
        for (name,p,look,rise,pitch) in [
            ("high-stop",Cooperative.point(3.13,6.12),Cooperative.point(8.64,2.88),1.69,0.028),
            ("buttermarket-turn",MarketSeats.sign+MarketSeats.face*5.73+Bazaar.n*2.7,MarketSeats.sign,1.67,0.04),
            ("hall-seat",MarketSeats.hallSeat-Hall.along*2.7-Hall.across*0.82,MarketSeats.hallSeat,1.28,-0.25),
            ("iron-seats",Bazaar.at(2.78,10.36),Bazaar.at(0.9,5.63),1.57,-0.047),
            ("baskets",Bazaar.at(-0.46,7.63),MarketSeats.stand,1.58,0.33),
            ("seat-detail",Bazaar.at(0.95,8.48),MarketSeats.first,1.24,-0.426),
            ("sett-lane",Bazaar.at(-9.8,8.0),Bazaar.at(-2.0,2.1),1.67,-0.12),
            ("sett-kerb",Bazaar.at(6.7,6.68),Bazaar.at(4.85,4.53),1.67,-0.64),
            ("bazaar-row",Bazaar.at(7.5,12.4),Bazaar.at(7.5,0),1.67,0.231),
            ("bazaar",Bazaar.at(5.42,9.12),Bazaar.at(5.42,0),1.67,0.262),
            ("tim-russ",Bazaar.at(12.94,9.92),Bazaar.at(12.94,0),1.67,0.285),
            ("jewellery",Bazaar.at(2.84,3.54),Bazaar.at(4.57,0),1.67,0.031),
            ("east-row",EastRow.at(12.51,11.86),EastRow.at(12.51,0),1.67,0.236),
            ("east-hardware",EastRow.at(14.25,10.05),EastRow.at(14.25,0),1.67,0.298),
            ("east-chemist",EastRow.at(4.84,10),EastRow.at(4.84,0),1.67,0.289),
            ("east-corner",EastRow.at(26.65,8.0),EastRow.at(19.2,0),1.67,0.269),
            ("greyhound",Greyhound.entry-Greyhound.u*4.76+Greyhound.n*11.52,Greyhound.entry-Greyhound.u*4.76,1.67,0.248),
            ("glorias",Greyhound.cafe(0,5.69),Greyhound.cafe(0,0),1.68,0.128),
            ("cafe-return",Greyhound.cafe(0.13,2.38),Greyhound.cafe(2.12,0.4),1.63,-0.051),
            ("cammack",GreyhoundLane.shop(3.4,6),GreyhoundLane.shop(3.4,0),1.68,0.1),
            ("greyhound-court",P(11.13,-40.64),P(4.32,-42.57),1.67,0.171),
            ("walk-in",Greyhound.at(-4.3),Greyhound.at(4),1.67,0.125),
            ("walk-out",Greyhound.at(9.8),Greyhound.at(0),1.67,0.018),
            ("walk-north",Greyhound.at(3.2),Greyhound.at(14),1.67,0.018),
            ("parade",Cooperative.point(15.91,23.5),Cooperative.point(15.91,0),1.67,0.158),
            ("dormers",Cooperative.point(5.23,12.41),Cooperative.point(5.23,0),1.67,0.302),
            ("alley",Cooperative.point(32.914,9.3),Cooperative.point(32.914,-1),1.67,0.197),
            ("co-op",Cooperative.point(-0.74,4.76),Cooperative.point(11.2,0),1.67,0.241),
            ("lightfoots",HighStreet.point(HighStreet.lawWidth/2,5.87),HighStreet.point(HighStreet.lawWidth/2,0),1.67,0.0),
            ("office-door",HighStreet.point(6.32,2.25),HighStreet.point(6.42,0),1.51,-0.048),
            ("office-stone",HighStreet.point(3.63,2.31),HighStreet.point(4.62,0),1.21,-0.195),
            ("oriels",HighStreet.point(3.9,12.4),HighStreet.point(3.9,0),1.67,0.218),
            ("chemist",HighStreet.point(25.57,15.1),HighStreet.point(25.57,0),1.67,0.244),
            ("daily",HighStreet.point(13.45,11.6),HighStreet.point(13.45,0),1.67,0.161),
            ("market-row",HighStreet.point(-6.3,20),HighStreet.point(-6.3,0),1.67,0.164),
            ("ironwork",HighStreet.point(-5.4,2.1),HighStreet.point(-0.2,0),1.56,0.487),
            ("unit-4",Office.blocks[1].front(7.1,12.6),Office.blocks[1].front(7.1,0),1.66,0.161),
            ("unit-3",Office.blocks[1].front(-21,9.2),Office.blocks[1].front(-5.3,0),1.66,0.104),
            ("unit-6",Office.blocks[0].front(-4.3,8.6),Office.blocks[0].front(-2.2,0),1.66,0.164),
            ("unit-1",Office.blocks[2].front(-17,11),Office.blocks[2].front(-5,0),1.66,0.127),
            ("hatch-front",beside(4.5,-3.15),beside(0.35,0),1.22,-0.10),
            ("hatch-tail",beside(-4.4,-3.22),beside(-0.2,0),1.32,-0.11),
            ("driver-window",beside(0.39,1.20),beside(0.12,0),1.137,-0.056),
            ("passenger-window",beside(0.43,-1.94),beside(0.15,0),1.205,-0.072),
            ("windscreen",beside(2.53,0),beside(0,0),1.57,-0.209),
            ("hatch-side",beside(0,-4.25),beside(0,0),1.22,-0.11),
            ("projector",beside(3.21,-0.85),beside(2.09,-0.37),0.836,-0.157),
            ("plate-front",beside(2.94,0),beside(2.14,0),0.445,-0.024),
            ("plate-rear",beside(-2.94,0),beside(-2.14,0),0.445,-0.024),
            ("hatch-nose",beside(4.1,0),beside(2.09,0),0.838,-0.077),
            ("alloy",beside(1.59,-1.89),beside(1.31,-0.85),0.49,-0.14),
            ("old-union",P(-489.19,-358.89),P(-482.5,-362.5),1.67,0.27),
            ("wood-flare",P(-372.24,279.7),P(-372.24,276.87),1.52,-0.245),
            ("wood-fork",P(-372.24,280.8),P(-372.24,276.87),1.67,0.49),
            ("wood-bole",P(-379.13,-445.51),P(-379.13,-449.51),1.67,0.01),
            ("wood-path",P(-394.75,363.39),P(-395.5,368.5),1.67,0.19),
            ("wood-bank",P(-372.69,283.71),P(-368.5,281.5),1.67,0.15),
            ("wood-south",P(-494.4,425.13),P(-497.5,420.5),1.67,0.14),
            ("wood-north",P(-384.4,-445.46),P(-385.5,-458.5),1.67,0.26),
            ("hall-entry",Hall.point(-1.19,-15.08),Hall.point(0,-11.35),1.63,0.18),
            ("hall-capital",Hall.point(-2.2,-13.75),Hall.point(-1.4,-11.35),1.65,0.725),
            ("hall-rear",Hall.point(-15.7,16.9),Hall.point(0,3.54),1.65,0.196),
            ("aggregate",HallStop.bay(-3.1,2.4),HallStop.bay(0,2.15),1.67,-0.83),
            ("flags",P(-18,-5),P(-21,-6),1.67,-0.94),
            ("lawn",lea.point(10.2,6.65),lea.point(13,1.4),1.67,-0.58),
            ("hall-bay",HallStop.bay(-8.2,3.2),HallStop.bay(0,2.15),1.67,-0.162),
            ("hall-stop",HallStop.point(3.82,6.75),HallStop.centre,1.67,-0.065),
            ("hall-board",HallStop.point(0,-1.23),HallStop.centre,1.61,-0.024),
            ("hall-inside",HallStop.point(-2.95,-1.41),HallStop.point(0.56,0),1.56,-0.111),
            ("hall-post",HallStop.point(5.85,2.48),HallStop.point(3.62,0.15),1.62,0.067),
            ("bays-west",P(-75.63,-68.58),P(-86.35,-86.34),1.68,-0.063),
            ("bays-east",P(-98.1,-86.44),P(-84.6,-85.7),1.67,-0.085),
            ("bays-charge",P(-89.65,76.4),P(-79.87,65.12),1.67,-0.079),
            ("bays-post",P(-81.81,65.69),P(-79.64,65.96),1.37,-0.215),
            ("bays-plan",P(-79.5,65.99),P(-79.50,65.98),22.0,-Double.pi/2),
            ("cycle-row",Hall.point(11.13,13.43),Hall.point(5.96,5.08),1.65,-0.064),
            ("cycle-side",Hall.point(8.42,5.47),Hall.point(5.95,4.0),1.46,-0.245),
            ("cycle-front",Hall.point(13.45,4),Hall.point(5.85,4),1.67,-0.093),
            ("cycle-corner",Hall.point(16.7,19.5),Hall.point(3.9,6.51),1.65,0.19),
            ("hall-annex",Hall.point(-1,23),Hall.point(0,9),1.63,0.271),
            ("watkins",Watkins.point(-2.2,3.8),Watkins.point(4.4,0),1.53,-0.112),
            ("watkins-deck",Watkins.point(0.28,0),Watkins.point(9.4,0),1.67,-0.23),
            ("rail-arch",Rail.point(6.6,-19.8),Rail.point(6.73,-5),1.53,0.012),
            ("rail-steps",Rail.point(4.78,-14.5),Rail.point(1.0,-2.5),1.65,0.114),
            ("rail-deck",Rail.point(13.71,-0.83),Rail.point(0,-0.61),1.67,-0.095),
            ("rail-brook",Rail.point(8.27,-11.65),Rail.point(9.07,-4),1.86,-0.082),
            ("rail-overview",Rail.point(4,-21),Rail.point(6,-6),22.0,-0.88),
            ("crescent-junction",P(169.1,314.5),P(186,349),1.67,-0.084),
            ("crescent-room",P(158.9,298.0),P(143,285),1.67,0.016),
            ("crescent-lawn",P(179,326),P(158.5,294.5),1.67,-0.064),
            ("crescent-overview",P(183,312),P(183,313),114,-1.558),
            ("gallery-photo",P(199.940987,335.647508),P(194.320677,375.250691),8.319743,-0.04242167),
            ("gallery-walk",P(184,356),P(190,366),1.67,0.24),
            ("terrace-plan",P(186,365),P(186,364),32,-Double.pi/2),
            ("crescent",P(178,330),P(187,373),1.67,0.075),
            ("coach-street",P(164.8,401.43),P(194,392),1.67,0.123),
            ("coach-entry",P(182.25,397.72),P(181.78,389.08),1.67,0.122),
            ("coach-aerial",P(201,424),P(177,339),24.5,-0.43),
            ("coach-roofs",P(190,378),P(190,377),44,-Double.pi/2),
            ("mays-field",P(150,404),P(199,392),1.67,0.045),
            ("mays-west",P(109.27,354.9),P(120,331),1.67,0.1),
            ("play-photo",PlayArea.at(21.025,3.8),PlayArea.at(21.025,3.8)+PlayArea.u*0.36799-PlayArea.n*0.92982,1.284,-0.011925),
            ("play-chute",PlayArea.at(28.20,7.99),PlayArea.at(29.16,12.1),1.59,-0.141),
            ("play-panel",PlayArea.at(27.71,10.69),PlayArea.at(28,13.8),1.44,-0.023),
            ("play-wide",PlayArea.at(25.65,-10.7),PlayArea.at(25.65,13.8),31.1,-0.914),
            ("play-castle",PlayArea.at(20.37,4.91),PlayArea.at(24.39,13.8),1.4,0.075),
            ("play-hop",PlayArea.at(27.32,2.1),PlayArea.at(27.32,4.4),1.62,-0.609),
            ("play-climb",PlayArea.at(10.43,8.35),PlayArea.at(8.67,16.9),1.67,0.07),
            ("play-gate",PlayArea.at(27.32,-2.16),PlayArea.at(27.32,13.8),1.67,0.027),
            ("lea-photo",LeaTerrace.at(17.2702,13.7618),LeaTerrace.at(7.816,10.5032),1.42078,0.108),
            ("lea-porch",LeaTerrace.at(14.55,11.38),LeaTerrace.at(8,9.43),1.49,0.158),
            ("lea-turn",LeaTerrace.at(21,17.1),LeaTerrace.at(7,11.2),1.66,0.103),
            ("lea-pair",LeaTerrace.at(19,26.8),LeaTerrace.at(10,25),1.64,0.135),
            ("lea-drives",LeaTerrace.at(18.64,44.7),LeaTerrace.at(8,41.86),1.67,0.124),
            ("lea-row",LeaTerrace.at(36,-1),LeaTerrace.at(6,23),26,-0.56),
            ("lane-photo",SwanLane.at(6.65,10.25),SwanLane.at(11.17,19.17),1.2,0.202),
            ("lane-garden",SwanLane.at(8.528,15.704),SwanLane.at(12.528,16.163),1.434,-0.0083),
            ("lane-wall",SwanLane.at(8.33,17.42),SwanLane.at(12.7,16.75),1.64,-0.063),
            ("lane-east",SwanLane.at(8.24,8),P(205.12,59.64),1.67,0.123),
            ("lane-west",SwanLane.at(9.1,3.8),SwanLane.at(-1,7.1),1.67,0.158),
            ("lane-north",SwanLane.at(5.3,6.1),SwanLane.at(5.5,20),1.67,0.115),
            ("lane-doors",SwanLane.at(5.6,14),SwanLane.at(0,8.5),1.67,0.11),
            ("lane-roofs",SwanLane.at(20,-12),SwanLane.at(1,13),29,-0.68),
            ("sharman-photo",Sharman.at(-2.63916,-5.84519),Sharman.at(3.26649,2.22471),1.74958,0.156938),
            ("sharman-pair",Sharman.at(-1.48,-6.51),Sharman.at(3.9,1.8),1.57,0.214),
            ("sharman-bungalows",Sharman.at(-8,-11.7),Sharman.at(-10.52,1.72),1.58,0.104),
            ("sharman-garden",Sharman.at(35,-7.2),Sharman.at(45,5),1.64,0.146),
            ("sharman-court",Sharman.at(27.5,-4.1),Sharman.at(43.7,1.31),3.81,-0.05),
            ("sharman-road",Sharman.at(15.7,-40.11),Sharman.at(31,-25),1.63,0.15),
            ("sharman-row",Sharman.at(3,-1),Sharman.at(36,-12),42,-0.79),
            ("poplars-outbuilding",Sharman.poplars(10,-6),Sharman.poplars(3,3),1.61,0.078),
            ("mercian-photo",Mercian.at(0.3255,-18.5),Mercian.at(1.7544,-8.6026),2.4,0.071025),
            ("mercian-west",Mercian.west(-3,-11),Mercian.west(3.2,1.3),1.65,0.134),
            ("mercian-south",Mercian.south(9,-12),Mercian.south(7,1),1.65,0.15),
            ("mercian-aerial",Mercian.at(37,-24),Mercian.at(10,4),33,-0.723),
            ("hazelton-photo",Burgage.at(26.346,15.229),Burgage.at(22.58,23.91),1.674,0.0935),
            ("hazelton-wall",Burgage.at(10.21,13.07),Burgage.at(10.40,22.60),1.69,0.151),
            ("burgage-place",Burgage.at(13.45,17.13),Burgage.at(7.36,9.45),1.69,0.217),
            ("burgage-aerial",Burgage.at(37,-9),Burgage.at(11.42,16.3),32,-0.664),
            ("moats-end",Moats.end(24.418,4.367),Moats.end(12.55,1.648),0.675,0.14288),
            ("moats-drive",Moats.end(29,3.84),Moats.end(12.55,6.6),1.69,0.14),
            ("moats-photo",Moats.at(-0.215,-12.033),Moats.at(4.44,-0.035),0.492,0.10096),
            ("moats-lane",Moats.at(16.9,-6.84),Moats.at(10.21,0.28),1.69,0.182),
            ("moats-aerial",Moats.at(-86.495,-127),Moats.at(-3.132,10.05),56.751,-0.456614),
            ("moats-garden",Moats.at(21.3,18.3),Moats.at(6.5,4.2),15.7,-0.56),
            ("michaelis-photo",Michaelis.at(-3.819,22.692),Michaelis.at(6.26,7.68),0.526,0.23022),
            ("michaelis-east",Michaelis.at(28,16),Michaelis.at(15,6.62),1.69,0.168),
            ("michaelis-aerial",Michaelis.at(23,29),Michaelis.at(11,3.6),24,-0.62),
            ("grain-photo",GrainStore.at(-10.5,27.567),GrainStore.at(0,19.742),4.187,0.03111),
            ("grain-yard",GrainStore.at(16.89,12.61),GrainStore.at(9.27,13.99),1.812,0.209),
            ("grain-north",GrainStore.at(-4.12,-2.91),GrainStore.at(0.13,10.17),1.69,0.138),
            ("grain-aerial",GrainStore.at(32,34),GrainStore.at(3.9,12.8),26,-0.595),
            ("wellington-photo",Wellington.at(8.396,16.688),Wellington.at(5.704,6.688),1.939,0.168735),
            ("wellington-doors",Wellington.at(3.069,13.461),Wellington.at(6.968,3.461),1.731,-0.03084),
            ("wellington-east",Wellington.at(38.6,14.55),Wellington.at(20,6.32),1.69,0.137),
            ("wellington-west",Wellington.at(-2.2,9.52),Wellington.at(15.1,6.83),1.69,0.098),
            ("wellington-aerial",Wellington.at(29.5,35),Wellington.at(18.7,3.8),32,-0.67),
            ("corbetts-photo",Corbetts.south.at(9.808,-15.098),Corbetts.south.at(12.544,0),1.35,0.2092),
            ("corbetts-north",Corbetts.north.at(6.11,-19.14),Corbetts.north.at(6.73,-8.51),1.68,0.224),
            ("corbetts-garden",Corbetts.south.at(7.68,16.98),Corbetts.south.at(7.68,9.99),1.68,0.258),
            ("corbetts-aerial",Corbetts.south.at(-12,-25),Corbetts.south.at(13,5),34,-0.678),
            ("westgate-photo",Westgate.at(11.458,-15.31),Westgate.at(11.777,-0.95),1.88,0.0638),
            ("westgate-yard",Westgate.at(12.54,24.78),Westgate.at(12.3,11.86),1.68,0.195),
            ("westgate-garages",Westgate.at(17.92,28.25),Westgate.at(10.4,32.58),1.68,0.043),
            ("westgate-aerial",Westgate.at(-15,-19),Westgate.at(12,13),38,-0.697),
            ("court-street",ParkCourt.at(13.45,26.8),ParkCourt.at(24.4,12.6),1.68,0.112),
            ("parkcourt-west",ParkCourt.at(-4.81,26.45),ParkCourt.at(-17.8,12),1.68,0.131),
            ("park-garden",ParkCourt.at(26.36,-5.7),ParkCourt.at(26.36,-20.71),1.69,0.146),
            ("court-aerial",ParkCourt.at(14,44),ParkCourt.at(10,6),40,-0.735),
            ("keys-photo",CrossKeys.at(-1.05,-11.87),CrossKeys.at(-0.38,0),1.66,0.154),
            ("keys-east",GasAlley.at(10.24,17.58),CrossKeys.at(0,1.3),1.68,0.119),
            ("keys-park",CrossKeys.at(10.54,16.75),CrossKeys.at(2.31,5),1.68,0.162),
            ("keys-junction",CrossKeys.at(2.915,-19.35),CrossKeys.at(-0.59,0),1.68,0.072),
            ("keys-roofs",CrossKeys.at(-12,-19.3),CrossKeys.at(-3.1,14.2),35,-0.727),
            ("gas-photo",GasAlley.lane(9.12,0.154),GasAlley.lane(19.12,2.074),1.49,-0.109),
            ("gas-sign",GasAlley.lane(10.21,-0.39),GasAlley.lane(10.8,1.05),1.43,-0.226),
            ("gas-alley",GasAlley.lane(6.11,0),GasAlley.lane(17.5,0.7),1.68,0.05),
            ("gas-garage",GasAlley.lane(10,-0.18),GasAlley.at(59.3,1.72),1.69,0.18),
            ("east-cottages",GasAlley.at(1.05,19.65),GasAlley.at(15.8,11.4),1.68,0.141),
            ("east-terrace",GasAlley.at(54.18,19.65),GasAlley.at(37.63,11.91),1.68,0.146),
            ("east-aerial",GasAlley.at(49,-30),GasAlley.at(34,5),37,-0.661),
            ("seymour-photo",Seymour.at(6.74,-10.13),Seymour.at(10.38,1),1.73,0.169),
            ("seymour-gate",Seymour.at(29.5,-10.07),Seymour.at(23,1),1.69,0.24),
            ("seymour-engine",Seymour.at(16.6,-11.4),Seymour.at(16.6,0),1.72,0.223),
            ("seymour-court",Seymour.at(36.8,14.2),Seymour.at(20,21.9),3.97,0.01),
            ("seymour-walk",Seymour.at(34.56,17.87),Seymour.at(22,25),1.68,0.11),
            ("seymour-aerial",Seymour.at(43,-16),Seymour.at(17,17),37,-0.69),
            ("lodge-photo",Lodges.at(130.62,30.96),Lodges.centres[1],1.62,0.125),
            ("lodge-left",Lodges.at(131.25,29.28),Lodges.centres[0],1.62,0.125),
            ("lodge-pair",Lodges.at(145.7,30),Lodges.at(132,30),1.68,0.102),
            ("union-east",Lodges.at(64.4,64.6),Lodges.at(79,70),1.68,0.19),
            ("priest-court",Lodges.at(142.2,76.4),Lodges.at(128,76.4),1.68,0.15),
            ("priest-roofs",Lodges.at(150,47),Lodges.at(101,74),49,-0.68),
            ("windmill-front",Windmill.at(24.1,-5.7),Windmill.at(35.3,-1.2),1.68,0.158),
            ("windmill-garden",Windmill.at(42.175,29.089),Windmill.at(47.614,18.393),1.98,0.113),
            ("windmill-road",Windmill.at(67.28,-7.3),Windmill.at(62.1,7.93),1.68,0.135),
            ("windmill-aerial",Windmill.at(11,-28),Windmill.at(48,5),42,-0.674),
            ("summer-photo",Summersbee.at(51.12,12.44),Summersbee.at(42.549,20.839),1.54,0.10685),
            ("summer-front",Summersbee.at(2,-6.8),Summersbee.at(13,1),1.68,0.16),
            ("summer-east",Summersbee.at(31.3,6.1),Summersbee.at(25.28,10),1.68,0.18),
            ("summer-garden",Summersbee.at(18,11),Summersbee.at(5,28),1.68,0.12),
            ("summer-roofs",Summersbee.at(54,-19),Summersbee.at(16,21),41,-0.61),
            ("oxford-photo",Oxford.at(0.657,-93.804),Oxford.at(3.335,0),49.703,-0.42853),
            ("oxford-street",Oxford.at(3,-15.8),Oxford.at(10,4),1.68,0.244),
            ("oxford-court",Oxford.at(-21.7,2.9),Oxford.at(-11.1,10.3),5.23,-0.035),
            ("oxford-door",Oxford.at(-8.85,0.4),Oxford.at(-8.85,9.3),1.67,0.302),
            ("oxford-roofs",Oxford.at(-30,-25),Oxford.at(7,14),34,-0.55),
            ("oxford-nadir",Oxford.at(8,17),Oxford.at(8,18),60,-Double.pi/2),
            ("union-photo",College.at(121,30.15),College.at(65,30.15),1.62,0.044),
            ("union-court",College.at(101,14),College.at(68,29),1.68,0.09),
            ("union-door",College.at(100,30.15),College.at(90,30.15),1.68,0.092),
            ("union-west",College.at(38,28),College.at(62,30),1.68,0.127),
            ("union-roofs",College.at(120,-20),College.at(48,30),67,-0.64),
            ("union-nadir",College.at(48,30),College.at(47,30),109,-Double.pi/2),
            ("park-hog",ParkStreet.at(67.2,-13),ParkStreet.at(67.2,0),1.68,0.315),
            ("park-sashes",ParkStreet.at(62.5,-5.7),ParkStreet.at(67.2,0),1.68,0.29),
            ("park-corner",ParkStreet.at(3,-9.6),ParkStreet.at(22,-1),1.67,0.138),
            ("park-terrace",ParkStreet.at(105,-5.4),ParkStreet.at(75,-1),1.67,0.118),
            ("park-return",ParkStreet.at(150,-5.3),ParkStreet.at(122,0),1.67,0.157),
            ("park-ridges",ParkStreet.at(71,-65),ParkStreet.at(71,4),79,-0.83),
            ("park-nadir",ParkStreet.at(71,4),ParkStreet.at(71,3),118,-Double.pi/2),
            ("elms-gate",Elms.gate(0.22,8.35),Elms.centre,1.72,-0.004),
            ("elms-path",P(406.31,419.24),P(367.75,488.5),1.68,-0.09),
            ("elms-courts",Elms.pitch(14.9,39),Elms.pitch(14.9,13.9),32.0,-0.903),
            ("elms-hoop",Elms.pitch(9.2,4.4),Elms.pitch(1,6.94),1.68,0.086),
            ("north-circle",P(22,-238),P(5,-252),34.0,-0.97),
            ("double-mini",P(-143,-156),P(-159,-143),31.0,-0.94),
            ("mini-face",P(94.12,115.52),P(91.9174,113.5619),1.68,0.288),
            ("mini-back",P(89.63,112.32),P(91.9174,113.5619),1.68,0.266),
            ("mini-corn",P(78.13,94.75),P(87.21,102.2),1.67,0.011),
            ("mini-east",P(755.6,247.83),P(737,254.98),1.67,0.01),
            ("mini-museum",P(-181.07,-158.17),P(-166.96,-147.25),1.67,0.015),
            ("mini-park",P(326.51,300.28),P(323.15,283.54),1.67,0.016),
            ("mini-service",P(-1006.55,135.79),P(-1008.33,119.34),1.67,0.012),
            ("cornmarket-mini",P(103,117),P(89,105),23.0,-0.87),
            ("north-threshold",P(30.1,-242.3),P(29.325,-237.98),1.67,-0.109),
            ("north-front",P(26.9,-252.1),P(29.325,-237.98),1.67,0.154),
            ("north-road",P(44.66,-243.87),P(5,-252),1.67,-0.092),
            ("bell-lane",P(-139.99,-128.24),P(-155,-142),1.67,-0.125),
            ("pearce-road",Pearce.at(0,20.55),Pearce.centre,1.63,0.082),
            ("pearce",Pearce.at(0,20.55),Pearce.centre,1.63,0.082),
            ("pearce-side",Pearce.at(-6.01,5.83),Pearce.centre,1.66,0.172),
            ("pearce-head",Pearce.at(0,5.7),Pearce.centre,1.67,0.671),
            ("pearce-garden",Pearce.at(0,4.4),Pearce.centre,19.5,-Double.pi/2),
            ("pearce-base",Pearce.at(0,3.55),Pearce.centre,1.58,-0.05),
            ("upperpark-plan",P(164.13,141.41),P(164.13,141.41)+P(0.626,-0.78),102.0,-Double.pi/2),
            ("upperpark-swan",P(127.07,126.5),P(153.95,101.88),1.69,0.043),
            ("upperpark-east",P(122.46,107.06),P(206.1,176.8),5.31,-0.141),
            ("upperpark-west",P(207.74,178.72),P(125,110),1.71,0.018),
            ("upperpark-aisle",P(153.39,144.68),P(168.87,126.44),1.71,0.008),
            ("upper-high",P(121.91,132.55),P(89,105),1.67,-0.083),
            ("refuge",P(171.5,165.96),P(166.63,167.79),1.67,-0.235),
            ("southern-road",P(-135,173),P(-144.71,157.56),1.67,-0.12)] {
            if (name.hasPrefix("pearce") && rise<5) || (name.hasPrefix("bays-") && rise<5) || name.hasPrefix("cycle-") || name.hasPrefix("east-") || ["lightfoots","office-door","office-stone","glorias","cafe-return","cammack","hall-entry","hall-capital","buttermarket-turn","hall-seat","iron-seats","baskets","seat-detail"].contains(name) {precondition(world.clear(p))}
            let dir=normalize(look-p)
            if ["wood-flare","wood-bole","wood-fork"].contains(name) {try sampleBark(name,p,rise,pitch)}
            camera.position=sc(v(p,world.walkingHeight(p)+rise))
            camera.eulerAngles=sc(V(pitch,atan2(-dir.x,-dir.y),0));camera.camera!.fieldOfView=name=="east-row" ? 76.3:(name=="play-castle" ? 49:(rise>5 ? 54:57))
            if ["driver-window","passenger-window","windscreen","hatch-side"].contains(name) {
                precondition(world.clear(p),name)
                let cabin=world.vehicles.cabins[hatch.id]
                cabin.isHidden=true
                let empty=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
                try NSBitmapImageRep(data:empty.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/empty-"+name+".png"))
                cabin.isHidden=false
            }
            if name=="play-photo" {
                camera.position=sc(v(p,world.survey.height(PlayArea.tower)+rise))
                camera.camera!.fieldOfView=44.00685
            }
            if name=="windmill-garden" {camera.camera!.fieldOfView=70.333;precondition(world.clear(p))}
            if name=="windmill-front" {camera.camera!.fieldOfView=65.9;precondition(world.clear(p))}
            if name.hasPrefix("gas-") {precondition(world.clear(p),name)}
            if name.hasPrefix("keys-") && rise<5 {precondition(world.clear(p),name)}
            if name.hasPrefix("westgate-") && rise<5 {precondition(world.clear(p),name)}
            if name.hasPrefix("corbetts-") && rise<5 {precondition(world.clear(p),name)}
            if name.hasPrefix("grain-") && rise<3 {precondition(world.clear(p),name)}
            if name=="lane-garden" {camera.camera!.fieldOfView=89;precondition(world.clear(p))}
            if name=="lane-photo" {
                precondition(world.clear(p))
                camera.camera!.fieldOfView=45
                camera.position=sc(v(p,world.survey.height(SwanLane.at(10.36,21.995))+rise))
            }
            if name=="sharman-photo" {
                precondition(world.clear(p))
                camera.camera!.fieldOfView=53.45978
                camera.position=sc(v(p,world.survey.height(Sharman.at(4.125,5.45))+rise))
            }
            if name=="lea-photo" {
                precondition(world.clear(p))
                camera.camera!.fieldOfView=37.10507
                camera.position=sc(v(p,world.survey.height(LeaTerrace.at(4.47,8.975))+rise))
            }
            if name=="mercian-photo" {
                camera.camera!.fieldOfView=38.0317
                camera.position=sc(v(p,world.survey.height(Mercian.at(5,5))+rise))
            }
            if name=="hazelton-photo" {
                camera.camera!.fieldOfView=46.4685
                camera.position=sc(v(p,world.survey.height(Burgage.at(19.51,27.39))+rise))
            }
            if name=="moats-end" {
                camera.camera!.fieldOfView=45.74
                camera.position=sc(v(p,world.survey.height(Moats.end(8.71,6.595))+rise))
            }
            if name=="moats-photo" || name=="moats-aerial" {
                camera.camera!.fieldOfView=name=="moats-photo" ? 47.914:39.445
                camera.position=sc(v(p,world.survey.height(Moats.at(7,4))+rise))
            }
            if name=="michaelis-photo" {
                camera.camera!.fieldOfView=45.203
                camera.position=sc(v(p,world.survey.height(Michaelis.at(11,3.55))+rise))
            }
            if name=="grain-photo" {
                camera.camera!.fieldOfView=53.7724
                camera.position=sc(v(p,world.survey.height(GrainStore.plans[0].reduce(.zero,+)/8)+rise))
            }
            if name=="grain-yard" {camera.camera!.fieldOfView=69}
            if name.hasPrefix("wellington-") && rise<5 {precondition(world.clear(p),name)}
            if name=="wellington-photo" || name=="wellington-doors" {
                camera.camera!.fieldOfView=name=="wellington-photo" ? 52.675:69.844
                camera.position=sc(v(p,world.survey.height(Wellington.rows[0].plan.reduce(.zero,+)/4)+rise))
            }
            if name=="corbetts-photo" {camera.camera!.fieldOfView=56.304}
            if name=="corbetts-garden" {camera.camera!.fieldOfView=69}
            if name=="westgate-photo" {camera.camera!.fieldOfView=78.021}
            if name=="park-garden" {camera.camera!.fieldOfView=42.09;precondition(world.clear(p))}
            if name=="keys-photo" {camera.camera!.fieldOfView=38.2}
            if name=="gas-photo" {camera.camera!.fieldOfView=74.75}
            if name=="seymour-photo" {camera.camera!.fieldOfView=61.868}
            if name=="seymour-court" {camera.camera!.fieldOfView=42}
            if name=="summer-photo" {camera.camera!.fieldOfView=64.204;precondition(world.clear(p))}
            if name=="oxford-photo" {camera.camera!.fieldOfView=33.6872}
            if name=="union-photo" {camera.camera!.fieldOfView=43}
            if name=="gallery-photo" {camera.camera!.fieldOfView=61.006989}
            if name=="pearce" {camera.camera!.fieldOfView=28}
            if name=="pearce-head" {camera.camera!.fieldOfView=19}
            let size=name=="lane-garden" ? CGSize(width:1280,height:852):name=="lane-photo" ? CGSize(width:1660,height:1108):name=="sharman-photo" ? CGSize(width:1536,height:1024):name=="lea-photo" ? CGSize(width:1600,height:1062):name=="mercian-photo" ? CGSize(width:1530,height:1020):name=="hazelton-photo" ? CGSize(width:1240,height:826):name=="moats-end" ? CGSize(width:1380,height:918):name=="moats-photo" ? CGSize(width:1480,height:982):name=="moats-aerial" ? CGSize(width:2048,height:1152):name=="michaelis-photo" ? CGSize(width:1380,height:920):name=="grain-photo" ? CGSize(width:1600,height:1048):name=="wellington-photo" ? CGSize(width:1380,height:922):name=="corbetts-photo" ? CGSize(width:1600,height:1044):name=="westgate-photo" ? CGSize(width:1620,height:1080):name=="park-garden" ? CGSize(width:1380,height:926):name=="keys-photo" ? CGSize(width:960,height:720):
                name=="wellington-doors" ? CGSize(width:1024,height:768):
                name=="gas-photo" ? CGSize(width:720,height:960):
                name=="seymour-photo" ? CGSize(width:1160,height:507):
                name=="seymour-court" ? CGSize(width:930,height:407):
                name=="gallery-photo" ? CGSize(width:1920,height:1080):
                name=="play-photo" ? CGSize(width:1050,height:787):CGSize(width:1200,height:800)
            let shot=renderer.daylightShot(atTime:0,with:size,antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
            if name=="wood-fork" && CommandLine.arguments.contains("--check-leaves") {
                // Strafe past the low branch at eye level. Keep the look
                // direction fixed and revisit the centre to check stability.
                let centre=camera.position
                for i in -10...10 {
                    let step=p+P(Double(i)*0.024,0)
                    camera.position=sc(v(step,world.walkingHeight(step)+rise))
                    let frame=renderer.daylightShot(atTime:0,with:size,antialiasingMode:.multisampling4X)
                    let file=URL(fileURLWithPath:"build/leaf-step-\(i+10).png")
                    try NSBitmapImageRep(data:frame.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:file)
                }
                camera.position=centre
            }
        }
        for (name,anchor,axis,x,z,aim,pitch,fov) in [
            ("kiosk-door",Kiosk.centre,Kiosk.u,0,3.75,0,-0.058,49.0),
            ("kiosk-side",Kiosk.centre,Kiosk.u,2.42,2.69,0,-0.069,51.0),
            ("kiosk-glass",Kiosk.centre,Kiosk.u,-0.24,1.53,0,-0.265,51.0),
            ("hall-sash",Hall.point(-4.85,-1.4375),Hall.along,0,2.38,0,0.158,58.0),
            ("hall-upper",Hall.point(-4.85,-1.4375),Hall.along,0,7.9,0,0.528,26.0),
            ("hall-pier",Hall.point(-4.85,-1.4375),Hall.along,-0.65,3.54,-1.955,0.25,69.0),
            ("hall-scroll",Hall.point(-4.85,4.4275),Hall.along,-2.0,5.34,0,0.541,24.0),
            ("hall-dormer",Hall.point(-4.85,-8.95),Hall.along,-2.8,11.7,0,0.585,21.0),
            ("hall-vane",Hall.point(0,-9.6),P(0,1),-3.36,23.14,0,0.70,10.5),
            ("hall-stack",Hall.point(-Hall.stackFace,Hall.stackZ),Hall.along,3.8,13.2,0,0.554,21.0),
            ("croft",P(-145.15,-149.8),P(9,2.4),5.9,11.8,4.42,0.158,42.0),
            ("croft-detail",P(-145.15,-149.8),P(9,2.4),4.4,5.75,4.5,0.14,49.0),
            ("bell-row",P(-149.89,-126.5),P(-5.93,-3.32),5.8,14.2,2.7,0.157,62.0),
            ("bell-passage",BellLane.origin,BellLane.axis,0.93,1.22,1.29,0.015,73.0),
            ("bell-jetty",P(-149.89,-126.5),P(-5.93,-3.32),2.6,7.8,3.55,0.214,56.0)] {
            let u=normalize(axis), n=P(-u.y,u.x), p=anchor+u*x+n*z
            let dir=normalize(anchor+u*aim-p)
            camera.position=sc(world.survey.point(p,1.67))
            camera.eulerAngles=sc(V(pitch,atan2(-dir.x,-dir.y),0));camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        do {
            let b=Office.blocks[1], eye=b.front(6.79,12.25)
            precondition(world.clear(eye))
            camera.position=sc(v(eye,world.survey.height(b.front(0,0.6))+2.37))
            camera.eulerAngles=sc(V(0.006,atan2(b.n.x,b.n.y),0))
            camera.camera!.fieldOfView=51.81
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1224,height:716),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/unit-4-photo.png"))
        }
        do {
            // Design code, figure 37. Reproduce the photograph's crop.
            let p=Hall.point(11.70111236,17.42257018)
            let yaw=0.6755892
            let dir = -Hall.across*sin(yaw)-Hall.along*cos(yaw)
            camera.position=sc(v(p,world.survey.height(.zero)+2.43774596))
            camera.eulerAngles=sc(V(0.14999972,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=50.93067572
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:739,height:825),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/cycle-photo.png"))
        }
        do {
            // Mynt Image portrait. See hall_flowers.py for the camera fit.
            let p=Hall.point(-8.49032272,-11.35-19.8623483)
            let yaw = -0.367341602
            let dir = -Hall.across*sin(yaw)+Hall.along*cos(yaw)
            camera.position=sc(v(p,world.survey.height(.zero)+1.80533669))
            camera.eulerAngles=sc(V(0.130382245,atan2(-dir.x,-dir.y),-0.0118918038))
            camera.camera!.fieldOfView=54.07617995
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1152,height:1536),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/hall-flowers.png"))
        }
        do {
            // Market elevation, council survey page 2. See market_camera.py.
            let p=Hall.point(1.55270093,-11.35-5.93918994)
            let yaw=0.14308324
            let dir = -Hall.across*sin(yaw)+Hall.along*cos(yaw)
            camera.position=sc(v(p,world.survey.height(.zero)+1.51747207))
            camera.eulerAngles=sc(V(0.38756743,atan2(-dir.x,-dir.y),0.00589435))
            camera.camera!.fieldOfView=79.11728978
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1780,height:1218),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/hall-market.png"))
        }
        do {
            // Fixed pixel comparison with the southeast view in hall_camera.py.
            let p=Hall.point(-16.79153783,18.26449566)
            let yaw=0.80135355
            let dir=Hall.across*sin(yaw)-Hall.along*cos(yaw)
            camera.position=sc(v(p,world.survey.height(.zero)+2.02986435))
            camera.eulerAngles=sc(V(0.14603237,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=49.25272251
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:768,height:576),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/hall-photo.png"))
        }
        do {
            // Figure 33, cropped as in bell_camera.py.
            let cottage=world.survey.buildings.first{$0.id==BellLane.croft}!
            let u=normalize(cottage.points[4]-cottage.points[3]), n=P(-u.y,u.x)
            let ground=world.survey.height(cottage.points.reduce(P.zero,+)/Double(cottage.points.count))
            let pos=cottage.points[3]+u*11.63783464+n*22.03477049
            let yaw = -17.12560241*Double.pi/180
            let dir=u*sin(yaw)-n*cos(yaw)
            camera.position=sc(v(pos,ground+2.1))
            camera.eulerAngles=sc(V(4.29730999*Double.pi/180,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=20.74735932
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:760,height:697),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/croft-photo.png"))
        }
        do {
            // Figure 35. Keep the eye on the near side of the opposite wall.
            let p=BellLane.point(18.81617849,20)
            precondition(world.clear(p))
            let jetty=world.town.buildings.first{$0.id==BellLane.jetty}!
            let ground=world.survey.height(jetty.points.reduce(P.zero,+)/Double(jetty.points.count))
            let yaw = -38.30254954*Double.pi/180
            let dir=BellLane.axis*sin(yaw)-BellLane.out*cos(yaw)
            camera.position=sc(v(p,ground+1.04))
            camera.eulerAngles=sc(V(10.37656574*Double.pi/180,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=36.30537061
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1026,height:867),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/row-photo.png"))
        }
        // The fit uses the uncropped design-code page at 1100 × 778.
        let angle = -13.55993616*Double.pi/180
        let facing=Bank.u*sin(angle)-Bank.n*cos(angle)
        camera.position=sc(v(Bank.point(7.29999931,17.66188442),world.survey.height(Bank.centre)+1.3))
        camera.eulerAngles=sc(V(11.84910168*Double.pi/180,atan2(-facing.x,-facing.y),0))
        camera.camera!.fieldOfView=41.44308133
        let bankImage=renderer.daylightShot(atTime:0,with:CGSize(width:1100,height:778),antialiasingMode:.multisampling4X)
        try NSBitmapImageRep(data:bankImage.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/bank-photo.png"))
        for (name,eye,aim,pitch,fov) in [
            ("forge-east",HighStreet.point(-6.1,1.42),HighStreet.point(-0.86,1.33),0.731,21.0),
            ("forge-west",HighStreet.point(4.3,1.42),HighStreet.point(-0.86,1.33),0.741,21.0),
            ("works-air",P(-205.84,208.02),P(-261.84,125.16),-0.11714,42.734),
            ("petcare",P(54.89,82.26),Petcare.origin,0.30,56.0),
            ("petcare-east",P(52.71,77.33),Petcare.origin,0.25,44.0),
            ("works-field",P(-220,174),P(-251,136),-0.042,46.0),
            ("works-road",P(-210,103),P(-227,117),-0.095,52.0),
            ("works-hall",P(-256.8,114),P(-261,113),0.065,63.0),
            ("works-gate",P(-237.4,87),P(-244.6,112),-0.026,49.0),
            ("rec-rail",P(-163.3,201.5),P(-207,192),-0.125,50.0),
            ("rec-north",P(-171.75,235),P(-176,230),-0.155,65.0),
            ("rec-south",P(-185,312),P(-188.3,314.5),-0.21,66.0),
            ("rec-field",P(-252,271),P(-194,191),-0.036,50.0),
            ("ireton",P(261.45,-460.67),P(278.2,-448.1),-0.058,63.0),
            ("ireton-back",P(281.16,-446.82),P(262.85,-459.15),-0.048,60.0),
            ("ireton-door",P(271.58,-453.21),P(275.41,-455.39),-0.094,48.0),
            ("swanrow-east",P(158.235,131.441),P(170.945,118.695),0.15,63.0),
            ("swanrow-west",P(123.575,97.477),P(136.075,84.525),0.12,63.0),
            ("swanrow-office",P(168.469,133.169),P(176.945,124.675),0.23,50.0),
            ("swanrow-chippy",P(162.884,124.776),P(169.940,117.690),0.3,51.0),
            ("swanrow-practice",P(156.879,118.791),P(163.940,111.710),0.21,48.0),
            ("swanrow-chocolate",P(136.575,99.070),P(143.340,91.705),0.235,48.0),
            ("swanrow-florist",P(129.902,91.394),P(136.170,84.935),0.19,49.0),
            ("swanrow-mint",P(121.815,84.807),P(128.905,77.755),0.225,48.0),
            ("swan-photo",P(133.97479,99.32088),P(150.50566,98.51065),0.163755,41.52249),
            ("swan-iron",P(150.75,108.57),P(153.8,103.62),0.605,42.0),
            ("swan-hotel",P(138.5,113.1),P(153.95,101.88),0.179,46.0),
            ("swan-market",P(149.39,107.63),P(159.21,95.23),0.11,65.0),
            ("swan-shops",P(167.54,79.95),P(161.3,93.59),0.014,48.0),
            ("swan-display",P(168.07,82.08),P(164.42,83.5),0.012,68.0),
            ("swan-court",P(159.21,95.23),P(170,75),0.09,71.0),
            ("swan-rear",P(181.2,65.5),P(171.76,73.17),0.07,67.0),
            ("swan-exit",P(175.85,69.85),P(180.5,67.1),-0.33,67.0),
            ("swan-inside",P(155.68,99.69),P(162,91),0.01,70.0),
            ("hip-broad",P(135.63,497.41),P(144.84,488.24),0.21,48.0),
            ("hip-pair",P(166,512),P(171,535),0.14,43.0),
            ("hip-hampden",P(65.64,562.75),P(64,549.85),0.245,47.0),
            ("hip-wykeham",P(518.8,329.52),P(507.94,336.67),0.14,45.0),
            ("hip-mercian",P(-1109.33,-97.62),P(-1117.76,-107.52),0.105,48.0),
            ("double-goffe",P(869.83,8.15),P(860.30,16.99),0.198,53.0),
            ("double-chestnut",P(-553.15,164.09),P(-548.66,151.88),0.129,46.0),
            ("double-queens",P(989.38,267.53),P(1002.34,268.54),0.16,46.0),
            ("bank-roofs",Bank.point(-4.2,-17.8),Bank.point(0,-2.6),-0.49,46.0),
            ("blake-street",P(668.75,-160.20),P(643.14,-160.80),0.085,44.0),
            ("blake-centre",P(653.30,-174.46),P(643.14,-160.80),0.152,46.0),
            ("blake-roofs",P(658.57,-179.18),P(643.14,-160.80),-0.53,54.0),
            ("arnold-street",P(-140.65,424),P(-119,418),0.11,49.0),
            ("arnold-centre",P(-126.38,428.73),P(-121.1,415.76),0.18,53.0),
            ("arnold-roofs",P(-132,440),P(-121.1,415.76),-0.53,51.0),
            ("broad-front",P(197,532),P(201.48,520.50),0.15,47.0),
            ("broad-garden",P(211.6,494.0),P(204.5,513.0),-0.66,44.0),
            ("double-ridge",P(227,539),P(201.48,520.50),-0.37,36.0),
            ("hip-roofs",P(132,506),P(161,530),-0.32,38.0),
            ("glenham-path",P(1215.73,25.7),P(1224.45,39.4),0.105,57.0),
            ("glenham-back",P(1234.2,53.48),P(1224.45,39.4),0.084,59.0),
            ("glenham-west",P(1209.8,30.2),P(1220,41),0.104,58.0),
            ("parliament-path",P(268,-176.54),P(287,-174),0.077,57.0),
            ("parkroad-east",P(605.57,726.67),P(586.53,722.16),0.076,53.0),
            ("parkroad-west",P(566.1,717.31),P(586.53,722.16),0.08,53.0),
            ("parkroad-arch",P(589.45,722.85),P(566.1,717.31),0.17,71.0),
            ("parkroad-deck",P(589.65,706.23),P(584.24,733.59),-0.085,60.0),
            ("parkroad-path",P(604.76,734.35),P(598.53,725.1),0.05,64.0),
            ("chinnor-east",P(1015.79,806.66),P(995.93,802.25),0.066,52.0),
            ("chinnor-west",P(976.22,797.46),P(995.93,802.25),0.074,52.0),
            ("chinnor-arch",P(998.72,802.93),P(988.1,800.35),0.17,71.0),
            ("chinnor-deck",P(994.01,789.85),P(997.7,813.72),-0.085,60.0),
            ("chinnor-down",P(998.93,789.81),P(1003.7,794),-0.415,68.0),
            ("chinnor-up",P(1007.91,804.92),P(1003.7,794),0.177,65.0),
            ("phoenix-steps",P(991.78,783.52),P(1003.7,794.0),0.005,65.0),
            ("marston-path",P(794.18,-208.68),P(812.69,-231.67),0.13,63.0),
            ("marston-return",P(812.69,-231.67),P(794.18,-208.68),0.10,61.0),
            ("marston-row",P(765.3,-204.95),P(776.5,-233),0.09,53.0),
            ("marston-east",P(804.65,-183.30),P(790,-184),0.07,52.0),
            ("maple-garage",P(-784.05,393.66),P(-786,382.9),0.045,38.0),
            ("brook-lane",P(-302.77,-159.91),P(-297.82,-164.6),0.128,57.0)
        ] {
            let dir=normalize(aim-eye)
            camera.position=sc(world.survey.point(eye,1.67+world.streetRise(eye)))
            if name=="swan-photo" {
                let plan=world.town.buildings.first{$0.id==Swan.hotel}!.points
                camera.position=sc(v(eye,world.survey.height(plan.reduce(P.zero,+)/Double(plan.count))+1.65))
            }
            if name=="chinnor-deck" {camera.position=sc(v(eye,RoadBridge.chinnor.deck-world.survey.datum+1.72))}
            if name=="chinnor-down" {camera.position=sc(v(eye,79.54-world.survey.datum+1.67))}
            if name=="hip-roofs" || name=="double-ridge" || name=="broad-garden" || name=="arnold-roofs" || name=="blake-roofs" || name=="bank-roofs" {camera.position=sc(world.survey.point(eye,18))}
            if name=="works-air" {camera.position=sc(v(eye,world.survey.height(P(-273,114))+26.84))}
            camera.eulerAngles=sc(V(pitch,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=fov
            if name=="glenham-west" {
                // Three samples per axis for the grazing slate comparison.
                try autoreleasepool {
                    let ref=renderer.daylightShot(atTime:0,with:CGSize(width:3600,height:2400),antialiasingMode:.none)
                    let data=NSBitmapImageRep(data:ref.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                    try data.write(to:URL(fileURLWithPath:"build/glenham-supersample.png"))
                }
            }
            let size=name=="works-air" ? CGSize(width:1500,height:844):CGSize(width:1200,height:800)
            let shot=renderer.daylightShot(atTime:0,with:size,antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for garden in [false,true] {
            world.sunlight.flags.frame(garden)
            let place=garden ? "garden":"hotel"
            for (i,t) in [0.0,0.245,0.53,0.83,0.0].enumerated() {
                let frame=renderer.daylightShot(atTime:t,with:CGSize(width:960,height:540),antialiasingMode:.multisampling4X)
                let png=NSBitmapImageRep(data:frame.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                try png.write(to:URL(fileURLWithPath:"build/wind-\(place)-\(i).png"))
            }
        }
        for (name,x,z,target,h,fov) in [("bank-stone",4.1,6.72,2.38,7.12,28.0),
                                       ("bank-crown",0.31,9.5,3.64,9.87,26.0),
                                       ("bank-display",-0.65,3.54,0.19,1.99,37.0),
                                       ("bank-entry",0.6,6.55,2.45,2.28,38.0)] {
            let at=world.survey.point(Bank.point(x,z),1.67)
            let dir=v(Bank.point(target,0),world.survey.height(Bank.centre)+h)-at
            camera.position=sc(at)
            camera.eulerAngles=sc(V(atan2(dir.y,hypot(dir.x,dir.z)),atan2(-dir.x,-dir.z),0))
            camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for (name,x,z,target,pitch,fov) in [("church-road",-11.74923852,64.27734403,0.0,9.05225323*Double.pi/180,52.75860985),("church-photo",-3.34035209,69.89098066,0.0,8.23474506*Double.pi/180,50.54486721),("porch",-14.88,21.5,-14.88,0.167,53.0),("vault",-14.88,15.55,-14.88,0.156,61.0),("belfry-photo",-16.24256907,25.29602778,0.0,23.11297652*Double.pi/180,51.09787832),("belfry",4.0,40.0,0.0,0.472,29.0),("church-wall",-12.46,63.0,6.0,0.129,47.0)] {
            let p=StMary.point(x,z), dir=normalize(StMary.point(target,0)-p)
            let road=name=="church-road", tower=name=="belfry-photo", photo=tower || name=="church-photo" || road
            let church=world.town.buildings.first{$0.id==StMary.id}!
            let base=world.survey.height(church.points.reduce(P.zero,+)/Double(church.points.count))
            let angle=(road ? 17.56484697:tower ? 22.27384519:9.19016004)*Double.pi/180
            let facing=photo ? StMary.axis*sin(angle)-StMary.south*cos(angle):dir
            camera.position=sc(photo ? v(p,base+(road ? 1.09561116:tower ? 2.1:1.3)):world.survey.point(p,1.67))
            camera.eulerAngles=sc(V(pitch,atan2(-facing.x,-facing.y),road ? -1.24730884*Double.pi/180:0));camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:road ? 1340:tower ? 1280:1100,height:road ? 1304:tower ? 960:name=="church-photo" ? 1072:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for (site,car) in zip(world.driveCars,world.vehicles.cars.dropLast(Bertie.parked.count).suffix(world.driveCars.count)) {
            let home=(world.homes[site.home] ?? LocalStreets.retired[site.home])!
            let eye=car.p+home.n*(home.runs[site.bay]-site.depth+1.75)+home.u*(site.side*3.42)
            let delta=car.p-eye
            let y=world.survey.height(eye)+1.67
            camera.position=sc(v(eye,y))
            camera.eulerAngles=sc(V(atan2(car.base+1.31-y,length(delta)),atan2(-delta.x,-delta.y),0))
            camera.camera!.fieldOfView=49
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:768),antialiasingMode:.multisampling4X)
            let path="build/drive-car-\(car.id).png"
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:path))
        }
        for i in [0,1,3,10,26,34,48,59,65,75,92,109] {
            let light=world.streetLights[i]
            for detail in [false,true] {
                let eye=detail ? light.at(-2.2,2.1):light.at(-11,2.7)
                let delta=light.at(0,detail ? light.lens:0)-eye
                let base=world.survey.height(light.p)+world.streetRise(light.p)
                let pitch=atan2((detail ? light.height-0.09:light.height*0.49)-1.67,length(delta))
                camera.position=sc(v(eye,base+1.67))
                camera.eulerAngles=sc(V(pitch,atan2(-delta.x,-delta.y),0))
                camera.camera!.fieldOfView=detail ? 11:54
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:768),antialiasingMode:.multisampling4X)
                let path="build/column-\(i)"+(detail ? "-head":"")+".png"
                try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:path))
            }
        }
        for site in BrookBoard.sites {
            for close in [true,false] {
                let eye=site.p+site.n*(close ? 1.53:3.8)+site.u*(close ? 0:1.65)
                let look=site.p-eye
                camera.position=sc(v(eye,world.survey.height(site.p)+(close ? 1.355:1.67)))
                camera.eulerAngles=sc(V(close ? 0:-0.156,atan2(-look.x,-look.y),0))
                camera.camera!.fieldOfView=close ? 36:44
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1440,height:960),antialiasingMode:.multisampling4X)
                let file="build/brook-\(site.id)"+(close ? "-plan":"")+".png"
                try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:file))
            }
        }
        for stop in world.busStops {
            let eye=stop.clinic ? stop.at(-4.15,-7.2):stop.at(-3.3,-4.8)
            let look=stop.at(stop.clinic ? 0.395:0,0)-eye
            camera.position=sc(v(eye,world.survey.height(stop.p)+world.streetRise(stop.p)+1.55))
            camera.eulerAngles=sc(V(0,atan2(-look.x,-look.y),0))
            camera.camera!.fieldOfView=stop.clinic ? 34:38
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:768,height:576),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/stop-\(stop.code).png"))
        }
        for box in Postbox.sites {
            let eye=box.p+box.face*2.35+box.along*0.35
            let look=box.p-eye
            camera.position=sc(v(eye,world.survey.height(box.p)+world.streetRise(box.p)+1.4))
            camera.eulerAngles=sc(V(-0.219,atan2(-look.x,-look.y),0))
            camera.camera!.fieldOfView=47
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:896,height:896),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/postbox-\(box.name).png"))
        }
        // Church-local camera fits to Geograph 3877459 and 3877470.
        let parish=world.town.buildings.first{$0.id==StMary.id}!
        let level=world.survey.height(parish.points.reduce(P.zero,+)/Double(parish.points.count))
        for (name,x,z,height,yaw,pitch,fov) in [
            ("chancel-se",48.00818,21.04657,1.65041,-63.23905,11.97091,51.10888),
            ("chancel-ne",53.24707,-17.95076,2.74000,-109.07725,6.38483,55.13002),
            ("east-window",33.5,-0.33,1.75,-90.0,20.0,48.0),
            ("east-clock",51.0,-0.33,1.70,-90.0,24.0,23.0)] {
            let angle=yaw*Double.pi/180
            let facing=StMary.axis*sin(angle)-StMary.south*cos(angle)
            camera.position=sc(v(StMary.point(x,z),level+height))
            camera.eulerAngles=sc(V(pitch*Double.pi/180,atan2(-facing.x,-facing.y),0))
            camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1440,height:1080),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        let clock=SceneClock(origin:8_315_985)
        let next=clock.origin+1.0/60
        precondition(Float(clock.origin)==Float(next) && abs(clock.elapsed(next)-1.0/60)<1e-8)
        for (label,time,off) in [("brook",0.0,false),("brook-frame",clock.elapsed(next),false),
                                 ("brook-motion",0.45,false),("brook-bed",0.0,true)] {
            let stop=viewpoints[3]
            for node in world.water.nodes {node.isHidden=off}
            camera.position=sc(v(stop.p,world.walkingHeight(stop.p)+1.67))
            camera.eulerAngles=sc(V(-0.174,stop.yaw,0)); camera.camera!.fieldOfView=43
            let shot=renderer.daylightShot(atTime:time,with:CGSize(width:1280,height:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+label+".png"))
        }
        for node in world.water.nodes {node.isHidden=false}
        for (i,stop) in viewpoints.enumerated() {
            camera.position=sc(v(stop.p,world.walkingHeight(stop.p)+1.67))
            camera.eulerAngles=sc(V(stop.pitch,stop.yaw,0)); camera.camera!.fieldOfView=67
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/stop-\(i+1).png"))
        }
        let pub=world.town.buildings.first{$0.id==Thatch.id}!
        let bar=Front(Batch(),pub.points[1],pub.points[0]-pub.points[1])
        for (name,x,z,aim,pitch,fov) in [
            ("thatch",10.9,13.4,14.24,0.154,61.0),
            ("thatch-row",3.0,11.3,11.0,0.137,66.0),
            ("thatch-sign",17.1,3.83,13.68,0.28,62.0),
            ("thatch-west",29.52,7.44,20.0,0.16,56.0)] {
            let at=bar.point(x,z), dir=normalize(bar.point(aim,0)-at)
            precondition(world.clear(at))
            camera.position=sc(world.survey.point(at,1.63))
            camera.eulerAngles=sc(V(pitch,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        let court=world.town.buildings.first{$0.id==1355446716}!
        let entrance=Front(Batch(),(court.points[0]+court.points.last!)/2,court.points.last!-court.points[0])
        for (name,x,z,y,aimX,aimZ,aimY,fov) in [
            ("gallery",-13.1,-12.1,13.8,-2.09,-16.46,7.6,44.0),
            ("gallery-plan",-2.09,-16.46,21.0,-2.09,-16.46,7.1,57.0),
            ("court-west",-9.8,5.95,1.58,-2.4,0.0,2.77,57.0)] {
            let dir=entrance.point(aimX,aimZ)-entrance.point(x,z)
            camera.position=sc(v(entrance.point(x,z),world.survey.height(entrance.origin)+y))
            let yaw=name=="gallery-plan" ? atan2(entrance.n.x,entrance.n.y):atan2(-dir.x,-dir.y)
            camera.eulerAngles=sc(V(atan2(aimY-y,length(dir)),yaw,0))
            camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            try NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for (name,p,look,fov) in [("bank",Bank.point(1.3,17.4),Bank.point(0.94,0),41.0),("passage",Bank.point(Bank.aisle(-3.3),-3.3),Bank.point(Bank.archX,0),70.0),("bank-angle",Bank.point(10.3,12.4),Bank.centre,53.0),("buttons",Crossing.point(1.34,1.94),Crossing.point(4.24,1.94),68.0),("crossing",P(25,49),P(14,36),51.0),("supermarket",P(15,18),P(-1,35),46.0),("boots",P(-24,4),P(-29,8),57.0),("display",P(-26,7),P(-29,8),61.0),("terrace",P(-11,20),P(-26,9),55.0),("museum",P(-193.63,-159.41),P(-187.28,-174.32),37.0),("kerb",P(-23,-5),P(-18,-7),64.0),("hall",P(-34,-13),P(-5,-5),53.0),("turret",P(-32,-12),P(-8.86,-8.64),15.0),("market",P(-71.16,-55.52),P(-10,-8),61.0),("parking",P(-69,-61),P(-45,-42),57.0),("cornmarket",P(1,21),P(45,69),57.0)] {
            let dir=normalize(look-p)
            camera.position=sc(world.survey.point(p,1.67))
            camera.eulerAngles=sc(V(name=="bank" ? 0.222:name=="bank-angle" ? 0.24:name=="crossing" ? -0.07:name=="display" ? -0.056:name=="kerb" ? -0.39:name=="turret" ? 0.49:name=="hall" ? 0.281:name=="museum" ? 0.128:0.09,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try data.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for (name,x,z,target,pitch,fov) in [
            ("mend",4.93,12.4,4.93,0.205,45.0),
            ("mend-shop",6.3,5.95,6.3,0.006,44.0),
            ("mend-leather",4.15,2.56,4.15,-0.155,47.0),
            ("mend-watches",8.30,2.72,8.30,-0.135,47.0),
            ("mend-door",Mend.door,1.72,Mend.door,-0.095,70.0),
            ("mend-side",2.5,4.45,6.45,0.115,53.0),
            ("mend-row",0.9,17.2,9.85,0.21,45.0)] {
            let p=Mend.at(x,z), d=Mend.at(target,0)-p
            precondition(world.clear(p))
            camera.position=sc(world.survey.point(p,1.67))
            camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
            camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try png.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        // Strafe along the Barns Centre eave with fixed framing. At the
        // centre of the frame a 45 mm step moves the roof about five pixels.
        for j in 0...3 {
            let p=Barns.at(31+0.045*Double(j),13.1), dir = -Barns.normal
            precondition(world.clear(p))
            camera.position=sc(v(p,world.survey.height(Barns.centre)+world.roofs[Barns.id]!.base-0.33))
            camera.eulerAngles=sc(V(0.231,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=38
            for scale in j==0 ? [1,3]:[1] {
                try autoreleasepool {
                    let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200*scale,height:800*scale),
                                                     antialiasingMode:scale==1 ? .multisampling4X:.none)
                    let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                    try data.write(to:URL(fileURLWithPath:"build/tile-\(j)-\(scale).png"))
                }
            }
        }
        do {
            for (name,x,d,target,depth,pitch,fov) in [
                ("barns-seat",25.51,8.42,24.20,18.42,-0.037,45.0),
                ("barns-roses",36.62,15.62,20.0,15.36,-0.031,55.0),
                ("barns-road",-6.08,-7.2,4.0,12.0,0.07,56.0),
                ("barns-west",-4.63,9.0,6.0,13.2,0.093,63.0),
                ("barns-gable",20.34,-3.96,14.38,1.08,0.155,61.0),
                ("barns-entry",28.82,-6.25,28.17,12.0,0.036,60.0),
                ("barns-hall",33.55,5.63,19.5,12.56,0.086,57.0),
                ("barns-court",27.84,4.45,38.54,16.0,0.029,61.0),
                ("barns-link",29.98,7.88,30.5,18.0,0.047,57.0),
                ("barns-rear",11.87,33.15,27.0,21.0,0.054,62.0),
                ("barns-east",56.6,-4.47,45.4,8.0,0.063,61.0)] {
                let p=P(-256+x,-290-d), dir=P(target-x,d-depth)
                precondition(world.clear(p))
                camera.position=sc(world.survey.point(p,1.67+world.streetRise(p)))
                camera.eulerAngles=sc(V(pitch,atan2(-dir.x,-dir.y),0))
                camera.camera!.fieldOfView=fov
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
                let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                try png.write(to:URL(fileURLWithPath:"build/"+name+".png"))
            }
        }
        do {
            let origin=ChurchCorner.a, u=ChurchCorner.u, n=ChurchCorner.n
            for (name,x,d,target,depth,pitch,fov) in [
                ("north-photo",16.793,-7.805,19.476,0.0,0.12715,57.88),
                ("north-paint",14.95,-5.27,17.92,-1.23,-0.309,54.0),
                ("north-cars",13.1,1.65,12.42,14.4,-0.091,52.0),
                ("north-corner",15.48,-7.95,19.51,0.0,0.183,52.5),
                ("north-gable",20.95,-9.6,20.95,0.0,0.210,48.0),
                ("north-lane",12.2,3.8,5.1,14.4,0.11,65.0),
                ("north-yard",27.5,2.4,21.8,12.3,0.129,54.0),
                ("north-stand",28.6,14.7,28.7,26.2,0.123,49.0),
                ("north-brick",4.0,-9.6,4.0,0.0,0.153,49.0),
                ("north-street",-5.2,-6.8,11.0,0.5,0.093,51.0)] {
                let p=origin+u*x-n*d, dir=u*(target-x)-n*(depth-d)
                precondition(world.clear(p))
                let reference=name=="north-photo"
                let eye=world.survey.height(P(-285.9,-227.49))+2.032
                camera.position=sc(reference ? v(p,eye):world.survey.point(p,1.67+world.streetRise(p)))
                camera.eulerAngles=sc(V(pitch,atan2(-dir.x,-dir.y),0))
                camera.camera!.fieldOfView=fov
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:reference ? 900:800),antialiasingMode:.multisampling4X)
                let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                try png.write(to:URL(fileURLWithPath:"build/"+name+".png"))
            }
        }
        do {
            let origin=P(-290.3,-215.1), u=normalize(P(-305.28,-226.13)-origin), n=P(-u.y,u.x)
            for (name,x,z,target,depth,pitch,fov) in [
                ("bells-photo",2.098994,11.5,6.8752,0.0,0.0813483,56.196068),
                ("bells-row",29.1,10.52,29.1,-1.1,0.17,68.0),
                ("bells-front",9.30,10.38,9.30,0.0,0.181,67.0),
                ("bells-east",-5.1,9.1,6.51,-0.4,0.155,52.0),
                ("bells-west",22.2,8.0,12.5,0.0,0.155,55.0),
                ("bells-sign",8.65,4.2,11.44,0.0,0.35,57.0),
                ("bells-lane",-1.38,-6.57,-0.16,-2.36,0.39,74.0)] {
                let p=origin+u*x+n*z, d=u*(target-x)+n*(depth-z)
                precondition(world.clear(p))
                camera.position=sc(world.survey.point(p,1.67+world.streetRise(p)))
                let reference=name=="bells-photo"
                if reference {
                    camera.position=sc(v(p,world.survey.height(SixBells.at(SixBells.width/2,0))+2.369664))
                }
                camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
                camera.camera!.fieldOfView=fov
                let shot=renderer.daylightShot(atTime:0,with:reference ? CGSize(width:1000,height:750):CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
                let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                try png.write(to:URL(fileURLWithPath:"build/"+name+".png"))
            }
        }
        for (name,x,z,target,depth,pitch,fov) in [
            ("bakery",13.18,15.2,13.18,0.0,0.225,45.0),
            ("bakery-corner",23.9,6.4,17.42,-1.7,0.335,65.0),
            ("bakery-skyline",30.96,10.76,18.96,-1.24,0.227,42.0),
            ("bakery-entry",23.2,3.0,18.96,-1.24,0.269,61.0),
            ("bakery-wing",3.3,9.2,9.8,0.0,0.236,57.0)] {
            let p=Bakery.at(x,z), d=Bakery.at(target,depth)-p
            print("Bakery camera",name,world.clear(p))
            precondition(world.clear(p))
            camera.position=sc(world.survey.point(p,1.67+world.streetRise(p)))
            camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
            camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try png.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        do {
            let origin=P(47.31,52.43), u=normalize(P(52.05,55.79)-origin), n=P(-u.y,u.x)
            for (name,x,z,target,depth,pitch,fov) in [
                ("bird-front",5.81,14.4,5.81,0.0,0.251,48.0),
                ("bird-west",-8.4,12.7,3.8,0.0,0.231,44.0),
                ("bird-corner",-3.2,4.72,0.77,-0.36,0.411,76.0),
                ("bird-lane",-2.43,-8.8,0.0,-4.95,0.388,84.0),
                ("bird-photo",11.33,6.96,7.34,0.0,0.175,69.69),
                ("bird-terrace",15.52,9.1,6.68,2.24,0.124,47.0),
                ("bird-planters",0.26,6.64,3.94,3.62,-0.072,57.0),
                ("bird-aisle",6.18,5.83,6.24,0.0,-0.084,69.0),
                ("bird-sign",7.36,6.43,5.34,0.0,0.35,57.0)] {
                let p=origin+u*x+n*z, d=u*(target-x)+n*(depth-z)
                precondition(world.clear(p))
                camera.position=sc(world.survey.point(p,1.67+world.streetRise(p)))
                camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
                camera.camera!.fieldOfView=fov
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
                let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                try png.write(to:URL(fileURLWithPath:"build/"+name+".png"))
            }
        }
        for (name,x,z,target,depth,pitch,fov) in [
            ("horse",5.71,13.4,5.71,0.0,0.158,41.0),
            ("horse-angle",-8.70,17.96,1.78,0.0,0.077,26.0),
            ("horse-lane",-3.14,-9.6,0.0,-2.61,0.18,61.0),
            ("horse-porch",3.17,4.76,4.72,0.0,0.144,55.0),
            ("horse-sign",3.85,3.54,7.36,0.76,0.47,41.0)] {
            let p=BlackHorse.at(x,z), d=BlackHorse.at(target,depth)-p
            precondition(world.clear(p))
            camera.position=sc(world.survey.point(p,1.67))
            camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
            camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try png.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for plan in world.drivePlans.values {
            for run in plan.runs {
                let d=run.axis
                let p=run.a-d*(world.clear(run.a-d*4) ? 4:1)
                camera.position=sc(world.survey.point(p,1.67))
                camera.eulerAngles=sc(V(0.065,atan2(-d.x,-d.y),0))
                camera.camera!.fieldOfView=60
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
                let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                try png.write(to:URL(fileURLWithPath:"build/drive-\(run.way).png"))
            }
        }
        do {
            let origin=P(819.9,82.66), u=normalize(P(800.71,35.18)-origin), n=P(-u.y,u.x)
            for (name,x,z,target,depth,pitch,fov) in [
                ("weldon-street",13.0,12.55,27.4,-3.3,0.101,37.0),
                ("weldon-gable",31.5,10.22,30.1,-3.0,0.155,47.0),
                ("weldon-bend",51.2,8.48,40.5,-4.7,0.108,40.0),
                ("weldon-end",14.75,10.61,6.1,-2.62,0.124,44.0)] {
                let p=origin+u*x+n*z, d=u*(target-x)+n*(depth-z)
                precondition(world.clear(p))
                camera.position=sc(world.survey.point(p,1.67))
                camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
                camera.camera!.fieldOfView=fov
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
                let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                try png.write(to:URL(fileURLWithPath:"build/"+name+".png"))
            }
        }
        let origin=P(412.59,-475.63), axis=normalize(P(437.85,-524.42)-origin)
        let outward=P(-axis.y,axis.x)
        for (name,x,z,target,depth,pitch,fov) in [
            ("cromwell",6.0,13.2,17.1,-1.7,0.115,39.0),
            ("cromwell-pair",26.81,13.15,26.50,-2.61,0.116,37.0),
            ("cromwell-door",12.41,6.12,12.41,-1.0,0.144,55.0),
            ("cromwell-end",52.84,14.4,47.41,-1.9,0.116,34.0)] {
            let p=origin+axis*x+outward*z, d=axis*(target-x)+outward*(depth-z)
            precondition(world.clear(p))
            camera.position=sc(world.survey.point(p,1.67))
            camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
            camera.camera!.fieldOfView=fov
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try png.write(to:URL(fileURLWithPath:"build/"+name+".png"))
        }
        for road in world.town.roads {
            guard let id=road.fittedFootway else {continue}
            let i:Int
            switch id {
            case 40745252:i=1
            case 40471638:i=2
            case 1120133309:i=0
            case 98145562:i=1
            case 98157797:i=3
            case 98030900:i=4
            default:continue
            }
            let p=road.points[i],dir=road.points[i+1]-p
            camera.position=sc(world.survey.point(p,1.67))
            camera.eulerAngles=sc(V(-0.109,atan2(-dir.x,-dir.y),0))
            camera.camera!.fieldOfView=61
            let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
            let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
            try png.write(to:URL(fileURLWithPath:"build/path-\(id).png"))
        }
        let drive=world.drivePlans[1038773717]!.runs[0]
        let approach=drive.b+drive.axis*6
        precondition(world.clear(approach))
        camera.position=sc(world.survey.point(approach,1.67))
        camera.eulerAngles=sc(V(0.13,atan2(drive.axis.x,drive.axis.y),0))
        camera.camera!.fieldOfView=58
        let reverseShot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:800),antialiasingMode:.multisampling4X)
        let reversePNG=NSBitmapImageRep(data:reverseShot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
        try reversePNG.write(to:URL(fileURLWithPath:"build/drive-high-street.png"))
        var walk=Pelican.approach(1), previousTick=0
        for (tick,label) in [(0,"idle"),(1,"wait"),(241,"amber"),(601,"stop"),(721,"walk"),(1441,"dark"),(1501,"flash"),(1921,"reset")] {
            for frame in previousTick..<tick {_=walk.advance(Run.step,Controls(fire:frame==0))}
            precondition(walk.crossing.tick==tick%1921)
            previousTick=tick
            equipment.apply(walk)
            hud.state=walk
            for (name,p,look,fov,pitch) in [
                ("post",Crossing.point(1.34,1.94),Crossing.post(1),44.0,0.0),
                ("road",Crossing.point(-1.0,-7.2),Crossing.post(-1),27.0,0.17)] {
                let d=look-p
                camera.position=sc(world.survey.point(p,1.67))
                camera.eulerAngles=sc(V(pitch,atan2(-d.x,-d.y),0))
                camera.camera!.fieldOfView=fov
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
                let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                try png.write(to:URL(fileURLWithPath:"build/pelican-"+name+"-"+label+".png"))
            }
            if tick==0 {
                camera.position=sc(walk.eye)
                camera.eulerAngles=sc(V(-0.15,walk.yaw,0))
                camera.camera!.fieldOfView=67
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
                try hud.snapshot(shot,"pelican-prompt")
            }
        }
        camera.camera!.fieldOfView=67; camera.eulerAngles.x=0
        gun.isHidden=false; drone.isHidden=false
        if CommandLine.arguments.contains("--replay") {try benchmark(renderer)}
        if CommandLine.arguments.contains("--profile") {
            var times=[Double]()
            for i in 0..<72 {
                autoreleasepool {
                    let p=spawn+(route.last!-spawn)*(Double(i)/72)
                    camera.position=sc(world.survey.point(p,1.67))
                    camera.eulerAngles.y=0.78
                    let start=CACurrentMediaTime()
                    _=renderer.daylightShot(atTime:Double(i+1)/60,with:CGSize(width:1280,height:720),antialiasingMode:.multisampling2X)
                    if i>=12 {times.append((CACurrentMediaTime()-start)*1000)}
                }
            }
            times.sort()
            print(String(format:"720p synchronous snapshots including readback (60 samples): median %.2f ms, p95 %.2f ms",times[30],times[56]))
        }
    }
    exit(0)
}

let app=NSApplication.shared
let profiling=CommandLine.arguments.contains("--live-profile"), quiet=profiling || CommandLine.arguments.contains("--time-opening")
app.setActivationPolicy(quiet ? .accessory:.regular)
let window=NSWindow(contentRect:NSRect(x:0,y:0,width:1200,height:720),styleMask:[.titled,.closable,.resizable,.miniaturizable],backing:.buffered,defer:false)
window.title="Thame • High Street"
window.contentMinSize=NSSize(width:800,height:540)
let game=Game(frame:window.contentView!.bounds,device:MTLCreateSystemDefaultDevice())
window.contentView=game; game.setup(profileMode:profiling); window.acceptsMouseMovedEvents=true
window.center(); window.makeFirstResponder(game)
NotificationCenter.default.addObserver(forName:NSWindow.didResignKeyNotification,object:window,queue:.main){_ in game.lostFocus()}
NotificationCenter.default.addObserver(forName:NSWindow.willCloseNotification,object:window,queue:.main){_ in game.shutdown();app.terminate(nil)}
if quiet {window.orderFrontRegardless()} else {window.makeKeyAndOrderFront(nil);app.activate(ignoringOtherApps:true)}
app.run()
