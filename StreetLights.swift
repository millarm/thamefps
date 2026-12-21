import SceneKit
import simd

/// Daylight models. The source is an OSM node for individual posts and
/// a lit way for the estimated rows. The bracket always faces the road.
struct StreetLight:Decodable {
    let source:Int, street:String, p:P, toward:P, height:Double, mapped:Bool
    var n:P {normalize(toward)}
    var u:P {P(n.y,-n.x)}
    var reach:Double {height==6 ? 0.22:height==8 ? 0.82:1.28}
    var lens:Double {reach+0.334}
    func at(_ x:Double,_ z:Double)->P {p+x*u+z*n}

    func install(_ world:World) {
        world.barrier(p,p,0.10)
        world.parkMesh(p,u,material:.metal) {f in
            f.m.offset+=world.streetRise(p)
            let steel=0x8a928e, joint=0x606967, body=0x424e52
            let h=height, foot=h==6 ? 0.083:0.105
            func shaft(_ lo:Double,_ hi:Double,_ a:Double,_ b:Double,_ tint:Int) {
                for j in 0..<12 {
                    let t=Double(j)*Double.pi/6, r=t+Double.pi/6
                    f.m.quad(f.pos(a*cos(t),a*sin(t),lo),f.pos(b*cos(t),b*sin(t),hi),
                             f.pos(b*cos(r),b*sin(r),hi),f.pos(a*cos(r),a*sin(r),lo),tint)
                }
            }
            shaft(-0.15,0.13,foot+0.008,foot+0.008,joint)
            shaft(0.13,1.28,foot,foot,steel)
            shaft(1.28,1.37,foot,foot*0.72,0x737e79)
            shaft(1.37,h-0.31,foot*0.72,0.043,steel)
            // Flush access panel, recessed key and yellow identification strip.
            f.box(0,foot-0.003,0.095,0.012,0.32,0.893,0x555f5d)
            f.box(0,foot+0.005,0.088,0.009,0.33,0.883,0x88908b)
            f.box(0,foot+0.012,0.016,0.007,0.812,0.841,0x373f3d)
            f.box(0,foot*0.72,0.071,0.009,1.62,1.738,0xdaba54)
            shaft(h-0.34,h-0.235,0.052,0.052,joint)
            f.rod(f.pos(0,0,h-0.25),f.pos(0,0.115,h-0.072),0.041,steel,10)
            f.rod(f.pos(0,0.107,h-0.077),f.pos(0,reach+0.064,h-0.052),0.037,steel,10)
            f.rod(f.pos(0,reach-0.04,h-0.053),f.pos(0,reach+0.07,h-0.052),0.052,body,10)
            // Cast shell with a chamfered perimeter and a separate diffuser.
            let plan=[P(-0.073,0),P(0.073,0),P(0.161,0.177),P(0.161,0.526),
                      P(0.101,0.604),P(-0.101,0.604),P(-0.161,0.526),P(-0.161,0.177)]
            func shell(_ a:P,_ scale:Double,_ rise:Double)->V {
                f.pos(a.x*scale,lens+(a.y-0.334)*scale,h+rise)
            }
            for (a,b) in edges(plan) {
                f.m.quad(shell(a,1,-0.096),shell(a,1,-0.05),shell(b,1,-0.05),shell(b,1,-0.096),body)
                f.m.quad(shell(a,1,-0.05),shell(a,0.79,0.006),shell(b,0.79,0.006),shell(b,1,-0.05),joint)
                f.m.tri(f.pos(0,lens,h+0.02),shell(b,0.79,0.006),shell(a,0.79,0.006),steel)
                f.m.tri(f.pos(0,lens,h-0.096),shell(a,1,-0.096),shell(b,1,-0.096),body)
            }
            f.box(0,lens+0.03,0.254,0.354,h-0.114,h-0.095,0xb7c1bc)
            for x in [-0.058,0.058] {
                f.box(x,lens+0.03,0.098,0.293,h-0.119,h-0.113,0xe2e1cf)
            }
        }
    }

    static func check(_ world:World) {
        let lights=world.streetLights
        precondition(lights.count==115 && lights.filter{$0.mapped}.count==2)
        for light in lights {
            let base=world.survey.height(light.p)+world.streetRise(light.p)
            func across(_ z:Double,_ y:Double)->Contact? {
                world.contact(v(light.at(-0.24,z),base+y),v(light.at(0.24,z),base+y))
            }
            let clear=world.clear(light.at(0,0.81))
            print("Column",light.source,light.p,"height",light.height,"approach",clear)
            precondition(inside(light.p,world.town.boundary) && !world.clear(light.p))
            precondition(across(0,1.18)?.material == .metal)
            precondition(across(light.lens,light.height-0.065)?.material == .metal)
            precondition(across(light.lens,light.height-0.53)==nil)
        }
    }
}
