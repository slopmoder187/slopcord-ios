import Foundation

public struct PendingLogin: Sendable, Equatable {
    public let serverURL: String
    public let codeVerifier: String
    public let codeChallenge: String
    public let state: String

    public init(serverURL: String, codeVerifier: String, codeChallenge: String, state: String) {
        self.serverURL = serverURL
        self.codeVerifier = codeVerifier
        self.codeChallenge = codeChallenge
        self.state = state
    }
}

public enum AuthCallbackResult: Sendable, Equatable {
    case success(code: String)
    case failure(error: String, description: String)
}

public enum PKCEAuth {
    public static let callbackScheme = "slopcord"
    public static let callbackURI = "slopcord://auth/callback"
    public static let defaultServerURL = "https://slopcord.freifick.net"

    public static func randomURLSafe(byteCount: Int = 32) -> String {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        var rng = SystemRandomNumberGenerator()
        for i in 0..<byteCount {
            bytes[i] = UInt8.random(in: 0...255, using: &rng)
        }
        return base64URLEncode(Data(bytes))
    }

    public static func challengeS256(verifier: String) -> String {
        let digest = sha256(Array(verifier.utf8))
        return base64URLEncode(Data(digest))
    }

    public static func createPendingLogin(serverURL: String) -> PendingLogin {
        let normalized = normalizeServerURL(serverURL)
        let verifier = randomURLSafe(byteCount: 32)
        let challenge = challengeS256(verifier: verifier)
        let state = randomURLSafe(byteCount: 24)
        return PendingLogin(
            serverURL: normalized,
            codeVerifier: verifier,
            codeChallenge: challenge,
            state: state
        )
    }

    public static func buildAuthorizeURL(pending: PendingLogin) -> URL? {
        var components = URLComponents(string: "\(pending.serverURL)/api/v1/auth/discord/start")
        components?.queryItems = [
            URLQueryItem(name: "code_challenge", value: pending.codeChallenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "state", value: pending.state),
            URLQueryItem(name: "redirect_uri", value: callbackURI),
        ]
        return components?.url
    }

    public static func parseCallback(url: URL, expectedState: String) -> AuthCallbackResult {
        guard url.scheme == callbackScheme else {
            return .failure(error: "invalid_scheme", description: "Unexpected callback scheme")
        }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        var params: [String: String] = [:]
        for item in items {
            params[item.name] = item.value ?? ""
        }
        let returnedState = params["state"] ?? ""
        guard !returnedState.isEmpty && returnedState == expectedState else {
            return .failure(
                error: "state_mismatch",
                description: "Sign-in state mismatch; please try again"
            )
        }
        if let err = params["error"], !err.isEmpty {
            let desc = params["error_description"].flatMap { $0.isEmpty ? nil : $0 } ?? err
            return .failure(error: err, description: desc)
        }
        guard let code = params["code"], !code.isEmpty else {
            return .failure(error: "missing_code", description: "No authorization code returned")
        }
        return .success(code: code)
    }

    public static func normalizeServerURL(_ raw: String) -> String {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }
        if trimmed.isEmpty {
            return defaultServerURL
        }
        if trimmed.hasPrefix("https://") || trimmed.hasPrefix("http://") {
            return trimmed
        }
        return "https://\(trimmed)"
    }

    public static func base64URLEncode(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    /// Pure-Swift FIPS 180-4 SHA-256 so PKCE runs identically on iOS, macOS, and Linux.
    public static func sha256(_ message: [UInt8]) -> [UInt8] {
        let k: [UInt32] = [
            0x428a_2f98, 0x7137_4491, 0xb5c0_fbcf, 0xe9b5_dba5, 0x3956_c25b, 0x59f1_11f1, 0x923f_82a4, 0xab1c_5ed5,
            0xd807_aa98, 0x1283_5b01, 0x2431_85be, 0x550c_7dc3, 0x72be_5d74, 0x80de_b1fe, 0x9bdc_06a7, 0xc19b_f174,
            0xe49b_69c1, 0xefbe_4786, 0x0fc1_9dc6, 0x240c_a1cc, 0x2de9_2c6f, 0x4a74_84aa, 0x5cb0_a9dc, 0x76f9_88da,
            0x983e_5152, 0xa831_c66d, 0xb003_27c8, 0xbf59_7fc7, 0xc6e0_0bf3, 0xd5a7_9147, 0x06ca_6351, 0x1429_2967,
            0x27b7_0a85, 0x2e1b_2138, 0x4d2c_6dfc, 0x5338_0d13, 0x650a_7354, 0x766a_0abb, 0x81c2_c92e, 0x9272_2c85,
            0xa2bf_e8a1, 0xa81a_664b, 0xc24b_8b70, 0xc76c_51a3, 0xd192_e819, 0xd699_0624, 0xf40e_3585, 0x106a_a070,
            0x19a4_c116, 0x1e37_6c08, 0x2748_774c, 0x34b0_bcb5, 0x391c_0cb3, 0x4ed8_aa4a, 0x5b9c_ca4f, 0x682e_6ff3,
            0x748f_82ee, 0x78a5_636f, 0x84c8_7814, 0x8cc7_0208, 0x90be_fffa, 0xa450_6ceb, 0xbef9_a3f7, 0xc671_78f2,
        ]
        var h: [UInt32] = [
            0x6a09_e667, 0xbb67_ae85, 0x3c6e_f372, 0xa54f_f53a,
            0x510e_527f, 0x9b05_688c, 0x1f83_d9ab, 0x5be0_cd19,
        ]

        var padded = message
        let bitLength = UInt64(message.count) &* 8
        padded.append(0x80)
        while (padded.count % 64) != 56 {
            padded.append(0x00)
        }
        for shift in stride(from: 56, through: 0, by: -8) {
            padded.append(UInt8((bitLength >> shift) & 0xff))
        }

        var w = [UInt32](repeating: 0, count: 64)
        for chunkStart in stride(from: 0, to: padded.count, by: 64) {
            for i in 0..<16 {
                let offset = chunkStart + i * 4
                w[i] =
                    (UInt32(padded[offset]) << 24)
                    | (UInt32(padded[offset + 1]) << 16)
                    | (UInt32(padded[offset + 2]) << 8)
                    | UInt32(padded[offset + 3])
            }
            for i in 16..<64 {
                let s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3)
                let s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10)
                w[i] = w[i - 16] &+ s0 &+ w[i - 7] &+ s1
            }

            var a = h[0]
            var b = h[1]
            var c = h[2]
            var d = h[3]
            var e = h[4]
            var f = h[5]
            var g = h[6]
            var hh = h[7]

            for i in 0..<64 {
                let s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)
                let ch = (e & f) ^ ((~e) & g)
                let temp1 = hh &+ s1 &+ ch &+ k[i] &+ w[i]
                let s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)
                let maj = (a & b) ^ (a & c) ^ (b & c)
                let temp2 = s0 &+ maj

                hh = g
                g = f
                f = e
                e = d &+ temp1
                d = c
                c = b
                b = a
                a = temp1 &+ temp2
            }

            h[0] &+= a
            h[1] &+= b
            h[2] &+= c
            h[3] &+= d
            h[4] &+= e
            h[5] &+= f
            h[6] &+= g
            h[7] &+= hh
        }

        var out = [UInt8]()
        out.reserveCapacity(32)
        for word in h {
            out.append(UInt8((word >> 24) & 0xff))
            out.append(UInt8((word >> 16) & 0xff))
            out.append(UInt8((word >> 8) & 0xff))
            out.append(UInt8(word & 0xff))
        }
        return out
    }

    private static func rotr(_ x: UInt32, _ n: UInt32) -> UInt32 {
        (x >> n) | (x << (32 - n))
    }
}
