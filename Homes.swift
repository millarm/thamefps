import Foundation
import simd

/// One face of an existing footprint. Splits are metres along that wall,
/// measured in the same winding as World.build. The road is on the +n side.
struct Home:Decodable {
    let a,b:P, splits:[Double], style:String, runs:[Double], drives:[Bool]
    let marston:Bool?
    let garageRun:Double?
    let wing:WeldonWing?
    /// Offset of a door from the middle of its house, where it is known.
    let door:Double?
    /// The same for each house, where they differ.
    let doors:[Double]?
    /// Paved lengths at the left and right side of each approach.
    static var approaches=[Int:[[Double]]]()
    static func upperWindow(_ base:Double,_ eave:Double,_ peak:Double)->ClosedRange<Double>? {
        let room=eave-base
        guard room>4.37 && room+peak>5.04 else {return nil}
        let floor=base+min(3.12,max(2.29,room*0.5))
        let top=min(eave-0.29,floor+2.13)
        return max(floor+0.49,top-1.36)...top
    }
    var u:P {normalize(b-a)}
    var n:P {P(-u.y,u.x)}
    var limits:[Double] {[0]+splits+[distance(a,b)]}
    func point(_ x:Double,_ z:Double)->P {a+u*x+n*z}
    /// Offsets of the door and main window from the middle of one house, and
    /// the window's width. A central door has a window on each side.
    struct Places {let side,door,main,window:Double, central:Bool}
    func places(_ id:Int,_ j:Int)->Places {
        let l=limits, width=l[j+1]-l[j]
        let side=doors.map{$0[j]<0 ? -1.0:1.0} ?? ((id+j*37)%2==0 ? 1.0:-1.0)
        let at=doors?[j] ?? door ?? side*min(width*0.263,2.4)
        let central=doors != nil && abs(at)<0.3
        let window=style=="cottage" ? min(1.29,width*0.316):min(2.48,width*0.355)
        if central {return Places(side:side,door:at,main:-side*0.27*width,window:min(window,0.54*width-1.3),central:true)}
        return Places(side:side,door:at,main:-side*min(0.224*width,2.52),window:window,central:false)
    }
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
        if let local=Areas.colour(Areas.houses[id]?.wall) {return local}
        if MapleRoad.ids.contains(id) {return id%2==0 ? 0xa65a3f:0x9f5340}
        if StockRoad.contains(id) {return StockRoad.brick(id,StockRoad.tall)}
        if OldRows.contains(id) {return OldRows.wall(id)}
        switch style {
        case "cottage":return [0x9f4f37,0xa05039,0xad5941,0x964632][id%4]
        case "lea":return [0xb57453,0xa45a3d,0xb06548,0xb47054][id%4]
        case "vale":return [0xab7456,0xb17151,0xc18961,0x98533d][id%4]
        default:return [0xa65a3f,0x9f5340,0xb97450,0x99553c,0xbd8561][id%5]
        }
    }
}

/// Rectangular parts of a residential wall, in metres along its mapped
/// street edge. Keep these out of the triangle index used by street props.
struct HomeFace {
    let x,half,z,low,high:Double
    let finish:SurfaceKind
    var diamond=false
    func covers(_ u:Double,_ h:Double)->Bool {
        guard h>=low && h<=high && abs(u-x)<=half else {return false}
        return !diamond || abs(u-x)/half+abs((h-low)/(high-low)*2-1)<=1
    }
}

extension World {
    /// Carve the actual wall rather than placing a dark rectangle over it.
    /// The front edge runs clockwise like the home's local coordinate system.
    private func porch(_ home:Home,_ front:Front,_ x:Double,_ y:Double,
                       _ top:Double,_ finish:Int,_ plan:inout [P]) {
        let m=front.m
        let l=x-0.748,r=x+0.748,back = -0.74
        let a=home.point(l,0),b=home.point(l,back),c=home.point(r,back),d=home.point(r,0)
        let landing=[a,b,c,d]
        plan += landing
        for key in Set(landing.map{PKey(floor($0/8))}) {
            porchFloors[key,default:[]].append((landing,m.offset+y))
        }
        m.wall(a,b,y-0.32,top,finish)
        m.wall(b,c,y-0.32,top,0x714939)
        m.wall(c,d,y-0.32,top,finish)
        m.quad(v(a,top),v(b,top),v(c,top),v(d,top),0xaaa799)
        m.quad(v(a,y),v(b,y),v(c,y),v(d,y),0x88847b)
        m.wall(a,d,y-0.23,y,0x676056)
        front.box(x,0.041,1.52,0.119,top,top+0.119,0xd1c9b9)
        front.box(x,-0.032,1.47,0.097,y-0.03,y+0.008,0xb5ab9a)
        // The landing is in the ground index. Close the soffit for shots.
        do {
            let h=top
            let p=v(a,h+m.offset),q=v(b,h+m.offset),s=v(c,h+m.offset),t=v(d,h+m.offset)
            let keys=Set([a,b,c,d].map{PKey(floor($0/20))})
            for key in keys {
                parkShell[key,default:[]].append(contentsOf:[(p,q,s,.stone),(p,s,t,.stone)])
            }
        }
    }

    private func entrance(_ home:Home,_ id:Int,_ x:Double,_ seed:Int,_ side:Double,
                          _ front:Front,_ detail:Front,_ sill:Double,_ head:Double,
                          _ inset:Double,_ paint:Int,_ probe:Int) {
        let coarse=Front(front.m,home.point(x,-inset),home.u)
        let f=Front(detail.m,coarse.origin-(front.origin-detail.origin),home.u)
        let cream=0xe6e1d3, dark=0x202126, cottage=home.style=="cottage"
        let metal=seed%3==0 ? 0xb9bdbb:0xc39e60
        let cap=head-0.061, h=cap-sill
        let pattern=inset>0 ? 0:(cottage ? [1,2,3,4][seed%4]:[2,3,4,0,3][seed%5])
        let tint=MapleRoad.ids.contains(id) ? MapleRoad.timber:inset>0 ? 0xc3bfb3:cream
        func surface(_ u:Double,_ width:Double,_ z:Double,_ y:Double,_ high:Double,_ kind:SurfaceKind,_ diamond:Bool=false) {
            homeFaces[id,default:[]].append(HomeFace(x:x+u,half:width*0.5,z:z-inset,
                low:y+front.m.offset,high:high+front.m.offset,finish:kind,diamond:diamond))
        }
        coarse.panel(0,0.034,1.09,sill-0.06,head,0x463d36)
        coarse.panel(0,0.048,1.054,sill,head,tint)
        coarse.panel(0,0.055,0.916,sill,cap,paint)
        surface(0,1.054,0.055,sill,head,.wood)
        for k in [-1.0,1.0] {
            f.box(k*0.489,0.083,0.071,0.084,sill,head,tint)
            f.panel(k*0.443,0.075,0.014,sill,cap,dark)
        }
        f.box(0,0.083,0.916,0.083,cap,head,tint)
        f.box(0,0.135,1.117,0.29,sill-0.187,sill+0.013,0x91887c)
        f.panel(0,0.283,1.118,sill-0.012,sill+0.011,0xb5a993)
        func panel(_ mid:Double,_ w:Double,_ low:Double,_ high:Double,_ glass:Bool) {
            guard high>low+0.08 else {return}
            let left=mid-w/2,right=mid+w/2
            let outer=[f.pos(left,0.079,low),f.pos(right,0.079,low),f.pos(right,0.079,high),f.pos(left,0.079,high)]
            let inner=[f.pos(left+0.024,0.061,low+0.027),f.pos(right-0.024,0.061,low+0.027),
                       f.pos(right-0.024,0.061,high-0.027),f.pos(left+0.024,0.061,high-0.027)]
            let rim=pattern==0 ? tint:paint
            f.panel(mid,0.057,w+0.017,low-0.008,high+0.008,dark)
            for i in 0..<4 {
                let j=(i+1)%4
                f.m.quad(outer[i],outer[j],inner[j],inner[i],rim)
            }
            if glass {
                coarse.panel(mid,0.062,w-0.047,low+0.026,high-0.026,inset>0 ? 0x21303b:0x384854)
                surface(mid,w-0.048,0.065,low+0.026,high-0.026,.glass)
                windows.add(residential.probes[probe],probe,coarse,mid,w-0.048,low+0.027,high-0.027,
                            seed,inset:0.065,door:true)
            } else {
                f.panel(mid,0.062,w-0.047,low+0.026,high-0.026,paint)
            }
        }
        let mail=sill+min(0.905,0.45*h)
        if pattern==0 {
            panel(0,0.746,mail+0.122,cap-0.103,true)
            panel(0,0.746,sill+0.149,mail-0.1,false)
            f.panel(0,0.082,0.89,mail-0.089,mail+0.111,tint)
        } else if pattern==1 {
            let centre=sill+0.737*h
            func diamond(_ d:Double,_ z:Double,_ color:Int) {
                f.m.quad(f.pos(-d,z,centre),f.pos(0,z,centre-d),f.pos(d,z,centre),f.pos(0,z,centre+d),color)
            }
            diamond(0.198,0.069,dark)
            diamond(0.171,0.078,0x82919a)
            f.panel(0,0.082,0.012,centre-0.168,centre+0.168,metal)
            f.panel(0,0.082,0.333,centre-0.006,centre+0.006,metal)
            surface(0,0.342,0.078,centre-0.171,centre+0.171,.glass,true)
        } else {
            for s in [-1.0,1.0] {
                panel(s*0.196,0.319,sill+0.134,mail-0.119,false)
                let split=pattern==3 ? cap-0.434:cap-0.104
                panel(s*0.196,0.319,mail+0.132,split,pattern==2)
                if pattern==3 {panel(s*0.196,0.319,cap-0.361,cap-0.104,true)}
            }
        }
        // Raised letter flap and lever on a rectangular backplate.
        f.box(0,0.097,0.305,0.036,mail-0.047,mail+0.047,dark)
        f.panel(0,0.117,0.286,mail-0.034,mail+0.038,metal)
        f.panel(0,0.119,0.261,mail+0.013,mail+0.022,0x554837)
        surface(0,0.305,0.119,mail-0.047,mail+0.047,.metal)
        let handle=side*0.399, y=mail+(pattern==0 ? 0.066:0.151)
        f.box(handle,0.084,0.046,0.052,y-0.094,y+0.041,metal)
        f.box(handle,0.132,0.027,0.068,y-0.011,y+0.012,metal)
        f.box(handle-side*0.044,0.162,0.112,0.028,y-0.014,y+0.014,metal)
        if inset==0 && !cottage && !Frontages.local.tiled.contains(id) && head-sill>1.82 {
            f.box(0,0.32,1.36,0.67,head+0.101,head+0.209,0x342f2b)
            f.box(0,0.32,1.39,0.691,head+0.051,head+0.106,cream)
        }
    }
}

extension World {
    func residentialFront(_ home:Home,_ building:Building,_ m:Batch,_ height:Double,_ ground:Double,_ bottom:Double,_ tile:Int) {
        let id=building.id
        var plan=[P]()
        let limits=home.limits, cottage=home.style=="cottage", lea=home.style=="lea", tiled=Frontages.local.tiled.contains(id)
        let maple=MapleRoad.ids.contains(id), blind=id==MapleRoad.end, abingdon=id==AbingdonClose.id
        let covered=abingdon || LeaDormers.all[id] != nil
        let cream=0xe6e1d3, buff=0xccbb9a, iron=0x342f2b
        let peak=roofs[id]?.vertices.map(\.z).max() ?? 0
        let span=distance(home.a,home.b)
        let wall=Front(m,home.a,home.u)
        let fraction=home.wing != nil ? (id%2==0 ? 0.763:0.237):(home.garageRun==nil ? 0.5:0.25)
        let centre=home.point(span*fraction,0)
        let probe=residential.register(Front(m,centre,home.u),survey.height(centre)-ground+2.67,String(id))
        if let roof=roofs[id], roof.pitchedHome {
            roof.trim(wall,height,tile,home.garageRun != nil || home.wing != nil,dark:maple)
        } else {
            wall.box(span/2,0.097,span+0.07,0.204,height-0.155,height-0.052,cream)
            wall.box(span/2,0.185,span+0.09,0.102,height-0.105,height+0.015,iron)
        }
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
        var strip:(Double,Double)?
        for j in home.runs.indices {
            let start=limits[j], end=limits[j+1], width=end-start
            let x=(start+end)/2, pos=home.point(x,0)
            let base=survey.height(pos)-ground+0.065
            let room=height-base
            let seed=id+j*37
            let places=home.places(id,j), side=places.side, door=places.door, main=places.main
            let upperRange=Home.upperWindow(base,height,peak) ?? OldRows.attic(id,base,height)
            let upper=upperRange != nil
            let town3=StockRoad.contains(id) && height>=StockRoad.tall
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
            let render=Areas.houses[id]?.painted(j) ?? (tiled || OldRows.contains(id) && OldRows.wall(id)==OldRows.white || !OldRows.contains(id) && id != 331922862 && cottage && (home.splits.count<3 || id==804674813) && seed%4 != 0)
            let finish=OldRows.contains(id) ? OldRows.wall(id):render && Areas.houses[id]?.painted(j) == true && Areas.houses[id]?.wall != nil ? ((home.brick(id)>>8)&255>0xa0 ? home.brick(id):0xe8e5da):render ? [0xe3dac4,0xe8e5da,0xc9c4b4][seed%3]:home.brick(id)
            let centreX=x+door
            let recess = !covered && lea && home.runs.count>=3 && width>=4.18 && upper && home.runs[j]>2 &&
                [-0.79,0,0.79].allSatisfy{inside(home.point(centreX+$0,-0.83),building.points)}
            // The pavement often starts partway across a short doorstep.
            // Sample the toe and both corners as well as the centre line.
            var pavement = -Double.infinity
            let depths=recess ? [-0.74,-0.36,0.0,0.065]:[0.04,0.18,0.28]
            for z in depths {
                for fraction in [-1.0,-0.5,0.0,0.5,1.0] {
                    let p=home.point(centreX+fraction*(recess ? 0.748:0.5585),z)
                    pavement=max(pavement,survey.height(p)-ground+streetRise(p))
                }
            }
            let sill=pavement+0.052
            let lintel=head+0.055
            let foot=min(bottom,base-0.39)
            func face(_ lo:Double,_ hi:Double) {
                let mid=(lo+hi)/2
                front.panel(mid,0,hi-lo,foot,height,home.brick(id))
                front.panel(mid,0.009,hi-lo,base-0.39,height-0.12,finish)
                front.panel(mid,0.017,hi-lo,base-0.26,base+0.215,render ? 0x77736a:0x754632)
            }
            if recess {
                face(-width/2,door-0.748)
                face(door+0.748,width/2)
                front.panel(door,0.009,1.496,lintel,height,finish)
                porch(home,wall,centreX,sill-0.013,lintel,finish,&plan)
                homeFaces[id,default:[]].append(HomeFace(x:centreX,half:0.748,z:0.009,
                    low:ground+lintel,high:ground+height,finish:.stone))
            } else {face(-width/2,width/2)}
            if maple {mapleBrick(front,width,base,height)}
            if tiled {
                let low=max(head+0.13,base+storey-0.33), top=max(low+0.42,min(height-1.9,base+storey+0.30))
                strip=(min(strip?.0 ?? low,low),max(strip?.1 ?? top,top))
            }
            let own=Areas.houses[id], paintwork=Areas.colour(own?.upperColour)
            let rendered=own?.upper.map{$0 == .render} ?? Frontages.local.rendered.contains(id)
            if rendered && upper {front.panel(0,0.021,width-0.02,base+storey,height-0.15,paintwork ?? [0xe3dac4,0xe8e5da,0xd8d2c4][id/3%3])}
            let boarding = !tiled && !covered && !StockRoad.contains(id) && home.garageRun==nil && upper && (own?.upper.map{$0 == .boarding} ?? (lea || Frontages.local.clad.contains(id)))
            if boarding {
                // Lea Park has boarded bays by default. A local entry boards the whole upper floor.
                let bay=lea && own?.upper==nil
                let w=bay ? min(width*0.36,2.18):width-0.07
                let offset=bay ? main:0
                let top=height-0.15, bottom=bay ? base+0.31:base+storey
                let plank=paintwork ?? (lea ? 0xe7e4d9:0x737a68)
                front.panel(offset,0.023,w,bottom,top,plank)
                for y in stride(from:bottom+0.12,to:top,by:0.159) {
                    f.panel(offset,0.027,w,y-0.014,y,paintwork.map{($0>>1)&0x7f7f7f+0x202020} ?? (lea ? 0xaba99f:0x565c4e))
                }
            }
            if tiled && upper {
                // Most upper storeys are white boarding, a few are natural timber.
                let timber=seed%4==1, plank=timber ? 0xa98660:0xe7e4d9
                let bottom=base+storey+0.05,top=height-0.15
                front.panel(0,0.023,width-0.03,bottom,top,plank)
                for y in stride(from:bottom+0.15,to:top,by:0.159) {f.panel(0,0.027,width-0.03,y-0.012,y,timber ? 0x856849:0xaba99f)}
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
                if id==NelsonStreet.pair || blind {return}
                guard top>y+0.52 else {return}
                let frame=Areas.colour(Areas.houses[id]?.frames) ?? (maple ? MapleRoad.timber:(!cottage && !lea && seed%6==0) ? 0x594338:cream)
                front.panel(cx,0.04,w+0.11,y-0.06,top+0.035,0x51463c)
                front.panel(cx,0.049,w,y,top,frame)
                front.panel(cx,0.054,w-0.133,y+0.068,top-0.068,0x344451)
                windows.add(residential.probes[probe],probe,front,cx,w-0.133,y+0.068,top-0.068,
                            seed+Int((cx+5)*19)+Int((y-base)*7))
                trim(cx,w,y,top)
                homeFaces[id,default:[]].append(HomeFace(x:x+cx,half:w/2-0.0665,z:0.058,
                    low:ground+y+0.068,high:ground+top-0.068,finish:.glass))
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
                homeFaces[id,default:[]].append(HomeFace(x:x+cx,half:w/2-0.0635,z:0.097,
                    low:ground+rail-0.028,high:ground+rail+0.031,finish:.wood))
                f.box(cx,0.078,w-0.127,0.038,rail-0.028,rail+0.031,frame)
                if cottage && seed%5==1 && w>1.05 {
                    for s in [-1.0,1.0] {
                        f.panel(cx+s*w*0.255,0.081,0.037,y+0.05,top-0.057,frame)
                    }
                }
                for i in 1..<panes {
                    let p=cx+w*(Double(i)/Double(panes)-0.5)
                    homeFaces[id,default:[]].append(HomeFace(x:x+p,half:0.0315,z:0.1015,
                        low:ground+y+0.066,high:ground+top-0.066,finish:.wood))
                    f.box(p,0.081,0.063,0.041,y+0.066,top-0.066,frame)
                }
                f.box(cx,0.112,w+0.17,0.165,y-0.08,y-0.001,frame)
            }
            let w=tiled && !cottage ? min(2.75,width*0.42):places.window
            if home.garageRun != nil {window(-0.81,0.71,base+1.05,head)}
            else if home.wing==nil && town3 {
                // The pairs beside the green have a garage under the first floor.
                f.box(main,0.045,2.42,0.07,base,base+2.2,cream)
                f.box(main,0.07,2.2,0.06,base+0.03,base+2.1,0x2f3336)
                for i in 1..<5 {f.box(main,0.103,2.16,0.012,base+0.42*Double(i)-0.008,base+0.42*Double(i)+0.008,0x202427)}
            }
            else if home.wing==nil && !covered {window(main,w,base+(lea ? 0.59:0.82),head)}
            if let upperRange {
                let top=upperRange.upperBound, low=upperRange.lowerBound
                if let wing=home.wing {
                    let ridge=survey.height(home.point(wing.x,wing.depth))-ground+wing.peak
                    window(door,1.54,low,top)
                    window(wing.x-x,1.94,max(low,ridge+0.19),height-0.27)
                } else if home.garageRun != nil {
                    // The taller garage ridges meet this wall. Put the main
                    // bedroom window above the entrance and lift the sill
                    // of the smaller light clear of the sloping roof.
                    window(-1.72,2.38,low,top)
                    let overGarage=(id==9100008133 || id==9100008135) ? low:max(low,base+4.16)
                    window(width/2-2.04,1.34,overGarage,height-0.30)
                } else {
                    if !covered {window(main,w,low,top)}
                    if width>4.95 && !cottage {window(door,min(1.28,width*0.2),low+0.145,top)}
                    if town3 {
                        window(main,w,low+2.6,min(top+2.55,height-0.34))
                        window(door,min(1.28,width*0.2),low+2.75,min(top+2.55,height-0.34))
                    }
                }
            }
            if places.central {
                window(-main,w,base+(lea ? 0.59:0.82),head)
                if let upperRange {window(-main,w,upperRange.lowerBound,upperRange.upperBound)}
            } else if width>8.05 {
                window(0,1.08,base+1.11,head)
                if upper {window(0,1.08,base+storey+0.92,min(height-0.29,base+storey+2.13))}
            }
            let shut=Areas.houses[id]?.doorless==true
            if blind {homeFaces[id]=[]}
            else if shut {window(door,min(1.28,width*0.2),base+1.0,head)}
            else {
                if !recess {trim(door,1.07,sill,head)}
                entrance(home,id,centreX,seed,side,front,f,sill,head,recess ? 0.74:0,maple ? 0x46302a:paint,probe)
            }
            if j%2==0 || j==home.runs.count-1 {
                f.box(width/2-0.125,0.129,0.089,0.093,base-0.18,height-0.045,iron)
            }
            if home.runs[j]>1.8 && !shut {
                let p=home.point(x+door,0.018)
                // Garden paving sits on the terrain and tucks under the
                // raised public footway. Restore the building batch datum.
                m.offset=0
                let end=home.point(x+door,home.runs[j])
                // approaches.py ends each side where it meets the kerb.
                let reach=Home.approaches[id].flatMap{$0.indices.contains(j) && $0[j][0]>0.1 ? $0[j]:nil}
                func paving(_ width:Double,_ height:Double,_ tint:Int) {
                    guard let reach else {ribbon(p,end,width,height,tint);return}
                    let c=x+door, w=width/2, mid=(reach[0]+reach[1])/2, slope=(reach[1]-reach[0])/(home.drives[j] ? 2.72:0.97)
                    surface([home.point(c+w,0.018),home.point(c-w,0.018),home.point(c-w,mid-slope*w),home.point(c+w,mid+slope*w)],height,tint)
                }
                if home.drives[j] {
                    paving(2.72,0.043,0x645951)
                    paving(2.49,0.053,seed%2==0 ? 0x89796a:0xb1a28e)
                } else {
                    paving(0.97,0.043,0xa29785)
                }
                m.offset=ground
            }
        }
        if blind {
            m.offset=0
            mapleEnd(home,id,ground,probe)
            m.offset=ground
        }
        if id==NelsonStreet.pair {
            m.offset=0
            nelsonFront(home,id,ground,probe)
            m.offset=ground
        }
        if abingdon {
            m.offset=0
            abingdonFront(home,ground,height,probe)
            m.offset=ground
        }
        if LeaDormers.all[id] != nil {
            m.offset=0
            leaWings(home,id,ground,height,tile,probe)
            m.offset=ground
        }
        if Areas.houses[id] != nil {
            m.offset=0
            localDetails(home,id,ground,height,tile,probe)
            m.offset=ground
        }
        if let strip {
            m.offset=0
            tiledStrip(home,strip.0,strip.1,ground)
            m.offset=ground
        }
        if let wing=home.wing {
            m.offset=0
            weldonWing(home,id,wing,probe)
            m.offset=ground
        }
        if let run=home.garageRun {
            m.offset=0
            cromwellGarage(home,id,run)
            m.offset=ground
        }
        if !plan.isEmpty {
            var outline=building.points
            let i=outline.firstIndex(of:home.a)!
            if outline[(i+1)%outline.count]==home.b {outline.insert(contentsOf:plan,at:i+1)}
            else {outline.insert(contentsOf:plan.reversed(),at:i)}
            wallPlans[id]=outline
        }
    }
}

// Compare emitted thresholds with the previous fixed 60 mm offset.
// The old sill extended 91 mm below the door leaf.
final class DoorAudit {
    var count=0, raised=0, buried=0
    var northRise:Double?
    func record(_ b:Building,_ mid:P,_ n:P,_ level:Double,_ grade:ClosedRange<Double>,_ survey:Survey) {
        count+=1
        if grade.upperBound < -0.181 {raised+=1}
        if grade.upperBound > 0.21 {buried+=1}
        if b.id==1038748875 && distance(mid,P(29.325,-237.98))<0.1 {
            northRise=level-survey.height(mid+n*0.28)
        }
    }
    func check() {
        print("Fitted doors",count,"previously raised",raised,"buried",buried,"north rise",northRise ?? -1)
        // The schools now have modelled entrances in place of generated doors:
        // 64 at Lord Williams's Lower School, 130 at the Upper School, 38
        // at John Hampden and 85 across Barley Hill and St Joseph's.
        // Extensions divided from their outlines have none on the sides that
        // used to carry a generated door, a further 150. Splitting merged
        // outlines added houses, and 717 more walls now have a proper
        // front instead of generated doors. Dividing 61 merged blocks replaced
        // a few more, including some on sloping ground that had been raised.
        // Moving outlines onto the surveyed buildings gave about 95 more houses a
        // proper front in place of about 260 generated doors. Another 168 plain
        // boxes with an address then gained one, in place of about 720, as each
        // had a generated door on every side.
        precondition(count>=2150 && raised>=180 && buried>=190)
        precondition((0.105...0.115).contains(northRise ?? -1))
    }
}

func checkHomes() {
    world.doorAudit!.check()
    let names=world.residential.probes.map(\.name)
    let houses=names.filter{Int($0) != nil}
    precondition(houses.count==world.homes.count && Set(names).count==names.count)
    precondition(names.filter{$0.hasPrefix("bell/")}.count==9)
    precondition(Set(houses)==Set(world.homes.keys.map(String.init)))
    print("Registered \(world.windows.count - world.windows.historicCount - world.windows.officeCount - world.windows.doorCount) residential and \(world.windows.historicCount) town centre windows")
    precondition(world.windows.historicCount>100)
    precondition(world.windows.count - world.windows.historicCount - world.windows.officeCount - world.windows.doorCount>4000)
    var count=0
    for b in world.town.buildings+world.survey.buildings {
        guard let h=world.homes[b.id] else {continue}
        precondition(edges(b.points).contains{($0==h.a && $1==h.b) || ($0==h.b && $1==h.a)})
        let limits=h.limits
        precondition(h.runs.count==limits.count-1 && h.drives.count==h.runs.count)
        for j in h.runs.indices {
            precondition(limits[j+1]-limits[j]>3.11 && h.runs[j]>=0 && h.runs[j]<=16+(LeaDormers.all[b.id]==nil ? 0:LeaDormers.depth))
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
    precondition(distance(hit.point,v(door+home.n*0.055,eye.y))<0.004 && hit.material == .wood)
    let inset=world.homeFaces.values.flatMap{$0}.filter{$0.finish == .wood && $0.z<0}
    let doors=world.homeFaces.values.flatMap{$0}.filter{$0.finish == .metal}
    print("Residential doors",doors.count,"glazed panels",world.windows.doorCount,"recesses",inset.count,"in",world.wallPlans.keys.filter {world.homes[$0] != nil}.count,"frontages")
    precondition(world.windows.doorCount>1500)
    // One house turns a blank end wall to the road.
    let shut=Areas.houses.reduce(0){$0+($1.value.doorless==true ? world.homes[$1.key]!.runs.count:0)}
    precondition(doors.count==count-1-shut && world.homeFaces[MapleRoad.end]!.isEmpty && inset.count>100)
    var lowest=Double.infinity, highest=0.0
    for (id,faces) in world.homeFaces {
        let home=world.homes[id]!
        for face in faces where face.finish == .wood && face.half==0.527 {
            if face.z<0 {
                let p=home.point(face.x,-0.28)
                precondition(world.footing(p) == .stone)
                precondition(abs(world.survey.height(p)+world.streetRise(p)-(face.low-0.013))<1e-5)
                continue
            }
            for dx in [-0.5585,0.0,0.5585] {
                let outer=home.point(face.x+dx,0.28)
                let step=face.low+0.013-world.survey.height(outer)-world.streetRise(outer)
                lowest=min(lowest,step);highest=max(highest,step)
            }
        }
    }
    print("Flat entrance threshold range",lowest,highest)
    precondition(lowest>0.06 && highest<0.4)
    for (id,plan) in world.wallPlans where world.homes[id] != nil {
        let home=world.homes[id]!
        for face in world.homeFaces[id]! where face.finish == .wood && face.z<0 {
            precondition(!inside(home.point(face.x,-0.28),plan) && inside(home.point(face.x,-0.8),plan))
        }
    }
    let lea=world.homes[9000000464]!, x=lea.splits[0]*0.763
    let leaf=world.homeFaces[9000000464]!.first{$0.finish == .wood && abs($0.x-x)<0.001}!
    func shot(_ height:Double,_ shift:Double=0)->Contact {
        world.contact(v(lea.point(x+shift,1.3),leaf.low+height),v(lea.point(x+shift,-1),leaf.low+height))!
    }
    let glass=shot(1.48)
    precondition(glass.material == .glass && distance(glass.point,v(lea.point(x,-0.675),leaf.low+1.48))<0.003)
    precondition(shot(0.39).material == .wood && shot(2.46).material == .stone)
    let middle=lea.point(x,-0.26)
    let under=v(middle,leaf.low+1.49)
    let soffit=world.contact(under,under+V(0,1.5,0))!
    let floor=world.contact(under,under-V(0,1.8,0))!
    precondition(soffit.material == .stone && abs(soffit.point.y-leaf.high-0.055)<0.001)
    precondition(floor.material == .stone && abs(floor.point.y-leaf.low+0.013)<0.001)
    let plate=world.homeFaces[9000000464]!.first{$0.finish == .metal && abs($0.x-x)<0.001}!
    precondition(shot((plate.low+plate.high)/2-leaf.low).material == .metal)
    var walk=Run(exploring:true)
    walk.position=lea.point(x,1.6)
    walk.yaw=atan2(lea.n.x,lea.n.y)
    for _ in 0..<90 {_=walk.advance(Run.step,Controls(move:P(0,1)))}
    let depth=dot(walk.position-lea.a,lea.n)
    print("Lea Park porch walk",depth)
    precondition(depth < -0.31 && depth > -0.41 && world.clear(walk.position))
    precondition(!world.clear(lea.point(x+0.57,-0.19)))
    let pane=home.point(home.splits[0]*0.276+0.16,0)
    let start=world.survey.point(pane+home.n,1.23)
    precondition(world.contact(start,start-v(home.n*2,0))?.material == .glass)
    precondition(count==world.builtHomes && count>2000)
    print("Validated \(world.homes.count) street-facing walls and \(count) property bays")
}

extension World {
    /// The stepped rows expose both long elevations to public paths.
    /// Keep the short party walls and alley gables free of window panels.
    func marstonWall(_ home:Home,_ id:Int,_ f:Front,_ width:Double,_ h:Double) {
        let span=dot(home.u,f.u)
        if abs(span)<0.01 {return}
        let bays=home.runs.count
        let probe=residential.register(f,2.7,"marston/\(id)")
        let pitch=width/Double(bays)
        let cream=0xe7e4d9
        for j in 0..<bays {
            let x=(Double(j)+0.5)*pitch-width/2
            let base=survey.height(f.point(x,0))-f.m.offset
            let w=min(2.07,pitch*0.47)
            for level in 0...1 {
                let low=level==0 ? base+0.69:h-1.95
                let top=level==0 ? base+2.14:h-0.54
                let mid=x+(level==0 ? -0.29:0.19)
                f.panel(mid,0.025,w+0.15,low-0.06,top+0.06,cream)
                f.panel(mid,0.031,w,low,top,0x344451)
                windows.add(residential.probes[probe],probe,f,mid,w,low,top,id+j+level*37)
                f.box(mid,0.077,w+0.24,0.18,low-0.095,low,cream)
                f.box(mid+0.12*w,0.074,0.055,0.043,low,top,cream)
                f.box(mid,0.074,w,0.043,top-0.38,top-0.33,cream)
            }
            if j%2==0 {
                f.rod(f.pos(x-pitch*0.5+0.085,0.088,base),f.pos(x-pitch*0.5+0.085,0.088,h-0.11),0.052,0x37332f)
            }
        }
    }
}

func checkMarston() {
    let a=P(794.18,-208.68), b=P(812.69,-231.67)
    let blocks=world.homes.filter{$0.value.marston==true}
    precondition(blocks.count==13 && blocks.values.reduce(0){$0+$1.runs.count}==41)
    for (id,home) in blocks {
        precondition(world.roofs[id]?.kind=="gable")
        precondition(world.residential.probes.contains{$0.name=="marston/\(id)"})
        precondition(world.homeFaces[id]!.filter{$0.finish == .wood && $0.half==0.527}.count>=home.runs.count)
    }
    let path=world.town.roads.first{$0.points.first==b && $0.points.last==a}!.points
    precondition(path.count==4)
    let side=normalize(P(a.y-b.y,b.x-a.x))
    for route in [path,Array(path.reversed())] {
        for shift in [-0.47,0,0.47] {
            var walk=Run(exploring:true)
            walk.position=route[0]+side*shift
            for point in route.dropFirst() {
                let goal=point+side*shift
                let dir=normalize(goal-walk.position)
                walk.yaw=atan2(-dir.x,-dir.y)
                precondition(world.unobstructed(world.survey.point(walk.position,1.6),world.survey.point(goal,1.6)))
                for _ in 0..<540 {
                    precondition(world.clear(walk.position))
                    if distance(walk.position,goal)<0.09 {break}
                    _=walk.advance(Run.step,Controls(move:P(0,1)))
                }
                precondition(distance(walk.position,goal)<0.09,"Marston footpath obstructed at \(walk.position)")
            }
        }
    }
    let middle=(path[1]+path[2])*0.5
    for sign in [-1.0,1.0] {
        let start=world.survey.point(middle,1.6)
        let hit=world.contact(start,start+v(side*sign,0)*4)!
        precondition(hit.material == .stone && (0.95...1.5).contains(distance(hit.point,start)))
    }
    print("Validated 13 Marston gables, 41 bays, both passage walls and six uninterrupted walks")
}

/// Exercise the entire mapped routes, including the turns at both ends.
/// Lateral starts catch a path that only a point on its centreline can use.
func checkFootpathLinks() {
    precondition(Home.upperWindow(0.06,3.8,2.4)==nil)
    precondition(Home.upperWindow(0.06,4.59,0)==nil)
    for h in [5.015,5.206,5.534] {
        let range=Home.upperWindow(0.065,h,2.15)!
        precondition(range.lowerBound>2.9 && range.upperBound<=h-0.29 && range.upperBound-range.lowerBound>1.16)
    }
    for id in [9000000880,9100008801,9100008802] {
        precondition(world.homes[id]?.runs.count==1 && world.roofs[id]?.kind=="gable")
        precondition(world.homeFaces[id]!.contains{$0.finish == .wood})
    }
    let links=[(P(1215.73,25.7),P(1243.52,83.94)),(P(260.13,-176.82),P(305.15,-188.26)),
               (P(991.78,783.52),P(1008.02,805.19))]
    for (a,b) in links {
        let path=world.town.roads.first{$0.points.first==a && $0.points.last==b && $0.width==1.8}!.points
        for route in [path,Array(path.reversed())] {
            for shift in [-0.46,0,0.46] {
                var walk=Run(exploring:true)
                let offset=normalize(P(a.y-b.y,b.x-a.x))*shift
                walk.position=route[0]+offset
                for point in route.dropFirst() {
                    let goal=point+offset
                    for _ in 0..<1800 {
                        let d=goal-walk.position
                        if length(d)<0.14 {break}
                        walk.yaw=atan2(-d.x,-d.y)
                        _=walk.advance(Run.step,Controls(move:P(0,1)))
                        precondition(world.clear(walk.position))
                    }
                    precondition(distance(walk.position,goal)<0.14,"Footway from \(a) blocked at \(walk.position) toward \(goal)")
                }
            }
        }
    }
    let start=links[0].0, u=normalize(P(1246.63,72.18)-start), n=P(-u.y,u.x)
    let eye=world.survey.point(start+u*16.5,1.63)
    for sign in [-1.0,1.0] {
        let hit=world.contact(eye,eye+v(n*sign,0)*3)!
        precondition((1.1...1.4).contains(distance(hit.point,eye)))
    }
    print("Validated three Glenham gables, wall hits and 18 end-to-end walks at Glenham, Parliament and Phoenix Court")
}

/// Verify that the player fits beside the wall, including the turns into
/// each narrow section. Use the same fixed-step movement as Explore.
func checkFittedFootways() {
    var count=0
    for road in world.town.roads {
        // The moved path by Stock Road leaves the boundary farther on.
        let part=road.pavedPath==159821808 ? Array(road.points[0..<9]):road.points
        guard let id=road.fittedFootway ?? (part.count<road.points.count ? road.pavedPath:nil) else {continue}
        precondition(road.pavedPath==id)
        count+=1
        for route in [part,Array(part.reversed())] {
            for shift in [-0.46,0,0.46] {
                var walk=Run(exploring:true)
                func offset(_ i:Int)->P {
                    let axis=normalize(route[min(i+1,route.count-1)]-route[max(0,i-1)])
                    return route[i]+shift*P(-axis.y,axis.x)
                }
                walk.position=offset(0)
                precondition(world.clear(walk.position))
                for j in 1..<route.count {
                    let goal=offset(j)
                    for _ in 0..<Int(120+distance(walk.position,goal)*60) {
                        let d=goal-walk.position
                        if length(d)<0.12 {break}
                        walk.yaw=atan2(-d.x,-d.y)
                        _=walk.advance(Run.step,Controls(move:P(0,1)))
                    }
                    precondition(distance(walk.position,goal)<0.12 && world.clear(walk.position),
                                 "Footway \(id) blocked at \(walk.position) toward \(goal)")
                }
            }
        }
    }
    precondition(count==14)
    print("Validated 84 bidirectional centre and offset walks on 14 fitted footways")
}

enum Broadwaters {
    static let house=9000001366, flat=9100013661, gable=9100013662

    // Inferred garden joinery. The ground floor opens only into the court.
    // Keep the high lights over the pitched extension clear of its flashing.
    static func garden(_ b:Building,_ m:Batch,_ a:P,_ c:P,_ height:Double,_ brick:Int) {
        let f=Front(m,a,c-a), width=distance(a,c)
        func opening(_ x:Double,_ low:Double,_ high:Double,_ door:Bool=false) {
            let frame=Front(m,f.point(x,0),f.u)
            _=frame.opening(low,high,door,b.id+Int(x),false,door ? -0.18:nil)
        }
        if b.id==house {
            m.wall(a,c,-0.5,height,brick)
            opening(width-6,0.07,2.32,true)
            for x in [1.32,5.02] {opening(x,3.8,4.62)}
            for x in [7.85,10.12,12.41] {opening(x,3.44,4.62)}
            return
        }
        if a==b.points[1] {return} // Party wall is already in the main range.
        m.wall(a,c,-0.5,height,brick)
        if b.id==flat {
            f.box(width/2,0.047,width+0.12,0.15,height-0.18,height+0.014,0xd3cabb)
            f.box(width/2,0.053,width+0.15,0.16,height-0.032,height+0.053,0x443f3d)
        }
        if a==b.points[3] {
            opening(1.14,0.08,2.26,true)
            opening(width-1.22,0.86,2.24)
            if width>6 {opening(width/2,0.86,2.24)}
        } else {
            for x in [1.8,width-1.8] {opening(x,1.04,2.24)}
        }
    }
}
