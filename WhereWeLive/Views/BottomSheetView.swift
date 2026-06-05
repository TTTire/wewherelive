import SwiftUI

struct BottomSheetView: View {
    @ObservedObject var viewModel: HomeViewModel

    var body: some View {
        VStack(spacing: 16) {
            Capsule()
                .fill(Color.secondary.opacity(0.35))
                .frame(width: 42, height: 5)
                .padding(.top, 8)

            VStack(spacing: 10) {
                AddressField(
                    title: "我公司",
                    icon: "briefcase.fill",
                    text: $viewModel.mineAddress
                )

                AddressField(
                    title: "她公司",
                    icon: "heart.fill",
                    text: $viewModel.partnerAddress
                )
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("单程上限", systemImage: "timer")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppPalette.ink)

                    Spacer()

                    Text("\(viewModel.roundedMaxCommuteMinutes) 分钟")
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .foregroundStyle(AppPalette.mint)
                }

                Slider(value: $viewModel.maxCommuteMinutes, in: 30...90, step: 5)
                    .tint(AppPalette.mint)
            }

            Button {
                viewModel.recommend()
            } label: {
                HStack {
                    if viewModel.isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "map.fill")
                    }

                    Text(viewModel.isLoading ? "正在推荐" : "推荐住哪儿")
                }
            }
            .buttonStyle(SoftCapsuleButtonStyle())
            .disabled(!viewModel.canRecommend)
            .opacity(viewModel.canRecommend ? 1 : 0.58)

            RecommendationList(recommendations: viewModel.recommendations)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 18)
        .background(
            UnevenRoundedRectangle(
                topLeadingRadius: 18,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: 18,
                style: .continuous
            )
            .fill(.regularMaterial)
            .shadow(color: .black.opacity(0.16), radius: 18, x: 0, y: -8)
        )
    }
}

private struct AddressField: View {
    var title: String
    var icon: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            IconBadge(systemName: icon, color: title == "她公司" ? AppPalette.coral : AppPalette.mint)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                TextField("输入公司名称或地址", text: $text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.body)
                    .foregroundStyle(AppPalette.ink)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct RecommendationList: View {
    var recommendations: [Recommendation]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if recommendations.isEmpty {
                EmptyRecommendationView()
            } else {
                HStack {
                    Text("推荐区域")
                        .font(.headline)
                        .foregroundStyle(AppPalette.ink)

                    Spacer()

                    Text("优先看前 \(min(recommendations.count, 6)) 个")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 10) {
                        ForEach(recommendations.prefix(12)) { recommendation in
                            RecommendationRow(recommendation: recommendation)
                        }
                    }
                    .padding(.bottom, 2)
                }
                .frame(maxHeight: 240)
            }
        }
    }
}

private struct EmptyRecommendationView: View {
    var body: some View {
        HStack(spacing: 10) {
            IconBadge(systemName: "tram.fill", color: AppPalette.honey)

            Text("推荐结果会出现在这里")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

private struct RecommendationRow: View {
    var recommendation: Recommendation

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            IconBadge(
                systemName: recommendation.tag == .recommended ? "checkmark.seal.fill" : "circle.lefthalf.filled",
                color: recommendation.tag == .recommended ? AppPalette.mint : AppPalette.honey
            )

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(recommendation.station.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppPalette.ink)
                        .lineLimit(1)

                    Text(recommendation.tag.title)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(recommendation.tag == .recommended ? AppPalette.mint : AppPalette.honey)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill((recommendation.tag == .recommended ? AppPalette.mint : AppPalette.honey).opacity(0.14))
                        )

                    Spacer(minLength: 0)
                }

                HStack(spacing: 12) {
                    CommuteChip(label: "我", minutes: recommendation.mineMinutes)
                    CommuteChip(label: "她", minutes: recommendation.partnerMinutes)
                    CommuteChip(label: "差", minutes: recommendation.differenceMinutes)
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.76), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct CommuteChip: View {
    var label: String
    var minutes: Int

    var body: some View {
        HStack(spacing: 3) {
            Text(label)
            Text("\(minutes)")
                .monospacedDigit()
            Text("分")
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(.secondary)
    }
}
