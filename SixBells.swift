import Foundation
import simd

/// 43–44 High Street. The gable at the left of the photograph faces
/// the narrow lane. The broad range runs across the street frontage.
enum SixBells {
    static let id=1120521237, left=P(-290.30,-215.10), right=P(-305.28,-226.13)
    static let width=distance(left,right), u=normalize(right-left), n=P(-u.y,u.x)
    static func at(_ x:Double,_ z:Double)->P {left+u*x+n*z}
    static let bows=[1.83,9.56,15.57]
    static let sashes=[2.76,7.77,11.91,16.0]
    static let doors=[5.95,11.91]
    static let baskets=[0.58,3.74,7.77,8.06,10.95,13.97,16.0]
    static let rack=11.91
    // The survey ridge approaches the street by about a metre over the
    // full length of the pub. Keep a level gutter on each historic bay.
    static let apex=7.94
    static func crest(_ x:Double)->Double {2.73-0.053*x}
    static func eave(_ x:Double)->Double {x<4.7 ? 5.272:4.932}

    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let plan=town.buildings.first{$0.id==id}!.points
        precondition(plan[1]==right && plan[2]==left)
        let ground=survey.height(plan.reduce(P.zero,+)/Double(plan.count))
        let base=2.55+survey.height(at(width/2,0))-ground
        func x(_ p:V)->Double {dot(P(p.x,p.y)-left,u)}
        func d(_ p:V)->Double {dot(left-P(p.x,p.y),n)}
        // The long rear ridge runs obliquely to the street. Cut its
        // centreline into the surveyed footprint before lifting the mesh.
        let mesh=roofs[id]!.sectioned([1.81,4.68,4.72,7.6,10.8,13.4,16.3],axis:x)
            .sectioned([1.2,3.8,4.9,5.8,6.6,8.35,12.5,15],axis:d)
            .sectioned([0],axis:{d($0)-crest(x($0))})
            .sectioned([11.46,15.54],axis:{x($0)+d($0)*0.121})
        let vertices=mesh.vertices.map { p -> V in
            let a=x(p), depth=d(p), ridge=crest(a)
            let slope=depth<ridge ? (apex-eave(a))/ridge:1.02
            let front=apex-abs(depth-ridge)*slope
            let lane=6.47-abs(a-1.81)*0.994
            let wing=6.56-abs(a+0.121*depth-15.54)*0.912
            let back=a<4.7 ? lane:wing
            let top=depth<3.79 ? front:max(2.84,max(front,back))
            return V(p.x,p.y,top-2.55)
        }
        roofs[id]=Roof(kind:"gable",base:base,vertices:vertices,faces:mesh.faces,edges:mesh.edges)
    }
}

extension World {
    func sixBells(_ b:Building,_ m:Batch,_ h:Double) {
        let white=0xeee9df, ink=0x272528, oak=0x342b27, tile=0x704739, gold=0xe7bd66
        let w=SixBells.width, ground=m.offset
        let f=Front(m,SixBells.left,SixBells.u)
        let side=Front(m,b.points[2],b.points[2]-b.points[3])
        let west=Front(m,b.points[1],b.points[0]-b.points[1])
        let court=Front(m,b.points[6],b.points[6]-b.points[7])
        roofs[b.id]!.draw(m,h,tile,white,customEaves:true)
        for (a,c) in edges(b.points) {m.wall(a,c,-1.15,h,white)}
        m.offset=survey.height(f.point(w/2,0))
        defer {m.offset=ground}
        func view(_ face:Front,_ x:Double,_ name:String)->Elevation {
            let at=Front(m,face.point(x,0.2),face.u)
            return Elevation(f:face,world:self,probe:residential.register(at,3.04,"bells/"+name))
        }
        let left=view(f,2.4,"gable"), main=view(f,12,"front"), lane=view(side,-4,"lane")
        let wing=view(west,13,"west"), yard=view(court,-12,"court")
        var start=m.vert.count
        func collect(_ kind:SurfaceKind,glazed:Bool=false) {
            for j in stride(from:start,to:m.vert.count,by:3) {
                bellsShell.append((V(m.vert[j].pos),V(m.vert[j+1].pos),V(m.vert[j+2].pos),glazed && j<start+12 ? .glass:kind))
            }
            start=m.vert.count
        }
        func light(_ e:Elevation,_ x:Double,_ z:Double,_ width:Double,_ lo:Double,_ hi:Double,_ cols:Int,_ rows:Int,_ pub:Bool=false) {
            collect(.wood)
            e.window(x,z,width,lo,hi,cols,rows,oak,ink,display:pub ? .restaurant:.home)
            collect(.wood,glazed:true)
        }
        f.box(w/2,0.018,w,0.057,-0.43,0.86,ink)
        side.box(-5.22,0.018,10.44,0.057,-0.43,0.86,ink)
        for (a,c) in [(0.0,4.68),(4.72,w)] {
            let top=SixBells.eave(a)
            f.box((a+c)/2,0.068,c-a,0.16,top-0.18,top-0.06,oak)
            f.rod(f.pos(a,0.19,top-0.13),f.pos(c,0.19,top-0.13),0.072,ink,10)
            // Lay the weathered lips along the receding ridge. Stop at
            // the party wall instead of extending above the neighbour.
            func edge(_ x:Double,_ t:Double,_ lift:Double)->V {
                f.pos(x,-t*SixBells.crest(x),top+t*(SixBells.apex-top)+lift)
            }
            for j in -1..<29 {
                let t=Double(j)/29
                let l=a-(a==0 ? 0.053*t:0), r=c-(c==w ? 0.26:0)*t
                let colour=[0x724b3b,0x684338,0x7d5341,0x65443a,0x725046][(j+5)%5]
                m.quad(edge(l,t,0.026),edge(r,t,0.026),edge(r,t,-0.017),edge(l,t,-0.017),colour)
                if j<1 {
                    m.quad(edge(l,t,0.026),edge(r,t,0.026),edge(r,t+1/29,0.026),edge(l,t+1/29,0.026),tile)
                }
            }
        }
        let peak=SixBells.apex
        f.rod(f.pos(-0.2,-SixBells.crest(-0.2),peak),f.pos(w-0.24,-SixBells.crest(w-0.24),peak),0.101,tile,10)
        side.rod(side.pos(-2.75,0.053,peak),side.pos(0.09,0.053,5.17),0.073,oak)
        side.rod(side.pos(-2.75,0.053,peak),side.pos(-5.79,0.053,4.86),0.073,oak)
        main.chimney(17.68,-1.84,6.55,9.03,2)
        main.chimney(1.34,-3.78,5.5,8.21,2)
        collect(.stone)
        let split=4.7
        for y in [2.78,4.78] {f.box((w+split)/2,0.065,w-split,0.15,y-0.105,y+0.105,ink)}
        let posts=[4.74,5.53,6.74,7.14,8.4,9.14,10.0,11.28,12.54,13.68,14.58,15.37,16.63,17.4,w-0.08]
        for x in posts {f.box(x,0.058,0.094,0.134,2.8,4.83,ink)}
        for (a,c) in [(4.76,5.53),(6.74,7.14),(9.14,8.4),(10.0,11.28),(13.68,12.54),(14.58,15.37),(w-0.08,17.4)] {
            main.strip(P(a,4.75),P(c,2.83),0.119,0.085,ink)
        }
        for (i,x) in SixBells.sashes.enumerated() {
            if i==0 {light(left,x,0.022,1.01,3.76,4.73,2,1)}
            else {
                light(main,x,0.12,1.19,2.9,4.63,3,4)
                f.box(x,0.187,1.16,0.069,3.72,3.79,oak)
            }
        }
        for (x,y,w,h) in [(-3.68,1.26,1.42,1.14),(-3.68,3.5,1.32,1.17),(-2.74,5.81,0.88,1.04),(-7.74,1.6,0.71,0.86)] {
            light(lane,x,0.043,w,y,y+h,2,3)
        }
        // Ground returns rise roughly one metre along the rear range.
        for x in [10.45,14.4,18.3,25.6,30.4,34.1] {
            let y=survey.height(west.point(x,0))-m.offset
            for e in [wing,yard] {
                let t=e.probe==wing.probe ? x:8.45-x
                light(e,t,0.044,1.07,y+0.8,min(2.74,y+2.22),3,3)
            }
        }
        for x in SixBells.doors {
            main.door(x,0.062,1.04,2.39,oak)
            light(main,x,0.121,0.79,1.03,2.12,2,3,true)
            f.box(x,0.078,1.28,0.164,2.44,2.51,white)
        }
        // Three shallow bows. Facet the glazing, sill and pelmet together.
        var walk=[SixBells.left]
        for x in SixBells.bows {
            let profile=[P(-0.87,0),P(-0.56,0.237),P(0,0.32),P(0.56,0.237),P(0.87,0)]
            walk+=profile.map{f.point(x+$0.x,$0.y)}
            for (a,c) in zip(profile,profile.dropFirst()) {
                let face=Front(m,f.point(x+a.x,a.y),f.u*(c.x-a.x)+f.n*(c.y-a.y))
                let e=Elevation(f:face,world:self,probe:x<4 ? left.probe:main.probe)
                let span=distance(a,c)
                face.box(span/2,0.015,span+0.03,0.092,0.73,0.89,oak)
                face.box(span/2,0.025,span+0.03,0.112,2.38,2.47,oak)
                light(e,span/2,0.014,span,0.89,2.38,1,3,true)
                for y in [0.85,2.41] {m.tri(f.pos(x,0,y),face.pos(0,0,y),face.pos(span,0,y),oak)}
            }
        }
        // Perimeter used for walking, including the projecting windows.
        wallPlans[b.id]=[b.points[0],b.points[1]]+walk.reversed()+Array(b.points.dropFirst(3))
        collect(.wood)
        f.box(2.365,0.074,4.37,0.142,2.76,3.49,ink)
        f.panel(2.365,0.15,4.24,2.82,3.43,0x16362f)
        f.sign("THE SIX BELLS",3.67,0.36,0.17,3.126,gold,2.365)
        for y in [2.83,3.42] {f.box(2.365,0.156,4.22,0.018,y-0.012,y+0.012,gold)}
        for x in [0.26,4.47] {f.box(x,0.156,0.024,0.018,2.82,3.43,gold)}
        // A second, narrow board hangs at right angles above the name.
        f.rod(f.pos(0.52,0,4.55),f.pos(0.52,0.81,4.55),0.019,ink)
        for z in [0.21,0.68] {f.rod(f.pos(0.52,z,4.55),f.pos(0.52,z,4.35),0.012,ink)}
        f.box(0.52,0.445,0.076,0.61,3.62,4.37,ink)
        for sign in [-1.0,1.0] {
            let face=Front(m,f.point(0.52,0.445),f.n*sign)
            face.panel(0,0.04,0.54,3.66,4.33,0x16362f)
            face.sign("SIX",0.37,0.13,0.052,4.17,white)
            face.sign("BELLS",0.44,0.12,0.052,4.02,white)
            face.rod(face.pos(-0.15,0.055,3.86),face.pos(0.15,0.055,3.86),0.012,gold)
        }
        // The small fittings angle down over the sign and the three sashes.
        for x in [2.38,7.77,12.76,16.0] {
            let y=SixBells.eave(x)-0.25
            f.rod(f.pos(x,0.05,y),f.pos(x,0.42,y),0.023,ink)
            f.box(x,0.42,0.33,0.23,y-0.088,y+0.045,ink)
            f.box(x,0.46,0.267,0.172,y-0.103,y-0.084,0xffdb94)
        }
        f.bellRack(SixBells.rack)
        for x in [0.07,4.66,13.68,w-0.05] {
            f.rod(f.pos(x,0.127,0.04),f.pos(x,0.127,x<4.68 ? 5.14:4.81),0.057,ink)
        }
        for x in [6.76,12.94] {f.coachLantern(x)}
        for x in SixBells.baskets {
            let upper=x==7.77 || x==16.0
            let y=upper ? 2.98:2.02
            let z=upper ? 0.62:0.465
            let hook=f.pos(x,z,y+0.54)
            f.box(x,0.052,0.064,0.12,y+0.30,y+0.64,ink)
            f.rod(f.pos(x,0.04,y+0.61),f.pos(x,z+0.035,y+0.61),0.017,ink)
            f.rod(f.pos(x,0.06,y+0.32),f.pos(x,z-0.06,y+0.61),0.013,ink)
            f.rod(f.pos(x,z,y+0.61),hook,0.012,ink)
            f.hangingBowl(hook,x,z,y)
            collect(.metal)
            f.petunias(at:f.pos(x,z,y),seed:UInt32(x*472),whiteFraction:0.125,stems:58)
            start=m.vert.count
        }
        // The sill troughs follow the curved windows. Keep the rim inside
        // the existing bow sill so the pavement stays clear for players.
        for x in SixBells.bows {
            for j in -1...1 {
                let t=Double(j), z=0.276-0.085*abs(t)
                f.box(x+t*0.423,z,0.447,0.232,0.684,0.878,0x46342a)
                f.box(x+t*0.423,z,0.456,0.25,0.847,0.897,oak)
            }
            collect(.wood)
            for i in -2...2 {
                let dx=Double(i)*0.263
                f.petunias(at:f.pos(x+dx,0.291-abs(dx)*0.17,0.903),
                            seed:UInt32(x*310)+UInt32(i+2),whiteFraction:0.16,stems:16,scale:0.64)
            }
            start=m.vert.count
        }
    }
}

private extension Front {
    func coachLantern(_ x:Double) {
        let iron=0x262625
        box(x,0.082,0.115,0.13,2.25,2.78,iron)
        rod(pos(x,0.07,2.5),pos(x,0.55,2.5),0.029,iron)
        rod(pos(x,0.08,2.29),pos(x,0.41,2.49),0.014,iron)
        func corner(_ i:Int,_ r:Double,_ h:Double)->V {
            pos(x+((i%4==0 || i%4==3) ? -r:r),0.55+(i%4<2 ? -r:r),h)
        }
        for i in 0..<4 {
            let a=corner(i,0.093,2.51), b=corner(i+1,0.093,2.51)
            let c=corner(i+1,0.155,2.895), d=corner(i,0.155,2.895)
            m.quad(a,b,c,d,i%2==0 ? 0xd5cba7:0xf4dfa3)
            rod(a,b,0.021,iron); rod(a,d,0.016,iron)
            let lip=corner(i,0.204,2.93), end=corner(i+1,0.204,2.93)
            m.quad(d,c,end,lip,iron)
            m.tri(lip,end,pos(x,0.55,3.085),iron)
            rod(lip,end,0.019,iron)
        }
        rod(pos(x,0.55,3.07),pos(x,0.55,3.16),0.029,iron)
    }

    /// Three, two and one. The bells hang along the normal to the wall,
    /// exposing their silhouettes to players approaching from either end.
    func bellRack(_ x:Double) {
        let iron=0x282728
        rod(pos(x,0,4.61),pos(x,1.72,4.61),0.047,iron,9)
        rod(pos(x,0,4.09),pos(x,0.82,4.61),0.036,iron)
        box(x,0.98,0.114,1.45,4.61,4.86,0x762d2c)
        for s in [-1.0,1.0] {
            Front(m,point(x,0.98),n*s).sign("FULLER’S",1.24,0.181,0.061,4.733,0xffdb94)
        }
        let profile=[P(0.022,0),P(0.107,-0.04),P(0.112,-0.13),P(0.131,-0.247),
                     P(0.176,-0.31),P(0.194,-0.328),P(0.191,-0.352),P(0.159,-0.341),P(0.08,-0.129)]
        let brass=[0xbd873b,0xf2c76a,0xd1a045,0xe9b953,0xffde80,0xa36c2e,0x8b5a26,0x654120]
        for row in 0...2 {
            let y=4.46-Double(row)*0.456
            for j in 0..<(3-row) {
                let z=0.98+0.462*(Double(j)-1+Double(row)/2)
                rod(pos(x,z,y),pos(x,z,y+0.162),0.025,iron)
                rod(pos(x,z,y-0.4),pos(x,z,y-0.074),0.031,0x68411c)
                rod(pos(x,z,y-0.404),pos(x,z,y-0.35),0.048,0xc9943d)
                for k in 0..<18 {
                    func pointOn(_ i:Int,_ t:Int)->V {
                        let p=profile[i], a=Double(t)*Double.pi/9
                        return pos(x+p.x*cos(a),z+p.x*sin(a),y+p.y)
                    }
                    for i in brass.indices {
                        m.quad(pointOn(i,k),pointOn(i+1,k),pointOn(i+1,k+1),pointOn(i,k+1),brass[i])
                    }
                }
            }
        }
    }
}

extension SixBells {
    static func check(_ world:World) throws {
        let b=world.town.buildings.first{$0.id==id}!, model=world.roofs[id]!
        let level=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))+world.survey.datum
        struct Profile:Encodable {let vertices:[V], faces:[Int], base:Double}
        let export=Profile(vertices:model.vertices,faces:model.faces,base:level+model.base)
        try JSONEncoder().encode(export).write(to:URL(fileURLWithPath:"build/bells-roof.json"))
        let y=world.survey.height(at(width/2,0))
        for (x,d,h) in [(7.6,crest(7.6),apex),(13.4,crest(13.4),apex),(15.54-0.121*24,24.0,6.56),(1.81,8.35,6.47)] {
            let p=at(x,-d)
            let strike=world.contact(v(p,y+12),v(p,y+1))!
            precondition(abs(strike.point.y-y-h-(d<4 ? 0.096:0))<0.025)
        }
        for x in bows {
            precondition(!world.clear(at(x,0.56)) && world.clear(at(x,0.9)))
            let hit=world.contact(v(at(x+0.24,1.4),y+1.57),v(at(x+0.24,-0.4),y+1.57))
            precondition(hit?.material == .glass)
        }
        for x in doors {
            let hit=world.contact(v(at(x,1.4),y+0.68),v(at(x,-0.4),y+0.68))
            precondition(hit?.material == .wood && world.clear(at(x,0.69)))
        }
        for i in 0...92 {precondition(world.clear(at(Double(i)*0.2,0.97)))}
        for x in SixBells.baskets {
            let upper=x==7.77 || x==16.0
            let level=y+(upper ? 2.90:1.94)
            let end=at(x,upper ? 0.62:0.465)
            precondition(world.contact(v(at(x,1.12),level),v(end,level))?.material == .metal)
            precondition(world.contact(v(at(x,1.12),level-0.27),v(end,level-0.27))==nil)
        }
        for row in 0...2 {
            for j in 0..<(3-row) {
                let z=0.98+0.462*(Double(j)-1+Double(row)/2), h=y+4.25-Double(row)*0.456
                let bell=world.contact(v(at(rack-0.6,z),h),v(at(rack+0.6,z),h))
                precondition(bell?.material == .metal)
            }
        }
        print("Verified Six Bells roof ranges, all six bells, bow windows, doors and frontage clearance")
    }
}

/// OpenMap Local generalises the neighbouring row and the pub into
/// one polygon. Keep the existing party wall and restore the missing end.
enum BellsRow {
    static let id=9100000045
    static let start=SixBells.right, end=SixBells.at(38.96,-0.43)
    static let u=normalize(end-start), n=P(-u.y,u.x), width=distance(start,end)
    static let divisions=[0.0,6.52,10.94,15.43,width]
    static func ridge(_ x:Double)->Double {1.76+0.049*x}
    static let apex=7.72
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let corner=town.buildings.first{$0.id==SixBells.id}!.points[0]
        let party=start+(corner-start)*(7.75/37.37)
        let plan=[start,end,SixBells.at(38.44,-9.04),party]
        precondition(roofs[id]==nil)
        let ground=survey.height(plan.reduce(P.zero,+)/4)
        let base=survey.height(SixBells.at(SixBells.width/2,0))-ground+2.88
        let flat=Roof(kind:"gable",base:base,vertices:plan.map{V($0.x,$0.y,0)},
                      faces:[0,1,2,0,2,3],edges:[0,1,1,2,2,3,3,0])
        func depth(_ p:V)->Double {dot(start-P(p.x,p.y),n)}
        func along(_ p:V)->Double {dot(P(p.x,p.y)-start,u)}
        let mesh=flat.sectioned([1.1,3.5,5.2,6.72,7.08,7.48],axis:depth)
            .sectioned([1.4,5.9,7.66,9.5,12.8,14.4,16.64,18.7],axis:along)
            .sectioned([0],axis:{depth($0)-ridge(along($0))})
        let lifted=mesh.vertices.map { p -> V in
            let d=depth(p), x=along(p), crest=ridge(x)
            let main=apex-abs(d-crest)*(d<crest ? (apex-5.12)/crest:1.02)
            // Two smaller returns and a shallow rear extension. Retain
            // the continuous mapped block where the scan sees low gaps.
            let flat=x<6 && x>1 ? 5.3:3.23
            let rear=max(flat,max(6.39-abs(x-7.66)*0.94,6.56-abs(x-16.64)*0.99))
            let h=d<crest ? main:max(main,3.23+(rear-3.23)*min(1,max(0,(7.48-d)/0.76)))
            return V(p.x,p.y,h-2.88)
        }
        roofs[id]=Roof(kind:"gable",base:base,vertices:lifted,faces:mesh.faces,edges:mesh.edges)
        town.buildings.append(Building(id:id,name:"",points:plan,height:apex))
    }

    static func check(_ world:World) throws {
        let b=world.town.buildings.first{$0.id==id}!, model=world.roofs[id]!
        let level=world.survey.height(b.points.reduce(P.zero,+)/4)+world.survey.datum
        struct Profile:Encodable {let points:[P], vertices:[V], faces:[Int], base:Double}
        let export=Profile(points:b.points,vertices:model.vertices,faces:model.faces,base:level+model.base)
        try JSONEncoder().encode(export).write(to:URL(fileURLWithPath:"build/bells-row.json"))
        // A rear gable must never break through the High Street eaves.
        let eaves=model.vertices.filter {abs(dot(start-P($0.x,$0.y),n))<0.001}
        precondition(eaves.count>=10 && eaves.allSatisfy {abs($0.z+2.88-5.12)<0.001})
        for j in 1...Int((width-0.3)/0.2) {
            let at=start+u*(0.2*Double(j))
            precondition(!world.clear(at-n*0.42) && world.clear(at+n*0.83))
        }
        let ground=world.survey.height(SixBells.at(SixBells.width/2,0))
        for (x,y,material) in [(0.95,1.1,SurfaceKind.wood),(5.10,1.36,.glass),(5.28,1.36,.wood)] {
            let at=start+u*x
            let hit=world.contact(v(at+n*1.6,ground+y),v(at-n,ground+y))
            precondition(hit?.material==material,"Terrace contact at \(x), expected \(material)")
        }
        for x in [2.4,8.6,13.2,17.1] {
            let p=start+u*x-n*ridge(x)
            let y=world.survey.height(SixBells.at(SixBells.width/2,0))
            let strike=world.contact(v(p,y+11),v(p,y+3))!
            precondition(abs(strike.point.y-y-apex)<0.12)
        }
        print("Checked the missing High Street terrace, ridge and pavement approaches")
    }
}

extension World {
    func bellsRow(_ b:Building,_ m:Batch,_ h:Double) {
        let w=BellsRow.width, brick=0xa96045, wood=0xf0e6d2, slate=0x493733, ground=m.offset
        let f=Front(m,BellsRow.start,BellsRow.u)
        let back=Front(m,b.points[2],b.points[3]-b.points[2])
        roofs[b.id]!.draw(m,h,slate,brick,customEaves:true)
        for (a,c) in edges(b.points) {m.wall(a,c,-1.1,h,brick)}
        m.offset=survey.height(SixBells.at(SixBells.width/2,0))
        defer {m.offset=ground}
        let e=Elevation(f:f,world:self,probe:residential.register(Front(m,f.point(10.6,0),f.u),3.12,"bells/row"))
        let rear=Elevation(f:back,world:self,probe:residential.register(Front(m,back.point(10.6,0),back.u),2,"bells/garden"))
        // Preserve the material of the two pane quads at the front of
        // each sash. The remaining triangles belong to the timber frame.
        func openings(_ first:Int,glass:Bool) {
            for j in stride(from:first,to:m.vert.count,by:3) {
                let kind:SurfaceKind=glass && j<first+12 ? .glass:.wood
                rowShell.append((V(m.vert[j].pos),V(m.vert[j+1].pos),V(m.vert[j+2].pos),kind))
            }
        }
        let paints=[0x3c5453,0x603432,0x263e50,0x425449]
        for (i,pair) in zip(BellsRow.divisions,BellsRow.divisions.dropFirst()).enumerated() {
            let (a,c)=pair, length=c-a
            let low=survey.height(f.point((a+c)/2,0))-m.offset
            f.box((a+c)/2,0.015,length,0.043,low-0.31,low+0.38,0x65443a)
            let left=i%2==0
            let door=left ? a+0.94:c-0.95
            let centre=left ? c-1.42:a+1.42
            let doorStart=m.vert.count
            e.door(door,0.063,0.94,2.32+low,paints[i])
            openings(doorStart,glass:false)
            f.box(door,0.126,1.31,0.37,2.41+low,2.53+low,wood)
            for s in [-1.0,1.0] {f.box(door+s*0.563,0.115,0.099,0.16,low,low+2.42,wood)}
            let windows=length>5.6 ? [centre,centre+(left ? -2.13:2.13)]:[centre]
            for x in windows+[door] {
                for j in 0...1 {
                    if j==0 && x==door {continue}
                    let lo=j==0 ? 0.79+low:3.06, hi=j==0 ? 2.38+low:4.61
                    let paneStart=m.vert.count
                    e.window(x,0.026,1.08,lo,hi,3,4,wood,wood)
                    f.box(x,0.099,1.13,0.086,(lo+hi)*0.5-0.034,(lo+hi)*0.5+0.034,wood)
                    openings(paneStart,glass:true)
                    for k in -4...4 {
                        let jx=x+Double(k)*0.134
                        f.box(jx,0.042,0.127,0.074,hi+0.04,hi+0.19-0.005*Double(k*k),k%2==0 ? 0xa6553c:0x96402b)
                    }
                }
            }
            let rearStart=m.vert.count
            rear.window(w-(a+c)/2,0.03,1.18,1.28,2.8,3,3,wood,wood)
            openings(rearStart,glass:true)
            let pipe=a+0.093
            f.rod(f.pos(pipe,0.115,low),f.pos(pipe,0.115,5.08),0.053,0x343338)
        }
        f.box(w/2,0.05,w,0.18,4.96,5.10,wood)
        f.rod(f.pos(0,0.172,5.04),f.pos(w,0.172,5.04),0.078,0x342e2b,9)
        f.rod(f.pos(-0.21,-BellsRow.ridge(-0.21),BellsRow.apex),f.pos(w-0.22,-BellsRow.ridge(w-0.22),BellsRow.apex),0.092,0x764939,9)
        for x in [0.59,6.53,15.46,19.65] {e.chimney(x,-BellsRow.ridge(x),6.7,8.23,2)}
    }
}
