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

    func trim(_ f:Front,_ height:Double,_ tile:Int,_ detail:Bool) {
        let points=positions(height,height), outer=overhang(points)
        let cap=tile==0x854d3d ? 0x874e3b:tile==0x554847 ? 0x695048:0x55545a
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
            f.m.quad(l,r,r-drop,l-drop,0xbfb9ab)
            f.m.quad(p-drop,q-drop,r-drop,l-drop,0xb8a991)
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

func checkRoofs() {
    var gables=0, caps=0
    var count=0, area=0.0
    var types=[String:Int]()
    for b in world.town.buildings+world.survey.buildings {
        if [220669954,97558663,1355446716,ChurchCorner.stand].contains(b.id) {continue}
        guard let mesh=world.roofs[b.id] else {preconditionFailure("Missing roof \(b.id)")}
        precondition(mesh.base.isFinite && mesh.base>0 && mesh.faces.count%3==0 && mesh.edges.count%2==0)
        // The Birdcage mesh includes its low rear link and three-storey
        // gable in one surface. Its rise is measured from the link datum.
        let maxRise=b.id==Birdcage.id ? 8.38:6.51
        precondition(mesh.vertices.allSatisfy{$0.x.isFinite && $0.y.isFinite && $0.z>=0 && $0.z<=maxRise})
        if world.homes[b.id] != nil && mesh.kind=="gable" {
            let runs=mesh.ridgeRuns(), points=mesh.positions(mesh.base,mesh.base)
            let outer=mesh.overhang(points)
            precondition(!runs.isEmpty)
            gables+=1
            caps+=runs.count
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
    precondition(gables==1058 && caps==1059,"Unexpected roof inventory: \(gables) gables and \(caps) caps")
    print("Verified \(caps) separate ridge caps and mitred boards on \(gables) residential gables")
    precondition(count==world.roofs.count && types.count==6 && types["clinic"]==1 && world.roofs[98168987]?.kind=="clinic")
    print("Validated \(count) roof meshes covering \(Int(area)) m² with complete perimeter checks")
}

extension Roof {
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
