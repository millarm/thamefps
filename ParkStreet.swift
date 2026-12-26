import Foundation
import simd

/// Stations along the northeast edge of OS OpenMap Local feature
/// 23CA3869-82D4-4134-9963-B07EE300FE8D. Positive depth faces the park.
enum ParkStreet {
    static let start=P(313.327062,290.007133)
    static let u=normalize(P(415.864723,391.942302)-start), n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {start+u*x+n*d}
    static let first=9300000000
    struct Range:Codable {
        let lo,hi,front,back,eave,peak:Double
        let homes,levels:Int
        let cross:Bool
        init(_ lo:Double,_ hi:Double,_ front:Double,_ back:Double,_ eave:Double,_ peak:Double,
             _ homes:Int,_ levels:Int=2,_ cross:Bool=false) {
            self.lo=lo;self.hi=hi;self.front=front;self.back=back
            self.eave=eave;self.peak=peak;self.homes=homes;self.levels=levels;self.cross=cross
        }
        var plan:[P] {[at(hi,front),at(lo,front),at(lo,back),at(hi,back)]}
        func roof()->Roof {
            var p=plan
            if cross {p.append(p.removeFirst())}
            let ridge=[(p[1]+p[2])/2,(p[0]+p[3])/2]
            return Roof(kind:"gable",base:eave,vertices:p.map{V($0.x,$0.y,0)}+ridge.map{V($0.x,$0.y,peak-eave)},
                        faces:[0,1,4,0,4,5,5,4,2,5,2,3],edges:[0,1,1,4,4,2,2,3,3,5,5,0])
        }
    }
    // Separate changes of ridge direction and height seen in EA returns.
    // The skewed OSM rectangle for No. 82 stays between ranges 6 and 7.
    static let ranges=[
        Range(1.0,15.8,-0.83,7.9,7.49,10.05,3,3),
        Range(16.2,26.8,0.12,10.0,6.53,9.12,2),
        Range(29.35,38.0,-0.78,6.44,5.51,7.72,2),
        Range(38.0,46.6,0.75,13.3,5.85,8.48,1,2,true),
        Range(47.05,63.15,-0.55,6.88,5.54,7.96,4),
        Range(63.15,71.22,-0.67,7.3,7.94,11.86,1),
        Range(71.22,76.05,-1.03,7.26,7.38,10.32,1,3),
        Range(81.17,90.68,-1.00,7.1,7.4,10.22,2,3),
        Range(92.0,102.4,2.1,7.7,5.38,7.37,2),
        Range(105.4,123.85,-0.47,10.28,6.08,9.05,3),
        Range(125.5,132.05,5.96,11.38,5.53,7.53,1),
        Range(132.05,141.12,1.3,8.81,5.7,8.14,2)
    ]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        for (i,r) in ranges.enumerated() {
            let id=first+i
            town.buildings.append(Building(id:id,name:i==5 ? "Hog House":"Park Street",points:r.plan,height:r.eave))
            roofs[id]=r.roof()
        }
        // Two canopy maxima on the new roofs are building returns.
        for i in survey.trees.indices.reversed() {
            let t=survey.trees[i],p=P(t.x,t.y)
            if distance_squared(p,at(70,5))<6000 && ranges.contains(where:{inside(p,$0.plan)}) {
                survey.trees.remove(at:i);survey.radii.remove(at:i);survey.crowns.remove(at:i)
            }
        }
    }
}

extension World {
    /// Short paved forecourts between the existing OS-aligned pavement
    /// and the individual setbacks. Use the same triangles for footsteps.
    func parkStreetPaving() {
        for r in ParkStreet.ranges {
            let front=r.front+0.03
            let a=ParkStreet.at(r.lo,-2.62+0.007*r.lo),b=ParkStreet.at(r.hi,-2.62+0.007*r.hi)
            let c=ParkStreet.at(r.hi,front),d=ParkStreet.at(r.lo,front)
            for t in [[a,b,c],[a,c,d]] {
                let lo=PKey(floor(t.reduce(t[0],simd_min)/8)),hi=PKey(floor(t.reduce(t[0],simd_max)/8))
                for x in lo.x...hi.x {for y in lo.y...hi.y {
                    streetGrid[PKey(x,y),default:[]].append((t,0.137,.stone))
                }}
                surface([t[0],t[2],t[1]],0.137,0x94897b)
            }
        }
    }
    func parkStreet(_ b:Building,_ m:Batch) {
        let i=b.id-ParkStreet.first,r=ParkStreet.ranges[i]
        let hog=i==5, gable=r.cross, w=r.hi-r.lo,span=w/Double(r.homes)
        let f=Front(m,(b.points[0]+b.points[1])/2,-ParkStreet.u)
        let h=r.eave,cream=0xe6dcc6,brick=hog ? 0x9f4f37:[0xa05039,0xad5941,0x964632,0xb57453][i%4]
        let slate=[0x554b45,0x48484b,0x65504a][i%3],iron=0x343233
        let stone=0xd6b777,clay=0x914931
        let probe=residential.register(f,3.55,"park-street/\(i)",depth:1.55)
        let depth=r.back-r.front
        func capture(_ first:Int,_ kind:SurfaceKind) {parkFronts.append(CornerPart(m,first,kind))}
        for (a,c) in edges(b.points) {m.wall(a,c,-1.25,h,brick)}
        roofs[b.id]!.draw(m,h,slate,brick)
        if !gable {
            // Small, overlapping slates on the street slope. Use the
            // continuous structural plane beneath them for shot impacts.
            let slope=hypot(depth/2,r.peak-h)
            let rows=Int(ceil(slope/0.205)),cols=Int(ceil(w/0.31))
            let gauge=slope/Double(rows),step=w/Double(cols)
            let colours=[0x554f49,0x645850,0x675c51,0x534d4a,0x726655,0x5b5751,0x595350]
            func tile(_ x:Double,_ d:Double,_ y:Double)->V {
                f.pos(x,-d*depth/(2*slope),h+d*(r.peak-h)/slope+y)
            }
            for course in 0..<rows {
                let d=Double(course)*gauge
                for j in 0..<(cols+course%2) {
                    let x=(Double(j)-0.5*Double(course%2))*step-w/2
                    let a=max(-w/2,x+0.002),b=min(w/2,x+step-0.002)
                    let k=(course*113+j*79+j*course*3+i*37)%109
                    let lift=0.024+Double(k%8)*0.001
                    let left=tile(a,d,lift),right=tile(b,d,lift)
                    m.quad(left,right,tile(b,d+gauge,0.004),tile(a,d+gauge,0.004),colours[k%colours.count])
                    m.quad(tile(a,d,0),tile(b,d,0),right,left,0x3e3734)
                }
            }
            f.box(0,-depth/2,w+0.09,0.22,r.peak-0.09,r.peak+0.095,0x66544c)
            for z in [0.065,-depth-0.065] {
                f.box(0,z,w,0.16,h-0.145,h+0.018,iron)
                f.box(0,z,w,0.18,h-0.067,h-0.021,0x65564f)
            }
        }
        // A sash sits behind a separate outer frame and stone cill.
        func sash(_ x:Double,_ y:Double,_ width:Double,_ high:Double,_ z:Double=0,_ seed:Int=0) {
            let top=y+high
            f.box(x,z+0.036,width+0.18,0.094,y-0.08,top+0.083,iron)
            f.box(x,z+0.075,width+0.116,0.067,y-0.04,top+0.044,cream)
            f.box(x,z+0.095,width+0.295,0.24,y-0.115,y-0.025,0xe6d9c0)
            windows.add(residential.probes[probe],probe,f,x,width,y,top,seed+i*7,inset:z+0.119)
            parkFronts.append(CornerPart(glassFrom:v(f.point(x-width/2,z+0.119),m.offset+y),
                                        to:v(f.point(x+width/2,z+0.119),m.offset+y),height:high))
            f.box(x,z+0.142,width+0.052,0.045,y+high*0.49,y+high*0.49+0.057,cream)
            if !hog && width>1 {
                for k in [-1.0,1.0] {f.box(x+k*width/6,z+0.137,0.021,0.022,y,top,cream)}
            }
        }
        func door(_ x:Double,_ y:Double,_ z:Double,_ tint:Int) {
            let first=m.vert.count
            f.box(x,z+0.055,1.035,0.14,y-0.14,y+2.18,iron)
            f.box(x,z+0.137,0.91,0.045,y,y+2.08,tint)
            for k in [-0.208,0.208] {for t in [0.19,1.03] {
                f.box(x+k,z+0.168,0.33,0.04,y+t,y+t+0.69,tint)
                f.box(x+k,z+0.191,0.27,0.02,y+t+0.045,y+t+0.65,0x3e3634)
            }}
            capture(first,.wood)
            f.box(x,z+0.21,0.29,0.052,y+0.88,y+0.956,0xb99957)
            f.box(x+0.36,z+0.222,0.064,0.11,y+1.00,y+1.105,0xc3ac78)
            f.box(x,z+0.20,1.25,0.42,y-0.25,y+0.016,0x938672)
            f.arch(x,z+0.145,y+2.16,0.52,0.23,0.15,clay)
        }
        if hog {
            // The projecting two-window bay and the striped pointed heads
            // follow the street photograph on the Hog House particulars.
            let first=m.vert.count
            let bay = -0.91
            f.box(bay,0.34,3.68,0.695,-0.61,7.94,0x964632)
            let l=f.pos(bay-1.84,0.6875,7.94),c=f.pos(bay,0.6875,10.43),right=f.pos(bay+1.84,0.6875,7.94)
            m.tri(l,c,right,brick)
            let run=v(f.n * -3.1,0)
            for end in [l,right] {
                m.quad(end,c,c+run,end+run,slate)
                f.rod(end+v(f.n*0.045,0),c+v(f.n*0.045,0),0.112,iron)
            }
            f.box(bay,0.71,3.9,0.28,1.0,1.15,stone)
            f.box(bay,0.71,3.9,0.29,4.0,4.14,stone)
            for x in [-w/2+0.18,w/2-0.18] {
                for j in 0..<18 {
                    let y=Double(j)*0.425
                    f.box(x,0.061,j%2==0 ? 0.32:0.54,0.154,y,y+0.408,stone)
                }
            }
            for y in [4.19,7.67] {f.box(0,0.08,w,0.22,y-0.076,y+0.054,stone)}
            for (a,b) in [(-w/2,1.51),(2.97,w/2)] {
                f.box((a+b)/2,0.08,b-a,0.22,1.044,1.174,stone)
            }
            capture(first,.stone)
            barrier(f.point(bay-1.84,0.77),f.point(bay+1.84,0.77),0.08)
            func pointed(_ x:Double,_ y:Double,_ z:Double,_ half:Double,_ rise:Double) {
                for side in [-1.0,1.0] {
                    func edge(_ j:Int,_ out:Double)->V {
                        let t=Double(j)/6
                        return f.pos(x+side*(half+out)*(1-t*t),z,y+t*(rise+out))
                    }
                    for j in 0..<6 {
                        m.quad(edge(j,0),edge(j+1,0),edge(j+1,0.19),edge(j,0.19),j%2==0 ? stone:iron)
                    }
                }
            }
            for (j,x) in [bay-0.785,bay+0.785].enumerated() {
                for y in [1.31,4.43] {
                    sash(x,y,1.14,1.97,0.69,j)
                    pointed(x,y+2.09,0.91,0.701,0.42)
                }
            }
            for x in [bay-1.53,bay,bay+1.53] {
                for y in [1.16,4.2] {
                    f.box(x,0.811,0.185,0.245,y,y+2.22,stone)
                    f.box(x,0.81,0.28,0.304,y+2.2,y+2.32,cream)
                }
            }
            sash(bay,7.98,0.95,1.11,0.69,5)
            pointed(bay,9.12,0.88,0.547,0.54)
            sash(2.24,4.44,1.21,1.97,0,6)
            door(2.24,0.22,0,0x742f2a)
            // Dark fanlight within the pointed entry arch.
            for j in 0..<12 {
                let t=Double(j)/12,s=Double(j+1)/12
                m.quad(f.pos(2.24-0.68*(1-t*t),0.17,2.42+t*1.03),
                       f.pos(2.24+0.68*(1-t*t),0.17,2.42+t*1.03),
                       f.pos(2.24+0.68*(1-s*s),0.17,2.42+s*1.03),
                       f.pos(2.24-0.68*(1-s*s),0.17,2.42+s*1.03),0x30292b)
            }
            let fence=m.vert.count
            for j in 0...28 {
                let x=bay-1.82+Double(j)*0.13
                f.box(x,1.05,0.024,0.024,-0.28,1.026,iron)
                f.rod(f.pos(x,1.05,1.01),f.pos(x,1.05,1.088),0.025,iron,5)
            }
            for y in [0.27,0.914] {f.box(bay,1.05,3.68,0.044,y,y+0.036,iron)}
            barrier(f.point(bay-1.82,1.05),f.point(bay+1.82,1.05),0.034)
            capture(fence,.metal)
            pointed(2.24,2.42,0.199,0.68,1.03)
            for side in [-1.0,1.0] {
                for j in 0..<6 {
                    let y=0.16+Double(j)*0.373
                    f.box(2.24+side*0.624,0.11,0.212,0.21,y,y+0.365,j%2==0 ? stone:iron)
                }
            }
        } else {
            for j in 0..<r.homes {
                let x=(Double(j)+0.5)*span-w/2
                let base=survey.height(f.point(x,0))-m.offset+0.159
                let side=j%2==0 ? 1.0:-1.0
                let entry=x+side*(gable ? 0:span*0.307)
                door(entry,base,0,[0x364945,0x692d29,0x333d4b,0x554941][(i+j)%4])
                let light=x-side*span*0.133
                for level in 0..<r.levels {
                    let y=base+Double(level)*(h-base)/Double(r.levels)+0.57
                    let height=min(1.63,(h-base)/Double(r.levels)-0.94)
                    let xs=gable ? [x-2.28,x+2.28]:[light]
                    for px in xs {
                        let width=level==0 ? min(1.65,span*0.32):1.04
                        sash(px,y,width,height,0,j+level)
                        f.arch(px,0.133,y+height+0.051,width*0.5+0.09,0.094,0.147,clay)
                    }
                    if level==1 && span>5.22 {sash(entry,y,0.82,height,0,j+7)}
                }
                if j==0 || j%2==1 {
                    let dx=j==0 ? -w/2+0.22:x-span/2
                    f.box(dx,0.121,0.075,0.106,base-0.21,h,iron)
                }
            }
            if gable {
                f.circle(0,0.04,h+0.78,0.73,cream)
                f.circle(0,0.06,h+0.78,0.58,iron)
                for k in 0..<8 {
                    let a=Double(k)*Double.pi/4
                    f.rod(f.pos(0,0.09,h+0.78),f.pos(cos(a)*0.57,0.09,h+0.78+sin(a)*0.57),0.026,cream)
                }
            }
        }
        // Rear elevations face the park and remain visible on the walk
        // north from the Elms Park gate.
        let rear=Front(m,f.point(0,-depth),-f.u)
        let back=residential.register(rear,3.2,"park-rear/\(i)")
        for j in 0..<r.homes {
            let x=(Double(j)+0.5)*span-w/2
            for level in 0..<r.levels {
                let y=0.79+Double(level)*h/Double(r.levels)
                rear.box(x,0.035,1.31,0.103,y-0.09,y+1.46,cream)
                windows.add(residential.probes[back],back,rear,x,1.17,y,y+1.39,i+j+level,inset:0.11)
                rear.box(x,0.13,1.21,0.04,y+0.656,y+0.71,cream)
            }
        }
        if !gable {
            let first=m.vert.count
            for j in stride(from:0,to:r.homes,by:2) {
                let x = -w/2+span*(Double(j)+0.28)
                f.box(x,-depth/2,0.83,0.75,r.peak-0.65,r.peak+0.87,brick)
                f.box(x,-depth/2,0.96,0.85,r.peak+0.73,r.peak+0.92,clay)
                for side in [-0.205,0.205] {
                    let base=f.pos(x+side,-depth/2,r.peak+0.9)
                    f.rod(base,base+V(0,0.47,0),0.133,0xa05d40,10)
                }
            }
            capture(first,.stone)
        }
    }
}

extension ParkStreet {
    static func check(_ world:World)throws {
        try JSONEncoder().encode(ranges).write(to:URL(fileURLWithPath:"build/park-street.json"))
        for (i,r) in ranges.enumerated() {
            let x=(r.lo+r.hi)/2,p=at(x,(r.front+r.back)/2)
            let base=world.survey.height(p)
            precondition(!world.clear(p))
            let roof=world.contact(v(p,base+15),v(p,base+1))!
            precondition(abs(roof.point.y-base-r.peak)<0.12)
            let foot=at(x,r.front-0.44)
            precondition(world.footing(foot) == .stone)
            if i==5 {
                let centre=at(x+0.91,r.front)
                precondition(!world.clear(centre-n*0.8) && world.clear(centre-n*1.6))
                precondition(world.contact(v(centre-n*2,base+0.66),v(centre-n*0.88,base+0.66))?.material == .metal)
                for dx in [-0.785,0.785] {
                    let pane=centre+u*dx
                    for y in [1.97,5.21] {
                        let hit=world.contact(v(pane-n*3,base+y),v(pane,base+y))!
                        precondition(hit.material == .glass && abs(dot(P(hit.point.x,hit.point.z)-pane,n)+0.809)<0.002)
                    }
                }
                let door=at(x-2.24,r.front)
                for y in [1.10,1.60] {
                    precondition(world.contact(v(door-n*2,base+y),v(door,base+y))?.material == .wood)
                }
            }
        }
        // Walk between the existing kerb and the projected bay, along
        // the road direction. A straight line misses the small roundabout.
        for j in 0...550 {
            let x=9+Double(j)*0.245
            // Low garden walls leave the side of the pavement by the kerb.
            precondition([0,-0.35,-0.7].contains{world.clear(at(x,-3.15+0.007*x+$0))},"Park Street \(x)")
        }
        print("Park Street: 12 ridges, 12 paved approaches, four Hog House panes, doorway and 551 clearance samples")
    }
}
