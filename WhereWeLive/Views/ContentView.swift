import SwiftUI

struct ContentView: View {
    @StateObject var viewModel: HomeViewModel

    var body: some View {
        ZStack(alignment: .bottom) {
            AppMapView(
                mineWorkplace: viewModel.mineWorkplace,
                partnerWorkplace: viewModel.partnerWorkplace,
                recommendations: viewModel.recommendations
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    StatusPill(message: viewModel.statusMessage, progressText: viewModel.progressText)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                Spacer()

                BottomSheetView(viewModel: viewModel)
            }
        }
        .background(AppPalette.cloud)
        .onChange(of: viewModel.mineAddress) { _, _ in viewModel.saveCurrentState() }
        .onChange(of: viewModel.partnerAddress) { _, _ in viewModel.saveCurrentState() }
        .onChange(of: viewModel.maxCommuteMinutes) { _, _ in viewModel.saveCurrentState() }
    }
}

private struct StatusPill: View {
    var message: String
    var progressText: String?

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkle.magnifyingglass")
                .foregroundStyle(AppPalette.coral)

            Text(progressText.map { "\(message) \($0)" } ?? message)
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppPalette.ink)
                .lineLimit(2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
