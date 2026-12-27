import Foundation
import simd

/// Nos 34 to 37 North Street and the takeaway beside them, on the west side
/// north of Bull Lane. The four houses are one gabled row on a level floor, so
/// the steps grow towards the north as the ground falls.
enum NorthStreetTerrace {
    static let shop=1038748881, first=1038748886, last=1038748885
    static let stone=0xd2bd93, white=0xeee9df, orange=0xc18765, slate=0x4e5056, black=0x2b2c2f, joinery=0xf3f1ec

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        case shop:takeaway(w)
        case first:row(w)
        case last:Shell(w,last,P(134.0,-150.7),P(133.2,-154.9),rise:0.55).rear(7.1,white,slate)
        case 1038748887,1038748888:break   // Drawn with the first house.
        default:return false
        }
        return true
    }

    /// Narrow lights side by side, with a stone surround where it is not painted over.
    static func lights(_ s:Shell,_ x:Double,_ count:Int,_ each:Double,_ gap:Double,_ low:Double,_ high:Double,surround:Int?,sill:Int) {
        let width=each*Double(count)+gap*Double(count-1)
        if let surround {
            s.f.box(x,0.015,width+0.36,0.05,low-0.02,high+0.17,surround)
            for side in [-1.0,1] {for k in 0..<3 where k%2==0 {
                let y=low+(high-low)*Double(k)/3
                s.f.box(x+side*(width/2+0.2),0.015,0.22,0.05,y,y+(high-low)/3,surround)
            }}
        }
        for i in 0..<count {s.window(x-width/2+each/2+Double(i)*(each+gap),each,low,high,1,2,joinery,sill:sill,z:surround==nil ? 0.02:0.045)}
    }
    static func row(_ world:World) {
        let s=Shell(world,first,P(136.5,-138.1),P(133.2,-154.9),rise:0.55), f=s.f, w=s.w, eave=4.45, deep=7.1, h=w/4
        let paint=[orange,white,white,white]
        s.face([s.at(0,0,-0.8),s.at(0,deep,-0.8),s.at(0,deep,eave),s.at(0,0,eave)],orange,v(-s.u,0))
        s.face([s.at(w,0,-1),s.at(w,deep,-1),s.at(w,deep,eave),s.at(w,0,eave)],white,v(s.u,0))
        s.face([s.at(0,deep,-1),s.at(w,deep,-1),s.at(w,deep,eave),s.at(0,deep,eave)],orange,-s.out)
        for i in 0..<4 {let l=h*Double(i);s.face([s.at(l,0,-1),s.at(l+h,0,-1),s.at(l+h,0,eave),s.at(l,0,eave)],paint[i],s.out)}
        // The eaves stop at each gable, so the slopes are drawn without the usual gutter.
        let ridge=7.25, mid=deep/2, lip=0.0, drop=(ridge-eave)/mid*lip
        s.face([s.at(-0.05,-lip,eave-drop),s.at(w+0.05,-lip,eave-drop),s.at(w+0.05,mid,ridge),s.at(-0.05,mid,ridge)],slate,V(0,1,0))
        s.face([s.at(-0.05,deep+0.1,eave),s.at(w+0.05,deep+0.1,eave),s.at(w+0.05,mid,ridge),s.at(-0.05,mid,ridge)],slate,V(0,1,0))
        for (x,d,tint) in [(0.0,-1.0,orange),(w,1.0,white)] {s.face([s.at(x,0,eave),s.at(x,deep,eave),s.at(x,mid,ridge)],tint,v(s.u*d,0))}
        s.ridgeTiles(s.at(0,mid,ridge),s.at(w,mid,ridge),slate)
        for (l,r) in [(3.25,h+1.0),(h*2+3.35,h*3+1.0)] {f.box((l+r)/2,0.14,r-l,0.1,eave-0.14,eave-0.04,0xe6e2d8)}
        // One tall gable to each house, over its windows.
        for (i,(l,r)) in [(0.06,3.2),(h+1.05,h*2-0.06),(h*2+0.2,h*2+3.3),(h*3+1.05,w-0.05)].enumerated() {
            s.gable(l,r,eave-0.12,6.95,3.4,slate,paint[i],boards:i==0 ? 0x5a5550:0xe2ddd0,z:0.012,over:0.07)
        }
        let win=[1.5,h+2.72,h*2+1.95,h*3+2.72], doors=[3.52,h+0.68,h*2+3.55,h*3+0.68]
        for i in 0..<4 {
            let dressed=i<2 ? stone:nil, sill=i<2 ? stone:white
            lights(s,win[i],3,0.4,0.13,0.72,2.05,surround:dressed,sill:sill)
            if i==0 {
                s.f.box(win[0],0.015,1.4,0.05,4.62,4.82,stone)
                s.casement(win[0],1.0,3.45,4.62,2,1,1,joinery,sill:stone)
            } else {lights(s,win[i],2,0.42,0.14,3.45,4.72,surround:dressed,sill:sill)}
        }
        for (i,tint) in [0x3a2a22,0x232427,0x2f4a43,0xf0eee7].enumerated() {
            s.door(doors[i],0.84,2.08,tint,i==0 ? 0x3a2a22:0xe9e4d8,glazed:i==0 ? nil:1.45,light:false,room:.home)
            // Steps down to the pavement, one more for each house northwards.
            let drop=0.12+0.14*Double(i), count=max(1,Int((drop/0.17).rounded()))
            for k in 0..<count {f.box(doors[i],0.2+0.13*Double(count-k),1.05,0.27*Double(count-k)+0.1,-1,-0.02-Double(k)*drop/Double(count),0x8a8378)}
        }
        // A string course, the plinths and the arch to the yards.
        s.band(0,h,2.32,0.14,stone,out:0.03);s.band(0,h,0.42,0.12,stone,out:0.03);s.band(h,w,2.36,0.07,0xe2ddd0,out:0.03)
        f.box(h*1.5,0.015,h,0.05,-1,0.1,black);f.box(h*3,0.015,h*2,0.05,-1,0.32,black)
        let c=h*2, dark=0x1c1b1d
        f.panel(c,0.05,0.92,-1,1.5,dark)
        for k in 0..<8 {
            let a=Double(k)*Double.pi/8, b=a+Double.pi/8, r=0.46
            s.face([f.pos(c,0.05,1.5),f.pos(c+r*cos(a),0.05,1.5+r*1.15*sin(a)),f.pos(c+r*cos(b),0.05,1.5+r*1.15*sin(b))],dark,s.out)
            let q=0.6
            s.face([f.pos(c+r*cos(a),0.055,1.5+r*1.15*sin(a)),f.pos(c+q*cos(a),0.055,1.5+q*1.15*sin(a)),f.pos(c+q*cos(b),0.055,1.5+q*1.15*sin(b)),f.pos(c+r*cos(b),0.055,1.5+r*1.15*sin(b))],stone,s.out)
        }
        for k in 0..<7 {f.rod(f.pos(c-0.39+0.13*Double(k),0.07,-0.6),f.pos(c-0.39+0.13*Double(k),0.07,1.62+0.3*(1-pow((Double(k)-3)/3,2))),0.014,0x2a2a2c,5)}
        for y in [0.1,1.35] {f.box(c,0.07,0.9,0.03,y,y+0.05,0x2a2a2c)}
        s.chimney(c,deep/2,6.6,8.4,2,width:1.1,brick:0xb39a63);s.chimney(w-0.4,deep/2,6.6,8.9,3,width:0.75,brick:0xa65440)
        for x in [h*2-0.62,h*3] {s.pipe(x,-0.7,eave-0.15,0xe6e2d8)}
        f.box(w-0.62,0.03,0.95,0.03,3.0,3.17,0x4a3a34);f.sign("NORTH STREET",0.86,0.1,0.05,3.085,0xf0ece0,w-0.62)
        s.done()
    }
    /// The Chinese takeaway: cream paint, an old tile roof and a white fascia.
    static func takeaway(_ world:World) {
        let s=Shell(world,shop,P(137.6,-132.2),P(136.5,-138.1),rise:0.3), w=s.w, cream=0xeae3d5, frame=0x5d5a55
        s.walls(4.55,7.8,cream);s.rear(7.8,cream,0x494b51);s.roof(4.55,6.6,7.8,0x704739,cream)
        for x in [1.45,w-1.6] {s.window(x,1.0,3.3,4.4,2,2,0x3a3633,sill:0xd8d0bf)}
        s.fascia(1.7,w-0.12,2.5,3.1,0xf2efe8,"Famous House",0x232326,font:"Georgia-BoldItalic",size:0.66,cornice:0xe2ddd0)
        s.f.sign("CHINESE TAKEAWAY",1.9,0.085,0.172,2.57,0x232326,(w+1.6)/2)
        s.display(2.85,w-0.25,0.62,2.42,2,frame,.reception,riser:0x8c8478);s.door(2.3,0.9,2.35,frame,frame,glazed:0.5,light:false)
        s.door(0.75,0.85,2.3,0x5e2226)
        s.hanging(w-0.35,3.35,0.55,0.62,0xc69a3c,["Famous","House"],0x3a2414,reach:0.15,scroll:false)
        s.plinth(0.25,0x6d675e);s.pipe(w-0.06,-0.2,4.4);s.done()
    }
}
