package runner

import (
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"

	tea "github.com/charmbracelet/bubbletea"
	"github.com/pixelastic/oroshi/scripts/src/git/git-branch-push-pretty/parser"
	"github.com/pixelastic/oroshi/scripts/src/git/git-branch-push-pretty/tui"
	"github.com/pixelastic/oroshi/scripts/src/git/lib/progress"
	"github.com/pixelastic/oroshi/scripts/src/git/lib/stream"
)

// ParseArgs extracts branch/remote from user args, resolving defaults via runner.
// Returns: branch name, remote name, full args for git-branch-push (with --progress), error.
func ParseArgs(args []string, runner func(string, ...string) (string, error)) (string, string, []string, error) {
	var positional []string
	var flags []string
	repoPath := ""

	for i := 0; i < len(args); i++ {
		if strings.HasPrefix(args[i], "-") {
			flags = append(flags, args[i])
			// --repo takes a value argument
			if args[i] == "--repo" && i+1 < len(args) {
				i++
				flags = append(flags, args[i])
				repoPath = flags[len(flags)-1]
			}
		} else {
			positional = append(positional, args[i])
		}
	}

	branch := ""
	if len(positional) > 0 {
		branch = positional[0]
	}
	remote := ""
	if len(positional) > 1 {
		remote = positional[1]
	}

	if branch == "" {
		resolveArgs := []string{"git-branch-current"}
		if repoPath != "" {
			resolveArgs = append(resolveArgs, repoPath)
		}
		output, err := runner("bin-zsh", resolveArgs...)
		if err != nil {
			return "", "", nil, err
		}
		branch = strings.TrimSpace(output)
	}

	if remote == "" {
		resolveArgs := []string{"git-remote-current"}
		if repoPath != "" {
			resolveArgs = append(resolveArgs, repoPath)
		}
		output, err := runner("bin-zsh", resolveArgs...)
		if err != nil {
			return "", "", nil, err
		}
		remote = strings.TrimSpace(output)
	}

	pushArgs := append(args, "--progress")

	return branch, remote, pushArgs, nil
}

// EventToMsg converts a parser Event to a tui message, or nil for ignored events.
func EventToMsg(event parser.Event) tea.Msg {
	switch event.Type {
	case parser.Progress:
		return progress.PhaseMsg{Phase: event.Phase, Percentage: event.Percentage, Detail: event.Detail}
	case parser.Error:
		return progress.ErrorMsg{Raw: event.Raw}
	case parser.UpToDate:
		return tui.UpToDateMsg{}
	case parser.RefUpdate:
		// Ref update with commit hashes
		if event.FromRef != "" && event.ToRef != "" {
			return tui.RefUpdateMsg{FromRef: event.FromRef, ToRef: event.ToRef}
		}
		// Destination line (To <url>) — not needed by TUI
		return nil
	case parser.RemoteMessage:
		return tui.RemoteMessageMsg{Text: event.Raw}
	case parser.SubmoduleNotice:
		return tui.SubmoduleNoticeMsg{Text: event.Raw}
	default:
		return nil
	}
}

// WeightLFSProgress replaces the percentage of an LFS upload event, which Git
// LFS counts in files, with the uploaded bytes over the total. The result stays
// below 100 until Git LFS reports its final line. It also appends the total to
// the uploaded size. Other events, and any event without a known total, are
// returned unchanged.
func WeightLFSProgress(event parser.Event, totalBytes int64) parser.Event {
	if event.Type != parser.Progress || event.Phase != parser.LFSPhase || totalBytes <= 0 {
		return event
	}
	if event.Percentage < 100 {
		event.Percentage = int(min(event.Bytes*100/totalBytes, 99))
	}
	if event.Detail != "" {
		event.Detail += " / " + formatSize(totalBytes)
	}
	return event
}

// LFSTotalBytes returns the size of the LFS objects the push will upload, or 0
// when it cannot tell.
func LFSTotalBytes(run func(string, ...string) (string, error), branch, remote string) int64 {
	pending, err := run("git", "lfs", "push", "--dry-run", remote, branch)
	if err != nil {
		return 0
	}
	objectsDir, err := run("git", "rev-parse", "--git-path", "lfs/objects")
	if err != nil {
		return 0
	}
	objectsDir = strings.TrimSpace(objectsDir)

	var total int64
	for _, line := range strings.Split(pending, "\n") {
		fields := strings.Fields(line)
		if len(fields) < 2 || fields[0] != "push" || len(fields[1]) < 4 {
			continue
		}
		oid := fields[1]
		info, err := os.Stat(filepath.Join(objectsDir, oid[0:2], oid[2:4], oid))
		if err != nil {
			continue
		}
		total += info.Size()
	}
	return total
}

// StreamOutput reads the merged stdout and stderr of the push from a reader,
// splits it into lines, parses each line, and sends resulting TUI messages via
// the send function. A positive lfsTotalBytes makes the LFS upload progress
// follow bytes instead of files.
func StreamOutput(reader io.Reader, send func(tea.Msg), lfsTotalBytes int64) {
	stream.Read(reader, send, func(line string) tea.Msg {
		return EventToMsg(WeightLFSProgress(parser.ParseLine(line), lfsTotalBytes))
	})
}

var sizeUnits = []string{"B", "KB", "MB", "GB", "TB"}

// formatSize writes a byte count like Git LFS does: decimal units, with one
// decimal below 10.
func formatSize(bytes int64) string {
	value := float64(bytes)
	unit := 0
	for value >= 1000 && unit < len(sizeUnits)-1 {
		value /= 1000
		unit++
	}
	if unit > 0 && value < 10 {
		return fmt.Sprintf("%.1f %s", value, sizeUnits[unit])
	}
	return fmt.Sprintf("%.0f %s", value, sizeUnits[unit])
}
