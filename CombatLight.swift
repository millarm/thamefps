import SceneKit
import MetalKit
import simd

/// Light, sparks and flashes from pulses and broken drones in the live
/// picture. They are drawn after the scene and before the finish, so bright
/// parts glow. Everything is worked out from the age of an event, on the GPU,
/// and nothing here affects aiming, damage or timing. Checks and plain
/// pictures leave it out. Colours and strengths are a judgement by eye.
final class CombatLight {
    /// A point light that brightens the surfaces around it.
    private struct Lamp {var place:SIMD4<Float>, colour:SIMD4<Float>}
    /// One event that throws sparks.
    private struct Burst {
        var place:SIMD4<Float>     // eye space, age
        var axis:SIMD4<Float>      // eye space direction, how far it narrows the spray
        var down:SIMD4<Float>      // gravity in eye space, seed
        var shape:SIMD4<Float>     // speed, life, warm or cool, flash size
    }
    private struct Event {let point:V, axis:V, time:Double, count:Int, narrow:Double, speed:Double, life:Double, cool:Bool, flash:Double}
    private struct Glow {let point:V, colour:SIMD3<Float>, reach:Double}
    private static let off=CommandLine.arguments.contains("--no-combat-light")
    static let lamps=8, longest=0.95
    private var events=[Event](), glows=[Glow](), clock=0.0
    private(set) var hurt:Float=0
    private let lightState,sparkState:MTLRenderPipelineState
    /// A beam or a pulse is in the scene itself.
    private(set) var beaming=false
    var isEmpty:Bool {events.isEmpty && glows.isEmpty}

    init(_ device:MTLDevice,_ library:MTLLibrary) {
        let d=MTLRenderPipelineDescriptor(), c=d.colorAttachments[0]!
        c.pixelFormat=Finish.format
        c.isBlendingEnabled=true
        c.destinationRGBBlendFactor = .one
        d.label="Combat light"
        d.vertexFunction=library.makeFunction(name:"lampVertex")
        d.fragmentFunction=library.makeFunction(name:"lampFragment")
        // The picture stands in for the colour of each surface.
        c.sourceRGBBlendFactor = .destinationColor
        lightState=try! device.makeRenderPipelineState(descriptor:d)
        d.label="Combat sparks"
        d.vertexFunction=library.makeFunction(name:"sparkVertex")
        d.fragmentFunction=library.makeFunction(name:"sparkFragment")
        c.sourceRGBBlendFactor = .one
        sparkState=try! device.makeRenderPipelineState(descriptor:d)
    }

    func gather(_ run:Run) {
        events.removeAll(keepingCapacity:true);glows.removeAll(keepingCapacity:true)
        hurt=0;beaming=false
        guard !run.exploring && !Self.off else {return}
        clock=run.effectTime;beaming=run.flash>0 || run.incoming != nil
        hurt=Float(min(1,max(0,run.hurt/0.45)))
        for b in run.bursts {
            let age=clock-b.time
            guard age>=0 && age<Self.longest else {continue}
            let solid=b.layer==0
            events.append(Event(point:b.origin,axis:V(0,1,0),time:b.time,count:solid ? 130:34,narrow:0.12,
                                speed:solid ? 9:6,life:solid ? 0.95:0.42,cool:!solid,flash:solid ? 1.5:0.7))
            let power=Float(exp(-age*(solid ? 6:13)))
            if power>0.02 {
                glows.append(Glow(point:b.origin,colour:(solid ? SIMD3(9.5,4.1,1.0):SIMD3(0.6,2.8,4.0))*power,reach:solid ? 16:8))
            }
        }
        for m in run.marks {
            let age=clock-m.time
            guard age>=0 && age<0.5 else {continue}
            let kind=m.hit.material
            if kind != .grass && kind != .water {
                events.append(Event(point:m.hit.point,axis:m.hit.normal,time:m.time,count:kind == .metal ? 26:14,narrow:0.9,
                                    speed:kind == .metal ? 6.5:4.2,life:kind == .metal ? 0.5:0.32,cool:!m.incoming,flash:0.22))
            }
            let power=Float(exp(-age*15))
            if power>0.03 {
                glows.append(Glow(point:m.hit.point+m.hit.normal*0.22,colour:(m.incoming ? SIMD3(4.4,1.6,0.4):SIMD3(0.5,2.4,3.4))*power,reach:4))
            }
        }
        if run.flash>0 {
            glows.append(Glow(point:run.beamStart,colour:SIMD3(0.4,1.7,2.4)*Float(run.flash/Run.flashDuration),reach:7))
        }
        if let bolt=run.incoming {
            glows.append(Glow(point:bolt.point(bolt.travel(clock)),colour:SIMD3(4.2,1.3,0.3),reach:6))
        } else if run.damageWarning {
            glows.append(Glow(point:run.target,colour:SIMD3(2.8,0.6,0.2)*Float(0.65+0.35*sin(run.elapsed*36)),reach:5))
        }
        if glows.count>Self.lamps {glows=Array(glows.sorted{$0.colour.max()*Float($0.reach)>$1.colour.max()*Float($1.reach)}.prefix(Self.lamps))}
    }

    func encode(_ e:MTLRenderCommandEncoder,_ eye:SCNNode,_ rect:CGRect,_ focal:Double) {
        let view=eye.simdWorldTransform.inverse
        var scale=SIMD4<Float>(Float(2*focal/rect.width),Float(2*focal/rect.height),Float(focal),Float(rect.height))
        var middle=SIMD4<Float>(Float(rect.midX),Float(rect.midY),Float(focal),0)
        e.setViewport(MTLViewport(originX:rect.minX,originY:rect.minY,width:rect.width,height:rect.height,znear:0,zfar:1))
        e.setVertexBytes(&scale,length:16,index:1)
        let lights=glows.compactMap {g->Lamp? in
            let p=view*SIMD4<Float>(SIMD3<Float>(g.point),1), r=Float(g.reach)
            guard p.z < r && p.z > -70 else {return nil}
            return Lamp(place:SIMD4(p.x,p.y,p.z,r),colour:SIMD4(g.colour,0))
        }
        if !lights.isEmpty {
            e.setRenderPipelineState(lightState)
            e.setVertexBytes(lights,length:MemoryLayout<Lamp>.stride*lights.count,index:0)
            e.setFragmentBytes(&middle,length:16,index:1)
            e.drawPrimitives(type:.triangleStrip,vertexStart:0,vertexCount:4,instanceCount:lights.count)
        }
        guard !events.isEmpty else {return}
        e.setRenderPipelineState(sparkState)
        let gravity=view*SIMD4<Float>(0,-9.8,0,0)
        for s in events {
            let p=view*SIMD4<Float>(SIMD3<Float>(s.point),1), a=view*SIMD4<Float>(SIMD3<Float>(s.axis),0)
            guard p.z < 4 && p.z > -90 else {continue}
            var burst=Burst(place:SIMD4(p.x,p.y,p.z,Float(clock-s.time)),axis:SIMD4(a.x,a.y,a.z,Float(s.narrow)),
                            down:SIMD4(gravity.x,gravity.y,gravity.z,Float((s.time*61).truncatingRemainder(dividingBy:97))),
                            shape:SIMD4(Float(s.speed),Float(s.life),s.cool ? 1:0,Float(s.flash)))
            e.setVertexBytes(&burst,length:MemoryLayout<Burst>.stride,index:0)
            e.drawPrimitives(type:.triangleStrip,vertexStart:0,vertexCount:4,instanceCount:s.count)
        }
    }

    static let source="""
    struct Lamp {float4 place,colour;};
    struct LampPixel {float4 position [[position]]; float4 place [[flat]]; float3 colour [[flat]];};
    vertex LampPixel lampVertex(uint id [[vertex_id]],uint i [[instance_id]],constant Lamp *lamps [[buffer(0)]],
                                constant float4 &scale [[buffer(1)]]) {
        float4 l=lamps[i].place;
        float2 corner=float2(id&1,id>>1)*2.0-1.0, at=corner;
        // A lamp around the eye covers the picture. Others cover their reach.
        float near=-l.z-l.w;
        if (near>0.3) at=clamp((l.xy+corner*l.w)/select(float2(-l.z+l.w),float2(near),l.xy*corner+l.w>0.0)*scale.xy,-1.0,1.0);
        return {float4(at,0.5,1),l,lamps[i].colour.rgb};
    }
    fragment float4 lampFragment(LampPixel in [[stage_in]],depth2d<float,access::read> z [[texture(0)]],
                                 constant float4 &lens [[buffer(0)]],constant float4 &middle [[buffer(1)]]) {
        float far=depthAt(z,texel(in.position.xy,lens),lens);
        float2 q=in.position.xy-middle.xy;
        float3 p=float3(q.x,-q.y,-middle.z)*far/middle.z;
        // Neighbouring pixels give the slope of the surface.
        float3 n=normalize(cross(dfdy(p),dfdx(p)));
        if (dot(n,p)>0) n=-n;
        float3 way=in.place.xyz-p;
        float d2=dot(way,way), edge=saturate(1.0-d2/(in.place.w*in.place.w));
        if (edge<=0.0) discard_fragment();
        float facing=0.22+0.78*saturate(dot(n,way)*rsqrt(d2+1e-4));
        // Keep it off the weapon, which has its own pulse light.
        float power=edge*edge*facing/(0.35+0.16*d2)*smoothstep(0.9,1.7,far);
        return float4(min(in.colour*power,float3(5)),0);
    }
    struct Burst {float4 place,axis,down,shape;};
    struct SparkPixel {float4 position [[position]]; float2 uv; float metres; float3 colour [[flat]]; int kind [[flat]];};
    inline float3 chance(float n) {return fract(sin(float3(n,n+17.3,n+41.9)*float3(12.9898,78.233,37.719))*43758.547);}
    vertex SparkPixel sparkVertex(uint id [[vertex_id]],uint i [[instance_id]],constant Burst &b [[buffer(0)]],
                                  constant float4 &scale [[buffer(1)]]) {
        float2 uv=float2(id&1,id>>1)*2.0-1.0;
        SparkPixel out={float4(2,2,2,1),uv,0,float3(0),0};
        float age=b.place.w;
        bool cool=b.shape.z>0.5;
        float3 p=b.place.xyz;
        if (i<2) {
            // A flash, and a thin ring that runs out from a broken drone.
            float span=i==0 ? 0.13:0.19, t=age/span;
            if (t>=1.0 || (i==1 && b.shape.w<0.5)) return out;
            float size=i==0 ? b.shape.w*(0.55+0.75*t):b.shape.w*1.35*(1.0-(1.0-t)*(1.0-t));
            p+=float3(uv*size,0);
            if (p.z>-0.3) return out;
            out.kind=int(i)+1;
            out.colour=(cool ? float3(0.7,3.0,4.6):float3(6.5,3.1,0.9))*(1.0-t)*(1.0-t)*(i==0 ? 1.0:0.30);
        } else {
            float3 r=chance(float(i)+b.down.w), s=chance(float(i)*1.7+b.down.w+5.0);
            float life=b.shape.y*(0.35+0.65*r.x), t=age/life;
            if (t>=1.0) return out;
            float height=r.y*2.0-1.0, turn=r.z*6.2831853;
            float3 way=float3(sqrt(1.0-height*height)*float2(cos(turn),sin(turn)),height);
            float along=dot(way,b.axis.xyz);
            if (b.axis.w>0.5 && along<0.0) way-=2.0*along*b.axis.xyz;
            way=normalize(way+b.axis.xyz*b.axis.w*0.6);
            float speed=b.shape.x*(0.30+0.95*s.x*s.x), drag=2.6, slow=exp(-drag*age);
            float3 v=way*speed*slow+b.down.xyz*age;
            p+=way*speed*(1.0-slow)/drag+0.5*b.down.xyz*age*age;
            if (p.z>-0.35) return out;
            float3 tail=p-v*min(age,0.032);
            if (tail.z>-0.3) return out;
            float2 a=p.xy/-p.z, c=tail.xy/-tail.z, line=a-c;
            float size=max(0.011/-p.z,0.85/scale.z), l=length(line);
            float2 u=l>1e-6 ? line/l:float2(1,0);
            float2 q=mix(c,a,uv.x*0.5+0.5)+u*uv.x*size+float2(-u.y,u.x)*uv.y*size;
            p=float3(q*-p.z,p.z);
            float heat=1.0-t;
            // Thin, distant sparks lose light so that they do not swell.
            float thin=min(1.0,(0.011/-p.z)/(0.85/scale.z)*2.0);
            out.colour=(cool ? mix(float3(0.10,0.55,1.3),float3(3.2,6.5,8.0),heat*heat):mix(float3(1.4,0.22,0.02),float3(16,9,3.2),heat*heat))
                *min(1.0,heat*3.0)*thin;
        }
        out.position=float4(p.xy*scale.xy,-p.z*0.5,-p.z);
        out.metres=-p.z;
        return out;
    }
    fragment float4 sparkFragment(SparkPixel in [[stage_in]],depth2d<float,access::read> z [[texture(0)]],
                                  constant float4 &lens [[buffer(0)]]) {
        float gap=depthAt(z,texel(in.position.xy,lens),lens)-in.metres;
        float r=length(in.uv), power;
        if (in.kind==0) power=step(-0.03,gap)*(1.0-in.uv.y*in.uv.y)*(0.25+0.75*saturate(in.uv.x*0.5+0.5));
        else if (in.kind==1) {power=saturate(1.0-r*r);power*=power*power*saturate(gap*1.6+0.7);}
        else power=(1.0-smoothstep(0.0,0.035,abs(r-0.95)))*saturate(gap*2.0+0.5);
        return float4(in.colour*power,0);
    }
    """
}
