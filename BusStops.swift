import SceneKit
import simd

/// The travel axis follows the bus. The reverse side of a stop flag
/// carries the same name so it can also be read on foot from either end.
struct BusStop:Decodable {
    let code,name:String
    let p,source,axis:P
    var u:P {normalize(axis)}
    var inland:P {P(u.y,-u.x)}
    var clinic:Bool {code=="340001619OUT"}
    func at(_ x:Double,_ z:Double)->P {p+x*u+z*inland}

    func install(_ world:World) {
        world.barrier(p,p,0.071)
        let aluminium=0xb7b9b6, steel=0x747e83, dark=0x27323a
        let paper=0xeef1ed, green=0x257254
        world.parkMesh(p,u,material:.metal) {f in
            f.m.offset+=world.streetRise(p)
            f.rod(f.pos(0,0,-0.10),f.pos(0,0,3.051),0.038,aluminium,12)
            f.rod(f.pos(0,0,0),f.pos(0,0,0.124),0.054,steel,12)
            for y in [0.914,1.485,2.682,2.974] {
                f.rod(f.pos(0,0,y),f.pos(0,0,y+0.026),0.045,steel,12)
            }
            // Timetable faces the road. The sheet is illustrative and
            // deliberately gives no departure times or service promises.
            f.box(0,0.077,0.282,0.09,0.856,1.57,0x345348)
            f.box(0,0.124,0.246,0.011,0.88,1.547,paper)
            f.panel(0,0.133,0.222,1.479,1.534,green)
            f.sign("THAME",0.166,0.036,0.137,1.505,paper)
            for i in 0..<12 {
                let y=0.93+Double(i)*0.043
                f.panel(-0.066,0.133,0.067,y,y+0.011,green)
                f.panel(0.044,0.133,i%4==0 ? 0.091:0.122,y,y+0.009,steel)
            }
            f.box(0,0.086,0.296,0.12,1.563,1.583,green)
            let mid=at(0,-0.206)
            Front(f.m,mid,inland).box(0,0,0.365,0.047,2.615,3.038,steel)
            for side in [-1.0,1.0] {
                let face=Front(f.m,mid,inland*side)
                face.panel(0,0.025,0.347,2.626,3.028,paper)
                // Side elevation of a bus with separate glazing and wheels.
                face.box(0,0.03,0.224,0.006,2.944,3.006,dark)
                for j in -2...2 {
                    face.panel(Double(j)*0.042,0.035,0.033,2.97,2.997,paper)
                }
                for x in [-0.073,0.073] {face.circle(x,0.035,2.944,0.014,dark)}
                face.sign("Bus Stop",0.268,0.063,0.033,2.887,dark)
                face.panel(0,0.03,0.342,2.777,2.843,0x38945e)
                face.sign(name,0.321,0.043,0.035,2.809,0xffffff)
                face.sign("Thame",0.205,0.035,0.033,2.727,dark)
                face.panel(0,0.03,0.26,2.672,2.68,green)
            }
        }
        if clinic {installSeat(world)}
    }

    private func installSeat(_ world:World) {
        let c=at(1.58,0.54)
        world.barrier(c-u*0.84,c+u*0.84,0.28)
        world.parkMesh(c,u) {f in
            f.m.offset+=world.streetRise(c)
            for x in [-0.854,0.854] {
                f.box(x,0,0.14,0.465,-0.12,0.38,0x978e7c)
                f.box(x,0,0.14,0.607,0.33,0.49,0xaea490)
                f.box(x,-0.247,0.14,0.136,0.48,0.91,0xaea490)
                f.box(x,-0.106,0.14,0.327,0.45,0.579,0xa49a86)
            }
            f.m.contactFinish(.wood)
            for i in 0..<4 {f.box(0,-0.139+0.111*Double(i),1.69,0.098,0.413,0.471,0x998267)}
            for i in 0..<2 {
                let y=0.611+Double(i)*0.151
                f.box(0,-0.236,1.65,0.06,y,y+0.125,0x998267)
            }
        }
    }

    static func check(_ world:World) {
        let stops=world.busStops
        precondition(stops.count==31 && Set(stops.map(\.code)).count==31)
        for s in stops {
            let y=world.survey.height(s.p)+world.streetRise(s.p)
            let clear=world.clear(s.at(0,0.78))
            print("Stop marker",s.code,s.name,s.p,"approach",clear,"rise",world.streetRise(s.p))
            precondition(inside(s.p,world.town.boundary) && distance(s.source,s.p)<8.1)
            // North Street has its own paving, 8 mm higher.
            precondition(clear && !world.clear(s.p) && abs(world.streetRise(s.p)-Streets.raised)<0.01)
            func across(_ z:Double,_ h:Double)->Contact? {
                world.contact(v(s.at(-0.38,z),y+h),v(s.at(0.38,z),y+h))
            }
            precondition(across(0,2.1)?.material == .metal)
            precondition(across(-0.215,2.76)?.material == .metal)
            precondition(across(-0.215,2.33)==nil)
            precondition(across(-0.087,1.21)?.material == .metal)
            if s.clinic {
                let c=s.at(1.58,0.54)
                let seat=world.contact(world.survey.point(c,1),world.survey.point(c,0))
                precondition(!world.clear(c) && seat?.material == .wood)
            }
        }
    }
}

extension World {
    /// White casements on the street gables, with the downpipes between
    /// the wings. Pane spacing and joinery are inferred from the 2018 view.
    func clinicFront(_ f:Front,_ width:Double) {
        let cream=0xf1eddf, edge=0x9b9b8c
        f.box(0,0.055,width,0.145,2.88,3.015,0x645b52)
        let count=width>14 ? 6:4
        for i in 0..<count {
            let x=(Double(i)+0.5)*width/Double(count)-width/2
            let w=i%3==0 ? 1.65:1.13
            f.box(x,0.032,w+0.12,0.082,0.825,2.302,0x613d30)
            f.box(x,0.079,w,0.056,0.85,2.27,cream)
            f.panel(x,0.111,w-0.108,0.921,2.195,0x41494b)
            f.panel(x,0.114,w-0.108,1.755,2.195,0x526265)
            f.box(x,0.11,w+0.13,0.164,0.781,0.865,edge)
            f.box(x,0.118,w-0.08,0.04,1.731,1.769,cream)
            let panes=w>1.5 ? 3:2
            for j in 1..<panes {
                let centre=x+w*(Double(j)/Double(panes)-0.5)
                f.box(centre,0.118,0.04,0.036,0.89,2.245,cream)
            }
        }
        for s in [-1.0,1.0] {
            let x=s*(width/2-0.162)
            f.rod(f.pos(x,0.083,-0.25),f.pos(x,0.083,2.94),0.052,edge,10)
            for y in [0.26,1.64,2.82] {f.box(x,0.078,0.132,0.135,y,y+0.037,0x736f66)}
        }
    }
}
