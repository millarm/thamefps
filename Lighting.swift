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
            ctx.beginPath()
            ctx.addLines(between:b.points.map{CGPoint(x:$0.x,y:$0.y)})
            ctx.closePath();ctx.fillPath()
        }
        for (p,r) in obstacles where r>0 {
            ctx.fillEllipse(in:CGRect(x:p.x-r,y:p.y-r,width:2*r,height:2*r))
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
        return CIContext().createCGImage(mix,from:base.extent)!
    }
}

extension World {
    // Match the directional light, projecting a broken canopy footprint onto
    // the terrain. Use two texels per metre outside the central paving map.
    func woodlandLight()->CGImage {
        let w=6400, h=4608
        let ctx=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:CGImageAlphaInfo.none.rawValue)!
        ctx.setFillColor(gray:1,alpha:1)
        ctx.fill(CGRect(x:0,y:0,width:w,height:h))
        ctx.translateBy(x:Double(w)/2,y:Double(h)/2)
        ctx.scaleBy(x:2,y:-2)
        foliageShade(ctx)
        return ctx.makeImage()!
    }
    func foliageShade(_ ctx:CGContext) {
        let ray=P(sin(1.16),-cos(1.16))/tan(0.72)
        for t in canopySamples {
            let p=P(t.x,t.y), h=t.z, r=t.w
            if !ctx.boundingBoxOfClipPath.insetBy(dx:-42,dy:-42).contains(CGPoint(x:p.x,y:p.y)) {continue}
            func patch(_ q:P,_ width:Double,_ gray:Double,_ alpha:Double){
                ctx.setFillColor(gray:gray,alpha:alpha)
                ctx.fillEllipse(in:CGRect(x:q.x-width,y:q.y-width,width:2*width,height:2*width))
            }
            for j in 0..<5 {
                patch(p,r*(1.15-Double(j)*0.18),0.38,0.12)
            }
            for j in 0..<24 {
                let a=Double(j)*2.399+t.x
                let z=Double(j)/24
                let q=p+ray*h*(0.31+z*0.6)+P(cos(a),sin(a))*r*(0.45+0.25*sin(a*7))
                patch(q,r*(0.42+0.14*cos(3*a)),0.53,0.31)
            }
        }
    }
}
