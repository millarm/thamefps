import Foundation
import simd

/// The brick office beside St Andrews Court. The outline is mapped and
/// standrews.py fits the roof to the height survey. The bands of windows, corner
/// entrance and block paving follow the general character of a 2008 street
/// view, seen by eye. Their sizes and colours are estimates.
enum StAndrewsCourt {
    static let id=1273590942
    static let roof=0x4b4d53, brick=0x9f5340
    /// Paving between the road and the front of the office.
    static let forecourt=[[P(290.9,172.4),P(300.06,168.11),P(318.18,179.58),P(283.9,184.3)],
                          [P(283.9,184.3),P(318.18,179.58),P(312.6,196.4),P(298.9,197.6)]]
}

extension World {
    func stAndrewsWall(_ b:Building,_ f:Front,_ length:Double,_ h:Double,_ ground:Double) {
        let dark=0x2c2a2a, band=0x984f3b, base=survey.height(f.point(0,0.3))-ground
        // The eaves overhang on every side.
        f.box(0,0.28,length+0.5,0.62,h-0.13,h-0.02,0x3a3534)
        f.box(0,0.62,length+0.62,0.1,h-0.09,h+0.03,dark)
        guard length>3 else {return}
        for y in [base+2.95,h-0.42] {f.panel(0,0.012,length,y,y+0.13,band)}
        let front=distance(f.point(-length/2,0),b.points[0])<0.1 || distance(f.point(length/2,0),b.points[0])<0.1
        let street=front && length>18
        let bays=max(1,Int((length/6.6).rounded())), step=length/Double(bays)
        let probe=residential.register(Front(f.m,f.point(0,0),f.u),3.4,"court/\(Int(length*10))")
        func glass(_ x:Double,_ w:Double,_ low:Double,_ high:Double,_ door:Bool=false) {
            let lights=max(1,Int((w/0.82).rounded())), pane=w/Double(lights)
            f.box(x,0.03,w+0.1,0.07,low-0.04,high+0.04,dark)
            if !door {f.box(x,0.09,w+0.14,0.16,low-0.1,low-0.02,0x8c4735)}
            for i in 0..<lights {
                let cx=x-w/2+pane*(Double(i)+0.5)
                f.panel(cx,0.068,pane-0.06,low,high,0x394754)
                windows.add(residential.probes[probe],probe,f,cx,pane-0.07,low+0.02,high-0.02,
                    Int((cx+40)*50)+Int(low*20),inset:0.075,office:true)
            }
            for i in 0...lights {f.box(x-w/2+pane*Double(i),0.085,0.06,0.07,low,high,door ? dark:0xd8d6cf)}
            for y in [low+0.03,high-0.03] {f.box(x,0.085,w+0.06,0.07,y-0.03,y+0.03,door ? dark:0xd8d6cf)}
        }
        for i in 0..<bays {
            let x=(Double(i)+0.5)*step-length/2
            // The corner beside the road holds the entrance.
            let near=street && distance(f.point(x,0),b.points[0])<step*0.75
            let w=step-1.5, upper=min(h-0.62,base+5.55)
            if near {
                let s=distance(f.point(-length/2,0),b.points[0])<0.1 ? -1.0 : 1.0
                let door=s*(length/2-1.75)
                f.panel(door,0.014,2.5,base-0.1,base+2.72,0x3a2c28)
                glass(door,1.9,base+0.06,base+2.4,true)
                f.box(door,0.13,0.05,0.09,base+0.85,base+1.4,0xb7b8ad)
                let rest=step-3.6
                if rest>1.2 {glass(s*(length/2-3.35-rest/2),rest,base+0.95,base+2.45)}
                glass(x-s*0.5,w-0.9,upper-1.35,upper)
            } else {
                glass(x,w,base+0.95,base+2.45)
                glass(x,w,upper-1.35,upper)
            }
            if i>0 {f.box(x-step/2,0.07,0.09,0.09,base-0.2,h-0.12,dark)}
        }
    }
    func stAndrewsCourt() {
        for (k,p) in StAndrewsCourt.forecourt.enumerated() {surface(p,0.04+0.002*Double(k),0x716a66)}
        // Rows of darker blocks mark the bays in front of the office.
        let b=town.buildings.first{$0.id==StAndrewsCourt.id}!, u=normalize(b.points[1]-b.points[0]), n=P(-u.y,u.x)
        let start=b.points[0]
        ribbon(start+n*1.7,b.points[1]+n*1.7,0.16,0.052,0xa79f93)
        for i in 1..<8 {
            let q=start+u*(2.6*Double(i))
            ribbon(q+n*1.8,q+n*6.4,0.11,0.053,0xa79f93)
        }
        ribbon(start+u*1.2+n*6.45,start+u*19.8+n*6.45,0.14,0.054,0x8a5548)
    }
}

func checkStAndrewsCourt(_ world:World) {
    let b=world.town.buildings.first{$0.id==StAndrewsCourt.id}!, roof=world.roofs[b.id]!
    let top=roof.base+roof.vertices.map(\.z).max()!
    // The survey shows the ridge at about 10.8 m and no upright gable.
    precondition(roof.kind=="court" && top>10.4 && top<11.4)
    for i in stride(from:0,to:roof.edges.count,by:2) {
        precondition(max(roof.vertices[roof.edges[i]].z,roof.vertices[roof.edges[i+1]].z)<2.6)
    }
    let mid=(b.points[0]+b.points[1])/2, u=normalize(b.points[1]-b.points[0]), n=P(-u.y,u.x)
    precondition(!world.turf.vegetated(mid+n*4) && world.clear(mid+n*4))
    print("Validated the St Andrews Court office and forecourt")
}
