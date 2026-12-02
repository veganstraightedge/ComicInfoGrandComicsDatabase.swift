# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.3.0] - 2026-12-02

### Added

- **`GrandComicsDatabase(recorder:)`**: a `ComicInfo.ResponseRecorder`, handed each response the GCD answers with, as the GCD sent it, such as [ComicInfoLocal.swift](https://github.com/veganstraightedge/ComicInfoLocal.swift)'s, to keep. Refused requests aren't handed to it. Needs ComicInfo.swift 1.12.0.
- **`GrandComicsDatabase.issue(fromResponse:id:)`**: the issue in a kept response for one issue, read as `issue(for:)` reads it, with no network.

## [0.2.0] - 2026-11-28

### Added

- **`issue(at:)`**: the issue whose GCD page is a URL, such as one a person pasted, read with no search. It's `nil` for any other URL. Needs ComicInfo.swift 1.11.0.

## [0.1.0] - 2026-11-26

### Added

- **`GrandComicsDatabase`**, a `ComicInfo.MetadataSource` for the [Grand Comics Database](https://www.comics.org/). `matches(for:)` needs a series, number and year, and finds the issue with the comic's number in every series from that year whose name contains the comic's series, exact series names first. `issue(for:)` reads the picked issue into a `ComicInfo.Issue`: series, number, title, year and month, indicia publisher, summary, credits by role, characters, genres, cover artist, and its GCD page.
- **`GrandComicsDatabaseError`**: an HTTP error status, or a match ID that isn't a GCD issue ID.
