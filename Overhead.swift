import Foundation
import simd

/// The mapped wood-pole line through Cuttle Brook and south of Windmill Road.
/// Heights follow the 7 to 8 m first returns at the poles. The crossarms,
/// three conductors and sag are inferred from ordinary 11 kV practice.
enum Overhead {
    static let top=7.9, arm=1.05
    static func axis(_ line:[P],_ i:Int)->P {
        let a=i>0 ? normalize(line[i]-line[i-1]):P.zero
        let b=i+1<line.count ? normalize(line[i+1]-line[i]):P.zero
        let u=a+b
        return length(u)>0.05 ? normalize(u):a
    }
    /// Attachment points of the outer, middle and outer conductor.
    static func side(_ k:Int)->Double {Double(k-1)*arm}
    static func rise(_ k:Int)->Double {k==1 ? top+0.36:top+0.02}
}

extension World {
    func overheadLines() {
        var fitted=Set<P>()
        for line in Outer.local.lines {
            for (i,p) in line.enumerated() where fitted.insert(p).inserted {
                let u=Overhead.axis(line,i)
                if inside(p,town.boundary) {barrier(p,p,0.15)}
                parkMesh(p,P(-u.y,u.x),material:.wood) { f in
                    let bark=0x6f6252
                    // Four short tapered lengths give the pole its slight batter.
                    for j in 0..<4 {
                        let a=Double(j)/4, b=Double(j+1)/4
                        f.rod(f.pos(0,0,a*Overhead.top-0.12),f.pos(0,0,b*Overhead.top),0.145-0.04*(a+b)/2,bark,9)
                    }
                    f.box(0,0,2.4,0.10,Overhead.top-0.34,Overhead.top-0.22,0x5d5348)
                    for s in [-1.0,1.0] {
                        f.rod(f.pos(s*0.72,0.06,Overhead.top-0.30),f.pos(0,0.09,Overhead.top-0.88),0.016,0x6c7072,5)
                    }
                    for k in 0...2 {
                        let x=Overhead.side(k), base=k==1 ? Overhead.top-0.02:Overhead.top-0.22, end=Overhead.rise(k)
                        f.rod(f.pos(x,0,base),f.pos(x,0,end),0.018,0x63686a,5)
                        for t in [0.45,0.72] {
                            let y=base+(end-base)*t
                            f.rod(f.pos(x,0,y-0.035),f.pos(x,0,y+0.035),0.062,0x6d4a3a,8)
                        }
                    }
                    // Danger plate on the approach side.
                    f.box(0,0.145,0.17,0.008,2.62,2.80,0xd9b93a)
                }
            }
            for i in 0..<max(0,line.count-1) {
                let a=line[i],b=line[i+1], span=distance(a,b)
                let ua=Overhead.axis(line,i),ub=Overhead.axis(line,i+1)
                let pieces=max(6,Int(span/7)), sag=min(1.3,span*span*0.00016)
                for k in 0...2 {
                    func wire(_ t:Double)->V {
                        let side=Overhead.side(k)
                        let p=survey.point(a+P(-ua.y,ua.x)*side,Overhead.rise(k))
                        let q=survey.point(b+P(-ub.y,ub.x)*side,Overhead.rise(k))
                        return p+(q-p)*t-V(0,4*sag*t*(1-t),0)
                    }
                    for j in 0..<pieces {
                        let start=wire(Double(j)/Double(pieces)),end=wire(Double(j+1)/Double(pieces))
                        // Store each length with the terrain tile beneath it.
                        Front(tile(P(start.x,start.z)),.zero,P(1,0)).rod(start,end,0.011,0x4b4f50,3)
                    }
                }
            }
        }
    }
}

func checkOverhead() {
    var poles=0
    for line in Outer.local.lines {
        for (i,p) in line.enumerated() where inside(p,world.town.boundary) {
            poles+=1
            precondition(!world.clear(p),"Walk through pole at \(p)")
            let u=Overhead.axis(line,i), y=world.survey.height(p)+1.4
            precondition(world.contact(v(p-u*0.6,y),v(p+u*0.6,y))?.material == .wood)
        }
    }
    precondition(poles>=8)
    print("Validated \(poles) overhead line poles inside the boundary")
}
