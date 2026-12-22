import Foundation
import simd

/// Michaelis Road entrance and the separate range on Old Union Way.
/// Reuse the survey frame on the axis of the former workhouse.
enum Lodges {
    static let first=9500000300
    static let at=College.at
    static let centres=[at(136.48,24.64),at(136.18,35.28)]
    static let radius=1.61, eave=3.98, peak=5.19
    static func radial(_ i:Int)->P {
        let a=Double(i)*Double.pi/4
        return College.u*cos(a)+College.n*sin(a)
    }
    static func octagon(_ centre:P)->[P] {
        (0..<8).map {centre+(radial($0)+radial($0-1))*radius/(1+sqrt(0.5))}
    }
    static func cap(_ p:P)->Roof {
        let plan=octagon(p)
        return Roof(kind:"hip",base:eave,
                    vertices:plan.map{V($0.x,$0.y,0)}+[V(p.x,p.y,peak-eave)],
                    faces:(0..<8).flatMap {[$0,8,($0+1)%8]},
                    edges:(0..<8).flatMap {[$0,($0+1)%8]})
    }
    struct Range {
        let a,b:P,width:Double,base:Double,rise:Double
        init(_ x:Double,_ d:Double,_ end:Double,_ far:Double,_ w:Double,_ h:Double,_ top:Double) {
            a=at(x,d);b=at(end,far);width=w;base=h;rise=top-h
        }
        var plan:[P] {
            let axis=normalize(b-a),r=P(-axis.y,axis.x)*(width/2)
            return [a+r,b+r,b-r,a-r]
        }
        var roof:Roof {
            Roof(kind:"gable",base:base,vertices:plan.map {V($0.x,$0.y,0)} +
                 [V(a.x,a.y,rise),V(b.x,b.y,rise)],
                 faces:[0,5,1,0,4,5,4,2,5,4,3,2],edges:[0,1,1,5,5,2,2,3,3,4,4,0])
        }
    }
    // One long ridge, three lower ranges around an open court and
    // two taller gables flanking the gap at Priest End.
    static let ranges=[
        Range(68.96,73.85,97.18,73.85,8.94,5.62,8.86),
        Range(100.46,68.09,100.95,85.83,5.21,3.04,5.12),
        Range(100.1,68.37,129.54,65.94,4.76,2.52,4.42),
        Range(100.12,86.84,121.34,87.05,3.05,2.58,4.18),
        Range(129.57,64.57,129.57,74.59,7.69,5.09,8.56),
        Range(129.29,78.77,129.29,85.05,7.62,5.13,8.59)]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        for (i,p) in centres.enumerated() {
            town.buildings.append(Building(id:first+i,name:"Entrance Lodge",points:octagon(p),height:eave))
            roofs[first+i]=cap(p)
        }
        for (i,r) in ranges.enumerated() {
            let key=first+2+i
            town.buildings.append(Building(id:key,name:i==0 ? "Old Union Way":"Priest End",points:r.plan,height:r.base))
            roofs[key]=r.roof
        }
    }
    static func check(_ world:World)throws {
        var plans=[[P]](),triangles=[[[V]]]()
        for j in 0..<(centres.count+ranges.count) {
            let b=world.town.buildings.first{$0.id==first+j}!, roof=world.roofs[b.id]!
            plans.append(b.points)
            let p=b.points.reduce(P.zero,+)/Double(b.points.count),floor=world.survey.height(p)
            let pts=roof.positions(roof.base,roof.base+floor)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{k in (k...k+2).map{pts[roof.faces[$0]]}})
            precondition(!world.clear(p))
            let hit=world.contact(v(p,floor+13),v(p,floor+1))
            precondition(abs((hit?.point.y ?? -100)-pts.last!.y)<0.12,"Lodge roof \(j)")
            if j<2 {
                for face in [4,j==0 ? 2:6,j==0 ? 3:5] {
                    let dir=radial(face),h=floor+1.49
                    let contact=world.contact(v(p+dir*2.6,h),v(p,h))
                    precondition(contact?.material == (face%2==1 ? .wood:.glass),"Lodge opening \(j) \(face)")
                }
            }
        }
        try JSONEncoder().encode(plans).write(to:URL(fileURLWithPath:"build/lodges.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/lodges-roofs.json"))
        for p in [at(131.25,29.28),at(130.62,30.96),at(145.7,30),at(64.4,64.6),at(142.2,76.4)] {
            precondition(world.clear(p))
        }
        for j in 0...140 {
            let x=128+Double(j)*0.1
            for d in [26.69,29.88,33.11] {precondition(world.clear(at(x,d)),"Michaelis route \(x) \(d)")}
        }
        for j in 0...124 {
            let x=65+Double(j)*0.2
            precondition(world.clear(at(x,67.87+(x-65)*0.022)),"Old Union footway \(x)")
        }
        for j in 0...100 {precondition(world.clear(at(115+Double(j)*0.22,76.68)))}
        print("Verified both octagons, six lodge openings, eight roofs and 649 pedestrian samples")
    }
}

extension World {
    func entranceLodge(_ b:Building,_ m:Batch) {
        let i=b.id-Lodges.first,p=Lodges.centres[i],h=Lodges.eave,roof=Lodges.cap(p)
        let stone=0xb6a993,brick=0x9e503d,ivory=0xe6d9c0,slate=0x535960
        let outer=1.13
        let rim=b.points.map{p+($0-p)*outer}
        let overhang=Roof(kind:roof.kind,base:h,vertices:rim.map{V($0.x,$0.y,0)}+[V(p.x,p.y,Lodges.peak-h)],
                          faces:roof.faces,edges:roof.edges)
        overhang.draw(m,h,slate,brick)
        tileCourses(m,overhang,[0x555a61,0x64666a,0x5d6167,0x5a5d65,0x535963,0x65696e],slate:true)
        for (j,pair) in edges(b.points).enumerated() {
            let (a,c)=pair,f=Front(m,(a+c)/2,c-a),w=distance(a,c)
            let drive=j==(i==0 ? 2:6),door=j==(i==0 ? 3:5)
            let next=rim[(j+1)%8]
            m.wall(a,c,-0.65,0.84,stone)
            m.wall(a,c,0.84,h,brick)
            m.wall(rim[j],next,h-0.085,h,0x454143)
            m.quad(v(a,h-0.083),v(c,h-0.083),v(next,h-0.083),v(rim[j],h-0.083),0x6a5650)
            f.rod(v(rim[j],h+0.036),v(p,Lodges.peak+0.04),0.039,0x9c9b95,7)
            f.box(0,0.035,w+0.064,0.088,2.93,3.005,0xd4c5a6)
            f.box(0,0.027,w+0.043,0.063,3.78,3.85,0x854433)
            f.box(0,0.057,w+0.079,0.136,3.88,3.956,brick)
            for k in -4...4 {f.box(Double(k)*0.145,0.058,0.076,0.12,3.68,3.8,0xb36343)}
            if door {
                f.box(0,0.04,1.08,0.099,-0.07,2.27,ivory)
                let start=m.vert.count
                for k in -4...4 {
                    let x=Double(k)*0.106
                    f.box(x,0.108,0.104,0.062,-0.01,2.2-0.15*x*x,k%2==0 ? 0x263967:0x273b6b)
                }
                f.box(-0.334,0.15,0.073,0.025,0.93,1.17,0x343233)
                f.rod(f.pos(-0.333,0.15,1.08),f.pos(-0.333,0.214,1.08),0.043,0xa48b57)
                lodgeParts.append(CornerPart(m,start,.wood))
                f.arch(0,0.116,2.215,0.535,0.066,0.133,0x854433)
                f.box(0,0.087,0.15,0.18,3.28,3.43,0x363535)
                f.box(0,0.16,0.126,0.11,3.23,3.33,0xddd4bc)
            } else if drive || j==4 {
                if drive {
                    for side in [-1.0,1.0] {f.box(side*0.57,0.066,0.19,0.138,0.61,2.82,brick)}
                    for k in -4...4 {f.box(Double(k)*0.11,0.083,0.063,0.122,2.64,2.76,brick)}
                    f.box(0,0.068,w,0.141,2.76,2.87,brick)
                }
                let index=residential.register(f,1.65,"lodge/\(i)/\(j)",depth:0.62)
                f.box(0,0.039,0.674,0.092,1.02,2.28,ivory)
                f.box(0,0.078,0.86,0.232,0.94,1.026,0xd2c4ac)
                f.arch(0,0.081,2.257,0.346,0.055,0.127,0x864532)
                f.panel(0,0.091,0.58,1.073,2.213,0x414b51)
                windows.add(residential.probes[index],index,f,0,0.58,1.073,2.213,j*7+i,inset:0.098)
                f.box(0,0.114,0.026,0.043,1.06,2.23,ivory)
                for k in 1...3 {
                    let y=1.073+0.285*Double(k)
                    f.box(0,0.113,0.598,0.045,y-0.013,y+0.013,ivory)
                }
                lodgeParts.append(CornerPart(glassFrom:v(f.point(-0.29,0.098),m.offset+1.073),
                    to:v(f.point(0.29,0.098),m.offset+1.073),height:1.14))
            }
        }
        let finial=Front(m,p,College.u)
        finial.rod(v(p,5.12),v(p,5.31),0.092,0x88847b,12)
        func ball(_ k:Int,_ j:Int)->V {
            let a=Double(j)*Double.pi/7,t=Double(k)*Double.pi/7
            return finial.pos(0.126*sin(t)*cos(a),0.126*sin(t)*sin(a),5.37+0.126*cos(t))
        }
        for k in 0..<7 {for j in 0..<14 {m.quad(ball(k,j),ball(k,j+1),ball(k+1,j+1),ball(k+1,j),0x99978f)}}
    }
}

extension World {
    func unionCourt() {
        let p=Lodges.at
        stoneApron(p(103.2,75.2),p(136.81,75.2),p(136.64,78.1),p(103.2,78.1),0x998e81)
        // Follow the surveyed pavement, which is oblique to the front walls.
        for (x,d) in [(133.4,65.82),(133.1,79.82)] {
            let end=141.3-0.0597*d
            stoneApron(p(x,d-0.71),p(end+0.04,d-0.71),p(end-0.04,d+0.71),p(x,d+0.71),0xa19788)
        }
        stoneApron(p(103.4,70.6),p(123.4,70.6),p(123.4,75.2),p(103.4,75.2),0xaba091)
    }

    func unionRange(_ b:Building,_ m:Batch) {
        let i=b.id-Lodges.first-2,r=Lodges.ranges[i],h=r.base,tall=h>5
        let paint=0xe6dcca,iron=0x363539,brick=[0xa45b41,0x964633,0x98533d,0x914931,0x9e503d,0xb06548][i]
        let tiles=i==0 || i==5 ? [0x55595d,0x57595c,0x626368,0x52555d,0x595c5e,0x64666a]:
            [0x7d4637,0x834f40,0x80483e,0x915344,0x78483f,0x74433b]
        r.roof.draw(m,h,tiles[0],brick)
        tileCourses(m,r.roof,tiles,slate:i==0 || i==5)
        let ridge=Front(m,r.a,r.b-r.a),peak=h+r.rise
        ridge.rod(v(r.a,peak),v(r.b,peak),0.103,tiles[1])
        let stacks=[[0.84,9.54,20.54,26.54],[],[],[],[1.93],[0.68]][i]
        for x in stacks {
            ridge.box(x,0,0.84,0.64,peak-0.58,peak+0.78,brick)
            ridge.box(x,0,0.95,0.75,peak+0.63,peak+0.73,0x743c30)
            ridge.box(x,0,0.92,0.72,peak+0.78,peak+0.85,0xb7a990)
            for dx in [-0.202,0.202] {
                ridge.rod(ridge.pos(x+dx,0,peak+0.85),ridge.pos(x+dx,0,peak+1.26),0.129,0xa75a3f,10)
                ridge.rod(ridge.pos(x+dx,0,peak+1.2),ridge.pos(x+dx,0,peak+1.28),0.153,0x844734,10)
            }
        }
        for (j,pair) in edges(b.points).enumerated() {
            let (a,c)=pair,f=Front(m,(a+c)/2,c-a),w=distance(a,c)
            m.wall(a,c,-0.75,h,brick)
            f.box(0,0.012,w,0.045,-0.51,0.28,0x754632)
            if j%2==0 {
                f.box(0,0.052,w,0.119,h-0.17,h-0.021,paint)
                f.rod(f.pos(-w/2,0.13,h-0.07),f.pos(w/2,0.13,h-0.07),0.066,iron)
                for x in [-w/2+0.16,w/2-0.16] {f.rod(f.pos(x,0.118,0),f.pos(x,0.118,h-0.07),0.047,iron)}
            }
            guard j==0 || (j==2 && i != 1) || (i==0 && j==3) ||
                (i==4 && j==1) || (i==5 && j==3) else {continue}
            // Limit the bays to the exposed portions of the courtyard walls.
            var lo=0.0,hi=w
            if i==1 {lo=3;hi=w-1}
            if i==2 {lo=3.55;hi=w-4.1}
            if i==3 {lo=3.65}
            if i==4 && j==2 {hi=4.2}
            if i==5 && j==2 {lo=0.6}
            if j==2 && (i==2 || i==3) {(lo,hi)=(w-hi,w-lo)}
            let bays=Int(((hi-lo)/2.38).rounded()),mid=(lo+hi-w)/2
            let probe=residential.register(Front(m,f.point(mid,0),f.u),tall ? 2.85:1.55,"union-east/\(i)/\(j)",depth:0.62)
            for k in 0..<bays {
                let x=lo-w/2+(Double(k)+0.5)*(hi-lo)/Double(bays)
                for level in 0..<(tall ? 2:1) {
                    let door=level==0 && j%2==0 && (i==0 ? k%3==1:k%4==0)
                    if door {
                        let start=m.vert.count,colour=[0x35453d,0x3e4950,0x743e38,0x353c46][(k+i)%4]
                        f.box(x,0.049,1.12,0.115,-0.12,2.18,paint)
                        f.box(x,0.109,0.95,0.051,-0.08,2.11,colour)
                        for dx in [-0.214,0.214] {
                            for y in [0.19,1.12] {f.box(x+dx,0.145,0.34,0.031,y,y+0.756,colour)}
                        }
                        f.box(x,0.176,0.27,0.034,0.948,1.015,0xbaa16b)
                        f.rod(f.pos(x+0.35,0.149,1.12),f.pos(x+0.35,0.225,1.12),0.048,0xc3aa74)
                        lodgeParts.append(CornerPart(m,start,.wood))
                        f.box(x,0.13,1.38,0.48,2.206,2.291,tiles[0])
                        continue
                    }
                    let y=level==0 ? 0.81:h-1.66,top=y+1.29,width=1.028
                    f.box(x,0.04,1.16,0.097,y-0.055,top+0.068,paint)
                    f.box(x,0.083,1.31,0.223,y-0.112,y-0.032,0xd1bea0)
                    for q in -5...5 {f.box(x+0.114*Double(q),0.023,0.109,0.064,top+0.068,top+0.241,0x844231)}
                    f.panel(x,0.094,width,y,top,0x393d43)
                    windows.add(residential.probes[probe],probe,f,x,width,y,top,level*37+k+i*5,inset:0.11)
                    lodgeParts.append(CornerPart(glassFrom:v(f.point(x-width/2,0.11),m.offset+y),
                        to:v(f.point(x+width/2,0.11),m.offset+y),height:top-y))
                    for dx in [-0.17,0.17] {f.box(x+dx,0.124,0.024,0.023,y,top,paint)}
                    for q in 1...3 {
                        let t=y+(top-y)*Double(q)/4
                        f.box(x,0.13,width,0.033,t-0.014,t+(q==2 ? 0.041:0.013),paint)
                    }
                }
            }
        }
    }
}
