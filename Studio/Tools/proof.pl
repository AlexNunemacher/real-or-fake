#!/usr/bin/perl
# REAL OR FAKE - does the Roblox version hold the same scripts as this PC? Proof.luau writes down what is there, this compares it with the files:
#   perl Studio/Tools/proof.pl <file with the answer of Proof.luau>
use strict; use warnings;
use File::Basename; use Cwd qw(abs_path);
sub text { open(my $f, "<:raw", $_[0]) or die "$_[0]: $!"; local $/; my $s = <$f>; close $f; $s =~ s/\r\n/\n/g; return $s }
sub finger { my $s = shift; my $h = length $s; $h = ($h * 31 + $_) % 2147483647 for unpack("C*", $s); return length($s) . " $h" }
my $answer = text(shift // die "which file?\n");
$answer =~ s/\\n/\n/g;
my ($list) = $answer =~ /<<<PROOF\n(.*?)\nPROOF>>>/s or die "no answer of Proof.luau in this file\n";
my %there = map { /^(\w+ \w+) (\d+ \d+)$/ ? ($1, $2) : () } split /\n/, $list;
chdir(dirname(abs_path(__FILE__)) . "/..") or die;
my %here;
for my $path (split /\r?\n/, text("Game/files.txt")) { $here{"$1 $2"} = $path if $path =~ m{^Game/(Shared|Server|Client)/(\w+)(\.server|\.client)?\.luau$} }
$here{"Scripts " . (m{/(\w+)})[0]} = $_ for glob("Scripts/*.luau");
$here{"Scripts MarketLight"} = "Builder/Light.luau"; $here{"Scripts MarketLayout"} = "Builder/Layout.luau"; # Install copies these two
for (glob("Builder/*.luau")) { my ($n) = m{/(\w+)}; $here{"Builder $n"} = $_ unless $n eq "Reload" }
my ($same, @bad) = (0);
for my $k (sort keys %here) {
	if (!$there{$k}) { push @bad, "$k is missing there" }
	elsif ($there{$k} eq finger(text($here{$k}))) { $same++ }
	else { push @bad, "$k has another text there" }
}
for my $k (sort keys %there) { push @bad, "$k is not on this PC" unless $here{$k} }
print "$same scripts are the same\n", @bad ? "DIFFERENT:\n  " . join("\n  ", @bad) . "\n" : "nothing is different\n";
exit(@bad ? 1 : 0);
