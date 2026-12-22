import Cocoa
import simd

/// No. 5 Cornmarket. Front roof profile fitted to EA surface samples.
/// Local x increases towards Pump Lane, z points towards the street.
enum Nightingale {
    static let id=950078074
    static let left=P(56.78,59.16), right=P(62.56,63.28)
    static let u=normalize(right-left), n=P(-u.y,u.x), w=distance(left,right)
    static func at(_ x:Double,_ z:Double)->P {left+x*u+z*n}
    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let p=town.buildings.first{$0.id==id}!.points
        precondition(p[2]==left && p[1]==right)
        let roof=roofs[id]!
        roofs[id]=roof.fitting(p,left,right,6.10,
            [P(0,6.25),P(3.07,8.78),P(5.25,7.37),P(6.32,0)],survey)
    }

    static func check(_ world:World) throws {
        let b=world.town.buildings.first{$0.id==id}!, model=world.roofs[id]!
        let floor=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))+world.survey.datum
        struct Profile:Encodable {let vertices:[V], faces:[Int], base:Double}
        let profile=Profile(vertices:model.vertices,faces:model.faces,base:floor+model.base)
        try JSONEncoder().encode(profile).write(to:URL(fileURLWithPath:"build/nightingale-roof.json"))
        let y=world.survey.height(at(w/2,0))
        for (x,h,z,kind) in [(1.27,1.58,0.174,SurfaceKind.glass),(3.75,1.4,0.174,.glass),
                             (5.45,1.83,0.174,.glass),(5.5,5.24,0.661,.glass),
                             (3.4,1.54,0.305,.metal),(4.36,1.6,0.0,.stone)] {
            let hit=world.contact(v(at(x,2),y+h),v(at(x,-1),y+h))!
            let depth=dot(P(hit.point.x,hit.point.z)-left,n)
            print("No. 5 contact",x,h,depth,hit.material)
            precondition(abs(depth-z)<0.012 && hit.material==kind)
        }
        let p=at(2.4,-3.07)
        let ridge=world.contact(v(p,y+12),v(p,y+5))!
        precondition(abs(ridge.point.y-y-8.78)<0.012)
        for i in 0...12 {
            let q=at(3.47,0.62+Double(i)*0.1)
            precondition(world.clear(q) && world.streetLayer(q).1 == .stone)
        }
        precondition(!world.clear(at(0.52,0.86)) && !world.clear(at(3.47,0.23)))
    }
}

extension World {
    func charityFront(_ m:Batch) {
        let ground=m.offset, w=Nightingale.w
        let f=Front(m,Nightingale.left,Nightingale.u), view=Front(m,f.point(w/2,0),f.u)
        m.offset=survey.height(view.origin)
        defer {m.offset=ground}
        let upper=residential.register(view,5.4,"street/950078074/2")
        let e=Elevation(f:f,world:self,probe:upper)
        let probe=glazing.register(view,1.65,"Florence Nightingale")
        let brick=0x9e503d, white=0xeeeae0, iron=0x28272a, rose=0x9c2456, tile=0x854d3d
        var start=m.vert.count
        func collect(_ kind:SurfaceKind) {
            for i in stride(from:start,to:m.vert.count,by:3) {
                charityShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos),kind))
            }
            start=m.vert.count
        }
        func glass(_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ z:Double) {
            let a=f.pos(x-width/2,z,low+m.offset), b=f.pos(x+width/2,z,low+m.offset)
            let c=f.pos(x+width/2,z,high+m.offset), d=f.pos(x-width/2,z,high+m.offset)
            charityShell += [(a,b,c,.glass),(a,c,d,.glass)]
        }
        f.panel(w/2,0,w,3.04,ground+6.10-m.offset,brick)
        for (l,r) in [(0.0,0.87),(4.1,4.93),(6.74,w)] {
            f.panel((l+r)/2,0,r-l,-0.36,3.08,brick)
        }
        f.box(2.42,0.046,3.57,0.105,3.26,6.24,0xdedbd4)
        f.box(6.0,0.29,1.48,0.60,4.37,5.72,0x514b44)
        m.tri(f.pos(5.26,0.59,5.72),f.pos(6.74,0.59,5.72),f.pos(6,0.59,7.015),0xdad7ca)
        for side in [-1.0,1] {
            let end=6+side*0.89
            m.quad(f.pos(6,0.78,7.065),f.pos(end,0.78,5.67),f.pos(end,-0.58,5.67),f.pos(6,-0.58,7.065),tile)
        }
        collect(.stone)
        // Boarded gable, paired bargeboards, pendant and brackets.
        for j in -8...8 {
            let dx=Double(j)*0.085
            f.box(6+dx,0.612,0.081,0.05,5.55,7.015-abs(dx)*1.75,0xdadad2)
        }
        for side in [-1.0,1] {
            let end=6+side*0.90
            for z in [0.715,0.765] {
                f.rod(f.pos(6,z,7.065),f.pos(end,z,5.62),0.065,white,8)
            }
            f.box(6+side*0.71,0.33,0.09,0.66,4.32,5.73,white)
            f.rod(f.pos(6+side*0.51,0,4.03),f.pos(6+side*0.51,0.52,4.38),0.055,0x595248)
        }
        f.box(6,0.75,0.061,0.08,6.23,7.48,white)
        f.box(6,0.39,1.57,0.76,4.29,4.41,white)
        for j in 0..<18 {
            f.box(0.12+Double(j)*0.288,0.12,0.055,0.31,6.04,6.21,white)
        }
        collect(.wood)
        for (x,z,low,high,span) in [(1.66,0.12,4.39,5.64,0.59),(3.31,0.12,4.39,5.64,0.59),(6.0,0.64,4.42,5.74,0.65)] {
            for side in [-1.0,1] {
                let cx=x+side*span/2
                e.window(cx,z,span,low,high,1,2,white,white)
                glass(cx,span,low,high,z+0.021)
            }
            f.box(x,z+0.065,2*span+0.07,0.058,(low+high)/2,(low+high)/2+0.06,white)
        }
        start=m.vert.count
        f.rod(f.pos(0,0.28,6.20),f.pos(w,0.28,6.20),0.077,iron,12)
        for x in [0.19,4.48,6.99] {
            f.rod(f.pos(x,0.09,0.02),f.pos(x,0.09,5.98),0.046,iron,12)
            f.rod(f.pos(x,0.09,5.98),f.pos(x,0.28,6.20),0.046,iron,12)
            for y in [0.61,2.4,4.09,5.71] {f.box(x,0.065,0.129,0.15,y,y+0.045,iron)}
        }
        collect(.metal)
        // Two separate fascias either side of the brick pier.
        for (x,span) in [(2.42,3.65),(5.84,2.52)] {
            f.box(x,0.124,span,0.31,3.02,3.67,white)
            f.box(x,0.16,span+0.04,0.33,3.62,3.68,0xbbb9b3)
            let centre=x==2.42 ? 1.94:x
            f.sign("Florence Nightingale",1.94,0.217,0.286,3.39,0x375261,centre,font:NSFont(name:"Georgia",size:18))
            f.sign("H O S P I C E   C H A R I T Y",1.38,0.083,0.287,3.194,0x446369,centre)
            f.box(x-span/2+0.25,0.14,0.38,0.2,3.96,4.15,0xc68a2d)
            f.sign("ALARM",0.30,0.083,0.245,4.053,iron,x-span/2+0.25)
        }
        for j in 0..<40 {
            let t=Double(j)/40
            f.panel(2.79+t*1.4,0.283,0.036,3.09,3.11+sin(t*2.35)*0.26,rose)
        }
        f.sign("www.fnhospice.org.uk",0.94,0.071,0.289,3.183,white,3.62)
        f.box(1.76,0.04,1.83,0.24,-0.3,1.04,white)
        f.box(5.835,0.02,1.81,0.08,-0.3,1.08,brick)
        for x in [1.32,2.21] {
            f.panel(x,0.17,0.78,0.46,0.93,0xbab9b1)
            f.panel(x,0.176,0.726,0.49,0.90,white)
        }
        for x in [0.88,1.77,2.66,4.09,4.94,6.73] {
            f.box(x,0.12,0.084,0.20,0.2,3.1,white)
        }
        for (x,span,y) in [(1.77,1.83,1.02),(3.375,1.42,0.32),(5.835,1.82,1.06)] {
            f.box(x,0.156,span+0.06,0.19,y-0.059,y+0.042,white)
            f.box(x,0.138,span,0.152,2.51,2.59,white)
            f.box(x,0.144,span,0.16,2.96,3.04,white)
        }
        for x in [3.02,3.73] {
            for side in [-1.0,1] {f.box(x+side*0.311,0.14,0.088,0.147,0.32,2.52,rose)}
            f.box(x,0.124,0.71,0.158,0.27,1.055,rose)
            f.box(x,0.145,0.71,0.139,2.393,2.51,rose)
            f.panel(x,0.208,0.52,0.36,0.49,0xaea9a8)
        }
        collect(.wood)
        for x in [3.4,3.27] {
            f.box(x,0.286,0.035,0.038,1.23,1.71,0xd3c6b8)
            for y in [1.25,1.66] {f.box(x,0.244,0.035,0.098,y,y+0.036,iron)}
        }
        collect(.metal)
        for (x,span,y) in [(1.325,0.89,1.05),(2.215,0.89,1.05),(3.02,0.71,1.04),(3.73,0.71,1.04),(5.835,1.79,1.09)] {
            glazing.pane(probe,f,x,span-0.068,y,3.0)
            glass(x,span,y,3.04,0.174)
        }
        f.panel(3.81,-1.53,6.32,0.18,3.24,0x332e2b)
        f.box(3.81,-0.71,6.32,1.73,2.996,3.04,0xb6aaa0)
        f.box(3.81,-0.71,6.32,1.73,0.24,0.305,0x81766b)
        for x in [0.87,4.11,4.91,6.74] {f.box(x,-0.72,0.06,1.68,0.29,3.04,0x847971)}
        for x in [1.77,3.38,5.83] {f.panel(x,-1.49,1.1,2.67,2.721,0xffebc6)}
        // A deeper second rail is visible between the door leaves.
        for (mid,z,count) in [(1.77,-0.56,5),(3.38,-1.23,4),(5.83,-0.55,5)] {
            let span=Double(count)*0.328
            f.rod(f.pos(mid-span/2,z,2.38),f.pos(mid+span/2,z,2.38),0.018,0xa39a8b)
            for s in [-1.0,1] {
                let x=mid+s*(span/2-0.032)
                f.rod(f.pos(x,z,2.38),f.pos(x,z,3.04),0.013,iron)
            }
            for j in 0..<count {
                let x=mid-span/2+0.164+Double(j)*0.328
                let style=(j+Int(mid*7))%7
                let shade=[0x336a66,0x972749,0xe3cfb4,0x293549,0x966686,0xe6ded0,0x72594d][style]
                f.coat(x,z,style,shade)
            }
        }
        // Cards sit inside the glass above the kick panels.
        for x in [2.945,3.936] {
            f.panel(x,0.144,0.206,1.17,1.52,white)
            f.panel(x,0.148,0.19,1.435,1.511,rose)
            for i in 0..<6 {
                let y=1.214+Double(i)*0.035
                f.panel(x,0.15,i%3==0 ? 0.116:0.159,y,y+0.009,0x67696b)
            }
        }
        start=m.vert.count
        // The small landing is a walkable surface. The rail bounds its pub side.
        let landing=[f.point(0.38,0),f.point(4.22,0),f.point(4.22,1.48),f.point(0.38,1.48)]
        for key in Set(landing.map{PKey(floor($0/8))}) {
            porchFloors[key,default:[]].append((landing,m.offset+0.31))
        }
        f.box(2.30,0.74,3.84,1.48,-0.29,0.31,brick)
        for i in 0..<17 {
            f.box(0.50+Double(i)*0.225,0.74,0.218,1.48,0.302,0.318,0x975a44)
        }
        collect(.stone)
        for i in 0...12 {
            let z=0.1+Double(i)*0.111
            f.box(0.46,z,0.026,0.03,0.31,1.189,white)
        }
        for y in [0.39,1.18] {f.box(0.46,0.77,0.051,1.4,y,y+0.052,white)}
        barrier(f.point(0.46,0.1),f.point(0.46,1.44),0.024)
        barrier(f.point(0.87,0.18),f.point(4.12,0.18),0.032)
        barrier(f.point(4.94,0.18),f.point(6.73,0.18),0.032)
        collect(.metal)
    }
}

private extension Front {
    func coat(_ x:Double,_ z:Double,_ style:Int,_ shade:Int) {
        rod(pos(x,z,2.38),pos(x,z,2.22),0.008,0xc4b698)
        let hem=1.16+0.082*Double(style%5)
        func ring(_ j:Int,_ y:Double,_ radius:Double)->V {
            let a=Double(j)*Double.pi/8
            let fold=1+0.065*sin(a*5+Double(style))
            return pos(x+radius*cos(a)*fold,z+0.087*sin(a)*fold,y)
        }
        let profile=[P(hem,0.17),P(1.71,0.135),P(2.10,0.155),P(2.215,0.063)]
        for (lo,hi) in zip(profile,profile.dropFirst()) {
            for j in 0..<16 {
                m.quad(ring(j,lo.x,lo.y),ring(j+1,lo.x,lo.y),
                       ring(j+1,hi.x,hi.y),ring(j,hi.x,hi.y),shade)
            }
        }
        for side in [-1.0,1] {
            rod(pos(x,z,2.23),pos(x+0.186*side,z,2.085),0.015,0xa27b51)
            rod(pos(x+0.137*side,z,2.092),pos(x+0.165*side,z+0.049,1.58),0.052,shade,9)
            rod(pos(x+0.075*side,z+0.064,2.205),pos(x,z+0.09,1.956),0.022,shade)
        }
        for i in 0...3 {circle(x,z+0.095,1.56+Double(i)*0.113,0.012,0x443938)}
        panel(x+0.06,z+0.097,0.047,1.91,1.988,0xe7dabe)
    }
}
