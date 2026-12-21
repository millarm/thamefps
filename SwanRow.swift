import Foundation
import simd

/// Upper High Street. The hotel between these runs has its own passable shell.
/// The surveyed roofs span much deeper plots than the street-facing ranges.
struct SwanRow {
    let number:Int, a:P, b:P, paint:Int, profile:[P]
    init(_ number:Int,_ a:P,_ b:P,_ paint:Int,_ profile:[P]) {
        self.number=number; self.a=a; self.b=b; self.paint=paint; self.profile=profile
    }
    static let shops:[Int:SwanRow]=[
        950078084:SwanRow(5,P(125.19,74.02),P(132.62,81.49),0xf2e9d7,
            [P(0,5.91),P(1.2,5.93),P(3.04,7.68),P(5.93,5.02),P(8.3,4.87),P(10,0)]),
        1035876509:SwanRow(6,P(132.62,81.49),P(136.14,85.10),0xe9e5d9,
            [P(0,5.84),P(1.15,5.98),P(2.8,7.46),P(5.22,5.46),P(7,0)]),
        1035876498:SwanRow(7,P(136.14,85.1),P(139.72,88.38),0xe8e5da,
            [P(0,5.8),P(1.12,5.82),P(2.79,7.39),P(5.05,5.86),P(7,0)]),
        1035876484:SwanRow(8,P(139.72,88.38),P(146.96,95.03),0xa56145,
            [P(0,6.51),P(1.14,6.7),P(2.93,8.76),P(5.22,6.09),P(7.4,7.26),P(9.6,0)]),
        1035876505:SwanRow(10,P(160.28,108.06),P(167.60,115.36),0xe6dac4,
            [P(0,6.05),P(1.2,6.48),P(2.77,8.32),P(5.44,5.38),P(7.2,0)]),
        1035876490:SwanRow(12,P(167.60,115.36),P(172.28,120.02),0x964f3a,
            [P(0,8.44),P(1.2,8.83),P(4.13,10.81),P(7.32,8.51),P(8.6,0)]),
        1035876437:SwanRow(13,P(172.28,120.02),P(181.61,129.33),0x9b5137,
            [P(0,8.29),P(0.95,7.79),P(2.91,9.66),P(5.22,7.48),P(6.25,0)])
    ]
    static func fit(_ town:Town,_ roofs:inout [Int:Roof],_ survey:Survey) {
        for (id,s) in shops {
            let plan=town.buildings.first{$0.id==id}!.points
            precondition(edges(plan).contains{($0==s.a && $1==s.b) || ($1==s.a && $0==s.b)})
            let old=roofs[id]!
            // The street valley can dip below the rear range. Make room
            // for the lowest surveyed point without clipping it to the
            // new eave height or lowering the roof behind the shopfront.
            let ground=survey.height(plan.reduce(P.zero,+)/Double(plan.count))
            let low=s.profile.dropLast().map(\.y).min()!+survey.height((s.a+s.b)/2)-ground
            let base=min(s.number==13 ? 7.52:old.base,low-0.01)
            roofs[id]=old.fitting(plan,s.a,s.b,base,s.profile,survey)
        }
    }
    static func check(_ world:World) {
        for (id,s) in shops {
            let mid=(s.a+s.b)/2, u=normalize(s.b-s.a), n=P(-u.y,u.x)
            let base=world.survey.height(mid)
            for station in s.profile.dropLast() {
                let p=mid-n*max(0.01,station.x)
                let h=world.contact(v(p,base+15),v(p,base+3))!.point.y-base
                precondition(abs(h-station.y)<0.04,"No. \(s.number) at \(station) got \(h) for \(id)")
            }
            if s.number==6 || s.number==8 {
                let p=mid+n*0.88
                let h=world.contact(v(p,base+4),v(p,base+1.6))!.point.y-base
                precondition(abs(h-2.915)<0.004 && world.clear(mid+n*1.71))
            }
            if s.number==13 {
                precondition(!world.clear(mid+n*0.94))
                let p=mid+n*0.5
                let h=world.contact(v(p,base+1.6),v(p,base))!.point.y-base
                precondition(abs(h-0.471)<0.004)
            }
            for i in 0...10 {
                let p=s.a+(s.b-s.a)*Double(i)/10+Swan.kerbNormal*1.85
                precondition(world.clear(p),"Pavement at \(p) obstructed")
                precondition(abs(world.streetRise(p)-Swan.rise)<0.001,"Pavement seam at \(p)")
            }
        }
        print("Checked seven Upper High Street roof profiles and pavement clearance")
    }
    static func export(_ world:World) throws {
        struct RangeMesh:Encodable {let a,b:P, base:Double, vertices:[V], faces:[Int]}
        var rows=[String:RangeMesh]()
        for (id,s) in shops {
            let plan=world.town.buildings.first{$0.id==id}!.points
            let ground=world.survey.height(plan.reduce(P.zero,+)/Double(plan.count))
            let roof=world.roofs[id]!
            rows[String(id)]=RangeMesh(a:s.a,b:s.b,base:ground+world.survey.datum+roof.base,
                                      vertices:roof.vertices,faces:roof.faces)
        }
        try JSONEncoder().encode(rows).write(to:URL(fileURLWithPath:"build/swanrow.json"))
    }
}

extension World {
    func swanFront(_ s:SwanRow,_ m:Batch) {
        let mid=(s.a+s.b)/2, f=Front(m,mid,s.b-s.a)
        m.offset=survey.height(mid)
        let e=Elevation(f:f,world:self,probe:residential.register(f,4.52,"upper/\(s.number)"))
        let w=distance(s.a,s.b), h=s.profile[0].y
        let white=0xeee9dd, ink=0x252326, grey=0x48494c, blue=0x789dbc
        f.box(0,0.07,w,0.16,h-0.18,h-0.08,ink)
        f.rod(f.pos(w/2-0.12,0.125,-0.23),f.pos(w/2-0.12,0.125,h-0.1),0.055,ink)
        func display(_ x:Double,_ width:Double,_ tint:Int,_ cols:Int,_ rows:Int=1,_ bottom:Double=0.46) {
            let display:WindowDisplay
            switch s.number {
            case 5:display = .clothes
            case 7:display = .restaurant
            case 8:display = .chocolate
            default:display = .reception
            }
            e.window(x,0.082,width,bottom,2.65,cols,rows,tint,tint,display:display)
        }
        func entrance(_ x:Double,_ tint:Int,_ width:Double=1.02) {
            f.box(x,0.043,width+0.12,0.092,-0.25,2.73,tint)
            e.window(x,0.102,width-0.11,0.33,2.6,2,2,tint,tint,display:.reception)
            f.rod(f.pos(x-0.25,0.218,0.94),f.pos(x-0.25,0.218,1.42),0.023,0xc0a570)
        }
        func fascia(_ ink:Int,_ label:String,_ width:Double,_ text:Int) {
            f.box(0,0.097,w,0.2,2.67,3.2,ink)
            for y in [2.67,3.15] {f.box(0,0.149,w,0.29,y,y+0.073,ink)}
            f.sign(label,width,0.24,0.21,2.94,text)
        }
        func canopy(_ x:Double,_ width:Double,_ fabric:Int,_ label:String) {
            let l=x-width/2,r=x+width/2
            parkMesh(mid,f.u,material:.metal) { g in
                let a=g.pos(l,0.24,3.29), b=g.pos(r,0.24,3.29)
                let c=g.pos(r,1.52,2.54), d=g.pos(l,1.52,2.54)
                g.m.quad(a,b,c,d,fabric)
                g.box(x,1.52,width,0.033,2.32,2.55,fabric)
                for end in [l+0.04,r-0.04] {
                    g.rod(g.pos(end,0.12,2.31),g.pos(end,1.51,2.53),0.021,grey)
                    g.rod(g.pos(end,0.21,3.29),g.pos(end,1.51,2.53),0.025,grey)
                }
                if label.isEmpty {
                    for i in 0..<18 {g.circle(l+width*(Double(i)+0.5)/18,1.53,2.33,width/36,fabric)}
                } else {
                    g.sign(label,width*0.86,0.14,1.547,2.43,0xf7d795,x)
                }
            }
            m.offset=survey.height(mid)
        }
        switch s.number {
        case 5:
            for x in [-2.38,2.72] {e.window(x,0.036,1.15,3.66,5.49,3,4,white)}
            f.box(0,0.031,w,0.07,-0.31,2.8,grey)
            for x in [-4.93,-1.23,0.02,1.92,4.92] {
                f.box(x,0.134,0.29,0.215,-0.22,2.83,grey)
                for y in [0.26,2.49] {f.box(x,0.158,0.37,0.28,y,y+0.12,grey)}
            }
            for x in [-3.91,-2.25] {display(x,1.66,grey,1)}
            display(-0.61,0.86,grey,1)
            entrance(0.96,grey,1.49)
            display(3.4,2.62,grey,1)
            fascia(grey,"M I N T   V E L V E T",3.42,white)
        case 6:
            for x in [-2.37,-1.15,1.16,2.34] {f.box(x,0.05,0.105,0.11,3.05,h-0.08,ink)}
            e.window(0,0.057,1.28,3.57,5.36,3,4,ink,ink)
            display(-1.04,2.33,ink,2)
            entrance(0.79,ink)
            display(1.84,0.89,ink,1)
            fascia(ink,"BIZZIE LIZZIE",2.4,white)
            canopy(0,4.37,0xdfd2b7,"")
            floristBuckets(mid,f.u)
        case 7:
            for x in [-1.72,1.72] {e.window(x,0.05,0.88,3.6,5.33,3,4,ink,ink)}
            f.box(0,0.06,2.19,0.11,3.73,5.31,0x222432)
            f.circle(0,0.13,4.94,0.241,white)
            f.circle(0,0.134,4.94,0.219,0x222432)
            f.sign("LA CARAVELLA",1.94,0.241,0.14,4.45,white)
            f.sign("I T A L I A N   R E S T A U R A N T",1.55,0.075,0.14,4.17,white)
            display(-0.61,3.08,ink,5,3,0.65)
            entrance(1.57,ink)
            fascia(ink,"L A   C A R A V E L L A",2.62,white)
        case 8:
            for x in [-3.23,0.1,3.27] {
                e.window(x,0.055,1.19,3.83,5.81,2,2,white)
                f.box(x,0.136,1.49,0.27,5.85,6,white)
                f.box(x,0.157,1.61,0.32,6,6.078,white)
                for d in [-0.5,0.5] {
                    f.box(x+d,0.098,0.144,0.19,3.55,3.77,white)
                    f.box(x+d,0.108,0.183,0.202,5.64,5.89,white)
                }
            }
            f.box(-1.15,0.036,7.4,0.08,-0.3,3.31,ink)
            display(-3.41,2.44,blue,2,2)
            entrance(-1.61,blue)
            for x in [-0.08,1.58] {display(x,1.66,blue,1,2)}
            for x in [-4.7,-2.14,-1.05,2.48] {
                f.box(x,0.163,0.177,0.23,0.03,3.45,blue)
                f.box(x,0.18,0.27,0.31,3.23,3.42,blue)
            }
            f.box(-1.13,0.11,7.49,0.25,2.68,3.35,blue)
            f.panel(3.64,0.031,2.08,-0.26,3.03,ink)
            for i in 0..<12 {
                let x=2.79+Double(i)*0.154
                f.box(x,0.071,0.143,0.06,0.05,2.88,white)
                for y in [0.42,1.49,2.46] {f.circle(x,0.114,y,0.021,ink)}
            }
            f.box(3.62,0.14,2.23,0.269,2.97,3.21,white)
            canopy(-3.45,2.71,0x202431,"RUMSEY’S")
            canopy(0.27,4.58,0x1d212e,"RUMSEY’S CHOCOLATERIE")
        case 10:
            for x in [-2.78,0,2.78] {e.window(x,0.048,1.18,3.94,5.61,2,3,white)}
            for side in [-1.0,1.0] {
                display(side*2.15,2.73,ink,5,3,0.37)
                e.door(side*4.28,0.055,0.86,2.42,ink)
                e.strip(P(side*0.63,2.31),P(0,3.29),0.094,0.17,0xb7a58d)
                f.box(side*0.63,0.068,0.16,0.142,-0.1,2.35,0xb7a58d)
            }
            e.door(0,0.025,0.99,2.27,ink)
            m.tri(f.pos(-0.6,0.05,2.29),f.pos(0.6,0.05,2.29),f.pos(0,0.05,3.24),ink)
            f.box(2.15,0.127,2.97,0.256,2.71,3.12,ink)
            f.sign("YOUR DENTIST",2.21,0.201,0.268,2.92,white,2.15)
        case 12:
            for x in [-1.47,1.24] {
                e.window(x,0.038,1.16,3.71,5.55,3,4,white)
                e.window(x,0.038,1.12,6.53,8.02,3,4,white)
            }
            f.panel(-2.51,0.043,1.27,-0.15,2.86,0x201c1a)
            f.panel(-2.5,0.052,0.96,-0.12,2.59,0x141519)
            e.door(0.57,0.041,0.82,2.45,ink)
            e.window(0.57,0.111,0.76,1.24,2.27,1,1,ink,display:.reception)
            for x in [-0.87,2.05] {
                f.box(x,0.146,1.78,0.3,-0.24,2.75,s.paint)
                e.window(x,0.302,1.75,0.33,2.72,5,6,white,display:.restaurant)
                for i in 0..<4 {
                    let at=x-0.49+Double(i)*0.332
                    f.panel(at,0.336,0.28,0.49,0.82,[0xd6cbb2,0xe6e1d4,0xabbccc,0xdbbc9e][i])
                    f.panel(at,0.341,0.21,0.7,0.749,0x882f29)
                }
            }
            fascia(white,"FISH & CHIPS     •     THE CHIPPY",5.73,0xa5271e)
        default:
            f.box(0,0.026,w,0.061,-0.3,0.91,white)
            f.box(0,0.056,w,0.11,3.16,3.27,0x874432)
            for i in -2...2 {
                let x=Double(i)*2.34
                if i != 0 {e.window(x,0.069,1.26,1.01,2.88,3,4,white)}
                e.window(x,0.054,1.24,3.73,5.54,3,4,white)
                e.window(x,0.054,1.19,6.46,7.89,3,4,white)
            }
            e.door(0,0.059,1.11,2.61,0x473448)
            f.panel(0,0.152,1.08,2.62,2.92,0x343238)
            for side in [-1.0,1.0] {
                f.box(side*0.681,0.128,0.19,0.267,0.61,3.08,white)
                f.box(side*0.681,0.209,0.241,0.411,2.77,3.11,white)
            }
            f.box(0,0.267,1.87,0.544,3.05,3.18,white)
            f.box(0,0.33,2.02,0.668,3.18,3.26,white)
            barrier(f.point(-0.73,0.61),f.point(0.73,0.61),0.49)
            parkMesh(mid,f.u) { g in
                for i in 0...3 {
                    let d=1.17-Double(i)*0.263
                    g.box(0,d/2,1.56,d,Double(i)*0.157-0.14,Double(i+1)*0.157,0xad9d87)
                }
                for side in [-0.76,0.76] {
                    let top=g.pos(side,0.24,1.54), end=g.pos(side,1.16,1.03)
                    g.rod(top,end,0.029,ink)
                    g.rod(g.pos(side,0.24,0.56),top,0.025,ink)
                    g.rod(g.pos(side,1.16,0.1),end,0.025,ink)
                }
            }
        }
    }
    private func floristBuckets(_ mid:P,_ u:P) {
        parkMesh(mid,u) { f in
            for (i,x) in [-1.83,-1.32,-0.81,1.64,2.08].enumerated() {
                let z=i%2==0 ? 0.51:0.76, h=i%2==0 ? 0.54:0.37
                barrier(f.point(x,z-0.16),f.point(x,z+0.16),0.22)
                f.box(x,z,0.39,0.39,-0.185,h,0x696b62)
                f.box(x,z,0.43,0.43,h-0.08,h,0x9b988a)
                for j in 0..<13 {
                    let t=Double(j)*2.4, r=0.071*sqrt(Double(j))
                    let tip=f.pos(x+cos(t)*r,z+sin(t)*r,h+0.56-r)
                    f.rod(f.pos(x,z,h),tip,0.035,0x465b34,4)
                    let tint=[0xe9dac5,0xe8c65c,0x9d2938,0xf1eddf,0xb16e90][i]
                    f.rod(tip,tip+V(0,0.104,0),0.072,tint,6)
                }
            }
        }
    }
}
