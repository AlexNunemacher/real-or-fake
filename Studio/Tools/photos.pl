#!/usr/bin/perl
# photos.pl find "search words" DIR [commons|openverse|both] [count]   search -> DIR/sheet_<words>.jpg (numbered) + list_<words>.txt
# photos.pl cat  "Commons category" DIR [count]                        all pictures of a Wikimedia Commons category, same result
# photos.pl wiki "Wikipedia article" DIR [count]                       all pictures of an English Wikipedia article, same result
# photos.pl get  DIR LISTNAME NUMBER NAME                              -> DIR/NAME.jpg (large copy) + a line in DIR/sources.txt (find prints LISTNAME)
# photos.pl url  "https://...jpg" DIR NAME "source page" "license"     the same for a picture found elsewhere
# photos.pl join OUT.jpg A.jpg B.jpg [C.jpg ...]                       pictures side by side, to compare photo and model
use strict; use warnings; use JSON::PP; use File::Path qw(make_path remove_tree);
binmode STDOUT, ":utf8";
my $UA = "item-photo-research/1.0 (reference photo lookup script)";
my $FONT = "C\\:/Windows/Fonts/arialbd.ttf";
my $TMP = ($ENV{TEMP} // "/tmp"); $TMP =~ s{\\}{/}g;
sub enc { my $s = shift; utf8::encode($s) if utf8::is_utf8($s); $s =~ s/([^A-Za-z0-9_.~-])/sprintf("%%%02X", ord $1)/ge; $s }
sub fetch { my ($u, $f) = @_; for my $try (1 .. 3) { my $c = `curl -s -L -m 40 -A "$UA" -o "$f" -w "%{http_code}" "$u"`; return 1 if $c eq "200" && -s $f; sleep(($c || 0) == 429 ? 12 : 2); } 0 }
sub json { my $u = shift; my $f = "$TMP/ph_$$.json"; fetch($u, $f) or return undef; open(my $h, "<", $f) or return undef; local $/; my $t = <$h>; close $h; unlink $f; return scalar eval { decode_json($t) } }
sub key { my $k = lc shift; $k =~ s/[^a-z0-9]+/_/g; substr($k, 0, 50) }
sub strip { my $s = shift // ""; $s =~ s/<[^>]+>//g; $s =~ s/\s+/ /g; substr($s, 0, 80) }
sub commons {
	my ($gen, $host) = @_; my ($j, @r);
	for (1 .. 6) {
		$j = json("https://$host/w/api.php?action=query&format=json&$gen&prop=imageinfo&iiprop=url%7Csize%7Cextmetadata&iiurlwidth=500&iiextmetadatafilter=LicenseShortName%7CArtist");
		last if $j && !$j->{error}; sleep 4;
	}
	if (!$j || $j->{error}) { print "(Wikimedia did not answer: ", ($j ? $j->{error}{code} : "no reply"), ")\n"; return @r }
	for my $p (sort { ($a->{index} // 0) <=> ($b->{index} // 0) || $a->{title} cmp $b->{title} } values %{ $j->{query}{pages} || {} }) {
		my $i = $p->{imageinfo} ? $p->{imageinfo}[0] : undef; next if !$i || $p->{title} =~ /\.(svg|og[agv]|webm|pdf|gif|djvu|stl)$/i;
		my $m = $i->{extmetadata} || {};
		push @r, { title => $p->{title}, thumb => $i->{thumburl}, full => $i->{url}, w => $i->{width}, h => $i->{height}, page => $i->{descriptionurl}, lic => strip($m->{LicenseShortName}{value}), by => strip($m->{Artist}{value}), src => "wikimedia" };
	}
	return @r;
}
sub openverse {
	my ($q, $n) = @_; my @r; $n = 20 if $n > 20;
	my $j = json("https://api.openverse.org/v1/images/?page_size=$n&q=" . enc($q)); if (!$j) { print "(Openverse did not answer)\n"; return @r }
	push @r, { title => $_->{title} // "", thumb => $_->{thumbnail} || $_->{url}, full => $_->{url}, w => $_->{width} // 0, h => $_->{height} // 0, page => $_->{foreign_landing_url}, lic => "CC " . ($_->{license} // "") . " " . ($_->{license_version} // ""), by => strip($_->{creator}), src => "openverse" } for @{ $j->{results} || [] };
	return @r;
}
sub grab {
	my ($u, $dir, $name, $page, $lic, $title) = @_; my $raw = "$dir/.raw_$name"; my $try = $u;
	if ($u =~ m{^https://upload\.wikimedia\.org/wikipedia/([^/]+)/(\w)/(\w\w)/([^/]+)$} && $u !~ /\.tiff?$/i) { $try = "https://upload.wikimedia.org/wikipedia/$1/thumb/$2/$3/$4/1280px-$4" }
	fetch($try, $raw) or fetch($u, $raw) or die "download failed: $u\n";
	system(qq(ffmpeg -v error -y -i "$raw" -frames:v 1 -vf "scale='min(1200,iw)':'min(1200,ih)':force_original_aspect_ratio=decrease:force_divisible_by=2" -q:v 3 "$dir/$name.jpg"));
	unlink $raw; -s "$dir/$name.jpg" or die "not a picture: $u\n";
	open(my $h, ">>:utf8", "$dir/sources.txt"); print $h join("\t", "$name.jpg", $title, $page, $lic), "\n"; close $h; print "saved $dir/$name.jpg\n";
}
my $cmd = shift // "";
if ($cmd =~ /^(find|cat|wiki)$/) {
	my ($q, $dir, $where, $n) = @ARGV; if ($cmd ne "find") { $n = $where; $where = $cmd } $where ||= "both"; $n ||= 12; make_path($dir);
	my $k = ($cmd eq "find" ? "" : $cmd . "_") . key($q); my $tmp = "$dir/.t_$k"; remove_tree($tmp); make_path($tmp); my @r;
	if ($where eq "cat") { @r = commons("generator=categorymembers&gcmtype=file&gcmlimit=$n&gcmtitle=" . enc("Category:$q"), "commons.wikimedia.org") }
	elsif ($where eq "wiki") { @r = commons("generator=images&redirects=1&gimlimit=" . ($n * 2) . "&titles=" . enc($q), "en.wikipedia.org") }
	else { push @r, commons("generator=search&gsrnamespace=6&gsrlimit=$n&gsrsearch=" . enc("$q filetype:bitmap"), "commons.wikimedia.org") if $where ne "openverse"; push @r, openverse($q, $n) if $where ne "commons" }
	my @ok; @r = grep { $_->{thumb} } @r;
	open(my $cf, ">", "$tmp/get.cfg"); for my $x (0 .. $#r) { print $cf qq(url = "$r[$x]{thumb}"\noutput = "$tmp/r$x.img"\n) } close $cf;
	system(qq(curl -s -L -Z --parallel-max 5 -m 40 --retry 2 -A "$UA" -K "$tmp/get.cfg"));
	for my $x (0 .. $#r) {
		my $p = $r[$x]; my ($i, $f) = (@ok + 1, "$tmp/r$x.img"); my $o = sprintf("%s/p%02d.jpg", $tmp, $i); next unless -s $f;
		system(qq(ffmpeg -v error -y -i "$f" -frames:v 1 -vf "scale=296:222:force_original_aspect_ratio=decrease:force_divisible_by=2,pad=300:226:(ow-iw)/2:(oh-ih)/2:white,drawtext=fontfile='$FONT':text='$i':x=6:y=4:fontsize=30:fontcolor=white:box=1:boxcolor=red" -q:v 4 "$o" 2>$tmp/err.txt));
		push @ok, $p if -s $o;
	}
	if (!@ok) { remove_tree($tmp); die "nothing found for '$q' ($where)\n" }
	my $rows = int((@ok + 3) / 4); my $sheet = "$dir/sheet_$k.jpg"; unlink $sheet;
	system(qq(ffmpeg -v error -y -start_number 1 -i "$tmp/p%02d.jpg" -vf "tile=4x$rows:padding=4:color=gray" -frames:v 1 -q:v 4 "$sheet")); remove_tree($tmp);
	open(my $h, ">:utf8", "$dir/list_$k.txt"); my $c = 0;
	for my $p (@ok) { $c++; print $h join("\t", $c, map { my $v = $_ // ""; $v =~ s/[\t\n\r]/ /g; $v } @$p{qw(title w h full page lic by src)}), "\n"; print "$c. $p->{title} ($p->{w}x$p->{h}, $p->{lic}, $p->{src})\n" }
	close $h; print "sheet: $sheet\nto save number 3 as front.jpg: photos.pl get \"$dir\" $k 3 front\n";
} elsif ($cmd eq "get") {
	my ($dir, $q, $num, $name) = @ARGV; my $k = key($q); $k = substr($q, 0, 60) if -e "$dir/list_$q.txt"; open(my $h, "<:utf8", "$dir/list_$k.txt") or die "run find, cat or wiki first\n"; my $hit;
	while (<$h>) { chomp; my @f = split /\t/; $hit = \@f if $f[0] == $num } close $h; $hit or die "no number $num\n";
	grab($hit->[4], $dir, $name, $hit->[5], "$hit->[6], $hit->[7]", $hit->[1]);
} elsif ($cmd eq "url") { my ($u, $dir, $name, $page, $lic) = @ARGV; make_path($dir); grab($u, $dir, $name, $page // $u, $lic // "unknown", $name)
} elsif ($cmd eq "join") {
	my ($out, @in) = @ARGV; my $n = @in or die "no pictures\n"; my $in = join " ", map { qq(-i "$_") } @in;
	my $f = join "", map { "[$_:v]scale=-2:480,setsar=1[v$_];" } 0 .. $n - 1;
	$f .= $n == 1 ? "[v0]copy" : join("", map { "[v$_]" } 0 .. $n - 1) . "hstack=inputs=$n";
	system(qq(ffmpeg -v error -y $in -filter_complex "$f" -frames:v 1 -q:v 3 "$out")); print -s $out ? "saved $out\n" : "failed\n";
} else { die "photos.pl find|cat|wiki|get|url|join ... (see the top of this file)\n" }
