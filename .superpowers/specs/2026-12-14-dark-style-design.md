# The default style for a dark background

## Why

The default style of pandoc and skylighting, ajisai, is for a light
background.  On a dark one (TERM_BGCOLOR=#282C34), the colors of a
style for a light background are hard to read: haddock, which nup gave,
has the keywords in #0000ff.  Every program which uses this module
(nup, ansihighlight, greple -Mtee) should have colors which can be read
on a dark background without a style of its own.

## Goals

- A style for a dark background, hydrangea, is the default there, for
  pandoc and skylighting.
- The background is that of TERM_BGCOLOR, or the one which the program
  gives.

## Non-goals

- Asking the terminal for its background: it is for the program
  (Getopt::EX::termcolor, the startup file of the shell).
- TERM_LUMINANCE: TERM_BGCOLOR is the one which is set now.
- sourcehighlight: esc is the 16 colors of the terminal.

## Approaches

- A. The module tells the background by itself, by asking the
  terminal: nothing to do for the program, but it can fail in a pipe,
  and takes time.
- B. The program gives it: new(mode => 'dark').  Each program has to
  tell it.
- C. Both: mode of new, or TERM_BGCOLOR without it.  **Chosen**: right
  without anything in most cases, and a program which knows (mdee) can
  give it.

## Design

- new(mode => 'light' | 'dark').  Another value dies, as ansicolor.
  Without it, the mode is that of TERM_BGCOLOR: dark when its
  luminance is under 50, light otherwise and without it, or when it
  is not of a form which is known.
- TERM_BGCOLOR is read as Getopt::EX::termcolor reads it: #RRGGBB (#
  can be left out), #RGB, R,G,B, and 555 of the 216 colors; luminance
  (30R + 59G + 11B) / 255, 0 to 100.  The code is in this module (the
  function of termcolor is not exported).
- The mode goes to the highlighter in $MODE of its package, as $STYLE
  and $ANSICOLOR.  The default style of skylighting::style, used by
  pandoc too, is $DEFAULT_STYLE (ajisai) for light and
  $DEFAULT_DARK_STYLE (hydrangea) for dark.  A style which is given is
  used in either mode.
- ansihighlight --mode=light|dark (my call: as --ansicolor).
- The manual (STYLES, new, ansihighlight) and Changes of 0.05.

## hydrangea (changed in the implementation)

zenburn was chosen first, but the skylighting command does not know
it (Unknown style), and it has the background #303030, which this
module keeps: a band on each token on a dark terminal.  hydrangea
is ajisai with the luminance of each color set to 80 (=y80 of
Term::ANSIColor::Concise, as the dark mode of mdee), the hue kept: 8.2
of contrast on #282C34.  It is share/theme/hydrangea.theme, and
has no background.  Chosen by the user out of =y70, =y80 and the
luminance turned over (100 - y).

## Left to the builder

- The tests: the mode by TERM_BGCOLOR in its forms, mode of new, the
  default style in each, a given style in dark.
