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
