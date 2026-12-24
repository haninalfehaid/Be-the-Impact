import SwiftUI
import Playgrounds

struct ContentView: View {
    var body: some View {
        // NavigationStack الوحيد في التطبيق، كل الشاشات تنفتح داخله
        NavigationStack {
            HomeView()
                // نخفي شريط التنقل عشان شكل الرئيسية يبقى مثل ما هو
                .toolbar(.hidden, for: .navigationBar)
        }
    }
}

#Preview("Light") {
    ContentView()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ContentView()
        .preferredColorScheme(.dark)
}

#Preview("Arabic") {
    ContentView()
        .previewLanguage("ar")
}

#Preview("English") {
    ContentView()
        .previewLanguage("en")
}

#Playground {
    _ = 1 + 2
}
