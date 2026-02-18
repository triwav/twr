import SwiftUI
import SpriteKit

@main
struct TWRApp: App {
    var body: some Scene {
        WindowGroup {
            TWRRootView()
        }
    }
}

private struct TWRRootView: View {
    var body: some View {
        SpriteView(scene: makeScene())
            .ignoresSafeArea()
    }

    private func makeScene() -> SKScene {
        let scene = GameScene(size: UIScreen.main.bounds.size)
        scene.scaleMode = .resizeFill
        return scene
    }
}
