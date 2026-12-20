import MetalKit
import SceneKit
import simd

/// Store all eleven Float32 components without Swift SIMD3 padding. Keep
/// full precision for distant world positions, material IDs and packed UVs.
struct Vertex:Equatable {
    private let x,y,z,nx,ny,nz,r,g,b,s,t:Float
    var pos:SIMD3<Float> { [x,y,z] }
    var normal:SIMD3<Float> { [nx,ny,nz] }
    var rgb:SIMD3<Float> { [r,g,b] }
    var uv:SIMD2<Float> { [s,t] }
    // Opaque batches use zero for ordinary geometry, negative material
    // IDs for walls, and ground-map coordinates for paving ribbons.
    var isPaving:Bool {s > -0.5 && (s != 0 || t != 0)}
    init(pos:SIMD3<Float>,normal:SIMD3<Float>,rgb:SIMD3<Float>,uv:SIMD2<Float>) {
        (x,y,z)=(pos.x,pos.y,pos.z)
        (nx,ny,nz)=(normal.x,normal.y,normal.z)
        (r,g,b)=(rgb.x,rgb.y,rgb.z)
        (s,t)=(uv.x,uv.y)
    }
}

/// Upload once at load time. The Metal buffers are immutable after assembly.
/// SceneKit needs explicit local bounds when sources use device buffers.
enum StaticMesh {
    private static let gpu=MTLCreateSystemDefaultDevice()!
    private static var input=0, stored=0, bytes=0
    private static let validate=CommandLine.arguments.contains("--test")
    private static var allocations=[MTLResource]()
    static func register(_ resource:MTLResource) {
        allocations.append(resource)
    }
    static func prepare(_ queue:MTLCommandQueue) {
        defer {allocations.removeAll()}
        guard #available(macOS 15.0,*), gpu.supportsFamily(.apple6) else {return}
        let descriptor=MTLResidencySetDescriptor()
        descriptor.label="Thame scenery"
        descriptor.initialCapacity=allocations.count
        guard let set=try? queue.device.makeResidencySet(descriptor:descriptor) else {return}
        for resource in allocations {set.addAllocation(resource)}
        set.commit()
        queue.addResidencySet(set)
        set.requestResidency()
        print("Scenery residency: \(set.allocationCount) allocations, \(set.allocatedSize) bytes")
    }
    static func report() {
        print("Static mesh upload: \(input) source vertices, \(stored) stored, \(bytes) bytes including indices")
    }
    static func geometry(_ vertices:[Vertex], sunlight:Sunlight?=nil, origin:V = .zero, foliage:Bool=false)->SCNGeometry {
        if vertices.count<=65536 {return upload(vertices,UInt16.self,sunlight,origin,foliage)}
        return upload(vertices,UInt32.self,sunlight,origin,foliage)
    }
    private static func upload<I:FixedWidthInteger & UnsignedInteger>(_ vertices:[Vertex],_ type:I.Type,_ sunlight:Sunlight?,_ origin:V,_ foliage:Bool)->SCNGeometry {
        let stride=MemoryLayout<Vertex>.stride
        precondition(stride==44 && !vertices.isEmpty && vertices.count%3==0)
        var points=[Vertex]()
        points.reserveCapacity(vertices.count)
        let indexSize=MemoryLayout<I>.stride
        let indices=gpu.makeBuffer(length:vertices.count*indexSize,options:.storageModeShared)!
        let out=indices.contents().bindMemory(to:I.self,capacity:vertices.count)
        var lo=SIMD3<Float>(repeating:Float.infinity), hi = -lo
        var i=0
        while i<vertices.count {
            // Batch.quad emits ABC, CDA. Only share the corners when all
            // attributes match. Folded quads retain their two face normals.
            let paired=i+5<vertices.count && vertices[i+2]==vertices[i+3] && vertices[i]==vertices[i+5]
            let base=points.count
            for j in 0..<(paired ? 4:3) {
                let v=vertices[i+(j==3 ? 4:j)]
                lo=simd_min(lo,v.pos);hi=simd_max(hi,v.pos)
                points.append(v)
            }
            out[i]=I(base);out[i+1]=I(base+1);out[i+2]=I(base+2)
            if paired {
                out[i+3]=I(base+2);out[i+4]=I(base+3);out[i+5]=I(base)
            }
            i+=paired ? 6:3
        }
        let buffer=points.withUnsafeBytes {gpu.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}
        if validate {
            // Read the actual uploaded buffers, including large town tiles
            // that need 32-bit indices and small cells using 16-bit indices.
            let uploaded=buffer.contents().bindMemory(to:Vertex.self,capacity:points.count)
            for i in vertices.indices {
                let j=Int(out[i])
                precondition(j<points.count && uploaded[j]==vertices[i],"Static mesh changed at corner \(i)")
            }
        }
        register(buffer);register(indices)
        sunlight?.include(vertices,buffer,indices,type,origin,foliage)
        input+=vertices.count;stored+=points.count;bytes+=buffer.length+indices.length
        let sources:[SCNGeometrySource]=[SCNGeometrySource.Semantic.vertex,.normal,.color,.texcoord].enumerated().map { j,kind in
            SCNGeometrySource(buffer:buffer,vertexFormat:j==3 ? .float2:.float3,semantic:kind,vertexCount:points.count,dataOffset:j*12,dataStride:stride)
        }
        let element=SCNGeometryElement(buffer:indices,primitiveType:.triangles,primitiveCount:vertices.count/3,bytesPerIndex:indexSize)
        let geometry=SCNGeometry(sources:sources,elements:[element])
        geometry.boundingBox=(sc(V(lo)),sc(V(hi)))
        return geometry
    }
}
