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
