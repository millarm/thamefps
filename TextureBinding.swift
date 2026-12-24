import Metal
import ObjectiveC

/// SceneKit asks every texture whether it conforms to MTLTexture each time it
/// attaches one to a draw. The runtime searches the driver's class tree for
/// the answer, which took a fifth of the drawing time in a combat profile.
/// Answer that one question directly and pass any other to the original
/// method. If the class is not as expected, nothing changes.
enum TextureBinding {
    private(set) static var active=false
    static func install(_ device:MTLDevice) {
        guard !active,!CommandLine.arguments.contains("--slow-binding") else {return}
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:4,height:4,mipmapped:false)
        d.usage = .shaderRead
        let selector=NSSelectorFromString("conformsToProtocol:")
        guard let sample=device.makeTexture(descriptor:d), let kind=object_getClass(sample),
              let known=objc_getProtocol("MTLTexture"), (sample as AnyObject).conforms(to:known),
              let method=class_getInstanceMethod(kind,selector), let types=method_getTypeEncoding(method) else {return}
        typealias Original=@convention(c)(AnyObject,Selector,Protocol)->Bool
        let original=unsafeBitCast(method_getImplementation(method),to:Original.self)
        let answer:@convention(block)(AnyObject,Protocol)->Bool={ object,question in
            question === known || original(object,selector,question)
        }
        // Adds an override to the driver's texture class only. NSObject keeps
        // its own method.
        active=class_addMethod(kind,selector,imp_implementationWithBlock(answer),types)
        precondition((sample as AnyObject).conforms(to:known))
        precondition(!(sample as AnyObject).conforms(to:objc_getProtocol("MTLBuffer")!))
    }
}
