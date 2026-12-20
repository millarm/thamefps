import Cocoa
import SceneKit
import simd

typealias P = SIMD2<Double>
typealias V = SIMD3<Double>
struct Building: Decodable { let id: Int, name: String, points: [P], height: Double }
struct Road: Decodable { let name: String, points: [P], width: Double }
struct Town: Decodable { let boundary: [P], buildings: [Building], roads: [Road], trees: [P] }
func v(_ p:P,_ h:Double)->V { V(p.x,h,p.y) }
func sc(_ p:V)->SCNVector3 { SCNVector3(p.x,p.y,p.z) }
func color(_ n:Int)->NSColor {
    NSColor(srgbRed: Double(n>>16)/255, green:Double((n>>8)&255)/255, blue:Double(n&255)/255, alpha:1)
}
func edges(_ p:[P])->[(P,P)] { Array(zip(p,p.dropFirst()+[p[0]])) }
func inside(_ p:P,_ poly:[P])->Bool {
    var hit=false
    var a=poly.last!
    for b in poly {
        if (a.y>p.y) != (b.y>p.y) && p.x < (b.x-a.x)*(p.y-a.y)/(b.y-a.y)+a.x { hit.toggle() }
        a=b
    }
    return hit
}
struct Vertex {
    let pos, normal, rgb: SIMD3<Float>
}
final class Batch {
    var vert=[Vertex]()
    var offset=0.0
    func tri(_ a:V,_ b:V,_ c:V,_ tint:Int) {
        let n=cross(b-a,c-a)
        if length_squared(n)<1e-10 {return}
        let rgb=SIMD3<Float>(Float(tint>>16),Float((tint>>8)&255),Float(tint&255))/255
        let linear=rgb*rgb
        let normal=SIMD3<Float>(normalize(n))
        for pt in [a,b,c] {vert.append(Vertex(pos:SIMD3<Float>(pt+V(0,offset,0)),normal:normal,rgb:linear))}
    }
    func quad(_ a:V,_ b:V,_ c:V,_ d:V,_ tint:Int){
        tri(a,b,c,tint); tri(c,d,a,tint)
    }
    func wall(_ a:P,_ b:P,_ low:Double,_ high:Double,_ tint:Int){
        quad(v(a,low),v(b,low),v(b,high),v(a,high),tint)
    }
    func geometry()->SCNGeometry {
        let data=vert.withUnsafeBytes {Data($0)}
        let sources:[SCNGeometrySource]=[SCNGeometrySource.Semantic.vertex,.normal,.color].enumerated().map { index,semantic in
            SCNGeometrySource(data:data, semantic:semantic, vectorCount:vert.count, usesFloatComponents:true, componentsPerVector:3, bytesPerComponent:4, dataOffset:index*16, dataStride:MemoryLayout<Vertex>.stride)
        }
        let element=SCNGeometryElement(data:nil, primitiveType:.triangles, primitiveCount:vert.count/3, bytesPerIndex:4)
        let g=SCNGeometry(sources:sources,elements:[element])
        let m=SCNMaterial(); m.isDoubleSided=true; m.lightingModel = .lambert
        m.shaderModifiers = [.surface: """
        #pragma body
        float3 p = (scn_frame.inverseViewTransform * float4(_surface.position, 1.0)).xyz;
        float3 normal = abs((scn_frame.inverseViewTransform * float4(_surface.normal, 0.0)).xyz);
        float3 col = _surface.diffuse.rgb;
        float fade = 1.0 - smoothstep(9.0, 40.0, length(_surface.position));
        float2 uv = normal.y > 0.8 ? p.xz : float2(normal.x > normal.z ? p.z : p.x,p.y);
        float2 cell = uv * 16.0;
        float grit = fract(sin(dot(floor(cell),float2(12.9898,78.233)))*4375.5453);
        col *= 1.0 + fade * (grit - 0.5) * 0.09;
        if (normal.y < 0.05 && col.r > col.g * 1.45) {
            float row = uv.y / 0.078;
            float brick = uv.x / 0.23 + 0.5 * fmod(floor(row),2.0);
            float joint = min(fract(row),fract(brick)*2.8);
            col = mix(col, float3(0.52,0.42,0.34),fade*0.52*(1.0-smoothstep(0.025,0.11,joint)));
        }
        if (normal.y > 0.95 && col.r > 0.4 && col.g > 0.32) {
            float2 paving = fract(uv / float2(0.75,0.48));
            col *= 1.0 - fade * 0.28 * (1.0-smoothstep(0.0,0.035,min(paving.x,paving.y)));
        }
        _surface.diffuse.rgb = col;
        """]
         g.materials=[m]
        return g
    }
}
final class World {
    let scene=SCNScene()
    let town:Town
    let survey:Survey
    var tiles=[SIMD2<Int>:Batch]()
    var grid=[SIMD2<Int>:[Building]]()
    var triangles=0
    func tile(_ p:P)->Batch {
        let k=SIMD2<Int>(floor(p/90))
        if let m=tiles[k] {return m}
        let m=Batch(); tiles[k]=m; return m
    }
    func clear(_ p:P)->Bool {
        if !inside(p,town.boundary) {return false}
        for b in grid[SIMD2<Int>(floor(p/20))] ?? [] {
            if inside(p,b.points) {return false}
            for (a,c) in edges(b.points){
                let d=c-a
                let t=max(0,min(1,dot(p-a,d)/max(0.0001,dot(d,d))))
                if distance_squared(p,a+t*d)<0.12 {return false}
            }
        }
        return true
    }
    // Test the same solid footprints used for walking, independent of SceneKit's
    // rendering or picking state. Check crossed grid cells and terrain crests.
    func unobstructed(_ from:V,_ to:V)->Bool {
        let start=P(from.x,from.z), end=P(to.x,to.z), ray=end-start
        let steps=max(1,Int(ceil(length(ray)/0.5)))
        var seen=Set<Int>()
        func det(_ a:P,_ b:P)->Double {a.x*b.y-a.y*b.x}
        for j in 0...steps {
            let t=Double(j)/Double(steps), p=start+t*ray
            if from.y+(to.y-from.y)*t<=survey.height(p)+0.05 {return false}
            for b in grid[PKey(floor(p/20))] ?? [] where seen.insert(b.id).inserted {
                let centre=b.points.reduce(P.zero,+)/Double(b.points.count)
                let top=survey.height(centre)+(survey.roofs[b.id]?.x ?? b.height)
                for (a,c) in edges(b.points) {
                    let edge=c-a, divisor=det(ray,edge)
                    if abs(divisor)<1e-9 {continue}
                    let along=det(a-start,edge)/divisor
                    let across=det(a-start,ray)/divisor
                    if along>=0 && along<=1 && across>=0 && across<=1 &&
                        from.y+(to.y-from.y)*along<=top {return false}
                }
            }
        }
        return true
    }
    init(url:URL) throws {
        town=try JSONDecoder().decode(Town.self,from:Data(contentsOf:url))
        survey=try JSONDecoder().decode(Survey.self,from:Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("survey.json")))
        precondition(survey.elevation.count==311*221)
        let root=scene.rootNode
        scene.background.contents=color(0xbad5e3)
        scene.fogColor=color(0xc8d7dc); scene.fogStartDistance=90; scene.fogEndDistance=370
        let sun=SCNNode(); sun.light=SCNLight(); sun.light!.type = .directional
        sun.eulerAngles=SCNVector3(-0.88,0.64,0); sun.light!.intensity=1050
        sun.light!.color=color(0xffebcc); sun.light!.castsShadow=true
        sun.light!.shadowMapSize=CGSize(width:2048,height:2048)
        sun.light!.automaticallyAdjustsShadowProjection=true
        sun.light!.maximumShadowDistance=65; sun.light!.shadowCascadeCount=3
        sun.light!.shadowColor=NSColor.black.withAlphaComponent(0.55)
        root.addChildNode(sun)
        let sky=SCNNode(); sky.light=SCNLight(); sky.light!.type = .ambient
        sky.light!.color=color(0xdce9ff); sky.light!.intensity=560; root.addChildNode(sky)
        terrain()
        // Approximate central paved envelope pending measured kerb lines.
        ribbon(P(-146,-132),P(85,99),45,0.012,0xb7afa4)
        for road in town.roads {
            for (a,b) in zip(road.points,road.points.dropFirst()){
                let w=road.width
                if distance(a,b)<0.05 {continue}
                let u=normalize(b-a)
                if w>4 {
                    ribbon(a-u,b+u,w+3,0.018,0xb5aea0)
                    ribbon(a-u*0.6,b+u*0.6,w+0.32,0.03,0xd4cdbc)
                }
                ribbon(a-u*0.4,b+u*0.4,w,w>4 ? 0.05:0.04,w>2 ? 0x515459:0x9b9589)
                if w>6 {
                    for d in stride(from:0.5,to:distance(a,b)-2,by:6){
                        ribbon(a+u*d,a+u*(d+2),0.105,0.059,0xece7d7)
                    }
                }
            }
        }
        for b in town.buildings+survey.buildings {build(b)}
        for p in town.trees {tree(p,9,0)}
        for (i,t) in survey.trees.enumerated() {tree(P(t.x,t.y),t.z,i)}
        for m in tiles.values where !m.vert.isEmpty {
            triangles+=m.vert.count/3
            root.addChildNode(SCNNode(geometry:m.geometry()))
        }
        tiles.removeAll()
    }
    func build(_ b:Building){
        let pts=b.points, heights=survey.roofs[b.id]
        let h=heights?.x ?? b.height
        let lo=SIMD2<Int>(floor((pts.reduce(pts[0],simd_min)-1)/20))
        let hi=SIMD2<Int>(floor((pts.reduce(pts[0],simd_max)+1)/20))
        for x in lo.x...hi.x {for y in lo.y...hi.y {grid[PKey(x,y),default:[]].append(b)}}
        let center=pts.reduce(P.zero,+)/Double(pts.count)
        let m=tile(center)
        let ground=survey.height(center)
        m.offset=ground
        defer {m.offset=0}
        var sides=edges(pts)
        if sides.reduce(0.0,{$0+$1.0.x*$1.1.y-$1.1.x*$1.0.y})>0 {sides=edges(Array(pts.reversed()))}
        if b.name=="Thame Town Hall" {townHall(m);return}
        let brick=[0xa9624b,0xc18765,0xeddcc0,0x9d5740,0xe1c4a4,0xb97861][b.id%6]
        let roof=[0x554847,0x494850,0x854d3d][b.id%3]
        for (a,c) in sides {
            let len=distance(a,c)
            if len<0.1 {continue}
            let u=(c-a)/len, n=P(-u.y,u.x)
            m.wall(a,c,min(-0.2,min(survey.height(a),survey.height(c))-ground-0.15),h,brick)
            m.tri(v(a,h),v(c,h),v(center,heights?.y ?? (h+min(2.5,h*0.32))),roof)
            m.wall(a+n*0.09,c+n*0.09,h-0.19,h+0.05,0x423833)
            if len<2.1 || h<3 {continue}
            let count=max(1,Int(len/3.2))
            let floors=max(1,Int((h+0.4)/3))
            for j in 0..<count {
                let mid=a+u*(len*(Double(j)+0.5)/Double(count))
                for f in 0..<floors {
                    let door=f==0 && j==count/2, bottom=door ? 0.06:Double(f)*3+0.84
                    let top=Double(f)*3+2.42
                    let w=door ? 0.52:0.61
                    func panel(_ width:Double,_ offset:Double,_ low:Double,_ high:Double,_ tint:Int){
                        let p=mid+n*offset
                        m.wall(p-u*width,p+u*width,low,high,tint)
                    }
                    panel(w+0.1,0.035,bottom-0.04,top+0.12,0xe9dfca)
                    panel(w,0.06,bottom,top,door ? 0x23433e:0x344451)
                    if !door {
                        panel(0.026,0.085,bottom,top,0xe9dfca)
                        panel(w,0.09,top-0.76,top-0.7,0xe9dfca)
                    }
                }
            }
        }
    }
}
typealias PKey = SIMD2<Int>
