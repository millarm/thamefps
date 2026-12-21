import MetalKit
import SceneKit

/// One set of world-space scans shared by every street tile and capture camera.
final class Ground {
    private let maps:[String:MTLTexture]
    init(_ gpu:MTLDevice) {
        let loader=MTKTextureLoader(device:gpu)
        var textures=[String:MTLTexture]()
        var original=0, compact=0
        for (prefix,id) in [("road","asphalt_02"),("path","asphalt_04"),("lawn","grass_ground"),("leaf","leafy_grass"),("bark","bark_willow_02"),
                            ("old","red_bricks_04"),("house","brick_wall_09"),("render","white_stucco"),("ashlar","stone_wall_02"),
                            ("tile","red_slate_roof_tiles_01"),("slate","roof_slates_03")] {
            for (suffix,kind) in [("Color","diff"),("Relief","nor_dx")] {
                let name="\(id)_\(kind)_2k"
                let url=Bundle.main.url(forResource:name,withExtension:"jpg")!
                let texture:MTLTexture=autoreleasepool {
                    var options:[MTKTextureLoader.Option:Any]=[
                        .SRGB:kind=="diff",.generateMipmaps:true,.origin:MTKTextureLoader.Origin.topLeft.rawValue]
                    if kind=="nor_dx" && gpu.hasUnifiedMemory {
                        options[.textureStorageMode]=MTLStorageMode.shared.rawValue
                    }
                    let source=try! loader.newTexture(URL:url,options:options)
                    guard kind=="nor_dx" else {return source}
                    let result=Self.slopes(source)
                    original+=source.allocatedSize
                    compact+=result.allocatedSize
                    return result
                }
                precondition(texture.width==2048 && texture.height==2048 && texture.mipmapLevelCount==12)
                textures[prefix+suffix]=texture
                StaticMesh.register(texture)
            }
        }
        print("Surface normals: \(original) to \(compact) bytes including mipmaps")
        let timber=Bundle.main.url(forResource:"rough_wood_diff_2k",withExtension:"jpg")!
        let wood=try! loader.newTexture(URL:timber,options:[.SRGB:true,.generateMipmaps:true])
        textures["woodGrain"]=wood
        StaticMesh.register(wood)
        maps=textures
    }
    // Every material uses only the red and green slopes. Copy the loader's
    // mip levels verbatim, including its rounding at the smallest levels.
    private static func slopes(_ source:MTLTexture)->MTLTexture {
        let gpu=source.device
        guard gpu.hasUnifiedMemory, source.storageMode == .shared,
              source.pixelFormat == .rgba8Unorm || source.pixelFormat == .bgra8Unorm else {return source}
        let desc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rg8Unorm,
                            width:source.width,height:source.height,mipmapped:true)
        desc.storageMode = .shared
        desc.usage = .shaderRead
        guard let packed=gpu.makeTexture(descriptor:desc) else {return source}
        let red=source.pixelFormat == .rgba8Unorm ? 0:2
        let capacity=source.width*source.height*4
        let bytes=UnsafeMutablePointer<UInt8>.allocate(capacity:capacity)
        defer {bytes.deallocate()}
        let test=CommandLine.arguments.contains("--test")
        let check=test ? UnsafeMutablePointer<UInt8>.allocate(capacity:capacity/2):nil
        defer {check?.deallocate()}
        for level in 0..<source.mipmapLevelCount {
            let w=max(1,source.width>>level), h=max(1,source.height>>level)
            let region=MTLRegionMake2D(0,0,w,h)
            source.getBytes(bytes,bytesPerRow:4*w,from:region,mipmapLevel:level)
            for i in 0..<(w*h) {
                bytes[2*i]=bytes[4*i+red]
                bytes[2*i+1]=bytes[4*i+1]
            }
            packed.replace(region:region,mipmapLevel:level,withBytes:bytes,bytesPerRow:2*w)
            if let check {
                packed.getBytes(check,bytesPerRow:2*w,from:region,mipmapLevel:level)
                source.getBytes(bytes,bytesPerRow:4*w,from:region,mipmapLevel:level)
                for i in 0..<(w*h) {
                    precondition(check[2*i]==bytes[4*i+red] && check[2*i+1]==bytes[4*i+1])
                }
            }
        }
        return packed
    }
    func bind(_ m:SCNMaterial) {
        for (key,texture) in maps {
            m.setValue(SCNMaterialProperty(contents:texture),forKey:key)
        }
    }

    static let declarations="""
    float2 patchOffset(float2 id) {
        float3 a=fract(id.xyx*float3(0.1031,0.1030,0.0973));
        a+=dot(a,a.yzx+33.33);
        return fract((a.xx+a.yz)*a.zy);
    }
    // A continuous skewed triangular lattice assigns three scan offsets. Use
    // the underlying metre gradients at cell edges, never the offset jump.
    float3 scanGround(texture2d<float> albedo,texture2d<float> relief,
                      float2 st,float2 dx,float2 dy,float mean) {
        constexpr sampler s(coord::normalized,filter::linear,mip_filter::linear,
                            address::repeat,max_anisotropy(4));
        float2 grid=float2(st.x-st.y*0.57735027,st.y*1.15470054)*1.32;
        float2 base=floor(grid), f=fract(grid);
        float flip=step(1.0,f.x+f.y);
        float2 b=mix(f,1.0-f,flip);
        float3 w=float3(1.0-b.x-b.y,b.x,b.y);
        w=w*w*w;
        w/=w.x+w.y+w.z;
        float2 ids[3]={base+flip,base+float2(1.0-flip,flip),base+float2(flip,1.0-flip)};
        float3 result=0;
        for(int i=0;i<3;i++) {
            float2 offset=patchOffset(ids[i]);
            // Quarter turns break up parallel cracks. Rotate the texture
            // footprint with the scan and take slopes back to world space.
            float r=step(0.5,offset.x);
            float2x2 turn=float2x2(float2(1.0-r,r),float2(-r,1.0-r));
            float2 q=turn*st+offset;
            float3 rgb=albedo.sample(s,q,gradient2d(turn*dx,turn*dy)).rgb;
            float2 slope=relief.sample(s,q,gradient2d(turn*dx,turn*dy)).rg*2.0-1.0;
            result+=w[i]*float3(dot(rgb,float3(0.25,0.65,0.1))/mean,slope*turn);
        }
        return result;
    }
    """
}
