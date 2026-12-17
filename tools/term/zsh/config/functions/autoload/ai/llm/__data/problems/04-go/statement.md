Write a Go function that merges labeled time slots.

The file is part of the package `slots`. It defines this type and the function
`Merge`:

```go
type Slot struct {
    Start int
    End   int
    Label string
}

func Merge(slots []Slot) []Slot
```

`Start` and `End` are in minutes. `Merge` follows these rules:

- Two slots with the same `Label` that overlap or touch are merged into one
  slot. It starts at the earliest `Start` and ends at the latest `End`. Slots
  that touch are slots where the `End` of one is equal to the `Start` of the
  other
- Slots with different labels are never merged, even if they overlap
- The result is sorted by `Start`, then by `Label`
- `Merge` does not modify the slice it receives
- With no slots, `Merge` returns an empty result

The slots can come in any order. Use only the Go standard library.

Answer with the complete Go file only: the package clause, the imports, the type
`Slot` and the function `Merge`. Do not add any text before or after it.
