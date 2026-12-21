import SceneKit
import simd

/// OSM locations and the established shop threshold, in local town metres.
/// Orientation is inferred from pavement and photographic context.
struct Postbox {
    enum Form {case george, high, upper, wellington, victoria, sorting}
    let name:String, p:P, face:P, form:Form
    init(_ name:String,_ p:P,_ face:P,_ form:Form) {
        self.name=name;self.p=p;self.face=normalize(face);self.form=form
    }
    var along:P {P(face.y,-face.x)}
    var wide:Bool {form == .wellington || form == .victoria}
    var radius:Double {wide ? 0.245:0.195}
    static let sites:[Postbox] = {
        let wall=P(-35.02,-52.18), edge=normalize(P(7.56,5.99))
        let sorting=wall+edge*dot(P(-34.60,-51.20)-wall,edge)
        return [
            Postbox("high",HighStreet.point(HighStreet.lawWidth+HighStreet.dailyWidth/2-2.48,1.22),HighStreet.n,.high),
            Postbox("upper",P(116.00,135.98),P(-0.633,0.774),.upper),
            Postbox("brook",P(-286.40,-214.72),P(0.872,0.49),.george),
            Postbox("wellington",P(344.29,125.44),P(-0.493,0.87),.wellington),
            Postbox("victoria",P(536.09,493.52),P(-0.754,-0.657),.victoria),
            Postbox("sorting",sorting,P(-edge.y,edge.x),.sorting)]
    }()

    func install(_ world:World) {
        if form == .sorting {
            world.barrier(p-along*0.47,p+along*0.47,0.105)
        } else {world.barrier(p,p,radius+0.02)}
        world.parkMesh(p,along,material:.metal) {f in
            f.m.offset+=world.streetRise(p)
            if form == .sorting {wallBox(f)} else {pillar(f)}
        }
    }

    private func wallBox(_ f:Front) {
        f.box(0,0.015,0.91,0.11,0.26,1.32,0x231e21)
        f.box(0,0.062,1.07,0.086,0.93,1.31,0x393435)
        f.box(0,0.065,1.12,0.142,1.31,1.38,0x242427)
        f.panel(0,0.108,0.22,1.14,1.285,0xd3cfc5)
        for i in 0..<4 {
            let y=1.162+Double(i)*0.028
            f.panel(0,0.112,0.155,y,y+0.009,0x403d3a)
        }
        for s in [-1.0,1.0] {
            f.box(s*0.215,0.078,0.422,0.027,0.285,0.923,0xa31c24)
            f.box(s*0.042,0.104,0.02,0.033,0.62,0.71,0x721820)
            f.box(s*0.265,0.108,0.305,0.012,0.975,1.043,0x09090b)
            f.sign(s<0 ? "FIRST":"SECOND",0.30,0.053,0.116,1.092,0xd6c6ab,s*0.265)
        }
    }

    private func pillar(_ f:Front) {
        let red=0xb51d26, lip=0xcd2830, dark=0x79171f, iron=0x212024
        let r=radius, foot=form == .upper ? 0.236:0.363
        // Lathe a connected section including the sloped lid and drip edge.
        var section:[(Double,Double,Int)]=[
            (-0.10,r+0.012,iron),(foot-0.032,r+0.012,iron),(foot-0.02,r+0.018,iron),
            (foot,r+0.018,iron),(foot+0.013,r,red),(1.316,r,red),
            (1.328,r+0.014,red),(1.35,r+0.014,lip),(1.36,r,red),
            (1.39,r,red),(1.425,r+0.038,red),(1.454,r+0.061,dark)]
        if form == .wellington {
            section += [(1.469,r+0.066,red),(1.494,r+0.066,lip),(1.515,r+0.023,red),
                        (1.552,r+0.02,lip),(1.59,r-0.035,red)]
        } else {
            section += [(1.481,r+0.061,red),(1.49,r+0.07,lip),(1.508,r+0.07,red),
                        (1.546,r+0.026,red),(1.602,r*0.42,red)]
        }
        func point(_ angle:Double,_ h:Double,_ radius:Double)->V {
            f.pos(sin(angle)*radius,cos(angle)*radius,h)
        }
        for j in 0..<48 {
            let a=Double(j)*Double.pi/24,b=Double(j+1)*Double.pi/24
            for (prev,next) in zip(section,section.dropFirst()) {
                f.m.quad(point(a,prev.0,prev.1),point(b,prev.0,prev.1),
                         point(b,next.0,next.1),point(a,next.0,next.1),next.2)
            }
            let last=section.last!
            f.m.tri(point(a,last.0,last.1),point(b,last.0,last.1),f.pos(0,0,1.63),red)
            if form == .upper {
                f.m.quad(point(a,1.451,r+0.062),point(a+0.062,1.451,r+0.062),
                         point(a+0.062,1.482,r+0.062),point(a,1.482,r+0.062),dark)
            }
        }
        // Curved service door seam, lock, hinges and raised collection plate.
        for s in [-1.0,1.0] {
            for j in 0..<12 {
                let a=Double(j)*0.086*s,b=a+0.086*s
                f.rod(point(a,foot+0.035,r),point(b,foot+0.035,r),0.003,dark,5)
            }
            f.rod(point(1.032*s,foot+0.035,r),point(1.032*s,1.318,r),0.003,dark,5)
        }
        for y in [foot+0.14,0.876,1.242] {
            f.rod(point(1.032,y-0.038,r+0.005),point(1.032,y+0.038,r+0.005),0.011,red,9)
        }
        f.box(0.128,r-0.038,0.037,0.03,0.797,0.853,dark)
        f.circle(0.128,r-0.021,0.824,0.009,iron)
        let opening=wide ? 0.325:0.267
        f.box(0,r-0.007,opening+0.045,0.10,1.117,1.26,red)
        f.panel(0,r+0.045,opening,1.15,1.222,0x130e13)
        f.box(0,r+0.052,opening+0.024,0.035,1.218,1.243,dark)
        f.box(0,r+0.049,opening+0.018,0.022,1.132,1.15,lip)
        let w=wide ? 0.205:0.158
        f.box(0,r-0.003,w+0.03,0.066,0.852,1.112,dark)
        f.box(0,r+0.031,w+0.022,0.014,0.864,1.108,red)
        f.panel(0,r+0.04,w,0.882,1.093,0xe2ded3)
        f.sign("COLLECTIONS",w*0.91,0.024,r+0.043,1.067,0x3e3735)
        for i in 0..<8 {
            let y=0.902+Double(i)*0.018
            f.panel(-w*0.16,r+0.042,w*(i%3==0 ? 0.45:0.54),y,y+0.006,0x565455)
            f.panel(w*0.33,r+0.042,w*0.19,y,y+0.006,0x626060)
        }
        if wide {
            f.box(0,r+0.009,0.198,0.047,0.77,0.848,dark)
            for x in [-0.047,0.047] {f.panel(x,r+0.034,0.077,0.779,0.839,0xcacccd)}
        } else {
            f.box(0,r+0.008,0.064,0.035,1.259,1.308,dark)
            f.circle(0,r+0.028,1.284,0.012,0xb8a797)
        }
        let y=wide ? 0.576:0.582
        f.sign(form == .george ? "G R":"EⅡR",0.186,0.097,r+0.005,y,0xd23838,0,font:NSFont(name:"Times-Bold",size:16))
        f.sign(form == .george || form == .upper ? "POST OFFICE":"ROYAL MAIL",0.212,0.035,r+0.004,y-0.078,lip)
        for i in -2...2 {
            let x=Double(i)*0.023
            f.rod(f.pos(x*0.8,r+0.002,y+0.073),f.pos(x,r+0.003,y+0.104),0.005,lip)
            f.circle(x,r+0.008,y+0.106,0.007,lip)
        }
        f.box(0,r,0.088,0.016,y+0.064,y+0.077,lip)
    }
}

extension Postbox {
    static func check(_ world:World) {
        for box in sites {
            let p=box.p, top=box.form == .sorting ? 1.38:1.63
            let y=world.survey.height(p)+world.streetRise(p)
            precondition(inside(p,world.town.boundary) && !world.clear(p))
            let q=p+box.face*(box.form == .sorting ? 0.06:0)
            let hit=world.contact(v(q,y+top+0.12),v(q,y+top-0.18))
            let h=(hit?.point.y ?? -100)-y
            print("Postbox",box.name,p,"cap",h,"approach",world.clear(p+box.face*0.95))
            precondition(world.clear(p+box.face*0.95))
            precondition(abs(h-top)<0.003 && hit?.material == .metal)
            let height=y+(box.form == .sorting ? 0.59:1.18)
            let face=world.contact(v(p+box.face*0.53,height),v(p,height))
            precondition(face?.material == .metal)
        }
    }
}
