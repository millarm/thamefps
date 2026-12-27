import Cocoa
import MetalKit
import SceneKit
import simd

/// Local x points towards the bonnet, z across the car. All dimensions in metres.
final class MotorCar {
    let p,u,n:P, id:Int, paint:Int, base:Double, grade:P
    var vertices=[Vertex]()
    var hull=[(V,V,V)]()
    private var solid=true
    static let centres=[-1.34,-0.65,0,0.65,1.34]
    func blocks(_ q:P)->Bool {
        let d=q-p
        return Self.covers(d,u)
    }
    static func covers(_ d:P,_ u:P)->Bool {
        if length_squared(d)>6.25 {return false}
        return centres.contains {length_squared(d-u*$0)<1.15*1.15}
    }
    var probe:V {v(p,base+1.24)}
    init(_ p:P,_ u:P,_ paint:Int,_ id:Int,_ survey:Survey,_ surface:Double) {
        self.p=p;self.u=u;self.n=P(-u.y,u.x);self.id=id;self.paint=paint
        let a=u*1.31,b=P(-u.y,u.x)*0.768
        let y=[p-a-b,p-a+b,p+a-b,p+a+b].map{survey.height($0)+surface}
        base=y.reduce(0,+)/4-0.007
        grade=P((y[2]+y[3]-y[0]-y[1])/5.24,(y[1]+y[3]-y[0]-y[2])/3.072)
        build()
    }
    /// A shared body in its own coordinates, for the cars along the kerbs.
    init(shape:Int,paint:Int,distant:Bool) {
        p = .zero;u=P(1,0);n=P(0,1);id=shape;self.paint=paint;base=0;grade = .zero
        if distant {silhouette()} else {build()}
    }
    func world(_ pt:V)->V {v(p+u*pt.x+n*pt.z,base+pt.y+dot(grade,P(pt.x,pt.z)))}
    func quad(_ a:V,_ b:V,_ c:V,_ d:V,_ tint:Int,_ finish:Int=0,_ smooth:[V]?=nil) {
        let color=SIMD3<Float>(Float(tint>>16),Float((tint>>8)&255),Float(tint&255))/255
        let points=[a,b,c,d].map(world)
        for start in [0,2] {
            let i=start,j=start+1,k=(start+2)%4
            let normal=cross(points[j]-points[i],points[k]-points[i])
            if length_squared(normal)<1e-14 {continue}
            if solid {hull.append((points[i],points[j],points[k]))}
            for h in [i,j,k] {
                var out=normal
                if let smooth {
                    let s=smooth[h]
                    out=v(u*(s.x-grade.x*s.y)+n*(s.z-grade.y*s.y),s.y)
                }
                var uv=SIMD2<Float>(-Float(finish+1),Float(id))
                if finish==6 || finish==7 {
                    let local=[a,b,c,d][h]
                    uv+=SIMD2<Float>(Float(local.x-(local.x>0 ? 1.31:-1.31)),Float(local.y-0.326))
                }
                if finish==5 {
                    let local=[a,b,c,d][h]
                    // Preserve the probe and material in the integer part.
                    // Local coordinates keep the lettering level on sloping bays.
                    let sign=local.x>0 ? -1.0:1.0
                    uv+=SIMD2<Float>(Float(sign*local.z),Float(0.43-local.y))
                }
                vertices.append(Vertex(pos:SIMD3<Float>(points[h]),normal:SIMD3<Float>(normalize(out)),
                    rgb:color*color,uv:uv))
            }
        }
    }
    func box(_ centre:V,_ size:V,_ tint:Int,_ finish:Int=0) {
        let a=centre-size/2,b=centre+size/2
        for i in 0..<3 {
            let j=(i+1)%3,k=(i+2)%3
            for x in [a[i],b[i]] {
                var q=a;q[i]=x
                var r=q;r[j]=b[j]
                var s=r;s[k]=b[k]
                var t=q;t[k]=b[k]
                quad(q,r,s,t,tint,finish)
            }
        }
    }
    private let trim=0x171b20, glass=0x182732, alloy=0xb3b6ba
    private func build() {
        let estate=id%3==1, sport=id%3==2
        let roof=estate ? 1.57:(sport ? 1.39:1.48)
        let rear=estate ? -1.61:(sport ? -1.04:-1.35)
        let pillar=sport ? -0.65:-0.37
        func width(_ x:Double)->Double {
            let t=max(0,(abs(x)-1.65)/0.46)
            return 0.878-0.169*t*t
        }
        // Curved shoulder, sills and semicircular wheel well cutouts.
        var cuts=[-2.09,-2.05,-1.98,-1.88,-1.74,-0.75,pillar,0.12,0.64,1.74,1.88,1.98,2.05,2.09]
        for x in [-1.31,1.31] {
            cuts += [x-0.382,x+0.382]
            for j in 0...16 {cuts.append(x+0.375*cos(Double(j)*Double.pi/16))}
        }
        cuts.sort()
        func crest(_ x:Double)->Double {0.922-0.052*x-0.042*pow(max(0,x-1.4),2)}
        func ring(_ x:Double,_ side:Double)->[V] {
            let inside=abs(abs(x)-1.31)
            let bottom=inside<0.378 ? 0.32+sqrt(max(0,0.375*0.375-inside*inside)):0.185+max(0,abs(x)-1.72)*0.22
            let top=crest(x), w=width(x)
            let flare=0.024*exp(-inside*inside*5)
            return [V(x,bottom,side*(w-0.043+flare)),V(x,bottom+0.035,side*(w-0.009+flare)),
                    V(x,bottom+(top-bottom)*0.57,side*(w+flare)),
                    V(x,top-0.072,side*(w+0.002)),V(x,top-0.024,side*(w-0.024)),V(x,top,side*(w-0.067))]
        }
        for (x,y) in zip(cuts,cuts.dropFirst()) {
            for s in [-1.0,1.0] {
                let a=ring(x,s), b=ring(y,s)
                for j in 0..<5 {
                    let black=j==0 && (abs(x)<0.93 || estate)
                    func bodyNormal(_ t:Double,_ row:Int)->V {
                        let corner=max(abs(t)-1.65,0)*1.6
                        let rise=[-0.7,-0.23,0.015,0.21,0.8,2.1][row]
                        return normalize(V(t<0 ? -corner:corner,rise,s))
                    }
                    quad(a[j],b[j],b[j+1],a[j+1],black ? trim:paint,black ? 0:1,
                         [bodyNormal(x,j),bodyNormal(y,j),bodyNormal(y,j+1),bodyNormal(x,j+1)])
                }
                quad(a[0],b[0],V(y,b[0].y,s*0.638),V(x,a[0].y,s*0.638),trim)
            }
            // Pressed bonnet. End the shoulder creases at
            // the windscreen seals, with a reveal above each light unit.
            let zs=[-1.0,-0.965,-0.82,-0.755,-0.704,0,0.704,0.755,0.82,0.965,1.0]
            func lid(_ t:Double,_ z:Double)->V {
                let v=ring(t,1)[5]
                let crown=sin(Double.pi*max(0,min(1,(t-1.17)/0.92)))
                let fold=exp(-pow((abs(z)-0.755)/0.052,2))
                return V(t,v.y+crown*(0.048*(1-z*z)+0.012*fold),v.z*z)
            }
            func normal(_ t:Double,_ z:Double)->V {
                let along=lid(t+0.006,z)-lid(t-0.006,z)
                let across=lid(t,z+0.032)-lid(t,z-0.032)
                return normalize(cross(across,along))
            }
            if y>1.17 {
                for k in 0..<zs.count-1 {
                    let a=zs[k],b=zs[k+1]
                    let tint=(k==0 || k==zs.count-2) && x>1.88 ? trim:paint
                    quad(lid(x,a),lid(x,b),lid(y,b),lid(y,a),tint,1,
                         [normal(x,a),normal(x,b),normal(y,b),normal(y,a)])
                }
            } else {
                quad(ring(x,-1)[5],ring(x,1)[5],ring(y,1)[5],ring(y,-1)[5],paint,1)
            }
        }
        box(V(0,0.46,0),V(3.96,0.55,1.29),trim)
        // The greenhouse narrows towards a crowned roof. Use the same
        // parameterisation for the pillars, side glass and rubber seals.
        let back = -2.01, front=1.17
        func cabin(_ x:Double,_ t:Double,_ z:Double)->V {
            let rise=crest(x)+(roof-0.054-crest(x))*t
            let w=(width(x)-0.055)*(1-t)+(0.666-0.021*x*x)*t
            return V(x,rise+0.048*(1-z*z)*t,z*w)
        }
        for s in [-1.0,1.0] {
            func side(_ t:Double,_ r:Double)->V {
                let l=back+(rear-back)*t, h=front+(0.29-front)*t
                let x=r<0 ? pillar+(pillar-l)*r:pillar+(h-pillar)*r
                return cabin(x,t,s)
            }
            let spans=[-1.0,-0.89,-0.65,-0.38,-0.052,0.053,0.44,0.74,0.936,1.0]
            let levels=[0.0,0.027,0.079,0.42,0.76,0.916,0.956,1]
            for i in 0..<spans.count-1 {for j in 0..<levels.count-1 {
                let a=spans[i],b=spans[i+1],t=levels[j],h=levels[j+1]
                let edge=i==0 || i==8 || j==6
                let rubber=i==4 || j==1 || j==5
                let tint=edge ? paint:(j==0 ? alloy:(rubber ? trim:glass))
                func paneNormal(_ t:Double,_ r:Double)->V {
                    let x=side(t,r).x
                    return normalize(V(x*0.095,0.22+0.21*t-0.064*x,s))
                }
                quad(side(t,a),side(t,b),side(h,b),side(h,a),tint,edge ? 1:(j==0 ? 3:(rubber ? 0:2)),
                     [paneNormal(t,a),paneNormal(t,b),paneNormal(h,b),paneNormal(h,a)])
            }}
        }
        for end in [0,1,2] {
            let xs=[-1.0,-0.95,-0.88,-0.66,-0.33,0,0.33,0.66,0.88,0.95,1]
            let ts=[0.0,0.064,0.30,0.54,0.80,0.94,1.0]
            func pane(_ t:Double,_ z:Double)->V {
                if end==1 {
                    return cabin(rear+(0.29-rear)*t,1,z)+V(0,0.034*sin(t*Double.pi),0)
                }
                let x=end==0 ? back+(rear-back)*t:front+(0.29-front)*t
                var p=cabin(x,t,z)
                p.x += (end==0 ? -0.055:0.096)*(1-z*z)*sin(t*Double.pi)
                return p
            }
            func normal(_ t:Double,_ z:Double)->V {
                normalize(cross(pane(t+0.001,z)-pane(t-0.001,z),pane(t,z+0.001)-pane(t,z-0.001)))
            }
            if end != 1 {
                solid=false
                func blade(_ start:P,_ finish:P,_ width:Double,_ lift:Double) {
                    func edge(_ i:Int,_ s:Double)->V {
                        let q=start+(finish-start)*Double(i)/10
                        let t=q.y+width*s
                        return pane(t,q.x)+V(end==0 ? -lift:lift,lift,0)
                    }
                    for i in 0..<10 {
                        quad(edge(i,-1),edge(i,1),edge(i+1,1),edge(i+1,-1),0x11151a)
                    }
                }
                if end==0 {
                    blade(P(0,0.059),P(0.473,0.151),0.021,0.022)
                    blade(P(0.175,0.155),P(0.778,0.159),0.014,0.014)
                } else {
                    for z in [-0.77,-0.045] {
                        blade(P(z,0.034),P(z+0.37,0.107),0.013,0.023)
                        blade(P(z+0.014,0.089),P(z+0.694,0.122),0.009,0.014)
                    }
                }
                solid=true
            }
            for i in 0..<xs.count-1 {for j in 0..<ts.count-1 {
                let a=xs[i],b=xs[i+1],t=ts[j],h=ts[j+1]
                let edge=end==1 || i==0 || i==9
                let rubber=i==1 || i==8 || j==0 || j==5
                quad(pane(t,a),pane(t,b),pane(h,b),pane(h,a),edge ? paint:(rubber ? trim:glass),
                     edge ? 1:(rubber ? 0:2),[normal(t,a),normal(t,b),normal(h,b),normal(h,a)])
            }}
        }
        for s in [-1.0,1.0] {
            let a=ring(s*2.09,-1), b=ring(s*2.09,1)
            for i in 0..<5 {quad(a[i],a[i+1],b[i+1],b[i],i==0 ? trim:paint,i==0 ? 0:1)}
            box(V(0.82,0.967,s*0.872),V(0.113,0.055,0.20),trim)
            // Elliptical mirror shell with a black gasket and inset glass.
            func mirror(_ j:Int,_ x:Double,_ r:Double)->V {
                let a=Double(j)*Double.pi/8
                return V(x-0.022*r*cos(a),1.023+0.065*r*sin(a),s*(0.993+0.108*r*cos(a)))
            }
            func mirrorNormal(_ j:Int,_ r:Double)->V {
                let p=mirror(j,0.735,r)
                return normalize(V(-1,(p.y-1.023)/1.2,-s*0.204+(p.z-s*0.993)/1.2))
            }
            func shellNormal(_ j:Int,_ k:Int)->V {
                let a=Double(j)*Double.pi/8
                let h=[1.0,0.78,0.45,0.0][k]
                let r=sqrt(1-h*h)
                return normalize(V(h,r*1.65*sin(a),s*(0.204*h+r*cos(a))))
            }
            let arcs=[(0.884,0.001),(0.864,0.61),(0.824,0.91),(0.768,1.0),(0.732,0.97),(0.73,0.843),(0.739,0.794),(0.735,0.0)]
            for j in 0..<16 {
                for k in 0..<arcs.count-1 {
                    let (x,r)=arcs[k],(y,t)=arcs[k+1]
                    let casing=k<3 && j<8
                    let smooth=k<3 ? [shellNormal(j,k),shellNormal(j+1,k),shellNormal(j+1,k+1),shellNormal(j,k+1)]:nil
                    quad(mirror(j,x,r),mirror(j+1,x,r),mirror(j+1,y,t),mirror(j,y,t),
                         k==6 ? glass:(casing ? paint:trim),k==6 ? 8:(casing ? 1:0),
                         k==6 ? [mirrorNormal(j,r),mirrorNormal(j+1,r),mirrorNormal(j+1,t),mirrorNormal(j,t)]:smooth)
                }
            }
            for x in [-1.31,1.31] {wheel(x,s)}
        }
        solid=false
        details(pillar,roof,rear)
    }
    // Build after the solid skin has been uploaded. Keep panels and seats
    // inside the collision envelope and out of the street shadow caster.
    func cabinFurniture()->[Vertex] {
        precondition(vertices.isEmpty && !solid)
        let charcoal=0x32353a, cloth=[0x555962,0x67605a,0x494e58,0x56595b][id%4]
        let top=id%3==1 ? 1.38:(id%3==2 ? 1.225:1.32)
        // Rounded rectangular cross sections, with a shallower crown and
        // narrowing shoulders. Positive X faces the windscreen.
        func cushion(_ centre:V,_ depth:Double,_ width:Double,_ height:Double,_ lean:Double,_ tint:Int) {
            let profile=[(0.0,0.82),(0.14,1.0),(0.78,0.94),(0.95,0.77),(1.0,0.52)]
            func point(_ level:Int,_ j:Int)->V {
                let (t,r)=profile[level],a=Double(j)*Double.pi/4
                func rounded(_ f:Double)->Double {copysign(sqrt(abs(f)),f)}
                return centre+V(0.5*depth*r*rounded(cos(a))-lean*t,height*t,0.5*width*r*rounded(sin(a)))
            }
            func normal(_ k:Int,_ j:Int)->V {
                let a=Double(j)*Double.pi/4
                let lift=[-0.1,0.0,0.18,0.83,1.0][k]
                return normalize(V((1-abs(lift))*cos(a),lift+lean*cos(a),(1-abs(lift))*sin(a)))
            }
            for j in 0..<8 {
                for k in 0..<4 {
                    let seam=j==0 || j==7
                    quad(point(k,j),point(k+1,j),point(k+1,j+1),point(k,j+1),seam ? tint:charcoal,0,
                         [normal(k,j),normal(k+1,j),normal(k+1,j+1),normal(k,j+1)])
                }
                quad(point(4,j),point(4,j+1),centre+V(-lean,height,0),point(4,j),tint)
            }
        }
        // Dark door cards and parcel shelf cover the painted inner sill.
        for s in [-1.0,1.0] {
            for x in [-1.65,-0.95,-0.25,0.45] {
                func edge(_ x:Double,_ z:Double)->V {V(x,0.93-0.052*x,z*s)}
                quad(edge(x,0),edge(x+0.70,0),edge(x+0.70,0.774),edge(x,0.774),charcoal)
            }
            for row in [0,1] {
                let x=row==0 ? -0.12:-1.01, z=0.393*s
                let h=top-(row==0 ? 0:0.065)
                cushion(V(x,0.91,z),0.205,row==0 ? 0.53:0.62,h-1.10,0.071,cloth)
                for post in [-0.069,0.069] {
                    box(V(x-0.063,h-0.17,z+post),V(0.013,0.082,0.013),0x97989a)
                }
                cushion(V(x-0.069,h-0.15,z),0.146,0.266,0.15,0.006,cloth)
            }
        }
        box(V(-1.43,1.012,0),V(0.75,0.038,1.31),charcoal)
        box(V(0.755,0.901,0),V(0.475,0.127,1.396),charcoal)
        // Raised instrument hood with a rolled upper edge and paired vents.
        func hood(_ i:Int,_ x:Double)->V {
            let a=Double(i)*Double.pi/12
            return V(x,0.955+0.079*sin(a),0.39+0.19*cos(a))
        }
        for i in 0..<12 {
            quad(hood(i,0.51),hood(i+1,0.51),hood(i+1,0.76),hood(i,0.76),trim)
            quad(hood(i,0.51),hood(i+1,0.51),V(0.51,0.955,0.39),hood(i,0.51),0x21272a)
        }
        for side in [-1.0,1.0] {
            for j in 0..<3 {
                box(V(0.697,0.966,side*0.562+Double(j)*0.024),V(0.114,0.005,0.014),trim)
            }
        }
        box(V(0.51,0.981,0),V(0.056,0.147,0.244),trim)
        box(V(0.478,0.983,0),V(0.009,0.119,0.219),0x233541)
        // Viewed from the driver's seat, +Z is the UK offside.
        let hub=V(0.383,0.981,0.39),up=normalize(V(0.36,1,0)),across=V(0,0,1)
        let axis=cross(up,across)
        func rim(_ j:Int,_ k:Int)->V {
            let a=Double(j)*Double.pi/12,b=Double(k)*Double.pi/3
            return hub+(up*cos(a)+across*sin(a))*(0.166+0.018*cos(b))+axis*(0.018*sin(b))
        }
        for j in 0..<24 {for k in 0..<6 {
            quad(rim(j,k),rim(j+1,k),rim(j+1,k+1),rim(j,k+1),trim)
        }}
        box(hub,V(0.071,0.119,0.14),charcoal)
        box(hub,V(0.032,0.036,0.33),trim)
        box(hub+V(-0.02,-0.064,0),V(0.03,0.139,0.038),trim)
        let roof=id%3==1 ? 1.57:(id%3==2 ? 1.39:1.48)
        box(V(0.293,roof-0.095,0),V(0.024,0.149,0.024),trim)
        box(V(0.294,roof-0.149,0),V(0.047,0.078,0.222),trim)
        defer {vertices.removeAll()}
        return vertices
    }
    private func wheel(_ x:Double,_ side:Double) {
        let slices=28
        func rim(_ t:Double,_ radius:Double,_ depth:Double)->V {
            V(x+radius*cos(t),0.326+radius*sin(t),side*depth)
        }
        let profile=[(0.0,0.65),(0.295,0.65),(0.326,0.68),(0.326,0.842),
                     (0.306,0.867),(0.253,0.879),(0.229,0.87),(0.218,0.88),(0.20,0.88),(0.199,0.845),(0,0.845)]
        for j in 0..<slices {
            let a=Double(j)*2*Double.pi/Double(slices), b=Double(j+1)*2*Double.pi/Double(slices)
            for k in 0..<profile.count-1 {
                let (r,z)=profile[k], (h,w)=profile[k+1]
                let metal=k>=6 && k<9
                quad(rim(a,r,z),rim(a,h,w),rim(b,h,w),rim(b,r,z),metal ? alloy:(k==9 ? 0x383a3f:0x1c1d20),metal ? 3:(k==9 ? 0:6))
            }
        }
        solid=false
        // A turned rotor sits behind the rim, with a fixed caliper at
        // the trailing edge. Only the continuous wheel shell stops shots.
        for j in 0..<slices {
            let a=Double(j)*2*Double.pi/Double(slices), b=Double(j+1)*2*Double.pi/Double(slices)
            quad(rim(a,0.174,0.851),rim(b,0.174,0.851),rim(b,0.079,0.851),rim(a,0.079,0.851),0x6a6865,7)
            quad(rim(a,0.179,0.852),rim(b,0.179,0.852),rim(b,0.174,0.852),rim(a,0.174,0.852),0x44403d)
        }
        for j in -3..<3 {
            let a=Double.pi+Double(j)*0.154,b=a+0.154
            let r=abs(j)==3 || j==2 ? 0.145:0.115
            quad(rim(a,0.191,0.863),rim(b,0.191,0.863),rim(b,r,0.863),rim(a,r,0.863),
                 id%3==2 ? 0xa1271c:0x45484b)
        }
        let count=id%2==0 ? 10:7
        for j in 0..<count {
            let a=Double(j)*2*Double.pi/Double(count)
            let width=count==7 ? 0.185:0.109
            let bevel=[(-1.0,0.867),(-0.88,0.884),(-0.61,0.891),(0.52,0.891),(0.84,0.885),(1.0,0.867)]
            func spoke(_ i:Int,_ outer:Bool)->V {
                let (t,d)=bevel[i]
                let angle=a+(outer ? width*t+0.115:0.247*t)
                return rim(angle,outer ? 0.208:0.047,d+(outer ? -0.005:0.004))
            }
            for k in 0..<5 {
                let tone=[0x44474c,0x93989d,0xc0c4c6,0x848991,0x40444b][k]
                quad(spoke(k,false),spoke(k+1,false),spoke(k+1,true),spoke(k,true),tone,k==2 ? 3:0)
            }
            let b=a+2*Double.pi/Double(count)
            quad(rim(a,0.063,0.889),rim(b,0.063,0.889),rim(b,0.055,0.897),rim(a,0.055,0.897),0x696b6c)
            quad(rim(a,0.055,0.897),rim(b,0.055,0.897),rim(b,0.036,0.9),rim(a,0.036,0.9),alloy,3)
            quad(rim(a,0.036,0.9),rim(b,0.036,0.9),rim(b,0.03,0.901),rim(a,0.03,0.901),0x777a7e,3)
            quad(rim(a,0.03,0.901),rim(b,0.03,0.901),rim(b,0,0.901),rim(a,0,0.901),trim)
        }
        for j in 0..<5 {
            let t=Double(j)*2*Double.pi/5
            let bolt=rim(t,0.049,0.903)
            for k in 0..<6 {
                func edge(_ i:Int)->V {
                    let a=Double(i)*Double.pi/3
                    return bolt+V(cos(a),sin(a),0)*0.008
                }
                quad(bolt,edge(k),edge(k+1),bolt,trim)
            }
        }
        solid=true
    }
    private func details(_ pillar:Double,_ roof:Double,_ rear:Double) {
        for s in [-1.0,1.0] {
            for x in [pillar+0.179,-1.05] {
                box(V(x,0.805-0.052*x,0.893*s),V(0.171,0.042,0.026),trim)
                box(V(x,0.812-0.052*x,0.912*s),V(0.163,0.026,0.039),paint,1)
            }
            for x in [pillar,0.94,-0.934] {
                let z=(abs(x)>0.88 ? 0.897:0.882)*s
                let top=0.885-0.052*x
                box(V(x,(top+0.265)/2,z),V(0.006,top-0.265,0.004),0x212228)
            }
            box(V(0,0.222,s*0.866),V(1.86,0.061,0.055),trim)
            fascia(s)
        }
        box(V(rear-0.066,roof-0.067,0),V(0.195,0.043,1.275),paint,1)
        box(V(rear-0.166,roof-0.075,0),V(0.012,0.025,0.385),0xae1322,4)
    }

    // Parameterise the face and the outer wing together. The strip curves
    // around the corner so light guides remain continuous in profile.
    private func fascia(_ s:Double) {
        let front=s>0, sport=id%3==2, estate=id%3==1
        let dark=0x101419, chrome=0x8e979e
        func point(_ z:Double,_ h:Double,_ lift:Double)->V {
            let u=abs(z)
            if u<=0.71 {
                return V(s*(2.09+0.026*(1-pow(u/0.71,2))+lift),h,z)
            }
            let t=(u-0.71)/0.31
            let x=2.09-0.28*t
            let w=0.878-0.169*pow((x-1.65)/0.46,2)
            let sign=z<0 ? -1.0:1.0
            return V(s*(x+lift*(1-t)),h,sign*(w+0.012+lift*t))
        }
        // Subdivide horizontal bands to follow the convex front and tail.
        func band(_ lo:Double,_ hi:Double,_ bottom:Double,_ top:Double,
                  _ inset:Double,_ offset:Double,_ color:Int,_ finish:Int=0,_ side:Double=1) {
            let count=max(1,Int(ceil((hi-lo)/0.105)))
            func edge(_ i:Int,_ upper:Bool)->V {
                let t=Double(i)/Double(count)
                var z=lo+(hi-lo)*t
                if upper {z+=inset*(1-2*t)}
                return point(z*side,upper ? top:bottom,offset)
            }
            for i in 0..<count {
                quad(edge(i,false),edge(i+1,false),edge(i+1,true),edge(i,true),color,finish)
            }
        }
        // Rolled lower lip and pronounced bumper shoulder.
        solid=true
        let profile=[(0.263,0.001),(0.286,0.012),(0.31,0.014),(0.338,0.002),
                     (0.454,0.009),(0.491,0.013),(0.522,0.004),(0.537,0.001)]
        for j in 0..<profile.count-1 {
            let (y,d)=profile[j],(h,e)=profile[j+1]
            for i in -7..<7 {
                let l=Double(i)*0.1,r=l+0.1
                quad(point(l,y,d),point(r,y,d),point(r,h,e),point(l,h,e),
                     j<2 ? trim:paint,j<2 ? 0:1)
            }
        }
        solid=false
        band(-0.664,0.664,0.286,0.295,0.012,0.016,chrome,3)
        if front {
            let span=estate ? 0.398:(sport ? 0.306:0.35)
            let taper=sport ? -0.084:(estate ? -0.016:-0.052)
            let high=estate ? 0.74:(sport ? 0.664:0.709)
            band(-span,span,0.502,high,taper,0.009,sport ? trim:chrome,3)
            band(-span+0.013,span-0.013,0.519,high-0.011,taper,0.014,dark)
            let count=estate ? 5:(sport ? 3:4)
            for k in 0..<count {
                let t=(Double(k)+0.5)/Double(count)
                let w=span-0.022-t*taper,y=0.523+t*(high-0.539)
                band(-w,w,y,y+0.009,0,0.018,sport ? 0x46494f:chrome,3)
            }
            band(-0.501,0.501,0.306,0.398,0.086,0.018,dark)
            for k in 0..<3 {
                let h=0.317+Double(k)*0.024,w=0.475-Double(k)*0.023
                band(-w,w,h,h+0.006,0,0.021,0x41444a)
            }
        } else {
            band(-0.315,0.315,0.55,0.63,-0.047,0.01,trim)
            band(-0.347,0.347,0.62,0.636,-0.009,0.014,chrome,3)
            band(-0.662,0.662,0.744,0.757,0,0.008,estate ? chrome:trim,estate ? 3:0)
            band(-0.586,0.586,0.965,0.974,0.017,0.006,trim)
        }
        box(V(s*2.132,0.43,0),V(0.011,0.136,0.543),trim)
        box(V(s*2.14,0.43,0),V(0.006,0.111,0.52),front ? 0xefeee6:0xf9bd29,5)
        for side in [-1.0,1.0] {
            let y=front ? 0.683:0.822
            let inner=front ? (estate ? 0.422:(sport ? 0.361:0.39)):0.342
            let height=front ? (sport ? 0.05:0.069):0.075
            let stations=[inner,inner+0.042,0.505,0.581,0.65,0.69,0.71,0.72,0.746,0.8,0.862,0.924,1.0]
            func lens(_ i:Int,_ t:Double,_ d:Double)->V {
                let z=stations[i], k=(z-inner)/(1-inner)
                let rise=k*(front ? 0.06:0.084)
                let radius=height*(1-0.86*pow(k,3))*(i==0 ? 0.66:1)
                return point(z*side,y+rise+radius*t,d)
            }
            func strip(_ a:Double,_ b:Double,_ depth:Double,_ tint:Int,_ finish:Int) {
                for i in 0..<stations.count-1 {
                    quad(lens(i,a,depth),lens(i+1,a,depth),lens(i+1,b,depth),lens(i,b,depth),tint,finish)
                }
            }
            strip(-1.09,1.09,0.013,trim,0)
            strip(-0.9,0.89,0.016,front ? 0x526576:0x9a0713,4)
            strip(0.49,0.81,0.02,front ? 0xeffbff:0xff3024,4)
            strip(-0.79,-0.62,0.02,front ? chrome:0xde131c,4)
            if front {
                // Bevelled projector cups and glass centres.
                for z in [0.512,0.615] {
                    let cy=y-0.008+0.06*(z-inner)/(1-inner)
                    func circle(_ i:Int,_ r:Double,_ d:Double)->V {
                        let a=Double(i)*Double.pi/6
                        return point((z+r*cos(a))*side,cy+r*sin(a),d)
                    }
                    let rings=[(0.04,0.018),(0.034,0.026),(0.022,0.024),(0.0,0.028)]
                    for j in 0..<3 {
                        let (r,d)=rings[j],(q,e)=rings[j+1]
                        for i in 0..<12 {
                            quad(circle(i,r,d),circle(i+1,r,d),circle(i+1,q,e),circle(i,q,e),
                                 [alloy,0x222a34,0x93afc6][j],j==0 ? 3:4)
                        }
                    }
                }
                band(0.667,0.704,y-0.016,y+0.043,0.003,0.026,0xf6a72b,4,side)
                band(0.483,0.68,0.334,0.456,0.032,0.018,trim,0,side)
                band(0.524,0.658,0.365,0.385,0.008,0.022,0xbac7cd,4,side)
            } else {
                band(0.39,0.489,0.782,0.806,0.002,0.023,0xffdbac,4,side)
                band(0.503,0.676,0.341,0.382,0.009,0.017,0xb51b18,4,side)
            }
        }
    }

}

/// Original fleet markings. A Q in the final group distinguishes these
/// fictional identifiers from ordinary contemporary British registrations.
private enum Fleet {
    static func mark(_ id:Int)->String {
        let letters=Array("ABCDEFGHJKLMNPRSTUVWXYZ")
        let prefixes=["OY","OU","KM","OV","VX","HN","OX","RK","GU","BF","OW","LD","RE"]
        let age=12+(id*9+6)%14+((id/3+id)%2==1 ? 50:0)
        let pair=(id*137+87)%(letters.count*letters.count)
        var suffix=[letters[pair/letters.count],letters[pair%letters.count]]
        suffix.insert("Q",at:(id*5+1+id/4)%3)
        return prefixes[(id*11+id/7)%prefixes.count]+String(age)+" "+String(suffix)
    }

    // One grey coverage mask per car, shared by both bumpers. The 520 by
    // 111 mm panel sits inside a padded cell to isolate lower mip levels.
    static func texture(_ gpu:MTLDevice,_ count:Int)->MTLTexture {
        let width=8*512,height=((count+7)/8)*128
        let ctx=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width,
                          space:CGColorSpaceCreateDeviceGray(),bitmapInfo:CGImageAlphaInfo.none.rawValue)!
        // Bitmap contexts start at the bottom. Match Metal row zero and
        // keep the first vehicle in the first row of the sampled texture.
        ctx.translateBy(x:0,y:CGFloat(height))
        ctx.scaleBy(x:1,y:-1)
        let font=CTFontCreateWithName("HelveticaNeue-Bold" as CFString,100,nil)
        var paths=[Character:CGPath]()
        for id in 0..<count {
            ctx.saveGState()
            ctx.translateBy(x:CGFloat(id%8*512+256),y:CGFloat(id/8*128+64))
            ctx.scaleBy(x:0.9,y:-0.9)
            ctx.setFillColor(gray:1,alpha:1)
            let chars=Array(mark(id).filter{$0 != " "})
            let widths:[CGFloat]=chars.map{$0=="1" ? 27:50}
            var x = -(widths.reduce(0,+)+88)/2
            for (i,c) in chars.enumerated() {
                if paths[c]==nil {
                    var value=UniChar(c.asciiValue!),glyph=CGGlyph()
                    precondition(CTFontGetGlyphsForCharacters(font,&value,&glyph,1))
                    paths[c]=CTFontCreatePathForGlyph(font,glyph,nil)!
                }
                let path=paths[c]!, b=path.boundingBoxOfPath
                ctx.saveGState()
                ctx.translateBy(x:x,y:-39.5)
                ctx.scaleBy(x:widths[i]/b.width,y:79/b.height)
                ctx.translateBy(x:-b.minX,y:-b.minY)
                ctx.addPath(path);ctx.fillPath()
                ctx.restoreGState()
                x+=widths[i]+(i==3 ? 33:11)
            }
            for side:CGFloat in [-1,1] {
                let x=side*235
                ctx.setFillColor(gray:0.76,alpha:1)
                ctx.fillEllipse(in:CGRect(x:x-5,y:-5,width:10,height:10))
                ctx.setFillColor(gray:0.23,alpha:1)
                ctx.fillEllipse(in:CGRect(x:x-4,y:-3,width:8,height:7))
            }
            ctx.restoreGState()
        }
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.r8Unorm,width:width,height:height,mipmapped:true)
        d.usage = .shaderRead
        let texture=gpu.makeTexture(descriptor:d)!
        texture.label="Vehicle registration lettering"
        texture.replace(region:MTLRegionMake2D(0,0,width,height),mipmapLevel:0,withBytes:ctx.data!,bytesPerRow:width)
        let work=gpu.makeCommandQueue()!.makeCommandBuffer()!
        let blit=work.makeBlitCommandEncoder()!
        blit.generateMipmaps(for:texture);blit.endEncoding()
        work.commit();work.waitUntilCompleted()
        precondition(work.status == .completed)
        return texture
    }
}

final class Vehicles {
    var cars=[MotorCar]()
    /// Cars found along the streets. They share bodies and reflections.
    var kerb=[KerbCar]()
    var kerbIndex=[PKey:[Int]]()
    private var kerbNodes=[(near:SCNNode,far:SCNNode)]()
    var places:[(p:P,u:P)] {cars.map{($0.p,$0.u)}+kerb.map{($0.p,$0.u)}}
    private(set) var cabins=[SCNNode]()
    private var panes=[(inside:SCNNode,outside:SCNNode)]()
    private var lastEye:P?
    // Fully composite the distant car before tinting it through the nearer
    // cabin. The two sides of each pane must remain consecutive. All cars
    // use world-space vertices so node origins cannot break distance ties.
    func orderGlass(_ eye:P) {
        guard !panes.isEmpty,eye != lastEye else {return}
        lastEye=eye
        for (car,node) in zip(kerb,kerbNodes) {
            let near=KerbCar.detailed(distance(car.p,eye),!node.near.isHidden)
            let far = !near && distance(car.p,eye)<KerbCar.range
            if node.near.isHidden==near {node.near.isHidden = !near}
            if node.far.isHidden==far {node.far.isHidden = !far}
        }
        let distances=cars.map{distance_squared($0.p,eye)}+kerb.map{distance_squared($0.p,eye)}
        let order=distances.indices.sorted {a,b in
            distances[a]==distances[b] ? a<b:distances[a]>distances[b]
        }
        for (rank,i) in order.enumerated() {
            let first=9+2*rank
            if panes[i].inside.renderingOrder != first {
                panes[i].inside.renderingOrder=first
                panes[i].outside.renderingOrder=first+1
            }
        }
    }
    func checkGlassOrder() {
        let places=places
        precondition(panes.count==places.count)
        for stop in viewpoints + viewpoints.reversed() {
            orderGlass(stop.p)
            let ids=places.indices.sorted{panes[$0].inside.renderingOrder<panes[$1].inside.renderingOrder}
            for (rank,i) in ids.enumerated() {
                precondition(panes[i].inside.renderingOrder==9+2*rank)
                precondition(panes[i].outside.renderingOrder==10+2*rank)
                if rank>0 {precondition(distance_squared(places[ids[rank-1]].p,stop.p)>=distance_squared(places[i].p,stop.p))}
            }
        }
        print("Verified back-to-front glazing for",places.count,"cars at",viewpoints.count,"stops in both directions")
    }
    var index=[PKey:[MotorCar]]()
    private let size=128,columns=6
    private var rows:Int {(cars.count+KerbCar.leads(kerb).count+columns-1)/columns}
    func install(_ scene:SCNScene,_ sun:Sunlight,_ url:URL) throws -> Int {
        let baking=CommandLine.arguments.contains("--bake-cars")
        let m=SCNMaterial()
        m.isDoubleSided=true
        let outer=SCNMaterial(),inner=SCNMaterial()
        inner.lightingModel = .constant
        inner.cullMode = .front
        inner.writesToDepthBuffer=false
        inner.shaderModifiers=[.fragment:"""
        #pragma transparent
        #pragma body
        _output.color=float4(0.004,0.008,0.011,0.69);
        """]
        var nodes=[SCNNode](),count=0
        for car in cars {
            // Bake with the original closed, matte proxy. During play draw
            // interior faces first so the far pane tints the street beyond.
            var glass=[Vertex]()
            if !baking {
                var shell=[Vertex]()
                for i in stride(from:0,to:car.vertices.count,by:3) {
                    let a=car.vertices[i],b=car.vertices[i+1],c=car.vertices[i+2]
                    if a.uv.x == -3 {
                        let out=cross(b.pos-a.pos,c.pos-a.pos)
                        let centre=SIMD3<Float>(car.probe-v(car.u*0.35,0.18))
                        glass.append(a)
                        if dot(out,a.pos-centre)>0 {glass.append(b);glass.append(c)}
                        else {glass.append(c);glass.append(b)}
                    } else {shell.append(a);shell.append(b);shell.append(c)}
                }
                car.vertices=shell
            }
            let g=StaticMesh.geometry(car.vertices,sunlight:sun,preserveFaces:true)
            g.materials=[m]
            let node=SCNNode(geometry:g)
            node.castsShadow=false
            scene.rootNode.addChildNode(node)
            nodes.append(node)
            count+=car.vertices.count/3
            car.vertices.removeAll()
            if !baking {
                let furniture=car.cabinFurniture()
                let cabin=SCNNode(geometry:StaticMesh.geometry(furniture))
                cabin.geometry!.materials=[m]
                cabin.castsShadow=false
                node.addChildNode(cabin)
                cabins.append(cabin)
                let panes=StaticMesh.geometry(glass,sunlight:sun,preserveFaces:true)
                func window(_ material:SCNMaterial,_ order:Int)->SCNNode {
                    let layer=SCNNode(geometry:panes.copy() as? SCNGeometry)
                    layer.geometry!.materials=[material]
                    layer.castsShadow=false
                    layer.renderingOrder=order
                    node.addChildNode(layer)
                    return layer
                }
                self.panes.append((window(inner,9),window(outer,10)))
                count+=(glass.count+furniture.count)/3
            }
        }
        // Neighbours along a kerb share one captured street reflection.
        let leads=KerbCar.leads(kerb)
        let probes=cars.map{$0.probe}+leads.map{kerb[$0].probe}
        func kerbside(_ body:(Int)->SCNMaterial,_ glazing:((Int)->SCNMaterial)?) {
            let bodies=KerbBodies(baking:baking)
            for car in kerb {
                let tile=car.tile(leads,kerb), root=SCNNode(), far=SCNNode()
                root.simdTransform=car.placement
                scene.rootNode.addChildNode(root)
                func part(_ g:SCNGeometry,_ finish:SCNMaterial,_ parent:SCNNode)->SCNNode {
                    let node=SCNNode(geometry:g.copy() as? SCNGeometry)
                    node.geometry!.materials=[finish];node.castsShadow=false
                    parent.addChildNode(node)
                    return node
                }
                let near=SCNNode();root.addChildNode(near)
                let set=bodies.set(car.shape,car.paint)
                _=part(set.body,body(tile),near)
                if let glazing {
                    _=part(set.cabin!,body(tile),near)
                    let a=part(set.panes!,inner,near),b=part(set.panes!,glazing(tile),near)
                    a.renderingOrder=9;b.renderingOrder=10
                    panes.append((a,b))
                    far.geometry=set.far!.copy() as? SCNGeometry
                    far.geometry!.materials=[body(tile)];far.castsShadow=false
                    root.addChildNode(far)
                }
                far.isHidden=true
                kerbNodes.append((near,far))
            }
            KerbCar.shadows(kerb,sun)
            count+=bodies.triangles
        }
        print("Parked cars: \(cars.count), \(count) triangles")
        if baking {
            m.lightingModel = .lambert
            kerbside({_ in m},nil)
            nodes += leads.map{kerbNodes[$0].near}
            let camera=SCNNode()
            camera.camera=SCNCamera()
            camera.camera!.fieldOfView=90
            camera.camera!.zNear=0.045
            camera.camera!.zFar=World.farPlane
            scene.rootNode.addChildNode(camera)
            defer {camera.removeFromParentNode()}
            let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
            renderer.scene=scene;renderer.pointOfView=camera
            let ctx=CGContext(data:nil,width:columns*6*size,height:rows*size,bitsPerComponent:8,bytesPerRow:0,
                space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
            for (i,p) in probes.enumerated() {
                nodes[i].isHidden=true
                camera.position=sc(p)
                sun.prepare(camera.position)
                for face in 0..<6 {
                    autoreleasepool {
                        camera.eulerAngles=sc(face<4 ? V(0,-Double(face)*Double.pi/2,0):V(face==4 ? Double.pi/2 : -Double.pi/2,0,0))
                        let shot=renderer.snapshot(atTime:0,with:CGSize(width:size,height:size),antialiasingMode:.multisampling2X)
                        let rect=CGRect(x:(i%columns*6+face)*size,y:(rows-1-i/columns)*size,width:size,height:size)
                        ctx.draw(shot.cgImage(forProposedRect:nil,context:nil,hints:nil)!,in:rect)
                    }
                }
                nodes[i].isHidden=false
            }
            try ReflectionAtlas.validate(ctx,"Vehicles.jpg")
            let jpg=NSBitmapImageRep(cgImage:ctx.makeImage()!).representation(using:.jpeg,properties:[.compressionFactor:0.94])!
            try jpg.write(to:URL(fileURLWithPath:"Vehicles.jpg"),options:.atomic)
            try JSONEncoder().encode(probes).write(to:URL(fileURLWithPath:"Vehicles.json"),options:.atomic)
            return count
        }
        let data=try Data(contentsOf:url.deletingPathExtension().appendingPathExtension("json"))
        precondition((try? JSONDecoder().decode([V].self,from:data))==probes,"Rebuild vehicle reflections with bash build.sh --bake-cars")
        let gpu=MTLCreateSystemDefaultDevice()!
        let atlas=try ReflectionAtlas.load(url,levels:4)
        precondition(atlas.width==columns*6*size && atlas.height==rows*size)
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba32Float,width:probes.count,height:1,mipmapped:false)
        d.usage = .shaderRead
        let origins=gpu.makeTexture(descriptor:d)!
        let coords=probes.map{SIMD4<Float>(SIMD3<Float>($0),1)}
        origins.replace(region:MTLRegionMake2D(0,0,probes.count,1),mipmapLevel:0,withBytes:coords,bytesPerRow:probes.count*16)
        let lettering=Fleet.texture(gpu,cars.count)
        func finish(_ material:SCNMaterial,_ tile:Int) {
            material.lightingModel = .constant
            material.setValue(SCNMaterialProperty(contents:atlas),forKey:"street")
            material.setValue(SCNMaterialProperty(contents:origins),forKey:"origins")
            LiveMirror.attach(material)
            material.setValue(SCNMaterialProperty(contents:lettering),forKey:"lettering")
            material.setValue(NSNumber(value:Float(tile+1)),forKey:"kerbTile")
            sun.bind(material)
        }
        finish(m,-1);finish(outer,-1)
        m.shaderModifiers=[.surface:Self.shader]
        outer.writesToDepthBuffer=false
        outer.blendMode = .alpha
        outer.transparencyMode = .aOne
        outer.shaderModifiers=[.surface:Self.shader,.fragment:"""
        #pragma transparent
        #pragma body
        float incidence=abs(dot(normalize(_surface.position),normalize(_surface.normal)));
        float opacity=0.46+0.48*pow(1.0-incidence,3.0);
        _output.color=float4(_surface.diffuse.rgb*opacity,opacity);
        """]
        var paints=[Int:SCNMaterial](),glazings=[Int:SCNMaterial]()
        func shared(_ source:SCNMaterial,_ cache:inout [Int:SCNMaterial],_ tile:Int)->SCNMaterial {
            if let old=cache[tile] {return old}
            let copy=source.copy() as! SCNMaterial
            finish(copy,cars.count+tile);cache[tile]=copy
            return copy
        }
        kerbside({shared(m,&paints,$0)},{shared(outer,&glazings,$0)})
        return count
    }
    static let shader="""
    #pragma arguments
    texture2d<float> street;
    texture2d<float> origins;
    \(LiveMirror.arguments)
    texture2d<float> lettering;
    texture2d<float> sunNear;
    texture2d<float> sunFar;
    float kerbTile;
    #pragma declaration
    \(LiveMirror.declaration)
    float carShade(texture2d<float> tex,float2 q,float y,float scale) {
        constexpr sampler s(coord::normalized,filter::nearest,address::repeat);
        float4 shadow=tex.gather(s,q,int2(0),component::x);
        return dot(smoothstep(0.02*scale,0.07*scale,shadow-y),float4(0.25));
    }
    #pragma body
    float3 p=(scn_frame.inverseViewTransform*float4(_surface.position,1)).xyz;
    float3 eye=scn_frame.inverseViewTransform[3].xyz;
    float3 ray=normalize(p-eye);
    float3 N=normalize((scn_frame.inverseViewTransform*float4(_surface.normal,0)).xyz);
    if(dot(N,ray)>0.0) N=-N;
    float3 L=normalize(float3(-1.38,1.0,0.77));
    float2 station=round(_surface.diffuseTexcoord);
    float kind=-station.x-1.0;
    // Kerbside cars take their own centre from the node and share a
    // reflection tile. Every other car owns both.
    bool kerbside=kerbTile>0.5;
    float3 seat=scn_node.modelTransform[3].xyz;
    float slot=kerbside ? kerbTile-1.0:station.y;
    float plate=kerbside ? fmod(abs(floor(seat.x*3.0)+7.0*floor(seat.z*5.0)),181.0):station.y;
    float3 probe=kerbside ? seat+float3(0,1.24,0):origins.read(uint2(uint(station.y),0)).xyz;
    float2 q=p.xz+float2(1.38,-0.77)*p.y;
    float2 delta=abs(q-eye.xz);
    float dist=max(delta.x,delta.y);
    float visibility=1.0;
    if(dist<46.0) visibility-=carShade(sunNear,q/128.0+0.5,p.y,1.0);
    if(dist>36.0) {
        float shade=carShade(sunFar,q/512.0+0.5,p.y,4.0);
        visibility=mix(visibility,1.0-shade*(1.0-smoothstep(165.0,189.0,dist)),smoothstep(36.0,46.0,dist));
    }
    float light=saturate(dot(L,N))*visibility;
    float3 rgb=_surface.diffuse.rgb;
    float3 col=rgb*(\(Daylight.sky(0.32,0.35,0.41))+N.y*0.17+light*\(Daylight.sun(1.25,1.14,0.99)));
    if(kind==6.0 || kind==7.0) {
        float2 delta=_surface.diffuseTexcoord-station;
        float radius=length(delta);
        float pitch=max(fwidth(radius),0.0001);
        if(kind==6.0) {
            float tread=smoothstep(0.304,0.32,radius);
            float rib=cos(radius*754.0)*saturate(1.0-pitch*110.0);
            float bead=2.0-smoothstep(0.0,0.003,abs(radius-0.245))-smoothstep(0.0,0.003,abs(radius-0.293));
            col*=1.34+0.17*rib+0.69*bead-0.36*tread;
        } else {
            float machining=sin(radius*1350.0)*saturate(1.0-pitch*220.0);
            col*=0.89+0.16*machining+0.37*abs(delta.x)/max(radius,0.001);
        }
    } else if(kind==5.0) {
        float2 local=_surface.diffuseTexcoord-station;
        float2 cell=float2(fmod(plate,8.0),floor(plate/8.0));
        float2 pixels=(cell+0.5)*float2(512,128)+local*900.0;
        float2 uv=pixels/float2(lettering.get_width(),lettering.get_height());
        constexpr sampler ink(filter::linear,mip_filter::linear);
        float pitch=900.0*max(length(dfdx(local)),length(dfdy(local)));
        float mark=lettering.sample(ink,uv,level(clamp(log2(max(1.0,pitch)),0.0,4.0))).r;
        col=mix(col,float3(0.009),mark);
    } else if(kind>0.5) {
        float3 r=reflect(ray,N);
        float3 dir=p-probe+r*clamp(1.12/max(-r.y,0.05),1.2,14.0);
        float3 a=abs(dir);
        float face;
        float2 uv;
        if(a.y>max(a.x,a.z)) {
            face=dir.y>0.0 ? 4.0:5.0;
            uv=float2(dir.x,sign(dir.y)*dir.z)/a.y;
        } else if(a.x>a.z) {
            face=dir.x>0.0 ? 1.0:3.0;
            uv=float2(sign(dir.x)*dir.z,dir.y)/a.x;
        } else {
            face=dir.z>0.0 ? 2.0:0.0;
            uv=float2(-sign(dir.z)*dir.x,dir.y)/max(a.z,0.001);
        }
        float2 tile=float2(fmod(slot,6.0)*6+face,floor(slot/6));
        float2 dims=float2(36,street.get_height()/128);
        float lod=clamp((kind==1.0 ? 1.4:0.0)+log2(1.0+length(p-eye)*0.043),0.0,3.0);
        float pad=exp2(ceil(lod))*0.0045;
        float2 st=clamp(uv*float2(0.5,-0.5)+0.5,float2(pad),float2(1.0-pad));
        constexpr sampler s(coord::normalized,filter::linear,mip_filter::linear);
        float3 env=street.sample(s,(tile+st)/dims,level(lod)).rgb;
        \(LiveMirror.sample("env","p","r","-dot(ray,N)"))
        float grazing=pow(1.0-saturate(-dot(ray,N)),4.0);
        float sparkle=pow(saturate(dot(r,L)),kind==1.0 ? 126.0:380.0)*visibility;
        if(kind==2.0) col=rgb*0.5+env*float3(0.48,0.60,0.66)*(0.58+grazing*0.77);
        else if(kind==8.0) col=env*float3(0.82,0.91,0.96);
        else if(kind==3.0) col=col*0.47+env*0.54;
        else col=col*(1.0-0.42*grazing)+env*(0.092+0.58*grazing);
        col+=sparkle*\(Daylight.sparkle);
    }
    _surface.diffuse.rgb=col*(0.54+0.46*smoothstep(-1.24,-0.95,p.y-probe.y));
    """
}

func checkCars() {
    let cars=world.vehicles.cars
    precondition(cars.count==146+ChurchCorner.cars.count+BertieCourt.occupied.count+world.driveCars.count+Bertie.parked.count)
    DriveCar.check(world)
    precondition(world.vehicles.cabins.count==cars.count)
    world.vehicles.checkGlassOrder()
    let marks=cars.map{Fleet.mark($0.id)}
    precondition(cars.map{$0.id}==Array(cars.indices) && Set(marks).count==cars.count)
    precondition(Set(marks.map{$0.dropFirst(2).prefix(2)}).count==28)
    precondition(marks.allSatisfy{$0.count==8 && $0.suffix(3).contains("Q")})
    print("Validated unique vehicle marks",marks.count,marks[0],marks[100])
    for car in cars {
        func point(_ x:Double,_ y:Double,_ z:Double)->V {car.world(V(x,y,z))}
        precondition(length(car.grade)<0.06)
        precondition(!world.clear(car.p))
        let bonnet=world.contact(point(1.63,1.08,0),point(1.63,0.71,0))!
        precondition(distance(bonnet.point,point(1.63,0.883,0))<0.004)
        let top=world.contact(point(0,2.1,0),point(0,0.4,0))!
        precondition(abs(top.point.y-car.base-1.48)<0.14)
        precondition(world.unobstructed(point(0,0.113,-1.02),point(0,0.113,1.02)))
        for s in [-1.0,1.0] {
            let mirror=world.contact(point(0.65,1.023,s*0.993),point(0.91,1.023,s*0.993))!
            precondition(distance(mirror.point,point(0.735,1.023,s*0.993))<0.003)
            let lip=world.contact(point(2.26*s,0.31,0),point(2.04*s,0.31,0))!
            precondition(distance(lip.point,point(2.13*s,0.31,0))<0.001)
            let tyre=world.contact(point(1.31,0.325,s*1.12),point(1.31,0.325,0))!
            precondition(distance(tyre.point,point(1.31,0.325,s*0.845))<0.001)
            // Tinted side panes still shield the cabin from pulses.
            let pane=world.contact(point(0.12,1.11,s*1.20),point(0.12,1.11,0))!
            let depth=dot(P(pane.point.x,pane.point.z)-car.p,car.n)*s
            precondition(depth>0.67 && depth<0.82)
            let door=world.contact(point(0,0.685,s*1.12),point(0,0.685,0))!
            precondition(distance(door.point,point(0,0.685,s*0.88))<0.012)
        }
    }
    print("Validated car roofs, doors, bonnets, mirrors, bumpers, wheels and underbody openings for \(cars.count) parked vehicles")
}
