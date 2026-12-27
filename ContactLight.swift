import SceneKit
import MetalKit

/// Short-range diffuse contact shading. Main-camera captures and gameplay
/// share the same render path. Reflection cameras keep their baked lighting.
final class ContactLight {
    static let capture=ContactLight(MTLCreateSystemDefaultDevice()!)
    private let pipeline, composite, markState, enlargeState:MTLRenderPipelineState
    /// Marks for the live picture, which keeps its highlights.
    private let wideMark:MTLRenderPipelineState
    let combat:CombatLight
    private lazy var finish=Finish(pipeline.device)
    private lazy var steady=SteadyPicture(pipeline.device)
    /// Frames combined for each picture that is not live. One leaves them single.
    /// Each picture follows on from the last one taken, as in play.
    static var rolling=false
    static var shotFrames=1, shotScale=1.0, shotStep=0.0
    /// Places the camera a number of frames before the picture.
    static var approach:((Int)->Void)?
    private var scaled:MTLTexture?
    private let tileStorage:Bool
    private var depthRead=false, halved=false
    /// Set for pictures of the finished image. Checks leave it off.
    static var finishShots=false
    private let auditStorage=CommandLine.arguments.contains("--audit-msaa")
    private let enabled = !CommandLine.arguments.contains("--no-contact-light")
    private var shade:MTLTexture?, depth:MTLTexture?, resolved:MTLTexture?, multisample:MTLTexture?
    private lazy var queue=pipeline.device.makeCommandQueue()!

    init(_ device:MTLDevice) {
        // Only the two multisample attachments live entirely inside the
        // SceneKit render pass. The resolved depth, contact mask and final
        // colour are sampled, blended or presented after the pass ends.
        tileStorage=device.supportsFamily(.apple1) && !CommandLine.arguments.contains("--private-msaa")
        let offsets=CommandLine.arguments.contains("--wide-contact") ? "#define WIDE_OFFSETS 1\n":""
        let library=try! device.makeLibrary(source:offsets+Self.source+"\n"+MarkDisplay.source+CombatLight.source,options:nil)
        let d=MTLRenderPipelineDescriptor()
        d.label="Short-range contact light"
        d.vertexFunction=library.makeFunction(name:"screen")
        d.fragmentFunction=library.makeFunction(name:"contact")
        let rgb=d.colorAttachments[0]!
        rgb.pixelFormat = .r8Unorm
        pipeline=try! device.makeRenderPipelineState(descriptor:d)
        d.label="Depth-aware contact filter"
        d.fragmentFunction=library.makeFunction(name:"filterContact")
        rgb.pixelFormat = .bgra8Unorm_srgb
        rgb.isBlendingEnabled=true
        rgb.sourceRGBBlendFactor = .zero
        rgb.destinationRGBBlendFactor = .sourceColor
        rgb.sourceAlphaBlendFactor = .zero
        rgb.destinationAlphaBlendFactor = .one
        composite=try! device.makeRenderPipelineState(descriptor:d)
        d.label="Pulse residue"
        d.vertexFunction=library.makeFunction(name:"markVertex")
        d.fragmentFunction=library.makeFunction(name:"markFragment")
        rgb.sourceRGBBlendFactor = .sourceAlpha
        rgb.destinationRGBBlendFactor = .oneMinusSourceAlpha
        markState=try! device.makeRenderPipelineState(descriptor:d)
        rgb.pixelFormat=Finish.format
        wideMark=try! device.makeRenderPipelineState(descriptor:d)
        combat=CombatLight(device,library)
        let e=MTLRenderPipelineDescriptor(), enlarger=try! device.makeLibrary(source:Self.enlargeSource,options:nil)
        e.label="Enlarge scene"
        e.vertexFunction=enlarger.makeFunction(name:"enlargeVertex")
        e.fragmentFunction=enlarger.makeFunction(name:"enlargeFragment")
        e.colorAttachments[0].pixelFormat = .bgra8Unorm_srgb
        enlargeState=try! device.makeRenderPipelineState(descriptor:e)
    }

    func render(_ renderer:SCNRenderer,_ time:Double,_ rect:CGRect,_ buffer:MTLCommandBuffer,_ output:MTLTexture,_ samples:Int,scale:Double=1,finished:Bool=false,live:Bool=true) {
        // At full scale the scene is drawn straight into the output.
        let reduced=finished || scale<0.999, format=finished ? Finish.format:output.pixelFormat
        if reduced && (scaled?.width != output.width || scaled?.height != output.height || scaled?.pixelFormat != format) {
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:output.width,height:output.height,mipmapped:false)
            d.storageMode = .private;d.usage=[.renderTarget,.shaderRead]
            scaled=output.device.makeTexture(descriptor:d)!
        }
        let target=reduced ? scaled!:output
        let full=rect
        let rect=reduced ? CGRect(x:0,y:0,width:(full.width*scale).rounded(),height:(full.height*scale).rounded()):full
        let combining=finished && SteadyPicture.on && live
        let shift=combining ? steady.next():.zero
        var picture:MTLTexture?
        if finished && !combining {steady.forget()}
        defer {
            if let picture,let eye=renderer.pointOfView {
                finish.draw(target,(resolved ?? depth)!,nil,rect,full,eye,renderer.usesReverseZ,buffer,output,combat.hurt,steady:picture)
            } else if finished,let eye=renderer.pointOfView {
                finish.draw(target,(resolved ?? depth)!,enabled ? shade:nil,rect,full,eye,renderer.usesReverseZ,buffer,output,combat.hurt)
            } else if reduced {enlarge(target,rect,full,buffer,output)}
        }
        if depth?.width != target.width || depth?.height != target.height || depth?.sampleCount != samples || depthRead != (enabled || finished) || halved != finished || multisample?.pixelFormat != (samples>1 ? target.pixelFormat:nil) {
            depthRead=enabled || finished;halved=finished
            func attachment(_ format:MTLPixelFormat,_ count:Int,_ readable:Bool,_ part:Int=1)->MTLTexture {
                let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:(target.width+part-1)/part,height:(target.height+part-1)/part,mipmapped:false)
                d.storageMode = .private
                d.usage=readable ? [.renderTarget,.shaderRead]:.renderTarget
                d.sampleCount=count
                if count>1 {
                    d.textureType = .type2DMultisample
                    if tileStorage && !readable {
                        d.storageMode = .memoryless
                        if let texture=target.device.makeTexture(descriptor:d) {return texture}
                        d.storageMode = .private
                    }
                }
                return target.device.makeTexture(descriptor:d)!
            }
            shade=enabled ? attachment(.r8Unorm,1,true,finished ? 2:1):nil
            depth=attachment(.depth32Float,samples,depthRead && samples==1)
            resolved=depthRead && samples>1 ? attachment(.depth32Float,1,true):nil
            multisample=samples>1 ? attachment(target.pixelFormat,samples,false):nil
            if auditStorage {
                let active=[multisample,depth,resolved,shade].compactMap{$0}
                let transient=active.filter{$0.storageMode == .memoryless}
                precondition(transient.allSatisfy{$0.sampleCount>1 && $0.usage == .renderTarget})
                print("MSAA storage",target.width,target.height,samples,transient.count,
                      active.reduce(0){$0+$1.allocatedSize},active.filter{$0.sampleCount>1}.reduce(0){$0+$1.allocatedSize})
            }
        }
        let pass=MTLRenderPassDescriptor()
        let color=pass.colorAttachments[0]!
        color.texture=multisample ?? target
        color.loadAction = .clear
        color.storeAction=samples>1 ? .multisampleResolve:.store
        if samples>1 {color.resolveTexture=target}
        let z=pass.depthAttachment!
        z.texture=depth
        z.loadAction = .clear
        z.storeAction=depthRead ? (samples>1 ? .multisampleResolve:.store):.dontCare
        z.clearDepth=renderer.usesReverseZ ? 0:1
        if let resolved {z.resolveTexture=resolved;z.depthResolveFilter = .sample0}
        if let eye=renderer.pointOfView?.position {
            world.vehicles.orderGlass(P(Double(eye.x),Double(eye.z)))
        }
        renderer.render(atTime:time,viewport:rect.offsetBy(dx:CGFloat(shift.x),dy:CGFloat(shift.y)),commandBuffer:buffer,passDescriptor:pass)
        if finished {combat.gather(equipment.shown)}
        func combine() {
            guard combining,let eye=renderer.pointOfView else {return}
            let effects = !(equipment.marks.isEmpty && combat.isEmpty)
            picture=steady.draw(target,(resolved ?? depth)!,enabled ? shade:nil,rect,full.size,shift,eye,renderer.usesReverseZ,
                                drone,combat.beaming,effects,buffer)
        }
        guard enabled,let lens=renderer.pointOfView?.camera else {combine();return}
        let overlay=MTLRenderPassDescriptor()
        overlay.colorAttachments[0].texture=shade
        overlay.colorAttachments[0].loadAction = .dontCare
        overlay.colorAttachments[0].storeAction = .store
        let draw=buffer.makeRenderCommandEncoder(descriptor:overlay)!
        draw.label="Contact shading"
        draw.setRenderPipelineState(pipeline)
        let x=Int(rect.minX), y=Int(rect.minY), w=Int(rect.width), h=Int(rect.height)
        // The live picture works at half size and the finish blends it back
        // along edges, which costs a quarter as much.
        var pitch:Int32=finished ? 2:1
        if finished {draw.setScissorRect(MTLScissorRect(x:0,y:0,width:(w+1)/2,height:(h+1)/2))}
        else {draw.setScissorRect(MTLScissorRect(x:x,y:y,width:w,height:h))}
        draw.setFragmentBytes(&pitch,length:4,index:2)
        let focal=0.5*Double(h)/tan(Double(lens.fieldOfView)*Double.pi/360)
        var lensData=SIMD4<Float>(Float(lens.zNear),Float(lens.zFar),Float(focal),renderer.usesReverseZ ? 1:0)
        var bounds=SIMD4<Int32>(Int32(x),Int32(y),Int32(x+w-1),Int32(y+h-1))
        draw.setFragmentBytes(&lensData,length:16,index:0)
        draw.setFragmentBytes(&bounds,length:16,index:1)
        draw.setFragmentTexture(resolved ?? depth,index:0)
        draw.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        draw.endEncoding()

        // The finish applies the shade itself, so the live picture only needs
        // this pass while pulse marks are showing.
        combine()
        if finished && equipment.marks.isEmpty && combat.isEmpty {return}
        // Effects go on top of the combined picture, at the size of the display.
        let place=picture==nil ? rect:CGRect(origin:.zero,size:full.size), reach=focal*Double(place.height/rect.height)
        if picture != nil {
            lensData.z=Float(reach)
            lensData.w=Float(rect.height/full.height)*(renderer.usesReverseZ ? 1:-1)
        }
        overlay.colorAttachments[0].texture=picture ?? target
        overlay.colorAttachments[0].loadAction = .load
        let blend=buffer.makeRenderCommandEncoder(descriptor:overlay)!
        blend.label="Depth-aware contact filter"
        if !finished {blend.setRenderPipelineState(composite)}
        blend.setScissorRect(MTLScissorRect(x:Int(place.minX),y:Int(place.minY),width:Int(place.width),height:Int(place.height)))
        blend.setFragmentBytes(&lensData,length:16,index:0)
        blend.setFragmentBytes(&bounds,length:16,index:1)
        blend.setFragmentTexture(resolved ?? depth,index:0)
        blend.setFragmentTexture(shade,index:1)
        if !finished {blend.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)}
        if let eye=renderer.pointOfView {
            equipment.marks.encode(blend,finished ? wideMark:markState,eye,place,reach)
            if finished {combat.encode(blend,eye,place,reach)}
        }
        blend.endEncoding()
    }

    /// Catmull-Rom enlargement of the reduced scene.
    private func enlarge(_ scene:MTLTexture,_ part:CGRect,_ full:CGRect,_ buffer:MTLCommandBuffer,_ output:MTLTexture) {
        let pass=MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture=output
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        let draw=buffer.makeRenderCommandEncoder(descriptor:pass)!
        draw.label="Enlarge scene"
        draw.setRenderPipelineState(enlargeState)
        draw.setScissorRect(MTLScissorRect(x:Int(full.minX),y:Int(full.minY),width:Int(full.width),height:Int(full.height)))
        var map=SIMD4<Float>(Float(full.minX),Float(full.minY),Float(part.width/full.width),Float(part.height/full.height))
        var size=SIMD2<Float>(Float(part.width),Float(part.height))
        draw.setFragmentBytes(&map,length:16,index:0)
        draw.setFragmentBytes(&size,length:8,index:1)
        draw.setFragmentTexture(scene,index:0)
        draw.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        draw.endEncoding()
    }

    private static let enlargeSource="""
    #include <metal_stdlib>
    using namespace metal;
    vertex float4 enlargeVertex(uint i [[vertex_id]]) {return float4(i==1 ? 3:-1,i==2 ? 3:-1,0,1);}
    fragment float4 enlargeFragment(float4 at [[position]],constant float4 &map [[buffer(0)]],
                                    constant float2 &size [[buffer(1)]],texture2d<float> scene [[texture(0)]]) {
        constexpr sampler s(coord::pixel,filter::linear,address::clamp_to_edge);
        float2 p=(at.xy-map.xy)*map.zw, c=floor(p-0.5)+0.5, f=p-c;
        float2 w0=f*(-0.5+f*(1-0.5*f)), w1=1+f*f*(-2.5+1.5*f), w2=f*(0.5+f*(2-1.5*f)), w3=f*f*(-0.5+0.5*f);
        float2 w12=w1+w2, limit=size-0.5;
        float2 a=clamp(c-1,0.5,limit), b=clamp(c+w2/w12,0.5,limit), d=clamp(c+2,0.5,limit);
        // Five bilinear taps. The four weak corners are left out.
        float3 sum=scene.sample(s,float2(b.x,a.y)).rgb*(w12.x*w0.y)+scene.sample(s,float2(a.x,b.y)).rgb*(w0.x*w12.y)
            +scene.sample(s,b).rgb*(w12.x*w12.y)+scene.sample(s,float2(d.x,b.y)).rgb*(w3.x*w12.y)
            +scene.sample(s,float2(b.x,d.y)).rgb*(w12.x*w3.y);
        float weight=w12.x*w0.y+w0.x*w12.y+w12.x*w12.y+w3.x*w12.y+w12.x*w3.y;
        return float4(saturate(sum/weight),1);
    }
    """

    func shot(_ renderer:SCNRenderer,_ time:Double,_ size:CGSize,_ mode:SCNAntialiasingMode)->NSImage {
        // Offscreen frames have no AppKit run-loop turn to publish changes.
        SCNTransaction.flush()
        let w=Int(size.width), h=Int(size.height)
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm_srgb,width:w,height:h,mipmapped:false)
        d.storageMode = .shared
        d.usage = .renderTarget
        let output=queue.device.makeTexture(descriptor:d)!
        let command=queue.makeCommandBuffer()!
        let samples=Self.finishShots && (Self.shotFrames>1 || Self.rolling) ? 1:mode == .multisampling4X ? 4:(mode == .multisampling2X ? 2:1)
        if Self.finishShots && Self.shotFrames>1 {
            // Lead up to the picture as play would, one buffer for each frame.
            steady.forget()
            for i in 1..<Self.shotFrames {
                Self.approach?(Self.shotFrames-i);SCNTransaction.flush()
                let lead=queue.makeCommandBuffer()!
                render(renderer,time-Double(Self.shotFrames-i)*Self.shotStep,CGRect(origin:.zero,size:size),lead,output,samples,scale:Self.shotScale,finished:true)
                lead.commit()
            }
            Self.approach?(0);SCNTransaction.flush()
        }
        render(renderer,time,CGRect(origin:.zero,size:size),command,output,samples,scale:Self.finishShots ? Self.shotScale:1,
               finished:Self.finishShots,live:Self.shotFrames>1 || Self.rolling)
        command.commit()
        command.waitUntilCompleted()
        precondition(command.status == .completed,"Contact capture failed: \(String(describing:command.error))")
        var data=Data(count:4*w*h)
        data.withUnsafeMutableBytes {p in
            output.getBytes(p.baseAddress!,bytesPerRow:w*4,from:MTLRegionMake2D(0,0,w,h),mipmapLevel:0)
        }
        let info=CGBitmapInfo.byteOrder32Little.union(CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedFirst.rawValue))
        let cg=CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:w*4,
                       space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:info,provider:CGDataProvider(data:data as CFData)!,
                       decode:nil,shouldInterpolate:false,intent:.defaultIntent)!
        return NSImage(cgImage:cg,size:size)
    }

    private static let source="""
    #include <metal_stdlib>
    using namespace metal;
    vertex float4 screen(uint id [[vertex_id]]) {
        return float4(id==1 ? 3.0:-1.0,id==2 ? 3.0:-1.0,0,1);
    }
    // The last number is positive for reverse depth. Its size is the number of
    // depth pixels for each pixel drawn, or zero for one.
    inline int2 texel(float2 at,float4 lens) {return int2(at*(lens.w==0.0 ? 1.0:abs(lens.w)));}
    inline float depthAt(depth2d<float,access::read> z,int2 q,float4 lens) {
        float d=z.read(uint2(q));
        float a=lens.w>0.0 ? d:1.0-d;
        return lens.x/(a+(1.0-a)*lens.x/lens.y);
    }
    fragment half4 contact(float4 at [[position]],depth2d<float,access::read> z [[texture(0)]],
                           constant float4 &lens [[buffer(0)]],constant int4 &bounds [[buffer(1)]],
                           constant int &pitch [[buffer(2)]]) {
        int2 p=min(int2(at.xy)*pitch,bounds.zw);
        float2 position=float2(p)+0.5;
        float centre=depthAt(z,p,lens);
        if (centre<0.72 || centre>37.0) return half4(1);
        // Reconstruct a normal using the less discontinuous neighbour on
        // each axis. Reject samples across a silhouette or on the same plane.
        float2 offset=position-0.5*float2(bounds.xy+bounds.zw+1);
        float3 eye=float3(offset/lens.z,1);
        float scale=centre/lens.z;
        float3 tangent[2];
        for (int i=0;i<2;i++) {
            int2 axis=i==0 ? int2(1,0):int2(0,1);
            float a=depthAt(z,max(p-axis,bounds.xy),lens)-centre;
            float b=depthAt(z,min(p+axis,bounds.zw),lens)-centre;
            float s=abs(a)<abs(b) ? -a:b;
            tangent[i]=float3(float2(axis)*scale,0)+eye*s;
        }
        float3 n=normalize(cross(tangent[1],tangent[0]));
        float sum=0;
        // Bound the footprint close to the camera. The staggered
        // sample directions stay fixed in screen space, including during pause.
        float phase=fract(52.982*fract(dot(at.xy,float2(.06711056,.00583715))));
        float angle=phase*.785398;
        float2 rotation=float2(cos(angle),sin(angle));
        float radial=fract(dot(at.xy,float2(.75487767,.56984029)));
        float radius=clamp(0.59/scale,3.0,48.0);
        // A ray and its opposite share their rotation and sample radii.
        // Round before mirroring, then clip each direction independently.
        const float2 rays[4]={float2(1,0),float2(.707,.707),float2(0,1),float2(-.707,.707)};
        float3 steps=(float3(0,1,2)+radial)/3.0;
        float3 radii=max(1.0,radius*steps*steps);
        // Offsets span at most 48 pixels. Clip the limits before narrowing
        // so even very large targets keep full-width absolute coordinates.
        #ifdef WIDE_OFFSETS
        typedef int2 Offset;
        #else
        typedef short2 Offset;
        #endif
        Offset lo=Offset(max(bounds.xy-p,int2(-64)));
        Offset hi=Offset(min(bounds.zw-p,int2(64)));
        #pragma clang loop unroll(full)
        for (int i=0;i<4;i++) {
            float2 horizon=0;
            float2 ray=rays[i];
            float2 dir=float2(ray.x*rotation.x-ray.y*rotation.y,dot(ray,rotation.yx));
            #pragma clang loop unroll(full)
            for (int j=0;j<3;j++) {
                Offset delta=Offset(round(dir*radii[j]));
                #pragma clang loop unroll(full)
                for (int k=0;k<2;k++) {
                    Offset shift=clamp(k==0 ? delta:-delta,lo,hi);
                    float sampleZ=depthAt(z,p+int2(shift),lens);
                    float3 d=eye*(sampleZ-centre)+float3(float2(shift)*(sampleZ/lens.z),0);
                    float dist2=dot(d,d);
                    float angle=(dot(n,d)-(.002+scale*.12))*rsqrt(max(dist2,1e-8));
                    float falloff=saturate(1.0-dist2*1.6);
                    horizon[k]=max(horizon[k],(angle-.06)*falloff);
                }
                dir=float2(.966*dir.x-.259*dir.y,.259*dir.x+.966*dir.y);
            }
            sum+=horizon.x+horizon.y;
        }
        float fade=smoothstep(.72,1.3,centre)*(1.0-smoothstep(22.0,37.0,centre));
        return half4(1.0-min(.57,sum*.139)*fade);
    }
    fragment half4 filterContact(float4 position [[position]],depth2d<float,access::read> z [[texture(0)]],
                                 texture2d<half,access::read> shade [[texture(1)]],
                                 constant float4 &lens [[buffer(0)]],constant int4 &bounds [[buffer(1)]]) {
        int2 p=int2(position.xy);
        float centre=depthAt(z,p,lens);
        if (centre<.72 || centre>37.0) return half4(1);
        // Avoid spreading shadow across depth breaks, especially from
        // trees onto the skyline and from the gun onto the street.
        float tolerance=.012+centre*2.7/lens.z;
        float sum=0,weights=0;
        for (int j=-1;j<=1;j++) for (int i=-1;i<=1;i++) {
            int2 q=clamp(p+int2(i,j),bounds.xy,bounds.zw);
            float dz=(depthAt(z,q,lens)-centre)/tolerance;
            float w=1.0/(1.0+dz*dz);
            weights+=w;
            sum+=w*float(shade.read(uint2(q)).r);
        }
        return half4(sum/weights);
    }
    """
}
