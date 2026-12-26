import Foundation
import simd

/// Survey vertices use local east/south metres and rise above the eaves.
/// Shared edges keep the roof watertight even on re-entrant plans.
struct Roof: Decodable {
    let kind:String, base:Double, vertices:[V], faces:[Int], edges:[Int]
    func positions(_ eave:Double,_ baseY:Double)->[V] {
        let peak=vertices.map(\.z).max() ?? 0
        // Some shop footprints include single-storey annexes. Where the shop
        // raises the fascia, preserve the measured ridge if space permits.
        let scale=peak>0 ? max(0.18,min(1,(base+peak-eave)/peak)):0
        return vertices.map { V($0.x,baseY+$0.z*scale,$0.y) }
    }
    func draw(_ m:Batch,_ eave:Double,_ roof:Int,_ wall:Int,concealedFront:Bool=false,customEaves:Bool=false) {
        let pts=positions(eave,eave)
        for i in stride(from:0,to:faces.count,by:3) {
            m.tri(pts[faces[i]],pts[faces[i+2]],pts[faces[i+1]],roof)
        }
        for i in stride(from:0,to:edges.count,by:2) {
            let a=pts[edges[i]], b=pts[edges[i+1]]
            if a.y<=eave && b.y<=eave {continue}
            // A taller cross-gable model replaces the original eaves here.
            if concealedFront && abs(dot(P(a.x,a.z)-Bank.centre,Bank.n))<0.001 &&
                abs(dot(P(b.x,b.z)-Bank.centre,Bank.n))<0.001 {continue}
            m.quad(V(a.x,eave,a.z),V(b.x,eave,b.z),b,a,wall)
            if customEaves {continue}
            let n=normalize(P(b.z-a.z,a.x-b.x))*0.065
            let lip=v(n,0.015)
            m.quad(a,b,b+lip,a+lip,roof)
            m.quad(a+lip,b+lip,b+lip-V(0,0.1,0),a+lip-V(0,0.1,0),0x433a35)
        }
    }
}

extension World {
    func infillRoof(_ pts:[P],_ m:Batch,_ h:Double,_ roof:Int,_ brick:Int) {
        let top=h+min(2.6,distance(pts[0],pts[1])*0.22)
        let left=v((pts[0]+pts[1])/2,top),right=v((pts[2]+pts[3])/2,top)
        m.quad(v(pts[0],h),left,right,v(pts[3],h),roof)
        m.quad(left,v(pts[1],h),v(pts[2],h),right,roof)
        m.tri(v(pts[0],h),v(pts[1],h),left,brick)
        m.tri(v(pts[2],h),v(pts[3],h),right,brick)
    }
}

extension Roof {
    /// Each half of a gable contributes one side of the ridge. Follow
    /// shared edges to avoid bridging a courtyard on a concave plan.
    func ridgeRuns()->[(Int,Int)] {
        let peak=vertices.map(\.z).max()!
        var links=[[Int]](repeating:[],count:vertices.count)
        for i in faces.indices {
            let a=faces[i], b=faces[i%3==2 ? i-2:i+1]
            if vertices[a].z==peak && vertices[b].z==peak {links[a].append(b)}
        }
        var result=[(Int,Int)]()
        for start in links.indices where links[start].count==1 {
            var previous=start, end=links[start][0]
            while links[end].count==2 {
                let next=links[end][0]==previous ? links[end][1]:links[end][0]
                previous=end
                end=next
            }
            if start<end {result.append((start,end))}
        }
        return result
    }

    /// Intersect adjacent offsets so the rake and eave boards meet under
    /// one overhang. Bound the mitre at tight corners and short returns.
    func overhang(_ points:[V])->[V] {
        var normals=[P](repeating:.zero,count:points.count)
        var limits=[Double](repeating:0.23,count:points.count)
        for i in stride(from:0,to:edges.count,by:2) {
            let a=edges[i], b=edges[i+1], delta=points[b]-points[a]
            let side=P(delta.z,-delta.x)
            let n=normalize(side)
            for k in [a,b] {
                normals[k]+=n
                limits[k]=min(limits[k],length(side)*0.42)
            }
        }
        return points.indices.map { i in
            let sum=normals[i], size=length(sum)
            guard size>0.001 else {return points[i]}
            let offset=min(limits[i],0.308/size)
            return points[i]+v(sum*(offset/size),vertices[i].z<0.02 ? -0.035:0.008)
        }
    }

    var pitchedHome:Bool {kind=="gable" || kind=="hip" || kind=="double" || kind=="wings" || kind=="estimated"}

    // A diagonal inside a triangulated slope is not a hip. A real fold
    // has two incident planes with different normals. Walk in face order
    // so the emitted geometry does not depend on dictionary iteration.
    struct Fold {
        let start:Int, end:Int, left:V, right:V
        var valley=false
    }
    func folds(_ points:[V])->[Fold] {
        guard kind=="hip" || kind=="double" || kind=="wings" else {return []}
        let peak=vertices.map(\.z).max()!
        // Clipping can leave corners a hair apart, with a sliver between them
        // whose direction means nothing. Treat such corners as one.
        let same=points.indices.map { i in points.indices.first{distance(points[$0],points[i])<0.0005}! }
        var seen=[SIMD2<Int>:V](), apex=[SIMD2<Int>:V](), result=[Fold]()
        for i in stride(from:0,to:faces.count,by:3) {
            let corner=(0..<3).map{same[faces[i+$0]]}
            guard Set(corner).count==3 else {continue}
            let a=points[corner[0]], b=points[corner[1]], c=points[corner[2]]
            let n=cross(b-a,c-a)
            guard abs(n.y)>1e-10 else {continue}
            let normal=normalize(n.y<0 ? -n:n)
            for j in 0..<3 {
                let p=corner[j], q=corner[(j+1)%3]
                if kind=="double" {
                    // Only the low shared edge is a valley. The roof rim
                    // also has zero rise but has no second incident face.
                    if vertices[p].z != 0 || vertices[q].z != 0 {continue}
                } else if kind=="wings" {
                    // The highest ridge has its own cap. Lower wings use this one.
                    if vertices[p].z==peak && vertices[q].z==peak {continue}
                } else if abs(points[p].y-points[q].y)<0.025*distance(points[p],points[q]) {
                    // Almost horizontal edges follow the level courses.
                    // A tiny clipped neighbour can give one a noisy normal.
                    continue
                }
                let key=SIMD2(min(p,q),max(p,q))
                guard let other=seen[key] else {seen[key]=normal;apex[key]=points[corner[(j+2)%3]];continue}
                // Ignore slivers introduced by clipping and rounding.
                if dot(normal,other)>0.995 || distance(points[p],points[q])<0.015 {continue}
                // Slopes that rise away from the fold on both sides form a valley.
                let valley=kind=="double" || kind=="wings" && dot(normal,apex[key]!-points[p])>1e-4
                result.append(Fold(start:p,end:q,left:other,right:normal,valley:valley))
            }
        }
        return result
    }

    private func dressFolds(_ f:Front,_ points:[V],_ outer:[V],_ cap:Int) {
        for fold in folds(points) {
            let i=fold.start, j=fold.end
            let a=outer[i], b=outer[j]
            if !fold.valley {
                // A short collar at each tile lap interrupts the silhouette.
                f.rod(a,b,0.091,cap,8)
                let count=Int(ceil(distance(a,b)/0.38))
                if count>1 {
                    // Only the top half of each lap is exposed. Use the
                    // same angular divisions as the continuous barrel.
                    let step=(b-a)/Double(count), axis=normalize(step), lip=axis*0.014
                    let side=normalize(cross(axis,V(0,1,0))), up=cross(side,axis)
                    let corners=[side,(side+up)*sqrt(0.5),up,(up-side)*sqrt(0.5),-side].map{$0*0.098}
                    for k in 1..<count {
                        let p=a+step*Double(k)
                        for j in 0..<4 {
                            let l=p+corners[j], r=p+corners[j+1]
                            f.m.quad(l-lip,l+lip,r+lip,r-lip,0x89746a)
                        }
                    }
                }
            } else {
                // Lead lining follows both actual slopes, including when
                // the trough exits through an oblique end wall.
                let axis=normalize(points[j]-points[i])
                let up=V(0,0.014,0)
                for n in [fold.left,fold.right] {
                    let across=normalize(cross(axis,n))
                    let side=across*(across.y<0 ? -0.155:0.155)
                    f.m.quad(a+up,b+up,b+up+side,a+up+side,0x55575c)
                    f.m.quad(a+up+side,b+up+side,b+side+up*2,a+side+up*2,0x73767a)
                }
            }
        }
    }

    func trim(_ f:Front,_ height:Double,_ tile:Int,_ detail:Bool,dark:Bool=false) {
        if tile==Thatch.reed {thatchTrim(f,height);return}
        let points=positions(height,height), outer=overhang(points)
        let cap=tile==0x854d3d ? 0x874e3b:tile==0x554847 ? 0x695048:0x55545a
        dressFolds(f,points,outer,cap)
        for (start,end) in ridgeRuns() {
            let a=outer[start], b=outer[end]
            f.rod(a,b,0.095,cap,detail ? 10:7)
            if detail {
                let axis=normalize(b-a)
                let count=Int(ceil(distance(a,b)/0.37))
                for i in 1..<count {
                    let p=a+(b-a)*Double(i)/Double(count)
                    f.rod(p-axis*0.012,p+axis*0.012,0.102,0x96836c,10)
                }
            }
        }
        let drop=V(0,0.145,0)
        for i in stride(from:0,to:edges.count,by:2) {
            let a=edges[i], b=edges[i+1]
            let p=points[a], q=points[b], l=outer[a], r=outer[b]
            f.m.quad(p,q,r,l,tile)
            f.m.quad(l,r,r-drop,l-drop,dark ? 0x3a302a:0xbfb9ab)
            f.m.quad(p-drop,q-drop,r-drop,l-drop,dark ? 0x41362f:0xb8a991)
            // Level runs only. A horizontal strip across the gable would
            // interrupt the brickwork and put the drain below the roof.
            let delta=q-p
            if abs(delta.y)<0.025*length(delta) {
                let outward=normalize(V(delta.z,0,-delta.x))
                let shift=outward*0.048-V(0,0.039,0)
                f.rod(l+shift,r+shift,0.064,0x382f2a,6)
            }
        }
    }
}

private func checkBroadwaters() {
    let a=P(195,518.05), u=normalize(P(207.95,522.95)-a), n=P(u.y,-u.x)
    func at(_ x:Double,_ d:Double)->P {a+x*u+d*n}
    for (x,d,height) in [(6.0,2.77,7.18),(2,9,3.17),(10.67,9,3.99)] {
        let p=at(x,d)
        let hit=world.contact(world.survey.point(p,11),world.survey.point(p,1))!
        precondition(abs(hit.point.y-world.survey.height(p)-height)<0.2 && !world.clear(p))
    }
    for i in 0...13 {
        let p=at(6,6.1+0.5*Double(i))
        precondition(world.clear(p))
        precondition(world.contact(world.survey.point(p,10),world.survey.point(p,1))==nil)
    }
    let back=world.contact(world.survey.point(at(6,12),1.6),world.survey.point(at(6,4),1.6))!
    precondition(distance(P(back.point.x,back.point.z),at(6,5.54))<0.05)
}

func checkRoofs() {
    checkBroadwaters()
    var gables=0, caps=0, extra=0, ridges=0, hips=0, valleys=0
    var hipMetres=0.0, valleyMetres=0.0, joined=0, joinedValleys=0
    var seams=["building,x1,z1,y1,x2,z2,y2"]
    let export=CommandLine.arguments.contains("--render")
    var count=0, area=0.0
    var types=[String:Int]()
    for b in world.town.buildings+world.survey.buildings {
        if [220669954,97558663,1355446716,ChurchCorner.stand].contains(b.id) {continue}
        guard let mesh=world.roofs[b.id] else {
            // The street files draw some buildings that the lidar roofs do not have.
            precondition(LocalStreets.drawn.contains(b.id),"Missing roof \(b.id)")
            continue
        }
        precondition(mesh.base.isFinite && mesh.base>0 && mesh.faces.count%3==0 && mesh.edges.count%2==0)
        // The Birdcage mesh includes its low rear link and three-storey
        // gable in one surface. Its rise is measured from the link datum.
        let maxRise=b.id==Birdcage.id ? 8.38:b.id==Bakery.id ? 8.14:b.id==Deli.id ? 7.29:6.51
        precondition(mesh.vertices.allSatisfy{$0.x.isFinite && $0.y.isFinite && $0.z>=0 && $0.z<=maxRise})
        if world.homes[b.id] != nil && mesh.pitchedHome {
            let runs=mesh.ridgeRuns(), points=mesh.positions(mesh.base,mesh.base)
            let outer=mesh.overhang(points)
            // A square wing comes to a point instead of a ridge.
            let tips=mesh.vertices.map(\.z).max()!
            precondition(!runs.isEmpty || mesh.kind=="wings" && mesh.vertices.filter{$0.z==tips}.count==1)
            if mesh.kind=="gable" {gables+=1;caps+=runs.count}
            else if mesh.kind=="wings" {
                joined+=1
                for fold in mesh.folds(points) {
                    // Both slopes contain the fold, and a valley drains outwards.
                    let axis=normalize(points[fold.end]-points[fold.start])
                    precondition(abs(dot(axis,fold.left))<2e-2 && abs(dot(axis,fold.right))<2e-2,"Joined fold at \(b.id)")
                    if fold.valley {joinedValleys+=1}
                }
            }
            else {
                extra+=1
                ridges+=runs.count
                let folds=mesh.folds(points)
                if mesh.kind=="hip" {precondition(folds.count>=4);hips+=1}
                if mesh.kind=="double" {precondition(!folds.isEmpty && runs.count>=2);valleys+=1}
                for fold in folds {
                    let a=points[fold.start], end=points[fold.end], axis=normalize(end-a)
                    if export {seams.append("\(b.id),\(a.x),\(a.z),\(a.y),\(end.x),\(end.z),\(end.y)")}
                    precondition(abs(dot(axis,fold.left))<1e-6 && abs(dot(axis,fold.right))<1e-6)
                    precondition(distance(outer[fold.start],outer[fold.end])>0.001)
                    if mesh.kind=="hip" {
                        precondition(abs(a.y-end.y)>0)
                        hipMetres+=distance(a,end)
                    } else {
                        precondition(a.y==mesh.base && end.y==mesh.base)
                        valleyMetres+=distance(a,end)
                    }
                }
            }
            for i in Set(mesh.edges) {
                let offset=distance(outer[i],points[i])
                precondition(offset.isFinite && offset>0 && offset<0.24)
            }
            for (a,c) in runs {
                let start=points[a], delta=points[c]-start
                precondition(distance(outer[a],outer[c])>0.01)
                for j in 1..<40 {
                    let p=start+delta*(Double(j)/40)
                    precondition(inside(P(p.x,p.z),b.points),"Overhanging ridge at \(b.id)")
                }
            }
            if b.id==766651957 {precondition(runs.count==2)}
        }
        // A street file may correct the outline and draw its own roof.
        if LocalStreets.drawn.contains(b.id) {count+=1;types[mesh.kind,default:0]+=1;continue}
        let pts=mesh.vertices.map{P($0.x,$0.y)}
        func det(_ a:P,_ b:P)->Double {a.x*b.y-a.y*b.x}
        let footprint=abs(edges(b.points).reduce(0.0){$0+det($1.0,$1.1)})*0.5
        var projected=0.0
        for i in stride(from:0,to:mesh.faces.count,by:3) {
            let a=pts[mesh.faces[i]], d=pts[mesh.faces[i+1]], c=pts[mesh.faces[i+2]]
            projected+=abs(det(d-a,c-a))*0.5
        }
        precondition(abs(projected-footprint)<0.005,"Roof area mismatch \(b.id)")
        let perimeter=edges(b.points).reduce(0.0){$0+distance($1.0,$1.1)}
        var rim=0.0
        for i in stride(from:0,to:mesh.edges.count,by:2) {
            let length=distance(pts[mesh.edges[i]],pts[mesh.edges[i+1]])
            precondition(length>0)
            rim+=length
        }
        precondition(abs(perimeter-rim)<0.005,"Roof perimeter mismatch \(b.id)")
        count+=1;area+=projected;types[mesh.kind,default:0]+=1
    }
    if export {try! seams.joined(separator:"\n").write(toFile:"build/roof-folds.csv",atomically:true,encoding:.utf8)}
    print("Additional pitched homes",extra,"ridge runs",ridges,"hip roofs",hips,hipMetres,"m, double roofs",valleys,valleyMetres,"m, joined",joined,joinedValleys)
    precondition(extra==268 && hips==233 && valleys==33 && ridges==301 && abs(hipMetres-5898.364)<0.01 && abs(valleyMetres-380.793)<0.01)
    let restored=Outer.local.sites
    precondition(restored.count==18 && restored.allSatisfy {
        $0.roof.kind=="gable" && $0.roof.ridgeRuns().count==1 && (world.homes[$0.building.id] != nil || LocalStreets.drawn.contains($0.building.id))
    })
    precondition(gables==1928 && caps==1931,"Unexpected roof inventory: \(gables) gables and \(caps) caps")
    print("Verified \(caps) separate ridge caps and mitred boards on \(gables) residential gables")
    precondition(count==world.roofs.count && types.count==11 && types["court"]==1 && types["wings"]==76 && joined==68 && types["cross"]==1 && world.roofs[SwanLane.east]?.kind=="cross" && types["mansard"]==2 && types["shed"]==8 && types["clinic"]==1 && world.roofs[98168987]?.kind=="clinic")
    print("Validated \(count) roof meshes covering \(Int(area)) m² with complete perimeter checks")
}

extension Roof {
    /// The part of the roof beyond a line, with an open edge along the cut.
    func cut(at p:P,keeping n:P)->Roof {
        func side(_ q:V)->Double {dot(P(q.x,q.y)-p,n)}
        func cross(_ a:V,_ b:V)->V {let s=side(a), t=side(b);return a+(b-a)*(s/(s-t))}
        var points=[V](), mesh=[Int](), rim=[Int]()
        func add(_ q:V)->Int {points.append(q);return points.count-1}
        for i in stride(from:0,to:faces.count,by:3) {
            let t=(0..<3).map{vertices[faces[i+$0]]}
            var poly=[V](), edge=[V]()
            for k in 0..<3 {
                let a=t[k], b=t[(k+1)%3], s=side(a), e=side(b)
                if s>=0 {poly.append(a)}
                if (s>0 && e<0) || (s<0 && e>0) {let c=cross(a,b);poly.append(c);edge.append(c)}
            }
            if poly.count<3 {continue}
            let ids=poly.map(add)
            for k in 2..<ids.count {mesh += [ids[0],ids[k-1],ids[k]]}
            if edge.count==2 && distance(edge[0],edge[1])>1e-6 {rim += edge.map(add)}
        }
        for i in stride(from:0,to:edges.count,by:2) {
            var a=vertices[edges[i]], b=vertices[edges[i+1]]
            if side(a)<=0 && side(b)<=0 {continue}
            if side(a)<0 {a=cross(a,b)} else if side(b)<0 {b=cross(a,b)}
            rim += [add(a),add(b)]
        }
        return Roof(kind:kind,base:base,vertices:points,faces:mesh,edges:rim)
    }
    /// Split the mesh and perimeter at parallel planes in plan. Interpolate
    /// the original rise at each cut before fitting the new roof heights.
    func sectioned(_ cuts:[Double],axis depth:(V)->Double)->Roof {
        let source=vertices
        var output=[V](), indicesOut=[Int](), rim=[Int]()
        func append(_ p:V)->Int {
            output.append(p)
            return output.count-1
        }
        for i in stride(from:0,to:faces.count,by:3) {
            var rest=faces[i...i+2].map{source[$0]}
            func add(_ poly:[V]) {
                guard poly.count>=3 else {return}
                let indices=poly.map(append)
                for j in 2..<indices.count {indicesOut += [indices[0],indices[j-1],indices[j]]}
            }
            for d in cuts {
                guard var p=rest.last else {break}
                var front=[V](), rear=[V]()
                for q in rest {
                    let x=depth(p)-d, y=depth(q)-d
                    if x*y<0 {
                        let s=p+(q-p)*(x/(x-y))
                        front.append(s);rear.append(s)
                    }
                    if y<=0 {front.append(q)}
                    if y>=0 {rear.append(q)}
                    p=q
                }
                add(front)
                rest=rear
            }
            add(rest)
        }
        for i in stride(from:0,to:edges.count,by:2) {
            let p=source[edges[i]], q=source[edges[i+1]]
            let x=depth(p), y=depth(q)
            var ts=[0.0,1.0]
            for d in cuts where (x-d)*(y-d)<0 {ts.append((d-x)/(y-x))}
            let path=ts.sorted().map{append(p+(q-p)*$0)}
            for (a,b) in zip(path,path.dropFirst()) {rim += [a,b]}
        }
        return Roof(kind:kind,base:base,vertices:output,faces:indicesOut,edges:rim)
    }
}

extension Roof {
    /// Elevations are measured from pavement at the front. The final
    /// station blends into the source roof over the back of the parcel.
    func fitting(_ plan:[P],_ a:P,_ b:P,_ base:Double,_ profile:[P],_ survey:Survey)->Roof {
        let tangent=normalize(b-a), back=P(tangent.y,-tangent.x)
        let ground=survey.height(plan.reduce(P.zero,+)/Double(plan.count))
        let offset=survey.height((a+b)/2)-ground-base
        func depth(_ p:V)->Double {dot(P(p.x,p.y)-a,back)}
        // Lowering the wall datum must not pull down the unchanged rear roof.
        let source=self.positions(base,max(0,self.base-base)).map{V($0.x,$0.z,$0.y)}
        let mesh=Roof(kind:self.kind,base:base,vertices:source,faces:self.faces,edges:self.edges)
            .sectioned(profile.dropFirst().map(\.x),axis:depth)
        let vertices=mesh.vertices.map { p -> V in
            let t=depth(p)
            var value=p
            for (i,pair) in zip(profile,profile.dropFirst()).enumerated() where t<=pair.1.x {
                let k=max(0,(t-pair.0.x)/(pair.1.x-pair.0.x))
                let end=i==profile.count-2 ? p.z:pair.1.y+offset
                value.z=max(0,(pair.0.y+offset)*(1-k)+end*k)
                break
            }
            return value
        }
        return Roof(kind:self.kind,base:base,vertices:vertices,faces:mesh.faces,edges:mesh.edges)
    }
}
