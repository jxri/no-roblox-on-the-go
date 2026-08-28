import SwiftUI
struct MenuContent: View {
    @ObservedObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Divider()
            toggleRow
            if model.isBusy { busyRow }
            if let error = model.errorMessage { errorRow(error) }
            Divider()
            statsSection
            Divider()
            footer
        }
        .padding(14)
        .frame(width: 300)
    }
    private var header: some View {
        HStack(spacing: 9) {
            Image(systemName: model.isBlocking ? "nosign" : "circle")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(model.isBlocking ? .red : .secondary)
            VStack(alignment: .leading, spacing: 1) {
                Text("no roblox on the go")
                    .font(.headline)
                Text(model.isBlocking ? "Roblox is blocked" : "Roblox is allowed")
                    .font(.subheadline)
                    .foregroundStyle(model.isBlocking ? .green : .secondary)
            }
        }
    }
    private var toggleRow: some View {
        Toggle(isOn: Binding(get: { model.isBlocking }, set: { _ in model.toggle() })) {
            Text(model.isBlocking ? "Blocking Roblox" : "Block Roblox")
        }
        .toggleStyle(.switch)
        .disabled(model.isBusy)
    }
    private var busyRow: some View {
        HStack(spacing: 6) {
            ProgressView().controlSize(.small)
            Text("Waiting for administrator authorization…")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
    private func errorRow(_ text: String) -> some View {
        Text(text)
            .font(.caption).foregroundStyle(.red)
            .fixedSize(horizontal: false, vertical: true)
    }
    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                statCard(title: "This session", value: model.sessionBlocked)
                statCard(title: "All time", value: model.totalBlocked)
            }
            if let top = model.topDomain, top.count > 0 {
                statLine("Most blocked", "\(top.domain) (\(top.count.formatted()))")
            }
            if let since = model.trackingSince {
                statLine("Protecting since", Self.dateFormatter.string(from: since))
            }
            if let last = model.lastBlocked {
                statLine("Last blocked", last, mono: true)
            }
        }
    }
    private func statCard(title: String, value: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value.formatted())
                .font(.system(.title2, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
            Text(title)
                .font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8).padding(.horizontal, 10)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
    }
    private func statLine(_ label: String, _ value: String, mono: Bool = false) -> some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value)
                .font(mono ? .caption.monospaced() : .caption)
                .lineLimit(1).truncationMode(.middle)
        }
    }
    private var footer: some View {
        HStack {
            OpenSettingsButton()
                .controlSize(.small)
            Spacer()
            Button("Quit") { NSApplication.shared.terminate(nil) }
                .controlSize(.small)
        }
    }
    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }()
}