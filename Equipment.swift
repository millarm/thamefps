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

final class Equipment {
    let weapon=SCNNode(), drone=SCNNode(), muzzle=SCNNode(), lens=SCNNode()
    let sparks=SCNNode()
    let rotors=[SCNNode(),SCNNode()]
    var cells=[SCNNode]()
    let ink=0x141b24, steel=0x485763, ivory=0xd4cbb5, amber=0xe47c2b, cyan=0x45ddff
    init(_ camera:SCNNode,_ scene:SCNScene) {
        camera.addChildNode(weapon)
        scene.rootNode.addChildNode(drone)
        box(V(0.076,0.081,0.315),V(0,-0.01,-0.015),ink,weapon)
        box(V(0.063,0.052,0.186),V(0,-0.012,0.144),0x303a44,weapon)
        box(V(0.055,0.146,0.082),V(0,-0.101,0.049),ink,weapon).eulerAngles.x = -0.22
        box(V(0.071,0.138,0.087),V(0,-0.106,-0.106),steel,weapon).eulerAngles.x=0.17
        box(V(0.074,0.022,0.09),V(0,-0.168,-0.119),ink,weapon).eulerAngles.x=0.17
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
            for z in [0.028,-0.133] {
                let n=tube(0.0042,0.004,V(s*0.047,0.017,z),steel,weapon)
                n.eulerAngles=SCNVector3(0,Double.pi/2,0)
            }
        }
        box(V(0.059,0.017,0.33),V(0,0.031,-0.056),steel,weapon)
        for i in 0..<13 {
            box(V(0.052,0.009,0.011),V(0,0.041,-0.09-Double(i)*0.017),ink,weapon)
        }
        box(V(0.066,0.02,0.092),V(0,0.046,0.014),ink,weapon)
        for s in [-1.0,1.0] {
            box(V(0.009,0.052,0.048),V(s*0.029,0.078,0.014),steel,weapon)
            box(V(0.005,0.025,0.004),V(s*0.029,0.075,0.04),amber,weapon,true)
        }
        box(V(0.064,0.009,0.048),V(0,0.104,0.014),ink,weapon)
        box(V(0.036,0.006,0.011),V(0,0.04,0.099),amber,weapon,true)
        weapon.addChildNode(muzzle); muzzle.position=sc(V(0,-0.008,-0.481))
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
        part(SCNSphere(radius:0.163),V(0,0,0.33),0xff521a,lens,true)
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
        apply(Run())
    }
    func apply(_ run:Run) {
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
        let zoom=run.zoom, hip=1-zoom
        let up=sin(run.bob*2)*0.008*min(1,length(run.velocity)/4)
        let drop=sin(run.reload/1.1*Double.pi)
        weapon.isHidden=run.exploring
        weapon.position=sc(V(0.157*hip+up*hip,-0.078-0.089*hip+up*hip-drop*0.11,-0.437+run.kick*0.038))
        weapon.eulerAngles=sc(V(run.kick*0.054+0.026*hip,hip*0.105,drop*0.91-up*2))
        muzzle.isHidden=run.flash<=0
        for (i,node) in cells.enumerated() {node.isHidden=(i%6)*2>=run.ammo}
        drone.isHidden=run.exploring || run.result == .clear
        let t=run.target, eye=run.eye
        drone.position=sc(t)
        drone.eulerAngles=sc(V(0.04*sin(run.elapsed*4),atan2(eye.x-t.x,eye.z-t.z),0.11*cos(run.elapsed*1.65)))
        let size=run.damageWarning ? 1.4+0.24*sin(run.elapsed*36):1
        lens.scale=sc(V(repeating:size))
        rotors[0].eulerAngles.y=run.elapsed*48; rotors[1].eulerAngles.y = -run.elapsed*48
    }
}
