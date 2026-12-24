import Foundation
import simd

/// The smaller public play areas. Outlines, gates, benches and the equipment
/// at Queen Elizabeth Circle use OpenStreetMap positions, ODbL 1.0. Shapes and
/// sizes are estimates unless the README says a street view shows them.
enum PlaySpots {
    static let circle=[P(282.8,-603.6),P(293.3,-587.3),P(298.1,-585.4),P(303.9,-583.1),P(309.9,-587.8),
                       P(312.0,-600.1),P(307.8,-606.9),P(299.6,-608.0),P(286.3,-608.9),P(285.0,-606.9)]
    static let gates=[P(285.0,-606.9),P(298.1,-585.4)]
    static let pickenfield=[P(1336.7,549.1),P(1324.9,552.8),P(1325.9,556.4),P(1328.8,567.0),P(1341.3,563.0)]
    static let pearceWay=[P(1287.6,902.9),P(1294.1,908.8),P(1282.6,926.5),P(1279.5,920.7)]
    static let churchill=[P(1048.1,44.4),P(1069.6,35.6),P(1075.2,50.6),P(1054.1,58.9)]
    static let michaelis=[P(-528.3,-279.5),P(-530.6,-272.8),P(-525.6,-266.0),P(-519.6,-262.2),P(-515.2,-268.5),P(-522.6,-273.5)]
    static let saxon=[P(-973.6,-265.6),P(-958.0,-266.0),P(-957.8,-256.2),P(-960.3,-251.2),P(-973.2,-250.9)]
    // Two halves of the ground stripped for the new car park, traced in the
    // council's December 2026 aerial through the camera in check_works.py.
    static let stripped=[
        [P(-284.4,47.1),P(-272.0,48.6),P(-268.2,60),P(-266,70),P(-266,92),P(-287,92),P(-290.8,67.6),P(-283.6,66.2)],
        [P(-266,70),P(-240,70),P(-237.4,75.2),P(-254,92),P(-266,92)]]
    enum Kind {case arches,swings,cradles,basket,roundabout,slide,sandpit,frame,climber}
    static let kit:[(Kind,P,P)]=[
        (.slide,P(306.5,-601.8),P(0.3,1)),(.basket,P(289.5,-599.4),P(1,-1.55)),
        (.roundabout,P(292.8,-604.3),P(1,0)),(.sandpit,P(299.3,-597.6),P(1,0)),
        (.cradles,P(303.5,-588.6),P(1,-0.2)),(.roundabout,P(337.5,-587.2),P(1,0)),
        (.basket,P(331.3,-593.9),P(1,-0.4)),(.climber,P(322.2,-605.0),P(1,0.8)),
        (.swings,P(336.6,-601.6),P(0.4,1)),(.arches,P(321.4,-613.2),P(1,0.85)),
        (.frame,P(284.2,-660.7),P(1,0)),(.climber,P(1059.5,48.5),P(1,-0.41)),
        (.swings,P(1068.0,44.6),P(-0.37,-1))]
    static let zip=(P(287.2,-671.3),P(270.8,-687.4))
    static let benches:[(P,P)]=[
        (P(347.0,-588.8),P(-1,0.2)),(P(270.1,-669.0),P(0.3,-1)),(P(331.3,-610.9),P(0,1)),
        (P(278.9,-609.3),P(1,0)),(P(296.4,-588.8),P(0.4,-1)),(P(296.5,-605.8),P(0,-1))]
    /// A clipped hedge between the Saxon Square pavement and the green.
    static let hedge=(0..<4).map{i in
        Frontages.Boundary(a:P(-974.5+3.5*Double(i),-265.8),b:P(-971.0+3.5*Double(i),-265.8),height:0.95,hedge:true,home:0)
    }
    static func middle(_ ring:[P])->P {ring.reduce(P(0,0),+)/Double(ring.count)}
}

private extension Front {
    static let post=0x9a7446, tube=0xd0672c
    func timberPost(_ x:Double,_ z:Double,_ h:Double,_ r:Double=0.075) {rod(pos(x,z,-0.2),pos(x,z,h),r,Front.post,9)}
    func hung(_ x:Double,_ top:Double,_ half:Double,_ seat:Double) {
        m.contactFinish(.metal)
        for s in [-1.0,1.0] {rod(pos(x+s*half,0,top),pos(x+s*half,0,seat),0.013,0x6c7175,5)}
    }
    // Two orange hoops joined at the crown, as seen over the Tythrop Way hedge.
    func archSwing() {
        m.contactFinish(.metal)
        for s in [-1.0,1.0] {
            func hoop(_ i:Int)->V {
                let t=Double(i)*Double.pi/14
                return pos(s*(1.5+0.35*(1-sin(t))),cos(t)*1.9,2.75*sin(t)-0.05)
            }
            for i in 0..<14 {rod(hoop(i),hoop(i+1),0.062,Front.tube,8)}
        }
        rod(pos(-1.5,0,2.7),pos(1.5,0,2.7),0.055,Front.tube,8)
        for x in [-0.7,0.7] {hung(x,2.7,0.23,0.5);box(x,0,0.52,0.24,0.46,0.5,0x2b2d30)}
    }
    func pairSwing(_ cradle:Bool) {
        let h=cradle ? 1.95:2.4, seat=cradle ? 0.55:0.48
        m.contactFinish(.metal)
        for s in [-1.0,1.0] {for k in [-1.0,1.0] {rod(pos(s*1.75,k*0.85,-0.2),pos(s*1.55,0,h),0.045,0x3f6a57,8)}}
        rod(pos(-1.55,0,h),pos(1.55,0,h),0.045,0x3f6a57,8)
        for x in [-0.72,0.72] {
            hung(x,h,0.2,seat)
            if cradle {box(x,0,0.36,0.32,seat-0.09,seat+0.2,0x2b2d30)}
            else {box(x,0,0.46,0.2,seat-0.03,seat+0.01,0x2b2d30)}
        }
    }
    func disc() {
        m.contactFinish(.metal)
        rod(pos(0,0,0.02),pos(0,0,0.1),1.2,0x8d949a,28)
        for i in 0..<4 {
            let t=Double(i)*Double.pi/2+0.4, a=P(cos(t),sin(t))
            rod(pos(a.x*0.35,a.y*0.35,0.1),pos(a.x*0.35,a.y*0.35,0.88),0.022,0x35648c,7)
            rod(pos(a.x*1.05,a.y*1.05,0.1),pos(a.x*1.05,a.y*1.05,0.88),0.022,0x35648c,7)
            rod(pos(a.x*0.35,a.y*0.35,0.88),pos(a.x*1.05,a.y*1.05,0.88),0.022,0x35648c,7)
        }
    }
    func chute(_ x:Double,_ z:Double,_ h:Double,_ ink:Int=0xa9afb6) {
        m.contactFinish(.metal)
        let run=h*1.55
        for s in [-0.27,0.27] {rod(pos(x+s,z,h+0.13),pos(x+s,z+run,0.33),0.028,0x35648c,7)}
        m.quad(pos(x-0.26,z,h),pos(x+0.26,z,h),pos(x+0.26,z+run,0.22),pos(x-0.26,z+run,0.22),ink)
        m.quad(pos(x+0.26,z,h-0.02),pos(x-0.26,z,h-0.02),pos(x-0.26,z+run,0.2),pos(x+0.26,z+run,0.2),ink)
        box(x,z+run+0.22,0.52,0.44,0.18,0.22,ink)
        rod(pos(x,z+run+0.2,-0.2),pos(x,z+run+0.2,0.19),0.04,0x6c7175,7)
    }
    func ladderSlide() {
        chute(0,-1,1.6)
        for s in [-0.27,0.27] {
            rod(pos(s,-2.05,-0.1),pos(s,-1.35,1.6),0.03,0x35648c,7)
            rod(pos(s,-1.02,-0.1),pos(s,-1.02,2.3),0.03,0x35648c,7)
            rod(pos(s,-1.35,1.6),pos(s,-1.02,2.3),0.025,0x35648c,7)
        }
        for i in 1..<7 {let t=Double(i)/7;rod(pos(-0.27,-2.05+0.7*t,1.7*t-0.1),pos(0.27,-2.05+0.7*t,1.7*t-0.1),0.021,0x6c7175,6)}
        box(0,-1.18,0.56,0.4,1.55,1.6,0x6c7175)
    }
    func pit() {
        m.contactFinish(.wood)
        for s in [-1.0,1.0] {
            box(0,s*1.6,3.5,0.22,-0.1,0.27,Front.post)
            box(s*1.64,0,0.22,3.0,-0.1,0.27,Front.post)
        }
    }
    // Timber uprights with rails, a net and a deck.
    func tower(_ roofed:Bool) {
        m.contactFinish(.wood)
        for x in [-0.75,0.75] {for z in [-0.75,0.75] {timberPost(x,z,roofed ? 2.75:2.35)}}
        for j in -5...5 {box(Double(j)*0.14,0,0.132,1.5,1.15,1.2,0xa9834f)}
        for z in [-0.75,0.75] {for y in [1.5,1.8] where z>0 || y>1.6 {rod(pos(-0.75,z,y),pos(0.75,z,y),0.035,Front.post,7)}}
        for y in [1.45,1.7,1.95] {rod(pos(-0.75,-0.75,y),pos(-0.75,0.75,y),0.03,Front.post,7)}
        if roofed {
            for s in [-1.0,1.0] {
                m.quad(pos(-0.95,s*0.95,2.62),pos(0.95,s*0.95,2.62),pos(0.95,0,3.2),pos(-0.95,0,3.2),0x4d5a45)
                m.quad(pos(0.95,s*0.95,2.6),pos(-0.95,s*0.95,2.6),pos(-0.95,0,3.18),pos(0.95,0,3.18),0x4d5a45)
            }
        }
        for x in [2.7,4.4] {for z in [-0.6,0.6] {timberPost(x,z,2.2)}}
        for z in [-0.6,0.6] {rod(pos(0.75,z,2.12),pos(4.5,z,2.12),0.045,Front.post,8)}
        m.contactFinish(.metal)
        for i in 0..<11 {let x=0.95+Double(i)*0.34;rod(pos(x,-0.6,2.12),pos(x,0.6,2.12),0.018,0x6c7175,6)}
        for i in 0...4 {
            let x=2.7+Double(i)*0.425
            rod(pos(x,0.6,0.2),pos(x,0.6,2.1),0.014,0x3a3d41,4)
            rod(pos(2.7,0.6,0.2+Double(i)*0.42),pos(4.4,0.6,0.2+Double(i)*0.42),0.014,0x3a3d41,4)
        }
        chute(0,0.78,1.2)
    }
    func trail() {
        m.contactFinish(.wood)
        for (x,h) in [(-1.5,2.4),(0.0,2.4),(1.5,2.4)] {for z in [-0.9,0.9] {timberPost(x,z,h)}}
        for z in [-0.9,0.9] {rod(pos(-1.6,z,2.3),pos(1.6,z,2.3),0.05,Front.post,8)}
        for x in [-1.5,0.0,1.5] {rod(pos(x,-0.9,2.3),pos(x,0.9,2.3),0.045,Front.post,8)}
        for y in [0.5,1.0,1.5] {rod(pos(-1.5,-0.9,y),pos(0,-0.9,y),0.04,Front.post,7)}
        m.contactFinish(.metal)
        for i in 0...5 {
            let t=Double(i)/5
            rod(pos(1.5*t,0.9,0.25),pos(1.5*t,0.9,2.3),0.014,0xb09a6c,4)
            rod(pos(0,0.9,0.25+2.0*t),pos(1.5,0.9,0.25+2.0*t),0.014,0xb09a6c,4)
        }
    }
    func springer(_ ink:Int) {
        m.contactFinish(.metal)
        rod(pos(0,0,0),pos(0,0,0.42),0.085,0x2b2d30,10)
        box(0,0,0.85,0.06,0.42,0.72,ink)
        box(0.36,0,0.3,0.06,0.7,0.98,ink)
        box(-0.08,0,0.36,0.24,0.68,0.73,0x2b2d30)
        rod(pos(0.2,-0.2,0.86),pos(0.2,0.2,0.86),0.017,0x6c7175,6)
    }
}

extension World {
    private func patch(_ ring:[P],_ rise:Double,_ ink:Int) {
        let c=PlaySpots.middle(ring)
        for (a,b) in edges(ring) {surface([c,a,b],rise,ink)}
    }
    private func pad(_ c:P,_ r:Double,_ rise:Double,_ ink:Int) {
        surface((0..<20).map{let t=Double($0)*Double.pi/10;return c+P(cos(t),sin(t))*r},rise,ink)
    }
    private func block(_ p:P,_ u:P,_ half:Double,_ r:Double) {barrier(p-u*half,p+u*half,r)}
    private func lowFence(_ a:P,_ b:P) {
        let span=distance(a,b), count=max(1,Int((span/1.9).rounded())), u=normalize(b-a), w=span/Double(count)
        guard span>0.3 else {return}
        barrier(a,b,0.05)
        for j in 0..<count {
            let p=a+u*(Double(j)*w), rise=survey.height(p+u*w)-survey.height(p), ink=0x2f5a45
            parkMesh(p,u,material:.metal) {f in
                f.rod(f.pos(0,0,-0.2),f.pos(0,0,1.02),0.03,ink,6)
                if j==count-1 {f.rod(f.pos(w,0,rise-0.2),f.pos(w,0,rise+1.02),0.03,ink,6)}
                for h in [0.14,0.9] {f.rod(f.pos(0,0,h),f.pos(w,0,h+rise),0.018,ink,5)}
                let n=Int(w/0.13)
                for k in 1..<n {let x=w*Double(k)/Double(n);f.panel(x,0,0.014,0.14+rise*x/w,0.98+rise*x/w,ink)}
            }
        }
    }

    func playSpots() {
        typealias S=PlaySpots
        // Queen Elizabeth Circle. The mapped surface is asphalt with two gates.
        patch(S.circle,0.045,0x5b5c5c)
        for (a,b) in edges(S.circle) {
            let u=normalize(b-a), span=distance(a,b)
            let lo=S.gates.contains{distance($0,a)<0.1} ? 0.75:0, hi=S.gates.contains{distance($0,b)<0.1} ? 0.75:0
            lowFence(a+u*lo,a+u*(span-hi))
        }
        for (kind,p,way) in S.kit {
            let u=normalize(way), paved=inside(p,S.circle) || inside(p,S.churchill)
            switch kind {
            case .arches,.swings,.cradles,.basket:
                if !paved {pad(p,2.9,0.04,0x4c5a3d)}
            case .roundabout: pad(p,2.4,paved ? 0.052:0.04,0x7d3b34)
            case .climber: pad(p+u*1.8,4.0,paved ? 0.052:0.04,0x8a7355)
            case .frame: pad(p,3.0,0.04,0x8a7355)
            case .slide: pad(p,2.9,0.052,0x3f6f8c)
            case .sandpit: patch([p-u*1.6-P(0,1.55),p+u*1.6-P(0,1.55),p+u*1.6+P(0,1.55),p-u*1.6+P(0,1.55)],0.16,0xd2ba83)
            }
            parkMesh(p,u,material:.metal) {f in
                switch kind {
                case .arches: f.archSwing()
                case .swings: f.pairSwing(false)
                case .cradles: f.pairSwing(true)
                case .basket: f.swings(true)
                case .roundabout: f.disc()
                case .slide: f.ladderSlide()
                case .sandpit: f.pit()
                case .frame: f.trail()
                case .climber: f.tower(true)
                }
            }
            let n=P(-u.y,u.x)
            switch kind {
            case .arches: for s in [-1.75,1.75] {block(p+u*s,n,1.8,0.1)}
            case .swings,.cradles: for s in [-1.65,1.65] {block(p+u*s,n,0.8,0.1)}
            case .basket: for s in [-2.27,2.27] {block(p+u*s,n,1.1,0.1)};block(p,u,0,0.6)
            case .roundabout: block(p,u,0,1.1)
            case .slide: block(p,n,1.9,0.3)
            case .sandpit: for s in [-1.6,1.6] {block(p+n*s,u,1.6,0.1);block(p+u*s,n,1.6,0.1)}
            case .frame: for s in [-0.9,0.9] {block(p+n*s,u,1.5,0.12)}
            case .climber: block(p,u,0,1.0);block(p+u*3.55,u,0.85,0.62);block(p+n*1.8,n,0.9,0.3)
            }
        }
        zipWire()
        for (p,way) in S.benches {
            // Front.n points left of its axis, so turn the seat to face the way.
            let face=normalize(way), u=P(face.y,-face.x)
            parkMesh(p,u,material:.wood) {$0.bench(0,0)}
            block(p,u,0.86,0.27)
        }
        strippedGround()
        saxonSquare()

        // Pickenfield: pale ground, two dark mats and low red-topped units
        // between upright panels. The view from the road is distant.
        patch(S.pickenfield,0.04,0xa79a8c)
        let gx=normalize(P(-11.8,3.7)), gz=P(gx.y,-gx.x), pc=S.middle(S.pickenfield)
        for s in [-2.6,2.6] {pad(pc+gx*s,2.2,0.047,0x3f4144)}
        for (i,s) in [-3.1,-1.2].enumerated() {
            let p=pc-gx*s
            parkMesh(p,gx,material:.metal) {f in
                for x in [-0.6,0.6] {for z in [-0.45,0.45] {f.rod(f.pos(x,z,-0.1),f.pos(x,z,0.95),0.04,0x3a3d41,7)}}
                f.box(0,0,1.45,1.15,0.92,1.02,0xc64a3a)
                f.box(0,0,1.2,0.9,0.36,0.42,0x3a3d41)
                if i==0 {f.chute(0,0.5,0.92,0xc64a3a)}
            }
            block(p,gx,0.4,0.6)
        }
        for (s,ink) in [(-5.2,0x424a55),(5.2,0x8794a3)] {
            let p=pc-gx*s
            parkMesh(p,gz,material:.metal) {f in
                f.box(0,0,1.7,0.07,0.15,1.4,ink)
                for x in [-0.88,0.88] {f.rod(f.pos(x,0,-0.2),f.pos(x,0,1.5),0.045,0x3a3d41,7)}
            }
            block(p,gz,0.85,0.08)
        }
        let ride=pc-gx*2.6
        parkMesh(ride,gx,material:.metal) {$0.springer(0x3b8b57)}
        block(ride,gx,0.2,0.25)

        // Pearce Way: dark ground with a small green and blue unit.
        patch(S.pearceWay,0.04,0x45474b)
        let q=S.middle(S.pearceWay)+P(-1.6,3.0), w=normalize(P(-11.5,17.7))
        parkMesh(q,w,material:.metal) {f in
            for x in [-0.7,0.7] {for z in [-0.6,0.6] {f.rod(f.pos(x,z,-0.2),f.pos(x,z,2.1),0.05,0x2f7a55,8)}}
            f.box(0,0,1.4,1.2,0.95,1.01,0x3a3d41)
            f.box(-0.7,0,0.05,1.1,1.05,1.75,0x2f7a55)
            f.box(0,-0.6,1.3,0.05,1.05,1.75,0x2e62b0)
            for y in [0.3,0.62] {f.rod(f.pos(0.7,-0.6,y),f.pos(0.7,0.6,y),0.025,0x6c7175,6)}
            f.chute(0,0.62,0.98,0x2e62b0)
        }
        block(q,w,0.3,0.75)
        block(q+P(-w.y,w.x)*1.5,P(-w.y,w.x),0.7,0.3)
        let hop=S.middle(S.pearceWay)+P(2.2,-3.2)
        parkMesh(hop,w,material:.metal) {$0.springer(0x2f7a55)}
        block(hop,w,0.2,0.25)

        // The equipment at Churchill Crescent is a guess from its class in the
        // council strategy. Michaelis Road has only a mapped outline.
        patch(S.churchill,0.04,0x6f6a62)
        patch(S.michaelis,0.04,0x7b6449)
    }

    private func zipWire() {
        let (a,b)=PlaySpots.zip, u=normalize(b-a), n=P(-u.y,u.x), span=distance(a,b)
        let drop=survey.height(b)-survey.height(a), ink=Front.post
        parkMesh(a,u,material:.wood) {f in
            for (x,h) in [(0.0,0.0),(span,drop)] {
                for s in [-1.0,1.0] {f.rod(f.pos(x,s*1.25,h-0.2),f.pos(x,0,h+3.45),0.085,ink,9)}
                f.rod(f.pos(x,-0.55,h+1.95),f.pos(x,0.55,h+1.95),0.05,ink,8)
            }
            f.m.contactFinish(.metal)
            // The cable sags towards the far end, where the seat comes to rest.
            func wire(_ t:Double)->V {f.pos(span*t,0,3.35+drop*t-0.65*4*t*(1-t))}
            for i in 0..<12 {f.rod(wire(Double(i)/12),wire(Double(i+1)/12),0.011,0x6c7175,5)}
            let seat=wire(0.58)
            f.box(span*0.58,0,0.26,0.05,seat.y-f.m.offset-0.11,seat.y-f.m.offset+0.03,0x2b2d30)
            f.rod(seat,seat-V(0,1.85,0),0.012,0x6c7175,5)
            f.rod(seat-V(0,1.85,0),seat-V(0,1.79,0),0.17,0x2b2d30,12)
        }
        for p in [a,b] {block(p,n,1.25,0.12)}
        block(a+u*(span*0.58),u,0,0.12)
    }

    // Southern Road's play area made way for the youth centre car park.
    private func strippedGround() {
        for ring in PlaySpots.stripped {patch(ring,0.035,0x644d40)}
        var rng=RandomStream(state:585167927)
        // Darker damp soil and paler scraped ground, with paired track marks.
        for i in 0..<46 {
            let p=P(-287+44*rng.next(),51+39*rng.next()), r=0.9+1.9*rng.next()
            let ring=(0..<9).map{k in let t=Double(k)*Double.pi/4.5;return p+P(cos(t)*r*1.5,sin(t)*r)*(0.75+0.4*rng.next())}
            guard ring.allSatisfy({q in PlaySpots.stripped.contains{inside(q,$0)}}) else {continue}
            surface(ring,0.041+0.002*Double(i%3),[0x57412f,0x715947,0x5d4838][i%3])
        }
        for (a,b) in [(P(-276,56),P(-279,88)),(P(-264,74),P(-279,84)),(P(-262,88),P(-242,73))] {
            let n=normalize(P(a.y-b.y,b.x-a.x))
            for s in [-0.95,0.95] {ribbon(a+n*s,b+n*s,0.42,0.049,0x4b382b)}
        }
        // Broken surfacing lies in low heaps across the eastern half.
        for (c,count) in [(P(-259,79),24),(P(-250,77),28),(P(-255,86),20),(P(-244.5,76.5),14)] {
            for i in 0..<count {
                let r=2.7*rng.next().squareRoot(), t=6.283*rng.next(), p=c+P(cos(t),sin(t)*0.7)*r
                let turn=3.14*rng.next(), w=0.35+0.75*rng.next(), d=0.3+0.5*rng.next()
                let h=max(0.09,0.5*(1-r/2.8))*(0.6+0.6*rng.next())
                let ink=[0xa9a49b,0x8f8a83,0xb7b1a6,0x55565a][i%4]
                parkMesh(p,P(cos(turn),sin(turn))) {f in f.box(0,0,w,d,-0.05,h,ink)}
            }
            barrier(c-P(1.3,0),c+P(1.3,0),1.0)
        }
    }

    // Saxon Square: a pale loose bed with a timber edge, a post and rope
    // climber at the eastern end and two pale boulders on the grass.
    private func saxonSquare() {
        let c=PlaySpots.middle(PlaySpots.saxon)+P(0,1.1)
        let bed=(0..<24).map{i->P in
            let t=Double(i)*Double.pi/12
            return c+P(cos(t)*6.9,sin(t)*(4.3+0.6*cos(2*t+0.6)))
        }
        patch(bed,0.045,0xa58a72)
        for (a,b) in edges(bed) {
            parkMesh(a,b-a,material:.wood) {f in
                let w=distance(a,b), rise=survey.height(b)-survey.height(a)
                f.rod(f.pos(0,0,0.02),f.pos(w,0,0.02+rise),0.1,0x7c6247,7)
            }
        }
        let p=c+P(3.6,-0.6), u=normalize(P(1,0.3))
        parkMesh(p,u,material:.wood) {$0.trail()}
        for s in [-0.9,0.9] {block(p+P(-u.y,u.x)*s,u,1.5,0.12)}
        let q=c+P(-3.0,1.2)
        parkMesh(q,P(1,0.2),material:.wood) {f in
            f.box(0,0,2.8,0.16,0.28,0.4,0x9a7446)
            for x in [-1.15,1.15] {f.box(x,0,0.16,0.26,-0.1,0.28,0x9a7446)}
        }
        block(q,normalize(P(1,0.2)),1.4,0.12)
        let r=c+P(-4.1,-1.7)
        parkMesh(r,P(1,-0.4),material:.metal) {$0.springer(0xc9c4b8)}
        block(r,P(1,0),0.2,0.25)
        for (k,at) in [P(-963.0,-263.9),P(-969.6,-264.2)].enumerated() {
            parkMesh(at,normalize(P(1,k==0 ? 0.3:-0.5))) {f in
                var last=(0..<10).map{i->V in let t=Double(i)*Double.pi/5;return f.pos(cos(t)*0.62,sin(t)*0.42,-0.1)}
                for (h,s) in [(0.26,1.02),(0.44,0.72)] {
                    let next=(0..<10).map{i->V in
                        let t=Double(i)*Double.pi/5, j=s*(1+0.07*sin(Double(3*i+k)))
                        return f.pos(cos(t)*0.62*j,sin(t)*0.42*j,h)
                    }
                    for i in 0..<10 {f.m.quad(last[(i+1)%10],last[i],next[i],next[(i+1)%10],0xc4bfb2)}
                    last=next
                }
                for i in 0..<10 {f.m.tri(last[(i+1)%10],last[i],f.pos(0,0,0.5),0xc4bfb2)}
            }
            barrier(at,at,0.55)
        }
    }
}

func checkPlaySpots() {
    typealias S=PlaySpots
    for (kind,p,_) in S.kit where kind == .roundabout || kind == .basket {
        precondition(!world.clear(p),"Open play equipment at \(p)")
    }
    for p in S.gates {precondition(world.clear(p),"Closed play area gate at \(p)")}
    for (p,_) in S.benches {
        let g=world.survey.height(p), hit=world.contact(v(p,g+1.2),v(p,g+0.2))
        precondition(!world.clear(p) && hit?.material == .wood,"Play area bench at \(p)")
    }
    for h in S.hedge {precondition(world.streetRise(h.a)<0.1 && world.streetRise(h.b)<0.1,"Hedge on the pavement at \(h.a)")}
    let kit=S.kit.map{$0.1}+[S.zip.0,S.zip.1]
    for p in kit {
        precondition(!(world.town.buildings+world.survey.buildings).contains{inside(p,$0.points)},"Play equipment inside a building at \(p)")
        precondition(!(world.trunks[PKey(floor(p/20))] ?? []).contains{distance($0.0,p)<0.6},"Tree in play equipment at \(p)")
    }
    // The former Southern Road play area can be crossed west of the rubble.
    for i in 0...30 {precondition(world.clear(P(-275,50+Double(i)*1.3)),"Blocked stripped ground")}
    print("Validated \(S.kit.count) pieces and a zip wire across six smaller play areas, and the cleared Southern Road site")
}
