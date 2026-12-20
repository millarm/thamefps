import SceneKit
import simd

extension World {
    // Measured across the High Street in survey.py's local coordinates.
    // Replace gaps in the SW terrace, retaining mapped footprints where available.
    func highStreetInfill()->[Building] {
        let spans:[(Double,Double,Double,Double,Double,String)] = [
            (-66,-61,22,30.9,5.5,""),(-61,-55,22,38,5.8,""),
            (-55,-49,23,36,5.45,""),(-49,-43,24,37,5.3,""),
            (-43,-37.4,24,36,5.1,"Majestic"),(-36.6,-32.2,24,37,7.7,"Costa"),
            (-32.2,-28.4,24,39,7.6,"Your Co-op Travel"),
            (-12.9,-8,26,38,8.48,"Boots"),(-8,-3.4,26.4,40,8.6,"Thame Post Office"),
            (-3.4,3.8,27,42,6.65,"Morrisons Daily"),(3.8,9.95,27,41,7.8,"")
        ]
        return spans.enumerated().map { i,s in
            let (a,b,d,e,h,name)=s
            func pt(_ t:Double,_ depth:Double)->P {P(t-depth*0.707107,t+depth*0.707107)}
            return Building(id:9100000000+i,name:name,points:[pt(a,d),pt(a,e),pt(b,e),pt(b,d)],height:h)
        }
    }

    func shopName(_ b:Building,_ p:P)->String {
        switch b.id {
        case 1038739038:return "Superdrug"
        case 1038739041:return "Robert Dyas"
        case 1038739043:return "Specsavers"
        case 1038739040:return "Tim Russ"
        case 1038739046:return "Clintons"
        case 1038773734:return "Biagio"
        case 1038773733:return "Mountain Warehouse"
        case 1038773730:return "Connells"
        case 1038773729:return "Candelo Lounge"
        case 1038773717:return "Nationwide"
        case 158796972:return p.x < -37 ? "Your Co-op Travel":""
        case 158796971:return p.x>0 ? "Sainsbury's":""
        default:return b.name
        }
    }

    func retailEdge(_ a:P,_ c:P)->Bool {
        let mid=(a+c)/2, t=(mid.x+mid.y)/2, d=(mid.x-mid.y)*0.707107
        let u=normalize(c-a), n=P(-u.y,u.x)
        guard distance(a,c)>3, t > -93, t<79, abs(n.x-n.y)>1.05 else {return false}
        if d < -15 && d > -32 && n.x>0 {return true}
        if t<34 && d>3 && d<26 && n.x<0 {return true}
        return t>15 && t<78 && d > -14 && d<0 && n.x<0
    }

    func shop(_ b:Building,_ f:Front,_ width:Double,_ h:Double,_ ground:Double) {
        let name=shopName(b,f.origin)
        let palette=[0x213d39,0x42343b,0x32424f,0x4d5650,0x773932,0x272d38]
        let tint:[String:Int]=["Costa":0x76263b,"Boots":0x1e3e76,"Sainsbury's":0x8e4222,"Superdrug":0x26202b,"Specsavers":0x21583e,"Morrisons Daily":0x153f34,"Oxfam":0x40752a,"Thame Post Office":0x922c27]
        let paint=tint[name] ?? palette[b.id%palette.count]
        let half=width/2
        let base=survey.height(f.origin)-ground
        let top=min(h-0.18,base+3.26), sill=base+0.38, lintel=top-0.65
        let cream=0xefe3cb
        f.box(0,0.07,width,0.16,base-0.16,top,paint)
        f.box(0,0.23,width+0.05,0.42,top-0.09,top+0.05,0x343233)
        f.box(0,0.19,width,0.24,lintel-0.06,lintel+0.045,cream)
        if !name.isEmpty {f.sign(name.uppercased(),width*0.82,0.335,0.21,top-0.34,cream)}
        let bays=max(2,Int((width-0.35)/1.62))
        let step=(width-0.38)/Double(bays)
        for j in 0..<bays {
            let x = -half+0.19+(Double(j)+0.5)*step
            let door=j==bays/2
            let low=door ? base+0.06:sill
            f.panel(x,0.165,step-0.08,low,lintel,0x1c2831)
            f.panel(x,0.175,step-0.19,low+0.09,lintel-0.1,door ? 0x354858:0x435361)
            f.panel(x,0.18,step-0.19,low+0.11,low+0.35,0x213339)
            f.panel(x,0.19,step-0.08,lintel-0.43,lintel-0.38,cream)
            f.box(x-step/2,0.21,0.087,0.19,base,lintel,paint)
            if door {
                f.box(x+step*0.29,0.215,0.04,0.065,base+0.84,base+1.23,0xe7be74)
                f.box(x,0.31,step,0.36,base-0.11,base+0.09,0x91857a)
            } else {
                f.box(x,0.205,step-0.07,0.15,sill-0.09,sill+0.02,cream)
                if (b.id+j)%3==0 {
                    f.panel(x,0.194,step*0.44,sill+0.31,sill+1.23,0xd4b485)
                    f.panel(x,0.199,step*0.34,sill+0.44,sill+0.89,0x8a4434)
                }
            }
        }
        for sign in [-1.0,1.0] {
            let x=sign*(half-0.11)
            f.box(x,0.17,0.21,0.23,base-0.13,top,paint)
            f.box(x,0.22,0.27,0.26,lintel-0.22,lintel,cream)
            f.box(x,0.23,0.28,0.28,base-0.09,sill+0.06,0x393834)
        }
        if width>5 && b.id%4==0 {
            for j in 0..<16 {
                let x = -half+Double(j)*width/16, right=x+width/16
                let cloth=j%2==0 ? paint:0xd9cbb4
                f.m.quad(v(f.point(x,0.24),lintel),v(f.point(right,0.24),lintel),v(f.point(right,1.26),lintel-0.36),v(f.point(x,1.26),lintel-0.36),cloth)
                f.panel((x+right)/2,1.26,right-x,lintel-0.53,lintel-0.36,cloth)
            }
        }
        if width>4.5 {
            let x=half-0.68
            f.box(x,-1.03,0.61,0.83,h-0.2,h+2.01,0x8c4c35)
            f.box(x,-1.03,0.76,0.99,h+1.85,h+2.08,0x693e32)
            for i in [-0.19,0.19] {f.box(x,-1.03+i,0.21,0.22,h+2.08,h+2.56,0x985839)}
        }
        f.box(-half+0.12,0.11,0.086,0.09,top,h,0x3f3c38)
    }
}
