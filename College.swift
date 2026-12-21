import Foundation
import simd

/// OS OpenMap Local 075E933E-8487-4CB1-8A6D-71440021F63D.
/// Station increases along the original approach towards Michaelis Road.
enum College {
    static let origin=P(-548.83294201,-334.59158623)
    static let u=normalize(P(0.5459128,0.837842)), n=P(u.y,-u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+x*u+d*n}
    static let first=9400000000
    struct Block {
        let lo,hi,left,right,eave,peak:Double
        let floors:Int
        init(_ l:Double,_ h:Double,_ a:Double,_ b:Double,_ e:Double,_ p:Double,_ f:Int) {
            lo=l;hi=h;left=a;right=b;eave=e;peak=p;floors=f
        }
        var centre:P {at((lo+hi)/2,(left+right)/2)}
        func roof(_ hub:Bool,alongStation:Bool=false)->Roof {
            var p=[at(hi,left),at(hi,right),at(lo,right),at(lo,left)]
            if hub {
                p=edges(p).flatMap {a,b in [a+(b-a)*0.27,b+(a-b)*0.27]}
            } else if right-left>hi-lo && !alongStation {p.append(p.removeFirst())}
            var verts=p.map{V($0.x,$0.y,0)}
            var faces=[Int](),rim=[Int]()
            for i in p.indices {rim += [i,(i+1)%p.count]}
            if hub {
                verts.append(V(centre.x,centre.y,peak-eave))
                for i in p.indices {faces += [i,(i+1)%p.count,8]}
            } else {
                let t=normalize(p[0]-p[3])*distance(p[0],p[1])*0.35
                for q in [(p[0]+p[1])/2-t,(p[2]+p[3])/2+t] {verts.append(V(q.x,q.y,peak-eave))}
                faces=[0,1,4,1,2,5,1,5,4,2,3,5,3,0,4,3,4,5]
            }
            return Roof(kind:"hip",base:eave,vertices:verts,faces:faces,edges:rim)
        }
    }
    static let blocks=[
        Block(57.2,66.35,25.7,34.6,8.94,10.72,3),
        Block(57.45,64.45,4.35,25.7,6.12,7.91,2),
        Block(57.45,64.45,34.6,55.7,6.12,7.91,2),
        Block(47.5,75.9,-0.65,4.35,8.38,9.57,3),
        Block(47.5,75.9,55.7,59.21,8.38,9.57,3),
        Block(54.9,57.2,26.45,33.85,6.21,8.18,2),
        Block(66.35,68.88,26.45,33.85,5.53,7.36,2),
        Block(68.88,86.6,26.55,33.75,3.24,4.78,1),
        Block(86.6,91.42,25.05,35.25,3.79,4.36,1),
        Block(36,47.5,-0.24,3.88,2.77,3.68,1),
        Block(75.9,86.1,-0.24,3.88,2.77,3.68,1),
        Block(38.6,47.5,55.64,58.98,5.45,6.95,2),
        Block(75.9,88.15,55.82,59.86,2.8,3.84,1),
        Block(2.92,6.75,0.8,14.1,7.78,10.12,2),
        Block(6.75,22.0,2.5,12.6,6.26,9.17,2),
        Block(22.0,31.85,1.7,13.2,5.15,7.08,2)
    ]
    // Low clipped planting on both sides of the Michaelis Road approach.
    static var gardens:[World.Verge] {
        var result=[World.Verge]()
        for side in [-1.0,1.0] {
            for j in 0..<18 {
                let p=at(102.1,30.15+side*(4.9+Double(j)*0.82))
                result.append(World.Verge([p.x,p.y,0.87,0.46,n.x,n.y]))
            }
            for j in 0..<4 {
                let p=at(91.94,30.15+side*(1.55+Double(j)*0.9))
                result.append(World.Verge([p.x,p.y,j==3 ? 1.33:0.66,0.43,n.x,n.y]))
            }
        }
        return result
    }
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        for (i,b) in blocks.enumerated() {
            let roof=b.roof(i==0,alongStation:i==15)
            let plan=stride(from:0,to:roof.edges.count,by:2).map {j -> P in
                let v=roof.vertices[roof.edges[j]]
                return P(v.x,v.y)
            }
            town.buildings.append(Building(id:first+i,name:i<13 ? "Old Union":"Old Union Way",points:plan,height:b.eave))
            roofs[first+i]=roof
        }
    }
}

extension World {
    func collegePaths() {
        func pave(_ x:Double,_ end:Double,_ d:Double,_ far:Double) {
            let a=College.at(x,d),b=College.at(end,d),c=College.at(end,far),e=College.at(x,far)
            for t in [[a,b,c],[a,c,e]] {
                let lo=PKey(floor(t.reduce(t[0],simd_min)/8)),hi=PKey(floor(t.reduce(t[0],simd_max)/8))
                for i in lo.x...hi.x {for j in lo.y...hi.y {
                    streetGrid[PKey(i,j),default:[]].append((t,0.137,.stone))
                }}
                surface(t,0.137,0x94897b)
            }
        }
        // Timber verge posts stand clear of both paved strips.
        for side in [-1.0,1.0] {
            for j in 0..<6 {
                let p=College.at(103.8+Double(j)*3.42,30.05+side*4.82)
                let m=tile(p),start=m.vert.count,f=Front(m,p,College.n)
                m.offset=survey.height(p)
                f.box(0,0,0.158,0.158,-0.09,0.62,0x806950)
                f.box(0,0,0.14,0.14,0.62,0.646,0xa18b69)
                collegeFronts.append(CornerPart(m,start,.wood))
                m.offset=0
                barrier(p-College.u*0.04,p+College.u*0.04,0.092)
            }
        }
        pave(91.38,92.88,29,31.3)
        pave(35.85,54.95,29.24,31.06)
        for d in [24.9,33.66] {pave(64.42,86.61,d,d+1.74)}
    }
    func college(_ b:Building,_ m:Batch) {
        let i=b.id-College.first,r=College.blocks[i],h=r.eave
        let brick=i<13 ? 0xa65440:0x9f4f37,paint=0xeee9dd,iron=0x343338
        let roof=roofs[b.id]!
        roof.draw(m,h,0x52525a,brick)
        for (j,pair) in edges(b.points).enumerated() {
            let (a,c)=pair,f=Front(m,(a+c)/2,c-a),w=distance(a,c)
            m.wall(a,c,-1.2,h,brick)
            let entry=i==8 && j==3
            f.box(0,0.065,w+0.12,0.18,h-0.18,h-0.072,entry ? paint:0x754632)
            f.box(0,0.112,w+0.16,0.19,h-0.085,h+0.052,entry ? paint:iron)
            if i==0 {
                // High lights visible between the intersecting wing roofs.
                if j%2==1 {
                    f.box(0,0.043,0.82,0.12,6.45,8.52,paint)
                    f.panel(0,0.115,0.72,6.5,8.46,0x454954)
                    for k in 1...5 {
                        let y=6.5+Double(k)*0.324
                        f.box(0,0.132,0.735,0.04,y,y+0.026,paint)
                    }
                    f.box(0,0.132,0.03,0.04,6.5,8.46,paint)
                    collegeFronts.append(CornerPart(glassFrom:v(f.point(-0.36,0.115),m.offset+6.5),
                        to:v(f.point(0.36,0.115),m.offset+6.5),height:1.96))
                }
                continue
            }
            // Exclude the joining walls. The two long inner elevations
            // stop and restart on either side of the transverse ranges.
            var spans=[(-w/2,w/2)]
            switch i {
            case 1,2: if j%2==0 {continue}
            case 3,4:
                if j==(i==3 ? 1:3) {
                    let x=dot(College.at(60.95,30)-f.origin,f.u)
                    spans=[(-w/2,x-3.68),(x+3.68,w/2)]
                }
            case 5: if j != 1 {continue}
            case 6: if j%2==1 {continue}
            case 7,9...12,14: if j%2==0 {continue}
            case 15: if j==2 {continue}
            case 8: if j==1 {continue}
            case 13: if j==3 {continue}
            default: break
            }
            f.box(0,0.027,w,0.08,-0.29,0.31,0x754632)
            if entry {
                for (y,z) in [(3.27,0.15),(3.43,0.23),(3.76,0.29)] {
                    f.box(0,z/2,w+z*2,z+0.04,y,y+0.105,paint)
                }
                f.box(0,0.08,w+0.26,0.18,3.48,3.81,0xdedbcf)
            }
            for (s,span) in spans.enumerated() {
                let mid=(span.0+span.1)/2,length=span.1-span.0
                let end=(i==3 || i==4) && j%2==0
                let bays=entry ? 3:max(1,Int((length/(i<=2 ? 4.2:3.26)).rounded()))
                let probe=residential.register(Front(m,f.point(mid,0),f.u),end ? 7.45:min(h-1,3.6),"union/\(i)/\(j)/\(s)",depth:0.94)
                let step=h/Double(r.floors)
                for k in 0..<bays {
                    let x=entry ? Double(k-1)*2.65:span.0+length*(Double(k)+0.5)/Double(bays)
                    for level in 0..<r.floors {
                        if end && level<(i==4 && j==2 ? 2:1) {continue}
                        if level==0 && k==bays/2 && (entry || (i>=13 && bays>=3) || i==5) {
                            let start=m.vert.count
                            f.box(x,0.055,1.39,0.16,-0.22,2.48,iron)
                            f.box(x,0.133,1.25,0.095,-0.14,2.39,paint)
                            for dx in [-0.268,0.268] {for y in [0.26,1.23] {
                                f.box(x+dx,0.18,0.438,0.048,y,y+0.86,0xcac6bb)
                                f.box(x+dx,0.207,0.365,0.024,y+0.038,y+0.817,paint)
                            }}
                            collegeFronts.append(CornerPart(m,start,.wood))
                            f.box(x,0.218,0.37,0.047,1.06,1.14,iron)
                            f.box(x+0.47,0.224,0.092,0.09,0.89,0.99,iron)
                            let lintel=m.vert.count
                            for dx in [-0.91,0.91] {
                                f.box(x+dx,0.115,0.14,0.26,2.13,2.67,paint)
                                f.rod(f.pos(x+dx,0.18,2.14),f.pos(x+dx,0.65,2.64),0.066,paint)
                            }
                            f.box(x,0.39,2.35,0.85,2.59,2.74,paint)
                            f.box(x,0.4,2.47,0.89,2.74,2.82,iron)
                            collegeFronts.append(CornerPart(m,lintel,.stone))
                            continue
                        }
                        let broad=i<=2 && level==0
                        let width=broad ? 2.02:(entry ? 0.88:0.93)
                        let y=Double(level)*step+(broad ? 0.52:0.78)
                        let top=y+(broad ? 1.64:(entry ? 1.56:1.26))
                        f.box(x,0.042,width+0.22,0.1,y-0.08,top+0.11,0x653c32)
                        f.box(x,0.084,width+0.11,0.06,y-0.03,top+0.044,paint)
                        f.box(x,0.09,width+0.28,0.23,y-0.117,y-0.023,0xded6c4)
                        if broad {f.arch(x,0.12,top-0.03,width/2,0.19,0.14,0x914931)}
                        windows.add(residential.probes[probe],probe,f,x,width,y,top,level*37+k+i*5,inset:0.12)
                        collegeFronts.append(CornerPart(glassFrom:v(f.point(x-width/2,0.12),m.offset+y),
                            to:v(f.point(x+width/2,0.12),m.offset+y),height:top-y))
                        let cols=broad ? 6:3
                        for q in 1..<cols {
                            let dx=width*(Double(q)/Double(cols)-0.5)
                            f.box(x+dx,0.139,q%2==0 && broad ? 0.057:0.018,0.024,y,top,paint)
                        }
                        for q in 1...3 {
                            let t=y+(top-y)*Double(q)/4
                            f.box(x,0.14,width,0.03,t-0.01,t+(q==2 ? 0.043:0.01),paint)
                        }
                    }
                }
            }
            for x in [-w/2+0.21,w/2-0.21] {
                f.rod(f.pos(x,0.097,-0.15),f.pos(x,0.097,h-0.05),0.051,iron)
            }
        }
        if i==7 {
            let start=m.vert.count
            let centre=College.at(80.4,30.15)
            func rim(_ j:Int)->P {
                let a=Double(j)*Double.pi/4
                return centre+College.u*cos(a)*1.12+College.n*sin(a)*1.12
            }
            for j in 0..<8 {
                let a=rim(j),c=rim(j+1),f=Front(m,(a+c)/2,c-a)
                m.wall(a,c,4.14,4.84,brick)
                m.wall(a,c,4.84,5.51,0x49535a)
                f.box(0,0.03,0.93,0.13,4.78,4.91,paint)
                f.box(0,0.05,0.99,0.17,5.46,5.59,paint)
                for x in [-0.41,0,0.41] {f.box(x,0.033,0.049,0.08,4.91,5.46,paint)}
                m.tri(v(a,5.59),v(centre,5.98),v(c,5.59),0x555660)
            }
            collegeFronts.append(CornerPart(m,start,.stone))
        }
        if i==0 {
            let f=Front(m,r.centre,College.n)
            f.rod(f.pos(0,0,r.peak),f.pos(0,0,r.peak+0.78),0.037,iron)
            f.rod(f.pos(-0.3,0,r.peak+0.57),f.pos(0.3,0,r.peak+0.57),0.026,iron)
        }
    }
}

extension College {
    static func check(_ world:World)throws {
        let plans=blocks.indices.map {i in world.town.buildings.first{$0.id==first+i}!.points}
        try JSONEncoder().encode(plans).write(to:URL(fileURLWithPath:"build/college.json"))
        var triangles=[[[V]]]()
        for (i,r) in blocks.enumerated() {
            let p=r.centre,base=world.survey.height(p)
            let roof=world.roofs[first+i]!
            let points=roof.positions(r.eave,base+r.eave)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map {j in
                (j...j+2).map{points[roof.faces[$0]]}
            })
            precondition(!world.clear(p))
            let hit=world.contact(v(p,base+15),v(p,base+1))!
            precondition(abs(hit.point.y-base-r.peak)<0.12,"Union roof \(i)")
        }
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/college-roofs.json"))
        let base=world.survey.height(blocks[8].centre)
        for d in [27.5,30.15,32.8] {
            let hit=world.contact(v(at(94,d),base+1.6),v(at(91.36,d),base+1.6))
            precondition(hit?.material == (d==30.15 ? .wood:.glass))
        }
        for side in [-1.0,1.0] {
            let p=at(103.8,30.05+side*4.82),y=world.survey.height(p)+0.4
            precondition(!world.clear(p) && world.clear(p-n*side*0.82))
            precondition(world.contact(v(p-n*side*0.82,y),v(p,y))?.material == .wood)
        }
        for (a,b) in [(at(33.2,-6.1),at(35.1,30)),(at(35.1,30),at(33.1,63.6)),(at(96.8,30.1),at(144.7,29.8))] {
            for j in 0...200 {precondition(world.clear(a+(b-a)*Double(j)/200),"Union path \(j)")}
        }
        print("Old Union: 16 roofs, two sashes, front door and 603 route samples")
    }
}
