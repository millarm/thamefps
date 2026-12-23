import SceneKit
import Metal
import simd

/// Times fixed views with one part of the scene hidden at a time. Nodes are
/// grouped by material. Run with --cost-study, and --totals to skip the parts.
func costStudy() {
    let device=MTLCreateSystemDefaultDevice()!, queue=device.makeCommandQueue()!, lighting=ContactLight(device)
    let renderer=SCNRenderer(device:device,options:nil)
    // --finish times the live picture, --late its light without the last step.
    let finished=CommandLine.arguments.contains("--finish")
    renderer.scene=world.scene;renderer.pointOfView=camera
    let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm_srgb,width:1920,height:1080,mipmapped:false)
    d.storageMode = .private;d.usage=[.renderTarget,.shaderRead]
    let target=device.makeTexture(descriptor:d)!
    func milliseconds(_ scale:Double=1,_ samples:Int=2)->Double {
        SCNTransaction.flush()
        var all=[Double]()
        for i in 0..<26 {autoreleasepool {
            let b=queue.makeCommandBuffer()!
            lighting.render(renderer,0,CGRect(x:0,y:0,width:1920,height:1080),b,target,samples,scale:scale,finished:finished)
            b.commit();b.waitUntilCompleted()
            if i>=6 {all.append((b.gpuEndTime-b.gpuStartTime)*1000)}
        }}
        return all.sorted()[all.count/2]
    }
    var groups=[String:[SCNNode]](), names=[ObjectIdentifier:String]()
    world.scene.rootNode.enumerateHierarchy {node,_ in
        guard let g=node.geometry,!node.isHidden,let mat=g.firstMaterial else {return}
        let id=ObjectIdentifier(mat)
        let tag=node.name ?? (names[id] ?? "material \(names.count)")
        names[id]=names[id] ?? tag
        groups[g is SCNText ? "text":tag,default:[]].append(node)
    }
    for (view,p,q) in [("Cornmarket SE",P(12,34),P(70,92)),("Cornmarket NW",P(40,58),P(-20,0)),("Swan Walk NE",P(168,72),P(200,45)),("Allotments",P(106.4,692.6),P(86.5,691.0))] {
        camera.position=sc(world.survey.point(p,1.67))
        let f=normalize(q-p);camera.eulerAngles=sc(V(0,atan2(-f.x,-f.y),0));camera.camera!.fieldOfView=57
        world.sunlight.prepare(camera.position,time:0)
        let full=milliseconds()
        print(String(format:"%@: full %.2f ms, 50%% scale %.2f ms, no MSAA %.2f ms, repeat %.2f ms",view,full,milliseconds(0.5),milliseconds(1,1),milliseconds()))
        if CommandLine.arguments.contains("--totals") {continue}
        var rows=[(Double,String)]()
        for (name,nodes) in groups {
            nodes.forEach{$0.isHidden=true}
            let t=milliseconds()
            nodes.forEach{$0.isHidden=false}
            let count=nodes.reduce(0){$0+$1.geometry!.elements.reduce(0){$0+$1.primitiveCount}}
            rows.append((full-t,String(format:"  %6.2f ms  %5d nodes %9d triangles  %@",full-t,nodes.count,count,name+" "+(nodes[0].geometry!.levelsOfDetail == nil ? "":"(LOD)"))))
        }
        for r in rows.sorted(by:{$0.0>$1.0}).prefix(12) {print(r.1)}
        groups.values.forEach{$0.forEach{$0.isHidden=true}}
        print(String(format:"  everything hidden %.2f ms",milliseconds()))
        groups.values.forEach{$0.forEach{$0.isHidden=false}}
    }
}
