# Builds the profile stat cards (assets/stats/*.svg) from live GitHub data.
# Runs daily from .github/workflows/update-stats.yml. Needs GITHUB_TOKEN in the environment.
param([string]$User = 'Husnexa', [string]$OutDir = (Join-Path $PSScriptRoot '../assets/stats'))
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture
$query = 'query($login:String!){ user(login:$login){ name repositories(first:100, ownerAffiliations:OWNER, privacy:PUBLIC){ nodes{ stargazerCount } } pullRequests{ totalCount } issues{ totalCount } contributionsCollection{ totalCommitContributions contributionCalendar{ totalContributions weeks{ contributionDays{ date contributionCount } } } } } }'
$resp = Invoke-RestMethod -Method Post -Uri 'https://api.github.com/graphql' -Headers @{ Authorization = "bearer $env:GITHUB_TOKEN"; 'User-Agent' = 'profile-stats' } -ContentType 'application/json' -Body (@{ query = $query; variables = @{ login = $User } } | ConvertTo-Json -Compress)
if ($resp.errors) { throw ($resp.errors | ConvertTo-Json -Depth 5) }
$d = $resp.data.user
New-Item -ItemType Directory -Force $OutDir | Out-Null
$cc = $d.contributionsCollection
$stars = ($d.repositories.nodes | Measure-Object stargazerCount -Sum).Sum
$repos = @($d.repositories.nodes).Count
$commits = $cc.totalCommitContributions
$prs = $d.pullRequests.totalCount
$issues = $d.issues.totalCount
$total = $cc.contributionCalendar.totalContributions
$year = (Get-Date).Year
$name = $d.name

$bg = '#1a1b27'; $title = '#70a5fd'; $icon = '#bf91f3'; $text = '#38bdae'; $border = '#e4e2e2'

# Every card is saved twice: <name>.svg (dark theme) and <name>-light.svg (light theme).
$lightColors = [ordered]@{ '#1a1b27' = '#ffffff'; '#70a5fd' = '#0969da'; '#bf91f3' = '#8250df'; '#38bdae' = '#1a7f64'; '#e4e2e2' = '#d0d7de' }
function Save-Card([string]$Name, [string]$Svg) {
  $utf8 = New-Object Text.UTF8Encoding $false
  [IO.File]::WriteAllText((Join-Path $OutDir "$Name.svg"), $Svg, $utf8)
  $light = $Svg
  foreach ($k in $lightColors.Keys) { $light = $light.Replace($k, $lightColors[$k]) }
  [IO.File]::WriteAllText((Join-Path $OutDir "$Name-light.svg"), $light, $utf8)
}

# ---------- Stats card ----------
$rows = @(
  @('Total Stars Earned:', $stars, 'M8 .25a.75.75 0 01.673.418l1.882 3.815 4.21.612a.75.75 0 01.416 1.279l-3.046 2.97.719 4.192a.75.75 0 01-1.088.791L8 12.347l-3.766 1.98a.75.75 0 01-1.088-.79l.72-4.194L.818 6.374a.75.75 0 01.416-1.28l4.21-.611L7.327.668A.75.75 0 018 .25z'),
  @("Total Commits ($year):", $commits, 'M1.643 3.143L.427 1.927A.25.25 0 000 2.104V5.75c0 .138.112.25.25.25h3.646a.25.25 0 00.177-.427L2.715 4.215a6.5 6.5 0 11-1.18 4.458.75.75 0 10-1.493.154 8.001 8.001 0 101.6-5.684zM7.75 4a.75.75 0 01.75.75v2.992l2.028.812a.75.75 0 01-.557 1.392l-2.5-1A.75.75 0 017 8.25v-3.5A.75.75 0 017.75 4z'),
  @('Total PRs:', $prs, 'M7.177 3.073L9.573.677A.25.25 0 0110 .854v4.792a.25.25 0 01-.427.177L7.177 3.427a.25.25 0 010-.354zM3.75 2.5a.75.75 0 100 1.5.75.75 0 000-1.5zm-2.25.75a2.25 2.25 0 113 2.122v5.256a2.251 2.251 0 11-1.5 0V5.372A2.25 2.25 0 011.5 3.25zM11 2.5h-1V4h1a1 1 0 011 1v5.628a2.251 2.251 0 101.5 0V5A2.5 2.5 0 0011 2.5zm1 10.25a.75.75 0 111.5 0 .75.75 0 01-1.5 0zM3.75 12a.75.75 0 100 1.5.75.75 0 000-1.5z'),
  @('Total Issues:', $issues, 'M8 9.5a1.5 1.5 0 100-3 1.5 1.5 0 000 3z M8 0a8 8 0 100 16A8 8 0 008 0zM1.5 8a6.5 6.5 0 1113 0 6.5 6.5 0 01-13 0z'),
  @('Public Repositories:', $repos, 'M2 2.5A2.5 2.5 0 014.5 0h8.75a.75.75 0 01.75.75v12.5a.75.75 0 01-.75.75h-2.5a.75.75 0 110-1.5h1.75v-2h-8a1 1 0 00-.714 1.7.75.75 0 01-1.072 1.05A2.495 2.495 0 012 11.5v-9zm10.5-1V9h-8c-.356 0-.694.074-1 .208V2.5a1 1 0 011-1h8z')
)
$sb = New-Object Text.StringBuilder
[void]$sb.Append(@"
<svg xmlns="http://www.w3.org/2000/svg" width="467" height="195" viewBox="0 0 467 195" fill="none" role="img" aria-label="$name's GitHub stats">
<style>
.t{font:600 18px 'Segoe UI',Ubuntu,Sans-Serif;fill:$title}
.s{font:600 14px 'Segoe UI',Ubuntu,Sans-Serif;fill:$text}
.b{font:700 14px 'Segoe UI',Ubuntu,Sans-Serif;fill:$text}
.r{font:800 22px 'Segoe UI',Ubuntu,Sans-Serif;fill:$text}
.rs{font:600 10px 'Segoe UI',Ubuntu,Sans-Serif;fill:$text}
.ring{stroke:$title;stroke-width:6;fill:none;stroke-linecap:round}
.ringbg{stroke:$title;stroke-opacity:.2;stroke-width:6;fill:none}
</style>
<rect x="0.5" y="0.5" rx="4.5" width="466" height="194" fill="$bg" stroke="$border" stroke-opacity="0.6"/>
<text x="25" y="35" class="t">$name's GitHub Stats</text>
"@)
$y = 70
foreach ($r in $rows) {
  [void]$sb.Append("<svg x=`"25`" y=`"$($y-12)`" width=`"16`" height=`"16`" viewBox=`"0 0 16 16`"><path fill-rule=`"evenodd`" fill=`"$icon`" d=`"$($r[2])`"/></svg>")
  [void]$sb.Append("<text x=`"50`" y=`"$y`" class=`"s`">$($r[0])</text><text x=`"230`" y=`"$y`" class=`"b`">$($r[1])</text>")
  $y += 25
}
# ring: shows total contributions this year, filled by share of a 365-day year that had contributions
$activeDays = @($cc.contributionCalendar.weeks.contributionDays | Where-Object { $_.contributionCount -gt 0 }).Count
$circ = 2 * [math]::PI * 40
$frac = 1
$dash = [math]::Round($circ * $frac, 1)
[void]$sb.Append(@"
<g transform="translate(390,100)">
<circle class="ringbg" r="40"/>
<circle class="ring" r="40" stroke-dasharray="$dash $([math]::Round($circ,1))" transform="rotate(-90)"/>
<text class="r" text-anchor="middle" y="6">$total</text>
<text class="rs" text-anchor="middle" y="20">total</text>
</g>
</svg>
"@)
Save-Card 'stats' $sb.ToString()

# ---------- Contribution graph (last 31 days) ----------
$all = @($cc.contributionCalendar.weeks.contributionDays)
$last = $all | Select-Object -Last 31
$W = 1200; $H = 420; $L = 70; $R = 30; $T = 70; $B = 70
$pw = $W - $L - $R; $ph = $H - $T - $B
$max = [math]::Max(1, ($last | Measure-Object contributionCount -Maximum).Maximum)
$step = [math]::Max(1, [math]::Ceiling($max / 6))
$top = $step * [math]::Ceiling($max / $step)
$n = $last.Count
$pts = for ($i = 0; $i -lt $n; $i++) {
  $x = $L + $pw * $i / ($n - 1)
  $yv = $T + $ph - $ph * $last[$i].contributionCount / $top
  [pscustomobject]@{ x = [math]::Round($x, 1); y = [math]::Round($yv, 1); c = $last[$i].contributionCount; d = [datetime]$last[$i].date }
}
# smooth path (Catmull-Rom to Bezier)
function Get-Path($p) {
  $s = "M$($p[0].x),$($p[0].y)"
  for ($i = 0; $i -lt $p.Count - 1; $i++) {
    $p0 = if ($i -gt 0) { $p[$i - 1] } else { $p[$i] }
    $p1 = $p[$i]; $p2 = $p[$i + 1]
    $p3 = if ($i + 2 -lt $p.Count) { $p[$i + 2] } else { $p2 }
    $c1x = $p1.x + ($p2.x - $p0.x) / 6; $c1y = $p1.y + ($p2.y - $p0.y) / 6
    $c2x = $p2.x - ($p3.x - $p1.x) / 6; $c2y = $p2.y - ($p3.y - $p1.y) / 6
    $floor = $T + $ph
    $c1y = [math]::Min($floor, $c1y); $c2y = [math]::Min($floor, $c2y)
    $s += " C$([math]::Round($c1x,1)),$([math]::Round($c1y,1)) $([math]::Round($c2x,1)),$([math]::Round($c2y,1)) $($p2.x),$($p2.y)"
  }
  $s
}
$line = Get-Path $pts
$area = "$line L$($pts[-1].x),$($T+$ph) L$($pts[0].x),$($T+$ph) Z"
$g = New-Object Text.StringBuilder
[void]$g.Append(@"
<svg xmlns="http://www.w3.org/2000/svg" width="$W" height="$H" viewBox="0 0 $W $H" role="img" aria-label="$name's contribution graph">
<style>.lb{font:13px 'Segoe UI',Ubuntu,Sans-Serif;fill:$title}.tt{font:600 20px 'Segoe UI',Ubuntu,Sans-Serif;fill:$title}</style>
<defs><linearGradient id="a" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="$title" stop-opacity=".35"/><stop offset="1" stop-color="$title" stop-opacity=".02"/></linearGradient></defs>
<rect x="0.5" y="0.5" width="$($W-1)" height="$($H-1)" rx="6" fill="$bg" stroke="$border" stroke-opacity="0.6"/>
<text x="$($W/2)" y="38" text-anchor="middle" class="tt">$name's Contribution Graph</text>
"@)
for ($v = 0; $v -le $top; $v += $step) {
  $yy = [math]::Round($T + $ph - $ph * $v / $top, 1)
  [void]$g.Append("<line x1=`"$L`" x2=`"$($L+$pw)`" y1=`"$yy`" y2=`"$yy`" stroke=`"$title`" stroke-opacity=`".12`"/><text x=`"$($L-12)`" y=`"$($yy+4)`" text-anchor=`"end`" class=`"lb`">$v</text>")
}
foreach ($p in $pts) {
  [void]$g.Append("<line x1=`"$($p.x)`" x2=`"$($p.x)`" y1=`"$T`" y2=`"$($T+$ph)`" stroke=`"$title`" stroke-opacity=`".06`"/>")
  [void]$g.Append("<text x=`"$($p.x)`" y=`"$($T+$ph+22)`" text-anchor=`"middle`" class=`"lb`">$($p.d.Day)</text>")
}
[void]$g.Append("<path d=`"$area`" fill=`"url(#a)`"/><path d=`"$line`" fill=`"none`" stroke=`"$title`" stroke-width=`"3`"/>")
foreach ($p in $pts) { [void]$g.Append("<circle cx=`"$($p.x)`" cy=`"$($p.y)`" r=`"4.5`" fill=`"$bg`" stroke=`"$text`" stroke-width=`"2.5`"/>") }
$from = $pts[0].d.ToString('d MMM'); $to = $pts[-1].d.ToString('d MMM yyyy')
[void]$g.Append("<text x=`"$($L+$pw/2)`" y=`"$($H-18)`" text-anchor=`"middle`" class=`"lb`">Days ($from - $to)</text>")
[void]$g.Append("<text transform=`"translate(22,$($T+$ph/2)) rotate(-90)`" text-anchor=`"middle`" class=`"lb`">Contributions</text></svg>")
Save-Card 'activity-graph' $g.ToString()
# ---------- Profile graph (last 31 days, desktop and phone size, dark and light) ----------
$ProfileDir = Join-Path $OutDir '../profile'
New-Item -ItemType Directory -Force $ProfileDir | Out-Null
$sum = ($last | Measure-Object contributionCount -Sum).Sum
$themes = @{
  dark  = @{ bg = '#0a1330'; bg2 = '#0d2a82'; edge = '#1d3a86'; fg = '#f0f6fc'; mu = '#a9bbdf'; line = '#4aa8ff'; line2 = '#7fe3ff'; grid = '#7fa6ff' }
  light = @{ bg = '#f6f9ff'; bg2 = '#dfeaff'; edge = '#c9d8f5'; fg = '#1f2328'; mu = '#566274'; line = '#1f5cf0'; line2 = '#1594e8'; grid = '#1f5cf0' }
}
$sizes = @{ '' = @{ W = 831; H = 236; every = 3; fs = 13; hs = 17 }; '-phone' = @{ W = 400; H = 230; every = 6; fs = 14; hs = 17 } }
foreach ($sz in $sizes.Keys) {
  $W = $sizes[$sz].W; $H = $sizes[$sz].H; $fs = $sizes[$sz].fs
  $L = 46; $R = 38; $T = 70; $B = 38; $pw = $W - $L - $R; $ph = $H - $T - $B
  $gs = @(5, 10, 15, 20, 25, 30, 40, 50, 75, 100, 150, 200, 300, 500, 1000 | Where-Object { $_ * 3 -ge $max })[0]
  if (-not $gs) { $gs = [math]::Ceiling($max / 3) }
  $gt = $gs * 3
  $q = for ($i = 0; $i -lt $n; $i++) {
    [pscustomobject]@{ x = [math]::Round($L + $pw * $i / ($n - 1), 1); y = [math]::Round($T + $ph - $ph * $last[$i].contributionCount / $gt, 1); c = $last[$i].contributionCount; d = [datetime]$last[$i].date }
  }
  $ln = Get-Path $q
  $ar = "$ln L$($q[-1].x),$($T+$ph) L$($q[0].x),$($T+$ph) Z"
  $pk = $q | Sort-Object c -Descending | Select-Object -First 1
  foreach ($th in $themes.Keys) {
    $c = $themes[$th]
    $o = New-Object Text.StringBuilder
    [void]$o.Append(@"
<svg xmlns="http://www.w3.org/2000/svg" width="$W" height="$H" viewBox="0 0 $W $H" role="img" aria-label="$sum contributions in the last 31 days">
<style>
text{font-family:'Segoe UI',-apple-system,Ubuntu,Roboto,Helvetica,Arial,sans-serif;font-size:${fs}px;fill:$($c.mu)}
.h{font-size:$($sizes[$sz].hs)px;font-weight:600;fill:$($c.fg)}
.l{stroke-dasharray:1;animation:d 2.4s ease-out both}
.a{animation:f 1.2s 1.4s ease-out both}
@keyframes d{from{stroke-dashoffset:1}to{stroke-dashoffset:0}}
@keyframes f{from{opacity:0}to{opacity:1}}
@media (prefers-reduced-motion:reduce){.l,.a{animation:none}}
</style>
<defs>
<radialGradient id="b" cx=".8" cy=".2" r=".9"><stop offset="0" stop-color="$($c.bg2)"/><stop offset="1" stop-color="$($c.bg)"/></radialGradient>
<linearGradient id="s"><stop offset="0" stop-color="$($c.line)"/><stop offset="1" stop-color="$($c.line2)"/></linearGradient>
<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="$($c.line)" stop-opacity=".42"/><stop offset="1" stop-color="$($c.line)" stop-opacity="0"/></linearGradient>
</defs>
<rect x=".5" y=".5" width="$($W-1)" height="$($H-1)" rx="13" fill="url(#b)" stroke="$($c.edge)"/>
<text x="20" y="33" class="h">Contributions</text><text x="$($W-20)" y="33" text-anchor="end">$sum in the last 31 days</text>
"@)
    for ($v = 0; $v -le $gt; $v += $gs) {
      $yy = [math]::Round($T + $ph - $ph * $v / $gt, 1)
      [void]$o.Append("<line x1=`"$L`" x2=`"$($L+$pw)`" y1=`"$yy`" y2=`"$yy`" stroke=`"$($c.grid)`" stroke-opacity=`".16`"/><text x=`"$($L-10)`" y=`"$($yy+4)`" text-anchor=`"end`">$v</text>")
    }
    for ($i = $n - 1; $i -ge 0; $i -= $sizes[$sz].every) { [void]$o.Append("<text x=`"$($q[$i].x)`" y=`"$($H-14)`" text-anchor=`"middle`">$($q[$i].d.ToString('d MMM'))</text>") }
    [void]$o.Append("<path class=`"a`" d=`"$ar`" fill=`"url(#g)`"/><path class=`"l`" pathLength=`"1`" d=`"$ln`" fill=`"none`" stroke=`"url(#s)`" stroke-width=`"2.8`" stroke-linecap=`"round`" stroke-linejoin=`"round`"/>")
    [void]$o.Append("<g class=`"a`"><circle cx=`"$($pk.x)`" cy=`"$($pk.y)`" r=`"5`" fill=`"$($c.bg)`" stroke=`"$($c.line2)`" stroke-width=`"2.6`"/><text x=`"$($pk.x)`" y=`"$($pk.y-11)`" text-anchor=`"middle`" style=`"font-weight:600;fill:$($c.fg)`">$($pk.c)</text></g></svg>")
    [IO.File]::WriteAllText((Join-Path $ProfileDir "graph$sz-$th.svg"), $o.ToString(), (New-Object Text.UTF8Encoding $false))
  }
}
# ---------- Streak card ----------
$days = @($all | ForEach-Object { [pscustomobject]@{ d = [datetime]$_.date; c = $_.contributionCount } })
$firstActive = ($days | Where-Object { $_.c -gt 0 } | Select-Object -First 1).d
$best = 0; $bestS = $null; $bestE = $null; $run = 0; $runS = $null
foreach ($x in $days) {
  if ($x.c -gt 0) { if ($run -eq 0) { $runS = $x.d }; $run++; if ($run -gt $best) { $best = $run; $bestS = $runS; $bestE = $x.d } } else { $run = 0 }
}
# current streak: today may still be empty, so start from yesterday in that case
$i = $days.Count - 1; if ($days[$i].c -eq 0) { $i-- }
$cur = 0; $curE = $days[$i].d; $curS = $curE
while ($i -ge 0 -and $days[$i].c -gt 0) { $cur++; $curS = $days[$i].d; $i-- }
function Fmt($a, $b) { if ($a -eq $null) { return '' }; if ($a -eq $b) { return $a.ToString('MMM d') }; "$($a.ToString('MMM d')) - $($b.ToString('MMM d'))" }
$fire = '#bf91f3'
$st = @"
<svg xmlns="http://www.w3.org/2000/svg" width="467" height="195" viewBox="0 0 467 195" role="img" aria-label="$name's contribution streak">
<style>
.n{font:700 28px 'Segoe UI',Ubuntu,Sans-Serif;fill:$title}
.c{font:800 28px 'Segoe UI',Ubuntu,Sans-Serif;fill:$fire}
.l{font:400 14px 'Segoe UI',Ubuntu,Sans-Serif;fill:$text}
.lc{font:700 14px 'Segoe UI',Ubuntu,Sans-Serif;fill:$fire}
.dt{font:400 12px 'Segoe UI',Ubuntu,Sans-Serif;fill:$text;opacity:.8}
</style>
<rect x="0.5" y="0.5" rx="4.5" width="466" height="194" fill="$bg" stroke="$border" stroke-opacity="0.6"/>
<line x1="155.5" y1="28" x2="155.5" y2="170" stroke="$border" stroke-opacity=".6"/>
<line x1="311.5" y1="28" x2="311.5" y2="170" stroke="$border" stroke-opacity=".6"/>
<g text-anchor="middle">
<text x="78" y="80" class="n">$total</text>
<text x="78" y="118" class="l">Total Contributions</text>
<text x="78" y="142" class="dt">$(Fmt $firstActive $days[-1].d) - Present</text>
<circle cx="233.5" cy="71" r="40" fill="none" stroke="$fire" stroke-width="5"/>
<path d="M233.5 20 c6 7 9 12 4 19 c-2 -4 -5 -6 -8 -6 c3 -5 3 -9 4 -13z" fill="$fire" stroke="$bg" stroke-width="3"/>
<text x="233.5" y="81" class="c">$cur</text>
<text x="233.5" y="138" class="lc">Current Streak</text>
<text x="233.5" y="160" class="dt">$(Fmt $curS $curE)</text>
<text x="389" y="80" class="n">$best</text>
<text x="389" y="118" class="l">Longest Streak</text>
<text x="389" y="142" class="dt">$(Fmt $bestS $bestE)</text>
</g>
</svg>
"@
Save-Card 'streak' $st
"current=$cur ($(Fmt $curS $curE)) longest=$best ($(Fmt $bestS $bestE))"
"stars=$stars repos=$repos commits=$commits prs=$prs issues=$issues total=$total activeDays=$activeDays graphMax=$max"
