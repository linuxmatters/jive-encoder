# Formats and metadata

Jive Encoder embeds static FFmpeg 8.1.3 libraries through [ffmpeg-statigo](https://github.com/linuxmatters/ffmpeg-statigo) and encodes each format using a fixed preset table (`internal/encoder/preset.go`).

## Encoding presets

Mono is the default channel mode for spoken-word podcasts. Pass `--stereo` to preserve two channels at the format's stereo bitrate.

| Format | Extension | Mono bitrate | Stereo bitrate | Sample rate | Sample format | Encoder options | Lowpass | Embedded cover |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| MP3 (default) | `.mp3` | 112 kbps CBR | 192 kbps CBR | 44.1 kHz | `s16p` | LAME `compression_level=3` | 20.5 kHz | Yes |
| AAC (`--format aac`) | `.m4a` | 64 kbps CBR | 128 kbps CBR | 44.1 kHz | `fltp` | FFmpeg AAC-LC (`ipod` muxer) | None | Yes |
| Opus (`--format opus`) | `.opus` | ~32 kbps VBR | ~48 kbps VBR | 48 kHz | `flt` | `libopus`, `vbr=on`, `compression_level=10` | None | No |

### Choosing a format

- **MP3 (`mp3`)**: Broadest compatibility across every podcast app, web player, car stereo, and directory. CBR avoids seek-time drift in older players.
- **AAC (`aac`)**: Apple-recommended codec at lower bitrates than MP3 while keeping comparable spoken-word clarity and full embedded cover art.
- **Opus (`opus`)**: Smallest files for modern Android apps and web delivery. Opus operates natively at 48 kHz (`libopus` rejects 44.1 kHz). Apple Podcasts does not accept Opus enclosures.

## Filter graph

Every encode runs a single FFmpeg filter graph:

1. Resample input audio to the preset's sample rate (`44.1 kHz` or `48 kHz`) and sample format.
2. Downmix to mono by default, or preserve stereo when `--stereo` is set.
3. Apply a `20.5 kHz` lowpass filter for MP3 only.
4. Buffer frames to the encoder's required frame size (1152 samples for MP3, 1024 for AAC).

## Cover art scaling

Jive Encoder validates and scales cover art (`internal/artwork/artwork.go`) to meet Apple Podcasts requirements before encoding starts:

- **Accepted inputs**: PNG, JPEG, and GIF.
- **Square check**: Non-square artwork is rejected.
- **Dimensions**:
  - Smaller than `1400x1400`: upscaled to `1400x1400` using Catmull-Rom resampling.
  - `1400x1400` to `3000x3000`: kept at original dimensions (PNG inputs pass through untouched without recompression).
  - Larger than `3000x3000`: downscaled to `3000x3000` using Catmull-Rom resampling.
- **Output payload**: Scaled images and non-PNG inputs encode to PNG before embedding as an attached-picture stream (`AVDispositionAttachedPic`).
- **Known limits**: Re-encoding drops EXIF orientation and ICC colour profiles. Supply square sRGB artwork with no orientation flag.

Opus files skip cover embedding and write text tags only.

## Muxer-native metadata tags

Jive Encoder passes standard tag keys directly to the FFmpeg output format context before writing the container header, so each muxer emits its native format. Empty fields are omitted.

| Logical field | Value written | MP3 (ID3v2.4) | AAC (MP4 / M4A) | Opus (Vorbis comments) |
| --- | --- | --- | --- | --- |
| Title | `{episode}: {title}` | `TIT2` | `©nam` | `TITLE` |
| Track | `{episode}` | `TRCK` | `trkn` | `TRACKNUMBER` |
| Artist | `{artist}` | `TPE1` | `©ART` | `ARTIST` |
| Album | `{album}` (defaults to artist) | `TALB` | `©alb` | `ALBUM` |
| Date | `{date}` | `TDRC` | `©day` | `DATE` |
| Comment | `{comment}` | `COMM` | `©cmt` | `COMMENT` |
| Cover art | Scaled PNG front cover | `APIC` | `covr` | Not embedded |

MP3 output explicitly sets `id3v2_version=4` on the muxer header options.
