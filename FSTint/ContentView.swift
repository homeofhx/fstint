import AppKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var controller: TintController

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if controller.status == .permissionRequired {
                permissionLine
                Divider()
            } else {
                statusLine
                Divider()

                HStack(spacing: 22) {
                    Toggle("Activate FSTint", isOn: $controller.isEnabled)
                    Toggle("Launch at Login", isOn: $controller.launchAtLogin)
                }.toggleStyle(.checkbox)

                if controller.isEnabled {
                    Toggle("Crossfade transition when tinting", isOn: $controller.crossfadeEnabled).toggleStyle(.checkbox)
                    Toggle("Tint to a single color", isOn: $controller.singleColorEnabled).toggleStyle(.checkbox)
                    SamplingIntervalRow()
                }
            }

            Link(destination: URL(string: "https://github.com/homeofhx/fstint/releases/latest")!) {
                MenuEntryLabel(title: "Get the Latest Release")
            }.buttonStyle(.plain)

            Button {
                NSApp.terminate(nil)
            } label: {
                MenuEntryLabel(title: "Quit!", shortcut: "Command + Esc")
            }.buttonStyle(.plain).keyboardShortcut(.escape, modifiers: .command)
        }.padding(13).frame(width: 325)
    }

    @ViewBuilder
    private var statusLine: some View {
        switch controller.status {
        case .disabled:
            Text("FSTint is inactive")
        case .permissionRequired:
            EmptyView()
        case .noBuiltInDisplay:
            Text("FSTint can't find the built-in display")
        case .waiting:
            Text("FSTint is waiting for a full-screen application")
        case let .tinting(applicationName):
            Text("FSTint is tinting \(applicationName)").lineLimit(1)
        case .error:
            Text("FSTint couldn't sample the full-screen application")
        }
    }

    private var permissionLine: some View {
        HStack(spacing: 8) {
            Text("FSTint needs Screen Recording permission")
            Button("Grant") { controller.requestScreenRecordingPermission() }.buttonStyle(.borderedProminent)
        }.controlSize(.small)
    }

}

private struct SamplingIntervalRow: View {
    @EnvironmentObject private var controller: TintController
    @State private var intervalText = ""

    var body: some View {
        HStack {
            HStack {
                Text("Color sampling interval:")
                TextField("", text: $intervalText)
                    .frame(width: 40)
                    .multilineTextAlignment(.trailing)
                    .onSubmit(commitInterval)
                    .onChange(of: intervalText) { _, newValue in
                        let sanitizedValue = sanitized(newValue)
                        if sanitizedValue != newValue { intervalText = sanitizedValue }
                    }.accessibilityLabel("Color sampling interval in seconds")
                Text("s")
            }

            Spacer()

            Button("Reset") {
                controller.resetSamplingInterval()
                syncFromController()
            }
        }.controlSize(.regular).onAppear(perform: syncFromController)
    }

    private func commitInterval() {
        guard let interval = TimeInterval(intervalText), interval > 0, interval.isFinite else {
            syncFromController()
            return
        }

        controller.setSamplingInterval(interval)
        syncFromController()
    }

    private func syncFromController() {
        intervalText = String(controller.samplingInterval)
    }

    private func sanitized(_ value: String) -> String {
        var hasDecimalPoint = false

        return String(value.filter { character in
            if character >= "0" && character <= "9" { return true }
            if character == "." && !hasDecimalPoint {
                hasDecimalPoint = true
                return true
            }
            return false
        })
    }
}

private struct MenuEntryLabel: View {
    let title: String
    var shortcut: String? = nil

    @State private var isHovered = false

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            if let shortcut {
                Text(shortcut).foregroundStyle(isHovered ? Color.white.opacity(0.8) : Color(nsColor: .secondaryLabelColor))
            }
        }.padding(.horizontal, 8).padding(.vertical, 5).contentShape(Rectangle())
            .foregroundStyle(isHovered ? Color.white : Color.primary)
            .background(isHovered ? Color.accentColor : .clear, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            .frame(maxWidth: .infinity)
            .onHover { isHovered = $0 }
    }
}
