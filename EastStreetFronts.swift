import Foundation
import simd

/// East Street by Gas Alley: the long white house in the yard at No. 16a, the
/// boarded garage in front of it, and the end wall and garden wall of No. 55
/// across the road. See notes/EastStreetFronts.md.
enum EastStreetFronts {
    static let yardHouse=9320338009, sixteen=9000000786, white=0xe0dfda, slate=0x4e5056, joinery=0xf0eee7, brick=0xa65440, boards=0x5d4a3a, black=0x232427

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case yardHouse:house(w)
        case sixteen:villa(w)
        default:return false
        }
        return true
    }
    /// No. 16: buff brick under a hipped slate roof. The openings are estimates.
    static func villa(_ w:World) {
        let s=Shell(w,sixteen,P(423.52,275.51),P(432.52,275.63)), D=11.0, eave=5.6, buff=0xe1c296
        s.walls(eave,D,buff);s.roof(eave,7.5,D,slate,buff,left:1,right:1)
        for (i,x) in [1.75,4.5,7.25].enumerated() {
            s.window(x,1.05,3.4,4.85,2,2,joinery,head:.brick,trim:brick)
            if i != 1 {s.window(x,1.15,0.8,2.35,2,2,joinery,head:.brick,trim:brick)}
        }
        s.door(4.5,0.92,2.45,0x26334a,joinery);s.band(0,s.w,2.85,0.12,brick,out:0.03)
        // The end that shows from the road, beside the yard.
        let g=Front(s.m,s.a+s.u*s.w+s.back*(D/2),s.back), probe=w.residential.register(g,3.2,"east-street/16")
        for (x,lo,hi) in [(-2.6,3.4,4.8),(2.6,3.4,4.8),(-2.6,0.9,2.3)] {s.pane(g,probe,x,1.0,lo,hi,2,2,joinery,0.02);g.box(x,0.08,1.2,0.15,lo-0.09,lo,brick)}
        s.chimney(1.0,D/2,5.5,8.4,2);s.chimney(s.w-1.0,D/2,5.5,8.4,2)
        s.done()
    }
    /// Two storeys of painted brick, facing its paved yard.
    static func house(_ w:World) {
        let s=Shell(w,yardHouse,P(434.22,263.84),P(437.47,246.19)), f=s.f, W=s.w, D=distance(P(434.22,263.84),P(429.67,263.0)), eave=4.75
        s.walls(eave,D,white);s.roof(eave,6.1,D,slate,white)
        func opening(_ x:Double,_ lights:Int,_ low:Double,_ high:Double) {s.casement(x,0.58*Double(lights),low,high,lights,1,2,joinery)}
        for (x,n) in [(0.95,1),(3.4,4),(7.4,3),(11.4,3),(15.2,3)] {opening(x,n,3.15,4.3)}
        opening(6.6,4,0.95,2.05);opening(9.4,2,0.95,2.05);opening(15.0,3,0.95,2.05)
        // French doors, then the hipped porch with a navy door.
        s.casement(2.5,1.7,0.05,2.15,2,1,4,joinery)
        f.box(11.9,0.55,2.5,1.1,-0.5,2.2,white)
        for (a,b,c) in [(P(10.5,0),P(10.5,1.3),P(11.2,0)),(P(13.3,0),P(13.3,1.3),P(12.6,0))] {s.face([f.pos(a.x,a.y,2.2),f.pos(b.x,b.y,2.2),f.pos(c.x,c.y,2.95)],slate,V(0,1,0))}
        s.face([f.pos(10.5,1.3,2.2),f.pos(13.3,1.3,2.2),f.pos(12.6,0,2.95),f.pos(11.2,0,2.95)],slate,V(0,1,0));f.box(11.9,1.25,2.8,0.1,2.1,2.2,black)
        s.door(11.9,0.9,2.05,0x26334a,joinery,light:false,z:1.1);for x in [11.05,12.75] {s.window(x,0.4,0.95,1.95,1,1,joinery,z:1.12)}
        s.pipe(8.4,-0.3,eave-0.15)
        s.leaves(stride(from:0.4,to:2.2,by:0.3).map{(8.1+0.2*sin($0*5),0.15,$0)},0.4,16,[0x4c6b30,0x5a7a38])
        s.leaves(stride(from:5.4,to:10.4,by:0.4).map{($0,0.4,0.25)},0.3,14,[0x5a7a38,0x7c8a55,0xc9b9a8])
        // Windows on the lane side and in the road end are estimates.
        let g=Shell(w,yardHouse,P(429.67,263.0),P(434.22,263.84));g.window(g.w/2,1.1,3.15,4.25,2,2,joinery);g.done();s.m.offset=s.base
        let l=Shell(w,yardHouse,P(432.91,245.36),P(429.67,263.0));for x in [3.0,9.0,14.5] {l.window(x,1.0,3.15,4.2,2,2,joinery)};l.done();s.m.offset=s.base
        s.done()
    }

    /// The garage by the road is missing from the map. An aerial view gives its place.
    static func garage(_ w:World) {
        // The ridge runs away from the road, so the front of the shell is the yard side.
        let s=Shell(w,yardHouse,P(440.7,273.4),P(440.7,265.2)), D=5.2
        s.walls(2.45,D,boards);s.roof(2.45,4.2,D,slate,boards,left:1,right:1,over:0.3)
        let c=[s.a,s.a+s.u*s.w,s.a+s.u*s.w+s.back*D,s.a+s.back*D]
        for i in 0..<4 {
            let p=c[i], q=c[(i+1)%4], run=distance(p,q), g=Front(s.m,p,q-p)
            for k in 0..<11 {g.box(run/2,0.02,run,0.04,0.45+Double(k)*0.18,0.6+Double(k)*0.18,k%2==0 ? boards:0x544234)}
            g.box(run/2,0.05,run+0.1,0.14,-0.5,0.4,brick);g.box(run/2,0.06,run+0.1,0.18,0.4,0.47,0x3a3b3e)
            w.barrier(p,q,0.12)
        }
        s.done()
    }
    /// The end of the terrace opposite: one upper window, and a tall garden wall.
    static func gardenWall(_ w:World) {
        let s=Shell(w,9000000785,P(442.61,296.74),P(442.28,287.79));s.window(4.4,1.0,3.5,4.8,2,2,joinery);s.done()
        let line=[P(442.4,288.0),P(445.2,288.2),P(453.0,302.0)]
        for (a,b) in zip(line,line.dropFirst()) {
            let length=distance(a,b), count=max(1,Int(length/3)), u=(b-a)/length
            for i in 0..<count {
                let run=length/Double(count), p=a+u*run*(Double(i)+0.5), m=w.tile(p)
                m.offset=w.survey.height(p);let f=Front(m,p,b-a)
                f.box(0,0,run+0.02,0.24,-0.6,1.85,brick);f.box(0,0,run+0.02,0.32,1.85,1.95,0x8f7a6c);m.offset=0
            }
            w.barrier(a,b,0.12)
        }
    }
    static func ground(_ w:World) {
        garage(w);gardenWall(w)
        // Block paving through the yard, from the road to the porch.
        for q in [[P(440.95,275.4),P(444.1,275.4),P(443.3,264.8),P(440.95,264.8)],[P(434.35,264.8),P(443.3,264.8),P(443.0,246.4),P(437.6,246.4)]] {
            LocalStreets.pave(w,q,0.15,0x98675a,.stone)
        }
    }
}
