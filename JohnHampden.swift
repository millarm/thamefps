import Cocoa
import simd

/// John Hampden Primary School, Park Street. Each building has its own axes.
/// The school house faces north-east, so its front is the high x side. Heights
/// are above 76.46 m and roofs follow the 1 m EA surface.
enum JohnHampden {
    typealias Block=School.Block
    static let house=331922866, infants=331922864, juniors=331922857, single=331922867, west=9000000739
    static let main=School.Frame(origin:P(451,474),u:normalize(P(0.71463622,-0.69949630)))
    private static let turned=[
        infants:School.Frame(origin:P(430,497),u:normalize(P(0.73854398,0.67420531))),
        juniors:School.Frame(origin:P(399,575),u:normalize(P(0.91208154,0.41000886))),
        single:School.Frame(origin:P(395,543),u:normalize(P(0.91806019,0.39644102))),
        west:School.Frame(origin:P(399,515),u:normalize(P(0.94262723,0.33384714)))]
    /// Face of the 1837 house and its wings.
    static let face=20.3, left=12.6
    static let blocks:[Block]=[
        // Two-storey stone house between two single-storey schoolrooms.
        Block(house,10.3,face,-6,3.4,-0.25,.stone,across:true,[P(0,5.2),P(4.7,7.0)],shape:.hipped),
        Block(house,6.1,face,-14,-6,-0.25,.stone,across:true,[P(0,3.25),P(4,4.75)],shape:.hipped),
        Block(house,1.4,face,3.4,left,-0.25,.stone,across:true,[P(0,3.2),P(4.6,4.75)],shape:.hipped),
        // Rear schoolroom, its lower range and the flat-roofed infill.
        Block(house,-8.3,1.4,3,12.5,-0.2,.slate,across:false,[P(3,3.9),P(7.5,6.6),P(12.5,3.6)]),
        Block(house,-15.3,-8.3,0.8,7.2,-0.2,.slate,across:false,[P(0.8,3.0),P(4.2,4.2),P(7.2,2.4)]),
        Block(house,-9.6,-8.3,7.2,12.5,2.7,-0.2,.plain),
        Block(house,-1.8,10.3,-5.4,3.4,2.45,-0.2,.sixties),
        Block(house,-8.3,-1.8,0.8,3,3.0,-0.2,.plain),
        // Flat-roofed ranges behind the house.
        Block(infants,-25.3,-22.3,7.6,16,2.8,-0.1,.umber),
        Block(infants,-22.3,-14,7.6,11.8,3.55,-0.1,.umber),
        Block(infants,-22.3,-14,11.8,16.2,2.85,-0.1,.umber),
        Block(infants,-22,-15.4,4.7,7.6,3.3,-0.1,.umber),
        Block(infants,-14,-5.3,8.7,14.4,3.5,-0.1,.umber),
        Block(infants,-14,-6,14.4,19.8,2.8,-0.1,.umber),
        Block(infants,-15.4,-7.6,2.4,8.7,2.8,-0.1,.umber),
        Block(infants,-15.5,-6.2,-8,2.4,3.9,-0.05,.umber),
        Block(infants,-6.2,4.5,-6.5,2.3,3.95,-0.05,.umber),
        Block(infants,-6.2,4.5,-8,-6.5,3.65,-0.05,.umber),
        Block(infants,-15,-7,-10.8,-8,2.7,-0.05,.umber),
        Block(infants,-7,0.2,-12,-8,2.7,-0.05,.umber),
        Block(infants,0.2,5.7,-12.5,-8,2.7,-0.05,.umber),
        Block(infants,-12.4,-8.6,-10,-6.8,5.05,-0.05,.umber),
        Block(infants,-22.6,-15.5,-13.7,-1.1,2.7,-0.1,.umber),
        Block(infants,4.5,6.3,-8,-3.6,2.8,-0.05,.umber),
        Block(infants,5.7,10.4,-10.1,-6.4,2.7,-0.05,.umber),
        Block(infants,6.3,28.2,-6.4,-4.2,2.8,-0.05,.umber),
        Block(infants,6.3,28.2,-4.2,-2.4,3.2,-0.05,.umber),
        Block(infants,6.3,28.0,-2.4,5.7,3.62,-0.05,.umber),
        Block(infants,28.2,31.5,-5.6,2.8,2.6,-0.05,.umber),
        Block(infants,12.8,20,-10.4,-6.4,2.55,-0.05,.umber),
        // Junior block, with a raised hall lit from its roof steps.
        Block(juniors,-18.2,1.1,-19,-7.2,3.7,0.35,.umber),
        Block(juniors,-18.2,-8.7,-7.2,-1.7,3.65,0.35,.umber),
        Block(juniors,-16.9,-11.9,-15,-11.6,5.2,0.35,.umber),
        Block(juniors,1.1,4.3,-11.4,-7.2,3.75,0.35,.umber),
        Block(juniors,4.3,17.1,-20.8,-4.1,3.65,0.35,.umber),
        Block(juniors,-8.7,6.1,-7.2,-3.4,0.35,.umber,across:false,[P(-7.2,4.4),P(-3.4,5.15)]),
        Block(juniors,-8.7,6.1,-3.4,-1.5,3.95,0.35,.umber),
        Block(juniors,-8.7,6.1,-1.5,4.6,0.35,.umber,across:false,[P(-1.5,5.05),P(4.6,4.1)]),
        Block(juniors,-8.7,6.6,4.6,9.75,0.35,.umber,across:false,[P(4.6,4.85),P(9.75,5.15)]),
        Block(juniors,-26.5,-8.7,4.9,17.4,3.7,0.35,.umber),
        Block(juniors,6.6,24.9,4.3,18.4,3.68,0.35,.umber),
        Block(single,-5.5,5.9,-4.4,3.4,3.55,0.2,.umber),
        Block(west,-5.9,6.9,-7,-4,3.65,0.1,.umber),
        Block(west,-5.9,6.9,-4,7.7,3.35,0.1,.umber)]
    static let site=School.Site(name:"John Hampden Primary School",datum:76.46,main:main,blocks:blocks,turned:turned)

    /// The front drawn from the school's own photograph.
    static func photographed(_ k:Block,_ side:Int)->Bool {k.id==house && side==1 && k.x.upperBound==face}

    /// Shrubs along the front, spaced around the windows in the photograph.
    static var beds:[World.Verge] {
        [(1.1,0.9),(3.1,1.9),(4.6,0.8),(6.0,1.5),(8.2,1.2),(12.1,1.9),(15.1,2.0),(17.1,0.8),(18.4,0.9),(20.0,2.1),(22.0,0.9),(24.2,0.8),(25.6,1.0)].map{(t,h) in
            let p=main.at(face+0.75,left-t)
            return World.Verge([p.x,p.y,h-0.1,0.55,main.w.x,main.w.y])
        }
    }

    static func check(_ world:World) throws {
        let y=site.datum-world.survey.datum
        for (id,x,d,h) in [(house,15.0,-1.3,7.0),(house,14,-10,4.75),(house,8,8,4.75),(house,-3,7.5,6.6),(house,4,-2,2.45),
                           (infants,18,1,3.62),(infants,-1,0,3.95),(juniors,10,-12,3.65),(juniors,-2,9,5.106),(juniors,15,12,3.68),
                           (single,0,0,3.55),(west,0,2,3.35)] {
            let p=site.frame(id).at(x,d+0.02), hit=world.contact(v(p,y+14),v(p,y+1))
            precondition(!world.clear(p) && hit != nil && abs(hit!.point.y-y-h)<0.12,"John Hampden roof \(id) \(x) \(d) \(String(describing:hit))")
        }
        // Stone between the windows, a sash, the front door and later brick.
        for (t,h,kind) in [(12.5,2.7,SurfaceKind.stone),(11.3,1.2,.glass),(13.9,0.6,.metal)] {
            let hit=world.contact(v(main.at(face+4,left-t),y+h),v(main.at(face-2,left-t),y+h))
            precondition(hit?.material==kind,"John Hampden front \(t) \(String(describing:hit))")
        }
        if CommandLine.arguments.contains("--render") {
            try site.export().write(to:URL(fileURLWithPath:"build/hampden-school-roofs.json"))
        }
        print("Validated John Hampden Primary School: \(blocks.count) blocks, twelve roof heights and three front finishes")
    }
}

extension World {
    /// Flagged path to the front door and tarmac between the later blocks.
    func johnHampdenYards() {
        let h=JohnHampden.main, x=JohnHampden.face
        func rect(_ f:School.Frame,_ x0:Double,_ x1:Double,_ d0:Double,_ d1:Double,_ tint:Int) {
            surface([f.at(x0,d0),f.at(x1,d0),f.at(x1,d1),f.at(x0,d1)],0.024,tint)
        }
        rect(h,x+0.15,x+2.3,-2.0,-0.6,0x6b6a68)
        rect(h,x+2.3,x+3.6,-2.0,15,0x6b6a68)
        rect(JohnHampden.site.frame(JohnHampden.infants),-5,28,6.6,20,0x67696a)
    }

    /// Double-hung sash with a white box frame and stone cill.
    func schoolSash(_ f:Front,_ x:Double,_ w:Double,_ lo:Double,_ hi:Double,_ across:Int,_ up:Int,_ collect:(SurfaceKind)->Void) {
        let white=0xeceae2
        f.box(x,0.03,w+0.2,0.08,lo-0.04,hi+0.09,white)
        f.box(x,0.07,w+0.34,0.18,lo-0.13,lo-0.04,white)
        collect(.metal)
        f.panel(x,0.08,w,lo,hi,0x344451)
        collect(.glass)
        let mid=(lo+hi)/2
        for s in [-1.0,1.0] {f.box(x+s*(w/2-0.025),0.085,0.05,0.04,lo,hi,white)}
        for y in [lo+0.03,mid,hi-0.025] {f.box(x,0.09,w,0.05,y-0.025,y+0.025,white)}
        for i in 1..<across {f.box(x-w/2+w*Double(i)/Double(across),0.085,0.022,0.03,lo,hi,white)}
        for i in 1..<up where i*2 != up {let y=lo+(hi-lo)*Double(i)/Double(up);f.box(x,0.085,w,0.03,y-0.011,y+0.011,white)}
        collect(.metal)
    }

    /// Front of the former Royal British School, from left to right.
    func johnHampden(_ m:Batch,_ collect:(SurfaceKind)->Void) {
        typealias J=JohnHampden
        let f=Front(m,J.main.at(J.face,J.left),-J.main.w), base = -0.25, white=0xeceae2, iron=0x33302f, wood=0x9b5a3c
        for t in [1.6,4.6,7.6] {schoolSash(f,t,1.0,base+1.05,base+3.0,3,6,collect)}
        for t in [11.1,13.9,16.7] {
            schoolSash(f,t,0.95,base+3.75,base+5.05,2,2,collect)
            if t != 13.9 {schoolSash(f,t,0.95,base+0.95,base+2.35,2,4,collect)}
        }
        schoolSash(f,22.6,1.45,base+1.1,base+3.05,4,6,collect)
        // Panelled green door, with a letterbox and two rows of small lights.
        let door=13.9
        f.box(door,0.03,1.24,0.1,base,base+2.36,white)
        f.box(door,0.06,1.0,0.08,base+0.12,base+2.24,0x2f5f50)
        for s in [-1.0,1.0] {
            for (lo,hi) in [(0.25,0.85),(1.02,1.5)] {f.box(door+s*0.24,0.105,0.36,0.02,base+lo,base+hi,0x376b5a)}
        }
        f.box(door,0.11,0.24,0.03,base+0.9,base+0.96,0xb59a58)
        collect(.metal)
        for i in 0..<3 {for j in 0..<2 {f.panel(door-0.29+Double(i)*0.29,0.106,0.23,base+1.6+Double(j)*0.29,base+1.84+Double(j)*0.29,0x344451)}}
        collect(.glass)
        f.box(door,0.42,1.9,0.8,base-0.4,base+0.1,0x8b8780)
        for (t,text) in [(11.1,"ROYAL"),(13.9,"BRITISH"),(16.7,"SCHOOL")] {
            f.box(t,0.015,1.25,0.05,base+3.05,base+3.33,0x4d525a)
            f.sign(text,1.05,0.17,0.042,base+3.19,0xa9a79f,t)
        }
        collect(.stone)
        // White soffit under the shallow roof, black gutters and trellis.
        f.box(13.9,0.11,9.6,0.22,base+5.27,base+5.33,white)
        for t in [9.35,18.45] {f.rod(f.pos(t,0.12,base),f.pos(t,0.12,base+(t<10 ? 3.2:5.2)),0.045,iron)}
        collect(.metal)
        for c in [9.95,18.0] {
            for i in 0..<4 {f.box(c-0.42+Double(i)*0.28,0.06,0.035,0.03,base+0.35,base+2.7,wood)}
            for i in 0..<9 {f.box(c,0.085,0.92,0.025,base+0.5+Double(i)*0.26,base+0.535+Double(i)*0.26,wood)}
        }
        collect(.metal)
        for (x,d,top) in [(15.4,0.9,7.9),(12.6,-5.3,7.6)] {
            let g=Front(m,J.main.at(x,d),J.main.w)
            g.box(0,0,1.15,0.5,4.8,top-0.12,0xa05039)
            g.box(0,0,1.27,0.62,top-0.12,top,0x8b5a45)
            for s in [-0.36,0,0.36] {g.rod(g.pos(s,0,top),g.pos(s,0,top+0.38),0.11,0xa5533c,10)}
        }
        collect(.stone)
    }
}
