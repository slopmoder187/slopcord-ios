import SlopcordKit
import SwiftUI

struct SignInView: View {
    @Environment(AppStore.self) private var store
    @State private var showServerConfig = false

    private let discordBlurple = Color(red: 0.345, green: 0.396, blue: 0.949)

    private var serverHost: String {
        store.serverURL
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
    }

    var body: some View {
        @Bindable var bindable = store
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 14) {
                Text("Slopcord")
                    .font(.title.weight(.semibold))

                Text(serverHost)
                    .font(.footnote.monospaced())
                    .foregroundStyle(.secondary)

                if let error = store.authError {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.top, 2)
                }

                if let code = store.dmChallengeCode {
                    VStack(spacing: 12) {
                        Text("Approve the sign-in DM from Slopcord in Discord.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        Text(code)
                            .font(.system(size: 30, weight: .semibold, design: .monospaced))
                            .tracking(6)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(
                                Color(.secondarySystemBackground),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )

                        Button("Cancel") {
                            store.cancelDmSignIn()
                        }
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.top, 6)
                } else {
                    TextField("Discord username", text: $bindable.discordUsername)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                        .frame(height: 44)
                        .background(
                            Color(.secondarySystemBackground),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                        .padding(.top, 6)

                    Button {
                        Task {
                            await store.startDmSignIn()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if store.signingIn {
                                ProgressView()
                                    .tint(.white)
                                Text("Sending DM…")
                            } else {
                                Text("Continue with Discord")
                            }
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(discordBlurple, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .disabled(
                        store.signingIn || store.discordUsername.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    )

                    Button(showServerConfig ? "Hide server settings" : "Change server") {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            showServerConfig.toggle()
                        }
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)

                    if showServerConfig {
                        VStack(spacing: 8) {
                            TextField("https://slopcord.freifick.net", text: $bindable.serverURL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .keyboardType(.URL)
                                .textFieldStyle(.roundedBorder)
                                .font(.subheadline.monospaced())
                            Button("Check connection") {
                                Task {
                                    await store.probeServer()
                                }
                            }
                            .font(.footnote.weight(.medium))
                        }
                        .padding(.top, 6)
                    }
                }
            }
            .frame(maxWidth: 320)
            .padding(.horizontal, 28)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
