import Foundation
import simd

/// Priest End from the Oxford Road to the church, and The Prebendal. Fronts,
/// openings and colours are read by eye from photographs. Positions, eaves and
/// ridges start from the mapped outlines and the lidar roofs.
///
/// Distances are metres in the frame of one front: x from its left end as seen
/// from outside, z towards the viewer.
enum Priestend {
    static let gold=0xc9994f, pale=0xb6a993, rubble=0xb3a998, dressed=0xd9c9a4, slates=0x7f786a
    static let white=0xeeeae0, black=0x26262a, red=0x9f4f37, orange=0xb06548, clay=0x6c463a, moss=0x4d453c
    static let lead=0x4b4a46, oak=0x33302d, render=0xeee9df, sand=0xd2bd93, hung=0x8a4735, tiles=0x7f5a47, buff=0xb5945f, straw=0x9c8762, grey=0x857a66
    static let gatehouse=1236327007, lodge=1236327912, house=1235776209, houseWing=9800000030, chapel=1235776212, solar=1235776213
    static let stribblehills=9000000217, corner=9610000507, two=9000000208, twoWing=9800000032, farmhouse=9630000007, barn=9630006007
    static let ten=Lodges.first+6, fourteen=Lodges.first+7, rycote=9000000201, rycoteGarage=9000000202
    static let weslans=9000000162, crendon=9000000169, midways=9000000213, midwaysWing=9800000033

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case gatehouse:gate(w)
        case lodge:battlements(w)
        case house:prebendal(w)
        case chapel:chapelRange(w,b)
        case solar:solarRange(w,b)
        case stribblehills:gables(w)
        case corner:oldCrown(w);numberOne(w)
        case two:numberTwo(w)
        case farmhouse:farm(w)
        case barn:boardedBarn(w,b)
        case ten:numberTen(w)
        case fourteen:numberFourteen(w)
        case rycote:rycoteHouse(w)
        case rycoteGarage:garage(w)
        case weslans:weslansHouse(w)
        case crendon:gardenHouse(w)
        case midways:midwaysHouse(w)
        // Drawn with the house that each belongs to.
        case houseWing,twoWing,midwaysWing:break
        default:return false
        }
        return true
    }
    /// The generated porches, paths and front gardens belong to the old fronts.
    static func clear(_ fronts:inout [Int:Home]) {
        for id in [gatehouse,lodge,stribblehills,corner,two,farmhouse,rycote,weslans,crendon,midways] {
            guard let h=fronts[id] else {continue}
            fronts[id]=Home(a:h.a,b:h.b,splits:h.splits,style:h.style,runs:h.runs.map{_ in 0},drives:h.drives,marston:h.marston,garageRun:h.garageRun,wing:h.wing,door:h.door,doors:h.doors)
        }
    }
    /// The road end of No. 2 is missing from the map. The lidar took it for a tree.
    static func fit(_ survey:inout Survey) {
        let p=twoFrame
        for i in survey.buildings.indices where survey.buildings[i].id==twoWing {
            let b=survey.buildings[i]
            survey.buildings[i]=Building(id:b.id,name:b.name,points:[p(-0.4,4),p(5.5,4),p(5.5,-7.4),p(-0.4,-7.4)],height:b.height)
        }
        if let i=survey.trees.firstIndex(where:{distance(P($0.x,$0.y),P(-430.1,-235.1))<0.6}) {
            survey.trees.remove(at:i);survey.radii.remove(at:i);survey.crowns.remove(at:i)
        }
    }

    // MARK: Shared parts

    struct Plan {
        let world:World, id:Int, a:P, u:P, n:P, width:Double, datum:Double
        init(_ w:World,_ id:Int,_ a:P,_ b:P,lift:Double=0.09) {
            world=w;self.id=id;self.a=a;width=distance(a,b)
            let d=(b-a)/distance(a,b)
            u=d;n=P(-d.y,d.x)
            datum=[0.0,0.5,1.0].map{w.survey.height(a+(b-a)*$0)}.max()!+lift
        }
        func at(_ x:Double,_ z:Double)->P {a+u*x+n*z}
        func shell(_ x0:Double,_ x1:Double,_ z:Double=0)->Shell {make(at(x0,z),at(x1,z))}
        func make(_ p:P,_ q:P)->Shell {let s=Shell(world,id,p,q);s.m.offset=datum;return s}
        /// The end walls and the back, each seen from outside.
        func left(_ x:Double,_ z:Double,_ depth:Double)->Shell {make(at(x,z-depth),at(x,z))}
        func right(_ x:Double,_ z:Double,_ depth:Double)->Shell {make(at(x,z),at(x,z-depth))}
        func back(_ x0:Double,_ x1:Double,_ z:Double)->Shell {make(at(x1,z),at(x0,z))}
    }
    /// Walls and roof with the ridge along the front.
    static func range(_ s:Shell,_ eave:Double,_ peak:Double,_ depth:Double,_ wall:Int,_ tile:Int,left:Double=0,right:Double=0,ridge:Double=0.5) {
        s.walls(eave,depth,wall);s.roof(eave,peak,depth,tile,wall,left:left,right:right,ridge:ridge)
    }
    /// Walls and roof with a gable towards the front.
    static func wing(_ s:Shell,_ eave:Double,_ peak:Double,_ depth:Double,_ wall:Int,_ tile:Int,boards:Int=white,top:Int?=nil,over:Double=0.2) {
        s.walls(eave,depth,wall)
        s.gable(0,s.w,eave,peak,depth,tile,top ?? wall,boards:boards,over:over)
        s.face([s.at(0,depth,eave),s.at(s.w,depth,eave),s.at(s.w/2,depth,peak)],wall,-s.out)
    }
    /// A leaded window in a dressed stone frame, with `lights` between mullions.
    static func mullion(_ s:Shell,_ x:Double,_ lights:Int,_ low:Double,_ high:Double,hood:Bool=false,each:Double=0.52,z:Double=0.0) {
        let width=Double(lights)*each
        for q in [-1.0,1] {s.f.box(x+q*(width/2+0.08),z+0.02,0.17,0.1,low-0.12,high+0.14,dressed)}
        s.f.box(x,z+0.02,width+0.02,0.1,high,high+0.14,dressed);s.f.box(x,z+0.04,width+0.34,0.15,low-0.14,low,dressed)
        s.casement(x,width,low,high,lights,2,4,lead,z:z+0.005,sill:dressed)
        for i in 0...lights {s.f.box(x-width/2+Double(i)*each,z+0.045,0.1,0.08,low,high,dressed)}
        if hood {
            s.f.box(x,z+0.08,width+0.6,0.17,high+0.16,high+0.25,dressed)
            for q in [-1.0,1] {s.f.box(x+q*(width/2+0.27),z+0.08,0.09,0.15,high-0.1,high+0.17,dressed)}
        }
    }
    /// A sliding sash with glazing bars.
    static func sash(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int=4,_ rows:Int=4,_ tint:Int=white,sill:Int?=nil,z:Double=0.02) {
        s.window(x,width,low,high,cols,rows,tint,sill:sill ?? tint,z:z)
    }
    /// A pair of narrow sashes with sandstone above and below.
    static func pair(_ s:Shell,_ x:Double,_ low:Double,_ high:Double,_ gap:Double=1.35,_ width:Double=0.78) {
        for q in [-0.5,0.5] {sash(s,x+q*gap,width,low,high,2,2,white,sill:sand)}
        s.f.box(x,0.02,gap+width+0.5,0.06,high+0.02,high+0.26,sand);s.f.box(x,0.04,gap+width+0.5,0.12,low-0.22,low-0.02,sand)
    }
    /// Studs and rails with braces. `peak` carries the frame up into a gable.
    static func timbers(_ s:Shell,_ x0:Double,_ x1:Double,_ low:Double,_ eave:Double,_ peak:Double?=nil,rails:[Double]=[2.6],gap:Double=0.95,z:Double=0.045) {
        let mid=(x0+x1)/2, half=(x1-x0)/2
        func top(_ x:Double)->Double {
            guard let peak else {return eave}
            let k=1-abs(x-mid)/half
            return eave+(peak-eave)*k-0.12
        }
        s.studs(x0+0.08,x1-0.08,low,99,oak,gap,z:z,within:top)
        for y in rails+[low,eave-0.1] {s.f.box(mid,z/2,x1-x0,z+0.012,y-0.09,y+0.09,oak)}
        if let peak {
            let y=eave+(peak-eave)*0.45, w=(x1-x0)*0.52
            s.f.box(mid,z/2,w,z+0.012,y-0.08,y+0.08,oak)
            s.board(P(x0,eave),P(mid,peak),z+0.01,0.2,0.05,oak,below:true);s.board(P(x1,eave),P(mid,peak),z+0.01,0.2,0.05,oak,below:true)
        }
        for (x,k) in [(x0+0.1,1.0),(x1-0.1,-1.0)] {s.board(P(x,eave-1.5),P(x+k*0.85,eave-0.15),z+0.012,0.15,0.04,oak)}
    }
    /// Overlapping rows of tiles hung on a wall or gable.
    static func tileHung(_ s:Shell,_ low:Double,_ high:Double,_ tint:Int,_ width:(Double)->(Double,Double)) {
        var y=low, i=0
        while y<high-0.05 {
            let (l,r)=width(y+0.14)
            if r-l>0.15 {
                s.f.box((l+r)/2,0.03,r-l,0.05,y,min(high,y+0.2),i%3==1 ? s.shade(tint,1.1):tint)
                s.f.box((l+r)/2,0.05,r-l,0.03,y,y+0.03,s.shade(tint,0.66))
            }
            y+=0.2;i+=1
        }
    }
    static func gableTiles(_ s:Shell,_ l:Double,_ r:Double,_ eave:Double,_ peak:Double,_ from:Double,_ tint:Int=hung) {
        tileHung(s,from,peak-0.25,tint) {y in
            let k=max(0,(y-eave)/(peak-eave)), half=(r-l)/2*(1-k)-0.08
            return ((l+r)/2-half,(l+r)/2+half)
        }
    }
    static func stack(_ s:Shell,_ x:Double,_ d:Double,_ low:Double,_ high:Double,_ pots:Int=2,_ brick:Int=0x9e503d,_ width:Double=0.85) {
        s.chimney(x,d,low,high,pots,width:width,brick:brick)
    }
    static func stoneStack(_ s:Shell,_ x:Double,_ d:Double,_ low:Double,_ high:Double,_ tint:Int,_ width:Double=0.95) {
        let g=Front(s.m,s.a+s.u*x+s.back*d,s.u)
        g.box(0,0,width,0.8,low,high,tint)
        g.box(0,0,width+0.14,0.94,high-0.55,high-0.43,dressed);g.box(0,0,width+0.22,1.02,high,high+0.14,dressed);g.box(0,0,width-0.2,0.6,high+0.14,high+0.24,0x3a3733)
    }
    /// Thick straw with a rounded back. A hipped end slopes in above `hip`.
    static func thatch(_ s:Shell,_ x0:Double,_ x1:Double,_ depth:Double,_ eave:Double,_ peak:Double,_ tint:Int,left:Double?=nil,right:Double?=nil,wall:Int=render) {
        let steps=8, mid=depth/2, up=V(0,1,0)
        // Distance in from the front eave, height and end positions at each step.
        var rows=[(d:Double,y:Double,l:Double,r:Double)]()
        for i in 0...steps {
            let t=Double(i)/Double(steps), swell=0.11*sin(Double.pi*t)
            let y=eave+0.22+(peak-eave-0.22)*(t+swell)
            var l=x0-0.3, r=x1+0.3
            if let left {l+=max(0,y-left)*0.75}
            if let right {r-=max(0,y-right)*0.75}
            rows.append((-0.5+(mid+0.5)*t,y,l,r))
        }
        for (i,(p,q)) in zip(rows,rows.dropFirst()).enumerated() {
            let c=s.shade(tint,[0.94,1.0,0.97,1.03][i%4])
            s.face([s.at(p.l,p.d,p.y),s.at(p.r,p.d,p.y),s.at(q.r,q.d,q.y),s.at(q.l,q.d,q.y)],c,up)
            s.face([s.at(p.l,depth-p.d,p.y),s.at(p.r,depth-p.d,p.y),s.at(q.r,depth-q.d,q.y),s.at(q.l,depth-q.d,q.y)],c,up)
            for (a,b,k,hip) in [(p.l,q.l,-1.0,left),(p.r,q.r,1.0,right)] {
                if let hip, q.y>hip {
                    s.face([s.at(a,p.d,p.y),s.at(a,depth-p.d,p.y),s.at(b,depth-q.d,q.y),s.at(b,q.d,q.y)],c,V(s.u.x*k,0.7,s.u.y*k))
                } else {
                    // The cut end of the straw, and its underside.
                    for back in [false,true] {
                        func o(_ x:Double,_ d:Double,_ y:Double)->V {s.at(x,back ? depth-d:d,y)}
                        s.face([o(a,p.d,p.y),o(b,q.d,q.y),o(b,q.d+0.12,q.y-0.34),o(a,p.d+0.12,p.y-0.34)],s.shade(tint,0.72),v(s.u*k,0))
                        let e=k<0 ? 0.0:s.w
                        s.face([o(a,p.d+0.12,p.y-0.34),o(b,q.d+0.12,q.y-0.34),o(e,q.d+0.12,q.y-0.34),o(e,p.d+0.12,p.y-0.34)],s.shade(tint,0.5),V(0,-1,0))
                    }
                }
            }
        }
        let e=rows[0]
        for back in [false,true] {
            func o(_ x:Double,_ d:Double,_ y:Double)->V {s.at(x,back ? depth-d:d,y)}
            s.face([o(e.l,e.d,e.y),o(e.r,e.d,e.y),o(e.r,e.d+0.1,e.y-0.32),o(e.l,e.d+0.1,e.y-0.32)],s.shade(tint,0.74),back ? -s.out:s.out)
            s.face([o(e.l,e.d+0.1,e.y-0.32),o(e.r,e.d+0.1,e.y-0.32),o(e.r,0.02,e.y-0.3),o(e.l,0.02,e.y-0.3)],s.shade(tint,0.5),V(0,-1,0))
        }
        // Wall inside each end, up to the hip or the ridge.
        for (x,k,hip) in [(0.0,-1.0,left),(s.w,1.0,right)] {
            let top=hip ?? peak-0.1, t=(top-eave)/(peak-eave)
            s.face([s.at(x,0,eave),s.at(x,depth,eave),s.at(x,depth-mid*t,top),s.at(x,mid*t,top)],wall,v(s.u*k,0))
        }
        // A thicker ridge, cut in scallops along its lower edge.
        let a=rows[steps-1], z=rows[steps], count=max(2,Int((z.r-z.l)/0.55)), each=(z.r-z.l)/Double(count)
        for i in 0..<count {for back in [false,true] {
            func o(_ x:Double,_ d:Double,_ y:Double)->V {s.at(x,back ? depth-d:d,y)}
            let l=z.l+Double(i)*each, r=l+each, c=s.shade(tint,0.86)
            s.face([o(l,a.d,a.y+0.07),o((l+r)/2,a.d-0.2,a.y-0.05),o(r,a.d,a.y+0.07),o(r,z.d,z.y+0.09),o(l,z.d,z.y+0.09)],c,up)
        }}
    }
    /// A dormer under a swept hood of straw.
    static func eyebrow(_ s:Shell,_ x:Double,_ set:Double,_ low:Double,_ width:Double,_ tint:Int,_ frame:Int) {
        s.casement(x,width,low,low+0.62,2,2,2,frame,z:-set+0.02)
        s.f.box(x,-set-0.4,width+0.12,0.8,low-0.4,low+0.68,render)
        let n=8
        func hood(_ i:Int,_ d:Double,_ lift:Double)->V {
            let t=Double(i)/Double(n), k=sin(Double.pi*t)
            return s.at(x+(t-0.5)*(width+1.1),d,low-0.3+1.12*k+lift)
        }
        for i in 0..<n {
            s.face([hood(i,set-0.35,0),hood(i+1,set-0.35,0),hood(i+1,set+1.9,0.35),hood(i,set+1.9,0.35)],tint,V(0,1,0))
            s.face([hood(i,set-0.35,0),hood(i+1,set-0.35,0),hood(i+1,set-0.28,-0.2),hood(i,set-0.28,-0.2)],s.shade(tint,0.7),s.out)
        }
    }

    // MARK: The Prebendal, from the road

    /// The long stone range that the drive passes through.
    /// The arch is wider than the drive that the map takes through it.
    static func widen(_ plans:inout [Int:DrivePlan]) {
        guard let plan=plans[gatehouse], let run=plan.runs.first else {return}
        let half=1.85
        let solids=plan.solids.map {$0.map {(p:P)->P in
            let d=dot(p-run.a,run.normal)
            return abs(abs(d)-run.half)<0.02 ? p+run.normal*((d>0 ? half:-half)-d):p
        }}
        plans[gatehouse]=DrivePlan(runs:[DrivePlan.Drive(way:run.way,a:run.a,b:run.b,half:half)],solids:solids)
    }
    static func gate(_ w:World) {
        let p=Plan(w,gatehouse,P(-334.48,-410.64),P(-330.97,-421.84)), z=0.4, deep=6.2, eave=4.6, peak=7.6
        let l=14.05, r=17.75, spring=1.95, crown=3.65
        // The wall stops at both sides of the archway.
        for (a,b) in [(0.0,l),(r,26.8)] {p.shell(a,b,z).walls(eave,deep,gold)}
        let s=p.shell(0,26.8,z)
        let steps=16
        func arch(_ i:Int,_ d:Double)->V {
            let t=Double.pi*Double(i)/Double(steps), c=(l+r)/2, h=(r-l)/2
            return s.at(c-cos(t)*h,d,spring+sin(t)*(crown-spring))
        }
        func over(_ i:Int,_ d:Double)->V {let q=arch(i,d);return V(q.x,eave,q.z)}
        func ring(_ i:Int,_ d:Double)->V {
            let t=Double.pi*Double(i)/Double(steps), c=(l+r)/2, h=(r-l)/2+0.3
            return s.at(c-cos(t)*h,d,spring+sin(t)*(crown-spring+0.3))
        }
        for i in 0..<steps {
            for (d,k) in [(0.0,1.0),(deep,-1.0)] {
                s.face([arch(i,d),arch(i+1,d),over(i+1,d),over(i,d)],gold,s.out*k)
                let e=d-k*0.035
                s.face([arch(i,e),arch(i+1,e),ring(i+1,e),ring(i,e)],dressed,s.out*k)
            }
            s.face([arch(i,0),arch(i+1,0),arch(i+1,deep),arch(i,deep)],0x9b8463,V(0,-1,0))
        }
        // Shots, sound and sight meet the vault and both sides of the passage.
        var shell=[(V,V,V)]()
        func solid(_ q:[V]) {for k in 2..<q.count {shell.append((q[0]+V(0,s.base,0),q[k-1]+V(0,s.base,0),q[k]+V(0,s.base,0)))}}
        for i in 0..<steps {solid([arch(i,0),arch(i+1,0),arch(i+1,deep),arch(i,deep)])}
        for x in [l,r] {solid([s.at(x,0,-0.7),s.at(x,deep,-0.7),s.at(x,deep,spring),s.at(x,0,spring)])}
        w.driveShell[gatehouse]=shell
        s.roof(eave,peak,deep,slates,gold,over:0.2)
        // An open iron gate at the back of the arch.
        for (x,k) in [(l+0.05,1.0),(r-0.05,-1.0)] {
            for i in 0...9 {let d=deep+Double(i)*0.17;s.f.rod(s.f.pos(x+k*0.02,-d,0.1),s.f.pos(x+k*0.02,-d,2.0+0.05*Double(i%2)),0.013,black,5)}
            for y in [0.16,1.1,1.9] {s.f.rod(s.f.pos(x+k*0.02,-deep,y),s.f.pos(x+k*0.02,-deep-1.55,y),0.02,black,5)}
        }
        // Left of the arch: a plain length, then a gabled one.
        mullion(s,3.0,2,3.2,4.1);mullion(s,3.2,1,1.0,1.8);mullion(s,5.9,2,3.2,4.1);mullion(s,5.4,2,1.0,2.0,hood:true);mullion(s,7.0,1,0.8,1.3)
        let g=p.shell(7.8,11.75,z+0.12);wing(g,eave,7.25,3.4,gold,slates,boards:dressed,over:0.05)
        mullion(g,g.w/2,3,3.55,4.6);mullion(g,g.w/2,4,0.95,2.0,hood:true)
        stoneStack(s,6.9,3.1,6.6,9.5,gold)
        s.dormer(16.3,1.3,1.35,5.95,6.5,0x5c4a3a,slates,2,1,frame:lead,rise:0.16,deep:1.6,boards:0x5c4a3a)
        s.f.circle(18.7,0.03,2.75,0.25,0xf2f0e8);s.f.circle(18.7,0.036,2.75,0.225,0x2a5d9f)
        // Right of the arch: a gabled bay, the door and the cross wing.
        let b=p.shell(20.0,23.9,z+0.85);wing(b,eave,7.3,4,gold,slates,boards:dressed,over:0.05)
        mullion(b,b.w/2,5,3.25,4.4);mullion(b,b.w/2,5,0.85,2.05);b.band(0,b.w,2.75,0.1,dressed)
        mullion(s,25.3,3,3.3,4.15);mullion(s,24.6,2,0.95,2.0)
        s.door(26.0,0.95,2.1,0x74441f,dressed,light:false,step:0.12)
        s.face([s.at(24.1,-1.35,2.45),s.at(26.8,-1.35,2.45),s.at(26.8,0,3.0),s.at(24.1,0,3.0)],slates,V(0,1,0))
        s.f.box(24.2,1.25,0.16,0.16,-0.3,2.42,0x6b4a30)
        stoneStack(s,22.0,3.1,6.6,9.7,gold)
        let t=p.shell(26.7,28.0,2.6);wing(t,4.7,6.2,3,gold,slates,boards:dressed,over:0.04)
        mullion(t,0.65,1,3.4,4.3);mullion(t,0.65,1,1.0,2.0)
        let c=p.shell(27.9,34.3,3.5);wing(c,4.5,8.0,10.2,gold,slates,boards:dressed,over:0.05)
        mullion(c,c.w/2,4,3.4,4.5);mullion(c,c.w/2,4,0.85,2.05);stoneStack(c,c.w/2,5.2,7.2,9.7,gold)
        let creeper=[0x6f6a35,0x7d6a3c,0x5d6a34,0x86603a]
        var ivy=[(Double,Double,Double)]()
        for i in 0..<34 {
            let q=Double(i), x=0.3+q*0.18, reach=max(0.35,1-abs(x-3.2)/3.6)
            ivy.append((x,0.05,2.6+(q*1.7).truncatingRemainder(dividingBy:3.6)*reach))
        }
        c.leaves(ivy,0.42,34,creeper)
        let trail:[(Double,Double,Double)]=stride(from:0.0,to:16,by:1).map{q in (13.7+q*0.05,0.08,0.3+q*0.26)}
        s.leaves(trail,0.3,18,creeper)
        for q in [p.right(34.3,3.5,10.2),p.back(27.9,34.3,-6.7)] {for x in [q.w*0.3,q.w*0.7] {mullion(q,x,2,3.3,4.3);mullion(q,x,2,0.95,2.0)}}
        let end=p.left(0,z,deep), rear=p.back(0,26.8,z-deep)
        mullion(end,3.1,2,3.3,4.2);mullion(end,3.1,2,1.0,2.0)
        for x in stride(from:1.8,to:26,by:2.9) where abs(26.8-x-15.9)>2.9 {mullion(rear,x,2,3.3,4.2);mullion(rear,x,2,1.0,2.0)}
        s.done()
        // The tarmac court between the range and the road.
        for q in court {Areas.cover(q)}
    }
    static let court=[[P(-327.4,-430.2),P(-319.0,-431.0),P(-301.0,-419.5),P(-306.2,-410.4),P(-326.9,-419.4)],
                      [P(-326.9,-419.4),P(-306.2,-410.4),P(-322.9,-392.9),P(-324.3,-393.6)]]

    /// The square lodge by the road, with battlements and a chimney.
    static func battlements(_ w:World) {
        let p=Plan(w,lodge,P(-291.71,-428.54),P(-284.43,-429.38)), d=7.84, wide=p.width, top=5.75
        let s=p.shell(0,wide);s.walls(top,d,buff)
        s.face([s.at(0,0,5.1),s.at(wide,0,5.1),s.at(wide,d,5.1),s.at(0,d,5.1)],0x7b7d7c,V(0,1,0))
        let sides=[s,p.right(wide,0,d),p.back(0,wide,-d),p.left(0,0,d)]
        for (i,q) in sides.enumerated() {
            q.f.box(q.w/2,0.06,q.w+0.24,0.16,4.72,4.86,dressed)
            q.f.box(q.w/2,-0.14,q.w,0.28,5.1,top,buff)
            let count=6, step=q.w/Double(count)
            for k in 0..<count {
                let x=(Double(k)+0.5)*step
                q.f.box(x,-0.14,step*0.6,0.3,top,top+0.4,buff);q.f.box(x,-0.14,step*0.6+0.12,0.46,top+0.4,top+0.52,dressed)
                q.f.box(x+step/2,-0.14,step*0.42,0.42,top,top+0.09,dressed)
            }
            switch i {
            case 0:mullion(q,2.7,3,3.15,4.15);mullion(q,2.7,3,0.75,1.85);q.pipe(4.75,0,4.9,black)
            case 1:mullion(q,2.5,2,3.15,4.15);mullion(q,5.5,2,3.15,4.15);q.door(5.4,0.95,2.1,0x3d3a33,dressed,light:false)
            case 2:mullion(q,2.4,2,3.15,4.15);mullion(q,5.0,2,0.75,1.85)
            default:mullion(q,q.w-2.5,2,3.15,4.15);mullion(q,q.w-2.5,2,0.75,1.85);q.pipe(q.w-1.7,0,4.9,black)
                // Creeper over the side towards the court.
                var ivy=[(Double,Double,Double)]()
                for i in 0..<46 {
                    let t=Double(i), x=(t*0.83).truncatingRemainder(dividingBy:q.w-0.6)+0.3, hang=1.0+1.6*abs(sin(t*0.4))
                    ivy.append((x,0.05,4.6-(t*0.47).truncatingRemainder(dividingBy:hang)))
                }
                q.leaves(ivy,0.42,34,[0x6f7a35,0x86803c,0x5d6a34,0x7a4f2f])
            }
        }
        stoneStack(s,5.2,4.6,5.0,7.3,buff,1.4)
        // An iron gate beside the lodge, then a rubble wall.
        let e=p.right(wide,0,d)
        for i in 0...8 {let z=0.1+Double(i)*0.14;e.f.rod(e.f.pos(0.6,z,0.05),e.f.pos(0.6,z,1.95+0.1*sin(Double(i)/8*Double.pi)),0.014,black,5)}
        for y in [0.15,1.0,1.85] {e.f.rod(e.f.pos(0.6,0.08,y),e.f.pos(0.6,1.24,y),0.02,black,5)}
        s.done()
    }

    // MARK: The Prebendal, behind the gatehouse

    static func wallsOf(_ w:World,_ b:Building,_ wall:Int,_ tile:Int,_ each:(Int,Shell,Double)->Void) {
        WenmanRoad.dress(w,b,wall,tile) {i,s,h in s.f.box(s.w/2,0.05,s.w+0.1,0.1,h-0.1,h+0.02,0x5c4a3a);each(i,s,h)}
    }
    /// The house has several ranges. Their outlines are mapped and the ridge
    /// lines follow the aerial view. The windows are placed by judgement.
    static func prebendal(_ w:World) {
        let p=Plan(w,house,P(-445.43,-463.15),P(-407.0,-465.01)), wide=p.width
        let west=p.shell(0,14.8,0);range(west,4.3,7.0,6.95,rubble,tiles)
        let yard=p.back(5.6,11.4,-12.2);wing(yard,4.3,6.6,5.4,rubble,tiles,boards:dressed)
        let main=p.shell(14.7,wide-0.4,1.4);range(main,5.5,8.7,8.9,rubble,tiles)
        let middle=p.shell(14.7,23.35,5.04);wing(middle,5.1,8.3,7.5,rubble,tiles,boards:dressed)
        let right=p.shell(28.35,35.2,12.1);wing(right,5.2,8.4,15,rubble,tiles,boards:dressed)
        // A lower roof leans against the outer side of the right-hand range.
        let lean=p.shell(35.2,37.8,12.1), d=10.7
        lean.walls(2.7,d,rubble)
        lean.face([lean.at(-0.05,-0.15,4.3),lean.at(lean.w+0.25,-0.15,2.6),lean.at(lean.w+0.25,d,2.6),lean.at(-0.05,d,4.3)],tiles,V(lean.u.x,1.6,lean.u.y))
        lean.face([lean.at(0,0,2.7),lean.at(lean.w,0,2.7),lean.at(0,0,4.25)],rubble,lean.out)
        // The gabled porch of two storeys.
        let porch=p.shell(24.0,27.4,3.2);wing(porch,4.9,6.9,3.5,rubble,tiles,boards:dressed)
        porch.f.panel(1.7,0.02,1.35,-0.4,1.9,0x2b2320);porch.f.arch(1.7,0.02,1.9,0.68,0.32,0.2,dressed)
        for q in [-0.76,0.76] {porch.f.box(1.7+q,0.04,0.18,0.1,-0.4,1.95,dressed)}
        mullion(porch,1.7,3,3.3,4.4,hood:true)
        for x in [2.6,7.2,11.6] {mullion(west,x,3,1.0,2.1,hood:true);mullion(west,x,2,3.1,4.0)}
        for (s,lights) in [(middle,4),(right,4)] {mullion(s,s.w/2,lights,1.0,2.3,hood:true);mullion(s,s.w/2,lights-1,3.5,4.7,hood:true);mullion(s,s.w/2,1,6.2,6.9)}
        for (s,depth) in [(p.right(23.35,5.04,3.6),3.6),(p.left(28.35,12.1,10.6),10.6)] {
            for x in stride(from:1.8,to:depth,by:2.9) {mullion(s,x,2,1.0,2.2,hood:true);mullion(s,x,2,3.5,4.6)}
        }
        let east=p.right(37.8,12.1,d);for x in [1.8,5.2,8.8] {mullion(east,x,2,1.0,2.0)}
        let end=p.right(wide-0.4,1.4,8.9);for x in [2.4,6.4] {mullion(end,x,2,1.0,2.2,hood:true);mullion(end,x,2,3.5,4.6,hood:true)}
        let far=p.left(0,0,6.95);mullion(far,3.4,3,1.0,2.1,hood:true);mullion(far,3.4,2,3.1,4.0)
        let north=p.back(14.7,wide-0.4,-7.5);for x in stride(from:1.9,to:north.w,by:3.2) {mullion(north,x,2,1.0,2.2);mullion(north,x,2,3.5,4.6)}
        mullion(yard,yard.w/2,2,1.0,2.1);mullion(yard,yard.w/2,2,3.0,3.9)
        for (s,x,back,high) in [(main,1.0,4.4,10.3),(main,11.4,4.4,10.4),(right,3.4,8.0,10.2),(west,0.6,3.5,8.6)] {stoneStack(s,x,back,high-3.2,high,rubble)}
        main.done()
    }
    static func lancet(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double) {
        s.f.box(x,0.02,width+0.36,0.08,low-0.12,high,dressed)
        s.f.arch(x,0.062,high,0.0,0.0,width/2+0.18,dressed)
        s.f.panel(x,0.066,width,low,high,0x2c3338);s.f.arch(x,0.07,high-0.01,0.0,0.0,width/2,0x2c3338)
        for y in stride(from:low+0.3,to:high,by:0.32) {s.f.panel(x,0.074,width,y,y+0.025,0x565b5c)}
    }
    static func chapelRange(_ w:World,_ b:Building) {
        wallsOf(w,b,rubble,tiles) {_,s,h in
            if dot(s.n,P(1,0))>0.8 {
                // Three stepped lancets at the east end.
                for (x,top) in [(-1.25,4.7),(0.0,5.4),(1.25,4.7)] {lancet(s,s.w/2+x,0.62,2.6,top)}
            } else if s.w>7 {
                for x in [s.w*0.3,s.w*0.7] {lancet(s,x,0.5,3.4,4.9)}
                if dot(s.n,P(0,1))>0.8 {s.f.box(s.w*0.82,0.04,1.35,0.1,-0.3,2.35,dressed);s.f.panel(s.w*0.82,0.1,1.0,-0.3,2.15,0x5a4028)}
            }
            for x in [0.2,s.w-0.2] {s.f.box(x,0.02,0.4,0.07,-0.5,h-0.1,pale)}
        }
    }
    static func solarRange(_ w:World,_ b:Building) {
        wallsOf(w,b,rubble,tiles) {_,s,h in
            if s.w>10 {
                for (k,x) in [0.14,0.38,0.62,0.86].enumerated() {
                    mullion(s,s.w*x,k==1 ? 3:2,3.7,5.0,hood:true);if k != 2 {mullion(s,s.w*x,2,1.0,2.1)}
                }
            } else if dot(s.n,P(1,0))>0.8 {
                for y in [0.0,2.9] {s.f.box(s.w*0.5,0.04,1.3,0.1,y-0.3,y+2.15,dressed);s.f.panel(s.w*0.5,0.1,0.95,y-0.3,y+2.0,0x5a4028)}
            } else {
                mullion(s,s.w*0.7,2,3.4,4.7,hood:true)
                // The chimney climbs the outside of the end wall.
                s.f.box(s.w*0.25,0.35,1.7,0.7,-0.6,4.6,rubble);s.f.box(s.w*0.25,0.3,1.1,0.6,4.6,10.2,rubble);s.f.box(s.w*0.25,0.3,1.3,0.8,10.2,10.35,dressed)
            }
        }
    }

    // MARK: The corner of Priest End and the High Street

    /// Stribblehills, timber framed with brick between the posts.
    static func gables(_ w:World) {
        let p=Plan(w,stribblehills,P(-390.10,-280.64),P(-375.87,-291.46)), wide=p.width, eave=5.2, tile=0x674a3f
        let s=p.shell(0,wide,-0.35);range(s,eave,8.2,6.9,orange,tile)
        wing(p.shell(9.6,wide-0.1,-7.2),4.8,7.6,6.1,orange,tile,boards:oak);wing(p.shell(0.2,8.6,-7.2),3.4,6.4,6.0,orange,tile,boards:oak)
        timbers(s,0,wide,0.35,eave,rails:[2.75])
        for (x0,x1,peak) in [(0.0,5.5,8.15),(11.6,wide,8.6)] {
            let g=p.shell(x0,x1), c=g.w/2
            wing(g,eave,peak,4.4,orange,tile,boards:oak,over:0.32);timbers(g,0,g.w,0.35,eave,peak,rails:[2.75])
            sash(g,c,0.95,6.05,6.95,2,2)
            for (low,high) in [(3.3,4.75),(0.75,2.35)] {
                sash(g,c,1.25,low,high,4,4);for q in [-0.92,0.92] {sash(g,c+q,0.5,low,high,2,4)}
                g.f.box(c,0.12,2.6,0.26,high+0.08,high+0.17,white)
            }
        }
        sash(s,8.6,1.15,3.3,4.75);sash(s,8.6,1.15,0.75,2.35)
        for high in [4.75,2.35] {s.f.box(8.6,0.12,1.6,0.26,high+0.08,high+0.17,white)}
        // The rendered porch with its own tiled gable.
        let q=p.shell(5.15,6.95,1.25);wing(q,2.15,3.35,1.9,0xe6d9c0,tile,boards:oak)
        q.f.panel(0.9,0.02,0.95,-0.4,1.85,0x211d1b);q.f.arch(0.9,0.022,1.84,0,0,0.475,0x211d1b)
        // The end wall towards the church, above a rubble ground floor.
        let e=p.right(wide,-0.35,6.9);e.f.box(e.w/2,0.02,e.w,0.05,-0.6,2.6,rubble)
        timbers(e,0,e.w,2.75,eave,8.2,rails:[4.0]);sash(e,e.w/2,0.95,6.0,6.95,2,2);sash(e,e.w*0.42,1.15,3.2,4.65);sash(e,e.w*0.42,1.15,0.8,2.2,z:0.05)
        let l=p.left(0,-0.35,6.9);timbers(l,0,l.w,0.35,eave,8.2);sash(l,l.w/2,1.1,3.3,4.7);sash(l,l.w/2,1.1,0.8,2.3)
        stack(s,9.4,3.3,7.4,9.7,3);stack(s,14.6,2.6,7.9,10.3,2);stack(s,wide-0.6,8.4,4.3,10.2,2)
        let r=p.back(0.2,wide-0.1,-13.3);for x in [2.2,5.8,11.0,15.0] {r.casement(x,1.3,x<9 ? 2.9:1.0,x<9 ? 4.2:2.2,2,1,2)}
        // Iron railings along the front garden.
        for i in 0...86 {
            let x=0.4+Double(i)*0.2, y=s.world.survey.height(p.at(x,2.6))-p.datum
            s.f.rod(v(p.at(x,2.6),y),v(p.at(x,2.6),y+1.0),0.011,black,4)
            if i>0 {for h in [0.18,0.9] {s.f.rod(v(p.at(x-0.2,2.6),y+h),v(p.at(x,2.6),y+h),0.016,black,4)}}
        }
        s.done()
    }
    /// The former public house on the corner, whose front is in the High Street.
    static func oldCrown(_ w:World) {
        let p=Plan(w,corner,P(-367.47,-266.83),P(-371.43,-274.56)), wide=p.width, eave=4.95, peak=8.35, d=6.4, cream=0xe3d9c2
        let s=p.shell(0,wide);range(s,eave,peak,d,render,moss);stack(s,wide*0.72,d*0.72,6.2,9.3,2)
        for x in [0.19,0.5,0.8] {
            sash(s,wide*x,x==0.5 ? 0.82:1.05,3.2,4.55,x==0.5 ? 3:4,x==0.5 ? 3:4,cream)
            if x != 0.5 {sash(s,wide*x,1.1,1.0,2.45,4,4,cream)}
        }
        s.f.box(wide/2,0.03,1.55,0.08,-0.3,2.62,cream);s.f.box(wide/2,0.05,1.5,0.08,2.18,2.25,cream);s.f.panel(wide/2,0.08,1.36,2.27,2.55,0x344451)
        for q in [-0.34,0.34] {s.f.panel(wide/2+q,0.085,0.66,0.02,2.16,0x8d9880);for (l,h) in [(0.2,0.75),(0.85,1.4),(1.5,2.0)] {s.f.panel(wide/2+q,0.09,0.44,l,h,0x7f8b73)}}
        for x in [wide/2-1.35,wide/2+1.35] {s.f.rod(s.f.pos(x,0.05,2.6),s.f.pos(x,0.4,2.75),0.02,black);s.f.rod(s.f.pos(x,0.05,2.4),s.f.pos(x,0.4,2.75),0.014,black)}
        // The end towards Priest End, with an angled bay by the footway.
        let e=p.right(wide,0,d)
        sash(e,e.w*0.55,1.0,3.3,4.7,4,4,cream);e.casement(e.w*0.5,0.85,6.0,6.85,2,1,2,cream)
        e.bay(e.w*0.62,2.0,0.55,1.05,2.4,cream,4,4,cap:moss,skirt:0.12,capRise:0.12);e.f.box(e.w*0.62,0.2,1.2,0.42,-0.6,1.0,black)
        e.pipe(e.w*0.06,0.2,eave-0.2,cream)
        e.f.box(e.w*0.13,0.03,1.15,0.04,2.95,3.2,0xf0eee6);e.f.box(e.w*0.13,0.036,1.1,0.04,2.975,3.175,0x1c1c1e);e.f.sign("PRIEST END",0.98,0.13,0.062,3.07,0xf0eee6,e.w*0.13)
        for (q,skip) in [(s,wide/2),(e,-9.0),(p.back(0,wide,-d),-9.0)] {
            for (l,r) in [(0.0,skip>0 ? skip-0.82:q.w),(skip>0 ? skip+0.82:q.w,q.w)] where r-l>0.1 {q.f.box((l+r)/2,0.012,r-l,0.045,-0.6,0.85,black)}
        }
        let b=p.back(0,wide,-d);for x in [0.3,0.7] {b.casement(b.w*x,1.1,3.2,4.3,2,1,2);b.casement(b.w*x,1.2,1.0,2.2,2,1,2)}
        s.done()
    }
    /// No. 1: thatched, with a cross wing at the far end.
    static func numberOne(_ w:World) {
        let p=Plan(w,corner,P(-371.43,-274.56),P(-388.46,-265.85)), wide=p.width, dark=0x25272a, paint=0xeee9df
        let s=p.shell(6.4,14.4,-1.3);s.walls(2.45,6.2,paint);thatch(s,0.2,8.0,6.2,2.4,6.3,straw)
        s.plinth(0.42,black);s.casement(2.5,1.35,1.1,2.0,3,1,3,dark);stack(s,7.6,2.5,5.3,8.1,1,0x8a4a38,0.7)
        for x in [2.6,4.5] {eyebrow(s,x,0.1,3.35,0.95,straw,dark)}
        // The lean-to porch faces along the street.
        let q=p.shell(10.9,12.7,0.1);q.walls(2.15,1.6,paint);q.face([q.at(-0.1,-0.2,2.1),q.at(1.9,-0.2,2.1),q.at(1.9,1.6,2.75),q.at(-0.1,1.6,2.75)],0x86493a,V(0,1,0))
        p.left(10.9,0.1,1.45).door(0.75,0.85,2.0,dark,dark,light:false,step:0.1);q.casement(1.0,0.6,1.0,1.75,1,2,3,dark)
        // The cross wing has a half hip towards the road.
        let c=p.shell(13.6,wide,0.35);c.walls(2.75,8.2,paint);c.plinth(0.5,black)
        let e=p.left(13.6,0.35,8.2);e.plinth(0.5,black);e.casement(e.w-1.6,1.0,1.1,1.95,2,2,3,dark);e.casement(e.w-0.55,0.5,1.1,1.95,1,2,3,dark)
        let along=p.right(wide,0.35,8.2)
        thatch(along,0,8.2,wide-13.6,2.7,6.5,straw,left:4.7,right:4.9,wall:paint)
        c.casement(c.w/2,1.15,3.35,4.25,2,2,3,dark)
        for k in [-1.0,1] {c.board(P(c.w/2+k*1.95,2.9),P(c.w/2+k*0.8,4.6),0.04,0.2,0.05,oak)};c.f.box(c.w/2,0.03,c.w,0.06,2.75,2.97,oak)
        along.casement(2.2,1.2,1.1,2.0,2,2,3,dark);along.casement(5.8,1.2,1.1,2.0,2,2,3,dark)
        s.done()
    }

    // MARK: South-east side

    static func twoFrame(_ x:Double,_ z:Double)->P {
        let a=P(-428.61,-229.04), u=normalize(P(-442.42,-218.05)-a);return a+u*x+P(-u.y,u.x)*z
    }
    /// No. 2: a timbered cross wing and a thatched range joined by a tiled link.
    static func numberTwo(_ w:World) {
        let p=Plan(w,two,P(-428.61,-229.04),P(-442.42,-218.05)), wide=p.width, tile=0x70503f, iron=0x2d2a28
        let c=p.shell(-0.4,5.5,4.0), d=11.4, eave=4.65, peak=7.75
        c.walls(eave,d,render)
        // Its roof is hipped back at both ends above the tie beam.
        let k=0.45, mid=c.w/2, tie=eave+(peak-eave)*(1-k), up=V(0,1,0), o=0.28, low=eave-o*(peak-eave)/mid
        for q in [0.0,1.0] {
            let x=q==0 ? -o:c.w+o, m=q==0 ? mid*(1-k):c.w-mid*(1-k)
            c.face([c.at(x,-o,low),c.at(x,d+o,low),c.at(m,d+o,tie),c.at(mid,d-1.3,peak),c.at(mid,1.3,peak),c.at(m,-o,tie)],tile,V(c.u.x*(q*2-1),1,c.u.y*(q*2-1)))
        }
        let l=mid*(1-k), r=c.w-l
        c.face([c.at(l,-o,tie),c.at(r,-o,tie),c.at(mid,1.3,peak)],tile,up+c.out);c.face([c.at(l,d+o,tie),c.at(r,d+o,tie),c.at(mid,d-1.3,peak)],tile,up-c.out)
        for (z,s) in [(0.0,1.0),(d,-1.0)] {c.face([c.at(0,z,eave),c.at(c.w,z,eave),c.at(r,z,tie),c.at(l,z,tie)],render,c.out*s)}
        c.ridgeTiles(c.at(mid,1.3,peak),c.at(mid,d-1.3,peak),tile)
        stack(c,mid+0.35,4.6,6.9,9.0,2);stack(c,mid-0.7,7.0,6.6,8.9,1)
        c.studs(0.08,c.w-0.08,0.45,99,oak,1.15,z:0.05) {x in min(tie,eave+(peak-eave)*(1-abs(x-mid)/mid))}
        for y in [0.45,1.6,2.55,3.6,eave] {c.f.box(mid,0.025,c.w,0.062,y-0.08,y+0.08,oak)}
        c.plinth(0.36,black)
        // Two floors of oriel under a small gable.
        let v0=p.shell(-0.4+mid-1.1,-0.4+mid+1.1,4.45);wing(v0,4.35,5.55,1.6,render,tile,boards:iron)
        v0.casement(1.1,1.7,3.35,4.25,4,2,4,iron);v0.casement(1.1,1.7,1.15,2.2,4,2,4,iron);v0.f.box(1.1,0.01,2.2,0.05,2.45,2.6,oak)
        for x in [0.06,2.14] {v0.f.box(x,0.02,0.12,0.06,0.3,4.35,oak)}
        let e=p.right(5.5,4.0,d), f=p.left(-0.4,4.0,d)
        for s in [e,f] {s.studs(0.08,s.w-0.08,0.45,eave-0.1,oak,1.1,z:0.05);for y in [0.45,1.6,2.55,3.6,eave-0.1] {s.f.box(s.w/2,0.025,s.w,0.062,y-0.08,y+0.08,oak)};s.plinth(0.36,black)}
        // Brick replaces the plaster beside the garden.
        for x in [1.75,2.85] {e.f.panel(x,0.012,0.95,0.55,2.45,red)};e.casement(2.85,0.75,1.25,2.1,1,2,3,iron);f.casement(4.2,1.2,1.2,2.1,2,2,3,iron);f.casement(7.4,1.2,3.4,4.2,2,2,3,iron)
        let a=p.shell(5.5,8.0,-0.4);a.walls(2.5,6.2,render);a.roof(2.5,5.5,6.2,tile,render);a.door(1.0,0.85,1.95,0x4a3527,iron,light:false,step:0.1)
        let s=p.shell(7.9,wide,0);s.walls(2.35,6.6,render);thatch(s,0,s.w,6.6,2.3,5.75,grey)
        s.plinth(0.2,0xbdb6a6)
        for x in [2.2,4.9,8.0] {s.casement(x,x>7 ? 1.7:1.3,1.25,1.85,x>7 ? 3:2,2,2,iron)}
        s.f.box(0.65,0.2,1.1,0.5,-0.4,1.35,render);s.f.arch(0.65,0.44,1.3,0,0,0.5,0xb98a6c)   // The old bread oven.
        let g=p.right(wide,0,6.6);g.casement(3.3,0.9,2.9,3.7,2,1,2,white);g.f.box(3.3,0.03,3.1,0.05,3.95,4.5,0x5c4636)
        let b=p.back(7.9,wide,-6.6);b.studs(0.1,b.w*0.75,0.2,2.3,oak,1.0,z:0.04);b.casement(5.4,1.5,1.0,1.9,3,1,2,0x9fb0a0);b.door(b.w-3.0,0.9,2.0,0x9fb7a8,white,light:false)
        // The white framed garden room behind the link.
        let h=p.back(2.0,8.0,-7.4), glass=0xe9ece6
        for x in stride(from:0.5,to:6,by:1.0) {h.pane(h.f,w.residential.share(Front(h.m,h.f.point(x,3.6),h.u),1.4,"street-kit/garden-room"),x,0.98,0.35,2.2,1,1,glass,3.6)}
        h.f.box(3,3.55,6,0.12,-0.5,0.35,red);h.face([h.f.pos(-0.1,3.75,2.2),h.f.pos(6.1,3.75,2.2),h.f.pos(6.1,0,3.7),h.f.pos(-0.1,0,3.7)],0xaebcc0,up)
        s.done()
    }
    /// Priest End Farmhouse: white roughcast with sashes and a blue door.
    static func farm(_ w:World) {
        let p=Plan(w,farmhouse,P(-457.80,-204.22),P(-472.14,-193.76)), wide=p.width, eave=4.95, peak=7.75
        let s=p.shell(0,wide);range(s,eave,peak,5.85,render,moss)
        stack(s,wide*0.26,2.9,7.0,9.1,1,0x8a4a38,0.7);stack(s,wide*0.54,2.9,7.0,9.4,1,0x8a4a38,0.8);stack(s,wide-0.6,5.4,4.5,8.6,1,0x9e503d,0.7)
        for x in [0.123,0.325,0.513,0.70] {
            sash(s,wide*x,0.92,3.25,4.45)
            if x != 0.513 {sash(s,wide*x,0.98,0.95,2.35)}
        }
        let x=wide*0.513;s.door(x,0.95,2.1,0x5b86bd,white,light:false,step:0.16)
        // Iron lattice around the door, with a climbing plant.
        for q in [-0.72,0.72] {for e in [0.25,0.6] {s.f.rod(s.f.pos(x+q,e,-0.1),s.f.pos(x+q,e,2.1),0.014,black,5)};for i in 0..<9 {s.f.rod(s.f.pos(x+q,0.25,Double(i)*0.24),s.f.pos(x+q,0.6,Double(i)*0.24+0.2),0.009,black,4)}}
        for i in 0..<10 {
            let a=Double(i)*Double.pi/10, b=a+Double.pi/10
            for e in [0.25,0.6] {s.f.rod(s.f.pos(x-cos(a)*0.72,e,2.1+sin(a)*0.55),s.f.pos(x-cos(b)*0.72,e,2.1+sin(b)*0.55),0.014,black,5)}
        }
        s.leaves((0..<12).map{i in let a=Double(i)*Double.pi/11;return (x-cos(a)*0.75,0.45,2.0+sin(a)*0.6)},0.24,16,[0x4c6b35,0x5d7d3e,0x7a6a45])
        // A long slope of tiles comes down over the kitchen at the back.
        let r=p.back(0,8.2,-5.85), up=V(0,1,0);r.f.box(r.w/2,1.5,r.w,3.0,-0.6,2.1,render)
        r.face([r.f.pos(-0.1,3.25,2.0),r.f.pos(r.w+0.1,3.25,2.0),r.f.pos(r.w+0.1,-0.1,5.0),r.f.pos(-0.1,-0.1,5.0)],moss,up)
        for q in [0.0,r.w] {r.face([r.f.pos(q,3.0,2.1),r.f.pos(q,0,2.1),r.f.pos(q,0,4.9)],render,v(r.u*(q==0 ? -1:1),0))}
        for q in [2.0,5.6] {r.casement(q,1.4,1.0,1.85,3,1,2,z:3.02)}
        let t=p.back(8.2,wide,-5.85);t.casement(3.0,0.8,3.4,4.2,2,1,2);t.casement(6.6,1.0,1.0,2.1,2,1,2)
        let g=p.right(wide,0,5.85);g.window(2.9,0.8,3.4,4.5,2,4);let e=p.left(0,0,5.85);e.window(2.9,0.8,3.4,4.5,2,4)
        s.done()
    }
    static func boardedBarn(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,0x35322f,0x55534f) {_,s,h in
            for y in stride(from:0.55,to:h,by:0.21) {s.f.box(s.w/2,0.015,s.w,0.035,y,y+0.035,0x211f1d)}
            s.f.box(s.w/2,0.03,s.w,0.08,-0.6,0.5,rubble)
            if s.w>10 && dot(s.n,P(1,-0.8))>0 {
                s.f.box(s.w*0.55,0.05,3.6,0.08,-0.3,min(2.9,h-0.2),0x292725);s.f.box(s.w*0.55,0.1,0.05,0.03,-0.3,min(2.9,h-0.2),0x4a4540)
            }
        }
    }
    /// A brick house set back between Nos 1 and 2, with bays and hung tiles.
    static func midwaysHouse(_ w:World) {
        let p=Plan(w,midways,P(-396.79,-239.74),P(-411.74,-228.91)), wide=p.width, d=6.58
        let g=p.shell(0,5.3,-0.4);g.walls(2.45,5.6,red);g.f.box(g.w/2,0.02,g.w+0.1,0.14,2.3,2.55,white);WenmanRoad.shutter(g,2.6,2.4,2.05,0xe4e1d8,white)
        let s=p.shell(5.2,wide);range(s,5.05,7.75,d,red,0x74473a,left:1,right:1);stack(s,1.6,d/2,5.4,8.8,2);stack(s,s.w-1.8,d/2,5.4,8.8,2)
        for x in [2.6,s.w-2.6] {
            for low in [0.8,3.35] {
                s.bay(x,2.9,0.6,low,low+1.3,white,6,3,cap:0x74473a,skirt:0.12,capRise:low>2 ? 0.05:0.02);s.f.box(x,0.27,1.85,0.5,low>2 ? 2.3:-0.6,low-0.1,low>2 ? hung:red)
            }
        }
        s.door(s.w/2,0.95,2.1,0x3f5a45,white,glazed:1.3,light:false,room:.home);s.f.box(s.w/2,0.45,1.9,0.9,2.4,2.52,white);s.casement(s.w/2,1.1,3.45,4.6,2,1,2)
        for e in [p.right(wide,0,d),p.left(5.2,0,d)] {e.casement(e.w*0.4,1.6,1.0,2.2,3,1,2);e.casement(e.w*0.4,1.5,3.45,4.6,3,1,2);e.casement(e.w*0.78,0.7,3.45,4.6,1,1,2)}
        let b=p.back(5.2,wide,-d);for x in [2.2,6.4,10.8] {b.casement(x,1.7,1.0,2.2,3,1,2);b.casement(x,1.7,3.45,4.6,3,1,2)}
        s.done()
    }
    /// Weslans: brick gable, a long porch roof, a rendered bay and the garage.
    static func weslansHouse(_ w:World) {
        let p=Plan(w,weslans,P(-377.14,-228.75),P(-388.26,-233.22)), wide=p.width, d=9.2, dark=0x3b3f43, trim=0x8e3f2e, tile=0x74473a, wall=0x98533d
        let s=p.shell(0,wide*0.76,-1.0);range(s,4.95,7.35,d-1,wall,tile,left:0.6,right:0.6);stack(s,s.w-0.9,3.2,6.4,9.0,2)
        let a=p.shell(0,3.75,0);wing(a,4.95,7.4,4,wall,tile,boards:trim)
        WenmanRoad.pane(a,2.0,1.85,3.45,4.55,2,dark);WenmanRoad.pane(a,2.0,1.85,0.9,2.1,2,dark)
        for y in [0.68,3.22] {a.f.box(2.0,0.05,2.2,0.14,y,y+0.13,sand)}
        let q=p.shell(3.75,6.1,1.0), up=V(0,1,0)
        q.face([q.at(-0.4,-0.1,2.35),q.at(q.w+0.1,-0.1,2.35),q.at(q.w+0.1,3.2,5.9),q.at(-0.4,3.2,5.9)],tile,up)
        q.f.box(q.w/2,0.1,q.w+0.5,0.1,2.2,2.4,trim);for x in [0.1,q.w-0.15] {q.f.box(x,-0.1,0.2,0.2,-0.4,2.25,0xb08a58)}
        s.f.box(4.9,0.02,2.3,0.05,-0.3,2.4,0x35383b);s.door(4.9,1.0,2.15,0x2c4a45,dark,light:false);WenmanRoad.pane(s,5.8,0.4,0.05,2.1,1,dark)
        let c=p.shell(6.1,wide*0.76+0.35,0.1);wing(c,4.95,7.0,4,0xc9bd9c,tile,boards:trim);WenmanRoad.pane(c,c.w/2,1.95,3.4,4.65,3,dark)
        // The roof runs down over the garage.
        let g=p.shell(wide*0.76,wide,-0.5), h=d-2.5;g.walls(2.55,h,wall)
        g.face([g.at(0,0,2.5),g.at(g.w,0,2.5),g.at(0,0,4.9)],wall,g.out);g.face([g.at(0,h,2.5),g.at(g.w,h,2.5),g.at(0,h,4.9)],wall,-g.out)
        g.face([g.at(-0.1,-0.25,5.0),g.at(g.w+0.3,-0.25,2.42),g.at(g.w+0.3,h+0.2,2.42),g.at(-0.1,h+0.2,5.0)],tile,V(g.u.x,1.4,g.u.y));g.board(P(-0.1,5.0),P(g.w+0.3,2.42),0.27,0.2,0.05,trim,below:true)
        g.f.box(g.w/2,0.02,2.6,0.08,2.12,2.3,sand);for x in [-0.6,0.6] {g.f.box(g.w/2+x,0.03,1.16,0.07,-0.3,2.1,0x9a4a22);for k in [-0.36,0,0.36] {g.f.panel(g.w/2+x+k,0.07,0.28,1.65,1.95,0x2f3a42)}}
        let b=p.back(0,wide*0.76,-d);for x in [1.8,s.w-1.8] {WenmanRoad.pane(b,x,1.7,3.4,4.6,2,dark)};WenmanRoad.pane(b,b.w/2,5.6,0.05,2.2,5,dark)
        s.done()
    }

    // MARK: North-west side

    /// Nos 10 and 12, left of the gate to the old yard.
    static func numberTen(_ w:World) {
        let p=Plan(w,ten,Lodges.at(133.42,64.57),Lodges.at(133.42,74.59)), wide=p.width, eave=5.09, peak=8.56, d=7.69
        let s=p.shell(0,wide);range(s,eave,peak,d,orange,clay);stack(s,3.4,d/2,7.7,10.0,4,0xa65a3f,1.0);stack(s,8.3,d/2,7.7,10.0,2,0xa65a3f)
        let a=p.shell(0.05,3.9,0.3);wing(a,eave,7.75,4,orange,clay);gableTiles(a,0,a.w,eave,7.75,eave+0.55);pair(a,a.w/2,3.4,4.85)
        let c=p.shell(3.9,6.5,0.3);wing(c,eave,7.1,4,orange,clay);gableTiles(c,0,c.w,eave,7.1,eave+0.75);sash(c,1.45,0.85,3.55,4.95,3,2,sill:sand);c.f.box(1.45,0.02,1.3,0.06,4.97,5.18,sand)
        c.door(0.95,0.95,2.5,0xb8232a,white,step:0.12);c.f.box(0.95,0.05,1.5,0.1,2.6,2.85,sand)
        for (q,x,width) in [(a,a.w/2,2.9),(s,8.2,3.0)] {
            q.bay(x,width,0.75,1.0,2.35,white,6,3,cap:clay,skirt:0.1,cant:0.6,capRise:0.75);q.f.box(x,0.32,width-1.0,0.66,-0.6,0.92,orange)
        }
        let e=p.right(wide,0,d);gableTiles(e,0,e.w,eave,peak,eave+0.35);for x in [2.0,5.7] {pair(e,x,3.4,4.85);pair(e,x,0.9,2.4)};e.pipe(3.85,0,6.4,black)
        let l=p.left(0,0,d);gableTiles(l,0,l.w,eave,peak,eave+0.35);pair(l,3.8,3.4,4.85)
        let b=p.back(0,wide,-d);for x in [2.0,5.0,8.0] {pair(b,x,3.4,4.85)}
        s.done()
    }
    /// No. 14, right of the gate, with a red door beside its gable.
    static func numberFourteen(_ w:World) {
        let p=Plan(w,fourteen,Lodges.at(133.10,78.77),Lodges.at(133.10,85.05)), wide=p.width, eave=5.13, peak=8.59, d=7.62
        let s=p.shell(0,wide,-0.35);range(s,eave,peak-0.35,d-0.35,orange,clay);stack(s,wide-1.0,3.9,7.2,9.9,1,0xa65a3f)
        let a=p.shell(1.75,wide,0);wing(a,eave,8.25,4.2,orange,clay,over:0.28);gableTiles(a,0,a.w,eave,8.25,6.1);a.f.box(a.w/2,0.03,3.3,0.08,5.85,6.08,sand)
        pair(a,a.w/2,3.95,5.55,1.3,0.82);pair(a,a.w/2,1.0,2.55,1.3,0.82)
        // A flat relieving arch of bricks on edge above the lower windows.
        for i in 0..<21 {
            let t=Double.pi*(0.16+0.68*Double(i)/20), r=1.75, x=a.w/2-cos(t)*r
            a.board(P(x,2.25+sin(t)*0.95),P(x-cos(t)*0.12,2.5+sin(t)*0.98),0.02,0.09,0.02,0x7e3f2e)
        }
        s.door(0.95,0.92,2.45,0xc8202a,white,step:0.14);s.f.box(0.95,0.05,1.45,0.1,2.55,2.82,sand);sash(s,1.15,0.45,3.95,4.6,2,3,sill:sand);s.f.box(0.95,0.14,0.14,0.14,3.0,3.3,black)
        s.pipe(0.12,0,eave-0.2,black)
        let l=p.left(0,-0.35,d-0.35);gableTiles(l,0,l.w,eave,peak-0.35,eave+0.35);sash(l,l.w*0.6,0.8,3.6,4.9,2,2,sill:sand)
        let r=p.right(wide,-0.35,d-0.35);gableTiles(r,0,r.w,eave,peak-0.35,eave+0.35)
        let b=p.back(0,wide,-d);pair(b,2.0,3.4,4.85);sash(b,4.8,0.9,3.5,4.8,2,2,sill:sand);b.casement(3.1,2.6,0.3,2.3,3,1,2)
        // Black boarded gates stand open in the gap.
        for x in [-0.2,-3.95] {
            s.f.box(x,0.3,0.22,0.22,-0.4,2.1,0x1f1f21);s.f.rod(s.f.pos(x,0.3,2.1),s.f.pos(x,0.3,2.28),0.09,0x1f1f21,10);s.f.box(x,-0.85,0.07,1.95,0.08,1.75,0x26262a)
        }
        s.done()
    }
    /// 8 Rycote House, above its drive behind a brick wall.
    static func rycoteHouse(_ w:World) {
        let p=Plan(w,rycote,P(-485.35,-218.30),P(-475.49,-229.10)), wide=p.width, d=8.07, brick=0x9d5740, tile=0x6e483c
        let s=p.shell(5.6,wide,-0.9);range(s,4.75,7.5,d-0.9,brick,tile,right:0.45);stack(s,6.2,3.6,6.6,8.5,1)
        let a=p.shell(0,6.6,0);wing(a,5.1,8.3,d,brick,tile,over:0.35);gableTiles(a,0,a.w,5.1,8.3,5.35)
        a.f.box(a.w/2,0.03,a.w-0.4,0.07,5.12,5.32,sand);pair(a,a.w/2,3.45,4.85,1.65,0.95);pair(a,a.w/2,0.85,2.3,1.65,0.95)
        let g=p.shell(9.2,11.7,-0.75);wing(g,4.75,6.35,3,brick,tile);sash(g,1.25,0.85,3.7,5.0,2,2)
        // A tiled canopy runs along the front from the porch.
        s.face([s.at(0.9,-1.5,2.45),s.at(s.w,-1.5,2.45),s.at(s.w,0.02,3.25),s.at(0.9,0.02,3.25)],tile,V(0,1,0));s.f.box((s.w+0.9)/2,1.5,s.w-0.9,0.08,2.3,2.48,white)
        s.f.box(1.6,1.35,0.14,0.14,-0.4,2.35,white);s.door(1.9,1.0,2.1,0x47604f,white,glazed:0.5,light:false,room:.home);s.casement(4.0,1.1,1.0,2.1,2,1,2);s.casement(6.7,1.9,0.9,2.1,3,1,2)
        for i in 0..<4 {s.f.box(1.9,1.9+Double(i)*0.32,2.4-Double(i)*0.1,0.34,-1.2,-0.05-Double(i)*0.16,0xb8ab92)}
        let e=p.right(wide,-0.9,d-0.9);e.casement(3.4,1.4,3.4,4.5,2,1,2);e.casement(3.4,1.6,0.9,2.1,3,1,2)
        let l=p.left(0,0,d);for x in [2.4,5.8] {sash(l,x,0.95,3.45,4.8,2,2);sash(l,x,0.95,0.85,2.3,2,2)}
        let b=p.back(0,wide,-d);b.f.box(wide-3.3,0.03,6.4,0.05,-0.5,5.0,brick);for x in [2.2,5.4] {b.casement(x,1.5,3.3,4.4,3,1,2);b.casement(x,1.7,0.2,2.2,3,1,2)};b.casement(11.2,2.2,3.4,4.6,3,1,2);b.casement(11.2,2.4,0.8,2.2,4,1,2)
        for x in [0.5,a.w-0.4] {a.leaves((0..<10).map{i in (x,0.25,0.3+Double(i)*0.34)},0.5,36,[0x3f5a2f,0x4c6b35,0x587a3c])}
        s.done()
    }
    static func garage(_ w:World) {
        let p=Plan(w,rycoteGarage,P(-477.11,-221.75),P(-473.43,-216.94)), s=p.shell(0,p.width)
        s.walls(2.45,5.45,0x9d5740);s.roof(2.45,4.6,5.45,0x6e483c,0x9d5740,left:1,right:1)
        s.f.box(p.width/2,0.03,4.7,0.08,2.15,2.35,white);WenmanRoad.shutter(s,p.width/2,4.4,2.1,0x4b5158)
        s.done()
    }
    /// The brick house in the field below the church, with a red door.
    static func gardenHouse(_ w:World) {
        let p=Plan(w,crendon,P(-324.26,-303.85),P(-338.51,-307.01)), wide=p.width, d=6.75, tile=0x6b5549, brick=0xa45a3d, l=2.4, r=wide-2.7
        let s=p.shell(l,r);range(s,4.85,8.0,d,brick,tile,left:0.8,right:0.8);stack(s,0.45,d/2,4.4,9.0,2);stack(s,s.w-0.45,d/2,4.4,9.0,2)
        for x in [0.2,0.8] {s.casement(s.w*x,1.5,3.45,4.35,3,2,1,sill:sand);s.casement(s.w*x,1.5,0.95,2.15,3,1,2,sill:sand);s.f.box(s.w*x,0.02,1.75,0.05,4.37,4.5,sand)}
        s.f.box(s.w/2,0.03,1.5,0.08,-0.3,2.3,0x5e5850);s.door(s.w/2,0.95,2.1,0xa3222c,0x7a3a30,light:false,z:0.05,step:0.08)
        // The oriel over the door under its own gable.
        let g=p.shell(l+s.w/2-0.8,l+s.w/2+0.8,0.12);g.walls(4.9,0.4,brick);g.gable(0,1.6,4.9,5.95,2.4,tile,0xb79b72,boards:white);g.bay(0.8,1.15,0.3,3.5,4.4,white,3,2,cap:white,skirt:0.1,capRise:0.05)
        var climber=[(Double,Double,Double)](), middle=s.w/2
        for i in 0..<26 {
            let t=Double(i), k=i%2==0 ? -1.0:1.0, x=middle+k*(1.0+0.35*sin(t))
            climber.append((x,0.15,0.4+t*0.12))
        }
        for i in 0..<10 {climber.append((middle-1+Double(i)*0.22,0.2,3.0))}
        s.leaves(climber,0.26,20,[0x3f5a2f,0x4c6b35,0x5d7d3e,0xe6cfd2])
        for x in [2.2,s.w-2.2] {s.face([s.at(x-0.5,1.15,6.02),s.at(x+0.5,1.15,6.02),s.at(x+0.5,1.9,6.72),s.at(x-0.5,1.9,6.72)],0x8fb0c4,V(0,1,0))}
        // Timber rooms at both ends.
        let a=p.shell(0,l,-1.0);a.walls(2.35,4.6,0x8d7355);a.roof(2.35,3.6,4.6,0x86543f,0x8d7355);a.casement(1.2,1.9,0.8,2.05,3,1,1)
        let b=p.right(wide,-0.9,5.6);wing(b,2.4,4.2,2.7,0x8d7355,0x86543f,boards:0x6e5a45)
        for y in stride(from:0.15,to:4.0,by:0.2) {let k=max(0,(y-2.4)/1.8), w=b.w*(1-k);b.f.box(b.w/2,0.015,w,0.03,y,y+0.03,0x6a543d)}
        for x in [1.4,4.2] {b.casement(x,1.4,0.05,2.1,2,1,2)}
        let c=p.shell(r,wide,-0.9);c.casement(1.35,2.2,0.8,2.05,3,1,1)
        let e=p.back(l,r,-d);for x in [1.8,s.w/2,s.w-1.8] {e.casement(x,1.4,3.45,4.35,3,2,1);e.casement(x,1.5,0.95,2.15,3,1,2)}
        s.done()
    }

    // MARK: Walls, verges and the court

    static func rubbleWall(_ w:World,_ line:[P],_ high:Double,_ tint:Int=rubble,cap:Int=0xa39a88,crested:Bool=false) {
        for (a,b) in zip(line,line.dropFirst()) where distance(a,b)>0.2 {
            let count=max(1,Int((distance(a,b)/2.4).rounded()))
            w.barrier(a,b,0.16)
            for i in 0..<count {
                let p=a+(b-a)*(Double(i)/Double(count)), q=a+(b-a)*(Double(i+1)/Double(count)), l=distance(p,q)
                w.parkMesh((p+q)/2,q-p) {f in
                    let base=[p,q].map{w.survey.height($0)-w.survey.height((p+q)/2)}, low=base.min()!, top=(base[0]+base[1])/2+high
                    f.box(0,0,l+0.02,0.36,low-0.4,top,tint)
                    if crested {
                        // Rough stones set on edge along the top.
                        let n=max(1,Int(l/0.2))
                        for k in 0..<n {let x=(Double(k)+0.5)/Double(n)*l-l/2;f.box(x,0,0.12,0.32,top,top+0.13+0.05*Double((k*7+i*3)%4)/3,(k+i)%3==0 ? 0x8f887a:cap)}
                    } else {f.box(0,0,l+0.03,0.42,top,top+0.09,cap)}
                }
            }
        }
    }
    static func ground(_ w:World) {
        for q in court {LocalStreets.pave(w,q,0.05,0x5d5b58,.asphalt,market:false)}
        let u=normalize(P(-424.03,-245.31)-P(-461.53,-216.55)), n=P(-u.y,u.x)
        // Along the road from the farmhouse to the High Street. s runs north-east, d to the south-east.
        func at(_ s:Double,_ d:Double)->P {P(-424.03,-245.31)+u*s+n*d}
        // No. 2 and its neighbours stand behind a wall with a gate.
        rubbleWall(w,[at(-23.5,5.1),at(-9.2,5.1)],1.15,crested:true);rubbleWall(w,[at(-8.1,5.1),at(35.5,5.1)],1.15,crested:true)
        rubbleWall(w,[at(-68,5.1),at(-45.5,5.1),at(-44.4,7.4)],0.85)
        let g=Front(w.tile(at(-8.65,5.1)),at(-8.65,5.1),u);g.m.offset=w.survey.height(at(-8.65,5.1))
        for i in 0..<8 {g.box(-0.42+Double(i)*0.12,0,0.075,0.03,0.08,1.05,0x6b5b48)};for y in [0.25,0.85] {g.box(0,0.03,0.98,0.04,y,y+0.08,0x5c4d3c)};g.m.offset=0
        // The opposite footway reaches the brick houses, then a wall runs to Stribblehills.
        func local(_ p:P)->P {let q=p-P(-424.03,-245.31);return P(dot(q,u),dot(q,n))}
        let a=local(Lodges.at(133.42,64.57)), b=local(Lodges.at(133.10,85.05)), e=local(P(-390.10,-280.64))
        LocalStreets.pave(w,[at(a.x,a.y),at(b.x,b.y),at(b.x,-3.3),at(a.x,-3.3)],0.13,0x6e6b67,.asphalt,market:false)
        rubbleWall(w,[at(b.x+0.1,b.y),at(e.x-0.4,e.y+2.0)],1.75)
        rubbleWall(w,[at(a.x-13,a.y),at(a.x-0.1,a.y)],1.75,red,cap:0x8a4a38)
        // Rycote House: brick each side of the entrance.
        let r=local(P(-473.43,-216.94)).x
        rubbleWall(w,[at(r-13.5,-5.4),at(r-7.6,-5.4)],1.1,red,cap:0x8a4a38);rubbleWall(w,[at(r-3.6,-5.4),at(r+6,-5.4)],1.3,red,cap:0x8a4a38)
        // Stone walls on both sides of the lane to the church.
        var lane=[P]()
        for r in w.town.roads where r.name=="Priest End" && r.points.first==P(-371.96,-279.08) {lane=r.points}
        guard lane.count>8 else {return}
        let line=LocalStreets.along(lane,90)
        func side(_ d:Double,_ keep:(P)->Bool)->[P] {LocalStreets.shifted(line,d).filter(keep)}
        // Positive offsets lie to the right of someone walking to the church.
        rubbleWall(w,side(4.75){$0.y < -313 && $0.y > -412 && $0.x < -292},0.95)
        rubbleWall(w,side(-3.9){$0.y < -293 && $0.y > -391},0.9)
        // A wall and a low planted bank lead from the lodge to the gatehouse.
        rubbleWall(w,[P(-283.0,-431.0),P(-274.0,-434.0),P(-262.5,-441.0)],1.2)
        let bank=[P(-293.2,-432.2),P(-302.0,-433.0),P(-312.0,-434.4),P(-319.6,-436.0)]
        rubbleWall(w,bank,0.6)
        for (p,q) in zip(bank,bank.dropFirst()) {
            let s=Shell(w,lodge,p,q,rise:0)
            s.leaves(stride(from:0.4,to:s.w,by:0.55).map{($0,0.75,0.35+0.12*sin($0*3))},0.42,34,[0x5d7a36,0x86913d,0xc9b23c,0xd9c24a,0x4c6b35]);s.done()
        }
        for i in 0..<9 {
            let p=P(-296.0,-425.2)+(P(-317.0,-432.6)-P(-296.0,-425.2))*(Double(i)/8), m=w.tile(p);m.offset=w.survey.height(p)
            let f=Front(m,p,P(1,Double(i%3)-1));f.box(0,0,0.42,0.34,-0.1,0.2,0x9a9284);f.box(0.02,0,0.28,0.22,0.2,0.3,0xa8a090);m.offset=0
        }
        // The low walls in front of the gatehouse curve away from the arch.
        let h=Plan(w,gatehouse,P(-334.48,-410.64),P(-330.97,-421.84))
        rubbleWall(w,[h.at(13.4,1.2),h.at(12.6,3.0),h.at(9.5,4.0),h.at(2.0,4.4)],0.6);rubbleWall(w,[h.at(18.4,1.6),h.at(19.4,3.6),h.at(23,5.0),h.at(29,6.6),h.at(34,7.2)],0.6)
        // Part of the medieval hall wall still joins the chapel to the solar.
        rubbleWall(w,[P(-412.9,-438.4),P(-407.6,-438.0)],2.9)
    }
}
