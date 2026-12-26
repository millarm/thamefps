import Foundation
import simd

/// The works on Lupton Road, Dormer Road and Bandet Way, and the three large
/// sheds on Jane Morbey Road. Colours and openings follow letting photographs
/// and two oblique aerial views where those exist. Plans and most heights stay
/// as surveyed. notes/IndustrialUnits.md says what was seen and what is guessed.
enum IndustrialUnits {
    static let buff=0x947968, brown=0xab7456, red=0x98533d, grey=0xa9b0b8, greyRib=0x959da6, white=0xd9dcdb, whiteRib=0xbfc4c4
    static let trim=0x59636a, frame=0x30343a, pvc=0xe9eae8, steel=0x7d858b, green=0x2a443a, teal=0x259c98

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case 729714173:kubota(w,b)
        case 729714162:kubotaSouth(w,b)
        case 766644686:kubotaOffice(w,b)
        case 9000000979:store(w,b)
        case 766643256:kubotaEast(w,b)
        case 766642634,766642633,766642609:gardenCity(w,b)
        case 766643257:brownWorks(w,b)
        case 766643784:bandedWorks(w,b)
        case 766643994:mkmShed(w,b)
        case 766643901:mkmShowroom(w,b)
        case 766643899,766643900:southOfYard(w,b)
        case 766644122:twinSheds(w,b)
        case 766644123:greyOffice(w,b)
        case 766644254:creamFront(w,b)
        case 766644366:buffUnit(w,b)
        case 766644367:whiteRoof(w,b)
        case 766644368:backStore(w,b)
        case 766644369:numberSix(w,b)
        case 766644684:flatBrick(w,b)
        case 766644685:flatFront(w,b)
        case 729714147,729714168,729714155:thameForty(w,b)
        default:return false
        }
        return true
    }

    // MARK: Shared parts

    /// Walls between pairs of points, left to right as seen from outside. `high`
    /// is above the ground in the middle of the building.
    static func walls(_ w:World,_ b:Building,_ runs:[(P,P)],_ high:Double,_ tint:Int,from:Double = -0.8,_ each:(Int,Shell,Double)->Void) {
        let ground=level(w,b)
        for (i,(a,c)) in runs.enumerated() {
            let s=Shell(w,b.id,a,c,rise:0.02), h=ground+high-s.base
            s.face([s.at(0,0,from),s.at(s.w,0,from),s.at(s.w,0,h),s.at(0,0,h)],tint,s.out)
            each(i,s,h);s.done()
        }
    }
    static func level(_ w:World,_ b:Building)->Double {w.survey.height(b.points.reduce(P.zero,+)/Double(b.points.count))}
    /// A brick lower wall with upright sheeting over it and a trim at the top.
    static func skin(_ s:Shell,_ h:Double,_ brick:Int?,_ low:Double,_ rib:Int,_ cap:Int,gap:Double=1.0,peak:Double=0) {
        if let brick {s.f.panel(s.w/2,0.02,s.w,-0.7,low,brick)}
        WenmanRoad.ribs(s,0,s.w,brick==nil ? 0.15:low,h-0.12,rib,gap,peak:peak)
        s.f.box(s.w/2,0.06,s.w+0.12,0.16,h-0.14,h+0.06,cap)
    }
    /// The upstand that hides a low roof from the road.
    static func parapet(_ s:Shell,_ h:Double,_ rise:Double,_ clad:Int,_ rib:Int,_ cap:Int) {
        s.f.box(s.w/2,-0.1,s.w,0.2,h-0.05,h+rise,clad)
        WenmanRoad.ribs(s,0,s.w,h-0.1,h+rise,rib,1.0)
        s.f.box(s.w/2,-0.08,s.w+0.1,0.34,h+rise,h+rise+0.12,cap)
    }
    /// Low ridges side by side, `long` metres along `u`, with pale sheets let in.
    static func ridges(_ s:Shell,_ o:P,_ u:P,_ long:Double,_ across:P,_ bays:Int,_ low:Double,_ high:Double,_ tint:Int,_ sheets:Int,_ pale:Int) {
        let step=across/Double(bays), up=V(0,1,0)
        for k in 0..<bays {
            for side in [0.0,1.0] {
                // `t` runs from the gutter to the ridge.
                func q(_ x:Double,_ t:Double,_ lift:Double=0)->V {
                    v(o+u*x+step*(Double(k)+(side==0 ? t/2:1-t/2)),low+(high-low)*t+lift)
                }
                s.face([q(0,0),q(long,0),q(long,1),q(0,1)],tint,up)
                guard sheets>0 else {continue}
                let gap=long/Double(sheets)
                for i in 0..<sheets {
                    let x=gap*(Double(i)+(side==0 ? 0.35:0.65))
                    s.face([q(x-0.6,0.4,0.03),q(x+0.6,0.4,0.03),q(x+0.6,0.72,0.03),q(x-0.6,0.72,0.03)],pale,up)
                }
            }
        }
    }
    static func glass(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int=1,_ tint:Int=frame,_ rows:Int=1) {
        pane(s,x,width,low,high,cols,tint,rows,z:0.05)
    }
    /// Glass in one or more lights.
    static func pane(_ s:Shell,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ cols:Int,_ tint:Int,_ rows:Int=1,z:Double) {
        let parts=max(1,Int((width/2.7).rounded(.up))), each=width/Double(parts)
        let probe=s.world.residential.register(Front(s.m,s.f.point(x,0),s.u),(low+high)/2,"street-kit/works")
        for i in 0..<parts {s.pane(s.f,probe,x-width/2+each*(Double(i)+0.5),each,low,high,max(1,cols/parts),rows,tint,z)}
        s.f.box(x,z+0.05,width+0.08,0.12,low-0.05,low,tint)
    }
    static func row(_ s:Shell,_ x0:Double,_ x1:Double,_ count:Int,_ width:Double,_ low:Double,_ high:Double,_ cols:Int=1,_ tint:Int=frame,skip:Set<Int>=[]) {
        for k in 0..<count where !skip.contains(k) {glass(s,x0+(x1-x0)*(Double(k)+0.5)/Double(count),width,low,high,cols,tint)}
    }
    static func door(_ s:Shell,_ x:Double,_ tint:Int,_ width:Double=0.95) {
        s.f.box(x,0.05,width+0.16,0.1,-0.3,2.14,s.shade(tint,0.8));s.f.panel(x,0.105,width,-0.3,2.06,tint)
        s.f.box(x+width*0.36,0.12,0.05,0.04,0.98,1.12,0x3a4046)
    }
    static func shutter(_ s:Shell,_ x:Double,_ width:Double,_ high:Double,_ tint:Int=steel) {WenmanRoad.shutter(s,x,width,high,tint)}
    static func board(_ s:Shell,_ text:String,_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ back:Int,_ ink:Int,_ size:Double=0.6,z:Double=0.12) {
        s.f.box(x,z/2,width,z,low,high,back)
        s.f.sign(text,width*0.84,(high-low)*size,z+0.01,(low+high)/2,ink,x,font:.init(name:"HelveticaNeue-Bold",size:18))
    }
    /// Rounds that stop the bicycle at a part which the map's outline leaves out.
    static func block(_ w:World,_ a:P,_ b:P,_ r:Double) {
        let n=max(1,Int((distance(a,b)/(r*1.1)).rounded(.up)))
        for i in 0...n {w.obstacles.append((a+(b-a)*(Double(i)/Double(n)),r))}
    }

    // MARK: Kubota, Dormer Road

    static func kubota(_ w:World,_ b:Building) {
        let p=b.points
        WenmanRoad.dress(w,b,grey,0x8b8d8b) {i,s,h in
            let clad=i==0 ? green:grey, rib=i==0 ? 0x223830:greyRib, low=i==0 ? 3.1:2.6
            if i==0 {
                s.f.panel(s.w/2,0.012,s.w,low,h,green)
                // Three low ridges stand behind the parapet.
                let u=normalize(p[3]-p[0])
                ridges(s,p[0]+u*0.3,u,distance(p[0],p[3])-0.6,p[1]-p[0],3,h+0.02,h+0.62,0x8f918f,15,0xb9bbb2)
            }
            skin(s,h,buff,low,rib,clad);parapet(s,h,0.75,clad,rib,i==0 ? 0xb4b9bd:0xe2e6e8)
            switch i {
            case 2:   // Towards Dormer Road.
                door(s,s.w*0.065,0xe4e4dc);door(s,s.w*0.543,0xe9e9e2);door(s,s.w*0.89,0xf0f0ec)
                sectional(s,s.w*0.177,5.2,4.3)
                shutter(s,s.w*0.72,4.8,4.3);shutter(s,s.w*0.815,5.2,4.3)
                s.f.sign("Kubota",10.6,2.5,0.06,5.7,teal,s.w*0.5,font:.init(name:"HelveticaNeue-Bold",size:18))
                s.f.box(s.w*0.36,0.12,0.14,0.14,3.1,h+0.5,0x8a9299)
            case 1:   // Along the service yard.
                shutter(s,s.w*0.47,4.6,4.4);door(s,s.w*0.44,0xe4e4dc)
                row(s,s.w*0.76,s.w*0.98,7,1.8,1.0,2.0,3,pvc);door(s,s.w*0.7,0xf0f0ec)
            case 0:   // The yard end, with a lean-to on posts.
                shutter(s,s.w*0.21,4.2,4.4,0x3a3f44);board(s,"GOODS IN",s.w*0.23,4.2,4.7,5.8,0xe8ebee,0x2a4a7a,0.5)
                shutter(s,s.w*0.84,4.6,4.4)
                let x0=s.w*0.25, x1=s.w*0.78
                s.face([s.f.pos(x0,0.05,4.0),s.f.pos(x1,0.05,4.0),s.f.pos(x1,4.3,3.35),s.f.pos(x0,4.3,3.35)],0x8b9693,V(0,1,0))
                s.face([s.f.pos(x0,0.05,3.96),s.f.pos(x1,0.05,3.96),s.f.pos(x1,4.3,3.31),s.f.pos(x0,4.3,3.31)],0x5e6664,V(0,-1,0))
                s.f.box((x0+x1)/2,4.3,x1-x0,0.08,3.15,3.38,0x7b8683)
                for k in 0...7 {s.f.box(x0+(x1-x0)*Double(k)/7,4.2,0.14,0.14,-0.3,3.3,0x7c4038)}
                for k in 0..<9 {crate(s.f,x0+2+Double(k)*3.2,1.6,k)}
            default:break
            }
        }
    }
    /// An up-and-over door with two rows of small lights.
    static func sectional(_ s:Shell,_ x:Double,_ width:Double,_ high:Double) {
        shutter(s,x,width,high,0x8a9095)
        for r in 0..<2 {for k in 0..<5 {s.f.panel(x+width*(Double(k)-2)*0.18,0.14,width*0.12,1.75+Double(r)*0.6,2.02+Double(r)*0.6,0x344451)}}
    }
    static func crate(_ f:Front,_ x:Double,_ z:Double,_ k:Int) {
        f.box(x,z,2.0,1.2,-0.1,[0.9,1.5,0.6][k%3],[0xb98d5a,0xc9a672,0x9b7148][k%3])
    }
    static func kubotaSouth(_ w:World,_ b:Building) {
        let p=b.points, eave=6.2, ridge=7.7, roof=0x4a5566
        let x=normalize(p[9]-p[0])
        // The long walls, the two gabled yard ends and the end behind the offices.
        walls(w,b,[(p[0],p[1]),(p[1],p[2]),(p[2],p[3]),(p[3],p[4]),(p[4],p[5]),(p[8],p[9]),(p[9],p[0])],eave,grey) {i,s,h in
            skin(s,h,0x9d5740,2.8,greyRib,0xe2e6e8)
            let bays=i==0 ? 1:i==2 ? 2:0, wide=bays==0 ? 0:s.w/Double(bays), rise=ridge-eave
            for k in 0..<bays {
                let l=wide*Double(k)
                s.face([s.at(l,-0.01,h),s.at(l+wide,-0.01,h),s.at(l+wide/2,-0.01,h+rise)],grey,s.out)
                for e in [l,l+wide] {s.board(P(e,h),P(l+wide/2,h+rise+0.05),0.08,0.2,0.08,0xe2e6e8)}
            }
            switch i {
            case 0:row(s,1.0,8.2,4,1.1,1.5,2.3,1,pvc);row(s,8.6,s.w-0.6,4,1.1,1.5,2.3,1,pvc)
            case 2:
                shutter(s,s.w*0.55,3.8,3.4);door(s,s.w*0.45,0x7d99b4,1.1);s.f.panel(s.w*0.2,0.05,3.4,0,2.5,0x3a4046)
                // Drawn once, from the outer corner of the long wall.
                ridges(s,p[2],x,distance(p[3],p[4]),p[3]-p[2],2,h,h+rise,roof,18,0xcfd3cb)
                ridges(s,p[0],x,distance(p[0],p[9]),p[1]-p[0],1,h,h+rise,roof,17,0xcfd3cb)
            case 6:shutter(s,s.w*0.3,4.4,4.2);shutter(s,s.w*0.72,4.4,4.2);door(s,s.w*0.5,0xe4e4dc)
            case 3:row(s,s.w*0.5,s.w*0.95,7,1.8,1.0,2.0,3,pvc);door(s,s.w*0.42,0xe4e4dc);shutter(s,s.w*0.2,4.2,4.2)
            default:break
            }
        }
        // Offices with a flat roof, towards Dormer Road.
        let top=5.9
        walls(w,b,[(p[5],p[6]),(p[6],p[7]),(p[7],p[8])],top,grey) {i,s,h in
            skin(s,h,0x9d5740,2.9,greyRib,0xe2e6e8)
            if i==1 {
                s.face([p[5],p[6],p[7],p[8]].map{v($0,h+0.02)},0x74807c,V(0,1,0))
                row(s,0.6,s.w-0.6,10,2.1,3.5,4.9,2);row(s,0.6,s.w-0.6,10,2.1,0.9,2.2,2,skip:[5])
                WenmanRoad.entrance(s,s.w*0.55,2.0,2.35)
            } else {row(s,1,s.w-1,3,1.8,3.5,4.9,2)}
        }
    }
    static func kubotaOffice(_ w:World,_ b:Building) {
        let dark=0x46433f
        WenmanRoad.dress(w,b,dark,0x3c3f43) {i,s,h in
            s.f.box(s.w/2,0.04,s.w+0.06,0.14,h-0.12,h+0.16,0x35332f);s.f.panel(s.w/2,0.02,s.w,-0.7,0.9,buff)
            switch i {
            case 5:   // The entrance, beside the car park.
                s.f.panel(s.w*0.34,0.03,s.w*0.2,2.9,h-0.12,0xb7a78a)
                glass(s,s.w*0.34,2.4,4.0,5.6,2,pvc,2);glass(s,s.w*0.62,1.0,4.1,5.7,1,pvc,2);glass(s,s.w*0.83,1.0,4.1,5.7,1,pvc,2)
                glass(s,s.w*0.34,5.4,0.05,2.6,5,0x8d9296)
                s.f.box(s.w*0.36,1.5,7.4,3.0,2.8,3.08,0xe6e7e4)
                for x in [-3.5,3.5] {s.f.box(s.w*0.36+x,2.8,0.14,0.14,-0.3,2.8,0xe6e7e4)}
                block(w,s.f.point(s.w*0.36-3.5,2.8),s.f.point(s.w*0.36-3.5,2.8),0.2);block(w,s.f.point(s.w*0.36+3.5,2.8),s.f.point(s.w*0.36+3.5,2.8),0.2)
            case 0:for y in [1.0,4.1] {row(s,0.8,s.w-0.8,8,1.7,y,y+1.4,2,pvc)}
            case 2,4:for y in [1.0,4.1] {row(s,0.6,s.w-0.6,s.w>9 ? 3:2,1.7,y,y+1.4,2,pvc)}
            case 11:row(s,1,s.w-1,3,1.7,4.1,5.5,2,pvc);door(s,s.w*0.3,0x8a9095)
            default:break
            }
        }
    }
    /// Seen only from above: a long low store with an olive roof.
    static func store(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,0x676b5a,0x8d8a60) {i,s,h in
            skin(s,h,nil,0,0x5a5e4e,0x7a7753)
            if i==0 {for k in 0..<6 {shutter(s,s.w*(Double(k)+0.5)/6,3.6,2.3,0x7f8471)}}
        }
    }

    // MARK: Bandet Way and Garden City

    static func kubotaEast(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,0x9d5740,0x8e999b) {i,s,h in
            let low=h*0.56
            switch i {
            case 3:   // Two floors towards Dormer Road.
                s.f.panel(s.w/2,0.02,s.w,low,h,0xc3cbd0)
                s.f.box(s.w/2,0.12,s.w+0.24,0.3,h-0.95,h+0.25,0xa9b3ba);s.f.box(s.w/2,0.05,s.w+0.1,0.14,low-0.06,low+0.06,0xe2e6e8)
                row(s,0.8,s.w-0.8,11,1.3,low+0.12,h-1.0,1,frame)
                for x in [0.15,0.62,0.72] {glass(s,s.w*x,1.9,1.0,2.2,2)}
                board(s,"Kubota",s.w*0.69,4.4,2.35,low-0.15,teal,0xf4f6f5,0.62)
                s.f.box(s.w*0.89,0.7,4.6,1.4,2.55,2.75,0x4c4440);WenmanRoad.entrance(s,s.w*0.89,2.2,2.3)
            case 4:   // Loading side.
                s.f.box(s.w/2,0.05,s.w+0.1,0.14,h-0.25,h+0.1,0xa9b3ba)
                shutter(s,s.w*0.2,3.2,3.4);shutter(s,s.w*0.55,4.0,4.2,0x5c6268);shutter(s,s.w*0.82,4.0,4.2,0x5c6268)
                door(s,s.w*0.36,0xe4e4dc);glass(s,s.w*0.08,1.2,low+0.12,h-1.0)
            default:
                s.f.box(s.w/2,0.05,s.w+0.1,0.14,h-0.25,h+0.1,0xa9b3ba)
                if i==2 {row(s,1,s.w-1,6,1.8,1.0,2.2,2)}
            }
        }
    }
    static func gardenCity(_ w:World,_ b:Building) {
        let id=b.id, wall=id==766642634 ? 0x9d5740:0xbd8561, roof=id==766642634 ? 0x8e999b:id==766642633 ? 0xcdd0ce:0xb9bcb8
        let ends=id==766642634 ? [0,2]:id==766642633 ? [1,3]:[1,3]
        WenmanRoad.dress(w,b,wall,roof) {i,s,h in
            let end=ends.contains(i)
            if end {WenmanRoad.verge(w,s,h,0x4a4d50)} else {s.f.box(s.w/2,0.08,s.w+0.1,0.18,h-0.22,h+0.03,0x4a4d50)}
            if id==766642609 && i==3 {
                // The end beside Garden City: a glazed double door under a sign.
                s.f.panel(s.w*0.76,0.03,1.9,-0.3,3.1,0x3a3d42);glass(s,s.w*0.76,1.7,0.05,2.35,2,0x3a3d42);glass(s,s.w*0.76,1.7,2.45,3.0,1,0x3a3d42)
                s.f.box(s.w*0.76,0.05,1.8,0.1,3.35,4.35,0xeceeea);s.f.panel(s.w*0.76,0.11,1.8,3.35,3.8,0x8cc63f)
                glass(s,s.w*0.93,0.95,1.0,2.9,1,pvc,2);for x in [0.14,0.3,0.46,0.6] {glass(s,s.w*x,1.3,1.0,2.9,2,pvc,2)}
            } else if id==766642609 && i==2 {
                row(s,1,s.w*0.45,4,1.9,1.0,2.9,2,pvc);shutter(s,s.w*0.55,3.8,3.9,0x7d8488);shutter(s,s.w*0.8,3.8,3.9,0x7d8488);door(s,s.w*0.67,0x3f5866)
            } else if id==766642634 && i==1 {
                shutter(s,s.w*0.28,4.2,4.2,0xc4beab);door(s,s.w*0.5,0xe4e4dc);shutter(s,s.w*0.78,4.0,4.2)
            } else if id==766642633 && i==1 {
                shutter(s,s.w*0.3,4.0,4.0);door(s,s.w*0.55,0x3f5866);glass(s,s.w*0.78,2.4,1.0,2.2,3,pvc)
            } else if end && s.w>14 {glass(s,s.w*0.3,1.8,1.0,2.2,2,pvc);glass(s,s.w*0.7,1.8,1.0,2.2,2,pvc)}
        }
    }
    static func brownWorks(_ w:World,_ b:Building) {
        let pier=0x4b3935
        WenmanRoad.dress(w,b,brown,0x8f897c) {i,s,h in
            if i != 1 {
                s.f.box(s.w/2,0.08,s.w+0.1,0.18,h-0.25,h+0.03,0x6b6a65)
                if s.w>30 {for x in stride(from:6.6,to:s.w-1,by:6.6) {s.f.box(x,0.05,0.45,0.14,-0.5,h-0.25,0xa9624b)}}
                if i==3 {shutter(s,s.w*0.35,4.2,4.2);shutter(s,s.w*0.7,4.2,4.2);door(s,s.w*0.52,0x3f5866)}
                return
            }
            // Two floors of windows between dark piers, towards Dormer Road.
            WenmanRoad.verge(w,s,h,0x6b6a65)
            let bays=6, step=s.w/Double(bays), mid=h*0.52
            for k in 0...bays {s.f.box(min(s.w-0.45,max(0.45,step*Double(k))),0.12,k==bays ? 1.7:0.95,0.24,-0.6,h-0.05,pier)}
            for k in 1..<bays {
                let x=step*(Double(k)+0.5), wide=step-1.25
                glass(s,x,wide,mid+0.3,h-0.75,3,pvc,2)
                if k==bays-1 {
                    s.f.box(x,0.6,wide+0.4,1.2,2.5,2.75,0x6d7276);glass(s,x,min(2.0,wide),0.05,2.35,2,pvc,2)
                } else {glass(s,x,wide,0.75,2.1,3,pvc,2)}
                if k==3 {s.f.panel(x,0.06,wide+0.1,2.2,mid+0.2,0xf0c21a)}
            }
        }
    }
    /// Red brick offices with pale bands stand before a long grey shed. They are
    /// in the photograph and the aerial view but not on the map.
    static func bandedWorks(_ w:World,_ b:Building) {
        let p=b.points, band=0xe4e0d6
        WenmanRoad.dress(w,b,0x9d5740,0x9ba2a5) {i,s,h in
            if i==1 {s.f.panel(s.w/2,0.02,s.w,3,h,0xaeb7bd);WenmanRoad.verge(w,s,h,0xc6ccd0);return}
            s.f.box(s.w/2,0.08,s.w+0.1,0.18,h-0.25,h+0.03,0x7f878b)
            if i==4 || i==6 {for x in stride(from:s.w>30 ? 6.0:5.0,to:s.w-2,by:9) {shutter(s,x,4.0,4.3,0x8a9095)}}
            if i==0 {for x in stride(from:6.9,to:s.w-1,by:6.9) {s.f.box(x,0.05,0.45,0.14,-0.5,h-0.25,0x98533d)}}
        }
        let u=normalize(p[2]-p[1]), o=P(-u.y,u.x), deep=8.4, long=30.2, top=6.1   // `o` points towards the road.
        let a=p[1]+o*deep, c=a+u*long, e=p[4]+u*(long-dot(p[4]-p[1],u))
        walls(w,b,[(p[1],a),(a,c),(c,e)],top,0x9d5740) {i,s,h in
            if i==1 {
                let flat=0x74807c
                s.face([p[1],a,c,c-o*deep].map{v($0,h+0.02)},flat,V(0,1,0))
                s.face([p[2],c-o*deep,e,p[3]].map{v($0,h+0.02)},flat,V(0,1,0))
            }
            for (y,t) in [(0.0,0.3),(2.75,0.3),(h-0.42,0.48)] {s.f.box(s.w/2,0.06,s.w+0.1,0.14,y,y+t,band)}
            let n=max(2,Int(s.w/2.6))
            for k in 0..<n {
                let x=s.w*(Double(k)+0.5)/Double(n)
                glass(s,x,1.05,3.4,5.4,1,pvc,3)
                if i==1 && k==n-3 {WenmanRoad.entrance(s,x,1.8,2.35,0x3a4046)} else {glass(s,x,1.05,0.8,2.6,1,pvc,3)}
            }
        }
        block(w,p[1]+o*4.2+u*4.2,p[1]+o*4.2+u*(long-4.2),4.3)
        block(w,p[2]+u*2.6-o*1.5,p[2]+u*2.6-o*16,2.6)
    }

    // MARK: MKM, Lupton Road

    static let blue=0x1f3a9e, yellow=0xf4b41c
    /// Two ridges run along the shed, with a lower range on each side.
    static func mkmShed(_ w:World,_ b:Building) {
        let p=b.points, eave=4.7, rise=1.7, roof=0x8b8d8a, pale=0xc9c8bf
        // Streets.swift moves the first corner to the shed's present north end.
        let u=normalize(p[12]-p[0]), out=P(-u.y,u.x), a=p[0], long=dot(p[10]-a,u)
        let c=a-out*dot(a-p[6],out), d=a+u*long, e=c+u*long
        let west=3.1, east=3.4, k0=dot(p[11]-a,u), k1=dot(p[7]-c,u)
        walls(w,b,[(c,a),(a,d),(d,e),(e,c)],eave,white) {i,s,h in
            skin(s,h,nil,0,whiteRib,trim)
            if i==1 {
                ridges(s,a,u,long,c-a,2,h,h+rise,roof,9,0xb5a57c)
                board(s,"MKM",4.0,4.2,2.6,4.3,yellow,blue,0.7);shutter(s,11,4.4,4.0,0x8a9095);door(s,17.5,blue)
            } else if i==0 || i==2 {
                for k in 0..<2 {
                    let l=s.w/2*Double(k), r=l+s.w/2
                    s.face([s.at(l,-0.01,h),s.at(r,-0.01,h),s.at((l+r)/2,-0.01,h+rise)],white,s.out)
                    for q in [l,r] {s.board(P(q,h),P((l+r)/2,h+rise+0.05),0.08,0.22,0.08,trim)}
                }
                if i==0 {shutter(s,s.w*0.25,5.0,4.3);shutter(s,s.w*0.75,5.0,4.3)}
            }
        }
        let up=V(0,1,0)
        walls(w,b,[(a+u*k0,p[11]),(p[11],p[10])],west,white) {i,s,h in
            s.f.box(s.w/2,0.06,s.w+0.12,0.16,h-0.16,h+0.05,trim)
            if i==0 {s.face([s.at(0,0,h),s.at(s.w,0,h),s.at(0,0,h+1.1)],white,s.out);return}
            // The office range beside the car park, under its own pale roof.
            s.face([v(p[11],h),v(p[10],h),v(d,h+1.1),v(a+u*k0,h+1.1)],pale,up)
            for x in stride(from:6.0,to:s.w-1,by:6.0) {s.f.box(x,0.04,0.12,0.1,-0.3,h-0.1,trim)}
            row(s,0.8,s.w-0.8,8,1.6,1.0,2.2,2,trim,skip:[2,4])
            for q in [2.5,4.5] {door(s,0.8+(s.w-1.6)*q/8,0x7a8c94,1.1)}
        }
        walls(w,b,[(p[8],p[7]),(p[7],c+u*k1),(e,p[8])],east,white) {i,s,h in
            skin(s,h,nil,0,whiteRib,trim)
            if i==0 {
                s.face([v(p[7],h),v(p[8],h),v(e,h+0.9),v(c+u*k1,h+0.9)],pale,up)
                shutter(s,s.w*0.5,4.2,3.0)
            } else {s.face([s.at(0,0,h),s.at(s.w,0,h),s.at(i==1 ? s.w:0,0,h+0.9)],white,s.out)}
        }
    }
    static func mkmShowroom(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,white,0xc9c8bf) {i,s,h in
            if i==0 {return}
            s.f.box(s.w/2,0.06,s.w+0.12,0.16,h-0.16,h+0.05,trim)
            for x in stride(from:3.6,to:s.w-1,by:3.6) {s.f.box(x,0.03,0.09,0.08,-0.3,h-0.1,trim)}
            for y in [0.9,1.8] {s.f.panel(s.w/2,0.012,s.w,y,y+0.03,whiteRib)}
            if i==2 {
                WenmanRoad.verge(w,s,h,trim)
                for (k,x) in [0.12,0.3,0.44,0.58,0.76].enumerated() {
                    glass(s,s.w*x,k<1 || k>3 ? 2.0:1.1,1.0,2.2,2,trim)
                    if k==0 || k==4 {s.f.panel(s.w*x,0.1,1.8,1.1,2.1,yellow)}
                }
            } else if i==1 {
                // The entrance and the two large signs at the south-west corner.
                let r=s.w
                s.f.box(r-2.8,0.09,5.5,0.18,-0.3,2.3,blue);s.f.box(r-7.6,0.09,4.4,0.18,-0.3,2.55,blue)
                board(s,"MKM",r-2.75,5.6,2.1,4.4,yellow,blue,0.62,z:0.42)
                s.f.sign("Builders, plumbers, sparkies",3.0,0.3,0.2,1.35,yellow,r-3.4,font:.init(name:"HelveticaNeue-Bold",size:18))
                s.f.box(r-7.5,0.17,4.6,0.34,2.5,3.35,yellow);s.f.sign("Kitchen & Bathroom SHOWROOM",4.2,0.5,0.35,2.92,blue,r-7.5,font:.init(name:"HelveticaNeue-Bold",size:18))
                s.f.panel(r-7.5,0.19,3.1,-0.2,2.45,trim)
                pane(s,r-7.5,3.0,0.05,2.4,4,trim,1,z:0.21)
                for y in [0.95,1.65] {s.f.panel(r-7.5,0.27,2.8,y,y+0.05,yellow)}
                glass(s,r-12.2,1.6,0.9,2.3,2,trim);glass(s,r-15.6,1.3,1.0,2.2,2,trim)
            } else {glass(s,s.w*0.2,2.2,0.9,2.2,2,trim);glass(s,s.w*0.45,1.8,0.9,2.2,2,trim);row(s,s.w*0.55,s.w-0.6,3,1.2,1.0,2.2,1,trim)}
        }
    }

    // MARK: The other units on Lupton Road

    static func southOfYard(_ w:World,_ b:Building) {
        let low=b.id==766643900
        WenmanRoad.dress(w,b,low ? 0x9d5740:buff,low ? 0x43474a:0x77736b) {i,s,h in
            if low {
                s.f.box(s.w/2,0.07,s.w+0.1,0.18,h-0.28,h+0.08,0x3a3d40)
                if i==2 {row(s,0.4,s.w-0.4,3,2.4,3.5,4.7,3,pvc);row(s,0.4,s.w-0.4,3,2.4,0.9,2.1,3,pvc,skip:[1]);WenmanRoad.entrance(s,s.w/2,1.7,2.3)}
                else if s.w<6 {glass(s,s.w/2,1.6,3.5,4.7,2,pvc)}
            } else if s.w>20 {s.f.box(s.w/2,0.09,s.w+0.1,0.2,h-0.22,h+0.03,0x7f9fb4)}
            else {s.f.box(s.w/2,0.06,s.w+0.1,0.14,h-0.2,h+0.03,0x7f9fb4);if i==2 {shutter(s,s.w*0.5,3.6,3.6)}}
        }
    }
    static func twinSheds(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,0xa3a7a5,0xc3c5bd) {i,s,h in
            skin(s,h,0x9d5740,1.9,0x8f9492,0x4c4a44)
            switch i {
            case 9:shutter(s,s.w*0.45,3.6,3.3);door(s,s.w*0.8,0x3f5866)
            case 4,2:shutter(s,s.w*0.5,3.4,3.2)
            case 8:row(s,s.w*0.05,s.w*0.35,3,1.5,2.1,3.0,2,pvc)
            default:break
            }
        }
    }
    static func greyOffice(_ w:World,_ b:Building) {
        let clad=0x9da3a5, dark=0x4b5257
        WenmanRoad.dress(w,b,clad,0x83888a) {i,s,h in
            skin(s,h,nil,0,0x949a9c,dark,gap:1.5)
            let y=3.35, z=min(4.75,h-0.35)
            switch i {
            case 0:   // Car park side, two floors of windows.
                row(s,0.8,s.w-0.8,7,1.9,y,z,3,dark);row(s,0.8,s.w-0.8,7,1.9,0.9,2.2,3,dark,skip:[1,4])
                WenmanRoad.entrance(s,0.8+(s.w-1.6)*4.5/7,1.8,2.35);shutter(s,0.8+(s.w-1.6)*1.5/7,2.8,2.7)
                s.f.box(s.w*0.36,0.08,4.0,0.12,2.4,3.2,0xeef0ef)
            case 1:row(s,0.6,s.w-0.6,4,1.7,y,z,2,dark);row(s,0.6,s.w-0.6,4,1.7,0.9,2.2,2,dark);s.f.box(s.w*0.75,0.08,2.6,0.12,2.4,3.2,0xeef0ef)
            case 2:row(s,0.4,s.w-0.4,2,1.6,y,z,2,dark)
            case 3:row(s,0.6,s.w-0.6,4,1.7,y,z,2,dark);row(s,0.6,s.w-0.6,4,1.7,0.9,2.2,2,dark)
            default:break
            }
        }
    }
    static func creamFront(_ w:World,_ b:Building) {
        let cream=0xe6dcc6, post=0x6b5a4c, p=b.points, top=5.7
        WenmanRoad.dress(w,b,0x9d5740,0xc3c5bd) {i,s,h in
            s.f.box(s.w/2,0.06,s.w+0.1,0.16,h-0.2,h+0.04,0x5f625f)
            if i==5 {WenmanRoad.verge(w,s,h,0x5f625f);shutter(s,s.w*0.5,3.6,3.2)}
            if i==4 {row(s,s.w*0.35,s.w*0.8,4,1.5,1.0,2.2,2,pvc)}
        }
        // A two-storey front with a flat roof, higher than the shed behind it.
        let i=normalize(p[2]-p[3]), n=i*5.4, side=normalize(p[3]-p[4])*0.06, s0=p[4]-i*0.06-side, s1=p[3]-i*0.06+side
        walls(w,b,[(s0+n,s0),(s0,s1),(s1,s1+n),(s1+n,s0+n)],top,cream) {i,s,h in
            if i==1 {s.face([s0,s1,s1+n,s0+n].map{v($0,h+0.02)},0xb4b6b0,V(0,1,0))}
            s.f.box(s.w/2,0.06,s.w+0.16,0.2,h-0.22,h+0.12,0xf0ece0)
            guard i==1 else {if i<3 {s.f.panel(s.w/2,0.02,s.w,-0.6,h-0.25,0x9d5740)};return}
            let step=s.w/4
            for k in 0...4 {s.f.box(min(s.w-0.16,max(0.16,step*Double(k))),0.08,0.32,0.2,-0.5,h-0.2,post)}
            for k in 0..<4 {
                let x=step*(Double(k)+0.5)
                glass(s,x,k==1 ? 1.0:1.9,3.5,4.7,k==1 ? 1:3,frame)
                if k==1 {WenmanRoad.entrance(s,x,1.7,2.3)} else {glass(s,x,1.9,0.95,2.1,3,frame)}
            }
        }
    }
    static func buffUnit(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,buff,0xc4bba6) {i,s,h in
            s.f.box(s.w/2,0.06,s.w+0.1,0.16,h-0.18,h+0.04,0xd9d4c6)
            switch i {
            case 1:WenmanRoad.verge(w,s,h,0xe4e0d4);for x in [0.3,0.55,0.8] {glass(s,s.w*x,1.7,2.7,3.6,3,pvc)}
                door(s,s.w*0.13,0xe4e4dc);for x in [0.3,0.55,0.8] {glass(s,s.w*x,1.5,0.9,1.9,2,pvc)}
            case 2:row(s,s.w*0.66,s.w-0.5,5,0.8,2.5,3.4,1,pvc);glass(s,s.w*0.58,2.0,1.0,2.4,2,pvc);shutter(s,s.w*0.35,3.4,3.3)
            case 3:WenmanRoad.verge(w,s,h,0xe4e0d4);shutter(s,s.w*0.5,3.6,3.5)
            default:break
            }
        }
    }
    static func whiteRoof(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,buff,0xd3d6d4) {i,s,h in
            guard s.w>2 else {return}
            if s.w<16 {WenmanRoad.verge(w,s,h,0xe6e8e6)} else {s.f.box(s.w/2,0.07,s.w+0.1,0.18,h-0.18,h+0.04,0xb9bfc1)}
            if i==1 {shutter(s,s.w*0.55,3.2,2.75,0x6d8088);door(s,s.w*0.33,0x3f5866);glass(s,s.w*0.16,1.8,1.0,2.2,2,pvc);glass(s,s.w*0.85,1.8,1.0,2.2,2,pvc)}
        }
    }
    /// The taller store at the back of No. 6.
    static func backStore(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,brown,0xa9a598) {i,s,h in
            s.f.box(s.w/2,0.08,s.w+0.16,0.22,h-0.24,h+0.06,0xd9d6cc)
            guard i==3 else {return}
            row(s,0.4,s.w*0.72,6,0.75,h-1.55,h-0.85,1,pvc)
            shutter(s,s.w*0.84,2.0,3.0);s.f.panel(s.w*0.84,0.06,1.9,h-3.2,h-0.9,steel)
            door(s,s.w*0.2,0xb9bd92);s.f.panel(s.w*0.5,0.05,1.2,0.7,2.0,0xeceeea)
            for k in 0..<4 {s.f.box(s.w*(0.16+0.17*Double(k)),0.35,1.1,0.6,3.4,4.2,0xe6e7e4)}
        }
    }
    /// No. 6: a two-storey brick office before the long low cold store. The office is not on the map.
    static func numberSix(_ w:World,_ b:Building) {
        let p=b.points, white=0xe4e0d4
        WenmanRoad.dress(w,b,brown,0xc9ccc9) {i,s,h in
            s.f.box(s.w/2,0.09,s.w+0.1,0.24,h-0.3,h+0.04,0xd5d8d6)
            if i==1 {glass(s,s.w*0.3,1.7,1.1,2.2,2,pvc);glass(s,s.w*0.48,1.7,1.1,2.2,2,pvc);shutter(s,s.w*0.78,3.0,2.6,0xe6e7e4)}
        }
        let u=normalize(p[3]-p[2]), o=P(-u.y,u.x), a=p[2]-u*0.7+o*4.9, c=a+u*15.6, top=6.0
        walls(w,b,[(a-o*4.9,a),(a,c),(c,c-o*4.9),(c-o*4.9,a-o*4.9)],top,brown) {i,s,h in
            if i==1 {s.face([a,c,c-o*4.9,a-o*4.9].map{v($0,h+0.05)},0x6b665e,V(0,1,0))}
            s.f.box(s.w/2,0.1,s.w+0.3,0.3,h-0.26,h+0.05,white)
            guard i==1 else {return}
            for (x,t,c) in [(0.1,2.1,3),(0.27,2.0,3),(0.53,1.1,1),(0.68,1.6,2),(0.87,1.5,2)] {glass(s,s.w*x,t,3.6,5.1,c,pvc,2)}
            glass(s,s.w*0.1,2.1,0.6,2.3,2,pvc);glass(s,s.w*0.27,2.0,0.6,2.3,2,pvc)
            glass(s,s.w*0.4,1.8,0.05,2.3,2,0x4a3a35,2)
            glass(s,s.w*0.68,1.0,1.0,2.2,1,pvc,2);row(s,s.w*0.76,s.w*0.98,4,0.6,1.5,2.1,1,pvc)
        }
        block(w,a-o*2.4+u*2,c-o*2.4-u*2,2.6)
    }
    static func flatBrick(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,brown,0x5b5854) {i,s,h in
            s.f.box(s.w/2,0.08,s.w+0.12,0.2,h-0.3,h+0.08,0x4a4d50)
            if i==5 {
                board(s,"BROWNS",s.w*0.5,7.0,3.0,3.8,0xeef0ef,0x27407e,0.7)
                shutter(s,s.w*0.2,3.4,2.8,0x2f55a4);door(s,s.w*0.45,0x2f55a4);row(s,s.w*0.55,s.w-0.4,2,2.2,1.0,2.2,3,pvc)
            } else if s.w>18 {row(s,1,s.w-1,Int(s.w/5),1.8,1.4,2.4,2,pvc)}
        }
    }
    static func flatFront(_ w:World,_ b:Building) {
        WenmanRoad.dress(w,b,0xb7bcbb,0xd3d6d4) {i,s,h in
            skin(s,h,brown,1.2,0xa3a9a8,trim)
            if i==3 {glass(s,s.w*0.16,2.2,1.0,2.2,3,pvc);WenmanRoad.entrance(s,s.w*0.38,1.7,2.3);shutter(s,s.w*0.72,3.4,2.85)}
            if i==5 {WenmanRoad.verge(w,s,h,trim);shutter(s,s.w*0.5,3.4,2.85)}
        }
    }

    // MARK: Thame 40, Jane Morbey Road

    static let steelBlue=0x8b99a6, joint=0x7a8894, lilac=0x6f86c4, office=0xe4e6e6
    static func thameForty(_ w:World,_ b:Building) {
        let low=b.id==729714155
        WenmanRoad.dress(w,b,steelBlue,0xdcdfde) {i,s,h in
            let line=low ? h-1.7:h*0.72
            s.f.box(s.w/2,0.1,s.w+0.3,0.26,h-0.2,h+0.08,lilac);s.f.box(s.w/2,0.05,s.w+0.1,0.12,line,line+0.16,lilac)
            for y in stride(from:1.2,to:h-0.6,by:1.2) {s.f.panel(s.w/2,0.012,s.w,y,y+0.03,joint)}
            for x in stride(from:6.0,to:s.w-1,by:6.0) {s.f.panel(x,0.014,0.07,0,h-0.2,joint)}
            s.f.box(s.w/2,0.03,s.w,0.08,-0.5,0.25,0x6d7276)
            func number(_ t:String,_ x:Double) {board(s,t,x,0.95,3.3,4.25,0x2c4f94,0xf4f6f5,0.7)}
            func pair(_ x:Double,_ t:String) {
                for q in [-3.6,3.6] {
                    shutter(s,x+q,3.7,min(4.3,line-0.5),0xc6cacc)
                    for k in [-1.0,0,1] {s.f.panel(x+q+k,0.14,0.5,1.5,1.75,0x344451)}
                }
                number(t,x)
            }
            /// White office corner with a tall glazed stair.
            func pod(_ x0:Double,_ x1:Double,_ top:Double) {
                s.f.box((x0+x1)/2,0.25,x1-x0,0.6,-0.4,top,office)
                let mid=(x0+x1)/2, span=x1-x0
                pane(s,mid,span*0.86,top*0.62,top*0.87,max(3,Int(span)),frame,1,z:0.58)
                pane(s,x1-span*0.26,min(2.2,span*0.36),0.05,top*0.6,2,frame,4,z:0.58)
                pane(s,x0+span*0.3,min(2.2,span*0.3),1.0,2.3,2,frame,1,z:0.58)
            }
            let top=low ? h-1.9:line-0.25
            switch (b.id,i) {
            case (729714147,2):   // The loading yard, from the south end.
                pod(0,6.4,top);pair(24,"2");door(s,40,0xdfe4e6)
                shutter(s,50.5,3.7,4.3,0x3a3f44);number("3",54);pod(57,68,top);shutter(s,73,3.7,4.3,0x3a3f44);pair(84,"4");pod(94.4,s.w,top)
            case (729714147,1):offices(s,0,s.w,top)
            case (729714168,1):offices(s,0,s.w-7,top);pod(s.w-6.6,s.w,h*0.86)
            case (729714168,2):pod(0,6,h*0.86)
            case (729714168,3):pair(16,"1");pair(36,"1")
            case (729714155,0):   // Three smaller units facing the same yard.
                for (k,t) in ["5","6","7"].enumerated() {
                    let x=s.w/3*Double(k);pod(x+s.w/3-8,x+s.w/3-0.6,top);pair(x+12,t)
                }
            case (729714155,1):offices(s,0,s.w,top)
            default:for x in stride(from:15.0,to:s.w-4,by:30) {door(s,x,0xc6cacc)}
            }
        }
    }
    /// Two floors of offices: a long window above and separate ones below.
    static func offices(_ s:Shell,_ x0:Double,_ x1:Double,_ top:Double) {
        s.f.box((x0+x1)/2,0.25,x1-x0,0.6,-0.4,top,office)
        let n=max(4,Int((x1-x0)/3.4)), step=(x1-x0)/Double(n), stair=n-3
        for k in 0..<n {
            let x=x0+step*(Double(k)+0.5)
            if k==stair {pane(s,x,1.9,0.05,top*0.86,2,frame,5,z:0.58);continue}
            pane(s,x,step*0.94,top*0.6,top*0.82,3,frame,1,z:0.58)
            pane(s,x,1.9,top*0.13,top*0.36,2,frame,1,z:0.58)
        }
    }

    // MARK: Yards, fences and what stands in them

    static func fit(_ survey:inout Survey) {
        // The survey took stacked goods and tractors for these small trees.
        for q in [P(908,859),P(903,891),P(905,882),P(904,887),P(906,877),P(902,895),P(890,949),P(894,950),P(895,937),
                  P(996,817),P(1003,827),P(1001,825),P(1000,822),P(989,819)] {
            guard let i=survey.trees.firstIndex(where:{distance(P($0.x,$0.y),q)<1.1 && $0.z<5.5}) else {continue}
            survey.trees.remove(at:i);survey.radii.remove(at:i);survey.crowns.remove(at:i)
        }
    }
    static func with(_ w:World,_ p:P,_ u:P,_ draw:(Front)->Void) {
        let m=w.tile(p);m.offset=w.survey.height(p)+0.06;draw(Front(m,p,u));m.offset=0
    }
    static func tractor(_ w:World,_ p:P,_ u:P,_ k:Int) {
        with(w,p,u) {f in
            let orange=0xd9481c, dark=0x25272a
            f.box(0.75,0,1.7,0.72,0.75,1.35,orange);f.box(0.3,0,2.7,0.42,0.5,0.78,dark)
            if k%3==0 {
                for x in [-0.95,-0.2] {f.box(x,0,0.07,1.0,1.1,2.2,dark)}
            } else {f.box(-0.6,0,1.1,1.15,1.15,2.25,0x344451)}
            f.box(-0.6,0,1.4,1.35,2.25,2.4,orange)
            for (x,r,t) in [(-0.7,0.72,0.42),(1.25,0.45,0.32)] {for z in [-0.72,0.72] {
                f.rod(f.pos(x,z-t/2,r),f.pos(x,z+t/2,r),r,dark,10);f.rod(f.pos(x,z-t/2-0.01,r),f.pos(x,z+t/2+0.01,r),r*0.5,orange,8)
            }}
        }
        w.obstacles.append((p,1.0))
    }
    static func tractors(_ w:World,_ a:P,_ b:P,_ count:Int,_ facing:P) {
        for i in 0..<count {tractor(w,a+(b-a)*(count==1 ? 0:Double(i)/Double(count-1)),normalize(facing),i)}
    }
    static func stacks(_ w:World,_ a:P,_ b:P,_ count:Int) {
        for i in 0..<count {
            let p=a+(b-a)*(Double(i)/Double(max(1,count-1)))
            with(w,p,b-a) {f in f.box(0,0,1.5,1.2,-0.1,[1.1,1.9,1.5,0.8][i%4],[0xa9694a,0xc9b48a,0xe2e3df,0x8d8f8e,0xc09a63][i%5])}
            w.obstacles.append((p,0.9))
        }
    }
    static func lorry(_ w:World,_ p:P,_ u:P,_ long:Double) {
        with(w,p,u) {f in
            f.box(-1,0,long,2.5,1.05,3.8,0xe6e7e4);f.box(long/2+0.4,0,1.9,2.4,0.7,2.9,0xeceeea);f.box(long/2+1.2,0,0.4,2.2,1.7,2.6,0x344451)
            for x in [-long*0.4,-long*0.25,long/2+0.4] {for z in [-1.0,1.0] {f.rod(f.pos(x,z-0.15,0.5),f.pos(x,z+0.15,0.5),0.5,0x1f2023,12)}}
        }
        let d=normalize(u);block(w,p-d*(long/2),p+d*(long/2),1.5)
    }
    /// Pointed steel pales on two rails.
    static func palisade(_ w:World,_ a:P,_ b:P,_ tint:Int,_ high:Double=2.1) {
        let bays=max(1,Int((distance(a,b)/2.75).rounded()))
        for i in 0..<bays {
            let p=a+(b-a)*Double(i)/Double(bays), q=a+(b-a)*Double(i+1)/Double(bays), l=distance(p,q)
            with(w,(p+q)/2,q-p) {f in
                f.box(-l/2,-0.05,0.1,0.06,-0.3,high-0.15,tint)
                for y in [0.4,high-0.45] {f.box(0,-0.03,l,0.04,y,y+0.05,tint)}
                for k in 0..<Int(l/0.22) {
                    let x = -l/2+0.11+Double(k)*0.22
                    f.panel(x,0,0.09,0.08,high,tint)
                    let g=Front(f.m,f.origin,-f.u);g.panel(-x,0.002,0.09,0.08,high,tint)
                }
            }
        }
        block(w,a,b,0.3)
    }
    static func ground(_ w:World) {
        // Corners are read from the aerial view, in metres from its top left.
        func plot(_ o:P,_ k:Double)->([(Double,Double)],Int,SurfaceKind)->Void {
            {q,tint,kind in LocalStreets.pave(w,q.map{o+P($0.0,$0.1)*k},0.085,tint,kind,market:false)}
        }
        let tar=0x676969, slab=ConcreteRoad.tint, brick=0x98675a
        // Lupton Road.
        let l=plot(P(750,790),2.0/15)
        l([(755,30),(822,60),(772,390),(712,455)],tar,.asphalt)
        l([(690,330),(772,385),(772,440),(685,455)],tar,.asphalt)
        l([(712,455),(779,440),(639,1100),(555,1100)],tar,.asphalt)
        l([(475,215),(715,220),(690,330),(480,290)],tar,.asphalt)
        l([(425,860),(640,910),(575,1000),(330,940)],tar,.asphalt)
        l([(295,1240),(560,1245),(530,1330),(440,1310),(240,1390)],tar,.asphalt)
        l([(877,430),(1000,415),(860,800),(805,1015),(713,1050)],tar,.asphalt)
        l([(1000,415),(1150,450),(1120,665),(940,640)],tar,.asphalt)
        l([(1000,415),(940,640),(905,800),(860,800)],tar,.asphalt)
        l([(870,120),(1185,130),(1120,235),(960,240),(885,360)],tar,.asphalt)
        l([(713,1050),(805,1015),(776,1160),(692,1140)],tar,.asphalt)
        l([(776,1152),(935,1186),(935,1207),(770,1172)],tar,.asphalt)
        l([(958,1055),(1100,1088),(1070,1235),(932,1185)],slab,.stone)
        l([(718,1170),(940,1210),(795,1205),(775,1300),(690,1330)],tar,.asphalt)
        // Kubota: the yards, the service road and the car parks.
        let d=plot(P(885,810),2.0/15)
        d([(260,40),(445,140),(262,600),(100,1080),(170,640)],tar,.asphalt)
        d([(262,600),(320,780),(130,1095),(100,1080)],tar,.asphalt)
        d([(262,600),(1015,945),(940,1062),(320,780)],tar,.asphalt)
        d([(445,140),(420,30),(620,20),(900,140),(930,240),(880,330)],tar,.asphalt)
        d([(1195,530),(1325,470),(1350,640),(1150,990),(1015,945)],tar,.asphalt)
        d([(1195,535),(1203,476),(1250,378),(1335,430),(1350,560)],tar,.asphalt)
        d([(935,1060),(1015,940),(1105,988),(1065,1130),(1000,1145)],tar,.asphalt)
        d([(1000,1140),(1070,1150),(955,1410),(892,1378)],tar,.asphalt)
        d([(130,1095),(800,1393),(870,1385),(860,1440),(780,1430),(150,1150)],tar,.asphalt)
        // Dormer Road, east side, and Bandet Way.
        let g=plot(P(990,880),2.0/15)
        g([(632,430),(1005,592),(985,725),(560,555)],slab,.stone)
        g([(960,750),(985,725),(1135,790),(1130,940),(985,1068),(878,925)],tar,.asphalt)
        g([(640,170),(728,212),(632,430),(540,380)],tar,.asphalt)
        g([(728,212),(760,165),(850,175),(935,300)],tar,.asphalt)
        g([(300,790),(385,800),(300,990),(215,960)],tar,.asphalt)
        g([(300,1000),(500,1075),(940,1245),(900,1300),(265,1050)],slab,.stone)
        g([(470,740),(548,562),(490,540),(395,690)],tar,.asphalt)
        g([(1235,975),(1330,765),(1365,800),(1275,985)],tar,.asphalt)
        // Thame 40.
        let t=plot(P(140,645),2.2/15)
        t([(912,365),(1063,350),(903,1065),(765,1015)],slab,.stone)
        t([(1085,360),(1172,436),(1036,1080),(922,1080)],slab,.stone)
        t([(250,330),(640,290),(655,300),(540,515),(200,440)],tar,.asphalt)
        t([(655,300),(510,962),(480,960),(560,540),(540,515)],tar,.asphalt)
        t([(100,897),(442,966),(430,1005),(85,930)],brick,.stone)
        t([(86,682),(146,682),(98,895),(46,885)],tar,.asphalt)
        t([(510,966),(763,1018),(755,1052),(505,1000)],brick,.stone)

        // Kubota's stock stands in rows.
        let face=normalize(P(1019.83,934.6)-P(920.2,889.69)), off=P(-face.y,face.x)
        tractors(w,P(923,891)+off*2.6,P(923,891)+face*33+off*2.6,14,off+face*0.4)
        tractors(w,P(925,896)+face*48+off*(-2.2),P(925,896)+face*60+off*(-2.2),4,off)
        tractors(w,P(923.2,912.5),P(916.0,928.0),6,P(-0.91,-0.42))
        tractors(w,P(912.5,930),P(904.5,948),6,P(-0.91,-0.42))
        tractors(w,P(948,816.5),P(989,834.5),16,P(0.42,-0.91));tractors(w,P(951,812.5),P(984,827),12,P(0.42,-0.91))
        tractors(w,P(1068.5,951.5),P(1101,966),13,P(0.5,-0.86))
        stacks(w,P(907,836),P(916,840),4)
        // Cars, bay by bay.
        func cars(_ a:P,_ b:P,_ n:Int,_ f:P,_ skip:Set<Int>=[]) {WenmanRoad.cars(w,a,b,n,f,skip:skip)}
        let east=P(0.908,0.418)
        cars(P(1027.5,922.8),P(1034.5,907.5),6,east,[2]);cars(P(1036.5,928.2),P(1044.8,910),7,east,[1,4])
        cars(P(1022.3,968.9),P(1011.5,992.9),8,east,[1,2,6])
        cars(P(1074.5,911.5),P(1066,930),7,east,[0,4]);cars(P(1030.5,984.5),P(1021.5,1004.0),7,east,[2,3])
        cars(P(1092,905.2),P(1103,908.5),4,P(-0.42,0.91),[1])
        let road=normalize(P(837.63,942.73)-P(861.88,844.52)), out=P(-road.y,road.x) // Points west.
        cars(P(861.5,874)-out*3.5,P(850.6,918)-out*3.5,15,out,[2,5,9,12])
        cars(P(853.0,801.5),P(849.5,818.5),6,out,[3]);cars(P(847.5,835.5),P(845.6,843),3,out)
        cars(P(845.5,863.5),P(844.5,868),2,out);cars(P(843.5,874),P(837.5,893),7,out,[1,4]);cars(P(800.5,907),P(820,912),7,road,[2])
        cars(P(829.5,926),P(828.5,931),2,out);cars(P(828,944),P(826,951),3,out,[1])
        cars(P(866.5,800),P(863.5,816.5),6,out,[3]);cars(P(872.5,802),P(869.5,818),6,out,[1])
        let yard=P(0.977,0.215)
        cars(P(275.5,712.5),P(284,714.5),4,P(-0.215,0.977));cars(P(260.0,784.5),P(270.5,786.8),5,P(-0.215,0.977),[2])
        cars(P(295.5,733.5),P(292.5,747),5,yard,[3]);cars(P(289.5,783),P(287.5,791),3,yard,[1]);cars(P(193,686),P(208,686.5),6,P(-0.215,0.977),[2])
        cars(P(156.7,752),P(152.4,772),8,yard,[3,5])
        // MKM's yard, with a brick wall by the road and goods behind it.
        WenmanRoad.wall(w,[P(861.5,853)-out*5,P(843.8,925)-out*5],0.7,red,0xb4543c)
        for k in 0..<3 {stacks(w,P(868.0,858.5)+P(3,0.75)*Double(k),P(865.0,870.5)+P(3,0.75)*Double(k),7)}
        stacks(w,P(863.5,879.5),P(861.0,890),6);stacks(w,P(905.5,860),P(899.5,886),9)
        lorry(w,P(889.5,855.5),P(-0.97,-0.23),9.5);lorry(w,P(879.5,865),P(-0.97,-0.23),4.6);lorry(w,P(888.5,867.3),P(-0.97,-0.23),4.6)
        // Fences before No. 6 and Browns.
        palisade(w,P(845.6,896.5),P(843.0,907),0x8d9599);palisade(w,P(840.6,917),P(837.6,929.2),0x2f55a4)
        // The board at the corner of Thame 40.
        with(w,P(269.5,799.6),P(0.99,0.15)) {f in
            for x in [-1.7,1.7] {f.box(x,0,0.12,0.12,-0.3,2.6,0xdfe2e2)}
            f.box(0,0.06,3.8,0.1,1.0,2.6,0x1f5fa8);f.sign("THAME 40",3.0,0.4,0.13,2.25,0xf4f6f5,0,font:.init(name:"HelveticaNeue-Bold",size:18))
            for k in 0..<5 {f.panel(-0.5,0.115,2.2,1.8-Double(k)*0.16,1.88-Double(k)*0.16,0xc9d8ea)}
        }
    }
}
