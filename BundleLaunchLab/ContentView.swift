import SwiftUI

private struct LaunchLog: Identifiable {
    let id = UUID()
    let date = Date()
    let bundleID: String
    let accepted: Bool
    let detail: String
}

private struct LaunchPreset: Identifiable {
    let name: String
    let bundleID: String
    var id: String { bundleID }
}

struct ContentView: View {
    @State private var bundleID = "com.apple.Preferences"
    @State private var logs: [LaunchLog] = []
    @State private var isLaunching = false
    @FocusState private var fieldFocused: Bool

    private let presets: [LaunchPreset] = [
        LaunchPreset(name: "Settings", bundleID: "com.apple.Preferences"),
        LaunchPreset(name: "PurpleBuddy", bundleID: "com.apple.purplebuddy"),
        LaunchPreset(name: "Setup", bundleID: "com.apple.SetupAssistant")
    ]

    var body: some View {
        ZStack {
            Color(red: 0.045, green: 0.055, blue: 0.075).ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    inputSection
                    launchButton
                    explanationCard
                    historySection
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 36)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.up.right.square")
                    .font(.system(size: 12, weight: .bold))
                Text("PRIVATE LAUNCHSERVICES")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.25)
            }
            .foregroundStyle(Color.cyan.opacity(0.9))

            Text("Bundle Launch Lab")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text("Try to open an installed app directly by its bundle identifier — without creating a WebClip.")
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.62))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var inputSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TARGET BUNDLE ID")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(1.1)
                .foregroundStyle(.white.opacity(0.55))

            HStack(spacing: 10) {
                Image(systemName: "app.dashed")
                    .foregroundStyle(.white.opacity(0.45))
                TextField("com.apple.purplebuddy", text: $bundleID)
                    .font(.system(size: 15, weight: .medium, design: .monospaced))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.asciiCapable)
                    .submitLabel(.go)
                    .focused($fieldFocused)
                    .onSubmit { runLaunch() }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 16)
            .background(Color.white.opacity(0.07))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            }

            HStack(spacing: 8) {
                ForEach(presets) { item in
                    Button {
                        bundleID = item.bundleID
                        fieldFocused = false
                    } label: {
                        Text(item.name)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.82))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.07))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var launchButton: some View {
        Button {
            runLaunch()
        } label: {
            HStack(spacing: 10) {
                if isLaunching {
                    ProgressView().tint(.black)
                } else {
                    Image(systemName: "arrow.up.forward.app.fill")
                        .font(.system(size: 16, weight: .bold))
                }
                Text("Attempt Launch")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
            }
            .foregroundStyle(Color.black.opacity(0.9))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(Color.cyan)
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isLaunching)
    }

    private var explanationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("What this prototype does", systemImage: "info.circle")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)

            Text("It first sends a private FrontBoard Services launch request, then falls back to LaunchServices only when the FrontBoard entry point is unavailable. It does not create a WebClip or install a profile.")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.65))
                .fixedSize(horizontal: false, vertical: true)

            Text("This is not the same context as tapping a WebClip icon on the Home Screen: that action is handled by SpringBoard. A request originating from this app may still be rejected by iOS security checks, especially for protected system apps.")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.65))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("ATTEMPT LOG")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(.white.opacity(0.55))
                Spacer()
                if !logs.isEmpty {
                    Button("Clear") { logs.removeAll() }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.cyan)
                }
            }

            if logs.isEmpty {
                Text("No attempts yet.")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.38))
                    .padding(.vertical, 8)
            } else {
                ForEach(logs) { log in
                    HStack(alignment: .top, spacing: 11) {
                        Image(systemName: log.accepted ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(log.accepted ? .green : .orange)
                            .padding(.top, 2)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(log.bundleID)
                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white)
                                .textSelection(.enabled)
                            Text(log.detail)
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.62))
                            Text(log.date.formatted(date: .omitted, time: .standard))
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.35))
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .background(Color.white.opacity(0.045))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }

    private func runLaunch() {
        fieldFocused = false
        let target = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !target.isEmpty else {
            logs.insert(LaunchLog(bundleID: "(empty)", accepted: false, detail: "Enter a bundle identifier."), at: 0)
            return
        }

        isLaunching = true
        BundleLaunchService.open(bundleIdentifier: target) { outcome in
            logs.insert(
                LaunchLog(bundleID: target, accepted: outcome.accepted, detail: outcome.message),
                at: 0
            )
            if logs.count > 12 { logs = Array(logs.prefix(12)) }
            isLaunching = false
        }
    }
}
