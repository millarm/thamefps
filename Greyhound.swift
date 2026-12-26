import Cocoa
import SceneKit
import simd

/// OSM way 1038773727 crosses parcel 1038773734 at an angle to the street.
/// Its two nodes also split the front and back edges of the building.
enum Greyhound {
    static let id=1038773734
    static let courtAxis=normalize(P(7.30,-49.28)-P(1.43,-35.90))
    static let courtOut=P(-courtAxis.y,courtAxis.x)
    static let cafeCentre=P(1.43,-35.9)*0.75+P(7.30,-49.28)*0.25
    static func cafe(_ x:Double,_ z:Double)->P {cafeCentre+courtAxis*x+courtOut*z}
    static let entry=P(1.58,-23.23), exit=P(6.22,-33.82)
    static let u=normalize(P(11.67,9.23)), n=P(-u.y,u.x)
    static let axis=normalize(exit-entry), across=P(-axis.y,axis.x)
    static let length=distance(entry,exit), rise=0.167, soffit=2.76
    static func at(_ d:Double,_ x:Double=0)->P {entry+axis*d+across*x}
    static let a=entry-u*1.81, b=entry+u*1.81
    static let c=exit+across*1.75, d=exit-across*1.75
    static let floorPlan=[a,b,c,d]
    // The courts follow the facing parcel edges. Split at the returns
    // because the ground tessellator expects convex pieces.
    static let courts:[[P]]=[
        [P(1.43,-35.9),d,P(7.30,-49.28)],
        [d,c,P(7.30,-49.28)],
        [c,P(9.19,-32.52),P(7.30,-49.28)],
        [P(9.19,-32.52),P(10.34,-32.65),P(7.30,-49.28)],
        [P(7.30,-49.28),P(10.34,-32.65),P(18.17,-51.93)],
        [P(7.30,-49.28),P(8.21,-48.90),P(18.17,-51.93)],
        [P(8.21,-48.90),P(18.17,-51.93),P(16.38,-68.98)],
        [P(18.17,-51.93),P(19.62,-51.35),P(23.65,-61.27),P(16.38,-68.98)]
    ]
    static func check(_ world:World) {
        let y=world.survey.height(entry)+1.66
        for sign in [-1.0,1.0] {
            let start=sign>0 ? -1.6:length+1.6
            let end=sign>0 ? length+1.6 : -1.6
            var run=Run(exploring:true)
            run.position=at(start)
            run.yaw=atan2(-axis.x*sign,-axis.y*sign)
            for _ in 0..<540 {
                _=run.advance(Run.step,Controls(move:P(0,1)))
                if (dot(run.position-entry,axis)-end)*sign>0 {break}
            }
            precondition((dot(run.position-entry,axis)-end)*sign>0 && world.clear(run.position))
            for x in [-1.15,0,1.15] {
                precondition(world.unobstructed(v(at(start,x),y),v(at(end,x),y)))
            }
        }
        for i in 1...11 {
            let p=at(Double(i))
            precondition(world.streetRise(p)==rise)
            for s in [-1.0,1.0] {
                precondition(world.clear(p+across*s*1.26) && !world.clear(p+across*s*1.58))
                let hit=world.contact(v(p,y),v(p+across*s*2.4,y))!
                precondition((1.62...1.79).contains(distance(hit.point,v(p,y))))
            }
            let roof=world.contact(v(p,y),v(p,y+3))!
            precondition(abs(roof.point.y-y-(soffit-1.66))<0.035)
        }
        let bend=P(9.97,-47.98), turn=P(21.78,-70.24)
        for (start,end) in [(exit,bend),(bend,turn)] {
            for j in 1...100 {
                let p=start+(end-start)*(Double(j)*0.01)
                precondition(world.clear(p),"Obstruction on Greyhound Walk at \(p)")
                if p.y > -60 {precondition(world.streetRise(p)==rise,"Paving gap at \(p)")}
            }
        }
        // Shoot the front and both angled returns of each projecting bay.
        // Ground collision must allow a player to approach the glazed door.
        for s in [-1.0,1.0] {
            let x=s*2.35
            let h=world.survey.height(cafeCentre)+rise+1.04
            precondition(!world.clear(cafe(x,0.87)) && world.clear(cafe(x,1.21)))
            for (dx,z) in [(0.0,0.68),(-0.8675,0.3675),(0.8675,0.3675)] {
                let p=cafe(x+dx,z)
                let hit=world.contact(v(p+courtOut,h),v(p-courtOut*0.31,h))!
                precondition(hit.material == .glass && distance(hit.point,v(p,h))<0.002)
            }
        }
        precondition(world.clear(cafe(0,0.9)))
        let optician=distance(P(1.43,-35.90),P(7.30,-49.28))*0.5
        for x in [0,optician-2.58,optician-1.47,optician+0.56,optician+2.64] {
            let p=cafe(x,0.174), h=world.survey.height(p)+rise+0.92
            let hit=world.contact(v(p+courtOut,h),v(p-courtOut*0.3,h))!
            precondition(hit.material == .glass && distance(hit.point,v(p,h))<0.002)
        }
        print("Verified 11 court panes, both projecting shop bays and the café approach")
        let ridge=entry-u*5.2-n*2.05
        let peak=world.contact(v(ridge,y+14),v(ridge,y+4))!
        precondition(abs(peak.point.y-y-(10.27-1.66))<0.01)
        print("Validated Greyhound Walk in both directions, six sightlines, wall impacts, soffit and ridge")
    }
}

extension World {
    func greyhound(_ building:Building,_ m:Batch,_ height:Double) {
        typealias G=Greyhound
        let pts=building.points
        precondition(pts[2]==G.entry && pts[9]==G.exit)
        greyhoundPlans=[[G.a]+Array(pts[3...8])+[G.d],[G.b,pts[1],pts[0],pts[10],G.c]]
        let original=m.offset
        m.offset=0
        surface(G.floorPlan,G.rise,0xaba18e)
        for court in G.courts {surface(court,G.rise,0xaba18e)}
        m.offset=survey.height(G.entry)
        defer {m.offset=original}
        let top=height+original-m.offset
        let first=m.vert.count
        let f=Front(m,G.entry,G.u)
        let brick=0x947968, red=0xa45b41, ivory=0xeee9de, lead=0x49484a
        roofs[G.id]!.draw(m,top,0x554847,brick)
        // Keep the two shop units solid, with open ends to the passage.
        for plan in greyhoundPlans {
            for (p,q) in zip(plan,plan.dropFirst()) {m.wall(p,q,-0.65,top,brick)}
        }
        m.wall(G.a,G.d,-0.55,G.soffit,0x56493f)
        m.wall(G.c,G.b,-0.55,G.soffit,0x56493f)
        m.wall(G.d,G.c,G.soffit,top,brick)
        m.wall(G.a,G.b,G.soffit,top,brick)
        m.quad(v(G.a,G.soffit),v(G.b,G.soffit),v(G.c,G.soffit),v(G.d,G.soffit),0xb2a58a)
        // Low parapet conceals the foot of the roof behind the upper sashes.
        let left = -12.15, right=2.73, mid=(left+right)/2
        f.box(mid,-0.09,right-left,0.2,top-0.1,9.4,brick)
        f.box(mid,-0.084,right-left+0.07,0.31,9.38,9.46,lead)
        func roof(_ side:Double,_ depth:Double,_ y:Double)->V {
            v(f.point(side-depth*0.18,-depth),y)
        }
        let levels=[(0.0,9.12),(2.05,10.27),(5.14,top)]
        for (l,r) in zip(levels,levels.dropFirst()) {
            m.quad(roof(left,l.0,l.1),roof(right,l.0,l.1),roof(right,r.0,r.1),roof(left,r.0,r.1),0x554847)
            for side in [left,right] {
                m.quad(roof(side,l.0,top),roof(side,l.0,l.1),roof(side,r.0,r.1),roof(side,r.0,top),red)
            }
        }
        f.box(mid,0.19,right-left,0.46,G.soffit,3.54,ivory)
        f.box(mid,0.19,right-left+0.06,0.54,3.54,3.62,lead)
        f.box(-4.39,0.395,1.75,0.86,3.63,6.06,ivory)
        for i in stride(from:first,to:m.vert.count,by:3) {
            greyhoundShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos)))
        }
        for x in [-12.02,-6.39,-2.51,2.61] {
            f.box(x,0.035,0.19,0.13,3.62,9.38,red)
        }
        for y in [6.65,8.73] {
            f.box(mid,0.045,right-left,0.14,y,y+0.15,red)
            f.box(mid,0.095,right-left,0.08,y-0.041,y,0x684636)
        }
        let view=Front(m,f.point(mid,0.56),f.u)
        let probe=residential.register(view,4.4,"greyhound/upper")
        let e=Elevation(f:f,world:self,probe:probe)
        e.window(-4.39,0.05,1.23,7.04,8.49,3,4,ivory)
        for x in [-9.31,0.28] {
            // Tripartite sashes, with a round-headed central light below.
            for s in [-1.0,1.0] {
                e.window(x+s*1.135,0.045,0.82,4.39,5.88,2,4,ivory)
                e.window(x+s*1.135,0.045,0.82,7.04,8.49,2,4,ivory)
                f.panel(x+s*1.63,0.029,0.18,4.38,6.09,red)
                f.panel(x+s*1.63,0.029,0.18,7.04,8.71,red)
                f.panel(x+s*1.15,0.03,0.91,5.89,6.08,red)
            }
            f.panel(x,0.036,3.44,8.51,8.71,red)
            e.window(x,0.05,1.49,7.04,8.49,3,4,ivory)
            e.window(x,0.05,1.49,4.39,5.88,3,4,ivory)
            f.arch(x,0.047,5.85,0.73,0.64,0.192,red)
            f.arch(x,0.114,5.85,0.675,0.577,0.076,ivory)
            func rim(_ j:Int)->V {
                let t=Double(j)*Double.pi/24
                return e.pt(x+0.68*cos(t),0.093,5.85+0.58*sin(t))
            }
            for j in 0..<24 {m.tri(e.pt(x,0.093,5.85),rim(j+1),rim(j),0x344451)}
            f.arch(x,0.107,5.85,0.289,0.286,0.032,ivory)
            for j in 1...4 {
                let t=Double(j)*Double.pi/5
                e.strip(P(x+0.30*cos(t),5.85+0.29*sin(t)),P(x+0.68*cos(t),5.85+0.59*sin(t)),0.121,0.03,ivory)
            }
        }
        let bay=[P(-5.74,0.03),P(-5.26,0.85),P(-3.52,0.85),P(-3.04,0.03)]
        for (a,b) in zip(bay,bay.dropFirst()) {
            let p=f.point(a.x,a.y),q=f.point(b.x,b.y)
            let side=Front(m,(p+q)/2,q-p)
            let w=distance(p,q)
            side.panel(0,0,w,3.64,6.18,ivory)
            let sash=Elevation(f:side,world:self,probe:probe)
            sash.window(0,0.009,w-0.085,4.48,5.7,w>1 ? 2:1,1,ivory)
            sash.window(0,0.009,w-0.085,5.74,6.13,w>1 ? 2:1,1,ivory)
            side.box(0,0,w+0.06,0.19,6.18,6.27,lead)
            m.tri(v(p,6.27),v(q,6.27),v(f.point(-4.39,0),6.62),lead)
        }
        greyhoundShops(f)
        greyhoundCourt(m,pts[8],pts[7])
    }
}

extension World {
    private func greyhoundShops(_ f:Front) {
        typealias G=Greyhound
        let ivory=0xeee9de, bronze=0x5b483e, trim=0xc4b49f
        f.sign("Waitrose",2.84,0.363,0.436,3.257,0x43732d,0)
        f.sign("GREYHOUND WALK SHOPS",3.41,0.132,0.436,2.939,0x343632,0)
        f.sign("Biagio",2.31,0.382,0.436,3.144,0x493834,-6.8)
        f.box(2.28,0.082,0.67,0.17,0.65,2.63,0xd3c5a6)
        f.circle(2.28,0.175,2.32,0.18,0xab9a7f)
        f.circle(2.28,0.182,2.32,0.147,0xd3c5a6)
        let shop=Front(f.m,f.point(-6.97,0),f.u)
        let probe=glazing.register(shop,1.51,"Biagio")
        for i in 0..<6 {
            let door=i==1
            let x=(Double(i)-2.5)*1.69
            let low=door ? 0.18:0.678
            shop.box(x,0.092,1.69,0.18,-0.46,low,ivory)
            shop.box(x,0.104,1.69,0.16,2.66,2.77,bronze)
            shop.panel(x,0.024,1.69,low,2.68,0x33262b)
            for s in [-1.0,1.0] {shop.box(x+s*0.815,0.138,0.062,0.138,low,2.71,bronze)}
            if door {
                for s in [-1.0,1.0] {glazing.pane(probe,shop,x+s*0.41,0.75,low,2.665)}
                shop.box(x,0.194,0.072,0.055,low,2.68,trim)
                shop.box(x+0.12,0.241,0.035,0.05,0.88,1.44,0xd5b472)
                shop.panel(x,0.189,1.57,0.39,0.58,bronze)
                continue
            }
            glazing.pane(probe,shop,x,1.57,low,2.665)
            shop.panel(x,0.192,1.51,0.253,0.587,trim)
            shop.panel(x,0.197,1.46,0.276,0.563,ivory)
            for row in 0...1 {
                let y=low+0.17+Double(row)*0.69
                shop.box(x,0.098,1.58,0.134,y,y+0.066,0x845d43)
                for j in -1...1 {
                    let cx=x+Double(j)*0.45
                    shop.box(cx,0.097,0.34,0.111,y+0.07,y+0.272,ivory)
                    shop.circle(cx,0.156,y+0.204,0.061,0xc5a06b)
                    shop.circle(cx,0.159,y+0.204,0.046,ivory)
                    shop.panel(cx,0.16,0.048,y+0.126,y+0.177,0xb49658)
                }
            }
        }
        // Panelled reveals follow the skew in the two threshold lines.
        for (start,end) in [(G.a,G.d),(G.c,G.b)] {
            let side=Front(f.m,(start+end)/2,end-start)
            let w=distance(start,end), step=w/10
            side.box(0,0.019,w,0.052,-0.42,0.46,bronze)
            for i in 0..<10 {
                let x=(Double(i)-4.5)*step
                side.panel(x,0.016,step-0.085,0.48,2.55,0xd2c7af)
                side.box(x,0.035,step,0.057,0.54,0.62,trim)
                side.box(x,0.031,step,0.052,2.44,2.52,trim)
                side.box(x,0.016,step,0.043,2.58,2.75,bronze)
            }
        }
        for i in 0..<5 {
            let lamp=Front(f.m,G.at(1.2+Double(i)*2.29),G.across)
            lamp.box(0,0,0.38,0.52,2.737,2.762,0x594e41)
            lamp.box(0,0,0.33,0.47,2.73,2.738,0xffefcb)
        }
    }
}

extension World {
    /// Estimated division of the inner range, based on the shop sequence
    /// in Denton's walk. The upper windows share a view of the court.
    private func greyhoundCourt(_ m:Batch,_ start:P,_ end:P) {
        let u=normalize(end-start), w=distance(start,end)/2
        let brick=0xa45b41, trim=0xe6e1d3
        let view=Front(m,(start+end)/2,u)
        let probe=residential.register(view,4.0,"greyhound/court")
        for i in 0...1 {
            let f=Front(m,start+u*w*(0.5+Double(i)),u)
            let ground=survey.height(f.origin)-m.offset+Greyhound.rise
            let e=Elevation(f:f,world:self,probe:probe)
            f.box(0,0.015,w,0.055,-0.5,6.41,brick)
            f.box(0,0.064,w,0.19,6.31,6.46,0x44332a)
            f.box(-w/2+0.07,0.13,0.111,0.145,ground,6.35,0x35312e)
            for x in [-1.97,1.97] {
                if i<2 {
                    e.window(x,0.09,1.46,3.98,5.63,3,3,trim)
                    f.box(x,0.12,1.63,0.15,5.66,5.84,0x984f33)
                    continue
                }
                // Paired timber-framed gables above the optician.
                let oak=0x49332d
                f.box(x,0.356,2.52,0.67,3.73,6.27,0xe8e5da)
                f.box(x,0.37,2.59,0.75,3.66,3.83,oak)
                for dx in [-1.18,0,1.18] {f.box(x+dx,0.707,0.12,0.112,3.78,6.26,oak)}
                for y in [4.42,6.18] {f.box(x,0.714,2.49,0.12,y,y+0.12,oak)}
                e.window(x,0.704,2.19,4.59,6.12,4,2,oak)
                let apex=e.pt(x,0.72,7.48)
                m.tri(e.pt(x-1.26,0.72,6.26),e.pt(x+1.26,0.72,6.26),apex,trim)
                e.strip(P(x,6.26),P(x,7.48),0.741,0.126,oak)
                for sign in [-1.0,1.0] {
                    let end=x+sign*1.41
                    e.strip(P(end,6.12),P(x,7.53),0.819,0.16,oak)
                    e.strip(P(x+sign*0.19,6.27),P(x+sign*0.59,6.94),0.732,0.086,oak)
                    m.quad(e.pt(end,0.012,6.12),e.pt(end,0.82,6.12),
                           e.pt(x,0.82,7.53),e.pt(x,0.012,7.53),0x554847)
                }
            }
            if i==0 {cafe(f,ground)} else {GreyhoundLane.beside(self,f)}
        }
    }

    // Keep the windows in the same spatial query as their parent building.
    // The thin reflective overlay is rendered separately from the opaque mesh.
    private func courtPane(_ f:Front,_ probe:Int,_ width:Double,_ low:Double,_ high:Double) {
        glazing.pane(probe,f,0,width,low,high)
        let a=v(f.point(-width/2,0.174),low+f.m.offset)
        let b=v(f.point(width/2,0.174),low+f.m.offset)
        courtDetails.append(CornerPart(glassFrom:a,to:b,height:high-low))
    }

    private func cafe(_ f:Front,_ ground:Double) {
        let cream=0xf3e9db, stone=0x938271, iron=0x393435
        let glass=glazing.register(f,ground+1.4,"Gloria’s")
        let top=2.945
        f.box(0,0.128,1.81,0.16,2.88,3.88,0xd3c4b8)
        f.sign("Gloria’s",1.49,0.57,0.215,3.43,0xffda73,font:NSFont(name:"SnellRoundhand-Bold",size:16))
        f.sign("CAFFÈ",0.57,0.106,0.215,3.08,0xffefd6)
        for s in [-1.0,1.0] {
            let centre=s*2.35
            let corners=[f.point(centre-1.10,0.055),f.point(centre-0.635,0.68),
                         f.point(centre+0.635,0.68),f.point(centre+1.10,0.055)]
            let sill=ground+0.39
            for (j,pair) in zip(corners,corners.dropFirst()).enumerated() {
                let (a,b)=pair, mid=(a+b)*0.5, width=distance(a,b)
                let face=Front(f.m,mid,b-a)
                let window=Front(f.m,face.point(0,-0.174),face.u)
                let index:Int
                if j==1 {index=glass}
                else if s<0 && j==0 {
                    // The normal points into the passage return. Capture
                    // just beyond the frame, clear of the perpendicular wall.
                    index=glazing.register(window,ground+1.36,"Gloria’s corner",
                                           depth:0.174+Glazing.cornerStandOff)
                } else {index=glazing.register(window,ground+1.36,"Gloria’s return")}
                barrier(a,b,0.048)
                let first=f.m.vert.count
                face.box(0,-0.045,width+0.04,0.14,ground-0.28,sill,stone)
                face.box(0,0,width+0.065,0.095,sill-0.07,sill,cream)
                face.box(0,-0.039,width+0.05,0.15,top-0.27,top,0x904c38)
                face.box(0,0,width+0.10,0.16,top,top+0.085,iron)
                face.box(0,0.005,width+0.06,0.121,top-0.342,top-0.263,cream)
                for side in [-1.0,1.0] {
                    face.box(side*(width/2-0.044),0,0.098,0.092,sill,top-0.27,cream)
                }
                courtDetails.append(CornerPart(f.m,first,.stone))
                courtPane(window,index,width-0.17,sill,top-0.341)
            }
            let canopy=f.m.vert.count
            for j in 1...2 {
                f.m.tri(v(corners[0],top+0.085),v(corners[j],top+0.085),v(corners[j+1],top+0.085),iron)
            }
            courtDetails.append(CornerPart(f.m,canopy,.metal))
            // A continuous sill hides the brickwork below the chairs.
            for j in 1...2 {
                f.m.tri(v(corners[0],sill-0.007),v(corners[j],sill-0.007),v(corners[j+1],sill-0.007),stone)
            }
            // Shallow coffee tables and leather chairs in front of the panelling.
            f.panel(centre,0.064,2.22,ground-0.09,top,0x6a4832)
            f.panel(centre,0.067,1.93,sill+0.36,top-0.42,0xd69247)
            f.box(centre,0.074,1.95,0.019,sill+0.31,sill+0.37,0x412a22)
            f.box(centre,0.325,1.28,0.39,ground+0.79,ground+0.845,0x644233)
            f.box(centre,0.325,1.29,0.395,ground+0.844,ground+0.863,0xbc8856)
            f.rod(f.pos(centre,0.31,ground),f.pos(centre,0.31,ground+0.79),0.052,iron)
            for dx in [-0.39,0.39] {
                let x=centre+dx, y=ground+0.863
                f.box(x,0.50,0.383,0.084,sill-0.03,ground+0.795,0x532c44)
                f.box(x,0.5,0.397,0.093,ground+0.774,ground+0.81,0x754459)
                for side in [-1.0,1.0] {f.box(x+side*0.17,0.49,0.042,0.055,ground,ground+0.781,0x432725)}
                let cup=x-dx*0.43
                f.rod(f.pos(cup,0.39,y),f.pos(cup,0.39,y+0.016),0.083,cream,12)
                f.rod(f.pos(cup,0.39,y+0.016),f.pos(cup,0.39,y+0.098),0.054,0xfef5e0,12)
                f.rod(f.pos(cup,0.39,y+0.098),f.pos(cup,0.39,y+0.1),0.046,0x56372b,12)
                f.rod(f.pos(cup+0.052,0.39,y+0.061),f.pos(cup+0.082,0.39,y+0.061),0.019,cream)
                f.rod(f.pos(x,0.33,top-0.61),f.pos(x,0.33,top),0.008,iron)
                f.rod(f.pos(x,0.33,top-0.64),f.pos(x,0.33,top-0.51),0.119,0xd69c46,12)
                f.rod(f.pos(x,0.33,top-0.671),f.pos(x,0.33,top-0.64),0.097,0xfff0bc,12)
            }
            // Paper notices behind the glass differ on the two bays.
            let card=centre-0.07*s
            f.box(card,0.645,0.318,0.007,sill+0.91,sill+1.328,0xf1e3cc)
            f.sign(s<0 ? "CAFFÈ":"GELATO",0.257,0.052,0.652,sill+1.254,0x653329,card)
            for k in 0..<5 {
                let y=sill+0.972+Double(k)*0.043
                f.panel(card-0.037,0.651,k%2==0 ? 0.162:0.132,y,y+0.011,0x705048)
                f.panel(card+0.097,0.651,0.042,y,y+0.011,0x705048)
            }
            f.box(centre,0.088,1.41,0.095,top+0.31,top+0.346,iron)
            for dx in [-0.55,0.55] {
                let x=centre+dx
                f.rod(f.pos(x,0.08,top+0.45),f.pos(x,0.378,top+0.41),0.025,iron)
                f.rod(f.pos(x,0.378,top+0.39),f.pos(x,0.378,top+0.47),0.081,iron)
            }
            let roof=f.m.vert.count
            // Sloping lead canopy ties the projecting bay back to the brickwork.
            f.m.quad(v(corners[1],top+0.086),v(corners[2],top+0.086),
                     f.pos(centre+0.74,0.05,top+0.31),f.pos(centre-0.74,0.05,top+0.31),0x575353)
            for k in [0,3] {
                f.m.tri(v(corners[k],top+0.085),v(corners[k==0 ? 1:2],top+0.085),
                        f.pos(centre+(k==0 ? -0.74:0.74),0.05,top+0.31),0x504e50)
            }
            courtDetails.append(CornerPart(f.m,roof,.metal))
        }
        let first=f.m.vert.count
        f.panel(0,0.074,0.93,ground,2.38,0x76513b)
        for s in [-1.0,1.0] {f.box(s*0.473,0.171,0.095,0.101,ground,2.38,cream)}
        for y in [ground,ground+0.18,ground+1.21,2.27] {
            f.box(0,0.17,0.914,0.11,y,y+0.092,cream)
        }
        f.box(0.365,0.264,0.039,0.054,ground+0.86,ground+1.19,0xc4a463)
        f.box(0.98,0.128,0.43,0.12,ground+1.14,ground+1.56,0x57423c)
        f.panel(0.98,0.194,0.343,ground+1.19,ground+1.51,cream)
        f.sign("MENU",0.212,0.051,0.198,ground+1.446,0x5a362d,0.98)
        for k in 0..<4 {
            let y=ground+1.228+Double(k)*0.041
            f.panel(0.98,0.198,k%2==0 ? 0.195:0.25,y,y+0.012,0x795b43)
        }
        f.panel(0,0.092,0.82,ground+0.3,ground+1.71,0xab7242)
        f.panel(0,0.095,0.81,ground+0.66,ground+1.17,0x50322c)
        f.panel(0,0.125,0.293,ground+1.4,ground+1.64,cream)
        f.sign("OPEN",0.23,0.065,0.13,ground+1.52,0x5a362d)
        courtDetails.append(CornerPart(f.m,first,.wood))
        courtPane(f,glass,0.87,ground+0.23,2.28)
        for j in 0...13 {
            let t=Double(j)*Double.pi/13
            f.flowers(0.68*cos(t),0.245,2.24+0.39*sin(t),j+4)
        }
        for j in 0...10 {f.flowers(-0.69,0.255,ground+0.37+Double(j)*0.163,j)}
        f.rod(f.pos(-0.69,0.29,ground-0.07),f.pos(-0.69,0.29,ground+0.33),0.194,0xb06749,12)
        f.rod(f.pos(-0.69,0.29,ground+0.30),f.pos(-0.69,0.29,ground+0.38),0.225,0xcf8660,12)
        barrier(f.point(-0.69,0.29),f.point(-0.69,0.29),0.205)
    }

    private func opticians(_ f:Front,_ ground:Double) {
        let glass=glazing.register(f,ground+1.4,"Ivan R Cammack")
        let burgundy=0x583c3a, white=0xede7df
        f.box(-2.01,0.151,2.78,0.21,2.57,3.34,white)
        f.sign("Ivan R Cammack",2.57,0.246,0.266,3.099,0x853d3c,-2.01,font:NSFont(name:"Georgia-Italic",size:16))
        f.sign("Optometrists",1.57,0.193,0.266,2.793,0x853d3c,-2.01,font:NSFont(name:"Georgia-Italic",size:16))
        for j in 0..<4 {
            let door=j<2
            let x=[-2.58,-1.47,0.56,2.64][j]
            let width=[1.11,1.11,2.07,1.49][j]
            let low=ground+(door ? 0.02:0.39)
            let first=f.m.vert.count
            f.panel(x,0.054,width,low,2.45,0x263336)
            f.box(x,0.12,width,0.151,ground-0.22,low+0.109,burgundy)
            f.box(x,0.133,width+0.08,0.171,2.41,2.55,burgundy)
            for s in [-1.0,1.0] {f.box(x+s*width*0.5,0.16,0.092,0.096,low,2.46,burgundy)}
            if door {
                f.box(x,0.146,width,0.109,low,low+0.37,burgundy)
                f.box(x+(j==0 ? 0.402 : -0.402),0.24,0.029,0.061,low+0.82,low+1.19,0xb3a074)
            } else {
                f.box(x,0.151,width+0.15,0.237,low-0.07,low+0.021,0xc7b8a6)
            }
            courtDetails.append(CornerPart(f.m,first,.wood))
            let pane=Front(f.m,f.point(x,0),f.u)
            courtPane(pane,glass,width-0.082,low+0.09,2.42)
            if door {
                f.panel(x,0.086,0.98,low+0.475,low+1.69,0x455448)
                f.panel(x,0.088,0.964,low+0.48,low+0.819,0x332c2c)
                f.panel(x,0.092,0.957,low+0.808,low+0.835,0xc0ad8e)
                for k in -2...2 {
                    let dx=Double(k)*0.175
                    f.panel(x+dx,0.096,0.115,low+0.847,low+1.084+0.067*sin(dx*17),k%2==0 ? 0xb9a892:0x897368)
                }
                if j==1 {
                    f.panel(x,0.157,0.37,low+1.12,low+1.56,0xf8f3e7)
                    f.sign("EYE TESTS",0.304,0.045,0.16,low+1.463,burgundy,x)
                    for k in 0...3 {
                        let y=low+1.19+Double(k)*0.054
                        f.panel(x,0.16,0.22,y,y+0.016,0x69524d)
                    }
                }
            } else {
                // Compact optical racks with room for a seasonal display.
                let at=x+width*0.125
                let rack=Front(f.m,f.point(at,0.088),f.u)
                rack.spectacles(0,width*0.65,low+0.035,0)
                for k in 0...2 {
                    let y=low+0.34+Double(k)*0.357
                    let cx=x-width*0.34+0.104*sin(Double(k)*3.9)
                    f.circle(cx,0.119,y,0.158,[0x548bae,0xd06c83,0xc59b53][k])
                }
            }
        }
    }
}
