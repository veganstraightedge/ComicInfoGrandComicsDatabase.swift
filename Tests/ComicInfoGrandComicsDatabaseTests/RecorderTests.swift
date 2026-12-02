import ComicInfo
import Foundation
import Testing

@testable import ComicInfoGrandComicsDatabase

/// Keeps each response it's handed in a folder: its URL in `<n>.url` and its body in `<n>.json`,
/// numbered in the order they came.
///
/// The GCD's requests are made one at a time, so no two are given the same number.
private struct FolderRecorder: ComicInfo.ResponseRecorder {
  let folder = FileManager.default.temporaryDirectory.appending(path: "GCDRecorderTests-\(UUID().uuidString)")

  init() throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
  }

  func record(url: URL, body: Data) throws {
    let number = try FileManager.default.contentsOfDirectory(atPath: folder.path).count / 2 + 1
    try url.absoluteString.write(to: folder.appending(path: "\(number).url"), atomically: true, encoding: .utf8)
    try body.write(to: folder.appending(path: "\(number).json"))
  }

  /// Each kept response's URL, in order.
  func urls() throws -> [String] {
    let count = try FileManager.default.contentsOfDirectory(atPath: folder.path).count / 2
    return try (0..<count).map { index in
      try String(contentsOf: folder.appending(path: "\(index + 1).url"), encoding: .utf8)
    }
  }

  /// The body kept `number`th.
  func body(_ number: Int) throws -> Data {
    try Data(contentsOf: folder.appending(path: "\(number).json"))
  }
}

struct RecorderTests {
  private let issue = ComicInfo.Issue(number: "1", series: "Saga", year: 2012)

  private func source(
    userAgent: String = FixtureURLProtocol.userAgent, recorder: FolderRecorder
  )
    -> GrandComicsDatabase
  {
    GrandComicsDatabase(userAgent: userAgent, session: FixtureURLProtocol.session, recorder: recorder)
  }

  @Test func testEachResponseIsHandedToTheRecorderWithItsURL() async throws {
    let recorder = try FolderRecorder()
    let grandComicsDatabase = source(recorder: recorder)

    let match = try #require(try await grandComicsDatabase.matches(for: issue).first)
    _ = try await grandComicsDatabase.issue(for: match)

    #expect(
      try recorder.urls() == [
        "https://www.comics.org/api/series/name/Saga/issue/1/year/2012/?format=json",
        "https://www.comics.org/api/issue/911609/?format=json",
      ])
  }

  @Test func testTheBodyIsHandedOverAsTheGCDSentIt() async throws {
    let recorder = try FolderRecorder()
    let grandComicsDatabase = source(recorder: recorder)
    let match = try #require(try await grandComicsDatabase.matches(for: issue).first)
    _ = try await grandComicsDatabase.issue(for: match)

    let fixture = try #require(
      Bundle.module.url(forResource: "issue_911609", withExtension: "json", subdirectory: "Fixtures"))
    #expect(try recorder.body(2) == Data(contentsOf: fixture))
  }

  @Test func testARefusedRequestIsNotHandedOver() async throws {
    let recorder = try FolderRecorder()

    await #expect(throws: GrandComicsDatabaseError.httpStatus(403)) {
      try await source(userAgent: "", recorder: recorder).matches(for: issue)
    }
    #expect(try recorder.urls().isEmpty)
  }
}
