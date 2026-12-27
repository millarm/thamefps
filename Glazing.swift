import Cocoa
import SceneKit
import simd

/// Each frontage sees three square views, looking left, straight out and right.
/// Bake once without reflective panes, player equipment or moving targets.
final class Glazing {
    struct Probe {
        let centre:V, normal:P, name:String
    }
    weak var mirror:DroneMirror?
    var probes=[Probe]()
    private var points=[SCNVector3](), normals=[SCNVector3](), uv=[CGPoint]()
    var paneCount:Int {points.count/6}
    static let cornerStandOff=0.095
    private var shared=[PKey:[Int]]()
    /// The street kit draws thousands of short walls. Those that face the same
    /// way along one line use the same view, because each pane already allows
    /// for its distance from the view.
    func share(_ f:Front,_ y:Double,_ name:String,depth:Double=0.52)->Int {
        let p=v(f.point(0,depth),y+f.m.offset), cell=PKey(floor(P(p.x,p.z)/14)), across=v(f.u,0), out=v(f.n,0)
        for x in -1...1 {for z in -1...1 {for i in shared[cell &+ PKey(x,z)] ?? [] {
            let d=probes[i].centre-p
            if dot(probes[i].normal,f.n)>0.99 && abs(dot(d,across))<13.5 && abs(dot(d,out))<2.6 && abs(d.y)<2.6 {return i}
        }}}
        let i=register(f,y,name.hasPrefix("street-kit/") ? name:"street-kit/"+name,depth:depth)
        shared[cell,default:[]].append(i)
        return i
    }
    func register(_ f:Front,_ y:Double,_ name:String,depth:Double=0.52)->Int {
        probes.append(Probe(centre:v(f.point(0,depth),y+f.m.offset),normal:f.n,name:name))
        return probes.count-1
    }
    func pane(_ index:Int,_ f:Front,_ x:Double,_ width:Double,_ low:Double,_ high:Double,lowGlare:Bool=false) {
        let probe=probes[index]
        mirror?.add(v(f.point(x,0.174),(low+high)*0.5+f.m.offset),f.n,width,high-low,index)
        for (i,h) in [(-1.0,low),(1,low),(1,high),(1,high),(-1,high),(-1,low)] {
            let dx=x+i*width/2
            let pos=v(f.point(dx,0.174),h+f.m.offset)
            points.append(sc(pos))
            normals.append(sc(v(f.n,0)))
            // The unsigned coordinate contains the atlas cell and the
            // lateral offset. Its sign selects the display glass finish.
            let packed=Double(index)*64+32+dot(pos-probe.centre,v(f.u,0))
            uv.append(CGPoint(x:lowGlare ? -packed:packed,y:pos.y-probe.centre.y))
        }
    }
    func bake(_ scene:SCNScene,_ sunlight:Sunlight,columns:Int=4,size:Int=512,file:String="Reflections.jpg") throws {
        let camera=SCNNode()
        camera.camera=SCNCamera()
        camera.camera!.fieldOfView=90
        camera.camera!.zNear=0.08; camera.camera!.zFar=World.farPlane
        scene.rootNode.addChildNode(camera)
        defer {camera.removeFromParentNode()}
        let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
        renderer.scene=scene;renderer.pointOfView=camera
        let rows=(probes.count+columns-1)/columns
        let ctx=CGContext(data:nil,width:columns*3*size,height:rows*size,bitsPerComponent:8,bytesPerRow:0,
                          space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
        // Visit nearby views together to reuse the two sunlight projections.
        func cell(_ p:Probe)->Int {
            let c=PKey(floor(P(p.centre.x,p.centre.z)/32+0.5))
            return c.x*1024+c.y
        }
        let order=probes.indices.sorted {cell(probes[$0])<cell(probes[$1])}
        for (done,i) in order.enumerated() {
            if done%100==99 {print("Rendering frontage \(done+1) of \(order.count)")}
            let probe=probes[i]
            let n=probe.normal, right=P(-n.y,n.x)
            camera.position=sc(probe.centre)
            sunlight.prepare(camera.position)
            for (face,d) in [-right,n,right].enumerated() {
                autoreleasepool {
                    camera.eulerAngles=sc(V(0,atan2(-d.x,-d.y),0))
                    let shot=renderer.snapshot(atTime:0,with:CGSize(width:size,height:size),antialiasingMode:.multisampling2X)
                    let region=CGRect(x:((i%columns)*3+face)*size,y:(rows-1-i/columns)*size,width:size,height:size)
                    ctx.draw(shot.cgImage(forProposedRect:nil,context:nil,hints:nil)!,in:region)
                }
            }
        }
        try ReflectionAtlas.validate(ctx,file)
        let jpeg=NSBitmapImageRep(cgImage:ctx.makeImage()!).representation(using:.jpeg,properties:[.compressionFactor:0.93])!
        try jpeg.write(to:URL(fileURLWithPath:file),options:.atomic)
        print("Baked \(probes.count*3) street views in \(file)")
    }
    static func material(_ img:MTLTexture,_ mirror:DroneMirror?=nil)->SCNMaterial {
        let material=SCNMaterial()
        material.lightingModel = .constant
        material.blendMode = .alpha
        material.writesToDepthBuffer=false
        material.transparencyMode = .aOne
        let atlas=SCNMaterialProperty(contents:img)
        atlas.mipFilter = .linear
        material.setValue(atlas,forKey:"streetMap")
        if let mirror {material.setValue(SCNMaterialProperty(contents:mirror.texture),forKey:"droneGlass")}
        LiveMirror.attach(material)
        material.shaderModifiers=[.fragment:"""
        #pragma arguments
        texture2d<float> streetMap;
        \(LiveMirror.arguments)
        \(mirror == nil ? "" : "texture2d<float> droneGlass;")
        #pragma transparent
        #pragma declaration
        \(LiveMirror.declaration)
        #pragma body
        float2 packedUV = _surface.diffuseTexcoord;
        bool lowGlare=packedUV.x<0.0;
        packedUV.x=abs(packedUV.x);
        float index = floor(packedUV.x/64.0);
        float offset = packedUV.x-index*64.0-32.0;
        float3 eyeRay = normalize((scn_frame.inverseViewTransform * float4(_surface.position,0.0)).xyz);
        float3 N = normalize((scn_frame.inverseViewTransform * float4(_surface.normal,0.0)).xyz);
        float3 R = reflect(eyeRay,N);
        float3 T = float3(-N.z,0.0,N.x);
        // Approximate translation of the reflection across a long display.
        float3 ray = normalize(R*22.0 - T*offset + float3(0,packedUV.y,0));
        float x=dot(ray,T), z=dot(ray,N);
        constexpr sampler streetSampler(coord::normalized,filter::linear,mip_filter::linear);
        float columns=4.0, tileSize=512.0, maxLevel=3.0;
        float2 tileCount=float2(3.0*columns,float(streetMap.get_height())/tileSize);
        // Double the angular resolution at the glass. From 11 m onward
        // keep the same pixel footprint as the previous 256 px faces.
        float lod=clamp(log2(max(1.0,length(_surface.position)/5.5)),0.0,maxLevel);
        // The two projected faces meet at 45 degrees. Blend back to
        // the 256 px footprint there to avoid a sharp step while turning.
        lod=max(lod,1.0-smoothstep(0.0,0.055,abs(abs(x)-z)));
        \(ReflectionAtlas.streetUV)
        float3 street=streetMap.sample(streetSampler,(cell+st)/tileCount,level(lod)).rgb;
        float sky=smoothstep(0.88,1.3,screen.y);
        float3 tint=float3(0.76,0.9,0.97);
        street=mix(street,float3(0.35,0.53,0.71)/tint,sky);
        \(Daylight.glint("R",1.0))
        \(LiveMirror.sample("street","(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz","R","abs(dot(eyeRay,N))","1.15"))
        uint mirrorBase=0;
        float3 mirrorRay=R;
        \(mirror == nil ? "" : DroneMirror.sample)
        float3 glass=street*tint;
        float fresnel=pow(1.0-abs(dot(eyeRay,N)),3.0);
        float alpha=lowGlare ? 0.085+0.775*fresnel:0.27+0.59*fresnel;
        _output.color=float4((glass+float3(0.012,0.021,0.029))*alpha,alpha);
        """]
        return material
    }
    func install(_ scene:SCNScene,_ url:URL) throws {
        let img=try ReflectionAtlas.load(url,levels:4)
        precondition(img.width==6144 && img.height==((probes.count+3)/4)*512)
        let g=SCNGeometry(sources:[SCNGeometrySource(vertices:points),SCNGeometrySource(normals:normals),SCNGeometrySource(textureCoordinates:uv)],
                          elements:[SCNGeometryElement(data:nil,primitiveType:.triangles,primitiveCount:points.count/3,bytesPerIndex:4)])
        let material=Self.material(img,mirror)
        g.materials=[material]
        let node=SCNNode(geometry:g)
        node.castsShadow=false;node.renderingOrder=8
        scene.rootNode.addChildNode(node)
    }
}

func checkRetail() {
    let panes=world.glazing
    print("Registered \(panes.probes.count) shop, kiosk and shelter views with \(panes.paneCount) panes")
    precondition(panes.probes.count==60 && panes.paneCount==283,"Unexpected frontages \(panes.probes.count), panes \(panes.paneCount)")
    precondition(panes.probes.filter{$0.name=="Town Hall K6"}.count==3)
    for probe in panes.probes where !probe.name.hasSuffix(" shelter") && probe.name != "Town Hall K6" {
        let p=P(probe.centre.x,probe.centre.z)
        if probe.name=="Deli entrance" {
            let pane=v(Deli.entrance+Deli.out*0.01,probe.centre.y)
            precondition(world.unobstructed(probe.centre,pane))
            continue
        }
        if probe.name=="Gloria’s corner" {
            // The western return faces the perpendicular passage wall.
            // Check the actual capture point and the oblique view from the court.
            let pane=p-probe.normal*Glazing.cornerStandOff
            let eye=pane+Greyhound.courtOut*1.72+Greyhound.courtAxis*0.245
            precondition(world.clear(eye) && world.shopApproach(pane,Greyhound.courtOut))
            precondition(world.unobstructed(v(eye,probe.centre.y),v(pane+probe.normal*0.01,probe.centre.y)))
            precondition(world.unobstructed(probe.centre,v(pane+probe.normal*0.01,probe.centre.y)))
            continue
        }
        precondition(world.shopApproach(p-probe.normal*0.52,probe.normal),"Enclosed shop view at \(p)")
    }
    for (a,b) in [(P(-85.79,-40.97),P(-89.5,-45.2)),(P(-67.16,-100.06),P(-63.76,-98.06))] {
        let u=normalize(b-a)
        precondition(!world.shopApproach((a+b)/2,P(-u.y,u.x)))
    }
    precondition(panes.probes.filter{$0.name=="High Street shelter"}.count==6)
    precondition(panes.probes.filter{$0.name=="Town Hall shelter"}.count==6)
    precondition(panes.probes.filter{$0.name=="Sainsbury's"}.count==2)
    let shop=world.town.buildings.first{$0.id==158796971}!
    let centre=shop.points.reduce(P.zero,+)/Double(shop.points.count)
    let base=world.survey.height(centre)+world.wallHeight(shop)
    for (i,pair) in edges(shop.points).enumerated() where i==6 || i==7 {
        let (a,b)=pair,u=normalize(b-a)
        let p=(a+b)/2+P(u.y,-u.x)*(i==6 ? 3.96:3.67)
        let hit=world.contact(v(p,base+6),v(p,base-1))!
        precondition(abs(hit.point.y-base-(i==6 ? 2.01:2.72))<0.002)
    }
    for sign in [-1.0,1.0] {
        let kerb=sign>0 ? 3.78:3.4
        let post=Crossing.point(sign*(kerb+0.46),sign*1.94)
        precondition(!world.clear(post))
        let rise=world.streetRise(Crossing.point(sign*(kerb+0.15),0))
        precondition(abs(rise-0.077)<0.001)
        precondition(abs(world.streetRise(Crossing.point(sign*(kerb+0.3),3.2))-0.161)<0.001)
        let a=world.survey.point(post-Crossing.along,1.11)
        let b=world.survey.point(post+Crossing.along,1.11)
        precondition(!world.unobstructed(a,b))
    }
    for i in -28...28 {precondition(world.clear(Crossing.point(Double(i)*0.2,0)))}
    Postbox.check(world)
    HighStreet.check(world)
    print("Validated \(panes.paneCount) panes, \(panes.probes.count) capture points, both supermarket ridges, dropped kerbs and signal posts")
}
