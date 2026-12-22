import AppKit
import CoreImage
import simd

extension World {
    /// Bake diffuse light loss near the street walls. Use the actual collision
    /// outlines so generated infill and the road surface stay registered.
    func contactMap()->CGImage {
        let size=2048
        let ctx=CGContext(data:nil,width:size,height:size,bitsPerComponent:8,bytesPerRow:size,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:CGImageAlphaInfo.none.rawValue)!
        ctx.setFillColor(gray:1,alpha:1)
        ctx.fill(CGRect(x:0,y:0,width:size,height:size))
        ctx.translateBy(x:1024,y:1024)
        ctx.scaleBy(x:8,y:-8)
        ctx.setFillColor(gray:0.42,alpha:1)
        for b in town.buildings+survey.buildings+highStreetInfill() {
            if !b.points.contains(where:{abs($0.x)<132 && abs($0.y)<132}) {continue}
            let plans=b.id==Greyhound.id ? greyhoundPlans:drivePlans[b.id]?.solids ?? [b.points]
            for plan in plans {
                ctx.beginPath()
                ctx.addLines(between:plan.map{CGPoint(x:$0.x,y:$0.y)})
                ctx.closePath();ctx.fillPath()
            }
        }
        for (p,r) in obstacles where r>0 {
            ctx.fillEllipse(in:CGRect(x:p.x-r,y:p.y-r,width:2*r,height:2*r))
        }
        // Keep contact darkening under the actual footplates. There is
        // open pavement under the centre of each backless seat.
        for (p,u) in MarketSeats.seats {
            for s in [-0.78,0.78] {
                let foot=p+u*s
                ctx.fillEllipse(in:CGRect(x:foot.x-0.15,y:foot.y-0.15,width:0.30,height:0.30))
            }
        }
        for p in [MarketSeats.hallBin,MarketSeats.bin] {
            ctx.fillEllipse(in:CGRect(x:p.x-0.31,y:p.y-0.31,width:0.62,height:0.62))
        }
        for car in vehicles.places {
            for x in MotorCar.centres {
                let p=car.p+x*car.u
                ctx.fillEllipse(in:CGRect(x:p.x-0.83,y:p.y-0.83,width:1.66,height:1.66))
            }
        }
        foliageShade(ctx)
        // Reserve the texture border for non-ground vertices and outlying streets.
        ctx.setFillColor(gray:1,alpha:1)
        for t in [-128.0,122.0] {
            ctx.fill(CGRect(x:t,y:-128,width:6,height:256))
            ctx.fill(CGRect(x:-128,y:t,width:256,height:6))
        }
        let base=CIImage(cgImage:ctx.makeImage()!)
        let narrow=base.clampedToExtent().applyingGaussianBlur(sigma:2.7)
        let wide=base.clampedToExtent().applyingGaussianBlur(sigma:13)
        let mix=narrow.applyingFilter("CIMultiplyCompositing",parameters:[kCIInputBackgroundImageKey:wide])
        // The broad building pass loses narrow supports. Keep the tyres
        // and rack feet on a shorter falloff, aligned to the same ground UVs.
        ctx.setFillColor(gray:1,alpha:1)
        ctx.fill(CGRect(x:-128,y:-128,width:256,height:256))
        func footprint(_ p:P,_ width:Double,_ depth:Double,_ value:CGFloat) {
            ctx.saveGState()
            ctx.translateBy(x:p.x,y:p.y)
            ctx.rotate(by:atan2(Hall.across.y,Hall.across.x))
            ctx.setFillColor(gray:value,alpha:1)
            ctx.fillEllipse(in:CGRect(x:-width/2,y:-depth/2,width:width,height:depth))
            ctx.restoreGState()
        }
        for (i,_,_) in CycleParking.slots {
            let p=CycleParking.bike(i)
            footprint(p,1.81,0.42,0.86)
            for x in [-0.515,0.515] {footprint(p+Hall.across*x,0.4,0.19,0.28)}
        }
        for i in CycleParking.stations.indices {
            for x in [-0.414,0.414] {footprint(CycleParking.stand(i)+Hall.across*x,0.255,0.255,0.48)}
        }
        footprint(CycleParking.bin,1.12,1.05,0.35)
        let feet=CIImage(cgImage:ctx.makeImage()!).clampedToExtent().applyingGaussianBlur(sigma:0.72)
        let result=mix.applyingFilter("CIMultiplyCompositing",parameters:[kCIInputBackgroundImageKey:feet])
        return CIContext().createCGImage(result,from:base.extent)!
    }
}

extension World {
    // Soft ambient light loss under crowns. Direct shade uses cutout leaves.
    func woodlandLight()->CGImage {
        let w=6400, h=4608
        let ctx=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:CGImageAlphaInfo.none.rawValue)!
        ctx.setFillColor(gray:1,alpha:1)
        ctx.fill(CGRect(x:0,y:0,width:w,height:h))
        ctx.translateBy(x:Double(w)/2,y:Double(h)/2)
        ctx.scaleBy(x:2,y:-2)
        // The large map has two samples per metre. Overlapping antialiased
        // strokes approximate the short and wide falloff of the market map
        // without blurring the whole 6400 × 4608 texture. Use closed
        // outlines to carry the contact shadow around recessed doors.
        ctx.saveGState()
        ctx.setLineJoin(.round)
        for b in town.buildings+survey.buildings+highStreetInfill() {
            let plans:[[P]]
            if let drive=drivePlans[b.id] {plans=drive.solids}
            else if let home=homes[b.id], home.garageRun != nil, let i=Cromwell.ids.firstIndex(of:b.id) {
                plans=[b.points,Cromwell.plan(home,i)]
            }
            else if let home=homes[b.id], let wing=home.wing {plans=[b.points,wing.plan(home)]}
            else if let wings=swanPlans[b.id] {plans=wings}
            else if b.id==Greyhound.id {plans=greyhoundPlans}
            else if b.id==StMary.id {plans=[churchPlan]}
            else {plans=[wallPlans[b.id] ?? b.points]}
            for plan in plans where plan.count>=3 {
                let outline=CGMutablePath()
                outline.addLines(between:plan.map{CGPoint(x:$0.x,y:$0.y)})
                outline.closeSubpath()
                for (width,loss) in [(3.9,0.038),(2.32,0.057),(1.32,0.086),(0.64,0.165),(0.19,0.24)] {
                    ctx.addPath(outline)
                    ctx.setLineWidth(width)
                    ctx.setStrokeColor(gray:0,alpha:loss)
                    ctx.strokePath()
                }
            }
        }
        ctx.restoreGState()
        // Outside the central contact map, soften the transition from
        // daylight to the shaded ground under each parked vehicle.
        for car in vehicles.places {
            ctx.saveGState()
            ctx.translateBy(x:car.p.x,y:car.p.y)
            ctx.rotate(by:atan2(car.u.y,car.u.x))
            for i in 0..<5 {
                let w=2.53-0.18*Double(i),h=1.19-0.113*Double(i)
                ctx.setFillColor(gray:0.21,alpha:0.22)
                ctx.fillEllipse(in:CGRect(x:-w,y:-h,width:2*w,height:2*h))
            }
            ctx.restoreGState()
        }
        foliageShade(ctx)
        return ctx.makeImage()!
    }
    func foliageShade(_ ctx:CGContext) {
        for t in canopySamples+woodland+verges.map(\.shade) {
            let p=P(t.x,t.y), r=t.w
            if !ctx.boundingBoxOfClipPath.insetBy(dx:-42,dy:-42).contains(CGPoint(x:p.x,y:p.y)) {continue}
            func patch(_ q:P,_ width:Double,_ gray:Double,_ alpha:Double){
                ctx.setFillColor(gray:gray,alpha:alpha)
                ctx.fillEllipse(in:CGRect(x:q.x-width,y:q.y-width,width:2*width,height:2*width))
            }
            for j in 0..<5 {
                patch(p,r*(1.15-Double(j)*0.18),0.38,0.12)
            }

        }
    }
}
