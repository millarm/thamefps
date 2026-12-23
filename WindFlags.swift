import MetalKit
import SceneKit
import simd

/// A ruled cloth strip. Integrate the *direction* of the folds in metres
/// from the pole, so a gust pulls in the free edge instead of stretching it.
final class WindFlags {
    private static let columns=64, rows=8
    private static let count=(columns+1)*(rows+1)
    private struct Flag {
        let start:V, along:V, drop:V, width:Double, phase:Double
        let mesh:MTLBuffer
        var centre:V {start+along*width*0.5+drop*0.5}
    }
    private var flags=[Flag]()
    private let indices:MTLBuffer
    let shadow:DroneShadow
    private var active:Int?
    private var lastTime:Double?
    var triangles:Int {flags.count*Self.columns*Self.rows*2}

    init(_ gpu:MTLDevice) {
        shadow=DroneShadow(gpu)
        shadow.texture.label="Moving flag sunlight"
        var list=[UInt16]()
        for y in 0..<Self.rows {for x in 0..<Self.columns {
            let a=UInt16(y*(Self.columns+1)+x), b=a+UInt16(Self.columns+1)
            list += [a,a+1,b+1,b+1,b,a]
        }}
        indices=list.withUnsafeBytes {gpu.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}
    }

    private static func cloth(_ flag:Flag,_ time:Double)->[SIMD3<Float>] {
        let down=normalize(flag.drop), across=cross(flag.along,down)
        let phase=time*0.83+flag.phase
        let gust=0.52+0.29*sin(phase)+0.19*sin(phase*1.73+1.48)
        let pull=0.33-0.18*gust
        let step=flag.width/Double(columns)
        var points=[V](), centre=flag.drop*0.5
        points.reserveCapacity(columns+1)
        points.append(centre)
        for x in 0..<columns {
            let s=(Double(x)+0.5)/Double(columns)
            let wave=s*8.6-time*6.1+flag.phase+0.52*sin(phase-s*3.1)
            let ripple=s*16.5-time*9.4-0.61*cos(phase)
            let amplitude=(0.17+0.61*s)*(0.65+0.35*gust)
            let bend=amplitude*(sin(wave)+0.33*sin(ripple))
            let droop=pull+0.083*s*sin(wave-1.6)+0.065*s*s
            let direction=flag.along*cos(bend)+across*sin(bend)
            centre += (direction*cos(droop)+down*sin(droop))*step
            points.append(centre)
        }
        // Rotate cross sections slightly in the wake. At x=0 both the
        // position and tilt are fixed for the full length of the hoist.
        var positions=[V]()
        positions.reserveCapacity(count)
        for y in 0...rows {
            let offset=(Double(y)/Double(rows)-0.5)*length(flag.drop)
            for x in 0...columns {
                let s=Double(x)/Double(columns)
                let twist=s*(0.047*sin(s*4.3-time*4.1+flag.phase)+0.023*sin(phase))
                positions.append(points[x]+(down*cos(twist)+across*sin(twist))*offset)
            }
        }
        var result=positions.map {SIMD3<Float>($0)}
        result.reserveCapacity(count*2)
        for y in 0...rows {for x in 0...columns {
            let i=y*(columns+1)+x
            let a=positions[x==columns ? i:i+1]-positions[x==0 ? i:i-1]
            let b=positions[y==rows ? i:i+columns+1]-positions[y==0 ? i:i-columns-1]
            result.append(SIMD3<Float>(normalize(cross(a,b))))
        }}
        return result
    }

    func attach(_ scene:SCNScene,_ fine:MTLTexture,_ start:V,_ along:V,_ drop:V,_ width:Double,phase:Double) {
        precondition(abs(dot(along,drop))<0.00001 && abs(length(along)-1)<0.00001)
        let gpu=indices.device, stride=MemoryLayout<SIMD3<Float>>.stride
        let buffer=gpu.makeBuffer(length:Self.count*2*stride,options:.storageModeShared)!
        let flag=Flag(start:start,along:along,drop:drop,width:width,phase:phase,mesh:buffer)
        flags.append(flag)
        _=Self.cloth(flag,0).withUnsafeBytes {memcpy(buffer.contents(),$0.baseAddress!,buffer.length)}
        var uv=[SIMD2<Float>]()
        for y in 0...Self.rows {for x in 0...Self.columns {
            uv.append([Float(x)/Float(Self.columns),Float(y)/Float(Self.rows)])
        }}
        let tex=uv.withUnsafeBytes {gpu.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}
        let sources=[SCNGeometrySource(buffer:buffer,vertexFormat:.float3,semantic:.vertex,vertexCount:Self.count,dataOffset:0,dataStride:stride),
                     SCNGeometrySource(buffer:buffer,vertexFormat:.float3,semantic:.normal,vertexCount:Self.count,dataOffset:stride*Self.count,dataStride:stride),
                     SCNGeometrySource(buffer:tex,vertexFormat:.float2,semantic:.texcoord,vertexCount:Self.count,dataOffset:0,dataStride:8)]
        let element=SCNGeometryElement(buffer:indices,primitiveType:.triangles,primitiveCount:indices.length/6,bytesPerIndex:2)
        let geometry=SCNGeometry(sources:sources,elements:[element])
        geometry.boundingBox=(sc(V(repeating:-2.3)),sc(V(repeating:2.3)))
        let material=SCNMaterial()
        material.isDoubleSided=true
        material.lightingModel = .constant
        material.setValue(SCNMaterialProperty(contents:fine),forKey:"clothLight")
        material.shaderModifiers=[.surface:Self.fabric]
        geometry.materials=[material]
        geometry.levelsOfDetail=[SCNLevelOfDetail(geometry:nil,worldSpaceDistance:78)]
        let node=SCNNode(geometry:geometry)
        node.name="Wind cloth"
        node.position=sc(start)
        node.castsShadow=false
        scene.rootNode.addChildNode(node)
    }

    private func nearby(_ eye:P)->Int? {
        flags.firstIndex {distance_squared(eye,P($0.start.x,$0.start.z))<84*84}
    }
    func needsUpdate(_ eye:P,_ time:Double)->Bool {
        let next=nearby(eye)
        return lastTime==nil || next != active || (next != nil && time != lastTime)
    }
    func encode(_ work:MTLCommandBuffer,_ eye:P,_ time:Double) {
        active=nearby(eye);lastTime=time
        guard let i=active else {
            shadow.encode(work,.zero,false,"Clear flag shadow"){_ in}
            return
        }
        let flag=flags[i]
        // Upload on the same queue as the draw. Never overwrite shared
        // vertices that a previously submitted frame is still reading.
        let data=Self.cloth(flag,time)
        let src=data.withUnsafeBytes {work.device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}
        let copy=work.makeBlitCommandEncoder()!
        copy.copy(from:src,sourceOffset:0,to:flag.mesh,destinationOffset:0,size:src.length)
        copy.endEncoding()
        shadow.encode(work,SIMD3<Float>(flag.centre),true,"Wind cloth silhouette") { encoder in
            var matrix=matrix_identity_float4x4
            matrix.columns.3=SIMD4<Float>(SIMD3<Float>(flag.start),1)
            encoder.setVertexBuffer(flag.mesh,offset:0,index:0)
            encoder.setVertexBytes(&matrix,length:64,index:1)
            encoder.drawIndexedPrimitives(type:.triangle,indexCount:indices.length/2,indexType:.uint16,indexBuffer:indices,indexBufferOffset:0)
        }
    }

    // Filter the diagonal stripes in fabric coordinates so they remain
    // continuous over the folds and do not crawl along grid-cell edges.
    private static let fabric="""
    #pragma arguments
    texture2d<float> clothLight;
    #pragma body
    float2 q=(_surface.diffuseTexcoord-0.5)*float2(2.0,1.0);
    float2 d=abs(q);
    float diagonal=d.y-d.x*0.5;
    float crossDist=min(d.x,d.y);
    float aa=clamp(fwidth(diagonal)*0.55,0.001,0.18);
    float border=1.0-smoothstep(0.106-aa,0.106+aa,abs(diagonal));
    float off=diagonal-(q.x*q.y>0.0 ? 0.032:-0.032);
    float stripe=1.0-smoothstep(0.032-aa,0.032+aa,abs(off));
    float3 red=float3(0.54,0.018,0.045), white=float3(0.86,0.84,0.78);
    float3 base=mix(float3(0.017,0.04,0.131),white,border);
    base=mix(base,red,stripe);
    base=mix(base,white,1.0-smoothstep(0.154-aa,0.154+aa,crossDist));
    base=mix(base,red,1.0-smoothstep(0.10-aa,0.10+aa,crossDist));
    float3 n=normalize((scn_frame.inverseViewTransform*float4(_surface.normal,0)).xyz);
    float cosine=dot(n,normalize(float3(-1.38,1.0,0.77)));
    float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
    float2 projection=p.xz+float2(1.38,-0.77)*p.y;
    float2 eye=scn_frame.inverseViewTransform[3].xz;
    float far=max(abs(projection.x-eye.x),abs(projection.y-eye.y));
    constexpr sampler sun(coord::normalized,filter::nearest,address::repeat);
    float4 depth=clothLight.gather(sun,projection/128.0+0.5);
    float shade=dot(smoothstep(p.y+0.03,p.y+0.10,depth),float4(0.25))*(1.0-smoothstep(36.0,46.0,far));
    // Bound edges and a double seam around the fly, in cloth coordinates.
    float2 uv=_surface.diffuseTexcoord;
    float hem=min(2.0*(1.0-uv.x),min(uv.y,1.0-uv.y));
    float edgeAA=max(0.001,fwidth(hem)*0.63);
    float seam=1.0-smoothstep(0.001,0.002+edgeAA,abs(hem-0.022));
    float binding=1.0-smoothstep(0.015-aa*0.25,0.015+aa*0.25,uv.x);
    float weave=sin(q.x*890.0)*sin(q.y*837.0)*(1.0-smoothstep(0.003,0.011,aa));
    base=mix(base,white*0.78,binding);
    base*=1.0-0.19*seam*(1.0-smoothstep(0.008,0.031,edgeAA))+0.057*weave;
    // The face towards the sky gets cooler fill. A grazing view picks up
    // a faint sheen even on the portion screened from the sun by the trees.
    float3 view=normalize(p-scn_frame.inverseViewTransform[3].xyz);
    float3 facing=dot(n,view)<0.0 ? n:-n;
    float rim=pow(1.0-saturate(-dot(facing,view)),3.0);
    float3 sky=mix(float3(0.164,0.153,0.137),float3(0.56,0.65,0.82),0.5+0.5*facing.y);
    float3 direct=(1.0-shade)*\(Daylight.sun(1.19,1.08,0.92))*(max(0.0,cosine)+0.44*max(0.0,-cosine));
    _surface.diffuse.rgb=base*(sky+direct)+0.053*rim;
    """
}

extension WindFlags {
    func checkMotion() {
        precondition(flags.count==2)
        let side=DroneShadow.side, stride=MemoryLayout<SIMD4<Float>>.stride
        let queue=shadow.texture.device.makeCommandQueue()!
        let buf=queue.device.makeBuffer(length:side*side*stride,options:.storageModeShared)!
        func grab(_ eye:P,_ t:Double)->[SIMD4<Float>] {
            let work=queue.makeCommandBuffer()!
            if needsUpdate(eye,t) {encode(work,eye,t)}
            let blit=work.makeBlitCommandEncoder()!
            blit.copy(from:shadow.texture,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(x:0,y:0,z:0),
                      sourceSize:MTLSize(width:side,height:side,depth:1),to:buf,destinationOffset:0,
                      destinationBytesPerRow:side*stride,destinationBytesPerImage:buf.length)
            blit.endEncoding()
            work.commit();work.waitUntilCompleted()
            precondition(work.status == .completed)
            let data=buf.contents().assumingMemoryBound(to:SIMD4<Float>.self)
            return Array(UnsafeBufferPointer(start:data,count:side*side))
        }
        let cols=Self.columns, rows=Self.rows
        for flag in flags {
            let eye=P(flag.start.x,flag.start.z)
            let first=grab(eye,0)
            var changed=0, strain=0.0, travel=0.0
            let rest=Self.cloth(flag,0)
            for i in 0...240 {
                let t=Double(i)/24
                let mesh=Self.cloth(flag,t)
                for y in 0...rows {
                    let k=y*(cols+1)
                    precondition(mesh[k]==rest[k])
                    precondition(length(V(mesh[k])-flag.drop*Double(y)/Double(rows))<1e-6)
                    for x in 0...cols {
                        let j=k+x
                        precondition(abs(length(mesh[j+Self.count])-1)<0.00001)
                        if x>0 {
                            let ratio=Double(distance(mesh[j],mesh[j-1]))*Double(cols)/flag.width
                            if y==rows/2 {precondition(abs(ratio-1)<0.00002)}
                            strain=max(strain,abs(ratio-1))
                        }
                    }
                }
                travel=max(travel,Double(distance(rest[cols],mesh[cols])))
                if i%10 != 0 {continue}
                let image=grab(eye,t)
                let actual=flag.mesh.contents().assumingMemoryBound(to:SIMD3<Float>.self)
                precondition(mesh.indices.allSatisfy{mesh[$0]==actual[$0]})
                precondition(image[0].w==1 && image.filter{$0.z > -90}.count>100)
                for k in 0..<side {
                    for j in [k,side*side-side+k,k*side,k*side+side-1] {precondition(image[j].z == -100)}
                }
                let moved=zip(first,image).filter{($0.z > -90) != ($1.z > -90)}.count
                changed=max(changed,moved)
            }
            print("Flag at \(eye), peak edge strain \(strain), tip excursion \(travel) m, \(changed) changed shadow texels")
            precondition(changed>200 && strain<0.055 && travel>0.12)
            precondition(grab(eye,0)==first)
            precondition(grab(.zero,0).allSatisfy{$0.z == -100 && $0.w==0})
            precondition(!needsUpdate(.zero,1))
        }
    }
}

extension WindFlags {
    func frame(_ garden:Bool) {
        let p=garden ? Pearce.at(-6.01,5.83):P(150.75,108.57)
        precondition(world.clear(p))
        let eye=v(p,world.walkingHeight(p)+1.67)
        let flag=flags.min{distance_squared($0.centre,eye)<distance_squared($1.centre,eye)}!
        let aim=flag.centre-eye
        precondition(length(aim)<10)
        camera.position=sc(eye)
        camera.eulerAngles=sc(V(asin(aim.y/length(aim)),atan2(-aim.x,-aim.z),0))
        camera.camera!.fieldOfView=garden ? 14:17
    }
}
