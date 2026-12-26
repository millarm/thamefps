import Foundation
import simd

/// One clockwise footprint edge and the paving between it and the street.
struct Garage:Decodable {
    let a,b:P, bays:Int, apron:[[P]]
    var u:P {normalize(b-a)}
    var n:P {P(-u.y,u.x)}
    var pitch:Double {distance(a,b)/Double(bays)}
    func centre(_ j:Int)->P {a+u*((Double(j)+0.5)*pitch)}
    static let paving=0.047
}

extension World {
    func garage(_ plan:Garage,_ b:Building,_ m:Batch,_ height:Double) {
        let ground=m.offset
        defer {m.offset=ground}
        let row=plan.bays>3
        let brick=row ? 0xb06548:b.id<600000000 ? 0x9f4f37:0xb17151
        let dark=0x302f2c, cap=0x504b45
        roofs[b.id]!.draw(m,height,0x514f57,brick)
        for (a,c) in edges(b.points) {
            let f=Front(m,(a+c)/2,normalize(c-a))
            m.wall(a,c,-0.65,height,brick)
            f.box(0,0,distance(a,c)+0.065,0.158,height-0.123,height+0.019,cap)
        }
        m.offset=0
        for tri in plan.apron {
            let lo=PKey(floor(tri.reduce(tri[0],simd_min)/8))
            let hi=PKey(floor(tri.reduce(tri[0],simd_max)/8))
            for x in lo.x...hi.x {for y in lo.y...hi.y {
                streetGrid[PKey(x,y),default:[]].append((tri,Garage.paving,.asphalt))
            }}
            surface([tri[0],tri[2],tri[1]],Garage.paving,row ? 0x645f5a:0x867c70)
        }
        let length=distance(plan.a,plan.b)
        let face=Front(m,plan.a,plan.u)
        m.offset=ground
        face.box(length/2,0.122,length+0.158,0.13,height-0.102,height+0.025,dark)
        face.box(length/2,0.186,length+0.164,0.028,height-0.048,height-0.013,0x686663)
        for x in [0.105,length-0.105] {
            let bottom=survey.height(face.point(x,0))-ground
            face.box(x,0.101,0.078,0.092,bottom,height-0.09,dark)
            for y in [bottom+0.25,height-0.39] {
                face.box(x,0.1,0.106,0.116,y,y+0.041,cap)
            }
        }
        // The council photographs show different coloured painted doors.
        // Panel type, hardware and the sequence of finishes are estimates.
        let colours=[0x475465,0x6a8495,0xb5b6ab,0x37534c,0x64413b,0x4c6066,0xcac6b8,0x364761]
        for j in 0..<plan.bays {
            let p=plan.centre(j), seed=b.id+j*5
            let f=Front(m,p,plan.u), w=min(2.62,plan.pitch-0.42)
            let base=survey.height(p)-ground+0.055
            let head=min(height-0.177,base+2.055)
            let paint=colours[seed%colours.count], trim=seed%3==0 ? 0xbfb9a9:0xe1dbcb
            let rim=0x262524
            // The broad shutter is metal for shot traces. The masonry on
            // either side retains the ordinary building footprint response.
            parkMesh(p,plan.u,material:.metal) { door in
                door.panel(0,0.043,w,0.055,head+ground-survey.height(p),paint)
            }
            m.offset=ground
            f.panel(0,0.028,w+0.123,base-0.19,head+0.06,rim)
            f.box(0,0.076,w+0.337,0.184,head+0.052,head+0.151,0x8c7d6e)
            f.box(0,0.086,w+0.174,0.147,head-0.018,head+0.056,trim)
            f.box(0,0.097,w+0.13,0.232,base-0.12,base+0.023,0x807566)
            for side in [-1.0,1.0] {
                f.box(side*(w/2+0.052),0.081,0.081,0.116,base-0.065,head,trim)
                f.box(side*(w/2-0.019),0.054,0.036,0.026,base,head,paint)
            }
            // Folded steel returns and lock furniture use the same local
            // visibility range as window joinery on neighbouring homes.
            let key=PKey(floor(p/32))
            if joinery[key]==nil {joinery[key]=Batch()}
            let fine=joinery[key]!
            fine.offset=ground
            let detail=Front(fine,p-(P(key)*32+16),plan.u)
            let vertical=row && seed%3 != 1
            let count=vertical ? 16:9
            let low=base+0.057, high=head-0.061
            for k in 1..<count {
                let t=Double(k)/Double(count)
                let x=(w-0.103)*(t-0.5), y=low+(high-low)*t
                func edge(_ end:Double,_ d:Double,_ z:Double)->V {
                    vertical ? v(detail.point(x+d,z),end<0 ? low:high):
                        v(detail.point(end*(w/2-0.058),z),y+d)
                }
                for side in [-1.0,1.0] {
                    fine.quad(edge(-1,side*0.019,0.044),edge(1,side*0.019,0.044),
                              edge(1,side*0.006,0.06),edge(-1,side*0.006,0.06),paint)
                }
                fine.quad(edge(-1,-0.006,0.06),edge(1,-0.006,0.06),
                          edge(1,0.006,0.06),edge(-1,0.006,0.06),paint)
            }
            detail.box(0,0.062,w-0.07,0.036,base+0.039,base+0.091,cap)
            detail.box(0,0.077,0.108,0.042,base+0.813,base+0.965,rim)
            detail.circle(0,0.103,base+0.856,0.026,0xb9b6aa)
            detail.panel(0,0.107,0.007,base+0.843,base+0.868,rim)
            detail.box(0,0.128,0.039,0.08,base+0.902,base+0.94,dark)
            detail.box(0,0.171,0.183,0.045,base+0.9,base+0.935,0x242528)
            detail.box(0,0.178,0.169,0.032,base+0.932,base+0.941,0x95948c)
            fine.offset=0
        }
    }
}

func checkGarages() {
    var count=0, area=0.0
    for (id,g) in world.garages where !LocalStreets.drawn.contains(id) {
        let b=(world.town.buildings+world.survey.buildings).first{$0.id==id}!
        precondition(b.points.contains(g.a) && b.points.contains(g.b))
        for tri in g.apron {
            let a=tri[1]-tri[0],b=tri[2]-tri[0]
            let size=(a.x*b.y-a.y*b.x)*0.5
            precondition(size>0)
            area+=size
            let mid=(tri[0]+tri[1]+tri[2])/3
            precondition(world.streetLayer(mid).1 != nil && abs(world.streetRise(mid)-Garage.paving)<0.05)
        }
        for j in 0..<g.bays {
            let p=g.centre(j)
            precondition(!world.clear(p-g.n*0.04) && world.clear(p+g.n*0.49),"Garage clearance \(id) bay \(j)")
            let eye=world.survey.point(p,1.39)
            let hit=world.contact(eye+v(g.n*0.6,0),eye-v(g.n*0.2,0))!
            precondition(hit.material == .metal && distance(hit.point,eye+v(g.n*0.043,0))<0.001)
            count+=1
        }
    }
    precondition(world.garages.count==28 && count==87)
    for i in 0...100 {
        let p=P(263.24,-459.34)+P(17.10,12.56)*(Double(i)/100)
        precondition(world.clear(p) && world.footing(p) == .asphalt)
    }
    print("Validated \(count) garage shutters, \(area) m² of aprons and the Ireton Court lane")
}
