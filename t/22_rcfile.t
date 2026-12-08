use strict;
use warnings;
use utf8;
use Test::More;
use File::Temp qw(tempdir);
use File::Path qw(make_path);

use lib '.';
use t::Util;

# The startup file is found by Getopt::EX: ~/.config/greple/greplerc,
# ~/.config/greplerc or ~/.greplerc, the first one found.

use Getopt::EX::Loader;
plan skip_all => 'Getopt::EX::Loader without PROGRAM'
    unless defined &Getopt::EX::Loader::find_rcfile;

my $home = tempdir(CLEANUP => 1);
my $xdg = "$home/.config";
$ENV{HOME} = $home;
$ENV{XDG_CONFIG_HOME} = $xdg;
delete @ENV{qw(GREPLE_NORC GETOPTEX_NO_USER_SETTINGS
	       GREPLEOPTS DEBUG_GETOPT DEBUG_GETOPTEX)};

sub put {
    my($path, $text) = @_;
    (my $dir = $path) =~ s{/[^/]+$}{};
    make_path($dir);
    open my $fh, '>', $path or die "$path: $!\n";
    print $fh $text;
    close $fh;
}

# -c in the XDG file prints the count, -l in ~/.greplerc the file name
my $count = qr/\A1\n\z/;
my $line  = qr/fox/;
my $name  = qr/\At\/SAMPLE\.txt\n\z/;

like(run('fox t/SAMPLE.txt')->stdout, $line, 'no startup file');

put("$home/.greplerc", "option default -l\n");
like(run('fox t/SAMPLE.txt')->stdout, $name, '~/.greplerc');

put("$xdg/greplerc", "option default -c\n");
like(run('fox t/SAMPLE.txt')->stdout, $count, '~/.config/greplerc over ~/.greplerc');
unlink "$xdg/greplerc";

put("$xdg/greple/greplerc", "option default -c\n");
like(run('fox t/SAMPLE.txt')->stdout, $count, '~/.config/greple/greplerc over ~/.greplerc');

like(run('--norc fox t/SAMPLE.txt')->stdout, $line, '--norc');
{
    local $ENV{GREPLE_NORC} = 1;
    like(run('fox t/SAMPLE.txt')->stdout, $line, 'GREPLE_NORC');
}
{
    local $ENV{GETOPTEX_NO_USER_SETTINGS} = 'greple';
    like(run('fox t/SAMPLE.txt')->stdout, $line, 'GETOPTEX_NO_USER_SETTINGS');
}

# a function defined in __PERL__ of the XDG file: t/SAMPLE.txt starts
# with an empty line, so fox is on line 2 and dog on line 3
put("$xdg/greple/greplerc", <<'END');
option default -c
__PERL__
sub odd_line {
    my @list;
    my $i;
    while (/.*\n/g) {
        push(@list, [ $-[0], $+[0] ]) if ++$i % 2;
    }
    @list;
}
END
like(run("--inside '&odd_line' dog t/SAMPLE.txt")->stdout, $count, '__PERL__ function: odd line');
like(run("--inside '&odd_line' fox t/SAMPLE.txt")->stdout, qr/\A0\n\z/, '__PERL__ function: even line');

done_testing;
