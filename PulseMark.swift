import SceneKit
import MetalKit
import simd

/// A hit belongs to the world, not to the firing camera. Keep enough slots
/// for overlapping automatic fire and return shots during the cooling time.
struct PulseMark {
    static let lifetime=4.5, capacity=32
    let hit:Contact, time:Double, incoming:Bool
    let tangent:V, bitangent:V
    init(_ hit:Contact,_ direction:V,_ time:Double,_ incoming:Bool) {
        self.hit=hit;self.time=time;self.incoming=incoming
        let n=hit.normal, slope=dot(direction,n)
        let projected=direction-n*slope
        let u=length_squared(projected)>0.00001 ? normalize(projected):
            normalize(cross(n,abs(n.y)>0.85 ? V(1,0,0):V(0,1,0)))
        let radius:Double
        switch hit.material {
        case .wood:radius=0.073
        case .glass:radius=0.134
        case .metal:radius=0.065
        case .grass:radius=0.113
        default:radius=0.094
        }
        tangent=u*radius*(1+0.65*(1-abs(slope)))
        bitangent=cross(n,u)*radius
    }
}

extension Run {
    mutating func recordMark(_ hit:Contact,_ direction:V,incoming:Bool=false) {
        guard hit.material != .water else {return}
        if marks.count==PulseMark.capacity {marks.removeFirst()}
        marks.append(PulseMark(hit,direction,elapsed,incoming))
    }
    mutating func coolMarks() {
        if let first=marks.first,effectTime-first.time>=PulseMark.lifetime {
            let now=effectTime; marks.removeAll{now-$0.time>=PulseMark.lifetime}
        }
    }
}

/// Draw only the projected footprints. Depth rejection cuts them off at
/// scenery edges and prevents them appearing through a nearer object.
final class MarkDisplay {
    private var active=[PulseMark]()
    private var clock=0.0
    var isEmpty:Bool {active.isEmpty}
    private var packed=[SIMD4<Float>]()
    func display(_ run:Run) {
        active=run.exploring ? []:run.marks
        clock=run.effectTime
    }
    func encode(_ encoder:MTLRenderCommandEncoder,_ state:MTLRenderPipelineState,
                _ eye:SCNNode,_ rect:CGRect,_ focal:Double) {
        guard !active.isEmpty else {return}
        let view=eye.simdWorldTransform.inverse
        packed.removeAll(keepingCapacity:true)
        for mark in active {
            let age=clock-mark.time
            guard age>=0 && age<PulseMark.lifetime else {continue}
            let h=mark.hit
            let p=view*SIMD4<Float>(SIMD3<Float>(h.point),1)
            guard p.z < -0.07 && p.z > -60 && dot(h.normal,V(eye.simdWorldPosition)-h.point)>0 else {continue}
            let u=view*SIMD4<Float>(SIMD3<Float>(mark.tangent),0)
            let v=view*SIMD4<Float>(SIMD3<Float>(mark.bitangent),0)
            packed.append(SIMD4<Float>(p.x,p.y,p.z,Float(age)))
            packed.append(SIMD4<Float>(u.x,u.y,u.z,Float(h.material.rawValue)))
            packed.append(SIMD4<Float>(v.x,v.y,v.z,mark.incoming ? -1:1))
            packed.append(SIMD4<Float>(Float(mark.time.truncatingRemainder(dividingBy:1)*19),0,0,0))
        }
        guard !packed.isEmpty else {return}
        var scale=SIMD2<Float>(Float(2*focal/rect.width),Float(2*focal/rect.height))
        encoder.setRenderPipelineState(state)
        encoder.setViewport(MTLViewport(originX:rect.minX,originY:rect.minY,width:rect.width,height:rect.height,znear:0,zfar:1))
        packed.withUnsafeBytes {encoder.setVertexBytes($0.baseAddress!,length:$0.count,index:0)}
        encoder.setVertexBytes(&scale,length:8,index:1)
        encoder.drawPrimitives(type:.triangleStrip,vertexStart:0,vertexCount:4,instanceCount:packed.count/4)
    }

    static let source="""
    struct MarkVertex {
        float4 position [[position]];
        float2 uv;
        float metres;
        float4 info [[flat]];
    };
    vertex MarkVertex markVertex(uint id [[vertex_id]],uint instance [[instance_id]],
                                 constant float4 *data [[buffer(0)]],constant float2 &scale [[buffer(1)]]) {
        constant float4 *m=data+instance*4;
        float2 uv=float2(id&1,id>>1)*2.0-1.0;
        float3 p=m[0].xyz+m[1].xyz*uv.x+m[2].xyz*uv.y;
        return {float4(p.xy*scale,-p.z*0.5,-p.z),uv,-p.z,float4(m[0].w,m[1].w,m[2].w,m[3].x)};
    }
    fragment half4 markFragment(MarkVertex in [[stage_in]],depth2d<float,access::read> z [[texture(0)]],
                                constant float4 &lens [[buffer(0)]]) {
        int kind=int(in.info.y);
        float age=in.info.x, seed=in.info.w;
        float2 uv=in.uv;
        float r=length(uv);
        float pixel=max(0.008,fwidth(r));
        float angle=atan2(uv.y,uv.x);
        float edge=sin(7.0*angle+seed)+0.48*sin(13.0*angle-seed);
        float d=r*(1.0+0.11*edge);
        float depth=depthAt(z,texel(in.position.xy,lens),lens);
        // Transparent panes may face open space or a deep display case.
        // Their collision plane fixes depth. Opaque frames still mask them.
        bool glass=kind==\(SurfaceKind.glass.rawValue);
        float tolerance=0.009+min(0.025,in.metres/lens.z*1.6);
        if (depth < in.metres-tolerance || (!glass && depth > in.metres+tolerance) || r>=1.0) discard_fragment();
        float core=1.0-smoothstep(0.13,0.31+pixel,d);
        float rim=1.0-smoothstep(0.015,0.049+pixel,abs(d-0.29));
        float ash=1.0-smoothstep(0.18,0.83,d);
        float3 colour=float3(.031,.024,.021);
        float alpha=0.62*ash+0.29*core;
        if (glass) {
            // Broken radial highlights radiate from a frosted centre.
            float a=angle*5.0+seed+0.14*sin(23.0*r+seed);
            float line=abs(sin(a))*r;
            float ray=(1.0-smoothstep(.013,.029+pixel,line))*(1.0-smoothstep(.35,.85+.12*edge,r));
            alpha=max(core,0.81*ray+0.28*rim);
            colour=float3(.62,.85,.96);
        } else if (kind==\(SurfaceKind.metal.rawValue)) {
            colour=mix(float3(.018,.021,.028),float3(.58,.65,.68),rim*.81);
            alpha=max(alpha,.82*rim);
        } else if (kind==\(SurfaceKind.wood.rawValue)) {
            float fibre=abs(uv.y+.025*sin(uv.x*13.0+seed));
            float split=(1.0-smoothstep(.01,.05+pixel,fibre))*(1.0-smoothstep(.39,.91,r));
            colour=mix(float3(.055,.023,.009),float3(.66,.38,.14),.75*rim);
            alpha=max(alpha,.93*split);
        } else if (kind==\(SurfaceKind.grass.rawValue)) {
            colour=float3(.075,.052,.017);
            alpha=ash*.73;
        } else {
            colour+=float3(.39,.33,.23)*rim*.59;
        }
        float heat=exp(-age*5.5)*(core+0.75*rim);
        colour+=heat*(in.info.z<0.0 ? float3(2.2,.43,.045):float3(.09,1.05,1.65));
        float fade=(1.0-smoothstep(3.0,\(PulseMark.lifetime),age))*(1.0-smoothstep(0.65,1.0,r));
        return half4(half3(colour),half(saturate(alpha)*fade));
    }
    """
}

func checkMarks() {
    var times=[Double]()
    for hz in [30,60,120,144] {
        var run=Run()
        run.pitch = -0.65
        for _ in 0..<hz*2 {_=run.advance(1/Double(hz),Controls(fire:true))}
        precondition(run.shots==12 && run.marks.count==run.shots)
        for m in run.marks {
            precondition(!m.incoming && m.hit.material == .asphalt)
            precondition(abs(dot(m.hit.normal,m.tangent))+abs(dot(m.hit.normal,m.bitangent))<1e-8)
        }
        let stamps=run.marks.map{$0.time}
        precondition(times.isEmpty || times==stamps)
        times=stamps
        run.result = .clear
        let elapsed=run.elapsed
        for _ in 0..<20 {_=run.finishBurst(0.25)}
        precondition(run.marks.isEmpty && elapsed==run.elapsed && run.shots==12)
    }
    var run=Run()
    let hit=Contact(point:.zero,normal:V(0,1,0),material:.grass)
    for i in 0..<(PulseMark.capacity+4) {
        run.elapsed=Double(i)*0.01
        run.recordMark(hit,V(0,-1,0))
    }
    precondition(run.marks.count==PulseMark.capacity && run.marks[0].time==0.04)
    precondition(length(run.marks[0].tangent)>0.1)
    run.elapsed+=PulseMark.lifetime+0.1
    run.coolMarks()
    precondition(run.marks.isEmpty)
    print("Validated surface marks at four frame rates, normal incidence, capacity and expiry")
}
