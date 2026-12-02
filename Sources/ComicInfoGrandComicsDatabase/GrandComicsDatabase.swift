//
// GrandComicsDatabase.swift
// ComicInfoGrandComicsDatabase
//

import ComicInfo
import Foundation

/// Looks up comic details in the [Grand Comics Database](https://www.comics.org/).
///
/// ```swift
/// let grandComicsDatabase = GrandComicsDatabase(userAgent: "MyApp/1.0")
/// let matches = try await grandComicsDatabase.matches(for: issue)
/// let found = try await grandComicsDatabase.issue(for: matches[0])
/// let updated = issue.fillingBlanks(from: found)
/// ```
///
/// The GCD's data is licensed CC BY-SA 4.0: whatever shows it credits and links to the GCD.
/// Its API needs no key.
public struct GrandComicsDatabase: ComicInfo.MetadataSource {
  public let name = "Grand Comics Database"
  public let homeURL = URL(string: "https://www.comics.org/")!

  private let client: Client

  /// - Parameters:
  ///   - userAgent: Names the app, such as "MyApp/1.0".
  ///   - session: The URL session requests are made with.
  ///   - recorder: Handed each response the GCD answers with, as the GCD sent it, such as to keep
  ///     it on disk. Refused requests aren't handed to it.
  public init(
    userAgent: String, session: URLSession = .shared, recorder: (any ComicInfo.ResponseRecorder)? = nil
  ) {
    client = Client(userAgent: userAgent, session: session, recorder: recorder)
  }

  /// A sentence asking for a series, a number and a year when any is blank.
  ///
  /// The GCD matches series names by substring and lists them alphabetically, so without the year
  /// the series wanted is rarely among the results.
  public func missingDetails(for issue: ComicInfo.Issue) -> String? {
    guard Self.isBlank(issue.series) || Self.isBlank(issue.number) || issue.year == nil else { return nil }
    return "The Grand Comics Database needs a Series, a Number and a Year to search for."
  }

  /// The issues with the issue's number in every series from its year whose name contains its series.
  ///
  /// The GCD writes no cover date in its search results, only a publication date such as
  /// "March 2012", so matches are ranked by series name alone.
  public func matches(for issue: ComicInfo.Issue) async throws -> [ComicInfo.Match] {
    let found = try await client.findIssues(series: issue.series ?? "", number: issue.number ?? "", year: issue.year ?? 0)
    return found.compactMap(Self.match).ranked(for: issue)
  }

  /// The issue in a response the GCD answered with for one issue, `issue/<id>/`, such as one a
  /// recorder kept, read as `issue(for:)` reads it, with no network.
  ///
  /// The response doesn't give the issue's own ID, which its GCD page is named by, so it's `id`.
  public static func issue(fromResponse body: Data, id: Int) throws -> ComicInfo.Issue {
    let found: Responses.Issue = try Client.decode(body)
    return IssueMapping(issue: found, id: id).issue
  }

  public func issue(for match: ComicInfo.Match) async throws -> ComicInfo.Issue {
    guard let id = Int(match.id) else { throw GrandComicsDatabaseError.invalidIssueID(match.id) }
    return try await issue(id: id)
  }

  /// The issue whose GCD page is `url`, such as `https://www.comics.org/issue/911609/`, or `nil`
  /// for any other URL.
  public func issue(at url: URL) async throws -> ComicInfo.Issue? {
    guard let id = Self.issueID(url) else { return nil }
    return try await issue(id: id)
  }

  /// The GCD's issue ID in an issue page's URL, `comics.org/issue/` then the ID.
  private static func issueID(_ url: URL) -> Int? {
    guard ["www.comics.org", "comics.org"].contains(url.host()) else { return nil }
    let path = url.pathComponents.filter { $0 != "/" }
    guard path.count == 2, path[0] == "issue" else { return nil }
    return Int(path[1])
  }

  /// The issue with the GCD's `id`.
  private func issue(id: Int) async throws -> ComicInfo.Issue {
    let found = try await client.issue(id)
    return IssueMapping(issue: found, id: id).issue
  }

  /// The series' name without the GCD's " (2012 series)" suffix.
  static func seriesName(_ name: String) -> String {
    guard name.hasSuffix(" series)"), let open = name.range(of: " (", options: .backwards) else { return name }
    return String(name[..<open.lowerBound])
  }

  /// The issue's page on the GCD's site.
  static func siteURL(issueID: Int) -> URL {
    URL(string: "https://www.comics.org/issue/\(issueID)/")!
  }

  /// One issue from the search, as a match, or `nil` when its ID can't be read.
  private static func match(_ found: Responses.IssueSummary) -> ComicInfo.Match? {
    guard let id = found.id else { return nil }
    let seriesName = found.seriesName ?? ""
    let descriptor = found.descriptor ?? ""
    return ComicInfo.Match(
      id: String(id),
      heading: "\(seriesName) #\(descriptor)",
      series: Self.seriesName(seriesName),
      number: nonBlank(descriptor),
      details: nonBlank(found.publicationDate),
      siteURL: siteURL(issueID: id)
    )
  }

  static func nonBlank(_ text: String?) -> String? {
    guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
    return text
  }

  private static func isBlank(_ text: String?) -> Bool { nonBlank(text) == nil }
}
