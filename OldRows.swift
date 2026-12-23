import simd

/// Rows of old cottages divided by old_rows.py. Their walls follow street
/// views by eye, and the colours are estimates.
enum OldRows {
    // The map scripts leave out every id written in full in the game code,
    // as a building with its own model. These still need their house data.
    static let first=9_620_000_000
    static let white=0xe8e5da, stone=0xc39d69
    /// Tiles on Wellington Street and slate on Nelson Street.
    static func roof(_ id:Int)->Int {id>first+20 ? 0x5f5048:id>first+10 ? 0x854d3d:0x4e5056}
    /// Low cottages have small bedroom windows tucked under the eaves.
    static func attic(_ id:Int,_ base:Double,_ eave:Double)->ClosedRange<Double>? {
        guard contains(id), id<first+20, eave-base>3.45 else {return nil}
        return max(base+2.45,eave-1.22)...eave-0.24
    }
    static func contains(_ id:Int)->Bool {id>first && id<first+100}
    static func wall(_ id:Int)->Int {
        switch id-first {
        case 11:return white
        case 21...27:return 0x985a43
        case 13,14:return stone
        default:return [0x9f4f37,0xa05039,0xad5941][id%3]
        }
    }
}

extension World {
    /// Drives from the Montrose Way garages to the road.
    func rowDrives() {
        let a=P(661.6,37.09), u=normalize(P(634.58,81.35)-a), v=P(u.y,-u.x)
        for (x,back,end) in [(13.2,4.55,P(15.2,-9.2)),(28.7,2.75,P(25.2,-5.4)),(44.5,0.95,P(44.5,-8.4))] {
            ribbon(a+u*x+v*back,a+u*end.x+v*end.y,4.4,0.05,0x5d5b5b)
        }
    }
    /// Two up-and-over doors on the street side of each garage.
    func rowGarage(_ b:Building,_ f:Front,_ length:Double,_ ground:Double) {
        guard length>4, dot(f.n,normalize(P(661.6,37.09)-P(670.65,39.99)))>0.8 else {return}
        let w=(length-0.5)/2, base=survey.height(f.point(0,0.2))-ground
        for s in [-1.0,1.0] {
            let x=s*(w/2+0.06), paint=(b.id+Int(s))%4==0 ? 0x35496b:0xd8d5ca
            f.box(x,0.03,w,0.06,base,base+2.16,0xe6e1d3)
            f.box(x,0.05,w-0.14,0.05,base+0.04,base+2.08,paint)
            for i in 1..<6 {f.box(x,0.08,w-0.2,0.012,base+0.35*Double(i)-0.008,base+0.35*Double(i)+0.008,paint==0xd8d5ca ? 0xb5b2a8:0x2a3a57)}
        }
    }
    /// The narrow brick house has no address point of its own in the outline,
    /// so the generated house fronts leave it out.
    func oldHouseFront(_ f:Front,_ h:Double,_ ground:Double) {
        // The sashes mark their glass for park meshes, which this is not.
        defer {f.m.contactRanges.removeAll(keepingCapacity:true)}
        let base=survey.height(f.point(0,0.2))-ground+0.06, sea=0x4f9a98, cream=0xe6e1d3
        let probe=residential.register(Front(f.m,f.point(0,0),f.u),2.7,"rows/12")
        // Door and porch on the left, windows on the right.
        f.box(-0.95,0.03,1.04,0.07,base-0.05,base+2.12,cream)
        f.box(-0.95,0.06,0.88,0.06,base+0.02,base+2.04,sea)
        for y in [0.35,1.25] {f.box(-0.95,0.095,0.6,0.02,base+y,base+y+0.6,0x3f8280)}
        f.box(-0.95,0.12,1.1,0.3,base-0.2,base,0x91887c)
        for s in [-1.0,1.0] {
            f.box(-0.95+s*0.62,0.66,0.09,0.09,base-0.1,base+2.16,sea)
            let l=f.pos(-0.95+s*0.86,0.86,base+2.1), r=f.pos(-0.95+s*0.86,0,base+2.1)
            let t=f.pos(-0.95,0,base+2.72), q=f.pos(-0.95,0.86,base+2.72)
            f.m.quad(l,r,t,q,0x6d5243);f.m.quad(l,q,t,r,0x6d5243)
        }
        nelsonSash(f,0.85,1.0,base+0.86,base+2.06,0.035,probe,12,lights:2)
        f.box(0.85,0.07,1.16,0.15,base+0.75,base+0.855,cream)
        let top=h-0.28, low=max(base+2.75,top-1.2)
        nelsonSash(f,0.85,1.0,low,top,0.035,probe,13,lights:2)
        f.box(0.85,0.07,1.16,0.15,low-0.11,low-0.005,cream)
    }
}

func checkOldRows(_ world:World) {
    let rows=world.survey.buildings.filter{OldRows.contains($0.id)}
    precondition(rows.count==19)
    func ridge(_ k:Int)->Double {let r=world.roofs[OldRows.first+k]!; return r.base+r.vertices.map(\.z).max()!}
    // The survey steps up from the white row to the pair near the east end.
    precondition(ridge(11)<6.9 && ridge(15)>7.4 && ridge(15)-ridge(11)>1.2 && ridge(3)<ridge(2)-1)
    // Low garages stand between the houses on Montrose Way.
    for k in [22,24,26] {precondition(ridge(k)<4.6 && ridge(k-1)>6 && ridge(k+1)>6)}
    print("Validated \(rows.count) parts of three divided rows")
}
