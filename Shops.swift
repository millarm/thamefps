import SceneKit
import simd

extension World {
    // Measured across the High Street in survey.py's local coordinates.
    // Replace gaps in the SW terrace, retaining mapped footprints where available.
    func highStreetInfill()->[Building] {
        let spans:[(Double,Double,Double,Double,Double,String)] = [
            (-66,-61,22,30.9,5.5,""),(-61,-55,22,38,5.8,""),
            (-55,-49,23,36,5.45,""),(-49,-43,24,37,5.3,""),
            (-12.9,-3.4,26.4,40,9.53,"Boots"),
            (-3.4,4.4,27,42,6.52,"Morrisons Daily"),(4.4,9.95,27,41,9.03,"Lightfoots")
        ]
        return spans.enumerated().map { i,s in
            let (a,b,d,e,h,name)=s
            func pt(_ t:Double,_ depth:Double)->P {P(t-depth*0.707107,t+depth*0.707107)}
            return Building(id:9100000000+[0,1,2,3,7,9,10][i],name:name,points:[pt(a,d),pt(a,e),pt(b,e),pt(b,d)],height:h)
        } + [Cooperative.ranges[3].infill,Cooperative.ranges[2].infill]
    }

    func shopBatches(_ f:Front)->(Front,Front) {
        let key=PKey(floor(f.origin/20))
        if merchandise[key]==nil {merchandise[key]=Batch()}
        let stockBatch=merchandise[key]!
        stockBatch.offset=f.m.offset
        let display=Front(stockBatch,f.origin-(P(key)*20+10),f.u)
        if shelfFronts[key]==nil {shelfFronts[key]=Batch()}
        let flat=Front(shelfFronts[key]!,display.origin,f.u)
        flat.m.offset=f.m.offset
        return (display,flat)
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
        case 158796971:return "Sainsbury's"
        default:return b.name
        }
    }

    // A plausible bearing alone also selects party walls and returns in
    // narrow voids. Require an open approach out to a pedestrian viewpoint.
    func shopApproach(_ centre:P,_ normal:P)->Bool {
        for step in 1...10 {
            let p=centre+normal*(Double(step)*0.27)
            for building in grid[PKey(floor(p/20))] ?? [] where inside(p,building.points) {
                return false
            }
        }
        return true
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
        let tint:[String:Int]=["Costa":0x76263b,"Superdrug":0x26202b,"Specsavers":0x16706a,"Robert Dyas":0x15455a,"Oxfam":0x40752a]
        let paint=tint[name] ?? palette[b.id%palette.count]
        let half=width/2
        let base=survey.height(f.origin)-ground
        let top=min(h-0.18,base+3.26), sill=base+0.38, lintel=top-0.65
        let cream=0xefe3cb
        let probe=glazing.register(f,base+1.54,name)
        f.box(0,0.07,width,0.16,lintel-0.09,top,paint)
        f.box(0,0.23,width+0.05,0.42,top-0.09,top+0.05,0x343233)
        f.box(0,0.19,width,0.24,lintel-0.06,lintel+0.045,cream)
        if EastRow.ids.contains(b.id) {
            let hardware=b.id==EastRow.hardware
            f.sign(name,width*0.61,hardware ? 0.327:0.363,0.21,top-0.34,hardware ? 0xa9d269:cream)
            if b.id==EastRow.optician {
                f.sign("Audiologists",1.14,0.126,0.21,top-0.341,cream,-2.14)
                f.sign("Opticians",1.04,0.126,0.21,top-0.341,cream,2.14)
            }
        } else if !name.isEmpty {f.sign(name.uppercased(),width*0.82,0.335,0.21,top-0.34,cream)}
        let bays=b.id==1038773717 ? 6:max(2,Int((width-0.35)/1.62))
        let step=(width-0.38)/Double(bays)
        let shopSeed=b.id%31
        let apparel=["Fat Face","White Stuff","Oxfam","Mountain Warehouse","Florence Nightingale"].contains(name)
        let stationery=["Clintons","Oxfam Bookshop"].contains(name)
        let travel=name.contains("Travel") || ["Tim Russ","Connells","Nationwide"].contains(name)
        let cafe=["Costa","Candelo Lounge","The James Figg","The Birdcage","The Spread Eagle","What's Cooking"].contains(name)
        let pharmacy=["Boots","Superdrug","Bayfields","Specsavers"].contains(name)
        let chemist=name=="Superdrug" || name=="Boots"
        let groceries=name=="Sainsbury's" || name=="Morrisons Daily"
        let trim=pharmacy ? 0xdddeda:cafe ? 0x856446:0x827963
        let stock=[0xbba073,0xb7c7c9,0x365466,0xd4c0a3,0x88564a,0x9aaba1,0x7d8555,0xb3a99b]
        for j in 0..<bays {
            let x = -half+0.19+(Double(j)+0.5)*step
            // The sorting office has two slots below a sash in the end
            // bay. Leave the letter doors exposed against the rendered wall.
            if b.id==1038773725, let site=Postbox.sites.first(where:{$0.form == .sorting}),
               distance(f.point(x,0),site.p)<step/2 {
                let centre=dot(site.p-f.origin,f.u)
                let y=survey.height(site.p)+streetRise(site.p)-ground
                f.box(x,-0.04,step,0.12,base-0.26,lintel,0xe9dfc9)
                f.box(x,0.022,step,0.009,base-0.23,y+0.21,0x29282a)
                f.box(centre,0.073,1.14,0.19,y+1.383,lintel,0xd4cbb9)
                f.panel(centre,0.17,0.99,y+1.44,lintel-0.08,0x36333a)
                glazing.pane(probe,f,centre,0.985,y+1.44,lintel-0.08)
                for dx in [-0.253,0.0,0.253] {
                    f.box(centre+dx,0.187,0.025,0.034,y+1.439,lintel-0.078,cream)
                }
                f.box(centre,0.187,1.0,0.034,y+1.94,y+1.967,cream)
                continue
            }
            let door=j==bays/2
            let low=door ? base+0.17:sill
            let w=step-0.16
            var depth=door ? 1.65:1.04
            // Keep the display within the plan at acute corners and shallow returns.
            while depth>0.08 && [-0.5,0.0,0.5].contains(where:{!inside(f.point(x+$0*step,-depth),b.points)}) {depth*=0.69}
            let rear = -depth
            f.box(x,0.036,step,0.23,base-0.25,low+0.065,paint)
            f.box(x,0.105,step,0.13,low+0.04,low+0.099,0x282728)
            f.box(x-step/2,0.21,0.087,0.19,base,lintel,paint)
            f.box(x,0.20,step-0.08,0.084,lintel-0.43,lintel-0.38,cream)
            f.box(x,0.148,step-0.08,0.085,lintel-0.126,lintel-0.06,paint)
            for s in [-1.0,1.0] {
                f.box(x+s*(w/2+0.031),0.148,0.065,0.088,low,lintel,paint)
                f.box(x+s*(w/2+0.006),0.177,0.016,0.027,low+0.08,lintel-0.1,0xc0ad8e)
                f.m.wall(f.point(x+s*w/2,rear),f.point(x+s*w/2,0.173),low,lintel,0x454239)
            }
            f.panel(x,rear,w+0.025,low,lintel,door ? 0x151819:0x373432)
            f.box(x,(rear+0.17)/2,w,0.17-rear,low+0.04,low+0.096,trim)
            f.box(x,(rear+0.17)/2,w,0.17-rear,lintel-0.112,lintel,0x413b30)
            glazing.pane(probe,f,x,w,low+0.09,lintel-0.1)
            if door {
                f.box(x+step*0.29,0.242,0.035,0.038,base+0.88,base+1.48,0xbfa779)
                for y in [0.91,1.45] {f.box(x+step*0.29,0.21,0.034,0.09,base+y,base+y+0.029,0xe2c993)}
                f.box(x,0.31,step,0.32,base-0.11,base+0.18,0x91857a)
                f.panel(x,0.186,w*0.99,base+0.46,base+0.51,trim)
                f.panel(x,0.187,w*0.22,base+1.48,base+1.61,cream)
                f.sign("OPEN",w*0.17,0.076,0.194,base+1.544,paint,x)
                for k in 0..<3 {
                    let y=base+0.78+Double(k)*0.43
                    f.panel(x,rear+0.025,w*0.94,y,y+0.045,trim)
                }
                f.panel(x,rear+0.03,w*0.56,lintel-0.25,lintel-0.18,0xffebc4)
                continue
            }
            f.box(x,0.205,step-0.07,0.15,sill-0.09,sill+0.02,cream)
            if depth<0.24 {continue}
            if b.id==EastRow.optician {
                f.spectacles(x,w,low,rear)
            } else if b.id==EastRow.hardware {
                f.hardwareDisplay(x,w,low,rear,j)
            } else if apparel || (name.isEmpty && (b.id+j)%3==0) {
                f.box(x,rear*0.5,w,0.037,low+1.55,low+1.59,0xb69e76)
                for k in -1...1 {
                    let cx=x+Double(k)*w*0.28
                    let z=rear*(0.49+Double(k)*0.085)
                    let shade=[0x865548,0xb3a38b,0x434d5b,0xa0aaa6,0xc2965a][(shopSeed+j+k+2)%5]
                    f.box(cx,z,0.019,0.024,low+1.33,low+1.55,0xd4c9a7)
                    f.box(cx,z,w*0.25,0.074,low+0.51,low+1.32,shade)
                    for s in [-1.0,1.0] {
                        f.box(cx+s*w*0.149,z,w*0.073,0.074,low+0.83,low+1.28,shade)
                        f.panel(cx+s*0.066,z+0.039,0.07,low+1.23,low+1.34,trim)
                    }
                    f.panel(cx,z+0.041,0.012,low+0.53,low+1.28,0x3c3935)
                    f.panel(cx+0.056,z+0.043,0.045,low+1.12,low+1.2,cream)
                }
            } else if travel {
                for s in [-0.25,0.25] {
                    let centre=x+w*s
                    f.box(centre,0.012,0.009,0.01,low+0.2,lintel,0xc3b9ab)
                    for k in 0..<3 {
                        let y=low+0.23+Double(k)*0.42
                        f.panel(centre,0.044,w*0.39,y,y+0.36,0xdedbcf)
                        f.panel(centre,0.047,w*0.33,y+0.11,y+0.33,0x7497a6)
                        f.panel(centre,0.05,w*0.33,y+0.11,y+0.19,0x697956)
                        f.panel(centre,0.051,w*0.26,y+0.053,y+0.072,paint)
                    }
                }
            } else if cafe {
                f.box(x,rear*0.47,w*0.94,depth*0.54,low+0.47,low+0.53,0x896044)
                for s in [-0.28,0.28] {
                    f.box(x+w*s,rear*0.65,0.04,0.06,low+0.08,low+0.48,0x37322d)
                    f.box(x+w*s,rear*0.44,0.106,0.106,low+0.53,low+0.66,cream)
                    f.box(x+w*s,rear*0.53,0.018,0.018,low+1.41,lintel,0x262525)
                    f.box(x+w*s,rear*0.53,0.29,0.21,low+1.35,low+1.52,0xa36c36)
                    f.box(x+w*s,rear*0.53,0.18,0.14,low+1.30,low+1.36,0xffedb5)
                }
            } else {
                let (display,flat)=shopBatches(f)
                let rows=pharmacy ? 4:3
                let cols=max(4,Int(w/0.165))
                let pitch=w*0.92/Double(cols)
                for row in 0..<rows {
                    let y=low+0.19+Double(row)*(pharmacy ? 0.365:0.47)
                    let z=rear*(0.33+Double(row)*0.106)
                    f.box(x,z,w*0.96,depth*0.34,y,y+0.037,trim)
                    f.panel(x,z+depth*0.171,w*0.95,y+0.029,y+0.042,0xe1d6b7)
                    for k in 0..<cols {
                        let seed=shopSeed+j*17+row*7+(stationery ? k:k/2)
                        if seed%13==0 {continue}
                        let pos=x+(Double(k)-Double(cols-1)/2)*pitch
                        let high=y+(stationery ? 0.27:0.17)+Double(seed%5)*0.029
                        let tint=stock[seed%stock.count]
                        let width=pitch*(pharmacy ? 0.68:0.84)
                        if chemist || groceries {
                            display.package(flat,pos,z,width,y+0.037,high,seed,chemist)
                            continue
                        }
                        let body=pharmacy && seed%2==0 ? cream:tint
                        display.box(pos,z,width,0.093,y+0.037,high,body)
                        flat.panel(pos,z+0.0465,width,y+0.037,high,body)
                        for face in [display,flat] {
                            face.panel(pos,z+0.048,width*0.97,y+0.086,y+0.121,pharmacy ? paint:0xd9c8ac)
                        }
                        if !stationery && seed%3==0 {display.box(pos,z,width*0.66,0.065,high,high+0.035,0xc6b89b)}
                    }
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
        if EastRow.ids.contains(b.id) {return}
        if width>4.5 {
            let x=half-0.68
            f.box(x,-1.03,0.61,0.83,h-0.2,h+2.01,0x8c4c35)
            f.box(x,-1.03,0.76,0.99,h+1.85,h+2.08,0x693e32)
            for i in [-0.19,0.19] {f.box(x,-1.03+i,0.21,0.22,h+2.08,h+2.56,0x985839)}
        }
        f.box(-half+0.12,0.11,0.086,0.09,top,h,0x3f3c38)
    }
}

extension World {
    /// The low flat supermarket roof covers a deep plan. Two pitched ranges
    /// above the street edge use the same surfaces in drawing and collision.
    func marketRoof(_ b:Building,_ h:Double,_ emit:(V,V,V,Int)->Void) {
        let wall=0xe5dccd, clay=0x854d3d
        for (i,pair) in edges(b.points).enumerated() where i==6 || i==7 {
            let (a,c)=pair,u=normalize(c-a),back=P(u.y,-u.x)
            let front=i==6 ? h:h+1.52, apex=i==6 ? h+2.01:h+2.72
            let l=v(a,front),r=v(c,front)
            let run=i==6 ? 3.96:3.67
            let p=v(a+back*run,apex),q=v(c+back*run,apex)
            let s=v(a+back*6.35,h),t=v(c+back*6.35,h)
            emit(l,r,p,clay);emit(r,q,p,clay)
            emit(p,q,s,clay);emit(s,q,t,clay)
            emit(l,p,s,wall);emit(r,q,t,wall)
            if i==7 {
                emit(l,s,v(a,h),wall);emit(r,t,v(c,h),wall)
                emit(l,r,v(a,h),wall);emit(r,v(c,h),v(a,h),wall)
            }
        }
    }
}


// Product coordinates are local to the package. Plain stock, lids and
// unprinted faces keep the batch's zero or negative texture coordinates.
extension Front {
    static let packagePrint="""
    #pragma body
    float2 labelUV=_surface.diffuseTexcoord;
    float2 aa=clamp(fwidth(labelUV)*0.55,float2(0.002),float2(0.45));
    if (labelUV.x>0.5) {
        float layout=floor(labelUV.x/2.5);
        float2 p=float2(labelUV.x-1.5-layout*2.5,labelUV.y-0.5);
        float3 ink=_surface.diffuse.rgb;
        float3 paper=float3(0.87,0.83,0.71);
        float2 edge=1.0-smoothstep(float2(.37,.32)-aa,float2(.37,.32)+aa,abs(p));
        float stamp=1.0-smoothstep(.103-aa.x,.103+aa.x,length(float2(p.x,(p.y-.134)*1.5)));
        float2 title=1.0-smoothstep(float2(.255,.027)-aa,float2(.255,.027)+aa,abs(p+float2(0,.01)));
        float2 line=1.0-smoothstep(float2(.177,.019)-aa,float2(.177,.019)+aa,abs(p+float2(0,.115)));
        float band=1.0-smoothstep(.034-aa.y,.034+aa.y,abs(p.y+.226));
        if (layout>0.5 && layout<1.5) {
            // Inverted sleeve with a pale roundel and dark belly band.
            float3 dye=ink;
            ink=paper;
            paper=dye;
            edge.y=1.0;
        } else if (layout>1.5) {
            float oval=length(float2(p.x,p.y*1.35));
            edge=float2(1.0-smoothstep(.35-aa.x,.35+aa.x,oval),1.0);
            stamp=0.0;
            band=0.0;
        }
        float printMask=saturate(stamp+title.x*title.y+line.x*line.y+band);
        _surface.diffuse.rgb=mix(ink,paper,edge.x*edge.y*(1.0-printMask)*.92);
    }
    """

    func package(_ flat:Front,_ x:Double,_ z:Double,_ width:Double,_ base:Double,
                 _ top:Double,_ seed:Int,_ chemist:Bool) {
        let palette=chemist ? [0x367688,0xad666d,0x597970,0x494768,0xb67543,0x497ba2]:
                              [0x987338,0x943d32,0x4e697f,0x55683b,0xbb7444,0x904537]
        let tint=palette[seed%palette.count]
        let lid=[0xf1e8d9,0x31343b,0xc0ad83,0xe3ddcf][seed%4]
        let height=top-base, radius=width*0.47
        let form=seed%5
        let carton=form==0 || form==3
        let jar=form==1
        let shoulder=carton ? top:base+height*(jar ? 0.81:0.72)
        let depth=min(0.0465,radius)

        func printFace(_ batch:Batch,_ start:Int) {
            for i in start..<batch.vert.count {
                let a=batch.vert[i], p=V(a.pos)
                if carton && dot(V(a.normal),v(n,0))<0.99 {continue}
                let dx=dot(P(p.x,p.z)-point(x,z),u)
                let uv=P(1.5+2.5*Double(seed%3)+dx/width,(p.y-base-batch.offset)/(shoulder-base))
                batch.vert[i]=Vertex(pos:a.pos,normal:a.normal,rgb:a.rgb,uv:SIMD2<Float>(uv))
            }
        }
        let first=flat.m.vert.count
        flat.panel(x,z+depth,width,base,shoulder,tint)
        printFace(flat.m,first)
        if carton {
            // Only the outward panel carries the print.
            let mark=m.vert.count
            box(x,z,width,depth*2,base,top,tint)
            printFace(m,mark)
            return
        }
        let cap=jar ? 0.96:form==2 ? 0.46:0.33
        let neck=base+height*(jar ? 0.85:0.86)
        let sides=10
        func rim(_ i:Int,_ y:Double,_ scale:Double)->V {
            let angle=(Double(i)-0.5)*2*Double.pi/Double(sides)
            return v(point(x+radius*scale*sin(angle),z+depth*scale*cos(angle)),y)
        }
        for i in 0..<sides {
            let a=rim(i,shoulder,1), b=rim(i+1,shoulder,1)
            let c=rim(i,neck,cap), d=rim(i+1,neck,cap)
            let e=rim(i,top,cap), f=rim(i+1,top,cap)
            let start=m.vert.count
            m.quad(rim(i,base,1),rim(i+1,base,1),b,a,tint)
            if i<=2 || i>=sides-2 {printFace(m,start)}
            m.quad(a,b,d,c,tint)
            m.quad(c,d,f,e,lid)
            m.tri(e,f,v(point(x,z),top),lid)
        }
        let w=width*0.5
        flat.m.quad(v(point(x-w,z+depth),shoulder),v(point(x+w,z+depth),shoulder),
                    v(point(x+w*cap,z+depth),neck),v(point(x-w*cap,z+depth),neck),tint)
        flat.panel(x,z+depth,width*cap,neck,top,lid)
    }
}
