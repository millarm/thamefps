import Foundation
import simd

/// Zebra and signal crossings, postboxes, benches and bins at their mapped
/// places, from furniture.py. Sizes, markings and bench directions are estimates.
enum Furniture {
    struct Post:Decodable {
        let kind:String, p,face:P
        /// The mapped point, before the item moved clear of roads and paths.
        var at:P?
    }
    struct Crossover:Decodable {
        let p,axis:P, half:Double, zebra:Bool
        let paint:[[Double]], posts:[Post], pads:[[P]], zone:[P]
    }
    struct Data:Decodable {let crossings:[Crossover], items:[Post]}
    static var data=Data(crossings:[],items:[])
    /// What the scene already had at a mapped place, and what was added.
    static var kept=0, placed=[Post]()
    static func load(_ folder:URL) throws {
        data=try JSONDecoder().decode(Data.self,from:Foundation.Data(contentsOf:folder.appendingPathComponent("furniture.json")))
        kept=0;placed=[]
    }
    /// The painted centre line stops for a crossing.
    static func interrupts(_ a:P,_ b:P)->Bool {
        let p=(a+b)/2
        return data.crossings.contains{distance_squared(p,$0.p)<500 && inside(p,$0.zone)}
    }
    /// Kerbs drop beside tactile paving, as they do at the pedestrian islands.
    static var ramps:[Refuge] {data.crossings.filter{!$0.pads.isEmpty}.map{Refuge(centre:$0.p,axis:$0.axis)}}
}

extension Refuge {
    init(centre:P,axis:P) {self.centre=centre;self.axis=axis;source=0}
}

extension Front {
    /// A lens hood that wraps over the top of a signal light.
    fileprivate func hood(_ y:Double,_ z:Double) {
        func rim(_ i:Int,_ out:Bool)->V {
            let angle=Double(i)*Double.pi/12
            return pos(cos(angle)*0.125,z+(out ? 0.05+0.12*sin(angle):0),y+sin(angle)*0.125)
        }
        for i in 0..<12 {
            m.quad(rim(i,false),rim(i,true),rim(i+1,true),rim(i+1,false),0x111618)
            m.quad(rim(i+1,false),rim(i+1,true),rim(i,true),rim(i,false),0x111618)
        }
    }
    fileprivate func signal() {
        rod(pos(0,0,-0.1),pos(0,0,3.42),0.057,0x74797a,14)
        rod(pos(0,0,-0.05),pos(0,0,0.32),0.075,0x54595a,14)
        for s in [-1.0,1.0] {
            let f=Front(m,origin,u*s)
            f.box(0,0.15,0.30,0.17,2.36,3.34,0x15191a)
            // The white edge shows that the board belongs to a signal.
            f.panel(0,0.062,0.50,2.24,3.46,0xe8e6de)
            f.panel(0,0.066,0.45,2.265,3.435,0x15191a)
            for (k,ink) in [0x35dc88,0x4a3716,0x4c1c1a].enumerated() {
                let y=2.54+Double(k)*0.31
                f.circle(0,0.238,y,0.122,0x080c0f)
                f.circle(0,0.243,y,0.101,ink)
                f.hood(y,0.236)
            }
        }
        // The push button stands on the side towards the crossing.
        box(0,-0.11,0.17,0.12,0.92,1.28,0xd9a32a)
        box(0,-0.175,0.14,0.02,0.96,1.24,0x1c2123)
    }
    fileprivate func beacon() {
        for i in 0..<8 {
            rod(pos(0,0,i==0 ? -0.1:Double(i)*0.31),pos(0,0,Double(i+1)*0.31),0.054,i%2==0 ? 0x17191a:0xe9e7df,14)
        }
        let h=2.66, r=0.155
        for s in [-1.0,1.0] {
            let f=Front(m,origin,u*s)
            f.circle(0,0.012,h,0.262,0x17191a)
            f.circle(0,0.017,h,0.235,0xe9e7df)
        }
        for j in 0..<16 {
            for i in 0..<8 {
                func at(_ j:Int,_ i:Int)->V {
                    let a=Double(j)*Double.pi/8, b=Double(i)*Double.pi/8-Double.pi/2
                    return pos(sin(a)*cos(b)*r,cos(a)*cos(b)*r,h+sin(b)*r)
                }
                m.quad(at(j,i),at(j+1,i),at(j+1,i+1),at(j,i+1),0xf4a621)
            }
        }
    }
    /// The slot, collection plate and door of a small box.
    fileprivate func post(_ z:Double,_ w:Double,_ low:Double,_ high:Double) {
        let dark=0x79171f
        panel(0,z+0.004,w-0.05,low+0.04,high-0.17,0xa81b23)
        panel(0,z+0.006,w-0.09,high-0.12,high-0.075,0x120d0e)
        box(0,z+0.012,w-0.05,0.03,high-0.07,high-0.052,dark)
        let top=high-0.2, plate=min(0.2,(top-low)*0.55)
        panel(0,z+0.008,w*0.5,top-plate,top,0xe2ded3)
        for i in 0..<5 {panel(0,z+0.011,w*0.38,top-plate+0.02+Double(i)*plate*0.17,top-plate+0.028+Double(i)*plate*0.17,0x55504c)}
        circle(w*0.32,z+0.011,low+0.09,0.011,0x2a2627)
    }
    fileprivate func lampbox() {
        let red=0xb51d26
        rod(pos(0,0,-0.1),pos(0,0,0.95),0.042,0x1d1f20,12)
        box(0,0,0.33,0.29,0.93,1.41,red)
        box(0,0.005,0.36,0.33,1.41,1.44,0x8d1720)
        box(0,0,0.27,0.24,1.44,1.475,red)
        post(0.145,0.33,0.93,1.41)
    }
    fileprivate func pier() {
        box(0,0,0.56,0.44,-0.3,1.47,0x9f4f37)
        box(0,0,0.66,0.54,1.47,1.545,0xb8ae9b)
        // The box is let into the brick, with a thin iron frame.
        box(0,0.215,0.31,0.03,0.62,1.32,0x8d1720)
        box(0,0.225,0.285,0.03,0.635,1.305,0xb51d26)
        post(0.24,0.285,0.635,1.305)
    }
    fileprivate func litter() {
        let green=0x24382f
        box(0,0,0.50,0.46,0,1.02,green)
        box(0,0,0.56,0.52,1.02,1.10,0x1b2a24)
        box(0,0,0.54,0.50,0,0.07,0x1b2a24)
        for s in [-1.0,1.0] {
            let f=Front(m,origin,u*s)
            f.panel(0,0.232,0.38,0.80,0.95,0x0b0f0d)
            f.panel(0,0.233,0.30,0.38,0.44,0xd8c98a)
        }
    }
    fileprivate func dogBin() {
        rod(pos(0,-0.02,-0.1),pos(0,-0.02,1.12),0.032,0x3c4142,10)
        box(0,0.12,0.33,0.24,0.62,1.02,0xa92a2c)
        box(0,0.13,0.36,0.29,1.02,1.07,0x7d1d20)
        panel(0,0.242,0.22,0.74,0.88,0xeae6da)
        box(0,0.256,0.13,0.02,0.96,0.985,0x24282a)
    }
}

extension World {
    /// Call this once buildings, planting and hand-made places are in place.
    func streetFurniture() {
        for c in Furniture.data.crossings {
            for q in c.paint {ribbon(P(q[0],q[1]),P(q[2],q[3]),q[4],0.06,0xece7d7,road:true)}
            for pad in c.pads {
                // Blister paving is red beside signals and buff beside a zebra.
                let turn=(pad[1].x-pad[0].x)*(pad[2].y-pad[0].y)-(pad[1].y-pad[0].y)*(pad[2].x-pad[0].x)
                surface(turn<0 ? pad:pad.reversed(),0.16,c.zebra ? 0xb59c7c:0x9c5d4c,market:true)
            }
            for post in c.posts {stand(post)}
        }
        for item in Furniture.data.items {
            let u=P(item.face.y,-item.face.x)
            let spots=item.kind=="bench" ? [-0.7,0,0.7].map{item.p+u*$0}:[item.p]
            guard spots.allSatisfy(clear), item.kind.hasSuffix("bin") == false || clear(item.at ?? item.p) else {Furniture.kept+=1;continue}
            stand(item)
        }
    }
    private func stand(_ item:Furniture.Post) {
        let p=item.p, u=P(item.face.y,-item.face.x), rise=streetRise(p)
        Furniture.placed.append(item)
        if item.kind=="pillar" {Postbox("street",p,item.face,.high).install(self);return}
        switch item.kind {
        case "bench":barrier(p-u*0.75,p+u*0.75,0.2)
        case "pier":barrier(p-u*0.06,p+u*0.06,0.24)
        case "bin":barrier(p,p,0.27)
        case "signal","beacon":barrier(p,p,0.09)
        default:barrier(p,p,0.17)
        }
        parkMesh(p,u,material:item.kind=="bench" ? .wood:item.kind=="pier" ? .stone:.metal) { f in
            f.m.offset+=rise
            switch item.kind {
            case "signal":f.signal()
            case "beacon":f.beacon()
            case "lampbox":f.lampbox()
            case "pier":f.pier()
            case "bench":f.bench(0,0)
            case "bin":f.litter()
            case "dogbin":f.dogBin()
            default:preconditionFailure("Unknown street furniture \(item.kind)")
            }
        }
    }
    func checkFurniture() {
        let top=["signal":3.42,"beacon":2.66+0.262,"lampbox":1.475,"pier":1.545,"bin":1.10,"dogbin":1.12]
        for item in Furniture.placed {
            let p=item.p, y=survey.height(p)+streetRise(p)
            precondition(!clear(p),"The player can walk through the \(item.kind) at \(p)")
            precondition(streetRise(p) != 0.05 || !Furniture.data.crossings.contains{inside(p,$0.zone)},"\(item.kind) on the road at \(p)")
            if let h=top[item.kind] {
                let hit=contact(v(p,y+h+0.3),v(p,y+0.1))
                precondition(hit != nil && hit!.point.y-y>h-0.35,"Nothing to hit on the \(item.kind) at \(p)")
            }
        }
        for c in Furniture.data.crossings {
            let across=P(-c.axis.y,c.axis.x)
            for i in -6...6 {
                let q=c.p+across*(Double(i)/6*(c.half-0.3))
                precondition(clear(q) && streetRise(q)==0.05,"The crossing at \(c.p) is blocked")
            }
            if !c.pads.isEmpty {
                for s in [-1.0,1.0] {
                    let q=c.p+across*(s*(c.half+0.8))
                    precondition(streetRise(q)<Streets.raised-0.05,"No dropped kerb at \(q)")
                }
            }
        }
        let kinds=Dictionary(grouping:Furniture.placed,by:\.kind).mapValues(\.count).sorted{$0.key<$1.key}
        print("Validated",Furniture.data.crossings.count,"crossings and",kinds.map{"\($0.value) \($0.key)"}.joined(separator:", "),"with",Furniture.kept,"already drawn")
    }
}
