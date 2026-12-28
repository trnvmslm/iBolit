import SwiftUI

struct AIChatView: View {
    @StateObject var viewModel: AIChatViewModel

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("iBolit AI").font(.largeTitle1)
                            Text("AI Health Assistant").foregroundStyle(Theme.textSecondary)
                            HStack {
                                Label("AI · Not a clinician", systemImage: "sparkles").font(.caption1).foregroundStyle(Theme.primary)
                                    .padding(.horizontal, 10).padding(.vertical, 6).background(Theme.mint, in: Capsule())
                                Spacer()
                                Text("Today").font(.caption1).foregroundStyle(Theme.textSecondary)
                            }
                        }
                        ForEach(viewModel.messages) { m in
                            bubble(m).id(m.id)
                            if !m.isUser, let result = m.result { resultView(result) }
                        }
                        if viewModel.isSending || viewModel.isStarting { ProgressView().padding(.leading) }
                        warning
                        disclaimer
                    }
                    .padding(16)
                }
                .onChange(of: viewModel.messages.count) { _ in
                    if let last = viewModel.messages.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                }
            }
            composer
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Image(systemName: "ellipsis").foregroundStyle(Theme.primary) } }
        .toolbar(.hidden, for: .tabBar)
        .task { await viewModel.start() }
    }

    private func bubble(_ m: ChatMessage) -> some View {
        VStack(alignment: m.isUser ? .trailing : .leading, spacing: 4) {
            Text("\(m.author) · \(m.timeLabel)").font(.caption1).foregroundStyle(Theme.textSecondary)
            Text(m.text).font(.system(size: 16))
                .foregroundStyle(m.isUser ? .white : Theme.textPrimary)
                .padding(14)
                .background(m.isUser ? Theme.primary : .white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .frame(maxWidth: .infinity, alignment: m.isUser ? .trailing : .leading)
    }

    /// Three cases (IOS_GUIDE §8): emergency → call button; specialty advice → card; otherwise text only.
    @ViewBuilder
    private func resultView(_ r: AIResult) -> some View {
        if r.isEmergency {
            let action = r.suggestedActions?.first { $0.type == "call_emergency" }
            PrimaryButton(title: action?.label ?? "Call Emergency \(AppConfig.emergencyNumber)", systemImage: "phone.fill", fill: Theme.emergency) {
                viewModel.callEmergency(action)
            }
        } else if let specialty = r.recommendedSpecialty {
            recommendation(r, specialty)
        }
    }

    private func recommendation(_ r: AIResult, _ specialty: SpecialtyRef) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(r.headline ?? "A \(specialty.name.lowercased()) may help", systemImage: "brain.head.profile").font(.cardTitle)
            if let blurb = specialty.blurb {
                Text(blurb).font(.bodySecondary).foregroundStyle(Theme.textSecondary)
            }
            ForEach(r.suggestedDoctors ?? []) { d in
                Button { viewModel.openDoctor(d) } label: {
                    HStack {
                        Text(d.displayName).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                        Spacer()
                        if let rating = d.rating { Label(String(format: "%.1f", rating), systemImage: "star.fill").font(.caption1) }
                    }
                    .padding(12).background(.white, in: RoundedRectangle(cornerRadius: 12))
                }.buttonStyle(.plain)
            }
            PrimaryButton(title: "See recommended specialists", systemImage: "arrow.right") { viewModel.seeSpecialists(specialty) }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.mint, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var warning: some View {
        Button { viewModel.callEmergency() } label: {
            Label(viewModel.redFlagWarning, systemImage: "exclamationmark.triangle")
                .font(.bodySecondary).foregroundStyle(Theme.emergency).multilineTextAlignment(.leading)
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.emergencyTint, in: RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(.plain)
    }

    private var disclaimer: some View {
        Label(viewModel.disclaimer, systemImage: "checkmark.shield")
            .font(.bodySecondary).foregroundStyle(Theme.primaryDark)
            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.mint, in: RoundedRectangle(cornerRadius: 16))
    }

    private var composer: some View {
        HStack(spacing: 10) {
            Image(systemName: "plus").foregroundStyle(Theme.primary)
            TextField("Tell me more…", text: $viewModel.input, axis: .vertical).lineLimit(1...4)
            Image(systemName: "mic").foregroundStyle(Theme.primary)
            Button { Task { await viewModel.send() } } label: {
                Image(systemName: "arrow.up").foregroundStyle(.white).frame(width: 34, height: 34)
                    .background(Theme.primary, in: RoundedRectangle(cornerRadius: 10))
            }.disabled(!viewModel.canSend)
        }
        .padding(12).background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 16).padding(.vertical, 8)
    }
}
