import Foundation
import SlopcordKit
import XCTest

final class SlopcordKitTests: XCTestCase {
    func testPKCEMatchesRFC7636AppendixB() {
        let verifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
        let expected = "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM"
        XCTAssertEqual(PKCEAuth.challengeS256(verifier: verifier), expected)
    }

    func testBuildAuthorizeURLContainsPKCEAndState() {
        let pending = PendingLogin(
            serverURL: "https://slopcord.freifick.net",
            codeVerifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk",
            codeChallenge: "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM",
            state: "state-123"
        )
        let url = PKCEAuth.buildAuthorizeURL(pending: pending)
        XCTAssertNotNil(url)
        let str = url?.absoluteString ?? ""
        XCTAssertTrue(str.hasPrefix("https://slopcord.freifick.net/api/v1/auth/discord/start?"))
        XCTAssertTrue(str.contains("code_challenge=E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM"))
        XCTAssertTrue(str.contains("code_challenge_method=S256"))
        XCTAssertTrue(str.contains("state=state-123"))
    }

    func testParseCallbackValidatesStateAndErrors() throws {
        let okURL = try XCTUnwrap(URL(string: "slopcord://auth/callback?code=ticket-42&state=abc"))
        XCTAssertEqual(PKCEAuth.parseCallback(url: okURL, expectedState: "abc"), .success(code: "ticket-42"))

        let badStateURL = try XCTUnwrap(URL(string: "slopcord://auth/callback?code=ticket-42&state=wrong"))
        XCTAssertEqual(
            PKCEAuth.parseCallback(url: badStateURL, expectedState: "abc"),
            .failure(error: "state_mismatch", description: "Sign-in state mismatch; please try again")
        )

        let forbiddenURL = try XCTUnwrap(
            URL(string: "slopcord://auth/callback?error=forbidden&error_description=Not%20allowlisted&state=abc")
        )
        XCTAssertEqual(
            PKCEAuth.parseCallback(url: forbiddenURL, expectedState: "abc"),
            .failure(error: "forbidden", description: "Not allowlisted")
        )
    }

    func testDecodesSlopcordAPIPayloads() throws {
        let raw = Data(
            """
            {
              "session": {
                "id": "sess-100",
                "title": "Ship API",
                "agent": "agy",
                "model": "gemini-neon",
                "effort": "high",
                "project": "slopcord-rust",
                "workingDir": "/home/slop/src/slopcord-rust",
                "lastPrompt": "Add Discord SSO",
                "lastUser": "emily",
                "updatedAt": 1797000000000,
                "status": "running",
                "busy": true,
                "queueLength": 0
              },
              "activeJobDetail": {
                "id": 9,
                "agent": "agy",
                "model": "gemini-neon",
                "project": "slopcord-rust",
                "status": "running",
                "startTime": 1797000000000,
                "durationSeconds": 42,
                "live": true,
                "canSteer": true,
                "steps": ["Reading Cargo.toml"],
                "tools": [{"id": "t1", "name": "read_file", "summary": "Cargo.toml", "status": "Returned"}],
                "subagents": [],
                "texts": ["Working on it"],
                "thinking": ["Checking routes"],
                "answer": "",
                "usage": {"input": 1000, "output": 500, "cacheRead": 500, "cacheWrite": 0, "reasoning": 120}
              },
              "queue": [],
              "history": [
                {"agent": "agy", "user": "emily", "prompt": "Hello", "answer": "Hi!", "at": 1797000000000}
              ]
            }
            """.utf8
        )
        let detail = try JSONDecoder().decode(SessionDetail.self, from: raw)
        XCTAssertEqual(detail.session.title, "Ship API")
        XCTAssertEqual(detail.activeJobDetail?.usage.total, 2000)
        XCTAssertEqual(detail.history.count, 1)
    }

    func testSSEParserParsesJobEventsOnly() {
        let ev = SSEParser.parseEventBlock([
            "event: job_event",
            #"data: {"kind":"step","jobId":3,"sessionId":"s1","agent":"claude","text":"cargo test","at":123}"#,
        ])
        XCTAssertEqual(ev?.kind, "step")
        XCTAssertEqual(ev?.text, "cargo test")

        let connected = SSEParser.parseEventBlock([
            "event: connected",
            #"data: {"version":"0.2.0","at":123}"#,
        ])
        XCTAssertNil(connected)
    }

    func testFormatters() {
        XCTAssertEqual(SlopcordFormat.tokens(999), "999")
        XCTAssertEqual(SlopcordFormat.tokens(1500), "1.5k")
        XCTAssertEqual(SlopcordFormat.bytes(1_500_000_000), "1.5 GB")
        XCTAssertEqual(SlopcordFormat.rate(150_000.0), "1.2 Mbit/s")
        XCTAssertEqual(SlopcordFormat.duration(125), "2m 5s")
        XCTAssertEqual(SlopcordFormat.agentName("agy"), "Antigravity")
    }

    func testDecodesVoiceTranscribeResponse() throws {
        let raw = Data(#"{"transcript":"deploy slopcord","sttAvailable":true,"engine":"local whisper-cli"}"#.utf8)
        let res = try JSONDecoder().decode(TranscribeResponse.self, from: raw)
        XCTAssertEqual(res.transcript, "deploy slopcord")
        XCTAssertTrue(res.sttAvailable)
    }

    #if DEBUG
        func testDemoFixturesPopulateValidInterfaceData() {
            let nowMs: Int64 = 1_797_000_000_000
            let demo = DemoFixtures.make(nowMs: nowMs)
            XCTAssertEqual(demo.sessions.count, 4)
            XCTAssertEqual(SlopcordFormat.relativeTime(demo.sessions[0].updatedAt, nowMs: nowMs), "just now")
            XCTAssertEqual(demo.activeDetail.history.count, 1)
            XCTAssertNotNil(demo.status.system)
            XCTAssertEqual(demo.stats.daily.count, 14)
            XCTAssertEqual(demo.tasks.count, 2)
        }
    #endif
}
