# Usage

Jive Encoder runs in two modes: **Hugo mode** (driven by an episode Markdown file) and **Standalone mode** (driven by command-line flags). Passing a second positional argument ending in `.md` selects Hugo mode automatically.

## CLI reference

```bash
# Hugo mode
jive-encoder <audio-file> <episode-md> [flags]

# Standalone mode
jive-encoder <audio-file> --title TEXT --num NUMBER --cover PATH [flags]
```

| Flag | Required in | Default | Description |
| --- | --- | --- | --- |
| `--num` | Standalone | Frontmatter `episode` (Hugo) | Episode number (non-negative integer) |
| `--title` | Standalone | Frontmatter `title` (Hugo) | Episode title |
| `--cover` | Standalone | Frontmatter `episode_image` (Hugo) | Cover art file path (PNG, JPEG, or GIF) |
| `--artist` | Optional | `Linux Matters` (Hugo) | Artist name |
| `--album` | Optional | Same as `--artist` | Album name |
| `--date` | Optional | Frontmatter `Date` as `YYYY-MM` (Hugo) | Release date tag string |
| `--comment` | Optional | `https://linuxmatters.sh` (Hugo) | Comment or show URL |
| `--format` | Optional | `mp3` | Output format: `mp3`, `aac`, or `opus` |
| `--stereo` | Optional | Mono | Encode stereo at the format's stereo bitrate |
| `--output-path` | Optional | Generated filename in current directory | Output file or existing directory path |
| `--version` | Optional | - | Print version banner and exit |
| `-h, --help` | Optional | - | Show help and exit |

When stdout is not a terminal (for example in a pipe or CI log), Jive Encoder disables the interactive TUI and prints plain progress output with no ANSI colour codes. Warnings print to stderr.

## Hugo mode

Hugo mode targets static podcast sites using themes such as [Castanet](https://github.com/mattstratton/castanet).

### Required frontmatter fields

Episode Markdown files must include YAML frontmatter delimited by `---` with these required keys:

```yaml
---
episode: "67"
title: "Panache, for men"
Date: 2025-10-28T20:15:00+01:00
episode_image: "./linuxmatters-3000x3000.png"
podcast_duration: 00:10:01
podcast_bytes: 8720102
---
```

- `episode`: non-empty, non-negative integer.
- `title`: episode title text.
- `episode_image`: cover art path. A `./` prefix resolves relative to the Markdown file. Any other path walks up to the nearest Hugo directory containing `static/` and resolves under `static/`.
- `Date` (or lowercase `date`): optional timestamp formatted as `YYYY-MM` for the audio date tag.

Any CLI flag (`--artist`, `--album`, `--title`, `--num`, `--date`, `--comment`, `--cover`) overrides the corresponding Hugo default or frontmatter field.

### Examples

```bash
# Default MP3 mono encode
jive-encoder LMP67.flac content/episode/67.md

# Encode AAC for Apple Podcasts distribution
jive-encoder LMP67.flac content/episode/67.md --format aac

# Override Hugo defaults for another show
jive-encoder episode.flac content/episode/12.md \
  --artist "Ubuntu Podcast" \
  --comment "https://ubuntupodcast.org"
```

### Frontmatter write-back

After encoding finishes, Jive Encoder prints `podcast_duration` (`HH:MM:SS`) and `podcast_bytes` for the encoded file. When those values are missing or differ from frontmatter, Jive Encoder prompts for confirmation before updating the YAML mapping in place. Existing keys, comments, and Markdown body text stay intact.

## Standalone mode

Use standalone mode when you do not manage episodes with Hugo. Supply `--title`, `--num`, and `--cover`, plus any optional tags:

```bash
# Minimal MP3 mono encode
jive-encoder audio.flac \
  --title "Terminal Full of Sparkles" \
  --num 66 \
  --cover artwork.png

# Stereo AAC with full metadata
jive-encoder audio.flac \
  --title "Terminal Full of Sparkles" \
  --num 66 \
  --artist "Linux Matters" \
  --album "All Seasons" \
  --date "2025-10" \
  --comment "https://linuxmatters.sh/66" \
  --cover artwork.png \
  --format aac \
  --stereo

# Opus mono (no embedded cover; not accepted by Apple Podcasts)
jive-encoder audio.flac \
  --title "Terminal Full of Sparkles" \
  --num 66 \
  --cover artwork.png \
  --format opus
```

In standalone mode, `--date` is written verbatim to the muxer tag.

## Output path and naming rules

When `--output-path` is omitted or points to an existing directory, Jive Encoder generates the filename from the mode and format extension (`.mp3`, `.m4a`, or `.opus`):

- **Hugo mode (default artist)**: `LMP{num}.{ext}`
- **Hugo mode (custom `--artist`)**: `{sanitised-artist}-{num}.{ext}`
- **Standalone mode (with `--artist`)**: `{sanitised-artist}-{num}.{ext}`
- **Standalone mode (without `--artist`)**: `episode-{num}.{ext}`

Artist names are lowercased, spaces become hyphens, and non-alphanumeric characters (other than `-`, `_`, and `.`) are stripped.

When `--output-path` names a file directly:

- Its parent directory must already exist.
- Its extension must match the chosen `--format` (`.mp3`, `.m4a`, or `.opus`), or Jive Encoder exits with an error before encoding starts.
- A trailing `/` or `\` is treated as a directory path and fails if that directory does not exist.
- If encoding fails or is cancelled with Ctrl+C, Jive Encoder closes open file handles and deletes the partial output file.
