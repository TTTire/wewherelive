import SwiftUI

enum AppPalette {
    static let coral = Color(red: 0.92, green: 0.34, blue: 0.31)
    static let mint = Color(red: 0.21, green: 0.56, blue: 0.48)
    static let ink = Color(red: 0.13, green: 0.15, blue: 0.18)
    static let cloud = Color(red: 0.97, green: 0.98, blue: 0.97)
    static let honey = Color(red: 0.96, green: 0.71, blue: 0.32)
}

struct SoftCapsuleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(AppPalette.coral.opacity(configuration.isPressed ? 0.78 : 1))
            )
    }
}

struct IconBadge: View {
    var systemName: String
    var color: Color

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 28, height: 28)
            .background(color.opacity(0.14), in: Circle())
    }
}

