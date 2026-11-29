// Package progress is the bubbletea model of a progress bar fed by a process
// output stream.
package progress

import (
	"fmt"
	"strconv"
	"strings"

	bubbleprogress "github.com/charmbracelet/bubbles/progress"
	"github.com/charmbracelet/bubbles/spinner"
	tea "github.com/charmbracelet/bubbletea"
	"github.com/charmbracelet/lipgloss"
	"github.com/pixelastic/oroshi/scripts/src/git/lib/stream"
)

const rawSeparator = "───────────────────────────────────────"

// interruptedExitCode is the shell convention for a process stopped by Ctrl+C.
const interruptedExitCode = 130

// PhaseMsg carries progress data from parsed git stderr events.
type PhaseMsg struct {
	Phase      string
	Percentage int
	Detail     string
}

// DoneMsg signals the subprocess has exited.
type DoneMsg struct {
	ExitCode int
}

// ErrorMsg carries a raw error line from git stderr.
type ErrorMsg struct {
	Raw string
}

// Model is the bubbletea model for the progress bar.
type Model struct {
	phase      string
	detail     string
	percentage int
	started    bool
	bar        bubbleprogress.Model
	spinner    spinner.Model
	preparing  string
	errors     []string
	exitCode   int
	done       bool
	rawLines   []string
	showRaw    bool
	termWidth  int
}

// ExitCode returns the subprocess exit code after DoneMsg is received.
func (m Model) ExitCode() int {
	return m.exitCode
}

// Errors returns accumulated error lines for the caller to print to stderr.
func (m Model) Errors() []string {
	return m.errors
}

// FailureOutput returns the raw stderr when the subprocess failed without any
// classified error, so the caller can print what git actually said.
func (m Model) FailureOutput() string {
	if m.exitCode == 0 || len(m.errors) > 0 {
		return ""
	}
	return m.RawOutput()
}

// RawOutput returns every raw line of the stream, whether or not the process
// failed.
func (m Model) RawOutput() string {
	return strings.Join(m.rawLines, "\n")
}

// RawPanel returns the raw output panel content if the panel was open, empty string otherwise.
// Includes the separator to match the in-TUI visual.
func (m Model) RawPanel() string {
	if !m.showRaw || len(m.rawLines) == 0 {
		return ""
	}
	return rawSeparator + "\n" + strings.Join(m.rawLines, "\n")
}

// New creates a progress model with the given ANSI color index for the bar.
func New(ansiColor int) Model {
	bar := bubbleprogress.New(
		bubbleprogress.WithSolidFill(strconv.Itoa(ansiColor)),
		bubbleprogress.WithoutPercentage(),
	)
	return Model{bar: bar}
}

// WithPreparing shows an animated spinner followed by the label until the first
// PhaseMsg arrives. An empty label disables the spinner. The parent model must
// return Init from its own Init and forward spinner.TickMsg to Update.
func (m Model) WithPreparing(label string) Model {
	m.spinner = spinner.New(spinner.WithSpinner(spinner.Dot))
	m.preparing = label
	return m
}

// Init implements tea.Model. It starts the spinner when a preparing label is set.
func (m Model) Init() tea.Cmd {
	if m.preparing == "" {
		return nil
	}
	return m.spinner.Tick
}

// Update handles the messages of the progress bar and ignores the others.
// It returns the concrete Model instead of a tea.Model.
func (m Model) Update(msg tea.Msg) (Model, tea.Cmd) {
	switch msg := msg.(type) {
	case tea.KeyMsg:
		if msg.Type == tea.KeyCtrlC {
			m.exitCode = interruptedExitCode
			m.done = true
			return m, tea.Quit
		}
		if msg.Type == tea.KeyCtrlO {
			m.showRaw = !m.showRaw
		}
	case PhaseMsg:
		m.phase = msg.Phase
		m.detail = msg.Detail
		m.percentage = msg.Percentage
		m.started = true
	case spinner.TickMsg:
		if m.started || m.preparing == "" {
			return m, nil
		}
		var cmd tea.Cmd
		m.spinner, cmd = m.spinner.Update(msg)
		return m, cmd
	case ErrorMsg:
		m.errors = append(m.errors, msg.Raw)
	case stream.LineMsg:
		if msg.Overwrite && len(m.rawLines) > 0 {
			m.rawLines[len(m.rawLines)-1] = msg.Line
		} else {
			m.rawLines = append(m.rawLines, msg.Line)
		}
	case tea.WindowSizeMsg:
		m.termWidth = msg.Width
	case DoneMsg:
		m.exitCode = msg.ExitCode
		m.done = true
		return m, tea.Quit
	}
	return m, nil
}

const (
	maxBarWidth = 40
	minBarWidth = 10
)

// barWidth computes the progress bar width from terminal width minus the suffix,
// capped at maxBarWidth (default bubbles width).
func (m Model) barWidth() int {
	if m.termWidth == 0 {
		return maxBarWidth
	}
	// "  " + pct (4 chars max "100%") + "  " + phase + "  " + hint (14 chars)
	suffix := 2 + 4 + 2 + len(m.phase) + 2 + 14
	if m.detail != "" {
		// "  " + detail
		suffix += 2 + len(m.detail)
	}
	width := m.termWidth - suffix
	if width > maxBarWidth {
		width = maxBarWidth
	}
	if width < minBarWidth {
		width = minBarWidth
	}
	return width
}

// View renders the bar, and the raw panel when open. Until the first PhaseMsg it
// renders the preparing spinner, if any. It is empty after DoneMsg.
func (m Model) View() string {
	if m.done {
		return ""
	}
	if !m.started {
		if m.preparing == "" {
			return ""
		}
		return m.spinner.View() + " " + m.preparing
	}
	m.bar.Width = m.barWidth()
	line := fmt.Sprintf("%s  %3d%%  %s", m.bar.ViewAs(float64(m.percentage)/100.0), m.percentage, m.phase)
	faint := lipgloss.NewStyle().Faint(true)
	if m.detail != "" {
		line += "  " + faint.Render(m.detail)
	}
	if !m.showRaw {
		line += "  " + faint.Render("ctrl+o raw log")
	}
	if m.showRaw && len(m.rawLines) > 0 {
		line += "\n" + rawSeparator + "\n" + strings.Join(m.rawLines, "\n")
	}
	return line
}
