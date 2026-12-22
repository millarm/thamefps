import Cocoa
import SceneKit
import simd

/// Two plots share the eaves and ridge of No. 9. Use one vertical datum
/// and section both roof meshes at the same offsets from the street.
enum BookRow {
    static let sun=950078072, books=950078071, coral=950078068
    static let ids=[sun,books,coral]
    static let origin=P(67.72,76.84), corner=P(74.16,83.57)
    static let u=normalize(corner-origin), n=P(-u.y,u.x)
    static func at(_ x:Double,_ z:Double)->P {origin+u*x+n*z}
    static func floor(_ b:Building,_ survey:Survey)->Double {
        survey.height(b.id==coral ? (b.points[0]+b.points[1])/2:at(4,0))
    }
    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        for id in ids {
            let b=town.buildings.first{$0.id==id}!, p=b.points
            let local=id==coral, base=local ? 5.18:2.48
            let left=local ? corner:origin, axis=local ? normalize(p[0]-corner):u
            let normal=P(-axis.y,axis.x)
            func depth(_ v:V)->Double {dot(left-P(v.x,v.y),normal)}
            func across(_ v:V)->Double {dot(P(v.x,v.y)-left,axis)}
            let cuts=local ? [2.41]:[2.62,4.14,5.29,5.53,7.17,7.98,8.16,9.12,9.53]
            var mesh=roofs[id]!.sectioned(cuts,axis:depth)
            if !local {mesh=mesh.sectioned([1.66,3.48,5.03],axis:across)}
            let vertices=mesh.vertices.map { v -> V in
                let d=depth(v), x=across(v)
                let height:Double
                if local {
                    height=min(5.74+d*0.78,7.62-(d-2.41)*0.615)
                } else {
                    let street=min(5.81+d*1.10,8.69-(d-2.62)*0.94)
                    let rear:Double
                    if id==sun {
                        let cross=7.28-abs(d-7.17)*0.78
                        let tail=2.79+max(0,9.53-d)*5.45
                        rear=min(cross,tail)
                    } else {
                        let cross=8.33-abs(x-3.48)*1.28
                        let annex=6.04-max(0,d-6.1)*0.25
                        rear=d>8.05 ? 2.94:max(cross,annex)
                    }
                    height=street+(rear-street)*max(0,min(1,(d-5.29)/0.24))
                }
                return V(v.x,v.y,max(0,height-base))
            }
            let y=floor(b,survey)-survey.height(p.reduce(P.zero,+)/Double(p.count))
            roofs[id]=Roof(kind:"gable",base:y+base,vertices:vertices,faces:mesh.faces,edges:mesh.edges)
        }
    }

    static func entry(_ id:Int)->(Double,Double,Double) {
        id==books ? (4.83,0.93,0.92):(7.48,0.91,0.72)
    }
    static func recess(_ b:Building)->[P] {
        let (x,w,d)=entry(b.id), a=b.points[1], t=normalize(b.points[0]-a)
        let normal=P(-t.y,t.x)
        func p(_ s:Double,_ z:Double)->P {a+t*(x+s*w)+normal*z}
        return [b.points[0],p(1,0),p(1,-d),p(-1,-d),p(-1,0)]+b.points.dropFirst()
    }
}

extension World {
    func bookRow(_ b:Building,_ m:Batch,_ h:Double) {
        let id=b.id, takeaway=id==BookRow.sun, shop=id==BookRow.books
        let a=b.points[takeaway ? 5:1], c=b.points[takeaway ? 4:0], w=distance(a,c)
        let f=Front(m,a,c-a), view=Front(m,(a+c)/2,f.u)
        let roof=roofs[id]!, pts=roof.positions(h,h)
        let white=0xeeeae0, cream=0xe6dcc6, brick=0x9e503d, iron=0x27272c
        let green=0x327939, gold=0xe0b045, blue=0x1d3072
        let baseY=BookRow.floor(b,survey)
        let limit=takeaway || shop ? 3.32:3.04
        var shell=[(V,V,V,SurfaceKind)]()
        var start=m.vert.count
        func collect(_ kind:SurfaceKind) {
            for j in stride(from:start,to:m.vert.count,by:3) {
                shell.append((V(m.vert[j].pos),V(m.vert[j+1].pos),V(m.vert[j+2].pos),kind))
            }
            start=m.vert.count
        }
        func surface(_ face:Front,_ x:Double,_ width:Double,_ z:Double,_ lo:Double,_ hi:Double) {
            let l=face.pos(x-width/2,z,baseY+lo), r=face.pos(x+width/2,z,baseY+lo)
            let v=V(0,hi-lo,0)
            shell += [(l,r,r+v,.glass),(l,r+v,l+v,.glass)]
        }
        func depth(_ v:V)->Double {dot(a-P(v.x,v.z),f.n)}
        for j in stride(from:0,to:roof.faces.count,by:3) {
            let p=pts[roof.faces[j]], q=pts[roof.faces[j+1]], r=pts[roof.faces[j+2]]
            let back=depth((p+q+r)/3)
            m.tri(p,r,q,back>8.06 ? 0x585559:0x854d3d)
        }
        for j in stride(from:0,to:roof.edges.count,by:2) {
            let p=pts[roof.edges[j]], q=pts[roof.edges[j+1]]
            if abs(depth(p))<0.001 && abs(depth(q))<0.001 {continue}
            m.quad(V(p.x,-0.51,p.z),V(q.x,-0.51,q.z),q,p,brick)
        }
        m.offset=baseY
        let upper=residential.register(view,4.26,"street/\(id)/\(takeaway ? 5:1)")
        let e=Elevation(f:f,world:self,probe:upper)
        let probe=glazing.register(view,1.58,b.name)
        func glass(_ face:Front,_ x:Double,_ span:Double,_ lo:Double,_ hi:Double) {
            glazing.pane(probe,face,x,span,lo,hi,lowGlare:shop)
            surface(face,x,span,0.174,lo,hi)
        }
        func sash(_ x:Double,_ bottom:Double,_ top:Double,_ z:Double,_ width:Double,_ cols:Int,_ rows:Int) {
            e.window(x,z,width,bottom,top,cols,rows,white,white)
            surface(f,x,width-0.15,z+0.022,bottom+0.02,top-0.05)
        }

        if takeaway || shop {
            f.panel(w/2,0,w,limit,takeaway ? 5.83:5.81,0xeee9df)
            f.box(w/2,0.05,w,0.221,5.657,5.789,cream)
            let teeth=Int((w/0.165).rounded())
            for j in 0..<teeth {
                f.box((Double(j)+0.5)*w/Double(teeth),0.073,0.093,0.13,5.558,5.67,white)
            }
            if takeaway {
                f.box(0.46,-2.62,0.93,0.62,7.82,9.58,brick)
                for y in [9.28,9.48] {f.box(0.46,-2.62,1.04,0.73,y,y+0.094,0x854d3d)}
                for x in [0.164,0.46,0.756] {
                    f.rod(f.pos(x,-2.62,9.56),f.pos(x,-2.62,9.93),0.107,0xa46e52,10)
                    f.rod(f.pos(x,-2.62,9.88),f.pos(x,-2.62,9.97),0.13,0x87523b,10)
                }
            }
            collect(.stone)
            for x in (takeaway ? [2.15]:[1.91,5.10,7.54]) {
                sash(x,3.67,5.23,0.043,1.13,4,4)
                f.box(x,0.087,1.34,0.19,3.575,3.658,white)
            }
            for x in (takeaway ? []:[0.78,3.40,7.08]) {
                // Three flat-roofed dormers break the same tile pitch.
                f.box(x,-1.03,1.33,1.54,6.029,7.196,cream)
                f.box(x,-1.014,1.46,1.75,7.19,7.26,iron)
                f.box(x,-0.184,1.41,0.117,7.113,7.193,white)
                sash(x,6.118,7.062,-0.235,1.047,3,2)
            }
            collect(.wood)
            f.rod(f.pos(0,0.158,5.78),f.pos(w,0.158,5.78),0.068,iron,10)
            let x=takeaway ? 0.083:w-0.087
            f.rod(f.pos(x,0.146,0.09),f.pos(x,0.146,5.78),0.052,iron,10)
            for y in [0.59,2.4,3.55,5.29] {f.box(x,0.107,0.127,0.143,y,y+0.05,iron)}
            collect(.metal)
            let paint=takeaway ? gold:white
            f.box(w/2,0.091,w,0.264,2.867,3.465,paint)
            f.box(w/2,0.195,w,0.263,3.403,3.502,cream)
            f.box(w/2,0.179,w,0.186,2.84,2.913,paint)
            for x in [0.157,w-0.157] {
                f.box(x,0.11,0.29,0.23,-0.35,3.398,paint)
                f.bracket(x,2.856,paint)
            }
            if takeaway {
                f.sign("THE SUN",2.32,0.304,0.236,3.219,0x7d2821,w/2,font:NSFont(name:"Georgia-Bold",size:18))
                f.sign("CHINESE TAKEAWAY",1.94,0.108,0.237,2.986,0x682720,w/2)
                f.box(0.832,0.109,1.053,0.127,-0.2,0.861,gold)
                f.box(2.203,0.117,1.65,0.17,-0.24,0.694,gold)
                for x in [0.33,1.342,2.976] {f.box(x,0.156,0.089,0.118,0.37,2.91,gold)}
                f.box(0.842,0.16,1.07,0.116,2.345,2.439,gold)
                f.box(2.181,0.195,1.67,0.171,0.65,0.74,cream)
                glass(f,0.836,0.934,0.839,2.879)
                glass(f,2.155,1.583,0.689,2.877)
                f.box(1.194,0.231,0.041,0.069,1.04,1.441,iron)
                collect(.wood)
                f.takeaway()
            } else {
                f.sign("Oxfam",2.05,0.38,0.237,3.165,green,3.02,font:NSFont.boldSystemFont(ofSize:18))
                f.sign("Bookshop",2.38,0.33,0.237,3.165,green,5.92)
                f.circle(1.868,0.23,3.165,0.197,green)
                f.circle(1.868,0.235,3.165,0.091,white)
                f.box(0.61,0.088,0.76,0.168,-0.28,2.91,cream)
                f.box(0.996,0.156,0.073,0.141,-0.29,2.91,white)
                f.sign("Oxfam",0.587,0.134,0.198,2.08,green,0.62)
                f.bookPiers()
                collect(.wood)
            }
        } else {
            f.panel(w/2,0,w,limit,5.746,brick)
            f.panel(1.63,0.017,3.26,-0.38,5.746,0xeee9df)
            f.panel(7.43,0.018,1.92,limit,5.735,0xb6a993)
            f.box(w/2,0.083,w,0.194,5.601,5.736,iron)
            f.box(8.76,0.093,11.027,0.25,2.633,3.126,0x5d493f)
            f.box(8.76,0.204,11.03,0.167,3.069,3.16,0xbdab8b)
            f.box(8.76,0.212,11.03,0.168,2.587,2.676,0xb39c76)
            for (l,r) in [(3.26,3.93),(6.16,6.57),(8.39,9.06),(12.48,w)] {
                f.panel((l+r)/2,0,r-l,-0.41,2.68,brick)
            }
            collect(.stone)
            for x in [1.65,4.82,7.46,10.99] {sash(x,3.56,5.26,0.053,1.181,3,4)}
            sash(1.65,0.794,2.549,0.059,1.22,3,4)
            let side=Front(m,c,b.points[4]-c)
            let capture=residential.register(Front(m,c+side.u*2.52,side.u),4.13,"street/\(id)/0")
            let east=Elevation(f:side,world:self,probe:capture)
            east.window(2.33,0.052,1.056,3.57,5.22,3,4,white)
            f.sign("C O R A L",2.57,0.243,0.232,2.871,white,7.418)
            for j in 0..<3 {f.panel(8.815,0.238,0.46,2.765+Double(j)*0.075,2.836+Double(j)*0.075,[0xe7be42,0xba4033,0x3768b1][j])}
            for x in [3.36,13.89] {f.rod(f.pos(x,0.13,0.06),f.pos(x,0.13,5.698),0.053,iron)}
            collect(.wood)
        }

        if !takeaway {
            let (mid,half,inset)=BookRow.entry(id)
            let frame=shop ? white:blue, bottom=shop ? 0.551:0.486, top=shop ? 2.857:2.635
            let ranges=shop ? [(1.02,mid-half),(mid+half,w-0.28)]:[(3.93,6.16),(9.06,12.48)]
            for (l,r) in ranges {
                let x=(l+r)/2, span=r-l
                f.box(x,0.06,span,0.238,-0.38,bottom,frame)
                f.box(x,0.145,span,0.19,bottom-0.074,bottom+0.032,frame)
                f.box(x,0.127,span,0.153,top-0.037,top+0.044,frame)
                for sx in [l,r] {f.box(sx,0.149,0.076,0.142,0.02,top,frame)}
                glass(f,x,span-0.052,bottom,top)
                if !shop {
                    f.box(x,0.133,span,0.128,2.27,top,blue)
                    for j in 1...2 {f.box(l+Double(j)*span/3,0.168,0.044,0.076,bottom,2.32,white)}
                }
            }
            let back=Front(m,f.point(mid,-inset-0.174),f.u)
            for s in [-1.0,1] {
                let r=Front(m,f.point(mid+s*(half+0.174),(0.174-inset)/2),f.n*s)
                let span=inset+0.174
                if shop {
                    r.box(0,0.071,span,0.201,-0.32,bottom,frame)
                    glass(r,0,span,bottom,top)
                    r.box(0,0.12,span,0.12,top-0.04,top,frame)
                } else {r.box(0,0.084,span,0.18,-0.38,top,blue)}
                back.box(s*0.735,0.087,0.432,0.198,-0.42,top,frame)
                back.box(s*0.494,0.161,0.094,0.103,0.054,top,frame)
            }
            back.box(0,0.12,1.11,0.158,-0.32,0.751,frame)
            back.box(0,0.146,1.11,0.144,2.293,2.408,frame)
            back.box(0,0.151,1.11,0.11,top-0.081,top+0.06,frame)
            glass(back,0,0.931,0.718,top)
            for y in [0.332,0.541] {back.panel(0,0.208,0.781,y,y+0.134,shop ? 0xcac7b9:0x182350)}
            if shop {
                back.box(0.377,0.231,0.061,0.102,1.005,1.426,0xb6a27c)
                back.panel(0.24,0.19,0.275,1.402,1.842,0xe9ddd2)
                back.panel(0.24,0.193,0.26,1.766,1.832,0x337c43)
                for j in 0..<6 {
                    let y=1.469+Double(j)*0.045
                    back.panel(0.24,0.195,0.178+Double(j%2)*0.034,y,y+0.011,0x4d5650)
                }
            }
            back.box(0.386,0.225,0.036,0.078,1.047,1.38,iron)
            f.box(mid,-0.39,half*2,1.28,top,top+0.073,cream)
            collect(.wood)
            let apron=[f.point(mid-half,0.175),f.point(mid+half,0.175),f.point(mid+half,-inset),f.point(mid-half,-inset)]
            for key in Set(apron.map{PKey(floor($0/8))}) {
                porchFloors[key,default:[]].append((apron,baseY+0.199))
            }
            if shop {
                f.box(mid,-0.337,0.606,0.982,0.197,0.213,0x526e7b)
                for i in 0..<8 {f.box(mid,0.079-Double(i)*0.106,0.586,0.014,0.211,0.216,0x799498)}
            }
            f.box(mid,(0.175-inset)/2,half*2,0.175+inset,-0.37,0.199,0x998e84)
            collect(.stone)
            if shop {
                for s in [-1.0,1] {
                    let x=mid+s*0.614
                    let a=f.pos(x,0.744,0.19), b=f.pos(x,0.744,1.092), c=f.pos(x,-0.669,1.209)
                    f.rod(a,b,0.029,white,10)
                    f.rod(b,c,0.029,white,10)
                    f.rod(c,f.pos(x,-0.669,0.19),0.029,white,10)
                    barrier(f.point(x,0.744),f.point(x,-0.669),0.029)
                }
                collect(.metal)
            }
            var covers=[Jacket]()
            for (l,r) in ranges {
                barrier(f.point(l,0.16),f.point(r,0.16),0.045)
                if shop {f.bookWindow(l,r,&covers)}
                else {f.posterWindow(l,r)}
            }
            if shop {f.printJackets(covers)}
            f.panel(mid,-2.16,2.04,0.13,top+0.02,0x2d2925)
            f.panel(mid,-2.15,1.51,2.09,2.134,0xdac29a)
        } else {
            barrier(f.point(0.1,0.17),f.point(w-0.1,0.17),0.047)
        }
        bookRowShell[id]=shell
    }
}

private extension Front {
    func bracket(_ x:Double,_ h:Double,_ colour:Int) {
        box(x,0.189,0.268,0.307,h-0.09,h+0.036,colour)
        box(x,0.229,0.231,0.35,h-0.162,h-0.097,colour)
        for side in [-1.0,1] {
            let cheek=Front(m,point(x+side*0.106,0.203),-n*side)
            for i in 0..<24 {
                let t=Double(i)/24
                let z=0.16*sin(t*Double.pi/2), top=h-0.514+0.39*sin(t*Double.pi/2)
                cheek.box(-side*z,0,0.015,0.048,top-0.056,h-0.128,colour)
            }
            cheek.circle(-side*0.1,0.028,h-0.245,0.079,colour)
            cheek.circle(-side*0.1,0.03,h-0.245,0.052,0xb7aa8b)
            cheek.circle(-side*0.1,0.033,h-0.245,0.033,colour)
        }
        for y in [h-0.47,h-0.37,h-0.27] {
            circle(x,0.302,y,0.069,colour)
            circle(x,0.305,y,0.037,0xcac1aa)
        }
    }

    func bookPiers() {
        let white=0xeeeae0
        for x in [1.035,3.889,5.76,9.029] {
            rod(pos(x,0.228,0.22),pos(x,0.228,2.788),0.047,white,12)
            for (y,rise,r) in [(0.23,0.396,0.081),(0.616,0.068,0.09),(2.57,0.15,0.073),(2.71,0.092,0.097)] {
                rod(pos(x,0.228,y),pos(x,0.228,y+rise),r,white,12)
            }
            for side in [-1.0,1] {
                for j in 0..<12 {
                    let t=Double(j)*Double.pi/24, k=t+Double.pi/24
                    func edge(_ angle:Double)->V {
                        pos(x+side*(0.262-0.227*cos(angle)),0.24,2.519+0.31*sin(angle))
                    }
                    rod(edge(t),edge(k),0.022,white)
                }
            }
        }
        for (x,w) in [(2.46,2.89),(7.397,3.26)] {
            box(x,0.261,w,0.195,2.77,2.87,white)
            box(x,0.249,w,0.181,2.705,2.764,0xdedacc)
        }
    }

    func bookWindow(_ l:Double,_ r:Double,_ covers:inout [Jacket]) {
        let x=(r+l)/2, w=r-l
        box(x,-1.45,w,0.076,0.23,2.86,0x42352b)
        box(x,-0.63,w,1.56,0.48,0.552,0x847361)
        box(x,-0.63,w,1.56,2.696,2.766,0xd3c5a6)
        for side in [-1.0,1] {
            let cx=x+side*(w/2-0.02)
            if cx<1.27 || cx>8.85 {box(cx,-0.64,0.054,1.56,0.19,2.83,0x8e816b)}
        }
        let colours=[0x225968,0xc46040,0xceb581,0x485880,0x90372f,0x508475,0xe8ddd0,0x85506c,0x333f48,0xd89938,0x377ca7]
        let right=x>4, width=right ? 2.57:1.824
        let cx=x+(right ? 0.029:-0.19)
        for sign in [-1.0,1] {
            box(cx+sign*width/2,-0.498,0.062,0.34,0.54,2.54,0x392c21)
        }
        for row in 0..<6 {
            let y=0.578+Double(row)*0.324, z = -0.173-0.046*Double(row)
            box(cx,z-0.133,width,0.281,y-0.043,y,0x5c432c)
            box(cx,z+0.008,width,0.023,y-0.032,y-0.014,0xa37e54)
            let count=(right ? 12:8)+row%3
            let pitch=(width-0.08)/Double(count)
            for j in 0..<count {
                let index=covers.count, key=(index*167+index*index*43+221)%997
                let at=cx+(Double(j)-Double(count-1)/2)*pitch
                let wide=pitch*(0.78+Double(key%7)*0.032)
                let high=0.186+Double((key/7)%11)*0.011
                let colour=colours[(key/13)%colours.count]
                let front=z-0.007-Double(key%3)*0.017
                box(at,front-0.024,wide,0.048,y,y+high,colour)
                box(at+0.002,front-0.022,wide-0.007,0.037,y+0.004,y+high+0.001,0xe3d7c3)
                covers.append(Jacket(x:at,z:front+0.0025,y:y,width:wide,height:high,ink:colour))
            }
        }
        for s in [-1.0,0,1] {
            let xx=x+s*0.81
            rod(pos(xx,-0.353,2.64),pos(xx,-0.353,2.71),0.094,0x413b32,10)
            rod(pos(xx,-0.353,2.626),pos(xx,-0.353,2.647),0.078,0xffdc93,10)
        }
        let placard=right ? l+0.28:r-0.26
        panel(placard,0.138,0.351,1.492,2.124,right ? 0xb42726:0x5f2b50)
        for j in 0..<5 {
            let y=1.92-Double(j)*0.042
            panel(placard,0.142,j%2==0 ? 0.249:0.193,y,y+0.012,0xf6eede)
        }
        sign(right ? "BOOKS":"MUSIC",0.276,0.084,0.145,2.029,0xf6eede,placard)
    }

    func takeaway() {
        panel(1.65,-1.49,3.15,0.08,2.876,0x443531)
        box(1.68,-0.531,3.11,1.423,2.811,2.872,0xd7b583)
        for x in [0.87,1.91,2.54] {
            box(x,-0.857,0.56,0.045,1.33,2.15,0xf0dda8)
            for j in 0..<11 {
                let y=1.42+Double(j)*0.057
                panel(x,-0.829,j%4==0 ? 0.326:0.431,y,y+0.015,0x8c4232)
            }
        }
        for x in [1.755,2.195,2.654] {
            rod(pos(x,-0.195,0.731),pos(x,-0.195,0.989),0.134,0x8c4729,10)
            for j in 0..<11 {
                let a=Double(j)*2.399
                let tip=pos(x+0.178*cos(a),-0.195+0.151*sin(a),1.034+0.088*Double(j%4))
                rod(pos(x,-0.195,0.982),tip,0.039,j%2==0 ? 0x465929:0x63833b,5)
            }
        }
    }

    func posterWindow(_ l:Double,_ r:Double) {
        let w=(r-l)/3
        panel((l+r)/2,-1.19,r-l,0.15,2.62,0x2d3135)
        for j in 0..<3 {
            let x=l+w*(Double(j)+0.5)
            for side in [-1.0,1] {box(x+side*w*0.366,-0.225,0.011,0.018,0.48,2.444,0xaea99e)}
            box(x,-0.221,w*0.808,0.034,0.66,1.81,0xdfe4dc)
            panel(x,-0.199,w*0.738,0.754,1.667,[0x638190,0x6a884f,0x35526f][j])
            panel(x,-0.192,w*0.74,0.966,1.054,0xf2e4ad)
            for k in 0..<4 {
                let y=1.28+Double(k)*0.064
                panel(x,-0.184,w*(k%2==0 ? 0.62:0.421),y,y+0.026,0xf0e9e1)
            }
        }
    }
}

extension BookRow {
    static func check(_ world:World) throws {
        struct Profile:Encodable {let vertices:[V], faces:[Int], base:Double}
        var passed=true
        for id in ids {
            let b=world.town.buildings.first{$0.id==id}!, model=world.roofs[id]!
            let y=floor(b,world.survey)
            let datum=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))+world.survey.datum
            let profile=Profile(vertices:model.vertices,faces:model.faces,base:datum+model.base)
            try JSONEncoder().encode(profile).write(to:URL(fileURLWithPath:"build/books-\(id).json"))
            let a=b.points[id==sun ? 5:1], t=normalize(b.points[id==sun ? 4:0]-a)
            let normal=P(-t.y,t.x)
            func p(_ x:Double,_ z:Double)->P {a+t*x+normal*z}
            func ray(_ x:Double,_ z:Double,_ h:Double,_ kind:SurfaceKind) {
                let hit=world.contact(v(p(x,1.41),y+h),v(p(x,-1.34),y+h))
                let err=hit.map{distance($0.point,v(p(x,z),y+h))} ?? 99
                print("Cornmarket contact",id,x,h,kind,hit?.material as Any,err)
                if hit?.material != kind || err>0.007 {passed=false}
            }
            if id==sun {ray(0.82,0.174,1.385,.glass);ray(1.85,0.174,1.56,.glass)}
            if id==books {
                ray(2.42,0.174,1.62,.glass);ray(7.21,0.174,1.63,.glass)
                ray(4.216,0.773,0.84,.metal)
                ray(3.43,-0.213,6.68,.glass)
            }
            if id==coral {ray(4.22,0.174,1.77,.glass);ray(10.914,0.174,1.64,.glass)}
            if id != sun {
                let (x,_,d)=entry(id)
                ray(x,-d,1.54,.glass)
                for j in 0...22 {
                    let q=p(x,-d+0.41+Double(j)*0.101)
                    if !world.clear(q) {print("Door blocked",id,j);passed=false}
                }
                if world.clear(p(x,-d+0.13)) {passed=false}
            }
            for j in 0...40 {
                let q=p(distance(a,b.points[id==sun ? 4:0])*Double(j)/40,1.29)
                if !world.clear(q) {print("Pavement blocked",id,j);passed=false}
            }
        }
        for x in [-1.97,-0.27,0.264,1.46,4.78,8.17] {
            let p=at(x,-2.62), y=world.survey.height(at(4,0))
            let hit=world.contact(v(p,y+12),v(p,y+4))
            if abs((hit?.point.y ?? 0)-y-8.69)>0.008 {print("Ridge error",x);passed=false}
        }
        precondition(passed)
    }
}

private struct Jacket {
    let x,z,y,width,height:Double
    let ink:Int
}

private extension Front {
    /// Typeset all 132 original miniature jackets onto a single page.
    /// Their physical books stay in the static mesh beyond reading distance.
    func printJackets(_ covers:[Jacket]) {
        let cols=12, rows=11, width=128, height=184
        precondition(covers.count==cols*rows)
        let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:cols*width,pixelsHigh:rows*height,
            bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap)
        let first=["Autumn","Quiet","Hidden","Wild","Midnight","Last","Amber","Winter","Distant","Summer","Silver","Secret"]
        let last=["Lanes","Valley","Water","Gardens","Skies","Hills","Light","Coast","Islands","Harbour","Wood"]
        var points=[SCNVector3](), normals=[SCNVector3](), uv=[CGPoint]()
        for (i,c) in covers.enumerated() {
            let col=i%cols, row=i/cols
            let x0=Double(col*width), y0=Double(row*height)
            let key=(i*167+i*i*43+221)%997
            let title=(i*47+17)%132, style=key%6
            let paper=0xffefcd, dark=0x192939
            let light=[0xe8ddd0,0xceb581,0xd89938].contains(c.ink)
            let ink=light ? dark:paper
            let accent=[0xe6a348,0xa94836,0x83a988,0x387e91,0xf6cc79][(key/7)%5]
            func rect(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ tint:Int) {
                color(tint).setFill()
                NSRect(x:x+x0,y:y+y0,width:w,height:h).fill()
            }
            func disc(_ x:Double,_ y:Double,_ radius:Double,_ tint:Int) {
                color(tint).setFill()
                NSBezierPath(ovalIn:NSRect(x:x0+x-radius,y:y0+y-radius,width:radius*2,height:radius*2)).fill()
            }
            func label(_ word:String,_ y:Double,_ size:Double,_ tint:Int) {
                let font=NSFont(name:style%2==0 ? "Georgia-Bold":"AvenirNext-Heavy",size:size) ?? NSFont.boldSystemFont(ofSize:size)
                let attributes:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:color(tint)]
                let width=(word as NSString).size(withAttributes:attributes).width
                (word as NSString).draw(at:NSPoint(x:x0+65-width/2,y:y0+y),withAttributes:attributes)
            }
            rect(0,0,128,184,c.ink)
            let shift=Double(key%23)-11
            switch style {
            case 0,1:
                let sky=style==1 ? 0x9ec8cf:0xe9b275
                rect(4,4,120,102,sky)
                disc(83+shift,78,17,0xffe6a2)
                for j in 0..<3 {
                    let ridge=NSBezierPath()
                    ridge.move(to:NSPoint(x:x0+4,y:y0+4))
                    for k in 0...12 {
                        let y=68-Double(j)*19+sin(Double(k)*0.44+Double(j)+shift)*10
                        ridge.line(to:NSPoint(x:x0+4+Double(k)*10,y:y0+y))
                    }
                    ridge.line(to:NSPoint(x:x0+124,y:y0+4))
                    ridge.close()
                    color([0x71928b,0x365660,0x1e3341][j]).setFill()
                    ridge.fill()
                }
                for j in 0..<4 {
                    let x=25+Double(j)*10+shift, top=43+Double((j+key)%4)*5
                    rect(x,19,3,top-19,0x172b32)
                    disc(x+1.5,top,5,0x172b32)
                }
            case 2:
                rect(8,7,112,101,0x182130)
                disc(63,57,38,accent)
                for j in 0..<7 {rect(11,21+Double(j)*8,103,2+Double(j)*0.5,0x182130)}
                rect(47+shift,12,8,93,dark)
            case 3:
                rect(5,5,118,174,0xf6e6c6)
                for j in 0..<6 {
                    let a=Double(j)*Double.pi/3
                    disc(64+cos(a)*23,63+sin(a)*23,16,c.ink)
                }
                disc(64,63,12,dark)
            case 4:
                rect(7,10,114,97,dark)
                for j in 0..<11 {
                    let high=Double((j*37+key)%47+19)
                    rect(11+Double(j)*9,14,8,high,accent)
                    rect(12+Double(j)*9,high+5,3,5,0xffebad)
                }
                disc(78+shift,86,10,paper)
            default:
                for j in 0..<5 {
                    let size=Double(44-j*8)
                    disc(64+shift,60,size,j%2==0 ? ink:accent)
                }
            }
            let heading=style==3 ? dark:ink
            let one=first[title%first.count], two=last[title/first.count]
            label(one,140,one.count>6 ? 18:23,heading)
            label(two,112,two.count>6 ? 19:23,heading)
            rect(19,109,91,1,heading)
            rect(3,0,3,184,0x423930)
            let z=c.z, y=m.offset+c.y
            for (s,t) in [(0.0,0.0),(1,0),(1,1),(1,1),(0,1),(0,0)] {
                points.append(sc(pos(c.x+(s-0.5)*c.width,z,y+t*c.height)))
                normals.append(sc(v(n,0)))
                uv.append(CGPoint(x:(x0+2+s*124)/Double(cols*width),y:1-(y0+2+t*180)/Double(rows*height)))
            }
        }
        NSGraphicsContext.restoreGraphicsState()
        let geo=SCNGeometry(sources:[SCNGeometrySource(vertices:points),SCNGeometrySource(normals:normals),SCNGeometrySource(textureCoordinates:uv)],
                            elements:[SCNGeometryElement(data:nil,primitiveType:.triangles,primitiveCount:points.count/3,bytesPerIndex:4)])
        let material=SCNMaterial()
        material.diffuse.contents=bitmap.cgImage!
        material.diffuse.mipFilter = .linear
        material.diffuse.maxAnisotropy=4
        material.lightingModel = .lambert
        material.isDoubleSided=true
        geo.materials=[material]
        let node=SCNNode(geometry:geo)
        node.castsShadow=false
        m.labels.append(node)
    }
}
