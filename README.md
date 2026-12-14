# ascii-crush

Zero-capability ASCII art for Crush programs: figlet-style banner
text, framed boxes, labeled rules, and built-in sprites. A pure
string-in/string-out library capsule plus a small CLI. No ANSI
color (the `table` and `screen` registry capsules own terminal
styling and frame buffers; this one is art).

Status: **v0.1.0**.

## Examples

Library banner:

```crush
import ascii { ascii_banner }

fn main() {
    print(ascii_banner("HI", "block"))
    return
}
```

```text
#   # #####
#   #   #
#####   #
#   #   #
#   # #####
```

Library box and rule:

```crush
import ascii { ascii_box, ascii_rule }

fn main() {
    print(ascii_rule(24, "gate"))
    print(ascii_box("hello" + str.chr(10) + "world!", "rounded"))
    return
}
```

```text
--------- gate ---------
╭────────╮
│ hello  │
│ world! │
╰────────╯
```

CLI:

```sh
crush-run run -L src src/cli.crush -- banner --font mini "Hi, nix!"
printf 'hello\nworld!\n' | crush-run run -L src src/cli.crush -- box --style double
crush-run run -L src src/cli.crush -- art cat
```

```text
| |  _          |\ |  _  \ /  |
|_|  |   ,      | \|  |   X   |
| | _|_ /       |  | _|_ / \  .
╔════════╗
║ hello  ║
║ world! ║
╚════════╝
 /\_/\
( o.o )
 > ^ <
```

## API

- `ascii_banner(text, font)` — big letters. Fonts: `block`
  (5 rows) and `mini` (3 rows). Charset: A-Z, 0-9, space and
  `. , ! ? ' - : /`; lowercase maps to uppercase; any other
  character (including non-ASCII) renders as the `?` glyph.
  Glyphs are joined with one space column, trailing spaces are
  trimmed per row, and empty text renders as `""`.
- `ascii_box(text, style)` — frame multi-line text. Styles:
  `ascii` (`+-+|`), `rounded`, `double`, `heavy` (Unicode
  box-drawing). One space of padding each side; lines padded to
  equal width, measured in characters, not bytes. A trailing
  newline adds no empty framed line; empty text frames one
  empty line.
- `ascii_rule(width, label)` — a horizontal rule of exactly
  `width` characters. A non-empty label is centered as
  ` label ` (extra fill on the right when the split is odd).
  When `width < label length + 4`, the label alone is returned
  so it is never clipped. Empty label and `width < 1` give `""`.
- `ascii_art(name)` — a built-in sprite: `cat`, `coffee`,
  `heart`, `rocket`, `star`. `ascii_art_names()` lists them.

Results never end with a newline; `print` adds one. Errors are
returned, not thrown: an unknown font, style or sprite name
gives a string starting with `error:` (for example
`error: unknown font: nope (try: block, mini)`), so callers can
print it and exit 1.

## CLI

```text
cli.crush banner [--font block|mini] TEXT...
cli.crush box [--style ascii|rounded|double|heavy] < text
cli.crush rule WIDTH [LABEL...]
cli.crush art NAME
cli.crush art --list
cli.crush --help
```

Exit 0 on success, 1 on a usage error or unknown font/style/art,
with one `error: ...` line.

## Capabilities

None. The library and the CLI need zero grants (`sys.args` and
`io.read_line` are ambient); `run-tests.sh` audits both files
with `crush-run caps` and fails if either lists a grant.

## Tests

```sh
bash run-tests.sh
```

Capability audit, crush-test suite (golden renders pinning the
full charset in both fonts, box styles, rules, sprites, error
cases, non-ASCII input), CLI fixture checks, and
`crush-pkg check`.

License: MIT OR Apache-2.0.
