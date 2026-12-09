package runner

import (
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/pixelastic/oroshi/scripts/src/git/git-branch-push-pretty/parser"
	"github.com/pixelastic/oroshi/scripts/src/git/git-branch-push-pretty/tui"
	"github.com/pixelastic/oroshi/scripts/src/git/lib/progress"
	"github.com/pixelastic/oroshi/scripts/src/git/lib/stream"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	tea "github.com/charmbracelet/bubbletea"
)

// --- Argument parsing ---

func TestParseArgsPassesThroughPositionalArgs(t *testing.T) {
	runner := mockRunner(map[string]string{})
	_, _, pushArgs, err := ParseArgs([]string{"main", "origin"}, runner)
	require.NoError(t, err)
	require.GreaterOrEqual(t, len(pushArgs), 2)
	assert.Equal(t, "main", pushArgs[0])
	assert.Equal(t, "origin", pushArgs[1])
}

func TestParseArgsAppendsProgressFlag(t *testing.T) {
	runner := mockRunner(map[string]string{})
	_, _, pushArgs, err := ParseArgs([]string{"main", "origin"}, runner)
	require.NoError(t, err)
	require.NotEmpty(t, pushArgs)
	assert.Equal(t, "--progress", pushArgs[len(pushArgs)-1])
}

func TestParseArgsResolvesBranchWhenMissing(t *testing.T) {
	runner := mockRunner(map[string]string{
		"git-branch-current": "feature\n",
		"git-remote-current": "origin\n",
	})
	branch, _, _, err := ParseArgs([]string{}, runner)
	require.NoError(t, err)
	assert.Equal(t, "feature", branch)
}

func TestParseArgsResolvesRemoteWhenMissing(t *testing.T) {
	runner := mockRunner(map[string]string{
		"git-branch-current": "main\n",
		"git-remote-current": "upstream\n",
	})
	_, remote, _, err := ParseArgs([]string{}, runner)
	require.NoError(t, err)
	assert.Equal(t, "upstream", remote)
}

func TestParseArgsUsesProvidedBranchWithoutResolving(t *testing.T) {
	calls := []string{}
	runner := func(name string, args ...string) (string, error) {
		if len(args) > 0 {
			calls = append(calls, args[0])
		}
		if len(args) > 0 && args[0] == "git-remote-current" {
			return "origin\n", nil
		}
		return "", nil
	}
	branch, _, _, err := ParseArgs([]string{"develop"}, runner)
	require.NoError(t, err)
	assert.Equal(t, "develop", branch)
	assert.NotContains(t, calls, "git-branch-current")
}

func TestParseArgsPassesThroughFlags(t *testing.T) {
	runner := mockRunner(map[string]string{
		"git-branch-current": "main\n",
		"git-remote-current": "origin\n",
	})
	_, _, pushArgs, err := ParseArgs([]string{"--force"}, runner)
	require.NoError(t, err)
	assert.Contains(t, pushArgs, "--force")
}

func TestParseArgsPassesRepoPathToBranchCurrent(t *testing.T) {
	var calls [][]string
	runner := func(name string, args ...string) (string, error) {
		calls = append(calls, args)
		if len(args) > 0 && args[0] == "git-branch-current" {
			return "feature\n", nil
		}
		if len(args) > 0 && args[0] == "git-remote-current" {
			return "origin\n", nil
		}
		return "", nil
	}
	_, _, _, err := ParseArgs([]string{"--repo", "/tmp/myrepo"}, runner)
	require.NoError(t, err)
	// Find the git-branch-current call
	for _, call := range calls {
		if len(call) > 0 && call[0] == "git-branch-current" {
			require.Len(t, call, 2, "git-branch-current should receive repo path")
			assert.Equal(t, "/tmp/myrepo", call[1])
			return
		}
	}
	t.Fatal("git-branch-current was never called")
}

func TestParseArgsPassesRepoPathToRemoteCurrent(t *testing.T) {
	var calls [][]string
	runner := func(name string, args ...string) (string, error) {
		calls = append(calls, args)
		if len(args) > 0 && args[0] == "git-branch-current" {
			return "main\n", nil
		}
		if len(args) > 0 && args[0] == "git-remote-current" {
			return "upstream\n", nil
		}
		return "", nil
	}
	_, _, _, err := ParseArgs([]string{"--repo", "/tmp/myrepo"}, runner)
	require.NoError(t, err)
	// Find the git-remote-current call
	for _, call := range calls {
		if len(call) > 0 && call[0] == "git-remote-current" {
			require.Len(t, call, 2, "git-remote-current should receive repo path")
			assert.Equal(t, "/tmp/myrepo", call[1])
			return
		}
	}
	t.Fatal("git-remote-current was never called")
}

func TestParseArgsWithoutRepoCallsBranchCurrentWithoutPath(t *testing.T) {
	var calls [][]string
	runner := func(name string, args ...string) (string, error) {
		calls = append(calls, args)
		if len(args) > 0 && args[0] == "git-branch-current" {
			return "main\n", nil
		}
		if len(args) > 0 && args[0] == "git-remote-current" {
			return "origin\n", nil
		}
		return "", nil
	}
	_, _, _, err := ParseArgs([]string{}, runner)
	require.NoError(t, err)
	for _, call := range calls {
		if len(call) > 0 && call[0] == "git-branch-current" {
			assert.Len(t, call, 1, "git-branch-current should not receive repo path")
			return
		}
	}
	t.Fatal("git-branch-current was never called")
}

func TestParseArgsWithoutRepoCallsRemoteCurrentWithoutPath(t *testing.T) {
	var calls [][]string
	runner := func(name string, args ...string) (string, error) {
		calls = append(calls, args)
		if len(args) > 0 && args[0] == "git-branch-current" {
			return "main\n", nil
		}
		if len(args) > 0 && args[0] == "git-remote-current" {
			return "origin\n", nil
		}
		return "", nil
	}
	_, _, _, err := ParseArgs([]string{}, runner)
	require.NoError(t, err)
	for _, call := range calls {
		if len(call) > 0 && call[0] == "git-remote-current" {
			assert.Len(t, call, 1, "git-remote-current should not receive repo path")
			return
		}
	}
	t.Fatal("git-remote-current was never called")
}

// --- Event to message conversion ---

func TestEventToMsgConvertsProgress(t *testing.T) {
	event := parser.Event{Type: parser.Progress, Phase: "Writing", Percentage: 50}
	msg := EventToMsg(event)
	pm, ok := msg.(progress.PhaseMsg)
	require.True(t, ok, "expected PhaseMsg, got %T", msg)
	assert.Equal(t, "Writing", pm.Phase)
	assert.Equal(t, 50, pm.Percentage)
}

func TestEventToMsgForwardsProgressDetail(t *testing.T) {
	event := parser.Event{Type: parser.Progress, Phase: "Uploading LFS objects", Percentage: 64, Detail: "256 MB"}
	pm, ok := EventToMsg(event).(progress.PhaseMsg)
	require.True(t, ok)
	assert.Equal(t, "256 MB", pm.Detail)
}

func TestEventToMsgConvertsError(t *testing.T) {
	event := parser.Event{Type: parser.Error, Raw: "rejected"}
	msg := EventToMsg(event)
	em, ok := msg.(progress.ErrorMsg)
	require.True(t, ok, "expected ErrorMsg, got %T", msg)
	assert.Equal(t, "rejected", em.Raw)
}

func TestEventToMsgConvertsUpToDate(t *testing.T) {
	event := parser.Event{Type: parser.UpToDate}
	msg := EventToMsg(event)
	assert.IsType(t, tui.UpToDateMsg{}, msg)
}

func TestEventToMsgReturnsNilForNoise(t *testing.T) {
	event := parser.Event{Type: parser.Noise}
	msg := EventToMsg(event)
	assert.Nil(t, msg)
}

func TestEventToMsgConvertsRefUpdateWithRefs(t *testing.T) {
	event := parser.Event{Type: parser.RefUpdate, FromRef: "abc1234", ToRef: "def5678"}
	msg := EventToMsg(event)
	rm, ok := msg.(tui.RefUpdateMsg)
	require.True(t, ok, "expected RefUpdateMsg, got %T", msg)
	assert.Equal(t, "abc1234", rm.FromRef)
	assert.Equal(t, "def5678", rm.ToRef)
}

func TestEventToMsgConvertsRemoteMessage(t *testing.T) {
	event := parser.Event{Type: parser.RemoteMessage, Raw: "https://github.com/user/repo/pull/new/feature"}
	msg := EventToMsg(event)
	rm, ok := msg.(tui.RemoteMessageMsg)
	require.True(t, ok, "expected RemoteMessageMsg, got %T", msg)
	assert.Equal(t, "https://github.com/user/repo/pull/new/feature", rm.Text)
}

func TestEventToMsgSkipsRefUpdateDestination(t *testing.T) {
	event := parser.Event{Type: parser.RefUpdate, Remote: "git@github.com:user/repo.git"}
	msg := EventToMsg(event)
	assert.Nil(t, msg)
}

// --- Output streaming ---

func TestStreamOutputSendsProgressMessages(t *testing.T) {
	input := "Counting objects: 100% (5/5), done.\n"
	messages := collectMessages(input)
	// LineMsg + PhaseMsg
	require.Len(t, messages, 2)
	raw, ok := messages[0].(stream.LineMsg)
	require.True(t, ok, "first should be LineMsg, got %T", messages[0])
	assert.False(t, raw.Overwrite)
	assert.IsType(t, progress.PhaseMsg{}, messages[1])
}

func TestStreamOutputSendsRawLineForNoise(t *testing.T) {
	input := "Delta compression using up to 18 threads\n"
	messages := collectMessages(input)
	// LineMsg only (noise produces no typed message)
	require.Len(t, messages, 1)
	raw, ok := messages[0].(stream.LineMsg)
	require.True(t, ok, "expected LineMsg, got %T", messages[0])
	assert.Equal(t, "Delta compression using up to 18 threads", raw.Line)
}

func TestStreamOutputSplitsOnCarriageReturn(t *testing.T) {
	input := "Counting objects: 50% (5/10)\rCounting objects: 100% (10/10)\n"
	messages := collectMessages(input)
	// 2x (LineMsg + PhaseMsg) = 4 messages
	require.Len(t, messages, 4)
	// CR-terminated line should have Overwrite=true
	firstRaw := messages[0].(stream.LineMsg)
	assert.True(t, firstRaw.Overwrite)
	first := messages[1].(progress.PhaseMsg)
	assert.Equal(t, 50, first.Percentage)
	// LF-terminated line should have Overwrite=false
	lastRaw := messages[2].(stream.LineMsg)
	assert.False(t, lastRaw.Overwrite)
	last := messages[3].(progress.PhaseMsg)
	assert.Equal(t, 100, last.Percentage)
}

func TestStreamOutputSendsPhaseMessage(t *testing.T) {
	tests := []struct {
		name       string
		input      string
		phase      string
		percentage int
	}{
		{"LFS progress", "Uploading LFS objects:  64% (5024/7809), 256 MB | 642 KB/s\n", "Uploading LFS objects", 64},
		{"LFS done", "Uploading LFS objects: 100% (40/40), 84 MB | 8.4 MB/s, done.\n", "Uploading LFS objects", 100},
		{"git phase", "Writing objects:  50% (5/10), 1.00 KiB | 1.00 MiB/s\n", "Writing objects", 50},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			phase := findPhaseMsg(t, collectMessages(tt.input))
			assert.Equal(t, tt.phase, phase.Phase)
			assert.Equal(t, tt.percentage, phase.Percentage)
		})
	}
}

func TestStreamOutputSendsNoTypedMessageForTrackingNoise(t *testing.T) {
	input := "branch 'x' set up to track 'origin/x'.\n"
	messages := collectMessages(input)
	require.Len(t, messages, 1)
	assert.IsType(t, stream.LineMsg{}, messages[0])
}

// --- helpers ---

func collectMessages(input string) []tea.Msg {
	var messages []tea.Msg
	StreamOutput(strings.NewReader(input), func(msg tea.Msg) { messages = append(messages, msg) }, 0)
	return messages
}

func findPhaseMsg(t *testing.T, messages []tea.Msg) progress.PhaseMsg {
	t.Helper()
	for _, msg := range messages {
		if phase, ok := msg.(progress.PhaseMsg); ok {
			return phase
		}
	}
	require.Fail(t, "no PhaseMsg found", "messages: %v", messages)
	return progress.PhaseMsg{}
}

func mockRunner(responses map[string]string) func(string, ...string) (string, error) {
	return func(name string, args ...string) (string, error) {
		if len(args) > 0 {
			if resp, ok := responses[args[0]]; ok {
				return resp, nil
			}
		}
		return "", nil
	}
}

// --- LFS byte progress ---

func lfsEvent(percentage int, bytes int64) parser.Event {
	return parser.Event{Type: parser.Progress, Phase: "Uploading LFS objects", Percentage: percentage, Bytes: bytes}
}

func TestWeightLFSProgressUsesUploadedBytesOverTotal(t *testing.T) {
	event := WeightLFSProgress(lfsEvent(0, 150_000_000), 300_000_000)
	assert.Equal(t, 50, event.Percentage)
}

func TestWeightLFSProgressStaysBelowFullUntilDone(t *testing.T) {
	event := WeightLFSProgress(lfsEvent(0, 301_000_000), 300_000_000)
	assert.Equal(t, 99, event.Percentage)
}

func TestWeightLFSProgressKeepsFinalLine(t *testing.T) {
	event := WeightLFSProgress(lfsEvent(100, 84_000_000), 300_000_000)
	assert.Equal(t, 100, event.Percentage)
}

func TestWeightLFSProgressKeepsPercentageWithoutTotal(t *testing.T) {
	event := WeightLFSProgress(lfsEvent(40, 150_000_000), 0)
	assert.Equal(t, 40, event.Percentage)
}

func TestWeightLFSProgressIgnoresGitPhases(t *testing.T) {
	event := parser.Event{Type: parser.Progress, Phase: "Writing objects", Percentage: 30}
	assert.Equal(t, 30, WeightLFSProgress(event, 300_000_000).Percentage)
}

func TestStreamOutputWeightsLFSProgressByBytes(t *testing.T) {
	var messages []tea.Msg
	input := "Uploading LFS objects:   0% (0/1), 150 MB | 5 MB/s\n"
	StreamOutput(strings.NewReader(input), func(msg tea.Msg) { messages = append(messages, msg) }, 300_000_000)
	assert.Equal(t, 50, findPhaseMsg(t, messages).Percentage)
}

func TestLFSTotalBytesSumsObjectSizes(t *testing.T) {
	dir := t.TempDir()
	oidA := strings.Repeat("a", 64)
	oidB := strings.Repeat("b", 64)
	for oid, size := range map[string]int{oidA: 10, oidB: 25} {
		path := filepath.Join(dir, oid[0:2], oid[2:4])
		require.NoError(t, os.MkdirAll(path, 0o755))
		require.NoError(t, os.WriteFile(filepath.Join(path, oid), make([]byte, size), 0o644))
	}
	run := func(name string, args ...string) (string, error) {
		if args[0] == "rev-parse" {
			return dir + "\n", nil
		}
		return "push " + oidA + " => a.bin\npush " + oidB + " => b.bin\n", nil
	}
	assert.Equal(t, int64(35), LFSTotalBytes(run, "feature", "origin"))
}

func TestLFSTotalBytesIsZeroWhenGitFails(t *testing.T) {
	run := func(string, ...string) (string, error) { return "", errors.New("boom") }
	assert.Zero(t, LFSTotalBytes(run, "feature", "origin"))
}

func TestWeightLFSProgressAppendsTotalToDetail(t *testing.T) {
	event := lfsEvent(0, 150_000_000)
	event.Detail = "150 MB"
	assert.Equal(t, "150 MB / 300 MB", WeightLFSProgress(event, 300_000_000).Detail)
}

func TestWeightLFSProgressAppendsTotalOnFinalLine(t *testing.T) {
	event := lfsEvent(100, 300_000_000)
	event.Detail = "300 MB"
	assert.Equal(t, "300 MB / 300 MB", WeightLFSProgress(event, 300_000_000).Detail)
}

func TestWeightLFSProgressFormatsTotalLikeGitLFS(t *testing.T) {
	cases := map[int64]string{
		512:           "512 B",
		2_300:         "2.3 KB",
		33_000_000:    "33 MB",
		1_500_000_000: "1.5 GB",
	}
	for total, expected := range cases {
		event := lfsEvent(0, 1)
		event.Detail = "1 B"
		assert.Equal(t, "1 B / "+expected, WeightLFSProgress(event, total).Detail)
	}
}

func TestWeightLFSProgressSkipsTotalWithoutUploadedSize(t *testing.T) {
	event := WeightLFSProgress(lfsEvent(0, 0), 300_000_000)
	assert.Empty(t, event.Detail)
}

// --- Submodule flag ---

func TestParseArgsKeepsIncludeSubmodulesOutOfPositionalArgs(t *testing.T) {
	var calls [][]string
	runner := func(name string, args ...string) (string, error) {
		calls = append(calls, args)
		return "resolved\n", nil
	}
	branch, remote, _, err := ParseArgs([]string{"--include-submodules"}, runner)
	require.NoError(t, err)
	assert.Equal(t, "resolved", branch)
	assert.Equal(t, "resolved", remote)
	assert.Len(t, calls, 2)
}

func TestParseArgsForwardsIncludeSubmodules(t *testing.T) {
	runner := mockRunner(map[string]string{})
	_, _, pushArgs, err := ParseArgs([]string{"main", "origin", "--include-submodules"}, runner)
	require.NoError(t, err)
	assert.Contains(t, pushArgs, "--include-submodules")
}

// --- Submodule notices ---

func TestEventToMsgConvertsSubmoduleNotice(t *testing.T) {
	msg := EventToMsg(parser.Event{Type: parser.SubmoduleNotice, Raw: "pushed lib/foo"})
	assert.Equal(t, tui.SubmoduleNoticeMsg{Text: "pushed lib/foo"}, msg)
}

func TestStreamOutputSendsSubmoduleNoticeWithoutProgress(t *testing.T) {
	messages := collectMessages("pushed lib/foo\nskipped lib/bar (dirty)\n")
	// LineMsg + SubmoduleNoticeMsg, twice
	require.Len(t, messages, 4)
	assert.Equal(t, tui.SubmoduleNoticeMsg{Text: "pushed lib/foo"}, messages[1])
	assert.Equal(t, tui.SubmoduleNoticeMsg{Text: "skipped lib/bar (dirty)"}, messages[3])
	for _, msg := range messages {
		assert.NotEqual(t, progress.PhaseMsg{}, msg)
	}
}
