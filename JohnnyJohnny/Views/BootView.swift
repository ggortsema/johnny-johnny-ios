import SwiftUI

struct BootView: View {
    var body: some View {
        VStack(spacing: 20) {
            JohnnyJohnnyMark(size: 78)
            ProgressView()
                .tint(.jjAccent)
                .scaleEffect(1.15)
            Text("Preparing Johnny-Johnny…")
                .font(.headline)
                .foregroundStyle(Color.jjSoftText)
        }
        .padding(32)
        .accessibilityElement(children: .combine)
    }
}

struct JohnnyJohnnyMark: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [.jjAccent, .jjAccentStrong],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Text("JJ")
                .font(.system(size: size * 0.29, weight: .black, design: .rounded))
                .foregroundStyle(Color.jjBackground)
        }
        .frame(width: size, height: size)
        .shadow(color: Color.jjAccent.opacity(0.18), radius: 24, y: 12)
        .accessibilityHidden(true)
    }
}
