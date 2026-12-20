import Foundation
import simd

enum StMary {
    static let id=97558663
    static let centre=P(-236.8,-391.9), axis=normalize(P(0.9917,0.129))
    static let south=P(-axis.y,axis.x)
    static let porch = -14.88
    static func point(_ x:Double,_ z:Double)->P {centre+axis*x+south*z}
}

extension World {
    private func registerChurchCover(_ p:P,_ r:Double,_ h:Double) {
        addCover(p,r,h)
        let reach=r+0.32
        let lo=PKey(floor((p-reach)/20)), hi=PKey(floor((p+reach)/20))
        for x in lo.x...hi.x {for y in lo.y...hi.y {
            churchCover[PKey(x,y),default:[]].append((p,reach))
        }}
    }
    func church(_ m:Batch) {
        let centre=StMary.centre
        let f=Front(m,centre,StMary.axis)
        let stone=0xb6a993, trim=0xd4c9b2, lead=0x5b6267, glass=0x374043
        let first=m.vert.count
        // Model the two transept arms independently. They are offset on the plan.
        func gable(_ frame:Front,_ a:Double,_ b:Double,_ r:Double,_ eave:Double,_ ridge:Double) {
            frame.box((a+b)/2,0,b-a,r*2,-1,eave,stone)
            for x in [a,b] {
                m.tri(v(frame.point(x,-r),eave),v(frame.point(x,r),eave),v(frame.point(x,0),ridge),stone)
            }
            for side in [-1.0,1.0] {
                let z=r*side
                m.quad(v(frame.point(a,z),eave),v(frame.point(b,z),eave),v(frame.point(b,0),ridge),v(frame.point(a,0),ridge),lead)
                frame.box((a+b)/2,z,b-a,0.24,eave-0.18,eave+0.18,trim)
            }
        }
        gable(Front(m,f.point(0,1.37),f.u),-25.22,-4,8.69,6.52,7.88)
        gable(f,-25.22,-4,4.14,11.44,12.1)
        gable(Front(m,f.point(0,-0.33),f.u),4,21.85,4.24,8.47,9.52)
        gable(Front(m,f.point(0.885,0),f.n),0,12.33,4.885,10.06,11.89)
        gable(Front(m,f.point(-0.615,0),f.n),-12.77,0,4.735,10.06,11.89)
        f.box(0,0,9.1,9.1,7,25.9,stone)

        let c=StMary.porch
        for side in [-1.0,1.0] {
            f.box(c+side*1.72,12.33,0.98,4.54,-1,3.8,stone)
        }
        f.box(c,12.33,4.42,4.54,3.8,6.12,stone)
        f.box(c,12.33,4.54,4.66,6.12,6.27,trim)
        f.box(c+1.01,12.36,0.45,3.32,-0.28,0.43,stone)
        f.box(c+1.01,12.36,0.51,3.38,0.43,0.53,trim)
        // Each side of the pointed arch is a circular arc through spring and crown.
        func archHeight(_ x:Double,_ radius:Double,_ rise:Double)->Double {
            let d=(rise*rise-radius*radius)/(2*radius)
            return sqrt(max(0,(radius+d)*(radius+d)-pow(abs(x)+d,2)))
        }
        func curve(_ face:Front,_ x:Double,_ z:Double,_ h:Double,_ r:Double,_ rise:Double,_ i:Int)->V {
            let t=Double(i)/12-1
            return v(face.point(x+t*r,z),h+archHeight(t*r,r,rise))
        }
        func mould(_ face:Front,_ x:Double,_ z:Double,_ h:Double,_ r:Double,_ rise:Double,_ width:Double,_ tint:Int) {
            func pt(_ i:Int,_ d:Double)->V {curve(face,x,z,h,r+d,rise+d,i)}
            for i in 0..<24 {m.quad(pt(i,0),pt(i+1,0),pt(i+1,width),pt(i,width),tint)}
        }
        for i in 0..<24 {
            for z in [10.08,14.6] {
                let p=curve(f,c,z,2.1,1.23,1.52,i),q=curve(f,c,z,2.1,1.23,1.52,i+1)
                m.quad(p,q,V(q.x,3.8,q.z),V(p.x,3.8,p.z),stone)
            }
            m.quad(curve(f,c,10.08,2.1,1.23,1.52,i),curve(f,c,10.08,2.1,1.23,1.52,i+1),
                   curve(f,c,14.6,2.1,1.23,1.52,i+1),curve(f,c,14.6,2.1,1.23,1.52,i),0x98907e)
        }
        // Keep the structural triangles for sightlines and impacts. Fine tracery is cosmetic.
        for i in stride(from:first,to:m.vert.count,by:3) {
            churchShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos)))
        }
        for z in [10.23,12.33,14.51] {
            for s in [-1.0,1.0] {f.box(c+s*1.2,z,0.12,0.19,-0.35,2.15,trim)}
            mould(f,c,z+0.11,2.1,1.13,1.42,0.13,trim)
        }
        for z in [11.27,13.43] {
            for side in [-1.0,1.0] {
                let rib=Front(m,f.point(c,z),normalize(f.u+f.n*side*0.86))
                mould(rib,0,0,2.08,1.57,1.42,0.12,trim)
            }
            f.box(c,z,0.31,0.31,3.36,3.63,0xa69574)
        }
        // Lay the flags on the same interpolated terrain as the walking surface.
        func floorPoint(_ x:Double,_ z:Double,_ rise:Double)->V {
            let p=f.point(c+x,z)
            return v(p,survey.height(p)-m.offset+rise)
        }
        m.quad(floorPoint(-1.24,10.05,0.07),floorPoint(-1.24,14.95,0.07),
               floorPoint(1.24,14.95,0.07),floorPoint(1.24,10.05,0.07),0x6a655b)
        for row in 0..<8 {for column in 0..<4 {
            let x=Double(column)*0.615-1.23, z=10.06+Double(row)*0.61
            m.quad(floorPoint(x,z,0.084),floorPoint(x,z+0.599,0.084),
                   floorPoint(x+0.604,z+0.599,0.084),floorPoint(x+0.604,z,0.084),
                   [0xa59c8d,0xaaa090,0xa39a87,0x999381][(column*11+row*7+row/3)%4])
        }}
        for i in 0..<16 {
            let x=(Double(i)-7.5)*0.132
            let a=x-0.065, b=x+0.065
            m.quad(v(f.point(c+a,10.11),-0.35),v(f.point(c+b,10.11),-0.35),
                   v(f.point(c+b,10.11),1.99+archHeight(b,1.06,1.38)),
                   v(f.point(c+a,10.11),1.99+archHeight(a,1.06,1.38)),i%2==0 ? 0x4b3324:0x593d29)
        }
        mould(f,c,10.21,1.99,1.06,1.38,0.1,trim)
        for s in [-1.0,1.0] {
            f.box(c+s*1.1,10.15,0.09,0.12,-0.2,1.99,trim)
            f.circle(c+s*0.19,10.19,1.1,0.094,0x241e1b)
            f.circle(c+s*0.19,10.21,1.1,0.056,0xa18553)
            f.circle(c+s*0.19,10.22,1.1,0.035,0x221f1a)
            for h in [0.52,1.65] {
                for j in 0..<4 {
                    f.circle(c+s*(0.39+Double(j)*0.17),10.18,h+0.026,0.014,0x8c836a)
                }
                for d in [-1.0,1.0] {
                    let x=c+s*0.42
                    m.tri(v(f.point(x,10.178),h+0.02),v(f.point(x+s*0.13,10.178),h+0.02),
                          v(f.point(x-s*0.13,10.178),h+0.025+d*0.16),0x231f1e)
                }
                f.box(c+s*0.66,10.14,0.78,0.055,h,h+0.056,0x231f1e)
                f.circle(c+s*0.27,10.18,h+0.03,0.07,0x231f1e)
            }
            f.box(c+s*1.35,14.64,0.25,0.23,-0.5,2.14,trim)
        }
        mould(f,c,14.75,2.1,1.23,1.52,0.21,trim)
        mould(f,c,14.78,2.1,1.49,1.78,0.07,0x988a73)
        f.box(c,14.61,4.5,0.24,3.97,4.09,trim)
        f.panel(c,14.63,0.76,4.2,5.32,0x716757)
        mould(f,c,14.71,5.32,0.38,0.53,0.1,trim)
        f.box(c,14.75,0.94,0.4,4.16,4.29,trim)
        // Tapered carved figure in the upper niche.
        let profile=[(4.29,0.255),(4.38,0.22),(4.82,0.135),(4.97,0.19),(5.05,0.077),
                     (5.12,0.115),(5.22,0.103),(5.29,0.04),(5.30,0.0)]
        func carving(_ i:Int,_ j:Int)->V {
            let a=Double(i)*Double.pi/6, (y,r)=profile[j]
            return v(f.point(c+r*cos(a),14.79+r*sin(a)),y)
        }
        for i in 0..<12 {for j in 0..<profile.count-1 {
            m.quad(carving(i,j),carving(i+1,j),carving(i+1,j+1),carving(i,j+1),trim)
        }}
        for s in [-1.0,1.0] {
            m.tri(v(f.point(c+s*0.16,14.91),4.97),v(f.point(c+s*0.15,14.93),4.75),v(f.point(c,15),4.91),0xb8ac95)
        }
        func window(_ face:Front,_ x:Double,_ z:Double,_ bottom:Double,_ spring:Double,_ r:Double,_ lights:Int,_ bell:Bool=false) {
            let rise=r*(lights==5 ? 0.94:1.26)
            let shade=bell ? 0x242323:glass
            let border=min(0.135,r*0.23)
            face.panel(x,z+0.035,2*r,bottom,spring,shade)
            let mid=v(face.point(x,z+0.035),spring)
            for i in 0..<24 {
                m.tri(mid,curve(face,x,z+0.035,spring,r,rise,i),curve(face,x,z+0.035,spring,r,rise,i+1),shade)
            }
            mould(face,x,z+0.09,spring,r,rise,border,trim)
            mould(face,x,z+0.12,spring,r+border,rise+border,border*0.34,0x948978)
            for side in [-1.0,1.0] {
                face.box(x+side*(r+border/2),z+0.055,border,0.12,bottom,spring,trim)
            }
            face.box(x,z,r*2+border*3.1,0.34,bottom-border,bottom,trim)
            let w=2*r/Double(lights)
            for i in 1..<lights {
                let t=Double(i)*w-r
                face.box(x+t,z+0.084,0.078,0.085,bottom,spring+archHeight(t,r,rise),trim)
            }
            if lights>1 {
                for i in 0..<lights {
                    let t=(Double(i)+0.5)*w-r
                    mould(face,x+t,z+0.092,spring-0.1*w,w*0.46,w*0.58,0.055,trim)
                }
                face.panel(x,z+0.076,r*2,spring-0.15*w,spring-0.09*w,trim)
            }
            if lights>=3 {
                for i in 1..<lights {
                    let t=Double(i)*w-r
                    let y=spring+archHeight(t,r,rise)*0.63
                    face.circle(x+t,z+0.14,y,w*0.23,trim)
                    face.circle(x+t,z+0.15,y,w*0.147,glass)
                }
            }
            if bell {
                for h in stride(from:bottom+0.1,to:spring,by:0.145) {face.panel(x,z+0.055,2*r,h,h+0.036,0x756e61)}
                face.box(x,z+0.11,2*r,0.11,bottom+1.35,bottom+1.49,trim)
            } else if lights>=3 {
                for h in stride(from:bottom+0.46,to:spring-0.1,by:0.46) {face.panel(x,z+0.047,2*r,h,h+0.019,0x948875)}
            }
        }
        for s in [-1.0,1.0] {window(f,c+s*1.14,14.6,4.36,5.25,0.21,1)}
        f.box(2.2,0,0.076,0.076,25,31.25,0xc0c1bb)
        for dir in [f.u,-f.u,f.n,-f.n] {
            let face=Front(m,centre,dir)
            for h in [12.4,18.97,24.94,25.72] {face.box(0,4.56,9.5,0.28,h-0.19,h,trim)}
            for i in -2...2 {
                let x=Double(i)*2.02
                face.box(x,4.43,1.05,0.42,25.9,26.8,stone)
                face.box(x,4.43,1.15,0.51,26.8,26.92,trim)
            }
            for j in [-1.0,1.0] {
                face.box(4.29*j,4.56,0.55,0.5,9,25.55,0xc3b69e)
                window(face,j*1.42,4.56,19.48,22.68,0.97,2,true)
            }
            window(face,0,4.56,12.76,14.63,1.15,3)
            if abs(dir.x)>0.9 {
                let clock=17.33
                face.circle(0,4.75,clock,1.61,0xb19c65)
                face.circle(0,4.78,clock,1.53,0x1d2634)
                func radial(_ a:Double,_ length:Double,_ offset:Double,_ depth:Double)->V {
                    v(face.point(length*sin(a)+offset*cos(a),depth),clock+length*cos(a)-offset*sin(a))
                }
                func stroke(_ a:Double,_ start:Double,_ end:Double,_ w:Double,_ depth:Double) {
                    m.quad(radial(a,start,-w,depth),radial(a,end,-w,depth),radial(a,end,w,depth),radial(a,start,w,depth),0xe4c57c)
                }
                for i in 0..<60 {
                    let t=Double(i)*Double.pi/30
                    stroke(t,i%5==0 ? 1.06:1.36,1.46,i%5==0 ? 0.045:0.012,4.81)
                }
                stroke(0,-0.23,1.22,0.036,4.84)
                stroke(-Double.pi/2,-0.19,0.91,0.057,4.85)
                face.circle(0,4.87,clock,0.103,0xffdb8b)
                let s=dir.x>0 ? 1.0 : -1.0
                let end=s>0 ? 12.33:12.77, dx=s>0 ? 0.885:0.615
                window(face,dx,end,2.18,6.83,2.13,5)
                for j in [-1.0,1.0] {
                    face.box(dx+4.18*j,end+0.12,0.75,0.78,-0.65,8.9,stone)
                    for h in [0.56,3.8,6.3,8.9] {face.box(dx+4.18*j,end+0.12,0.85,0.92,h,h+0.17,trim)}
                    let p=v(face.point(dx+j*4.92,end+0.06),10.02), q=v(face.point(dx,end+0.06),11.91)
                    m.quad(p,q,q+V(0,0.26,0),p+V(0,0.26,0),trim)
                }
                face.panel(dx,end+0.055,0.16,9.89,10.87,0x4f4a44)
                let aisle=s>0 ? 10.06:7.32
                for i in 0..<5 {
                    let x = -6.48-Double(i)*4.2
                    window(face,s*x,4.14,8.59,10.16,0.68,2)
                    if i != 2 || s<0 {window(face,s*x,aisle,1.52,4.15,1.04,3)}
                    face.box(s*(x-1.95),aisle+0.09,0.54,0.59,-0.6,5.98,0xc4b79e)
                    for h in [0.68,3.52,5.98] {face.box(s*(x-1.95),aisle+0.1,0.65,0.68,h,h+0.14,trim)}
                }
                for i in 0..<12 {face.box(s*(-5.2-Double(i)*1.78),4.09,0.96,0.35,11.46,12.05,stone)}
                for x in (s>0 ? [8.05,12.95,17.85]:[7.6,11.6,15.6,19.6]) {
                    window(face,s*x,s>0 ? 3.91:4.57,2.18,5.48,s>0 ? 1.03:0.48,s>0 ? 3:1)
                }
            } else {
                window(face,dir.y>0 ? 0:0.33,dir.y>0 ? 25.22:21.85,2.2,6.53,2.12,5)
            }
        }
        // Roadside stretch of the west churchyard boundary, ending before the gate.
        let start=town.churchyard.last!, end=town.churchyard[0]
        let wall=Front(m,start,end-start)
        let count=Int(ceil(distance(start,end)/0.23)), step=distance(start,end)/Double(count)
        for i in 0..<count {
            let x=(Double(i)+0.5)*step, p=wall.point(x,0)
            let base=survey.height(p)-m.offset
            wall.box(x,0,step+0.002,0.36,base-0.18,base+0.84,stone)
            wall.box(x,0,step-0.007,0.42,base+0.84,base+0.95,[0x914f37,0x985e49,0x834c3a,0x99624a][i%4])
            if i%2==0 {registerChurchCover(p,0.2,0.95)}
        }
        let lamp=wall.point(1.45,-0.36)
        let post=Front(m,lamp,wall.u), ground=survey.height(lamp)-m.offset
        post.box(0,0,0.15,0.15,ground-0.1,ground+0.81,0x313735)
        post.box(0,0,0.083,0.083,ground+0.81,ground+4.35,0x303935)
        post.box(0,-0.29,0.065,0.63,ground+4.32,ground+4.39,0x303935)
        post.box(0,-0.58,0.06,0.06,ground+4.11,ground+4.36,0x303935)
        post.box(0,-0.58,0.36,0.36,ground+4.04,ground+4.14,0x27302e)
        post.box(0,-0.58,0.26,0.26,ground+3.89,ground+4.04,0xdedbc7)
        registerChurchCover(lamp,0.09,4.35)
        // Illustrative churchyard markers, kept away from mapped paths and walls.
        let paths=town.roads.flatMap { road in
            zip(road.points,road.points.dropFirst()).filter {distance($0.0,centre)<170}
        }
        let stems=canopySamples.map{P($0.x,$0.y)}.filter{distance_squared($0,centre)<10000}
        for i in -15...20 {for j in 0...18 {
            let seed=Double(i*437+j*173)
            if sin(seed)<(-0.57) {continue}
            let p=f.point(Double(i)*2.8+0.27*cos(seed),16+Double(j)*2.95+0.54*sin(seed))
            guard inside(p,town.churchyard) && distance(p,viewpoints[1].p)>2 else {continue}
            if stems.contains(where:{distance_squared(p,$0)<1.21}) {continue}
            let wallDistance=dot(p-start,wall.n)
            if dot(p-start,wall.u)>0 && wallDistance > -1.35 {continue}
            if paths.contains(where:{ a,b in
                let d=b-a, t=min(1,max(0,dot(p-a,d)/max(0.001,dot(d,d))))
                return distance_squared(p,a+t*d)<3.8
            }) {continue}
            let marker=Front(m,p,f.n+f.u*0.15*sin(seed))
            let base=survey.height(p)-m.offset, h=base+0.75+0.3*cos(seed)
            let tint=[0xa69e8c,0x847e75,0xbfb8ab,0x78766e][abs(i+j)%4]
            let radius=0.285+0.055*sin(seed*3.1)
            marker.box(0,0,radius*2,0.16,base-0.16,h,tint)
            let kind=abs(3*i+7*j)%6
            if kind<4 {
                let rise=kind==0 ? 0.075:0.19
                func rim(_ k:Int,_ side:Double)->V {
                    let a=Double(k)*Double.pi/8
                    return v(marker.point(radius*cos(a),side*0.08),h+rise*sin(a))
                }
                for k in 0..<8 {
                    for side in [-1.0,1.0] {m.tri(v(marker.point(0,side*0.08),h),rim(k,side),rim(k+1,side),tint)}
                    m.quad(rim(k,-1),rim(k+1,-1),rim(k+1,1),rim(k,1),tint)
                }
            } else {
                marker.box(0,0,radius*1.52,0.14,h,h+0.09,tint)
                marker.box(0,0,radius*2.35,0.34,base-0.09,base+0.12,tint)
            }
            registerChurchCover(p,radius,h+0.12-base)
        }}
    }
}

func checkChurch() {
    let c=StMary.porch
    func at(_ z:Double)->P {StMary.point(c,z)}
    var visit=Run(exploring:true)
    visit.position=at(16)
    visit.yaw=atan2(StMary.south.x,StMary.south.y)
    for _ in 0..<220 {_=visit.advance(Run.step,Controls(move:P(0,1)))}
    let depth=dot(visit.position-StMary.centre,StMary.south)
    print("Porch entry reached \(depth) m from crossing")
    precondition(depth<10.7 && depth>10.3 && world.clear(visit.position))
    precondition(!world.clear(StMary.point(c+1,12)) && !world.clear(StMary.point(c-1.7,13)))
    let eye=world.survey.point(at(15.8),1.67), inner=world.survey.point(at(11.25),1.67)
    precondition(world.unobstructed(eye,inner))
    let door=world.contact(eye,world.survey.point(at(8.7),1.67))!
    precondition(abs(dot(P(door.point.x,door.point.z)-StMary.centre,StMary.south)-10.06)<0.02)
    let ceiling=world.contact(inner,inner+V(0,5,0))!
    precondition(abs(ceiling.point.y-door.point.y-1.95)<0.5)
    let tower=world.contact(world.survey.point(StMary.centre,34),world.survey.point(StMary.centre,19))!
    precondition(abs(tower.point.y-world.survey.height(StMary.centre)-25.9)<0.5)
    let wall=(world.town.churchyard.last!+world.town.churchyard[0])/2
    precondition(!world.clear(wall) && world.clear(StMary.point(-18.9,47.5)))
    let hit=world.contact(world.survey.point(wall,2),world.survey.point(wall,0.2))!
    precondition(abs(hit.point.y-world.survey.height(wall)-0.95)<0.12)
    for t in world.canopySamples {
        let p=P(t.x,t.y)
        if distance_squared(p,StMary.centre)>10000 {continue}
        for (marker,_) in world.churchCover[PKey(floor(p/20))] ?? [] {
            if distance_squared(marker,wall)>110 {precondition(distance_squared(marker,p)>=1.21)}
        }
    }
    print("Validated St Mary’s porch route, bench, jamb, door, vault, tower, roadside wall and marker spacing")
}
