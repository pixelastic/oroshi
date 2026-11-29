package main

import (
	"context"
	"fmt"
	"os"
	"os/exec"

	tea "github.com/charmbracelet/bubbletea"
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
		cmd := exec.CommandContext(ctx, "bin-zsh", append([]string{"git-branch-push"}, pushArgs...)...)
		// Git LFS writes its progress on stdout, git writes its own on stderr.
		// Sharing one pipe keeps lines in write order for a single reader.
		pipeReader, pipeWriter, err := os.Pipe()
		if err != nil {
			p.Send(progress.ErrorMsg{Raw: err.Error()})
			p.Send(progress.DoneMsg{ExitCode: 1})
			return
		}
		defer func() { _ = pipeReader.Close() }()
		cmd.Stdout = pipeWriter
		cmd.Stderr = pipeWriter

		err = cmd.Start()
		// The child holds its own copy; closing ours lets the reader see EOF.
		_ = pipeWriter.Close()
		if err != nil {
			p.Send(progress.ErrorMsg{Raw: err.Error()})
			p.Send(progress.DoneMsg{ExitCode: 1})
			return
		}

		runner.StreamOutput(pipeReader, p.Send)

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
