import SwiftUI
import NoRobloxCore
struct OpenSettingsButton: View {
    var body: some View {
        Button("Settings…") {
            SettingsWindowController.shared.show()
        }
    }
}
private struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .sidebar
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = material
        v.blendingMode = .behindWindow
        v.state = .active
        return v
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) { nsView.material = material }
}
struct IconTile: View {
    let systemImage: String
    let color: Color
    var size: CGFloat = 20
    var corner: CGFloat = 5
    var fontSize: CGFloat = 12
    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: fontSize, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: [color, color.opacity(0.72)],
                               startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: corner)
            )
    }
}
private struct PaneHeader: View {
    let title: String
    let systemImage: String
    let color: Color
    var body: some View {
        HStack(spacing: 11) {
            IconTile(systemImage: systemImage, color: color, size: 30, corner: 7, fontSize: 15)
            Text(title).font(.title2.weight(.semibold))
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .padding(.bottom, 8)
    }
}
struct PaneScaffold<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PaneHeader(title: title, systemImage: icon, color: color)
            Form { content }
                .formStyle(.grouped)
                .scrollContentBackground(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
private enum Pane: Hashable, CaseIterable { case general, autoBlock, statistics, about }
private struct SidebarItem: View {
    let pane: Pane
    let title: String
    let icon: String
    let color: Color
    @Binding var selection: Pane
    private var isSelected: Bool { selection == pane }
    var body: some View {
        Button {
            selection = pane
        } label: {
            HStack(spacing: 9) {
                IconTile(systemImage: icon, color: color)
                Text(title)
                    .foregroundStyle(isSelected ? .white : .primary)
                Spacer(minLength: 0)
            }
            .padding(.vertical, 5)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: 7)
                    .fill(isSelected ? Color.accentColor : .clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
private struct SidebarLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption).fontWeight(.semibold)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .padding(.top, 14)
            .padding(.bottom, 3)
    }
}
struct SettingsRootView: View {
    @State private var selection: Pane = .general
    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            detail
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
    }
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 2) {
            Color.clear.frame(height: 50)
            SidebarItem(pane: .general, title: "General", icon: "gearshape.fill", color: .gray, selection: $selection)
            SidebarLabel(text: "Blocking")
            SidebarItem(pane: .autoBlock, title: "Auto-Block", icon: "wifi", color: .blue, selection: $selection)
            SidebarItem(pane: .statistics, title: "Statistics", icon: "chart.bar.fill", color: .orange, selection: $selection)
            SidebarLabel(text: "App")
            SidebarItem(pane: .about, title: "About", icon: "info.circle.fill", color: .teal, selection: $selection)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .frame(width: 216, alignment: .leading)
        .frame(maxHeight: .infinity)
        .background(VisualEffectView(material: .sidebar))
    }
    @ViewBuilder
    private var detail: some View {
        switch selection {
        case .general: GeneralPane()
        case .autoBlock: AutoBlockPane()
        case .statistics: StatisticsPane()
        case .about: AboutPane()
        }
    }
}
struct GeneralPane: View {
    @State private var launchAtLogin = LoginItem.isEnabled
    var body: some View {
        PaneScaffold(title: "General", icon: "gearshape.fill", color: .gray) {
            Section {
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { LoginItem.setEnabled($0) }
            } footer: {
                Text("Start \(AppInfo.displayName) automatically when you log in.")
            }
            Section("What gets blocked") {
                ForEach(RobloxDomains.all, id: \.self) { domain in
                    HStack {
                        Image(systemName: "nosign").foregroundStyle(.red)
                        Text(domain).monospaced()
                        Spacer()
                        Text("+ all subdomains").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .onAppear { launchAtLogin = LoginItem.isEnabled }
    }
}
struct AutoBlockPane: View {
    @State private var status: HelperStatus?
    @State private var busy = false
    @State private var error: String?
    private var policy: AutoBlockPolicy { status?.policy ?? .manual }
    var body: some View {
        PaneScaffold(title: "Auto-Block", icon: "wifi", color: .blue) {
            Section {
                Picker("When to block", selection: policyBinding) {
                    ForEach(AutoBlockPolicy.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.radioGroup)
                .disabled(status == nil || busy)
            } footer: {
                Text(policy.detail)
            }
            Section("Current network") { currentNetworkRow }
            if let trusted = status?.trusted, !trusted.isEmpty {
                Section("Trusted networks") {
                    ForEach(trusted, id: \.self) { id in
                        HStack {
                            Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
                            Text(NetworkInfo.shortLabel(for: id)).monospaced()
                            Spacer()
                            Button(role: .destructive) { remove(id) } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
            }
            if let error {
                Section {
                    Text(error).font(.callout).foregroundStyle(.red)
                }
            }
        }
        .task {
            await refresh()
            if status?.currentNetworkID == nil {
                try? await Task.sleep(nanoseconds: 2_200_000_000)
                await refresh()
            }
        }
    }
    @ViewBuilder
    private var currentNetworkRow: some View {
        HStack {
            Image(systemName: "wifi").foregroundStyle(.secondary)
            if let net = status?.currentNetworkID {
                Text(NetworkInfo.shortLabel(for: net)).monospaced()
                Spacer()
                if status?.currentTrusted == true {
                    Label("Trusted", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
                } else {
                    Button("Trust this network") { trust() }.disabled(busy)
                }
            } else {
                Text("Not connected").foregroundStyle(.secondary)
                Spacer()
            }
        }
    }
    private var policyBinding: Binding<AutoBlockPolicy> {
        Binding(
            get: { policy },
            set: { newValue in
                Task {
                    busy = true; error = nil
                    do { try await Helper.shared.setPolicy(newValue); await refresh() }
                    catch { self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription }
                    busy = false
                }
            }
        )
    }
    private func refresh() async {
        do { status = try await Helper.shared.getStatus(); error = nil }
        catch { self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription }
    }
    private func trust() {
        Task {
            busy = true; error = nil
            do { try await Helper.shared.trustCurrentNetwork(); await refresh() }
            catch { self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription }
            busy = false
        }
    }
    private func remove(_ id: String) {
        Task {
            busy = true; error = nil
            do { try await Helper.shared.removeTrustedNetwork(id); await refresh() }
            catch { self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription }
            busy = false
        }
    }
}
struct StatisticsPane: View {
    @EnvironmentObject var model: AppModel
    @State private var confirmReset = false
    var body: some View {
        PaneScaffold(title: "Statistics", icon: "chart.bar.fill", color: .orange) {
            Section {
                statRow("All-time blocked", model.totalBlocked.formatted())
                if let top = model.topDomain, top.count > 0 {
                    statRow("Most blocked", "\(top.domain) (\(top.count.formatted()))")
                }
                if let since = model.trackingSince {
                    statRow("Tracking since", since.formatted(date: .abbreviated, time: .omitted))
                }
            }
            Section("This session") {
                statRow("Blocked", model.sessionBlocked.formatted())
                if let last = model.lastBlocked {
                    statRow("Last blocked", last)
                }
            }
            Section {
                Button("Reset Statistics…", role: .destructive) { confirmReset = true }
                    .disabled(model.totalBlocked == 0 && model.sessionBlocked == 0)
            }
        }
        .confirmationDialog("Reset all statistics?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset", role: .destructive) { model.resetStats() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This clears the all-time and session counts. It can't be undone.")
        }
    }
    private func statRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer(minLength: 8)
            Text(value).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
        }
    }
}
struct AboutPane: View {
    var body: some View {
        PaneScaffold(title: "About", icon: "info.circle.fill", color: .teal) {
            Section {
                HStack(spacing: 14) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 64, height: 64)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(AppInfo.displayName).font(.title2.weight(.semibold))
                        Text("Version \(AppInfo.version)").font(.subheadline).foregroundStyle(.secondary)
                        Text("Blocks all Roblox domains, system-wide.").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.vertical, 4)
            }
            Section {
                linkButton("View Source on GitHub", "chevron.left.forwardslash.chevron.right", AppInfo.repoURL)
                linkButton("Report a Bug", "ladybug", AppInfo.issuesURL)
                linkButton("Check for Updates", "arrow.down.circle", AppInfo.releasesURL)
            }
            Section {
                Text("Free & open source under the MIT License.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
    private func linkButton(_ title: String, _ icon: String, _ url: URL) -> some View {
        Button {
            NSWorkspace.shared.open(url)
        } label: {
            HStack {
                Label(title, systemImage: icon)
                Spacer()
                Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}