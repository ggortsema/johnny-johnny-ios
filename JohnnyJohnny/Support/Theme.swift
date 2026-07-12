import SwiftUI

extension Color {
    static let jjBackground = Color(red: 0.027, green: 0.063, blue: 0.051)
    static let jjPanel = Color(red: 0.051, green: 0.090, blue: 0.075)
    static let jjRaisedPanel = Color(red: 0.067, green: 0.118, blue: 0.098)
    static let jjAccent = Color(red: 0.447, green: 0.878, blue: 0.667)
    static let jjAccentStrong = Color(red: 0.259, green: 0.788, blue: 0.545)
    static let jjSoftText = Color(red: 0.776, green: 0.839, blue: 0.804)
    static let jjMutedText = Color(red: 0.553, green: 0.631, blue: 0.596)
    static let jjDanger = Color(red: 1.000, green: 0.553, blue: 0.529)
}

struct JohnnyJohnnyBackground: View {
    var body: some View {
        LinearGradient(
            colors: [.jjBackground, Color.black.opacity(0.94)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(Color.jjAccent.opacity(0.08))
                .frame(width: 320, height: 320)
                .blur(radius: 70)
                .offset(x: 120, y: -150)
                .accessibilityHidden(true)
        }
    }
}
