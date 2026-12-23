import MetalKit
import SceneKit
import simd

/// Two samples per metre, in the same east/south axes as the survey.
/// Zero excludes blade roots. Higher values distinguish lawn, meadow and
/// leafy ground under estimated crowns. The terrain itself stays continuous.
final class Turf {
    private let width=6200, height=4480
    private var mask:CGContext?
    private(set) var cover:MTLTexture!
    private let gpu=MTLCreateSystemDefaultDevice()!
    func begin(_ town:Town,_ crowns:[SIMD4<Double>],_ buildings:[Building]) {
        let c=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width,
                        space:CGColorSpaceCreateDeviceGray(),bitmapInfo:CGImageAlphaInfo.none.rawValue)!
        mask=c
        c.setShouldAntialias(false)
        c.setFillColor(gray:0.25,alpha:1)
        c.fill(CGRect(x:0,y:0,width:width,height:height))
        c.translateBy(x:3100,y:2280)
        c.scaleBy(x:2,y:-2)
        c.setFillColor(gray:0.58,alpha:1)
        for i in town.rough {
            let pts=town.greens[i]
            c.beginPath();c.addLines(between:pts.map{CGPoint(x:$0.x,y:$0.y)})
            c.closePath();c.fillPath()
        }
        // Lay down longer grass before road and footpath exclusions.
        c.setStrokeColor(gray:0.58,alpha:1)
        c.setLineWidth(20)
        c.beginPath()
        c.addLines(between:WesternBypass.route(town).map{CGPoint(x:$0.x,y:$0.y)})
        c.strokePath()
        c.setFillColor(gray:1,alpha:1)
        for t in crowns {
            let r=t.w*0.78
            c.fillEllipse(in:CGRect(x:t.x-r,y:t.y-r,width:2*r,height:2*r))
        }
        c.setFillColor(gray:0,alpha:1)
        c.setStrokeColor(gray:0,alpha:1)
        c.setLineWidth(0.74);c.setLineJoin(.round)
        for b in buildings {exclude(b.points)}
    }
    func exclude(_ polygon:[P]) {
        guard let c=mask,let a=polygon.first else {return}
        c.beginPath();c.move(to:CGPoint(x:a.x,y:a.y))
        for p in polygon.dropFirst() {c.addLine(to:CGPoint(x:p.x,y:p.y))}
        c.closePath();c.drawPath(using:.fillStroke)
    }
    // One bit per 50 cm cell. Avoid synchronising with a GPU texture
    // during the simulation or retaining the whole eight-bit mask.
    private var grass=[UInt8]()
    func vegetated(_ p:P)->Bool {
        let q=(p+P(1550,1100))*2
        guard q.x>=0,q.y>=0,q.x<Double(width),q.y<Double(height) else {return false}
        let i=Int(q.y)*width+Int(q.x)
        return grass[i>>3] & (1 << (i&7)) != 0
    }
    func finish(){
        let bytes=mask!.data!.assumingMemoryBound(to:UInt8.self)
        grass=[UInt8](repeating:0,count:width*height/8)
        for i in grass.indices {
            var bits:UInt8=0
            for j in 0..<8 where bytes[i*8+j] != 0 {bits |= 1 << j}
            grass[i]=bits
        }
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.r8Unorm,width:width,height:height,mipmapped:false)
        d.usage = .shaderRead
        cover=gpu.makeTexture(descriptor:d)!
        cover.replace(region:MTLRegionMake2D(0,0,width,height),mipmapLevel:0,withBytes:mask!.data!,bytesPerRow:width)
        mask=nil
    }
    func check(_ world:World) {
        func sample(_ p:P)->Int {
            var value:UInt8=0
            let q=(p+P(1550,1100))*2
            cover.getBytes(&value,bytesPerRow:1,from:MTLRegionMake2D(Int(q.x),Int(q.y),1,1),mipmapLevel:0)
            return Int(value)
        }
        let targets=[P(178,378),P(210,391),spawn,P(-18,-5),Elms.pitch(8,3),PlayArea.at(26.1,13.8),Elms.footway[2],Elms.gate(0,-3),Rail.point(Rail.centre(-6),-6),Rail.point(Rail.stair(-8),-8),P(-488.35,377.83)]
        for p in targets {precondition(sample(p)==0,"Grass on hard surface or water at \(p)")}
        precondition(sample(P(-1400,75))==0 && sample(P(-1394,75))==148)
        let meadow=sample(P(178,338)), lawn=sample(P(405,431))
        print("Meadow and park lawn mask samples",meadow,lawn)
        precondition(meadow==148 && lawn==64)
        let leafy=world.canopySamples.filter {sample(P($0.x,$0.y))==255}.count
        precondition(leafy>3000)
        print("Ground mask validated on the street, flags, courts, play area, path, stream, meadow and park lawn, \(leafy) leafy centres")
    }
    func bind(_ m:SCNMaterial) {
        m.setValue(SCNMaterialProperty(contents:cover!),forKey:"turfMap")
    }
    func elevations(_ survey:Survey,_ start:P,_ step:Double,_ w:Int,_ h:Int)->MTLTexture {
        var grid=[Float]()
        for j in 0..<h {for i in 0..<w {
            grid.append(Float(survey.height(start+P(Double(i),Double(j))*step)))
        }}
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.r32Float,width:w,height:h,mipmapped:false)
        d.usage = .shaderRead
        let image=gpu.makeTexture(descriptor:d)!
        grid.withUnsafeBytes {image.replace(region:MTLRegionMake2D(0,0,w,h),mipmapLevel:0,withBytes:$0.baseAddress!,bytesPerRow:w*4)}
        return image
    }
    func install(_ scene:SCNScene,_ survey:Survey,_ sunlight:Sunlight)->Int {
        let mat=SCNMaterial()
        mat.isDoubleSided=true;mat.lightingModel = .constant
        bind(mat)
        mat.setValue(SCNMaterialProperty(contents:elevations(survey,P(-1550,-1100),10,311,225)),forKey:"turfHeights")
        mat.setValue(SCNMaterialProperty(contents:elevations(survey,P(960,770),0.5,141,121)),forKey:"chinnorHeights")
        mat.setValue(SCNMaterialProperty(contents:elevations(survey,P(550,690),0.5,141,121)),forKey:"parkRoadHeights")
        mat.setValue(SCNMaterialProperty(contents:elevations(survey,P(-680,470),0.5,101,121)),forKey:"cutting")
        mat.setValue(SCNMaterialProperty(contents:sunlight.fine),forKey:"turfSun")
        mat.shaderModifiers=[.geometry:Self.blades]
        // Each lattice site encodes four triangle blades. The first pair
        // samples a dense near field. The other pair spans a wider region.
        // Wrap each lattice beyond the corresponding fade distance.
        var verts=[Vertex]()
        for j in 0..<160 {for i in 0..<160 {for k in 0..<12 {
            verts.append(Vertex(pos:[Float(i),Float(k),Float(j)],normal:[0,1,0],rgb:[1,1,1],uv:.zero))
        }}}
        let g=StaticMesh.geometry(verts)
        g.materials=[mat]
        g.boundingBox=(sc(V(-1550,-40,-1100)),sc(V(1550,40,1140)))
        let node=SCNNode(geometry:g)
        node.name="Ground blades";node.castsShadow=false
        node.renderingOrder=1
        scene.rootNode.addChildNode(node)
        return verts.count/3
    }
    static let blades="""
    #pragma arguments
    texture2d<float> turfMap;
    texture2d<float> turfHeights;
    texture2d<float> cutting;
    texture2d<float> chinnorHeights;
    texture2d<float> parkRoadHeights;
    texture2d<float> turfSun;
    #pragma declaration
    float turfY(texture2d<float> tex,float2 ij) {
        uint2 a=uint2(floor(ij));
        float2 t=fract(ij);
        float b=tex.read(a+uint2(1,0)).r;
        float c=tex.read(a+uint2(0,1)).r;
        if(t.x+t.y<=1.0) return tex.read(a).r*(1.0-t.x-t.y)+b*t.x+c*t.y;
        return tex.read(a+uint2(1,1)).r*(t.x+t.y-1.0)+c*(1.0-t.x)+b*(1.0-t.y);
    }
    #pragma body
    float3 eye=scn_frame.inverseViewTransform[3].xyz;
    float outer=step(6.0,_geometry.position.y);
    float density=mix(11.0,5.0,outer);
    float2 cell=floor(eye.xz*density)+_geometry.position.xz-80.0;
    float3 seed=fract(cell.xyx*float3(0.1031,0.1030,0.0973));
    seed+=dot(seed,seed.yzx+33.33);
    seed=fract((seed.xxy+seed.yzz)*seed.zyx);
    float2 root=(cell+seed.xy)/density;
    float2 tc=(root+float2(1550,1100))*2.0;
    float zone=turfMap.read(uint2(max(tc,float2(0)))).r;
    float range=distance(root,eye.xz);
    if(zone<0.1 || range>=mix(7.0,15.7,outer) || any(tc<0.0) || any(tc>=float2(6200,4480))) {
        _geometry.position.xyz=float3(eye.x,-60,eye.z);
    } else {
        float2 fine=(root-float2(-680,470))*2.0;
        float y=all(fine>=0.0) && all(fine<float2(100,120)) ? turfY(cutting,fine):turfY(turfHeights,tc*0.05);
        float2 bridge=(root-float2(960,770))*2.0;
        if(all(bridge>=0.0) && all(bridge<float2(140,120))) y=turfY(chinnorHeights,bridge);
        bridge=(root-float2(550,690))*2.0;
        if(all(bridge>=0.0) && all(bridge<float2(140,120))) y=turfY(parkRoadHeights,bridge);
        float blade=floor(_geometry.position.y/3.0);
        float k=_geometry.position.y-blade*3.0;
        float tip=step(1.5,k);
        float angle=seed.z*6.283185+blade*2.399963;
        float2 u=float2(cos(angle),sin(angle)),n=float2(-u.y,u.x);
        float woodland=step(0.8,zone);
        float tall=step(0.42,zone)*(1.0-woodland);
        float patch=sin(root.x*3.1+root.y*1.6+sin(root.y*4.2));
        float h=(0.052+0.115*tall)*(0.68+0.64*seed.x+0.28*patch)*(0.76+0.3*fract(0.43*blade+seed.y));
        float extent=mix(6.9,15.6,outer)*(0.84+0.16*seed.z);
        h*=1.0-smoothstep(extent*0.52,extent,range);
        h*=1.0-woodland*(0.39+0.38*seed.z);
        // Shared phase across neighbouring tufts, with the root fixed.
        float gust=sin(dot(root,float2(0.88,0.63))-scn_frame.time*2.1);
        gust+=0.38*sin(root.x*2.6-root.y*1.8-scn_frame.time*3.4);
        float2 lean=n*(0.39+0.34*seed.y)+float2(0.21,0.095)*(1.0+gust*(0.27+0.74*tall));
        float2 p=root+n*0.019+u*(k-0.5)*(1.0-tip)*(0.011+0.012*outer*smoothstep(2.0,8.0,range))+lean*h*tip;
        _geometry.position.xyz=float3(p.x,y-0.005+h*tip,p.y);
        float2 shadowUV=(root+float2(1.38,-0.77)*(y+h))/128.0+0.5;
        float inShade=step(y+h+0.045,turfSun.read(uint2(fract(shadowUV)*4096.0)).r);
        float3 green=mix(float3(0.090,0.165,0.036),float3(0.24,0.31,0.081),seed.y);
        green=mix(green,float3(0.43,0.322,0.103),tall*smoothstep(0.79,1.05,seed.z+patch*0.18));
        green=mix(green,green*float3(0.68,0.43,0.65),woodland);
        green*=mix(0.54,1.63,tip)*(0.82+0.38*seed.z);
        green*=mix(\(Daylight.sun(1.15,1.12,0.96)),\(Daylight.sky(0.36,0.46,0.52)),max(inShade,\(Life.cover("root"))));
        _geometry.color=float4(green,1.0);
    }
    """
}
