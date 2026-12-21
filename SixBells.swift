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
    static let rack=11.91

    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let plan=town.buildings.first{$0.id==id}!.points
        precondition(plan[1]==right && plan[2]==left)
        let ground=survey.height(plan.reduce(P.zero,+)/Double(plan.count))
        let base=2.55+survey.height(at(width/2,0))-ground
        func x(_ p:V)->Double {dot(P(p.x,p.y)-left,u)}
        func d(_ p:V)->Double {dot(left-P(p.x,p.y),n)}
        // The long rear ridge runs obliquely to the street. Cut its
        // centreline into the surveyed footprint before lifting the mesh.
        let mesh=roofs[id]!.sectioned([1.98,4.68,4.72,10.8],axis:x)
            .sectioned([3.62,5.1,6.6,8.35,12.5,15],axis:d)
            .sectioned([13.15,16.37],axis:{x($0)+d($0)*0.118})
        let vertices=mesh.vertices.map { p -> V in
            let a=x(p), depth=d(p)
            let slope=a<4.7 ? 0.737:0.831
            let front=7.94-abs(depth-3.62)*(depth<3.62 ? slope:1.04)
            let lane=6.14-abs(a-1.98)*0.89
            let wing=6.38-abs(a+0.118*depth-16.37)*0.793
            let back=a<4.7 ? lane:wing
            let top=depth<5.09 ? front:max(2.84,max(front,back))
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
        for (a,c,top,slope) in [(0.0,4.7,5.272,0.737),(4.7,w,4.932,0.831)] {
            f.box((a+c)/2,0.068,c-a,0.16,top-0.18,top-0.06,oak)
            f.rod(f.pos(a,0.19,top-0.13),f.pos(c,0.19,top-0.13),0.072,ink,10)
            // Exposed tile lips follow the two pitches right up to the ridge.
            for j in 0..<32 {
                let d=Double(j)*0.118-0.16, y=top+d*slope+0.034
                let t=[0x724b3b,0x684338,0x7d5341,0x65443a,0x725046][j%5]
                m.quad(f.pos(a,-d,y),f.pos(c,-d,y),f.pos(c,-d,y-0.047),f.pos(a,-d,y-0.047),t)
                if j<2 {
                    m.quad(f.pos(a,-d,y),f.pos(c,-d,y),f.pos(c,-d-0.118,y+0.118*slope),f.pos(a,-d-0.118,y+0.118*slope),t)
                }
            }
        }
        f.rod(f.pos(-0.25,-3.62,7.94),f.pos(w-0.51,-3.62,7.94),0.101,tile,10)
        side.rod(side.pos(-3.63,0.053,7.94),side.pos(0.13,0.053,5.17),0.073,oak)
        side.rod(side.pos(-3.63,0.053,7.94),side.pos(-6.69,0.053,4.77),0.073,oak)
        main.chimney(17.68,-3.66,6.55,9.03,2)
        main.chimney(1.34,-5.24,5.5,8.21,2)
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
        for (x,y,w,h) in [(-3.68,1.26,1.42,1.14),(-3.68,3.5,1.32,1.17),(-3.68,5.81,0.88,1.04),(-7.74,1.6,0.71,0.86)] {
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
        f.sign("THE SIX BELLS",3.86,0.396,0.163,3.126,gold,2.365)
        f.bellRack(SixBells.rack)
        for x in [0.07,4.66,13.68,w-0.05] {
            f.rod(f.pos(x,0.127,0.04),f.pos(x,0.127,x<4.68 ? 5.14:4.81),0.057,ink)
        }
        for x in [6.76,12.94] {
            f.rod(f.pos(x,0,2.51),f.pos(x,0.6,2.51),0.029,ink)
            f.rod(f.pos(x,0.56,2.52),f.pos(x,0.56,2.94),0.137,0xeed6a3,4)
            f.rod(f.pos(x,0.56,2.94),f.pos(x,0.56,3.025),0.19,ink,4)
            for s in [-1.0,1.0] {f.rod(f.pos(x+s*0.115,0.56,2.52),f.pos(x+s*0.115,0.56,2.96),0.016,ink)}
        }
        collect(.metal)
        for x in [0.58,3.74,7.77,10.95,13.82,16.0] {
            let y=x==7.77 || x==16.0 ? 2.92:2.08
            f.rod(f.pos(x,0,y+0.48),f.pos(x,0.49,y+0.48),0.02,ink)
            for sign in [-1.0,1.0] {
                f.rod(f.pos(x,0.47,y+0.48),f.pos(x+sign*0.19,0.47,y),0.01,ink)
                f.flowers(x+sign*0.105,0.49,y,Int(x*14+sign))
            }
            f.rod(f.pos(x,0.46,y-0.15),f.pos(x,0.46,y),0.19,oak,10)
        }
    }
}

private extension Front {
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
        for (x,d,h) in [(7.6,3.62,7.94),(16.37-0.118*24,24.0,6.38)] {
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
    static let start=SixBells.right, end=SixBells.at(39.8,-1.8)
    static let u=normalize(end-start), n=P(-u.y,u.x), width=distance(start,end)
    static let divisions=[0.0,6.52,10.94,15.43,width]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let corner=town.buildings.first{$0.id==SixBells.id}!.points[0]
        let party=start+(corner-start)*(9.1/37.37)
        let plan=[start,end,SixBells.at(39.3,-10.4),party]
        precondition(roofs[id]==nil)
        let ground=survey.height(plan.reduce(P.zero,+)/4)
        let base=survey.height(SixBells.at(SixBells.width/2,0))-ground+2.88
        let flat=Roof(kind:"gable",base:base,vertices:plan.map{V($0.x,$0.y,0)},
                      faces:[0,1,2,0,2,3],edges:[0,1,1,2,2,3,3,0])
        func depth(_ p:V)->Double {dot(start-P(p.x,p.y),n)}
        let mesh=flat.sectioned([2.86,6.24,7.83],axis:depth)
        let lifted=mesh.vertices.map { p -> V in
            let d=depth(p)
            let h=max(3.23,7.55-abs(d-2.86)*(d<2.86 ? 0.851:0.785))
            return V(p.x,p.y,h-2.88)
        }
        roofs[id]=Roof(kind:"gable",base:base,vertices:lifted,faces:mesh.faces,edges:mesh.edges)
        town.buildings.append(Building(id:id,name:"",points:plan,height:7.55))
    }

    static func check(_ world:World) throws {
        let b=world.town.buildings.first{$0.id==id}!, model=world.roofs[id]!
        let level=world.survey.height(b.points.reduce(P.zero,+)/4)+world.survey.datum
        struct Profile:Encodable {let points:[P], vertices:[V], faces:[Int], base:Double}
        let export=Profile(points:b.points,vertices:model.vertices,faces:model.faces,base:level+model.base)
        try JSONEncoder().encode(export).write(to:URL(fileURLWithPath:"build/bells-row.json"))
        for j in 1...104 {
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
            let p=start+u*x-n*2.86
            let y=world.survey.height(SixBells.at(SixBells.width/2,0))
            let strike=world.contact(v(p,y+11),v(p,y+3))!
            precondition(abs(strike.point.y-y-7.55)<0.12)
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
        f.rod(f.pos(0,-2.86,7.552),f.pos(w,-2.86,7.552),0.092,0x764939,9)
        for x in [0.59,6.53,15.46,20.72] {e.chimney(x,-2.91,6.7,8.23,2)}
    }
}
