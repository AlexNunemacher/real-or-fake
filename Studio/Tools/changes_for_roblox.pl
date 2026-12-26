#!/usr/bin/perl
# REAL OR FAKE - brings changed scripts into the Roblox version, without copy and paste.
# The Roblox version may not read the file server of this PC. So this compares the files on the disk with an older commit and writes a small
# Luau script with only the changed lines. Run that script in the Roblox version with the Studio tool execute_luau (Edit).
#
#   perl Studio/Tools/changes_for_roblox.pl <commit>      commit = the one whose scripts the Roblox version has now, for example HEAD
#   perl Studio/Tools/changes_for_roblox.pl <commit> 30000     so many changes that one script gets too long: packets of about 30,000 letters, Studio/Export/packets/01.luau, 02.luau ...
#                                                              Run them in any order. They only change MapBuilder. After the last one:
#                                                              local B = game.ServerStorage.MapBuilder:Clone(); return require(B.Install).scripts(), require(B.GameCode).scripts()
#
# Result: Studio/Export/changes_for_roblox.luau. It changes a script only when the result has the length and the check number of the file on the disk.
# "NOT changed" means: the Roblox version had another text than that commit. Then take an older commit, or send that script as a whole.
# ShapeIds is left out, Publish.luau writes it over there by itself.
# The game code is changed in MapBuilder.Code and then put in place at once. A changed map piece still has to be built: Build.run({ "Stalls" }), Install.run()
use strict; use warnings;
use File::Basename; use Cwd;
my ($commit, $most) = (shift // "HEAD", shift);
chdir(dirname(__FILE__) . "/../..") or die;
mkdir "Studio/Export";
sub text { open(my $f, "<:raw", $_[0]) or die "$_[0]: $!"; local $/; my $s = <$f>; close $f; $s =~ s/\r\n/\n/g; return $s }
sub finger { my $s = shift; my $h = length $s; $h = ($h * 31 + $_) % 2147483647 for unpack("C*", $s); return (length($s), $h) }
sub quoted { my $t = shift; my $m = ""; $m .= "=" while index($t, "]$m]") >= 0 or $m eq "" && $t =~ /\]$/; return "[$m\[\n$t]$m]" }
my ($n, @parts) = (0);
my $where = "Studio/Builder Studio/Scripts Studio/Game/Shared Studio/Game/Server Studio/Game/Client";
for my $path (split /\n/, `git diff --name-only --no-renames $commit -- $where; git ls-files --others --exclude-standard -- $where`) {
	next unless $path =~ m{^Studio/(Builder|Scripts|Game)/(.+)\.luau$};
	my ($where, $name) = ($1, $2);
	next if $name eq "ShapeIds" or $name eq "Reload";
	$name =~ s/\.(server|client)$// if $where eq "Scripts";
	if (!-e $path) { push @parts, "P[\"$where/$name\"] = false\n"; $n++; print "$where/$name: gone\n"; next }
	my $new = text($path);
	my $old = `git show "$commit:$path" 2>$ENV{NULLFILE}`; $old =~ s/\r\n/\n/g;
	next if $old eq $new;
	for my $q (["old", $old], ["new", $new]) { open(my $f, ">:raw", "Studio/Export/$q->[0].txt") or die; print $f $q->[1]; close $f }
	my @new = split /\n/, $new, -1;
	my @f = finger($new);
	my @list;
	if ($old eq "") { push @list, [1, 1, $new] } else {
		for my $l (split /\n/, `diff Studio/Export/old.txt Studio/Export/new.txt`) {
			next unless $l =~ /^(\d+)(?:,(\d+))?([acd])(\d+)(?:,(\d+))?$/;
			my ($a, $b, $kind, $x, $y) = ($1, $2 // $1, $3, $4, $5 // $4);
			push @list, $kind eq "a" ? [$a + 1, $a, join("\n", @new[$x - 1 .. $y - 1])] : $kind eq "d" ? [$a, $b] : [$a, $b, join("\n", @new[$x - 1 .. $y - 1])];
		}
	}
	# try it here first
	my @try = split /\n/, $old, -1; @try = ("") unless @try;
	for my $q (reverse @list) { splice(@try, $q->[0] - 1, $q->[1] - $q->[0] + 1, !defined $q->[2] ? () : $q->[2] eq "" ? ("") : split(/\n/, $q->[2], -1)) } # perl splits an empty line into nothing
	my $end = join("\n", @try);
	die "$path: the changes do not lead to the new text" if $end ne $new;
	push @parts, "P[\"$where/$name\"] = { $f[0], $f[1], {\n" . join("", map { "{ $_->[0], $_->[1]" . (defined $_->[2] ? ", " . quoted($_->[2]) : "") . " },\n" } @list) . "} }\n";
	$n++;
	print "$where/$name: ", scalar(@list), " places\n";
}
my $end = <<'LUAU';
local mb, out, code = game.ServerStorage.MapBuilder, {}, false
for path, q in P do
	local where, name = string.match(path, "(%a+)/(.+)")
	local home, class, field = where == "Builder" and mb or where == "Scripts" and mb.Scripts or mb.Code, where == "Builder" and "ModuleScript" or "StringValue", where == "Builder" and "Source" or "Value"
	local m = home:FindFirstChild(name)
	code = code or where == "Game"
	if not q then
		if m then m:Destroy() end
		table.insert(out, path .. ": gone")
		continue
	end
	local lines = string.split((string.gsub(m and (m :: any)[field] or "", "\r", "")), "\n") -- a file with Windows line endings: the check number counts without them
	for i = #q[3], 1, -1 do -- from the bottom up, so the numbers of the lines stay right
		local from, to, text = q[3][i][1], q[3][i][2], q[3][i][3]
		for _ = from, to do table.remove(lines, from) end
		if text then for k, l in string.split(text, "\n") do table.insert(lines, from + k - 1, l) end end
	end
	local s = table.concat(lines, "\n")
	local h = #s
	for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 2147483647 end
	local good = #s == q[1] and h == q[2]
	if not good and m then -- was it changed already?
		local now = (m :: any)[field]
		local k = #now
		for i = 1, #now do k = (k * 31 + string.byte(now, i)) % 2147483647 end
		if #now == q[1] and k == q[2] then table.insert(out, path .. ": was changed before, the same as on the disk"); continue end
	end
	if good then
		if not m then m = Instance.new(class); m.Name = name end
		(m :: any)[field] = s
		m.Parent = home
	end
	table.insert(out, path .. (good and ": changed, the same as on the disk" or string.format(": NOT changed, %d %d instead of %d %d", #s, h, q[1], q[2])))
end
table.sort(out)
if code then -- a copy, because Studio remembers what it has loaded once
	local fresh = mb.GameCode:Clone()
	fresh.Parent = mb
	table.insert(out, require(fresh).scripts())
	fresh:Destroy()
end
return #out == 0 and "nothing to change" or table.concat(out, "\n")
LUAU
unlink "Studio/Export/old.txt", "Studio/Export/new.txt";
sub put { my ($name, $text) = @_; open(my $o, ">:raw", "Studio/Export/$name") or die; print $o $text; close $o; print length($text), " letters: Studio/Export/$name\n" }
print "$n scripts\n";
if (!$most) { put("changes_for_roblox.luau", "local P = {}\n" . join("", @parts) . $end) } else {
	$end =~ s/^if code then.*?^end\n//ms; # the game code is put in place only once, after the last packet
	mkdir "Studio/Export/packets"; unlink glob("Studio/Export/packets/*.luau");
	my @packs;
	for my $p (sort { length($b) <=> length($a) } @parts) { # the big ones first, the small ones fill the gaps
		my ($home) = grep { length($_->[0]) + length($p) <= $most } @packs;
		if (!$home) { $home = [""]; push @packs, $home }
		$home->[0] .= $p;
	}
	my $i = 0;
	put(sprintf("packets/%02d.luau", ++$i), "local P = {}\n" . $_->[0] . $end) for @packs;
}
BEGIN { $ENV{NULLFILE} = $^O eq "MSWin32" ? "NUL" : "/dev/null" }
