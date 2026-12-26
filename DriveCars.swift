import simd
import Foundation

/// Depth is measured from the front wall along the drive centreline.
/// The side names the free passage when looking out from the house.
struct DriveCar:Decodable {
    let home:Int, bay:Int, depth:Double, side:Double, outward:Bool
    func door(_ h:Home)->P {
        let a=h.limits[bay],b=h.limits[bay+1]
        let shift=(home+bay)%2==0 ? 1.0:-1.0
        return h.point((a+b)/2+(h.doors?[bay] ?? h.door ?? shift*min((b-a)*0.263,2.4)),0)
    }
    func install(_ world:World) {
        let h=world.homes[home]!
        let paint=[0x65829d,0xcacdd2,0x293f5c,0x8a302b,0x30323a,0xe1dfd7,0x526561,0x5d6068]
        world.parkedCar(door(h)+h.n*depth,outward ? h.n:-h.n,paint[(home+bay)%paint.count],0.053)
    }

    static func check(_ world:World) {
        let sites=world.driveCars
        precondition(sites.count==23)
        for (site,car) in zip(sites,world.vehicles.cars.dropLast(Bertie.parked.count).suffix(sites.count)) {
            // Some street files draw the house themselves, and keep its car.
            guard let h=world.homes[site.home] else {precondition(LocalStreets.drawn.contains(site.home));continue}
            let start=site.door(h)
            precondition(h.drives[site.bay] && distance(car.p,start+h.n*site.depth)<0.001)
            let passage=h.u*site.side*1.72
            let route=[start+h.n*1.04,start+h.n*1.04+passage,car.p+passage+h.n*2.17]
            print("Driveway",car.id,site.home,site.bay,car.p)
            for (a,b) in zip(route,route.dropFirst()) {
                let steps=Int(ceil(distance(a,b)/0.08))
                for i in 0...steps {precondition(world.clear(a+(b-a)*Double(i)/Double(steps)))}
            }
            // The plane through the wheel hubs can differ slightly from
            // the paving where it crosses a terrain triangle seam.
            for x in [-1.31,1.31] {for z in [-0.768,0.768] {
                let q=car.world(V(x,0.007,z))
                let level=world.survey.height(P(q.x,q.z))+0.053
                precondition(abs(q.y-level)<0.009)
            }}
        }
    }
}
