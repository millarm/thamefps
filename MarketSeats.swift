import simd
import Foundation

/// Local frame on the curved apron opposite the jeweller. Only the first
/// seat and the litter bin have individual nodes in the map extract.
enum MarketSeats {
    static let first=P(19.56,-1.07), bin=P(20.32,-2.95)
    static let stand=Bazaar.at(1.02,5.33)
    static let sign=Bazaar.at(3.47,6.03)
    // Face drivers looking back up the one-way cobbled section.
    static let face=normalize(P(18.9,5.4)-P(27.62,5.42))
    static let tangent=P(face.y,-face.x)
    // OSM 5604270650 and 5604270649. The Town Hall apron is separate
    // from the two seats in the curved return by the jeweller.
    static let hallSeat=P(-14.29,-16.38), hallBin=P(-12.63,-17.63)
    static let hallSigns=[P(-15.8,-14.5),P(-21.4,-8.0)]
    static let seats=[(hallSeat,-Hall.across),(first,normalize(Bazaar.u+Bazaar.n*0.39)),
                      (Bazaar.at(2.175,6.12),normalize(Bazaar.u-Bazaar.n*0.53))]
    static let arm=0.559
    static let iron=0x202129

    static func check(_ world:World) {
        for (c,u) in seats {
            let n=P(-u.y,u.x)
            let base=world.survey.height(c)+world.streetRise(c)
            precondition(!world.clear(c) && world.clear(c+n*0.77))
            for s in [-1.0,1.0] {
                let p=c+u*(0.78*s)
                precondition(!world.clear(p))
                let hit=world.contact(v(p,base+0.78),v(p,base+0.2))!
                precondition(hit.material == .wood && abs(hit.point.y-base-0.479)<0.002)
                // Shoot through each open loop along the length of the seat.
                precondition(world.unobstructed(v(p-u*0.085,base+0.326),v(p+u*0.085,base+0.326)))
                precondition(world.contact(v(p-n*0.23,base+0.16),v(p+n*0.23,base+0.16))?.material == .metal)
            }
            for h in [0.255,0.74] {
                let q=c+u*0.31
                precondition(world.unobstructed(v(q-n*0.34,base+h),v(q+n*0.34,base+h)))
            }
        }
        for (p,r) in [(stand,0.042),(bin,0.261)] {
            let y=world.survey.height(p)+world.streetRise(p)+0.54
            let hit=world.contact(v(p+Bazaar.n*0.51,y),v(p,y))!
            precondition(abs(distance(P(hit.point.x,hit.point.z),p)-r)<0.007 && !world.clear(p))
        }
        let base=world.walkingHeight(hallBin)
        precondition(!world.clear(hallBin))
        let rim=world.contact(v(hallBin-Hall.along*0.52,base+0.48),v(hallBin,base+0.48))
        precondition(rim?.material == .metal)
        for p in hallSigns {
            let y=world.survey.height(p)+world.streetRise(p)
            precondition(!world.clear(p))
            let q=p+Hall.across*0.21
            precondition(world.contact(v(q-Hall.along*0.5,y+2.49),v(q,y+2.49))?.material == .metal)
            precondition(world.unobstructed(v(q-Hall.along*0.5,y+2.1),v(q,y+2.1)))
        }
        let ground=world.survey.height(sign)+world.streetRise(sign)
        precondition(!world.clear(sign) && world.streetRise(sign)==0.161)
        for dx in [-0.235,0.235] {
            let p=sign+tangent*dx
            let hit=world.contact(v(p+face*0.52,ground+2.49),v(p-face*0.18,ground+2.49))!
            precondition(abs(dot(P(hit.point.x,hit.point.z)-p,face)-0.115)<0.002)
            precondition(world.unobstructed(v(p+face*0.52,ground+2.17),v(p-face*0.18,ground+2.17)))
        }
        print("Validated Buttermarket sign face and open space underneath")
        print("Validated three cast seats, open ironwork, basket stand, bins and Town Hall signs")
    }
}

extension World {
    func marketSeats() {
        let u=Bazaar.u
        for (p,dir) in MarketSeats.seats {
            barrier(p-dir*0.81,p+dir*0.81,0.217)
            parkMesh(p,dir,material:.metal) { f in
                f.m.offset+=streetRise(p)
                f.castSeat()
            }
        }
        for (p,dir) in [(MarketSeats.sign,MarketSeats.tangent)]+MarketSeats.hallSigns.map({($0,-Hall.across)}) {
            barrier(p,p,0.093)
            parkMesh(p,dir,material:.metal) { f in
                f.m.offset+=streetRise(p)
                f.noEntry()
            }
        }
        for (p,dir) in [(MarketSeats.bin,u),(MarketSeats.hallBin,-Hall.across)] {
            barrier(p-dir*0.105,p+dir*0.105,0.275)
            parkMesh(p,dir,material:.metal) { f in
                f.m.offset+=streetRise(p)
                f.litterBin()
            }
        }
        let stand=MarketSeats.stand
        barrier(stand,stand,0.092)
        parkMesh(stand,u,material:.metal) { f in
            f.m.offset+=streetRise(stand)
            f.flowerStand()
        }
        // Soft leaves and petals transmit shots. Keep them out of the
        // spatial contact index, while retaining the iron and basket bowls.
        let m=tile(stand)
        m.offset=survey.height(stand)+streetRise(stand)
        let f=Front(m,stand,u)
        for s in [-1.0,1.0] {f.petunias(s)}
        m.offset=0
    }
}

private extension Front {
    func noEntry() {
        let zinc=0x9ca5a5,edge=0x626765
        rod(pos(0,0,-0.05),pos(0,0,0.381),0.085,zinc,12)
        rod(pos(0,0,0.37),pos(0,0,0.45),0.071,0x939c9e,12)
        rod(pos(0,0,0.43),pos(0,0,2.994),0.051,zinc,12)
        for h in [2.302,2.631] {
            box(0,0.061,0.411,0.04,h,h+0.047,edge)
            rod(pos(0,0,h),pos(0,0,h+0.041),0.062,0x606465,12)
        }
        rod(pos(0,0.077,2.49),pos(0,0.108,2.49),0.319,edge,40)
        circle(0,0.11,2.49,0.316,0xedece2)
        circle(0,0.112,2.49,0.305,0xb72533)
        panel(0,0.115,0.493,2.431,2.549,0xf5f2e9)
        box(0,0.122,0.113,0.383,2.889,2.962,edge)
        box(0,0.258,0.332,0.24,2.937,2.999,0x909491)
        box(0,0.262,0.292,0.189,2.924,2.939,0xefe9d9)
        rod(pos(0,0,2.975),pos(0,0,3.027),0.062,edge)
    }

}

extension Front {
    func castSeat() {
        let black=MarketSeats.iron
        let wood=[0x978275,0x948378,0xa59384,0x89796d,0x99877b]
        for j in -2...2 {
            let z=Double(j)*0.084,h=0.479-0.007*Double(j*j)
            m.timber=(pos(0,z,h),v(u,0))
            box(0,z,1.804,0.078,h-0.043,h,wood[j+2])
            m.timber=nil
        }
        box(0,0,1.558,0.042,0.055,0.097,black)
        box(0,0,0.018,0.018,0.096,0.437,black)
        for s in [-1.0,1.0] {
            let x=s*0.78
            box(x,0,0.069,0.392,-0.03,0.035,black)
            box(x,0,0.063,0.072,0.025,0.247,black)
            for k in [-1.0,1.0] {
                rod(pos(x,k*0.139,0.027),pos(x,0,0.1),0.026,black)
                rod(pos(x,k*0.156,0.033),pos(x,k*0.156,0.043),0.012,0x605e59)
            }
            func ring(_ j:Int)->V {
                let a=Double(j)*Double.pi/10
                return pos(x,cos(a)*0.083,0.326+sin(a)*0.087)
            }
            for j in 0..<20 {rod(ring(j),ring(j+1),0.019,black,6)}
            for end in [0.78,0.917] {
                func arch(_ j:Int)->V {
                    let a=Double(j)*Double.pi/12
                    return pos(s*end,0.215*cos(a),(end>0.8 ? 0.428:0.381)+0.042*sin(a))
                }
                for j in 0..<12 {rod(arch(j),arch(j+1),0.023,black)}
            }
        }
    }

    func litterBin() {
        let paint=0x303136, rim=0x948c76
        box(0,0,0.492,0.49,-0.015,0.126,paint)
        box(0,0,0.522,0.522,0.105,0.786,paint)
        for h in [0.122,0.159,0.71,0.764,0.934] {
            box(0,0,0.537,0.537,h,h+0.012,rim)
        }
        box(0,0,0.48,0.185,0.781,0.948,0x111217)
        for s in [-1.0,1.0] {
            box(s*0.229,0,0.062,0.513,0.783,0.951,paint)
            let f=Front(m,origin,s*u)
            f.sign("LITTER",0.349,0.068,0.267,0.644,0xe6dec6)
            f.circle(0,0.263,0.434,0.019,0x18181a)
        }
        box(0,0,0.552,0.552,0.949,0.986,paint)
        box(0,0,0.505,0.51,0.985,1.007,paint)
    }

}

private extension Front {
    func flowerStand() {
        let ink=0x1d1c26
        for (r,lo,hi) in [(0.092,-0.036,0.154),(0.077,0.154,0.41),(0.042,0.4,3.32),
                          (0.09,0.292,0.331),(0.082,0.405,0.443),(0.071,3.28,3.35)] {
            rod(pos(0,0,lo),pos(0,0,hi),r,ink,12)
        }
        for s in [-1.0,1.0] {
            func crown(_ j:Int)->V {
                let a=Double(j)*Double.pi/16
                return pos(s*(0.13+(MarketSeats.arm-0.13)*0.5*(1-cos(a))),0,3.083+0.25*sin(a))
            }
            for j in 0..<16 {rod(crown(j),crown(j+1),0.02,ink)}
            rod(crown(0),pos(s*0.13,0,2.77),0.02,ink)
            for y in [2.91,3.13] {rod(pos(0,0,y),pos(s*0.147,0,y),0.017,ink)}
            let x=s*MarketSeats.arm
            hangingBowl(crown(16),x,0,2.72)
        }
    }
}

extension Front {
    func hangingBowl(_ hook:V,_ x:Double,_ z:Double,_ h:Double) {
        let ink=0x1d1c26
        for j in 0..<3 {
            let t=Double(j)*2*Double.pi/3
            rod(hook,pos(x+0.253*cos(t),z+0.253*sin(t),h+0.001),0.005,ink,4)
        }
        func bowl(_ i:Int,_ r:Double,_ rise:Double)->V {
            let t=Double(i)*Double.pi/10
            return pos(x+r*cos(t),z+r*sin(t),h+rise)
        }
        for j in 0..<20 {
            let a=bowl(j,0.142,-0.174),b=bowl(j+1,0.142,-0.174)
            m.quad(a,b,bowl(j+1,0.267,0.004),bowl(j,0.267,0.004),ink)
            m.tri(a,b,pos(x,z,h-0.174),ink)
            m.tri(bowl(j,0.267,0.004),bowl(j+1,0.267,0.004),pos(x,z,h+0.004),0x43332a)
        }
    }

    func petunias(_ side:Double) {
        petunias(at:pos(side*MarketSeats.arm,0,2.72),seed:side<0 ? 451:871,
                 whiteFraction:side<0 ? 0.52:0.25)
    }

    func petunias(at base:V,seed initial:UInt32,whiteFraction:Double,stems:Int=82,scale:Double=1) {
        var seed=initial
        func sample()->Double {
            seed=1664525 &* seed &+ 1013904223
            return Double(seed)/4294967296
        }
        let up=V(0,1,0)
        let leaves=[0x3e5724,0x597335,0x324922,0x789244,0x47632e]
        let pink=[0xdb227c,0xc80d67,0xed4597,0x96225f]
        let white=[0xfff9df,0xe9e9dc,0xfffcfa,0xe8c5ed]
        func bloom(_ centre:V,_ axis:V,_ pale:Bool) {
            let right=normalize(cross(axis,up)),top=cross(right,axis)
            let r=(0.026+0.023*sample())*scale, phase=sample()*6
            let ink=(pale ? white:pink)[Int(4*sample())]
            let throat=pale ? 0xb59537:0x620d3c
            for i in 0..<5 {
                let t=Double(i)*2*Double.pi/5+phase
                let d=right*cos(t)+top*sin(t),w=right*sin(t)-top*cos(t)
                let middle=centre+d*r*0.42
                let l=middle-w*r*0.29,h=middle+w*r*0.29
                let tip=centre+d*r+axis*r*0.24
                m.tri(l,centre-axis*r*0.33,h,throat)
                let a=tip+w*r*0.48-d*r*0.12,b=tip-w*r*0.48-d*r*0.12
                m.quad(l,h,a,b,ink)
                m.tri(a,tip+axis*r*0.08,b,ink)
            }
        }
        for i in 0..<stems {
            let t=Double(i)*2.39996+0.25*sample()
            let d=v(u*cos(t)+n*sin(t),0),w=cross(d,up)
            let length=0.073+0.313*sample()
            let drop=i<stems*5/7, reach=drop ? 0.276+0.096*sample():0.24*sample()
            let pale=sample()<whiteFraction
            var last=base+d*((drop ? 0.208:0.01)*scale)
            for k in 1...7 {
                let t=Double(k)/7
                let radius=drop ? 0.214+(reach-0.214)*sin(t*2.08):t*reach
                let h=drop ? 0.085*sin(t*4.2)-length*t*t : (0.25-reach*0.41)*t
                let centre=base+d*(radius*scale)+w*(sample()-0.5)*0.073*scale+up*(h*scale)
                let stem=w*(0.006*scale)
                m.quad(last-stem,last+stem,centre+stem,centre-stem,0x394327)
                // Paired leaves fan off a thin stem. Fold each blade along
                // its midrib to give it a lit and a shaded face.
                for side in [-1.0,1.0] {
                    let tip=centre+(w*side*(0.039+0.054*sample())+d*0.045+up*(sample()-0.57)*0.103)*scale
                    let mid=(centre+tip)*0.5+d*(0.023*scale)
                    let width=(up*(0.016+0.024*sample())+w*0.008)*scale
                    let ink=leaves[Int(5*sample())]
                    m.tri(centre,mid+width,tip,ink)
                    m.tri(centre,tip,mid-width,ink)
                }
                if k>=2 && sample()<0.65 {
                    let axis=normalize(d+w*(sample()-0.5)+up*(drop ? 0.49-t:1.75))
                    let bud=centre+axis*((0.05+0.024*sample())*scale)
                    let stalk=w*(0.003*scale)
                    m.quad(centre-stalk,centre+stalk,bud+stalk,bud-stalk,0x405523)
                    bloom(bud,axis,pale)
                }
                last=centre
            }
        }
    }
}
