// Run from the repository root. Compile the actual Metal source in both
// modes and compare the unfiltered R8 masks before display quantisation.
// Synthetic depth includes fine relief, broad planes, steps and distant sky.
import MetalKit
let device=MTLCreateSystemDefaultDevice()!
let code=try String(contentsOfFile:"ContactLight.swift",encoding:.utf8).components(separatedBy:"private static let source=\"\"\"")[1].components(separatedBy:"\"\"\"")[0]
let lib=try device.makeLibrary(source:code,options:nil)
let wide=try device.makeLibrary(source:"#define WIDE_OFFSETS 1\n"+code,options:nil)
let queue=device.makeCommandQueue()!
let width=1920,height=1080
func texture(_ format:MTLPixelFormat)->MTLTexture {
    let spec=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:width,height:height,mipmapped:false)
    spec.storageMode = .private; spec.usage=[.shaderRead,.renderTarget]
    return device.makeTexture(descriptor:spec)!
}
let depth=texture(.depth32Float)
let target=texture(.r8Unorm)
let d=MTLRenderPipelineDescriptor()
d.vertexFunction=lib.makeFunction(name:"screen")
let gen=try device.makeLibrary(source:"""
#include <metal_stdlib>
using namespace metal;
struct Sample {float z [[depth(any)]];};
fragment Sample surface(float4 p [[position]],constant float4 &lens [[buffer(0)]]) {
    float z=1.0+p.y*.021;
    z+=fract(p.x/104.0)<.1 ? -.3:0;
    z+=p.x>1370.0 ? 70.0:0;
    z+=fract(p.y/87.0)<.25 ? 0.6:0;
    z+=p.x<640.0 ? .19*sin(.1*p.x)*sin(.2*p.y):0;
    float t=(lens.x/z-lens.x/lens.y)/(1.0-lens.x/lens.y);
    return {lens.w>0.5 ? t:1.0-t};
}
""", options:nil)
d.fragmentFunction=gen.makeFunction(name:"surface")
d.depthAttachmentPixelFormat = .depth32Float
let generate=try device.makeRenderPipelineState(descriptor:d)
let zState=MTLDepthStencilDescriptor()
zState.depthCompareFunction = .always;zState.isDepthWriteEnabled=true
let write=device.makeDepthStencilState(descriptor:zState)!
d.depthAttachmentPixelFormat = .invalid
let rgb=d.colorAttachments[0]!
rgb.pixelFormat = .r8Unorm
let filters=try [wide,lib].map { shader in
    d.fragmentFunction=shader.makeFunction(name:"contact")
    return try device.makeRenderPipelineState(descriptor:d)
}
func audit(_ bounds:SIMD4<Int32>,_ reverse:Bool) {
    var box=bounds
    var lens=SIMD4<Float>(0.035,400,813,reverse ? 1:0)
    let viewport=MTLScissorRect(x:Int(box.x),y:Int(box.y),width:Int(box.z-box.x+1),height:Int(box.w-box.y+1))
    let cmd=queue.makeCommandBuffer()!
    let pass=MTLRenderPassDescriptor()
    pass.depthAttachment.texture=depth
    pass.depthAttachment.loadAction = .clear;pass.depthAttachment.storeAction = .store
    let fill=cmd.makeRenderCommandEncoder(descriptor:pass)!
    fill.setRenderPipelineState(generate);fill.setDepthStencilState(write)
    fill.setFragmentBytes(&lens,length:16,index:0)
    fill.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);fill.endEncoding()
    pass.depthAttachment.texture=nil
    let color=pass.colorAttachments[0]!
    color.loadAction = .clear;color.storeAction = .store
    cmd.commit();cmd.waitUntilCompleted();precondition(cmd.status == .completed)
    color.texture=target;color.clearColor=MTLClearColorMake(1,1,1,1)
    var times=[[Double](),[Double]()]
    var images=[[UInt8]]()
    for i in 0..<44 {
        for k in (i%2==0 ? [0,1]:[1,0]) {
            autoreleasepool {
                let work=queue.makeCommandBuffer()!
                for _ in 0..<3 {
                    let e=work.makeRenderCommandEncoder(descriptor:pass)!
                    e.setScissorRect(viewport);e.setRenderPipelineState(filters[k])
                    e.setFragmentBytes(&lens,length:16,index:0);e.setFragmentBytes(&box,length:16,index:1)
                    e.setFragmentTexture(depth,index:0)
                    e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
                }
                let bytes=width*height
                var readback:MTLBuffer?
                if i==0 {
                    readback=device.makeBuffer(length:bytes,options:.storageModeShared)!
                    let b=work.makeBlitCommandEncoder()!
                    b.copy(from:target,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(),sourceSize:MTLSize(width:width,height:height,depth:1),to:readback!,destinationOffset:0,destinationBytesPerRow:width,destinationBytesPerImage:bytes)
                    b.endEncoding()
                }
                work.commit();work.waitUntilCompleted();precondition(work.status == .completed)
                if let readback {images.append(Array(UnsafeBufferPointer(start:readback.contents().assumingMemoryBound(to:UInt8.self),count:bytes)))}
                if i>=4 {times[k].append(1000/3*(work.gpuEndTime-work.gpuStartTime))}
            }
        }
    }
    precondition(images[0]==images[1],"Contact mask differs for \(bounds)")
    let shaded=images[0].filter{$0<250}.count
    precondition(shaded>viewport.width*viewport.height/100 && shaded<viewport.width*viewport.height)
    let medians=times.map { samples -> Double in
        let sorted=samples.sorted()
        return (sorted[19]+sorted[20])/2
    }
    print("Viewport",bounds,"reverse Z",reverse,"identical masks,",shaded,"shaded pixels, median ms (wide, narrow)",medians)
}
for reversed in [true,false] {
    audit([0,0,1919,1079],reversed)
    audit([451,51,1407,832],reversed)
}
