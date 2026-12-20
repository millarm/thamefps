import MetalKit
import SceneKit

/// One set of world-space scans shared by every street tile and capture camera.
final class Ground {
    private let maps:[String:MTLTexture]
    init(_ gpu:MTLDevice) {
        let loader=MTKTextureLoader(device:gpu)
        var textures=[String:MTLTexture]()
        for (prefix,id) in [("road","asphalt_02"),("path","asphalt_04"),("lawn","grass_ground"),("leaf","leafy_grass"),("bark","bark_willow_02"),
                            ("old","red_bricks_04"),("house","brick_wall_09"),("render","white_stucco")] {
            for (suffix,kind) in [("Color","diff"),("Relief","nor_dx")] {
                let name="\(id)_\(kind)_2k"
                let url=Bundle.main.url(forResource:name,withExtension:"jpg")!
                let texture=try! loader.newTexture(URL:url,options:[
                    .SRGB:kind=="diff",.generateMipmaps:true,.origin:MTKTextureLoader.Origin.topLeft.rawValue])
                precondition(texture.width==2048 && texture.height==2048 && texture.mipmapLevelCount==12)
                textures[prefix+suffix]=texture
            }
        }
        maps=textures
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
