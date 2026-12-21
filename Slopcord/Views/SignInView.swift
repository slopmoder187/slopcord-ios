import SlopcordKit
import SwiftUI

struct SignInView: View {
    @Environment(AppStore.self) private var store
    @State private var showServerConfig = false

    private let discordBlurple = Color(red: 0.345, green: 0.396, blue: 0.949)

    var body: some View {
        @Bindable var bindable = store
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Spacer(minLength: 28)

                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(discordBlurple.gradient)
                            .frame(width: 88, height: 88)
                        Image(systemName: "terminal.fill")
                            .font(.system(size: 38, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .accessibilityHidden(true)

                    VStack(spacing: 8) {
                        Text("Slopcord")
                            .font(.largeTitle.bold())
                        Text("Control your local AI agents, goals, and host vitals from iPhone and iPad.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    if let cfg = store.authConfig {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(cfg.oauthConfigured ? Color.green : Color.orange)
                                .frame(width: 10, height: 10)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(
                                    store.serverURL
                                        .replacingOccurrences(of: "https://", with: "")
                                        .replacingOccurrences(of: "http://", with: "")
                                )
                                .font(.subheadline.weight(.semibold))
                                Text(
                                    cfg.oauthConfigured
                                        ? "Discord SSO ready · v\(cfg.version)"
                                        : "Server reachable · Discord OAuth not yet configured"
                                )
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if cfg.oauthConfigured {
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundStyle(.green)
                            }
                        }
                        .padding(14)
                        .background(
                            .secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    if let error = store.authError {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Text(error)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(14)
                        .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    Button {
                        Task {
                            await store.signInWithDiscord()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            if store.signingIn {
                                ProgressView()
                                    .tint(.white)
                                Text("Continuing with Discord…")
                            } else {
                                Image(systemName: "person.badge.key.fill")
                                Text("Sign in with Discord")
                            }
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(discordBlurple, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .disabled(store.signingIn)
                    .sensoryFeedback(.impact, trigger: store.signingIn)

                    DisclosureGroup("Server URL", isExpanded: $showServerConfig) {
                        VStack(alignment: .trailing, spacing: 10) {
                            TextField("https://slopcord.freifick.net", text: $bindable.serverURL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .keyboardType(.URL)
                                .textFieldStyle(.roundedBorder)
                            Button("Test Connection") {
                                Task {
                                    await store.probeServer()
                                }
                            }
                            .font(.subheadline.weight(.medium))
                        }
                        .padding(.top, 8)
                    }
                    .padding(14)
                    .background(.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Text("Protected by Discord OAuth2 PKCE + allowlist.\nSession tokens are stored in iOS Keychain.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
