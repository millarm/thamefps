import Foundation
import simd

/// Shapes for houses listed in areas/chinnor.json. House numbers count from 1
/// along the front and distances are metres from its left-hand end, as in
/// TowerseyArea.swift. All sizes are estimates.
///
/// The words of the towersey kit work here as well: chimney, paint, brick,
/// garage, canopy, porch, bay, gable, timber, panel, piers. These use the
/// drawing of the hampden kit:
///
///     hood 1     tiled roof on brackets above the door
///     wing 1     gabled bay at the outer end of a pair, also on bungalows
///     apron 1    white panel below the main bedroom window
///     oriel 1    shallow bay on both floors without a gable
///
/// and these are drawn here:
///
///     face 0 4.5 #c18961     one part of a front in another brick or render
///     upper 0 6 #e8e5da      the same above the ground floor only
///     front 0 4.6 2 #c18961  gable of a given height, for hipped ends where the kit finds no ridge
///     chalet                 roof brought down beside a long white dormer
///     flank left             gable and window on a part of the building that stands forward beside
///                            the front, as on the bungalows of Cotmore Gardens. Also "flank right"
struct ChinnorShape {
    let words:[String], values:[Double], tint:Int?
    var kind:String {words[0]}
    init(_ text:String) {
        words=text.split(separator:" ").map(String.init)
        values=words.compactMap(Double.init)
        tint=words.last.flatMap{Areas.colour($0)}
    }
    static let hampden=["hood":"hood","wing":"wing","apron":"panel","oriel":"bay"]
    static let own:Set<String>=["face","upper","front","chalet","flank"]
    static var chalets=[(Int,Double)](), fronts=[(Int,Double,Double)]()
    static var flanks=[(id:Int,x:Double,z:Double,y:Double)]()
}

extension World {
    func chinnorDetails(_ home:Home,_ id:Int,_ house:LocalHouse,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        func pass(_ shapes:[String])->LocalHouse {
            LocalHouse(wall:house.wall,roof:house.roof,upperColour:house.upperColour,upper:house.upper,shapes:shapes,kit:nil,basis:house.basis)
        }
        let all=(house.shapes ?? []).map{($0,ChinnorShape($0))}
        for (_,shape) in all where shape.kind=="face" || shape.kind=="upper" {
            let a=shape.values[0], b=shape.values[1], j=home.limits.lastIndex{$0<=(a+b)/2}!
            let h=TowerseyHouse(self,home,id,j+1,ground,height), whole=shape.kind=="face"
            let p=home.point((a+b)/2,0)
            parkMesh(p,home.u) { f in
                f.m.offset=ground
                f.panel(0,0.030,b-a,whole ? h.base-0.3:h.storey,height-0.12,shape.tint!)
                if whole {f.panel(0,0.034,b-a,h.base-0.3,h.base+0.2,0x77736a)}
            }
            self.tile(p).offset=0
        }
        for (_,shape) in all where shape.kind=="front" {frontGable(home,id,shape,ground,height,tile)}
        for (_,shape) in all where shape.kind=="flank" {flank(home,id,shape.words[1]=="left",ground,height,tile,probe)}
        if house.has("chalet") {chalet(home,id,ground,height,tile,probe)}
        let towersey=all.filter{TowerseyShape.kinds.contains($0.1.kind)}.map(\.0)
        if !towersey.isEmpty {towerseyDetails(home,id,pass(towersey),ground,height,tile,probe)}
        let hampden=all.compactMap{ (_,shape)->String? in
            ChinnorShape.hampden[shape.kind].map{"\($0) \(Int(shape.values[0])-1)"}
        }
        if !hampden.isEmpty {hampdenDetails(home,id,pass(hampden),ground,height,tile,probe)}
    }

    /// A gable whose roof runs back to the main slope and ends in a hip, so
    /// that it is closed from every side.
    private func frontGable(_ home:Home,_ id:Int,_ shape:ChinnorShape,_ ground:Double,_ height:Double,_ tile:Int) {
        let a=shape.values[0], b=shape.values[1], rise=shape.values[2], w=(b-a)/2, face=0.22, white=0xe7e4d9
        let roof=roofs[id]!, top=roof.vertices.map(\.z).max()!
        let ridge=roof.vertices.filter{$0.z>top-0.05}.map{dot(home.a-P($0.x,$0.y),home.n)}.min()!
        // The slopes of joined roofs must stay in view for their own check, so
        // a gable in front of one falls steeply behind.
        let joined=Wings.ids.contains(id), back=joined ? 0:max(0.6,min(6,ridge*rise/top)), hip=joined ? 1.0:w
        let p=home.point((a+b)/2,0), slope=rise/w
        parkMesh(p,home.u) { f in
            f.m.offset=ground
            f.box(0,face/2,2*w,face,height-0.24,height,shape.tint!)
            f.m.tri(f.pos(-w,face,height),f.pos(w,face,height),f.pos(0,face,height+rise),shape.tint!)
            let e=w+0.16, front=face+0.17, foot=height+0.05-0.16*slope, peak=height+rise+0.05, drop=V(0,0.18,0)
            func both(_ q:[V],_ tint:Int) {
                f.m.quad(q[0],q[1],q[2],q[3],tint);f.m.quad(q[3],q[2],q[1],q[0],tint)
            }
            let crown=f.pos(0,front,peak), end=f.pos(0,-back,peak)
            for s in [-1.0,1.0] {
                let low=f.pos(s*e,front,foot), rear=f.pos(s*e,-back-hip,foot)
                both([low,crown,end,rear],tile)
                both([low-drop,crown-drop,crown,low],white)
            }
            let l=f.pos(-e,-back-hip,foot), r=f.pos(e,-back-hip,foot)
            f.m.tri(l,r,end,tile);f.m.tri(r,l,end,tile)
        }
        self.tile(p).offset=0
        ChinnorShape.fronts.append((id,(a+b)/2,ground+height+rise*0.4))
    }

    /// The outline gives the width and position of the forward part. The gable
    /// follows its eaves and closes with a hip against the main roof.
    private func flank(_ home:Home,_ id:Int,_ left:Bool,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        let plan=(town.buildings+survey.buildings).first{$0.id==id}!.points, length=distance(home.a,home.b), white=0xe7e4d9
        let local=plan.map{P(dot($0-home.a,home.u),dot($0-home.a,home.n))}
        let walls=zip(local,local.dropFirst()+local.prefix(1)).filter { a,b in
            abs(a.y-b.y)<0.15 && a.y>0.5 && a.y<5 && abs(a.x-b.x)>3 && (left ? max(a.x,b.x)<0.4:min(a.x,b.x)>length-0.4)
        }
        guard let (a,b)=walls.first else {preconditionFailure("No forward part on \(id)")}
        let z=(a.y+b.y)/2, mid=(a.x+b.x)/2, w=abs(a.x-b.x)/2, face=0.12, rise=min(1.75,w*0.62)
        let p=home.point(mid,z), base=survey.height(p)-ground+0.065, head=base+min(2.2,max(1.82,height-base-0.24))
        parkMesh(p,home.u) { f in
            f.m.offset=ground
            let brick=home.brick(id), pane=min(2.3,2*w-1.6), sill=base+0.86
            f.box(0,face/2,2*w,face,height-0.24,height,brick)
            f.m.tri(f.pos(-w,face,height),f.pos(w,face,height),f.pos(0,face,height+rise),brick)
            nelsonSash(f,0,pane,sill,head,0.045,probe,id+(left ? 3:5),lights:3)
            f.box(0,0.07,pane+0.14,0.13,sill-0.08,sill,white)
            let e=w+0.16, front=face+0.17, foot=height+0.05-0.16*rise/w, peak=height+rise+0.05, drop=V(0,0.18,0)
            // The slopes of joined roofs must stay in view for their own check.
            let joined=Wings.ids.contains(id), back=joined ? 0:1.8, hip=joined ? 0.35:w
            func both(_ q:[V],_ tint:Int) {f.m.quad(q[0],q[1],q[2],q[3],tint);f.m.quad(q[3],q[2],q[1],q[0],tint)}
            let crown=f.pos(0,front,peak), end=f.pos(0,-back,peak)
            for s in [-1.0,1.0] {
                let low=f.pos(s*e,front,foot), rear=f.pos(s*e,-back-hip,foot)
                both([low,crown,end,rear],tile)
                both([low-drop,crown-drop,crown,low],white)
            }
            let l=f.pos(-e,-back-hip,foot), r=f.pos(e,-back-hip,foot)
            f.m.tri(l,r,end,tile);f.m.tri(r,l,end,tile)
        }
        self.tile(p).offset=0
        ChinnorShape.flanks.append((id,mid,z,ground+height+rise*0.4))
    }

    /// The front wall stands for the face of the dormer. Tiles come down at
    /// both ends of it to a low eave across the whole front.
    private func chalet(_ home:Home,_ id:Int,_ ground:Double,_ height:Double,_ tile:Int,_ probe:Int) {
        let white=0xe7e4d9, span=distance(home.a,home.b), h=TowerseyHouse(self,home,id,1,ground,height)
        let low=h.head+0.13, high=low+0.42, cheek=0.95, out=0.66
        if !Frontages.local.tiled.contains(id) {tiledStrip(home,low,high,ground)}
        let p=home.point(span/2,0)
        parkMesh(p,home.u) { f in
            f.m.offset=ground
            f.panel(0,0.030,span-0.04,high,height-0.12,white)
            for s in [-1.0,1.0] {
                let a=s*(span/2+0.06), b=s*(span/2-cheek)
                let q=[f.pos(a,out,low+0.03),f.pos(b,out,low+0.03),f.pos(b,0.24,height+0.05),f.pos(a,0.24,height+0.05)]
                f.m.quad(q[0],q[1],q[2],q[3],tile);f.m.quad(q[3],q[2],q[1],q[0],tile)
                for (x,i,k) in [(a,0,3),(b,1,2)] {
                    let foot=f.pos(x,0.01,low), top=f.pos(x,0.01,height)
                    f.m.quad(foot,q[i],q[k],top,white);f.m.quad(top,q[k],q[i],foot,white)
                }
            }
        }
        self.tile(p).offset=0
        for j in home.runs.indices {
            let l=home.limits, a=max(l[j],cheek)+0.35, b=min(l[j+1],span-cheek)-0.35, w=min(2.4,b-a)
            let q=home.point((a+b)/2,0), sill=high+0.17, top=height-0.24
            parkMesh(q,home.u) { f in
                f.m.offset=ground
                nelsonSash(f,0,w,sill,top,0.05,probe,id+j*7,lights:3)
                f.box(0,0.07,w+0.12,0.10,sill-0.07,sill,white)
            }
            self.tile(q).offset=0
        }
        ChinnorShape.chalets.append((id,ground+(low+height)/2))
    }
}

func checkChinnorArea(_ world:World) {
    var bays=0
    for (id,house) in Areas.houses where Areas.kit(id)=="chinnor" {
        let home=world.homes[id]!, length=distance(home.a,home.b)
        for text in house.shapes ?? [] {
            let shape=ChinnorShape(text)
            precondition(TowerseyShape.kinds.contains(shape.kind) || ChinnorShape.own.contains(shape.kind) || ChinnorShape.hampden[shape.kind] != nil,"Unknown shape \(text) on \(id)")
            if shape.kind=="face" || shape.kind=="upper" {
                precondition(shape.values.count==2 && shape.values[0]>=0 && shape.values[0]<shape.values[1] && shape.values[1]<=length+0.06 && shape.tint != nil,"Bad \(text) on \(id)")
            }
            if shape.kind=="front" {
                precondition(shape.values.count==3 && shape.values[0]<shape.values[1] && shape.values[1]<=length+0.06 && shape.tint != nil,"Bad \(text) on \(id)")
            }
            if shape.kind=="flank" {precondition(shape.words.count==2 && ["left","right"].contains(shape.words[1]),"Bad \(text) on \(id)")}
            if ChinnorShape.hampden[shape.kind] != nil {precondition(home.runs.indices.contains(Int(shape.values[0])-1),"No such house for \(text) on \(id)")}
            if shape.kind=="bay" {
                // Solid to a shot and to a player.
                let h=TowerseyHouse(world,home,id,Int(shape.values[0]),0,20), p=home.point(h.main,0)
                let from=v(p+home.n*1.6,world.survey.height(p)+0.45), hit=world.contact(from,from-v(home.n,0)*3)
                let depth=hit.map{dot(P($0.point.x,$0.point.z)-p,home.n)} ?? -1
                precondition(depth>0.15 && depth<TowerseyShape.bay+0.2,"Bay on \(id) at \(depth)")
                precondition(!world.clear(home.point(h.main,0.4)));bays+=1
            }
        }
    }
    for (id,y) in ChinnorShape.chalets {
        // The tiles at each end stand in front of the wall.
        let home=world.homes[id]!, p=home.point(0.45,0), from=v(p+home.n*4,y)
        let hit=world.contact(from,from-v(home.n,0)*5)
        precondition(hit != nil && dot(P(hit!.point.x,hit!.point.z)-p,home.n)>0.25,"Low roof on \(id)")
    }
    for (id,x,y) in ChinnorShape.fronts {
        let home=world.homes[id]!, p=home.point(x,0), from=v(p+home.n*4,y), hit=world.contact(from,from-v(home.n,0)*5)
        precondition(hit != nil && abs(dot(P(hit!.point.x,hit!.point.z)-p,home.n)-0.22)<0.1,"Front gable on \(id)")
    }
    for g in ChinnorShape.flanks {
        let home=world.homes[g.id]!, p=home.point(g.x,g.z), from=v(p+home.n*4,g.y), hit=world.contact(from,from-v(home.n,0)*5)
        precondition(hit != nil && abs(dot(P(hit!.point.x,hit!.point.z)-p,home.n)-0.12)<0.1,"Forward gable on \(g.id)")
    }
    print("Validated \(ChinnorShape.flanks.count) forward gables, \(bays) bays, \(ChinnorShape.fronts.count) front gables and \(ChinnorShape.chalets.count) low roofs around Chinnor Road")
}
