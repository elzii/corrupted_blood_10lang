#!/usr/bin/env perl
use strict; use warnings; use Getopt::Long; use Time::HiRes qw(usleep);

my $GRID = 300.0; my $DEATH = 15;
my ($players, $range, $interval, $trap, $conc) = (150, 30.0, 3, 0, "spread");
GetOptions("players=i" => \$players, "range=f" => \$range, "interval=i" => \$interval, "trap" => \$trap, "concentration=s" => \$conc);

my @p; for (1..$players) { push @p, { x => $conc eq "condensed" ? 100+rand(100) : rand($GRID), y => $conc eq "condensed" ? 100+rand(100) : rand($GRID), state => 0, timer => 0, old_tx => -1, old_ty => -1, risk => 0 }; }
$p[0]{state} = 1; $p[0]{timer} = $DEATH; my $r_sq = $range * $range;
$| = 1; print "\033[?25l\033[2J"; my ($last_c, $last_l, $ticks) = (0, 0, 0);

while (1) {
    my $stty = `stty size 2>/dev/null` || "24 80"; my ($lines, $cols) = split /\s+/, $stty;
    if ($cols != $last_c || $lines != $last_l) { print "\033[2J"; $last_c = $cols; $last_l = $lines; $_->{old_tx} = $_->{old_ty} = -1 for @p; }

    my $move = $ticks % 5 == 0; my $spread = $ticks > 0 && $ticks % ($interval * 5) == 0;
    for my $i (@p) {
        if ($i->{state} != 2) {
            if ($move) {
                $i->{x} += rand(6)-3; $i->{y} += rand(6)-3;
                if ($trap) { $i->{x} = 0 if $i->{x}<0; $i->{x} = $GRID-1 if $i->{x}>=$GRID; $i->{y} = 0 if $i->{y}<0; $i->{y} = $GRID-1 if $i->{y}>=$GRID; }
            }
            if ($i->{state} == 1 && --$i->{timer} <= 0) { $i->{state} = 2 }
        }
        $i->{risk} = 0;
    }

    for my $i (@p) {
        if ($i->{state} == 0) {
            for my $j (@p) {
                if ($j->{state} != 0 && ($i->{x}-$j->{x})**2 + ($i->{y}-$j->{y})**2 <= $r_sq) {
                    $i->{risk} = 1; if ($spread) { $i->{state} = 1; $i->{timer} = $DEATH } last;
                }
            }
        }
    }

    my ($out, $uip, $uia, $uii, $uid, $ginf, $esc) = ("", 0, 0, 0, 0, 0, 0);
    for my $i (@p) {
        $ginf++ if $i->{state} == 1;
        if ($i->{x} < 0 || $i->{x} >= $GRID || $i->{y} < 0 || $i->{y} >= $GRID) {
            $esc++ if $i->{state} == 0;
        } else {
            $uip++; my $tx = int(($i->{x}/$GRID)*$cols); my $ty = int(($i->{y}/$GRID)*$lines);
            if ($tx >= 0 && $tx < $cols && $ty >= 0 && $ty < lines) {
                $out .= "\033[".($i->{old_ty}+1).";".($i->{old_tx}+1)."H " if $i->{old_tx} != -1 && ($i->{old_tx} != $tx || $i->{old_ty} != $ty);
                my $c;
                if ($i->{state} == 0) { $uia++; $c = $i->{risk} ? "\033[35mO\033[0m" : "\033[32mO\033[0m" }
                elsif ($i->{state} == 1) { $uii++; $c = "\033[33m*\033[0m" } else { $uid++; $c = "\033[31mX\033[0m" }
                $out .= "\033[".($ty+1).";".($tx+1)."H$c"; $i->{old_tx} = $tx; $i->{old_ty} = $ty;
            } else {
                $uia++ if $i->{state}==0; $uii++ if $i->{state}==1; $uid++ if $i->{state}==2;
                if ($i->{old_tx} != -1) { $out .= "\033[".($i->{old_ty}+1).";".($i->{old_tx}+1)."H "; $i->{old_tx} = $i->{old_ty} = -1 }
            }
        }
    }
    
    my $conc_u = uc($conc); my $trap_s = $trap ? " \033[47;30m TRAP \033[0m" : "";
    my $pl = "\033[47;30m PLAYERS $players \033[0m \033[47;30m RANGE $range \033[0m \033[47;30m INTERVAL $interval \033[0m \033[47;30m CONCENTRATION $conc_u \033[0m$trap_s";
    my $vis = $trap ? " PLAYERS: $uip  ALIVE: $uia  INFECTED: $uii  DEAD: $uid " : " PLAYERS: $uip  ALIVE: $uia  INFECTED: $uii  DEAD: $uid  ESCAPED: $esc ";
    my $pr = "\033[46;30m PLAYERS: $uip \033[0m\033[42;30m ALIVE: $uia \033[0m\033[43;30m INFECTED: $uii \033[0m\033[41;30m DEAD: $uid \033[0m" . ($trap ? "" : "\033[44;30m ESCAPED: $esc \033[0m");

    print $out . "\033[${lines};1H${pl}\033[${lines};".($cols-length($vis)+1)."H${pr}";
    last if $ginf == 0 && $spread; $ticks++; usleep(200_000);
}
print "\033[?25h\n";
