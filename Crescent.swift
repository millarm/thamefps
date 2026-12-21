import Foundation
import simd

/// Later than the terrain flight. Keep the low street ranges separate from
/// the park villas, including the open courts between the two roof plates.
enum Crescent {
    static let centre=P(178.5,326.5)
    // Clipped low hedges around the park terraces, with breaks at each end.
    static let gardens:[World.Verge] = {
        var result=[World.Verge]()
        for (start,end) in [(-0.02,0.44),(0.96,1.81),(2.83,3.26)] {
            for angle in stride(from:start,through:end,by:0.032) {
                let outward=P(cos(angle),sin(angle))
                let p=centre+outward*37.3
                result.append(World.Verge([p.x,p.y,1.02,0.49,-outward.y,outward.x]))
            }
        }
        return result
    }()

    struct RangePlan:Decodable {
        let id:Int, name:String, points:[P], height:Double, faces:[Int]
    }
    static let pavilion=9200000107
    struct Plans:Decodable {let blocks:[RangePlan], pavilion:RangePlan}
    static func fit(_ url:URL,_ town:inout Town,_ roofs:inout [Int:Roof],_ survey:inout Survey)throws {
        let file=url.deletingLastPathComponent().appendingPathComponent("crescent.json")
        let plans=try JSONDecoder().decode(Plans.self,from:Data(contentsOf:file))
        let ranges=plans.blocks+[plans.pavilion]
        for b in ranges {
            let plan=Building(id:b.id,name:b.name,points:b.points,height:b.height)
            town.buildings.append(plan)
            roofs[b.id]=Roof(kind:"flat",base:b.height,vertices:b.points.map{V($0.x,$0.y,0)},faces:b.faces,
                             edges:b.points.indices.flatMap{[$0,($0+1)%b.points.count]})
        }
        // A 2022 crown is now inside the southern garage range.
        for i in survey.trees.indices.reversed() {
            let t=survey.trees[i], p=P(t.x,t.y)
            if distance_squared(p,centre)<6400 && ranges.contains(where:{inside(p,$0.points)}) {
                survey.trees.remove(at:i)
                survey.radii.remove(at:i)
                survey.crowns.remove(at:i)
            }
        }
    }

    static let pairs=9200000110...9200000112, links=9200000120...9200000123

    static func checkCourts(_ world:World) {
        let starts=[P(160.76,402.14),P(182.28,398.94),P(204.74,393),P(223.95,382.03)]
        for (id,start) in zip(links,starts) {
            let plan=world.town.buildings.first{$0.id==id}!.points
            let centre=(plan[0]+plan[1])/2, axis=normalize(centre-start)
            var player=Run(exploring:true)
            player.position=start
            player.yaw=atan2(-axis.x,-axis.y)
            for _ in 0..<900 {
                if distance(player.position,centre)<0.59 {break}
                precondition(world.footing(player.position) == .asphalt,"Unpaved recess \(id) at \(player.position)")
                _=player.advance(Run.step,Controls(move:P(0,1)))
            }
            precondition(distance(player.position,centre)<0.60 && !world.clear(centre))
            for _ in 0..<40 {_=player.advance(Run.step,Controls(move:P(0,1)))}
            precondition(dot(centre-player.position,axis)>0.31)
        }
        for id in pairs {
            let b=world.town.buildings.first{$0.id==id}!, plan=b.points
            let mid=(plan[0]+plan[1])/2, u=normalize(plan[1]-plan[0]), n=P(-u.y,u.x)
            let width=distance(plan[0],plan[1])
            let ground=world.survey.height(plan.reduce(P.zero,+)/Double(plan.count))
            for (x,y,expected) in [(-0.25,1.32,SurfaceKind.metal),(0.25,1.32,.metal),
                                    (-0.375,4.1,.glass),(-0.125,4.1,.glass),(0.125,4.1,.glass),(0.375,4.1,.glass)] {
                let p=mid+u*(width*x+0.25)
                let hit=world.contact(v(p+n*1.35,ground+y),v(p-n,ground+y))!
                precondition(hit.material==expected && distance(P(hit.point.x,hit.point.z),p)<0.16,"Coach house \(id) \(x) \(hit)")
            }
        }
        print("Verified four recessed approaches, six garage doors and twelve upper windows")
    }

    static func checkWalks(_ world:World) {
        let paths=Dictionary(uniqueKeysWithValues:world.town.roads.compactMap { r in
            r.parkWalk.map{($0,r.points)}
        })
        precondition(paths.count==5)
        for (name,axis) in paths {
            for (a,b) in zip(axis,axis.dropFirst()) {
                let d=normalize(b-a), n=P(-d.y,d.x)
                for side in [-0.62,0,0.62] {
                    let p=(a+b)*0.5+n*side
                    precondition(world.clear(p) && !world.turf.vegetated(p),"Park clearance \(name) \(p)")
                    if distance(p,axis[0])<3 {continue}
                    precondition(world.footing(p) == .stone,"Park finish \(name) \(p)")
                    let top=world.survey.point(p,0.55), ground=world.survey.point(p,0)
                    let hit=world.contact(top,ground)!
                    precondition(abs(hit.point.y-ground.y-0.05)<0.001 && hit.material == .stone)
                }
            }
        }
        // Traverse each junction with continuous velocity and no position resets.
        let west=paths["west"]!, east=paths["east"]!, lawn=paths["lawn"]!
        for route in [west+east.reversed().dropFirst(),east+lawn.dropFirst()+paths["north"]!.dropFirst(),
                      west+lawn.dropFirst()+paths["terrace"]!.dropFirst()] {
            var player=Run(exploring:true)
            player.position=route[0]
            for destination in route.dropFirst() {
                for _ in 0..<240 {
                    let delta=destination-player.position
                    if length(delta)<0.12 {break}
                    player.yaw=atan2(-delta.x,-delta.y)
                    _=player.advance(Run.step,Controls(move:P(0,1)))
                }
                precondition(distance(player.position,destination)<0.12,"Park walk stopped at \(player.position)")
            }
        }
        let room=world.town.buildings.first{$0.id==pavilion}!
        let mid=(room.points[0]+room.points[1])/2, u=normalize(room.points[1]-room.points[0])
        let n=P(-u.y,u.x), centre=mid-n*4.06
        precondition(!world.clear(centre) && world.clear(mid+n*2.6))
        let hit=world.contact(world.survey.point(centre,7),world.survey.point(centre,0))!
        precondition(abs(hit.point.y-world.survey.height(centre)-room.height)<0.01)
        print("Verified five park paths, three continuous walks, stone impacts and pavilion roof")
    }

    static func check(_ world:World) {
        checkWalks(world)
        checkCourts(world)
        let roads=world.town.roads.filter{$0.name=="Mays Field"}
        precondition(roads.count==3)
        for r in roads {
            var player=Run(exploring:true)
            player.position=r.points[0]
            for (a,b) in zip(r.points,r.points.dropFirst()) {
                let d=normalize(b-a)
                player.yaw=atan2(-d.x,-d.y)
                for step in stride(from:0.0,through:distance(a,b),by:0.5) {
                    let p=a+d*step
                    precondition(world.clear(p) && world.footing(p) == .asphalt && world.streetRise(p)==0.05,"Mays Field at \(p)")
                }
                for _ in 0..<3000 {
                    if distance(player.position,b)<0.12 {break}
                    _=player.advance(Run.step,Controls(move:P(0,1)))
                }
                precondition(distance(player.position,b)<0.12,"Stopped at \(player.position) on way to \(b)")
                player.position=b; player.velocity = .zero
            }
        }
        for p in [P(165,396),P(184,396),P(247,339),P(112.14,347.11)] {
            precondition(world.footing(p) == .asphalt && world.clear(p),"Garage threshold at \(p)")
        }
        for p in [P(180,376),P(231,337),P(131,333),P(175,391)] {
            let hit=world.contact(world.survey.point(p,14),world.survey.point(p,0))!
            let h=hit.point.y-world.survey.height(p)
            precondition(!world.clear(p) && abs(h-(p.y>390 ? 5.94:9.65))<1)
        }
        print("Walked both Mays Field branches and checked villa and garage roof contacts")
    }
}

extension World {
    // Low garden room facing the rounded end of the park path.
    func gardenRoom(_ b:Building,_ m:Batch,_ h:Double) {
        let dark=0x323838, stone=0xb6a993
        roofs[b.id]!.draw(m,h,0x53585a,stone)
        for (i,pair) in edges(b.points).enumerated() {
            let (a,c)=pair, w=distance(a,c)
            let f=Front(m,(a+c)/2,c-a)
            m.wall(a,c,-0.75,h,stone)
            f.box(0,0.08,w+0.22,0.32,h-0.20,h+0.038,dark)
            f.box(0,0.03,w+0.07,0.105,-0.48,0.14,0x746e64)
            if i==0 {
                let span=(w-1.10)/8
                let probe=residential.register(f,1.52,"park/pavilion",depth:1.55)
                f.box(0,0.55,w+0.15,1.19,2.88,3.16,0x484b49)
                f.box(0,0.068,w-0.89,0.16,0.07,2.92,dark)
                for j in 0..<8 {
                    let x=(Double(j)-3.5)*span
                    windows.add(residential.probes[probe],probe,f,x,span-0.093,0.15,2.76,122+j,inset:0.16,office:true)
                    f.box(x-span/2,0.165,0.085,0.11,0.105,2.83,dark)
                    if j==3 || j==4 {
                        f.box(j==3 ? -0.158:0.158,0.235,0.035,0.07,0.78,1.56,0xb5b3a5)
                    }
                }
                for side in [-1.0,1.0] {
                    f.box(side*(w/2-0.24),0.45,0.51,0.94,-0.31,2.91,stone)
                }
            } else {
                let slats=Int(w/0.145)
                for j in 0..<slats {
                    let x=w*((Double(j)+0.5)/Double(slats)-0.5)
                    f.box(x,0.043,0.129,0.085,0.15,h-0.22,j%3==1 ? 0x796351:0x826b57)
                }
            }
        }
    }


    /// Three two-storey pairs seen from Mays Field. The shorter ranges
    /// close the sides of each courtyard and carry planted roofs.
    func crescentCourt(_ b:Building,_ m:Batch,_ h:Double) {
        let pair=Crescent.pairs.contains(b.id)
        let stone=0xb6a993, metal=0x383b38, frame=0x514f47
        let ground=m.offset
        let points=b.points
        roofs[b.id]!.draw(m,h,pair ? 0xd3c2a3:0x688948,stone)
        for (i,side) in edges(points).enumerated() {
            let (a,c)=side, w=distance(a,c)
            let f=Front(m,(a+c)*0.5,c-a)
            // Exposed garage sides start above the adjoining entrance roofs.
            let shared=pair && (i==2 || i==4)
            m.wall(a,c,shared ? 2.85:-1,h,0xe1c296)
            f.box(0,0,w+0.02,0.175,h-0.18,h+0.165,stone)
            f.box(0,0,w+0.035,0.20,h+0.165,h+0.205,metal)
            if !shared && w>1 {
                f.box(0,0.022,w,0.062,-0.45,0.21,0x89796a)
                f.box(0,0.026,w,0.069,h-0.34,h-0.275,0xc3b194)
            }
        }
        let f=Front(m,(points[0]+points[1])*0.5,points[1]-points[0])
        let w=distance(points[0],points[1])
        if !pair {
            let doors=w>5 ? 2:1
            f.box(0,0.34,w,0.73,h-0.39,h-0.23,frame)
            for i in 0..<doors {
                let x=(Double(i)+0.5)*w/Double(doors)-w/2
                let base=survey.height(f.point(x,0))-ground+0.05
                f.box(x,0.054,1.56,0.124,base-0.28,2.50,metal)
                f.box(x,0.145,1.44,0.27,base-0.15,base+0.042,stone)
                for k in 0..<9 {
                    f.panel(x-0.46+Double(k)*0.115,0.125,0.109,base+0.05,2.42,0x755846)
                }
                f.panel(x+0.536,0.123,0.288,base+0.08,2.425,0x344451)
                f.box(x+0.358,0.179,0.039,0.061,0.78,1.51,0xb5b3a5)
                f.box(x-0.99,0.115,0.158,0.18,1.68,1.99,0xe6dcc6)
            }
            return
        }

        let probe=residential.register(f,4.23,"coach/\(b.id)",depth:0.6)
        for j in 0..<4 {
            let x=(Double(j)-1.5)*w/4, width=j==0 || j==3 ? 1.57:1.88
            f.box(x,0.04,width+0.174,0.134,3.16,5.19,frame)
            f.box(x,0.083,width+0.33,0.265,3.095,3.216,stone)
            f.box(x,0.023,width+0.32,0.125,5.20,5.36,0xcbb797)
            windows.add(residential.probes[probe],probe,f,x,width,3.255,5.10,j+b.id,inset:0.131,office:true)
            f.box(x,0.142,0.068,0.038,3.245,5.12,metal)
            f.box(x,0.141,width,0.04,4.44,4.508,metal)
            // The reflective overlay has its own renderer. Give each pane
            // an impact plane just behind it in the same facade coordinates.
            parkMesh(f.point(x,0),f.u,material:.glass) { pane in
                let shift=ground-pane.m.offset
                pane.panel(0,0.121,width,3.255+shift,5.10+shift,0x344451)
            }
            m.offset=ground
        }
        for sign in [-1.0,1.0] {
            let x=sign*w/4, width=w/2-1.48
            let base=survey.height(f.point(x,0))-ground+0.05
            f.box(x,0.032,width+0.22,0.10,base-0.33,2.55,metal)
            f.box(x,0.067,width+0.46,0.176,2.55,2.745,stone)
            parkMesh(f.point(x,0),f.u,material:.metal) { door in
                let top=2.455+ground-door.m.offset
                door.panel(0,0.097,width,-0.32,top,0x353934)
                for k in 0..<11 {
                    let y=top-Double(k)*(top+0.28)/11
                    door.panel(0,0.102,width-0.04,y-(top+0.28)/11+0.014,y,0x5b5c51)
                }
            }
            m.offset=ground
            f.box(x,0.105,width,0.052,base,base+0.059,0x363834)
            f.box(sign*(w/2-0.22),0.105,0.14,0.15,1.67,1.94,0x40403d)
            f.panel(sign*(w/2-0.22),0.182,0.098,1.72,1.89,0xe5dccd)
        }
        f.box(0,0.078,0.10,0.152,-0.27,h+0.02,0x5b5750)
        for y in [0.34,2.34,4.34] {f.box(0,0.095,0.135,0.17,y,y+0.052,metal)}
        // Four smaller courtyard windows above each rear wall.
        let rear=Front(m,(points[3]+points[4])/2,points[4]-points[3])
        for x in [-5.0,-2.05,2.05,5.0] {
            rear.box(x,0.034,1.21,0.11,3.44,4.88,frame)
            rear.panel(x,0.095,1.08,3.52,4.8,0x344451)
            rear.box(x,0.106,0.055,0.04,3.49,4.83,metal)
        }
    }

    func crescent(_ b:Building,_ m:Batch,_ h:Double) {
        if Crescent.pairs.contains(b.id) || Crescent.links.contains(b.id) {
            crescentCourt(b,m,h)
            return
        }
        let stone=0xb6a993, trim=0x343338, brick=0xe1c296
        roofs[b.id]!.draw(m,h,b.id==9200000100 ? 0xd3c2a3:0x514f50,stone)
        let villa=h>6
        for (i,pair) in edges(b.points).enumerated() {
            let (a,c)=pair, middle=(a+c)/2, w=distance(a,c)
            let f=Front(m,middle,c-a), r=distance(middle,Crescent.centre)
            let facing=dot(f.n,normalize(middle-Crescent.centre))
            m.wall(a,c,-1.5,h,brick)
            f.box(0,0.015,w+0.03,0.115,h-0.09,h+0.045,trim)
            guard w>3.5 else {continue}
            let floor=survey.height(middle)-m.offset
            if !villa {
                guard b.id != 9200000106 && r>60 && facing>0.86 else {continue}
                let count=max(1,Int((w/6.7).rounded())), span=w/Double(count)
                for j in 0..<count {
                    let x=(Double(j)+0.5)*span-w/2
                    let width=min(5.2,span-0.74)
                    f.box(x,0.035,width+0.24,0.09,floor-0.25,2.52,trim)
                    for k in 0..<16 {
                        let y=2.45-Double(k)*0.17
                        f.panel(x,0.087,width,y-0.16,y,0x64594e)
                    }
                    f.box(x+width/2+0.21,0.094,0.14,0.12,1.64,1.89,0xe6dcc6)
                }
                continue
            }
            let park=r<45 && facing < -0.85
            let probe=residential.register(f,4.6,"crescent/\(b.id)/\(i)",depth:park ? 2.2:0.55)
            let count=max(2,Int((w/(park ? 2.4:3.58)).rounded())), span=w/Double(count)
            for level in 0..<3 {
                let low=Double(level)*3.11+(level==0 ? floor:0)
                let high=Double(level)*3.11+(park && level==2 ? 2.37:2.68)
                for j in 0..<count {
                    let x=park && level==2 ? 0:(Double(j)+0.5)*span-w/2
                    if park && level==2 && j != count/2 {continue}
                    let width=park && level==2 ? 2.52:min(2.64,span*(park ? 0.86:0.61))
                    let sill=low+(park && level<2 ? 0.12:0.74)
                    f.box(x,0.036,width+0.16,0.12,sill-0.075,high+0.08,trim)
                    windows.add(residential.probes[probe],probe,f,x,width,sill,high,i*9+j+level,inset:0.11,office:true)
                    f.box(x,0.128,0.054,0.045,sill,high,trim)
                }
            }
            if park {
                for y in [3.05,6.21] {f.box(0,0.78,w,1.62,y-0.22,y+0.06,stone)}
                for j in 0...count {
                    let x=Double(j)*span-w/2
                    f.box(x,1.42,0.23,0.34,floor-0.53,6.22,stone)
                }
                for y in [3.21,4.09,6.38,7.19] {f.box(0,1.39,w,0.064,y,y+0.06,trim)}
                f.box(0,1.45,w,0.27,5.74,6.84,stone)
                f.box(0,1.45,w+0.03,0.31,6.84,6.91,trim)
            }
        }
    }
}
