import Foundation
import simd

extension World {
    func warehouse(_ b:Building)->Bool {
        // Three buildings at the south-west corner are shown as a newer,
        // multi-storey development in the aerial view of Wenman Road.
        if [220455263,729714144,729714172].contains(b.id) {return false}
        return town.industrial.contains(b.id)
    }

    func factoryWall(_ b:Building,_ f:Front,_ width:Double,_ h:Double,_ ground:Double) {
        let cladding=0x9ca6a8, trim=0x4c575c, dark=0x293740
        let paint=b.id==220455259 ? 0x2975a7:[0x456875,0x697778,0x435169][b.id%3]
        let floor=survey.height(f.origin)-ground
        let half=width/2
        let showBays:Bool
        switch b.id {
        case 220455259:showBays=f.n.y>0.85
        case 220455258:showBays=f.n.y < -0.85
        case 220455265,220455266:showBays=f.n.x>0.85
        case 220650987,220650988:showBays=f.n.x < -0.85
        default:showBays=width>=12 && (f.n.x>0.6 || f.n.y>0.65)
        }
        let base=showBays ? 0x9a583f:cladding
        f.panel(0,0.023,width,floor+1.05,h,base)
        f.box(0,0.081,width+0.12,0.19,h-0.21,h+0.08,trim)
        f.box(-half+0.074,0.096,0.156,0.16,floor-0.32,h,trim)
        if !showBays || width<8 || h-floor<3.1 {return}
        let count=b.id==220455259 ? 9:max(1,Int((width+2)/15))
        let step=width/Double(count)
        for i in 0..<count {
            let x=(Double(i)+0.5)*step-half
            let doorX=x-step*0.19
            let top=min(h-0.37,floor+4.57)
            let w=min(4.44,step*0.43)
            f.box(doorX,0.092,w+0.29,0.19,floor-0.42,top+0.12,dark)
            f.panel(doorX,0.20,w,floor-0.4,top,paint)
            for y in stride(from:floor+0.1,to:top,by:0.158) {
                f.panel(doorX,0.214,w,y,y+0.018,trim)
            }
            f.box(doorX,0.198,w+0.22,0.37,top,top+0.145,trim)
            let entrance=x+step*0.096
            f.panel(entrance,0.061,1.08,floor-0.16,floor+2.32,paint)
            f.panel(entrance,0.074,0.85,floor+0.84,floor+2.17,0x344451)
            f.box(entrance,0.38,1.68,0.87,floor+2.33,floor+2.42,dark)
            f.panel(entrance,0.09,0.51,floor+1.36,floor+1.67,0xdedbc8)
            for level in 0...1 {
                let bottom=floor+0.96+Double(level)*2.77
                if bottom+1.2>h-0.2 {continue}
                let span=step*0.245
                let mid=x+step*0.31
                f.panel(mid,0.05,span+0.19,bottom-0.09,bottom+1.16,0xd0cec1)
                f.panel(mid,0.067,span,bottom,bottom+1.08,0x344451)
                for j in -1...1 {f.panel(mid+Double(j)*span/4,0.082,0.055,bottom,bottom+1.08,trim)}
            }
            f.box(x+step/2-0.11,0.124,0.118,0.168,floor-0.43,h,trim)
            if b.id==220455259 {f.sign(String(i+9),0.72,0.46,0.245,top-0.48,0xeaf0e9,doorX)}
        }
    }

    func businessPark(){
        // Surveyed footprint corners and service road centrelines define the
        // courtyard. The individual parking stripes and cars are illustrative.
        let u=normalize(P(140.11,33.49)), n=P(-u.y,u.x)
        let origin=P(608.03,786.99)
        func pt(_ x:Double,_ z:Double)->P {origin+u*x+n*z}
        func yard(_ x:Double,_ z:Double,_ width:Double,_ depth:Double){
            surface([pt(x,z),pt(x,z+depth),pt(x+width,z+depth),pt(x+width,z)],0.014,0x747676)
        }
        yard(-5,-0.5,152,45)
        yard(84,42,63,119)
        yard(145,-29,51,190)
        yard(-4,88,88,42)
        func row(_ start:Double,_ z:Double,_ count:Int,_ seed:Int,_ turn:Bool=false) {
            func bay(_ i:Double,_ depth:Double)->P {
                turn ? pt(start+depth,z+2.59*i):pt(start+2.59*i,z+depth)
            }
            let axis=turn ? u:n
            for j in 0...count {
                ribbon(bay(Double(j),0),bay(Double(j),4.95),0.09,0.047,0xe4ddca)
                if j==count || (j+seed)%4>1 {continue}
                let p=bay(Double(j)+0.5,2.45)
                // Do not block a mapped access lane or place a car in a wall.
                if [-2.0,0.0,2.0].contains(where:{!clear(p+$0*axis)}) {continue}
                if town.roads.contains(where:{road in
                    zip(road.points,road.points.dropFirst()).contains {a,b in
                        let d=b-a,t=min(1,max(0,dot(p-a,d)/max(0.01,dot(d,d))))
                        return distance(p,a+t*d)<road.width/2+2.4
                    }
                }) {continue}
                parkedCar(p,(j+seed)%3==0 ? axis:-axis,[0x48586b,0x963c37,0x474849,0xd9d8d1,0x25364b][(j+seed)%5])
            }
            ribbon(bay(0,0),bay(Double(count),0),0.085,0.047,0xe4ddca)
        }
        for (i,x) in [2.4,16.3,21.3,30.9,35.9,50.4,55.4,70.7,75.7,88.4].enumerated() {
            row(x,19.5,8,i,true)
        }
        row(114.9,23.5,10,2)
        row(114.9,37.4,10,3)
        row(114.9,69.8,10,4)
        row(114.9,104.0,10,5)
        row(114.9,114.6,10,6)
        row(114.9,139.5,10,7)
        row(35.9,115.9,17,4)
        for block in Office.blocks {officeCourt(block)}
    }
}
