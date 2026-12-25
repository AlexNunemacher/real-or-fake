#!/usr/bin/perl
# REAL OR FAKE - puts the places that MakeSpots.luau has found (Studio/Export/spots/*.txt) into Studio/Game/Shared/Spots.luau.
#   perl Studio/Tools/merge_spots.pl            all files        perl Studio/Tools/merge_spots.pl cars crowns     only these
# Every item gets its new block. The line "eyes" of boltbot was written by hand, it stays. Says which items have changed and how far the places have moved.
use strict; use warnings;
use File::Basename;
chdir(dirname(__FILE__) . "/..") or die;
sub text { open(my $f, "<:raw", $_[0]) or die "$_[0]: $!"; local $/; my $s = <$f>; close $f; return $s }
my @files = @ARGV ? map { "Export/spots/$_.txt" } @ARGV : grep { !m{/(found|job)\.txt$} } glob("Export/spots/*.txt");
my $game = text("Game/Shared/Spots.luau");
my ($n, $same) = (0, 0);
for my $file (@files) {
	my $new = text($file);
	while ($new =~ /^(\t(\w+) = \[\[\n(.*?)\]\],\n)/smg) {
		my ($block, $id, $rows) = ($1, $2, $3);
		$game =~ /^(\t$id = \[\[\n(.*?)\]\],\n)/sm or die "$id is not in Spots.luau";
		my ($old, $was) = ($1, $2);
		if ($was =~ /^(eyes .*\n)/m) { my $eyes = $1; $block =~ s/^(skin )/$eyes$1/m }
		$n++;
		if ($old eq $block) { $same++; next }
		my @moved;
		for my $what (qw(count color label seams uv uvwrong)) {
			my ($a) = $was =~ /^$what (.*)$/m; my ($b) = $rows =~ /^$what (.*)$/m;
			next if $a eq $b;
			my @a = split / /, $a; my @b = split / /, $b;
			my $d = 0; $d += ($a[$_] - $b[$_]) ** 2 for 0 .. 2;
			push @moved, sprintf("%s %.1f%s", $what, sqrt($d), abs($a[6] - $b[6]) > 0.05 ? sprintf(" size %.2f -> %.2f", $a[6], $b[6]) : "");
		}
		print "$id: ", @moved ? join(", ", @moved) : "only the places for dirt", "\n";
		my $at = index($game, $old);
		substr($game, $at, length $old) = $block;
	}
}
open(my $f, ">:raw", "Game/Shared/Spots.luau") or die; print $f $game; close $f;
print "$n items, $same of them as before\n";
