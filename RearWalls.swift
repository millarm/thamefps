import Foundation
import simd

/// The garden side of ordinary houses. Few of these can be seen from a road,
/// so the layout is an estimate: a back door or glazed doors, a kitchen
/// window, a bedroom window and a smaller bathroom window for each house.
extension World {
    /// Draws the openings and returns true, or leaves the wall to the shared
    /// windows where it is a short return or does not match the houses in front.
    /// A wall that faces a street has a view to reflect in its clear glass.
    func rearWall(_ home:Home,_ b:Building,_ m:Batch,_ a:P,_ c:P,_ height:Double,_ ground:Double,_ peak:Double,_ covered:Double?,_ view:String?)->Bool {
        let length=distance(a,c), u=(c-a)/length, n=P(-u.y,u.x)
        guard dot(n,home.n) < -0.85, !MapleRoad.ids.contains(b.id) else {return false}
        let front=distance(home.a,home.b)/Double(home.runs.count)
        let bays=Int((length/front).rounded())
        guard bays>0, length/Double(bays)>3.3 else {return false}
        let plot=length/Double(bays), white=0xe9e6dc, glass=0x344451, sill=0xd9d4c6
        var capture:Int?
        for j in 0..<bays {
            let mid=a+u*(plot*(Double(j)+0.5)), base=survey.height(mid)-ground+0.065
            let upper=Home.upperWindow(base,height,peak)
            let seed=(b.id/7+j*5)%11, hand=(b.id+j)%2==0 ? 1.0:-1.0
            let frame=seed==3 ? 0x3b3f42:white
            let f=Front(m,mid+n*0.004,u)
            let key=PKey(floor(mid/32))
            if joinery[key]==nil {joinery[key]=Batch()}
            let fine=joinery[key]!
            fine.offset=ground
            let near=Front(fine,mid-(P(key)*32+16),u)
            /// Panes side by side in one frame. A leaf reaches the floor.
            func opening(_ x:Double,_ width:Double,_ low:Double,_ high:Double,_ panes:Int,leaf:Bool=false,tint:Int=0x344451) {
                if let covered, ground+low<covered+0.15 {return}
                guard high-low>0.5 else {return}
                f.panel(x,0.02,width+0.1,low-0.05,high+0.05,frame)
                f.panel(x,0.031,width-0.04,low+0.03,high-0.03,tint)
                if let view, tint==glass {
                    if capture==nil {capture=residential.register(Front(m,(a+c)*0.5,u),min(4.0,height*0.54),view)}
                    windows.add(residential.probes[capture!],capture!,f,x,width-0.05,low+0.03,high-0.03,seed+Int(low)*43,inset:0.038)
                }
                if !leaf {f.box(x,0.07,width+0.18,0.12,low-0.1,low-0.03,sill)}
                near.panel(x,0.024,width+0.26,high+0.05,high+0.17,0x7a4a3a)
                for i in 0...panes {near.box(x-width/2+width*Double(i)/Double(panes),0.05,i==0 || i==panes ? 0.07:0.055,0.06,low-0.03,high+0.03,frame)}
                for y in [low,high] {near.box(x,0.05,width-0.02,0.06,y-0.03,y+0.03,frame)}
                if !leaf && panes>1 {
                    // A small opening light over one side.
                    let part=width/Double(panes)
                    near.box(x+hand*(width/2-part/2),0.05,part-0.05,0.05,high-0.35,high-0.305,frame)
                }
            }
            let top=min(base+2.1,(upper?.lowerBound ?? height)-0.3)
            let wide=plot>5.4
            // Clear of the party walls at both ends.
            let side=plot*(wide ? 0.25:0.23), room=plot/2-0.35
            if top>base+1.7 {
                if seed%3 != 0 && plot>4.3 {
                    let width=min(seed%2==0 ? 2.1:1.6,plot*0.42)
                    opening(hand*side,width,base+0.04,top,2,leaf:true)
                    near.box(hand*side,0.14,width+0.2,0.24,base-0.1,base+0.02,0x9b968a)
                } else {
                    let x=hand*min(side,room-0.45)
                    if covered==nil || ground+base>covered!+0.15 {
                        f.panel(x,0.02,1.0,base-0.02,top+0.05,frame)
                        f.panel(x,0.031,0.84,base+0.02,top,[white,0x6d7c74,0x5b4636][seed%3==0 ? seed/3%3:0])
                        f.panel(x,0.036,0.52,top-0.95,top-0.16,glass)
                        near.box(x,0.14,1.1,0.24,base-0.1,base+0.02,0x9b968a)
                        near.box(x-hand*0.33,0.07,0.1,0.06,base+0.98,base+1.02,0xb9b7b0)
                    }
                }
                opening(-hand*side,min(1.2,plot*0.3),base+1.02,top,2)
            }
            if let upper {
                let low=upper.lowerBound, high=upper.upperBound
                opening(-hand*side,min(1.5,plot*0.32),low,high,2)
                // The bathroom window is smaller, with pale frosted glass.
                opening(hand*side,0.62,max(low,high-0.95),high,1,tint:0x76858a)
                if plot>8 {opening(0,0.62,max(low,high-0.95),high,1)}
            }
            // Kitchen and bathroom waste, beside the party wall.
            if height>3.2 {
                let x=hand*(plot/2-0.16)
                near.rod(near.pos(x,0.08,base-0.05),near.pos(x,0.08,height-0.14),0.04,0x35332f,5)
            }
        }
        return true
    }
}
