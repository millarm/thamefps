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
    // Metres east from the west gable. The letting diagram establishes the
    // order, but the openings in the aerial do not alternate at every unit.
    static let splits=[0.0,15.95,32.46,44.38,56.99,70.99,84.97,99.70,120.30,width]
    static let doors=[12.82,29.88,35.04,54.35,59.85,82.01,87.99,117.10,123.35]
    static let entries=[9.02,26.16,39.96,49.17,65.53,76.43,93.65,111.64,128.86]
    static let windows:[[Double]]=[
        [1.71,3.54,5.37,7.20],[18.31,20.36,22.41,24.46],
        [41.76,43.32],[45.72,47.44],[67.42,69.28],[72.55,74.53],
        [95.23,97.18,98.78],[101.20,103.15,105.20,107.14,109.17],
        [132.06,133.87,135.77,137.76,139.54]]
    static let slots=[[-1.42,0.0,1.42],[-1.61,-0.805,0,0.805,1.61]]
    static func stalls(_ i:Int)->[Double] {
        let left=entries[i]<doors[i]
        let extent=left ? entries[i]-splits[i]:splits[i+1]-entries[i]
        let count=max(0,Int((extent-1.42)/2.55))
        return (0..<count).map {k in
            let dx=0.25+2.55*Double(k)
            return left ? splits[i]+dx:splits[i+1]-dx-2.55
        }
    }
    // Approximate occupancy in the IPIF aerial, indexed by unit and by
    // stall from the party wall. Preserve the two open spaces at Unit 16.
    static let parked:[(unit:Int,slot:Int,outward:Bool,paint:Int)]=[
        (9,0,true,0x243b59),(9,1,false,0xe0dfd7),(10,2,true,0xdedfdc),
        (13,0,false,0x863a34),(14,0,true,0x304c70),(15,0,false,0x483e49),
        (16,2,true,0xb7bdc3),(16,3,false,0x303743)]
    static let beds=[(0.20,7.36,8.52),(95.25,110.18,1.02)]
    static func planting(_ survey:Survey)->[World.Verge] {
        var plants=[World.Verge]()
        for (start,end,z) in beds {
            let count=Int(ceil((end-start)/1.8))
            for j in 0..<count {
                let p=at(start+(Double(j)+0.5)*(end-start)/Double(count),z)
                plants.append(World.Verge([p.x,p.y,0.96+0.07*cos(p.x*3),0.56,u.x,u.y],alongScale:0.83))
            }
        }
        for p in islands(survey) {
            // Give each shrub its own stem either side of the tree.
            for side in [-0.48,0.48] {
                let q=at(p.x+side,p.y)
                plants.append(World.Verge([q.x,q.y,0.62,0.74,u.x,u.y],alongScale:0.38))
            }
        }
        return plants
    }
    static func islands(_ survey:Survey)->[P] {
        survey.trees.compactMap { tree in
            let d=P(tree.x,tree.y)-range[0]
            let x=dot(d,u), z=dot(d,n)
            return x>0 && x<width && z>2 && z<12 ? P(x,z):nil
        }
    }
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
        try JSONEncoder().encode([doors,entries,splits]).write(to:URL(fileURLWithPath:"build/bertie-openings.json"))
        for i in 0..<9 {
            let shutter=doors[i], entrance=entries[i]+0.3
            precondition(shutter-2.46>splits[i] && shutter+2.46<splits[i+1])
            for x in stalls(i) {
                precondition(x+2.55<shutter-2.46 || x>shutter+2.46)
                precondition(x+2.55<entries[i]-1.1 || x>entries[i]+1.1)
            }
            var probes:[(Double,SurfaceKind)]=[(shutter+0.32,.metal),(entrance,.glass)]
            if i==3 {probes[0]=(shutter+0.44,.glass)}
            if i>=7 {probes+=slots[i-7].map{(shutter+$0,.glass)}}
            for (x,kind) in probes {
                let p=at(x,0), y=world.survey.height(p)+1.55
                precondition(world.clear(p+n*1.1) && !world.clear(p-n*0.1))
                let hit=world.contact(v(p+n*1.1,y),v(p-n,y))
                precondition(hit?.material==kind,"Loading bay \(i+9) expected \(kind)")
            }
        }
        for x in entries+doors {
            for j in 0...68 {
                let z=1.1+Double(j)*0.1
                precondition(world.clear(at(x,z)),"Obstructed access at \(x), \(z)")
            }
        }
        print("Verified both Bertie Road roofs, eight shutters, eight vision panels, glazed frontage and nine entrance approaches")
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
            let door=Bertie.doors[i]-half, entry=Bertie.entries[i]-half
            let side=entry<door ? -1.0:1.0
            let probe=residential.register(Front(m,f.point((a+b)/2,0.36),f.u),3.25,"bertie/\(i+9)")
            func pane(_ x:Double,_ z:Double,_ w:Double,_ lo:Double,_ hi:Double) {
                windows.add(residential.probes[probe],probe,f,x,w,lo,hi,
                    Int((x+half)*70)+i+Int(lo*30),inset:z,office:true)
            }
            let floor=survey.height(f.point(door,0))-ground
            let top=min(h-0.35,floor+4.63)
            let paint=[0x236cb0,0x1265b8,0xcacdd0,0x204c7e,0x126bc4,
                       0x228ccf,0x218ad0,0x9bcde1,0x1078bc][i]
            f.box(door,0.066,4.91,0.12,floor-0.42,top+0.21,frame)
            f.panel(door,0.135,4.59,floor-0.4,top,paint)
            if i==3 {
                // The fourth opening has a blue-framed glazed lower section
                // and a long white fascia in place of a rolling door.
                f.box(door,0.154,4.62,0.066,floor+2.44,floor+3.46,white)
                f.box(door,0.157,4.59,0.056,floor+2.34,floor+2.46,blue)
                f.sign("12",0.86,0.44,0.193,floor+2.95,frame,door)
                for j in -2...2 {
                    let x=door+Double(j)*0.884
                    f.box(x,0.168,0.066,0.086,floor,floor+2.36,blue)
                }
                collect(.metal)
                for j in 0..<4 {
                    let x=door+(Double(j)-1.5)*0.884
                    f.panel(x,0.159,0.814,floor+0.24,floor+2.32,0x314654)
                    pane(x,0.163,0.81,floor+0.25,floor+2.31)
                }
                collect(.glass)
            } else {
                // Rolled edges catch light and cast narrow shadows up close.
                let rib=i==7 ? 0x6da4c5:(i==2 ? 0x939fa3:0x295a84)
                for y in stride(from:floor+0.08,to:top,by:0.115) {
                    let a=f.pos(door-2.295,0.135,y), b=f.pos(door+2.295,0.135,y)
                    let fold=v(f.n*0.008,0.012)
                    m.quad(a,b,b+fold,a+fold,rib)
                    m.quad(a+fold,b+fold,b+V(0,0.034,0),a+V(0,0.034,0),paint)
                }
                if i>=7 {
                    if i==8 {
                        for y in [0.41,1.54,3.33] {
                            f.panel(door,0.148,4.58,floor+y-0.14,floor+y+0.14,0x93d4e4)
                        }
                    }
                    for dx in Bertie.slots[i-7] {
                        let x=door+dx
                        f.box(x,0.157,0.641,0.045,floor+1.391,floor+1.689,frame)
                        collect(.metal)
                        f.panel(x,0.183,0.553,floor+1.44,floor+1.64,0x233d50)
                        pane(x,0.186,0.55,floor+1.442,floor+1.638)
                        collect(.glass)
                    }
                }
            }
            // Small exterior light and a bracket on the entrance side.
            f.box(door+side*2.83,0.089,0.31,0.14,top-0.24,top+0.02,metal)
            f.box(door+side*2.83,0.186,0.24,0.10,top-0.20,top-0.038,white)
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
            for position in Bertie.windows[i] {
                let x=position-half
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
        if b.id==Bertie.south && f.n.x>0.85 {
            bertieEnd(f,width,h,ground)
            return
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
            groundPolygon([pt(x,z),pt(x,z+depth),pt(x+width,z+depth),pt(x+width,z)],0.014,0x747676)
        }
        yard(-5,-3.6,152,48.1)
        // Individual stems come from the canopy survey. Keep the low
        // edging and paint clear of the service road and shutter openings.
        for (start,end,z) in Bertie.beds {
            ribbon(Bertie.at(start,z),Bertie.at(end,z),1.42,0.053,0x645239)
            for edge in [z-0.71,z+0.71] {
                ribbon(Bertie.at(start,edge),Bertie.at(end,edge),0.13,0.074,0xbcb4a2)
            }
            barrier(Bertie.at(start+0.49,z),Bertie.at(end-0.49,z),0.59)
        }
        let islands=Bertie.islands(survey)
        for centre in islands {
            let x=centre.x, z=centre.y, p=Bertie.at(x,z)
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
            for x in Bertie.stalls(i) {
                let next=x+2.55
                if islands.contains(where:{distance($0,simd_clamp($0,P(min(x,next),2.1),P(max(x,next),7.1)))<1.38}) {continue}
                for line in [x,next] {
                    groundStrip(Bertie.at(line,2.1),Bertie.at(line,7.1),0.084,0.049,0xddd8c9)
                }
                groundStrip(Bertie.at(x,2.1),Bertie.at(next,2.1),0.084,0.049,0xddd8c9)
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
                groundStrip(bay(Double(j),0),bay(Double(j),4.95),0.09,0.047,0xe4ddca)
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
            groundStrip(bay(0,0),bay(Double(count),0),0.085,0.047,0xe4ddca)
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

/// The end of units 18–20 facing Bertie Road and the small detached
/// building beside the entrance. Coordinates are along and out from
/// the brick end wall, with the origin at its southern corner.
enum BertieCourt {
    static let cabin=9000000518
    static let origin=Bertie.opposite[2], u=normalize(Bertie.opposite[1]-origin), n=P(-u.y,u.x)
    static func at(_ x:Double,_ z:Double)->P {origin+u*x+n*z}
    static let occupied=[0,2,6,9,10,14]
    static func bay(_ i:Double,_ depth:Double)->P {at(2.2+i*2.54,depth)}
    static var hedge:[World.Verge] {
        (0..<24).map { i in
            let p=at(1.37+1.82*Double(i),0.98)
            let h=0.88+0.12*cos(Double(i)*1.41)
            return World.Verge([p.x,p.y,h,0.64,u.x,u.y])
        }
    }

    static func fit(_ survey:inout Survey,_ roofs:inout [Int:Roof]) {
        let i=survey.buildings.firstIndex{$0.id==cabin}!
        let plan=[at(-12.46,5.32),at(-12.46,12.49),at(-7.23,12.49),at(-7.23,5.32)]
        let ground=survey.height(plan.reduce(P.zero,+)/4)+survey.datum
        // Slight fall towards the loading yards in the EA first returns.
        let base=75.86-ground
        survey.buildings[i]=Building(id:cabin,name:"",points:plan,height:base)
        let roof=plan.map { p -> V in
            let h=75.948-0.023*(dot(p-origin,u)+10)-0.0025*(dot(p-origin,n)-9)
            return V(p.x,p.y,h-75.86)
        }
        roofs[cabin]=Roof(kind:"flat",base:base,vertices:roof,faces:[0,2,1,0,3,2],edges:[0,1,1,2,2,3,3,0])
    }

    static func check(_ world:World) throws {
        let b=world.survey.buildings.first{$0.id==cabin}!, roof=world.roofs[cabin]!
        let ground=world.survey.height(b.points.reduce(P.zero,+)/4)
        struct Profile:Encodable {let points:[P], vertices:[V], faces:[Int], base:Double}
        let profile=Profile(points:b.points,vertices:roof.vertices,faces:roof.faces,base:ground+roof.base+world.survey.datum)
        try JSONEncoder().encode(profile).write(to:URL(fileURLWithPath:"build/bertie-cabin.json"))
        for x in [-12.1,-10,-7.5] {
            let p=at(x,9)
            let hit=world.contact(v(p,ground+7),v(p,ground+1))!
            precondition(abs(hit.point.y+world.survey.datum-(75.948-0.023*(x+10)))<0.003)
            precondition(!world.clear(p))
        }
        for j in 0...80 {precondition(world.clear(at(0.5+Double(j)*0.54,9.8)))}
        for i in 0..<18 {
            let p=at(2.12+2.40*Double(i),0)
            let hit=world.contact(v(p+n*1.9,77.82-world.survey.datum),v(p-n,77.82-world.survey.datum))
            precondition(hit?.material == .glass)
        }
        let door=at(-12.46,8.925)
        precondition(world.contact(v(door-u,ground+1.2),v(door+u,ground+1.2))?.material == .metal)
        precondition(world.residential.probes.filter{$0.name.hasPrefix("bertie-end/")}.count==3)
        print("Verified Bertie Road entrance roof, doors, 18 high windows and access lane")
    }
}

extension World {
    func entranceCabin(_ b:Building,_ m:Batch,_ h:Double) {
        let p=b.points, roof=roofs[b.id]!, vertical=BertieCourt.u, axis=BertieCourt.n
        let paint=0xe1c296, trim=0x424545, casing=0x44484e, inset=0x32383d
        roof.draw(m,h,0x514f57,paint,customEaves:true)
        for (i,edge) in edges(p).enumerated() {
            let (a,c)=edge, w=distance(a,c)
            let f=Front(m,a,c-a)
            m.wall(a,c,-0.75,h,paint)
            f.box(w/2,0.022,w,0.055,-0.43,0.28,0x754632)
            let l=roof.vertices[i].z+h, r=roof.vertices[(i+1)%4].z+h
            let v0=f.pos(-0.15,0.14,l+0.014), v1=f.pos(w+0.15,0.14,r+0.014)
            m.quad(v0,v1,v1-V(0,0.24,0),v0-V(0,0.24,0),trim)
            m.quad(v0,v1,v1-v(f.n*0.19,0),v0-v(f.n*0.19,0),0x6a6b69)
            f.rod(f.pos(0.19,0.071,-0.29),f.pos(0.19,0.071,l-0.1),0.046,trim)
        }
        let face=Front(m,p[0],axis)
        let side=Front(m,p[1],vertical)
        func doors(_ f:Front,_ x:Double,_ leaf:Double,_ count:Int) {
            let first=m.vert.count, width=Double(count)*leaf
            f.box(x,0.039,width+0.15,0.105,-0.32,2.52,inset)
            for i in 0..<count {
                let t=x+leaf*(Double(i)+0.5)-width/2
                f.box(t,0.106,leaf-0.028,0.046,-0.28,2.439,casing)
                for k in 0..<9 {
                    let y=0.25+Double(k)*0.067
                    f.box(t,0.138,leaf-0.24,0.052,y,y+0.039,0x272d34)
                }
                f.box(t,0.134,0.29,0.012,1.46,1.78,0xeab835)
                f.panel(t,0.144,0.255,1.47,1.535,0x252327)
                f.box(t+leaf*0.37,0.16,0.042,0.07,0.94,1.17,0xb7b8b2)
                for y in [0.34,1.09,2.14] {f.box(t-leaf*0.46,0.142,0.08,0.057,y,y+0.122,0x53545a)}
            }
            f.box(x,0.118,width+0.24,0.27,2.49,2.54,trim)
            cabinParts.append(CornerPart(m,first,.metal))
        }
        doors(face,3.605,1.18,2)
        doors(face,1.17,0.92,1)
        doors(side,2.62,1.21,2)
        for x in [2.41,4.81] {
            face.box(x,0.073,0.45,0.15,2.58,2.77,inset)
            face.panel(x,0.154,0.36,2.61,2.72,0xf6e8ca)
        }
    }

    func bertieEnd(_ f:Front,_ width:Double,_ h:Double,_ ground:Double) {
        let m=f.m, half=width/2, red=0x693738, stone=0xe1c296
        let datum=ground+survey.datum
        let lo=77.31-datum, hi=78.76-datum
        f.panel(0,0.024,width,-0.65,h,0x9a583f)
        for level in [74.31,76.21,77.21] {
            f.box(0,0.041,width,0.052,level-datum,level-datum+0.1,stone)
        }
        f.box(0,0.093,width+0.24,0.21,h-0.13,h+0.1,red)
        let probes=(0..<3).map { i in
            residential.register(Front(m,f.point(7.92+Double(i)*14.4-half,0.24),f.u),lo+0.68,"bertie-end/\(i)")
        }
        for i in 0..<18 {
            let x=1.92+Double(i)*2.40-half
            let first=m.vert.count
            f.box(x,0.057,1.26,0.06,lo-0.04,hi+0.054,0xf2eee3)
            f.box(x,0.098,1.34,0.153,lo-0.061,lo+0.017,stone)
            f.box(x,0.122,0.046,0.066,lo,hi,red)
            f.box(x,0.122,1.175,0.066,hi-0.4,hi-0.355,red)
            endParts.append(CornerPart(m,first,.metal))
            let glass=m.vert.count
            f.panel(x,0.098,1.144,lo+0.018,hi,0x344451)
            endParts.append(CornerPart(m,glass,.glass))
            let probe=probes[i/6]
            windows.add(residential.probes[probe],probe,f,x,1.14,lo+0.02,hi-0.01,i+65,inset:0.105,office:true)
        }
        for x in [-half+0.12,15.12-half,29.52-half,half-0.12] {
            let start=m.vert.count
            f.rod(f.pos(x,0.1,-0.18),f.pos(x,0.1,h-0.08),0.062,red)
            for y in [0.6,2.64,4.65] {f.box(x,0.099,0.164,0.154,y,y+0.054,0x463c3b)}
            endParts.append(CornerPart(m,start,.metal))
        }
    }

    func bertieCourt() {
        let b=BertieCourt.self, at=b.at, bay=b.bay
        ribbon(at(0.25,1.04),at(44.34,1.04),1.81,0.053,0x645239)
        ribbon(at(0.25,1.96),at(44.34,1.96),0.13,0.074,0xbcb4a2)
        barrier(at(0.54,0.98),at(44.15,0.98),0.74)
        for j in 0...16 {groundStrip(bay(Double(j),2.08),bay(Double(j),7.04),0.082,0.047,0xe4ddca)}
        groundStrip(bay(0,2.08),bay(16,2.08),0.082,0.047,0xe4ddca)
        let paint=[0x243241,0xadb2af,0x983f37,0x50545c,0x253849,0xd3d6d3]
        for (j,slot) in b.occupied.enumerated() {
            parkedCar(bay(Double(slot)+0.5,4.56),j%2==0 ? b.n:-b.n,paint[j])
        }
    }
}
