import MetalKit
import SceneKit
import simd

/// A small light-space height map follows the target. XY store its snapped
/// origin, Z the highest caster. Keeping the origin in the same render pass
/// avoids updating every world material when the drone moves.
final class DroneShadow {
    private let pipeline:MTLRenderPipelineState
    let texture:MTLTexture
    private var parts=[(SCNNode,MTLBuffer,Int)]()
    private var colours=[MTLBuffer]()
    var mirrorCentre:V? {
        guard let body,!body.isHidden else {return nil}
        return V(body.simdWorldPosition)
    }
    func drawMirror(_ encoder:MTLRenderCommandEncoder) {
        for (i,part) in parts.enumerated() {
            var transform=part.0.simdWorldTransform
            encoder.setVertexBytes(&transform,length:64,index:0)
            encoder.setVertexBuffer(part.1,offset:0,index:3)
            encoder.setVertexBuffer(colours[i],offset:0,index:4)
            encoder.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:part.2)
        }
    }
    private weak var body:SCNNode?
    private var cleared=false
    private(set) var submissions=0
    private(set) var triangles=0
    static let side=256
    private let extent:Float
    private var focus:SIMD3<Float>?
    private var strength:Float=1
    init(_ device:MTLDevice,extent:Float=4) {
        self.extent=extent
        let code="""
        #include <metal_stdlib>
        using namespace metal;
        struct Point { float4 position [[position]]; float h; };
        vertex Point sunlightVertex(uint i [[vertex_id]],
              const device float3 *mesh [[buffer(0)]],
              constant float4x4 &model [[buffer(1)]], constant float2 &origin [[buffer(2)]]) {
            float3 p=(model*float4(mesh[i],1.0)).xyz;
            float2 q=p.xz+float2(1.38,-0.77)*p.y-origin;
            return {float4(q*float2(1.0,-1.0)*\(2/extent),0.5,1.0),p.y};
        }
        fragment float4 sunlightHeight(Point p [[stage_in]]) { return float4(0,0,p.h,0); }
        """
        let functions=try! device.makeLibrary(source:code,options:nil)
        let desc=MTLRenderPipelineDescriptor()
        desc.vertexFunction=functions.makeFunction(name:"sunlightVertex")
        desc.fragmentFunction=functions.makeFunction(name:"sunlightHeight")
        let attachment=desc.colorAttachments[0]!
        attachment.pixelFormat = .rgba32Float
        attachment.writeMask = .blue
        attachment.isBlendingEnabled=true
        attachment.rgbBlendOperation = .max
        attachment.sourceRGBBlendFactor = .one
        attachment.destinationRGBBlendFactor = .one
        pipeline=try! device.makeRenderPipelineState(descriptor:desc)
        let spec=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba32Float,width:Self.side,height:Self.side,mipmapped:false)
        spec.usage=[.shaderRead,.renderTarget]; spec.storageMode = .private
        texture=device.makeTexture(descriptor:spec)!
        texture.label="Drone sunlight"
    }

    /// Extract exactly the SCNBox, torus, sphere and cylinder triangles before
    /// batching. Each group retains its live pivot, including the warning lens.
    func capture(_ drone:SCNNode,_ moving:[SCNNode]) {
        // SceneKit defers tessellation until the transaction commits. Reading
        // earlier returns unit-size template meshes even for tiny rotor blades.
        SCNTransaction.flush()
        body=drone
        for pivot in [drone]+moving {
            var points=[SIMD3<Float>](), tints=[SIMD4<Float>]()
            for child in pivot.childNodes {
                guard let g=child.geometry, let s=g.sources(for:.vertex).first else {continue}
                precondition(s.usesFloatComponents && s.bytesPerComponent==4 && s.componentsPerVector>=3)
                let finish=g.firstMaterial!
                let rgb=(finish.diffuse.contents as! NSColor).usingColorSpace(.sRGB)!
                func linear(_ v:CGFloat)->Float {Float(v<=0.04045 ? v/12.92:pow((v+0.055)/1.055,2.4))}
                let glow=(finish.emission.contents as? NSColor)?.usingColorSpace(.sRGB)?.brightnessComponent ?? 0
                let tint=SIMD4<Float>(linear(rgb.redComponent),linear(rgb.greenComponent),linear(rgb.blueComponent),glow>0 ? 1:0)
                let transform=child.simdTransform
                let vertices:[SIMD3<Float>]=s.data.withUnsafeBytes { bytes in
                    (0..<s.vectorCount).map { i in
                        let start=s.dataOffset+i*s.dataStride
                        func component(_ n:Int)->Float {bytes.loadUnaligned(fromByteOffset:start+n*4,as:Float.self)}
                        let q=transform*SIMD4<Float>(component(0),component(1),component(2),1)
                        return SIMD3<Float>(q.x,q.y,q.z)
                    }
                }
                for e in g.elements {
                    precondition(e.primitiveType == .triangles && [1,2,4].contains(e.bytesPerIndex))
                    e.data.withUnsafeBytes { data in
                        for i in 0..<e.primitiveCount*3 {
                            let index:Int
                            switch e.bytesPerIndex {
                            case 1:index=Int(data[i])
                            case 2:index=Int(data.loadUnaligned(fromByteOffset:i*2,as:UInt16.self))
                            default:index=Int(data.loadUnaligned(fromByteOffset:i*4,as:UInt32.self))
                            }
                            points.append(vertices[index]);tints.append(tint)
                        }
                    }
                }
            }
            precondition(!points.isEmpty)
            let mesh=points.withUnsafeBytes {texture.device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}
            triangles+=points.count/3
            parts.append((pivot,mesh,points.count))
            // The larger debris capture is used for shadows only.
            if extent==4 {
                colours.append(tints.withUnsafeBytes {texture.device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!})
            }
        }
    }

    /// The debris pool clones the captured geometry. Rebind the six
    /// transforms to the latest hull, lid, two guards and two rotors.
    func follow(_ nodes:[SCNNode],_ centre:V,_ fade:Double) {
        precondition(parts.count==nodes.count)
        for i in nodes.indices {parts[i].0=nodes[i]}
        body=nodes[0]
        focus=SIMD3<Float>(centre)
        strength=Float(fade)
    }
    func stopFollowing() {body=nil;focus=nil}
    var needsPass:Bool {body?.isHidden==false || !cleared}
    func encode(_ work:MTLCommandBuffer) {
        let active=body?.isHidden==false
        let p=focus ?? body?.simdWorldPosition ?? .zero
        encode(work,p,active,"Moving drone silhouette") { encoder in
            for (pivot,buffer,count) in parts {
                var matrix=pivot.simdWorldTransform
                encoder.setVertexBuffer(buffer,offset:0,index:0)
                encoder.setVertexBytes(&matrix,length:64,index:1)
                encoder.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:count)
            }
        }
    }

    /// The flag and drone use independent height maps with the same projection.
    func encode(_ work:MTLCommandBuffer,_ p:SIMD3<Float>,_ active:Bool,_ label:String,
                draw:(MTLRenderCommandEncoder)->Void) {
        let scale=Float(Self.side)/extent
        var center=floor((SIMD2<Float>(p.x,p.z)+SIMD2<Float>(Sunlight.ray)*p.y)*scale+0.5)/scale
        let pass=MTLRenderPassDescriptor()
        let color=pass.colorAttachments[0]!
        color.texture=texture
        color.loadAction = .clear; color.storeAction = .store
        color.clearColor=MTLClearColorMake(Double(center.x),Double(center.y),-100,active ? Double(strength):0)
        let encoder=work.makeRenderCommandEncoder(descriptor:pass)!
        encoder.label=label
        if active {
            encoder.setRenderPipelineState(pipeline)
            encoder.setVertexBytes(&center,length:8,index:2)
            draw(encoder)
        }
        encoder.endEncoding()
        submissions+=1
        cleared = !active
    }
}

extension Sunlight {
    /// Apply directional shade without replacing the glove weave, emission
    /// or the existing Blinn material highlights. The first-person model is
    /// compressed for near-wall clearance, so soften its shadow boundary.
    @discardableResult
    func lightEquipment(_ root:SCNNode,spill:Bool=false)->[SCNMaterial] {
        var receivers=[SCNMaterial]()
        var seen=Set<ObjectIdentifier>(), bound=0
        root.enumerateChildNodes { node,_ in
            for m in node.geometry?.materials ?? [] where seen.insert(ObjectIdentifier(m)).inserted {
                if let tint=m.emission.contents as? NSColor, tint.usingColorSpace(.sRGB)?.brightnessComponent ?? 0 > 0 {continue}
                m.setValue(SCNMaterialProperty(contents:self.fine),forKey:"townSun")
                var modifiers=m.shaderModifiers ?? [:]
                var fragment=""
                if spill {
                    receivers.append(m)
                    m.setValue(NSValue(scnVector4:SCNVector4Zero),forKey:"pulseLight")
                    fragment="float4 pulseLight;"
                }
                modifiers[.fragment]="""
                #pragma arguments
                texture2d<float> townSun;
                \(fragment)
                #pragma body
                float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
                float2 eye=scn_frame.inverseViewTransform[3].xz;
                float2 uv=(p.xz+float2(1.38,-0.77)*p.y)/128.0+0.5;
                constexpr sampler sm(coord::normalized,filter::nearest,address::repeat);
                if (all(abs(p.xz+float2(1.38,-0.77)*p.y-eye)<47.0)) {
                    float2 f=fract(uv*4096.0-0.5);
                    float4 w=float4(1-f.x,f.x,f.x,1-f.x)*float4(f.y,f.y,1-f.y,1-f.y);
                    float shadow=dot(w,smoothstep(p.y+0.04,p.y+0.16,townSun.gather(sm,uv)));
                    float3 n=normalize((scn_frame.inverseViewTransform*float4(_surface.normal,0)).xyz);
                    float sun=saturate(dot(n,normalize(float3(-1.38,1.0,0.77))));
                    float3 attenuation=mix(float3(0.73,0.80,0.91),float3(0.19,0.28,0.44),smoothstep(0.0,0.72,sun));
                    _output.color.rgb*=mix(float3(1),attenuation,shadow);
                }
                """
                if spill {
                    modifiers[.fragment]! += """

                    // Soft finite emitter at the bore, in camera coordinates.
                    // Undo near-wall view model scaling before attenuation.
                    if (pulseLight.w>0.0) {
                        float3 delta=(pulseLight.xyz-_surface.position)/\(WeaponPose.scale);
                        float d2=dot(delta,delta);
                        float3 L=delta*rsqrt(max(d2,0.00001));
                        float3 N=normalize(_surface.normal);
                        float3 V=-normalize(_surface.position);
                        float wrap=0.62*rsqrt(1.0+16.0*d2);
                        float diffuse=saturate((dot(N,L)+wrap)/(1.0+wrap));
                        float3 H=(L+V)*rsqrt(max(dot(L+V,L+V),0.0001));
                        float highlight=pow(saturate(dot(N,H)),24.0);
                        float energy=2.3*pulseLight.w*(1.0-smoothstep(0.28,0.53,sqrt(d2)))/(1.0+27.0*d2);
                        // A small scattered component catches the parallel barrel
                        // walls where the centre of the emitter is occluded.
                        float scatter=0.05*(1.0-smoothstep(0.06,0.31,sqrt(d2)));
                        float3 reflection=diffuse*(_surface.diffuse.rgb*2.7+0.10)+0.32*highlight+scatter;
                        _output.color.rgb+=float3(0.11,0.82,1.0)*reflection*energy;
                    }
                    """
                }
                m.shaderModifiers=modifiers
                bound+=1
            }
        }
        precondition(bound>=3)
        return receivers
    }
}

extension DroneShadow {
    /// Read the actual caster texture, including the per-frame origin carried
    /// through the render pass. This path is only used by the test executable.
    func checkMotion() {
        let side=Self.side, row=side*16
        let queue=texture.device.makeCommandQueue()!
        let buf=texture.device.makeBuffer(length:row*side,options:.storageModeShared)!
        func grab(_ run:Run)->[SIMD4<Float>] {
            equipment.apply(run)
            world.sunlight.prepare(sc(run.eye))
            let work=queue.makeCommandBuffer()!, copy=work.makeBlitCommandEncoder()!
            copy.copy(from:texture,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(x:0,y:0,z:0),
                      sourceSize:MTLSize(width:side,height:side,depth:1),to:buf,destinationOffset:0,
                      destinationBytesPerRow:row,destinationBytesPerImage:row*side)
            copy.endEncoding();work.commit();work.waitUntilCompleted()
            precondition(work.status == .completed)
            let data=buf.contents().assumingMemoryBound(to:SIMD4<Float>.self)
            return Array(UnsafeBufferPointer(start:data,count:side*side))
        }
        var run=Run()
        let debris=world.sunlight.debris, initialPasses=debris.submissions
        let first=grab(run)
        let count=world.sunlight.updates
        var last=first
        for i in 0...12 {
            run.elapsed=Double(i)*0.19
            run.lock=i>7 ? 1.65:0
            let image=i==0 ? first:grab(run)
            let t=run.target
            let light=P(t.x,t.z)+Sunlight.ray*t.y
            let mid=image[side*(side/2)+side/2]
            precondition(mid.w==1 && abs(mid.z-Float(t.y))<0.7 && mid.z>Float(t.y))
            precondition(distance(P(Double(mid.x),Double(mid.y)),light)<0.012)
            let area=image.lazy.filter{$0.z > -90}.count
            precondition(area>1800 && area<12000)
            for k in 0..<side {
                for j in [k,side*side-side+k,k*side,k*side+side-1] {precondition(image[j].z == -100)}
            }
            last=image
        }
        precondition(zip(first,last).filter{($0.z > -90) != ($1.z > -90)}.count>300)
        precondition(world.sunlight.updates==count)
        precondition(debris.submissions==initialPasses+13)
        for hidden in [Run(exploring:true),Run(result:.clear)] {
            let empty=grab(hidden)
            precondition(empty.allSatisfy{$0.z == -100 && $0.w==0})
            let old=submissions, oldDebris=debris.submissions
            _=grab(hidden)
            precondition(submissions==old && debris.submissions==oldDebris)
            _=grab(Run())
        }
        print("Validated \(triangles) moving triangles, height and silhouette across 13 poses, hidden and restored drone")
    }
}

func renderMovingLight(_ renderer:SCNRenderer) throws {
    let pose=camera.transform, field=camera.camera!.fieldOfView
    defer {
        camera.transform=pose
        camera.camera!.fieldOfView=field
        equipment.apply(Run())
    }
    func save(_ name:String) throws {
        let shot=renderer.daylightShot(atTime:0,with:CGSize(width:1024,height:576),antialiasingMode:.multisampling4X)
        let png=NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.png,properties:[:])!
        try png.write(to:URL(fileURLWithPath:"build/"+name+".png"))
    }
    var run=Run()
    camera.camera!.fieldOfView=56
    camera.position=sc(world.survey.point(P(2.6,28),2.04))
    camera.eulerAngles=sc(V(-0.09,0,0))
    equipment.apply(run)
    gun.isHidden=true
    try save("drone-lit")
    drone.isHidden=true
    try save("drone-empty")
    run.elapsed=0.93
    equipment.apply(run)
    gun.isHidden=true
    try save("drone-bank")
    camera.camera!.fieldOfView=67
    for (name,p) in [("weapon-day",spawn),("weapon-shade",Bank.point(Bank.archX,-2.61))] {
        run=Run()
        run.position=p
        run.yaw=atan2(Bank.n.x,Bank.n.y)
        camera.position=sc(run.eye)
        camera.eulerAngles=sc(V(0,run.yaw,0))
        equipment.apply(run)
        try save(name)
        // Keep the pose and exposure fixed, excluding the luminous geometry
        // itself so the difference isolates light on the hands and receiver.
        for zoom in [0,1] {
            run.zoom=Double(zoom)
            run.kick=0.78
            for tick in [0,2,4,6] {
                run.flash=max(0,Run.flashDuration-Double(tick)*Run.step)
                equipment.apply(run)
                equipment.outgoing.isHidden=true
                if tick==0 {try save("\(name)-burst-\(zoom)")}
                equipment.muzzle.isHidden=true
                try save("\(name)-spill-\(zoom)-\(tick)")
            }
        }
        run=Run()
        run.position=p
        run.yaw=atan2(Bank.n.x,Bank.n.y)
        equipment.apply(run)
        try save(name+"-restored")
    }
}
