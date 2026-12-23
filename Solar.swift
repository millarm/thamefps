import Foundation
import simd

/// Mapped features outside the centre. outer.py writes this file.
struct Outer: Decodable {
    struct Site:Decodable {let building:Building, roof:Roof, home:Home}
    let sites:[Site]
    let solar:[[Double]], lines:[[P]], hedge:[[Double]], low:[[Double]]
    static let local:Outer=try! JSONDecoder().decode(Outer.self,from:Data(contentsOf:
        Bundle.main.url(forResource:"outer",withExtension:"json")!))
    /// Restore surveyed roof runs and adjust low outbuilding heights.
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        for site in local.sites {
            precondition(roofs[site.building.id]==nil)
            town.buildings.append(site.building)
            roofs[site.building.id]=site.roof
        }
        let heights=Dictionary(uniqueKeysWithValues:local.low.map{(Int($0[0]),$0[1])})
        for (i,b) in town.buildings.enumerated() {
            guard let h=heights[b.id],let r=roofs[b.id] else {continue}
            town.buildings[i]=Building(id:b.id,name:b.name,points:b.points,height:h)
            roofs[b.id]=Roof(kind:r.kind,base:h,vertices:r.vertices.map{V($0.x,$0.y,$0.z*0.24)},faces:r.faces,edges:r.edges)
        }
    }
}

/// Photovoltaic modules laid on the fitted roof slopes. OpenStreetMap gives
/// each array's position, bearing and module count. Rows are inferred.
private struct ModuleLayout {
    let score:Double, cells:[(P,Bool)], origin,across,up,normal:V
}
struct SolarArray {
    let centre:V, normal:V, modules:Int, mapped:Int
    let building:Int, source:P, centres:[V]
}

extension World {
    func solarRoofs(_ buildings:[Building]) {
        let long=1.70, wide=1.02, gap=0.02
        var occupied=[Int:[(V,V,V,Double,Double)]]()
        for row in Outer.local.solar {
            // The last two values follow a building that positions.py moved.
            let source=P(row[0],row[1]), p=row.count>5 ? source+P(row[4],row[5]):source
            let bearing=row[2]*Double.pi/180, count=Int(row[3])
            let facing=P(sin(bearing),-cos(bearing))
            func reach(_ b:Building)->Double {
                inside(p,b.points) ? 0:edges(b.points).map { a,c in
                    let d=c-a, t=min(1,max(0,dot(p-a,d)/max(1e-9,dot(d,d))))
                    return distance(p,a+d*t)
                }.min()!
            }
            let near=buildings.filter{distance_squared($0.points[0],p)<14400 && roofs[$0.id] != nil}
                .map{($0,reach($0))}.min{$0.1<$1.1}
            guard let (b,off)=near, off<3.5, let roof=roofs[b.id] else {solarMissing.append((source,true));continue}
            // Node 9767513565 lists 1,012 units on a small domestic roof.
            // Keep the roof, withhold the array pending a corrected count.
            if source==P(560.32,294.98) && count==1012 {solarMissing.append((source,false));continue}
            let ground=survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))
            let pts=roof.positions(wallHeight(b),ground+wallHeight(b))
            // Join the triangles of each plane.
            var planes=[(n:V,d:Double,faces:[(V,V,V)])]()
            for i in stride(from:0,to:roof.faces.count,by:3) {
                let a=pts[roof.faces[i]],c=pts[roof.faces[i+1]],e=pts[roof.faces[i+2]]
                var n=cross(c-a,e-a)
                if length_squared(n)<1e-8 {continue}
                n=normalize(n.y<0 ? -n:n)
                if n.y<0.35 {continue}
                if let j=planes.firstIndex(where:{dot($0.n,n)>0.9995 && abs(dot($0.n,a)-$0.d)<0.06}) {planes[j].faces.append((a,c,e))}
                else {planes.append((n,dot(n,a),[(a,c,e)]))}
            }
            // Survey slopes can differ from the mapped bearing by a few degrees.
            // Never move an array round to the opposite slope.
            let options=planes.filter{ plane in
                let tilt=P(plane.n.x,plane.n.z)
                return length(tilt)<0.05 || dot(normalize(tilt),facing)>0.5
            }
            func fit(_ plane:(n:V,d:Double,faces:[(V,V,V)]))->ModuleLayout? {
                let tilt=P(plane.n.x,plane.n.z)
                let down=length(tilt)<0.05 ? facing:normalize(tilt)
                let c=V(-down.y,0,down.x), s=normalize(cross(plane.n,c)) // across, along the slope
                let up=s.y<0 ? -s:s
                func flat(_ v:V)->P {P(dot(v,c),dot(v,up))}
                let tris=plane.faces.map{(flat($0.0),flat($0.1),flat($0.2))}
                let surface=V(p.x,(plane.d-plane.n.x*p.x-plane.n.z*p.y)/plane.n.y,p.y)
                let target=flat(surface)
                func covered(_ q:P)->Bool {
                    tris.contains { a,b,e in
                        func side(_ a:P,_ b:P)->Double {(b.x-a.x)*(q.y-a.y)-(b.y-a.y)*(q.x-a.x)}
                        let x=side(a,b),y=side(b,e),z=side(e,a)
                        return (x >= -1e-7 && y >= -1e-7 && z >= -1e-7) || (x<=1e-7 && y<=1e-7 && z<=1e-7)
                    }
                }
                let origin=surface-c*target.x-up*target.y
                // Keep chimney stacks and vents clear.
                var stacks=[P]()
                for key in Set([-14.0,14].flatMap{x in [-14.0,14].map{PKey(floor((p+P(x,$0))/20))}}) {
                    for (a,_,_,_) in parkShell[key] ?? [] where dot(a,plane.n)-plane.d>0.06 && distance_squared(P(a.x,a.z),p)<400 {
                        stacks.append(flat(a))
                    }
                }
                func free(_ q:P,_ w:Double,_ h:Double)->Bool {
                    for x in [-0.5,0,0.5] {for y in [-0.5,0,0.5] where !covered(q+P(x*(w+0.24),y*(h+0.24))) {return false}}
                    if let existing=occupied[b.id] {
                        for (mid,axis,rise,hw,hh) in existing where abs(dot(axis,c))>0.999 && abs(dot(rise,up))>0.999 {
                            let d=flat(mid)-q
                            if abs(d.x)<hw+w/2 && abs(d.y)<hh+h/2 {return false}
                        }
                    }
                    return !stacks.contains{abs($0.x-q.x)<w/2+0.12 && abs($0.y-q.y)<h/2+0.12}
                }
                let lo=tris.reduce(P(1e9,1e9)){simd_min($0,simd_min($1.0,simd_min($1.1,$1.2)))}
                let hi=tris.reduce(P(-1e9,-1e9)){simd_max($0,simd_max($1.0,simd_max($1.1,$1.2)))}
                var best:ModuleLayout?
                func layout(_ score:Double,_ cells:[(P,Bool)])->ModuleLayout {
                    ModuleLayout(score:score,cells:cells,origin:origin,across:c,up:up,normal:plane.n)
                }
                if count<=40 {
                    for portrait in [true,false] {
                        let w=portrait ? wide:long, h=portrait ? long:wide
                        for rows in 1...min(count,5) {
                            let cols=(count+rows-1)/rows
                            let size=P(Double(cols)*(w+gap),Double(rows)*(h+gap))
                            if size.x>hi.x-lo.x || size.y>hi.y-lo.y {continue}
                            let shape=0.55*abs(Double(rows)-2)+(portrait ? 0:0.7)+0.4*Double(rows*cols-count)
                            for dx in stride(from:-6.0,through:6,by:0.3) {
                                for dy in stride(from:-3.0,through:3,by:0.3) {
                                    let score=length(P(dx,dy))+shape
                                    if let best,score>=best.score {continue}
                                    let start=target+P(dx,dy)-size/2+P(w+gap,h+gap)/2
                                    var cells=[(P,Bool)]()
                                    // A short last row sits at the top, beside the ridge.
                                    for i in 0..<count {
                                        let q=start+P(Double(i%cols)*(w+gap),Double(i/cols)*(h+gap))
                                        if !free(q,w,h) {break}
                                        cells.append((q,portrait))
                                    }
                                    if cells.count==count {best=layout(score,cells)}
                                }
                            }
                        }
                    }
                }
                if best==nil {
                    // Large or awkward roofs fill whole rows out from the node.
                    var cells=[(P,Bool)]()
                    let a=Int((lo.x-target.x)/(wide+gap))-1, z=Int((hi.x-target.x)/(wide+gap))+1
                    let e=Int((lo.y-target.y)/(long+gap))-1, g=Int((hi.y-target.y)/(long+gap))+1
                    for i in a...z {for j in e...g {
                        let q=target+P(Double(i)*(wide+gap),Double(j)*(long+gap))
                        if free(q,wide,long) {cells.append((q,true))}
                    }}
                    // Growing a rectangle keeps the rows and ends square.
                    func ring(_ q:P)->Double {max(abs(q.y-target.y)*1.9,abs(q.x-target.x))+abs(q.y-target.y)*0.01}
                    cells.sort{ring($0.0)<ring($1.0)}
                    cells=Array(cells.prefix(count))
                    // A point near an eave can put every row of a grid
                    // centred on the pin just outside the usable slope.
                    // Try translated grids in both orientations on small
                    // roofs, keeping the original layout on ties.
                    if count<=40 && cells.count<count {
                        for portrait in [true,false] {
                            let w=portrait ? wide:long, h=portrait ? long:wide
                            let pitch=P(w+gap,h+gap)
                            let end=SIMD2<Int>(floor((hi-lo)/pitch))
                            for du in 0..<4 {for dv in 0..<4 {
                                let inset=lo+P(w,h)/2+P(repeating:0.12)
                                let start=inset+pitch*P(Double(du),Double(dv))/4
                                var grid=[(P,Bool)]()
                                for i in 0...end.x {for j in 0...end.y {
                                    let q=start+pitch*P(Double(i),Double(j))
                                    if distance_squared(q,target)<64 && free(q,w,h) {grid.append((q,portrait))}
                                }}
                                if grid.count>cells.count {
                                    grid.sort{ring($0.0)<ring($1.0)}
                                    cells=Array(grid.prefix(count))
                                }
                            }}
                        }
                    }
                    if cells.isEmpty {return nil}
                    best=layout(20+Double(count-cells.count)*0.5,cells)
                }
                return best
            }
            let chosen=options.compactMap(fit).min{$0.score<$1.score}
            guard let r=chosen else {solarMissing.append((source,false));continue}
            let m=tile(p)
            var middle=V.zero
            var centres=[V]()
            for (q,portrait) in r.cells {
                let half=P(portrait ? wide:long,portrait ? long:wide)/2
                let mid=r.origin+r.across*q.x+r.up*q.y
                occupied[b.id,default:[]].append((mid,r.across,r.up,half.x,half.y))
                centres.append(mid)
                middle+=mid/Double(r.cells.count)
                func at(_ x:Double,_ y:Double,_ h:Double)->V {mid+r.across*x+r.up*y+r.normal*h}
                let top=0.115, rim=0.032
                func face(_ x0:Double,_ y0:Double,_ x1:Double,_ y1:Double,_ tint:Int) {
                    m.quad(at(x0,y0,top),at(x1,y0,top),at(x1,y1,top),at(x0,y1,top),tint)
                }
                let x=half.x,y=half.y
                // Fine busbars and the central cell gap sit in the panel
                // plane. Split the dark silicon to avoid coplanar overlays.
                let across=portrait ? x:y, along=portrait ? y:x
                func strip(_ a:Double,_ b:Double,_ low:Double,_ high:Double,_ color:Int) {
                    if portrait {face(a,low,b,high,color)} else {face(low,a,high,b,color)}
                }
                let span=(across-rim)*2/6
                for i in 0..<6 {
                    let a=rim-across+Double(i)*span, b=a+span
                    let tint=(i+Int(abs(q.x)))%3==0 ? 0x1b293b:0x192637
                    let edge=i==5 ? b:b-0.004
                    strip(a,edge,rim-along,-0.006,tint)
                    strip(a,edge,0.006,along-rim,tint)
                    if i<5 {strip(edge,b,rim-along,along-rim,0x414d59)}
                    strip(a,edge,-0.006,0.006,0x65707a)
                }
                for s in [-1.0,1.0] {
                    face(-x,s*y-(s>0 ? rim:0),x,s*y+(s>0 ? 0:rim),0x7f868c)
                    face(s*x-(s>0 ? rim:0),-y+rim,s*x+(s>0 ? 0:rim),y-rim,0x7f868c)
                }
                let rimPoints=[P(-x,-y),P(x,-y),P(x,y),P(-x,y)]
                for (a,b) in edges(rimPoints) {
                    m.quad(at(a.x,a.y,0.02),at(b.x,b.y,0.02),at(b.x,b.y,top),at(a.x,a.y,top),0x383c40)
                }
            }
            solarArrays.append(SolarArray(centre:middle,normal:r.normal,modules:r.cells.count,mapped:count,building:b.id,source:source,centres:centres))
        }
    }
}

func checkSolar() {
    let arrays=world.solarArrays
    precondition(arrays.count+world.solarMissing.count==Outer.local.solar.count)
    let sites=Outer.local.sites
    for site in sites {
        let b=site.building
        let centre=b.points.reduce(P.zero,+)/Double(b.points.count)
        precondition(!world.clear(centre) && b.points.allSatisfy{inside($0,world.town.boundary)})
        let others=world.town.buildings+world.survey.buildings
        for other in others where other.id != b.id && distance_squared(other.points[0],centre)<10000 {
            let overlap=b.points.contains{inside($0,other.points)} || other.points.contains{inside($0,b.points)}
            precondition(!overlap,"Overlapping buildings \(b.id) and \(other.id)")
        }
        for a in arrays where a.building==b.id {
            print("Recovered solar",b.id,a.source,a.modules,a.mapped)
            for p in a.centres {
                let hit=world.contact(p+V(0,0.3,0),p-V(0,0.3,0))
                precondition(abs((hit?.point.y ?? -1000)-p.y)<0.035,"Unsupported panel at \(p)")
            }
        }
    }
    for (p,missing) in world.solarMissing {print("Unresolved solar",p,missing ? "building":"layout or count")}
    let unmapped=world.solarMissing.filter{$0.1}.count
    precondition(arrays.count>=133,"Placed only \(arrays.count) arrays")
    var clear=0
    for a in arrays {
        precondition(a.modules>0 && a.modules<=a.mapped && a.normal.y>0.35)
        // The roof used for impacts must lie directly beneath the modules.
        let hit=world.contact(a.centre+V(0,2.5,0),a.centre-V(0,1,0))
        if let hit,abs(hit.point.y-a.centre.y)<0.12 {clear+=1}
        else {print("Array above another surface",a.centre,hit?.point as Any)}
    }
    precondition(clear>=arrays.count*95/100,"\(clear) of \(arrays.count) arrays rest on their roofs")
    for row in Outer.local.low {
        // Bespoke models can replace an outline before this height applies.
        guard let b=world.town.buildings.first(where:{$0.id==Int(row[0])}) else {continue}
        precondition(world.wallHeight(b)<3,"Outbuilding \(b.id)")
    }
    print("Placed \(arrays.count) of \(Outer.local.solar.count) mapped solar arrays with \(arrays.reduce(0){$0+$1.modules}) of \(arrays.reduce(0){$0+$1.mapped}) modules. \(unmapped) have no mapped building and \(world.solarMissing.count-unmapped) lack a supported layout or count")
}
