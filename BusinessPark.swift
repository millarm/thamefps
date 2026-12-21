import Foundation
import simd

/// OS OpenMap Local SP outlines in game metres. The long loading range
/// changes span and ridge height at the party wall between 15 and 16.
enum Bertie {
    static let north=220455259, south=220455258
    static let range=[P(608.35,784.42),P(746.98,816.75),P(755.03,782.24),
                      P(713.48,772.56),P(711.40,781.53),P(614.30,758.88)]
    static let opposite=[P(587.19,826.52),P(681.82,848.54),P(671.72,892.03),P(577.08,870.00)]
    static let u=normalize(range[1]-range[0]), n=P(-u.y,u.x)
    static let width=distance(range[0],range[1])
    static func at(_ x:Double,_ z:Double)->P {range[0]+u*x+n*z}
    // Ratios from the letting plan, with the wider bays snapped to the
    // change in span. Values are distances from the western corner.
    static let splits=[0.0,15.95,32.01,44.38,56.99,70.99,84.97,99.70,121.03,width]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        for (id,p) in [(north,range),(south,opposite)] {
            let i=town.buildings.firstIndex{$0.id==id}!, old=town.buildings[i]
            town.buildings[i]=Building(id:id,name:old.name,points:p,height:old.height)
            let ground=survey.height(p.reduce(P.zero,+)/Double(p.count))+survey.datum
            let eave=id==north ? 80.32:79.02
            func vertex(_ point:P,_ h:Double)->V {V(point.x,point.y,h-eave)}
            if id==north {
                let join=p[4]-p[3]
                let split=p[4]+join*(dot(p[0]-p[4],n)/dot(join,n))
                var vertices=[V](), faces=[Int](), edges=[Int]()
                func span(_ a:P,_ b:P,_ c:P,_ d:P,_ depth:Double,_ peak:Double,_ slope:Double) {
                    let k=vertices.count
                    func ridge(_ start:P,_ end:P)->P {start+(end-start)*(depth/dot(start-end,n))}
                    func edge(_ q:P)->V {vertex(q,peak-slope*abs(dot(range[0]-q,n)-depth))}
                    vertices += [edge(a),edge(b),vertex(ridge(a,c),peak),vertex(ridge(b,d),peak),edge(c),edge(d)]
                    faces += [0,2,1,1,2,3,2,4,3,3,4,5].map{$0+k}
                    edges += [0,1,5,4].map{$0+k}
                }
                span(p[0],split,p[5],p[4],13.93,83.30,0.213)
                span(split,p[1],p[3],p[2],17.66,84.11,0.212)
                // Only the exposed return belongs to the perimeter. Close
                // the step above the shared wall with vertical flashing.
                func seam(_ depth:Double,_ h:Double)->V {
                    vertex(split-join*(depth/dot(join,n)),h)
                }
                let rear=dot(split-p[4],n)
                vertices += [seam(13.93,84.11-0.212*(17.66-13.93)),
                             seam(17.66,83.30-0.213*(17.66-13.93)),
                             vertex(p[4],84.11-0.212*(rear-17.66))]
                edges += [4,2,2,0,7,9,9,11,10,14]
                faces += [1,6,3,3,6,12,3,12,13,13,12,8,13,8,5,5,8,14]
                roofs[id]=Roof(kind:"gable",base:eave-ground,vertices:vertices,faces:faces,edges:edges)
            } else {
                let axis=normalize(p[1]-p[0]), back=P(-axis.y,axis.x)
                let front=83.684-22.254*0.2064, rear=83.684-(44.65-22.254)*0.2064
                let ridge=[13.83,83.87].map{vertex(p[0]+axis*$0+back*22.254,83.684)}
                roofs[id]=Roof(kind:"hip",base:eave-ground,
                    vertices:[vertex(p[0],front),vertex(p[1],front),vertex(p[2],rear),vertex(p[3],rear)]+ridge,
                    faces:[0,1,5,0,5,4,1,2,5,2,3,4,2,4,5,3,0,4],edges:[0,1,1,2,2,3,3,0])
            }
        }
    }

    static func check(_ world:World) throws {
        struct Export:Encodable {let points:[P], vertices:[V], faces:[Int], base:Double}
        for id in [north,south] {
            let b=world.town.buildings.first{$0.id==id}!, roof=world.roofs[id]!
            let y=world.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))+world.wallHeight(b)
            let profile=Export(points:b.points,vertices:roof.vertices,faces:roof.faces,base:y+world.survey.datum)
            try JSONEncoder().encode(profile).write(to:URL(fileURLWithPath:"build/bertie-\(id).json"))
            let pts=roof.positions(world.wallHeight(b),y)
            for i in stride(from:0,to:roof.faces.count,by:3) {
                let indices=roof.faces[i...i+2]
                let crosswise=cross(pts[indices[i+1]]-pts[indices[i]],pts[indices[i+2]]-pts[indices[i]])
                if abs(crosswise.y)<0.0001 {continue} // vertical flashing
                let p=roof.faces[i...i+2].reduce(V.zero){$0+pts[$1]}/3
                let hit=world.contact(p+V(0,4,0),p-V(0,5,0))!
                precondition(distance(hit.point,p)<0.001 && hit.normal.y>0.9)
            }
        }
        for i in 0..<9 {
            let left=splits[i], right=splits[i+1], shutter=i%2==0 ? right-3.13:left+3.13
            let entrance=shutter+(i%2==0 ? -4.1:4.1)+0.3
            for (x,kind) in [(shutter,SurfaceKind.metal),(entrance,.glass)] {
                let p=at(x,0), y=world.survey.height(p)+1.55
                precondition(world.clear(p+n*1.1) && !world.clear(p-n*0.1))
                let hit=world.contact(v(p+n*1.1,y),v(p-n,y))
                precondition(hit?.material==kind,"Loading bay \(i+9) expected \(kind)")
            }
        }
        print("Verified both Bertie Road roofs, nine shutters, glazed doors and approaches")
    }
}

extension World {
    private func bertieBays(_ f:Front,_ h:Double,_ ground:Double) {
        let m=f.m, blue=0x17559a, metal=0x52646b, frame=0x234463, white=0xe6e1d3
        var start=m.vert.count
        func collect(_ kind:SurfaceKind) {
            loadingParts.append(CornerPart(m,start,kind))
            start=m.vert.count
        }
        let half=Bertie.width/2
        f.panel(0,0.023,Bertie.width,-1.8,h,0x9a583f)
        for y in [2.78,4.59] {f.box(0,0.04,Bertie.width,0.028,y,y+0.078,0xe1c296)}
        collect(.stone)
        f.box(0,0.07,Bertie.width+0.2,0.23,h-0.18,h+0.1,blue)
        collect(.metal)
        for i in 0..<9 {
            let a=Bertie.splits[i]-half, b=Bertie.splits[i+1]-half
            let side=i%2==0 ? -1.0:1.0
            let door=side<0 ? b-3.13:a+3.13, entry=door+4.1*side
            let probe=residential.register(Front(m,f.point((a+b)/2,0.36),f.u),3.25,"bertie/\(i+9)")
            func pane(_ x:Double,_ z:Double,_ w:Double,_ lo:Double,_ hi:Double) {
                windows.add(residential.probes[probe],probe,f,x,w,lo,hi,
                    Int((x+half)*70)+i+Int(lo*30),inset:z,office:true)
            }
            let floor=survey.height(f.point(door,0))-ground
            let top=min(h-0.35,floor+4.63)
            let paint=i==7 ? 0x86bbd6:0x237cc1
            f.box(door,0.066,4.91,0.12,floor-0.42,top+0.21,frame)
            f.panel(door,0.135,4.59,floor-0.4,top,paint)
            for y in stride(from:floor+0.08,to:top,by:0.115) {
                f.panel(door,0.142,4.59,y,y+0.011,0x275b87)
            }
            f.box(door,0.135,4.93,0.27,top,top+0.185,blue)
            f.box(door,0.152,4.64,0.058,floor-0.16,floor+0.085,0x303338)
            for s in [-1.0,1.0] {
                f.box(door+s*2.35,0.145,0.108,0.1,floor-0.32,top,metal)
            }
            f.box(entry,0.062,1.78,0.114,floor-0.36,h-0.18,blue)
            f.box(entry,0.183,1.92,0.36,floor+2.35,floor+2.46,frame)
            f.box(entry,0.146,1.58,0.063,floor+0.05,floor+0.31,metal)
            f.box(entry+side*0.52,0.207,0.043,0.07,floor+0.87,floor+1.23,white)
            f.panel(entry,0.13,1.76,floor+2.64,floor+3.34,frame)
            f.sign(String(i+9),0.94,0.48,0.148,floor+2.99,white,entry)
            f.box(a+0.09,0.098,0.13,0.15,floor-0.43,h,metal)
            for y in [0.61,2.52,4.48] {f.box(a+0.09,0.1,0.18,0.19,y,y+0.056,white)}
            collect(.metal)
            f.box(entry,0.16,0.044,0.032,floor+0.31,floor+2.28,frame)
            f.box(entry,0.16,0.044,0.032,4.66,h-0.31,frame)
            collect(.metal)
            f.panel(entry,0.149,1.46,floor+0.32,floor+2.26,0x344451)
            f.panel(entry,0.146,1.46,4.68,h-0.32,0x344451)
            collect(.glass)
            for s in [-0.37,0.37] {
                pane(entry+s,0.155,0.688,floor+0.33,floor+2.25)
                pane(entry+s,0.152,0.688,4.69,h-0.33)
            }
            let space=b-a-8.32, count=max(2,Int(space/1.53))
            for j in 0..<count {
                let x=entry+side*(1.12+(Double(j)+0.5)*space/Double(count))
                for level in 0...1 {
                    if level==0 && (i==1 || i==5) {continue}
                    let lo=level==0 ? floor+0.94:4.68, hi=level==0 ? floor+2.18:h-0.32
                    f.box(x,0.058,0.94,0.084,lo-0.056,hi+0.055,white)
                    f.box(x,0.112,0.038,0.028,lo,hi,frame)
                    f.box(x,0.112,0.87,0.028,hi-0.3,hi-0.26,frame)
                    collect(.metal)
                    f.panel(x,0.102,0.82,lo,hi,0x344451)
                    collect(.glass)
                    pane(x,0.106,0.808,lo+0.01,hi-0.01)
                }
            }
        }
    }


    func warehouse(_ b:Building)->Bool {
        // Three buildings at the south-west corner are shown as a newer,
        // multi-storey development in the aerial view of Wenman Road.
        if [220455263,729714144,729714172].contains(b.id) {return false}
        return town.industrial.contains(b.id)
    }

    func factoryWall(_ b:Building,_ f:Front,_ width:Double,_ h:Double,_ ground:Double) {
        let cladding=0x9ca6a8, trim=0x4c575c, dark=0x293740
        let paint=[0x456875,0x697778,0x435169][b.id%3]
        let floor=survey.height(f.origin)-ground
        let half=width/2
        let showBays:Bool
        switch b.id {
        case 220455259:showBays=f.n.y>0.85
        case 220455258:showBays=f.n.y < -0.85
        case 220455265,220455266:showBays=f.n.x>0.85
        case 220650987,220650988:showBays=f.n.x < -0.85
        default:showBays=width>=12 && (f.n.x>0.6 || f.n.y>0.65)
        }
        if b.id==Bertie.north && showBays {
            bertieBays(f,h,ground)
            return
        }
        let base=showBays ? 0x9a583f:cladding
        f.panel(0,0.023,width,floor+1.05,h,base)
        f.box(0,0.081,width+0.12,0.19,h-0.21,h+0.08,trim)
        f.box(-half+0.074,0.096,0.156,0.16,floor-0.32,h,trim)
        if !showBays || width<8 || h-floor<3.1 {return}
        let count=b.id==Bertie.south ? 3:max(1,Int((width+2)/15))
        let step=width/Double(count)
        for i in 0..<count {
            let x=(Double(i)+0.5)*step-half
            let doorX=x-step*0.19
            let top=min(h-0.37,floor+4.57)
            let w=min(4.44,step*0.43)
            f.box(doorX,0.092,w+0.29,0.19,floor-0.42,top+0.12,dark)
            f.panel(doorX,0.20,w,floor-0.4,top,paint)
            for y in stride(from:floor+0.1,to:top,by:0.158) {
                f.panel(doorX,0.214,w,y,y+0.018,trim)
            }
            f.box(doorX,0.198,w+0.22,0.37,top,top+0.145,trim)
            let entrance=x+step*0.096
            f.panel(entrance,0.061,1.08,floor-0.16,floor+2.32,paint)
            f.panel(entrance,0.074,0.85,floor+0.84,floor+2.17,0x344451)
            f.box(entrance,0.38,1.68,0.87,floor+2.33,floor+2.42,dark)
            f.panel(entrance,0.09,0.51,floor+1.36,floor+1.67,0xdedbc8)
            for level in 0...1 {
                let bottom=floor+0.96+Double(level)*2.77
                if bottom+1.2>h-0.2 {continue}
                let span=step*0.245
                let mid=x+step*0.31
                f.panel(mid,0.05,span+0.19,bottom-0.09,bottom+1.16,0xd0cec1)
                f.panel(mid,0.067,span,bottom,bottom+1.08,0x344451)
                for j in -1...1 {f.panel(mid+Double(j)*span/4,0.082,0.055,bottom,bottom+1.08,trim)}
            }
            f.box(x+step/2-0.11,0.124,0.118,0.168,floor-0.43,h,trim)
            if b.id==Bertie.south {f.sign(String(20-i),0.72,0.46,0.245,top-0.48,0xeaf0e9,doorX)}
        }
    }

    func businessPark(){
        // Surveyed footprint corners and service road centrelines define the
        // courtyard. The individual parking stripes and cars are illustrative.
        let u=normalize(P(140.11,33.49)), n=P(-u.y,u.x)
        let origin=P(608.03,786.99)
        func pt(_ x:Double,_ z:Double)->P {origin+u*x+n*z}
        func yard(_ x:Double,_ z:Double,_ width:Double,_ depth:Double){
            surface([pt(x,z),pt(x,z+depth),pt(x+width,z+depth),pt(x+width,z)],0.014,0x747676)
        }
        yard(-5,-3.6,152,48.1)
        // Individual stems come from the canopy survey. Keep the low
        // edging and paint clear of the service road and shutter openings.
        var islands=[P]()
        for tree in survey.trees {
            let p=P(tree.x,tree.y), d=p-Bertie.range[0]
            let x=dot(d,Bertie.u), z=dot(d,Bertie.n)
            guard x>0 && x<Bertie.width && z>2 && z<12 else {continue}
            islands.append(P(x,z))
            func ring(_ radius:Double)->[P] {
                (0..<16).map { j in
                    let a=Double(j)*Double.pi/8
                    return Bertie.at(x+radius*cos(a),z+radius*sin(a))
                }
            }
            let bed=ring(1.13), outer=ring(1.29)
            surface(bed,0.049,0x645239)
            let m=tile(p)
            for i in bed.indices {
                let j=(i+1)%bed.count
                func q(_ a:P,_ h:Double)->V {survey.point(a,h)}
                let shade=i%3==0 ? 0x918b80:0xa8a496
                let a=q(outer[i],0.112), b=q(outer[j],0.112)
                let c=q(bed[j],0.112), d=q(bed[i],0.112)
                m.quad(a,b,c,d,shade)
                m.quad(b,a,q(outer[i],0.008),q(outer[j],0.008),0x726f66)
                m.quad(d,c,q(bed[j],0.041),q(bed[i],0.041),0x605c51)
            }
        }
        precondition(islands.count==4)
        for i in 0..<9 {
            let a=Bertie.splits[i], b=Bertie.splits[i+1]
            let sign=i%2==0 ? 1.0:-1.0
            let edge=sign>0 ? a:b
            for j in 0..<Int((b-a-8)/2.55) {
                let x=edge+sign*(Double(j)*2.55+0.38)
                let next=x+sign*2.55
                if islands.contains(where:{distance($0,simd_clamp($0,P(min(x,next),2.1),P(max(x,next),7.1)))<1.38}) {continue}
                for line in [x,next] {
                    ribbon(Bertie.at(line,2.1),Bertie.at(line,7.1),0.084,0.049,0xddd8c9)
                }
                ribbon(Bertie.at(x,2.1),Bertie.at(next,2.1),0.084,0.049,0xddd8c9)
            }
        }
        yard(84,42,63,119)
        yard(145,-29,51,190)
        yard(-4,88,88,42)
        func row(_ start:Double,_ z:Double,_ count:Int,_ seed:Int,_ turn:Bool=false) {
            func bay(_ i:Double,_ depth:Double)->P {
                turn ? pt(start+depth,z+2.59*i):pt(start+2.59*i,z+depth)
            }
            let axis=turn ? u:n
            for j in 0...count {
                ribbon(bay(Double(j),0),bay(Double(j),4.95),0.09,0.047,0xe4ddca)
                if j==count || (j+seed)%4>1 {continue}
                let p=bay(Double(j)+0.5,2.45)
                // Do not block a mapped access lane or place a car in a wall.
                if [-2.0,0.0,2.0].contains(where:{!clear(p+$0*axis)}) {continue}
                if town.roads.contains(where:{road in
                    zip(road.points,road.points.dropFirst()).contains {a,b in
                        let d=b-a,t=min(1,max(0,dot(p-a,d)/max(0.01,dot(d,d))))
                        return distance(p,a+t*d)<road.width/2+2.4
                    }
                }) {continue}
                parkedCar(p,(j+seed)%3==0 ? axis:-axis,[0x48586b,0x963c37,0x474849,0xd9d8d1,0x25364b][(j+seed)%5])
            }
            ribbon(bay(0,0),bay(Double(count),0),0.085,0.047,0xe4ddca)
        }
        for (i,x) in [2.4,16.3,21.3,30.9,35.9,50.4,55.4,70.7,75.7,88.4].enumerated() {
            row(x,19.5,8,i,true)
        }
        row(114.9,23.5,10,2)
        row(114.9,37.4,10,3)
        row(114.9,69.8,10,4)
        row(114.9,104.0,10,5)
        row(114.9,114.6,10,6)
        row(114.9,139.5,10,7)
        row(35.9,115.9,17,4)
        for block in Office.blocks {officeCourt(block)}
    }
}
