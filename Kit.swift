import Cocoa
import SceneKit
import simd

/// One building drawn from its street front. Local x runs from the left end as
/// seen from the street, z comes out towards the street and y is the height
/// above the pavement. All lengths are in metres.
final class Shell {
    enum Head {case plain, brick, arch, trim}
    let world:World, m:Batch, a:P, u:P, n:P, back:P, w:Double, f:Front, base:Double, id:Int
    /// The view that the panes reflect. A wall without panes needs none.
    private lazy var probe:Int={
        let held=m.offset;m.offset=base;defer {m.offset=held}
        let view=Front(m,a+u*(w/2),u)
        return w<26 ? world.residential.share(view,3.2,"street-kit/wall"):world.residential.register(view,3.2,"street-kit/wall")
    }()
    lazy var e=Elevation(f:f,world:world,probe:probe)
    /// `side` points along the party walls, away from the street.
    init(_ world:World,_ id:Int,_ a:P,_ b:P,side:P?=nil,rise:Double=0.19) {
        self.world=world;self.id=id;self.a=a
        w=distance(a,b);u=(b-a)/w;n=P(-u.y,u.x)
        var r = -P(-u.y,u.x)
        if let side {let k = -dot(side,P(-u.y,u.x));if k>0.5*length(side) {r=side/k}}
        back=r
        m=world.tile((a+b)/2)
        base=world.survey.height((a+b)/2)+rise
        m.offset=base
        f=Front(m,a,b-a)
    }
    func done() {m.offset=0}
    /// A point `d` metres behind the front, along the party walls.
    func at(_ x:Double,_ d:Double,_ y:Double)->V {v(a+u*x+back*d,y)}
    /// A flat convex face whose visible side looks towards `out`.
    func face(_ p:[V],_ tint:Int,_ out:V) {
        for i in 2..<p.count {
            let c=cross(p[i-1]-p[0],p[i]-p[0])
            if dot(c,out)>0 {m.tri(p[0],p[i-1],p[i],tint)} else {m.tri(p[0],p[i],p[i-1],tint)}
        }
    }
    var out:V {v(n,0)}

    // MARK: Walls and roofs

    /// Front wall and party walls. `open` leaves the ground floor to a shopfront.
    func walls(_ eave:Double,_ depth:Double,_ tint:Int,side:Int?=nil,open:Double = -0.7) {
        let s=side ?? tint
        face([at(0,0,open),at(w,0,open),at(w,0,eave),at(0,0,eave)],tint,out)
        face([at(0,0,-0.7),at(0,depth,-0.7),at(0,depth,eave),at(0,0,eave)],s,v(-u,0))
        face([at(w,0,-0.7),at(w,depth,-0.7),at(w,depth,eave),at(w,0,eave)],s,v(u,0))
        face([at(0,depth,-0.7),at(w,depth,-0.7),at(w,depth,eave),at(0,depth,eave)],s,-out)
    }
    /// A ridge along the street. `left` and `right` hip that share of an end.
    func roof(_ eave:Double,_ peak:Double,_ depth:Double,_ tile:Int,_ gable:Int,left:Double=0,right:Double=0,over:Double=0.24,ridge:Double=0.5) {
        let mid=depth*ridge, up=V(0,1,0)
        func y(_ k:Double)->Double {eave+(peak-eave)*(1-k)}
        let drop=(peak-eave)/mid*over, l=left*mid*0.85, r=right*mid*0.85
        face([at(-0.05,-over,eave-drop),at(w+0.05,-over,eave-drop),at(w+0.05,mid*(1-right),y(right)),at(w-r,mid,peak),at(l,mid,peak),at(-0.05,mid*(1-left),y(left))],tile,up)
        face([at(-0.05,depth+0.1,eave),at(w+0.05,depth+0.1,eave),at(w+0.05,depth-(depth-mid)*(1-right),y(right)),at(w-r,mid,peak),at(l,mid,peak),at(-0.05,depth-(depth-mid)*(1-left),y(left))],tile,up)
        for (x,k,s,q) in [(0.0,left,-1.0,l),(w,right,1.0,w-r)] {
            let e0=at(x,0,eave), e1=at(x,depth,eave), t0=at(x,mid*(1-k),y(k)), t1=at(x,depth-(depth-mid)*(1-k),y(k))
            if k<1 {face([e0,e1,t1,t0],gable,v(u*s,0))}
            if k>0 {face([t0,t1,at(q,mid,peak)],tile,v(u*s,1))}
        }
        // Eaves board, gutter and a row of ridge tiles.
        f.box(w/2,over-0.03,w+0.08,0.05,eave-drop-0.13,eave-drop+0.0,0x3a3431)
        f.rod(f.pos(-0.04,over+0.05,eave-drop-0.05),f.pos(w+0.04,over+0.05,eave-drop-0.05),0.06,0x26272a)
        ridgeTiles(at(l,mid,peak),at(w-r,mid,peak),tile)
    }
    func ridgeTiles(_ a:V,_ b:V,_ tile:Int) {
        guard length(b-a)>0.3 else {return}
        let count=max(1,Int(length(b-a)/0.45)), clay=tile==0x4e5056 || tile==0x514f57 || tile==Priestend.moss ? 0x5a4a44:tile==Priestend.slates ? 0x746d60:0x8f4f37
        for i in 0..<count {
            let s=a+(b-a)*(Double(i)/Double(count)), t=a+(b-a)*((Double(i)+0.93)/Double(count))
            f.rod(s,t,i%2==0 ? 0.1:0.105,clay,6)
        }
    }
    /// A gable that faces the street, with its own ridge running back.
    func gable(_ l:Double,_ r:Double,_ eave:Double,_ peak:Double,_ depth:Double,_ tile:Int,_ wall:Int,boards:Int=0xeeeae0,fancy:Bool=false,z:Double=0,apex:Double=0.5,over:Double=0.2,left:Double?=nil,right:Double?=nil) {
        let c=l+(r-l)*apex, el=left ?? eave, er=right ?? eave, up=V(0,1,0)
        face([at(l,-z,el),at(r,-z,er),at(c,-z,peak)],wall,out)
        if el>eave || er>eave {face([at(l,-z,eave),at(r,-z,eave),at(r,-z,er),at(l,-z,el)],wall,out)}
        for (x,ey,s) in [(l,el,-1.0),(r,er,1.0)] {
            let k=(peak-ey)/abs(c-x), lip=0.16
            let low=ey-k*lip
            face([at(x+s*lip,-z-over,low),at(c,-z-over,peak),at(c,depth,peak),at(x+s*lip,depth,low)],tile,V(u.x*s,1,u.y*s))
            // Underside of the verge, then the barge board.
            face([at(x+s*lip,-z-over,low-0.02),at(c,-z-over,peak-0.02),at(c,-z,peak-0.02),at(x+s*lip,-z,low-0.02)],boards,V(0,-1,0))
            board(P(x+s*lip,low-0.02),P(c,peak-0.02),z+over+0.005,0.2,0.035,boards,below:true)
            if fancy {
                let run=length(P(c-x,peak-low)), count=Int(run/0.2)
                for i in 0..<count {
                    let t=(Double(i)+0.5)/Double(count), px=x+s*lip+(c-x-s*lip)*t, py=low+(peak-low)*t
                    f.panel(px,z+over+0.012,0.13,py-0.40,py-0.14,boards)
                }
            }
        }
        ridgeTiles(at(c,-z-over,peak),at(c,depth,peak),tile)
        if fancy {f.rod(f.pos(c,z+over-0.02,peak-0.45),f.pos(c,z+over-0.02,peak+0.42),0.045,boards,8)}
    }
    /// A straight board across the front between two (x, y) points.
    func board(_ p:P,_ q:P,_ z:Double,_ width:Double,_ thick:Double,_ tint:Int,below:Bool=false) {
        let d=normalize(q-p)
        var side=P(-d.y,d.x)*width
        if side.y>0 {side = -side}
        let a=below ? p:p-side/2, b=below ? q:q-side/2, c=b+side, e=a+side
        func at(_ k:P,_ z:Double)->V {f.pos(k.x,z,k.y)}
        face([at(a,z),at(b,z),at(c,z),at(e,z)],tint,out)
        for (s,t) in [(a,b),(c,e)] {
            let mid=(s+t)/2-(a+c)/2
            face([at(s,z),at(t,z),at(t,z-thick),at(s,z-thick)],tint,v(u*mid.x,mid.y))
        }
    }
    /// The surveyed roof and walls behind the part that is drawn here.
    func rear(_ depth:Double,_ wall:Int,_ tile:Int) {
        guard let b=(world.town.buildings+world.survey.buildings).first(where:{$0.id==id}), let roof=world.roofs[id] else {return}
        let datum=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))-base
        func d(_ p:V)->Double {dot(a-P(p.x,p.y),n)}
        let cut=roof.sectioned([depth],axis:d), p=cut.vertices.map{V($0.x,$0.z+roof.base+datum,$0.y)}
        func deep(_ i:Int)->Bool {d(cut.vertices[i])>depth-0.01}
        for i in stride(from:0,to:cut.faces.count,by:3) where (0..<3).allSatisfy({deep(cut.faces[i+$0])}) {
            face((0..<3).map{p[cut.faces[i+$0]]},tile,V(0,1,0))
        }
        let middle=b.points.reduce(P.zero,+)/Double(b.points.count)
        for i in stride(from:0,to:cut.edges.count,by:2) where deep(cut.edges[i]) && deep(cut.edges[i+1]) {
            let s=p[cut.edges[i]], t=p[cut.edges[i+1]]
            if length(t-s)<0.05 {continue}
            // The perimeter keeps one direction, so use the plan to face outwards.
            var normal=normalize(P(t.z-s.z,s.x-t.x))
            let mid=P((s.x+t.x)/2,(s.z+t.z)/2)
            if inside(mid+normal*0.15,b.points) || (!inside(mid-normal*0.15,b.points) && dot(normal,mid-middle)<0) {normal = -normal}
            face([V(s.x,-1,s.z),V(t.x,-1,t.z),t,s],wall,v(normal,0))
        }
    }

    // MARK: Openings

    /// Glass and doors on these walls, so that a shot sounds and marks as it should.
    struct Opening {let a:P, u:P, low,high:Double, wide:Double, glass:Bool}
    nonisolated(unsafe) private static var openings=[PKey:[Opening]]()
    private static func note(_ face:Front,_ x:Double,_ w:Double,_ low:Double,_ high:Double,_ glass:Bool) {
        let c=face.point(x,0)
        openings[PKey(floor(c/4)),default:[]].append(Opening(a:c,u:face.u,low:low+face.m.offset,high:high+face.m.offset,wide:w,glass:glass))
    }
    /// What a wall is made of at `p`, if one of these openings is there.
    static func finish(_ p:V,_ normal:V)->SurfaceKind? {
        let q=P(p.x,p.z), k=PKey(floor(q/4)), n=P(normal.x,normal.z)
        var found:SurfaceKind?
        for x in -1...1 {for z in -1...1 {for o in openings[k &+ PKey(x,z)] ?? [] {
            let d=q-o.a
            guard p.y>o.low, p.y<o.high, abs(dot(d,o.u))<o.wide/2, abs(d.x*o.u.y-d.y*o.u.x)<0.3,
                  length(n)<1e-6 || abs(dot(normalize(n),o.u))<0.2 else {continue}
            // Glass in a door is in front of its wood.
            if o.glass {return .glass}
            found = .wood
        }}}
        return found
    }
    func light(_ face:Front,_ probe:Int,_ x:Double,_ w:Double,_ low:Double,_ high:Double,_ z:Double,_ display:WindowDisplay) {
        face.panel(x,z-0.012,w,low,high,0x344451)
        guard w>0.02 && w<2.98 && high-low>0.02 else {print("street window",id,x,w,low,high);return}
        Shell.note(face,x,w,low,high,true)
        let seed=Int(abs(face.origin.x)*13+abs(face.origin.y)*29+x*137+low*47)
        world.windows.add(world.residential.probes[probe],probe,face,x,w-0.004,low+0.002,high-0.002,seed,inset:z,display:display)
    }
    /// A window set in a wall, with a real reveal shadow line, frame and sill.
    func window(_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int,_ rows:Int,_ frame:Int=0xeeeae0,head:Head = .plain,trim:Int=0xeeeae0,sill:Int?=nil,z:Double=0.02,display:WindowDisplay = .home) {
        pane(f,probe,x,width,low,high,cols,rows,frame,z,display)
        f.box(x,z+0.06,width+0.18,0.17,low-0.085,low,sill ?? frame)
        switch head {
        case .plain:break
        case .trim:
            for s in [-1.0,1] {f.box(x+s*(width/2+0.055),z+0.01,0.11,0.07,low-0.02,high+0.11,trim)}
            f.box(x,z+0.02,width+0.26,0.1,high,high+0.12,trim)
        case .brick,.arch:
            let k=9, rise=head == .arch ? 0.13:0.05
            for i in 0..<k {
                let t=(Double(i)+0.5)/Double(k)*2-1, lean=t*0.09, cx=x+t*(width/2+0.04)
                let y=high+rise*(1-t*t)
                let half=(width+0.08)/Double(k)/2-0.006
                face([f.pos(cx-half,z+0.012,y-0.01),f.pos(cx+half,z+0.012,y-0.01),f.pos(cx+half+lean+0.004,z+0.012,y+0.225),f.pos(cx-half+lean-0.004,z+0.012,y+0.225)],trim,out)
            }
            if head == .arch {f.panel(x,z+0.005,width,high-0.01,high+0.11,frame)}
        }
    }
    func pane(_ g:Front,_ probe:Int,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int,_ rows:Int,_ frame:Int,_ z:Double,_ display:WindowDisplay = .home) {
        let j=min(0.07,width*0.09)
        light(g,probe,x,width-j,low+0.03,high-0.03,z,display)
        for s in [-1.0,1] {g.box(x+s*(width-j)/2,z+0.022,j,0.07,low,high,frame)}
        g.box(x,z+0.022,width,0.07,high-0.055,high,frame);g.box(x,z+0.03,width,0.08,low,low+0.075,frame)
        if cols>1 {for i in 1..<cols {g.box(x+width*(Double(i)/Double(cols)-0.5),z+0.012,0.026,0.03,low+0.05,high-0.04,frame)}}
        if rows>1 {for i in 1..<rows {
            let y=low+(high-low)*Double(i)/Double(rows), middle=i*2==rows
            g.box(x,z+(middle ? 0.022:0.012),width-j,middle ? 0.055:0.03,y-(middle ? 0.024:0.013),y+(middle ? 0.024:0.013),frame)
        }}
    }
    /// Casements side by side with a heavier post between each pair.
    func casement(_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ parts:Int,_ cols:Int,_ rows:Int,_ frame:Int=0xeeeae0,z:Double=0.02,sill:Int?=nil) {
        let each=width/Double(parts)
        for i in 0..<parts {pane(f,probe,x-width/2+each*(Double(i)+0.5),each,low,high,cols,rows,frame,z)}
        f.box(x,z+0.06,width+0.16,0.17,low-0.085,low,sill ?? frame)
    }
    /// A canted or square bay standing out from the wall.
    func bay(_ x:Double,_ width:Double,_ project:Double,_ low:Double,_ high:Double,_ frame:Int,_ cols:Int,_ rows:Int,cap:Int,skirt:Double=0.35,cant:Double=0.8,display:WindowDisplay = .home,capRise:Double=0.32) {
        let c=width-2*project*cant
        let pts=[P(x-width/2,0),P(x-c/2,project),P(x+c/2,project),P(x+width/2,0)]
        func q(_ p:P)->P {f.point(p.x,p.y)}
        for (i,(s,t)) in zip(pts,pts.dropFirst()).enumerated() {
            let a=q(s), b=q(t), len=distance(a,b)
            let g=Front(m,(a+b)/2,b-a), pr=world.residential.share(g,(low+high)/2,"street-kit/bay",depth:0.4)
            g.panel(0,0,len+0.01,low-skirt,low,frame)
            g.panel(0,0,len+0.01,high,high+0.16,frame)
            pane(g,pr,0,len,low,high,i==1 ? cols:max(1,cols/3),rows,frame,0.01,display)
            g.box(0,0.05,len+0.05,0.12,high+0.08,high+0.18,frame);g.box(0,0.05,len+0.05,0.12,low-0.08,low,frame)
            g.box(0,0.03,len+0.03,0.07,low-skirt,low-skirt+0.07,frame)
        }
        let under=pts.map{f.pos($0.x,$0.y,low-skirt)};face(under,frame,V(0,-1,0))
        let top=pts.enumerated().map{i,p in f.pos(x+(p.x-x)*1.05,p.y>0 ? p.y+0.1:0,high+0.18)}
        for (s,t) in zip(top,top.dropFirst()) {
            let s1=f.pos(x+dot(P(s.x,s.z)-f.point(x,0),u)*0.7,0.02,high+0.18+capRise), t1=f.pos(x+dot(P(t.x,t.z)-f.point(x,0),u)*0.7,0.02,high+0.18+capRise)
            face([s,t,t1,s1],cap,V(n.x*0.5,1,n.y*0.5))
        }
        face([top[0],top[1],top[2],top[3]].map{$0+V(0,-0.001,0)},cap,V(0,1,0))
    }
    /// A gabled dormer on the front slope of a roof along the street.
    func dormer(_ x:Double,_ width:Double,_ set:Double,_ low:Double,_ high:Double,_ wall:Int,_ tile:Int,_ cols:Int,_ rows:Int,frame:Int=0xeeeae0,rise:Double=0.55,deep:Double=2.2,boards:Int=0xeeeae0,fancy:Bool=false) {
        let l=x-width/2, r=x+width/2
        face([at(l,set,low-0.3),at(r,set,low-0.3),at(r,set,high+0.06),at(l,set,high+0.06)],wall,out)
        for (k,s) in [(l,-1.0),(r,1.0)] {face([at(k,set,low-0.3),at(k,set+deep,low-0.3),at(k,set+deep,high+0.06),at(k,set,high+0.06)],wall,v(u*s,0))}
        gable(l,r,high+0.06,high+rise,set+deep,tile,wall,boards:boards,fancy:fancy,z:-set,over:0.14)
        pane(f,probe,x,width-0.2,low,high,cols,rows,frame,0.015-set)
        f.box(x,0.05-set,width-0.05,0.12,low-0.07,low,frame)
    }
    func door(_ x:Double,_ width:Double,_ high:Double,_ tint:Int,_ frame:Int=0xeeeae0,glazed:Double?=nil,light over:Bool=true,z:Double=0,step:Double=0.0,room:WindowDisplay = .reception) {
        let head=over ? high-0.42:high
        Shell.note(f,x,width,step,head,false)
        f.panel(x,z+0.012,width+0.02,-0.4,high,0x1c1b1d)
        for s in [-1.0,1] {f.box(x+s*(width/2+0.045),z+0.04,0.09,0.11,-0.4,high+0.07,frame)}
        f.box(x,z+0.045,width+0.18,0.12,high,high+0.09,frame)
        if over {f.box(x,z+0.04,width,0.08,head,head+0.06,frame);light(f,probe,x,width-0.06,head+0.08,high-0.02,z+0.03,.home)}
        f.panel(x,z+0.03,width-0.02,step+0.02,head,tint)
        if let glazed {
            light(f,probe,x,width-0.26,glazed,head-0.12,z+0.045,room)
            f.box(x,z+0.05,width-0.22,0.03,glazed-0.05,glazed,tint)
            f.box(x,z+0.04,width-0.25,0.02,step+0.2,glazed-0.17,shade(tint,0.86))
        } else {
            for s in [-1.0,1] {for (lo,hi) in [(0.14,0.44),(0.52,0.9)] {
                let h=head-step
                f.box(x+s*width*0.22,z+0.036,width*0.33,0.02,step+h*lo,step+h*hi,shade(tint,0.84))
            }}
        }
        f.circle(x+width*0.38,z+0.06,step+1.02,0.032,0xb79a66)
        f.box(x,z+0.055,0.24,0.02,step+0.78,step+0.83,0xa88c5c)
        if step>0.03 {f.box(x,z+0.24,width+0.35,0.5,-0.4,step,0x9a8f80)}
        else {f.box(x,z+0.06,width+0.2,0.24,-0.4,0.025,0x8f877b)}
    }
    func shade(_ tint:Int,_ k:Double)->Int {
        let c=[tint>>16,tint>>8&255,tint&255].map{min(255,Int(Double($0)*k))}
        return c[0]<<16|c[1]<<8|c[2]
    }

    // MARK: Shopfronts

    /// Plate glass between x0 and x1 on a stall riser, divided into lights.
    func display(_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ lights:Int,_ frame:Int,_ kind:WindowDisplay,riser:Int?=nil,transom:Double?=nil,bars:(Int,Int)=(1,1),z:Double=0.0) {
        let mid=(x0+x1)/2, span=x1-x0
        f.box(mid,z+0.02,span,0.14,-0.6,low,riser ?? frame)
        f.box(mid,z+0.075,span,0.2,low-0.05,low+0.03,frame)
        let step=span/Double(lights)
        for i in 0..<lights {
            let x=x0+step*(Double(i)+0.5)
            pane(f,probe,x,step,low+0.03,transom ?? high,bars.0,bars.1,frame,z+0.02,kind)
            if let transom {pane(f,probe,x,step,transom,high,2,1,frame,z+0.02,.reception)}
        }
    }
    /// A door set back between two splayed windows.
    func lobby(_ x0:Double,_ x1:Double,_ depth:Double,_ low:Double,_ high:Double,_ frame:Int,_ tint:Int,_ kind:WindowDisplay,splay:Double=0.35,riser:Int?=nil) {
        let s0=x0+splay, s1=x1-splay
        for (p,q) in [(P(x0,0.02),P(s0,-depth)),(P(s1,-depth),P(x1,0.02))] {
            let a=f.point(p.x,p.y), b=f.point(q.x,q.y), len=distance(a,b)
            let g=Front(m,(a+b)/2,b-a), pr=world.residential.share(g,1.5,"street-kit/lobby",depth:0.3)
            g.panel(0,0,len,-0.6,low,riser ?? frame);pane(g,pr,0,len,low,high,1,1,frame,0.01,kind)
        }
        let x=(x0+x1)/2, width=s1-s0
        f.panel(x,-depth,width,2.2,high+0.02,frame)
        door(x,min(0.95,width-0.12),min(2.35,high-0.05),tint,frame,glazed:0.75,light:false,z:-depth)
        face([f.pos(x0,0,high),f.pos(x1,0,high),f.pos(s1,-depth,high),f.pos(s0,-depth,high)],0xe6e1d5,V(0,-1,0))
        face([f.pos(x0,0.1,0.015),f.pos(x1,0.1,0.015),f.pos(s1,-depth,0.03),f.pos(s0,-depth,0.03)],0x8c6a57,V(0,1,0))
    }
    func fascia(_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ tint:Int,_ name:String="",_ ink:Int=0xf2eee2,font:String="Georgia-Bold",size:Double=0.62,cornice:Int?=nil,z:Double=0.0,at centre:Double?=nil,lead:Bool=false) {
        let mid=(x0+x1)/2, span=x1-x0
        f.box(mid,z+0.075,span,0.17,low,high,tint)
        if let cornice {
            f.box(mid,z+0.15,span+0.1,0.32,high,high+0.07,cornice);f.box(mid,z+0.12,span+0.06,0.24,high-0.05,high,cornice)
            f.box(mid,z+0.1,span+0.02,0.2,low-0.03,low+0.025,cornice)
        }
        if lead {f.box(mid,z+0.14,span+0.08,0.34,high+0.07,high+0.1,0x6d7276)}
        if !name.isEmpty {f.sign(name,span*0.86,(high-low)*size,z+0.168,(low+high)/2,ink,centre ?? mid,font:NSFont(name:font,size:18))}
    }
    func pilaster(_ x:Double,_ width:Double,_ high:Double,_ tint:Int,foot:Int?=nil,z:Double=0) {
        f.box(x,z+0.05,width,0.2,-0.6,high,tint)
        f.box(x,z+0.07,width+0.06,0.22,-0.6,0.32,foot ?? tint)
        f.box(x,z+0.12,width+0.05,0.28,high-0.34,high+0.02,tint)
        f.box(x,z+0.155,width*0.55,0.012,0.45,high-0.5,shade(tint,0.93))
    }
    func awning(_ x0:Double,_ x1:Double,_ y:Double,_ reach:Double,_ drop:Double,_ tint:Int,_ stripe:Int?=nil,valance:Double=0.2) {
        let count=max(1,Int((x1-x0)/0.32)), step=(x1-x0)/Double(count)
        for i in 0..<count {
            let l=x0+Double(i)*step, r=l+step, c=i%2==1 ? stripe ?? tint:tint
            let p=[f.pos(l,0.16,y),f.pos(r,0.16,y),f.pos(r,reach,y-drop),f.pos(l,reach,y-drop)]
            face(p,c,V(0,1,0));face(p.map{$0-V(0,0.012,0)},shade(c,0.75),V(0,-1,0))
            f.panel((l+r)/2,reach,step*0.96,y-drop-valance*(i%2==0 ? 1:0.86),y-drop,c)
        }
        for x in [x0+0.05,x1-0.05] {f.rod(f.pos(x,0.1,y-drop-0.35),f.pos(x,reach,y-drop),0.014,0xcfcbc0)}
    }
    /// A sign that hangs over the pavement and reads from both directions.
    func hanging(_ x:Double,_ y:Double,_ width:Double,_ height:Double,_ tint:Int,_ lines:[String],_ ink:Int,reach:Double=0.25,font:String="Georgia-Bold",border:Int=0x222222,scroll:Bool=true) {
        let far=reach+width+0.1, iron=0x232326
        f.rod(f.pos(x,0,y+height+0.12),f.pos(x,far,y+height+0.12),0.022,iron)
        f.rod(f.pos(x,0,y+height+0.62),f.pos(x,far*0.72,y+height+0.13),0.012,iron)
        if scroll {
            for (c,r) in [(0.2,0.13),(0.46,0.085)] {
                for i in 0..<12 {
                    let a=Double(i)*Double.pi/6, b=a+Double.pi/6
                    f.rod(f.pos(x,c+r*cos(a),y+height+0.28+r*sin(a)),f.pos(x,c+r*cos(b),y+height+0.28+r*sin(b)),0.009,iron,5)
                }
            }
        }
        for z in [reach+0.08,reach+width-0.08] {f.rod(f.pos(x,z,y+height),f.pos(x,z,y+height+0.12),0.008,iron,5)}
        f.box(x,reach+width/2,0.05,width+0.05,y-0.025,y+height+0.025,border)
        for s in [-1.0,1] {
            let g=Front(m,f.point(x+s*0.03,reach+width/2),n * -s)
            g.panel(0,0,width-0.02,y,y+height,tint)
            for (i,t) in lines.enumerated() {
                let h=height/(Double(lines.count)+0.4)
                g.sign(t,width*0.84,h*0.62,0.012,y+height-h*(Double(i)+0.7),ink,font:NSFont(name:font,size:18))
            }
        }
    }

    // MARK: Small things

    func pipe(_ x:Double,_ low:Double,_ high:Double,_ tint:Int=0x232326,z:Double=0.1) {
        f.rod(f.pos(x,z,low),f.pos(x,z,high),0.045,tint,8)
        f.box(x,z,0.17,0.15,high-0.02,high+0.17,tint)
        for y in stride(from:low+0.5,to:high,by:1.6) {f.box(x,z-0.03,0.15,0.09,y,y+0.05,tint)}
    }
    func chimney(_ x:Double,_ d:Double,_ low:Double,_ high:Double,_ pots:Int=2,width:Double=0.95,brick:Int=0x9e503d) {
        let g=Front(m,a+u*x+back*d,u)
        g.box(0,0,width,0.62,low,high,brick)
        for (k,o) in [(0.42,0.05),(0.28,0.1),(0.14,0.06)] {g.box(0,0,width+o*2,0.62+o*2,high-k,high-k+0.13,brick)}
        for i in 0..<pots {
            let c=width/Double(pots)*(Double(i)-Double(pots-1)/2)
            g.rod(g.pos(c,0,high),g.pos(c,0,high+0.42),0.12,0xa9603f,10);g.rod(g.pos(c,0,high+0.38),g.pos(c,0,high+0.47),0.145,0xa9603f,10)
        }
    }
    /// Pale or dark headers in a brick wall.
    func chequer(_ x0:Double,_ x1:Double,_ y0:Double,_ y1:Double,_ tint:Int,_ row:Double=0.15,_ step:Double=0.45) {
        var i=0, y=y0
        while y+0.075<y1 {
            var x=x0+(i%2==0 ? 0.06:0.06+step/2)
            while x+0.11<x1 {f.panel(x+0.055,0.006,0.11,y,y+0.066,tint);x+=step}
            y+=row;i+=1
        }
    }
    func quoins(_ x:Double,_ low:Double,_ high:Double,_ tint:Int,_ side:Double) {
        var y=low, long=true
        while y<high {
            let k=long ? 0.36:0.22
            f.box(x+side*k/2,0.0,k,0.03,y,min(high,y+0.225),tint)
            y+=0.225;long.toggle()
        }
    }
    func band(_ x0:Double,_ x1:Double,_ y:Double,_ high:Double,_ tint:Int,out:Double=0.05) {f.box((x0+x1)/2,out/2,x1-x0,out,y,y+high,tint)}
    func plinth(_ high:Double,_ tint:Int) {f.box(w/2,0.015,w,0.05,-0.7,high,tint)}
    /// Upright studs, rails and braces of a timber frame.
    func studs(_ x0:Double,_ x1:Double,_ low:Double,_ high:Double,_ tint:Int,_ gap:Double=0.62,z:Double=0.03,within:((Double)->Double)?=nil) {
        let count=max(1,Int(((x1-x0)/gap).rounded()))
        for i in 0...count {
            let x=x0+(x1-x0)*Double(i)/Double(count), top=min(high,within?(x) ?? high)
            if top>low+0.1 {f.box(x,z/2,0.15,z,low,top,tint)}
        }
    }
    func aboard(_ x:Double,_ z:Double,_ tint:Int,_ lines:[String],_ ink:Int=0xf0ece0,height:Double=0.95) {
        let g=Front(m,f.point(x,z),u*0.9+n*0.35)
        for s in [-1.0,1] {
            let h=Front(m,g.point(0,s*0.16),g.u*s)
            let t=[h.pos(-0.29,0.1,0.02),h.pos(0.29,0.1,0.02),h.pos(0.29,-0.12,height),h.pos(-0.29,-0.12,height)]
            face(t,tint,v(h.n,0.2));face(t,shade(tint,0.6),v(-h.n,-0.2))
            for (i,l) in lines.enumerated() {h.sign(l,0.46,0.085,0.11,height*(0.8-Double(i)*0.17),ink,font:NSFont(name:"ChalkboardSE",size:18))}
        }
    }
    /// Greenery in a trough or up a wall, as many small leaves.
    func leaves(_ pts:[(Double,Double,Double)],_ radius:Double,_ count:Int,_ tints:[Int]) {
        var seed=UInt64(abs(f.origin.x)*1000)+77
        func r()->Double {seed=seed &* 6364136223846793005 &+ 1442695040888963407;return Double(seed>>40)/Double(1<<24)}
        for (x,z,y) in pts {for _ in 0..<count {
            let c=f.pos(x+(r()-0.5)*2*radius,z+(r()-0.5)*radius,y+(r()-0.5)*1.6*radius), s=0.05+r()*0.05
            let d=V(r()-0.5,r()-0.5,r()-0.5)*s*2, g=V(r()-0.5,r()-0.5,r()-0.5)*s*2, t=tints[Int(r()*Double(tints.count))]
            m.tri(c,c+d,c+g,t);m.tri(c,c+g,c+d,t)
        }}
    }
    func trough(_ x0:Double,_ x1:Double,_ y:Double,_ z:Double,_ tint:Int=0x2c2a28) {
        f.box((x0+x1)/2,z,x1-x0,0.2,y,y+0.18,tint)
        leaves(stride(from:x0+0.1,to:x1,by:0.22).map{($0,z,y+0.27)},0.14,16,[0x4c6b35,0x5d7d3e,0x3d5a2c,0xb8486a,0xd9b13f,0xe8e1ea])
    }
}
