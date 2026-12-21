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
    // Hashing only selects a starting slot. Compare every bit before
    // sharing, including signed zeros, normals and material coordinates.
    fileprivate var bucket:Int {
        var h=x.bitPattern &* 0x9e3779b1
        h=(h ^ y.bitPattern) &* 0x85ebca77
        h=(h ^ z.bitPattern) &* 0xc2b2ae3d
        h=(h ^ nx.bitPattern ^ ny.bitPattern ^ nz.bitPattern) &* 0x9e3779b1
        h=(h ^ s.bitPattern ^ t.bitPattern ^ r.bitPattern) &* 0x85ebca77
        return Int(h ^ (h >> 16))
    }
    fileprivate func identical(to other:Vertex)->Bool {
        x.bitPattern==other.x.bitPattern && y.bitPattern==other.y.bitPattern && z.bitPattern==other.z.bitPattern &&
        nx.bitPattern==other.nx.bitPattern && ny.bitPattern==other.ny.bitPattern && nz.bitPattern==other.nz.bitPattern &&
        r.bitPattern==other.r.bitPattern && g.bitPattern==other.g.bitPattern && b.bitPattern==other.b.bitPattern &&
        s.bitPattern==other.s.bitPattern && t.bitPattern==other.t.bitPattern
    }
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
    static func geometry(_ vertices:[Vertex], sunlight:Sunlight?=nil, origin:V = .zero, foliage:Bool=false, preserveFaces:Bool=false)->SCNGeometry {
        precondition(MemoryLayout<Vertex>.stride==44 && !vertices.isEmpty && vertices.count%3==0)
        // Intern complete corners within this draw only. Keep the original
        // triangle order, including overlapping paint and two-sided leaves.
        let capacity=1 << (Int.bitWidth-(vertices.count+vertices.count/2).leadingZeroBitCount)
        var slots=[Int32](repeating:-1,count:preserveFaces ? 0:capacity)
        var points=[Vertex](), order=[UInt32]()
        points.reserveCapacity(vertices.count)
        order.reserveCapacity(vertices.count)
        var lo=SIMD3<Float>(repeating:Float.infinity), hi = -lo
        if preserveFaces {
            // Keep the original grouping for glazing, reflective bodywork and
            // detailed masonry. Reindexing these can shift highlight edges.
            var i=0
            while i<vertices.count {
                let paired=i+5<vertices.count && vertices[i+2]==vertices[i+3] && vertices[i]==vertices[i+5]
                let base=UInt32(points.count)
                for j in 0..<(paired ? 4:3) {
                    let v=vertices[i+(j==3 ? 4:j)]
                    lo=simd_min(lo,v.pos);hi=simd_max(hi,v.pos)
                    points.append(v)
                }
                order.append(base);order.append(base+1);order.append(base+2)
                if paired {
                    order.append(base+2);order.append(base+3);order.append(base)
                }
                i+=paired ? 6:3
            }
        } else {
            for v in vertices {
                var slot=v.bucket & (capacity-1)
                while slots[slot]>=0 && !points[Int(slots[slot])].identical(to:v) {
                    slot=(slot+1) & (capacity-1)
                }
                if slots[slot]<0 {
                    slots[slot]=Int32(points.count)
                    lo=simd_min(lo,v.pos);hi=simd_max(hi,v.pos)
                    points.append(v)
                }
                order.append(UInt32(slots[slot]))
            }
        }
        let geometry:SCNGeometry
        if (preserveFaces ? vertices.count:points.count)<=65536 {
            geometry=upload(vertices,points,order.map{UInt16($0)},sunlight,origin,foliage)
        } else {
            geometry=upload(vertices,points,order,sunlight,origin,foliage)
        }
        geometry.boundingBox=(sc(V(lo)),sc(V(hi)))
        return geometry
    }
    private static func upload<I:FixedWidthInteger & UnsignedInteger>(_ vertices:[Vertex],_ points:[Vertex],_ order:[I],_ sunlight:Sunlight?,_ origin:V,_ foliage:Bool)->SCNGeometry {
        let stride=MemoryLayout<Vertex>.stride, indexSize=MemoryLayout<I>.stride
        let indices=order.withUnsafeBytes {gpu.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}
        let buffer=points.withUnsafeBytes {gpu.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)!}
        if validate {
            // Read the actual uploaded buffers, including large town tiles
            // that need 32-bit indices and small cells using 16-bit indices.
            let out=indices.contents().bindMemory(to:I.self,capacity:order.count)
            let uploaded=buffer.contents().bindMemory(to:Vertex.self,capacity:points.count)
            for i in vertices.indices {
                let j=Int(out[i])
                precondition(j<points.count && uploaded[j]==vertices[i],"Static mesh changed at corner \(i)")
            }
        }
        register(buffer);register(indices)
        sunlight?.include(vertices,buffer,indices,I.self,origin,foliage)
        input+=vertices.count;stored+=points.count;bytes+=buffer.length+indices.length
        let sources:[SCNGeometrySource]=[SCNGeometrySource.Semantic.vertex,.normal,.color,.texcoord].enumerated().map { j,kind in
            SCNGeometrySource(buffer:buffer,vertexFormat:j==3 ? .float2:.float3,semantic:kind,vertexCount:points.count,dataOffset:j*12,dataStride:stride)
        }
        let element=SCNGeometryElement(buffer:indices,primitiveType:.triangles,primitiveCount:vertices.count/3,bytesPerIndex:indexSize)
        return SCNGeometry(sources:sources,elements:[element])
    }
}
