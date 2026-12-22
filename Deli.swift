import Cocoa
import simd

/// What’s Cooking at the corner of Cornmarket and Pump Lane.
/// Positive x runs along Cornmarket. Negative z goes down Pump Lane.
enum Deli {
    static let id=950078073, corner=P(59.89,68.68), end=P(65.45,74.48)
    static let u=normalize(end-corner), n=P(-u.y,u.x), width=distance(corner,end)
    static func at(_ x:Double,_ z:Double)->P {corner+x*u+z*n}
    static let entrance=at(0.82,-0.82), out=normalize(n-u)
    static func walkPlan(_ b:Building)->[P] {
        [end,at(1.34,0),at(1.34,-0.30),at(0.30,-1.34),at(0,-1.34)]+b.points.dropFirst(2)
    }
    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        let p=town.buildings.first{$0.id==id}!.points
        precondition(p[1]==corner && p[0]==end)
        func depth(_ v:V)->Double {dot(corner-P(v.x,v.y),n)}
        func across(_ v:V)->Double {dot(P(v.x,v.y)-corner,u)}
        var mesh=roofs[id]!.sectioned([2.55,5.62,5.8,6.41],axis:depth)
        mesh=mesh.sectioned([3.62,7.2],axis:across)
        let base=survey.height(at(4,0))-survey.height(p.reduce(P.zero,+)/Double(p.count))+2.54
        let vertices=mesh.vertices.map { v -> V in
            let d=depth(v), x=across(v)
            let rear=2.54+max(0,min(3.58,x-3.62))*0.39
            let main=min(7.60+d*0.87,9.82-(d-2.55)*0.96)
            let y=main+(rear-main)*max(0,min(1,(d-5.62)/0.18))
            return V(v.x,v.y,max(0,y-2.54))
        }
        roofs[id]=Roof(kind:"gable",base:base,vertices:vertices,faces:mesh.faces,edges:mesh.edges)
    }
}

extension World {
    func deli(_ b:Building,_ m:Batch,_ h:Double) {
        let model=roofs[b.id]!, points=model.positions(h,h)
        let f=Front(m,Deli.corner,Deli.u), lane=Front(m,Deli.corner,Deli.n)
        let cream=0xe9e5d9, brick=0x9e503d, white=0xeeeae0, iron=0x26252b
        let blue=0x202431, lime=0x93a22c, gold=0xe5d962
        var start=m.vert.count
        func collect(_ kind:SurfaceKind) {
            for j in stride(from:start,to:m.vert.count,by:3) {
                deliShell.append((V(m.vert[j].pos),V(m.vert[j+1].pos),V(m.vert[j+2].pos),kind))
            }
            start=m.vert.count
        }
        func depth(_ p:V)->Double {dot(Deli.corner-P(p.x,p.z),Deli.n)}
        for j in stride(from:0,to:model.faces.count,by:3) {
            let a=points[model.faces[j]], c=points[model.faces[j+1]], d=points[model.faces[j+2]]
            let z=depth((a+c+d)/3)
            m.tri(a,d,c,z<5.62 ? 0x514f57:z<5.80 ? brick:0x595657)
        }
        for j in stride(from:0,to:model.edges.count,by:2) {
            let a=points[model.edges[j]], c=points[model.edges[j+1]], p=(a+c)*0.5
            let x=dot(P(p.x,p.z)-Deli.corner,Deli.u), z=depth(p)
            let shop=z<0.01 || (x<0.1 && z<5.62)
            let bottom=shop ? h+0.38 : -0.5
            m.quad(V(a.x,bottom,a.z),V(c.x,bottom,c.z),c,a,shop ? cream:brick)
        }
        m.offset=survey.height(Deli.at(4,0))
        let sideView=residential.register(Front(m,lane.point(-2.87,0),lane.u),5.24,"street/950078073/2")
        let frontView=residential.register(Front(m,f.point(4,0),f.u),5.15,"street/950078073/1")
        let upper=Elevation(f:f,world:self,probe:frontView)
        let gable=Elevation(f:lane,world:self,probe:sideView)
        lane.box(-2.27,0.05,1.10,0.17,3.35,9.69,brick)
        lane.box(-2.27,-0.19,1.10,0.62,8.52,10.31,brick)
        lane.box(-2.27,-0.19,1.19,0.72,10.19,10.35,0x71473b)
        for x in [-2.57,-2.16] {lane.rod(lane.pos(x,-0.19,10.32),lane.pos(x,-0.19,10.83),0.137,0xa05e46,12)}
        f.box(4.01,0.076,8.10,0.25,7.42,7.59,cream)
        collect(.stone)
        for x in [-4.26,-0.92] {
            gable.window(x,0.055,0.96,4.14,5.52,2,2,iron,white)
            lane.box(x,0.132,1.08,0.19,4.01,4.11,iron)
        }
        for x in [1.73,5.94] {
            // Canted leaded bays project over the shop fascia.
            f.box(x,0.24,2.13,0.51,3.65,5.87,iron)
            for s in [-1.0,1] {
                upper.window(x+s*0.505,0.504,0.97,3.84,5.68,3,5,white,iron)
                let a=f.point(x+s*1.065,0.48), c=f.point(x+s*1.52,0)
                let cheek=Front(m,(a+c)/2,(c-a)*s)
                let e=Elevation(f:cheek,world:self,probe:frontView)
                cheek.box(0,-0.057,distance(a,c),0.107,3.65,5.87,iron)
                e.window(0,0.006,0.59,3.84,5.68,2,5,white,iron)
            }
            f.box(x,0.286,2.22,0.62,3.61,3.72,iron)
            f.box(x,0.286,2.26,0.62,5.82,5.96,iron)
            upper.window(x,0.064,1.37,6.21,7.24,3,2,iron,white)
        }
        collect(.wood)
        f.rod(f.pos(0,0.216,7.55),f.pos(8.06,0.216,7.55),0.078,iron,10)
        for x in [0.09,7.96] {f.rod(f.pos(x,0.09,0),f.pos(x,0.09,7.54),0.055,iron,10)}
        lane.rod(lane.pos(-5.54,0.123,0),lane.pos(-5.54,0.123,7.22),0.059,iron,10)
        collect(.metal)
        // The narrow pier stands outside both displays. Leave the two
        // paths round it open all the way to the diagonal doorstep.
        f.box(0.134,0.052,0.39,0.39,-0.31,2.77,white)
        f.box(0.134,0.052,0.432,0.434,2.69,2.785,white)
        f.box(0.134,0.052,0.409,0.409,0.07,0.219,0xd4cec1)
        collect(.stone)
        barrier(f.point(0.06,0.052),f.point(0.205,0.052),0.147)
        f.box(4.0,0,8.05,0.41,2.79,3.45,blue)
        lane.box(-2.79,0,5.65,0.41,2.79,3.45,blue)
        for (face,x,width) in [(f,3.89,8.29),(lane,-2.64,6.01)] {
            face.box(x,0.228,width,0.263,3.36,3.50,iron)
            face.box(x,0.317,width,0.103,3.44,3.55,0x3a3941)
            face.box(x,0.246,width,0.129,3.31,3.355,0x44434a)
            face.box(x,0.18,width,0.16,2.763,2.82,white)
        }
        let serif=NSFont(name:"Georgia-Bold",size:18)
        lane.sign("WHAT’S COOKING?",3.78,0.374,0.214,3.107,gold,-3.028,font:serif)
        f.sign("WHAT’S COOKING?",4.49,0.40,0.214,3.066,gold,3.94,font:serif)
        for (j,text) in ["DELI","CATERER","CAFE"].enumerated() {
            lane.sign(text,0.874,0.115,0.214,3.238-Double(j)*0.171,gold,-0.538,font:serif)
        }
        for y in [2.979,3.143] {lane.panel(-0.538,0.22,0.92,y,y+0.012,gold)}
        collect(.wood)
        let front=glazing.register(Front(m,f.point(3.2,0),f.u),1.58,"What's Cooking")
        let side=glazing.register(Front(m,lane.point(-2.94,0),lane.u),1.58,"Pump Lane")
        let door=Front(m,Deli.entrance-Deli.out*0.174,normalize(f.u+f.n))
        let entry=glazing.register(door,1.46,"Deli entrance",depth:0.79)
        func pane(_ face:Front,_ probe:Int,_ x:Double,_ span:Double,_ bottom:Double,_ top:Double) {
            glazing.pane(probe,face,x,span,bottom,top)
            let a=face.pos(x-span/2,0.174,bottom+m.offset), c=face.pos(x+span/2,0.174,bottom+m.offset)
            let d=c+V(0,top-bottom,0), e=a+V(0,top-bottom,0)
            deliShell += [(a,c,d,.glass),(a,d,e,.glass)]
        }
        func display(_ face:Front,_ probe:Int,_ jambs:[Double]) {
            let l=jambs.first!, r=jambs.last!, x=(l+r)/2, w=r-l
            face.box(x,0.015,w,0.296,-0.42,0.805,white)
            face.box(x,0.142,w+0.045,0.218,0.754,0.822,lime)
            face.box(x,0.158,w,0.132,0.82,0.897,white)
            face.box(x,0.143,w,0.166,2.678,2.83,white)
            for xx in jambs {face.box(xx,0.15,0.052,0.119,0.83,2.76,white)}
            for (a,b) in zip(jambs,jambs.dropFirst()) {
                pane(face,probe,(a+b)/2,b-a-0.037,0.875,2.70)
            }
        }
        display(lane,side,[-4.13,-3.22,-1.94,-1.34])
        display(f,front,[1.34,2.57,3.8,5.03])
        display(f,front,[5.32,6.55,7.78])
        // Short window returns frame the recessed entrance.
        display(Front(m,f.point(0,-1.514),f.u),front,[-0.165,0.30])
        display(Front(m,f.point(1.514,0),lane.u),side,[-0.30,0.165])
        for (x,w) in [(5.175,0.29),(7.91,0.27)] {f.box(x,0.033,w,0.34,-0.38,2.89,white)}
        lane.box(-4.33,0,0.38,0.364,-0.32,2.84,white)
        lane.box(-5.59,0,0.23,0.30,-0.32,2.88,cream)
        lane.box(-5.0,0.026,0.96,0.111,-0.23,2.76,0x818e1e)
        for x in [-5.47,-4.53] {lane.box(x,0.09,0.062,0.13,0.01,2.81,white)}
        lane.box(-5,0.116,0.92,0.11,2.31,2.408,white)
        lane.panel(-5,0.092,0.80,2.43,2.72,0x30372f)
        lane.sign("7",0.125,0.106,0.094,2.17,iron,-5)
        for i in 1...8 {lane.panel(-5.46+Double(i)*0.103,0.083,0.006,0.18,2.31,0x646e17)}
        lane.circle(-4.65,0.101,1.02,0.044,iron)
        lane.box(-1.812,0.18,1.01,0.052,0.404,0.648,white)
        lane.panel(-1.812,0.209,0.982,0.428,0.626,iron)
        lane.sign("PUMP LANE",0.89,0.144,0.219,0.531,white,-1.812)
        collect(.wood)
        for s in [-1.0,1] {
            door.box(s*0.605,0.086,0.27,0.238,0.12,2.826,white)
            door.box(s*0.431,0.123,0.085,0.134,0.23,2.763,lime)
        }
        door.box(0,0.12,0.91,0.13,0.16,0.89,0x819021)
        door.box(0,0.148,0.93,0.107,2.335,2.45,white)
        for y in [0.853,2.27,2.69] {door.box(0,0.149,0.91,0.089,y,y+0.069,lime)}
        pane(door,entry,0,0.804,0.874,2.711)
        for y in [1.254,1.96,2.575] {
            let rise=y>2.5 ? 0.102:0.307
            for s in [-1.0,1] {
                for t in [-1.0,1] {
                    door.rod(door.pos(0,0.193,y+s*rise),door.pos(t*0.326,0.193,y),0.021,lime)
                }
                door.rod(door.pos(s*0.326,0.193,y),door.pos(s*0.415,0.193,y),0.021,lime)
            }
        }
        door.box(0,0.197,0.031,0.031,1.551,1.664,lime)
        door.sign("6",0.078,0.089,0.211,2.38,iron)
        collect(.wood)
        door.box(0,0.195,0.302,0.045,0.71,0.793,iron)
        door.box(-0.399,0.226,0.034,0.063,1.028,1.265,iron)
        collect(.metal)
        let step=[f.point(-0.162,-1.34),f.point(0.30,-1.34),f.point(1.34,-0.30),f.point(1.34,0.162),f.point(0,0.162),f.point(-0.162,0)]
        for (a,c) in edges(step) {
            m.wall(a,c,-0.31,0.274,0x706860)
            m.tri(v(f.point(0.44,-0.44),0.274),v(a,0.274),v(c,0.274),0x926348)
        }
        for key in Set(step.map{PKey(floor($0/8))}) {
            porchFloors[key,default:[]].append((step,m.offset+0.274))
        }
        barrier(lane.point(-4.13,0.18),lane.point(-1.34,0.18),0.036)
        barrier(f.point(1.34,0.18),f.point(7.94,0.18),0.036)
        collect(.stone)

        f.deliAwning()
        collect(.metal)
        // The free-standing menu is set outside the space between the
        // corner pier and the two display returns.
        let board=Front(m,f.point(2.24,2.12),f.n+f.u*0.39)
        let floor=survey.height(board.origin)+streetRise(board.origin)-m.offset
        board.deliMenu(floor)
        barrier(board.point(-0.34,0),board.point(0.34,0),0.19)
        collect(.wood)
        f.deliInterior(lane)
    }
}

private extension Front {
    func deliMenu(_ y:Double) {
        let oak=0x44332b, chalk=0xeee7d9, slate=0x242631
        let lettering=NSFont(name:"ChalkboardSE-Regular",size:18)
        for side in [-1.0,1] {
            let face=Front(m,origin,u*side)
            face.box(0,0.084,0.77,0.04,y+0.245,y+1.462,slate)
            for x in [-0.393,0.393] {
                face.rod(face.pos(x,0.208,y-0.017),face.pos(x,0.04,y+1.47),0.033,oak,6)
            }
            for h in [0.26,1.47] {face.box(0,0.084,0.846,0.065,y+h-0.022,y+h+0.022,oak)}
            for (j,text) in ["NOW OPEN","BREAKFAST","WOOD ROASTED","ARTISAN COFFEE","CAKE","SANDWICHES","SALADS & SOUPS","DESSERTS"].enumerated() {
                let height=y+1.359-Double(j)*0.14
                face.sign(text,0.69,j==0 ? 0.121:0.101,0.108,height, j==4 ? 0xd7b366:chalk,0,font:lettering)
            }
            for h in [0.729,1.288] {face.panel(0,0.107,0.667,y+h,y+h+0.008,0xe2c487)}
        }
        rod(pos(-0.43,0,y+1.468),pos(0.43,0,y+1.468),0.027,0x8c8276)
    }

    func deliAwning() {
        let steel=0x8b8883, shade=0x252731
        for (l,r) in [(0.23,5.12),(5.23,7.91)] {
            let mid=(l+r)/2
            box(mid,0.273,r-l,0.182,2.638,2.771,0xb7b2aa)
            func edge(_ x:Double,_ t:Double)->V {pos(x,0.27+t*1.71,2.69-0.284*t-0.069*sin(t*Double.pi))}
            for j in 0..<12 {
                let t=Double(j)/12, s=Double(j+1)/12
                m.quad(edge(l,t),edge(r,t),edge(r,s),edge(l,s),shade)
            }
            box(mid,1.98,r-l,0.055,2.291,2.424,shade)
            rod(edge(l,1),edge(r,1),0.026,steel,10)
            for s in [-1.0,1] {
                let x=mid+s*((r-l)/2-0.09)
                let elbow=pos(x-s*0.52,1.06,2.38)
                rod(pos(x,0.17,2.62),elbow,0.035,steel)
                rod(elbow,edge(x,1),0.031,steel)
                rod(pos(x,1.978,2.33),pos(x,1.978,2.426),0.048,steel)
            }
        }
    }

    func deliInterior(_ lane:Front) {
        let oak=0xb48a60, tile=0xe7ded1, copper=0xad683b, dark=0x292527
        box(4,-2.81,8,5.63,2.779,2.95,tile)
        box(4,-2.81,8,5.63,0.04,0.197,0x72685b)
        box(4.01,-4.26,7.93,0.13,0.19,2.8,tile)
        box(7.85,-2,0.106,4.2,0.19,2.88,0x958273)
        for i in 0..<13 {panel(4,-4.182,7.88,0.21+Double(i)*0.20,0.216+Double(i)*0.20,0x97928a)}
        for j in 0..<19 {panel(0.35+Double(j)*0.40,-4.183,0.008,0.21,2.81,0xa29d94)}
        for (face,x,width,count) in [(lane,-2.82,2.42,22),(self,3.52,3.8,34)] {
            face.box(x,-1.066,width,0.69,0.20,1.37,oak)
            face.box(x,-1.066,width+0.07,0.78,1.318,1.402,0x775338)
            for j in 0..<count {
                let cx=x-width/2+(Double(j)+0.5)*width/Double(count)
                face.box(cx,-0.708,width/Double(count)-0.005,0.038,0.24,1.321,[0xc6946b,0xcfa778,0xb58561][j%3])
            }
            for s in [-1.0,0,1] {
                let cx=x+s*width*0.324
                face.rod(face.pos(cx,-0.88,2.18),face.pos(cx,-0.88,2.82),0.009,dark)
                for k in 0..<6 {
                    let y=2.094+Double(k)*0.021
                    face.rod(face.pos(cx,-0.88,y),face.pos(cx,-0.88,y+0.022),0.131-Double(k)*0.016,copper,14)
                }
                face.rod(face.pos(cx,-0.88,2.066),face.pos(cx,-0.88,2.094),0.111,0xffdb87,14)
                face.box(cx,-0.961,0.61,0.408,1.401,1.435,0xd3c5a5)
                for i in 0..<5 {
                    let xx=cx+Double(i-2)*0.102
                    face.rod(face.pos(xx,-1.086,1.468),face.pos(xx,-0.829,1.471),0.052,i%2==0 ? 0xb77236:0xd19b54,9)
                }
            }
        }
        for y in [1.01,1.46,1.91] {
            box(2.81,-3.96,4.27,0.404,y,y+0.055,0x815b44)
            for j in 0..<22 {
                let x=0.85+Double(j)*0.188, top=y+0.263+Double(j%4)*0.022
                rod(pos(x,-3.89,y+0.056),pos(x,-3.89,top),0.077,[0x704335,0x912f23,0x484929][j%3],8)
                rod(pos(x,-3.89,top),pos(x,-3.89,top+0.032),0.081,0x977041,8)
                panel(x,-3.805,0.112,y+0.10,y+0.212,tile)
            }
        }
        box(6.72,-1.34,1.81,0.93,0.20,1.31,oak)
        box(6.72,-1.34,1.97,1.01,1.31,1.38,dark)
        box(6.71,-1.37,1.21,0.64,1.38,1.94,0x484348)
        box(6.71,-1.03,1.09,0.087,1.51,1.76,0x171719)
        for x in [6.43,6.99] {
            circle(x,-1.031,1.864,0.067,0xd6c6ab)
            rod(pos(x,-0.95,1.77),pos(x+0.144,-0.784,1.714),0.027,0x29262a)
        }
    }
}

extension Deli {
    static func check(_ world:World) throws {
        let b=world.town.buildings.first{$0.id==id}!, model=world.roofs[id]!
        let floor=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))+world.survey.datum
        struct Profile:Encodable {let vertices:[V], faces:[Int], base:Double}
        let profile=Profile(vertices:model.vertices,faces:model.faces,base:floor+model.base)
        try JSONEncoder().encode(profile).write(to:URL(fileURLWithPath:"build/deli-roof.json"))
        let y=world.survey.height(at(4,0))
        var passed=true
        for (p,norm,h,kind) in [(at(-0.174,-2.67),-u,1.57,SurfaceKind.glass),
                                (at(2.15,0.174),n,1.42,.glass),(at(6.27,0.174),n,1.91,.glass),
                                (at(6.55,0.2095),n,1.91,.wood),
                                (at(-0.0815,-5.1),-u,1.23,.wood),(at(-0.061,0),-u,1.44,.stone),
                                (entrance,out,1.39,.glass),(entrance+out*0.0435,out,0.76,.metal)] {
            let hit=world.contact(v(p+norm*0.34,y+h),v(p-norm*0.36,y+h))!
            print("Pump Lane",kind,hit.material,distance(hit.point,v(p,y+h)))
            passed = passed && hit.material==kind && distance(hit.point,v(p,y+h))<0.005
        }
        for (x,z,top) in [(3.2,-2.55,9.82),(3.1,-7.2,2.54),(3.62,1.98,2.432)] {
            let p=at(x,z), hit=world.contact(v(p,y+13),v(p,y+1))!
            print("Deli heights",x,z,hit.point.y-y)
            passed = passed && abs(hit.point.y-y-top)<0.031
        }
        precondition(!world.clear(corner) && !world.clear(entrance))
        let board=at(2.24,2.12), direction=normalize(n*0.39-u)
        let target=world.survey.point(board,1.0)
        let menu=world.contact(target+v(direction,0),target)!
        precondition(!world.clear(board) && menu.material == .wood && abs(distance(menu.point,target)-0.104)<0.003)
        for i in 0...40 {precondition(world.clear(at(Double(i)*0.2,1.0)))}
        for i in 0...48 {
            let p=at(-1.22,1.6-Double(i)*0.25)
            if !world.clear(p) {print("Lane blocked",i,p)}
            passed = passed && world.clear(p)
        }
        for s in [-1.0,1] {
            for j in 0...12 {
                let a=entrance+out*0.43, b=s<0 ? at(0.21,-0.79):at(0.79,-0.21)
                let c=s<0 ? at(-1.22,-0.79):at(0.79,1.22)
                let p=j<4 ? a+(b-a)*Double(j)/4:b+(c-b)*Double(j-4)/8
                if !world.clear(p) {print("Porch blocked",s,j,p)}
                passed = passed && world.clear(p)
            }
        }
        precondition(passed)
    }
}
