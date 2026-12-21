import Cocoa
import SceneKit
import simd

/// Local metres along a frontage (x), outward (z) and above its base (y).
struct Front {
    let m:Batch, origin:P, u:P, n:P
    init(_ batch:Batch,_ p:P,_ tangent:P) {
        m=batch; origin=p; u=normalize(tangent); n=P(-u.y,u.x)
    }
    func point(_ x:Double,_ z:Double)->P {origin+u*x+n*z}
    func box(_ x:Double,_ z:Double,_ w:Double,_ d:Double,_ y:Double,_ top:Double,_ tint:Int) {
        let a=point(x-w/2,z-d/2), b=a+n*d, c=b+u*w, e=a+u*w
        for (p,q) in [(a,b),(b,c),(c,e),(e,a)] {m.wall(p,q,y,top,tint)}
        m.quad(v(a,top),v(b,top),v(c,top),v(e,top),tint)
        m.quad(v(e,y),v(c,y),v(b,y),v(a,y),tint)
    }
    func panel(_ x:Double,_ z:Double,_ w:Double,_ y:Double,_ top:Double,_ tint:Int) {
        m.wall(point(x-w/2,z),point(x+w/2,z),y,top,tint)
    }
    func circle(_ x:Double,_ z:Double,_ y:Double,_ radius:Double,_ tint:Int) {
        let mid=v(point(x,z),y)
        func rim(_ j:Int)->V {
            let a=Double(j)*Double.pi/24
            return mid+v(u*(cos(a)*radius),sin(a)*radius)
        }
        for j in 0..<48 {m.tri(mid,rim(j+1),rim(j),tint)}
    }
    func arch(_ x:Double,_ z:Double,_ y:Double,_ radius:Double,_ rise:Double,_ thickness:Double,_ tint:Int) {
        func p(_ j:Int,_ d:Double)->V {
            let angle=Double(j)*Double.pi/24
            return v(point(x+(radius+d)*cos(angle),z),y+(rise+d)*sin(angle))
        }
        for j in 0..<24 {
            m.quad(p(j,0),p(j+1,0),p(j+1,thickness),p(j,thickness),tint)
        }
    }
    func sign(_ value:String,_ width:Double,_ height:Double,_ z:Double,_ y:Double,_ tint:Int,_ x:Double=0,font:NSFont?=nil) {
        let text=SCNText(string:value,extrusionDepth:0.02)
        text.font=font ?? NSFont.systemFont(ofSize:16,weight:.semibold)
        text.flatness=0.25
        text.firstMaterial?.diffuse.contents=color(tint)
        let node=SCNNode(geometry:text)
        let (lo,hi)=node.boundingBox
        let scale=min(width/max(1,hi.x-lo.x),height/max(1,hi.y-lo.y))
        node.scale=SCNVector3(scale,scale,scale)
        node.pivot=SCNMatrix4MakeTranslation((lo.x+hi.x)/2,(lo.y+hi.y)/2,0)
        node.eulerAngles.y=atan2(n.x,n.y)
        node.position=sc(v(point(x,z),m.offset+y))
        node.castsShadow=false
        let lod=SCNLevelOfDetail(geometry:nil,worldSpaceDistance:65)
        text.levelsOfDetail=[lod]
        m.labels.append(node)
    }
    func pos(_ x:Double,_ z:Double,_ y:Double)->V {v(point(x,z),y)}
    // Prismatic stock, ropes and round rails in any orientation.
    func rod(_ a:V,_ b:V,_ r:Double,_ ink:Int,_ sides:Int=7) {
        let d=normalize(b-a)
        let axis=normalize(cross(d,abs(d.y)>0.88 ? V(1,0,0):V(0,1,0)))
        let normal=cross(d,axis)
        func rim(_ i:Int)->V {
            let t=Double(i)*2*Double.pi/Double(sides)
            return (axis*cos(t)+normal*sin(t))*r
        }
        var p=rim(0)
        for i in 1...sides {
            let q=rim(i)
            m.quad(a+p,b+p,b+q,a+q,ink)
            if r>=0.04 {m.tri(a,a+p,a+q,ink);m.tri(b,b+q,b+p,ink)}
            p=q
        }
    }
    func bench(_ x:Double,_ z:Double) {
        for j in 0..<5 {
            box(x,z-0.18+0.09*Double(j),1.85,0.076,0.41,0.48,0x95623c)
            box(x,z-0.24,1.85,0.05,0.5+Double(j)*0.09,0.57+Double(j)*0.09,0x82563a)
        }
        for s in [-0.71,0.71] {
            box(x+s,z,0.07,0.44,0,0.44,0x242828)
            box(x+s,z-0.28,0.06,0.05,0,0.94,0x242828)
        }
    }
}

extension World {
    func furniture(){
        let axis=normalize(P(0.68,0.73))
        func place(_ p:P,_ dir:P,_ radius:Double,_ draw:(Front)->Void){
            let m=tile(p)
            m.offset=survey.height(p)+streetRise(p)
            draw(Front(m,p,dir))
            m.offset=0
            obstacles.append((p,radius))
        }
        for board in BrookBoard.sites {board.install(self)}
        for column in streetLights {column.install(self)}
        for stop in busStops {stop.install(self)}
        for box in Postbox.sites {box.install(self)}
        townHallStop()
        busBay(HallStop.bay)
        busBay(Cooperative.bay)
        paradeStop()
        townHallKiosk()
        cycleParking()
        place(P(-14.29,-16.38),P(-0.7,0.71),0.45){$0.bench(0,0)}
        marketSeats()
        do {
            let p=P(-12.63,-17.63)
            place(p,axis,0.32){f in
                f.box(0,0,0.56,0.56,0.02,0.99,0x222728)
                for h in [0.12,0.8,0.95] {f.box(0,0,0.58,0.58,h,h+0.025,0xd3b56c)}
                f.panel(0,0.29,0.39,0.64,0.77,0x07090a)
            }
        }
        for p in [P(-15.8,-14.5),P(-21.4,-8.0)] {
            place(p,P(-0.68,0.73),0.08){f in
                f.box(0,0,0.075,0.075,0,2.72,0x83837e)
                f.circle(0,0.05,2.48,0.345,0xf2eee3)
                f.circle(0,0.06,2.48,0.316,0xc5272c)
                f.panel(0,0.07,0.47,2.42,2.54,0xfff8ee)
            }
        }
    }
}

extension Front {
    /// Timber casements and sash windows in the historic core. The frontage
    /// rhythm is estimated where no individual architectural survey exists.
    func opening(_ low:Double,_ top:Double,_ door:Bool,_ seed:Int,_ retail:Bool,_ toe:Double?)->Double {
        let w=door ? 1.06:(retail ? 1.15:1.04+Double(seed%3)*0.11)
        let frame=[0xefe9dc,0xdedacc,0xe9dfca,0xd4cab2][seed%4]
        let surround=retail ? 0xcbbca3:0x9a705b
        let paint=[0x263e39,0x293342,0x5e3533,0x343335,0x435652][seed%5]
        panel(0,0.024,w+0.22,low-0.072,top+0.12,0x584943)
        box(0,0.079,w+0.33,0.18,top+0.035,top+0.175,surround)
        if door, let toe {
            box(0,0.135,w+0.21,0.29,toe-0.08,low+0.019,0x8e8070)
            panel(0,0.281,w+0.21,low-0.006,low+0.017,0xafa38f)
        } else {
            box(0,0.087,w+0.21,0.18,low-0.091,low+0.019,frame)
        }
        panel(0,0.035,w,low,top,door ? paint:0x344451)
        for side in [-1.0,1.0] {
            panel(side*w*0.5,0.123,0.086,low,top+0.08,frame)
            let x=side*(w*0.5-0.043)
            m.wall(point(x,0.034),point(x,0.123),low,top,frame)
        }
        panel(0,0.094,w,top-0.045,top+0.047,frame)
        if door {
            panel(0,0.061,w-0.07,top-0.325,top-0.05,0x344451)
            panel(0,0.09,w,top-0.395,top-0.319,frame)
            for s in [-1.0,1.0] {
                for j in 0...1 {
                    let y=low+0.13+Double(j)*0.91
                    panel(s*0.222,0.053,0.372,y,y+0.746,0x171d1f)
                    panel(s*0.222,0.066,0.304,y+0.035,y+0.711,paint)
                }
            }
            box(0,0.101,0.342,0.048,low+0.877,low+0.947,0xc0a465)
            box(0.375,0.121,0.049,0.056,low+0.986,low+1.092,0xc0a465)
        } else {
            let mid=(low+top)*0.5
            let divisions=retail || seed%3==0 ? 3:2
            for i in 1..<divisions {
                panel(w*(Double(i)/Double(divisions)-0.5),0.075,0.029,low,top,frame)
            }
            if divisions==3 {
                for h in [(low+mid)/2,(mid+top)/2] {panel(0,0.078,w,h-0.014,h+0.014,frame)}
            }
            panel(0,0.104,w,mid-0.033,mid+0.033,frame)
            if seed%4==1 {
                panel(0,0.049,w-0.08,top-0.37,top-0.046,0x9e9381)
                panel(0,0.059,w-0.08,top-0.398,top-0.36,0x716757)
            }
            if seed%5==1 && retail {
                for s in [-1.0,1.0] {
                    box(s*(w/2+0.335),0.061,0.42,0.096,low,top,paint)
                    for i in 0..<12 {
                        let y=low+Double(i)*0.123
                        panel(s*(w/2+0.335),0.116,0.34,y,y+0.022,0x181e24)
                    }
                }
            }
        }
        return w
    }
}

// The mapped stop is on the kerb. Place the shelter on the stone paving,
// with its short northwest end beyond the mapped litter bin.
enum HallStop {
    static let u=normalize(P(0.68,0.73)), n=P(-u.y,u.x)
    static let kerb=P(-5.15,7.75)
    static let centre=kerb+u*3.77-n*2.40
    static let pitch=0.952, half=2.38, depth=0.47
    static func bay(_ x:Double,_ z:Double)->P {kerb+u*(x+3.06)+n*(z-1.14)}
    static func point(_ x:Double,_ z:Double)->P {centre+u*x+n*z}
}

extension World {
    func townHallStop() {
        let c=HallStop.centre, p=HallStop.point
        let base=survey.height(c)+streetRise(c)
        let ink=0x202734, trim=0x414951, span=HallStop.half, d=HallStop.depth
        parkMesh(c,HallStop.u,material:.metal) { f in
            let m=f.m
            m.offset=base
            // The through route is on the Town Hall side. Five fixed sheets
            // face the buses, with short glazed returns at the ends.
            func post(_ x:Double,_ z:Double) {
                f.box(x,z,0.071,0.071,-0.09,2.38,ink)
                f.box(x,z,0.106,0.105,-0.07,0.117,trim)
                f.box(x,z,0.09,0.09,2.13,2.33,trim)
            }
            for i in 0...5 {post(Double(i)*HallStop.pitch-span,d)}
            for s in [-1.0,1.0] {
                post(s*span,-d)
                f.box(s*span,0,0.065,2*d,2.25,2.34,ink)
                barrier(p(s*span,-d),p(s*span,d),0.039)
            }
            barrier(p(-span,d),p(span,d),0.04)
            for y in [0.145,1.075,2.232] {
                f.box(0,d,2*span+0.06,0.075,y,y+0.078,ink)
                for s in [-1.0,1.0] {f.box(s*span,0,0.066,2*d,y,y+0.078,ink)}
            }
            func roof(_ x:Double,_ i:Int,_ dy:Double)->V {
                let t=Double(i)/8-1
                return v(p(x,t*0.652),2.52-0.155*t*t+dy)
            }
            for i in 0..<16 {
                for h in [-0.047,0.0] {
                    m.quad(roof(-2.48,i,h),roof(2.48,i,h),roof(2.48,i+1,h),roof(-2.48,i+1,h),h<0 ? 0x858784:trim)
                }
                for x in [-2.48,2.48] {
                    m.quad(roof(x,i,0),roof(x,i+1,0),roof(x,i+1,-0.107),roof(x,i,-0.107),ink)
                }
                for x in [-2.38,-0.476,0.476,2.38] {
                    f.rod(roof(x,i,-0.058),roof(x,i+1,-0.058),0.023,trim,5)
                }
            }
            for z in [-0.622,0.622] {
                f.box(0,z,4.96,0.11,2.233,2.374,ink)
                f.box(0,z,4.974,0.122,2.37,2.397,trim)
            }
            // Back of the information case is plain against the street.
            let inside=Front(m,c,-HallStop.u)
            inside.box(0,0.651,1.53,0.079,2.229,2.377,0x354150)
            inside.sign("TOWN HALL",1.25,0.105,0.695,2.302,0xf5ebd7)
            inside.box(0,-0.418,0.876,0.096,1.117,2.228,ink)
            townPlan(inside)
            for x in [-1.41,1.41] {
                inside.box(x,-0.316,0.078,0.246,-0.065,0.495,ink)
                inside.box(x,-0.277,0.143,0.33,0.411,0.466,trim)
            }
            for i in 0...5 {
                let x=(Double(i)-2.5)*0.489
                inside.box(x,-0.285,0.473,0.315,0.463,0.508,0x303a44)
                inside.box(x,-0.137,0.474,0.023,0.445,0.492,ink)
            }
            barrier(p(-1.46,0.29),p(1.46,0.29),0.158)
        }
        shelterGlass(c,base,-HallStop.u,HallStop.pitch,d,d,"Town Hall shelter",bays:5,low:0.192,high:2.266)
        stopFurniture()
    }

    // Print the game geography on the inside of the case. Its backing
    // provides the collision surface, with one texture for all the fine ink.
    private func townPlan(_ f:Front) {
        let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:768,pixelsHigh:960,
            bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap)
        let teal=0x1e4c54, paper=0xf5f2e7
        func text(_ value:String,_ x:Double,_ y:Double,_ size:Double,_ ink:Int) {
            (value as NSString).draw(at:NSPoint(x:x,y:y),withAttributes:[
                .font:NSFont.systemFont(ofSize:size,weight:.semibold),.foregroundColor:color(ink)])
        }
        func map(_ p:P)->NSPoint {NSPoint(x:384+2*p.x,y:488-2*p.y)}
        func path(_ points:[P])->NSBezierPath {
            let line=NSBezierPath()
            line.move(to:map(points[0]))
            for p in points.dropFirst() {line.line(to:map(p))}
            return line
        }
        color(paper).setFill()
        NSRect(x:0,y:0,width:768,height:960).fill()
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect:NSRect(x:18,y:124,width:732,height:716)).addClip()
        color(0xe4e4d7).setFill()
        NSRect(x:18,y:124,width:732,height:716).fill()
        color(0xb3cea1).setFill()
        for green in town.greens {path(green).fill()}
        for road in town.roads where road.points.contains(where:{length_squared($0)<300*300}) {
            let line=path(road.points)
            line.lineWidth=max(2,road.width*2)
            line.lineJoinStyle = .round
            line.lineCapStyle = .round
            color(road.name.isEmpty ? 0xf6f5ea:0xffffff).setStroke()
            line.stroke()
        }
        for b in town.buildings+survey.buildings where length_squared(b.points[0])<300*300 {
            let outline=path(b.points)
            outline.close()
            color(0x9caead).setFill(); outline.fill()
            color(0xdce1db).setStroke();outline.lineWidth=1.6;outline.stroke()
        }
        for (name,point) in [("Library",P(94,19)),("Birdcage",P(59,50)),("Waitrose",P(22,-151))] {
            let q=map(point)
            color(teal).setFill()
            NSBezierPath(ovalIn:NSRect(x:q.x-8,y:q.y-8,width:16,height:16)).fill()
            let width=Double(name.count)*13+20
            color(paper).setFill()
            NSRect(x:q.x-width/2,y:q.y-41,width:width,height:30).fill()
            text(name,q.x-width/2+8,q.y-40,22,teal)
        }
        let here=map(HallStop.centre)
        color(0xbf4730).setFill()
        NSBezierPath(ovalIn:NSRect(x:here.x-13,y:here.y-13,width:26,height:26)).fill()
        NSRect(x:here.x-188,y:here.y-21,width:166,height:42).fill()
        text("YOU ARE HERE",here.x-179,here.y-14,21,paper)
        NSGraphicsContext.restoreGraphicsState()
        color(teal).setFill()
        NSRect(x:0,y:858,width:768,height:102).fill()
        text("THAME",29,874,56,paper)
        text("TOWN CENTRE",459,888,34,paper)
        text("Town Hall",24,65,33,teal)
        text("© OpenStreetMap contributors",24,23,20,teal)
        text("N ↑",662,66,34,teal)
        color(teal).setFill();NSRect(x:508,y:32,width:100,height:6).fill()
        text("50 m",620,22,22,teal)
        NSGraphicsContext.restoreGraphicsState()
        let plan=SCNPlane(width:0.785,height:0.99)
        let material=SCNMaterial()
        material.diffuse.contents=bitmap.cgImage!
        material.diffuse.mipFilter = .linear
        material.diffuse.maxAnisotropy=8
        material.lightingModel = .lambert
        plan.materials=[material]
        let node=SCNNode(geometry:plan)
        node.position=sc(f.pos(0,-0.364,f.m.offset+1.671))
        node.eulerAngles.y=atan2(f.n.x,f.n.y)
        node.castsShadow=false
        f.m.labels.append(node)
    }

    private func stopFurniture() {
        let p=HallStop.point, ink=0x242a31
        let bin=p(-3.17,0.58)
        barrier(bin-HallStop.u*0.23,bin+HallStop.u*0.23,0.322)
        parkMesh(bin,HallStop.u,material:.metal) { f in
            f.m.offset+=streetRise(bin)
            f.box(0,0,0.974,0.562,-0.038,0.833,0x303439)
            f.box(0,0,0.912,0.554,-0.062,0.128,ink)
            f.box(0,0,0.879,0.421,0.81,1.033,0x11151a)
            for x in [-0.45,0.0,0.45] {f.box(x,0,0.073,0.556,0.817,1.042,ink)}
            f.box(0,0,1.012,0.578,1.017,1.072,0x3c4041)
            f.box(0,0,0.923,0.486,1.072,1.105,0x47494a)
            for s in [-1.0,1.0] {
                let face=Front(f.m,bin,HallStop.u*s)
                for i in [-1.0,1.0] {
                    face.panel(i*0.225,0.284,0.352,0.643,0.777,i<0 ? 0x67484a:0x326082)
                    face.sign(i<0 ? "LITTER":"RECYCLING",0.31,0.044,0.29,0.708,0xe2e1d7,i*0.225)
                }
            }
        }
        let flag=p(3.49,0.178)
        barrier(flag,flag,0.053)
        parkMesh(flag,HallStop.u,material:.metal) { f in
            f.m.offset+=streetRise(flag)
            f.rod(f.pos(0,0,-0.08),f.pos(0,0,2.721),0.049,ink,10)
            f.box(0,0,0.13,0.13,-0.035,0.176,0x383c3d)
            f.box(0,0,0.167,0.154,1.92,2.076,0xbcaa51)
            f.box(0,0,0.259,0.121,0.82,1.803,0x26574d)
            f.panel(0,0.064,0.198,0.884,1.744,0xd3dad2)
            for i in 0..<10 {
                let y=0.923+Double(i)*0.08
                f.panel(0,0.067,0.161,y,y+0.018,i%3==0 ? 0x315e51:0x888d89)
            }
            let axis=normalize(HallStop.u-HallStop.n*0.69)
            let mid=flag+axis*0.296
            let plate=Front(f.m,mid,axis)
            plate.box(0,0,0.598,0.074,2.143,2.659,ink)
            for s in [-1.0,1.0] {
                let g=Front(f.m,mid,axis*s)
                g.panel(0,0.04,0.558,2.168,2.587,0xf2f2e9)
                g.panel(0,0.044,0.459,2.254,2.309,0x69914c)
                g.sign("BUS STOP",0.463,0.075,0.046,2.493,ink)
                g.sign("Town Hall",0.394,0.061,0.046,2.392,ink)
            }
        }
        let sign=p(5.08,-0.06)
        barrier(sign,sign,0.065)
        parkMesh(sign,normalize(HallStop.u-HallStop.n*0.57),material:.metal) { f in
            f.m.offset+=streetRise(sign)
            f.rod(f.pos(0,0,-0.08),f.pos(0,0,2.56),0.046,0x93918a,10)
            f.circle(0,0.052,2.465,0.301,0xf4eee2)
            f.circle(0,0.056,2.465,0.286,0xbc272b)
            f.panel(0,0.06,0.465,2.411,2.519,0xfffaeb)
            let back=Front(f.m,sign,-f.u)
            back.circle(0,-0.049,2.465,0.302,0x797875)
            for h in [2.302,2.626] {back.box(0,0.012,0.426,0.06,h-0.026,h+0.026,0x67696b)}
        }
    }

    func paradeStop() {
        let c=Cooperative.point(8.64,2.88), u=Cooperative.u, n=Cooperative.n
        func p(_ x:Double,_ z:Double)->P {c+u*x+n*z}
        let base=survey.height(c)+streetRise(c), ink=0x29272b, trim=0x42454b
        parkMesh(c,u,material:.metal){f in
            f.m.offset=base
            for i in -2...2 {f.box(Double(i)*1.406,-0.647,0.073,0.09,-0.12,2.344,ink)}
            for s in [-1.0,1.0] {
                let x=s*2.812
                f.box(x,0.627,0.083,0.084,-0.13,2.342,ink)
                f.box(x,0,0.067,1.342,0.146,0.249,ink)
                f.box(x,0,0.067,1.342,0.978,1.039,ink)
                f.box(x,0,0.108,1.507,2.161,2.307,ink)
                barrier(p(x,-0.647),p(x,0.627),0.041)
            }
            for y in [0.151,1.003,2.132] {f.box(0,-0.647,5.675,0.081,y,y+0.091,ink)}
            f.box(0,0,5.86,1.566,2.245,2.361,ink)
            for i in -4...4 {
                let z=Double(i)*0.162
                f.box(0,z,5.814,0.163,2.353,2.458-0.18*z*z,trim)
            }
            for s in [-1.0,1.0] {f.box(0,s*0.761,5.888,0.114,2.124,2.372,ink)}
            f.box(0,0.805,1.715,0.047,2.131,2.367,trim)
            f.sign("TOWN HALL",1.358,0.124,0.832,2.249,0xe8e3d6)
            f.box(-0.67,-0.572,0.985,0.075,0.927,2.073,ink)
            f.panel(-0.67,-0.53,0.923,0.954,2.033,0xeee9dd)
            for i in 0..<18 {
                let y=1.018+Double(i)*0.054
                f.panel(-0.67,-0.524,0.788,y,y+0.018,i%6==5 ? 0x234f65:0x9b9792)
            }
            for x in [-2.008,-0.183,1.989] {f.box(x,-0.399,0.081,0.327,-0.062,0.482,ink)}
            for i in 0..<4 {f.box(0,-0.534+Double(i)*0.089,4.783,0.075,0.441,0.496,trim)}
            barrier(p(-2.812,-0.647),p(2.812,-0.647),0.04)
            barrier(p(-2.392,-0.391),p(2.392,-0.391),0.165)
        }
        shelterGlass(c,base,u,1.406,0.647,0.627,"High Street shelter")
        // The litter bin at the end of the shelter and utility cabinet in
        // front of No. 8 are distinct objects on the letting photograph.
        for (x,z,width,height) in [(12.62,3.051,0.917,1.079),(26.461,3.662,0.964,1.317)] {
            let at=Cooperative.point(x,z)
            parkMesh(at,u){f in
                f.m.offset=survey.height(at)+streetRise(at)
                let paint=x<20 ? 0x393e3d:0x3c483a
                f.box(0,0,width,0.573,-0.117,height,paint)
                f.box(0,0,width+0.069,0.621,height-0.098,height,0x303432)
                for s in [-1.0,1.0] {
                    let side=Front(f.m,at,u*s)
                    if x<20 {
                        side.panel(0,0.298,0.693,0.693,0.889,0x12161a)
                        side.panel(0,0.303,width,0.581,0.61,0xaf9757)
                        side.sign("LITTER",0.344,0.068,0.305,0.447,0xc3ac78)
                    } else {
                        for i in 0..<7 {side.panel(0,0.292,0.71,0.901+Double(i)*0.039,0.92+Double(i)*0.039,0x253325)}
                        side.box(0.367,0.303,0.027,0.04,0.464,0.596,ink)
                    }
                }
            }
            barrier(at-u*0.264,at+u*0.264,0.301)
        }
    }
    private func shelterGlass(_ c:P,_ base:Double,_ u:P,_ pitch:Double,_ back:Double,_ front:Double,_ name:String,bays:Int=4,low:Double=0.29,high:Double=2.18) {
        let n=P(-u.y,u.x)
        func p(_ x:Double,_ z:Double)->P {c+u*x+n*z}
        // Opposite faces of the same single sheet reflect different streets.
        // Add one impact surface, keeping clear glazing out of the sun map.
        func sheet(_ mid:P,_ axis:P,_ width:Double,_ count:Int) {
            for s in [-1.0,1.0] {
                let dir=axis*s, normal=P(-dir.y,dir.x)
                let batch=tile(c)
                batch.offset=base
                let face=Front(batch,mid-normal*0.174,dir)
                let probe=glazing.register(face,1.39,name)
                for i in 0..<count {
                    let x=(Double(i)-Double(count-1)/2)*width
                    glazing.pane(probe,face,x,width-0.034,low,high)
                }
                batch.offset=0
            }
            let a=mid-axis*(width*Double(count)/2), b=mid+(mid-a)
            let lo=v(a,base+low), hi=v(b,base+high)
            let one=(lo,v(b,base+low),hi,SurfaceKind.glass), two=(lo,hi,v(a,base+high),SurfaceKind.glass)
            for key in Set([PKey(floor(a/20)),PKey(floor(b/20))]) {
                parkShell[key,default:[]].append(contentsOf:[one,two])
            }
        }
        sheet(p(0,-back),u,pitch,bays)
        let half=Double(bays)*pitch/2
        for x in [-half,half] {sheet(p(x,(front-back)/2),n,front+back,1)}
    }
}

func checkHallStop() {
    let p=HallStop.point
    for i in -18...10 {
        for z in [1.48,4.02] {precondition(world.streetRise(HallStop.bay(Double(i)/2,z))==0.066)}
    }
    let d=HallStop.depth
    for x in [-HallStop.half,HallStop.half] {
        for z in [-d,d] {
            precondition(world.streetRise(p(x,z))>0.145 && !world.clear(p(x,z)))
        }
    }
    let base=world.survey.height(HallStop.centre)+world.streetRise(HallStop.centre)
    func at(_ x:Double,_ z:Double,_ y:Double)->V {v(p(x,z),y+base)}
    for x in [-1.904,-0.952,0,0.952,1.904] {
        let pane=world.contact(at(x,1,1.48),at(x,-1,1.48))!
        precondition(pane.material == .glass && distance(pane.point,at(x,d,1.48))<0.01)
        precondition(world.unobstructed(at(x,-1,1.48),at(x,0,1.48)))
    }
    for s in [-1.0,1.0] {
        let end=world.contact(at(s*1.89,0,1.48),at(s*2.7,0,1.48))
        precondition(end?.material == .glass)
    }
    let canopy=world.contact(at(0,0,4),at(0,0,1))!
    precondition(abs(canopy.point.y-base-2.52)<0.01)
    for (x,z,h) in [(-3.17,0.58,0.54),(3.49,0.178,1.49),(5.08,-0.06,2.49)] {
        precondition(!world.clear(p(x,z)))
        let hit=world.contact(at(x,z+0.82,h),at(x,z-0.65,h))
        precondition(hit?.material == .metal)
    }
    for s in [-1.0,1.0] {
        var run=Run(exploring:true)
        run.position=p(1.91,s*1.17)
        precondition(world.clear(run.position))
        run.yaw=atan2(s*HallStop.n.x,s*HallStop.n.y)
        for _ in 0..<90 {_=run.advance(Run.step,Controls(move:P(0,1)))}
        let depth=dot(run.position-HallStop.centre,HallStop.n)
        precondition(s<0 ? (0.034...0.1).contains(depth):(0.84...0.89).contains(depth))
    }
    print("Validated Town Hall shelter pavement, entry from the hall, seven panes, canopy, bin, stop flag and no-entry sign")
}

extension World {
    /// Longitudinal lettering on both stops. Local x follows the bus
    /// direction and positive z points to the driver's right.
    func busBay(_ p:(Double,Double)->P) {
        let yellow=0xdec575
        let paths:[Character:[[P]]]=[
            "B":[[P(0,0),P(0,1),P(0.78,1),P(1,0.88),P(1,0.61),P(0.8,0.5),P(0,0.5)],
                 [P(0.8,0.5),P(1,0.4),P(1,0.1),P(0.79,0),P(0,0)]],
            "U":[[P(0,1),P(0,0.12),P(0.21,0),P(0.79,0),P(1,0.12),P(1,1)]],
            "S":[[P(1,0.84),P(0.79,1),P(0.19,1),P(0,0.88),P(0,0.63),P(0.17,0.54),P(0.81,0.45),P(1,0.35),P(1,0.12),P(0.8,0),P(0.2,0),P(0,0.11)]],
            "T":[[P(0,1),P(1,1)],[P(0.5,1),P(0.5,0)]],
            "O":[[P(0.22,0),P(0,0.12),P(0,0.88),P(0.22,1),P(0.78,1),P(1,0.88),P(1,0.12),P(0.78,0),P(0.22,0)]],
            "P":[[P(0,0),P(0,1),P(0.76,1),P(1,0.89),P(1,0.62),P(0.8,0.49),P(0,0.49)]]
        ]
        for (text,along) in [("STOP",-2.23),("BUS",-0.16)] {
            for (i,ch) in text.enumerated() {
                let centre=2.74+(Double(i)-Double(text.count-1)/2)*0.49
                for path in paths[ch]! {
                    let points=path.map{p(along+$0.y*1.48,centre+($0.x-0.5)*0.309)}
                    for (a,b) in zip(points,points.dropFirst()) {
                        let d=normalize(b-a)*0.024
                        ribbon(a-d,b+d,0.079,0.078,yellow)
                    }
                }
            }
        }
        ribbon(p(-9.45,1.48),p(5.47,1.48),0.17,0.077,yellow)
        for j in 0..<15 {
            let x=Double(j)-9.45
            ribbon(p(x,4.02),p(x+0.54,4.02),0.097,0.077,yellow)
        }
        for x in [-9.45,5.47] {
            for j in 0..<3 {
                let z=Double(j)*0.91+1.7
                ribbon(p(x,z),p(x,z+0.51),0.093,0.077,yellow)
            }
        }
    }
}
