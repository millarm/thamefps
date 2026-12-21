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
            precondition(!world.clear(p) && abs(h-(p.y>390 ? 3.24:9.65))<1)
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


    func crescent(_ b:Building,_ m:Batch,_ h:Double) {
        let stone=0xb6a993, trim=0x343338, brick=0xe1c296
        roofs[b.id]!.draw(m,h,0x514f50,stone)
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
