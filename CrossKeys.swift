import Foundation
import simd

/// The OSM way groups several different building heights into one corner.
/// The front ridge is a little southeast of the way's chamfer. The street
/// wing and the adjoining cottages follow two separate EA ridge lines.
enum CrossKeys {
    static let source=164246168,first=9500000600
    static let baseline=normalize(P(5.18,-4.07)),inward=P(-baseline.y,baseline.x)
    static let origin=P(333.91,287.315)+baseline*1.46+inward*1.91
    static let axis=normalize(inward+baseline*0.078),right=P(-axis.y,axis.x)
    static func at(_ x:Double,_ d:Double)->P {origin+right*x+axis*d}
    struct Range {
        let start,end:P
        let width,eave,peak:Double
        init(_ a:P,_ b:P,_ w:Double,_ e:Double,_ h:Double) {start=a;end=b;width=w;eave=e;peak=h}
        var plan:[P] {
            let t=normalize(end-start),r=P(-t.y,t.x)*(width/2)
            return [start-r,start+r,end+r,end-r]
        }
        var roof:Roof {
            let points=plan.map{V($0.x,$0.y,0)} + [V(start.x,start.y,peak-eave),V(end.x,end.y,peak-eave)]
            return Roof(kind:"gable",base:eave,vertices:points,
                        faces:[4,1,2,4,2,5,0,4,5,0,5,3],edges:[0,4,4,1,1,2,2,5,5,3,3,0])
        }
    }
    static let ranges=[
        Range(at(0,0),at(0,8.35),6.58,4.94,7.045),
        Range(at(0,8.35),at(0,33.36),6.47,4.87,6.99),
        Range(GasAlley.at(-4.18,27.14),GasAlley.at(4.66,27.14),4.67,4.99,6.38),
        Range(GasAlley.at(4.66,27.47),GasAlley.at(15.55,27.47),5.36,4.94,6.76),
        Range(GasAlley.at(15.55,28.89),GasAlley.at(24.18,28.89),7.14,2.52,4.32)]
    static func fit(_ town:inout Town,_ roofs:inout [Int:Roof]) {
        town.buildings.removeAll{$0.id==source}
        roofs.removeValue(forKey:source)
        for (i,r) in ranges.enumerated() {
            town.buildings.append(Building(id:first+i,name:i==0 ? "The Cross Keys":(i==1 ? "Park Street":"East Street"),points:r.plan,height:r.eave))
            roofs[first+i]=r.roof
        }
    }
    static func check(_ world:World)throws {
        var plans=[[P]](),triangles=[[[V]]]()
        for (i,r) in ranges.enumerated() {
            let b=world.town.buildings.first{$0.id==first+i}!,roof=world.roofs[b.id]!
            plans.append(b.points)
            let p=(r.start+r.end)/2,floor=world.survey.height(p)
            let pts=roof.positions(roof.base,roof.base+floor)
            triangles.append(stride(from:0,to:roof.faces.count,by:3).map{k in (k...k+2).map{pts[roof.faces[$0]]}})
            precondition(!world.clear(p))
            let hit=world.contact(v(p,floor+13),v(p,floor+1))
            precondition(abs((hit?.point.y ?? -100)-pts.last!.y)<0.14,"Cross Keys roof \(i)")
        }
        try JSONEncoder().encode(plans).write(to:URL(fileURLWithPath:"build/keys.json"))
        try JSONEncoder().encode(triangles).write(to:URL(fileURLWithPath:"build/keys-roofs.json"))
        let y=world.survey.height(at(0,4.175))
        for x in [-1.77,0,1.77] {
            let hit=world.contact(v(at(x,-1.62),y+1.41),v(at(x,0.5),y+1.41))
            precondition(hit?.material == (x==0 ? .wood:.glass),"Keys opening \(x)")
        }
        for j in 0...315 {precondition(world.clear(at(4.16,Double(j)*0.1)),"Park Street side \(j)")}
        for j in 0...185 {precondition(world.clear(GasAlley.at(Double(j)*0.1,23.18)),"East Street side \(j)")}
        for x in -3...4 {
            let p=at(Double(x),-1.11)
            precondition(world.streetRise(p)>0.12 && world.clear(p),"Keys forecourt")
        }
        print("Verified Cross Keys and adjoining homes, five roofs, three openings and 502 approach samples")
    }
}

extension World {
    func keysForecourt() {
        let p=CrossKeys.at
        // Join the two street strips around the curved inside kerb. At the
        // far end of the white cottages the pavement is 1.24 m closer.
        let a=p(-4.991,-1.38),b=p(-2.48,-3.23),c=p(3.43,-5.55)
        let d=p(5.32,-4.04),e=p(5.18,0),f=p(-3.452,0.192)
        stoneApron(a,b,c,f,0x928e85)
        stoneApron(f,c,d,e,0x928e85)
        stoneApron(p(3.21,0),e,p(3.89,33.37),p(3.21,33.37),0x9c9284)
        let q=GasAlley.at
        stoneApron(q(-3.27,22.64),q(-3.27,24.84),q(15.55,24.84),q(15.55,22.64),0x948f88)
    }
    func crossKeys(_ b:Building,_ m:Batch) {
        let i=b.id-CrossKeys.first,r=CrossKeys.ranges[i],h=r.eave
        let lime=0xeee9df,black=0x242126,paint=0xeee9de,gold=0xb88b41
        let finish=[lime,0xeee9df,lime,0xa45b41,0xe6dcc6][i]
        let colours=i==3 ? [0x895042,0x824936,0x7d4838,0x934f37,0x7b4338,0x884a37]:
            [0x544943,0x64554c,0x5c5048,0x65594e,0x514b47,0x604e46]
        let f=Front(m,r.start,CrossKeys.right)
        r.roof.draw(m,h,colours[0],finish)
        tileCourses(m,r.roof,colours)
        f.rod(v(r.start,r.peak),v(r.end,r.peak),0.087,0x6a5646)
        func save(_ from:Int,_ kind:SurfaceKind) {keysParts.append(CornerPart(m,from,kind))}
        func elevation(_ q:Front,_ name:String)->Elevation {
            let idx=residential.register(q,2.61,"keys/\(i)/"+name,depth:0.76)
            return Elevation(f:q,world:self,probe:idx)
        }
        func window(_ e:Elevation,_ x:Double,_ width:Double,_ y:Double,_ top:Double,_ cols:Int,_ pub:Bool=false) {
            let q=e.f
            e.window(x,0.085,width,y,top,cols,2,paint)
            q.box(x,0.129,width+0.19,0.224,y-0.108,y-0.053,pub ? black:paint)
            keysParts.append(CornerPart(glassFrom:v(q.point(x-width/2,0.106),m.offset+y),
                to:v(q.point(x+width/2,0.106),m.offset+y),height:top-y))
            if pub && y<2 {
                for side in [-1.0,1.0] {q.box(x+side*width*0.221,0.151,0.079,0.065,y,top,paint)}
            }
        }
        func entry(_ e:Elevation,_ x:Double,_ colour:Int) {
            let start=m.vert.count
            e.door(x,0.095,0.96,2.21,colour)
            save(start,.wood)
        }
        for (j,pair) in edges(b.points).enumerated() {
            let (a,c)=pair,q=Front(m,(a+c)/2,c-a),w=distance(a,c)
            m.wall(a,c,-0.86,h,finish)
            q.box(0,0.018,w,0.053,-0.64,0.428,i<3 ? black:0x754632)
            if i<3 {q.box(0,0.046,w+0.018,0.11,2.405,2.506,black)}
            if j%2==1 {
                q.box(0,0.042,w,0.09,h-0.146,h-0.026,black)
                q.rod(q.pos(-w/2,0.106,h-0.05),q.pos(w/2,0.106,h-0.05),0.071,black)
                for x in [-w/2+0.16,w/2-0.16] {q.rod(q.pos(x,0.098,0),q.pos(x,0.098,h-0.047),0.046,black)}
            }
        }
        if i==0 {
            let e=elevation(f,"gable")
            entry(e,0,black)
            window(e,0,0.81,5.48,6.315,2,true)
            for x in [-1.77,1.77] {
                window(e,x,1.43,0.94,2.123,4,true)
                window(e,x,0.944,3.338,4.526,2,true)
                for y in [0.782,3.166] {
                    let start=m.vert.count
                    f.box(x,0.211,1.291,0.383,y-0.171,y+0.02,0x37362d)
                    save(start,.wood)
                    for j in -2...2 {f.flowers(x+Double(j)*0.234,0.293,y+0.06,9+j+Int(abs(x*10+y)))}
                }
            }
            f.sign("CROSS",1.318,0.371,0.099,3.962,black)
            f.sign("KEYS",1.074,0.36,0.099,3.588,black)
            f.sign("THE",0.49,0.16,0.093,4.264,black)
            for side in [-1.0,1.0] {
                f.rod(f.pos(0,0.098,r.peak+0.046),f.pos(side*(r.width/2+0.11),0.098,h-0.008),0.091,black)
                let x=2.69*side
                f.box(x,0.092,0.146,0.132,3.32,3.704,black)
                f.rod(f.pos(x,0.109,3.67),f.pos(x,0.416,3.84),0.03,black)
                f.box(x,0.38,0.165,0.152,3.513,3.746,0xf1dfb8)
                for k in [-0.084,0.084] {f.box(x+k,0.449,0.016,0.017,3.505,3.782,black)}
                f.box(x,0.38,0.225,0.229,3.732,3.793,black)
                f.horseBasket(side*0.761,side<0 ? 8:32)
            }
            // The iron bracket projects over the pavement on the Park Street return.
            let start=m.vert.count
            f.rod(f.pos(3.18,0.141,4.854),f.pos(4.77,0.141,4.854),0.032,black)
            f.rod(f.pos(3.18,0.141,4.28),f.pos(3.94,0.141,4.854),0.024,black)
            for side in [-1.0,1.0] {
                let x=4.172+0.293*side
                f.rod(f.pos(x,0.141,4.854),f.pos(x,0.141,4.685),0.016,black)
                let z=0.142+side*0.043
                for j in 0..<18 {
                    func point(_ k:Int)->V {
                        let a=Double(k)*Double.pi/9
                        return f.pos(x+0.128*cos(a),z,4.55+0.128*sin(a))
                    }
                    f.rod(point(j),point(j+1),0.026,gold)
                }
                f.rod(f.pos(x-0.064*side,z,4.438),f.pos(4.172-0.353*side,z,3.762),0.034,gold)
                for k in 0...1 {
                    let a=4.172-(0.33-0.069*Double(k))*side,y=3.79+Double(k)*0.08
                    f.rod(f.pos(a,z,y),f.pos(a-0.121*side,z,y+0.089),0.039,gold)
                }
            }
            save(start,.metal)
        }
        let j=i<2 ? 1:3,a=b.points[j],c=b.points[(j+1)%4]
        let q=Front(m,(a+c)/2,c-a),w=distance(a,c)
        if i==0 {
            let e=elevation(q,"park")
            for x in [-2.57,0.04,2.61] {
                window(e,x,1.26,0.97,2.083,3,true)
                window(e,x,0.899,3.27,4.375,2,true)
            }
            let start=m.vert.count
            e.chimney(2.01,-r.width/2,r.peak-0.65,r.peak+0.725,2)
            save(start,.stone)
        } else if i==4 {
            let e=elevation(q,"stores")
            for x in [-2.82,-0.36,2.35] {window(e,x,1.39,0.79,2.126,3)}
        } else {
            let count=i==1 ? 7:(i==2 ? 1:3)
            for k in 0..<count {
                let x=i==2 ? -1.21:(Double(k)+0.5)*w/Double(count)-w/2
                let face=Front(m,q.point(x,0),q.u)
                let e=elevation(face,"bay-\(k)")
                let side=k%2==0 ? -1.0:1.0
                entry(e,side*0.91,[0x342f2b,0x283833,0x2d3542,0x59352e][k%4])
                window(e,-side*0.593,1.161,0.853,2.094,2)
                window(e,-side*0.593,1.067,3.292,4.445,2)
                if k%2==0 {
                    let start=m.vert.count
                    e.chimney(i==2 ? 0.43:1.31,-r.width/2,r.peak-0.49,r.peak+0.791,2)
                    save(start,.stone)
                }
            }
        }
    }
}
