# Development

Building, testing, and releasing Jive Encoder from source. For the full source layout and agent instructions, read [AGENTS.md](https://github.com/linuxmatters/jive-encoder/blob/main/AGENTS.md).

## Prerequisites and setup

Jive Encoder compiles with `CGO_ENABLED=1` against static FFmpeg 8.1.3 libraries bundled through the `third_party/ffmpeg-statigo` Git submodule.

```bash
# Enter the Nix development shell (Go 1.26, gcc, just, ffmpeg, lame, mediainfo)
nix develop

# Initialise or update third_party/ffmpeg-statigo and download libffmpeg.a
just setup
```

Run `just setup` explicitly when prerequisites are missing or after updating `ffmpeg-statigo`. Quality commands (`just build`, `just test`, `just lint`) never run setup automatically.

## Build, test, and lint

```bash
just build            # Build root ./jive-encoder binary with git tag version injection
just test             # Run go vet and unit tests with console coverage
just lint             # Read-only workflow, Go source, and govulncheck checks
just lint correct     # Tidy modules, format source, then run checks
just install          # Build and install to ~/.local/bin/jive-encoder
just clean            # Remove built binary and encoded outputs (*.mp3, *.m4a, *.opus)
```

Default unit tests (`just test`) rely only on three small tracked fixtures in `testdata/` (`LMP0.flac`, `linuxmatters-3000x3000.png`, and `0.md`), so `go test ./...` and GitHub Actions run completely offline.

## Integration tests and Cloudflare R2 fixtures

Full real-world podcast fixtures (~132 MiB) live in the public Cloudflare R2 bucket at `https://jive-testdata.wimpys.world/jive-encoder/` rather than in Git. `just/project/testdata.sha256` pins their SHA-256 digests, and `.gitignore` ignores `testdata/` so downloaded files stay untracked.

```bash
just fetch-testdata   # Download missing R2 fixtures and verify SHA-256 checksums
just integrationtest  # Full end-to-end tests: Hugo mono, Standalone stereo, 38-min episode
just test-encoder     # Explicit MP3, AAC, and Opus format validation on testdata/LMP67.flac
```

`just clean` keeps downloaded R2 fixtures in `testdata/` and removes only generated audio outputs so repeated runs do not re-download 132 MiB.

## Recording demo animations

The Nix shell includes `ntrecord`, `ffmpeg`, and `oxipng` (via `nix/ntrecord.nix`). To regenerate `pages/demo.webp` and `pages/demo-still.png` from `just/project/demo.tape`:

```bash
just record
```

`just record` validates the tape, runs `ntrecord -mode realtime`, encodes `pages/demo.webp` (capped at 512 KiB), optimises `pages/demo-still.png`, and removes temporary encoded audio on exit.

## Tailor integration

The root `justfile` imports Tailor-managed fragments from `just/loader.just` with Go, CGO, and `ffmpeg-statigo` enabled in `.tailor.yml`.

- `just build` runs the managed build first, then `just/project/build.sh` to produce the versioned root `jive-encoder` binary.
- `just lint` is read-only and keeps `ineffassign` and `govulncheck`. Run `just lint correct` explicitly to tidy modules and format source.
- The Nix shell imports managed packages and hooks from `nix/loader.nix` and `nix/hooks.nix` with Go pinned to `go_1_26` and `CGO_ENABLED=1`.
- `.envrc` watches the managed Nix fragments with manual reload. Stage new Nix files in Git before flake evaluation, then approve `.envrc` with `direnv allow`.
- `.goreleaser.yaml` and `.github/workflows/build-go.yml` stay excluded (`alteration: never`) because GoReleaser builds native CGO binaries across Linux, macOS, and Windows (`windows-2025` with MSYS2 `UCRT64`).

## Releases and Nix packaging

Jive Encoder uses unprefixed semantic version tags (`x.y.z`, without a leading `v`) created by the root `just release` recipe:

```bash
just release 0.6.0
git push origin 0.6.0
```

Pushing a tag triggers `.github/workflows/builder.yml`, which builds Linux (`amd64`, `arm64`, `.deb`/`.rpm`/`.pkg.tar.zst`), macOS (`amd64`, `arm64`), and Windows (`amd64`, static MinGW `.exe`) release assets through GoReleaser. GitHub attaches SHA-256 sums automatically.

When updating `third_party/ffmpeg-statigo`, update `rev`, `hash`, `lib-X.Y.Z.N`, and the Linux tarball SRI hashes in `nix/package.nix`, then verify with `nix build`.
