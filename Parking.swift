import simd
import SceneKit

extension World {
    // Index parking areas and narrow paths below road level. Raised footways
    // and the bespoke market paving retain priority in the street grid.
    private func groundFace(_ t:[P],_ rise:Double,overlay:Bool=false) {
        let lo=PKey(floor(t.reduce(t[0],simd_min)/8)),hi=PKey(floor(t.reduce(t[0],simd_max)/8))
        for x in lo.x...hi.x {for y in lo.y...hi.y {
            let key=PKey(x,y)
            if overlay && groundLayers[key]==nil {continue}
            groundLayers[key,default:[]].append((t,rise,.asphalt))
        }}
    }
    func indexGroundLayers(_ network:Streets) {
        for faces in [network.road,network.drives] {
            for t in faces {groundFace(t,0.05,overlay:true)}
        }
        for faces in [network.paths.bed,network.paths.edge,network.paths.joint] {
            for t in faces {groundFace(t,0.04,overlay:true)}
        }
        for (key,layers) in groundLayers {
            streetGrid[key,default:[]].append(contentsOf:layers.sorted{$0.1>$1.1})
        }
        groundLayers.removeAll()
    }
    func groundPolygon(_ polygon:[P],_ rise:Double,_ tint:Int) {
        // Convex, clockwise in east/south coordinates. Reverse the triangles
        // for the point-in-triangle test used by streetLayer.
        for i in 2..<polygon.count {groundFace([polygon[0],polygon[i],polygon[i-1]],rise)}
        surface(polygon,rise,tint)
    }
    func groundStrip(_ a:P,_ b:P,_ width:Double,_ rise:Double,_ tint:Int) {
        let u=normalize(b-a), side=P(-u.y,u.x)*width*0.5
        groundPolygon([a-side,a+side,b+side,b-side],rise,tint)
    }
    func parking(){
        // Ear clipping keeps concave edges intact before projecting to terrain.
        func area(_ a:P,_ b:P,_ c:P)->Double {
            (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)
        }
        for lot in town.lots {
            let paint=lot.first==UpperParking.corner ? 0x505054:0x67696a
            var poly=lot
            if edges(poly).reduce(0.0,{$0+area(.zero,$1.0,$1.1)})<0 {poly.reverse()}
            while poly.count>=3 {
                var found=false
                for i in poly.indices {
                    let a=poly[(i+poly.count-1)%poly.count],b=poly[i],c=poly[(i+1)%poly.count]
                    guard area(a,b,c)>0 else {continue}
                    if poly.contains(where:{p in p != a && p != b && p != c &&
                        area(a,b,p)>=0 && area(b,c,p)>=0 && area(c,a,p)>=0}) {continue}
                    groundPolygon([a,c,b],ParkingArea.level,paint)
                    poly.remove(at:i);found=true;break
                }
                if !found {break}
            }
        }
        var lines=Set<[P]>()
        for (id,bay) in zip(town.bayIDs,town.bays) {
            for (a,b) in edges(bay) {
                guard !lines.contains([b,a]),lines.insert([a,b]).inserted else {continue}
                if town.charging.contains(id) {
                    groundStrip(a,b,0.10,0.054,0xece7d7)
                } else {
                    groundStrip(a,b,0.087,0.054,0xe4ddca)
                }
            }
            if town.charging.contains(id) {chargeMark(bay)}
        }
        // Keep the original probe order for the four town-centre cars
        // and the business park, independent of OSM enumeration order.
        for (i,id) in [1038782275,1038782276,1038782278,1038782279].enumerated() {
            let bay=town.bay(id)
            let axis=normalize(bay[2]-bay[1])*(i==1 || i==2 ? -1.0:1.0)
            parkedCar(bay.reduce(P.zero,+)/4,axis,[0x48586b,0x963c37,0xe5e4dc,0x213d52][i])
        }
    }
    func parkedCar(_ p:P,_ d:P,_ paint:Int,_ paved:Double?=nil) {
        let surface=paved ?? (length(p)<180 ? ParkingArea.level:0.014)
        let car=MotorCar(p,normalize(d),paint,vehicles.cars.count,survey,surface)
        vehicles.cars.append(car)
        let lo=PKey(floor((p-2.95)/20)),hi=PKey(floor((p+2.95)/20))
        for x in lo.x...hi.x {for y in lo.y...hi.y {
            vehicles.index[PKey(x,y),default:[]].append(car)
        }}
    }
}

extension Town {
    func bay(_ id:Int)->[P] {bays[bayIDs.firstIndex(of:id)!]}
}

enum ParkingArea {
    // OSM 40521403 joins two aisles through the northernmost pair of
    // charging bays. Keep the junctions and pass outside their edge.
    static let crossing:[P] = {
        let a=P(-70.09,61.23), b=P(-83.96,55.31)
        let u=normalize(b-a), n=P(-u.y,u.x)
        return [a,a+u*1.1+n*2.0,b-u*1.1+n*2.0,b]
    }()
    static let level=0.034
    static let west=[1038782282,1038782283,1038782285,1038782286,1038782287,1038782289]
    static let occupied:Set<Int>=[1559129773,1559129776,1559129777,1559129780,1559129781,1559129783]
    // Each pair of cabinets faces away from the seam between the rows.
    // Infer this seam from the four mapped corners by each hatched gap.
    static let groups=[[1559129773,1559129775,1559129774,1559129776],
                       [1559129777,1559129779,1559129778,1559129780],
                       [1559129781,1559129784,1559129782,1559129783]]
    struct Station {
        let centre,axis:P
        init(_ ids:[Int],_ town:Town) {
            let outlines=ids.map(town.bay)
            let centres=outlines.map{$0.reduce(P.zero,+)/4}
            axis=normalize(centres[2]+centres[3]-centres[0]-centres[1])
            let mid=centres.reduce(P.zero,+)/4
            centre=outlines.map{row in row.min {distance_squared($0,mid)<distance_squared($1,mid)}!}.reduce(P.zero,+)/4
        }
        func post(_ side:Double)->P {centre+axis*(0.187*side)}
    }
    static func longAxis(_ points:[P])->P {
        let d=edges(points).map{$0.1-$0.0}.max{length_squared($0)<length_squared($1)}!
        return normalize(d.x<0 ? -d:d)
    }
}

extension World {
    func additionalParking() {
        let paints=[0x234966,0xd4d0c8,0x772d30,0x354337,0xe4e1d7,0x403f45]
        for (j,id) in ParkingArea.west.enumerated() {
            let bay=town.bay(id)
            let axis=normalize(bay[2]-bay[1])
            parkedCar(bay.reduce(P.zero,+)/4,j==2 || j==5 ? -axis:axis,paints[j])
        }
        for (i,ids) in ParkingArea.groups.enumerated() {
            let row=ParkingArea.Station(ids,town)
            for s in [-1.0,1.0] {
                let outward=row.axis*s
                let u=P(outward.y,-outward.x), p=row.post(s)
                let number=i*2+(s>0 ? 1:0)
                barrier(p-u*0.32,p+u*0.32,0.171)
                parkMesh(p,u,material:.metal) {f in
                    f.m.offset+=ParkingArea.level
                    f.chargingStation(number+1)
                }
                for d in [-0.494,0.494] {
                    let foot=p+outward*0.208+u*d
                    barrier(foot,foot,0.062)
                    parkMesh(foot,u,material:.metal) {f in
                        f.m.offset+=ParkingArea.level
                        for (y,h,r,c) in [(-0.02,0.075,0.096,0x555756),(0.06,0.863,0.063,0xa9afb6),
                                         (0.665,0.77,0.064,0xe3aa29),(0.86,0.874,0.064,0x9ca5a5)] {
                            f.rod(f.pos(0,0,y),f.pos(0,0,h),r,c,14)
                        }
                    }
                }
                for id in (s<0 ? ids.prefix(2):ids.suffix(2)) where ParkingArea.occupied.contains(id) {
                    let bay=town.bay(id)
                    let axis=ParkingArea.longAxis(bay)*s
                    parkedCar(bay.reduce(P.zero,+)/4+axis*0.216,-axis,paints[(number+4)%6])
                }
            }
        }
    }

    func upperHighParking() {
        let paints=[0x202d39,0xdedfdc,0x939c9e,0x374555,0x7d2c2d,0x1d3854,0x4c555b,
                    0xebe6d9,0x424348,0xa03b34,0x295469,0x747574,0x223f39,0x252326]
        // The mapped parking polygon ends at the stall heads. Continue
        // asphalt to the service lane without paving the opposite footway.
        let lane=town.roads.first{$0.points.first==P(122.62,81.98)}!.points
        for (a,b) in zip(lane,lane.dropFirst()) {
            let d=normalize(b-a), inset=P(-d.y,d.x)*2.65
            groundStrip(a+inset-d*0.19,b+inset+d*0.19,5.3,0.029,0x505054)
        }
        var colours=RandomStream(state:37992314)
        for row in UpperParking.rows {
            let end=row.at(0,row.count)
            groundStrip(row.at(0,0),end,0.085,0.055,0xe1dfd3)
            for i in 0...row.count {
                groundStrip(row.at(-4.83,i),row.at(4.83,i),0.084,0.054,0xe1dfd3)
            }
            for (p,heading) in row.cars {
                let colour=Int(colours.next()*Double(paints.count))
                parkedCar(p,heading,paints[colour],ParkingArea.level)
            }
        }
    }

    private func chargeMark(_ bay:[P]) {
        let c=bay.reduce(P.zero,+)/4
        let u=ParkingArea.longAxis(bay),n=P(-u.y,u.x)
        func pt(_ x:Double,_ z:Double)->P {c+u*x+n*z}
        let white=0xefe9ce
        // Painted plug with two pins and a short tail. Follow the terrain.
        groundPolygon([pt(-0.79,-0.65),pt(-0.79,0.65),pt(0.79,0.65),pt(0.79,-0.65)],0.044,0x397564)
        func line(_ a:Double,_ b:Double,_ x:Double,_ z:Double){
            groundStrip(pt(a,b),pt(x,z),0.066,0.051,white)
        }
        line(-0.19,-0.29,0.25,-0.29);line(-0.19,0.29,0.25,0.29)
        line(0.23,-0.36,0.23,0.36)
        for z in [-0.148,0.148] {line(0.23,z,0.526,z)}
        for j in 0..<12 {
            let t=Double(j)*Double.pi/12,e=t+Double.pi/12
            line(-0.18-0.218*sin(t),0.29*cos(t),-0.18-0.218*sin(e),0.29*cos(e))
        }
        line(-0.39,0,-0.634,0)
    }
}

private extension Front {
    func chargingStation(_ number:Int) {
        let white=0xe6e5de, rim=0xaaaeb0, black=0x25272a, green=0x66ac46, rubber=0x181a1d
        box(0,0,0.602,0.286,-0.026,0.142,black)
        box(0,0,0.63,0.31,0.127,1.58,white)
        box(0,0,0.642,0.319,1.564,1.686,black)
        sign("EZ-CHARGE",0.421,0.06,0.164,1.625,0x9adb75)
        box(0,0.162,0.432,0.038,0.999,1.525,rim)
        box(0,0.183,0.389,0.022,1.024,1.503,black)
        panel(0,0.196,0.303,1.317,1.469,0x384554)
        panel(0,0.198,0.152,1.365,1.432,0x839fa1)
        panel(0,0.159,0.442,0.13,0.993,green)
        panel(0,0.163,0.379,0.316,0.812,white)
        circle(0,0.166,0.679,0.13,0x225d85)
        sign("Park &",0.172,0.044,0.169,0.711,white)
        sign("Charge",0.187,0.043,0.169,0.652,white)
        sign("CHARGER  00"+String(number),0.298,0.041,0.168,0.451,black)
        for d in [-1.0,1.0] {
            let x=0.097*d
            box(0.286*d,0.156,0.008,0.008,1.057,1.526,0x83db9e)
            circle(x,0.196,1.146,0.075,rubber)
            circle(x,0.199,1.146,0.057,0x3c4041)
            rod(pos(x,0.195,1.146),pos(x,0.267,1.128),0.032,rubber,10)
            sign(d<0 ? "A":"B",0.042,0.044,0.166,0.93,white,d*0.155)
            rod(pos(d*0.294,0.01,1.109),pos(d*0.378,0.01,1.034),0.046,black,10)
            rod(pos(d*0.373,0.01,1.046),pos(d*0.416,0.01,0.958),0.04,white,10)
            rod(pos(d*0.416,0.01,0.967),pos(d*0.422,0.01,0.912),0.026,black)
            // Two hanging cable legs, with a round return above the asphalt.
            func lead(_ j:Int)->V {
                let t=Double(j)*Double.pi/28
                let sleeve=0.5-0.5*cos(t)
                let y=0.069+(1-sin(t))*(1.059-0.216*sleeve)
                return pos(d*(0.097+0.325*sleeve),0.267-0.257*sleeve+0.047*sin(t),y)
            }
            for j in 0..<28 {rod(lead(j),lead(j+1),0.012,rubber,7)}
        }
    }
}

// The OSM trees mark the ends of the double rows. Follow the direction
// of aisle 359269815 and shorten the rows as the market narrows eastward.
// Each string describes one side, from the tree towards the shopfronts.
// i/o = nose in/out, . = vacant, - = aligned empty bays for walking across.
enum UpperParking {
    static let corner=P(220.49,184.69)
    static let along=normalize(P(18.9,-22.15))
    static let across=P(-along.y,along.x)
    struct Row {
        let tree:P, left:String, right:String
        var count:Int {left.count}
        func at(_ x:Double,_ i:Int)->P {tree+across*x+along*(1.46+2.49*Double(i))}
        var cars:[(P,P)] {
            var result=[(P,P)]()
            for (side,bays) in [(-1.0,left),(1.0,right)] {
                for (i,c) in bays.enumerated() where c=="i" || c=="o" {
                    let p=at(2.42*side,i)+along*1.245
                    result.append((p,across*(c=="i" ? -side:side)))
                }
            }
            return result
        }
        init(_ tree:P,_ left:String,_ right:String) {
            self.tree=tree;self.left=left;self.right=right
            precondition(left.count==right.count)
        }
    }
    static let rows=[
        Row(P(120.88,121.52),"..-oooioo","oo-i..io."),
        Row(P(133.25,131.49),"oiiio-ioo",".oii.-..o"),
        Row(P(145.6,141.47),"o.-ioo..","oo-.oo.o"),
        Row(P(158.19,151.17),"oooo-i.","oo..-io"),
        Row(P(171.26,160.32),"ii-ooo","oi-ooo"),
        Row(P(184.63,169.11),"oo.-.","io.-o"),
        Row(P(198.14,177.74),"i-o",".-."),
        Row(P(211.54,186.32),"i-","i-")
    ]
}

private func checkUpperParking() {
    let lot=world.town.lots.first{$0.first==UpperParking.corner}!
    let rows=UpperParking.rows
    precondition(rows.reduce(0){$0+2*$1.count}==98)
    func walk(_ start:P,_ end:P) {
        var run=Run(exploring:true)
        run.position=start
        for _ in 0..<900 {
            let delta=end-run.position
            if length(delta)<0.12 {return}
            run.yaw=atan2(-delta.x,-delta.y)
            _=run.advance(Run.step,Controls(move:P(0,1),sprint:true))
        }
        print("Parking walk stopped",start,end,run.position)
        preconditionFailure("Blocked parking route")
    }
    for row in rows {
        precondition(world.town.trees.contains(row.tree))
        for x in [-4.83,4.83] {
            for i in 0...row.count {precondition(inside(row.at(x,i),lot))}
        }
        let gap=Array(row.left).firstIndex(of:"-")!
        precondition(Array(row.right)[gap]=="-")
        let mid=row.at(0,gap)+UpperParking.along*1.245
        walk(mid-UpperParking.across*6,mid+UpperParking.across*6)
    }
    let starts=[P(114.7,116.54),P(127.07,126.5),P(139.43,136.48),P(151.78,146.47),
                P(164.61,155.88),P(177.91,164.75),P(191.35,173.46),P(204.92,182.03)]
    for p in starts {
        let end=world.town.roads.first{$0.points.first==p && $0.width==3.5}!.points.last!
        walk(p,end);walk(end,p)
    }
    print("Validated 98 Upper High Street bays, 16 aisle runs and eight cross-row walks")
}

func checkParking() {
    checkUpperParking()
    let route=ParkingArea.crossing
    precondition(world.town.roads.contains {r in
        zip(r.points,r.points.dropFirst()).contains{$0==route[0] && $1==route[3]}
    })
    for (a,b) in zip(route,route.dropFirst()) {
        let u=normalize(b-a), crosswise=P(-u.y,u.x)
        let steps=Int(ceil(distance(a,b)/0.08))
        for i in 0...steps {
            let p=a+(b-a)*Double(i)/Double(steps)
            for x in [-0.5,0,0.5] {
                let q=p+crosswise*x
                precondition(world.clear(q) && world.streetRise(q)>=0.04,"Charging path blocked at \(q)")
            }
        }
    }
    print("Verified Southern Road crossing between both parking aisles")
    let patches:[(P,Double)]=[(P(102,-169),0.04),(P(100,-171),ParkingArea.level),(P(-33,87),ParkingArea.level),
                             (P(74.23,-131.66),0.05),(Bertie.at(103.775,4.6),0.014),
                             (Bertie.at(102.5,4.6),0.049),(Bertie.at(85,8.5),0.014)]
    for (p,rise) in patches {
        let q=world.survey.point(p,rise)
        let hit=world.contact(q+V(0,0.3,0),q-V(0,0.1,0))!
        print("Parking impact",p,rise,hit.point.y-q.y,hit.material)
        precondition(hit.material == .asphalt && distance(hit.point,q)<0.00026)
    }
    let town=world.town
    precondition(town.bays.count==27 && Set(town.bayIDs).count==27)
    precondition(Set(town.charging)==Set(ParkingArea.groups.flatMap{$0}))
    for (id,bay) in zip(town.bayIDs,town.bays) {
        let c=bay.reduce(P.zero,+)/4
        let occupied=world.vehicles.cars.contains{distance_squared($0.p,c)<0.3*0.3}
        precondition(world.clear(c) != occupied,"Parking clearance at \(id)")
        if town.charging.contains(id) {precondition(occupied==ParkingArea.occupied.contains(id))}
    }
    for (a,b) in [(P(-91.05,75.83),P(-83.96,55.31)),(P(-77.61,81.31),P(-70.09,61.23)),
                  (P(-83.28,-74.95),P(-104.22,-98.78))] {
        let d=normalize(b-a)
        for i in 1..<100 {
            let p=a+(b-a)*Double(i)/100
            precondition(world.clear(p))
            if a.y<0 {precondition(world.streetRise(p+P(d.y,-d.x)*0.2)<0.06)}
        }
    }
    for ids in ParkingArea.groups {
        let row=ParkingArea.Station(ids,town)
        for s in [-1.0,1.0] {
            let p=row.post(s),n=row.axis*s
            let y=world.survey.height(p)+ParkingArea.level
            precondition(!world.clear(p))
            let hit=world.contact(v(p+n*0.68,y+1.31),v(p,y+1.31))!
            precondition(hit.material == .metal && abs(distance(hit.point,v(p,y+1.31))-0.196)<0.006)
            let u=P(n.y,-n.x)
            for dx in [-0.494,0.494] {
                let q=p+n*0.208+u*dx
                precondition(!world.clear(q))
                let level=world.survey.height(q)+ParkingArea.level
                let top=world.contact(v(q,level+1.45),v(q,level+0.32))!
                precondition(top.material == .metal && abs(top.point.y-level-0.874)<0.002)
            }
        }
    }
    print("Validated 27 mapped parking bays, six dual chargers and twelve steel bollards")
}
