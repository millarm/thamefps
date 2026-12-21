import Foundation
import simd

/// Two rows on the west side of Corbetts Way. In both local frames
/// station increases towards the south and depth towards the gardens.
enum Corbetts {
    static let first=9500000900
    struct Frame {
        let o,u:P
        var n:P {P(-u.y,u.x)}
        func at(_ x:Double,_ d:Double)->P {o+x*u+d*n}
    }
    static let south=Frame(o:P(-76.46306748,500.81720581),u:normalize(P(-0.3838216,0.92340727)))
    static let north=Frame(o:P(-94.23549866,443.39497079),u:normalize(P(-0.38618559,0.9224211)))
    struct Row {
        let frame:Frame
        let lo,hi,front,back,eave,peak:Double
        let doors,lights:[Double]
        var plan:[P] {
            let at=frame.at
            return [at(lo,front),at(lo,back),at(hi,back),at(hi,front)]
        }
        var roof:Roof {
            let d=(front+back)/2
            let at=frame.at
            if front != -0.94 {
                return CrossKeys.Range(at(lo,d),at(hi,d),back-front,eave,peak).roof
            }
            // One watertight roof over the projecting pair. The two
            // valleys meet the main ridge directly behind the gable.
            let pts=[at(lo,front),at(17.56,front),at(20.385,front),at(23.21,front),at(hi,front),
                     at(hi,d),at(hi,back),at(lo,back),at(lo,d),at(20.385,d)]
            let verts=pts.enumerated().map {j,p in V(p.x,p.y,[2,5,8,9].contains(j) ? peak-eave:0)}
            return Roof(kind:"gable",base:eave,vertices:verts,
                        faces:[0,1,9,0,9,8,1,2,9,2,3,9,3,4,5,3,5,9,8,5,6,8,6,7],
                        edges:(0..<9).flatMap{[$0,($0+1)%9]})
        }
    }
    static let rows=[
        Row(frame:south,lo:0.06,hi:15.3,front:0.09,back:9.99,eave:6.48,peak:10.49,
            doors:[3.92,6.21,14.01],lights:[1.71,8.85,11.51]),
        Row(frame:south,lo:15.3,hi:25.19,front:-0.94,back:9.02,eave:6.42,peak:10.44,
            doors:[16.58,24.13],lights:[18.64,22.02]),
        Row(frame:north,lo:0.07,hi:13.69,front:-8.48,back:-0.05,eave:5.54,peak:9.27,
            doors:[3.61,5.63,12.56],lights:[1.62,7.61,10.48])]
    static let trees=[(6.11,-5.22,7.25,1.98),(14.26,-5.16,5.38,1.46),(20.36,-4.17,4.36,1.06)]
    static let stems=Set(trees.map{south.at($0.0,$0.1)})
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        for (i,r) in rows.enumerated() {
            town.buildings.append(Building(id:first+i,name:"Corbetts Way",points:r.plan,height:r.eave))
            roofs[first+i]=r.roof
        }
        // Replace the coarse crown in the second garage approach. Keep
        // the adjacent off-plot tree and the surveyed rear gardens.
        let j=survey.trees.firstIndex{distance(P($0.x,$0.y),south.at(8.17,-4.54))<0.08}!
        for (k,t) in trees.enumerated() {
            let p=south.at(t.0,t.1),tree=V(p.x,p.y,t.2)
            if k==0 {survey.trees[j]=tree;survey.radii[j]=t.3;survey.crowns[j]=[]}
            else {survey.trees.append(tree);survey.radii.append(t.3);survey.crowns.append([])}
        }
    }
    static var beds:[World.Verge] {
        var beds=[World.Verge]()
        for x in [0.85,1.7,2.52,6.69,7.53,8.37,9.34,10.22,11.09,13.48] {
            let p=north.at(x,-9.41)
            beds.append(World.Verge([p.x,p.y,0.81+0.22*sin(x),0.435,north.u.x,north.u.y]))
        }
        return beds
    }
    static func check(_ world:World)throws {
        var problems=[String]()
        func checkPoint(_ ok:Bool,_ name:String) {if !ok {problems.append(name)}}
        var plans=[[P]](),triangles=[[[V]]]()
        for (i,r) in rows.enumerated() {
            let b=world.town.buildings.first{$0.id==first+i}!,roof=world.roofs[b.id]!
            plans.append(b.points)
            let centre=b.points.reduce(.zero,+)/4,floor=world.survey.height(centre)
            let pts=roof.positions(roof.base,roof.base+floor)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{k in (k...k+2).map{pts[roof.faces[$0]]}})
            let peak=world.contact(v(centre,floor+15),v(centre,floor+1))
            checkPoint(abs((peak?.point.y ?? -100)-floor-r.peak)<0.14,"Corbetts ridge \(i)")
            func test(_ x:Double,_ y:Double,_ kind:SurfaceKind) {
                let p=r.frame.at(x,r.front),a=v(p-r.frame.n*1.41,floor+y)
                let material=world.contact(a,v(p+r.frame.n*0.56,floor+y))?.material
                checkPoint(material==kind,"Corbetts opening \(x) \(y) \(String(describing:material))")
                checkPoint(!world.clear(p) && world.clear(p-r.frame.n*1.41),"approach \(i) \(x)")
            }
            for x in r.doors {test(x,1.28,.wood)}
            for x in r.lights {
                if i<2 {test(x,1.17,.metal)}
                test(x,i==2 ? 3.89:4.39,.glass)
            }
        }
        for j in 0...260 {
            let x=Double(j)*0.1
            if x<24 {checkPoint(world.clear(south.at(x,-6.85+x*0.018)),"South pavement \(j)")}
            if x<14 {
                checkPoint(world.clear(north.at(x,-12.05)),"North pavement \(j)")
                checkPoint(world.clear(south.at(25.78,x-4)),"Side pavement \(j)")
            }
        }
        for t in trees {checkPoint(!world.clear(south.at(t.0,t.1)),"trunk \(t.0)")}
        try JSONEncoder().encode(plans).write(to:URL(fileURLWithPath:"build/corbetts-plans.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/corbetts-roofs.json"))
        if !problems.isEmpty {print("Corbetts issues",problems);preconditionFailure("Corbetts checks")}
        print("Verified three Corbetts ridges, eight entries, five shutters, eight panes, three trees and 520 pavement samples")
    }
}

extension World {
    func corbettsGround() {
        let s=Corbetts.south.at,n=Corbetts.north.at
        func path(_ a:Double,_ b:Double,_ d:Double,_ e:Double,_ f:Double,_ tint:Int) {
            stoneApron(s(a,d),s(a,e),s(b,e),s(b,f),tint)
        }
        for (lo,hi) in [(0.06,15.3),(15.3,24.64)] {
            let marks=lo<1 ? [lo,3.15,7.16,13.19,hi]:[lo,17.29,19.96,20.86,23.41,hi]
            for j in 0..<(marks.count-1) {
                let a=marks[j],b=marks[j+1]
                let paving=(lo<1 ? j%2==1:j%2==0)
                path(a,b,-6.29+a*0.023,lo<1 ? 0.1:-0.93,-6.29+b*0.023,paving ? 0xb9a687:0x615e5b)
            }
        }
        for t in Corbetts.trees {
            let x=t.0,d=t.1
            let a=s(x-0.44,d-0.43),b=s(x-0.44,d+0.43),c=s(x+0.44,d+0.43),e=s(x+0.44,d-0.43)
            surface([a,b,c],0.149,0x766050)
            surface([a,c,e],0.149,0x766050)
        }
        for x in Corbetts.rows[2].doors {
            stoneApron(n(x-0.61,-11.38),n(x-0.61,-8.46),n(x+0.61,-8.46),n(x+0.61,-11.38),0xa69783)
        }
        for r in Corbetts.rows {
            let at=r.frame.at
            stoneApron(at(r.lo,r.back),at(r.lo,r.back+1.62),at(r.hi,r.back+1.62),at(r.hi,r.back),0xa79983)
            // Individual garden returns stop short of the rear access.
            for x in [r.lo]+(r.hi==15.3 ? [5.14,10.23]:(r.hi>20 ? [20.39,25.11]:[4.62,9.15,13.65])) {
                let end=r.hi>20 ? 15.18:(r.hi==15.3 ? 17.92:6.37)
                let count=Int(ceil((end-r.back)/1.82))
                let pitch=(end-r.back)/Double(count)
                barrier(at(x,r.back),at(x,end),0.066)
                for j in 0..<count {
                    parkMesh(at(x,r.back+pitch*(Double(j)+0.5)),r.frame.n,material:.wood) {q in
                        q.box(0,0,pitch,0.079,-0.23,1.68,0x76513a)
                        q.box(-pitch/2,0,0.119,0.122,-0.2,1.795,0x534032)
                        for y in [0.27,1.46,1.68] {q.box(0,0,pitch,0.104,y,y+0.067,0x886047)}
                    }
                }
            }
        }
    }

    func corbetts(_ b:Building,_ m:Batch) {
        let i=b.id-Corbetts.first,r=Corbetts.rows[i],at=r.frame.at
        let wall=[0xa65440,0x9b4832,0xb06548][i],white=0xefe9dc,black=0x28272a
        let tile=[0x554844,0x635049,0x65564b,0x594e48,0x61504a,0x614f46]
        let roof=r.roof,h=r.eave
        func part(_ start:Int,_ kind:SurfaceKind) {corbettsParts.append(CornerPart(m,start,kind))}
        roof.draw(m,h,tile[1],wall)
        tileCourses(m,roof,tile)
        for (a,c) in edges(b.points) {
            m.wall(a,c,-0.74,h,wall)
            let q=Front(m,(a+c)/2,c-a),w=distance(a,c)
            q.box(0,0.015,w,0.039,-0.62,0.267,0x754632)
        }
        let d=(r.front+r.back)/2
        let street=Front(m,at(0,r.front),-r.frame.u)
        if i==1 {
            let stack=Front(m,at(15.71,d),r.frame.u)
            stack.box(0,0,0.53,0.68,r.peak-0.72,r.peak+0.637,wall)
            stack.box(0,0,0.62,0.77,r.peak+0.58,r.peak+0.692,0x824735)
            stack.box(0,0,0.242,0.26,r.peak+0.692,r.peak+0.871,0xd18c52)
            stack.box(0,0,0.29,0.308,r.peak+0.87,r.peak+0.937,0xb27645)
        }
        street.rod(v(at(r.lo,d),r.peak),v(at(r.hi,d),r.peak),0.087,tile[2])
        func gutter(_ a:Double,_ b:Double,_ d:Double,_ side:Double) {
            let q=Front(m,at((a+b)/2,d),r.frame.u*side),w=b-a
            q.box(0,0.074,w,0.153,h-0.166,h-0.042,black)
            q.rod(q.pos(-w/2,0.16,h-0.028),q.pos(w/2,0.16,h-0.028),0.071,black)
            for x in [-w/2+0.128,w/2-0.128] {q.rod(q.pos(x,0.092,0),q.pos(x,0.092,h-0.067),0.048,black)}
        }
        gutter(r.lo,r.hi,r.back,1)
        if i==1 {
            gutter(r.lo,17.56,r.front,-1);gutter(23.21,r.hi,r.front,-1)
            for x in [17.56,23.21] {
                street.rod(street.pos(-x,0.128,h-0.05),street.pos(-20.385,0.128,r.peak),0.131,white)
                street.rod(street.pos(-x,0.126,h+0.11),street.pos(-20.385,0.126,r.peak+0.16),0.065,tile[0])
            }
            street.box(-20.385,0.061,0.296,0.074,8.856,9.326,0xd1af7b)
        } else {gutter(r.lo,r.hi,r.front,-1)}
        func face(_ x:Double,_ back:Bool,_ key:String)->Elevation {
            let q=Front(m,at(x,back ? r.back:r.front),back ? r.frame.u : -r.frame.u)
            let idx=residential.register(q,3.34,"corbetts/\(i)/"+key,depth:0.91)
            return Elevation(f:q,world:self,probe:idx)
        }
        func glass(_ e:Elevation,_ x:Double,_ w:Double,_ y:Double,_ top:Double,_ cols:Int,_ z:Double=0.081) {
            let q=e.f
            e.window(x,z,w,y,top,cols,1,white)
            q.box(x,z+0.063,w+0.16,0.191,y-0.108,y-0.044,0xe4d5ba)
            if y<5 {
                for j in -5...5 {
                    let t=Double(j)/5
                    q.box(x+t*w*0.526,z-0.052,w*0.1,0.089,top+0.038,top+0.229-t*t*0.073,0xc18961)
                }
                q.panel(x,z+0.061,w,top-0.218,top-0.196,white)
            }
            corbettsParts.append(CornerPart(glassFrom:v(q.point(x-w/2,z+0.085),m.offset+y),
                to:v(q.point(x+w/2,z+0.085),m.offset+y),height:top-y))
        }
        func dormer(_ e:Elevation,_ x:Double) {
            let q=e.f,start=m.vert.count,base=h+0.03,top=base+1.299
            q.box(x,-0.686,1.19,1.69,base-0.112,top,0x675e58)
            m.tri(q.pos(x-0.61,0.178,top),q.pos(x+0.61,0.178,top),q.pos(x,0.178,top+0.619),0xb9b4a1)
            for side in [-1.0,1.0] {
                let rim=x+0.732*side
                q.rod(q.pos(rim,0.329,top-0.016),q.pos(x,0.329,top+0.698),0.085,white)
                for k in 0..<14 {
                    let z=0.428-Double(k)*0.203
                    m.quad(q.pos(rim,z,top+0.073),q.pos(x,z,top+0.812),
                           q.pos(x,z-0.205,top+0.812),q.pos(rim,z-0.205,top+0.073),tile[k%6])
                }
            }
            part(start,.stone)
            glass(e,x,0.963,base,top-0.067,2,0.182)
        }
        for (j,door) in r.doors.enumerated() {
            let light=r.lights[j],mid=(light+door)/2
            let e=face(mid,false,"front-\(j)"),q=e.f,x=mid-door,w=mid-light
            var start=m.vert.count
            e.door(x,0.091,0.948,2.37,0x252329)
            q.box(x,0.134,1.106,0.057,2.399,2.482,white)
            for s in [-1.0,1.0] {
                q.box(x+s*0.524,0.139,0.059,0.061,0.089,2.461,white)
                q.rod(q.pos(x+s*0.641,0.128,2.112),q.pos(x+s*0.641,0.677,2.538),0.046,0xe2d5b9)
            }
            q.box(x,0.724,1.59,0.086,2.487,2.602,white)
            for k in 0..<5 {
                let a=Double(k)*0.163,y=2.605+a*0.724
                m.quad(q.pos(x-0.81,0.811-a,y),q.pos(x+0.81,0.811-a,y),
                       q.pos(x+0.81,0.634-a,y+0.105),q.pos(x-0.81,0.634-a,y+0.105),tile[k])
            }
            part(start,.wood)
            let side=x<0 ? -1.0:1.0
            q.box(x+side*0.68,0.158,0.146,0.132,1.774,2.087,black)
            q.box(x+side*0.68,0.164,0.133,0.146,1.813,2.029,0xe8c98a)
            if i<2 {
                start=m.vert.count
                q.box(w,0.041,2.522,0.105,-0.28,2.411,0x1e1e21)
                q.box(w,0.065,2.59,0.149,2.411,2.59,0xb97861)
                if i==1 && j==0 {
                    for k in 0..<18 {
                        let y=0.095+Double(k)*0.125
                        q.box(w,0.091,2.426,0.031,y,y+0.116,0x373738)
                    }
                } else {
                    for k in -13...13 {
                        q.box(w+Double(k)*0.09,0.091,0.084,0.031,0.095,2.331,k%3==0 ? 0x38353a:0x302f34)
                    }
                }
                q.box(w,0.127,0.18,0.068,1.189,1.239,0x171719)
                part(start,.metal)
                glass(e,w,0.98,3.92,5.137,2)
                glass(e,x,0.756,3.92,5.137,2)
            } else {
                glass(e,w,1.407,0.873,2.165,3)
                glass(e,w,1.043,3.346,4.603,2)
                glass(e,x,0.784,3.346,4.603,2)
            }
            if i==1 {glass(e,mid-[19.52,21.16][j],0.887,6.317,7.551,2)}
            else {dormer(e,w)}
            let rear=face(mid,true,"back-\(j)"),g=rear.f
            glass(rear,0,1.91,0.241,2.378,2)
            glass(rear,0,1.88,i==2 ? 3.39:3.021,i==2 ? 4.613:5.218,2)
            if i<2 {
                start=m.vert.count
                g.box(0,0.638,3.213,1.365,2.761,2.983,0x4c433c)
                for k in -12...12 {g.box(Double(k)*0.128,1.311,0.028,0.029,2.953,3.963,black)}
                g.box(0,1.311,3.174,0.076,3.943,4.008,black)
                for s in [-1.0,1.0] {
                    g.box(1.54*s,0.671,0.062,1.289,3.941,4.008,black)
                    for k in 0..<10 {g.box(1.54*s,Double(k)*0.135,0.028,0.029,2.953,3.962,black)}
                }
                part(start,.metal)
                dormer(rear,0)
            }
        }
        if i<2 {
            let slope=(r.peak-h)/(d-r.front)
            for x in (i==0 ? [4.78,13.71]:[16.48,24.28]) {
                let start=m.vert.count
                func solar(_ w:Double,_ low:Double,_ high:Double,_ lift:Double,_ tint:Int) {
                    func p(_ dx:Double,_ a:Double)->V {v(at(x+dx,r.front+a),h+a*slope+lift)}
                    m.quad(p(-w,low),p(-w,high),p(w,high),p(w,low),tint)
                }
                solar(0.621,1.31,2.667,0.091,0x302d2e)
                solar(0.56,1.37,2.601,0.112,0x425770)
                solar(0.495,0.37,1.138,0.08,0x392f2e)
                solar(0.448,0.419,1.092,0.105,0x738b99)
                part(start,.metal)
            }
        }
    }
}
