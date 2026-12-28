# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.1.3] - 2026-12-27

### Fixed

- Scans no longer skip files matched by `.gitignore`, `.ignore`,
  `.git/info/exclude` or the global gitignore. Build output such as
  `target/` and `node_modules/` was missing from reports, so totals could be
  far too low. Expect larger totals and longer scans.

### Changed

- Refreshed the lock file to the latest compatible dependency versions.

### Internal

- CI uses `actions/checkout` v7 (was v4).

## [1.1.2] - 2026-12-11

### Security

- Refreshed the lock file to clear RUSTSEC-2026-0649, RUSTSEC-2026-0650 and
  RUSTSEC-2026-0659, pulling `serde_json` 1.0.154 up to 1.0.157. Not
  reachable from dumap: it only writes JSON (the HTML report's tree) and
  never parses any. The fixed releases are semver-compatible, so `cargo
  install dumap` already resolved to them; this release matters for `cargo
  install --locked`, which uses the published lock file.
- Replaced the yanked `serde` 1.0.229 and `owned_ttf_parser` 0.25.1 with
  1.0.230 and 0.25.3, and `ab_glyph` 0.2.32, which does not build with
  `owned_ttf_parser` 0.25.3, with 0.2.33.

## [1.1.1] - 2026-12-02

### Security

- Refreshed the lock file to clear RUSTSEC-2026-0592 (stack overflow in
  `url`'s `Url::origin()` on nested `blob:` URLs), pulling `url` 2.5.8 up to
  2.5.9, and to replace the yanked `clipboard-win` 5.4.1 and `pin-project-lite` 0.2.18
  with 5.4.3 and 0.2.19. Not
  reachable from dumap: `url` arrives only through `webbrowser` (via
  `egui-winit`), and dumap never parses or calls `Url::origin()` on a URL. The fixed
  releases are semver-compatible, so `cargo install dumap` already resolved to
  them; this release matters for `cargo install --locked`, which uses the
  published lock file.
- Refreshed the lock file to clear RUSTSEC-2026-0257 (`webbrowser` argument
  injection via the Unix `BROWSER` environment-variable template), pulling
  `webbrowser` 1.2.1 up to 1.2.4. Not reachable from dumap — `webbrowser` is
  an indirect dependency of `egui-winit`, and dumap's own `--open` flag uses
  the `open` crate, which is unaffected.
- Refreshed the dependency tree to clear three RustSec advisories:
  RUSTSEC-2026-0204 (`crossbeam-epoch`, via `rayon`) and RUSTSEC-2026-0194 /
  RUSTSEC-2026-0195 (`quick-xml`, via `wayland-scanner`). None were reachable
  from dumap — the `crossbeam-epoch` issue is in a `fmt::Pointer` impl dumap
  never invokes, and the `quick-xml` advisories concern build-time parsing of
  Wayland protocol files shipped inside the crate itself — but `cargo deny
  check` now passes against the published lock file with no ignored advisories.

### Changed

- Updated all dependencies to their latest versions compatible with the
  declared 1.88.0 MSRV, including `ignore` 0.4.31, `clap` 4.6.4,
  `libc` 0.2.189, and `quick-xml` 0.41.0.
- `dirs` 6 to 7 (`dumap-cli`) and `rstest` 0.26 to 0.29 (tests only).
- `dumap-core` no longer depends on `rayon`, which it never used, and needs
  `serde_json` only for its tests. Cargo 1.100 reported both as unused.

### Internal

- CI now tests aarch64 Linux (`ubuntu-24.04-arm`) alongside x86_64, enforces
  the declared 1.88.0 MSRV, checks the `--no-default-features` headless build,
  verifies intra-doc links, and runs `cargo deny` plus a fresh-dependency
  resolution on a weekly schedule — so an advisory published against an
  unchanged tree surfaces on its own.
- `-Dwarnings` is now scoped to workspace members via `cargo clippy --
  -Dwarnings` rather than the `RUSTFLAGS` environment variable, so an upstream
  warning in the egui/winit tree can no longer break the build.
- Workspace switched to `resolver = "3"` for MSRV-aware dependency resolution.
- Removed `homepage` and `readme` from `[workspace.package]`. No crate
  inherited them, so Cargo 1.100 warned; each crate still sets its own
  `readme`, and `homepage` only repeated `repository`.

## [1.1.0] - 2026-04-03

### Added

- **`dumap` facade crate** — `cargo install dumap` now works directly, instead of
  requiring `cargo install dumap-cli`.
- **Default subcommand** — running `dumap` with no arguments launches the GUI
  viewer on your home directory. No subcommand required for the most common
  workflow.

### Changed

- **Hidden files included by default** — all files (including `.git/`, `.cache/`,
  etc.) are now scanned by default, giving an accurate picture of total disk
  usage. Use `--exclude-hidden` to opt out. The previous `--include-hidden` flag
  has been removed.
- The `view` subcommand is now the default; `export` remains available as an
  explicit subcommand.

## [1.0.0] - 2026-03-23

### Added

- Interactive native GUI viewer (`dumap view`) with egui — click-to-zoom,
  right-click context menu, breadcrumb navigation, depth slider, scroll-wheel
  zoom, and category-colored file types.
- HTML treemap export (`dumap export`) — self-contained ECharts file with
  drill-down, dark theme, and responsive resize.
- Filesystem scanning via `ignore::WalkBuilder` with symlink safety, hidden
  file filtering, apparent-size mode, and cancellation support.
- Arena-allocated `FileTree` for cache-friendly layout traversal.
- Squarified treemap layout algorithm (Bruls, Huizing, van Wijk 2000) with
  configurable depth, padding, and header height.
- File category classification (Code, Image, Video, Audio, Archive, Document,
  Database, Executable, Font, Config, Data, Other) with shared RGB palette
  across GUI and HTML output.
- Cross-platform support (Linux, macOS, Windows).
- `cargo-deny` configuration for license and advisory auditing.
- GitHub Actions CI (build, test, clippy, fmt, cargo-deny) across
  Linux/macOS/Windows.

### Fixed

- Absolute paths no longer duplicate the scan root component
  (e.g. `C:\Users\Users\...` is now correctly `C:\Users\...`).
- HTML legend now includes all file categories (previously missing Font)
  and is generated dynamically from `FileCategory::ALL` to stay in sync.
