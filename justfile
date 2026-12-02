# Jive Encoder - Just Commands
set allow-duplicate-recipes
import 'just/loader.just'

# List commands
default:
    @just --list

# Clean build artifacts
clean:
    rm -fv jive-encoder 2>/dev/null || true
    @rm testdata/*.mp3 2>/dev/null || true
    @rm testdata/*.m4a 2>/dev/null || true
    @rm testdata/*.opus 2>/dev/null || true

# Install jive-encoder to ~/.local/bin
install: build
    @mkdir -p ~/.local/bin 2>/dev/null || true
    @mv ./jive-encoder ~/.local/bin/jive-encoder
    @echo "Installed jive-encoder to ~/.local/bin/jive-encoder"
    @echo "Make sure ~/.local/bin is in your PATH"

# Fetch and verify audio test fixtures from Cloudflare R2
fetch-testdata:
    #!/usr/bin/env bash
    set -euo pipefail

    base_url="https://jive-testdata.wimpys.world/jive-encoder"
    manifest="just/project/testdata.sha256"

    sha256_file() {
        if command -v sha256sum >/dev/null 2>&1; then
            sha256sum "$1" | awk '{print $1}'
        elif command -v shasum >/dev/null 2>&1; then
            shasum -a 256 "$1" | awk '{print $1}'
        else
            echo "Error: neither sha256sum nor shasum found" >&2
            exit 1
        fi
    }

    mkdir -p testdata

    downloaded=0
    verified=0

    while read -r expected path || [ -n "${expected:-}" ]; do
        [ -z "${expected:-}" ] && continue

        if [ -f "$path" ] && [ "$(sha256_file "$path")" = "$expected" ]; then
            verified=$((verified + 1))
            continue
        fi

        tmp="${path}.tmp"
        url="${base_url}/$(basename "$path")"
        echo "Downloading ${path}..."
        if ! curl -fsSL "$url" -o "$tmp"; then
            rm -f "$tmp"
            echo "Error: failed to download ${url}" >&2
            exit 1
        fi

        actual="$(sha256_file "$tmp")"
        if [ "$actual" != "$expected" ]; then
            rm -f "$tmp"
            echo "Error: SHA-256 mismatch for ${path} (expected ${expected}, got ${actual})" >&2
            exit 1
        fi

        mv "$tmp" "$path"
        downloaded=$((downloaded + 1))
        verified=$((verified + 1))
    done < "$manifest"

    echo "Test fixtures ready: ${downloaded} downloaded, ${verified} verified"

# Run end-to-end integration tests across Hugo, Standalone, and audio formats
integrationtest: build fetch-testdata
    #!/usr/bin/env bash
    set -euo pipefail

    tmpdir="$(mktemp -d)"
    trap 'rm -rf "$tmpdir"' EXIT

    declare -A ext=(   [mp3]="mp3"   [aac]="m4a"  [opus]="opus" )
    declare -A codec=( [mp3]="mp3"   [aac]="aac"  [opus]="opus" )
    declare -A rate=(  [mp3]="44100" [aac]="44100" [opus]="48000" )
    declare -A cover=( [mp3]="1"     [aac]="1"    [opus]="0" )

    tag_value() {
        local key="$1" file="$2" val
        val=$(ffprobe -v error -show_entries "format_tags=$key" -of "default=noprint_wrappers=1:nokey=1" "$file")
        if [ -z "$val" ]; then
            val=$(ffprobe -v error -select_streams a:0 -show_entries "stream_tags=$key" -of "default=noprint_wrappers=1:nokey=1" "$file")
        fi
        printf '%s' "$val"
    }

    fail() { echo "FAIL: $1" >&2; exit 1; }

    verify_audio() {
        local label="$1" file="$2" fmt="$3" want_ch="$4" min_dur="$5" max_dur="$6" title_prefix="$7" full_tags="$8"

        [ -s "$file" ] || fail "${label}: missing or empty output (${file})"

        local got_codec got_rate got_ch dur dur_ok title pics
        got_codec=$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of "default=noprint_wrappers=1:nokey=1" "$file")
        [ "$got_codec" = "${codec[$fmt]}" ] || fail "${label}: codec ${got_codec}, expected ${codec[$fmt]}"

        got_rate=$(ffprobe -v error -select_streams a:0 -show_entries stream=sample_rate -of "default=noprint_wrappers=1:nokey=1" "$file")
        [ "$got_rate" = "${rate[$fmt]}" ] || fail "${label}: sample rate ${got_rate}, expected ${rate[$fmt]}"

        got_ch=$(ffprobe -v error -select_streams a:0 -show_entries stream=channels -of "default=noprint_wrappers=1:nokey=1" "$file")
        [ "$got_ch" = "$want_ch" ] || fail "${label}: channels ${got_ch}, expected ${want_ch}"

        dur=$(ffprobe -v error -show_entries format=duration -of "default=noprint_wrappers=1:nokey=1" "$file")
        dur_ok=$(awk -v d="$dur" -v lo="$min_dur" -v hi="$max_dur" 'BEGIN { print (d >= lo && d <= hi) ? "1" : "0" }')
        [ "$dur_ok" = "1" ] || fail "${label}: duration ${dur}s outside ${min_dur}-${max_dur}s"

        title=$(tag_value title "$file")
        case "$title" in
            "${title_prefix}"*) ;;
            *) fail "${label}: title '${title}' does not start with '${title_prefix}'" ;;
        esac

        if [ "$full_tags" = "1" ]; then
            for key in album artist track date comment; do
                [ -n "$(tag_value "$key" "$file")" ] || fail "${label}: tag '${key}' missing or empty"
            done
        else
            [ -n "$(tag_value track "$file")" ] || fail "${label}: tag 'track' missing or empty"
        fi

        pics=$(ffprobe -v error -show_entries stream_disposition=attached_pic -of "default=noprint_wrappers=1:nokey=1" "$file" | grep -c '^1$' || true)
        [ "$pics" = "${cover[$fmt]}" ] || fail "${label}: attached-picture count ${pics}, expected ${cover[$fmt]}"

        echo "PASS ${label}: codec=${got_codec} rate=${got_rate}Hz ch=${got_ch} dur=${dur}s cover=${pics}"
    }

    # 1. Hugo mode (mono) across MP3, AAC, and Opus using episode 67
    for fmt in mp3 aac opus; do
        out_dir="${tmpdir}/hugo67-${fmt}"
        mkdir -p "$out_dir"
        set +o pipefail
        yes n | ./jive-encoder testdata/LMP67.flac testdata/67.md --format "$fmt" --output-path "${out_dir}/"
        rc=${PIPESTATUS[1]}
        set -o pipefail
        [ "$rc" -eq 0 ] || fail "hugo67-${fmt}: jive-encoder exited ${rc}"
        verify_audio "hugo67-${fmt}" "${out_dir}/LMP67.${ext[$fmt]}" "$fmt" 1 595 606 "67:" 1
    done

    # 2. Standalone mode (stereo) across MP3, AAC, and Opus with alternate cover
    for fmt in mp3 aac opus; do
        out_dir="${tmpdir}/standalone-${fmt}"
        mkdir -p "$out_dir"
        ./jive-encoder testdata/LMP67.flac \
            --title "Integration Test" \
            --num 99 \
            --cover testdata/linuxmatters-alt.png \
            --stereo \
            --format "$fmt" \
            --output-path "${out_dir}/"
        verify_audio "standalone-${fmt}" "${out_dir}/episode-99.${ext[$fmt]}" "$fmt" 2 595 606 "99: Integration Test" 0
    done

    # 3. Full-length Hugo episode (episode 80, ~38 minutes) to MP3
    out_dir="${tmpdir}/hugo80-mp3"
    mkdir -p "$out_dir"
    set +o pipefail
    yes n | ./jive-encoder testdata/LMP80.flac testdata/80.md --format mp3 --output-path "${out_dir}/"
    rc=${PIPESTATUS[1]}
    set -o pipefail
    [ "$rc" -eq 0 ] || fail "hugo80-mp3: jive-encoder exited ${rc}"
    verify_audio "hugo80-mp3" "${out_dir}/LMP80.mp3" mp3 1 2280 2320 "80:" 1

    echo "All integration tests passed."

# Record demo animation (pages/demo.webp) and still frame (pages/demo-still.png)
record: build fetch-testdata
    #!/usr/bin/env bash
    set -euo pipefail

    tmpdir="$(mktemp -d)"
    trap 'rm -rf "$tmpdir" LMP67.mp3 testdata/LMP67.mp3' EXIT

    tape="just/project/demo.tape"
    ntrecord validate "$tape"

    run_tape="${tmpdir}/demo.tape"
    sed "s|^Output .*|Output ${tmpdir}/demo.mp4|" "$tape" > "$run_tape"

    ntrecord -mode realtime "$run_tape"

    ffmpeg -y -v warning \
        -i "${tmpdir}/demo.mp4" \
        -vf "fps=8" \
        -c:v libwebp_anim \
        -compression_level 6 \
        -q:v 70 \
        -preset text \
        -loop 0 \
        pages/demo.webp

    oxipng -o 4 --strip safe --quiet pages/demo-still.png

    max_bytes=524288
    webp_bytes="$(wc -c < pages/demo.webp | tr -d ' ')"
    still_bytes="$(wc -c < pages/demo-still.png | tr -d ' ')"
    webp_dims="$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x pages/demo.webp)"
    still_dims="$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x pages/demo-still.png)"

    echo "pages/demo.webp: ${webp_dims}, ${webp_bytes} bytes"
    echo "pages/demo-still.png: ${still_dims}, ${still_bytes} bytes"

    if [ "$webp_bytes" -gt "$max_bytes" ]; then
        echo "Error: pages/demo.webp (${webp_bytes} bytes) exceeds ${max_bytes} bytes (512 KiB) limit" >&2
        exit 1
    fi

# Show current version (from git tags or "dev" if no tags)
version:
    @git describe --tags --always --dirty 2>/dev/null || echo "dev"

# List recent releases
releases:
    @git tag --sort=-creatordate | head -10

# Show what would be in the next release changelog
changelog:
    #!/usr/bin/env bash
    LATEST_TAG=$(git describe --tags --abbrev=0 2>/dev/null || echo "")
    if [ -n "$LATEST_TAG" ]; then
        echo "Changes since $LATEST_TAG:"
        git log $LATEST_TAG..HEAD --pretty=format:"* %s (%h)"
    else
        echo "No previous tags found. All commits:"
        git log --pretty=format:"* %s (%h)"
    fi

# Create a new release tag (requires VERSION=x.y.z)
release VERSION:
    #!/usr/bin/env bash
    set -e

    # Validate version format
    if ! echo "{{VERSION}}" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$'; then
        echo "Error: VERSION must be in format x.y.z (e.g., 0.1.0)"
        exit 1
    fi

    # Check for uncommitted changes
    if ! git diff-index --quiet HEAD --; then
        echo "Error: Working directory has uncommitted changes"
        exit 1
    fi

    # Check if tag already exists
    if git rev-parse "{{VERSION}}" >/dev/null 2>&1; then
        echo "Error: Tag {{VERSION}} already exists"
        exit 1
    fi

    echo "Creating release {{VERSION}}..."
    git tag -a "{{VERSION}}" -m "Release {{VERSION}}"
    echo "✓ Tag {{VERSION}} created"
    echo ""
    echo "To publish the release:"
    echo "  git push origin {{VERSION}}"
    echo ""
    echo "This will trigger the GitHub Actions release workflow which will:"
    echo "  - Build binaries for all platforms"
    echo "  - Generate changelog from commits"
    echo "  - Create GitHub release with downloadable assets"

# Test encoder: encode all three formats and assert codec, sample rate, tags, and cover
test-encoder: build fetch-testdata
    #!/usr/bin/env bash
    set -euo pipefail

    flac="testdata/LMP67.flac"
    meta="testdata/67.md"
    out="testdata"

    # Per-format expectations: codec, sample rate, expected attached_pic count.
    declare -A ext=(   [mp3]="mp3"   [aac]="m4a"  [opus]="opus" )
    declare -A codec=( [mp3]="mp3"   [aac]="aac"  [opus]="opus" )
    declare -A rate=(  [mp3]="44100" [aac]="44100" [opus]="48000" )
    declare -A cover=( [mp3]="1"     [aac]="1"    [opus]="0" )

    # tag_value KEY FILE — read a tag from format-level first, then stream-level
    # (Opus stores Vorbis comments on the audio stream, not the container).
    tag_value() {
        local key="$1" file="$2" val
        val=$(ffprobe -v error -show_entries "format_tags=$key" -of "default=noprint_wrappers=1:nokey=1" "$file")
        if [ -z "$val" ]; then
            val=$(ffprobe -v error -select_streams a:0 -show_entries "stream_tags=$key" -of "default=noprint_wrappers=1:nokey=1" "$file")
        fi
        printf '%s' "$val"
    }

    fail() { echo "FAIL: $1" >&2; exit 1; }

    for fmt in mp3 aac opus; do
        file="$out/LMP67.${ext[$fmt]}"
        rm -f "$file"

        # Keep the encoder's output visible (the TUI renders when stdout is a
        # terminal). "yes n" declines the frontmatter-update prompt: the TUI
        # consumes stdin while it runs, so a single "echo n" would be eaten
        # before the prompt reads it. Gate on the encode exit status, not the
        # SIGPIPE that "yes" receives once jive-encoder exits.
        set +o pipefail
        yes n | ./jive-encoder "$flac" "$meta" --format "$fmt" --output-path "$out/"
        rc=${PIPESTATUS[1]}
        set -o pipefail
        [ "$rc" -eq 0 ] || fail "$fmt: jive-encoder exited $rc"
        [ -f "$file" ] || fail "$fmt: expected output $file not created"

        got_codec=$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of "default=noprint_wrappers=1:nokey=1" "$file")
        [ "$got_codec" = "${codec[$fmt]}" ] || fail "$fmt: codec $got_codec, expected ${codec[$fmt]}"

        got_rate=$(ffprobe -v error -select_streams a:0 -show_entries stream=sample_rate -of "default=noprint_wrappers=1:nokey=1" "$file")
        [ "$got_rate" = "${rate[$fmt]}" ] || fail "$fmt: sample rate $got_rate, expected ${rate[$fmt]}"

        title=$(tag_value title "$file")
        case "$title" in
            67:*) ;;
            *) fail "$fmt: title '$title' does not start with episode number '67:'" ;;
        esac
        for key in album artist track date comment; do
            val=$(tag_value "$key" "$file")
            [ -n "$val" ] || fail "$fmt: tag '$key' is missing or empty"
        done

        pics=$(ffprobe -v error -show_entries stream_disposition=attached_pic -of "default=noprint_wrappers=1:nokey=1" "$file" | grep -c '^1$' || true)
        [ "$pics" = "${cover[$fmt]}" ] || fail "$fmt: attached-picture count $pics, expected ${cover[$fmt]}"

        echo "PASS $fmt: codec=$got_codec rate=${got_rate}㎐ tags=ok cover=$pics"
    done

    echo "All formats passed."
