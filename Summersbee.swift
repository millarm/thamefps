import Foundation
import simd

/// Courtyard west of the Windmill Road flats. Metres along the north
/// frontage of OS 2C0A7035-CBF4-4A14-A235-23AB55E42679 and into the site.
enum Summersbee {
    static let first=9500000100
    static let origin=P(-16.73064068,390.30741945)
    static let u=normalize(P(0.96337532,0.26815665)), n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+x*u+d*n}
    struct Range {
        let start:P, end:P, half:Double, eave:Double, ridge:Double
        init(_ x:Double,_ d:Double,_ a:Double,_ b:Double,_ width:Double,_ bottom:Double=5.38,_ top:Double=7.65) {
            start=at(x,d);end=at(a,b);half=width/2;eave=bottom;ridge=top
        }
        var plan:[P] {
            let axis=normalize(end-start),side=P(-axis.y,axis.x)*half
            return [start-side,end-side,end+side,start+side]
        }
        var roof:Roof {
            let v=plan.map{V($0.x,$0.y,0)}+[V(start.x,start.y,ridge-eave),V(end.x,end.y,ridge-eave)]
            return Roof(kind:"gable",base:eave,vertices:v,faces:[0,1,5,0,5,4,4,5,2,4,2,3],
                        edges:[0,1,1,5,5,2,2,3,3,4,4,0])
        }
    }
    // The survey resolves two successive offsets in the east range,
    // a low garden room and a return towards Pearce Court in the south.
    static let wings=[
        Range(-0.45,3.8,24.95,3.8,6.8),
        Range(2.65,-0.45,2.65,17.6,6.15),
        Range(3.42,17.6,3.42,37.05,6.7,5.48,7.96),
        Range(22.28,3.8,22.28,18.65,6.0),
        Range(25.15,17.65,25.15,32.2,6.45),
        Range(3.42,32.15,25.15,32.15,6.48),
        Range(8.86,32.15,8.86,45.55,6.14),
        Range(25.15,23.24,36.3,23.24,6.32),
        Range(36.3,23.24,40.12,23.24,5.92,2.71,4.98)]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        for (i,w) in wings.enumerated() {
            town.buildings.append(Building(id:first+i,name:"Pearce Court",points:w.plan,height:w.eave))
            roofs[first+i]=w.roof
        }
    }
    // Exposed intervals only. Start and end are ordered with the
    // outward normal to the left of the tangent in game coordinates.
    struct Elevation {
        let wing:Int,a:P,b:P,bays:Int,door:Int
        init(_ i:Int,_ x:Double,_ d:Double,_ end:Double,_ far:Double,_ count:Int,_ door:Int = -1) {
            wing=i;a=at(x,d);b=at(end,far);bays=count;self.door=door
        }
    }
    static let walls=[
        Elevation(0,24.95,0.4,5.73,0.4,6,3),Elevation(0,5.73,7.2,19.28,7.2,4),
        Elevation(1,-0.425,0,-0.425,17.6,5,2),Elevation(1,5.725,17.6,5.725,7.2,3),
        Elevation(2,0.07,17.6,0.07,37.05,6,2),Elevation(2,6.77,28.91,6.77,17.6,3),
        Elevation(3,19.28,7.2,19.28,18.65,3),Elevation(3,25.28,17.65,25.28,3.8,4,2),
        Elevation(4,21.925,18.65,21.925,28.91,3),Elevation(4,28.375,32.2,28.375,26.4,2),
        Elevation(5,21.925,28.91,6.77,28.91,5,2),Elevation(5,11.93,35.39,25.15,35.39,4,1),
        Elevation(6,5.79,37.05,5.79,45.55,2),Elevation(6,11.93,45.55,11.93,35.39,3,1),
        Elevation(7,36.3,20.08,28.375,20.08,2),Elevation(7,28.375,26.4,36.3,26.4,2),
        Elevation(8,40.12,26.2,40.12,20.28,1,0),
        Elevation(8,40.12,20.28,36.3,20.28,1),Elevation(8,36.3,26.2,40.12,26.2,1)]
    static func check(_ world:World)throws {
        var triangles=[[V]]()
        for w in wings {
            let base=world.survey.height((w.start+w.end)/2)
            let pts=w.roof.positions(w.eave,base+w.eave)
            for i in stride(from:0,to:12,by:3) {
                triangles.append(w.roof.faces[i...i+2].map{pts[$0]})
            }
            let p=(pts[4]+pts[5])/2
            let hit=world.contact(p+V(0,4,0),p-V(0,3,0))!
            precondition(abs(hit.point.y-p.y)<0.15,"Pearce Court ridge")
            precondition(!world.clear((w.start+w.end)/2))
        }
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/summersbee-roofs.json"))
        try JSONEncoder().encode(wings.map(\.plan)).write(to:URL(fileURLWithPath:"build/summersbee.json"))
        for j in 0...125 {
            let x=Double(j)*0.2
            precondition(world.clear(at(x,-2.16)),"Summerbee Court pavement \(x)")
        }
        for j in [0,2,4,7,11,15] {
            let f=walls[j],w=wings[f.wing],axis=normalize(f.b-f.a),out=P(-axis.y,axis.x)
            let p=f.a+(f.b-f.a)*(0.5/Double(f.bays))
            for y in [1.65,4.2] {
                let h=world.survey.height((w.start+w.end)/2)+y
                precondition(world.contact(v(p+out*1.1,h),v(p-out,h))?.material == .glass,"Court pane \(j)")
            }
        }
        let table=at(45.06,23.24),floor=world.survey.height(table)
        precondition(!world.clear(table) && world.footing(table) == .stone)
        let hit=world.contact(v(table,floor+1.6),v(table,floor+0.3))
        precondition(hit?.material == .wood && abs(hit!.point.y-floor-0.927)<0.002)
        for k in 0...47 {
            let p=at(46.56,8.94+Double(k)*0.2)
            precondition(world.clear(p) && world.footing(p) == .stone,"Garden path")
        }
        let lamp=at(41.74,22.26),h=world.survey.height(lamp)+0.71
        precondition(!world.clear(lamp) && world.contact(v(lamp-u,h),v(lamp+u,h))?.material == .metal)
        precondition(!world.clear(at(43,30.56)))
        print("Checked nine courtyard ridges, twelve glass contacts and the Summerbee Court pavement")
    }
}

extension World {
    func pearceCourt(_ b:Building,_ m:Batch) {
        let i=b.id-Summersbee.first,w=Summersbee.wings[i],roof=w.roof
        let brick=i==4 || i==7 || i==8 ? 0xe1c296:0xb36343
        let white=0xece9db,iron=0x383637
        let pts=roof.positions(w.eave,w.eave)
        roof.draw(m,w.eave,0x64534a,brick,customEaves:true)
        tileCourses(m,roof,[0x675349,0x68544d,0x624f48,0x715950,0x635048,0x6a544b])
        let g=Front(m,w.start,w.end-w.start)
        g.rod(pts[4],pts[5],0.092,0x806253,8)
        for (a,c) in [(0,4),(4,3),(1,5),(5,2)] {
            g.rod(pts[a],pts[c],0.083,white,6)
        }
        for (a,c) in edges(w.plan) {m.wall(c,a,-0.94,w.eave,brick)}
        for (j,wall) in Summersbee.walls.enumerated() where wall.wing==i {
            let f=Front(m,(wall.a+wall.b)/2,wall.b-wall.a)
            let span=distance(wall.a,wall.b),step=span/Double(wall.bays)
            let probe=residential.register(f,i==8 ? 1.65:3.32,"summersbee/\(j)",depth:0.91)
            f.box(0,0.026,span,0.06,-0.46,0.27,0x754632)
            if i != 8 {
                f.box(0,0.086,span,0.2,w.eave-0.17,w.eave+0.035,white)
                f.rod(f.pos(-span/2,0.205,w.eave),f.pos(span/2,0.205,w.eave),0.065,iron)
                let x=span/2-0.16
                f.rod(f.pos(x,0.073,-0.22),f.pos(x,0.073,w.eave-0.33),0.048,iron)
                f.rod(f.pos(x,0.073,w.eave-0.33),f.pos(x,0.205,w.eave),0.048,iron)
            }
            for k in 0..<wall.bays {
                let x=(Double(k)+0.5)*step-span/2
                for level in 0..<(i==8 ? 1:2) {
                    let door=k==wall.door && level==0
                    let width=door ? (i==8 ? 1.22:1.54):((k+j)%3==1 ? 1.12:1.84)
                    let low=door ? 0.14:0.88+Double(level)*2.65,high=2.19+Double(level)*2.65
                    f.box(x,0.039,width+0.13,0.084,low-0.04,high+0.055,white)
                    f.box(x,0.092,width+0.21,0.19,low-0.09,low,0xbfb5a4)
                    let panes=width>1.6 ? 3:2
                    let unit=width/Double(panes)
                    for q in 0..<panes {
                        let cx=x-width/2+(Double(q)+0.5)*unit
                        f.panel(cx,0.087,unit-0.06,low+0.05,high,0x495663)
                        windows.add(residential.probes[probe],probe,f,cx,unit-0.06,low+0.05,high,
                                    j*73+k*5+level,inset:0.092,door:door)
                    }
                    if !door {
                        f.box(x,0.103,width,0.039,high-0.36,high-0.3,white)
                        for t in 0..<12 {
                            let a=x-width/2+(Double(t)+0.5)*width/12
                            f.box(a,0.019,width/12-0.012,0.046,high+0.06,high+0.26,0x98533d)
                        }
                    } else if i==8 {
                        f.box(0,0.12,1.22,0.05,1.02,1.12,white)
                        for s in [-1.0,1.0] {
                            f.box(s*0.095,0.166,0.038,0.07,0.94,1.16,iron)
                            f.box(s*0.805,0.59,0.13,1.18,0,0.41,0x98533d)
                        }
                    } else {
                        f.box(x,0.133,0.04,0.052,0.87,1.19,iron)
                        f.box(x,0.49,2.19,1.04,2.31,2.42,white)
                        let apex=f.pos(x,0,2.99)
                        for s in [-1.0,1.0] {
                            let a=f.pos(x+s*1.12,0,2.43),c=f.pos(x+s*1.12,1.07,2.43)
                            m.tri(a,c,apex,0x594740)
                            f.rod(f.pos(x+s*0.9,0.08,1.83),f.pos(x+s*0.9,0.77,2.34),0.046,white)
                        }
                        m.tri(apex,f.pos(x-1.12,1.07,2.43),f.pos(x+1.12,1.07,2.43),0x6b5750)
                    }
                    summerParts.append(CornerPart(glassFrom:v(f.point(x-width/2,0.092),m.offset+low),
                        to:v(f.point(x+width/2,0.092),m.offset+low),height:high-low))
                }
            }
        }
    }
    func pearcePaths() {
        for wall in Summersbee.walls where wall.door>=0 {
            let p=wall.a+(wall.b-wall.a)*((Double(wall.door)+0.5)/Double(wall.bays))
            let axis=normalize(wall.b-wall.a),side=P(-axis.y,axis.x)
            let reach=wall.wing==0 ? 1.8:2.55
            let a=p-axis*0.77,b=p+axis*0.77
            stoneApron(a,a+side*reach,b+side*reach,b,0xb5ab96)
        }
    }
}

extension World {
    /// Communal terrace east of the low gable. The reference shows
    /// eight rows of square flags, a slatted table and two airers.
    func summerGarden() {
        let at=Summersbee.at
        func path(_ x:Double,_ y:Double,_ a:Double,_ b:Double,_ tint:Int=0xb3aa99) {
            stoneApron(at(x,y),at(x,b),at(a,b),at(a,y),tint)
        }
        for i in 0..<8 {for j in 0..<8 {
            let x=42.67+Double(i)*0.6,y=20.84+Double(j)*0.6
            path(x,y,x+0.6,y+0.6,[0x9c9886,0xb6ac98,0xb3ab96,0xaaa18d,0xbeb29f][(i*i+3*j+i*j)%5])
        }}
        path(45.95,8.35,47.17,17.4)
        path(45.95,18.62,47.17,20.84)
        path(26.9,-0.23,32.96,1.37)
        path(26.9,-3.23,28.5,-0.23)
        path(26.9,1.37,28.5,9.25)
        path(28.5,8.06,37.88,9.25)
        path(36.3,17.4,43.89,18.62)
        path(43.89,17.4,51.74,18.62)
        path(47.47,22.64,50.24,23.84)
        // Vertical boarded fence behind the seating area, with the
        // ends kept clear of the two approaches from Pearce Court.
        for j in 0..<10 {
            let x=32.4+Double(j)*1.86
            let p=at(x,30.56),batch=tile(p),start=batch.vert.count
            let fence=Front(batch,p,Summersbee.u)
            batch.offset=survey.height(p)
            fence.box(-0.88,0,0.10,0.14,-0.23,1.92,0x615044)
            for k in 0..<12 {
                let t=Double(k)*0.147-0.754
                fence.box(t,0,0.148,0.047,-0.19,1.82,[0x79614b,0x7d6953,0x705941][(k+j)%3])
            }
            fence.box(0,0,1.86,0.096,1.82,1.871,0x897260)
            for dx in [-0.62,0.0,0.62] {obstacles.append((fence.point(dx,0),0.18))}
            summerParts.append(CornerPart(batch,start,.wood))
            batch.offset=0
        }
        let centre=at(45.06,23.24),m=tile(centre)
        m.offset=survey.height(centre)+0.137
        defer {m.offset=0}
        let f=Front(m,centre,Summersbee.u),wood=0x875b3b
        let first=m.vert.count
        for j in -5...5 {f.box(0,Double(j)*0.085,2.1,0.077,0.735,0.79,j%2==0 ? wood:0x986944)}
        for s in [-1.0,1.0] {
            f.box(0,0.35*s,1.86,0.07,0.602,0.735,wood)
            for x in [-0.88,0.88] {f.box(x,0.35*s,0.087,0.087,-0.05,0.74,wood)}
            for x in [-0.72,0.0,0.72] {
                let chair=Front(m,f.point(x,s*0.83),-s*f.u)
                for k in -2...2 {
                    let t=Double(k)*0.094
                    chair.box(0,t,0.48,0.082,0.406,0.451,wood)
                    chair.box(0,-0.274,0.5,0.041,0.815+t,0.889+t,0x95623c)
                }
                for side in [-0.213,0.213] {
                    chair.box(side,0.175,0.046,0.046,-0.04,0.41,wood)
                    chair.rod(chair.pos(side,-0.16,-0.04),chair.pos(side,-0.258,1.08),0.033,wood,5)
                }
                obstacles.append((chair.origin,0.29))
            }
        }
        for x in [-0.72,0.0,0.72] {obstacles.append((f.point(x,0),0.43))}
        summerParts.append(CornerPart(m,first,.wood))
        for (x,d) in [(47.16,19.65),(45.47,27.34)] {
            let p=at(x,d),air=Front(m,p,Summersbee.u)
            m.offset=survey.height(p)
            let start=m.vert.count
            air.rod(air.pos(0,0,-0.03),air.pos(0,0,1.91),0.024,0x92908a)
            for j in 0..<4 {
                func line(_ k:Int,_ r:Double)->V {
                    let t=Double(k)*Double.pi/2+0.51
                    return air.pos(cos(t)*r,sin(t)*r,1.52+0.31*r)
                }
                air.rod(line(j,0),line(j,1.45),0.018,0xa9aea4)
                for k in 3...10 {
                    let r=0.144*Double(k)
                    air.rod(line(j,r),line(j+1,r),0.006,0x59988c,4)
                }
            }
            obstacles.append((p,0.032))
            summerParts.append(CornerPart(m,start,.metal))
        }
        let seat=at(39.6,12.42)
        m.offset=survey.height(seat)
        let back=m.vert.count
        Front(m,seat,Summersbee.u).bench(0,0)
        summerParts.append(CornerPart(m,back,.wood))
        for dx in [-0.67,0.0,0.67] {obstacles.append((seat+dx*Summersbee.u,0.26))}
        let g=Front(m,at(40.12,23.24),-Summersbee.n)
        m.offset=survey.height(g.origin)
        for s in [-1.0,1.0] {
            let x=1.89*s
            for j in -2...2 {g.box(x+Double(j)*0.188,0.065,0.03,0.033,0.24,1.76,wood)}
            for j in 0...7 {g.box(x,0.092,0.78,0.035,0.26+Double(j)*0.21,0.29+Double(j)*0.21,wood)}
            for k in 0...3 {g.flowers(x+Double(k-2)*0.18,0.34,0.28+0.06*Double(k%2),k+31)}
        }
        for (x,d) in [(41.74,22.26),(41.98,16.9),(44.71,17.1)] {
            let p=at(x,d),post=Front(m,p,Summersbee.u),start=m.vert.count
            m.offset=survey.height(p)
            post.rod(post.pos(0,0,-0.1),post.pos(0,0,0.96),0.069,0x353942,10)
            post.rod(post.pos(0,0,0.96),post.pos(0,0,1.04),0.056,0x676863,10)
            obstacles.append((p,0.069))
            summerParts.append(CornerPart(m,start,.metal))
        }
    }
}
