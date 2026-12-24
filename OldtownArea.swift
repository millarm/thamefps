import Foundation
import simd

/// Shapes for houses listed in areas/oldtown.json. House numbers count from 1
/// along the front and distances are metres from its left-hand end, as seen
/// from the street. Sizes are estimates.
///
/// Three other kits work here, on the same house if need be:
///
///     west ...      a word of WestArea.swift, for example "west dormer 1"
///     chinnor ...   a word of ChinnorArea.swift, which includes those of TowerseyArea.swift
///     youens ...    a word of YouensArea.swift, for example "youens lean 5 12"
///
/// and these are drawn here:
///
///     villa                     the pairs of College Close: a shallow hipped wing at each outer end,
///                               tall sash windows, a stone band, a glazed canopy over the two
///                               doors and a small arched dormer above each door
///     garages 0 7.5 3 0.3 brown a row of garage doors, here 3 of them, on a face 0.3 m in front of
///                               the wall. A minus sign puts it behind the front. "window" adds a
///                               casement on the floor above, and "no-drive" leaves out the paving
///     sweep                     tiles that come down over a low front, with one gabled dormer. Only
///                               where the fitted roof leaves no room for upper windows
///     course                    projecting course of brick between the floors
///     frame 0 4.7               dark timbers on the wall above the ground floor, broken at the windows.
///                               "full" starts them at the ground and "gable" at the eaves. They
///                               follow the wall up into a gable where the roof has one
///     battlements 7.8           crenellated parapet round a flat roof of that depth
enum OldtownArea {
    static let kits=["west","chinnor","youens"], own:Set<String>=["villa","garages","sweep","course","frame","battlements"]
    static let paints=["brown":0x6b4634,"green":0x33483c,"red":0x8d3a33,"grey":0x8d9a94]
    static let wing=0.45, white=0xe9e6dc, stone=0xcdbf9f, lead=0x85898c
    /// Solid parts as (house, distance along, depth), and dormers as places above the roof.
    static var solids=[(id:Int,x:Double,depth:Double)](), dormers=[(id:Int,p:P,foot:Double)](), merlons=[(id:Int,x:Double,top:Double)]()
}

extension World {
    func oldtownDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        for name in OldtownArea.kits {
            guard let own=CromwellArea.kit(house,name) else {continue}
            // A dormer waits for the plain pitched roof that its entry asks for.
            if name=="west", roofs[id]?.kind=="wings" || !(1...home.runs.count).allSatisfy({ number in
                let h=TowerseyHouse(self,home,id,number,ground,height), mid=(h.left+h.right)/2
                return [h.main,mid-h.width*0.29,mid+h.width*0.29].allSatisfy{x in roofs[id].flatMap{home.crest($0,height,x)} != nil}
            }) {continue}
            switch name {
            case "west":westDetails(home,id,own,ground,height,tile,probe)
            case "chinnor":chinnorDetails(home,id,own,ground,height,tile,probe)
            default:youensDetails(home,id,own,ground,height,tile,probe)
            }
        }
        let brick=home.brick(id), white=OldtownArea.white
        func part(_ x:Double,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        func both(_ f:Front,_ q:[V],_ tint:Int) {
            if q.count==3 {f.m.tri(q[0],q[1],q[2],tint);f.m.tri(q[2],q[1],q[0],tint)}
            else {f.m.quad(q[0],q[1],q[2],q[3],tint);f.m.quad(q[3],q[2],q[1],q[0],tint)}
        }
        func solid(_ a:Double,_ b:Double,_ depth:Double) {
            let c=[P(a,0),P(a,depth),P(b,depth),P(b,0)].map{home.point($0.x,$0.y)}
            for (p,q) in zip(c,c.dropFirst()) {barrier(p,q,0.02)}
            Areas.cover(c)
            OldtownArea.solids.append((id,(a+b)/2,depth))
        }
        for text in house.shapes ?? [] {
            let words=text.split(separator:" ").map(String.init), values=words.compactMap(Double.init)
            switch words[0] {
            case "villa":for number in 1...home.runs.count {villa(home,id,number,ground,height,tile,probe)}
            case "garages":
                let a=values[0], b=values[1], count=Int(values[2]), z=values[3], mid=(a+b)/2, w=(b-a)/2, bay=(b-a)/values[2]
                let base=survey.height(home.point(mid,0))-ground+0.065, top=base+2.12
                let paint=words.compactMap{OldtownArea.paints[$0]}.first ?? white
                part(mid) { f in
                    f.box(0,z-0.18,2*w,0.36,base-0.6,min(height-0.05,top+0.32),brick)
                    f.m.contactFinish(.wood)
                    for i in 0..<count {
                        let x = -w+bay*(Double(i)+0.5), q=bay-0.36
                        f.box(x,z+0.01,q,0.04,base-0.05,top,0x3d3630)
                        f.box(x,z+0.025,q-0.12,0.04,base-0.02,top-0.06,paint)
                        // Upright boards and a dark line where two leaves meet.
                        for s in stride(from:-q/2+0.2,to:q/2-0.1,by:0.18) {f.box(x+s,z+0.047,0.012,0.006,base,top-0.08,0x3d3630)}
                        f.box(x,z+0.05,0.03,0.01,base,top-0.08,0x2b2a28)
                    }
                    f.m.contactFinish(.stone)
                    if words.contains("window"), let u=TowerseyHouse(self,home,id,1,ground,height).upper {
                        self.nelsonSash(f,0,1.15,u.lowerBound+0.1,u.upperBound,z-0.12,probe,id+Int(mid*7),lights:2)
                    }
                }
                if z>0.15 {solid(a,b,z)}
                if !words.contains("no-drive") {drive(home,id,a+0.1,b-0.1,z)}
            case "sweep":
                let h=TowerseyHouse(self,home,id,1,ground,height), mid=(h.left+h.right)/2, l=h.width/2, d=0.62
                let low=h.head+0.2, high=height+0.1
                guard h.upper==nil, high>low+1, let roof=roofs[id], roof.kind != "wings", let (crest,ridge)=home.crest(roof,height,h.main) else {continue}
                let pitch=(ridge-height)/(-dot(crest-home.a,home.n))
                part(mid) { f in
                    both(f,[f.pos(-l-0.08,d,low),f.pos(l+0.08,d,low),f.pos(l+0.08,0.03,high),f.pos(-l-0.08,0.03,high)],tile)
                    for s in [-l,l] {both(f,[f.pos(s,0,low-0.02),f.pos(s,d-0.02,low-0.02),f.pos(s,0,high-0.02)],brick)}
                    f.box(0,d/2,2*l+0.1,d,low-0.08,low-0.03,white)
                    f.box(0,d+0.02,2*l+0.16,0.05,low-0.13,low+0.03,0x39322d)
                }
                part(h.main) { f in
                    let w=0.72, face=0.4, foot=low+0.5, top=foot+1.12, peak=top+0.62, back=min(-0.3,(height-peak)/pitch-0.1), e=w+0.14
                    f.box(0,(face+back)/2,2*w,face-back,foot-0.3,top,0x7d4838)
                    self.nelsonSash(f,0,2*w-0.26,foot+0.04,top-0.04,face+0.02,probe,id+9,lights:2)
                    both(f,[f.pos(-w,face,top),f.pos(w,face,top),f.pos(0,face,peak)],0x7d4838)
                    for s in [-1.0,1.0] {
                        let low=f.pos(s*e,face+0.14,top-0.1), crown=f.pos(0,face+0.14,peak+0.05)
                        both(f,[low,crown,f.pos(0,back,peak+0.05),f.pos(s*e,back,top-0.1)],tile)
                        both(f,[low-V(0,0.13,0),crown-V(0,0.13,0),crown,low],0x39322d)
                    }
                }
                OldtownArea.dormers.append((id,home.point(h.main,0.1),ground+low+0.5))
            case "course":
                for number in 1...home.runs.count {
                    let h=TowerseyHouse(self,home,id,number,ground,height)
                    guard h.upper != nil else {continue}
                    part((h.left+h.right)/2) {f in f.box(0,0.03,h.width,0.06,h.storey-0.02,h.storey+0.09,brick)}
                }
            case "frame":
                let a=max(0,values[0]), b=min(distance(home.a,home.b),values[1]), mid=(a+b)/2
                let line=TreesArea.skyline(home,roofs[id],height), bottom=survey.height(home.point(mid,0))-ground+0.28
                let number=home.limits.lastIndex{$0<=mid}!+1, first=TowerseyHouse(self,home,id,min(number,home.runs.count),ground,height)
                let low=words.contains("full") ? bottom:words.contains("gable") ? height-0.12:first.storey
                // Doors and windows of the shared front, as (middle, half width, bottom, top).
                var gaps=[(x:Double,w:Double,low:Double,high:Double)]()
                for number in 1...home.runs.count {
                    let h=TowerseyHouse(self,home,id,number,ground,height), side=min(1.28,h.width*0.2)
                    gaps += [(h.door,0.62,h.base-0.3,h.head+0.2),(h.main,h.window/2+0.1,h.base+0.68,h.head+0.1)]
                    if let u=h.upper {
                        gaps.append((h.main,h.window/2+0.1,u.lowerBound-0.14,u.upperBound+0.1))
                        gaps.append((h.door,side/2+0.1,u.lowerBound,u.upperBound+0.1))
                    }
                    if h.width>8.05 {gaps += [((h.left+h.right)/2,0.64,h.base+0.95,h.head+0.1),((h.left+h.right)/2,0.64,h.storey+0.78,height-0.2)]}
                }
                func top(_ x:Double)->Double {TreesArea.height(line,x)-0.12}
                let posts=max(2,Int(((b-a)/1.15).rounded())), dark=0x39322d, w=0.075
                part(mid) { f in
                    /// Draw a timber from p to q along one axis, except across the gaps.
                    func timber(_ from:Double,_ to:Double,_ cuts:[(Double,Double)],_ draw:(Double,Double)->Void) {
                        var at=from
                        for cut in cuts.sorted(by:{$0.0<$1.0}) {
                            if cut.0-at>0.12 {draw(at,min(cut.0,to))}
                            at=max(at,cut.1)
                            if at>=to {return}
                        }
                        if to-at>0.12 {draw(at,to)}
                    }
                    for i in 0...posts {
                        let x=max(a+w,min(b-w,a+(b-a)*Double(i)/Double(posts)))
                        timber(low,min(top(x-w),top(x+w)),gaps.filter{abs($0.x-x)<$0.w+w}.map{($0.low,$0.high)}) {f.panel(x-mid,0.036,2*w,$0,$1,dark)}
                    }
                    let rails=words.contains("gable") ? [height-0.12]:(words.contains("full") ? [bottom+0.1]:[])+[first.storey,height-0.2]
                    for y in rails {
                        timber(a,b,gaps.filter{$0.low<y+w && $0.high>y-w}.map{($0.x-$0.w,$0.x+$0.w)}) {f.panel(($0+$1)/2-mid,0.038,$1-$0,y-w,y+w,dark)}
                    }
                }
            case "battlements":
                let length=distance(home.a,home.b), depth=values[0], tint=brick
                for (from,to) in [(P(0,0),P(length,0)),(P(length,0),P(length,-depth)),(P(length,-depth),P(0,-depth)),(P(0,-depth),P(0,0))] {
                    let l=distance(from,to), count=Int((l/1.15).rounded()), step=l/Double(count), along=(to-from)/l
                    part(length/2) { f in
                        func block(_ a:Double,_ b:Double,_ lo:Double,_ hi:Double) {
                            let p=from+along*(a+b)/2-P(length/2,0), long=b-a
                            abs(along.x)>0.5 ? f.box(p.x,p.y-(p.y<(-depth/2) ? -0.16:0.16),long,0.34,lo,hi,tint)
                                             : f.box(p.x-(p.x<0 ? -0.16:0.16),p.y,0.34,long,lo,hi,tint)
                        }
                        block(0,l,height-0.1,height+0.34)
                        for i in 0..<count {block((Double(i)+0.22)*step,(Double(i)+0.78)*step,height+0.3,height+0.85)}
                    }
                }
                OldtownArea.merlons.append((id,length/2,ground+height+0.3))
            default:break
            }
        }
    }

    /// Paving from a garage to the pavement, ending parallel with it as the front path does.
    private func drive(_ home:Home,_ id:Int,_ a:Double,_ b:Double,_ z:Double) {
        let reach=Home.approaches[id].flatMap{$0.first}.flatMap{$0[0]>0.1 ? $0:nil} ?? [home.runs[0],home.runs[0]]
        let lean=max(-0.35,min(0.35,(reach[1]-reach[0])/(home.drives[0] ? 2.72:0.97)))
        let door=distance(home.a,home.b)/2+home.places(id,0).door
        func end(_ x:Double)->Double {min(home.runs[0]+1.5,(reach[0]+reach[1])/2+lean*(x-door))-0.05}
        guard min(end(a),end(b))>z+1 else {return}
        Areas.cover([home.point(a,z),home.point(a,end(a)),home.point(b,end(b)),home.point(b,z)])
        let steps=max(1,Int(ceil((max(end(a),end(b))-z)/1.5)))
        for i in 0..<steps {
            func at(_ x:Double,_ k:Int)->P {home.point(x,z+(end(x)-z)*Double(k)/Double(steps))}
            surface([at(b,i),at(a,i),at(a,i+1),at(b,i+1)],0.047,0x8d7f73)
        }
    }

    /// One house of a College Close pair.
    private func villa(_ home:Home,_ id:Int,_ number:Int,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        let h=TowerseyHouse(self,home,id,number,ground,height), d=OldtownArea.wing, white=OldtownArea.white, stone=OldtownArea.stone
        let brick=home.brick(id), r=WestShape.wing(h), x=(r.lowerBound+r.upperBound)/2, w=(r.upperBound-r.lowerBound)/2
        // A pair whose entry corrects its floors is drawn once the roof has been fitted again.
        guard let roof=roofs[id], let (crest,ridge)=home.crest(roof,height,h.door), let upper=h.upper else {return}
        let pitch=(ridge-height)/(-dot(crest-home.a,home.n))
        func part(_ x:Double,_ draw:(Front)->Void) {
            let p=home.point(x,0)
            parkMesh(p,home.u) {f in f.m.offset=ground;draw(f)}
            self.tile(p).offset=0
        }
        func both(_ f:Front,_ q:[V],_ tint:Int) {f.m.quad(q[0],q[1],q[2],q[3],tint);f.m.quad(q[3],q[2],q[1],q[0],tint)}
        part(x) { f in
            f.box(0,d/2,2*w,d,h.base-0.6,height,brick)
            f.panel(0,d+0.006,2*w,h.base-0.3,h.base+0.215,0x754632)
            f.box(0,d/2+0.02,2*w+0.05,d+0.04,h.storey-0.02,h.storey+0.2,stone)
            for (low,high,seed) in [(h.base+0.62,h.head+0.02,1),(upper.lowerBound-0.12,upper.upperBound,2)] {
                nelsonSash(f,0,1.2,low,high,d+0.03,probe,id+number*7+seed,lights:2)
                f.box(0,d+0.05,1.42,0.12,low-0.12,low,stone)
                f.panel(0,d+0.008,1.5,high+0.01,high+0.2,0x964632)
            }
            // The hipped roof repeats the slope of the main one a little further forward.
            let e=0.24, foot=height-e*pitch+0.05, top=height+w*pitch+0.05
            let a=f.pos(-w-e,d+e,foot), b=f.pos(w+e,d+e,foot), front=f.pos(0,d-w,top), back=f.pos(0,-w,top)
            f.m.tri(a,b,front,tile);f.m.tri(front,b,a,tile)
            both(f,[b,f.pos(w+e,e,foot),back,front],tile)
            both(f,[f.pos(-w-e,e,foot),a,front,back],tile)
            f.box(0,d+e-0.03,2*(w+e),0.06,foot-0.17,foot+0.01,white)
            f.box(0,(d+e)/2,2*(w+e)-0.05,d+e-0.06,foot-0.17,foot-0.13,white)
            for s in [-1.0,1.0] {f.box(s*(w+e-0.03),(d+e)/2,0.06,d+e,foot-0.17,foot+0.01,white)}
        }
        // The rest of the front keeps the shared door and upper window.
        let left=r.lowerBound-h.left<h.right-r.upperBound, a=left ? r.upperBound:h.left, b=left ? h.right:r.lowerBound, l=(b-a)/2
        part((a+b)/2) { f in
            f.box(0,0.02,2*l,0.04,h.storey-0.02,h.storey+0.2,stone)
            let low=h.head+0.14, high=min(low+0.34,h.storey), z=1.05
            both(f,[f.pos(-l,z,low),f.pos(l,z,low),f.pos(l,0.05,high),f.pos(-l,0.05,high)],0x9aa7ab)
            f.box(0,z,2*l,0.06,low-0.1,low+0.03,white)
            for i in 0...4 {
                let q = -l+2*l*Double(i)/4
                f.rod(f.pos(q,z,low+0.02),f.pos(q,0.05,high+0.02),0.022,white,4)
            }
        }
        part(h.door) { f in
            let face = -1.0, foot=height-face*pitch-0.12, w=0.52, square=foot+0.95
            let back = -(square+w-height)/pitch-0.1
            f.box(0,(face+back)/2,2*w,face-back,foot-0.2,square,OldtownArea.lead)
            nelsonSash(f,0,2*w-0.2,foot+0.14,square-0.02,face+0.02,probe,id+number*7+5,lights:1)
            let arc=(0...8).map{i in (w+0.07)*P(cos(Double.pi*Double(i)/8),sin(Double.pi*Double(i)/8)*0.72)}
            for (p,q) in zip(arc,arc.dropFirst()) {
                both(f,[f.pos(p.x,face+0.1,square+p.y),f.pos(q.x,face+0.1,square+q.y),f.pos(q.x,back,square+q.y),f.pos(p.x,back,square+p.y)],OldtownArea.lead)
                f.m.tri(f.pos(0,face+0.06,square),f.pos(p.x,face+0.06,square+p.y),f.pos(q.x,face+0.06,square+q.y),white)
                f.m.tri(f.pos(q.x,face+0.06,square+q.y),f.pos(p.x,face+0.06,square+p.y),f.pos(0,face+0.06,square),white)
            }
            OldtownArea.dormers.append((id,home.point(h.door,face-0.15),ground+foot))
        }
        let c=[P(r.lowerBound,0),P(r.lowerBound,d),P(r.upperBound,d),P(r.upperBound,0)].map{home.point($0.x,$0.y)}
        for (p,q) in zip(c,c.dropFirst()) {barrier(p,q,0.02)}
        Areas.cover(c)
        OldtownArea.solids.append((id,x,d))
    }
}

func checkOldtownArea(_ world:World) {
    for (id,house) in Areas.houses where Areas.kit(id)=="oldtown" {
        for text in house.shapes ?? [] {
            let words=text.split(separator:" ").map(String.init), numbers=words.compactMap(Double.init).count
            precondition(OldtownArea.own.contains(words[0]) || OldtownArea.kits.contains(words[0]) && words.count>1,"Unknown shape \(text) on \(id)")
            precondition(words[0] != "garages" || numbers==4,"Bad \(text) on \(id)")
            precondition(words[0] != "frame" || numbers==2,"Bad \(text) on \(id)")
            precondition(words[0] != "battlements" || numbers==1,"Bad \(text) on \(id)")
        }
    }
    for s in OldtownArea.solids {
        // A player and a shot both stop at the depth that is drawn.
        let home=world.homes[s.id]!, p=home.point(s.x,0), y=world.survey.height(p)
        precondition(!world.clear(home.point(s.x,s.depth)),"Open front on \(s.id)")
        let from=v(home.point(s.x,s.depth+1.5),y+0.45), hit=world.contact(from,from-v(home.n,0)*3)
        let found=hit.map{dot(P($0.point.x,$0.point.z)-p,home.n)} ?? -1
        precondition(found>s.depth-0.1 && found<s.depth+0.2,"Front of \(s.id) at \(found), not \(s.depth)")
    }
    for d in OldtownArea.dormers {
        let hit=world.contact(v(d.p,d.foot+5),v(d.p,d.foot-1))
        precondition(hit != nil && hit!.point.y>d.foot+0.9,"No dormer on \(d.id)")
    }
    for m in OldtownArea.merlons {
        let p=world.homes[m.id]!.point(m.x,-0.16), hit=world.contact(v(p,m.top+3),v(p,m.top-1))
        precondition(hit != nil && hit!.point.y>m.top-0.05,"No parapet on \(m.id)")
    }
    print("Validated \(OldtownArea.solids.count) wings and garage rows and \(OldtownArea.dormers.count) arched dormers in the old town")
}
