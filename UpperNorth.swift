import Foundation
import simd

/// The northeast side of Upper High Street, from the cream house beside the
/// Swan row to the brick block at the bend. Front lines and roof heights are
/// measured. Openings, colours and trim are estimated from street views.
struct UpperNorth {
    enum Style:String {case cream, long, doors, tall, cafe, flintLeft, flintRight, white, tan, pilasters, tower, gabled, bakery, arches, dormers, turn}
    struct Segment {let style:Style, a,b:P}
    /// Each stretch of front from left to right, as seen from the street.
    let front:[Segment]
    let paint,tile:Int
    /// Depth behind the front and height above the pavement.
    let profile:[P]
    /// A place along the front with no dormer, gable or chimney above it.
    let sample:Double
    /// The last stretch turns the corner, so the roof follows the first.
    var turns=false
    var a:P {front.first!.a}
    var b:P {turns ? front[0].b:front.last!.b}
    /// Roof height behind the last stretch of front, at the main pitch.
    func hip(_ p:P)->Double {
        let s=front.last!, u=normalize(s.b-s.a)
        return profile[0].y+max(0,dot(s.a-p,P(-u.y,u.x)))*(profile[1].y-profile[0].y)/profile[1].x
    }
    static let flint=0x8b8579, brick=0x964f3a
    static let rows:[Int:UpperNorth]=[
        1035876466:UpperNorth(front:[Segment(style:.cream,a:P(196.02,143.21),b:P(203.4,149.73))],paint:0xe6dcc6,tile:0x7d4a3a,
            profile:[P(0,7.1),P(2.9,9.35),P(5.6,7.3),P(7,0)],sample:-3.6),
        1035876502:UpperNorth(front:[Segment(style:.long,a:P(203.4,149.73),b:P(211.06,156.49)),Segment(style:.doors,a:P(211.06,156.49),b:P(217.58,163.66))],
            paint:0x9b5137,tile:0x7d4a3a,profile:[P(0,7.05),P(2.9,9.25),P(5.4,7.4),P(7,0)],sample:3.2),
        1035876500:UpperNorth(front:[Segment(style:.tall,a:P(219.18,165.52),b:P(223.35,170.34))],paint:0xa56145,tile:0x74493d,
            profile:[P(0,6),P(4.4,8.8),P(7.2,7),P(8.5,0)],sample:2),
        1035876475:UpperNorth(front:[Segment(style:.cafe,a:P(223.35,170.34),b:P(234.16,182.88))],paint:0xa05d40,tile:0x9a553d,
            profile:[P(0,4.35),P(4.6,6.25),P(7.2,5.5),P(9,0)],sample:1.6),
        1035876504:UpperNorth(front:[Segment(style:.flintLeft,a:P(234.16,182.88),b:P(236.66,185.68))],paint:flint,tile:0x6b6c6a,
            profile:[P(0,6.9),P(4.5,9.75),P(7.2,7),P(9,0)],sample:-1.2),
        1035876495:UpperNorth(front:[Segment(style:.flintRight,a:P(236.66,185.68),b:P(239.8,189.19))],paint:flint,tile:0x6b6c6a,
            profile:[P(0,6.9),P(4.5,9.75),P(7.2,7),P(9,0)],sample:-1.2),
        1035876439:UpperNorth(front:[Segment(style:.white,a:P(239.8,189.19),b:P(245.57,195.65))],paint:0xe9e5d9,tile:0x5d6670,
            profile:[P(0,5.9),P(4.5,7.5),P(7.8,5.6),P(9.2,2.95),P(14,2.9)],sample:-1),
        1035876469:UpperNorth(front:[Segment(style:.tan,a:P(245.57,195.65),b:P(252.01,202.85))],paint:0xa16a4d,tile:0x5d6670,
            profile:[P(0,5.5),P(5.2,7.8),P(8.6,5.9),P(10,0)],sample:-1),
        1035876507:UpperNorth(front:[Segment(style:.pilasters,a:P(252.01,202.85),b:P(257.49,209.84))],paint:flint,tile:0x66605a,
            profile:[P(0,7),P(4,8.75),P(7.4,7.4),P(9,0)],sample:0.4),
        9630012075:UpperNorth(front:[Segment(style:.tower,a:P(260.39,215.23),b:P(264.91,219.7)),Segment(style:.gabled,a:P(264.91,219.7),b:P(274.8,230.77))],
            paint:flint,tile:0x66605a,profile:[P(0,6.6),P(3.7,9.15),P(6.6,7.4),P(7.4,0)],sample:-1.6),
        9630042043:UpperNorth(front:[Segment(style:.bakery,a:P(278.77,235.37),b:P(289.51,246.64))],paint:0xa56145,tile:0x66605a,
            profile:[P(0,5.5),P(3.1,6.4),P(6,5.6),P(9,0)],sample:0),
        9630048043:UpperNorth(front:[Segment(style:.arches,a:P(289.55,246.69),b:P(302.04,259.8))],paint:0x964f3a,tile:0x5d6670,
            profile:[P(0,6.9),P(3.7,8.45),P(6.5,7.3),P(9,0)],sample:-3.5),
        9630018044:UpperNorth(front:[Segment(style:.dormers,a:P(305.72,263.2),b:P(314.17,271.86)),Segment(style:.turn,a:P(318.44,272.47),b:P(321.5,272.9))],
            paint:0xa65440,tile:0x7d4a3a,profile:[P(0,6.25),P(4.4,9),P(7,7.2),P(9,0)],sample:-4.9,turns:true)
    ]
    /// Metres along the street, and from the road centre towards this side.
    static func at(_ p:P)->P {
        let origin=P(89,105.06), u=normalize(P(234.15,178.48))
        return origin+u*p.x+P(u.y,-u.x)*p.y
    }
    /// Pavement between the mapped footway and the fronts: near and far edges.
    static let paving:[[(P,P)]]=[
        [(P(108.2,30.65),P(108.2,34.5)),(P(118.1,29.25),P(118.1,33.8)),(P(128.3,27.85),P(128.3,33.1)),(P(136.4,26.75),P(137.8,31.3))],
        [(P(139.9,26.3),P(140.2,30.8)),(P(146.4,25.25),P(146.4,29.5)),(P(157.4,23.55),P(157.4,27.2)),(P(162.6,21.6),P(162.6,26.1)),
         (P(165,19.7),P(166.3,25.4)),(P(169.5,21.85),P(170.9,24.5)),(P(179.4,20.05),P(179.4,22.9)),(P(188.9,18.3),P(188.9,21)),(P(193.2,17.55),P(197.5,18.8))],
        [(P(193.2,17.55),P(193.3,17.6)),(P(194.8,16.2),P(197.5,18.8))],
        [(P(194.8,10.85),P(194.8,16.2)),(P(197.5,10.9),P(197.5,18.8)),(P(203.1,10.95),P(203.1,16.3)),(P(209.4,10.6),P(209.4,15.5)),(P(224.1,9.25),P(224.1,12.75)),(P(229.9,8.7),P(229.9,11.4)),
         (P(240,7.8),P(240,9.85)),(P(245.4,7.25),P(245.4,8.95)),(P(256,6.3),P(256,7.25)),(P(263.2,5.65),P(263.2,6.12)),(P(268.2,5.2),P(268.2,5.6)),(P(272,4.8),P(272,5.05))],
        [(P(280.35,4.3),P(281.2,10.75)),(P(284,5.85),P(281.25,10.75))],
        [(P(280.3,4.25),P(280.35,4.35)),(P(284,4.5),P(284,5.9)),(P(286.7,4.65),P(286.7,7.5)),(P(289.6,4.85),P(288.1,12.95)),
         (P(292.5,6.45),P(290.5,13.25)),(P(296.7,13.3),P(295.7,13.85))]
    ]
    static func segment(_ id:Int,_ a:P,_ c:P)->Segment? {
        rows[id]?.front.first{($0.a==a && $0.b==c) || ($0.a==c && $0.b==a)}
    }
    static func fit(_ mapped:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        for (id,row) in rows {
            let plan=(mapped.buildings+survey.buildings).first{$0.id==id}!.points
            for s in row.front {precondition(edges(plan).contains{($0==s.a && $1==s.b) || ($1==s.a && $0==s.b)},"Upper High Street outline \(id) \(s)")}
            let old=roofs[id]!, ground=survey.height(plan.reduce(P.zero,+)/Double(plan.count))
            let low=row.profile.dropLast().map(\.y).min()!+survey.height((row.a+row.b)/2)-ground
            var roof=old.fitting(plan,row.a,row.b,min(old.base,low-0.01),row.profile,survey)
            if row.turns {
                // Hip the end, so that the eaves run level around the corner.
                let offset=survey.height((row.a+row.b)/2)-ground-roof.base
                func over(_ p:V)->Double {p.z-row.hip(P(p.x,p.y))-offset}
                let mesh=roof.sectioned([0],axis:over)
                roof=Roof(kind:roof.kind,base:roof.base,vertices:mesh.vertices.map{V($0.x,$0.y,max(0,$0.z-max(0,over($0))))},faces:mesh.faces,edges:mesh.edges)
            }
            roofs[id]=roof
        }
    }
    static func check(_ world:World) {
        for (id,row) in rows {
            let mid=(row.a+row.b)/2, u=normalize(row.b-row.a), n=P(-u.y,u.x), base=world.survey.height(mid)
            for station in row.profile.dropLast() where station.x>0.5 && station.x<5.5 {
                let p=mid+u*row.sample-n*station.x
                let h=world.contact(v(p,base+15),v(p,base+3))!.point.y-base
                precondition(abs(h-station.y)<0.06,"Roof at \(station) got \(h) for \(id)")
            }
            for s in row.front {
                for i in 1...5 {
                    let p=s.a+(s.b-s.a)*Double(i)/6+P(-normalize(s.b-s.a).y,normalize(s.b-s.a).x)*(row.turns ? 1.15:1.75)
                    let rise=world.streetRise(p)
                    precondition(world.clear(p),"\(s.style) pavement at \(p)")
                    precondition(rise>0.13 && rise<0.15 && world.footing(p) != .grass,"\(s.style) paving at \(p): \(rise)")
                }
            }
        }
        print("Checked \(rows.count) buildings on the northeast side of Upper High Street")
    }
}

extension World {
    func upperNorthPaving() {
        for strip in UpperNorth.paving {
            for (l,r) in zip(strip,strip.dropFirst()) {
                let q=[l.0,r.0,r.1,l.1].map(UpperNorth.at)
                stoneApron(q[0],q[1],q[2],q[3],0x86817a)
            }
        }
        // Kerb along the service lane, which has no mapped footway here.
        let line=[P(162.6,21.6),P(165,19.7),P(169.5,21.85),P(179.4,20.05),P(188.9,18.3),P(193.2,17.55),P(194.8,16.2)].map(UpperNorth.at)
        for (a,b) in zip(line,line.dropFirst()) {
            parkMesh((a+b)/2,b-a) {f in
                f.m.offset=0
                let l=distance(a,b)/2, y=survey.height(a), z=survey.height(b)
                let p=[f.point(-l,-0.06),f.point(l,-0.06),f.point(l,0.06),f.point(-l,0.06)]
                let top=[v(p[0],y+0.139),v(p[1],z+0.139),v(p[2],z+0.139),v(p[3],y+0.139)], drop=V(0,0.2,0)
                for (i,j) in [(0,1),(1,2),(2,3),(3,0)] {
                    f.m.quad(top[i]-drop,top[j]-drop,top[j],top[i],0x978e81);f.m.quad(top[j]-drop,top[i]-drop,top[i],top[j],0x978e81)
                }
                f.m.quad(top[0],top[1],top[2],top[3],0x978e81);f.m.quad(top[3],top[2],top[1],top[0],0x978e81)
            }
        }
    }
    func upperNorthFront(_ row:UpperNorth,_ s:UpperNorth.Segment,_ m:Batch,_ ground:Double) {
        let mid=(s.a+s.b)/2, f=Front(m,mid,s.b-s.a), w=distance(s.a,s.b)
        m.offset=survey.height(mid)
        let white=0xe9e6dc, ink=0x26262a, stone=0xcabd9f, brick=UpperNorth.brick
        let e=Elevation(f:f,world:self,probe:residential.register(f,s.style == .cafe ? 2.2:4.4,"upper-north/\(s.style.rawValue)"))
        let eave=row.profile[0].y, slope=(row.profile[1].y-eave)/row.profile[1].x
        func both(_ a:V,_ b:V,_ c:V,_ d:V,_ tint:Int) {m.quad(a,b,c,d,tint);m.quad(d,c,b,a,tint)}
        func gable(_ x:Double,_ half:Double,_ face:Double,_ low:Double,_ peak:Double,_ wall:Int,_ back:Double,_ verge:Int=0xe9e6dc) {
            m.tri(f.pos(x-half,face,low),f.pos(x+half,face,low),f.pos(x,face,peak),wall)
            let out=half+0.09, front=face+0.12, pitch=(peak-low)/half, foot=low-0.09*pitch, drop=V(0,0.13,0)
            for k in [-1.0,1.0] {
                let l=f.pos(x+k*out,front,foot+0.05), t=f.pos(x,front,peak+0.05), end=f.pos(x,-back,peak+0.05), rear=f.pos(x+k*out,min(0,face),foot+0.05)
                both(l,t,end,rear,row.tile);both(l-drop,t-drop,t,l,verge)
            }
        }
        /// A small window in the roof, set back from the eaves.
        func dormer(_ x:Double,_ width:Double,_ back:Double,_ height:Double,_ cheek:Int,_ bars:Int=0xe9e6dc) {
            let low=eave+slope*back, depth=height/slope
            f.box(x,-back-depth/2,width,depth,low-0.25,low+height,cheek)
            gable(x,width/2,-back,low+height,low+height+width*0.42,cheek,back+(height+width*0.42)/slope,ink)
            e.window(x,-back+0.02,width-0.3,low+0.12,low+height-0.06,2,2,bars,bars)
        }
        func sash(_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ head:Int?=nil,_ cols:Int=2,_ rows:Int=2) {
            if let head {
                f.panel(x,0.018,width+0.5,low-0.1,high+0.27,head)
            }
            e.window(x,0.035,width,low,high,cols,rows,white,white)
        }
        /// A door under a round brick or stone arch.
        func archDoor(_ x:Double,_ width:Double,_ top:Double,_ tint:Int,_ surround:Int) {
            f.panel(x,0.02,width+0.5,-0.2,top,surround)
            for i in 0..<12 {
                func p(_ j:Int,_ r:Double,_ z:Double)->V {let k=Double(j)*Double.pi/12;return f.pos(x+r*cos(k),z,top+r*sin(k))}
                m.tri(f.pos(x,0.02,top),p(i,width/2+0.25,0.02),p(i+1,width/2+0.25,0.02),surround)
                m.tri(f.pos(x,0.034,top),p(i,width/2,0.034),p(i+1,width/2,0.034),0x3a4247)
            }
            e.door(x,0.035,width-0.1,top-0.05,tint)
        }
        /// Brick corners and bands over a flint wall.
        func dressings(_ left:Double,_ right:Double,_ top:Double,_ bands:[Double],_ ends:(Bool,Bool)) {
            f.panel((left+right)/2,0.01,right-left,-0.3,top,UpperNorth.flint)
            if ends.0 {f.panel(left+0.17,0.014,0.34,-0.3,top,brick)}
            if ends.1 {f.panel(right-0.17,0.014,0.34,-0.3,top,brick)}
            for y in bands {f.panel((left+right)/2,0.014,right-left,y,y+0.3,brick)}
        }
        func gutter(_ tint:Int) {f.box(0,0.09,w,0.18,eave-0.2,eave-0.05,tint)}
        switch s.style {
        case .bakery:
            // Red shopfront and garage door, then a browner shop on the right.
            let left = -w/2, red=0x8c2430, cream=0xe6dfc4
            f.box(left+11.75,0.02,7.6,0.04,-0.3,eave,0x93553e)
            gutter(ink)
            f.box(left+2.6,0.06,5.0,0.12,-0.25,2.6,cream)
            f.box(left+2.6,0.14,5.1,0.28,2.6,3.3,red)
            for x in [0.25,4.95] {f.box(left+x,0.09,0.34,0.18,-0.2,2.6,red)}
            e.window(left+1.5,0.13,1.95,0.75,2.45,2,1,cream,cream,display:.restaurant)
            e.door(left+3.1,0.13,0.9,2.3,red)
            e.window(left+4.15,0.13,0.95,0.75,2.45,1,1,cream,cream,display:.restaurant)
            f.box(left+6.5,0.05,2.65,0.1,2.45,2.95,cream)
            f.box(left+6.5,0.03,2.45,0.06,0,2.45,red)
            for i in 1...7 {f.box(left+6.5,0.065,2.4,0.02,Double(i)*0.3,Double(i)*0.3+0.02,0x6f1b25)}
            e.window(left+2.6,0.035,2.4,3.85,5.05,4,1,white,white)
            e.window(left+5.9,0.035,1.1,3.85,5.05,2,1,white,white)
            f.box(left+9.8,0.08,3.4,0.14,-0.25,2.45,white)
            f.box(left+9.8,0.14,3.5,0.24,2.45,3.05,white)
            e.window(left+9.1,0.16,1.7,0.7,2.3,1,1,white,white,display:.reception)
            e.door(left+10.75,0.16,0.9,2.2,white)
            e.window(left+13.75,0.055,1.9,0.7,2.35,4,2,white,white)
            for x in [9.4,11.65,14.1] {e.window(left+x,0.055,0.95,3.85,5.05,2,2,white,white)}
            e.chimney(w/2-0.5,-3.1,5.9,8.2,3)
        case .arches:
            // White lintels and fanlights. The right-hand part has its own gable.
            func tall(_ x:Double,_ low:Double,_ high:Double) {
                f.box(x,0.03,1.4,0.06,high,high+0.3,white)
                f.box(x,0.05,1.35,0.12,low-0.14,low,white)
                e.window(x,0.035,1.1,low,high,3,4,white,white)
            }
            func fanDoor(_ x:Double) {
                f.panel(x,0.02,1.3,-0.1,2.3,white)
                for i in 0..<12 {
                    func p(_ j:Int,_ r:Double,_ z:Double)->V {let k=Double(j)*Double.pi/12;return f.pos(x+r*cos(k),z,2.3+r*sin(k))}
                    m.tri(f.pos(x,0.02,2.3),p(i,0.65,0.02),p(i+1,0.65,0.02),white)
                    m.tri(f.pos(x,0.03,2.36),p(i,0.44,0.03),p(i+1,0.44,0.03),0x343c42)
                }
                for k in [0.6,1.57,2.54] {
                    f.rod(f.pos(x,0.04,2.36),f.pos(x+0.44*cos(k),0.04,2.36+0.44*sin(k)),0.018,white)
                }
                e.door(x,0.035,0.95,2.2,white)
            }
            f.box(-3,0.14,12.1,0.28,eave-0.14,eave,white)
            for x in [-6.3,0.1] {tall(x,0.85,2.75);tall(x,4.15,6.05)}
            tall(-2.95,4.15,6.05);fanDoor(-2.95)
            f.rod(f.pos(3.06,0.09,-0.1),f.pos(3.06,0.09,eave),0.05,ink)
            gable(6.05,2.98,0.05,eave,8.45,0x964f3a,3.7)
            fanDoor(4.4);tall(7.5,0.85,2.75);tall(7.5,4.15,6.05)
            e.chimney(-w/2+0.4,-3.7,8,10.2,3);e.chimney(2.4,-3.7,8,9.6,2)
        case .dormers:
            gutter(ink)
            f.box(0,0.012,w,0.024,3.2,3.36,0x8a4335)
            for x in [-4.85,-2.35,0,2.2,4.5] {
                f.panel(x,0.018,1.15,5.3,5.52,0x9a4a38)
                e.window(x,0.035,0.9,3.9,5.3,2,2,white,white)
            }
            for x in [-4.85,2.2,4.5] {
                f.panel(x,0.018,1.15,2.35,2.57,0x9a4a38)
                e.window(x,0.035,0.95,0.9,2.35,2,2,white,white)
            }
            for x in [-2.35,0] {
                f.box(x,0.06,1.4,0.12,-0.1,2.65,white)
                f.box(x,0.12,1.55,0.24,2.65,2.82,white)
                e.door(x,0.13,0.92,2.1,ink)
                e.window(x,0.135,0.9,2.2,2.5,2,1,white,white)
            }
            // Lead roof lights with flat tops.
            for x in [-3.6,-0.1,3.3] {
                let back=0.75, low=eave+slope*back, high=low+1.15
                f.box(x,-back-0.95,1.5,1.9,low-0.3,high,0x8b9095)
                f.box(x,-back-0.9,1.66,2.1,high,high+0.08,0x73787d)
                e.window(x,-back+0.02,1.2,low+0.1,high-0.1,3,1,white,white)
            }
            e.chimney(-w/2+0.4,-4.4,8.6,10.2,2)
            // The upper floor carries on over a gated passage at the corner.
            let c=s.b, d=P(318.44,272.47), notch=P(319.18,266.96), bridge=Front(m,(c+d)/2,d-c), span=distance(c,d)/2
            func rise(_ p:P)->Double {let k=dot(mid-p,f.n);return min(row.hip(p),k<4.4 ? eave+slope*max(0,k):9-(k-4.4)*1.8/2.6)}
            func at(_ x:Double,_ z:Double,_ y:Double)->V {bridge.pos(x,z,y)}
            let l=rise(c), r=rise(d), under=2.85
            both(at(-span,0,under),at(span,0,under),at(span,0,r),at(-span,0,l),row.paint)
            both(at(-span,0,under),at(span,0,under),at(span,-0.7,under),at(-span,-0.7,under),0xd8d4c8)
            both(at(-span,-0.7,under),at(span,-0.7,under),at(span,-0.7,r),at(-span,-0.7,l),row.paint)
            // Follow the ridge and hip of the fitted roof on either side.
            let lip=0.14, count=24
            func cover(_ i:Int,_ j:Int)->V {
                let p=c+(d-c)*(Double(i)/Double(count))+(notch-c)*(Double(j)/Double(count))
                return v(p,rise(p)+0.03)
            }
            for i in 0..<count {for j in 0..<(count-i) {
                let t=[cover(i,j),cover(i+1,j),cover(i,j+1)]
                m.tri(t[0],t[1],t[2],row.tile);m.tri(t[2],t[1],t[0],row.tile)
                if i+j<count-1 {
                    let q=cover(i+1,j+1)
                    m.tri(t[1],q,t[2],row.tile);m.tri(t[2],q,t[1],row.tile)
                }
            }}
            bridge.box(0,lip/2,span*2,lip,eave-0.2,eave-0.05,ink)
            bridge.box(0,0.02,span*2,0.05,under-0.05,under+0.14,ink)
            for k in [-1.0,1.0] {
                bridge.box(k*(span-0.08),-0.3,0.16,0.5,-0.2,under,row.paint)
                for i in 0...7 {bridge.rod(at(k*(0.06+Double(i)*(span-0.3)/7),-0.4,0.06),at(k*(0.06+Double(i)*(span-0.3)/7),-0.4,2.2),0.018,ink)}
                for y in [0.12,1.2,2.15] {bridge.box(k*(span/2-0.05),-0.4,span-0.2,0.05,y,y+0.06,ink)}
            }
            barrier(bridge.point(-span,-0.4),bridge.point(span,-0.4),0.12)
        case .turn:
            gutter(ink)
            f.box(0,0.012,w,0.024,3.2,3.36,0x8a4335)
            for (low,high) in [(0.9,2.35),(3.9,5.3)] {
                f.panel(0.1,0.018,1.15,high,high+0.22,0x9a4a38)
                e.window(0.1,0.035,0.95,low,high,2,2,white,white)
            }
        case .cream:
            gutter(white)
            f.box(0,0.03,w,0.06,-0.3,0.45,0x9d9684)
            // Shallow oriel at the left, sashes beside it.
            f.box(-3.1,0.22,2.7,0.44,4.05,6.3,white)
            e.window(-3.1,0.45,2.35,4.5,5.95,4,2,white,white)
            for x in [0.35,3.3] {sash(x,1,4.4,6,nil,2,4)}
            for x in [-3.1,3.3] {sash(x,1.3,0.95,2.7,nil,3,4)}
            e.door(0.35,0.05,0.95,2.35,0x2f3a34)
            for k in [-1.0,1.0] {f.box(0.35+k*0.72,0.1,0.18,0.2,-0.1,2.7,white)}
            f.box(0.35,0.2,1.85,0.4,2.7,2.95,white)
            dormer(2.6,1.1,0.8,0.95,white)
        case .long:
            gutter(white)
            for x in [-3.75,-1.35,1.15,3.7] {sash(x,1.05,4.25,5.85,0xa45b41,2,4)}
            for x in [-3.75,-1.35,3.7] {sash(x,1.05,0.95,2.6,0xa45b41,2,4)}
            f.box(1.15,0.06,1.75,0.12,-0.1,2.75,0xcdb884)
            e.door(1.15,0.13,0.98,2.3,0x86a3b0)
            f.box(1.15,0.2,2,0.4,2.75,2.95,0xcdb884)
            for x in [-1.75,2.55] {dormer(x,1.05,0.8,0.9,white)}
            e.chimney(-1.9,-2.9,8.8,10.4,4)
        case .doors:
            gutter(ink)
            for x in [-2.75,-0.25,3.45] {sash(x,1.05,4.15,5.5,0xa45b41,3,4)}
            for x in [-3.0,-0.5] {sash(x,1.15,0.75,2.95,0xa45b41,2,4)}
            f.box(3.1,0.05,3.05,0.1,-0.15,3.05,0x7f9fbe)
            for x in [2.4,3.8] {
                f.panel(x,0.105,1.3,0.05,2.8,0x90aecb)
                for y in [0.3,1.55] {f.panel(x,0.11,0.95,y,y+1,0x7f9fbe)}
            }
            f.panel(3.1,0.112,0.03,0.05,2.8,0x4d6377)
            e.chimney(-4.3,-2.9,8.8,10.3,4);e.chimney(4.25,-2.9,8.8,10.5,4)
        case .tall:
            gutter(white)
            for y in [2.95,3.3] {f.box(0,0.02,w,0.05,y,y+0.09,stone)}
            for x in [-1.05,1.75] {sash(x,1.05,3.85,5.3,stone)}
            // Stone bay with a small parapet.
            f.box(-1.05,0.35,2.4,0.7,-0.3,2.75,stone)
            f.box(-1.05,0.37,2.55,0.8,2.72,2.85,stone)
            for i in 0...8 {f.box(-2.17+Double(i)*0.28,0.62,0.09,0.09,2.85,3.2,stone)}
            f.box(-1.05,0.62,2.45,0.14,3.2,3.3,stone)
            e.window(-1.05,0.71,2.05,0.85,2.45,3,2,white,white)
            barrier(f.point(-1.9,0.35),f.point(-0.2,0.35),0.35)
            archDoor(1.8,1.05,2.1,0x6d6a60,stone)
            dormer(0.1,1.15,1.1,0.95,0x74493d)
            e.chimney(-w/2+0.4,-4.4,8,10.6,3)
        case .cafe:
            gutter(ink)
            // Green awning over the café, below a small timbered gable.
            let left = -w/2
            f.box(left+3.15,0.05,5.7,0.1,-0.25,2.95,0x2d4438)
            for (x,width) in [(1.65,2.1),(4.75,2.0)] {e.window(left+x,0.11,width,0.6,2.45,3,1,ink,ink,display:.restaurant)}
            e.door(left+3.25,0.11,0.85,2.35,0x2d4438)
            parkMesh(mid,f.u,material:.metal) { g in
                g.m.offset=self.survey.height(mid)
                let a=g.pos(left+0.35,0.12,3.1), b=g.pos(left+5.95,0.12,3.1), c=g.pos(left+5.95,1.3,2.55), d=g.pos(left+0.35,1.3,2.55)
                g.m.quad(a,d,c,b,0x1f5c40);g.m.quad(b,c,d,a,0x1f5c40)
                g.box(left+3.15,1.3,5.6,0.03,2.33,2.56,0x1f5c40)
            }
            m.offset=survey.height(mid)
            f.box(left+2.5,0.06,2.3,0.12,3.15,4.35,white)
            gable(left+2.5,1.2,0.12,4.35,5.65,white,3.1,ink)
            for x in [-1.05,-0.35,0.35,1.05] {f.box(left+2.5+x,0.13,0.1,0.03,3.15,4.4,ink)}
            e.window(left+2.5,0.13,1.2,3.4,4.25,2,2,ink,ink)
            // Shop with a dark fascia.
            f.box(left+9.4,0.05,5.1,0.1,-0.25,2.4,0x33363a)
            f.box(left+9.4,0.1,5.3,0.2,2.4,2.85,ink)
            e.door(left+7.55,0.11,0.85,2.15,ink)
            e.window(left+10,0.11,3,0.6,2.25,4,1,white,white,display:.clothes)
            for x in [8.2,10.6] {f.box(left+x,0.04,1.25,0.07,3.1,4.05,ink);e.window(left+x,0.05,1,3.18,3.98,2,2,ink,ink)}
            // Cottage at the right.
            e.door(left+13,0.05,0.85,2.05,ink)
            e.window(left+14.9,0.05,1.45,0.9,2.1,3,2,white,white)
            e.window(left+14.5,0.05,1.5,3.1,4.05,3,2,white,white)
            e.chimney(left+7,-4.5,5.9,8.4,3)
        case .flintLeft:
            dressings(-w/2,w/2,eave,[3.05,6.1],(true,false));gutter(ink)
            sash(-0.15,1,4.15,5.6,brick)
            e.door(-1.05,0.045,0.85,2.3,0x3d4650)
            sash(0.75,0.95,0.95,2.55,brick)
            dormer(0.3,1.35,0.9,1.1,ink)
            e.chimney(-w/2+0.4,-4.5,9.2,10.9,2)
        case .flintRight:
            dressings(-w/2,w/2,eave,[3.05,6.1],(false,true));gutter(ink)
            for x in [-1.6,1.15] {sash(x,1,4.15,5.6,brick)}
            sash(-0.75,1.75,0.9,2.55,brick,3)
            f.panel(1.6,0.02,1.35,-0.2,2.6,0x31363c)
            e.door(1.6,0.035,1,2.4,0x31363c)
            dormer(0.2,1.35,0.9,1.1,ink)
            e.chimney(-1,-4.7,9.2,11,3);e.chimney(w/2-0.35,-4.5,9.2,10.8,2)
        case .white:
            gutter(ink)
            f.box(0,0.035,w,0.07,-0.3,0.35,ink)
            for x in [-2.65,2.25] {sash(x,1,3.75,5.15)}
            sash(-0.15,0.55,4.1,5.0)
            sash(-2.55,1.1,0.85,2.4)
            e.door(0.55,0.045,1,2.3,0x35588c)
            f.box(3,0.05,2.35,0.1,-0.15,2.4,0x35588c)
            for x in [2.44,3.56] {f.panel(x,0.105,1.05,0.1,2.3,0x3f659d)}
            e.chimney(2.2,-4.5,7,9.1,4)
        case .tan:
            gutter(ink)
            for x in [-3.7,-1.2,1.3,3.75] {sash(x,1,3.7,5.0,0x93553e)}
            f.box(-2.1,0.06,5.2,0.12,-0.25,2.75,white)
            f.box(-2.1,0.12,5.3,0.24,2.55,3.0,white)
            for x in [-3.6,-1.7] {e.window(x,0.13,1.65,0.65,2.4,2,1,white,white,display:.reception)}
            e.door(-0.15,0.13,0.85,2.25,0x3a4a5c)
            sash(2.1,1.15,0.9,2.4,0x93553e)
            e.door(3.85,0.045,0.9,2.25,0x3a4a5c)
            e.chimney(-w/2+0.45,-5.2,7.3,9,3)
        case .pilasters:
            dressings(-w/2,w/2,eave,[3.05,6.35],(true,true));gutter(ink)
            for x in [-2.7,-0.15,2.45] {sash(x,1.1,3.95,5.75,brick,2,4)}
            sash(-0.15,1.95,0.75,2.6,brick,4)
            e.door(-3.35,0.05,0.95,2.35,0x2b3231)
            for k in [-1.0,1.0] {f.box(-3.35+k*0.7,0.1,0.2,0.2,-0.1,2.7,white)}
            f.box(-3.35,0.18,1.85,0.36,2.7,3,white)
            archDoor(3.4,0.95,2.05,0x2f4a3c,brick)
            e.chimney(-w/2+0.45,-4,8.2,10.2,2);e.chimney(w/2-0.45,-4,8.2,10.4,2)
        case .tower:
            // Three storeys behind a straight parapet, with a shop below.
            let top=8.75
            dressings(-w/2,w/2,top,[3.35,5.75],(true,true))
            f.box(0,-0.16,w,0.32,eave-0.4,top,brick)
            dressings(-w/2,w/2,top,[3.35,5.75],(true,true))
            f.box(-w/2+0.16,-1.6,0.32,3.2,eave-0.4,top,UpperNorth.flint)
            f.box(0,0.1,w+0.1,0.3,top-0.12,top+0.12,ink)
            for x in [-1.55,1.45] {
                sash(x,1.05,3.95,5.4,brick)
                sash(x,1.05,6.35,7.6,brick)
            }
            f.box(0,0.06,w-0.5,0.12,-0.25,2.7,white)
            f.box(0,0.14,w-0.3,0.28,2.7,3.2,white)
            for x in [-1.75,1.6] {e.window(x,0.13,2.05,0.65,2.5,2,1,white,white,display:.reception)}
            e.door(-0.1,0.13,0.9,2.3,0x8a4438)
            e.chimney(-w/2+0.6,-3.4,8.6,10.9,3)
        case .gabled:
            dressings(-w/2,w/2,eave,[3.05],(false,true));gutter(ink)
            for x in [-5.6,-2.4,1.1] {sash(x,1,4,5.45,brick)}
            // Paired arched lights at the left of the ground floor.
            f.panel(-4.1,0.016,2.6,0.6,2.95,brick)
            for x in [-4.65,-3.6] {
                e.window(x,0.03,0.8,0.8,2.4,1,2,white,white)
                f.arch(x,0.05,2.42,0.4,0.24,0.1,white)
            }
            f.panel(1,0.016,1.7,-0.2,2.85,brick)
            e.door(1,0.035,0.95,2.3,0x46708f)
            // Projecting gable at the right end.
            let x=w/2-2.35, half=2.35, peak=10.1
            f.box(x,0.14,2*half,0.28,-0.3,eave,UpperNorth.flint)
            gable(x,half,0.28,eave,peak,UpperNorth.flint,3.65,brick)
            for k in [-1.0,1.0] {f.panel(x+k*(half-0.17),0.284,0.34,-0.3,eave,brick)}
            f.panel(x,0.284,2*half,3.05,3.35,brick)
            f.panel(x,0.286,1.9,4.05,6.45,brick)
            e.window(x,0.3,1.35,4.2,6.1,2,2,white,white)
            f.panel(x,0.286,2.1,0.7,2.8,brick)
            e.window(x,0.3,1.6,0.85,2.5,3,2,white,white)
            e.chimney(1.9,-3.7,8.6,10.7,3)
        }
    }
}
