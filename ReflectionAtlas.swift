import MetalKit

/// The shaders use explicit mip levels. Keep their original probe dimensions
/// and upload only the sampled levels on Macs with ASTC hardware.
enum ReflectionAtlas {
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
