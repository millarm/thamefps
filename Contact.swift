import Foundation
import simd

struct Contact {
    let point:V, normal:V
    let material:SurfaceKind
}

struct Cover {
    let centre:P, radius:Double, bottom:Double, top:Double
    let material:SurfaceKind
}

/// Positions are shared across grid buckets through the array storage.
/// Keep the exact Float coordinates used by the static mesh upload.
struct TreeShell {
    let root:P, lo:V, hi:V
    let points:[SIMD3<Float>]
    init(_ p:P,_ mesh:Batch,_ first:Int) {
        precondition(first<mesh.vert.count && (mesh.vert.count-first)%3==0)
        root=p
        points=mesh.vert[first...].map{$0.pos}
        var low=points[0],high=low
        for q in points {low=simd_min(low,q); high=simd_max(high,q)}
        lo=V(low); hi=V(high)
    }
    func intersects(_ origin:V,_ delta:V,_ limit:Double)->Bool {
        intersectsBox(lo,hi,origin,delta,limit)
    }
}

private func intersectsBox(_ lo:V,_ hi:V,_ origin:V,_ delta:V,_ limit:Double)->Bool {
    var entry=0.0,exit=limit
    for i in 0..<3 {
        if abs(delta[i])<1e-12 {
            if origin[i]<lo[i] || origin[i]>hi[i] {return false}
        } else {
            let t=(lo[i]-origin[i])/delta[i], u=(hi[i]-origin[i])/delta[i]
            entry=max(entry,min(t,u))
            exit=min(exit,max(t,u))
            if entry>exit {return false}
        }
    }
    return true
}

// Preserve construction order, including ties on coplanar materials. Each
// rejected box skips an entire contiguous subtree without a traversal stack.
struct ShotBounds {
    struct Node {
        let lo:V, hi:V, start:Int, end:Int
        var next:Int
    }
    private var nodes=[Node]()
    fileprivate var root:Node {nodes[0]}
    init(_ count:Int,_ triangle:(Int)->(V,V,V)) {
        func build(_ start:Int,_ end:Int) {
            let at=nodes.count
            var lo=V(repeating:.infinity), hi = -lo
            if end-start<=16 {
                for i in start..<end {
                    let (a,b,c)=triangle(i)
                    lo=simd_min(lo,simd_min(a,simd_min(b,c)))
                    hi=simd_max(hi,simd_max(a,simd_max(b,c)))
                }
                // Allow for the barycentric tolerance at edges and vertices.
                nodes.append(Node(lo:lo-0.00001,hi:hi+0.00001,start:start,end:end,next:at+1))
            } else {
                nodes.append(Node(lo:lo,hi:hi,start:0,end:0,next:0))
                let mid=(start+end)/2
                build(start,mid)
                let right=nodes.count
                build(mid,end)
                lo=simd_min(nodes[at+1].lo,nodes[right].lo)
                hi=simd_max(nodes[at+1].hi,nodes[right].hi)
                nodes[at]=Node(lo:lo,hi:hi,start:0,end:0,next:nodes.count)
            }
        }
        build(0,count)
    }
    func visit(_ from:V,_ delta:V,_ limit:Double,_ face:(Int)->Void) {
        var i=0
        while i<nodes.count {
            let node=nodes[i]
            if !intersectsBox(node.lo,node.hi,from,delta,limit) {i=node.next;continue}
            for j in node.start..<node.end {face(j)}
            i+=1
        }
    }
}

extension World {
    func indexLandmarks() {
        func index(_ id:Int,_ faces:[(V,V,V)]) {
            shotBounds[id]=ShotBounds(faces.count){faces[$0]}
        }
        func index(_ id:Int,_ faces:[(V,V,V,SurfaceKind)]) {
            // The street files draw this one instead.
            if faces.isEmpty {precondition(LocalStreets.drawn.contains(id));return}
            shotBounds[id]=ShotBounds(faces.count){i in
                let (a,b,c,_)=faces[i]
                return (a,b,c)
            }
        }
        index(Leisure.id,leisureShell)
        index(Greyhound.id,greyhoundShell)
        index(Thatch.id,thatchShell)
        index(1355446716,museumShell)
        index(Hall.id,hallShell)
        index(StMary.id,churchShell)
        index(BellsRow.id,rowShell)
        index(SixBells.id,bellsShell)
        index(Birdcage.id,birdShell)
        index(BlackHorse.id,horseShell)
        for id in BookRow.ids {index(id,bookRowShell[id]!)}
        index(Deli.id,deliShell)
        index(Nightingale.id,charityShell)
        index(Mend.id,mendShell)
        index(Bank.id,bankShell)
    }
    func addCover(_ p:P,_ radius:Double,_ h:Double,_ low:Double=0,material:SurfaceKind = .stone) {
        let y=survey.height(p)
        let item=Cover(centre:p,radius:radius,bottom:y+low,top:y+h,material:material)
        let a=PKey(floor((p-radius-0.5)/20)), b=PKey(floor((p+radius+0.5)/20))
        for x in a.x...b.x {for y in a.y...b.y {cover[PKey(x,y),default:[]].append(item)}}
    }
    func unobstructed(_ from:V,_ to:V)->Bool {contact(from,to)==nil}

    /// Nearest surface on a finite segment. The query serves aim, drone
    /// visibility, and impact effects, independently of render detail.
    func contact(_ from:V,_ to:V)->Contact? {
        contact(from,to,indexed:true)
    }
    fileprivate func contact(_ from:V,_ to:V,indexed:Bool)->Contact? {
        let origin=P(from.x,from.z), end=P(to.x,to.z), ray=end-origin
        let delta=to-from
        let steps=max(1,Int(ceil(length(ray)*2)))
        var checkedCars=Set<Int>()
        var seen=Set<Int>(), last=PKey(Int.max,Int.max)
        var closest=1.0000001, normal=V.zero
        var finish=SurfaceKind.stone
        func visit(_ id:Int,_ count:Int,_ face:(Int)->Void) {
            if indexed,let bounds=shotBounds[id] {bounds.visit(from,delta,closest,face)}
            else {for i in 0..<count {face(i)}}
        }
        func accept(_ t:Double,_ n:V,_ material:SurfaceKind = .stone) {
            guard t>=0 && t<=1 && t<closest && length_squared(n)>1e-14 else {return}
            finish=material
            closest=t
            normal=normalize(dot(n,delta)>0 ? -n:n)
        }
        if abs(delta.y)>1e-10 && min(origin.x,end.x)<(-358) && max(origin.x,end.x)>(-376)
            && min(origin.y,end.y)<192 && max(origin.y,end.y)>170 {
            let t=(Wetlands.local.level-survey.datum+0.006-from.y)/delta.y
            if t>=0 && t<=1 && inside(origin+ray*t,Wetlands.local.rings[0]) {
                accept(t,V(0,1,0),.water)
            }
        }
        func det(_ a:P,_ b:P)->Double {a.x*b.y-a.y*b.x}
        func cast(_ a:V,_ b:V,_ c:V,_ material:SurfaceKind = .stone) {
            let u=b-a, w=c-a, p=cross(delta,w), divisor=dot(u,p)
            if abs(divisor)<1e-10 {return}
            let d=from-a, s=dot(d,p)/divisor
            // The same wheel spoke or roof edge can be reached from both
            // adjacent triangles. Allow for roundoff in barycentric space.
            let tolerance=1e-9
            if s < -tolerance || s>1+tolerance {return}
            let q=cross(d,u), r=dot(delta,q)/divisor
            if r < -tolerance || r+s>1+tolerance {return}
            accept(dot(w,q)/divisor,cross(u,w),material)
        }
        if distance_squared(Barns.centre,simd_clamp(Barns.centre,simd_min(origin,end),simd_max(origin,end)))<1600 {
            let lo=simd_min(from,to), hi=simd_max(from,to)
            for part in barnParts where part.intersects(lo,hi) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        if distance_squared(ChurchCorner.a,simd_clamp(ChurchCorner.a,simd_min(origin,end),simd_max(origin,end)))<4900 {
            let lo=simd_min(from,to), hi=simd_max(from,to)
            for part in cornerParts where part.intersects(lo,hi) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        // Intersect the two road finishes separately from the trail below.
        for bridge in [RoadBridge.chinnor,.parkRoad] where abs(delta.y)>1e-9 && distance_squared(simd_clamp(bridge.origin,simd_min(origin,end),simd_max(origin,end)),bridge.origin)<400 {
            for rise in [0.05,Streets.raised] {
                let t=(bridge.deck+rise-survey.datum-from.y)/delta.y
                guard t>=0 && t<=1 else {continue}
                let q=bridge.local(origin+t*ray)
                if bridge.over(q) && abs(q.x)<bridge.half && (abs(q.x)>bridge.kerb)==(rise==Streets.raised) {
                    accept(t,V(0,1,0),.asphalt)
                }
            }
        }
        // The crossing's movement radius includes space to walk around the
        // signal box. Shots pass through the gaps between fittings.
        let rayMin=simd_min(from,to), rayMax=simd_max(from,to)
        if distance_squared(Crescent.centre,simd_clamp(Crescent.centre,simd_min(origin,end),simd_max(origin,end)))<2025 {
            for part in terraceParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let park=ParkStreet.at(71,5)
        if distance_squared(park,simd_clamp(park,simd_min(origin,end),simd_max(origin,end)))<6400 {
            for part in parkFronts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let college=College.at(65,30)
        if distance_squared(college,simd_clamp(college,simd_min(origin,end),simd_max(origin,end)))<4900 {
            for part in collegeFronts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let keys=CrossKeys.at(0,16)
        if distance_squared(keys,simd_clamp(keys,simd_min(origin,end),simd_max(origin,end)))<1024 {
            for part in keysParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let parkCourt=ParkCourt.at(8,-5)
        if distance_squared(parkCourt,simd_clamp(parkCourt,simd_min(origin,end),simd_max(origin,end)))<3025 {
            for part in courtParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let westgate=Westgate.at(13,15)
        if distance_squared(westgate,simd_clamp(westgate,simd_min(origin,end),simd_max(origin,end)))<1024 {
            for part in westgateParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let lea=LeaTerrace.at(5,26)
        if distance_squared(lea,simd_clamp(lea,simd_min(origin,end),simd_max(origin,end)))<1024 {
            for part in leaTerraceParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let lane=SwanLane.at(2,14)
        if distance_squared(lane,simd_clamp(lane,simd_min(origin,end),simd_max(origin,end)))<400 {
            for part in swanLaneParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let sharmanCentre=Sharman.at(31,-9),shed=Sharman.poplars(2.75,6)
        if distance_squared(sharmanCentre,simd_clamp(sharmanCentre,simd_min(origin,end),simd_max(origin,end)))<3249 ||
            distance_squared(shed,simd_clamp(shed,simd_min(origin,end),simd_max(origin,end)))<81 {
            for part in sharmanParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let mercian=Mercian.at(42,0)
        if distance_squared(mercian,simd_clamp(mercian,simd_min(origin,end),simd_max(origin,end)))<4900 {
            for part in mercianParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let burgage=Burgage.at(12,13)
        if distance_squared(burgage,simd_clamp(burgage,simd_min(origin,end),simd_max(origin,end)))<1156 {
            for part in burgageParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let moats=Moats.at(7,4)
        if distance_squared(moats,simd_clamp(moats,simd_min(origin,end),simd_max(origin,end)))<225 ||
            distance_squared(Moats.end(7,8),simd_clamp(Moats.end(7,8),simd_min(origin,end),simd_max(origin,end)))<225 {
            for part in moatsParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let michaelis=Michaelis.at(11,3.5)
        if distance_squared(michaelis,simd_clamp(michaelis,simd_min(origin,end),simd_max(origin,end)))<225 {
            for part in michaelisParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let grain=GrainStore.at(4,12)
        if distance_squared(grain,simd_clamp(grain,simd_min(origin,end),simd_max(origin,end)))<225 {
            for part in grainParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let terrace=Wellington.at(15.1,3)
        if distance_squared(terrace,simd_clamp(terrace,simd_min(origin,end),simd_max(origin,end)))<625 {
            for part in wellingtonParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        for centre in [Corbetts.south.at(12,5),Corbetts.north.at(7,-4)] {
            if distance_squared(centre,simd_clamp(centre,simd_min(origin,end),simd_max(origin,end)))<484 {
                for part in corbettsParts where part.intersects(rayMin,rayMax) {
                    for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
                }
                break
            }
        }
        let alley=GasAlley.at(36,4)
        if distance_squared(alley,simd_clamp(alley,simd_min(origin,end),simd_max(origin,end)))<1849 {
            for part in alleyParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let seymour=Seymour.at(18,17)
        if distance_squared(seymour,simd_clamp(seymour,simd_min(origin,end),simd_max(origin,end)))<900 {
            for part in seymourParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let lodges=Lodges.at(105,56)
        if distance_squared(lodges,simd_clamp(lodges,simd_min(origin,end),simd_max(origin,end)))<2916 {
            for part in lodgeParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let flats=Windmill.at(47,7)
        if distance_squared(flats,simd_clamp(flats,simd_min(origin,end),simd_max(origin,end)))<1024 {
            for part in windmillParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let court=Summersbee.at(18,21)
        if distance_squared(court,simd_clamp(court,simd_min(origin,end),simd_max(origin,end)))<1296 {
            for part in summerParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        let oxford=Oxford.centre
        if distance_squared(oxford,simd_clamp(oxford,simd_min(origin,end),simd_max(origin,end)))<1600 {
            for part in oxfordParts where part.intersects(rayMin,rayMax) {
                for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
            }
        }
        for part in crossingParts where part.intersects(rayMin,rayMax) {
            for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
        }
        for part in officeParts where part.intersects(rayMin,rayMax) {
            for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
        }
        if let part=grocerBracket, part.intersects(rayMin,rayMax) {
            for (a,b,c,kind) in part.faces {cast(a,b,c,kind)}
        }
        // The racks are close to the start, but below most sightlines.
        // Cull each assembly before testing its open ironwork.
        if min(from.y,to.y)<cycleCeiling {
            let lo=simd_min(from,to),hi=simd_max(from,to)
            for part in cycleParts where part.intersects(lo,hi) {
                for (a,b,c) in part.faces {cast(a,b,c,.metal)}
            }
        }
        for j in 0...steps {
            let t=Double(j)/Double(steps), p=origin+t*ray
            let key=PKey(floor(p/20))
            if key != last {
                last=key
                for (a,b,c,kind) in parkShell[key] ?? [] {cast(a,b,c,kind)}
                for car in vehicles.index[key] ?? [] where checkedCars.insert(car.id).inserted {
                    let u=dot(car.p-origin,ray)/max(1e-10,dot(ray,ray))
                    guard distance_squared(origin+ray*min(1,max(0,u)),car.p)<5.76 else {continue}
                    for (a,b,c) in car.hull {cast(a,b,c,.metal)}
                }
                for i in vehicles.kerbIndex[key] ?? [] where checkedCars.insert(KerbCar.first+i).inserted {
                    let car=vehicles.kerb[i]
                    let u=dot(car.p-origin,ray)/max(1e-10,dot(ray,ray))
                    guard distance_squared(origin+ray*min(1,max(0,u)),car.p)<5.76 else {continue}
                    for (a,b,c) in KerbCar.hulls[car.shape] {cast(car.world(a),car.world(b),car.world(c),.metal)}
                }
                // A fork can straddle cell edges. Rechecking a small
                // number of shared trees avoids a set on every short ray.
                for tree in treeShells[key] ?? [] where tree.intersects(from,delta,closest) {
                    let points=tree.points
                    for i in stride(from:0,to:points.count,by:3) {
                        cast(V(points[i]),V(points[i+1]),V(points[i+2]),.wood)
                    }
                }
                for item in cover[key] ?? [] {
                    let rel=origin-item.centre
                    let a=dot(ray,ray), b=dot(ray,rel)
                    let d=b*b-a*(dot(rel,rel)-item.radius*item.radius)
                    if d>=0 && a>1e-9 {
                        let hit=(-b-sqrt(d))/a
                        let y=from.y+delta.y*hit
                        if y>=item.bottom && y<=item.top {accept(hit,v(rel+ray*hit,0),item.material)}
                    }
                    if abs(delta.y)>1e-9 {
                        let hit=((delta.y<0 ? item.top:item.bottom)-from.y)/delta.y
                        if length_squared(rel+ray*hit)<=item.radius*item.radius {accept(hit,V(0,1,0),item.material)}
                    }
                }
                for b in grid[key] ?? [] where seen.insert(b.id).inserted {
                    let centre=b.points.reduce(P.zero,+)/Double(b.points.count)
                    let eave=wallHeight(b), base=survey.height(centre)+eave
                    if let shell=schoolShell[b.id] {
                        schoolBounds[b.id]!.visit(from,delta,closest) { i in
                            let (a,c,d,kind)=shell[i]
                            cast(a,c,d,kind)
                        }
                        continue
                    }
                    if b.id==Leisure.id {
                        visit(b.id,leisureShell.count) { i in
                            let (a,c,d,kind)=leisureShell[i]
                            cast(a,c,d,kind)
                        }
                        continue
                    }
                    if let shell=bazaarShell[b.id] {
                        for (a,c,d,kind) in shell {cast(a,c,d,kind)}
                    }
                    if b.id==EastRow.hardware && max(from.y,to.y)>base {
                        for (a,c,d) in eastStacks {cast(a,c,d)}
                    }
                    if let shell=swanShell[b.id] {
                        for (a,c,d) in shell {cast(a,c,d)}
                        let lo=simd_min(from,to), hi=simd_max(from,to)
                        for part in swanDetails where part.intersects(lo,hi) {
                            for (a,c,d,kind) in part.faces {cast(a,c,d,kind)}
                        }
                        continue
                    }
                    if b.id==Greyhound.id {
                        visit(b.id,greyhoundShell.count) { i in
                            let (a,c,d)=greyhoundShell[i]
                            cast(a,c,d)
                        }
                        let lo=simd_min(from,to), hi=simd_max(from,to)
                        for part in courtDetails where part.intersects(lo,hi) {
                            for (a,c,d,kind) in part.faces {cast(a,c,d,kind)}
                        }
                        continue
                    }
                    if b.id==Thatch.id {
                        visit(b.id,thatchShell.count) { i in
                            let (a,c,d,kind)=thatchShell[i]
                            cast(a,c,d,kind)
                        }
                        continue
                    }
                    if b.id==1355446716 {
                        visit(b.id,museumShell.count) { i in
                            let (a,c,d,kind)=museumShell[i]
                            cast(a,c,d,kind)
                        }
                        continue
                    }
                    if b.id==Hall.id {
                        visit(b.id,hallShell.count) { i in
                            let (a,c,d)=hallShell[i]
                            cast(a,c,d)
                        }
                        let lo=simd_min(from,to), hi=simd_max(from,to)
                        for part in hallDetails where part.intersects(lo,hi) {
                            for (a,c,d,kind) in part.faces {cast(a,c,d,kind)}
                        }
                        continue
                    }
                    if b.id==StMary.id {
                        visit(b.id,churchShell.count) { i in
                            let (a,c,d)=churchShell[i]
                            cast(a,c,d)
                        }
                        continue
                    }
                    if let shell=bellShell[b.id] {for (a,c,d) in shell {cast(a,c,d)}}
                    if b.id==Bertie.south || b.id==BertieCourt.cabin {
                        let lo=simd_min(from,to), hi=simd_max(from,to)
                        for part in (b.id==Bertie.south ? endParts:cabinParts) where part.intersects(lo,hi) {
                            for (a,c,d,kind) in part.faces {cast(a,c,d,kind)}
                        }
                    }
                    if b.id==Bertie.north {
                        let lo=simd_min(from,to), hi=simd_max(from,to)
                        for part in loadingParts where part.intersects(lo,hi) {
                            for (a,c,d,kind) in part.faces {cast(a,c,d,kind)}
                        }
                    }
                    if b.id==BellsRow.id {
                        visit(b.id,rowShell.count) { i in
                            let (a,c,d,finish)=rowShell[i]
                            cast(a,c,d,finish)
                        }
                    }
                    if b.id==Barns.id || b.id==ChurchCorner.stand {continue}
                    if b.id==SixBells.id {
                        visit(b.id,bellsShell.count) { i in
                            let (a,c,d,finish)=bellsShell[i]
                            cast(a,c,d,finish)
                        }
                    }
                    if b.id==Bakery.id {
                        let lo=simd_min(from,to), hi=simd_max(from,to)
                        for part in bakeryParts where part.intersects(lo,hi) {
                            for (a,c,d,kind) in part.faces {cast(a,c,d,kind)}
                        }
                    }
                    if b.id==Birdcage.id {
                        visit(b.id,birdShell.count) { i in
                            let (a,c,d,finish)=birdShell[i]
                            cast(a,c,d,finish)
                        }
                    }
                    if b.id==BlackHorse.id {
                        visit(b.id,horseShell.count) { i in
                            let (a,c,d,finish)=horseShell[i]
                            cast(a,c,d,finish)
                        }
                    }
                    if let faces=bookRowShell[b.id] {
                        visit(b.id,faces.count) { i in
                            let (a,c,d,finish)=faces[i]
                            cast(a,c,d,finish)
                        }
                        continue
                    }
                    if b.id==Deli.id {
                        visit(b.id,deliShell.count) { i in
                            let (a,c,d,finish)=deliShell[i]
                            cast(a,c,d,finish)
                        }
                        continue
                    }
                    if b.id==Nightingale.id {
                        visit(b.id,charityShell.count) { i in
                            let (a,c,d,finish)=charityShell[i]
                            cast(a,c,d,finish)
                        }
                    }
                    if b.id==Mend.id {
                        visit(b.id,mendShell.count) { i in
                            let (a,c,d,finish)=mendShell[i]
                            cast(a,c,d,finish)
                        }
                    }
                    if b.id==950078059 {
                        let lo=simd_min(from,to), hi=simd_max(from,to)
                        for part in petShell where part.intersects(lo,hi) {
                            for (a,c,d,kind) in part.faces {cast(a,c,d,kind)}
                        }
                    }
                    if b.id==Bank.id {
                        visit(b.id,bankShell.count) { i in
                            let (a,c,d)=bankShell[i]
                            cast(a,c,d)
                        }
                        let lo=simd_min(from,to), hi=simd_max(from,to)
                        for part in bankDetails where part.intersects(lo,hi) {
                            for (a,c,d,kind) in part.faces {cast(a,c,d,kind)}
                        }
                    }
                    if let faces=homeFaces[b.id],let wall=homes[b.id] {
                        let n=wall.n, dz=dot(ray,n)
                        if abs(dz)>1e-9 {
                            let depth=dot(origin-wall.a,n)
                            let x=dot(origin-wall.a,wall.u),dx=dot(ray,wall.u)
                            for face in faces {
                                let t=(face.z-depth)/dz
                                if t>=0 && t<=1 && t<closest && face.covers(x+dx*t,from.y+delta.y*t) {
                                    accept(t,v(n,0),face.finish)
                                }
                            }
                        }
                    }
                    let drive=drivePlans[b.id]
                    if let shell=driveShell[b.id] {for (a,c,d) in shell {cast(a,c,d)}}
                    for (start,end) in edges(wallPlans[b.id] ?? b.points) {
                        let a=drive?.trim(start,toward:end) ?? start
                        let c=drive?.trim(end,toward:start) ?? end
                        if Bazaar.isFront(b,c,a) {continue}
                        if b.id==BlackHorse.id && a==BlackHorse.end {continue}
                        if b.id==Nightingale.id && a==Nightingale.right {continue}
                        if b.id==Mend.id && a==Mend.right {continue}
                        if b.id==Bank.id && a==Bank.left {continue}
                        if b.id==BellLane.jetty && a==BellLane.origin {continue}
                        // Use the physical door and jambs inside the recessed
                        // entrance rather than the footprint across the sill.
                        if b.id==BellLane.croft && a==b.points[3] {continue}
                        let edge=c-a, divisor=det(ray,edge)
                        if abs(divisor)<1e-9 {continue}
                        let along=det(a-origin,edge)/divisor
                        if along<0 || along>1 || along>=closest {continue}
                        let across=det(a-origin,ray)/divisor
                        if across>=0 && across<=1 && from.y+delta.y*along<=base {
                            if b.id==HighStreet.law && a==b.points[3] {
                                let dx=(across-0.5)*length(edge)-2.56
                                let y=from.y+delta.y*along-survey.height((a+c)/2)
                                if abs(dx)<0.91 && y<2.19+0.853*sqrt(1-dx*dx/(0.91*0.91)) {continue}
                            }
                            accept(along,V(edge.y,0,-edge.x))
                        }
                    }
                    if max(from.y,to.y)>=base && b.id != HighStreet.grocer && HighStreet.shop(b.id) {
                        streetRoof(b,base){a,c,d,_ in cast(a,c,d)}
                    }
                    if Cooperative.contains(b.id) {
                        if max(from.y,to.y)>=base {cooperativeRoof(b,base){a,c,d,_ in cast(a,c,d)}}
                        for r in Cooperative.ranges where r.id==b.id {
                            let a=r.p(-r.width/2,0), c=r.p(r.width/2,0)
                            let top=survey.height(r.p(0,0))+r.eave
                            cast(v(a,base),v(c,base),v(a,top))
                            cast(v(a,top),v(c,base),v(c,top))
                        }
                    }
                    guard max(from.y,to.y)>=base,let roof=roofs[b.id] else {continue}
                    if b.id==158796971 {marketRoof(b,base){a,c,d,_ in cast(a,c,d)}}
                    let pts=roof.positions(eave,base)
                    for i in stride(from:0,to:roof.faces.count,by:3) {
                        cast(pts[roof.faces[i]],pts[roof.faces[i+1]],pts[roof.faces[i+2]])
                    }
                    for i in stride(from:0,to:roof.edges.count,by:2) {
                        let a=pts[roof.edges[i]], b=pts[roof.edges[i+1]]
                        if max(a.y,b.y)<=base {continue}
                        let u=V(a.x,base,a.z), w=V(b.x,base,b.z)
                        cast(a,b,u);cast(b,u,w)
                    }
                }
            }
            if from.y+delta.y*t<=survey.height(p)+streetRise(p) {
                var low=Double(max(0,j-1))/Double(steps), high=t
                // Vertical rays can span the full weapon range in one interval.
                // Bound the residual in world metres, even for steep impacts.
                let span=length(delta)
                while (high-low)*span>0.00025 {
                    let mid=(low+high)*0.5
                    if from.y+delta.y*mid<=survey.height(origin+ray*mid)+streetRise(origin+ray*mid) {high=mid}
                    else {low=mid}
                }
                let q=origin+ray*high, h=survey.height(q)
                if high<closest {
                    accept(high,V(h-survey.height(q+P(0.1,0)),0.1,h-survey.height(q+P(0,0.1))),groundKind(q))
                }
                break
            }
            if t>=closest {break}
        }
        if closest>1 {return nil}
        let point=from+delta*closest
        return Contact(point:point,normal:normal,material:finish == .stone ? Shell.finish(point,normal) ?? finish:finish)
    }
}

func checkShotBounds() {
    let audit=CommandLine.arguments.contains("--audit-shots")
    var rays=[(V,V)]()
    precondition(world.shotBounds.count==16 && world.shotBounds[Leisure.id] != nil && BookRow.ids.allSatisfy{world.shotBounds[$0] != nil} && world.shotBounds[Deli.id] != nil && world.shotBounds[Nightingale.id] != nil)
    for id in world.shotBounds.keys.sorted() {
        let root=world.shotBounds[id]!.root
        precondition(root.lo.x.isFinite && root.hi.x.isFinite)
        let centre=(root.lo+root.hi)/2, extent=(root.hi-root.lo)/2
        let radius=length(extent)+2
        let n=audit ? 256:12
        for i in 0..<n {
            let angle=Double(i)*2.39996323
            let axis=V(cos(angle),0,sin(angle))
            let level=Double(i%11)/5-1
            let eye=centre+axis*radius+V(0,level*extent.y,0)
            let target=centre-axis*radius+V(0,extent.y*sin(7*angle),0)
            rays.append((eye,target))
            let q=centre+axis*extent*Double(i%13)/10
            rays.append((q+V(0,radius,0),q-V(0,radius,0)))
            rays.append((eye,eye+axis*8))
        }
    }
    // Shared vertices and coplanar edge hits depend on traversal order.
    for (a,b,c,_) in world.birdShell.prefix(32) {
        let n=cross(b-a,c-a)
        if length_squared(n)<1e-10 {continue}
        for p in [a,(a+b)/2,(a+b+c)/3] {
            rays.append((p+normalize(n),p-normalize(n)))
        }
    }
    func trace(_ indexed:Bool)->([Contact?],Double) {
        let start=ProcessInfo.processInfo.systemUptime
        let hits=rays.map{world.contact($0.0,$0.1,indexed:indexed)}
        return (hits,(ProcessInfo.processInfo.systemUptime-start)*1000)
    }
    for i in 0..<(audit ? 4:1) {
        let first=trace(i%2==0), second=trace(i%2 != 0)
        let (fast,slow)=i%2==0 ? (first,second):(second,first)
        for (a,b) in zip(fast.0,slow.0) {
            precondition(a?.point==b?.point && a?.normal==b?.normal && a?.material==b?.material)
        }
        let count=fast.0.compactMap{$0}.count
        precondition(count>0 && count<rays.count)
        print("Landmark rays",rays.count,"hits",count,"full ms",slow.1,"indexed ms",fast.1)
    }
}

func checkContacts() {
    checkShotBounds()
    // A downward shot should hit an interior roof plane before reaching
    // terrain. Compare against a triangle centroid rather than a wall height.
    let roof=world.roofs[220455259]!
    let b=world.town.buildings.first{$0.id==220455259}!
    let centre=b.points.reduce(P.zero,+)/Double(b.points.count)
    let eave=world.wallHeight(b)
    let points=roof.positions(eave,eave+world.survey.height(centre))
    let point=roof.faces.prefix(3).reduce(V.zero){$0+points[$1]}/3
    let hit=world.contact(point+V(0,10,0),point-V(0,20,0))!
    precondition(distance(hit.point,point)<0.001 && hit.normal.y>0)
    checkKiosk()
    let bay=world.vehicles.cars[0].p
    precondition(!world.unobstructed(world.survey.point(bay,2.1),world.survey.point(bay,0.6)))
    var run=Run()
    run.pitch = -0.65
    let events=run.advance(Run.step,Controls(fire:true))
    precondition(events.contains{$0.strike == .asphalt} && !events.contains(.hit) && run.scatter>0)
    let mark=run.surfaceHit!
    precondition(mark.normal.y>0.9 && distance(run.eye,mark.point)<4)
    for _ in 0..<24 {_=run.advance(Run.step,Controls())}
    precondition(run.scatter==0 && run.index==0)
    print("Validated first contact on roofs, parked cars, telephone box and terrain, plus effect expiry")
}

func checkTreeShells(_ roots:Set<P>) {
    var checked=Set<P>(), faces=0, probes=0, raised=0, clear=0
    for (key,trees) in world.treeShells {
        for tree in trees where key==PKey(floor(tree.root/20)) {
            precondition(checked.insert(tree.root).inserted)
            let pts=tree.points
            faces+=pts.count/3
            // Check both sides of an actual bark face, including high
            // boughs and stems that cross spatial bucket boundaries.
            // At forks another branch can intercept one side of the
            // probe before it reaches the face. Try adjacent faces too.
            var matched=false
            for k in 0..<min(6,pts.count/3) {
                let i=((pts.count/6+k)%(pts.count/3))*3
                let a=V(pts[i]), b=V(pts[i+1]), c=V(pts[i+2])
                let p=(a+b+c)/3, n=normalize(cross(b-a,c-a)), x=P(p.x,p.z)
                let height=p.y-world.survey.height(x)
                if height<world.streetRise(x)+0.05 {continue}
                let ok=[-1.0,1.0].allSatisfy {sign in
                    let d=n*sign*0.0005
                    guard let hit=world.contact(p+d,p-d) else {return false}
                    return hit.material == .wood && distance(hit.point,p)<1e-6 && dot(hit.normal,n*sign)>0.999
                }
                if ok {
                    probes+=2
                    if height>3.8 {raised+=2}
                    matched=true
                    break
                }
            }
            precondition(matched,"No two-sided bark contact at "+String(describing:tree.root))
            // Sample the old cylinder near its outer rim. On a tapered
            // or forked tree many of these paths are now open.
            let reach=world.trunks[key]!.first{$0.0==tree.root}!.1-0.32
            guard reach>0.105,abs(reach-0.14)>1e-6 else {continue}
            let mid=world.survey.point(tree.root,2.1)+V(reach*0.93,0,0)
            let offset=V(0,0,reach*0.75)
            if world.unobstructed(mid-offset,mid+offset) {clear+=1}
        }
    }
    print("Bark contact mesh:",checked.count,"trees,",faces,"faces,",probes,"two-sided samples,",raised,"above 3.8 m,",clear,"open rim paths")
    precondition(checked==roots && probes==2*roots.count && raised>1000 && clear>500)
}

// Project near-field wood hits into the three north-facing reference frames.
func sampleBark(_ name:String,_ p:P,_ rise:Double,_ pitch:Double) throws {
    let eye=v(p,world.walkingHeight(p)+rise)
    let forward=V(0,sin(pitch),-cos(pitch)), up=V(0,cos(pitch),sin(pitch))
    let f=400/tan(57*Double.pi/360)
    let depth=name=="wood-flare" ? 3.6:(name=="wood-bole" ? 4.64:6.0)
    var rows=[[Int]]()
    for y in stride(from:140,through:640,by:20) {
        var row=[y]
        let axis=forward+up*((399.5-Double(y))/f)
        for x in 450...750 {
            let ray=axis+V((Double(x)-599.5)/f,0,0)
            if world.contact(eye,eye+ray*depth)?.material == .wood {row.append(x)}
        }
        rows.append(row)
    }
    try JSONEncoder().encode(rows).write(to:URL(fileURLWithPath:"build/"+name+"-hits.json"))
}
