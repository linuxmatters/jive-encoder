<!-- tailor:social-header:start -->
<p align="center">
  <a href="https://linuxmatters.sh/jive/encoder/"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/hero-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/hero-light.svg" alt="Jive Encoder"></picture></a>
</p>
<!-- tailor:social-header:end -->

<!-- tailor:social-links:start -->
<p align="center">
  <a href="https://bsky.app/profile/wimpys.world"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/link-bluesky-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/link-bluesky-light.svg" alt="Bluesky"></picture></a>
  <a href="https://wimpysworld.social/@martin"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/link-mastodon-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/link-mastodon-light.svg" alt="Mastodon"></picture></a>
  <a href="https://linkedin.com/in/martinwimpress"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/link-linkedin-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/link-linkedin-light.svg" alt="LinkedIn"></picture></a>
</p>
<!-- tailor:social-links:end -->

<!-- tailor:social-community:start -->
<p align="center">
  <a href="https://t.me/joinchat/Plfd07auVLayNLBD"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/community-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/community-light.svg" alt="Telegram community"></picture></a>
</p>
<!-- tailor:social-community:end -->

> Formerly known as Jivedrop.

Drop your mixed podcast audio (WAV or FLAC) into Jive Encoder and get RSS-ready MP3, AAC, or Opus files with format-native tags and scaled cover art in one command.

Encoding podcast audio with raw FFmpeg means juggling bitrates, mono downmixes, lowpass filters, container tags, and cover art scaling across every format. Jive Encoder bundles static FFmpeg libraries into a single self-contained binary, reads Hugo episode frontmatter natively, and calculates exact duration and byte counts for your RSS enclosure.

## Features

- **Multi-format output**: encode to MP3 (112/192 kbps CBR), AAC (64/128 kbps CBR `.m4a`), or Opus (~32/~48 kbps VBR `.opus`) with `--format`.
- **Format-native metadata and artwork**: writes ID3v2.4 tags (MP3), iTunes MP4 atoms (AAC), and Vorbis comments (Opus), and scales square cover art to Apple Podcasts dimensions (`1400-3000px`).
- **Dual-mode workflow**: read metadata from Hugo episode Markdown and update `podcast_duration` and `podcast_bytes` in place, or pass explicit CLI flags in standalone mode.
- **Self-contained binary**: embeds static FFmpeg libraries with zero runtime dependencies for Linux (`amd64`, `arm64`), macOS (`x86_64`, Apple Silicon), and Windows (`amd64`).

<!-- tailor:social-stats:start -->
<p align="center">
  <a href="https://github.com/linuxmatters/jive-encoder/pulse"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/stats-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/stats-light.svg" alt="Jive Encoder statistics"></picture></a>
</p>
<!-- tailor:social-stats:end -->

## Install

First-party signed package repositories are published for Linux and macOS through [wimpys.world](https://wimpys.world/). Standalone binaries for Linux, macOS, and Windows (`amd64`) are published on [GitHub Releases](https://github.com/linuxmatters/jive-encoder/releases).

<!-- tailor:social-packages:start -->
<p align="center">
  <a href="https://apt.wimpys.world/#jive-encoder"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/pkg-apt-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/pkg-apt-light.svg" alt="Debian and Ubuntu"></picture></a>
  <a href="https://rpm.wimpys.world/#jive-encoder"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/pkg-rpm-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/pkg-rpm-light.svg" alt="Fedora and openSUSE"></picture></a>
  <a href="https://pkg.wimpys.world/#jive-encoder"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/pkg-pkg-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/pkg-pkg-light.svg" alt="Arch Linux"></picture></a>
  <br>
  <a href="https://brew.wimpys.world/#jive-encoder"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/pkg-brew-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/pkg-brew-light.svg" alt="macOS (Homebrew)"></picture></a>
  <a href="https://nix.wimpys.world/#jive-encoder"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/pkg-nix-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/pkg-nix-light.svg" alt="Nix and NixOS"></picture></a>
</p>
<!-- tailor:social-packages:end -->

The Linux packages and binaries need glibc 2.39 or later, for example Ubuntu 24.04, Debian 13, or Fedora 40.

<details>
<summary><strong>Any platform (<code>bin</code>)</strong> - install and update the release binary directly</summary>

[bin](https://github.com/marcosnils/bin) installs and updates the release binary:

```shell
bin install github.com/linuxmatters/jive-encoder
```

</details>

<!-- tailor:social-sponsors:start -->
<p align="center">
  <a href="https://github.com/sponsors/flexiondotorg"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/sponsors-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/sponsors-light.svg" alt="Jive Encoder sponsors"></picture></a>
</p>
<!-- tailor:social-sponsors:end -->

## Quick start

### Hugo mode

Point Jive Encoder at your mixed audio and Hugo episode Markdown file. It reads metadata and cover art from frontmatter, encodes the episode, and offers to update `podcast_duration` and `podcast_bytes`:

```bash
# Default MP3 mono encode
jive-encoder LMP67.flac episode/67.md

# Encode as AAC for Apple-recommended distribution
jive-encoder LMP67.flac episode/67.md --format aac
```

<!-- tailor:social-demo:start -->
<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/demo-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/demo-light.svg" alt="Jive Encoder demo"></picture>
</p>
<!-- tailor:social-demo:end -->

### Standalone mode

Without Hugo, pass `--title`, `--num`, and `--cover` directly:

```bash
jive-encoder audio.flac \
  --title "Terminal Full of Sparkles" \
  --num 66 \
  --cover artwork.png
```

Read [Usage](https://github.com/linuxmatters/jive-encoder/wiki/Usage) in the wiki for all CLI flags, `--stereo`, `--output-path`, and Hugo frontmatter rules.

## Documentation

Full guides and reference pages live in the [Jive Encoder wiki](https://github.com/linuxmatters/jive-encoder/wiki):

- [Usage](https://github.com/linuxmatters/jive-encoder/wiki/Usage): CLI flags, Hugo frontmatter workflow, standalone mode, and output naming rules.
- [Formats and metadata](https://github.com/linuxmatters/jive-encoder/wiki/Formats-and-Metadata): MP3, AAC, and Opus presets, cover art scaling, and container tag mappings.
- [Development](https://github.com/linuxmatters/jive-encoder/wiki/Development): building from source, Cloudflare R2 integration tests, `ntrecord` demo recording, Tailor integration, and releases.

## Development

Building from source requires Go, Nix, and CGO support for [ffmpeg-statigo](https://github.com/linuxmatters/ffmpeg-statigo):

```bash
nix develop          # enter the development shell
just setup           # initialise submodules and download static FFmpeg libraries
just build           # build the versioned root binary
just test            # run go vet and unit tests with coverage
just integrationtest # fetch R2 fixtures and run end-to-end encode checks
just lint            # run workflow, source, and vulnerability checks
```

Read [Development](https://github.com/linuxmatters/jive-encoder/wiki/Development) in the wiki for Tailor integration, demo recording, and release steps, and [AGENTS.md](AGENTS.md) for the full source layout.

## Support and contributing

Read [Support](SUPPORT.md) for help and [Contributing](CONTRIBUTING.md) before submitting a change.

<!-- tailor:social-stars:start -->
<p align="center">
  <a href="https://github.com/linuxmatters/jive-encoder"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/stars-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/stars-light.svg" alt="Jive Encoder star history"></picture></a>
</p>
<!-- tailor:social-stars:end -->

<!-- tailor:social-contributors:start -->
<p align="center">
  <a href="https://github.com/linuxmatters/jive-encoder/graphs/contributors"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/contributors-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/contributors-light.svg" alt="Jive Encoder contributors"></picture></a>
</p>
<!-- tailor:social-contributors:end -->

<!-- tailor:social-footer:start -->
<p align="center">
  <a href="https://tailor.wimpys.world"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/footer-dark.svg"><img src="https://raw.githubusercontent.com/linuxmatters/jive-encoder/social-assets/footer-light.svg" alt="Fitted by Tailor"></picture></a>
</p>
<!-- tailor:social-footer:end -->
