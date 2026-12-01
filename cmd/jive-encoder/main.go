package main

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"

	tea "charm.land/bubbletea/v2"
	"github.com/alecthomas/kong"
	"github.com/charmbracelet/x/term"
	"github.com/linuxmatters/jive-encoder/internal/artwork"
	"github.com/linuxmatters/jive-encoder/internal/cli"
	"github.com/linuxmatters/jive-encoder/internal/encoder"
	"github.com/linuxmatters/jive-encoder/internal/ui"
)

// version is set via ldflags at build time: "dev" for local builds, the git
// tag (e.g. "v0.1.0") for releases.
var version = "dev"

// WorkflowMode selects how metadata is sourced: from Hugo frontmatter or from
// CLI flags alone.
type WorkflowMode int

const (
	// HugoMode reads metadata from an episode markdown file's frontmatter.
	HugoMode WorkflowMode = iota
	// StandaloneMode takes all metadata from CLI flags.
	StandaloneMode
)

var CLI struct {
	AudioFile string `arg:"" name:"audio-file" help:"Path to audio file (WAV, FLAC)" optional:""`
	EpisodeMD string `arg:"" name:"episode-md" help:"Path to episode markdown file (Hugo mode)" optional:""`

	// Metadata flags (standalone mode or Hugo overrides)
	Num        string `help:"Episode number"`
	Title      string `help:"Episode title"`
	Artist     string `help:"Artist name (defaults to 'Linux Matters' in Hugo mode)"`
	Album      string `help:"Album name (defaults to artist value if omitted)"`
	Date       string `help:"Release date (YYYY-MM-DD format)"`
	Comment    string `help:"Comment URL (defaults to 'https://linuxmatters.sh' in Hugo mode)"`
	Cover      string `help:"Cover art path"`
	OutputPath string `help:"Output file or directory path"`

	// Encoding options
	Format string `help:"Output format: mp3, aac, or opus" enum:"mp3,opus,aac" default:"mp3"`
	Stereo bool   `help:"Encode as stereo at the format's stereo bitrate (default: mono)"`
	// Version is hand-checked in run() rather than using kong.VersionFlag so the
	// styled cli.PrintVersion output (title banner + version) is preserved;
	// kong.VersionFlag prints only the bare version string and exits.
	Version bool `help:"Show version information"`
}

// detectMode reports whether the invocation is a Hugo or Standalone workflow.
func detectMode(episodeMD string) WorkflowMode {
	if isMarkdownPath(episodeMD) {
		return HugoMode
	}

	return StandaloneMode
}

func isMarkdownPath(p string) bool {
	return p != "" && strings.HasSuffix(strings.ToLower(p), ".md")
}

// sanitiseForFilename lowercases the string, replaces spaces with hyphens, and
// strips anything that is not alphanumeric, hyphen, underscore, or dot, so the
// result is safe to use as a filename.
func sanitiseForFilename(s string) string {
	s = strings.ReplaceAll(s, " ", "-")
	s = strings.ToLower(s)
	return strings.Map(func(r rune) rune {
		if (r >= 'a' && r <= 'z') || (r >= '0' && r <= '9') || r == '-' || r == '_' || r == '.' {
			return r
		}
		return -1
	}, s)
}

// generateFilename creates the output filename based on mode and metadata.
// cliArtist is the raw --artist flag value, used in Hugo mode to decide whether
// the default LMP prefix is overridden; artist is the resolved metadata artist.
// ext is the output file extension including the leading dot (e.g. ".mp3").
func generateFilename(mode WorkflowMode, num, artist, cliArtist, ext string) string {
	if mode == HugoMode {
		// Hugo mode: LMP{num}{ext} unless artist is overridden
		if cliArtist != "" && cliArtist != HugoDefaultArtist {
			sanitisedArtist := sanitiseForFilename(artist)
			return fmt.Sprintf("%s-%s%s", sanitisedArtist, num, ext)
		}
		return fmt.Sprintf("%s%s%s", HugoDefaultPrefix, num, ext)
	}

	// Standalone mode: {artist}-{num}{ext} or episode-{num}{ext} fallback
	if artist != "" {
		sanitisedArtist := sanitiseForFilename(artist)
		return fmt.Sprintf("%s-%s%s", sanitisedArtist, num, ext)
	}

	return fmt.Sprintf("episode-%s%s", num, ext)
}

// resolveOutputPath determines final output file path. outputPath is the raw
// --output-path flag value; cliArtist is the raw --artist flag value passed
// through to generateFilename; ext is the output file extension including the
// leading dot.
func resolveOutputPath(mode WorkflowMode, num, artist, cliArtist, ext, outputPath string) (string, error) {
	if outputPath == "" {
		// No path given: write a generated filename in the current directory.
		filename := generateFilename(mode, num, artist, cliArtist, ext)
		return filename, nil
	}

	stat, err := os.Stat(outputPath)
	if err == nil {
		if stat.IsDir() {
			filename := generateFilename(mode, num, artist, cliArtist, ext)
			return filepath.Join(outputPath, filename), nil
		}
		return outputPath, nil
	}

	// A trailing path separator on a non-existent path means the user meant a
	// directory, which must already exist; treat the absence as an error.
	if os.IsPathSeparator(outputPath[len(outputPath)-1]) {
		return "", fmt.Errorf("output directory does not exist: %s", outputPath)
	}

	// Treat the path as a file; its parent directory must exist.
	dir := filepath.Dir(outputPath)
	if dir != "." && dir != "" {
		if stat, err := os.Stat(dir); err != nil || !stat.IsDir() {
			return "", fmt.Errorf("output directory does not exist: %s", dir)
		}
	}

	return outputPath, nil
}

// EncodeRequest carries everything the encode pipeline needs, sourced from the
// CLI flags by the caller so encode itself reads no package-level state.
type EncodeRequest struct {
	Mode         WorkflowMode
	Metadata     encoder.Metadata
	CoverArtPath string
	OutputPath   string
	AudioFile    string
	EpisodeMD    string
	Format       string
	Stereo       bool
}

// printEncodePlan prints the pre-encode summary: the request metadata lines and
// the encoder's resolved input-info line. enc must already be initialised, since
// the input line reads enc.GetInputInfo().
func printEncodePlan(req EncodeRequest, enc *encoder.Encoder) {
	cli.PrintSuccessLabel("Ready to encode:", fmt.Sprintf("%s -> %s", req.AudioFile, strings.ToUpper(req.Format)))
	cli.PrintLabelValue("• Episode:", fmt.Sprintf("%s - %s", req.Metadata.EpisodeNumber, req.Metadata.Title))
	if req.Mode == HugoMode {
		cli.PrintLabelValue("• Episode markdown:", req.EpisodeMD)
	}
	cli.PrintLabelValue("• Output:", req.OutputPath)
	channelLabel := "Mono"
	if req.Stereo {
		channelLabel = "Stereo"
	}
	cli.PrintLabelValue("• Encoding mode:", fmt.Sprintf("%s %dkbps", channelLabel, enc.Bitrate()))

	sampleRate, channels, format := enc.GetInputInfo()
	channelMode := encoder.FormatChannelMode(channels)
	cli.PrintLabelValue("• Input:", fmt.Sprintf("%s %d㎐ %s", format, sampleRate, channelMode))
}

// encodeOutcome reports how the Bubbletea encoding UI finished. err is non-nil
// when the run failed; partialFile is true when that failure left a truncated
// output file that the caller must discard (cancel or encode error, but not a UI error).
type encodeOutcome struct {
	err         error
	partialFile bool
}

// runEncodeUI drives the Bubbletea encoding UI to completion. It detects a TTY,
// builds the matching program, runs it, and reports the resolved outcome. The
// caller owns partial-file cleanup, guided by outcome.partialFile.
func runEncodeUI(enc *encoder.Encoder, outputMode string, outputBitrate int) encodeOutcome {
	// Drive the TUI only on a real terminal. Without a TTY the renderer is
	// disabled so no ANSI box-drawing or cursor escapes reach the pipe.
	isTTY := term.IsTerminal(os.Stdout.Fd())
	encodeModel := ui.NewEncodeModel(enc, outputMode, outputBitrate, !isTTY)
	var p *tea.Program
	if isTTY {
		p = tea.NewProgram(encodeModel, tea.WithFPS(60))
	} else {
		// WithoutRenderer stops output; WithInput(nil) stops Bubbletea
		// opening /dev/tty for input, which would fail in a pipe or CI.
		p = tea.NewProgram(encodeModel, tea.WithoutRenderer(), tea.WithInput(nil))
	}

	finalModel, err := p.Run()
	if err != nil {
		// A UI failure leaves no truncated output file to discard.
		return encodeOutcome{err: fmt.Errorf("UI error: %w", err)}
	}

	if encModel, ok := finalModel.(*ui.EncodeModel); ok {
		if encModel.Cancelled() {
			// User interrupted with Ctrl+C. Encode has already returned (the model
			// quits only after EncodingCompleteMsg), so the caller's deferred Close
			// is safe. Report the interrupt; the caller discards the truncated file.
			return encodeOutcome{err: errors.New("encoding cancelled"), partialFile: true}
		}
		if encModel.Error() != nil {
			return encodeOutcome{err: fmt.Errorf("encoding failed: %w", encModel.Error()), partialFile: true}
		}
	}

	// tea.Printf/Println no-op under WithoutRenderer, so emit the encode-stage
	// line directly from here when running without a TTY. This mirrors the TTY
	// completeView (which reports the encode finishing, not the whole job);
	// stats extraction still follows, and the final-artefact line marks success.
	if !isTTY {
		fmt.Println("Audio encoded, extracting statistics...")
	}

	return encodeOutcome{}
}

// extractStats finishes the job after a successful encode: tags and cover art
// are written by the encoder during Initialize/Encode, so this only extracts
// file statistics. The returned partial flag is true when the output file was written
// successfully but stats extraction failed; in that case stats is nil.
func extractStats(req EncodeRequest, enc *encoder.Encoder) (stats *encoder.FileStats, partial bool) {
	cli.PrintSuccessLabel("Complete:", req.OutputPath)

	// Reuse the encoder's duration so stats do not re-open the output file.
	durationSecs := enc.GetDurationSecs()
	stats, err := encoder.GetFileStats(req.OutputPath, durationSecs)
	if err != nil {
		cli.PrintWarning(fmt.Sprintf("Could not extract file statistics: %v", err))
		return nil, true
	}

	return stats, false
}

// encode orchestrates the full encoding pipeline: scale cover art, create and
// initialise the encoder, print the plan, run the Bubbletea UI, handle the
// outcome, then extract file statistics. The returned partial flag is true
// when the output file was written successfully but stats extraction failed;
// in that case stats is nil and error is nil.
func encode(req EncodeRequest) (stats *encoder.FileStats, partial bool, err error) {
	// The encoder embeds the cover as an attached-picture stream during
	// Initialize/Encode, so the scaled bytes must exist before Initialize.
	var coverArt []byte
	if req.CoverArtPath != "" {
		coverArt, err = artwork.ScaleCoverArt(req.CoverArtPath)
		if err != nil {
			return nil, false, fmt.Errorf("failed to process cover art: %w", err)
		}
	}

	enc, err := encoder.New(encoder.Config{
		InputPath:  req.AudioFile,
		OutputPath: req.OutputPath,
		Format:     req.Format,
		Stereo:     req.Stereo,
		CoverArt:   coverArt,
		Metadata:   req.Metadata,
	})
	if err != nil {
		return nil, false, fmt.Errorf("failed to create encoder: %w", err)
	}
	defer enc.Close()

	if err := enc.Initialize(); err != nil {
		return nil, false, fmt.Errorf("failed to initialize encoder: %w", err)
	}

	printEncodePlan(req, enc)

	outcome := runEncodeUI(enc, enc.ChannelMode(), enc.Bitrate())
	if outcome.err != nil {
		if outcome.partialFile {
			// Close the encoder before removing the output file so Windows
			// releases any open handle. Close is idempotent, so the deferred
			// Close remains a safe no-op.
			enc.Close()
			os.Remove(req.OutputPath)
		}
		return nil, false, outcome.err
	}

	stats, partial = extractStats(req, enc)
	return stats, partial, nil
}

func main() {
	os.Exit(run())
}

func run() int {
	ctx := kong.Parse(&CLI,
		kong.Name("jive-encoder"),
		kong.Description("Drop the mix, ship the show—metadata, cover art, and all."),
		kong.Vars{"version": version},
		kong.UsageOnError(),
		kong.Help(cli.StyledHelpPrinter),
	)

	return dispatch(ctx)
}

// dispatch runs the post-parse argument logic and returns the process exit code.
// It is split from run() so tests can drive it with a kong context built from an
// explicit argument slice, without kong.Parse reading the test binary's os.Args.
func dispatch(ctx *kong.Context) int {
	if CLI.Version {
		cli.PrintVersion(version)
		return 0
	}

	// --help and --version already exited above; a bare invocation with no audio
	// file is a usage error, so print usage and exit non-zero.
	if CLI.AudioFile == "" {
		cli.PrintError("audio file argument is required")
		_ = ctx.PrintUsage(false)
		return 1
	}

	mode := detectMode(CLI.EpisodeMD)
	opts := CLIOptions{
		EpisodeMD: CLI.EpisodeMD,
		Num:       CLI.Num,
		Title:     CLI.Title,
		Artist:    CLI.Artist,
		Album:     CLI.Album,
		Date:      CLI.Date,
		Comment:   CLI.Comment,
		Cover:     CLI.Cover,
	}
	wf := newWorkflow(mode, opts)

	// Audio-file existence is mode-independent, so check it once here before
	// the mode-specific workflow validation.
	if _, err := os.Stat(CLI.AudioFile); err != nil {
		cli.PrintError(fmt.Errorf("audio file not accessible: %w", err).Error())
		return 1
	}

	if err := wf.Validate(); err != nil {
		cli.PrintError(err.Error())
		return 1
	}

	metadata, coverArtPath, err := wf.CollectMetadata()
	if err != nil {
		cli.PrintError(err.Error())
		return 1
	}

	outputPath, err := resolveOutputPath(mode, metadata.EpisodeNumber, metadata.Artist, CLI.Artist, encoder.ExtensionFor(CLI.Format), CLI.OutputPath)
	if err != nil {
		cli.PrintError(fmt.Sprintf("Failed to resolve output path: %v", err))
		return 1
	}

	stats, partial, err := encode(EncodeRequest{
		Mode:         mode,
		Metadata:     metadata,
		CoverArtPath: coverArtPath,
		OutputPath:   outputPath,
		AudioFile:    CLI.AudioFile,
		EpisodeMD:    CLI.EpisodeMD,
		Format:       CLI.Format,
		Stereo:       CLI.Stereo,
	})
	if err != nil {
		cli.PrintError(err.Error())
		return 1
	}

	// Encoding succeeded but stats extraction failed, so skip PostEncode.
	if partial {
		return 0
	}

	if err := wf.PostEncode(stats); err != nil {
		cli.PrintError(err.Error())
		return 1
	}

	return 0
}
