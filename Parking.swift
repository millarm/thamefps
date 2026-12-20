import simd
import SceneKit

extension World {
    func parking(){
        // Ear clipping keeps concave edges intact before projecting to terrain.
        func area(_ a:P,_ b:P,_ c:P)->Double {
            (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)
        }
        for lot in town.lots {
            var poly=lot
            if edges(poly).reduce(0.0,{$0+area(.zero,$1.0,$1.1)})<0 {poly.reverse()}
            while poly.count>=3 {
                var found=false
                for i in poly.indices {
                    let a=poly[(i+poly.count-1)%poly.count],b=poly[i],c=poly[(i+1)%poly.count]
                    guard area(a,b,c)>0 else {continue}
                    if poly.contains(where:{p in p != a && p != b && p != c &&
                        area(a,b,p)>=0 && area(b,c,p)>=0 && area(c,a,p)>=0}) {continue}
                    surface([a,c,b],0.034,0x67696a)
                    poly.remove(at:i);found=true;break
                }
                if !found {break}
            }
        }
        var lines=Set<[P]>()
        for (id,bay) in zip(town.bayIDs,town.bays) {
            for (a,b) in edges(bay) {
                guard !lines.contains([b,a]),lines.insert([a,b]).inserted else {continue}
                ribbon(a,b,0.087,0.054,0xe4ddca)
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
    func parkedCar(_ p:P,_ d:P,_ paint:Int) {
        for x in [-1.34,-0.65,0,0.65,1.34] {obstacles.append((p+d*x,0.83))}
        let surface=length(p)<180 ? ParkingArea.level:0.014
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

    private func chargeMark(_ bay:[P]) {
        let c=bay.reduce(P.zero,+)/4
        let u=ParkingArea.longAxis(bay),n=P(-u.y,u.x)
        func pt(_ x:Double,_ z:Double)->P {c+u*x+n*z}
        let white=0xefe9ce
        // Painted plug with two pins and a short tail. Follow the terrain.
        surface([pt(-0.79,-0.65),pt(-0.79,0.65),pt(0.79,0.65),pt(0.79,-0.65)],0.044,0x397564)
        func line(_ a:Double,_ b:Double,_ x:Double,_ z:Double){
            ribbon(pt(a,b),pt(x,z),0.066,0.051,white)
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

func checkParking() {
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
