import Foundation
import simd

/// The southwest side of Upper High Street, from the corner of Rooks Lane to
/// the bay-windowed corner of Nelson Street. Roof heights and front lines are measured. Openings,
/// colours and trim are estimated from street views.
struct UpperRow {
    enum Style:String,CaseIterable {case office, church, nags, wide, smarts, blue, cottages, bay, corner}
    let style:Style
    /// The front wall from left to right, as seen from the street.
    let front:[P]
    let paint,tile:Int
    /// Depth behind the front and height above the pavement. The church and
    /// the last two buildings keep their fitted gables.
    let profile:[P]
    var a:P {front.first!}
    var b:P {front.last!}
    /// The map scripts leave a building alone when its whole id is written in a
    /// Swift file. Only Smarts needs that: annexes.py cut its front lengthwise.
    static let block=1035876000
    static let rows:[Int:UpperRow]=[
        block+431:UpperRow(style:.office,front:[P(93.01,120.73),P(91.35,119.64),P(88.03,117.46),P(86.38,116.37)],paint:0x9e503d,tile:0x854d3d,
            profile:[P(0,5.9),P(2.6,8.15),P(4.6,6.6),P(7,0)]),
        block+419:UpperRow(style:.church,front:[P(97.38,130.36),P(93.63,127.9),P(89.9,125.44)],paint:0xb6a993,tile:0x7b4b3d,profile:[]),
        block+427:UpperRow(style:.nags,front:[P(108.89,134.91),P(101.09,128.6),P(99.66,127.43)],paint:0xe9e5d9,tile:0x854d3d,
            profile:[P(0,5.6),P(3.6,7.85),P(5.6,6.3),P(8,0)]),
        block+430:UpperRow(style:.wide,front:[P(118.97,143.07),P(108.89,134.91)],paint:0xe8e5da,tile:0x6d5a4d,
            profile:[P(0,7.1),P(2.9,8.65),P(5.3,6.8),P(7,0)]),
        1035876423:UpperRow(style:.smarts,front:[P(124.39,148.08),P(121.68,145.58),P(118.97,143.07)],paint:0xe9e5d9,tile:0x6d5a4d,
            profile:[P(0,7.05),P(2.6,8.4),P(4.8,6.9),P(6.6,0)]),
        block+418:UpperRow(style:.blue,front:[P(129.25,152.57),P(124.39,148.08)],paint:0x9b5137,tile:0x6d5a4d,
            profile:[P(0,8.45),P(2.7,9.1),P(4.8,8.2),P(5.4,6.2),P(8,0)]),
        block+413:UpperRow(style:.cottages,front:[P(139.86,160.74),P(129.25,152.57)],paint:0x964f3a,tile:0x74503f,
            profile:[P(0,5.35),P(2.7,6.8),P(5.6,4.3),P(7,0)]),
        block+415:UpperRow(style:.bay,front:[P(144.05,163.57),P(139.86,160.74)],paint:0x9e503d,tile:0x6d5a4d,profile:[]),
        block+420:UpperRow(style:.corner,front:[P(148.7,166.7),P(144.05,163.57)],paint:0x9e503d,tile:0x6d5a4d,profile:[])
    ]
    /// Metres along the street and away from it.
    static func at(_ s:Double,_ d:Double)->P {
        let origin=P(89,105.06), u=normalize(P(234.15,178.48))
        return origin+u*s+P(-u.y,u.x)*d
    }
    /// Pavement between the mapped footway and the fronts: near and far edges.
    static let paving:[[(P,P)]]=[
        [(P(3.32,5.9),P(4.15,10.23)),(P(4.71,5.81),P(4.8,10.55))],
        [(P(4.15,10.23),P(4.85,16.6)),(P(4.8,10.55),P(4.86,11.7))],
        [(P(4.71,5.81),P(4.8,10.55)),(P(7.73,6.19),P(7.73,10.36)),(P(12.75,6.26),P(12.7,10.02))],
        [(P(12.75,6.26),P(13.09,15.64)),(P(22,6.39),P(22,15.02))],
        [(P(22,6.39),P(22,11.33)),(P(34,6.71),P(33.91,11.68))],
        [(P(47.03,7.16),P(46.9,12.07)),(P(54.2,7.41),P(54.2,12.79)),(P(60.8,7.64),P(60.8,13.38)),
         (P(74.2,8.1),P(74.2,13.46)),(P(83.06,8.41),P(83.06,12.94)),(P(84.4,9.72),P(84.6,12.82))]
    ]
    static func contains(_ row:UpperRow,_ a:P,_ c:P)->Bool {row.front.contains(a) && row.front.contains(c)}
    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        for (id,row) in rows {
            let plan=town.buildings.first{$0.id==id}!.points
            precondition(row.front.allSatisfy(plan.contains),"Upper High Street outline \(id)")
            guard !row.profile.isEmpty else {continue}
            let old=roofs[id]!, ground=survey.height(plan.reduce(P.zero,+)/Double(plan.count))
            let low=row.profile.dropLast().map(\.y).min()!+survey.height((row.a+row.b)/2)-ground
            roofs[id]=old.fitting(plan,row.a,row.b,min(old.base,low-0.01),row.profile,survey)
        }
    }
    static func check(_ world:World) {
        for (id,row) in rows {
            let mid=(row.a+row.b)/2, u=normalize(row.b-row.a), n=P(-u.y,u.x), base=world.survey.height(mid)
            // The small gables and stacks stand in front of the main ridge.
            for station in row.profile.dropLast() where station.x>=(row.style == .office || row.style == .nags ? 3:0) {
                let p=mid-u*0.31-n*max(0.01,station.x)
                let h=world.contact(v(p,base+15),v(p,base+3))!.point.y-base
                precondition(abs(h-station.y)<0.06,"\(row.style) at \(station) got \(h) for \(id)")
            }
            for i in 1...7 {
                let p=row.a+(row.b-row.a)*Double(i)/8+n*(row.style == .church ? 4.6:1.6)
                precondition(world.clear(p),"\(row.style) pavement at \(p)")
                // Paved here, or part of the wider mapped footway by the postbox.
                let rise=world.streetRise(p)
                precondition(rise>0.13 && rise<0.15 && world.footing(p) != .grass,"\(row.style) paving at \(p): \(rise)")
            }
            if row.style == .church {
                precondition(!world.clear(mid+n*1.2) && !world.clear(mid+u*3+n*3.6),"Church porch and wall")
                let ridge=world.contact(v(mid-n*3,base+18),v(mid-n*3,base+3))!.point.y-base
                precondition(ridge>11.4 && ridge<13,"Church ridge \(ridge)")
            }
        }
        print("Checked \(rows.count) fronts opposite the Swan")
    }
}

extension World {
    func upperRowPaving() {
        for strip in UpperRow.paving {
            for (l,r) in zip(strip,strip.dropFirst()) {
                let q=[l.0,l.1,r.1,r.0].map{UpperRow.at($0.x,$0.y)}
                stoneApron(q[0],q[1],q[2],q[3],0x86817a)
            }
        }
    }
    func upperRowFront(_ row:UpperRow,_ m:Batch,_ ground:Double) {
        let mid=(row.a+row.b)/2, f=Front(m,mid,row.b-row.a)
        m.offset=survey.height(mid)
        let rise=ground-m.offset
        let w=distance(row.a,row.b), white=0xe9e6dc, ink=0x26262a, trim=0xa45b41
        // The church has no reflecting panes, so it needs no view of its own.
        let e=Elevation(f:f,world:self,probe:row.style == .church ? 0:residential.register(f,4.4,"upper-row/\(row.style.rawValue)"))
        func both(_ a:V,_ b:V,_ c:V,_ d:V,_ tint:Int) {m.quad(a,b,c,d,tint);m.quad(d,c,b,a,tint)}
        /// A small gable whose ridge runs back into the main roof.
        func gable(_ x:Double,_ half:Double,_ face:Double,_ low:Double,_ peak:Double,_ wall:Int,_ back:Double) {
            m.tri(f.pos(x-half,face,low),f.pos(x+half,face,low),f.pos(x,face,peak),wall)
            let out=half+0.1, front=face+0.13, slope=(peak-low)/half, foot=low-0.1*slope, drop=V(0,0.15,0)
            for s in [-1.0,1.0] {
                let l=f.pos(x+s*out,front,foot+0.05), t=f.pos(x,front,peak+0.05), end=f.pos(x,-back,peak+0.05), rear=f.pos(x+s*out,0,foot+0.05)
                both(l,t,end,rear,row.tile)
                both(l-drop,t-drop,t,l,wall==row.paint && row.style == .church ? 0xcabd9f:white)
            }
        }
        /// A pointed window or door head, struck from the opposite springing.
        func lancet(_ x:Double,_ z:Double,_ width:Double,_ low:Double,_ spring:Double,_ tint:Int) {
            f.panel(x,z,width,low,spring,tint)
            for s in [-1.0,1.0] {
                func p(_ i:Int)->V {
                    let k=Double(i)*Double.pi/3/8
                    return f.pos(x+s*(width*cos(k)-width/2),z,spring+width*sin(k))
                }
                for i in 0..<8 {
                    let c=f.pos(x,z,spring)
                    if s>0 {m.tri(c,p(i),p(i+1),tint)} else {m.tri(c,p(i+1),p(i),tint)}
                }
            }
        }
        /// A white sash under a shallow brick arch.
        func arched(_ x:Double,_ width:Double,_ low:Double,_ high:Double) {
            f.panel(x,0.02,width+0.24,high-0.02,high+0.22,trim)
            f.box(x,0.05,width+0.08,0.09,high-0.02,high+0.09,white)
            e.window(x,0.035,width,low,high,2,4,white,white)
        }
        func plinth(_ height:Double,_ tint:Int) {f.box(0,0.035,w,0.07,-0.3,height,tint)}
        if !row.profile.isEmpty {f.rod(f.pos(-w/2+0.12,0.1,-0.1),f.pos(-w/2+0.12,0.1,(row.profile.first?.y ?? 3)-0.1),0.045,ink)}
        /// Two sashes in a stone frame, standing just proud of the wall.
        func stoneBay(_ x:Double,_ z:Double,_ low:Double,_ high:Double) {
            let stone=0xcabd9f
            f.box(x,z/2,2.35,z,low-0.12,high+0.3,stone)
            f.box(x,z/2+0.03,2.5,z+0.06,high+0.3,high+0.44,stone)
            f.box(x,z/2+0.03,2.5,z+0.06,low-0.24,low-0.1,stone)
            for s in [-1.0,1.0] {
                e.window(x+s*0.56,z+0.015,0.9,low,high,2,2,white,white)
                f.box(x+s*1.1,z+0.03,0.14,0.1,low-0.1,high+0.3,stone)
            }
            f.box(x,z+0.03,0.16,0.1,low-0.1,high+0.3,stone)
        }
        switch row.style {
        case .bay:
            plinth(0.3,ink)
            f.box(0,0.12,w,0.24,roofs[UpperRow.block+415]!.base+rise-0.16,roofs[UpperRow.block+415]!.base+rise,ink)
            // A tiled canopy runs over the door and the ground-floor bay.
            stoneBay(0.85,0.45,0.75,2.45)
            e.door(-1.6,0.04,0.95,2.3,white)
            for s in [-1.0,1.0] {f.box(-1.6+s*0.68,0.08,0.18,0.16,-0.1,2.5,0xcabd9f)}
            f.box(-1.6,0.08,1.54,0.16,2.5,2.72,0xcabd9f)
            both(f.pos(-w/2+0.1,0.75,2.95),f.pos(w/2-0.5,0.75,2.95),f.pos(w/2-0.5,0,3.4),f.pos(-w/2+0.1,0,3.4),row.tile)
            f.box(-0.2,0.72,w-0.6,0.07,2.86,2.97,ink)
            let eave=roofs[UpperRow.block+415]!.base+rise
            f.panel(0.7,0.02,1.9,3.75,3.9,0xcabd9f)
            e.window(0.7,0.04,1.55,3.95,5.55,3,2,white,white)
            gable(0.7,1.05,0.12,eave,eave+1.15,white,1.6)
            e.chimney(w/2-0.35,-3.6,eave+1.9,eave+4.1,3)
        case .corner:
            plinth(0.3,ink)
            stoneBay(0.15,0.22,0.75,2.55)
            stoneBay(0.15,0.22,3.95,5.6)
            let model=roofs[UpperRow.block+420]!, eave=model.base+rise, peak=eave+2.296, half=w/2, pale=0xcfc9b8
            // Pale timbering in the gable, under wide white bargeboards.
            m.tri(f.pos(-half,0.12,eave),f.pos(half,0.12,eave),f.pos(0,0.12,peak),0xe9e5d9)
            f.box(0,0.1,w,0.2,eave-0.18,eave+0.02,white)
            for i in -4...4 where abs(i)>1 {
                let x=Double(i)*half/5, top=eave+(1-abs(x)/half)*2.296-0.1
                f.box(x,0.14,0.09,0.05,eave,top,pale)
            }
            f.box(0,0.14,w*0.56,0.05,eave+0.95,eave+1.05,pale)
            e.window(0,0.17,0.85,eave+0.2,eave+1.35,2,2,white,white)
            for s in [-1.0,1.0] {
                let l=f.pos(s*(half+0.22),0.4,eave-0.17), t=f.pos(0,0.4,peak+0.06)
                both(l-V(0,0.24,0),t-V(0,0.24,0),t,l,white)
                both(l,t,f.pos(0,-0.1,peak+0.06),f.pos(s*(half+0.22),-0.1,eave-0.17),row.tile)
            }
            f.rod(f.pos(0,0.38,peak),f.pos(0,0.38,peak+0.5),0.04,ink)
        case .office:
            // White upper floor under two gables, carried on brick piers.
            f.box(0,0.16,w,0.32,2.75,5.9,white)
            for s in [-1.0,1.0] {
                gable(s*w/4,w/4,0.32,5.9,8,white,2.43)
                let x=s*1.74
                f.box(x,0.34,1.38,0.06,5.12,5.33,trim)
                f.box(x,0.35,1.38,0.1,3.5,3.66,trim)
                e.window(x,0.335,1.14,3.68,5.12,2,2,white,white)
            }
            for x in [-w/2+0.24,-0.16,0.56,w/2-0.24] {
                f.box(x,0.16,0.46,0.32,-0.3,2.75,0x9e503d)
            }
            f.panel(-2,0.02,2.9,0.1,2.75,white)
            e.window(-1.98,0.04,2.3,0.75,2.45,2,1,white,white,display:.reception)
            f.panel(2.14,0.02,2.65,0.1,2.75,white)
            e.door(2.0,0.04,0.98,2.15,0x7fa39b)
            for x in [1.16,2.86] {e.window(x,0.04,0.34,0.3,2.45,1,3,0x7fa39b,0x7fa39b,display:.reception)}
        case .church:
            let stone=row.paint, dressed=0xcabd9f, glass=0x2f353b, model=roofs[UpperRow.block+419]!, base=model.base+rise, ridge=base+model.vertices.map(\.z).max()!
            for (x,width,low,spring) in [(0.0,1.45,5.95,8.15),(-2.15,0.95,5.95,7.4),(2.15,0.95,5.95,7.4)] {
                lancet(x,0.03,width+0.44,low-0.2,spring,dressed)
                lancet(x,0.05,width,low,spring,glass)
                f.box(x,0.1,width+0.6,0.2,low-0.32,low-0.14,dressed)
                f.box(x,0.075,0.09,0.05,low,spring+width*0.55,dressed)
                if width>1.2 {
                    for s in [-0.33,0.33] {f.box(x+s,0.072,0.055,0.045,low,spring+0.45,dressed)}
                    f.box(x,0.072,width,0.045,spring-0.05,spring+0.05,dressed)
                }
            }
            for s in [-1.0,1.0] {
                let x=s*(w/2-0.42)
                f.box(x,0.3,0.92,0.6,-0.3,4.2,stone)
                f.box(x,0.24,0.8,0.48,4.2,7.6,stone)
                f.box(x,0.2,0.9,0.56,7.6,7.85,dressed)
                f.box(x,0,0.62,0.62,7.85,10.3,stone)
                f.box(x,0,0.78,0.78,10.3,10.5,dressed)
                for i in 0..<4 {
                    let q=[P(-0.36,-0.36),P(0.36,-0.36),P(0.36,0.36),P(-0.36,0.36)], j=(i+1)%4
                    let l=f.pos(x+q[i].x,q[i].y,10.5), r=f.pos(x+q[j].x,q[j].y,10.5), top=f.pos(x,0,11.75)
                    m.tri(l,r,top,dressed);m.tri(r,l,top,dressed)
                }
                f.box(x,0,0.1,0.1,11.7,12.1,dressed)
                f.box(x,0,0.32,0.09,11.86,11.96,dressed)
                // Coping up the gable.
                let foot=f.pos(s*(w/2),0.16,base), top=f.pos(0,0.16,ridge+0.12), rise=V(0,0.24,0), back=v(-f.n*0.3,0)
                both(foot,top,top+rise,foot+rise,dressed)
                both(foot+rise,top+rise,top+rise+back,foot+rise+back,dressed)
            }
            f.box(0,0,0.12,0.12,ridge+0.3,ridge+1.1,dressed)
            f.box(0,0,0.5,0.11,ridge+0.68,ridge+0.8,dressed)
            // Gabled porch, doors and steps.
            f.box(0,0.85,3.3,1.7,-0.3,3.7,stone)
            gable(0,1.65,1.7,3.7,5.9,stone,0)
            lancet(0,1.715,2.0,0.72,2.6,dressed)
            lancet(0,1.73,1.5,0.72,2.6,0xe6e3da)
            f.panel(0,1.742,0.035,0.72,3.7,0x6d6a62)
            for x in [-0.42,0.42] {for y in [1.25,2.45] {f.panel(x,1.745,0.56,y,y+0.06,ink)}}
            for i in 0..<4 {f.box(0,1.7+(1.24-Double(i)*0.31)/2,2.5,1.24-Double(i)*0.31,-0.1,0.27+Double(i)*0.15,0xa99c85)}
            barrier(f.point(-0.8,0.85),f.point(0.8,0.85),0.85)
            barrier(f.point(-0.63,2.32),f.point(0.63,2.32),0.62)
            for s in [-1.0,1.0] {
                f.box(s*2.95,3.6,2.8,0.34,-0.2,0.72,stone)
                f.box(s*2.95,3.6,2.9,0.42,0.72,0.82,dressed)
                barrier(f.point(s*1.72,3.6),f.point(s*4.18,3.6),0.17)
                for i in 0...13 {f.rod(f.pos(s*(1.65+Double(i)*0.2),3.6,0.8),f.pos(s*(1.65+Double(i)*0.2),3.6,1.42),0.013,ink)}
                f.rod(f.pos(s*1.6,3.6,1.34),f.pos(s*4.3,3.6,1.34),0.018,ink)
            }
        case .nags:
            plinth(0.42,ink)
            for x in [-3.98,0,3.98] {gable(x,1.9,0.12,5.55,7.25,white,2.64)}
            f.box(0,0.09,w,0.18,5.42,5.56,ink)
            for x in [-3.8,-0.35,3.5] {e.window(x,0.04,1.35,3.95,5.2,3,2,ink,ink)}
            for (x,width) in [(-4.85,1.75),(-1.1,2.05)] {e.window(x,0.045,width,1,2.55,4,3,ink,ink,display:.restaurant)}
            f.box(0.92,0.07,0.56,0.09,1.05,2.15,ink)
            f.panel(0.92,0.12,0.44,1.14,2.06,0xd8d2c0)
            e.door(2.45,0.05,1.1,2.3,ink)
            f.box(2.45,0.4,1.75,0.8,2.55,2.7,ink)
            e.window(4.45,0.045,1.15,1,2.35,2,2,ink,ink,display:.restaurant)
            f.box(-2.05,0.09,4.5,0.14,2.98,3.46,ink)
            f.sign("THE OLD NAGS HEAD",3.7,0.25,0.17,3.22,0xd9c48c,-2.05)
            // Hanging sign.
            f.rod(f.pos(2.2,0,4.75),f.pos(2.2,1.05,4.75),0.028,ink)
            f.box(2.2,0.62,0.06,0.78,3.65,4.62,ink)
            e.chimney(-2.4,-3.6,7.3,9.05,3)
        case .wide:
            plinth(0.5,ink)
            f.box(0,0.09,w,0.18,6.88,7.04,0x55504a)
            for x in [-4.8,-1.05,3.95] {e.window(x,0.04,1.25,4.25,5.45,2,2,ink,ink)}
            f.box(-3.05,0.11,5.5,0.22,2.95,3.38,0x5d6266)
            for (x,width) in [(-4.75,1.65),(-1.4,2.05)] {e.window(x,0.05,width,1.05,2.85,3,2,0x4c5258,0x4c5258,display:.reception)}
            e.window(1.15,0.045,0.74,1.35,1.95,1,1,ink,ink)
            for s in [-1.0,1.0] {f.box(3+s*0.95,0.25,0.24,0.5,-0.2,2.75,ink)}
            f.box(3,0.29,2.35,0.58,2.75,3.05,ink)
            f.panel(3,0.03,1.68,0.12,2.75,0x35302c)
            e.door(3,0.05,1.2,2.4,0x3a312b)
            e.window(4.75,0.045,0.8,1.25,2.35,1,2,ink,ink)
            e.chimney(2,-2.9,8.2,9.75,4)
        case .smarts:
            plinth(0.42,ink)
            f.box(0,0.08,w,0.16,6.84,7,0x55504a)
            for x in [-2.35,1.1] {
                e.window(x,0.04,0.9,5.65,6.7,2,2,ink,ink)
                e.window(x,0.04,0.95,3.7,4.95,2,2,ink,ink)
                e.window(x,0.05,1.5,0.95,2.45,2,2,ink,ink,display:.restaurant)
            }
            e.door(-0.62,0.05,0.86,2.4,ink)
            e.door(3.08,0.05,0.82,2.35,0x4a3027)
            f.box(-0.6,0.09,3.75,0.15,2.86,3.4,ink)
            f.sign("SMARTS FISH AND CHIPS",3.15,0.24,0.18,3.12,white,-0.6)
        case .blue:
            let blue=0x4d77ad
            f.box(0,0.09,w,0.2,8.18,8.46,0x7f4433)
            for x in [-2.0,0.2,2.35] {
                for (low,high) in [(3.65,5.2),(6.2,7.45)] {
                    f.panel(x,0.02,1.3,high,high+0.24,trim)
                    e.window(x,0.035,1.05,low,high,2,2,white,white)
                }
            }
            f.box(0,0.05,w,0.1,-0.3,3.35,blue)
            f.box(0,0.15,w,0.3,2.78,3.3,blue)
            f.box(0,0.2,w+0.04,0.42,3.3,3.42,blue)
            for x in [-w/2+0.16,0.95,w/2-0.16] {f.box(x,0.17,0.28,0.26,-0.2,2.8,blue)}
            for (x,width) in [(-2.15,1.75),(-0.2,1.75)] {e.window(x,0.11,width,0.75,2.65,2,1,blue,blue,display:.reception)}
            e.door(1.65,0.11,0.92,2.35,blue)
            e.window(2.65,0.11,0.8,0.75,2.65,1,1,blue,blue,display:.reception)
        case .cottages:
            f.box(0,0.07,w,0.14,5.18,5.34,0x75422f)
            for x in [-5.5,0.15,4.4] {arched(x,1.55,3.35,4.75)}
            for x in [-5.7,-0.05] {arched(x,1.45,0.85,2.3)}
            for x in [-3.0,3.35,5.2] {
                f.panel(x,0.02,1.3,2.3,2.62,trim)
                e.door(x,0.045,0.9,2.2,white)
            }
            e.chimney(-w/2+0.5,-2.7,6.3,8,3)
            e.chimney(2.1,-2.7,6.3,7.9,2)
        }
    }
    /// The timbered end wall of the Old Nags Head, beside the church forecourt.
    func upperRowTimbers(_ a:P,_ c:P,_ m:Batch,_ height:Double) {
        let f=Front(m,(a+c)/2,c-a), w=distance(a,c), dark=0x2e2925
        f.panel(0,0.02,w,-0.2,height,0xe6e2d6)
        for y in [0.25,2.6,height-0.18] {f.box(0,0.035,w,0.05,y,y+0.17,dark)}
        let count=max(1,Int((w/0.55).rounded()))
        for i in 0...count {f.box(-w/2+0.07+(w-0.14)*Double(i)/Double(count),0.035,0.14,0.05,0.2,height,dark)}
    }
}
