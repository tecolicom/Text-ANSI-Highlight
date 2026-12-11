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
        is(Text::ANSI::Highlight->new('pandoc', ansicolor => $n)->ansicolor, $n, $n);
    }
    for my $n (qw(8 true)) {
        ok !eval { Text::ANSI::Highlight->new('pandoc', ansicolor => $n); 1 }, "$n dies";
        like $@, qr/ansicolor/, "$n: the message";
    }
};

done_testing;
