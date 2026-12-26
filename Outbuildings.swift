import Foundation
import simd

/// Garages, stores and sheds that the maps omit. outbuildings.py fits their
/// position, size, height and roof shape to the open lidar surface. Their use,
/// doors, materials and colours are estimates.
struct Outbuilding:Decodable {
    let p,u:P, l,w,eave,ridge:Double, roof,use:String, doors,side,home:Int, apron:Double
    /// Set for garages whose doors were seen: one door across the front, and its colour.
    var wide:Bool?=nil, paint:String?=nil
    static var all:[Outbuilding]=[]
    static var drawn=0, skipped:[P]=[]
    var n:P {P(-u.y,u.x)}
    /// Outward direction and half depth of the side with the doors.
    var way:(P,Double,Double) {
        switch side {
        case 0:return (u,l/2,w)
        case 1:return (-u,l/2,w)
        case 2:return (n,w/2,l)
        default:return (-n,w/2,l)
        }
    }
    var corners:[P] {
        let a=u*(l/2), b=n*(w/2)
        return [p-a-b,p+a-b,p+a+b,p-a+b]
    }
    static func load(_ folder:URL) throws {
        all=try JSONDecoder().decode([Outbuilding].self,from:Data(contentsOf:folder.appendingPathComponent("outbuildings.json")))
    }
}

extension World {
    /// A dedicated model may already have put something here.
    func occupied(_ o:Outbuilding)->Bool {
        for i in -1...1 {for j in -1...1 {
            if !clear(o.p+o.u*(o.l*0.22*Double(i))+o.n*(o.w*0.22*Double(j))) {return true}
        }}
        return false
    }
    func outbuildings() {
        Outbuilding.drawn=0;Outbuilding.skipped=[]
        for (i,o) in Outbuilding.all.enumerated() {
            if occupied(o) {Outbuilding.skipped.append(o.p);continue}
            Outbuilding.drawn+=1
            outbuilding(o,i)
        }
        print("Outbuildings \(Outbuilding.drawn) drawn, \(Outbuilding.skipped.count) skipped for a detailed model",Outbuilding.skipped.prefix(40).map{"\(Int($0.x)),\(Int($0.y))"})
    }
    private func outbuilding(_ o:Outbuilding,_ seed:Int) {
        // Draw along the ridge.
        let turned=o.roof=="short"
        let axis=turned ? o.n:o.u, length=turned ? o.w:o.l, width=turned ? o.l:o.w
        let timber=o.use=="shed", centre=survey.height(o.p)
        let levels=o.corners.map{survey.height($0)-centre}
        let foot=levels.min()!-0.3, top=max(o.eave,levels.max()!+1.7), peak=top+(o.ridge-o.eave)
        let brick=homes[o.home]?.brick(o.home) ?? 0xa65a3f
        let wall=timber ? [0x7d6248,0x6d5a45,0x8a7257,0x5f6656][seed%4]:brick
        let cover=o.roof=="flat" ? [0x55565a,0x605f5e,0x4b4d50][seed%3]:timber ? 0x4a4c4b:[0x7a4a3a,0x5a4d48,0x6f4538][seed%3]
        let trim=timber ? wall:0xd9d4c7
        parkMesh(o.p,axis,material:timber ? .wood:.stone) { f in
            f.box(0,0,length,width,foot,top,wall)
            guard o.roof != "flat" else {
                f.box(0,0,length+0.16,width+0.16,top-0.13,top,trim)
                f.box(0,0,length+0.2,width+0.2,top,top+0.05,cover)
                return
            }
            if o.roof=="hip" {
                // Four slopes to a short ridge, or to a point.
                let x=length/2+0.14, z=width/2+0.14, low=top-0.14*(peak-top)/(width/2)+0.03, r=max(0,(length-width)/2)
                for s in [-1.0,1.0] {
                    f.m.quad(f.pos(-x*s,z*s,low),f.pos(x*s,z*s,low),f.pos(r*s,0,peak+0.03),f.pos(-r*s,0,peak+0.03),cover)
                    f.m.tri(f.pos(x*s,z*s,low),f.pos(x*s,-z*s,low),f.pos(r*s,0,peak+0.03),cover)
                    f.box(0,z*s,2*x,0.05,low-0.1,low+0.02,trim)
                    f.box(x*s,0,0.05,2*z,low-0.1,low+0.02,trim)
                }
                f.box(0,0,2*x-0.04,2*z-0.04,low-0.06,low-0.02,trim)
                return
            }
            let x=length/2+0.12, z=width/2+0.14, low=top-0.14*(peak-top)/(width/2)+0.03
            for s in [-1.0,1.0] {
                let e=x*s
                f.m.quad(f.pos(-e,z*s,low),f.pos(e,z*s,low),f.pos(e,0,peak+0.03),f.pos(-e,0,peak+0.03),cover)
                f.m.quad(f.pos(e,z*s,low-0.02),f.pos(-e,z*s,low-0.02),f.pos(-e,0,peak+0.01),f.pos(e,0,peak+0.01),trim)
                f.box(0,z*s,2*x,0.05,low-0.1,low+0.02,trim)
                // Gable triangles, wound outwards.
                let g=length/2*s
                f.m.tri(f.pos(g,width/2*s,top),f.pos(g,-width/2*s,top),f.pos(g,0,peak),wall)
            }
            f.box(0,0,2*x,0.16,peak,peak+0.07,cover)
        }
        for (a,b) in edges(o.corners) {barrier(a,b,0.1)}
        // Fill the middle so that nothing can stand inside.
        let run=max(0,(o.l-o.w)/2)
        barrier(o.p-o.u*run,o.p+o.u*run,max(0.1,o.w/2-0.1))
        var (out,reach,span)=o.way
        if o.doors==0 {
            // A plain door on the side towards the house.
            let home=homes[o.home].map{($0.a+$0.b)/2} ?? o.p
            let sides=[(o.u,o.l/2,o.w),(-o.u,o.l/2,o.w),(o.n,o.w/2,o.l),(-o.n,o.w/2,o.l)]
            (out,reach,span)=sides.filter{$0.2>1.7}.max{dot($0.0,home-o.p)<dot($1.0,home-o.p)} ?? sides[2]
        }
        let along=P(out.y,-out.x), face=o.p+out*reach
        let colours=[0xe0ddd2,0x475465,0x6a8495,0x37534c,0x64413b,0xcac6b8,0x54575a]
        let bays=max(1,o.doors), pitch=span/Double(bays)
        for j in 0..<bays {
            let p=face+along*((Double(j)+0.5)*pitch-span/2)
            let shift=centre-survey.height(p), limit=top+shift-0.2
            parkMesh(p,along,material:o.doors>0 ? .metal:.wood) { f in
                if o.doors>0 {
                    let w=min(o.wide==true ? 4.6:2.4,pitch-0.3), head=min(2.1,limit), paint=Areas.colour(o.paint) ?? colours[(seed+j*(o.doors>2 ? 3:0))%colours.count]
                    f.box(0,0.02,w+0.16,0.06,-0.05,head+0.08,0xe1dbcb)
                    f.box(0,0.045,w,0.05,0.03,head,paint)
                    for k in 1..<5 {f.box(0,0.072,w-0.06,0.012,head*Double(k)/5-0.012,head*Double(k)/5+0.012,paint)}
                    f.box(0,0.085,0.14,0.04,0.86,0.92,0x2b2a28)
                } else {
                    let head=min(1.98,limit), paint=timber ? wall:[0x37534c,0xe0ddd2,0x64413b][seed%3]
                    f.box(0,0.02,0.96,0.05,-0.05,head+0.06,timber ? 0x4b3d30:0xe1dbcb)
                    f.box(0,0.04,0.82,0.05,0.04,head,paint)
                    f.box(0.31,0.08,0.05,0.05,0.95,1.05,0x2b2a28)
                }
            }
        }
        if o.apron>0 {
            let half=along*(span/2-0.2), a=face+out*0.05, b=face+out*(o.apron+0.2)
            let pad=[a-half,a+half,b+half,b-half]
            turf.exclude(pad)
            // Short pieces keep the paving on the ground.
            let steps=max(1,Int(ceil(o.apron/1.5)))
            for k in 0..<steps {
                let s=out*((o.apron+0.15)*Double(k)/Double(steps)), t=out*((o.apron+0.15)*Double(k+1)/Double(steps))
                surface([a+s-half,a+s+half,a+t+half,a+t-half],0.045,[0x867c70,0x77736d,0x8f8474][seed%3])
            }
        }
        tile(o.p).offset=0
    }
}

func checkOutbuildings(_ world:World) {
    let all=Outbuilding.all
    precondition(all.count>400 && Outbuilding.drawn+Outbuilding.skipped.count==all.count && Outbuilding.skipped.count*10<all.count)
    for o in all where !Outbuilding.skipped.contains(o.p) {
        precondition(o.l>=o.w-0.02 && o.w>1.7 && o.eave>1.7 && o.ridge>=o.eave && o.ridge<5.5)
        precondition(!world.clear(o.p),"Outbuilding at \(o.p) does not block walking")
        let y=world.survey.height(o.p)
        let hit=world.contact(v(o.p,y+9),v(o.p,y+0.5))
        precondition(hit != nil,"Outbuilding at \(o.p) does not stop shots")
    }
    print("Validated \(Outbuilding.drawn) outbuildings")
}
