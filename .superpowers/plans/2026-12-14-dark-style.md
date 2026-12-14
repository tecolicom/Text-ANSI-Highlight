# The default style for a dark background Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** hydrangea is the default style of pandoc and skylighting on a
dark background, told by `new(mode => ...)` or by `TERM_BGCOLOR`.

**Architecture:** `Text::ANSI::Highlight` tells the mode (given, or
from `TERM_BGCOLOR`) and gives it to the highlighter in `$MODE` of its
package, as `$STYLE` and `$ANSICOLOR` in `_call`.
`Text::ANSI::Highlight::skylighting::style` takes the mode and chooses
the default style by it; pandoc uses it as well and passes its own
`$MODE`.

**Tech Stack:** Perl 5.16, Minilla, Test::More.

**Spec:** `.superpowers/specs/2026-12-14-dark-style-design.md`

## Global Constraints

- Modes: `light` and `dark`; another value dies, as `ansicolor` does
  (`croak "$mode: invalid mode"`).
- Dark when the luminance of `TERM_BGCOLOR` is under 50; light
  otherwise, without it, and for a form which is not known.
- Forms of `TERM_BGCOLOR`: `#RRGGBB` (`#` can be left out), `#RGB`,
  `R,G,B`, `555` (216 colors); luminance `(30R + 59G + 11B) / 255`,
  integer, as `Getopt::EX::termcolor`.  No dependency on it.
- Default styles: `$DEFAULT_STYLE = 'ajisai'` (light),
  `$DEFAULT_DARK_STYLE = 'hydrangea'` (dark), in
  `Text::ANSI::Highlight::skylighting`.
- A style which is given is used in both modes.
- The terminal is not asked; `TERM_LUMINANCE` is not read;
  sourcehighlight is as it is.
- The tests delete `TERM_BGCOLOR` from the environment in `BEGIN`
  unless a test sets it, so that they do not depend on the terminal
  which runs them (as `t/08_ansicolor.t` does for `COLORTERM`).
- Changes and cpanfile are not committed (Minilla).

## Review Focus

- `TERM_BGCOLOR` with spaces or lower case hex (`#282c34`): lower case
  is dark; a value with spaces is light, not a warning.
- The existing tests in a dark terminal: they expect ajisai colors
  (`t/08_ansicolor.t` `#a020a0`), so each test file which checks colors
  of the default style deletes `TERM_BGCOLOR` — Task 1 Step 1 adds it.
- pandoc in 16 colors (`ansicolor => 16`) in dark: hydrangea goes to
  `--highlight-style` as well.
- A style given with the name (`pandoc:haddock`) in dark stays haddock.
- `mode => 'light'` with a dark `TERM_BGCOLOR`: light wins.

---

### Task 1: The mode, and the default style by it

**Files:**
- Modify: `lib/Text/ANSI/Highlight.pm` (`new` ~80-108, accessors ~110,
  `_call` ~118-124, POD of `new` ~697-720 and STYLES ~622-650)
- Modify: `lib/Text/ANSI/Highlight/skylighting.pm` (`$DEFAULT_STYLE`
  ~30, `style` ~47-50, `style_option` ~55, `theme_spec` ~87)
- Modify: `lib/Text/ANSI/Highlight/pandoc.pm` (`$STYLE` ~33, the calls
  of `skylighting::style` ~48 and `theme_spec` ~97)
- Modify: `t/08_ansicolor.t`, `t/06_style.t` and any test which checks
  the colors of the default style: delete `TERM_BGCOLOR` in `BEGIN`
- Create: `t/09_mode.t`

**Interfaces:**
- Produces:
  - `Text::ANSI::Highlight::background_mode() -> 'light' | 'dark'`
    (from `$ENV{TERM_BGCOLOR}`)
  - `new(..., mode => 'light' | 'dark')`; accessor `$obj->mode`
    (the value given, or undef)
  - `$Text::ANSI::Highlight::<module>::MODE` for the call:
    `$obj->{mode} // background_mode()`
  - `skylighting::style($style, $mode)`, `skylighting::theme_spec($style, $mode)`;
    `$DEFAULT_DARK_STYLE = 'hydrangea'`

- [ ] **Step 1: Write the failing tests** in `t/09_mode.t`
  (`BEGIN { delete @ENV{qw(COLORTERM ANSICOLOR_RGB24 TERM_BGCOLOR)} }`;
  and the same `delete $ENV{TERM_BGCOLOR}` added to the `BEGIN` of
  `t/06_style.t` and `t/08_ansicolor.t`):

```perl
my $mode = \&Text::ANSI::Highlight::background_mode;
for ([ undef, 'light' ], [ '#282C34', 'dark' ], [ '#282c34', 'dark' ],
     [ '282C34', 'dark' ], [ '#FFFFFF', 'light' ], [ '#222', 'dark' ],
     [ '#EEE', 'light' ], [ '40,44,52', 'dark' ], [ '000', 'dark' ],
     [ '555', 'light' ], [ 'black', 'light' ], [ '# 28 2C 34', 'light' ]) {
    local $ENV{TERM_BGCOLOR} = $_->[0];
    delete $ENV{TERM_BGCOLOR} unless defined $_->[0];
    is $mode->(), $_->[1], 'TERM_BGCOLOR=' . ($_->[0] // 'none');
}
# 50 is light: #808080 is 50
{ local $ENV{TERM_BGCOLOR} = '#808080'; is $mode->(), 'light', '50: light' }
{ local $ENV{TERM_BGCOLOR} = '#7F7F7F'; is $mode->(), 'dark', '49: dark' }

is(Text::ANSI::Highlight->new('pandoc')->mode, undef, 'mode: not given');
is(Text::ANSI::Highlight->new('pandoc', mode => 'dark')->mode, 'dark', 'mode => dark');
ok !eval { Text::ANSI::Highlight->new('pandoc', mode => 'gray'); 1 }, 'gray dies';
like $@, qr/mode/, 'gray: the message';

my $style = \&Text::ANSI::Highlight::skylighting::style;
like $style->(undef, 'dark'), qr/hydrangea\.theme\z/, 'dark: hydrangea';
like $style->(undef, 'light'), qr/ajisai\.theme\z/, 'light: ajisai';
like $style->(undef), qr/ajisai\.theme\z/, 'no mode: ajisai';
is $style->('haddock', 'dark'), 'haddock', 'a style in dark';
```

  and, for each of pandoc and skylighting which is available (as in
  `t/08_ansicolor.t`, `Highlighters::available()`), 24bit colors, the
  YAML of `t/08_ansicolor.t` (`name: install tools`):

```perl
my $hl = sub { (Text::ANSI::Highlight->new($name, ansicolor => '24bit', @_)
                ->highlight([ yaml => "name: install tools\n" ]))[0] };
{ local $ENV{TERM_BGCOLOR} = '#282C34';
  unlike $hl->(), qr/38;2;160;32;160/, "$name: dark by TERM_BGCOLOR, not ajisai";
  like $hl->(mode => 'light'), qr/38;2;160;32;160/, "$name: mode => light wins";
  my $haddock = do { local $ENV{TERM_BGCOLOR} = '#FFFFFF'; $hl->(style => 'haddock') };
  is $hl->(style => 'haddock'), $haddock, "$name: a style in dark is that style"; }
{ local $ENV{TERM_BGCOLOR} = '#FFFFFF';
  like $hl->(), qr/38;2;160;32;160/, "$name: light: ajisai";
  unlike $hl->(mode => 'dark'), qr/38;2;160;32;160/, "$name: mode => dark"; }
like((Text::ANSI::Highlight->new($name, ansicolor => 16, mode => 'dark')
      ->highlight([ yaml => "name: install tools\n" ]))[0], qr/\e\[/,
     "$name: dark in 16 colors is colored");
```


- [ ] **Step 2: Run them to see them fail**

Run: `prove -l t/09_mode.t`
Expected: FAIL (`background_mode` is not there; `mode` is an unknown parameter)

- [ ] **Step 3: Implement**
  - `background_mode()` in `Highlight.pm`: parse as the Global
    Constraints, `use integer` for the luminance, `< 50` is dark.
  - `new`: `mode` as `ansicolor` (delete, croak for another value),
    stored in the object; accessor `mode`.
  - `_call`: `local ${"$obj->{module}::MODE"} = $obj->{mode} // background_mode();`
  - `skylighting.pm`: `our $MODE; our $DEFAULT_DARK_STYLE = 'hydrangea';`
    `style($style, $mode)` defaults to `$DEFAULT_DARK_STYLE` when
    `$mode eq 'dark'`; `style_option` passes `$MODE`; `theme_spec($style, $mode)`
    passes the mode to `style`.
  - `pandoc.pm`: `our $MODE;` and passes it to `skylighting::style` and
    `theme_spec`.
  - Comments above each, in the manner of the file.

- [ ] **Step 4: Run all the tests, in a dark and a light terminal**

Run: `TERM_BGCOLOR=#282C34 prove -l t && TERM_BGCOLOR=#FFFFFF prove -l t && env -u COLORTERM prove -l t`
Expected: PASS for all three

- [ ] **Step 5: The manual**
  - `new`: `mode` (`light` or `dark`; without it, by `TERM_BGCOLOR`).
  - STYLES: ajisai on a light background, hydrangea on a dark one;
    `TERM_BGCOLOR` and how it is told; a given style in both.
  - Run `minil build` (README.md).

- [ ] **Step 6: Commit**

```bash
git add lib t README.md
git commit -m "hydrangea is the default style on a dark background"
```

### Task 2: ansihighlight --mode

**Files:**
- Modify: `script/ansihighlight` (GetOptions ~10-17, usage ~25-45,
  `new` ~58-63, POD near `--ansicolor` ~138)
- Test: `t/09_mode.t` (the command part)

**Interfaces:**
- Consumes: `new(mode => ...)` of Task 1.

- [ ] **Step 1: Write the failing tests** (as the command tests at the
  end of `t/08_ansicolor.t`, `$cmd` with `-I lib`, pandoc, a `.c` file,
  `TERM_BGCOLOR` deleted):

```perl
isnt `$cmd -w pandoc --ansicolor=24bit --mode=dark $c`,
     `$cmd -w pandoc --ansicolor=24bit --mode=light $c`, '--mode';
system("$cmd --mode=gray $c >/dev/null 2>&1");
is $? >> 8, 2, '--mode=gray is an error';
```

- [ ] **Step 2: Run them to see them fail**

Run: `prove -l t/09_mode.t`
Expected: FAIL (Unknown option: mode)

- [ ] **Step 3: Implement** `'mode=s'`, passed to `new` as `ansicolor`;
  usage line `--mode=MODE  light or dark; by TERM_BGCOLOR by default
  (pandoc, skylighting)`; POD item `--mode`.

- [ ] **Step 4: Run all the tests**

Run: `prove -l t`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add script/ansihighlight t/09_mode.t README.md
git commit -m "ansihighlight --mode"
```

### Task 3: Changes

- [ ] **Step 1:** Add to the entries of 0.05 under `{{$NEXT}}` (not
  committed):

```
    - On a dark background, the default style of pandoc and
      skylighting is hydrangea, ajisai in light colors: by new(mode => 'dark'), --mode of
      ansihighlight, or TERM_BGCOLOR whose luminance is under 50
```

- [ ] **Step 2:** `git status --short` shows `M Changes` alone.
