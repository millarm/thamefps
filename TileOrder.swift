import SceneKit
import simd

/// Draws the tiles of the town from near to far. The nearest walls then hide
/// what stands behind them before it is shaded. Without this the order came from
/// a dictionary, which Swift shuffles at each launch.
enum TileOrder {
    static var nodes=[(middle:P,node:SCNNode)]()
    private static var last:P?
    private static let off=CommandLine.arguments.contains("--loose-tiles")
    /// Call with the eye position before drawing. It acts only after a short walk.
    static func update(_ eye:P) {
        if off {return}
        if let last,distance(last,eye)<12 {return}
        last=eye
        for (middle,node) in nodes {
            // Zero inside the tile, then the gap to its edge in steps of 30 m.
            let gap=simd_max(abs(middle-eye)-45,P.zero)
            let order = -60+min(50,Int(length(gap)/30))
            if node.renderingOrder != order {node.renderingOrder=order}
        }
    }
}
