import Foundation
import simd

/// Nos 36 and 37 Upper High Street, beside Christchurch: red brick in a Tudor
/// style with stone windows, a coped gable at each end and tall chimneys. The
/// front follows a photograph. See notes/TudorRange.md.
enum TudorRange {
    static let range=9620000004, wing=9620000005, corner=9620000001
    static let brick=0x9f4f37, stone=0xc4b590, ledge=0x8f8570, tile=0x704739, cream=0xece6cf, white=0xf0eee7
    /// The mapped outline runs about 3.2 m into the church front.
    static let excess=3.2, along=normalize(P(175.3,188.4)-P(159.28,178.48))
    static let church=P(175.3,188.4)-along*excess, nelson=P(159.28,178.48)
    static let eave=5.75, ridge=8.4, depth=7.4

    static func fit(_ survey:inout Survey) {
        for i in survey.buildings.indices {
            let b=survey.buildings[i], p=b.points, k=along*excess
            if b.id==range {survey.buildings[i]=Building(id:b.id,name:b.name,points:[p[0],p[1],p[2]-k,p[3]-k],height:b.height)}
            if b.id==wing {survey.buildings[i]=Building(id:b.id,name:b.name,points:p.map{$0-k},height:b.height)}
        }
    }
    static func clear(_ fronts:inout [Int:Home]) {
        guard let h=fronts[range] else {return}
        fronts[range]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
    }
    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case range:front(w)
        case wing:rear(w)
        default:return false
        }
        return true
    }

    /// The pavement reaches the wall along the whole front.
    static func ground(_ w:World) {
        LocalStreets.pave(w,[church,nelson,P(163.2,173.0),P(175.4,180.6)],0.15,0xaba18e,.stone)
        LocalStreets.pave(w,[nelson+P(0.5,0.3),P(153.84,174.06),P(157.0,169.6),P(163.2,173.0)],0.15,0xaba18e,.stone)
    }

    /// Lights between stone posts, under a lintel and a small moulding.
    static func lights(_ s:Shell,_ x:Double,_ count:Int,_ low:Double,_ high:Double,label:Bool=true) {
        let each=0.52, width=(each+0.13)*Double(count)+0.13
        s.f.box(x,0.02,width+0.16,0.07,low-0.16,high+0.2,stone)
        for i in 0..<count {s.pane(s.f,s.world.residential.register(s.f,3.2,"tudor/\(Shell.serial)"),x-width/2+0.13+each/2+Double(i)*(each+0.13),each,low,high,1,2,white,0.075)}
        s.f.box(x,0.07,width+0.2,0.14,low-0.16,low-0.06,ledge)
        if label {
            s.f.box(x,0.08,width+0.4,0.16,high+0.2,high+0.29,ledge)
            for k in [-1.0,1] {s.f.box(x+k*(width/2+0.15),0.07,0.1,0.13,high-0.1,high+0.2,ledge)}
        }
    }
    /// A shelf on small stone brackets, over the larger windows.
    static func shelf(_ s:Shell,_ x:Double,_ width:Double,_ y:Double) {
        s.f.box(x,0.13,width,0.26,y,y+0.13,ledge)
        for i in 0..<Int(width/0.24) {s.f.box(x-width/2+0.12+Double(i)*0.24,0.09,0.11,0.18,y-0.14,y,ledge)}
    }
    /// A pale door under a flat pointed arch.
    static func door(_ s:Shell,_ x:Double,_ tint:Int,studs:Bool) {
        let f=s.f
        f.box(x,0.02,1.75,0.07,-0.5,2.6,stone);f.box(x,0.08,1.95,0.16,2.6,2.7,ledge)
        for k in [-1.0,1] {f.box(x+k*0.93,0.07,0.1,0.13,2.2,2.6,ledge)}
        let half=0.5, points=(0...10).map {(i:Int)->V in let t=Double(i)/10*2-1;return f.pos(x+t*half,0.07,1.98+0.24*pow(max(0,1-abs(t)),0.6))}
        f.panel(x,0.07,half*2,-0.3,1.98,tint)
        for i in 0..<10 {s.face([f.pos(x,0.07,1.98),points[i],points[i+1]],tint,s.out)}
        for i in -2...2 {f.panel(x+Double(i)*0.2,0.074,0.014,0.02,2.0,0xa8a28e)}
        if studs {for y in stride(from:0.25,to:2.0,by:0.35) {for i in -2...2 {f.circle(x+Double(i)*0.2+0.0,0.08,y,0.025,0x3a3a3c)}}}
        else {for i in -1...1 {f.panel(x+Double(i)*0.24,0.078,0.17,1.35,1.95,0x3a4450)}}
        f.circle(x+0.38,0.09,1.0,0.035,0xb79a66)
    }
    /// A brick gable with a stone coping and a shield under its point.
    static func gable(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ peak:Double,_ back:Double,_ z:Double=0.012) {
        let c=(x0+x1)/2
        s.gable(x0,x1,low,peak,back,tile,brick,boards:ledge,z:z,over:0.0)
        for (x,k) in [(x0,-1.0),(x1,1.0)] {s.board(P(x+k*0.1,low-0.05),P(c,peak+0.1),z+0.1,0.22,0.34,ledge);s.f.box(x+k*0.02,z+0.03,0.4,0.24,low-0.3,low+0.08,stone)}
        s.f.box(c,z+0.02,0.72,0.06,peak-2.1,peak-1.25,stone);s.f.box(c,z+0.05,0.46,0.05,peak-1.95,peak-1.4,ledge)
    }
    /// A square brick stack with stepped courses at its foot and head.
    static func stack(_ s:Shell,_ x:Double,_ d:Double,_ low:Double,_ high:Double,_ width:Double,_ pots:Int) {
        let g=Front(s.m,s.a+s.u*x+s.back*d,s.u)
        g.box(0,0,width+0.24,0.96,low,low+1.1,brick);g.box(0,0,width+0.12,0.84,low+1.1,low+1.22,0x8a4532)
        g.box(0,0,width,0.72,low+1.22,high-0.6,brick);g.box(0,0,width+0.04,0.76,high-0.95,high-0.86,stone)
        for i in 0..<4 {let o=Double(i+1)*0.08;g.box(0,0,width+o,0.72+o,high-0.6+Double(i)*0.14,high-0.46+Double(i)*0.14,i%2==0 ? 0x8a4532:brick)}
        for i in 0..<pots {let c=(Double(i)-Double(pots-1)/2)*0.34;g.rod(g.pos(c,0,high-0.05),g.pos(c,0,high+0.45),0.13,0xb98a65,8)}
    }
    static func front(_ w:World) {
        let s=Shell(w,range,church,nelson), f=s.f, W=s.w
        s.walls(eave,depth,brick)
        let mid=depth/2
        for (d,k) in [(0.0,0.0),(depth+0.1,0.0)] {s.face([s.at(0,d,eave+k),s.at(W,d,eave+k),s.at(W,mid,ridge),s.at(0,mid,ridge)],tile,V(0,1,0))}
        for (x,k) in [(0.0,-1.0),(W,1.0)] {s.face([s.at(x,0,eave),s.at(x,depth,eave),s.at(x,mid,ridge)],brick,v(s.u*k,0))}
        // Pierced red ridge tiles.
        s.ridgeTiles(s.at(0,mid,ridge),s.at(W,mid,ridge),tile)
        for i in 0..<Int(W/0.32) {f.box(0.16+Double(i)*0.32,-mid,0.14,0.04,ridge+0.08,ridge+0.27,0x9c5a48)}
        gable(s,0.25,6.1,eave-0.05,8.85,mid)
        f.box((6.2+W)/2,0.06,W-6.2,0.14,eave-0.16,eave,0x5a3a30)
        // The two-storey stone bay under the gable.
        f.box(3.55,0.04,2.65,0.12,-0.5,5.45,stone);f.panel(3.55,0.105,2.5,2.75,3.15,ledge)
        for (lo,hi) in [(0.72,2.4),(3.45,5.1)] {for k in [-0.44,0.44] {
            s.pane(f,s.world.residential.register(f,3.2,"tudor/bay"),3.55+k,0.78,lo,hi,2,2,white,0.11);f.box(3.55+k,0.15,0.88,0.12,lo-0.1,lo,ledge)
        }}
        shelf(s,3.55,2.8,5.5);f.box(3.55,0.12,2.8,0.2,2.95,3.05,ledge)
        // Upper windows, then the stone windows and doors below them.
        lights(s,7.0,1,3.45,4.95);lights(s,9.35,2,3.45,4.95);lights(s,12.35,2,3.45,4.95);lights(s,14.5,2,3.45,4.95)
        door(s,6.95,cream,studs:false);door(s,14.45,white,studs:true)
        for x in [9.5,12.2] {
            f.box(x,0.04,2.25,0.12,-0.5,2.85,stone)
            for k in [-0.4,0.4] {s.pane(f,s.world.residential.register(f,3.2,"tudor/low"),x+k,0.7,0.72,2.4,1,2,white,0.11)}
            f.box(x,0.15,1.75,0.12,0.62,0.72,ledge);shelf(s,x,2.45,2.95)
        }
        f.box(W/2,0.03,W,0.1,-0.7,0.28,stone);f.box(W/2,0.04,W,0.12,0.28,0.34,ledge)
        s.pipe(10.95,0,eave-0.15,0xe8e5dc);s.pipe(0.35,0,eave-0.5,0x2a2b2e)
        stack(s,0.45,1.6,5.2,10.6,0.8,1);stack(s,8.1,mid+0.3,7.6,10.3,1.25,3)
        // The side gate between the house and the church.
        f.box(-0.62,-0.6,0.95,0.07,-0.4,1.75,cream);for k in [-1.15,-0.12] {f.box(k,-0.6,0.16,0.3,-0.5,1.95,brick)}
        s.done()
        cornerGable(w)
    }
    /// The end of the corner building. Its long side on Nelson Street stays the game's own.
    static func cornerGable(_ w:World) {
        let s=Shell(w,corner,P(159.7,177.69),P(153.84,174.06)), f=s.f, W=s.w, z=0.2
        f.box(W/2,z/2,W,z,-0.7,eave+0.3,brick)
        gable(s,0,W,eave+0.3,9.0,1.6,z)
        let c=W/2+0.1
        for (lo,hi) in [(0.72,2.4),(3.45,5.0)] {s.bay(c,2.7,0.75,lo,hi,stone,3,2,cap:ledge,skirt:lo<1 ? 1.1:0.85,cant:0.7,capRise:0.12)}
        f.box(W/2,z+0.03,W,0.06,-0.7,0.3,stone)
        stack(s,0.5,1.5,6.0,10.7,1.3,3)
        s.done()
    }
    /// Seen only from above: a gabled wing running back from the range.
    static func rear(_ w:World) {
        let k=along*excess, s=Shell(w,wing,P(159.23,198.79)-k,P(164.58,202.11)-k)
        Priestend.wing(s,5.3,7.4,distance(P(159.23,198.79),P(164.4,190.43)),brick,tile,boards:ledge,over:0.1)
        lights(s,s.w/2,2,3.4,4.6);lights(s,s.w/2,3,0.9,2.2)
        s.done()
    }
}

/// Three garden shrubs of the game that stood on what is now paving.
enum TudorShrubs {
    static let gone=[P(165.29,179.34),P(166.29,179.35),P(170.25,182.41)]
    static func at(_ p:P)->Bool {gone.contains{distance($0,p)<0.3}}
}
