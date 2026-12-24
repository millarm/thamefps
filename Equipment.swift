import Cocoa
import SceneKit
import simd

@discardableResult
func part(_ g:SCNGeometry,_ at:V,_ tint:Int,_ parent:SCNNode,_ glow:Bool=false)->SCNNode {
    let m=SCNMaterial()
    m.diffuse.contents=color(tint)
    m.lightingModel = .blinn
    m.specular.contents=color(0x606871);m.shininess=0.46
    if glow {m.emission.contents=color(tint)}
    g.materials=[m]
    let n=SCNNode(geometry:g)
    n.position=sc(at);n.castsShadow=false
    parent.addChildNode(n)
    return n
}
@discardableResult
func box(_ size:V,_ pos:V,_ tint:Int,_ parent:SCNNode,_ glow:Bool=false)->SCNNode{
    let bevel=min(0.009,min(size.x,size.y,size.z)*0.22)
    let g=SCNBox(width:size.x,height:size.y,length:size.z,chamferRadius:bevel)
    g.chamferSegmentCount=3
    return part(g,pos,tint,parent,glow)
}
func tube(_ radius:Double,_ depth:Double,_ p:V,_ tint:Int,_ parent:SCNNode,_ lit:Bool=false)->SCNNode {
    let g=SCNCylinder(radius:radius,height:depth);g.radialSegmentCount=32
    let node=part(g,p,tint,parent,lit);node.eulerAngles.x = .pi/2
    return node
}

/// Use the same articulated pose when launching a pulse and drawing the
/// weapon. A physics step may never be displayed, even on a fast screen.
struct WeaponPose {
    static let unlatch=0.25, reseat=0.625
    static let scale=0.257, bore=V(0,-0.008,-0.481)
    let position:V, angles:V
    let cycle:Double, reach:Double, pull:Double, releaseButton:Double, sprint:Double, low:Double

    static func curve(_ cycle:Double,_ start:Double,_ end:Double)->Double {
        let x=min(1,max(0,(cycle-start)/(end-start)))
        return x*x*(3-2*x)
    }

    init(_ run:Run) {
        let zoom=run.zoom, hip=1-zoom
        let movement=min(1,length(run.velocity)/4.6)
        let up=sin(run.bob*2)*0.007*movement
        let cycle=1-run.reload/Run.recharge
        self.cycle=cycle
        func ramp(_ a:Double,_ b:Double)->Double {Self.curve(cycle,a,b)}
        reach=ramp(0,0.21)-ramp(0.69,0.985)
        releaseButton=ramp(0.21,Self.unlatch)-ramp(Self.reseat,0.68)
        pull=ramp(Self.unlatch,0.40)-ramp(0.49,Self.reseat)
        let cant=ramp(0,0.32)-ramp(0.66,1)
        low=run.obstruction*(1-cant)*(1-zoom)
        sprint=run.sprinting*hip*(1-cant)*(1-low)
        let breath=sin(run.elapsed*1.72)*0.0016*hip
        position=V(0.157*hip+sin(run.bob)*movement*hip*0.009-0.041*cant-0.043*sprint-0.048*low,
                             -0.078-0.089*hip+up*hip+breath+0.078*cant-0.033*sprint-0.034*low,
                             -0.437+run.kick*0.038-0.07*cant+0.045*low)
        angles=V(run.kick*0.054+0.026*hip+0.155*cant-0.117*sprint-0.34*low,
                                hip*0.105+0.14*cant+0.25*sprint+0.47*low,
                                -cant*0.89-up*2*hip+0.17*sprint+0.19*low)
    }

    func launch(_ eye:V,_ ahead:V,_ right:V)->V {
        let pitch=simd_quatd(angle:angles.x,axis:V(1,0,0))
        let yaw=simd_quatd(angle:angles.y,axis:V(0,1,0))
        let roll=simd_quatd(angle:angles.z,axis:V(0,0,1))
        // Match the SceneKit Euler order used by weapon.eulerAngles.
        let local=(position+(roll*yaw*pitch).act(Self.bore))*Self.scale
        return eye+right*local.x+cross(right,ahead)*local.y-ahead*local.z
    }
}

final class Equipment {
    let pane=SCNNode()
    private var gauge:SCNMaterial!, cellDisplay:SCNMaterial!
    private(set) var displayedCharge = -1
    let weapon=SCNNode(), drone=SCNNode(), muzzle=SCNNode(), lens=SCNNode()
    let breakup=BreakupDisplay()
    let marks=MarkDisplay()
    let button=SCNNode()
    let sparks=SCNNode(), battery=SCNNode(), slide=SCNNode()
    let hands:Hands
    let viewModel=SCNNode(), dust=SCNNode(), outgoing=SCNNode(), incoming=SCNNode()
    let shields=[SCNNode(),SCNNode()]
    let rotors=[SCNNode(),SCNNode()]
    var cells=[SCNNode]()
    private var fragments=[[SCNMaterial]]()
    private var lastFinish:SurfaceKind?
    private let contactGlow=SCNNode(), tip=SCNNode(), flare=SCNNode()
    private var glows=[SCNMaterial]()
    private var pulseReceivers=[SCNMaterial]()
    private var spillActive=false
    private let corona=SCNNode()
    let ink=0x141b24, steel=0x485763, ivory=0xd4cbb5, amber=0xe47c2b, cyan=0x45ddff
    init(_ camera:SCNNode,_ scene:SCNScene) {
        hands=Hands(weapon)
        // Preserve the projection while keeping the first-person model inside
        // the walk collision radius, even with the muzzle against a wall.
        camera.addChildNode(viewModel);viewModel.addChildNode(weapon)
        viewModel.scale=sc(V(repeating:WeaponPose.scale))
        for (beam,tint) in [(outgoing,0x77ecff),(incoming,0xff6828)] {
            scene.rootNode.addChildNode(beam)
            let core=SCNCylinder(radius:1,height:1)
            core.radialSegmentCount=8
            part(core,.zero,tint,beam,true)
            let halo=part(SCNCylinder(radius:beam===outgoing ? 2.2:2.8,height:1),.zero,tint,beam,true)
            halo.geometry!.firstMaterial!.transparency=0.19
            halo.geometry!.firstMaterial!.blendMode = .add
            halo.geometry!.firstMaterial!.writesToDepthBuffer=false
        }
        // The soft centre of a pulse billboards independently from the
        // physical fragments. Bake one alpha falloff at startup.
        let space=CGColorSpaceCreateDeviceRGB()
        let ctx=CGContext(data:nil,width:128,height:128,bitsPerComponent:8,bytesPerRow:512,
                          space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        let ramp=CGGradient(colorsSpace:space,colors:[1.0,0.72,0.28,0.08,0.0].map {
            NSColor(srgbRed:1,green:1,blue:1,alpha:$0).cgColor
        } as CFArray,locations:[0,0.16,0.41,0.7,1])!
        let centre=CGPoint(x:64,y:64)
        ctx.drawRadialGradient(ramp,startCenter:centre,startRadius:0,endCenter:centre,endRadius:64,options:[])
        let falloff=ctx.makeImage()!
        scene.rootNode.addChildNode(tip)
        scene.rootNode.addChildNode(flare)
        part(SCNSphere(radius:0.069),.zero,0xffc763,tip,true)
        let plasma=SCNMaterial()
        plasma.lightingModel = .constant
        plasma.diffuse.contents=falloff
        plasma.multiply.contents=color(0xff6424)
        plasma.blendMode = .add
        plasma.writesToDepthBuffer=false
        flare.geometry=SCNPlane(width:1,height:1)
        flare.geometry!.firstMaterial=plasma
        flare.constraints=[SCNBillboardConstraint()]
        flare.castsShadow=false
        flare.renderingOrder=5
        contactGlow.geometry=SCNPlane(width:1,height:1)
        contactGlow.constraints=[SCNBillboardConstraint()]
        contactGlow.castsShadow=false
        contactGlow.renderingOrder=5
        scene.rootNode.addChildNode(contactGlow)
        for kind in SurfaceKind.allCases {
            let glow=SCNMaterial()
            glow.lightingModel = .constant
            glow.diffuse.contents=falloff
            glow.multiply.contents=color(kind == .metal ? 0xffaa44:kind.debris.1)
            glow.blendMode = kind == .metal || kind == .glass ? .add:.alpha
            glow.writesToDepthBuffer=false
            glows.append(glow)
            let (a,b,_,_)=kind.debris
            fragments.append([a,b].map { tint in
                let m=SCNMaterial()
                m.diffuse.contents=color(tint)
                m.lightingModel = .blinn
                if kind == .metal || kind == .glass {m.emission.contents=color(tint)}
                return m
            })
        }
        scene.rootNode.addChildNode(dust)
        for i in 0..<18 {
            box(V(0.009,0.048,0.009),.zero,i%3==0 ? 0xf2ffe7:0x65d4ef,dust,true)
        }
        weapon.addChildNode(battery);weapon.addChildNode(slide)
        scene.rootNode.addChildNode(drone)
        box(V(0.076,0.081,0.315),V(0,-0.01,-0.015),ink,weapon)
        box(V(0.063,0.052,0.186),V(0,-0.012,0.144),0x303a44,weapon)
        box(V(0.055,0.146,0.082),V(0,-0.101,0.049),ink,weapon).eulerAngles.x = -0.22
        box(V(0.067,0.126,0.078),V(0,-0.105,-0.106),steel,battery).eulerAngles.x=0.17
        box(V(0.074,0.022,0.09),V(0,-0.168,-0.119),ink,battery).eulerAngles.x=0.17
        // The pad presses the tops of the ribs. Leave room inside the
        // bezel for the full travel, including on the reseating stroke.
        battery.addChildNode(button)
        button.eulerAngles.x=0.17
        let face=SupportThumb.button(0)
        box(V(0.006,0.036,0.034),V(-0.035,face.y,face.z),ink,battery).eulerAngles.x=0.17
        box(V(0.008,0.028,0.026),V(0.005,0,0),amber,button)
        for j in -2...2 {
            box(V(0.002,0.019,0.0025),V(0.001,0,Double(j)*0.0044),0xffad52,button)
        }
        rigidGroup(button)
        for j in 0..<4 {
            let y=Double(j)*0.014
            box(V(0.072,0.006,0.082),V(0,-0.056-y,-0.098-y*0.17),ink,battery).eulerAngles.x=0.17
        }
        box(V(0.029,0.011,0.063),V(0,-0.081,-0.027),steel,weapon)
        box(V(0.03,0.04,0.011),V(0,-0.066,-0.051),steel,weapon)
        weapon.addChildNode(hands.index.lever)
        box(V(0.012,0.023,0.009),V(0,-0.0115,0),amber,hands.index.lever)
        _=tube(0.034,0.286,V(0,-0.008,-0.289),steel,weapon)
        _=tube(0.036,0.079,V(0,-0.008,-0.425),ink,weapon)
        for j in 0..<4 {
            _=tube(0.0367,0.007,V(0,-0.008,-0.393-Double(j)*0.017),j==1 ? amber:steel,weapon)
        }
        for s in [-1.0,1.0] {
            box(V(0.022,0.066,0.203),V(s*0.036,-0.003,-0.047),ivory,weapon)
            box(V(0.019,0.047,0.186),V(s*0.031,0.003,-0.259),0x303d48,weapon)
            for i in 0..<6 {
                box(V(0.004,0.029,0.012),V(s*0.042,0.004,-0.207-Double(i)*0.021),ink,weapon).eulerAngles.x=0.34
            }
            box(V(0.006,0.018,0.14),V(s*0.047,-0.006,-0.065),ink,weapon)
            for i in 0..<6 {
                let x=box(V(0.004,0.007,0.015),V(s*0.05,-0.005,-0.012-Double(i)*0.021),cyan,weapon,true)
                cells.append(x)
            }

        }
        box(V(0.059,0.017,0.33),V(0,0.031,-0.056),steel,weapon)
        for i in 0..<13 {
            box(V(0.052,0.009,0.011),V(0,0.041,-0.09-Double(i)*0.017),ink,weapon)
        }
        box(V(0.066,0.02,0.092),V(0,0.046,0.014),ink,weapon)
        for s in [-1.0,1.0] {
            box(V(0.009,0.052,0.048),V(s*0.029,0.078,0.014),steel,weapon)
        }
        box(V(0.064,0.009,0.048),V(0,0.104,0.014),ink,weapon)
        box(V(0.04,0.004,0.014),V(0,0.039,0.099),ink,weapon)
        // Rear housing, latch, optical adjustment turrets and recessed rail.
        box(V(0.071,0.025,0.135),V(0,0.017,0.164),0x212a32,weapon)
        box(V(0.046,0.006,0.104),V(0,0.031,0.175),ink,weapon)
        for i in 0..<6 {
            for s in [-1.0,1.0] {
                box(V(0.015,0.004,0.004),V(s*0.014,0.035,0.133+Double(i)*0.015),steel,weapon)
            }
        }
        for s in [-1.0,1.0] {
            let knob=tube(0.012,0.014,V(s*0.037,0.067,0.009),ink,weapon)
            knob.eulerAngles.y = .pi/2
            let cap=tube(0.008,0.003,V(s*0.045,0.067,0.009),steel,weapon)
            cap.eulerAngles.y = .pi/2
            box(V(0.004,0.024,0.105),V(s*0.039,-0.01,0.087),steel,weapon)
            box(V(0.009,0.014,0.088),V(s*0.04,-0.01,0.082),ink,slide)
            for i in 0..<4 {
                box(V(0.004,0.016,0.004),V(s*0.045,-0.009,0.092+Double(i)*0.008),0x65727a,slide)
            }
        }
        box(V(0.064,0.007,0.021),V(0,0.107,0.012),steel,weapon)
        casework()
        sightHardware()
        finishReceiver()
        weapon.addChildNode(muzzle); muzzle.position=sc(WeaponPose.bore)
        part(SCNSphere(radius:0.038),.zero,0x93f6ff,muzzle,true).scale=SCNVector3(1,1,2.4)
        for i in 0..<5 {
            let beam=box(V(0.008,0.122,0.012),.zero,cyan,muzzle,true)
            beam.eulerAngles.z=Double(i)*Double.pi/5
        }
        muzzle.isHidden=true
        box(V(0.66,0.44,0.51),.zero,ink,drone)
        box(V(0.54,0.12,0.48),V(0,0.22,0),ivory,drone)
        _=tube(0.24,0.18,V(0,0,0.235),steel,drone)
        _=tube(0.21,0.17,V(0,0,0.26),ink,drone)
        drone.addChildNode(lens)
        lens.position=sc(V(0,0,0.33))
        part(SCNSphere(radius:0.163),.zero,0xff521a,lens,true)
        for (i,s) in [-1.0,1.0].enumerated() {
            box(V(0.48,0.108,0.15),V(0.46*s,0,0),steel,drone)
            box(V(0.30,0.075,0.17),V(0.42*s,0.074,0),amber,drone)
            let rotor=rotors[i]
            drone.addChildNode(rotor)
            rotor.position=sc(V(0.79*s,0.08,0))
            part(SCNTorus(ringRadius:0.326,pipeRadius:0.041),V(0.79*s,0.08,0),ink,drone)
            part(SCNTorus(ringRadius:0.331,pipeRadius:0.012),V(0.79*s,0.102,0),amber,drone,true)
            for j in 0..<3 {
                box(V(0.58,0.014,0.054),.zero,steel,rotor).eulerAngles.y=Double(j)*Double.pi/3
            }
            part(SCNCylinder(radius:0.085,height:0.15),.zero,ink,rotor)
            box(V(0.064,0.2,0.079),V(s*0.22,-0.25,0),steel,drone).eulerAngles.z=s*0.34
        }
        scene.rootNode.addChildNode(sparks)
        for i in 0..<32 {
            let chip=box(V(0.021,0.12,0.021),.zero,i%3==0 ? 0xfff0ac:0xff7629,sparks,true)
            chip.eulerAngles=sc(V(sin(Double(i)*3.7),0,Double(i)*2.39996))
        }
        breakup.install(self,scene,falloff)
        world.sunlight.moving.capture(drone,[lens]+rotors)
        rigidGroup(weapon,excluding:cells+[hands.index.lever,hands.left,hands.right,hands.firing,hands.support])
        for node in [drone,battery,slide,muzzle]+rotors {rigidGroup(node)}
        // Flattened clones expose their batched materials after commit.
        SCNTransaction.flush()
        pulseReceivers=world.sunlight.lightEquipment(weapon,spill:true)
        // The front sight eclipses the flash. Use a smooth tail in linear
        // light, where even a small alpha step shows up inside a dark arch.
        ctx.clear(CGRect(x:0,y:0,width:128,height:128))
        let stops=(0...32).map { CGFloat($0)/32 }
        let coronaRamp=CGGradient(colorsSpace:space,colors:stops.map { r in
            let a=pow(1-r*r,4)
            return NSColor(srgbRed:1,green:1,blue:1,alpha:a).cgColor
        } as CFArray,locations:stops)!
        ctx.drawRadialGradient(coronaRamp,startCenter:centre,startRadius:0,endCenter:centre,endRadius:64,options:[])
        let fringe=SCNMaterial()
        fringe.lightingModel = .constant
        fringe.diffuse.contents=ctx.makeImage()!
        fringe.multiply.contents=color(0x54dcff)
        fringe.blendMode = .add
        fringe.writesToDepthBuffer=false
        corona.geometry=SCNPlane(width:0.31,height:0.31)
        corona.geometry!.firstMaterial=fringe
        corona.castsShadow=false
        corona.renderingOrder=5
        muzzle.addChildNode(corona)
        installPane()
        installGauge()
        installCellDisplay()
        world.sunlight.lightEquipment(drone)
        // Emissive indicators have no solid surface or shadow. Each cracked
        // armour layer extinguishes one ring around the exposed central lens.
        for (i,pivot) in shields.enumerated() {
            drone.addChildNode(pivot)
            let ring=SCNTorus(ringRadius:0.226+CGFloat(i)*0.064,pipeRadius:0.021)
            part(ring,V(0,0,0.354),cyan,pivot,true).eulerAngles.x = .pi/2
        }
        apply(Run())
    }
    // Keep the side plates, rail and captive fasteners in the same rigid
    // batch as the receiver. The separate cell and slide move during cycling.
    private func casework() {
        let graphite=0x29343e, rim=0x667581, recess=0x0b1219
        for sign in [-1.0,1.0] {
            func strip(_ y:Double,_ z:Double,_ height:Double,_ length:Double,_ tint:Int,
                       _ angle:Double=0,_ depth:Double=0.0473) {
                box(V(0.0012,height,length),V(sign*depth,y,z),tint,weapon).eulerAngles.x=angle
            }
            // Inlaid stripes and a broken outline around the charge windows.
            strip(0.019,-0.052,0.0017,0.131,graphite)
            strip(0.014,-0.079,0.003,0.079,amber)
            strip(-0.02,-0.062,0.0017,0.143,graphite)
            for i in 0..<3 {
                strip(0.012,0.006-Double(i)*0.008,0.009,0.0045,graphite,-0.45)
            }
            for z in [0.039,-0.134] {
                for y in [0.017,-0.023] {
                    let head=tube(0.0041,0.0024,V(sign*0.0476,y,z),graphite,weapon)
                    head.eulerAngles=sc(V(0,0,Double.pi/2))
                    let slot=tube(0.0023,0.0012,V(sign*0.049,y,z),recess,weapon)
                    slot.eulerAngles=sc(V(0,0,Double.pi/2))
                    (slot.geometry as! SCNCylinder).radialSegmentCount=6
                }
            }
            // A recessed thumb channel and toothed slider, seen during reload.
            strip(0.015,0.127,0.016,0.126,recess,0,0.0359)
            strip(0.015,0.127,0.003,0.113,rim,0,0.0366)
            let x=sign*0.037
            box(V(0.004,0.014,0.043),V(x,0.015,0.104),graphite,slide)
            for i in 0..<5 {
                box(V(0.0024,0.011,0.0028),V(sign*0.0394,0.015,0.089+Double(i)*0.0075),i==0 ? amber:steel,slide).eulerAngles.x = -0.31
            }
            // Split rail with retaining grooves and countersunk end stops.
            box(V(0.004,0.002,0.082),V(sign*0.018,0.0346,0.171),graphite,weapon)
            for z in [0.118,0.218] {
                for (radius,y,tint) in [(0.0039,0.0301,recess),(0.0029,0.0308,rim),(0.0016,0.0314,ink)] {
                    let head=tube(radius,0.001,V(sign*0.028,y,z),tint,weapon)
                    head.eulerAngles = SCNVector3Zero
                    (head.geometry as! SCNCylinder).radialSegmentCount=12
                }
            }
            for i in 0..<5 {
                box(V(0.0018,0.001,0.007),V(sign*0.027,0.0301,0.14+Double(i)*0.013),i==0 ? amber:rim,weapon)
            }
            for k in 0..<5 where sign>0 || k<2 {
                let t=Double(k)*0.009
                let grip=box(V(0.0024,0.023,0.004),V(sign*0.0336,-0.13,-0.094-t),graphite,battery)
                grip.eulerAngles.x=0.17
            }
        }
        // Centre slot interrupts each of the transverse fins.
        box(V(0.012,0.003,0.094),V(0,0.034,0.17),recess,weapon)
        for i in 0..<3 {
            box(V(0.005,0.001,0.002),V(0,0.036,0.154+Double(i)*0.015),i==1 ? amber:rim,weapon)
        }
    }

    private func installCellDisplay() {
        // A single, cell-local 3 × 4 display. Segment order agrees on
        // both sides and stays locked to the case as the hand pulls it out.
        let cover=box(V(0.069,0.043,0.076),V(0,-0.077,-0.1016),cyan,battery,true)
        cover.eulerAngles.x=0.17
        let m=cover.geometry!.firstMaterial!
        m.lightingModel = .constant
        m.shaderModifiers=[.fragment:"""
        #pragma arguments
        float remaining;
        #pragma body
        float3 p=(scn_node.inverseModelViewTransform*float4(_surface.position,1)).xyz;
        float2 uv=clamp(float2(2.0-p.z/0.019,1.5+p.y/0.014),float2(0.001),float2(3.999,2.999));
        float slot=floor(uv.x)+4.0*floor(uv.y);
        float edge=min(fract(uv.x),1.0-fract(uv.x));
        float w=clamp(fwidth(uv.x)*0.55,0.008,0.09);
        float mask=smoothstep(0.048-w,0.048+w,edge);
        float3 lamp=slot<remaining ? float3(0.038,0.86,1.0):float3(0.023,0.084,0.109);
        _output.color=float4(mix(float3(0.007,0.014,0.023),lamp,mask),1);
        """]
        cellDisplay=m
    }

    // All solids below are merged with the receiver. The clear pane is
    // installed separately after batching so it keeps its own depth state.
    private func sightHardware() {
        let graphite=0x29343e, rim=0x667581, recess=0x0b1219
        func screw(_ x:Double,_ y:Double,_ z:Double,_ r:Double) {
            _=tube(r,0.0016,V(x,y,z),recess,weapon)
            _=tube(r*0.81,0.0012,V(x,y,z+0.0011),rim,weapon)
            let socket=tube(r*0.46,0.0006,V(x,y,z+0.0017),recess,weapon)
            (socket.geometry as! SCNCylinder).radialSegmentCount=6
        }
        for s in [-1.0,1.0] {
            // Retaining strips and mitred corners around the lens.
            box(V(0.0026,0.044,0.008),V(s*0.024,0.078,0.03),graphite,weapon)
            for t in [-1.0,1.0] {
                let clip=box(V(0.012,0.005,0.009),V(s*0.021,0.078+t*0.019,0.03),graphite,weapon)
                clip.eulerAngles.z = -s*t*Double.pi/4
                screw(s*0.0286,0.078+t*0.018,0.038,0.0021)
            }
            box(V(0.0062,0.023,0.003),V(s*0.029,0.076,0.039),recess,weapon)
            for i in 0..<3 {
                box(V(0.0024,0.0045,0.0016),V(s*0.029,0.07+Double(i)*0.006,0.041),amber,weapon,true)
            }
            // Fine flutes on each exposed adjustment wheel.
            for i in 0..<24 {
                let a=Double(i)*Double.pi/12
                let ridge=box(V(0.011,0.0014,0.0016),V(s*0.037,0.067+0.012*cos(a),0.009+0.012*sin(a)),graphite,weapon)
                ridge.eulerAngles.x=a
            }
            screw(s*0.019,0.046,0.061,0.0037)
            box(V(0.002,0.002,0.09),V(s*0.024,0.03,0.177),rim,weapon)
            // Stepped rear cover and side fasteners.
            box(V(0.006,0.019,0.006),V(s*0.029,0.016,0.231),graphite,weapon)
            screw(s*0.029,0.02,0.234,0.0023)
        }
        box(V(0.046,0.0028,0.009),V(0,0.0988,0.03),graphite,weapon)
        box(V(0.046,0.0028,0.009),V(0,0.0568,0.03),graphite,weapon)
        box(V(0.05,0.018,0.007),V(0,0.016,0.232),recess,weapon)
        for j in 0..<3 {
            box(V(0.041,0.0016,0.003),V(0,0.011+Double(j)*0.0045,0.236),steel,weapon)
        }
        // Recessed emitter on the sight base.
        box(V(0.023,0.008,0.003),V(0,0.046,0.061),graphite,weapon)
        box(V(0.016,0.0045,0.002),V(0,0.046,0.063),recess,weapon)
        box(V(0.007,0.0014,0.0012),V(0,0.046,0.064),cyan,weapon,true)
    }

    // One draw for twelve lamps. Use sight-local millimetres on every face
    // of the bevelled strip to keep the segments continuous around its lip.
    private func installGauge() {
        let bar=box(V(0.036,0.005,0.01),V(0,0.042,0.099),amber,weapon,true)
        let m=bar.geometry!.firstMaterial!
        m.lightingModel = .constant
        m.shaderModifiers=[.fragment:"""
        #pragma arguments
        float remaining;
        #pragma body
        float x=(scn_node.inverseModelViewTransform*float4(_surface.position,1)).x;
        float slot=clamp(x/0.003+6.0,0.001,11.999);
        float edge=min(fract(slot),1.0-fract(slot));
        float w=clamp(0.5*fwidth(slot),0.015,0.13);
        float mask=smoothstep(0.105-w,0.105+w,edge);
        float3 led=remaining<=3.0 ? float3(1,0.065,0.015):float3(1,0.31,0.035);
        float3 lit=slot<remaining ? led:float3(0.058,0.048,0.037);
        _output.color=float4(mix(float3(0.006,0.011,0.017),lit,mask),1);
        """]
        gauge=m
    }

    private func installPane() {
        let g=SCNPlane(width:0.049,height:0.044)
        let m=SCNMaterial()
        m.lightingModel = .constant
        m.writesToDepthBuffer=false
        m.blendMode = .alpha
        m.shaderModifiers=[.fragment:"""
        #pragma transparent
        #pragma body
        float2 uv=_surface.diffuseTexcoord*2.0-1.0;
        float3 ray=normalize(_surface.position);
        float3 n=normalize(_surface.normal);
        float oblique=1.0-saturate(-dot(ray,n));
        float3 reflected=(scn_frame.inverseViewTransform*float4(reflect(ray,n),0.0)).xyz;
        float sky=smoothstep(-0.15,0.18,reflected.y);
        float rim=smoothstep(0.45,1.05,max(abs(uv.x),abs(uv.y)));
        float glint=smoothstep(0.60,0.9,uv.x*0.38-uv.y+ray.x);
        float3 coat=mix(float3(0.016,0.067,0.099),float3(0.12,0.37,0.49),sky);
        coat+=glint*float3(0.29,0.35,0.34);
        float alpha=0.045+rim*0.16+glint*0.095+min(0.28,oblique*1.6);
        _output.color=float4(coat*alpha,alpha);
        """]
        g.materials=[m]
        pane.geometry=g
        pane.position=sc(V(0,0.078,0.026))
        pane.castsShadow=false
        weapon.addChildNode(pane)
    }

    // Object-space grain stays attached through recoil and recharge.
    private func finishReceiver() {
        var finished=0
        for node in weapon.childNodes {
            guard let m=node.geometry?.firstMaterial, m.shaderModifiers?.isEmpty != false else {continue}
            if let tint=m.emission.contents as? NSColor, tint.usingColorSpace(.sRGB)?.brightnessComponent ?? 0 > 0 {continue}
            finished+=1
            m.shaderModifiers=[.surface:"""
            #pragma body
            float3 q=(scn_node.inverseModelViewTransform*float4(_surface.position,1)).xyz;
            float3 N=normalize(_surface.normal);
            float3 localNormal=normalize((scn_node.inverseModelViewTransform*float4(N,0)).xyz);
            float bevel=saturate((1.0-max(max(abs(localNormal.x),abs(localNormal.y)),abs(localNormal.z)))*6.0);
            float3 cell=fract(floor(q*1150.0)*float3(0.1031,0.1030,0.0973));
            cell+=dot(cell,cell.yxz+33.33);
            float grain=fract((cell.x+cell.y)*cell.z)-0.5;
            grain*=1.0-smoothstep(0.65,1.8,length(fwidth(q))*1150.0);
            float3 R=(scn_frame.inverseViewTransform*float4(reflect(normalize(_surface.position),N),0)).xyz;
            float sky=smoothstep(-0.12,0.4,R.y);
            float fresnel=pow(1.0-saturate(dot(-normalize(_surface.position),N)),3.0);
            float metal=1.0-smoothstep(0.26,0.45,_surface.diffuse.r);
            float edge=0.022*bevel+0.033*fresnel+0.004;
            _surface.diffuse.rgb*=1.0+grain*0.23;
            _surface.diffuse.rgb+=metal*edge*(0.5+sky+grain*0.45)*float3(0.78,0.9,1.0);
            _surface.specular.rgb*=0.52+bevel*0.45+grain*0.31;
            """]
        }
        precondition(finished>80)
    }

    func ray(_ node:SCNNode,_ a:V,_ b:V,_ radius:Double) {
        let span=b-a
        node.isHidden=radius<=0 || length_squared(span)<1e-8
        guard !node.isHidden else {return}
        node.position=sc((a+b)*0.5)
        node.simdOrientation=simd_quatf(from:SIMD3<Float>(0,1,0),to:normalize(SIMD3<Float>(span)))
        node.scale=sc(V(radius,length(span),radius))
    }
    func effects(_ run:Run) {
        // The luminous trace thins and recedes along the original line.
        // Leave the first-person flash attached to the recoiling barrel.
        let traceAge=1-run.flash/Run.flashDuration
        // The near end must clear even a sprinting camera. Retreat in
        // metres so distant hits retain a visible trail at the next refresh.
        let line=run.beamEnd-run.beamStart
        let travel=Run.flashDuration*traceAge*(8+10*traceAge)
        let tail=run.beamStart+line*min(1,travel/max(0.001,length(line)))
        ray(outgoing,tail,run.beamEnd,run.exploring ? 0:0.0016*sqrt(1-traceAge))
        let active = !run.exploring && run.result == .playing
        tip.isHidden = !active || run.incoming==nil
        if active,let bolt=run.incoming {
            let travel=bolt.travel(run.elapsed)
            let head=bolt.point(travel)
            ray(incoming,bolt.point(max(0,travel-1.65)),head,0.033)
            tip.position=sc(head)
            flare.position=sc(head)
            flare.isHidden=false
            flare.opacity=1
            flare.scale=sc(V(repeating:0.68))
        } else {
            incoming.isHidden=true
            flare.isHidden = !active || run.splashTime<=0
            if !flare.isHidden {
                let fade=run.splashTime/0.13
                flare.position=sc(run.splash)
                flare.opacity=fade
                flare.scale=sc(V(repeating:1.55-fade))
            }
        }
        dust.isHidden=run.exploring || run.scatter<=0
        contactGlow.isHidden=dust.isHidden
        guard !dust.isHidden, let strike=run.surfaceHit else {return}
        if lastFinish != strike.material {
            for (i,spark) in dust.childNodes.enumerated() {
                spark.geometry?.firstMaterial=fragments[strike.material.rawValue][i%2]
            }
            contactGlow.geometry?.firstMaterial=glows[strike.material.rawValue]
            lastFinish=strike.material
        }
        let (_,_,shape,launch)=strike.material.debris
        let size=min(2.6,max(1,distance(run.eye,strike.point)*0.245))
        dust.position=sc(strike.point)
        let n=strike.normal, age=0.145-run.scatter
        let hot=strike.material == .metal || strike.material == .glass
        let life=run.scatter/0.145
        let diameter=(hot ? 0.39:0.21)+age*(hot ? 0.34:2.48)
        contactGlow.position=sc(strike.point+n*(0.039+age*0.49)+V(0,age*0.32,0))
        contactGlow.scale=sc(V(repeating:diameter*size))
        contactGlow.opacity=hot ? life*life:0.79*life
        let u=normalize(cross(n,abs(n.y)>0.88 ? V(1,0,0):V(0,1,0))),w=cross(n,u)
        for (i,spark) in dust.childNodes.enumerated() {
            let a=Double(i)*2.39996
            let speed=launch*(2.2+Double((i*7)%11)*0.47)
            let dir=normalize(n*(0.39+0.12*Double(i%5))+u*cos(a)+w*sin(a))
            spark.position=sc(dir*((age+0.007)*speed)-V(0,4.9*age*age,0))
            let velocity=dir*speed-V(0,9.8*age,0)
            spark.simdOrientation=simd_quatf(from:SIMD3<Float>(0,1,0),to:SIMD3<Float>(normalize(velocity)))
            let tail=hot ? min(2.35,0.54+length(velocity)*0.27):1.0
            let scale=shape*(size*sqrt(life)*(1.36+Double(i%3)*0.19))
            spark.scale=sc(V(scale.x,scale.y*tail,scale.z))
        }
    }
    /// The pose on display, for the light and sparks drawn after the scene.
    private(set) var shown=Run()
    func apply(_ run:Run) {
        shown=run
        crossingLights.display(run.crossing)
        breakup.display(run)
        marks.display(run)
        sparks.isHidden=run.impact<=0 || run.exploring
        if !sparks.isHidden {
            sparks.position=sc(run.hitPoint)
            let time=0.19-run.impact
            for (i,spark) in sparks.childNodes.enumerated(){
                let a=Double(i)*2.39996
                let speed=3+Double(i%8)*0.66
                let r=(time+0.026)*speed
                spark.position=sc(V(-sin(a)*r,cos(a)*r-4.9*time*time,sin(a*3.1)*r))
                spark.scale=sc(V(repeating:1.75*run.impact/0.19))
            }
        }
        let pose=WeaponPose(run)
        weapon.isHidden=run.exploring
        weapon.position=sc(pose.position)
        weapon.eulerAngles=sc(pose.angles)
        let pull=pose.pull, reach=pose.reach
        let sprint=pose.sprint, low=pose.low
        func ramp(_ a:Double,_ b:Double)->Double {WeaponPose.curve(pose.cycle,a,b)}
        battery.position=sc(V(0,-0.066*pull,-0.011*pull))
        slide.position=sc(V(0,0,run.kick*0.036+pull*0.017))
        button.position=sc(SupportThumb.button(pose.releaseButton))
        hands.pose(weapon,reach,pull,pose.releaseButton)
        // Drive the stroke from a confirmed pulse, never a blocked input.
        let recovery=min(1,max(0,(run.cooldown-0.055)/0.07))
        let press=recovery*recovery*(3-2*recovery)
        let indexed=max(sprint,low,ramp(0,0.16)-ramp(0.82,1))
        hands.index.apply(press,indexed*(1-press))
        muzzle.isHidden=run.flash<=0 || run.exploring
        if !muzzle.isHidden {
            // Keep the rays below the aiming dot, including peak recoil.
            let radius=sqrt(run.flash/Run.flashDuration)*(1-0.60*run.zoom)
            muzzle.scale=sc(V(repeating:radius))
        }
        // Update only during a pulse and once on its trailing edge. The
        // world-space tracer remains independent of the recoiling weapon.
        if !muzzle.isHidden || spillActive {
            spillActive = !muzzle.isHidden
            let bore=muzzle.convertPosition(SCNVector3Zero,to:viewModel.parent)
            let power=spillActive ? run.flash/Run.flashDuration:0
            corona.opacity=power*0.68*(1-run.zoom)
            let light=NSValue(scnVector4:SCNVector4(bore.x,bore.y,bore.z,power))
            for receiver in pulseReceivers {receiver.setValue(light,forKey:"pulseLight")}
        }
        effects(run)
        let charge=run.reload>0 ? Int(ramp(0.40,0.68)*12):run.ammo
        if charge != displayedCharge {
            gauge.setValue(NSNumber(value:Float(charge)),forKey:"remaining")
            cellDisplay.setValue(NSNumber(value:Float(charge)),forKey:"remaining")
            displayedCharge=charge
        }
        for (i,node) in cells.enumerated() {node.isHidden=(i%6)*2>=charge}
        drone.isHidden=run.exploring || run.result == .clear
        for (i,pivot) in shields.enumerated() {pivot.isHidden=run.core<=i+1}
        let t=run.target, eye=run.eye
        drone.position=sc(t)
        drone.eulerAngles=sc(V(0.04*sin(run.elapsed*4),atan2(eye.x-t.x,eye.z-t.z),0.11*cos(run.elapsed*1.65)))
        let size=run.damageWarning ? 1.4+0.24*sin(run.elapsed*36):1
        lens.scale=sc(V(repeating:size))
        rotors[0].eulerAngles.y=run.elapsed*48; rotors[1].eulerAngles.y = -run.elapsed*48
    }
}

/// Combine rigid pieces with identical finishes. Keep pivots, lights and
/// dynamic parts separate to preserve their local transforms and visibility.
func rigidGroup(_ root:SCNNode, excluding:[SCNNode]=[]) {
    let parts=SCNNode()
    var finishes=[String:SCNMaterial]()
    for child in root.childNodes {
        guard !excluding.contains(child),let geometry=child.geometry,
              let finish=geometry.firstMaterial else {continue}
        let key=[finish.diffuse.contents,finish.specular.contents,finish.emission.contents].map{String(describing:$0)}.joined(separator:"/") + String(describing:finish.shaderModifiers)
        if let m=finishes[key] {geometry.materials=[m]} else {finishes[key]=finish}
        child.removeFromParentNode()
        parts.addChildNode(child)
    }
    guard !parts.childNodes.isEmpty else {return}
    let merged=parts.flattenedClone()
    merged.castsShadow=false
    root.addChildNode(merged)
}

private func checkTracers() {
    let saved=camera.transform
    defer {camera.transform=saved; equipment.apply(Run())}
    var maximum=0.0, samples=0
    for level in 0...6 {
        var run=Run()
        run.pitch = -0.21
        run.zoom=Double(level)/6
        run.sprinting=1-run.zoom
        run.velocity=run.forward*4.3
        run.bob=Double(level)*0.7
        run.obstruction=0.15
        _=run.advance(Run.step,Controls(fire:true))
        precondition(run.shots==1)
        camera.position=sc(run.eye)
        camera.eulerAngles=sc(V(run.pitch,run.yaw,0))
        equipment.apply(run)
        let actual=equipment.muzzle.worldPosition
        maximum=max(maximum,distance(run.beamStart,V(actual.x,actual.y,actual.z)))
        let line=normalize(run.beamEnd-run.beamStart)
        var lengthLeft=Double.infinity
        for frame in 0...14 {
            let pose=run.view(Controls())
            camera.position=sc(pose.eye)
            camera.eulerAngles=sc(V(pose.pitch,pose.yaw,0))
            equipment.apply(pose)
            let beam=equipment.outgoing
            if pose.flash>0 {
                precondition(!beam.isHidden && !equipment.muzzle.isHidden)
                let a=beam.convertPosition(SCNVector3(0,-0.5,0),to:nil)
                let b=beam.convertPosition(SCNVector3(0,0.5,0),to:nil)
                let tail=V(a.x,a.y,a.z), end=V(b.x,b.y,b.z)
                precondition(distance(run.beamEnd,end)<0.0001)
                precondition(length(cross(tail-run.beamStart,line))<0.0001)
                precondition(distance(tail,end)<lengthLeft)
                lengthLeft=distance(tail,end)
                samples+=1
            } else {
                precondition(beam.isHidden && equipment.muzzle.isHidden)
            }
            run.turn(P(frame<7 ? 0.06 : -0.09,0.015))
            _=run.advance(Run.step/2,Controls(move:P(1,0)))
        }
    }
    print("Tracer poses",samples,"maximum launch point error (m)",maximum)
    precondition(maximum<0.00005 && samples==84)
}

func checkEquipment() {
    checkTracers()
    var run=Run()
    run.ammo=4
    var pulled=0.0, travel=0.0
    var audio=[Cue]()
    var poses=[Int]()
    let hands=equipment.hands, weapon=equipment.weapon
    let index=hands.index
    func check(_ condition:Bool,_ line:Int = #line) {
        if !condition {print("Trigger pose failed on line \(line)");fatalError()}
    }
    for press in 0...10 {
        for release in 0...100 {
            index.apply(Double(press)/10,Double(release)/100)
            for link in 0..<3 {
                let start=index.point(link,0,in:weapon), end=index.point(link,1,in:weapon)
                if link>0 {check(distance(start,index.point(link-1,1,in:weapon))<0.0001)}
                for sample in 0...12 {
                    let p=start+(end-start)*(Double(sample)/12)
                    let clearance=hypot(max(0,abs(p.x)-0.015),max(0,abs(p.z+0.051)-0.0055))
                    check(clearance>0.010)
                }
            }
            if release==0 {
                let pad=index.point(2,0.7,in:weapon)
                let contact=index.lever.convertPosition(sc(pad),from:weapon)
                check(abs(contact.z+0.0135)<0.0001)
            }
        }
    }
    var pulse=Run()
    _=pulse.advance(Run.step,Controls(fire:true))
    equipment.apply(pulse)
    check(pulse.shots==1 && abs(index.lever.eulerAngles.x+0.60)<0.0001)
    _=pulse.advance(Run.step*0.5,Controls())
    let partial=pulse.view(Controls())
    check(partial.kick<pulse.kick && partial.cooldown<pulse.cooldown && partial.ammo==pulse.ammo)
    _=pulse.advance(20*Run.step,Controls())
    equipment.apply(pulse)
    check(abs(index.lever.eulerAngles.x+0.22)<0.0001)
    let unrotate=simd_quatd(angle:-0.17,axis:V(1,0,0))
    // Four evaluations per simulation tick, including the fractional poses
    // displayed by the camera. Test the actual hierarchical transforms.
    // SceneKit converts between siblings through world-space floats.
    // Remove the town translation before measuring model-space microns.
    let savedCamera=camera.position
    camera.position=SCNVector3Zero
    var swap=Run(), previousPad:V?
    var inContact=0, sliding=0, maxError=0.0, maxStep=0.0
    for frame in 0...528 {
        swap.reload=Run.recharge*(1-Double(frame)/528)
        let pose=WeaponPose(swap)
        equipment.apply(swap)
        for i in 0..<3 {
            let a=hands.thumb.point(i,0,in:weapon), b=hands.thumb.point(i,1,in:weapon)
            check(abs(distance(a,b)-hands.thumb.lengths[i])<0.00001)
            if i>0 {check(distance(a,hands.thumb.point(i-1,1,in:weapon))<0.00001)}
        }
        let pad=hands.thumb.point(2,1,in:weapon)
        if let previousPad {maxStep=max(maxStep,distance(pad,previousPad))}
        previousPad=pad
        let actual=equipment.button.convertPosition(SCNVector3Zero,to:equipment.battery)
        check(abs(Double(actual.x)+0.045-0.004*pose.releaseButton)<0.00001)
        if pose.pull>0 {check(pose.releaseButton==1);sliding+=1}
        if pose.releaseButton>0 {check(pose.reach==1)}
        if pose.reach==1 {
            let local=hands.thumb.point(2,1,in:equipment.button)
            maxError=max(maxError,distance(local,V(-SupportThumb.radius,0,0)))
            inContact+=1
        }
        let tip=hands.thumb.point(2,1,in:equipment.battery)
        let gap=simd_abs(unrotate.act(tip-V(0,-0.105,-0.106)))-V(0.0335,0.063,0.039)
        check(max(gap.x,gap.y,gap.z)>SupportThumb.radius)
    }
    camera.position=savedCamera
    print("Release pad",inContact,"contact poses",sliding,"displaced poses, worst contact error and step (m)",maxError,maxStep)
    check(inContact>245 && sliding>190 && maxError<0.00001 && maxStep<0.007)
    for step in 0...135 {
        audio+=run.advance(Run.step,Controls(reload:step==0))
        equipment.apply(run)
        if step==40 {check(index.point(2,1,in:weapon).x>0.045)}
        let cell=equipment.battery.position
        let hand=equipment.hands.support.position
        let wrist=hands.left.convertPosition(SCNVector3Zero,to:hands.support)
        precondition(distance(V(wrist.x,wrist.y,wrist.z),V(-0.096,-0.053,0.054))<0.0001)
        let phase=hands.fingerPose
        if phase.rounded()==phase && poses.last != Int(phase) {poses.append(Int(phase))}
        for i in 0..<4 {
            let tip=hands.fingertip(i,weapon)
            let local=tip-V(cell.x,cell.y,cell.z)
            // Fingertip centres must stay outside the cell and its lower lip.
            for (centre,half) in [(V(0,-0.105,-0.106),V(0.0335,0.063,0.039)),
                                  (V(0,-0.168,-0.119),V(0.037,0.011,0.045))] {
                let gap=simd_abs(unrotate.act(local-centre))-half
                precondition(max(gap.x,gap.y,gap.z)>0)
            }
            if phase==0 {precondition((0.040...0.051).contains(tip.x))}
            if phase==1 {precondition(hands.fingertip(i,hands.support).x>0.078)}
            if cell.y < -0.003 {precondition(phase==2 && (0.038...0.045).contains(tip.x))}
        }
        pulled=max(pulled,-cell.y)
        travel=max(travel,-hand.y)
        let relative=equipment.muzzle.convertPosition(SCNVector3Zero,to:camera)
        precondition(length(V(relative.x,relative.y,relative.z))<0.32)
        if cell.y < -0.003 {
            precondition(abs(hand.y-cell.y+0.129)<0.001)
            precondition(abs(hand.z-cell.z+0.111)<0.001)
        }
    }
    precondition(audio.filter{$0 == .reload}.count==1 && audio.filter{$0 == .ready}.count==1)
    precondition(poses==[0,1,2,1,0])
    precondition(run.ammo==12 && pulled>0.065 && travel>0.19)
    for _ in 0..<90 {_=run.advance(Run.step,Controls(move:P(0,1),sprint:true))}
    precondition(run.sprinting>0.95)
    for _ in 0..<80 {_=run.advance(Run.step,Controls(aim:true))}
    precondition(run.zoom>0.99 && run.sprinting<0.001)
    equipment.apply(run)
    for rounds in 0...12 {
        run.ammo=rounds
        equipment.apply(run)
        precondition(equipment.displayedCharge==rounds)
    }
    let sight=equipment.weapon.convertPosition(sc(V(0,0.078,0.014)),to:camera)
    precondition(abs(sight.x)<0.0001 && abs(sight.y)<0.0001)
    equipment.apply(Run(exploring:true))
    precondition(equipment.weapon.isHidden && equipment.incoming.isHidden && equipment.outgoing.isHidden && equipment.dust.isHidden)
    equipment.apply(Run())
    print("Validated wrist tracking, finger release and regrip, recharge alignment, sprint recovery, sight centre, muzzle clearance and exploration visibility")
}

/// Fire from reachable positions and capture the same tick of each burst.
func renderSurfaces(_ renderer:SCNRenderer,_ hud:HUD) throws {
    let seat=MarketSeats.first, sign=MarketSeats.sign, pane=Bazaar.at(8.36,0.362)
    let stone=Bazaar.at(9.4,6.7)
    let benchY=world.survey.height(seat)+world.streetRise(seat)
    let postY=world.survey.height(sign)+world.streetRise(sign)
    let tests:[(SurfaceKind,P,V)]=[
        (.wood,seat+Bazaar.n*2.35,v(seat,benchY+0.479)),
        (.metal,sign+MarketSeats.face*2.95+Bazaar.n*1.68,v(sign,postY+2.49)),
        (.glass,Bazaar.at(8.36,3.8),world.survey.point(pane,1.58)),
        (.setts,Bazaar.at(9.4,9.05),world.survey.point(stone,SettLane.bed))]
    for (kind,position,point) in tests {
        precondition(world.clear(position))
        var run=Run()
        run.position=position
        run.floorOffset=world.streetRise(position)-0.05
        let delta=point-run.eye
        run.yaw=atan2(-delta.x,-delta.z)
        run.pitch=asin(normalize(delta).y)
        let events=run.advance(Run.step,Controls(fire:true))
        let hit=run.surfaceHit
        precondition(hit?.material==kind && events.contains{$0.strike==kind})
        precondition(events.first{$0.strike==kind}!.gain<1)
        for _ in 0..<7 {_=run.advance(Run.step,Controls())}
        camera.position=sc(run.eye)
        camera.eulerAngles=sc(V(run.pitch,run.yaw,0))
        camera.camera!.fieldOfView=67
        equipment.apply(run)
        precondition(!equipment.dust.isHidden && equipment.outgoing.isHidden)
        hud.state=run;hud.street=streetName(position)
        let image=renderer.daylightShot(atTime:run.elapsed,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
        try hud.snapshot(image,"strike-\(kind)")
        for _ in 0..<40 {_=run.advance(Run.step,Controls())}
        func capture(_ state:Run,_ name:String) throws {
            equipment.apply(state)
            let shot=renderer.daylightShot(atTime:state.elapsed,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
            let bitmap=NSBitmapImageRep(data:shot.tiffRepresentation!)!
            try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/mark-\(name).png"))
        }
        var clear=run
        clear.marks.removeAll()
        try capture(clear,"base-\(kind)")
        try capture(run,"\(kind)")
        if kind == .setts {
            let h=hit!, direction=normalize(h.point-run.eye)
            var probe=run
            let hidden=Contact(point:h.point+direction*0.50,normal:h.normal,material:kind)
            probe.marks=[PulseMark(hidden,direction,run.marks[0].time,false)]
            try capture(probe,"hidden")
            probe.marks=[PulseMark(h,direction,run.elapsed-4.2,false)]
            try capture(probe,"fading")
            for incoming in [true,false] {
                probe.marks=[PulseMark(h,direction,run.elapsed-0.09,incoming)]
                try capture(probe,incoming ? "amber":"cyan")
            }
            camera.position=sc(run.eye+v(run.right*0.36,0))
            try capture(clear,"base-moved")
            try capture(run,"moved")
            let shift=0.36*288/tan(67*Double.pi/360)/distance(run.eye,h.point)
            print("Projected mark displacement",shift)
        }
    }
}

func renderIncoming(_ renderer:SCNRenderer) throws {
    let pose=camera.transform, fov=camera.camera!.fieldOfView
    defer {
        camera.transform=pose
        camera.camera!.fieldOfView=fov
        equipment.apply(Run())
    }
    let size=CGSize(width:1024,height:576)
    let hud=HUD(frame:NSRect(origin:.zero,size:size))
    hud.running=true
    // Match the HUD and weapon to the same simulated pose either side
    // of the planter. The launch warning takes priority while in flight.
    var cover=marketCover()
    for i in 0...198 {
        let input=Controls(aim:i>=135,crouch:i>=46 && i<135)
        let d=cover.target-cover.eye
        cover.yaw=atan2(-d.x,-d.z)
        cover.pitch=atan2(d.y,hypot(d.x,d.z))
        _=cover.advance(Run.step,input)
        guard let label=[45:"stand",126:"duck",198:"rise"][i] else {continue}
        precondition(cover.inCover == (i==126) && cover.barrelBlocked == (i==126))
        camera.position=sc(cover.eye)
        camera.eulerAngles=sc(V(cover.pitch,cover.yaw,0))
        camera.camera!.fieldOfView=67-24*cover.zoom
        equipment.apply(cover)
        hud.state=cover
        hud.street=streetName(cover.position)
        let shot=renderer.daylightShot(atTime:cover.elapsed,with:size,antialiasingMode:.multisampling4X)
        try hud.snapshot(shot,"market-cover-"+label)
    }
    hud.street=streetName(spawn)
    var run=chargedRun()
    let flight=distance(run.target,run.eye-Incoming.offset)/48
    let arrival=Int(max(0.24,flight)/Run.step)
    for i in 0...150 {
        if i>0 {_=run.advance(Run.step,Controls(move:i==1 ? .zero:P(1,0)))}
        guard [0,arrival/2,arrival-4,150].contains(i) else {continue}
        camera.position=sc(run.eye)
        camera.eulerAngles=sc(V(run.pitch,run.yaw,0))
        camera.camera!.fieldOfView=67
        equipment.apply(run)
        hud.state=run
        let image=renderer.daylightShot(atTime:run.elapsed,with:size,antialiasingMode:.multisampling4X)
        let name=i==0 ? "warning":i==150 ? "clear":i==arrival/2 ? "flight":"pass"
        try hud.snapshot(image,"incoming-"+name)
        precondition(equipment.incoming.isHidden == (i==0 || i==150))
    }
    precondition(run.shield==100)
    var struck=chargedRun()
    _=struck.advance(Run.step,Controls())
    _=struck.advance(Run.step,Controls(fire:true))
    let facing=struck.yaw
    for (name,turn) in [("front",0.0),("right",0.5),("rear",1.0),("left",-0.5)] {
        var pose=struck
        pose.yaw=facing+Double.pi*turn
        camera.position=sc(pose.eye)
        camera.eulerAngles=sc(V(pose.pitch,pose.yaw,0))
        equipment.apply(pose)
        let image=renderer.daylightShot(atTime:pose.elapsed,with:size,antialiasingMode:.multisampling4X)
        hud.state=pose
        try hud.snapshot(image,"threat-"+name)
        hud.state.incoming=nil
        try hud.snapshot(image,"threat-"+name+"-clear")
    }
    for _ in 0..<120 where struck.shield==100 {_=struck.advance(Run.step,Controls())}
    precondition(struck.shield==80 && struck.index==1)
    let initial=struck.yaw
    for (name,turn) in [("front",0.0),("right",0.5),("rear",1.0),("left",-0.5)] {
        struck.yaw=initial+Double.pi*turn
        camera.position=sc(struck.eye)
        camera.eulerAngles=sc(V(struck.pitch,struck.yaw,0))
        equipment.apply(struck)
        let image=renderer.daylightShot(atTime:struck.elapsed,with:size,antialiasingMode:.multisampling4X)
        hud.state=struck
        try hud.snapshot(image,"shield-"+name)
        hud.state.hurt=0
        try hud.snapshot(image,"shield-"+name+"-clear")
    }
}
