import Cocoa
import SceneKit

// Compiled in place of Look.swift only in the isolated audit bundle.
func lookAround(_ args:[String]) throws {
    let gpu=MTLCreateSystemDefaultDevice()!
    let renderer=SCNRenderer(device:gpu,options:nil)
    renderer.scene=world.scene; renderer.pointOfView=camera
    gun.isHidden=true; drone.isHidden=true
    var street=Set<SCNMaterial>(), leaves=Set<SCNMaterial>()
    world.scene.rootNode.enumerateChildNodes { node,_ in
        for m in node.geometry?.materials ?? [] {
            guard let code=m.shaderModifiers?[.surface] else {continue}
            if code.contains("texture2d<float> ashlarRelief;") {street.insert(m)}
            if code.contains("dfdx(_surface.diffuseTexcoord)") && code.contains("sunNear") {leaves.insert(m)}
        }
    }
    print("Materials",street.count,leaves.count)
    precondition(!street.isEmpty && !leaves.isEmpty)
    func constant(_ side:Int,_ format:MTLPixelFormat,_ pixel:UInt32)->MTLTexture {
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:side,height:side,mipmapped:false)
        d.storageMode = .shared; d.usage = .shaderRead
        let t=gpu.makeTexture(descriptor:d)!
        let bytes=Array(repeating:pixel,count:side*side)
        t.replace(region:MTLRegionMake2D(0,0,side,side),mipmapLevel:0,withBytes:bytes,bytesPerRow:4*side)
        return t
    }
    let blank=constant(4,.rgba8Unorm,0)
    let flat=constant(4,.rgba8Unorm,0xffff8080)
    let clear=constant(4096,.rg16Float,UInt32(Float16(-100).bitPattern))
    for arg in args {
        let part=arg.split(separator:":")
        let n=part[1].split(separator:",").compactMap{Double($0)}
        let p=P(n[0],n[1]), d=P(n[2],n[3])-p
        camera.position=sc(world.survey.point(p,n[4]))
        camera.eulerAngles=sc(V(n[5],atan2(-d.x,-d.y),0))
        camera.camera!.fieldOfView=n[6]
        func capture(_ key:String) throws {
            try autoreleasepool {
                let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1200,height:675),antialiasingMode:.multisampling4X)
                let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                try data.write(to:URL(fileURLWithPath:"build/\(part[0])-\(key).png"))
            }
        }
        try capture("base")
        for slot in part[2].split(separator:",") {
            let key=String(slot)
            let properties=key=="leaves" ? leaves.map{$0.diffuse} : street.map{$0.value(forKey:key) as! SCNMaterialProperty}
            let saved=properties.map{$0.contents}
            defer {for (prop,original) in zip(properties,saved) {prop.contents=original}}
            for prop in properties {
                prop.contents=key.hasPrefix("sun") ? clear : key.hasSuffix("Relief") ? flat : blank
            }
            try capture(key)
        }
        try capture("restored")
    }
}
