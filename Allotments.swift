import Foundation
import simd

/// Allotments south of the Phoenix Trail (OSM way 40409842). allotments.py
/// measures the sheds, plots, planting and hedges from the 1 m survey. x runs
/// along the northern edge and d away from it.
struct Allotments: Decodable {
    let hedge,sheds,canes,crops:[[Double]], beds:[[P]]
    static let origin=P(-31.57,619.99), u=normalize(P(220.67,46.60)), w=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+u*x+w*d}
    static let local:Allotments = {
        let url=Bundle.main.url(forResource:"allotments",withExtension:"json")!
        return try! JSONDecoder().decode(Allotments.self,from:Data(contentsOf:url))
    }()
    /// Sheds by 20 m square, for walking.
    private static let index:[PKey:[[Double]]] = {
        var grid=[PKey:[[Double]]]()
        for s in local.sheds {
            let keys=Set([-2.2,2.2].flatMap{x in [-2.2,2.2].map{d in PKey(floor(at(s[0]+x,s[1]+d)/20))}})
            for k in keys {grid[k,default:[]].append(s)}
        }
        return grid
    }()
    static func blocks(_ p:P)->Bool {
        for s in index[PKey(floor(p/20))] ?? [] {
            let q=P(dot(p-origin,u)-s[0],dot(p-origin,w)-s[1])
            if abs(q.x)<s[2]/2+0.34 && abs(q.y)<s[3]/2+0.34 {return true}
        }
        return false
    }
    /// The survey records a return at table height 2 m east of each mapped node.
    static let tables=[P(-264.95,58.36),P(-263.75,54.39),P(-421.56,57.88)]
    static let fitness=[P(355.14,-571.36),P(340.5,-578.37),P(357.68,-566.94),P(348.46,-580.6),P(352.57,-575.71)]

    static func check(_ world:World) throws {
        for s in local.sheds {
            let p=at(s[0],s[1])
            precondition(blocks(p) && (!inside(p,world.town.boundary) || !world.clear(p)),"Open shed at \(p)")
            let ground=world.survey.height(p)
            let hit=world.contact(v(p,ground+8),v(p,ground+0.3))
            precondition(hit != nil && abs(hit!.point.y-ground-s[4])<0.25,"Shed roof \(s) \(String(describing:hit))")
        }
        for p in tables {
            let hit=world.contact(v(p,world.survey.height(p)+1.2),v(p,world.survey.height(p)+0.2))
            precondition(!world.clear(p) && hit?.material == .wood,"Picnic table at \(p)")
        }
        for p in fitness {precondition(!world.clear(p),"Fitness station at \(p)")}
        precondition(world.clear(at(60,20.7)),"Allotment path")
        print("Validated allotments: \(local.sheds.count) sheds, \(local.beds.count) plots, \(local.crops.count) plant groups, three picnic tables and five fitness stations")
    }
}

extension World {
    func allotments() {
        let a=Allotments.local
        var random=RandomStream(state:40409842)
        let soils=[0x5d4a35,0x665139,0x54432f,0x6d583e,0x5a4b38]
        for (i,bed) in a.beds.enumerated() {
            // A share of plots left fallow is an assumption.
            if i%7==3 {continue}
            let plan=bed.map{Allotments.at($0.x,$0.y)}
            surface(plan,0.022,soils[i%5])
            // Low rows between the taller planting. Their layout is estimated.
            let lo=bed.reduce(bed[0],simd_min), hi=bed.reduce(bed[0],simd_max)
            if i%4==3 || (hi-lo).min()<3 {continue}
            let across=hi.x-lo.x>hi.y-lo.y, green=[0x6d8a3c,0x557a35,0x7d9250,0x4f6f3a][Int(random.next()*4)%4]
            let from=across ? lo.x:lo.y, to=across ? hi.x:hi.y
            for t in stride(from:from+0.7,to:to-0.5,by:random.next()<0.5 ? 1.1:1.6) where random.next()<0.72 {
                let s=(across ? lo.y:lo.x)+0.5+random.next(), e=(across ? hi.y:hi.x)-0.5-random.next()
                func p(_ along:Double,_ side:Double)->P {across ? P(t+side,along):P(along,t+side)}
                let count=max(1,Int((e-s)/0.55)), step=(e-s)/Double(count)
                for k in 0..<count where random.next()<0.86 {
                    let c=p(s+(Double(k)+0.5)*step,(random.next()-0.5)*0.08)
                    guard inside(Allotments.at(c.x,c.y),plan) else {continue}
                    plant(c,0.1+random.next()*0.11,0.2,4,green,&random)
                }
            }
        }
        for c in a.crops {plant(P(c[0],c[1]),c[2],0.42,9,[0x5b7d38,0x6f8f42,0x46683a,0x86934b][Int(random.next()*4)%4],&random)}
        for c in a.canes {
            // Bean canes tied at the top.
            let p=Allotments.at(c[0],c[1])
            parkMesh(p,Allotments.u,material:.wood) {f in
                for i in 0..<6 {
                    let t=Double(i)*Double.pi/3, q=P(cos(t),sin(t))*0.48
                    f.rod(f.pos(q.x,q.y,-0.05),f.pos(-q.x*0.12,-q.y*0.12,c[2]),0.013,0xa58a58,4)
                }
            }
            plant(P(c[0],c[1]),c[2]*0.72,0.4,12,0x55783a,&random)
        }
        for (i,s) in a.sheds.enumerated() {shed(s,i)}
        for (i,p) in Allotments.tables.enumerated() {picnicTable(p,i==2 ? P(1,0):Allotments.u)}
        for (i,p) in Allotments.fitness.enumerated() {fitnessStation(p,i)}
    }

    /// Splayed leaves. The material draws both faces. Seedlings go with the
    /// shop joinery, which is hidden beyond 81 m.
    private func plant(_ c:P,_ height:Double,_ spread:Double,_ leaves:Int,_ tint:Int,_ random:inout RandomStream) {
        let p=Allotments.at(c.x,c.y), turn=random.next()*6.3
        let key=PKey(floor(p/32)), low=height<0.24
        if low && joinery[key]==nil {joinery[key]=Batch()}
        let m=low ? joinery[key]!:tile(p)
        // Joinery is held relative to the middle of its 32 m cell. The height
        // is already in the root, so drop any offset left by a house front.
        if low {m.offset=0}
        let root=survey.point(p,0.01)-(low ? v(P(key)*32+16,0):.zero)
        for i in 0..<leaves {
            let t=turn+Double(i)*2.4, dir=P(cos(t),sin(t)), side=P(-dir.y,dir.x)
            let r=spread*(0.55+random.next()*0.5), h=height*(0.6+random.next()*0.4), wide=0.09+height*0.13
            let tip=root+v(dir*r,h), a=root+v(dir*r*0.45+side*wide,h*0.6), b=root+v(dir*r*0.45-side*wide,h*0.6)
            m.tri(root,a,tip,tint);m.tri(root,tip,b,tint)
        }
    }

    /// Timber shed with a felt roof along its longer side.
    private func shed(_ s:[Double],_ i:Int) {
        let long=s[2]>=s[3], wide=max(s[2],s[3]), deep=min(s[2],s[3]), top=s[4]
        let wood=[0x7b5d42,0x8b7357,0x5f6d50,0x6b513b,0x94805f][i%5], felt=[0x4b4d4c,0x55504a,0x3f4746][i%3]
        parkMesh(Allotments.at(s[0],s[1]),long ? Allotments.u:Allotments.w,material:.wood) {f in
            let eave=top-min(0.5,deep*0.2), x=wide/2, z=deep/2
            for (a,b) in [(P(-x,z),P(x,z)),(P(x,z),P(x,-z)),(P(x,-z),P(-x,-z)),(P(-x,-z),P(-x,z))] {
                f.m.wall(f.point(a.x,a.y),f.point(b.x,b.y),-0.2,eave,wood)
            }
            for e in [-1.0,1.0] {
                let a=f.pos(e*x,-z,eave),b=f.pos(e*x,z,eave),c=f.pos(e*x,0,top-0.03)
                if e>0 {f.m.tri(b,a,c,wood)} else {f.m.tri(a,b,c,wood)}
            }
            for t in stride(from:-x+0.18,to:x,by:0.24) {f.box(t,z+0.004,0.012,0.012,-0.1,eave,0x4a3a2b)}
            let door=x>0.9 ? -x+0.58:0.0
            f.box(door,z+0.02,0.72,0.03,0,min(1.78,eave-0.06),i%3==0 ? 0x56674f:0x6d5139)
            f.box(door+0.27,z+0.05,0.03,0.04,0.86,1.02,0x2c2d2c)
            f.m.contactFinish(.glass)
            if x>0.95 {f.panel(x-0.5,z+0.022,0.52,1.02,min(1.5,eave-0.12),0x35454d)}
            f.m.contactFinish(.stone)
            for e in [-1.0,1.0] {
                let o=0.1, drop=(top-eave)/z*o
                let a=f.pos(-x-o,e*(z+o),eave-drop),b=f.pos(x+o,e*(z+o),eave-drop),c=f.pos(x+o,0,top),d=f.pos(-x-o,0,top)
                if e>0 {f.m.quad(a,b,c,d,felt);f.m.quad(d,c,b,a,wood)} else {f.m.quad(d,c,b,a,felt);f.m.quad(a,b,c,d,wood)}
            }
        }
    }

    /// A-frame table with fixed benches. Direction and pattern are estimated.
    private func picnicTable(_ p:P,_ axis:P) {
        parkMesh(p,axis,material:.wood) {f in
            for i in 0..<5 {f.box(0,-0.3+Double(i)*0.15,1.8,0.138,0.7,0.74,0x8a6a4a)}
            for s in [-1.0,1.0] {
                for i in 0..<2 {f.box(0,s*(0.62+Double(i)*0.145),1.8,0.135,0.41,0.45,0x8a6a4a)}
                for x in [-0.6,0.6] {
                    f.rod(f.pos(x,s*0.68,-0.05),f.pos(x,s*0.2,0.7),0.045,0x75583c,4)
                }
            }
            for x in [-0.6,0.6] {f.box(x,0,0.045,1.5,0.32,0.41,0x75583c)}
        }
        for x in [-0.6,0.0,0.6] {obstacles.append((p+normalize(axis)*x,0.72))}
    }

    /// Low exercise stations. The map gives only a position, so the types are
    /// a representative set: step posts, parallel bars, sit-up bench and beam.
    private func fitnessStation(_ p:P,_ i:Int) {
        let timber=0x80623f, steel=0x7e878a, axis=normalize(P(-0.42,0.91))
        parkMesh(p,axis,material:.wood) {f in
            switch i {
            case 0:
                for (k,h) in [0.25,0.4,0.55,0.4,0.25].enumerated() {f.rod(f.pos(Double(k-2)*0.45,0,-0.2),f.pos(Double(k-2)*0.45,0,h),0.12,timber,10)}
            case 1,4:
                let h=i==1 ? 1.1:0.75
                for z in [-0.27,0.27] {for x in [-0.95,0.95] {f.rod(f.pos(x,z,-0.2),f.pos(x,z,h+0.05),0.055,timber,10)}}
                f.m.contactFinish(.metal)
                for z in [-0.27,0.27] {f.rod(f.pos(-1.05,z,h),f.pos(1.05,z,h),0.021,steel,10)}
            case 2:
                for x in [-0.65,0.65] {f.box(x,0,0.1,0.36,-0.1,0.4,timber)}
                for k in 0..<3 {f.box(0,-0.13+Double(k)*0.13,1.7,0.12,0.4,0.45,timber)}
                f.m.contactFinish(.metal)
                f.rod(f.pos(-0.8,-0.22,0.6),f.pos(-0.8,0.22,0.6),0.025,steel,8)
                for z in [-0.17,0.17] {f.rod(f.pos(-0.8,z,0.42),f.pos(-0.8,z,0.6),0.018,steel,8)}
            default:
                f.box(0,0,2.4,0.14,0.22,0.36,timber)
                for x in [-0.95,0.95] {f.box(x,0,0.14,0.3,-0.1,0.22,timber)}
            }
        }
        for x in [-0.85,-0.3,0.3,0.85] {obstacles.append((p+axis*x,0.3))}
    }
}
