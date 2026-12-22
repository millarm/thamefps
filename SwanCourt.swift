import SceneKit
import simd

extension Swan {
    static let shopEaves=2.92
    // Follow the long, straight outside walls. Pair each return with the
    // ridge on its own side so the tiles never bridge the shopping court.
    static func shopRoof(_ m:Batch,_ p:[P]) {
        let clay=0x854d3d
        var nodes=p.map{v($0,shopEaves)}
        func ridge(_ i:Int,_ j:Int,_ offset:Double,_ stations:[(Double,Double)]) {
            let axis=normalize(p[j]-p[i]), side=P(-axis.y,axis.x)
            for (s,y) in stations {nodes.append(v(p[i]+axis*s+side*offset,y))}
        }
        ridge(2,4,2.85,[(-0.5,5.1),(3.83,5.22),(15.85,5.13),(18.7,5.1),(25.1,5.02)])
        ridge(22,21,-4.05,[(1.15,5.94),(3.5,6.11),(9.85,6.02),(14.55,5.72),(16.84,5.53)])
        ridge(22,21,-3.04,[(20.9,5.25)])
        nodes.append(V(171.6,5.45,69))
        func facet(_ i:Int,_ j:Int,_ k:Int) {
            let a=nodes[i], b=nodes[j], c=nodes[k]
            if cross(b-a,c-a).y>0 {m.tri(a,b,c,clay)} else {m.tri(a,c,b,clay)}
        }
        func strip(_ pairs:[(Int,Int)]) {
            for ((a,b),(c,d)) in zip(pairs,pairs.dropFirst()) {
                if a != c {facet(a,c,b)}
                if b != d {facet(b,c,d)}
            }
        }
        strip([(1,25),(2,25),(3,26),(3,27),(3,28),(4,29),(5,29),(5,28),(6,28),(7,28),(8,27),(9,27),(10,26),(11,25)])
        strip([(12,31),(13,32),(14,32),(15,33),(16,33),(17,34),(18,34),(19,35),(20,35),(21,35),(21,34),(22,33),(22,32),(22,31),(22,30),(23,30)])
        strip([(23,30),(24,30),(24,36),(0,36),(1,25)])
        strip([(30,31),(36,31),(36,12),(36,11),(36,25)])
        let stock=Front(m,p[0],p[1]-p[0])
        for run in [[25,26,27,28,29],[30,31,32,33,34,35],[30,36,25]] {
            for (a,b) in zip(run,run.dropFirst()) {stock.rod(nodes[a],nodes[b],0.089,0x985e45,9)}
        }
    }
}

extension World {
    func swanCourt(_ m:Batch,_ p:[P]) {
        let oak=0x392824, pipe=0x29272a, ivory=0xeee7d7
        let retailers:[Int:[String]]=[
            6:["CRENDON","WILDER FABRICS"],8:["MAXIMUS"],10:["VAPING","THAME NAILS"],
            13:["THAME FRIED CHICKEN"],15:["STUDIO  SIX"],17:["DRY CLEANING"],19:["COLOMBS"]]
        let colours=[0x39464d,0x327478,0x542830,0x283439,0x424044,0x872d25,0xe5ded0,0x543962,0x216c6e]
        let displays:[WindowDisplay]=[.hall,.fabrics,.salon,.salon,.salon,.restaurant,.reception,.clothes,.property]
        var unit=0
        for i in [6,8,10,13,15,17,19] {
            let a=p[i], b=p[i-1], length=distance(a,b)
            let f=Front(m,(a+b)/2,b-a)
            let shops=retailers[i]!, span=length/Double(shops.count)
            let probe=residential.register(f,1.54,"swan/\(i)")
            let initial=m.vert.count
            let eave=Swan.shopEaves
            let half=length/2+0.07
            m.quad(f.pos(-half,-0.05,eave+0.046),f.pos(-half,0.31,eave-0.18),
                   f.pos(half,0.31,eave-0.18),f.pos(half,-0.05,eave+0.046),0x854d3d)
            f.box(0,0.145,length+0.11,0.31,eave-0.29,eave-0.2,0x43332a)
            f.rod(f.pos(-half,0.316,eave-0.226),f.pos(half,0.316,eave-0.226),0.066,pipe)
            let drain = -length/2+0.078
            f.rod(f.pos(drain,0.093,-0.35),f.pos(drain,0.093,2.46),0.048,pipe)
            f.rod(f.pos(drain,0.093,2.46),f.pos(drain,0.316,2.69),0.048,pipe)
            for y in [0.45,1.65,2.38] {f.box(drain,0.082,0.124,0.148,y,y+0.044,pipe)}
            swanDetails.append(CornerPart(m,initial,.metal))
            // Short side walls carry display glazing round the corners.
            // Keep the frame clear of the main bays on the next wall.
            if i==8 || i==19 {
                for edge in (i==8 ? [7,9]:[18,20]) {
                    let l=p[edge], r=p[edge-1]
                    let side=Front(m,(l+r)/2,r-l)
                    let w=distance(l,r)
                    let start=m.vert.count
                    let bottom=survey.height(side.origin)-m.offset+0.69
                    let view=Elevation(f:side,world:self,probe:probe)
                    view.window(0,0.038,w-0.39,bottom,2.18,2,1,oak,oak,display:i==8 ? .salon:.property)
                    side.box(0,0.056,w-0.17,0.115,2.22,2.53,oak)
                    side.box(0,0.096,w+0.041,0.21,2.62,2.739,0x443630)
                    side.rod(side.pos(-w/2,0.24,2.69),side.pos(w/2,0.24,2.69),0.065,pipe)
                    side.sign(i==8 ? "MAXIMUS":"COLOMBS",w-0.41,0.141,0.121,2.38,ivory)
                    swanDetails.append(CornerPart(m,start,.wood))
                    swanDetails.append(CornerPart(glassFrom:side.pos(-w/2+0.29,0.059,bottom+0.02+m.offset),
                                                  to:side.pos(w/2-0.29,0.059,bottom+0.02+m.offset),height:2.115-bottom))
                }
            }
            if i==8 || i==17 {
                let first=m.vert.count
                let peak=f.pos(0,0.51,3.98)
                m.tri(f.pos(-half,0.51,2.66),f.pos(half,0.51,2.66),peak,ivory)
                for side in [-1.0,1.0] {
                    let x=half*side
                    f.rod(f.pos(x,0.536,2.66),peak,0.085,pipe)
                    m.quad(f.pos(x,0.56,2.66),f.pos(0,0.56,4.0),
                           f.pos(0,-1.92,4.0),f.pos(x,-1.92,2.66),0x854d3d)
                    f.box(x*0.93,0.482,0.092,0.096,-0.25,2.709,oak)
                    barrier(f.point(x*0.93,0.46),f.point(x*0.93,0.5),0.046)
                }
                f.box(0,0.499,0.084,0.083,2.66,3.96,oak)
                f.box(0,0.496,length+0.17,0.135,2.58,2.71,oak)
                swanDetails.append(CornerPart(m,first,.wood))
            }
            for (j,name) in shops.enumerated() {
                let centre=(Double(j)+0.5)*span-length/2
                let base=survey.height(f.point(centre,0))+Swan.rise-m.offset
                let top=min(2.22,2.12+base), sill=base+0.51
                let ink=colours[unit], text=ink==0xe5ded0 ? oak:ivory
                let side=(i==15 || i==10 || i==19) ? 1.0:-1.0
                let door=centre+side*(span/2-0.746)
                let shop=centre-side*0.531, width=span-1.56
                let first=m.vert.count
                f.box(door,0.038,1.014,0.086,base-0.22,top+0.08,oak)
                f.box(door,0.085,0.858,0.032,base+0.04,top-0.047,ink)
                f.box(door,0.135,1.002,0.27,base-0.115,base+0.036,0x776b5c)
                let e=Elevation(f:f,world:self,probe:probe)
                e.window(door,0.104,0.757,base+0.39,top-0.127,1,1,oak,oak,display:displays[unit])
                f.rod(f.pos(door-side*0.32,0.206,base+0.79),f.pos(door-side*0.32,0.206,base+1.126),0.016,0xb19763)
                f.box(door,0.092,1.013,0.086,top+0.094,top+0.266,ink)
                f.sign(name,0.91,0.103,0.141,top+0.18,text,door)
                swanDetails.append(CornerPart(m,first,.wood))
                let depth=width>2.1 ? 0.41:0.19
                let bevel=min(width*0.21,0.48)
                let profile=[P(-width/2,0.043),P(-width/2+bevel,depth),P(width/2-bevel,depth),P(width/2,0.043)]
                let corners=profile.map{f.point(shop+$0.x,$0.y)}
                swanPlans[Swan.rear]!.append(corners)
                for (k,pair) in zip(corners,corners.dropFirst()).enumerated() {
                    let (l,r)=pair, w=distance(l,r)
                    let face=Front(m,(l+r)/2,r-l)
                    let start=m.vert.count
                    face.box(0,-0.049,w+0.016,0.13,base-0.24,sill,0xa45a3d)
                    face.box(0,0.01,w+0.033,0.117,sill-0.073,sill+0.012,0x814636)
                    face.box(0,-0.02,w+0.028,0.11,top,2.63,0x623b30)
                    let count=Int(ceil(w/1.76))
                    let step=w/Double(count)
                    for index in 0..<count {
                        let x=(Double(index)+0.5)*step-w/2
                        let display=Elevation(f:face,world:self,probe:probe)
                        display.window(x,0.026,step-0.03,sill+0.027,top,step>1.3 ? 2:1,1,oak,oak,display:displays[unit])
                        let lo=sill+0.045
                        swanDetails.append(CornerPart(glassFrom:face.pos(x-step/2+0.098,0.047,lo+m.offset),
                                                      to:face.pos(x+step/2-0.098,0.047,lo+m.offset),height:top-0.044-lo))
                    }
                    face.box(0,0.036,w+0.02,0.054,top+0.045,2.55,ink)
                    if k==1 {face.sign(name,w-0.1,0.169,0.069,(top+2.6)/2,text)}
                    swanDetails.append(CornerPart(m,start,.wood))
                }
                let cap=m.vert.count
                for j in 1...2 {
                    m.tri(v(corners[0],2.642),v(corners[j],2.642),v(corners[j+1],2.642),pipe)
                }
                swanDetails.append(CornerPart(m,cap,.metal))
                unit+=1
            }
        }
    }
}

extension World {
    /// The court-facing side of the hotel is plaster with dark framing.
    /// Keep the passage clear from the floor up to the existing lintel.
    func swanReturn(_ m:Batch,_ p:[P]) {
        let f=Front(m,p[7],p[6]-p[8]), ink=0x302728, lime=0xe6e1d6
        let first=m.vert.count
        let sky=residential.register(f,4.35,"swan/return")
        let e=Elevation(f:f,world:self,probe:sky)
        let a = -distance(p[8],p[7]), b=distance(p[6],p[7])
        let centre=(a+b)/2
        f.box(centre,0.038,b-a,0.12,3.085,6.38,lime)
        for (x,w) in [(a, -1.65-a),(1.65,b-1.65)] {
            f.box(x+w/2,0.039,w,0.12,-0.5,3.1,lime)
            f.box(x+w/2,0.085,w,0.14,-0.5,0.68,ink)
        }
        for y in [3.1,4.67,6.24] {f.box(centre,0.121,b-a+0.07,0.115,y,y+0.117,ink)}
        for x in [a+0.06,-1.69,-0.55,0.62,1.69,b-0.065] {
            f.box(x,0.115,0.114,0.118,abs(x)>1.6 ? 0.49:3.13,6.35,ink)
        }
        for y in [3.34,4.94] {e.window(0.035,0.113,1.01,y,y+1.16,2,3,0xeae6df)}
        for side in [-1.0,1.0] {
            e.strip(P(side*1.68,5.55),P(side*0.98,6.28),0.178,0.115,ink)
            e.strip(P(side*1.68,3.29),P(side*1.18,3.91),0.179,0.093,ink)
        }
        f.box(0,0.157,3.39,0.21,3.085,3.24,ink)
        f.box(-2.31,0.168,1.31,0.12,3.55,3.965,0x23665f)
        f.sign("SWAN WALK",1.17,0.151,0.236,3.76,lime,-2.31)
        let flank=Front(m,(p[5]+p[6])/2,p[5]-p[6])
        let west=Elevation(f:flank,world:self,probe:sky)
        let h=distance(p[5],p[6])/2
        flank.box(0,0.027,2*h,0.078,2.82,6.37,0xc59671)
        for x in [-1.27,1.27] {
            west.window(x,0.086,1.03,3.89,5.63,2,3,0xe9e3da)
            west.window(x,0.054,2.14,0.42,2.101,3,2,ink,ink,display:.fabrics)
        }
        flank.box(0,0.098,2*h,0.204,2.18,2.617,0x2d594f)
        flank.sign("SWAN WALK",2.63,0.181,0.208,2.39,lime)
        flank.box(0,0.105,2*h,0.247,2.632,2.78,ink)
        for x in [-h+0.065,0,h-0.065] {flank.box(x,0.107,0.115,0.162,-0.4,2.64,ink)}
        flank.horseBasket(0,11)
        // The tall hip is skew to the entrance below. Follow its rear
        // face rather than letting one corner pass through the framing.
        let street=Front(m,p[12],p[11]-p[0])
        let upper=Front(m,street.point(-0.88,-8.37),-street.u)
        let attic=Elevation(f:upper,world:self,probe:sky)
        upper.box(0,0.062,5.55,0.148,6.35,8.52,lime)
        for x in [-2.7,-1.62,-0.65,0.65,1.62,2.7] {upper.box(x,0.156,0.124,0.112,6.35,8.53,ink)}
        for y in [6.36,8.42] {upper.box(0,0.148,5.62,0.144,y,y+0.12,ink)}
        attic.window(0,0.153,1.21,6.69,8.29,3,4,0xece9df)
        let peak=upper.pos(-0.23,0.14,11.3)
        m.tri(upper.pos(-2.78,0.14,8.51),upper.pos(2.78,0.14,8.51),peak,0x44332e)
        for i in 1...19 {
            let t=Double(i)/20, x = -0.23*t
            upper.box(x,0.151,5.54*(1-t),0.032,8.5+2.8*t,8.533+2.8*t,0x302a29)
        }
        for side in [-1.0,1.0] {
            attic.strip(P(side*2.7,7.44),P(side*1.68,8.47),0.211,0.103,ink)
            upper.rod(upper.pos(side*2.84,0.223,8.48),upper.pos(-0.23,0.223,11.34),0.084,ink)
            m.quad(upper.pos(side*2.85,0.24,8.49),upper.pos(-0.23,0.24,11.32),
                   upper.pos(-0.23,-1.56,11.32),upper.pos(side*2.85,-1.56,8.49),0x854d3d)
        }
        swanDetails.append(CornerPart(m,first,.wood))
    }

    func courtFurniture() {
        let iron=0x242426, gold=0xb5985c, white=0xebe4d4
        let post=P(166.51,84.56)
        barrier(post,post,0.14)
        parkMesh(post,P(0.9,0.43),material:.metal) { f in
            func shaft(_ lo:Double,_ hi:Double,_ radius:Double,_ tint:Int) {
                f.rod(f.pos(0,0,lo),f.pos(0,0,hi),radius,tint,12)
            }
            shaft(0.074,0.29,0.143,iron)
            shaft(0.29,0.94,0.103,iron)
            shaft(0.94,3.46,0.058,iron)
            for y in [0.26,0.9,0.98,2.79,3.28,3.39] {shaft(y,y+0.053,0.116,iron)}
            shaft(2.845,2.868,0.087,gold)
            f.box(0,0,0.32,0.32,3.435,3.505,iron)
            f.box(0,0,0.334,0.334,3.505,3.964,0xe1d7b6)
            f.box(0,0,0.477,0.477,3.965,4.024,iron)
            for s in [-1.0,1.0] {for t in [-1.0,1.0] {
                f.rod(f.pos(0.129*s,0.129*t,3.48),f.pos(0.211*s,0.211*t,3.98),0.022,iron,5)
                f.m.tri(f.pos(0.24*s,0.24*t,4.024),f.pos(-0.24*t,0.24*s,4.024),f.pos(0,0,4.27),iron)
            }}
            shaft(4.24,4.356,0.031,iron)
        }
        for (i,p) in [P(162.01,86.03),P(163.37,90.01)].enumerated() {
            let axis=normalize(P(0.86,0.46))
            barrier(p-axis*0.273,p+axis*0.273,0.16)
            parkMesh(p,axis,material:.wood) { f in
                let rim=i==0 ? 0xeadfc8:0x684731
                f.box(0,0,0.631,0.082,0.307,1.234,rim)
                for side in [-1.0,1.0] {
                    let board=Front(f.m,p,axis*side)
                    for x in [-0.279,0.279] {
                        board.rod(board.pos(x,0.174,0.125),board.pos(x,0.012,1.251),0.033,rim,5)
                    }
                    board.panel(0,0.044,0.553,0.355,1.19,i==0 ? 0x455b59:0x2a292c)
                    board.sign(i==0 ? "STUDIO":"WILDER",0.48,0.137,0.051,1.028,white)
                    board.sign(i==0 ? "SIX":"FABRICS",0.435,0.097,0.051,0.901,white)
                    board.panel(0,0.05,0.415,0.814,0.824,gold)
                    board.sign(i==0 ? "PILATES":"SEWING",0.401,0.078,0.051,0.689,white)
                    board.sign(i==0 ? "CLASSES":"& CRAFTS",0.402,0.075,0.051,0.59,white)
                }
            }
        }
        for (i,p) in [P(164.06,88.82),P(162.28,84.49),P(168.6,81.62)].enumerated() {
            barrier(p,p,0.25)
            parkMesh(p,P(1,0)) { f in
                f.rod(f.pos(0,0,0.108),f.pos(0,0,0.548),0.224,0x785339,10)
                f.rod(f.pos(0,0,0.49),f.pos(0,0,0.569),0.257,0xa7643d,10)
                f.rod(f.pos(0,0,0.565),f.pos(0,0,0.58),0.21,0x34281d,10)
                for j in 0..<4 {
                    let a=Double(j)*1.57
                    f.flowers(0.105*cos(a),0.105*sin(a),0.643,i*9+j)
                }
            }
        }
    }
}
