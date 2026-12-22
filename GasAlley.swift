import Foundation
import simd

/// North side of East Street. Survey coordinates follow the long rear edge
/// of OS OpenMap Local SP feature 34A647D9-03AD-4C32-844F-163F0DB0A8E9.
enum GasAlley {
    static let first=9500000500
    static let origin=P(342.94444337,260.99178892)
    static let u=normalize(P(0.99952259,0.03089632)),n=P(-u.y,u.x)
    static func at(_ x:Double,_ d:Double)->P {origin+x*u+d*n}
    // Fitted OSM way 98157797, from the carriageway towards Wellington Street.
    static let mouth=P(396.57,280.26),axis=normalize(P(415.6,252.01)-mouth)
    static let left=P(axis.y,-axis.x)
    static func lane(_ s:Double,_ d:Double)->P {mouth+axis*s+left*d}
    struct Block {
        let lo,hi,back,front,eave,peak:Double
        let cross:Bool
        init(_ a:Double,_ b:Double,_ c:Double,_ d:Double,_ h:Double,_ p:Double,_ rotate:Bool=false) {
            lo=a;hi=b;back=c;front=d;eave=h;peak=p;cross=rotate
        }
        var plan:[P] {[at(lo,front),at(hi,front),at(hi,back),at(lo,back)]}
        var roof:Roof {
            var p=plan
            if cross {p.append(p.removeFirst())}
            if lo==garageStart {
                return Roof(kind:"shed",base:eave,
                    vertices:p.enumerated().map {j,q in V(q.x,q.y,j==0 || j==3 ? peak-eave:0)},
                    faces:[0,1,2,0,2,3],edges:[0,1,1,2,2,3,3,0])
            }
            let a=(p[1]+p[2])/2,b=(p[0]+p[3])/2
            let pts=p.map{V($0.x,$0.y,0)} + [V(a.x,a.y,peak-eave),V(b.x,b.y,peak-eave)]
            return Roof(kind:"gable",base:eave,vertices:pts,
                faces:[0,1,4,0,4,5,5,4,2,5,2,3],edges:[0,1,1,4,4,2,2,3,3,5,5,0])
        }
    }
    static let garageStart=59.14
    static let blocks=[
        Block(1.33,41.35,4.14,11.91,5.42,7.83),
        Block(41.35,51.94,3.10,11.86,5.53,8.65),
        Block(51.94,garageStart,-8.60,1.71,5.46,8.25),
        Block(garageStart,62.32,-4.45,1.71,2.61,4.03),
        Block(3.38,7.32,0.58,4.14,4.13,5.43,true),
        Block(11.57,14.93,0.76,4.14,4.14,5.39,true),
        Block(18.47,22.11,0.69,4.14,4.12,5.37,true),
        Block(27.78,31.52,0.42,4.14,4.04,5.50,true),
        Block(36.75,42.57,-0.36,4.14,5.08,6.19,true),
        Block(49.03,51.94,-1.03,3.1,4.69,5.48,true)]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey) {
        for (i,b) in blocks.enumerated() {
            town.buildings.append(Building(id:first+i,name:(2...3).contains(i) ? "Gas Alley":"East Street",points:b.plan,height:b.eave))
            roofs[first+i]=b.roof
        }
        // The tall return at station 28.4 is on the continuous slate ridge.
        for j in survey.trees.indices.reversed() {
            let t=survey.trees[j]
            if inside(P(t.x,t.y),blocks[0].plan) {
                survey.trees.remove(at:j);survey.radii.remove(at:j);survey.crowns.remove(at:j)
            }
        }
    }
    static var shrubs:[World.Verge] {
        var result=[World.Verge]()
        for (s,d,h,r) in [(17.22,1.58,1.48,0.31),(18.93,1.46,1.91,0.37),
                          (19.57,1.51,2.13,0.38),(22.91,1.54,1.76,0.38),
                          (23.7,1.58,1.92,0.39),(24.44,1.65,1.82,0.44),
                          (26.56,-1.84,2.52,0.53),(27.62,-1.84,2.69,0.58)] {
            let p=lane(s,d);result.append(World.Verge([p.x,p.y,h,r,axis.x,axis.y]))
        }
        return result
    }
    static func check(_ world:World)throws {
        var plans=[[P]](),triangles=[[[V]]]()
        for i in blocks.indices {
            let b=world.town.buildings.first{$0.id==first+i}!,roof=world.roofs[b.id]!
            plans.append(b.points)
            let p=b.points.reduce(P.zero,+)/4,floor=world.survey.height(p)
            let pts=roof.positions(roof.base,roof.base+floor)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{k in (k...k+2).map{pts[roof.faces[$0]]}})
            precondition(!world.clear(p))
            let q=i==0 || i==1 ? p+u*1.54:p
            let hit=world.contact(v(q,floor+13),v(q,floor+1))
            let expected=floor+(i==3 ? (blocks[i].eave+blocks[i].peak)/2:blocks[i].peak)
            precondition(abs((hit?.point.y ?? -100)-expected)<0.13,"East Street roof \(i)")
        }
        try JSONEncoder().encode(plans).write(to:URL(fileURLWithPath:"build/east-street.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/east-street-roofs.json"))
        for j in 0...510 {
            let x=1.5+Double(j)/10
            precondition(world.clear(at(x,13.41+max(0,23.66-x)*0.024)),"East Street pavement \(j)")
        }
        for j in 0...264 {
            let s=6+Double(j)/10
            for d in [-0.46,0,0.46] {precondition(world.clear(lane(s,d)),"Gas Alley \(j)")}
        }
        for (s,d,h) in [(10.5,1.0,0.78),(13.8,-1.0,1.69),(27.0,1.0,1.0)] {
            let p=lane(s,0),y=world.survey.height(p)+h
            precondition(!world.clear(lane(s,d)))
            let hit=world.contact(v(p,y),v(lane(s,1.5*d),y))
            precondition(hit?.material == .stone)
        }
        for (x,d,kind) in [(60.73,1.71,SurfaceKind.metal),(58.11,1.71,.wood),(2.43,11.91,.wood),(4.03,11.91,.glass)] {
            let p=at(x,d),y=world.survey.height(p)+1.4
            precondition(world.contact(v(p+n*1.4,y),v(p-n,y))?.material==kind,"East Street opening \(x)")
        }
        print("Verified East Street and Gas Alley, ten roofs, four openings, three wall contacts and 1306 route samples")
    }
}

extension World {
    func gasAlleyApproach() {
        let at=GasAlley.at
        for r in GasAlley.blocks.prefix(2) {
            func kerb(_ x:Double)->Double {12.72+max(0,23.66-x)*0.024}
            stoneApron(at(r.lo,r.front),at(r.lo,kerb(r.lo)),at(r.hi,kerb(r.hi)),at(r.hi,r.front),0x978e82)
        }
        // Low stone garden wall and taller brick boundary on the opposite side.
        // Each section follows the local ground plane without a stair at its end.
        let lane=GasAlley.lane,axis=GasAlley.axis
        func wall(_ a:Double,_ b:Double,_ d:Double,_ high:Double,_ tint:Int) {
            let m=tile(lane((a+b)/2,d)),start=m.vert.count
            let count=Int(ceil((b-a)/1.25)),radius=0.148
            let cap=d>0 ? 0x844c3f:0x70483b
            for j in 0..<count {
                let s=a+(b-a)*Double(j)/Double(count),t=a+(b-a)*Double(j+1)/Double(count)
                let y=survey.height(lane(s,d))+high,z=survey.height(lane(t,d))+high
                for side in [-1.0,1.0] {
                    let p=lane(s,d+side*0.118),q=lane(t,d+side*0.118)
                    if side>0 {m.quad(v(q,z-high-0.36),v(p,y-high-0.36),v(p,y),v(q,z),tint)}
                    else {m.quad(v(p,y-high-0.36),v(q,z-high-0.36),v(q,z),v(p,y),tint)}
                }
                for k in 0..<9 {
                    func edge(_ x:Double,_ h:Double,_ l:Int)->V {
                        let angle=Double(l)*Double.pi/9
                        return v(lane(x,d+radius*cos(angle)),h+0.115*sin(angle))
                    }
                    m.quad(edge(s,y,k),edge(t,z,k),edge(t,z,k+1),edge(s,y,k+1),j%3==0 ? 0x75463b:cap)
                }
                if j==0 || j==count-1 {
                    let x=j==0 ? s:t,h=j==0 ? y:z
                    m.wall(lane(x,d-0.118),lane(x,d+0.118),h-high-0.36,h,tint)
                }
            }
            barrier(lane(a,d),lane(b,d),0.122)
            alleyParts.append(CornerPart(m,start,.stone))
        }
        wall(6.32,18.23,1.096,1.305,0xb6a993)
        wall(18.23,32.9,1.096,1.87,0x98533d)
        wall(6.42,33.85,-1.108,2.08,0x93553e)
        let centre=lane(10.67,1.096),m=tile(centre),start=m.vert.count
        m.offset=survey.height(centre)
        let f=Front(m,centre,axis)
        f.box(0,0.135,1.015,0.058,0.829,1.153,0xe5e2d8)
        f.box(0,0.168,0.983,0.017,0.846,1.136,0x19181d)
        f.sign("GAS ALLEY",0.896,0.169,0.181,0.956,0xf3efe4)
        f.sign("SOUTH OXFORDSHIRE D.C.",0.394,0.042,0.181,1.084,0xe6e1d3)
        for x in [-0.46,0.46] {f.circle(x,0.18,1.093,0.009,0xbbb8a7)}
        alleyParts.append(CornerPart(m,start,.metal))
        m.offset=0
        stoneApron(at(52.06,1.71),at(52.06,3.81),at(60.74,3.81),at(62.1,1.71),0x9b9082)
    }
}

extension World {
    func eastStreetHomes(_ b:Building,_ m:Batch) {
        let i=b.id-GasAlley.first,r=GasAlley.blocks[i],h=r.eave
        let width=r.hi-r.lo,mid=(r.hi+r.lo)/2
        let f=Front(m,GasAlley.at(mid,r.front),GasAlley.u)
        let brick=[0x98533d,0x964f3a,0xb06548,0xb06548,0x9d5740,0x98533d,0x99553c,0xa45b41,0x98533d,0xa65a3f][i]
        let white=0xe6e1d3,iron=0x323234
        let slate=[0x4a4b50,0x52565e,0x5a5a62,0x57595b,0x5a5c60,0x5e5e67]
        let roof=r.roof
        roof.draw(m,h,slate[1],brick)
        tileCourses(m,roof,slate,slate:true)
        func save(_ from:Int,_ material:SurfaceKind) {alleyParts.append(CornerPart(m,from,material))}
        for (j,pair) in edges(b.points).enumerated() {
            let (a,c)=pair,q=Front(m,(a+c)/2,c-a),w=distance(a,c)
            m.wall(a,c,-0.65,h,brick)
            q.box(0,0.008,w,0.026,-0.26,0.335,0x754632)
            if (i==3 && j==1) || (i != 3 && j%2==(r.cross ? 1:0)) {
                q.box(0,0.046,w,0.098,h-0.155,h-0.023,0x4a3935)
                q.rod(q.pos(-w/2,0.124,h-0.054),q.pos(w/2,0.124,h-0.054),0.068,iron)
                for x in [-w/2+0.17,w/2-0.17] {
                    q.rod(q.pos(x,0.102,0),q.pos(x,0.102,h-0.074),0.05,iron)
                }
            }
        }
        if i==3 {
            let start=m.vert.count
            f.box(0,0.037,2.52,0.084,-0.08,2.364,iron)
            f.box(0,0.086,2.382,0.044,0.04,2.255,0x16387e)
            for k in -2...2 {
                for j in 0..<4 {
                    let x=0.46*Double(k),y=0.15+0.51*Double(j)
                    f.box(x,0.114,0.388,0.022,y,y+0.424,0x123169)
                    f.box(x,0.13,0.35,0.017,y+0.02,y+0.404,0x183a7d)
                }
            }
            f.box(0,0.154,0.092,0.051,1.33,1.47,iron)
            f.rod(f.pos(0,0.165,1.41),f.pos(0,0.222,1.41),0.041,0xc0ad8e)
            save(start,.metal)
            // Timber trellis and climbing stems over the blue door.
            for j in -5...5 {f.box(Double(j)*0.141,0.091,0.03,0.032,2.47,2.98,0x81543e)}
            for j in 0...4 {
                let y=2.485+Double(j)*0.116
                f.box(0,0.116,1.54,0.04,y,y+0.038,0xa26548)
            }
            f.rod(f.pos(-width/2,0.056,r.peak),f.pos(width/2,0.056,h),0.068,0x595353)
            for side in [-1.0,1.0] {
                for j in 0..<23 {
                    let y=0.13+Double(j)*0.105
                    let x=side*(1.281+0.056*cos(y*6))
                    f.rod(f.pos(x,0.14,y),f.pos(x+0.033*side,0.148,y+0.138),0.018,0x544336)
                    for k in 0..<4 {
                        let t=Double(j*43+k*19),dx=0.108*cos(t),dy=0.085*sin(t)
                        let a=f.pos(x+dx,0.182+0.059*sin(t),y+dy)
                        m.tri(a,a+v(f.u*0.075,0.04),a+v(f.n*0.075,0.106),[0x536939,0x415531,0x395633,0x778040][k])
                    }
                }
            }
            for k in 0..<4 {
                f.flowers(-1.32+0.184*Double(k),0.213,2.573+0.074*Double(k%2),9+k)
                f.flowers(1.37,0.21,2.31-Double(k)*0.209,19+k)
            }
            return
        }
        func elevation(_ q:Front,_ name:String)->Elevation {
            let probe=residential.register(q,min(3.2,h-1),"gas/\(i)/"+name,depth:0.73)
            return Elevation(f:q,world:self,probe:probe)
        }
        func sash(_ e:Elevation,_ x:Double,_ y:Double,_ w:Double,_ height:Double,_ cols:Int) {
            let t=y+height,q=e.f
            q.box(x,0.035,w+0.236,0.094,t+0.03,t+0.196,0x754632)
            for j in -5...5 {
                let step=(w+0.213)/11
                q.box(x+step*Double(j),0.085,step-0.008,0.021,t+0.035,t+0.188,0x9b4832)
            }
            e.window(x,0.058,w,y,t,cols,2,white)
            alleyParts.append(CornerPart(glassFrom:v(q.point(x-w/2,0.079),m.offset+y),
                to:v(q.point(x+w/2,0.079),m.offset+y),height:height))
        }
        func door(_ e:Elevation,_ x:Double,_ colour:Int,_ hood:Bool=false) {
            let start=m.vert.count,q=e.f
            e.door(x,0.061,0.936,2.259,colour)
            save(start,.wood)
            q.arch(x,0.099,2.34,0.558,0.083,0.138,0x793d2e)
            if hood {
                let start=m.vert.count
                q.box(x,0.36,1.69,0.78,2.464,2.566,0x463a34)
                for k in 0..<5 {
                    let y=2.56+0.097*Double(k),z=0.725-Double(k)*0.155
                    q.box(x,z,1.72,0.202,y,y+0.104,slate[k])
                }
                save(start,.stone)
            }
        }
        if i<2 {
            let count=i==0 ? 10:2,span=width/Double(count)
            let palette=[0x28382f,0x56352f,0x273b4d,0x343238,0x695a4a,0x3c4745]
            for k in 0..<count {
                let side=k%2==0 ? -1.0:1.0
                let x=(Double(k)+0.5)*span-width/2,offset=mid+x
                let q=Front(m,f.point(x,0),f.u)
                let e=elevation(q,"street-\(k)")
                let colour=[0x98533d,0x9f5340,0x964f3a,0x99553c,0xa45b41][k%5]
                q.panel(0,0.017,span-0.003,0.342,h-0.15,colour)
                let opening=i==0 ? 1.36:1.72,dx=i==0 ? 0.712:0.94
                door(e,side*(span/2-1.10),palette[(k+i*3)%palette.count],i==1)
                sash(e,-side*dx,0.854,opening,1.439,k%3==0 ? 3:2)
                sash(e,-side*dx,3.54,opening-0.117,1.35,2)
                if i==1 {sash(e,side*1.54,3.56,0.766,1.29,1)}
                if k%2==0 {
                    let start=m.vert.count
                    e.chimney(span/2,-(r.front-r.back)/2,r.peak-0.52,r.peak+0.914,2)
                    save(start,.stone)
                } else if k<count-1 {
                    q.rod(q.pos(span/2,0.13,0),q.pos(span/2,0.13,h-0.056),0.047,iron)
                }
                if i==0 && [0,2,4,6,8].contains(k) {
                    let g=Front(m,GasAlley.at(offset-1.25,r.back),-GasAlley.u)
                    let rear=elevation(g,"rear-\(k)")
                    for y in [0.85,3.42] {sash(rear,0,y,0.91,1.187,2)}
                }
            }
            if i==1 {
                let side=Front(m,GasAlley.at(r.hi,8.35),-GasAlley.n)
                let e=elevation(side,"end")
                sash(e,0,3.83,0.85,1.164,2)
            }
        } else if i==2 {
            let e=elevation(f,"house")
            door(e,58.11-mid,0x35262a,true)
            for x in [-2.267,0.045] {
                sash(e,x,0.884,1.35,1.46,3)
                sash(e,x,3.547,1.28,1.33,2)
            }
            sash(e,2.34,3.59,0.95,1.29,2)
            let back=elevation(Front(m,GasAlley.at(mid,r.back),-GasAlley.u),"garden")
            for x in [-2.18,0,2.18] {
                sash(back,x,0.95,1.222,1.335,2)
                sash(back,x,3.48,1.222,1.335,2)
            }
        } else {
            let back=elevation(Front(m,GasAlley.at(mid,r.back),-GasAlley.u),"return")
            if width>3.1 {
                door(back,-0.785,0x45473c)
                sash(back,0.721,0.88,1.02,1.249,2)
            } else {sash(back,0,0.88,1.14,1.28,2)}
            sash(back,0,h-1.33,1.12,1.192,2)
        }
    }
}
