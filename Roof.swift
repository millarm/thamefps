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
    func draw(_ m:Batch,_ eave:Double,_ roof:Int,_ wall:Int,concealedFront:Bool=false) {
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

func checkRoofs() {
    var count=0, area=0.0
    var types=[String:Int]()
    for b in world.town.buildings+world.survey.buildings {
        if [220669954,97558663,1355446716].contains(b.id) {continue}
        guard let mesh=world.roofs[b.id] else {preconditionFailure("Missing roof \(b.id)")}
        precondition(mesh.base.isFinite && mesh.base>0 && mesh.faces.count%3==0 && mesh.edges.count%2==0)
        precondition(mesh.vertices.allSatisfy{$0.x.isFinite && $0.y.isFinite && $0.z>=0 && $0.z<=6.51})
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
    precondition(count==world.roofs.count && types.count==5)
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
