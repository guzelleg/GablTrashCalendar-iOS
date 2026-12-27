import SwiftUI

struct SplashView: View {
    let strings: AppStrings

    @Environment(\.colorScheme) private var colorScheme
    @State private var appeared = false

    var body: some View {
        let palette = GablPalette.forScheme(colorScheme)

        ZStack {
            palette.background.ignoresSafeArea()

            VStack(spacing: 0) {
                Image("TrashBinLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 168, height: 168)
                    .scaleEffect(appeared ? 1.0 : 0.90)

                Spacer().frame(height: 22)

                Text(strings.appName)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(palette.onBackground)
                    .multilineTextAlignment(.center)

                Spacer().frame(height: 6)

                Text(strings.unofficialShort)
                    .font(.system(size: 14))
                    .foregroundStyle(palette.onSurfaceVariant)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)
            .opacity(appeared ? 1.0 : 0.0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.45)) {
                appeared = true
            }
        }
    }
}
