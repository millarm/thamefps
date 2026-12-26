import Foundation
import simd

/// The Tithe Barn and the old grammar school in Church Road, and the High
/// Street houses from The Forge to No. 78, beside the museum. Fronts follow
/// photographs. Backs and most heights are estimates.
///
/// Distances are metres in the frame of one front: x from its left end as seen
/// from outside, z towards the viewer.
enum ChurchRoad {
    typealias Plan=Priestend.Plan
    static let barn=1320049195, court=986599802, offices=986599801, row=9000000259, rowRear=9800000042
    static let cottage=9630006012, cottageEnd=9630018012, cottageRear=9630000012, cottageYard=9630012012
    static let black=0x26262a, white=0xeeeae0, render=0xeee9df, stone=0xa98b65, dressed=Priestend.dressed
    static let brick=0x98533d, red=0xa05039, grey=0x947968, infill=0xc18961, slate=0x4e5056, tile=0x704739, oldTile=0x774736

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case barn:titheBarn(w)
        case court:mastersCourt(w)
        case offices:courtOffices(w,b)
        case row:forge(w);stuartHouse(w);seventyFour(w);townhouses(w);seventySeven(w)
        case cottage:seventyEight(w)
        // Drawn with the houses that they belong to.
        case rowRear,cottageEnd:break
        case cottageRear:rearRange(w)
        case cottageYard:yardRange(w)
        default:return false
        }
        return true
    }
    /// The mapped outline of the row runs straight across the forecourt of No. 77.
    static func fit(_ survey:inout Survey) {
        let p={(x:Double,z:Double)->P in streetA+along*x+P(-along.y,along.x)*z}
        func near(_ a:P,_ b:P)->Bool {distance(a,b)<0.5}
        var count=0
        for i in survey.buildings.indices {
            let b=survey.buildings[i], corner=P(-222.379,-197.819)
            guard b.id==row || b.id==rowRear else {continue}
            // The front strip now ends with No. 76, and the rear part takes in No. 77.
            var q=b.points
            if b.id==row {
                q=q.map{near($0,streetB) ? p(44.1,0):near($0,corner) ? p(44.1,-5.1):$0}
            } else if let k=q.firstIndex(where:{near($0,corner)}) {
                q.replaceSubrange(k...k,with:[p(44.1,-5.1),p(44.1,-6.1),p(56.2,-6.8),p(56.2,-13)])
            }
            precondition(q != b.points,"The Museum row moved");count+=1
            survey.buildings[i]=Building(id:b.id,name:b.name,points:q,height:b.height)
        }
        precondition(count==2,"The Museum row is no longer divided")
    }

    // MARK: Ground

    static let streetA=P(-272.0,-219.2), streetB=P(-224.6,-193.2), along=normalize(streetB-streetA)
    static let cottageA=P(-221.0,-190.8), cottageB=P(-205.1,-182.1)
    static func ground(_ w:World) {
        let roads=w.town.roads.filter{$0.name=="High Street"}.map(\.points)
        func pavement(_ a:P,_ b:P) {
            // Slabs from the walls to the pavement that the map already has.
            func edge(_ p:P)->P {
                let c=roads.map{LocalStreets.nearest($0,p)}.min{distance($0,p)<distance($1,p)}!
                return distance(p,c)>4.6 ? c+(p-c)*(4.6/distance(p,c)):p
            }
            let n=max(1,Int(distance(a,b)/3))
            for i in 0..<n {
                let s=a+(b-a)*(Double(i)/Double(n)), t=a+(b-a)*(Double(i+1)/Double(n))
                LocalStreets.pave(w,[s,t,edge(t),edge(s)],0.156,0xaba18e,.stone)
            }
        }
        pavement(streetA,streetB+along*2);pavement(streetB+along*2,cottageA);pavement(cottageA,cottageB)
        // The gravel in front of No. 77.
        let n=P(-along.y,along.x), g={(x:Double,z:Double)->P in streetA+along*x+n*z}
        for x in stride(from:44.2,to:56.0,by:3) {
            LocalStreets.pave(w,[g(x,0),g(x+3,0),g(x+3,-6.3),g(x,-6.3)],0.15,0xa8946f,.stone,market:false)
        }
        courtGarden(w)
    }

    // MARK: Shared parts

    static func plan(_ w:World,_ id:Int,_ x0:Double,_ x1:Double,_ z:Double=0)->Plan {
        let n=P(-along.y,along.x);return Plan(w,id,streetA+along*x0+n*z,streetA+along*x1+n*z,lift:0.17)
    }
    /// A stone or painted surround on all four sides.
    static func architrave(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ tint:Int,_ k:Double=0.14) {
        for q in [-1.0,1] {s.f.box(x+q*(width/2+k/2),0.03,k,0.08,low-k,high+k,tint)}
        s.f.box(x,0.03,width,0.08,high,high+k,tint);s.f.box(x,0.05,width+2*k+0.08,0.14,low-k,low,tint)
    }
    /// A dormer with a flat top, as on the slates of Nos 72 and 73.
    static func boxDormer(_ s:Shell,_ x:Double,_ set:Double,_ low:Double,_ high:Double,_ width:Double,_ deep:Double) {
        s.f.box(x,-set-deep/2,width,deep,low-0.25,high+0.08,white)
        s.pane(s.f,s.e.probe,x,width-0.24,low,high,3,2,white,0.02-set)
        s.f.box(x,-set-deep/2+0.06,width+0.2,deep+0.14,high+0.08,high+0.17,0x74787c)
    }
    static func plainWindows(_ s:Shell,_ xs:[Double],_ width:Double,_ low:Double,_ high:Double) {
        for x in xs {s.window(x,width,low,high,2,2,white,head:.brick,trim:red)}
    }

    // MARK: The Tithe Barn

    static func titheBarn(_ w:World) {
        let p=Plan(w,barn,P(-263.2,-309.2),P(-264.9,-339.4)), wide=p.width, d=6.9, eave=3.85, peak=7.65, hip=0.33
        let s=p.shell(0,wide);s.walls(eave,d,infill);s.roof(eave,peak,d,oldTile,infill,left:hip,right:hip,over:0.32)
        let road=s, garden=p.back(0,wide,-d)
        for (i,q) in [road,garden].enumerated() {
            // Brick below a rail, then close studs with brick between them.
            q.f.box(wide/2,0.015,wide,0.06,-0.6,2.02,0xa9624b)
            q.f.box(wide/2,0.05,wide,0.12,2.02,2.18,black);q.f.box(wide/2,0.05,wide,0.12,eave-0.24,eave-0.05,black)
            q.f.box(wide/2,0.05,wide,0.05,1.86,1.92,0x7c3f31)
            let bays=9, step=wide/Double(bays)
            for b in 0...bays {
                let x=min(wide-0.13,max(0.13,Double(b)*step))
                q.f.box(x,0.06,0.25,0.14,2.02,eave,black)
                if b<bays {
                    for k in 1..<5 {q.f.box(x+step*Double(k)/5,0.035,0.12,0.08,2.18,eave-0.2,black)}
                    if b%2==0 {q.board(P(x+0.1,2.75),P(x+0.75,eave-0.2),0.095,0.15,0.03,black)}
                    if b%2==1 {q.board(P(x+step-0.1,2.75),P(x+step-0.75,eave-0.2),0.095,0.15,0.03,black)}
                }
            }
            for x in i==0 ? [5.5,12.0,19.0,26.0]:[6.0,14.0,22.0] {q.pipe(x,0,eave-0.2,black,z:0.16)}
            for x in i==0 ? [16.6,23.4]:[4.8,11.6,18.4,25.2] {q.casement(x,0.95,2.45,3.4,2,2,4,black,z:0.07)}
        }
        for (i,e) in [p.left(0,0,d),p.right(wide,0,d)].enumerated() {
            // Rubble with brick at the corner beside the road.
            e.f.box(d/2,0.03,d,0.09,-0.6,2.25,stone)
            let corner=i==0 ? d-0.17:0.17
            for k in 0..<10 {e.f.box(corner+(i==0 ? -1:1)*(k%2==0 ? 0.1:0),0.035,k%2==0 ? 0.54:0.34,0.11,Double(k)*0.225,Double(k)*0.225+0.215,red)}
            func half(_ y:Double)->Double {y<=eave ? d/2:d/2*(1-(y-eave)/(peak-eave))}
            let top=eave+(peak-eave)*(1-hip)
            for (y,h) in [(2.25,0.2),(3.56,0.27),(4.72,0.2),(top-0.2,0.2)] {
                let k=half(y+h);e.f.box(d/2,0.06,2*k,0.14,y,y+h,black)
            }
            func stud(_ x:Double,_ low:Double,_ high:Double) {e.f.box(x,0.05,0.15,0.11,low,min(high,eave+(peak-eave)*(1-abs(x-d/2)/(d/2))),black)}
            for x in [0.95,1.6,2.5,3.72,4.8,5.75] {stud(x,2.4,3.6)}
            for x in [1.45,2.25,3.25,4.25,5.15] {stud(x,3.8,4.75)}
            for x in [2.3,3.0,3.95,4.65] {stud(x,4.9,top-0.15)}
            for x in [0.14,d-0.14] {e.f.box(x,0.07,0.28,0.16,2.25,eave+0.1,black)}
            for k in [-1.0,1] {
                let foot=P(d/2+k*d/2,eave), head=P(d/2+k*half(top),top)
                e.board(foot,head,0.12,0.22,0.06,black,below:true)
                // Tiles overhang the gable.
                e.face([e.f.pos(foot.x+k*0.05,0.3,foot.y),e.f.pos(head.x+k*0.05,0.3,head.y+0.05),e.f.pos(head.x+k*0.05,-0.05,head.y+0.05),e.f.pos(foot.x+k*0.05,-0.05,foot.y)],oldTile,V(0,1,0))
                e.board(P(foot.x+k*0.05,foot.y+0.02),P(head.x+k*0.05,head.y+0.05),0.3,0.07,0.03,0x8f6a50,below:true)
            }
            e.f.box(d/2,0.16,2*half(top)+0.25,0.34,top-0.05,top+0.05,black)
            // Herringbone brick between the posts.
            for (l,r,y0,y1,tints) in [(1.7,2.38,2.5,3.5,[0xb0553a,0x9f4a34]),(3.82,4.7,2.5,3.5,[0xb0553a,0x9f4a34]),
                                       (2.35,3.15,3.88,4.68,[0xcf9465,0xb97a50]),(3.35,4.15,3.88,4.68,[0xcf9465,0xb97a50]),
                                       (3.1,3.86,4.98,top-0.25,[0xcf9465,0xb97a50])] {herringbone(e,l,r,y0,y1,tints)}
            if i==0 {
                e.f.box(3.1,0.09,1.4,0.16,2.12,2.3,0x4a4a4c);e.f.panel(3.1,0.08,1.16,-0.1,2.12,0x1b1b1d)
                for k in 0..<5 {e.f.box(2.66+Double(k)*0.22,0.095,0.19,0.03,0.04,2.05,0x232326)}
                for y in [0.45,1.7] {e.f.box(3.1,0.115,1.06,0.02,y,y+0.07,0x2f2f33)}
                e.f.box(3.1,0.25,1.4,0.4,-0.4,0.05,0x9a8f80)
                e.casement(3.1,0.98,2.5,3.42,2,2,4,black,z:0.07)
                e.f.rod(e.f.pos(2.25,0.08,1.95),e.f.pos(2.25,0.25,1.95),0.02,black);e.f.box(2.25,0.25,0.15,0.15,1.6,1.9,0x2b2b2e)
                e.hanging(0.12,2.55,0.75,0.5,0xe9e6dc,["TITHE","BARN"],0x2d2d2f,scroll:false)
            }
        }
        s.done()
    }
    /// Bricks laid in rising and falling pairs, kept inside one panel.
    static func herringbone(_ s:Shell,_ l:Double,_ r:Double,_ y0:Double,_ y1:Double,_ tints:[Int]) {
        let count=max(2,Int(((r-l)/0.2).rounded())), step=(r-l)/Double(count), rise=step*0.9
        var y=y0, k=0
        while y+rise+0.07<=y1 {
            for i in 0..<count {
                let x=l+Double(i)*step, up=i%2==0, a=y+(up ? 0:rise), b=y+(up ? rise:0)
                s.face([s.f.pos(x+0.008,0.012,a),s.f.pos(x+step-0.008,0.012,b),s.f.pos(x+step-0.008,0.012,b+0.066),s.f.pos(x+0.008,0.012,a+0.066)],tints[(k+i)%tints.count],s.out)
            }
            y+=0.09;k+=1
        }
    }

    // MARK: Master's Court, the grammar school of 1569

    static let courtA=P(-249.5,-279.4), courtB=P(-258.2,-261.6)
    static func mastersCourt(_ w:World) {
        let p=Plan(w,court,courtA,courtB), wide=p.width, d=7.55, eave=5.5, peak=9.7, mid=10.1, tiles=0x593a30
        for q in courtPath(p) {Areas.cover(q)}
        // The wing behind, then the main range.
        let rear=p.back(5.4,14.3,-22);Priestend.wing(rear,4.7,8.3,14.6,stone,tiles,boards:dressed,over:0.05)
        let lean=p.back(0,5.4,-9.5);lean.walls(2.6,1.95,stone);lean.face([lean.at(-0.05,-0.2,2.5),lean.at(lean.w+0.05,-0.2,2.5),lean.at(lean.w+0.05,1.95,3.8),lean.at(-0.05,1.95,3.8)],tiles,V(0,1,0))
        lean.face([lean.at(lean.w,0,2.6),lean.at(lean.w,1.95,2.6),lean.at(lean.w,1.95,3.75)],stone,v(lean.u,0))
        let s=p.shell(0,wide);Priestend.range(s,eave,peak,d,stone,tiles)
        s.f.box(wide/2,0.04,wide+0.06,0.1,-0.6,0.28,0xb9b09c)
        // The central gable carries a stone coping.
        let l=6.55, r=13.65, apex=9.65
        s.gable(l,r,eave,apex,d/2,tiles,stone,boards:dressed,over:0.03)
        for (x,k) in [(l,1.0),(r,-1.0)] {
            s.board(P(x-k*0.12,eave-0.12),P(mid,apex+0.06),0.09,0.2,0.3,dressed);s.f.box(x-k*0.05,0.05,0.4,0.26,eave-0.32,eave-0.1,dressed)
        }
        s.f.box(mid,0.0,0.3,0.3,apex-0.05,apex+0.28,dressed)
        func light(_ x:Double,_ n:Int,_ low:Double,_ high:Double) {Priestend.mullion(s,x,n,low,high,hood:true,each:0.48)}
        light(mid,4,6.55,7.75);light(mid,3,3.3,4.5);for q in [-2.1,2.1] {light(mid+q,2,3.3,4.5);light(mid+q,2,0.75,2.0)}
        light(3.2,3,3.4,4.55);light(16.7,3,3.4,4.55);light(16.7,2,0.75,2.0)
        // The angled bay under a small stone roof.
        s.bay(3.2,2.9,0.95,0.8,2.15,dressed,3,2,cap:0xa79c86,skirt:1.3,cant:0.75,capRise:0.6)
        // The door, its flat hood and the arms of Lord Williams.
        s.f.box(mid,0.05,1.75,0.12,-0.3,2.5,dressed)
        s.f.panel(mid,0.115,1.14,0.05,1.75,0x3b2a22);s.f.arch(mid,0.115,1.74,0,0,0.57,0x3b2a22)
        for k in 0..<4 {s.f.panel(mid-0.42+Double(k)*0.28,0.12,0.02,0.1,1.95,0x251a15)}
        s.f.box(mid,0.12,2.15,0.2,2.5,2.62,dressed);for q in [-1.0,1] {s.f.box(mid+q*1.02,0.11,0.12,0.18,1.75,2.5,dressed)}
        s.f.box(mid,0.03,1.65,0.08,2.62,3.05,0xcfc6b2);s.f.box(mid,0.06,1.0,0.14,2.64,3.12,dressed)
        s.f.panel(mid,0.135,0.74,2.68,3.07,0x8f8168);s.f.circle(mid,0.14,2.86,0.13,0xcdbd98);for q in [-0.23,0.23] {s.f.panel(mid+q,0.14,0.13,2.72,3.02,0xc4b48f)}
        s.f.circle(mid+1.25,0.03,1.45,0.14,0x3a3b3c);s.f.box(mid,0.35,1.9,0.6,-0.4,0.05,0xa79c86)
        // Rendered dormers that rise from the wall.
        for x in [3.2,16.7] {
            let w2=1.95, z=0.35, low=eave-0.25, top=7.35, cheek=0xc9b88f
            let g=p.shell(x-w2/2,x+w2/2,-z);g.walls(top,2.6,cheek,open:low)
            g.gable(0,w2,top,8.6,3.2,tiles,cheek,boards:dressed,over:0.04)
            for (q,k) in [(0.0,1.0),(w2,-1.0)] {g.board(P(q-k*0.1,top-0.05),P(w2/2,8.68),0.07,0.17,0.22,dressed)}
            Priestend.mullion(g,w2/2,2,6.25,7.3,each:0.46)
        }
        for x in [6.2,14.1] {s.pipe(x,0.1,eave-0.3,black)}
        // The great stacks on both ends, each with brick flues.
        for (i,e) in [p.right(wide,0,d),p.left(0,0,d)].enumerated() {
            let c=i==0 ? 4.1:3.45, at=i==0 ? 1.4:6.15
            func taper(_ y0:Double,_ y1:Double,_ w0:Double,_ w1:Double,_ z0:Double,_ z1:Double,_ tint:Int) {
                let a=[(-w0/2,0.0),(-w0/2,z0),(w0/2,z0),(w0/2,0.0)], b=[(-w1/2,0.0),(-w1/2,z1),(w1/2,z1),(w1/2,0.0)]
                for k in 0..<3 {
                    let n=k==0 ? v(-e.u,0):k==1 ? e.out:v(e.u,0)
                    e.face([e.f.pos(c+a[k].0,a[k].1,y0),e.f.pos(c+a[k+1].0,a[k+1].1,y0),e.f.pos(c+b[k+1].0,b[k+1].1,y1),e.f.pos(c+b[k].0,b[k].1,y1)],tint,n)
                }
            }
            taper(-0.6,1.0,2.6,2.6,1.25,1.25,0xbdb29a);taper(1.0,1.3,2.6,2.35,1.25,1.05,0xbdb29a);taper(1.3,5.6,2.35,2.35,1.05,1.05,stone)
            taper(5.6,6.2,2.35,1.9,1.05,0.8,0xbdb29a);taper(6.2,9.2,1.9,1.5,0.8,0.7,0xbdb29a)
            e.f.box(c,0.25,1.65,1.1,9.2,9.36,dressed)
            for q in [-0.33,0.33] {
                let g=Front(e.m,e.f.point(c+q,0.25),e.u+e.n)
                g.box(0,0,0.5,0.5,9.36,12.1,0xa4573c);g.box(0,0,0.62,0.62,11.75,11.88,0xa4573c);g.box(0,0,0.7,0.7,12.0,12.16,0x9a4e36)
            }
            Priestend.mullion(e,at,2,1.1,2.9,hood:true,each:0.44);Priestend.mullion(e,i==0 ? 2.4:5.1,1,7.0,7.7,each:0.4)
            e.quoins(i==0 ? 0:e.w,0.3,eave-0.1,0xc9bfa8,i==0 ? 1:-1)
        }
        s.quoins(wide,0.3,eave-0.1,0xc9bfa8,-1);s.quoins(0,0.3,eave-0.1,0xc9bfa8,1)
        let south=p.right(14.3,-d,14.45), north=p.left(5.4,-9.5,12.5)
        for x in [2.2,6.2,10.4] {Priestend.mullion(south,x,3,1.0,2.2,each:0.48);Priestend.mullion(south,x,2,3.3,4.3,each:0.48)}
        south.door(12.9,1.0,2.15,0x3b2a22,dressed,glazed:nil,light:false,room:.home)
        for x in [2.2,6.2,10.2] {Priestend.mullion(north,x,2,1.0,2.2,each:0.48);Priestend.mullion(north,x,2,3.3,4.3,each:0.48)}
        Priestend.mullion(rear,rear.w/2,3,1.0,2.2,each:0.48);Priestend.mullion(rear,rear.w/2,3,3.4,4.5,each:0.48)
        s.done()
    }
    /// The path from the gate to the door, in short lengths that follow the ground.
    static func courtPath(_ p:Plan)->[[P]] {
        (0..<5).map {k in
            let a=0.6+Double(k)*1.76, b=a+1.76
            return [p.at(9.35,a),p.at(10.85,a),p.at(10.85,b),p.at(9.35,b)]
        }
    }
    /// Lawn, clipped box and a path, behind a low wall with stone-capped piers.
    static func courtGarden(_ w:World) {
        let p=Plan(w,court,courtA,courtB), mid=10.1, edge=9.4
        // Paving comes first, because a shell shifts the heights in its tile.
        for q in courtPath(p) {LocalStreets.pave(w,q,0.06,0xa79c86,.stone,market:false)}
        let s=p.shell(0,p.width)
        func y(_ x:Double,_ z:Double)->Double {w.survey.height(p.at(x,z))-p.datum}
        func hedge(_ x0:Double,_ z0:Double,_ x1:Double,_ z1:Double) {
            let run=max(abs(x1-x0),abs(z1-z0)), n=max(1,Int(run/1.1))
            for i in 0..<n {
                let t=(Double(i)+0.5)/Double(n), x=x0+(x1-x0)*t, z=z0+(z1-z0)*t, g=y(x,z)
                s.f.box(x,z,max(0.42,abs(x1-x0)/Double(n)),max(0.42,abs(z1-z0)/Double(n)),g-0.2,g+0.45,0x3d5429)
                s.leaves([(x,z,g+0.36),(x+(x1-x0)/run*0.5,z+(z1-z0)/run*0.5,g+0.36)],0.3,14,[0x4c6b35,0x5d7d3e,0x3d5a2c])
            }
        }
        for q in [-1.0,1] {hedge(mid+q*1.1,1.2,mid+q*1.1,8.7);hedge(mid+q*1.1,8.7,mid+q*8.3,8.7)}
        hedge(mid+8.3,1.2,mid+8.3,8.7)
        for (l,r) in [(1.2,mid-0.95),(mid+0.95,20.6)] {
            let n=Int((r-l)/2.2), step=(r-l)/Double(n)
            for i in 0..<n {
                let x=l+(Double(i)+0.5)*step, g=y(x,edge)
                s.f.box(x,edge,step+0.02,0.24,g-0.4,g+0.72,0x9f5340);s.f.box(x,edge,step+0.02,0.32,g+0.72,g+0.82,0xb9b09c)
                for h in [0.92,1.36] {s.f.box(x,edge,step,0.03,g+h,g+h+0.03,black)}
                for k in 0..<11 {s.f.box(x-step/2+(Double(k)+0.5)*step/11,edge,0.022,0.022,g+0.82,g+1.45,black)}
            }
            for x in [l,r] {
                let g=y(x,edge)
                s.f.box(x,edge,0.58,0.58,g-0.4,g+1.5,0x9f5340);s.f.box(x,edge,0.74,0.74,g+1.5,g+1.62,0xa79c86)
                let c=V(s.f.pos(x,edge,g+2.0).x,g+2.0,s.f.pos(x,edge,g+2.0).z), k=[(-0.35,-0.35),(0.35,-0.35),(0.35,0.35),(-0.35,0.35)].map{s.f.pos(x+$0.0,edge+$0.1,g+1.62)}
                for i in 0..<4 {let a=k[i], b=k[(i+1)%4];s.face([a,b,c],0xa79c86,V((a.x+b.x)/2-c.x,0.5,(a.z+b.z)/2-c.z))}
            }
        }
        s.done()
    }
    /// The brick offices in the court behind: ribbons of white windows on both
    /// floors, with a band of tiles between them.
    static func courtOffices(_ w:World,_ b:Building) {
        let tiles=0x704739
        WenmanRoad.dress(w,b,brick,tiles) {_,s,h in
            s.f.box(s.w/2,0.12,s.w+0.2,0.26,h-0.14,h+0.02,0x3a3431)
            guard s.w>7 else {return}
            let bays=max(1,Int(s.w/4.3)), step=s.w/Double(bays), top=h-0.3
            // The tiled band stops short of the corners.
            s.face([s.f.pos(0.3,0.62,2.55),s.f.pos(s.w-0.3,0.62,2.55),s.f.pos(s.w-0.3,0.02,3.2),s.f.pos(0.3,0.02,3.2)],tiles,s.out+V(0,1,0))
            s.f.box(s.w/2,0.58,s.w-0.6,0.08,2.42,2.56,white)
            s.face([s.f.pos(0.3,0.6,2.43),s.f.pos(s.w-0.3,0.6,2.43),s.f.pos(s.w-0.3,0,2.43),s.f.pos(0.3,0,2.43)],0xd9d4c6,V(0,-1,0))
            for i in 0..<bays {
                let x=(Double(i)+0.5)*step
                s.casement(x,3.0,top-1.35,top,4,1,2,white)
                if i==bays/2 && s.w>12 {s.door(x,1.0,2.3,0x5b2b28,white,glazed:0.4,light:false);for q in [-1.25,1.25] {s.casement(x+q,1.1,0.9,2.3,2,1,2,white)}}
                else {s.casement(x,3.0,0.9,2.3,4,1,2,white)}
            }
        }
    }

    // MARK: The High Street, from the west

    /// No. 71, a white house with the forge doors at its left end.
    static func forge(_ w:World) {
        let p=plan(w,row,0,12), wide=p.width, eave=4.7, d=7.0
        Priestend.wing(p.back(1.2,6.2,-12.4),3.9,6.6,8,brick,oldTile,boards:brick);Priestend.wing(p.back(7.6,11.4,-12.0),2.8,4.9,8,brick,oldTile,boards:brick)
        let s=p.shell(0,wide);Priestend.range(s,eave,7.9,d,render,oldTile)
        for (l,r) in [(0.0,0.5),(2.55,7.1),(8.2,wide)] {s.f.box((l+r)/2,0.012,r-l,0.04,-0.6,0.42,black)}
        for (x,k) in [(1.3,1.05),(5.4,0.9),(10.1,0.85)] {s.window(x,k,3.05,4.3,2,1)}
        for x in [5.55,10.2] {s.window(x,1.05,0.85,2.15,2,2,head:.arch,trim:0xe0dbd0)}
        s.door(7.65,0.9,2.15,0xe6e2d8,white,glazed:0.95,room:.home)
        // One leaf stands open on the dark forge.
        s.f.box(1.53,0.07,2.6,0.2,2.3,2.52,black);s.f.panel(1.53,0.02,2.0,-0.3,2.3,0x141416)
        s.f.box(1.03,0.05,0.98,0.05,0.03,2.28,0x232326);s.f.panel(1.03,0.08,0.42,1.45,2.05,0x3b4650);s.f.circle(1.03,0.082,1.05,0.15,0xe9e6dc)
        s.f.box(1.65,0.05,1.85,0.08,2.62,3.0,black);s.f.sign("The Forge",1.6,0.27,0.1,2.81,0xeeeae0,1.65)
        s.hanging(3.2,2.75,0.6,0.42,black,["The Forge"],0xeeeae0)
        s.pipe(0.12,0,eave-0.25,black);s.pipe(wide-0.1,0,eave-0.25,black)
        s.chimney(5.2,d*0.62,6.9,9.4,2,brick:0x9e503d);s.chimney(8.6,d*0.62,6.9,8.9,1,brick:0x9e503d)
        p.left(0,0,d).window(3.9,0.95,2.9,4.05,2,1)
        s.done()
    }
    /// Nos 72 (Stuart House) and 73: grey brick under steep slates, with a bow
    /// window at each end.
    static func stuartHouse(_ w:World) {
        let p=plan(w,row,12,26), wide=p.width, d=8.6, eave=5.25, knee=7.15, peak=8.8, set=0.85
        let s=p.shell(0,wide);s.walls(eave,d,grey)
        let up=V(0,1,0), pts=[(-0.18,eave-0.08),(set,knee),(d/2,peak),(d-set,knee),(d+0.18,eave-0.08)]
        for (a,b) in zip(pts,pts.dropFirst()) {
            s.face([s.at(0,a.0,a.1),s.at(wide,a.0,a.1),s.at(wide,b.0,b.1),s.at(0,b.0,b.1)],slate,up+(a.0<d/2 ? s.out:-s.out)*0.4)
        }
        for (x,k) in [(0.0,-1.0),(wide,1.0)] {s.face([(0.0,eave),(set,knee),(d/2,peak),(d-set,knee),(d,eave)].map{s.at(x,$0.0,$0.1)},0x7d5546,v(s.u*k,0))}
        s.ridgeTiles(s.at(0,d/2,peak),s.at(wide,d/2,peak),slate)
        s.f.box(wide/2,0.12,wide,0.28,eave-0.2,eave-0.06,white)
        s.chequer(0,wide,2.95,eave-0.3,0x6f5b53,0.3,0.45)
        for x in [0.0,wide/2,wide] {s.quoins(x==wide/2 ? x-0.01:x,0,eave-0.25,red,x==wide ? -1:1)}
        s.band(0,wide,2.9,0.1,red)
        for x in [1.9,5.3,8.7,12.1] {
            s.window(x,0.95,3.35,4.8,3,4,head:.brick,trim:red);architraveBrick(s,x,0.95,3.35,4.8)
            boxDormer(s,x,0.35,5.95,6.85,1.15,1.1)
        }
        for x in [1.9,12.1] {
            s.bay(x,2.7,0.42,0.75,2.35,white,8,5,cap:0x8d9194,skirt:0.95,cant:1.0,capRise:0.1)
            s.f.box(x,0.06,3.0,0.14,2.5,2.85,white)
        }
        for (x,tint) in [(4.05,0xe6e2d8),(7.2,0x2f4a3c),(9.9,0xe6e2d8)] {s.door(x,0.9,2.45,tint,white,room:.home)}
        s.window(5.55,0.95,0.85,2.3,3,4,head:.brick,trim:red)
        s.chimney(2.4,d*0.8,7.0,9.9,3,brick:0x8c4a39);s.chimney(11.6,d*0.8,7.0,9.7,2,brick:0x8c4a39)
        s.pipe(wide/2,0,eave-0.25,black)
        plainWindows(p.back(0,wide,-d),[2.2,5.4,8.6,11.8],0.95,3.3,4.6);plainWindows(p.back(0,wide,-d),[2.2,5.4,8.6,11.8],1.0,0.9,2.2)
        s.done()
    }
    static func architraveBrick(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double) {
        for q in [-1.0,1] {s.f.box(x+q*(width/2+0.1),0.005,0.2,0.03,low,high,red)}
    }
    /// No. 74, white with a long dark red roof.
    static func seventyFour(_ w:World) {
        let p=plan(w,row,26,35), wide=p.width, d=6.7, eave=4.45
        Priestend.wing(p.back(0.1,4.4,-16),2.8,5.4,10,brick,oldTile,boards:brick)
        let flat=p.back(4.6,wide,-11.5);flat.walls(2.9,5,render);flat.f.box(flat.w/2,-2.4,flat.w+0.1,5.1,2.9,3.02,0x85898b)
        flat.casement(flat.w/2,2.4,0.3,2.2,3,1,1)
        let s=p.shell(0,wide);Priestend.range(s,eave,7.75,d,render,tile)
        for (l,r) in [(0.0,4.05),(5.25,wide)] {s.f.box((l+r)/2,0.012,r-l,0.04,-0.6,0.45,black)}
        for x in [3.0,6.5] {s.casement(x,1.42,3.05,4.0,3,1,2)}
        for x in [2.35,7.05] {
            // A broad sash between two narrow ones, under a shallow cornice.
            for (q,k,c) in [(0.0,0.86,3),(-0.64,0.36,1),(0.64,0.36,1)] {s.pane(s.f,s.e.probe,x+q,k,0.68,2.0,c,2,white,0.03)}
            s.f.box(x,0.08,1.85,0.2,0.58,0.68,white);s.f.box(x,0.14,2.0,0.3,2.08,2.17,white)
            for q in [-0.86,0.86] {s.f.box(x+q,0.05,0.12,0.1,0.6,2.1,white);s.f.box(x+q,0.12,0.1,0.2,1.92,2.1,white)}
        }
        s.door(4.65,0.92,2.05,0xeeeae0,white,glazed:1.35,light:false,step:0.05,room:.home)
        s.f.box(4.65,0.25,1.45,0.5,2.18,2.27,white);for q in [-0.56,0.56] {s.f.box(4.65+q,0.15,0.1,0.28,1.95,2.18,white)}
        s.f.box(wide/2,0.3,wide,0.1,eave-0.32,eave-0.2,white)
        s.chimney(wide-0.55,d/2,7.0,8.7,1,brick:0x8c4a39)
        s.done()
    }
    /// Nos 75 and 76, a tall narrow pair, one pink and one white.
    static func townhouses(_ w:World) {
        let p=plan(w,row,35,44), half=p.width/2, d=6.6, eave=6.75, peak=8.55
        let back=p.back(0,p.width,-11.0);back.walls(2.5,4.4,render)
        back.face([back.at(0,-0.1,2.45),back.at(back.w,-0.1,2.45),back.at(back.w,4.4,3.4),back.at(0,4.4,3.4)],slate,V(0,1,0))
        for x in [2.2,6.8] {back.casement(x,1.8,0.2,2.1,2,1,2)}
        for (i,tint,trim) in [(0,0xf0cdb6,0xdf9f98),(1,render,0x4d5862)] {
            let s=p.shell(Double(i)*half,Double(i+1)*half), x=i==0 ? 2.6:1.95, door=i==0 ? 0.72:half-0.72
            Priestend.range(s,eave,peak,d,tint,slate)
            s.f.box(half/2,0.012,half,0.04,-0.6,0.35,i==0 ? 0xe2b9a4:0x55575a)
            for (low,high) in [(1.0,2.45),(3.3,4.6),(5.35,6.4)] {
                s.window(x,0.95,low,high,i==0 ? 3:2,i==0 ? 4:2,white,sill:trim);architrave(s,x,0.95,low,high,trim)
            }
            // The door stands under a painted arch.
            s.f.box(door,0.03,1.24,0.1,0,2.2,trim);s.f.arch(door,0.08,2.19,0,0,0.62,trim)
            s.f.panel(door,0.085,0.92,0.1,2.2,white);s.f.arch(door,0.09,2.19,0,0,0.46,white)
            s.door(door,0.82,2.05,0xeeeae0,white,light:false,z:0.09,step:0.18,room:.home)
            s.f.box(half/2,0.1,half,0.22,eave-0.42,eave-0.3,tint)
        }
        let s=p.shell(0,p.width);s.pipe(half,0,eave-0.3,0xe7c4b0)
        s.chimney(0.55,d/2,7.8,9.8,2,brick:0x8c4a39);s.chimney(half+0.1,d/2,7.8,9.9,3,brick:0x8c4a39)
        plainWindows(p.back(0,p.width,-d),[2.3,6.7],0.9,3.6,4.7);plainWindows(p.back(0,p.width,-d),[2.3,6.7],0.9,5.4,6.4)
        s.done()
    }
    /// No. 77, a Victorian stone house behind a gravel forecourt.
    static func seventySeven(_ w:World) {
        let id=row, p=plan(w,id,44.6,56.2,-6), d=9.6
        // The brick range towards the garden, as seen from there.
        let rear=p.back(1.9,8.4,-16.6);Priestend.wing(rear,5.3,8.2,8,red,slate,boards:red,over:0.05)
        for x in [2.0,4.6] {rear.window(x,0.95,3.2,4.7,2,2,head:.brick,trim:red)}
        rear.casement(2.0,2.4,0.3,2.2,4,1,2);rear.window(5.2,0.8,1.5,2.2,1,1)
        let main=p.shell(4.9,8.4,-0.8);Priestend.range(main,5.45,8.1,d-0.8,stone,slate)
        let g=p.shell(0,4.9);Priestend.wing(g,4.75,8.6,d,stone,slate,boards:white,over:0.38)
        // Bargeboards are the deep white edge of the gable.
        g.quoins(0,0,4.7,dressed,1);g.quoins(4.9,0,4.7,dressed,-1)
        Priestend.stack(main,2.7,4.2,7.6,9.5,2,0xa65440,0.8)
        // Upper windows in dressed stone.
        g.f.box(2.45,0.02,2.15,0.08,2.95,4.95,dressed);g.casement(2.45,1.65,3.1,4.6,3,1,2,white,z:0.07,sill:dressed)
        main.f.box(1.75,0.02,1.5,0.08,3.15,5.05,dressed);main.window(1.75,1.0,3.3,4.75,2,2,white,sill:dressed,z:0.07)
        g.bay(2.45,2.7,0.85,0.75,2.2,dressed,3,1,cap:0x77797b,skirt:1.2,cant:0.6,capRise:0.45)
        // One slate roof covers the glazed porch and the garage.
        let porch=p.shell(4.9,11.6,0.75), run=1.55, w1=porch.w
        porch.face([porch.at(0,-0.2,2.3),porch.at(w1,-0.2,2.3),porch.at(w1,run,3.1),porch.at(0,run,3.1)],slate,V(0,1,0))
        porch.f.box(w1/2,0.16,w1,0.1,2.16,2.32,white)
        porch.face([porch.at(0,-0.2,2.28),porch.at(w1,-0.2,2.28),porch.at(w1,run,3.06),porch.at(0,run,3.06)],0xd9d4c6,V(0,-1,0))
        porch.casement(1.75,3.4,0.15,2.15,4,1,3,white);porch.f.box(1.75,0.02,3.5,0.1,-0.4,0.15,white)
        porch.f.box(3.5,-0.75,0.1,1.5,-0.4,2.4,stone)
        let garage=p.shell(8.4,11.6,-0.8);garage.walls(2.5,5.6,stone)
        garage.face([garage.at(-0.05,0,3.1),garage.at(3.25,0,3.1),garage.at(3.25,5.7,2.5),garage.at(-0.05,5.7,2.5)],slate,V(0,1,0))
        garage.face([garage.at(3.2,0,2.4),garage.at(3.2,5.6,2.4),garage.at(3.2,0,3.08)],stone,v(garage.u,0))
        garage.f.box(1.6,0.03,2.6,0.07,-0.2,2.1,0xf0eee6);for y in stride(from:0.3,to:2.0,by:0.3) {garage.f.box(1.6,0.07,2.5,0.015,y,y+0.03,0xcfccc2)}
        // Rubble wall to the street, with stones set on edge along the top.
        let q=plan(w,id,44.1,50.4,-0.25), k=q.shell(0,q.width), n=Int(q.width/0.24)
        k.f.box(q.width/2,0,q.width,0.36,-0.5,1.02,stone)
        for i in 0..<n {k.f.box((Double(i)+0.5)*q.width/Double(n),0,0.15,0.34,1.02,1.16+0.05*Double(i*7%3),[0xa39880,0x8f866f,0xb0a589][i%3])}
        k.f.box(q.width,0,0.42,0.42,-0.5,1.24,dressed)
        // The wall on the other side of the drive.
        for x in [0.3,2.3,4.3] {let e=p.right(11.9,5.6-x+0.3,2);e.f.box(1,0,2,0.3,-0.5,1.2,brick)}
        g.done()
    }
    /// No. 78, brick over an older frame, with four half dormers.
    static func seventyEight(_ w:World) {
        let p=Plan(w,cottage,cottageA,cottageB,lift:0.17), wide=p.width, d=7.3, eave=2.95, peak=6.7, wall=0xa9624b
        let s=p.shell(0,wide);Priestend.range(s,eave,peak,d,wall,oldTile)
        s.f.box(wide/2,0.012,wide,0.04,-0.6,0.28,black)
        for (x,k,n) in [(2.8,1.95,3),(7.1,0.78,1),(11.7,1.6,3),(16.7,1.35,3)] {
            s.casement(x,k,0.75,2.1,n,2,5)
            // Shallow brick arches over the casements.
            for i in 0..<9 {
                let t=(Double(i)+0.5)/9*2-1, c=x+t*(k/2+0.05), h=(k+0.1)/18-0.006, y=2.11+0.07*(1-t*t)
                s.face([s.f.pos(c-h,0.012,y-0.02),s.f.pos(c+h,0.012,y-0.02),s.f.pos(c+h+t*0.05,0.012,y+0.2),s.f.pos(c-h+t*0.05,0.012,y+0.2)],0x8e4632,s.out)
            }
        }
        for (x,k) in [(2.9,1.5),(7.1,1.3),(11.7,1.2),(16.6,1.05)] {
            s.dormer(x,k,0.02,2.7,3.75,wall,oldTile,4,3,rise:0.95,deep:1.7,boards:black,fancy:true)
        }
        // A panelled door between slim pilasters under a flat hood.
        s.door(9.25,0.95,2.08,0xeeeae0,white,light:false,step:0.05,room:.home)
        for q in [-0.66,0.66] {s.f.box(9.25+q,0.06,0.16,0.14,-0.2,2.2,white);s.f.box(9.25+q,0.22,0.1,0.4,2.05,2.3,white)}
        s.f.box(9.25,0.32,1.95,0.66,2.3,2.4,0xd9d7cf)
        s.pipe(8.2,0,eave-0.3,black)
        s.chimney(13.0,d/2-0.2,5.9,8.9,2,width:1.35,brick:0x8c4a39)
        s.chimney(2.9,d*0.72,5.2,8.5,1,width:0.65,brick:0xa65440);s.chimney(7.7,d*0.72,5.2,7.7,1,width:0.65,brick:0xa65440)
        // A roof truss shows in the west gable, and the east gable is painted.
        let west=p.left(0,0,d), east=p.right(wide,0,d)
        west.f.box(d/2,0.03,d,0.08,eave-0.1,eave+0.12,Priestend.oak)
        for x in [2.3,5.0] {west.f.box(x,0.03,0.18,0.07,eave,eave+(peak-eave)*(1-abs(x-d/2)/(d/2))-0.1,Priestend.oak)}
        west.f.box(d/2,0.03,3.0,0.08,4.75,4.93,Priestend.oak)
        for k in [0.0,d] {west.board(P(k,eave),P(d/2,peak),0.07,0.2,0.05,Priestend.oak,below:true);east.board(P(k,eave),P(d/2,peak),0.1,0.18,0.05,0x5b4a3f,below:true)}
        east.f.box(d/2,0.012,d,0.03,-0.6,eave,render);east.face([east.f.pos(0,0.027,eave),east.f.pos(d,0.027,eave),east.f.pos(d/2,0.027,peak)],render,east.out)
        s.done()
    }
    /// The later range behind No. 78: grey brick, slates and a stack on each end.
    static func rearRange(_ w:World) {
        let p=Plan(w,cottageRear,cottageA,cottageB,lift:0.17), d=8.0, x1=12.0
        let s=p.shell(0,x1,-7.35);Priestend.range(s,6.3,9.2,d,0x928678,slate)
        for q in [s,p.back(0,x1,-15.35)] {
            q.f.box(x1/2,0.012,x1,0.03,3.3,3.42,red);for x in [0.0,x1] {q.quoins(x,0,6.1,red,x==0 ? 1:-1)}
            for x in [2.2,6,9.8] {q.window(x,0.95,4.1,5.6,3,4,head:.brick,trim:red);architraveBrick(q,x,0.95,4.1,5.6)}
        }
        let garden=p.back(0,x1,-15.35);for x in [2.2,9.8] {garden.window(x,1.0,0.9,2.5,3,4,head:.brick,trim:red)};garden.door(6,1.0,2.6,0x2f3a34,white,room:.home)
        for (e,x) in [(p.left(0,-7.35,d),0.5),(p.right(x1,-7.35,d),x1-0.5)] {
            // Flint between brick bands.
            for (y,h) in [(0.3,1.5),(2.1,1.5),(3.9,1.7)] {e.f.box(d/2,0.012,d-0.9,0.03,y,y+h,0x8b8579)}
            for k in [0.0,d] {e.quoins(k,0,6.1,red,k==0 ? 1:-1)}
            s.chimney(x,d/2,8.4,10.9,3,brick:0x9e503d)
        }
        s.done()
    }
    static func yardRange(_ w:World) {
        let p=Plan(w,cottageYard,cottageA,cottageB,lift:0.17)
        let s=p.back(12.1,18.1,-17.7);Priestend.wing(s,2.4,4.9,10.35,brick,oldTile,boards:brick)
        s.casement(3,1.6,0.9,2.0,3,1,2)
        let e=p.right(18.1,-7.35,10.35);for x in [2.4,7.6] {e.casement(x,1.2,1.0,2.0,2,1,2)};e.door(5,0.95,2.0,0x3f5146,white,light:false,room:.home)
        s.done()
    }
}
