import Foundation
import simd

/// One face of an existing footprint. Splits are metres along that wall,
/// measured in the same winding as World.build. The road is on the +n side.
struct Home:Decodable {
    let a,b:P, splits:[Double], style:String, runs:[Double], drives:[Bool]
    var u:P {normalize(b-a)}
    var n:P {P(-u.y,u.x)}
    var limits:[Double] {[0]+splits+[distance(a,b)]}
    func point(_ x:Double,_ z:Double)->P {a+u*x+n*z}
    // Find the crest on a vertical slice through the party wall. A piecewise
    // linear surface reaches its maximum on the edges of its triangles.
    func crest(_ roof:Roof,_ eave:Double,_ x:Double)->(P,Double)? {
        let vertices=roof.positions(eave,eave)
        var best:(P,Double)?
        for i in roof.faces.indices {
            let a=vertices[roof.faces[i]], b=vertices[roof.faces[i%3==2 ? i-2:i+1]]
            let dx=dot(P(b.x-a.x,b.z-a.z),u)
            if abs(dx)<0.0001 {continue}
            let t=dot(point(x,0)-P(a.x,a.z),u)/dx
            if t<0 || t>1 {continue}
            let q=a+(b-a)*t, p=P(q.x,q.z), depth=dot(self.a-p,n)
            if depth>1.5 && depth<8.5 && q.y>(best?.1 ?? eave+0.78) {best=(p,q.y)}
        }
        return best
    }
    func brick(_ id:Int)->Int {
        switch style {
        case "cottage":return [0x9f4f37,0xa05039,0xad5941,0x964632][id%4]
        case "lea":return [0xb57453,0xa45a3d,0xb06548,0xb47054][id%4]
        case "vale":return [0xab7456,0xb17151,0xc18961,0x98533d][id%4]
        default:return [0xa65a3f,0x9f5340,0xb97450,0x99553c,0xbd8561][id%5]
        }
    }
}

extension World {
    func residentialFront(_ home:Home,_ id:Int,_ m:Batch,_ height:Double,_ ground:Double) {
        let limits=home.limits, cottage=home.style=="cottage", lea=home.style=="lea"
        let cream=0xe6e1d3, buff=0xccbb9a, iron=0x342f2b
        let peak=roofs[id]?.vertices.map(\.z).max() ?? 0
        let span=distance(home.a,home.b)
        let wall=Front(m,home.a,home.u)
        let centre=home.point(span/2,0)
        let probe=residential.register(Front(m,centre,home.u),survey.height(centre)-ground+2.67,String(id))
        wall.box(span/2,0.097,span+0.07,0.204,height-0.155,height-0.052,cream)
        wall.box(span/2,0.185,span+0.09,0.102,height-0.105,height+0.015,iron)
        if cottage, let roof=roofs[id] {
            for j in stride(from:0,to:home.splits.count,by:2) {
                guard let (p,ridge)=home.crest(roof,height,home.splits[j]) else {continue}
                parkMesh(p,home.u) { stack in
                    stack.m.offset=ground
                    let cap=ridge+0.91
                    stack.box(0,0,0.57,0.94,ridge-0.64,cap,home.brick(id))
                    stack.box(0,0,0.64,1.02,cap-0.17,cap-0.09,0x854633)
                    stack.box(0,0,0.69,1.05,cap-0.07,cap+0.05,0xb49269)
                    for z in [-0.28,0.0,0.28] {
                        let top=cap+(z==0 ? 0.47:0.38)
                        for i in 0..<8 {
                            func edge(_ k:Int,_ r:Double)->P {
                                let angle=Double(k)*Double.pi/4
                                return stack.point(r*cos(angle),z+r*sin(angle))
                            }
                            let a=edge(i,0.097),b=edge(i+1,0.097)
                            stack.m.wall(b,a,cap,top,0xb75f42)
                            stack.m.wall(edge(i+1,0.116),edge(i,0.116),top-0.075,top,0xc96e49)
                            stack.m.tri(v(a,top),v(stack.point(0,z),top),v(b,top),0x392d25)
                        }
                    }
                }
                m.offset=ground
            }
        }
        for j in home.runs.indices {
            let start=limits[j], end=limits[j+1], width=end-start
            let x=(start+end)/2, pos=home.point(x,0)
            let base=survey.height(pos)-ground+0.065
            let room=height-base
            let seed=id+j*37
            let side=seed%2==0 ? 1.0:-1.0
            let door=side*min(width*0.263,2.4)
            let main = -side*min(0.224*width,2.52)
            let upper=room>4.37 && room+peak>5.04
            let storey=upper ? min(3.12,max(2.29,room*0.5)):2.58
            let head=base+min(2.2,max(1.82,room-0.24))
            let front=Front(m,pos,home.u)
            // Street-scale ground and colour blocks remain in the coarse mesh.
            // Fine joinery is limited to the local block at walking distance.
            let key=PKey(floor(pos/32))
            if joinery[key]==nil {joinery[key]=Batch()}
            let mesh=joinery[key]!
            mesh.offset=ground
            let f=Front(mesh,pos-(P(key)*32+16),home.u)
            let paint=cottage && seed%3==0 ? [0x9cad9e,0x93aabb,0xd3cdbf][seed%7%3]:[0x304b46,0x243b51,0x702e26,0x3c4748,0x627b75,0x2d303c,0x566976][seed%7]
            let render=cottage && (home.splits.count<3 || id==804674813) && seed%4 != 0
            let finish=render ? [0xe3dac4,0xe8e5da,0xc9c4b4][seed%3]:home.brick(id)
            front.panel(0,0.009,width,base-0.39,height-0.12,finish)
            front.panel(0,0.017,width,base-0.26,base+0.215,render ? 0x77736a:0x754632)
            let boarding=upper && (lea || (home.style=="south" && id%3==0))
            if boarding {
                let w=lea ? min(width*0.36,2.18):width-0.07
                let offset=lea ? main:0
                let top=height-0.15, bottom=lea ? base+0.31:base+storey
                let plank=lea ? 0xe7e4d9:0x50443b
                front.panel(offset,0.023,w,bottom,top,plank)
                for y in stride(from:bottom+0.12,to:top,by:0.159) {
                    f.panel(offset,0.027,w,y-0.014,y,lea ? 0xaba99f:0x372d29)
                }
            }
            if cottage && upper && !render && id%3==0 {
                let y=height*0.52
                f.panel(0,0.023,width,y-0.085,y-0.055,buff)
                f.panel(0,0.023,width,y+0.053,y+0.083,buff)
                for k in stride(from:0.11,to:width-0.08,by:0.233) {
                    f.panel(k-width/2,0.026,0.10,y-0.033,y+0.033,0xceb398)
                }
            }
            // Stagger the contrasting header bricks at cottage reveals.
            func trim(_ cx:Double,_ w:Double,_ y:Double,_ top:Double) {
                if cottage && !render {
                    for s in [-1.0,1.0] {
                        for i in 0..<max(0,Int((top-y)/0.156)) {
                            let t=y+Double(i)*0.156
                            f.panel(cx+s*(w/2+0.043),0.065,0.112,t,t+0.074,cream)
                        }
                    }
                    let pieces=Int((w+0.2)/0.121)
                    for i in 0...pieces {
                        let t=Double(i)/Double(pieces)-0.5
                        let p=cx+(w+0.15)*t
                        let lift=0.045-0.18*t*t
                        let left=f.point(p-0.029,0.066), right=f.point(p+0.029,0.066)
                        let shift=f.u*(t*0.096)
                        mesh.quad(v(left,top+lift),v(right,top+lift),
                                  v(right+shift,top+lift+0.122),v(left+shift,top+lift+0.122),cream)
                    }
                } else {
                    f.panel(cx,0.065,w+0.19,top,top+0.094,render ? buff:0x704534)
                }
            }
            func window(_ cx:Double,_ w:Double,_ y:Double,_ top:Double) {
                guard top>y+0.52 else {return}
                let frame=(!cottage && !lea && seed%6==0) ? 0x594338:cream
                front.panel(cx,0.04,w+0.11,y-0.06,top+0.035,0x51463c)
                front.panel(cx,0.049,w,y,top,frame)
                front.panel(cx,0.054,w-0.133,y+0.068,top-0.068,0x344451)
                windows.add(residential.probes[probe],probe,front,cx,w-0.133,y+0.068,top-0.068,
                            seed+Int((cx+5)*19)+Int((y-base)*7))
                trim(cx,w,y,top)
                // Projecting timber beads surround the recessed pane.
                // Keep the inner returns visible at oblique walking angles.
                let depth=cottage ? 0.113:0.092
                for s in [-1.0,1.0] {
                    let inner=cx+s*(w/2-0.0665)
                    let a=f.point(inner,0.054), b=f.point(inner,depth)
                    mesh.wall(a,b,y,top,frame)
                    f.panel(inner+s*0.034,depth,0.068,y,top,frame)
                }
                for edge in [y+0.068,top-0.068] {
                    let l=cx-w/2, r=cx+w/2
                    mesh.quad(v(f.point(l,depth),edge),v(f.point(r,depth),edge),
                              v(f.point(r,0.054),edge),v(f.point(l,0.054),edge),frame)
                    let start=edge<y+0.1 ? y:edge
                    f.panel(cx,depth,w,start,start+0.068,frame)
                }
                let panes=cottage ? 1:(w>1.82 ? 3:2)
                let split=cottage ? 0.51:0.715
                let rail=y+(top-y)*split
                f.box(cx,0.078,w-0.127,0.038,rail-0.028,rail+0.031,frame)
                if cottage && seed%5==1 && w>1.05 {
                    for s in [-1.0,1.0] {
                        f.panel(cx+s*w*0.255,0.081,0.037,y+0.05,top-0.057,frame)
                    }
                }
                for i in 1..<panes {
                    let p=cx+w*(Double(i)/Double(panes)-0.5)
                    f.box(p,0.081,0.063,0.041,y+0.066,top-0.066,frame)
                }
                f.box(cx,0.112,w+0.17,0.165,y-0.08,y-0.001,frame)
            }
            let w=cottage ? min(1.29,width*0.316):min(2.48,width*0.355)
            window(main,w,base+(lea ? 0.59:0.82),head)
            if upper {
                let top=min(height-0.29,base+storey+2.13)
                let low=max(base+storey+0.49,top-1.36)
                window(main,w,low,top)
                if width>4.95 && !cottage {window(door,min(1.28,width*0.2),low+0.145,top)}
            }
            if width>8.05 {
                window(0,1.08,base+1.11,head)
                if upper {window(0,1.08,base+storey+0.92,min(height-0.29,base+storey+2.13))}
            }
            let sill=survey.height(home.point(x+door,0.18))-ground+0.095
            front.panel(door,0.048,1.082,sill-0.1,head,cream)
            front.panel(door,0.055,0.934,sill,head-0.061,paint)
            trim(door,1.07,sill,head)
            f.box(door,0.135,1.117,0.29,sill-0.176,sill+0.016,0x91887c)
            f.panel(door,0.064,0.761,head-0.392,head-0.13,0x344451)
            for s in [-1.0,1.0] {
                for level in 0...1 {
                    let panelHeight=(head-sill-0.74)*0.5; let y=sill+0.115+Double(level)*(head-sill-0.59)*0.5
                    f.panel(door+s*0.203,0.064,0.351,y,y+panelHeight,0x202c31)
                    f.panel(door+s*0.203,0.071,0.296,y+0.033,y+panelHeight-0.036,paint)
                }
            }
            f.box(door,0.089,0.307,0.035,sill+0.81,sill+0.883,0xb39c70)
            f.box(door+side*0.36,0.11,0.049,0.075,sill+0.941,sill+1.089,buff)
            if !cottage && room>2.66 {
                f.box(door,0.32,1.36,0.67,head+0.101,head+0.209,iron)
                f.box(door,0.32,1.39,0.691,head+0.051,head+0.106,cream)
            }
            if j%2==0 || j==home.runs.count-1 {
                f.box(width/2-0.125,0.129,0.089,0.093,base-0.18,height-0.045,iron)
            }
            if home.runs[j]>1.8 {
                let p=home.point(x+door,0.018)
                // Garden paving sits on the terrain and tucks under the
                // raised public footway. Restore the building batch datum.
                m.offset=0
                let end=home.point(x+door,home.runs[j])
                if home.drives[j] {
                    ribbon(p,end,2.72,0.043,0x645951)
                    ribbon(p,end,2.49,0.053,seed%2==0 ? 0x89796a:0xb1a28e)
                } else {
                    ribbon(p,end,0.97,0.043,0xa29785)
                }
                m.offset=ground
            }
        }
    }
}

func checkHomes() {
    let names=world.residential.probes.map(\.name)
    let houses=names.filter{Int($0) != nil}
    precondition(houses.count==world.homes.count && Set(names).count==names.count)
    precondition(names.filter{$0.hasPrefix("bell/")}.count==9)
    precondition(Set(houses)==Set(world.homes.keys.map(String.init)))
    print("Registered \(world.windows.count - world.windows.historicCount - world.windows.officeCount) residential and \(world.windows.historicCount) town centre windows")
    precondition(world.windows.historicCount>100)
    precondition(world.windows.count - world.windows.historicCount - world.windows.officeCount>4000)
    var count=0
    for b in world.town.buildings+world.survey.buildings {
        guard let h=world.homes[b.id] else {continue}
        precondition(edges(b.points).contains{($0==h.a && $1==h.b) || ($0==h.b && $1==h.a)})
        let limits=h.limits
        precondition(h.runs.count==limits.count-1 && h.drives.count==h.runs.count)
        for j in h.runs.indices {
            precondition(limits[j+1]-limits[j]>3.11 && h.runs[j]>=0 && h.runs[j]<=16)
            count+=1
        }
    }
    let id=766732854, home=world.homes[id]!, roof=world.roofs[id]!
    let b=world.town.buildings.first{$0.id==id}!
    let ground=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))
    let (p,ridge)=home.crest(roof,world.wallHeight(b),home.splits[0])!
    let y=ground+ridge+0.52
    let impact=world.contact(v(p+home.n*2,y),v(p,y))!
    precondition(distance(impact.point,v(p+home.n*0.47,y))<0.003)
    let door=home.point(home.splits[0]*0.763,0)
    let eye=world.survey.point(door+home.n*1.25,1.56)
    precondition(world.clear(door+home.n*1.25) && !world.clear(door-home.n*0.5))
    let hit=world.contact(eye,eye-v(home.n*2,0))!
    precondition(distance(hit.point,v(door,eye.y))<0.004)
    precondition(count==world.builtHomes && count>2000)
    print("Validated \(world.homes.count) street-facing walls and \(count) property bays")
}
