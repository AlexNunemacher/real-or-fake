#!/usr/bin/perl
# REAL OR FAKE - checks the game code in Studio/Game without running it.
#   perl Studio/Tools/lint.pl                 all files
#   perl Studio/Tools/lint.pl Server/Deal     only what concerns this file
# Finds: names that nobody declared (typing mistakes, a missing local or require), functions of another module that do not exist,
#        messages that nobody sends or nobody listens to (Net).
use strict; use warnings; use utf8;
use File::Find; use File::Basename;
binmode STDOUT, ':utf8';
my $root = $ENV{LINT_ROOT} || dirname(__FILE__) . "/../Game";
my @files;
find({ wanted => sub { push @files, $File::Find::name if /\.luau$/ }, no_chdir => 1 }, $root);
@files = sort @files;
my %KEY = map { $_ => 1 } qw(and break do else elseif end false for function if in local nil not or repeat return then true until while continue);
my %KNOWN = map { $_ => 1 } qw(_G _VERSION assert error gcinfo getfenv getmetatable ipairs loadstring newproxy next pairs pcall print rawequal rawget rawset rawlen require select setfenv setmetatable
 tonumber tostring type typeof unpack xpcall warn math string table os coroutine utf8 debug bit32 buffer vector task game workspace script shared plugin tick time elapsedTime settings UserSettings
 Instance Vector2 Vector3 Vector2int16 Vector3int16 CFrame Color3 ColorSequence ColorSequenceKeypoint NumberSequence NumberSequenceKeypoint NumberRange UDim UDim2 Rect Ray Region3 BrickColor Enum Font Random
 TweenInfo DateTime PhysicalProperties RaycastParams OverlapParams Axes Faces PathWaypoint SharedTable Content stats
 number boolean any thread unknown never self export
 RBXScriptSignal RBXScriptConnection Player Model Part BasePart GuiObject Frame TextLabel TextButton ImageLabel ProximityPrompt SurfaceGui ScreenGui Camera Folder Tween EnumItem);
my (%tok, %exports, %problems, %open);
sub short { my $f = shift; $f =~ s{^.*?/Game/}{}; return $f }
sub note { my ($f, $l, $t) = @_; $problems{short($f)}{sprintf('%05d', $l) . $t} = "$l: $t" }

# ---------------------------------------------------------------- words of a file
sub tokens {
	my ($f) = @_;
	open(my $h, '<:utf8', $f) or die "$f: $!"; local $/; my $s = <$h>; close $h;
	my (@t, $line); $line = 1;
	my $add = sub { push @t, [ @_, $line ] };
	pos($s) = 0;
	my @curly; # inside a `text {code}` : how deep the braces are
	while (pos($s) < length $s) {
		if ($s =~ /\G(\s+)/gc) { $line += ($1 =~ tr/\n//); next }
		if ($s =~ /\G--\[(=*)\[(.*?)\]\1\]/gcs) { $line += ($2 =~ tr/\n//); next }
		if ($s =~ /\G--[^\n]*/gc) { next }
		if ($s =~ /\G\[(=*)\[(.*?)\]\1\]/gcs) { $add->('str', $2); $line += ($2 =~ tr/\n//); next }
		if ($s =~ /\G"((?:[^"\\\n]|\\.|\\\n)*)"/gcs) { $add->('str', $1); next }
		if ($s =~ /\G'((?:[^'\\\n]|\\.|\\\n)*)'/gcs) { $add->('str', $1); next }
		if ($s =~ /\G`/gc) { # text with code in it
			while (1) {
				if ($s =~ /\G((?:[^`\\{]|\\.)+)/gcs) { $line += ($1 =~ tr/\n//); next }
				if ($s =~ /\G`/gc) { $add->('str', ''); last }
				if ($s =~ /\G\{/gc) { push @curly, 0; last }
				$add->('bad', '`'); last;
			}
			next;
		}
		if (@curly && $s =~ /\G([{}])/gc) {
			if ($1 eq '{') { $curly[-1]++; $add->('op', '{'); next }
			if ($curly[-1] > 0) { $curly[-1]--; $add->('op', '}'); next }
			pop @curly; $add->('op', '..');
			while (1) { # the text goes on
				if ($s =~ /\G((?:[^`\\{]|\\.)+)/gcs) { $line += ($1 =~ tr/\n//); next }
				if ($s =~ /\G`/gc) { $add->('str', ''); last }
				if ($s =~ /\G\{/gc) { push @curly, 0; last }
				last;
			}
			next;
		}
		if ($s =~ /\G(0[xX][0-9a-fA-F_]+|0[bB][01_]+|\d[\d_]*(?:\.[\d_]*)?(?:[eE][+-]?\d+)?|\.\d[\d_]*(?:[eE][+-]?\d+)?)/gc) { $add->('num', $1); next }
		if ($s =~ /\G([A-Za-z_][A-Za-z0-9_]*)/gc) { $add->($KEY{$1} ? 'key' : 'name', $1); next }
		if ($s =~ /\G(\.\.\.|\.\.=|\/\/=|->|::|\.\.|==|~=|<=|>=|\/\/|\+=|-=|\*=|\/=|%=|\^=|[-+*\/%^#<>=(){}\[\];:,.?|&@])/gc) { $add->('op', $1); next }
		$s =~ /\G(.)/gcs; $add->('bad', $1);
	}
	return \@t;
}

# ---------------------------------------------------------------- undeclared names. A small walk through the blocks of the file
sub names {
	my ($f, $t) = @_;
	my @scope = ({}); my (@block, @ifs, @loops); my %types;
	for my $i (0 .. $#$t) { $types{$t->[$i+1][1]} = 1 if $t->[$i][1] eq 'type' && $t->[$i][0] eq 'name' && $i < $#$t && $t->[$i+1][0] eq 'name' && ($i == 0 || $t->[$i-1][1] ne '.') }
	my $has = sub { my $n = shift; for (@scope) { return 1 if $_->{$n} } return $types{$n} || $KNOWN{$n} };
	my (@brace, $tail, $tailLine); # brackets: '{' table, '(' or '['
	my $v = sub { my $i = shift; return $i >= 0 && $i <= $#$t ? $t->[$i][1] : '' };
	my $k = sub { my $i = shift; return $i >= 0 && $i <= $#$t ? $t->[$i][0] : '' };
	# jumps over a type: returns the first token behind it
	my $skipType; $skipType = sub {
		my $i = shift;
		my $depth = 0;
		while ($i <= $#$t) {
			my $x = $v->($i);
			if ($x =~ /^[({\[<]$/) { $depth++; $i++; next }
			if ($x =~ /^[)}\]>]$/) { return $i if $depth == 0; $depth--; $i++;
				next if $depth > 0; next if $v->($i) =~ /^(\?|\||&|->)$/; return $i }
			if ($depth > 0) { $i++; next }
			if ($k->($i) eq 'name' || $x eq 'nil' || $x eq 'true' || $x eq 'false' || $k->($i) eq 'str' || $x eq '...') { $i++; $i += 2 while $v->($i) eq '.'; if ($v->($i) eq '<') { next } next if $v->($i) =~ /^(\?|\||&|->)$/; return $i }
			if ($x =~ /^(\?|\||&|->)$/) { $i++; next if $x ne '?'; next if $v->($i) =~ /^(\||&|->)$/; return $i }
			return $i;
		}
		return $i;
	};
	my $i = 0;
	while ($i <= $#$t) {
		my ($kind, $w, $line) = @{ $t->[$i] };
		if ($kind eq 'bad') { note($f, $line, "strange character '$w'"); $i++; next }
		if ($kind eq 'name' && ($w eq 'type' || $w eq 'export') && $k->($i+1) eq 'name' && ($i == 0 || $v->($i-1) !~ /^[.:]$/)) { # type X = ...
			$i++ if $w eq 'export';
			$i += 2; if ($v->($i) eq '<') { $i++ while $v->($i) ne '>'; $i++ }
			$i = $skipType->($i + 1) if $v->($i) eq '='; next;
		}
		if ($kind eq 'key') {
			if ($w eq 'local') {
				if ($v->($i+1) eq 'function') { $scope[-1]{$v->($i+2)} = 1; $i += 1; next } # the word function comes next
				$i++; my @new;
				while ($k->($i) eq 'name') { push @new, $v->($i); $i++; if ($v->($i) eq '<') { $i += 3 } if ($v->($i) eq ':') { $i = $skipType->($i+1) } last if $v->($i) ne ','; $i++ }
				$scope[-1]{$_} = 1 for @new; next;
			}
			if ($w eq 'function') {
				my %own; $i++;
				if ($k->($i) eq 'name') { # function a.b:c
					my $first = $v->($i);
					if ($v->($i+1) =~ /^[.:]$/) { note($f, $line, "unknown name '$first'") unless $has->($first); while ($v->($i+1) =~ /^[.:]$/) { $own{self} = 1 if $v->($i+1) eq ':'; $i += 2 } }
					elsif ($v->($i-2) ne 'local' && !$has->($first)) { note($f, $line, "'function $first' makes a global, write 'local function'"); $scope[0]{$first} = 1 }
					$i++;
				}
				if ($v->($i) eq '<') { $i++ while $v->($i) ne '>'; $i++ }
				if ($v->($i) eq '(') {
					$i++;
					while ($i <= $#$t && $v->($i) ne ')') {
						if ($k->($i) eq 'name') { $own{$v->($i)} = 1; $i++; $i = $skipType->($i+1) if $v->($i) eq ':' }
						elsif ($v->($i) eq '...') { $i++; $i = $skipType->($i+1) if $v->($i) eq ':' }
						else { $i++ }
					}
					$i++;
				}
				$i = $skipType->($i+1) if $v->($i) eq ':';
				push @scope, \%own; push @block, 'function'; next;
			}
			if ($w eq 'for') {
				my %own; $i++;
				while ($k->($i) eq 'name') { $own{$v->($i)} = 1; $i++; $i = $skipType->($i+1) if $v->($i) eq ':'; last if $v->($i) ne ','; $i++ }
				push @loops, \%own; next;
			}
			if ($w eq 'while') { push @loops, {}; $i++; next }
			if ($w eq 'do') { my $own = @loops ? pop @loops : {}; push @scope, $own; push @block, 'do'; $i++; next }
			if ($w eq 'repeat') { push @scope, {}; push @block, 'repeat'; $i++; next }
			if ($w eq 'until') { my $b = pop @block; $tail = pop @scope; $tailLine = $line; note($f, $line, "'until' without 'repeat'") if ($b // '') ne 'repeat'; $i++; next }
			if ($w eq 'if') {
				my $p = $v->($i-1); my $pk = $k->($i-1);
				my $expr = $i > 0 && ($pk eq 'op' && $p !~ /^[)}\];]$/ || $p =~ /^(return|and|or|not|in)$/ || ($p =~ /^(then|else)$/ && ($t->[$i-1][3] // '') eq 'x'));
				push @ifs, { x => $expr, then => 0 }; $i++; next;
			}
			if ($w eq 'then') {
				my $q = $ifs[-1];
				if (!$q) { note($f, $line, "'then' without 'if'"); $i++; next }
				$q->{then} = 1;
				if ($q->{x}) { $t->[$i][3] = 'x' } else { push @scope, {}; push @block, 'if'; push @{ $q->{at} }, scalar @block; }
				$i++; next;
			}
			if ($w eq 'else' || $w eq 'elseif') {
				my $q = $ifs[-1];
				if ($q && $q->{x} && $q->{then}) { if ($w eq 'else') { pop @ifs; $t->[$i][3] = 'x' } else { $q->{then} = 0 } $i++; next }
				pop @scope; pop @block;
				if ($w eq 'else') { push @scope, {}; push @block, 'if' }
				$i++; next;
			}
			if ($w eq 'end') { my $b = pop @block; pop @ifs if ($b // '') eq 'if'; if (@scope > 1) { pop @scope } else { note($f, $line, "one 'end' too many") } $i++; next }
			$i++; next;
		}
		if ($kind eq 'op') {
			if ($w =~ /^[({\[]$/) { push @brace, $w } elsif ($w =~ /^[)}\]]$/) { pop @brace }
			if ($w eq '::') { $i = $skipType->($i+1); next }
			$i++; next;
		}
		if ($kind eq 'name') {
			my ($p, $n) = ($v->($i-1), $v->($i+1));
			if ($i > 0 && ($p eq '.' || $p eq ':') && $k->($i-1) eq 'op') { $i++; next }
			if (@brace && $brace[-1] eq '{' && $n eq '=' && $p =~ /^[{,;]$/) { $i++; next }
			if (!$has->($w) && !($tail && $line == $tailLine && $tail->{$w})) { note($f, $line, "unknown name '$w'") }
			$i++; next;
		}
		$i++;
	}
	note($f, $t->[-1][2], scalar(@block) . " block(s) not closed with 'end'") if @block && @$t;
}

# ---------------------------------------------------------------- what a module gives to others
sub exports {
	my ($f, $t) = @_;
	my $v = sub { my $i = shift; return $i >= 0 && $i <= $#$t ? $t->[$i][1] : '' };
	return undef unless @$t >= 2 && $v->($#$t - 1) eq 'return' && $t->[-1][0] eq 'name'; # ends with: return Name
	my $m = $v->($#$t); my (%e, $dynamic);
	my $depth = 0;
	for my $i (0 .. $#$t - 1) {
		next unless $t->[$i][0] eq 'name' && $t->[$i][1] eq $m && $v->($i-1) !~ /^[.:]$/;
		if ($v->($i+1) =~ /^[.:]$/) { $e{$v->($i+2)} = 1 if $v->($i-1) eq 'function' || $v->($i+3) eq '=' || $v->($i+3) eq ',' ; next }
		if ($v->($i+1) eq '[' ) { $dynamic = 1 if 1; next }
		if ($v->($i-1) eq 'local' || $v->($i+1) eq '=' || $v->($i+1) eq ':') { # local M = { a = 1, b = ... }
			my $j = $i + 1; $j++ while $j <= $#$t && $v->($j) ne '=' && $j < $i + 40; $j++;
			if ($v->($j) eq 'setmetatable') { $dynamic = 1; next }
			next unless $v->($j) eq '{';
			my $d = 0;
			for (; $j <= $#$t; $j++) {
				my $x = $v->($j);
				if ($t->[$j][0] eq 'op' && $x =~ /^[({\[]$/) { $d++; $dynamic = 1 if $x eq '[' && $d == 2; next }
				if ($t->[$j][0] eq 'op' && $x =~ /^[)}\]]$/) { $d--; last if $d == 0; next }
				if ($x eq 'function' && $t->[$j][0] eq 'key') { my $q = 1; while ($q && ++$j <= $#$t) { my $y = $v->($j); $q++ if $t->[$j][0] eq 'key' && $y =~ /^(function|do|then)$/; $q-- if $t->[$j][0] eq 'key' && $y =~ /^(end|elseif)$/ } next }
				$e{$x} = 1 if $d == 1 && $t->[$j][0] eq 'name' && $v->($j+1) eq '=' && $v->($j-1) =~ /^[{,;]$/;
			}
		}
	}
	return { names => \%e, dynamic => $dynamic, var => $m };
}

$tok{$_} = tokens($_) for @files;
for my $f (@files) {
	(my $n = basename($f)) =~ s/\.(server|client)?\.?luau$//;
	next if $n eq 'Main';
	my $e = exports($f, $tok{$f});
	my ($d) = $f =~ m{([^/]+)/[^/]+$};
	$exports{"$d/$n"} = { file => $f, %$e } if $e;
	$open{$n} = 1 unless $e;
}
my (%sent, %heard, %asked, %handled);
for my $f (@files) {
	my $t = $tok{$f};
	names($f, $t);
	my $v = sub { my $i = shift; return $i >= 0 && $i <= $#$t ? $t->[$i][1] : '' };
	my (%mod, %home); # local name -> module, and the folder that stands in front of it: require(Client.World). Also local A, B = require(x.A), require(x.B)
	my ($here) = $f =~ m{([^/]+)/[^/]+$};
	my $find = sub { my ($m, $from) = @_; for ($from || (), $here, 'Shared', 'Server', 'Client') { return "$_/$m" if $exports{"$_/$m"} } return undef };
	for my $i (0 .. $#$t) {
		next unless $v->($i) eq 'local' && $t->[$i+1][0] eq 'name';
		my ($k, @names) = ($i + 1);
		while ($t->[$k] && $t->[$k][0] eq 'name') { push @names, $v->($k); $k++; last if $v->($k) ne ','; $k++ }
		next unless $v->($k) eq '=';
		$k++;
		for my $name (@names) {
			last unless $v->($k) eq 'require' && $v->($k+1) eq '(';
			my ($d, $last, $dyn, $j, $from) = (0, undef, 0, $k + 1);
			for (; $j <= $#$t; $j++) {
				my $x = $v->($j); $d++ if $x eq '('; $d-- if $x eq ')';
				$last = $x if $t->[$j][0] =~ /^(name|str)$/ && $x ne 'WaitForChild' && $x ne 'FindFirstChild';
				$from = $x if $t->[$j][0] eq 'name' && $x =~ /^(Client|Server)$/;
				if ($d == 0) { $dyn = 1 if $v->($j+1) =~ /^[.:\[]$/; last } # require(x).part is not the module itself
			}
			($mod{$name}, $home{$name}) = ($last, $from) if defined $last && !$dyn;
			last if $dyn || $v->($j+1) ne ',';
			$k = $j + 2;
		}
	}
	my ($self) = short($f) =~ m{([^/]+?)(?:\.server|\.client)?\.luau$};
	my %stand; # a test that names its stand-ins may use what only they have
	if ($f =~ m{/Tests/}) { open(my $h, '<:utf8', $f); read($h, my $head, 600); close $h; %stand = map { $_ => 1 } split /,/, $1 if $head =~ /-- Stand-ins: ([\w,]+)/ }
	for my $i (0 .. $#$t) {
		my $w = $v->($i);
		next unless $t->[$i][0] eq 'name' && $v->($i-1) !~ /^[.:]$/ || 0;
		my $m = $mod{$w} && $find->($mod{$w}, $home{$w});
		if ($m && $v->($i+1) =~ /^[.:]$/ && $t->[$i+2][0] eq 'name') {
			my ($e, $x) = ($exports{$m}, $v->($i+2));
			next if $stand{$mod{$w}} && $exports{"Stand/$mod{$w}"} && ($exports{"Stand/$mod{$w}"}{names}{$x} || $exports{"Stand/$mod{$w}"}{dynamic});
			note($f, $t->[$i][2], "$mod{$w} has no '$x' (" . short($e->{file}) . ")") unless $e->{names}{$x} || $e->{dynamic};
		}
		if ($w eq 'Net' && $f !~ m{/Tests/} && $v->($i+1) eq '.' && $v->($i+2) eq 'on' && $v->($i+3) eq '(' && $t->[$i+4][0] eq 'name') { # for _, name in { "toast", "sold" } do Net.on(name, ...
			my ($var, $j) = ($v->($i+4), $i);
			$j-- while $j > 0 && $i - $j < 60 && !($v->($j) eq $var && $v->($j+1) eq 'in' && $v->($j+2) eq '{');
			if ($v->($j+1) eq 'in') { for ($j += 3; $v->($j) ne '}' && $j < $i; $j++) { push @{ $heard{$v->($j)} }, [ $f, $t->[$j][2] ] if $t->[$j][0] eq 'str' } }
		}
		if (($w eq 'Net' || $w eq 'State' && $f =~ m{/Client/} && $v->($i+2) =~ /^(ask|tell)$/) && $f !~ m{/Tests/} && $v->($i+1) eq '.' && $v->($i+3) eq '(') {
			my $fn = $v->($i+2);
			# first text inside the brackets is the name of the message
			my ($d, $name) = (0);
			for (my $j = $i + 3; $j <= $#$t; $j++) { my $x = $v->($j); $d++ if $t->[$j][0] eq 'op' && $x =~ /^[({\[]$/; $d-- if $t->[$j][0] eq 'op' && $x =~ /^[)}\]]$/; if ($d == 1 && $t->[$j][0] eq 'str') { $name = $x; last } last if $d == 0 }
			next unless defined $name;
			my $at = [ $f, $t->[$i][2] ];
			push @{ $sent{$name} }, $at if $fn =~ /^(send|all|near)$/;
			push @{ $heard{$name} }, $at if $fn eq 'on';
			push @{ $asked{$name} }, $at if $fn =~ /^(ask|tell)$/;
			push @{ $handled{$name} }, $at if $fn eq 'handle';
		}
	}
}
for (keys %asked) { my $n = $_; next if $handled{$n}; note(@$_, "Net: nobody handles the request '$n'") for @{ $asked{$n} } }
for (keys %sent) { my $n = $_; next if $heard{$n}; note(@$_, "Net: no client listens to '$n'") for @{ $sent{$n} } }
for (keys %heard) { my $n = $_; next if $sent{$n}; note(@$_, "Net: the server never sends '$n'") for @{ $heard{$n} } }
for (keys %handled) { my $n = $_; next if $asked{$n}; note(@$_, "Net: no client asks for '$n'") for @{ $handled{$n} } }

my ($count, @want) = (0, @ARGV);
s{\\}{/}g, s{^.*Game/}{}, s{\.luau$}{} for @want;
for my $f (sort keys %problems) {
	next if @want && !grep { index($f, $_) >= 0 } @want;
	print "$f\n";
	print "   $problems{$f}{$_}\n" for sort keys %{ $problems{$f} };
	$count += keys %{ $problems{$f} };
}
print $count ? "$count problem(s)\n" : "lint: no problems in " . (@want ? join(', ', @want) : scalar(@files) . ' files') . "\n";
exit($count ? 1 : 0);
