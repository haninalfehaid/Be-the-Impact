import SwiftUI

struct ScanView: View {
    var body: some View {
        // يرتب العناصر فوق بعض، وبينها مسافة 24
        VStack(spacing: 24) {
            cameraCard
            shutterButton
        }
        .padding(.horizontal, 16)               // هامش يمين ويسار
        .padding(.vertical, 24)                 // مسافة فوق وتحت
        .background(Color("AppWhite"))          // خلفية الصفحة
        .navigationTitle("فحص قطعة")            // العنوان فوق
        .navigationBarTitleDisplayMode(.inline) // عنوان صغير بالوسط
    }

    // إطار الكاميرا
    private var cameraCard: some View {
        // يحط العناصر كطبقات فوق بعض
        ZStack {
            Color("AppGray")                    // الطبقة 1: الخلفية

            VStack(spacing: 16) {               // الطبقة 2: الأيقونة والنص
                Image(systemName: "camera")     // أيقونة جاهزة من Apple
                    .font(.largeTitle)
                    .accessibilityHidden(true)  // VoiceOver يتجاهلها
                Text("ضع القطعة وحدها داخل الإطار")
                    .font(.callout)             // نص إطار التصوير حسب دليلك
            }
            .foregroundStyle(Color("AppBlack").opacity(0.7))

            CornerBrackets()                    // الطبقة 3: زوايا الإطار
                .stroke(Color("AppBlack"), lineWidth: 4)
                .padding(24)
                .accessibilityHidden(true)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28)) // زوايا دائرية
    }

    // زر التصوير
    private var shutterButton: some View {
        Button {
            // فاضي الحين، بنضيف التصوير بعدين
        } label: {
            ZStack {
                Circle()                        // الحلقة الخارجية
                    .strokeBorder(Color("AppBlack"), lineWidth: 4)
                Circle()                        // الدائرة الداخلية
                    .fill(Color("AppBlack"))
                    .padding(8)                 // الفراغ بينهم
            }
            .frame(width: 80, height: 80)       // أكبر من الحد الأدنى 44
        }
        .buttonStyle(.plain)
        .accessibilityLabel("تصوير القطعة")     // اللي ينطقه VoiceOver
    }
}

// يرسم الزوايا الأربع
struct CornerBrackets: Shape {
    func path(in rect: CGRect) -> Path {
        let l: CGFloat = 36                     // طول الضلع
        var p = Path()
        // move: ينقل القلم بدون رسم، addLine: يرسم خط
        // فوق يسار
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + l))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX + l, y: rect.minY))
        // فوق يمين
        p.move(to: CGPoint(x: rect.maxX - l, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + l))
        // تحت يمين
        p.move(to: CGPoint(x: rect.maxX, y: rect.maxY - l))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX - l, y: rect.maxY))
        // تحت يسار
        p.move(to: CGPoint(x: rect.minX + l, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - l))
        return p
    }
}

// للعرض داخل Xcode فقط
#Preview {
    // constant([1]): يفتح الصفحة وكأن قبلها صفحة، فيطلع زر الرجوع
    NavigationStack(path: .constant([1])) {
        Color.clear // صفحة فاضية، بس عشان يطلع الزر
            .navigationDestination(for: Int.self) { _ in
                ScanView()
            }
    }
    .environment(\.layoutDirection, .rightToLeft)
}
