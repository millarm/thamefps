import Foundation
import simd

/// No. 12 Cornmarket. Local x increases towards the former bank. The side
/// entrance is closed. Only the tiled recess in front of the shop is open.
enum Mend {
    static let id=950078057
    static let left=P(68.80,105.81), right=Bank.left
    static let u=normalize(right-left), n=P(-u.y,u.x), width=distance(left,right)
    static let door=6.30, inset=1.02
    static func at(_ x:Double,_ z:Double)->P {left+u*x+n*z}
    static func plan(_ b:Building)->[P] {
        precondition(b.points.first==left && b.points.last==right)
        return b.points+[at(door+0.69,0.174),at(door+0.69,-inset),
                         at(door-0.69,-inset),at(door-0.69,0.174)]
    }

    static func check(_ world:World) {
        let ground=world.survey.height(at(width/2,0))
        for i in 0...18 {
            let p=at(0.35+0.5*Double(i),0.69)
            precondition(world.clear(p) && world.streetLayer(p).1 == .stone)
        }
        for i in -5...19 {precondition(world.clear(at(door,Double(i)*0.1)))}
        precondition(!world.clear(at(door,-0.8)) && !world.clear(at(door-0.52,-0.32)))
        for (x,z,kind) in [(1.12,-0.05,SurfaceKind.wood),(4.1,0.174,.glass),
                           (door,-inset,.glass),(8.44,0.174,.glass)] {
            let hit=world.contact(v(at(x,2),ground+1.4),v(at(x,-2),ground+1.4))!
            precondition(hit.material==kind && abs(dot(P(hit.point.x,hit.point.z)-left,n)-z)<0.012)
        }
        let p=at(6.6,-3.55)
        let ridge=world.contact(v(p,ground+12),v(p,ground+6))!
        precondition(abs(ridge.point.y-ground-8.24)<0.015)
        print("Verified No. 12 Cornmarket shop recess, plank gate, glass and front ridge")
    }
}

extension World {
    func mendFront(_ m:Batch,_ h:Double) {
        let ground=m.offset, w=Mend.width, mid=Mend.door
        m.offset=survey.height(Mend.at(w/2,0))
        defer {m.offset=ground}
        let f=Front(m,Mend.left,Mend.u)
        let brick=0x9e503d, white=0xece9df, iron=0x2a2927
        let top=5.84
        let view=Front(m,f.point(w/2,0),f.u)
        let upper=residential.register(view,4.2,"street/950078057/0")
        let e=Elevation(f:f,world:self,probe:upper)
        let probe=glazing.register(Front(m,f.point(mid,0),f.u),1.52,"Mr Mend Shoe Repairs")
        var start=m.vert.count
        func collect(_ kind:SurfaceKind) {
            for i in stride(from:start,to:m.vert.count,by:3) {
                mendShell.append((V(m.vert[i].pos),V(m.vert[i+1].pos),V(m.vert[i+2].pos),kind))
            }
            start=m.vert.count
        }
        let depth=3.55
        f.box(3.84,-depth,0.81,0.58,7.63,9.34,brick)
        f.box(3.84,-depth,0.94,0.70,9.27,9.43,0x674039)
        for x in [3.63,4.05] {f.rod(f.pos(x,-depth,9.42),f.pos(x,-depth,9.84),0.126,0x935e46,12)}
        f.panel(w/2,0,w,2.88,h+ground-m.offset,brick)
        f.box(w/2,0.065,w,0.20,top-0.16,top-0.06,0x442f2b)
        f.rod(f.pos(0,0.16,top-0.06),f.pos(w,0.16,top-0.06),0.073,iron,12)
        f.rod(f.pos(0.13,0.133,0),f.pos(0.13,0.133,top-0.05),0.056,iron,10)
        for x in [2.41,7.19] {
            for (dx,span) in [(-0.74,0.51),(0,0.97),(0.74,0.51)] {
                e.window(x+dx,0.047,span,3.54,5.16,1,2,white)
                f.box(x+dx,0.124,span,0.046,4.29,4.36,white)
                for side in [-1.0,1.0] {
                    f.box(x+dx+side*(span/2-0.044),0.127,0.046,0.043,4.21,4.34,white)
                }
            }
            f.box(x,0.103,2.21,0.21,3.43,3.53,0xc0ad90)
            for i in -9...9 {
                let b=Double(i)*0.113
                m.quad(f.pos(x+b-0.054,0.02,5.21),f.pos(x+b+0.054,0.02,5.21),
                       f.pos(x+b*1.12+0.06,0.02,5.46),f.pos(x+b*1.12-0.06,0.02,5.46),
                       i%3==0 ? 0x834333:0xb26249)
            }
        }
        for (x,span) in [(0.14,0.28),(2.67,0.34),(w-0.105,0.21)] {f.panel(x,0,span,-0.42,2.91,brick)}
        f.panel(1.39,0,2.23,2.62,2.93,brick)
        collect(.stone)
        f.box(1.39,-0.127,2.24,0.154,-0.22,2.63,0x30271f)
        for x in [0.31,1.39,2.47] {f.box(x,0,0.084,0.13,-0.12,2.62,0x433830)}
        collect(.wood)
        for i in 0..<18 {
            f.panel(0.37+Double(i)*0.12,-0.043,0.114,0.09,2.57,i%3==0 ? 0x50443a:0x493a32)
        }
        for x in [0.56,2.22] {
            for y in [0.43,2.14] {f.box(x,0.018,0.56,0.036,y,y+0.063,iron)}
        }
        f.box(mid,0.075,7.02,0.21,2.39,2.96,white)
        f.box(mid,0.143,7.12,0.32,2.946,3.042,0x544943)
        f.sign("Mr MEND Shoe Repairs",4.34,0.345,0.193,2.655,0xaf251e,5.10)
        f.sign("KEY CUTTING",1.77,0.145,0.193,2.71,iron,8.48)
        f.sign("WATCH REPAIRS",1.77,0.10,0.193,2.556,iron,8.48)
        f.box(mid,-0.47,6.94,1.35,2.35,2.407,white)
        let landingY=survey.height(f.point(mid,0.17))+0.173
        f.box(mid,-0.51,1.39,1.26,-0.32,landingY-m.offset,0x844636)
        let landing=[f.point(mid-0.69,0.12),f.point(mid+0.69,0.12),
                     f.point(mid+0.69,-Mend.inset),f.point(mid-0.69,-Mend.inset)]
        for key in Set(landing.map{PKey(floor($0/8))}) {
            porchFloors[key,default:[]].append((landing,landingY))
        }
        for i in 1...4 {
            let z=0.1-0.212*Double(i)
            f.box(mid,z,1.366,0.009,landingY-m.offset,landingY-m.offset+0.002,0xb1876e)
        }
        f.panel(mid,-1.12,1.39,-0.27,2.38,0x302620)
        for side in [-1.0,1.0] {
            let edge=mid+side*0.69
            m.wall(f.point(edge,0.17),f.point(edge,-1.12),0.08,2.38,0x514339)
            let jamb=Front(m,f.point(edge,0),f.n*side)
            let centre = -0.422*side
            jamb.panel(centre,0.012,1.02,0.60,2.33,0x2a3338)
            for y in [0.59,2.28] {jamb.box(centre,0.031,1.10,0.062,y,y+0.065,white)}
            for end in [-0.48,0.48] {jamb.box(centre+end,0.03,0.059,0.072,0.6,2.34,white)}
            for j in 0..<4 {
                let y=0.77+Double(j)*0.358
                jamb.box(centre,0.034,0.91,0.06,y,y+0.032,0xb9a892)
                for k in -2...2 {
                    jamb.box(centre+Double(k)*0.163,0.029,0.136,0.052,y+0.034,y+0.154,
                             [0x904635,0x816e4d,0x435768][(j+k+2)%3])
                }
            }
            f.box(mid+side*0.58,-1.038,0.147,0.112,0.14,2.36,0x5b3931)
        }
        f.box(mid-0.398,-0.969,0.041,0.084,0.91,1.38,0xc6a271)
        collect(.wood)
        func glass(_ x:Double,_ span:Double,_ z:Double,_ low:Double,_ high:Double) {
            glazing.pane(probe,Front(m,f.point(0,z-0.174),f.u),x,span,low,high)
            func point(_ side:Double,_ y:Double)->V {f.pos(x+side*span/2,z,y+m.offset)}
            let a=point(-1,low), b=point(1,low), c=point(1,high), d=point(-1,high)
            mendShell += [(a,b,c,.glass),(a,c,d,.glass)]
        }
        glass(mid,1.04,-Mend.inset,0.17,2.35)
        for side in [-1.0,1.0] {
            let x=mid+side*2.00, span=2.62
            f.box(x,-0.38,span,1.02,-0.29,0.586,brick)
            f.box(x,0.155,span+0.06,0.19,0.552,0.646,white)
            f.panel(x,-0.89,span,0.52,2.36,0x27292a)
            for s in [-1.0,1.0] {
                f.box(x+s*1.31,0.119,0.101,0.17,0.54,2.38,white)
                m.wall(f.point(x+s*1.31,0.16),f.point(x+s*1.31,-0.89),0.55,2.38,iron)
            }
            glass(x,span,0.174,0.63,2.35)
            collect(.stone)
            // Individual shelves of leather shoes, and boxed stock.
            for row in 0..<4 {
                let y=0.66+Double(row)*0.399, z = -0.07-Double(row)*0.13
                f.box(x,z,2.55,0.36,y-0.044,y,0xb4a58c)
                for j in 0..<7 {
                    let ix=x+Double(j-3)*0.344
                    let tint=[0x4d3025,0xa66539,0x262633,0x773b2a,0x423e37][(j+row*2)%5]
                    if row==0 || row==2 {
                        f.box(ix,z,0.28,0.137,y,y+0.036,iron)
                        f.box(ix+0.063,z,0.147,0.124,y+0.035,y+0.151,tint)
                        f.box(ix-0.064,z,0.143,0.124,y+0.035,y+0.089,tint)
                    } else {
                        f.box(ix,z,0.288,0.19,y,y+0.173,tint)
                        f.box(ix,z,0.301,0.203,y+0.141,y+0.185,0xbaaa91)
                        f.panel(ix,z+0.098,0.104,y+0.052,y+0.104,white)
                    }
                }
            }
            start=m.vert.count
        }
    }
}
