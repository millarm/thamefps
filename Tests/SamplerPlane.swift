import Cocoa
import SceneKit
import MetalKit

// Isolate SceneKit's automatic sampler count from explicit Metal sampling.
// Each source is a different grey. Compare after the same display transform.
let gpu=MTLCreateSystemDefaultDevice()!
func grey(_ count:Int, array:Bool)->CGFloat {
    let scene=SCNScene()
    let camera=SCNNode()
    camera.camera=SCNCamera()
    camera.position=SCNVector3(0,0,2)
    scene.rootNode.addChildNode(camera)
    let plane=SCNPlane(width:4,height:4)
    scene.rootNode.addChildNode(SCNNode(geometry:plane))
    let renderer=SCNRenderer(device:gpu,options:nil)
    renderer.scene=scene; renderer.pointOfView=camera
    let mat=SCNMaterial()
    mat.lightingModel = .constant
    plane.materials=[mat]
    var declarations="", body="constexpr sampler s(coord::normalized,filter::nearest); float3 col=0;\n"
    for i in 0..<(array ? 1:count) {
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:4,height:4,mipmapped:false)
        if array {d.textureType = .type2DArray; d.arrayLength=count}
        d.storageMode = .shared
        let tex=gpu.makeTexture(descriptor:d)!
        let key="scan\(i)"
        for j in 0..<d.arrayLength {
            let px=Array(repeating:UInt8(10+5*(i+j)),count:64)
            tex.replace(region:MTLRegionMake2D(0,0,4,4),mipmapLevel:0,slice:j,withBytes:px,bytesPerRow:16,bytesPerImage:64)
            let slice=array ? ",\(j)":""
            body+="col+=\(key).sample(s,float2(0.5)\(slice)).rgb;\n"
        }
        mat.setValue(SCNMaterialProperty(contents:tex),forKey:key)
        declarations+="texture2d\(array ? "_array":"")<float> \(key);\n"
    }
    mat.shaderModifiers=[.surface:"#pragma arguments\n"+declarations+"#pragma body\n"+body+"_surface.diffuse=float4(col/\(count).0,1.0);"]
    let image=renderer.snapshot(atTime:0,with:CGSize(width:64,height:64),antialiasingMode:.none)
    let bitmap=NSBitmapImageRep(data:image.tiffRepresentation!)!
    return bitmap.colorAt(x:32,y:32)!.usingColorSpace(.sRGB)!.redComponent
}
var previous:CGFloat=0
for count in [8,12] {
    print("Separate material properties",count)
    let separate=grey(count,array:false)
    print("Array slices",count)
    let packed=grey(count,array:true)
    print("sRGB grey",separate,packed)
    precondition(abs(separate-packed)<0.001 && packed>previous+0.03 && packed<0.95)
    previous=packed
}
