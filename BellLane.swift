import SceneKit
import simd

/// Frames run left to right as seen from the road. Coordinates are measured
/// from the first point on each frontage, not the centroid of its land parcel.
enum BellLane {
    static let croft=9000000263, house=152495463, jetty=152665091, bay=152495183, inn=152665475
    static let faces=[croft:(3,4),house:(0,5),jetty:(5,6),bay:(3,0),inn:(8,9)]
    static let bayOutline=[P(1.6,0.04),P(2.03,0.55),P(3.77,0.55),P(4.2,0.04)]
    static let origin=P(-149.89,-126.5), axis=normalize(P(-5.93,-3.32))
    static let out=P(-axis.y,axis.x)
    static let left=0.16, right=2.28, depth=4.32
    static func point(_ x:Double,_ z:Double)->P {origin+axis*x+out*z}
    static func passage(_ p:P)->Bool {
        let q=p-origin
        return dot(q,axis)>left && dot(q,axis)<right && dot(q,out)<0 && dot(q,out) > -depth
    }
}

private struct Elevation {
    let f:Front
    var m:Batch {f.m}
    let sash=0xe6e1d3, black=0x292527, pane=0x344451, lead=0x4c4945
    func pt(_ x:Double,_ z:Double,_ y:Double)->V {v(f.point(x,z),y)}
    func strip(_ a:P,_ b:P,_ z:Double,_ width:Double,_ tint:Int) {
        let n=normalize(P(a.y-b.y,b.x-a.x))*width*0.5
        func p(_ q:P)->V {pt(q.x,z,q.y)}
        m.quad(p(a-n),p(a+n),p(b+n),p(b-n),tint)
    }
    func window(_ x:Double,_ z:Double,_ w:Double,_ low:Double,_ high:Double,_ cols:Int,_ rows:Int,_ casing:Int,_ bars:Int=0xe6e1d3) {
        let jamb=min(0.086,w*0.08)
        f.panel(x,z,w+0.07,low-0.045,high+0.04,0x211e21)
        f.panel(x,z+0.012,w,low,high,pane)
        for side in [-1.0,1.0] {
            f.box(x+side*(w-jamb)/2,z+0.042,jamb,0.085,low,high,casing)
        }
        f.box(x,z+0.047,w+0.14,0.176,low-0.08,low+0.018,casing)
        f.box(x,z+0.038,w+0.05,0.09,high-0.044,high+0.031,casing)
        for i in 1..<cols {
            let at=x+w*(Double(i)/Double(cols)-0.5)
            f.panel(at,z+0.052,i*2==cols ? 0.041:0.023,low,high,bars)
        }
        for i in 1..<rows {
            let at=low+(high-low)*Double(i)/Double(rows)
            f.panel(x,z+0.056,w-jamb,at-0.014,at+(i*2==rows ? 0.046:0.012),bars)
        }
    }
    func door(_ x:Double,_ z:Double,_ width:Double,_ top:Double,_ tint:Int) {
        f.panel(x,z,width+0.16,-0.23,top+0.09,black)
        f.panel(x,z+0.02,width,0.13,top,tint)
        for side in [-1.0,1.0] {
            f.box(x+side*(width/2+0.042),z+0.05,0.096,0.101,-0.18,top+0.1,black)
            for i in 0..<3 {
                let h=[0.28,0.96,top-0.43][i], end=[0.86,top-0.53,top-0.11][i]
                let mid=x+side*width*0.235
                f.panel(mid,z+0.037,width*0.38,h,end,0x19191b)
                f.panel(mid,z+0.043,width*0.32,h+0.043,end-0.041,tint)
            }
        }
        f.box(x,z+0.1,width+0.145,0.26,0.025,0.174,0x898171)
        f.circle(x+width*0.394,z+0.065,1.035,0.041,0xc1a366)
        f.box(x,z+0.06,0.245,0.042,0.842,0.904,0xb79a66)
    }
    func chimney(_ x:Double,_ z:Double,_ low:Double,_ high:Double,_ pots:Int) {
        f.box(x,z,0.67,0.71,low,high,0x93553e)
        for y in [high-0.32,high-0.09] {f.box(x,z,0.75,0.79,y,y+0.096,0x7d4838)}
        for i in 0..<pots {
            let c=x+0.295*(Double(i)-Double(pots-1)/2)
            for j in 0..<10 {
                func pot(_ k:Int,_ r:Double,_ h:Double)->V {
                    let a=Double(k)*Double.pi/5
                    return pt(c+r*cos(a),z+r*sin(a),h)
                }
                for (r,y,h) in [(0.117,high,high+0.44),(0.14,high+0.44,high+0.52)] {
                    m.quad(pot(j,r,y),pot(j+1,r,y),pot(j+1,r,h),pot(j,r,h),0x91482d)
                }
            }
        }
    }
    func croft(_ w:Double) {
        let cream=0xe9e5d9, oak=0x393330, clay=0x854d3d, eave=4.39
        f.panel(w/2,0.012,w,-0.6,eave,cream)
        f.box(w/2,0.038,w,0.069,-0.57,0.92,0x302d2d)
        for (x,y) in [(0.12,0.24),(1.51,1.76),(2.21,2.38),(2.93,3.04),(4.33,4.35),(5.18,5.25),(7.52,7.58),(9.21,9.21)] {
            let low=x==7.52 ? 0.68:(x==1.51 ? 2.48:(x==2.93 ? 2.46:0.64))
            strip(P(x,low),P(y,x==7.52 ? 2.46:eave),0.085,0.112,oak)
        }
        for (a,b,y) in [(0.1,w,2.46),(0.1,5.17,3.54),(1.45,2.25,1.64),(2.15,5.2,4.32)] {
            f.box((a+b)/2,0.048,b-a,0.089,y-0.052,y+0.039,oak)
        }
        // Split each herringbone panel at its spine. Clip the sloping
        // courses against the rectangular oak frame.
        for (a,b) in [(2.31,2.94),(4.39,5.16),(3.07,4.27)] {
            let mid=(a+b)/2
            f.panel(mid,0.092,b-a,2.52,3.42,0xa5826b)
            for side in [-1.0,1.0] {
                let span=(b-a)/2
                for j in -5...10 {
                    let base=2.53+Double(j)*0.111
                    let l=max(0,(2.53-base)/0.88),r=min(span,(3.4-base)/0.88)
                    guard r>l else {continue}
                    strip(P(mid+side*l,base+l*0.88),P(mid+side*r,base+r*0.88),0.099,0.071,
                          [0x9d5037,0xb45f42,0x94432e,0xb36a48][abs(j)%4])
                }
            }
        }
        for x in [3.44,3.85] {f.box(x,0.102,0.053,0.073,2.46,3.22,oak)}
        strip(P(0.78,2.46),P(0.83,3.2),0.105,0.103,oak)
        for x in [3.05,4.32,5.21] {f.box(x,0.097,0.097,0.12,2.46,4.31,oak)}
        for x in [2.81,6.36] {window(x,0.127,1.12,0.97,2.31,4,4,black)}
        for x in [1.00,3.79,7.29] {
            window(x,0.121,1.39,3.21,4.18,6,3,black,0x534e49)
            for sign in [-1.0,1.0] {f.box(x+sign*0.218,0.19,0.052,0.065,3.22,4.18,sash)}
            f.panel(x,0.212,0.036,3.23,4.17,sash)
            f.panel(x,0.214,0.44,3.73,3.77,sash)
        }
        door(4.74,0.12,0.93,2.32,0x252326)
        f.sign("Nº 83",0.47,0.148,0.153,1.65,black,3.79)
        let ridge=7.51
        for (z,y) in [(0.19,eave),(-6.83,4.56)] {
            m.quad(pt(0,z,y),pt(w,z,y),pt(w,-3.17,ridge),pt(0,-3.17,ridge),clay)
            f.box(w/2,z,w+0.04,0.135,y-0.079,y+0.039,0x433832)
        }
        for x in [0.0,w] {
            m.tri(pt(x,0.19,eave),pt(x,-3.17,ridge),pt(x,-6.83,4.56),cream)
            f.box(x,0.12,0.09,0.117,-0.12,4.4,black)
        }
        f.box(w/2,-3.17,w+0.08,0.155,ridge-0.06,ridge+0.073,0xb06949)
        chimney(3.06,-3.6,6.1,8.48,1)
        chimney(6.48,-4.1,5.87,8.44,2)
    }
    func georgian(_ w:Double,_ h:Double) {
        let stucco=0xe6dac4, stone=0xefe6d5
        f.panel(w/2,0.015,w,-0.5,h,stucco)
        f.box(w/2,0.038,w,0.094,-0.46,0.52,0x443d37)
        for (y,d) in [(h-0.69,0.29),(h-0.53,0.43),(h-0.43,0.34),(h+0.12,0.24)] {
            f.box(w/2,0.048,w+0.18,d,y,y+0.124,stone)
        }
        f.box(w/2,0,w,0.25,h-0.4,h+0.12,stucco)
        for x in [w*0.17,w*0.50,w*0.83] {
            for (lo,hi) in [(0.8,2.77),(3.69,5.63),(6.37,7.36)] {
                if lo<1 && x==w*0.5 {continue}
                let width=lo>6 ? 1.18:1.42
                window(x,0.075,width,lo,hi,4,lo>6 ? 2:4,stone,0xbeb9a7)
                for side in [-1.0,1.0] {f.box(x+side*(width/2+0.09),0.087,0.13,0.135,lo-0.09,hi+0.1,stone)}
                f.box(x,0.13,width+0.53,0.232,hi+0.08,hi+0.19,stone)
                if hi<6 {
                    for side in [-1.0,1.0] {f.box(x+side*0.69,0.156,0.152,0.21,hi-0.15,hi+0.08,0xcebda6)}
                }
            }
        }
        door(w/2,0.07,1.28,2.63,0x363b3e)
        for side in [-1.0,1.0] {
            f.box(w/2+side*0.91,0.151,0.25,0.26,0.14,2.95,stone)
            f.box(w/2+side*1.36,0.27,0.155,0.17,1.82,2.21,black)
            f.panel(w/2+side*1.36,0.364,0.116,1.86,2.17,0xe3cca0)
        }
        f.box(w/2,0.18,2.39,0.41,2.94,3.126,stone)
    }
    func gable(_ a:Double,_ b:Double,_ apex:Double,_ z:Double,_ depth:Double,_ h:Double,_ top:Double,_ tint:Int,_ roof:Int) {
        let tip=pt(apex,z,top), peak=pt(apex,z-depth,top)
        m.tri(pt(a,z,h),pt(b,z,h),tip,tint)
        m.tri(pt(a,z-depth,h),pt(b,z-depth,h),peak,tint)
        for x in [a,b] {
            m.quad(pt(x,z,h),pt(x,z-depth,h),peak,tip,roof)
            strip(P(x,h),P(apex,top),z+0.055,0.125,black)
            m.quad(pt(x,z,h-0.085),pt(x,z,h+0.078),pt(apex,z,top+0.08),pt(apex,z,top-0.083),black)
        }
    }
    func overhang(_ w:Double,_ h:Double) {
        let ochre=0xd6b777, oak=0x362b25, l=BellLane.left,r=BellLane.right,d=BellLane.depth
        let head=2.74
        for (a,b) in [(0.0,l),(r,w)] {f.panel((a+b)/2,0,b-a,-0.6,head,ochre)}
        for x in [l,r] {m.wall(f.point(x,0),f.point(x,-d),-0.62,head,0x8c785f)}
        m.quad(pt(l,0,head),pt(r,0,head),pt(r,-d,head),pt(l,-d,head),0x554331)
        f.panel((l+r)/2,-d,r-l,-0.61,head,0x3e322a)
        for j in 0..<12 {
            let width=(r-l)/12
            f.panel(l+(Double(j)+0.5)*width,0.012-d,width-0.012,-0.45,head,0x544235)
        }
        for y in [0.52,1.93] {f.box((l+r)/2,0.043-d,r-l,0.076,y,y+0.13,oak)}
        for z in [-0.32,-1.69,-3.06] {f.box((l+r)/2,z,r-l,0.14,head-0.125,head,oak)}
        let side=Front(m,f.point(r,-2.14),f.n)
        doorOnFlank(side)
        for x in [l,r] {
            f.box(x,-d/2,0.068,d,0.05,0.33,0x51483e)
            f.box(x,-d/2,0.118,d,head-0.18,head,oak)
            f.box(x,0.05,0.125,0.18,-0.43,head,oak)
            let sign=x==l ? 1.0 : -1.0
            strip(P(x,head-0.51),P(x+sign*0.45,head),0.096,0.11,oak)
        }
        f.box(w/2,0.12,w,0.41,head,h,ochre)
        f.box(w/2,0.205,w,0.421,head-0.08,head+0.081,oak)
        f.box(w/2,0.225,w,0.425,head+0.081,head+0.114,0x58412b)
        f.panel((w+r)/2,0.031,w-r,-0.44,0.47,0x857663)
        window(4.44,0.065,1.4,0.97,2.34,4,5,sash)
        window(4.13,0.379,1.52,3.55,4.96,4,6,sash)
        window(0.99,0.379,0.87,3.56,4.43,4,3,sash,lead)
        gable(1.72,w,4.16,0.336,6.12,h,7.74,ochre,0x854d3d)
        m.quad(pt(0,0.359,h),pt(1.72,0.359,h),pt(4.16,-2.59,7.74),pt(0,-2.59,7.74),0x854d3d)
        m.quad(pt(0,-2.59,7.74),pt(4.16,-2.59,7.74),pt(4.16,-5.7,h),pt(0,-5.7,h),0x854d3d)
        f.box(0.87,0.33,1.78,0.166,h-0.12,h+0.012,black)
        chimney(3.51,-2.8,6.42,8.05,1)
    }
    func doorOnFlank(_ side:Front) {
        side.panel(0,0.023,1.17,-0.3,2.3,black)
        side.panel(0,0.049,0.98,0.14,2.21,0x574535)
        side.panel(0,0.066,0.84,1.08,2.12,pane)
        side.box(0,0.091,0.038,0.05,1.08,2.12,sash)
        for y in [1.4,1.79] {side.box(0,0.091,0.86,0.05,y,y+0.03,sash)}
    }
    func brickBay(_ w:Double,_ h:Double) {
        let red=0x9b5137
        f.panel(w/2,0.01,w,-0.5,h,red)
        f.panel(w/2,0.029,w,-0.5,0.43,black)
        gable(0.21,w-0.15,w*0.54,0.094,5.52,h,8.26,red,0x514f57)
        window(2.94,0.165,0.93,6.15,7.19,2,2,sash)
        window(2.89,0.084,1.85,3.46,4.99,3,2,sash)
        door(0.72,0.095,0.869,2.46,0x8d3c25)
        let outline=BellLane.bayOutline
        for (a,b) in zip(outline,outline.dropFirst()) {
            let p=f.point(a.x,a.y),q=f.point(b.x,b.y)
            let side=Front(m,(p+q)/2,q-p), span=distance(p,q)
            side.box(0,-0.052,span,0.108,-0.23,2.78,sash)
            Elevation(f:side).window(0,0.025,span-0.076,0.78,2.49,span>1 ? 2:1,2,sash)
            side.box(0,0,span+0.095,0.194,2.77,2.91,lead)
            m.tri(v(p,2.91),v(q,2.91),pt(2.9,0,3.15),lead)
        }
        f.box(2.28,0.076,4.52,0.16,2.88,2.996,black)
        chimney(4.45,-2.93,5.06,8.41,2)
    }
    func inn(_ w:Double,_ h:Double) {
        f.panel(w/2,0.015,w,-0.41,h,0xe6d9c0)
        f.box(w/2,0.068,w,0.14,-0.3,0.41,black)
        for x in [1.32,5.15,9.42] {
            window(x,0.095,1.52,0.74,2.25,4,4,black,lead)
            f.box(x,0.185,1.77,0.21,2.28,2.41,black)
            gable(x-0.84,x+0.84,x,0.125,1.72,h,h+0.99,0xe6d9c0,0x554847)
            window(x,0.187,0.88,h-0.63,h+0.32,2,2,black)
        }
        for x in [3.19,7.23] {door(x,0.056,1.085,2.35,0x402c23)}
        f.box(w/2,0.096,w,0.23,2.49,2.61,black)
    }
}

extension World {
    func bellFront(_ b:Building,_ m:Batch,_ a:P,_ end:P,_ h:Double)->Bool {
        guard let (i,j)=BellLane.faces[b.id] else {return false}
        let p=b.points[i],q=b.points[j]
        let main=(a==p && end==q) || (a==q && end==p)
        let neighbour=b.id==BellLane.croft && (a==b.points[2] && end==p || end==b.points[2] && a==p)
        guard main || neighbour else {return false}
        let first=m.vert.count, ground=m.offset
        let f=Front(m,neighbour ? b.points[2]:p,neighbour ? p-b.points[2]:q-p)
        let facade=Elevation(f:f), w=distance(a,end)
        if neighbour {
            // The OS outline combines the cottage with the taller brick range.
            f.box(w*0.67,-3.04,w*0.66,6.08,-0.52,8.29,0xa45b41)
            f.box(w*0.67,-0.01,w*0.66,0.24,8.24,8.37,0x684338)
            for x in [9.07,12.41,15.77,19.65] {
                for y in [1.01,3.54,6.23] {facade.window(x,0.082,1.31,y,y+1.57,2,2,0xd7bd97)}
            }
            facade.door(21.54,0.083,0.91,2.4,0x304337)
            f.panel(w*0.17,0,w*0.34,-0.56,h,0xa56145)
            for x in [1.5,4.7] {facade.window(x,0.062,1.3,1.04,2.65,3,3,0xe5d6c1)}
        } else {
            switch b.id {
            case BellLane.croft:facade.croft(w)
            case BellLane.house:facade.georgian(w,h)
            case BellLane.jetty:
                precondition(p==BellLane.origin && dot(f.u,BellLane.axis)>0.99999)
                jettyPlan=b.points
                let l=BellLane.left,r=BellLane.right,d=BellLane.depth
                jettyPlan.insert(contentsOf:[f.point(l,0),f.point(l,-d),f.point(r,-d),f.point(r,0)],at:j)
                facade.overhang(w,h)
                m.offset=0
                surface([f.point(l,0),f.point(l,-d),f.point(r,-d),f.point(r,0)],0.148,0x69625b)
                m.offset=ground
            case BellLane.bay:
                precondition(i==b.points.count-1 && j==0)
                bayPlan=b.points+BellLane.bayOutline.map {f.point($0.x,$0.y)}
                facade.brickBay(w,h)
            default:facade.inn(w,h)
            }
        }
        // Keep local shot tests restricted to the parcel the ray enters.
        var shell=bellShell[b.id] ?? []
        for i in stride(from:first,to:m.vert.count,by:3) where m.vert[i].uv == .zero {
            shell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos)))
        }
        bellShell[b.id]=shell
        return true
    }
}

func checkBellLane() {
    precondition(world.bellShell.count==5)
    let middle=(BellLane.left+BellLane.right)/2
    func at(_ z:Double)->P {BellLane.point(middle,z)}
    for j in -38...25 {precondition(world.clear(at(Double(j)/10)))}
    let eye=world.survey.point(at(1.7),1.71)
    let inside=world.survey.point(at(-2.2),1.71)
    precondition(world.unobstructed(eye,inside))
    let gate=world.contact(eye,world.survey.point(at(-5),1.71))!
    let depth=dot(P(gate.point.x,gate.point.z)-BellLane.origin,BellLane.out)
    precondition(abs(depth+BellLane.depth)<0.03)
    let ceiling=world.contact(inside,inside+V(0,5,0))!
    precondition(ceiling.point.y>inside.y+0.6 && ceiling.point.y<inside.y+1.4)
    var visit=Run(exploring:true)
    visit.position=at(2.2)
    visit.yaw=atan2(BellLane.out.x,BellLane.out.y)
    for _ in 0..<191 {_=visit.advance(Run.step,Controls(move:P(0,1)))}
    precondition(dot(visit.position-BellLane.origin,BellLane.out) < -3.8 && world.clear(visit.position))
    let bay=world.town.buildings.first{$0.id==BellLane.bay}!
    let along=normalize(bay.points[0]-bay.points[3])
    let centre=bay.points[3]+along*2.9, outward=P(-along.y,along.x)
    precondition(!world.clear(centre+outward*0.68) && world.clear(centre+outward*1.05))
    let glass=world.contact(world.survey.point(centre+outward*2,1.6),world.survey.point(centre,1.6))!
    precondition(dot(P(glass.point.x,glass.point.z)-centre,outward)>0.54)
    let cottage=world.survey.buildings.first{$0.id==BellLane.croft}!
    let mid=(cottage.points[3]+cottage.points[4])/2
    let u=normalize(cottage.points[4]-cottage.points[3]),n=P(-u.y,u.x)
    for p in [mid+n*0.54,centre+outward*1.05,at(0.52)] {
        precondition(abs(world.streetRise(p)-Streets.raised)<0.001)
    }
    let ridge=mid-n*3.17
    let roof=world.contact(world.survey.point(ridge,13),world.survey.point(ridge,3))!
    let ground=world.survey.height(cottage.points.reduce(P.zero,+)/Double(cottage.points.count))
    precondition(abs(roof.point.y-ground-7.583)<0.01)
    print("Validated Croft Cottage ridge, Bell Lane paving, projecting bay, carriageway approach, headroom and rear gate")
}
