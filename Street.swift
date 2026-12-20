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
    func shelter() {
        let metal=0x343936
        for x in [-2.0,-1,0,1,2] {
            box(x,-0.65,0.07,0.07,0,2.38,metal)
            if abs(x)==2 {box(x,0.55,0.07,0.07,0,2.36,metal)}
        }
        for h in [0.19,1.05,2.22] {
            box(0,-0.65,4.12,0.06,h,h+0.06,metal)
            for x in [-2.0,2.0] {box(x,-0.05,0.06,1.26,h,h+0.06,metal)}
        }
        box(0,0,4.5,1.74,2.31,2.43,metal)
        box(0,0,4.26,1.5,2.43,2.52,0x505751)
        box(0,0,3.98,1.2,2.52,2.59,0x5b625b)
        box(0,0.82,1.76,0.12,2.12,2.41,metal)
        sign("TOWN HALL",1.48,0.155,0.89,2.26,0xfff8df)
        box(-1.5,-0.61,0.82,0.08,0.82,2.12,0xebe8dc)
        for i in 0..<12 {panel(-1.5,-0.55,0.7,1+Double(i)*0.08,1.018+Double(i)*0.08,0x696d66)}
        bench(0.35,-0.33)
        box(2.23,0.5,0.07,0.07,0,3.2,metal)
        box(2.23,0.5,0.49,0.08,2.68,3.19,0xf8cf4b)
        sign("BUS",0.37,0.16,0.55,2.95,metal,2.23)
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
        for (p,d) in [(P(-5.15,7.75),axis),(P(-34.34,-6.79),-axis)] {
            place(p,d,0.0){f in
                f.shelter()
                for x in [-2.0,-1,0,1,2] {obstacles.append((f.point(x,-0.65),0.23))}
                for x in [-2.0,2.0] {obstacles.append((f.point(x,0.55),0.08))}
            }
        }
        addCover(P(-8.76,-13.57),0.50,2.44+streetRise(P(-8.76,-13.57)))
        place(P(-8.76,-13.57),P(-0.7,0.71),0.61){$0.telephone()}
        for p in [P(-14.29,-16.38),P(19.56,-1.07)] {
            place(p,P(-0.7,0.71),0.45){$0.bench(0,0)}
        }
        for p in [P(-3.78,6.63),P(-12.63,-17.63),P(20.32,-2.95)] {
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
