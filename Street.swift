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
    func sign(_ value:String,_ width:Double,_ height:Double,_ z:Double,_ y:Double,_ tint:Int,_ x:Double=0) {
        let text=SCNText(string:value,extrusionDepth:0.02)
        text.font=NSFont.systemFont(ofSize:16,weight:.semibold)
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
    func telephone(){
        let red=0xb22021
        box(0,0,0.92,0.92,0,2.38,red)
        box(0,0,1.0,1.0,2.36,2.45,0x941b21)
        box(0,0,0.87,0.87,2.45,2.53,red)
        for dir in [u,n,-u,-n] {
            let f=Front(m,origin,dir)
            f.panel(0,0.467,0.77,2.04,2.28,0xefe8d6)
            f.sign("TELEPHONE",0.72,0.13,0.48,2.16,0x291e1a)
            for j in 0..<8 {
                let h=0.21+Double(j)*0.22
                for x in [-0.27,0.0,0.27] {f.panel(x,0.47,0.234,h,h+0.183,0x384653)}
            }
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
        townHallStop()
        busBay(HallStop.bay)
        busBay(Cooperative.bay)
        paradeStop()
        let sign=HallStop.point(4.46,-0.41)
        place(sign,Hall.across,0.064) { f in
            f.box(0,0,0.074,0.075,-0.05,2.88,0x93918a)
            f.circle(0,0.048,2.56,0.362,0xf4eee2)
            f.circle(0,0.054,2.56,0.338,0xbc272b)
            f.panel(0,0.064,0.51,2.497,2.623,0xfffaeb)
            let back=Front(f.m,sign,-Hall.across)
            back.circle(0,0.047,2.56,0.362,0x797875)
        }
        addCover(P(-8.76,-13.57),0.50,2.44+streetRise(P(-8.76,-13.57)),material:.metal)
        place(P(-8.76,-13.57),P(-0.7,0.71),0.61){$0.telephone()}
        place(P(-14.29,-16.38),P(-0.7,0.71),0.45){$0.bench(0,0)}
        marketSeats()
        for p in [P(-3.78,6.63),P(-12.63,-17.63)] {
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
    func opening(_ low:Double,_ top:Double,_ door:Bool,_ seed:Int,_ retail:Bool)->Double {
        let w=door ? 1.06:(retail ? 1.15:1.04+Double(seed%3)*0.11)
        let frame=[0xefe9dc,0xdedacc,0xe9dfca,0xd4cab2][seed%4]
        let surround=retail ? 0xcbbca3:0x9a705b
        let paint=[0x263e39,0x293342,0x5e3533,0x343335,0x435652][seed%5]
        panel(0,0.024,w+0.22,low-0.072,top+0.12,0x584943)
        box(0,0.079,w+0.33,0.18,top+0.035,top+0.175,surround)
        box(0,0.087,w+0.21,0.18,low-0.091,low+0.019,door ? 0x8e8070:frame)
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
    static let centre=kerb+u*4.33-n*2.05
    static func bay(_ x:Double,_ z:Double)->P {kerb+u*(x+3.06)+n*(z-1.14)}
    static func point(_ x:Double,_ z:Double)->P {centre+u*x+n*z}
}

extension World {
    func townHallStop() {
        let c=HallStop.centre, p=HallStop.point
        let base=survey.height(c)+streetRise(c)
        let ink=0x202734, trim=0x424a53
        parkMesh(c,HallStop.u,material:.metal) { f in
            let m=f.m
            m.offset=base
            for i in -2...2 {
                f.box(Double(i)*1.12,-0.68,0.072,0.076,-0.09,2.29,ink)
            }
            for s in [-1.0,1.0] {
                f.box(s*2.24,0.62,0.071,0.074,-0.09,2.29,ink)
                f.box(s*2.24,-0.03,0.07,1.38,2.17,2.27,ink)
                barrier(p(s*2.24,-0.68),p(s*2.24,0.62),0.039)
            }
            barrier(p(-2.24,-0.68),p(2.24,-0.68),0.04)
            for y in [0.26,1.02,2.16] {
                f.box(0,-0.68,4.52,0.072,y,y+0.061,ink)
                for s in [-1.0,1.0] {f.box(s*2.24,-0.03,0.064,1.33,y,y+0.061,ink)}
            }
            // Shallow barrel canopy with projecting dark fascias.
            func roof(_ x:Double,_ i:Int,_ dy:Double)->V {
                let t=Double(i)/8-1
                return v(p(x,t*0.887),2.52-0.218*t*t+dy)
            }
            for i in 0..<16 {
                for h in [-0.06,0.0] {
                    m.quad(roof(-2.38,i,h),roof(2.38,i,h),roof(2.38,i+1,h),roof(-2.38,i+1,h),h<0 ? 0x666967:trim)
                }
                for x in [-2.38,2.38] {
                    m.quad(roof(x,i,0),roof(x,i+1,0),roof(x,i+1,-0.111),roof(x,i,-0.111),ink)
                }
            }
            for z in [-0.86,0.86] {f.box(0,z,4.8,0.12,2.172,2.315,ink)}
            f.box(0,0.923,1.56,0.03,2.167,2.323,0x354150)
            f.sign("TOWN HALL",1.25,0.114,0.944,2.244,0xf5ebd7)
            f.box(-0.56,-0.602,0.83,0.086,1.01,2.136,ink)
            f.panel(-0.56,-0.552,0.725,1.075,2.074,0xd4d8ca)
            for i in 0..<14 {
                let h=1.13+0.065*Double(i)
                f.panel(-0.56,-0.549,0.627,h,h+0.021,i%4==0 ? 0x385155:0x848582)
            }
            for x in [-1.62,0.64] {f.box(x,-0.423,0.063,0.42,0.05,0.48,ink)}
            f.box(-0.49,-0.39,2.54,0.35,0.45,0.51,trim)
            barrier(p(-1.76,-0.39),p(0.78,-0.39),0.17)
            f.box(3.24,0.46,0.086,0.086,-0.14,3.04,ink)
            f.box(3.24,0.46,0.61,0.1,2.49,3.055,ink)
            f.panel(3.24,0.517,0.555,2.55,3.01,0xf0f0dd)
            f.panel(3.24,0.521,0.555,2.558,2.631,0x69914c)
            f.sign("BUS STOP",0.482,0.106,0.53,2.864,ink,3.24)
            f.sign("Town Hall",0.381,0.085,0.53,2.72,ink,3.24)
            barrier(p(3.24,0.46),p(3.24,0.46),0.045)
        }
        shelterGlass(c,base,HallStop.u,1.12,0.68,0.62,"Town Hall shelter")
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
    private func shelterGlass(_ c:P,_ base:Double,_ u:P,_ pitch:Double,_ back:Double,_ front:Double,_ name:String) {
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
                    glazing.pane(probe,face,x,width-0.034,0.29,2.18)
                }
                batch.offset=0
            }
            let a=mid-axis*(width*Double(count)/2), b=mid+(mid-a)
            let lo=v(a,base+0.29), hi=v(b,base+2.18)
            let one=(lo,v(b,base+0.29),hi,SurfaceKind.glass), two=(lo,hi,v(a,base+2.18),SurfaceKind.glass)
            for key in Set([PKey(floor(a/20)),PKey(floor(b/20))]) {
                parkShell[key,default:[]].append(contentsOf:[one,two])
            }
        }
        sheet(p(0,-back),u,pitch,4)
        for x in [-2*pitch,2*pitch] {sheet(p(x,(front-back)/2),n,front+back,1)}
    }
}

func checkHallStop() {
    let p=HallStop.point
    for i in -18...10 {
        for z in [1.48,4.02] {precondition(world.streetRise(HallStop.bay(Double(i)/2,z))==0.066)}
    }
    for x in [-2.24,2.24] {
        for z in [-0.68,0.62] {
            precondition(world.streetRise(p(x,z))>0.145 && !world.clear(p(x,z)))
        }
    }
    let base=world.survey.height(HallStop.centre)+world.streetRise(HallStop.centre)
    func at(_ x:Double,_ z:Double,_ y:Double)->V {v(p(x,z),y+base)}
    let pane=world.contact(at(1.6,1,1.48),at(1.6,-1,1.48))!
    precondition(pane.material == .glass && distance(pane.point,at(1.6,-0.68,1.48))<0.01)
    precondition(world.unobstructed(at(1.6,1,1.48),at(1.6,-0.35,1.48)))
    precondition(!world.unobstructed(at(1.6,0,1.48),at(2.6,0,1.48)))
    let canopy=world.contact(at(0,0,4),at(0,0,1))!
    precondition(abs(canopy.point.y-base-2.52)<0.01)
    var run=Run(exploring:true)
    run.position=p(1.6,1.94)
    run.yaw=atan2(HallStop.n.x,HallStop.n.y)
    for _ in 0..<90 {_=run.advance(Run.step,Controls(move:P(0,1)))}
    let depth=dot(run.position-HallStop.centre,HallStop.n)
    precondition(depth < -0.21 && depth > -0.36)
    print("Validated Town Hall shelter pavement, boarding, rear and side panes and curved canopy")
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
