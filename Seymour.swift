import Foundation
import simd

/// OS OpenMap Local SP feature 5B2E891D-5A13-42D6-9AE5-F573D57FCF8F.
/// Station increases towards Chinnor Road, depth towards the court.
enum Seymour {
    static let first=9500000400
    static let origin=P(509.63633487,491.00475887)
    static let u=normalize(P(0.66165957,0.74980439)),n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+u*x+n*d}
    struct Range {
        let lo,hi,front,back,eave,peak:Double
        let cross:Bool
        init(_ a:Double,_ b:Double,_ c:Double,_ d:Double,_ e:Double,_ h:Double,_ rotated:Bool=false) {
            lo=a;hi=b;front=c;back=d;eave=e;peak=h;cross=rotated
        }
        var plan:[P] {[at(hi,front),at(lo,front),at(lo,back),at(hi,back)]}
        // West garden extension falls continuously away from the party wall.
        func leanTo()->Roof {
            let pts=plan.enumerated().map {j,p in V(p.x,p.y,j==0 || j==3 ? peak-eave:0)}
            return Roof(kind:"shed",base:eave,vertices:pts,
                faces:[0,1,2,0,2,3],edges:[0,1,1,2,2,3,3,0])
        }
        func roof(_ deck:Double=0)->Roof {
            var p=plan
            if cross {p.append(p.removeFirst())}
            let delta=normalize(p[2]-p[1])*deck/2
            let a=(p[1]+p[2])/2,b=(p[0]+p[3])/2
            var pts=p.map{V($0.x,$0.y,0)}
            for q in [a-delta,b-delta,a+delta,b+delta] {pts.append(V(q.x,q.y,peak-eave))}
            if deck==0 {
                pts.removeLast(2)
                return Roof(kind:"gable",base:eave,vertices:pts,
                    faces:[0,1,4,0,4,5,5,4,2,5,2,3],edges:[0,1,1,4,4,2,2,3,3,5,5,0])
            }
            return Roof(kind:"mansard",base:eave,vertices:pts,
                faces:[0,1,4,0,4,5,5,4,6,5,6,7,7,6,2,7,2,3],edges:[0,1,1,4,4,6,6,2,2,3,3,7,7,5,5,0])
        }
    }
    static let ranges=[
        Range(0.97,12.41,0.97,8.48,5.88,8.96),
        Range(13.13,20.07,-1.07,8.52,5.76,8.92,true),
        Range(12.41,21.84,2.1,8.48,5.82,7.99),
        Range(21.84,32.14,0.86,10.48,6.52,9.58),
        Range(3.21,11.86,8.48,26.55,4.72,8.17,true),
        Range(0.75,15.95,26.55,34.36,7.32,10.95),
        Range(2.57,9.71,24.24,36.16,7.7,10.67,true),
        Range(15.95,35.62,26.14,34.55,4.68,7.95),
        Range(0.13,3.21,14.07,21.13,2.14,4.38,true)]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        for (i,r) in ranges.enumerated() {
            town.buildings.append(Building(id:first+i,name:i==1 ? "Former fire engine house":"Seymour Court",points:r.plan,height:r.eave))
            roofs[first+i]=i==8 ? r.leanTo():r.roof(i==3 ? 6.72:(i==6 ? 3.64:0))
        }
    }
    static var beds:[World.Verge] {
        var result=[World.Verge]()
        func plant(_ x:Double,_ d:Double,_ height:Double,_ radius:Double) {
            let p=at(x,d)
            result.append(World.Verge([p.x,p.y,height,radius,u.x,u.y]))
        }
        for x in [1.32,5.14,8.25,12.07,23.08,27.34,31.72] {plant(x,-0.77,1.04,0.34)}
        for j in 0..<18 {
            let x=16.48+Double(j)*1.055
            if abs(x-21.1)>1 && abs(x-22.88)>0.88 && abs(x-34.4)>1 {plant(x,24.9,0.45+Double(j%4)*0.12,0.43)}
        }
        for d in [11.36,14.55,15.44,17.92,20.07,22.64,23.41] {plant(13.18,d,0.72,0.45)}
        return result
    }
    static func check(_ world:World)throws {
        var plans=[[P]](),triangles=[[[V]]]()
        for i in ranges.indices {
            let b=world.town.buildings.first{$0.id==first+i}!,roof=world.roofs[b.id]!
            plans.append(b.points)
            let p=b.points.reduce(P.zero,+)/4,floor=world.survey.height(p)
            let pts=roof.positions(roof.base,roof.base+floor)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{k in (k...k+2).map{pts[roof.faces[$0]]}})
            precondition(!world.clear(p))
            if i != 2 && i != 6 && i != 8 {
                let sample=i==7 ? p+u*1.7:p
                let hit=world.contact(v(sample,floor+15),v(sample,floor+1))
                precondition(abs((hit?.point.y ?? -100)-pts.last!.y)<0.12,"Seymour roof \(i)")
            }
        }
        try JSONEncoder().encode(plans).write(to:URL(fileURLWithPath:"build/seymour.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/seymour-roofs.json"))
        for j in 0...310 {precondition(world.clear(at(1+Double(j)/10,-2.46)),"Park Street step \(j)")}
        for j in 0...215 {precondition(world.clear(at(34.15+Double(j)*0.006,Double(j)/10-2)),"Court entrance \(j)")}
        for j in 0...202 {precondition(world.clear(at(15+Double(j)/10,20.54)),"Court step \(j)")}
        for x in [3.05,10.33,24.36,29.62] {precondition(!world.clear(at(x,0.21)))}
        for (x,kind) in [(16.60,SurfaceKind.glass),(3.05,.glass),(10.33,.glass),(6.69,.wood)] {
            let y=world.survey.height(at(x,0))+1.48
            let hit=world.contact(v(at(x,-2.4),y),v(at(x,2),y))
            precondition(hit?.material==kind,"Park Street material \(x)")
        }
        print("Verified Seymour Court bounds, four projecting bays, six roofs, four openings and 730 walking positions")
    }
}

extension World {
    func seymourPaving() {
        let p=Seymour.at
        func pave(_ a:Double,_ b:Double,_ d:Double,_ e:Double,_ shade:Int) {
            stoneApron(p(a,d),p(a,e),p(b,e),p(b,d),shade)
        }
        pave(5.93,7.45,-2.12,1.01,0xaa9e8e)
        pave(12.44,21.82,-2.16,2.14,0x928d86)
        pave(26.19,27.8,-2.12,1.02,0xae9e87)
        pave(11.86,32.1,10.48,15.91,0xb5a089)
        pave(11.86,21.83,8.49,10.48,0xb5a089)
        pave(11.86,17.84,15.91,24.28,0xbca88e)
        pave(17.84,35.62,22.49,26.14,0xbca88e)
        pave(11.86,17.84,24.28,26.55,0xbca88e)
        // Continue the dark surface through the taper in the mapped lane.
        // Match the street material, keeping the stone parking strips raised.
        let a=p(17.84,15.91),b=p(35.62,15.91),c=p(35.62,22.49),d=p(17.84,22.49)
        for t in [[a,b,c],[a,c,d]] {
            let lo=PKey(floor(t.reduce(t[0],simd_min)/8)),hi=PKey(floor(t.reduce(t[0],simd_max)/8))
            for x in lo.x...hi.x {for y in lo.y...hi.y {
                streetGrid[PKey(x,y),default:[]].append((t,0.062,.asphalt))
            }}
            surface([t[0],t[2],t[1]],0.062,0x505054,road:true)
        }
    }
}

extension World {
    func seymour(_ b:Building,_ m:Batch) {
        let i=b.id-Seymour.first,r=Seymour.ranges[i],roof=roofs[b.id]!
        let cream=0xeee9df,straw=0xe6dcc6,paint=0xeeeae0,iron=0x27282b,plinth=0x754632
        let brick=[0x9b4832,cream,0x964633,0xb97861,0xb06548,0xa65440,0xb06548,0xad5941,0xa45b41][i]
        let blue=[0x474f5a,0x565e69,0x505663,0x505963,0x555966,0x606772]
        let red=[0xa85841,0xa95d44,0x985140,0x9e583f,0x9f5442,0xa0553e]
        let tiles=(i==0 || i==3) ? red:blue
        let h=r.eave,w=r.hi-r.lo,mid=(r.hi+r.lo)/2
        let f=Front(m,Seymour.at(mid,r.front),-Seymour.u)
        func save(_ start:Int,_ kind:SurfaceKind) {seymourParts.append(CornerPart(m,start,kind))}
        for (a,c) in edges(b.points) {
            m.wall(a,c,-0.89,h,brick)
            let g=Front(m,(a+c)/2,c-a)
            g.box(0,0.008,distance(a,c),0.029,-0.61,0.29,i==1 ? iron:plinth)
        }
        roof.draw(m,h,tiles[0],brick)
        tileCourses(m,roof,tiles,slate:tiles==blue)
        for j in (r.cross ? [1,3]:[0,2]) {
            let a=b.points[j],c=b.points[(j+1)%4],q=Front(m,(a+c)/2,c-a)
            if !(i==7 && j==0 || i==4 && j==3 || i==3 && j==0) {
                q.rod(q.pos(-distance(a,c)/2,0.105,h-0.058),q.pos(distance(a,c)/2,0.105,h-0.058),0.084,iron)
            }
            for x in [-distance(a,c)/2+0.12,distance(a,c)/2-0.12] {
                q.rod(q.pos(x,0.093,0),q.pos(x,0.093,h-0.068),0.048,iron)
            }
        }
        func probe(_ q:Front,_ key:String,_ depth:Double=0.59)->Int {
            residential.register(q,2.72,"seymour/\(i)/"+key,depth:depth)
        }
        func sash(_ q:Front,_ idx:Int,_ x:Double,_ y:Double,_ width:Double,_ height:Double,
                  _ panes:Int=2,_ tint:Int=0xeeeae0) {
            let top=y+height
            q.box(x,0.033,width+0.145,0.086,y-0.064,top+0.064,tint)
            q.box(x,0.083,width+0.235,0.21,y-0.098,y-0.036,paint)
            q.panel(x,0.081,width,y,top,0x36383b)
            windows.add(residential.probes[idx],idx,q,x,width,y,top,idx+Int(abs(x)*31+y*11),inset:0.097)
            seymourParts.append(CornerPart(glassFrom:v(q.point(x-width/2,0.097),m.offset+y),
                to:v(q.point(x+width/2,0.097),m.offset+y),height:height))
            for j in 1..<panes {q.box(x+width*(Double(j)/Double(panes)-0.5),0.109,0.043,0.032,y,top,tint)}
            let divider=y+height*(panes>2 ? 0.68:0.51)
            q.box(x,0.115,width,0.034,divider-0.027,divider+0.028,tint)
        }
        func canopy(_ q:Front,_ x:Double,_ width:Double,_ y:Double,_ tint:Int) {
            let start=m.vert.count,a=x-width/2,c=x+width/2
            let l=q.pos(a,0,y+0.46),r=q.pos(c,0,y+0.46),p=q.pos(c,0.95,y),s=q.pos(a,0.95,y)
            m.quad(l,s,p,r,tint)
            m.tri(l,s,q.pos(a,0,y),tint);m.tri(r,q.pos(c,0,y),p,tint)
            q.box(x,0.47,width,0.96,y-0.1,y,paint)
            for dx in [a+0.18,c-0.18] {q.rod(q.pos(dx,0.11,y-0.51),q.pos(dx,0.72,y-0.09),0.045,iron)}
            save(start,.stone)
        }
        func entry(_ q:Front,_ x:Double,_ hood:Bool=true) {
            let start=m.vert.count
            q.box(x,0.04,1.21,0.1,-0.06,2.34,paint)
            q.box(x,0.102,1.075,0.065,-0.025,2.27,0x22232b)
            for dx in [-0.237,0.237] {
                for y in [0.26,1.22] {q.box(x+dx,0.145,0.388,0.04,y,y+0.79,0x292a32)}
            }
            q.box(x,0.173,0.33,0.036,1.07,1.134,0xbba476)
            q.rod(q.pos(x+0.415,0.15,1.01),q.pos(x+0.415,0.225,1.01),0.05,0xbba476)
            save(start,.wood)
            q.box(x-0.72,0.139,0.12,0.14,1.83,2.06,iron)
            q.box(x-0.72,0.195,0.09,0.063,1.875,2.014,paint)
            if hood {canopy(q,x,2.71,2.56,tiles[1])}
        }
        func gable(_ q:Front,_ x:Double,_ half:Double,_ z:Double,_ eave:Double,_ top:Double,_ reach:Double,_ wall:Int) {
            let start=m.vert.count
            let l=q.pos(x-half,z,eave),p=q.pos(x,z,top),c=q.pos(x+half,z,eave)
            let back=v(q.n*(z-reach),0)
            m.tri(l,c,p,wall)
            m.quad(l,p,p-back,l-back,tiles[1]);m.quad(p,c,c-back,p-back,tiles[1])
            q.rod(l,p,0.094,iron);q.rod(p,c,0.094,iron)
            q.rod(p,p-back,0.066,tiles[2])
            save(start,.stone)
        }
        func stack(_ x:Double,_ d:Double,_ y:Double) {
            let q=Front(m,Seymour.at(x,d),Seymour.u),start=m.vert.count
            q.box(0,0,1.09,0.61,y-0.62,y+0.83,brick)
            q.box(0,0,1.18,0.72,y+0.65,y+0.78,plinth)
            q.box(0,0,1.14,0.69,y+0.83,y+0.9,brick)
            for dx in [-0.23,0.23] {q.rod(q.pos(dx,0,y+0.9),q.pos(dx,0,y+1.15),0.117,0xaa6245,10)}
            save(start,.stone)
        }
        func bay(_ station:Double,_ k:Int) {
            let x=mid-station
            let corners=[qPoint(-1.69,0),qPoint(-0.74,1.31),qPoint(0.74,1.31),qPoint(1.69,0)]
            func qPoint(_ dx:Double,_ z:Double)->P {f.point(x+dx,z)}
            let start=m.vert.count
            for j in 0..<3 {
                let a=corners[j],c=corners[j+1],q=Front(m,(a+c)/2,c-a)
                m.wall(a,c,-0.52,0.57,brick);m.wall(a,c,0.57,5.75,straw)
                for y in [0.56,3.54,5.66] {q.box(0,0.025,distance(a,c)+0.06,0.085,y,y+0.085,cream)}
                barrier(a,c,0.04)
            }
            // The centre of a bay must also reject a spawn or a map jump.
            barrier(f.point(x-1.11,0.65),f.point(x+1.11,0.65),0.51)
            save(start,.stone)
            for j in 0..<3 {
                let a=corners[j],c=corners[j+1],q=Front(m,(a+c)/2,c-a)
                let idx=probe(q,"bay-\(k)-\(j)")
                for y in [0.89,3.89] {sash(q,idx,0,y,1.147,1.415)}
            }
            if i==0 {gable(f,x,1.99,1.53,5.72,7.63,-2.62,0xa65440)}
            else {
                let start=m.vert.count,p=f.pos(x,0,6.53)
                let rim=[f.pos(x-1.91,0,5.73),f.pos(x-0.86,1.52,5.73),
                         f.pos(x+0.86,1.52,5.73),f.pos(x+1.91,0,5.73)]
                for k in 0..<3 {
                    m.tri(rim[k],rim[k+1],p,tiles[k])
                    f.rod(rim[k],rim[k+1],0.058,iron)
                    f.rod(rim[k],p,0.039,tiles[1])
                }
                save(start,.stone)
            }
        }
        switch i {
        case 0,3:
            let redHouse=i==0,idx=probe(f,"street",1.82)
            bay(redHouse ? 3.05:24.36,0);bay(redHouse ? 10.33:29.62,1)
            entry(f,0)
            sash(f,idx,0,3.94,1.25,1.35)
            if redHouse {
                for x in [-1.025,1.025] {sash(f,idx,x,3.94,0.373,1.35,1)}
                stack(5.58,4.76,r.peak)
                // Narrow railings with an opening at the black front door.
                for side in [-1.0,1.0] {
                    let x=side*3.23,z=2.21,start=m.vert.count
                    for y in [0.24,0.98] {f.box(x,z,4.89,0.034,y,y+0.032,iron)}
                    for k in -15...15 {
                        let t=x+Double(k)*0.162
                        f.box(t,z,0.024,0.024,-0.05,1.11,iron)
                    }
                    barrier(f.point(x-2.44,z),f.point(x+2.44,z),0.025)
                    save(start,.metal)
                }
            } else {
                for x in [-2.63,2.63] {
                    f.box(x,0.052,4.81,0.125,5.75,6.53,brick)
                    gable(f,x,2.59,0.17,6.52,9.57,-1.47,brick)
                    let face=Front(m,f.point(0,0.17),f.u)
                    sash(face,idx,x,6.77,1.037,1.24)
                    face.box(x,0.094,1.43,0.135,8.084,8.202,0x964633)
                }
                f.box(0,0.12,1.34,0.6,6.49,7.85,blue[2])
                sash(Front(m,f.point(0,0.42),f.u),idx,0,6.8,1.02,0.89)
                canopy(f,0,1.57,7.84,blue[0])
            }
        case 1:
            let idx=probe(f,"engine")
            let grey=0x9b9d9b
            // The broad former appliance doors are now a glazed screen.
            for x in [-2.41,2.41] {
                sash(f,idx,x,0.45,0.85,2.03,1,grey)
                sash(f,idx,x,3.16,0.85,1.91,1,grey)
            }
            f.box(0,0.062,2.64,0.137,0.1,2.76,grey)
            let screen=Front(m,f.point(0,0.137),f.u)
            sash(screen,idx,0,0.81,2.32,1.75,4,grey)
            sash(screen,idx,0,3.19,2.32,1.93,3,grey)
            for x in [-0.865,-0.29,0.29,0.865] {f.box(x,0.155,0.51,0.06,0.235,0.73,0xadafab)}
            for side in [-1.0,1.0] {
                for x in [1.41,3.22] {
                    let t=side*x
                    f.box(t,0.109,0.35,0.23,-0.25,5.78,cream)
                    f.box(t,0.128,0.41,0.262,-0.27,0.46,iron)
                }
                let a=f.pos(side*3.58,0.147,5.72),p=f.pos(0,0.147,8.99)
                f.rod(a,p,0.091,0x605747)
            }
            for side in [-1.0,1.0] {
                func archPoint(_ j:Int)->V {
                    let t=Double(j)/12
                    return f.pos(side*1.41*(1-t*t),0.172,5.72+1.195*t)
                }
                for j in 0..<12 {f.rod(archPoint(j),archPoint(j+1),0.093,cream)}
            }
            let start=m.vert.count
            f.rod(f.pos(0,0,8.91),f.pos(0,0,9.98),0.033,iron)
            f.rod(f.pos(-0.45,0,9.72),f.pos(0.45,0,9.72),0.025,iron)
            m.tri(f.pos(0.51,0,9.72),f.pos(0.24,0,9.84),f.pos(0.24,0,9.60),iron)
            save(start,.metal)
            let side=Front(m,Seymour.at(r.lo,0.83),Seymour.n)
            entry(side,0,false)
        case 2:
            let link=Front(m,Seymour.at(20.96,2.1),-Seymour.u)
            let idx=probe(link,"link")
            entry(link,0,false);sash(link,idx,0,3.79,1.02,1.27)
        case 4,7:
            let long=i==7,q=long ? f:Front(m,Seymour.at(r.hi,17.4),-Seymour.n)
            let count=long ? 3:2,span=long ? w/3:6.63
            let idx=probe(q,"court")
            for j in 0..<count {
                let x=(Double(j)-Double(count-1)/2)*span
                let side=(j==0 ? 1.0:-1.0),bayX=x-side*0.98
                let lip=Front(m,q.point(0,0.67),q.u)
                let start=m.vert.count
                q.box(bayX,0.32,3.93,0.697,-0.54,2.7,brick)
                save(start,.stone)
                barrier(q.point(bayX-1.955,0.327),q.point(bayX+1.955,0.327),0.33)
                sash(lip,idx,bayX,0.91,2.99,1.32,6)
                entry(q,x+side*2.08,false)
                canopy(q,x,span-0.18,2.61,tiles[2])
                gable(q,bayX,1.82,0.156,4.68,6.29,-2.16,brick)
                let dormer=Front(m,q.point(0,0.156),q.u)
                dormer.box(bayX,-0.082,1.575,0.17,3.87,4.69,brick)
                sash(dormer,idx,bayX,4.06,1.256,1.027,3)
                if long {stack(mid-x,30.345,r.peak)}
                let next=side>0 ? bayX+1.82:bayX-1.82
                q.rod(q.pos(next,0.102,h-0.058),q.pos(x+side*span/2,0.102,h-0.058),0.074,iron)
                // Flush skylights on the slate pitch beside the small gable.
                let a=x+side*1.96,slope=(r.peak-h)/((long ? r.back-r.front:r.hi-r.lo)*0.5)
                func pane(_ dx:Double,_ d:Double)->V {q.pos(a+dx,-d,h+slope*d+0.068)}
                let startGlass=m.vert.count
                let p=[pane(-0.365,1.06),pane(0.365,1.06),pane(0.365,2.01),pane(-0.365,2.01)]
                m.quad(p[0],p[1],p[2],p[3],0x526372)
                save(startGlass,.glass)
                for k in 0...3 {q.rod(p[k],p[(k+1)%4],0.046,iron)}
            }
        case 8:
            let q=Front(m,Seymour.at(r.lo,17.6),Seymour.n)
            let idx=probe(q,"garden")
            for x in [-1.77,1.77] {sash(q,idx,x,0.69,2.15,1.19,3)}
        case 5:
            let q=Front(m,Seymour.at(12.81,r.front),-Seymour.u)
            let idx=probe(q,"corner")
            for x in [-1.63,1.63] {
                sash(q,idx,x,0.84,1.41,1.49)
                sash(q,idx,x,4.42,1.41,1.49)
            }
            entry(q,0)
        default: break
        }
        // Returns seen over the parking court and from the garden.
        if [0,1,3,4,5,6,7].contains(i) {
            let j=i==4 ? 1:2,a=b.points[j],c=b.points[(j+1)%4]
            let q=Front(m,(a+c)/2,c-a),width=distance(a,c)
            let offset=i==0 ? -4.4:(i==5 ? 4.3:(i==4 ? -5.8:0.0))
            let idx=probe(Front(m,q.point(offset,0),q.u),"rear")
            let bays=max(2,Int(width/2.75))
            for k in 0..<bays {
                let x=width*((Double(k)+0.5)/Double(bays)-0.5)
                if i==0 && mid+x>3 || i==5 && (2.55...9.72).contains(mid+x) {continue}
                if i != 4 || abs(x)>3.84 {sash(q,idx,x,0.94,1.257,1.33)}
                if h>5.53 {sash(q,idx,x,3.69,1.257,1.31)}
            }
        }
        if i==3 || i==7 {
            let a=b.points[3],c=b.points[0],q=Front(m,(a+c)/2,c-a)
            let idx=probe(q,"end")
            for y in [0.94,3.77] {sash(q,idx,0,y,0.83,1.29)}
        }
    }
}
