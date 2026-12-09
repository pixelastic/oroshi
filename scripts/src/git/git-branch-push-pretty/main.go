package main

import (
	"context"
	"fmt"
	"os"
	"os/exec"
	"syscall"

	tea "github.com/charmbracelet/bubbletea"
	"github.com/creack/pty"
	"github.com/pixelastic/oroshi/scripts/src/git/git-branch-push-pretty/runner"
	"github.com/pixelastic/oroshi/scripts/src/git/git-branch-push-pretty/tui"
	"github.com/pixelastic/oroshi/scripts/src/git/lib/progress"
	"github.com/pixelastic/oroshi/scripts/src/git/lib/theme"
)

func main() {
	args := os.Args[1:]

	for _, arg := range args {
		if arg == "--help" || arg == "-h" {
			printUsage()
			return
		}
	}

	oroshiRoot := os.Getenv("OROSHI_ROOT")
	if oroshiRoot == "" {
		fmt.Fprintln(os.Stderr, "OROSHI_ROOT not set")
		os.Exit(1)
	}

	cmdRunner := func(name string, args ...string) (string, error) {
		out, err := exec.Command(name, args...).Output()
		return string(out), err
	}

	branch, remote, pushArgs, err := runner.ParseArgs(args, cmdRunner)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	th, err := theme.Load(oroshiRoot, cmdRunner)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	branchColor, err := th.BranchColor(branch)
	if err != nil {
		branchColor = 7 // fallback to white
	}

	remoteColor, err := th.RemoteColor(remote)
	if err != nil {
		remoteColor = 7 // fallback to white
	}

	model := tui.NewWithSummary(tui.Config{
		BranchName:  branch,
		RemoteName:  remote,
		BranchColor: branchColor,
		RemoteColor: remoteColor,
	})

	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()

	p := tea.NewProgram(model)

	go func() {
		// Measured before the push starts, while the preparing spinner shows.
		lfsTotalBytes := runner.LFSTotalBytes(cmdRunner, branch, remote)

		cmd := exec.CommandContext(ctx, "bin-zsh", append([]string{"git-branch-push"}, pushArgs...)...)
		// The pseudo-terminal makes the command a session leader, so signaling the
		// whole process group stops git and git-lfs with it.
		cmd.Cancel = func() error { return syscall.Kill(-cmd.Process.Pid, syscall.SIGTERM) }
		// Git LFS writes its progress on stdout, git writes its own on stderr.
		// Git LFS only reports progress live to a terminal, so the push runs in a
		// pseudo-terminal. It also merges both streams in write order for a single
		// reader. The wide window keeps progress lines from wrapping.
		terminal, err := pty.StartWithSize(cmd, &pty.Winsize{Rows: 50, Cols: 200})
		if err != nil {
			p.Send(progress.ErrorMsg{Raw: err.Error()})
			p.Send(progress.DoneMsg{ExitCode: 1})
			return
		}
		defer func() { _ = terminal.Close() }()

		// Reading a closed pseudo-terminal fails with EIO, which ends the stream.
		runner.StreamOutput(terminal, p.Send, lfsTotalBytes)

		exitCode := 0
		if err := cmd.Wait(); err != nil {
			if exitErr, ok := err.(*exec.ExitError); ok {
				exitCode = exitErr.ExitCode()
			} else {
				exitCode = 1
			}
		}
		p.Send(progress.DoneMsg{ExitCode: exitCode})
	}()

	finalModel, err := p.Run()
	cancel() // kill subprocess if TUI exits (Ctrl+C)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	m := finalModel.(tui.Model)
	if m.ExitCode() != 0 {
		fmt.Fprint(os.Stderr, m.SubmoduleNotices())
	}
	for _, line := range m.Errors() {
		fmt.Fprintln(os.Stderr, line)
	}
	if failure := m.FailureOutput(); failure != "" {
		fmt.Fprintln(os.Stderr, failure)
	}
	if rawPanel := m.RawPanel(); rawPanel != "" {
		fmt.Println(rawPanel)
	}
	if summary := m.Summary(); summary != "" && len(m.Errors()) == 0 {
		fmt.Println(summary)
	}
	os.Exit(m.ExitCode())
}

func printUsage() {
	fmt.Println("Usage: git-branch-push-pretty [options]")
	fmt.Println("  Pretty TUI wrapper around git push")
	os.Exit(0)
}
