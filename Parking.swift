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
        for (i,bay) in town.bays.enumerated() {
            for (a,b) in edges(bay) {ribbon(a,b,0.09,0.054,0xe4ddca)}
            if i==2 || i==5 {continue}
            let centre=bay.reduce(P.zero,+)/Double(bay.count)
            let axis=normalize(bay[2]-bay[1])*(i%2==0 ? 1.0 : -1.0)
            parkedCar(centre,axis,[0x48586b,0x963c37,0x555555,0xe5e4dc,0x213d52][i%5])
        }
    }
    func parkedCar(_ p:P,_ d:P,_ paint:Int) {
        for x in [-1.34,-0.65,0,0.65,1.34] {obstacles.append((p+d*x,0.83))}
        let surface=length(p)<180 ? 0.034:0.014
        let car=MotorCar(p,normalize(d),paint,vehicles.cars.count,survey,surface)
        vehicles.cars.append(car)
        let lo=PKey(floor((p-2.95)/20)),hi=PKey(floor((p+2.95)/20))
        for x in lo.x...hi.x {for y in lo.y...hi.y {
            vehicles.index[PKey(x,y),default:[]].append(car)
        }}
    }
}
