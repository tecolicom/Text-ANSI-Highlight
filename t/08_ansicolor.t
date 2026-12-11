use v5.16;
use warnings;
use utf8;

# The colors are those of the terminal of the test, not of the one
# which runs it
BEGIN { delete @ENV{qw(COLORTERM ANSICOLOR_RGB24)} }

use Test::More 0.98;

use lib 't/lib';
use Highlighters;

use Text::ANSI::Highlight;

my @highlighter = Highlighters::available();

subtest 'the parameter' => sub {
    is(Text::ANSI::Highlight->new('pandoc')->ansicolor, undef, 'not given');
    for my $n (qw(16 256 24bit)) {
        is(Text::ANSI::Highlight->new('pandoc', ansicolor => $n)->ansicolor, $n, "ansicolor => $n");
    }
    for my $n (qw(8 true)) {
        ok !eval { Text::ANSI::Highlight->new('pandoc', ansicolor => $n); 1 }, "$n dies";
        like $@, qr/ansicolor/, "$n: the message";
    }
};

# The colors of a theme for each token, by the names of the classes of
# the HTML of pandoc, in the specs of Term::ANSIColor::Concise
subtest 'theme_spec' => sub {
    my $spec = \&Text::ANSI::Highlight::skylighting::theme_spec;
    my $ajisai = $spec->('ajisai');
    ok $ajisai, 'ajisai';
    is $ajisai->{at}, '#a020a0', 'attribute';
    is $ajisai->{pp}, '#a020a0', 'preprocessor';
    is $ajisai->{co}, '#60a0b0I', 'comment, italic';
    is $ajisai->{kw}, '#007020D', 'keyword, bold';
    is $ajisai->{background}, undef, 'no background';
    is $spec->('nosuchstyle'), undef, 'a style which is not there';

    # every class has its name in the theme
    no warnings 'once';
    my %name = %Text::ANSI::Highlight::skylighting::TOKEN;
    is scalar(keys %name), 29, 'the classes';
    my $file = Text::ANSI::Highlight::skylighting::theme('ajisai');
    my $json = do { local(@ARGV, $/) = $file; <> };
    is_deeply [ grep { $json !~ /"\Q$_\E":/ } sort values %name ], [],
        'the names are those of a theme';

    SKIP: {
        skip 'pandoc is not installed', 3 unless grep { $_ eq 'pandoc' } @highlighter;
        my $tango = $spec->('tango');
        is $tango->{background}, '#f8f8f8', 'tango: the background';
        is $tango->{kw}, '#204a87/#f8f8f8D', 'tango: on the background';
        is $spec->($file)->{at}, '#a020a0', 'a theme file';
    }
};

done_testing;
