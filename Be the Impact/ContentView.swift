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

#Preview {
    ContentView()
}

#Playground {
    _ = 1 + 2
}
