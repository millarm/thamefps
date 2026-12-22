// Run with swift check_atlases.swift after an ASTC build on Apple silicon.
// Compare decoded linear RGB on the GPU, including the mip levels used by
// distant surfaces. Reading the source JPEG alone misses upload errors.
import MetalKit

let gpu=MTLCreateSystemDefaultDevice()!
let loader=MTKTextureLoader(device:gpu)
let library=try gpu.makeLibrary(source:"""
#include <metal_stdlib>
using namespace metal;
kernel void compare(texture2d<float,access::read> source [[texture(0)]],
                    texture2d<float,access::read> packedImage [[texture(1)]],
                    device float4 *result [[buffer(0)]],
                    constant uint &level [[buffer(1)]],
                    uint2 tile [[thread_position_in_grid]]) {
    uint2 size=uint2(source.get_width(level),source.get_height(level));
    float4 sum=0;
    for (uint j=0;j<8;j++) {
        uint2 p=uint2(tile.x,tile.y*8+j);
        if (p.y>=size.y) break;
        float3 error=abs(source.read(p,level).rgb-packedImage.read(p,level).rgb);
        sum+=float4(error,dot(error,error));
    }
    result[tile.y*size.x+tile.x]=sum;
}
""", options:nil)
let pipeline=try gpu.makeComputePipelineState(function:library.makeFunction(name:"compare")!)
let queue=gpu.makeCommandQueue()!
let root=URL(fileURLWithPath:CommandLine.arguments.dropFirst().first ?? "build/Thame.app").appendingPathComponent("Contents/Resources")
var decoded=0,packed=0
for name in ["Vehicles","Water","Reflections","Streetscape"] {
    try autoreleasepool {
        let a=try loader.newTexture(URL:root.appendingPathComponent(name+".jpg"),
                                    options:[.generateMipmaps:true,.SRGB:true])
        let b=try loader.newTexture(URL:root.appendingPathComponent(name+".ktx"),options:[:])
        precondition(b.width==a.width && b.height==a.height && b.pixelFormat == .astc_4x4_srgb)
        precondition(b.mipmapLevelCount==(name=="Vehicles" || name=="Reflections" ? 4:3))
        decoded+=a.allocatedSize
        packed+=b.allocatedSize
        for l in 0..<b.mipmapLevelCount {
            var level=UInt32(l)
            let w=a.width>>l,h=a.height>>l,rows=(h+7)/8
            let out=gpu.makeBuffer(length:w*rows*16)!
            let cmd=queue.makeCommandBuffer()!, enc=cmd.makeComputeCommandEncoder()!
            enc.setComputePipelineState(pipeline)
            enc.setTexture(a,index:0)
            enc.setTexture(b,index:1)
            enc.setBuffer(out,offset:0,index:0)
            enc.setBytes(&level,length:4,index:1)
            enc.dispatchThreads(MTLSize(width:w,height:rows,depth:1),
                                threadsPerThreadgroup:MTLSize(width:8,height:8,depth:1))
            enc.endEncoding()
            cmd.commit()
            cmd.waitUntilCompleted()
            precondition(cmd.status == .completed)
            let ptr=out.contents().assumingMemoryBound(to:SIMD4<Float>.self)
            var sum=SIMD4<Double>()
            for i in 0..<w*rows {sum += SIMD4<Double>(ptr[i])}
            let mean=sum/Double(w*h), rms=sqrt(mean.w/3)
            print(name,l,"mean absolute RGB",mean.x,mean.y,mean.z,"RMS",rms)
            precondition(max(mean.x,mean.y,mean.z)<0.015 && rms<0.022)
        }
    }
}
print("Decoded and compressed Metal allocations in bytes",decoded,packed)
precondition(packed*3<decoded)
