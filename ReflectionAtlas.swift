import SceneKit
import MetalKit

/// The shaders use explicit mip levels. Keep their original probe dimensions
/// and upload only the sampled levels on Macs with ASTC hardware.
enum ReflectionAtlas {
    /// SceneKit can return a valid image with failed materials drawn in
    /// magenta. Check the RGBX capture before replacing any baked assets.
    static func validate(_ ctx:CGContext,_ file:String) throws {
        precondition(ctx.bitsPerPixel==32 && ctx.alphaInfo == .noneSkipLast)
        let bytes=ctx.data!.assumingMemoryBound(to:UInt8.self)
        var invalid=0
        for y in 0..<ctx.height {
            let row=bytes+y*ctx.bytesPerRow
            for x in 0..<ctx.width {
                let i=x*4
                if row[i]>244 && row[i+1]<12 && row[i+2]>244 {invalid+=1}
            }
        }
        if invalid*1000>ctx.width*ctx.height {
            throw NSError(domain:"Thame.ReflectionAtlas",code:1,userInfo:[
                NSLocalizedDescriptionKey:"Rejected \(file) with \(invalid) magenta pixels. Check SceneKit shader compilation."
            ])
        }
    }

    static func checkCapture() throws {
        let ctx=CGContext(data:nil,width:32,height:32,bitsPerComponent:8,bytesPerRow:0,
                          space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.setFillColor(red:1,green:0,blue:0,alpha:1)
        ctx.fill(CGRect(x:0,y:0,width:32,height:32))
        try validate(ctx,"red")
        ctx.setFillColor(red:1,green:0,blue:1,alpha:1)
        ctx.fill(CGRect(x:0,y:0,width:2,height:2))
        do {
            try validate(ctx,"error material")
            preconditionFailure("Accepted shader error pixels")
        } catch let error as NSError where error.domain=="Thame.ReflectionAtlas" {
            print("Verified rejection of SceneKit error pixels before atlas export")
        }
    }

    // Left, front and right are consecutive square views. At either
    // 45-degree join the projected coordinates meet on a texel boundary,
    // so hardware linear filtering can cross it, including at coarse mips.
    // Clamp only the perimeter of the three-view strip. The half footprint
    // of the coarser of the two mip levels is bounded by 2^lod texels.
    static let streetUV="""
    float face=1.0;
    float2 screen=float2(x,ray.y)/max(z,0.001);
    if (abs(x)>z) {
        face=x<0.0 ? 0.0:2.0;
        screen=float2(-sign(x)*z,ray.y)/max(abs(x),0.001);
    }
    float2 cell=float2(fmod(index,columns)*3.0,floor(index/columns));
    float2 st=float2(face+0.5,0.5)+screen*float2(0.5,-0.5);
    // Keep the clamp continuous while approaching a mip boundary.
    float pad=min(0.5*exp2(maxLevel)+0.01,exp2(lod)*1.01)/tileSize;
    st=clamp(st,float2(pad),float2(3.0,1.0)-pad);
    """

    // The production shaders see a deliberately discontinuous street.
    // Aim through a pane across each internal join at near and far range.
    // A hard face switch appears as a step in the centre of the image.
    static func checkJoins() throws {
        let gpu=MTLCreateSystemDefaultDevice()!
        let renderer=SCNRenderer(device:gpu,options:nil), scene=SCNScene()
        let camera=SCNNode()
        camera.camera=SCNCamera()
        camera.camera!.fieldOfView=1.5
        camera.camera!.zNear=0.1
        camera.camera!.zFar=200
        scene.rootNode.addChildNode(camera)
        scene.background.contents=NSColor.black
        renderer.scene=scene
        renderer.pointOfView=camera
        for shop in [false,true] {
            let size=shop ? 512:96, columns=shop ? 4:24, levels=shop ? 4:3
            let desc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,
                width:size*columns*3,height:size*3,mipmapped:true)
            desc.mipmapLevelCount=levels
            desc.storageMode = .shared
            let texture=gpu.makeTexture(descriptor:desc)!
            for level in 0..<levels {
                let w=size>>level
                for (i,c) in [UInt32(0xff0000ff),0xff00ff00,0xffff0000].enumerated() {
                    let bytes=[UInt32](repeating:c,count:w*w)
                    bytes.withUnsafeBytes {buf in
                        texture.replace(region:MTLRegionMake2D((3+i)*w,w,w,w),mipmapLevel:level,
                                        withBytes:buf.baseAddress!,bytesPerRow:4*w)
                    }
                }
            }
            // Hold the aperture and translation fixed to isolate angular motion.
            let index=columns+1
            let tex=CGPoint(x:index*64+32,y:shop ? 0:8)
            let uv=SCNGeometrySource(textureCoordinates:Array(repeating:tex,count:4))
            let p=[SCNVector3(-8,-8,0),SCNVector3(8,-8,0),SCNVector3(-8,8,0),SCNVector3(8,8,0)]
            let normals=SCNGeometrySource(normals:Array(repeating:SCNVector3(0,0,1),count:4))
            let colour=[Float](repeating:0.5,count:12)
            let rgb=SCNGeometrySource(data:colour.withUnsafeBytes{Data($0)},semantic:.color,
                vectorCount:4,usesFloatComponents:true,componentsPerVector:3,bytesPerComponent:4,dataOffset:0,dataStride:12)
            let g=SCNGeometry(sources:[SCNGeometrySource(vertices:p),normals,uv,rgb],
                elements:[SCNGeometryElement(indices:[Int32(0),1,2,2,1,3],primitiveType:.triangles)])
            g.materials=[shop ? Glazing.material(texture):HouseWindows.material(texture)]
            let node=SCNNode(geometry:g)
            scene.rootNode.addChildNode(node)
            defer {node.removeFromParentNode()}
            func capture(_ name:String) throws {
                let shot=renderer.snapshot(atTime:0,with:CGSize(width:512,height:64),antialiasingMode:.none)
                let data=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                let kind=shop ? "shop":"home"
                try data.write(to:URL(fileURLWithPath:"build/join-\(kind)-\(name).png"))
            }
            for (side,yaw) in [("left",-Double.pi/4),("right",Double.pi/4)] {
                for (name,range) in [("near",4.0),("middle",28.0),("far",82.0)] {
                    camera.position=SCNVector3(range*sin(yaw),0,range*cos(yaw))
                    camera.eulerAngles=SCNVector3(0,yaw,0)
                    try capture("\(side)-\(name)")
                }
            }
            // Look down past the lower limit of the front capture at the coarsest sampled mip.
            // Changing the next frontage from black to magenta must be invisible.
            camera.position=SCNVector3(0,61,57)
            camera.eulerAngles=SCNVector3(-atan2(61.0,57.0),0,0)
            for (i,c) in [UInt32(0xff000000),0xffff00ff].enumerated() {
                for level in 0..<levels {
                    let w=size>>level
                    let bytes=[UInt32](repeating:c,count:w*w)
                    bytes.withUnsafeBytes {buf in
                        texture.replace(region:MTLRegionMake2D(4*w,2*w,w,w),mipmapLevel:level,
                                        withBytes:buf.baseAddress!,bytesPerRow:4*w)
                    }
                }
                try capture("border-\(i)")
            }
        }
    }

    static func load(_ source:URL,levels:Int=3) throws -> MTLTexture {
        let gpu=MTLCreateSystemDefaultDevice()!
        let loader=MTKTextureLoader(device:gpu)
        let packed=source.deletingPathExtension().appendingPathExtension("ktx")
        let texture:MTLTexture
        if gpu.supportsFamily(.apple1),
           let t=try? loader.newTexture(URL:packed,options:[:]),
           t.pixelFormat == .astc_4x4_srgb, t.mipmapLevelCount==levels {
            texture=t
        } else {
            texture=try loader.newTexture(URL:source,options:[.SRGB:true,.generateMipmaps:true])
        }
        StaticMesh.register(texture)
        print("Reflection atlas",source.lastPathComponent,texture.pixelFormat == .astc_4x4_srgb ? "ASTC":"decoded",
              texture.mipmapLevelCount,"levels,",texture.allocatedSize,"bytes")
        return texture
    }
}
