import SwiftUI
import Playgrounds

struct ContentView: View {
    var body: some View {
        NavigationStack {
            TwoPieceCaptureView()
        }
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.light)
    }
}

#Preview {
    ContentView()
}

#Playground {
    _ = 1 + 2
}
