# Builds the pictures of the profile that change: the graph and the numbers (assets/profile/*.svg), from live GitHub data.
# Runs daily from .github/workflows/update-stats.yml. Needs GITHUB_TOKEN in the environment.
param([string]$User = 'Husnexa', [string]$ProfileDir = (Join-Path $PSScriptRoot '../assets/profile'), [string]$Readme = (Join-Path $PSScriptRoot '../README.md'))
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture
$query = 'query($login:String!){ user(login:$login){ repositories(first:100, ownerAffiliations:OWNER, privacy:PUBLIC){ nodes{ name releases{ totalCount } } } contributionsCollection{ contributionCalendar{ weeks{ contributionDays{ date contributionCount } } } } } }'
$resp = Invoke-RestMethod -Method Post -Uri 'https://api.github.com/graphql' -Headers @{ Authorization = "bearer $env:GITHUB_TOKEN"; 'User-Agent' = 'profile-stats' } -ContentType 'application/json' -Body (@{ query = $query; variables = @{ login = $User } } | ConvertTo-Json -Compress)
if ($resp.errors) { throw ($resp.errors | ConvertTo-Json -Depth 5) }
$d = $resp.data.user
$utf8 = New-Object Text.UTF8Encoding $false

# ---------- Numbers: apps that have a card in the README, and their releases ----------
$text = [IO.File]::ReadAllText((Resolve-Path $Readme).Path)
$cards = @([regex]::Matches($text, "<a href=`"https://github\.com/$User/([^/`"]+)`"><picture>") | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
$shown = @($d.repositories.nodes | Where-Object { $cards -contains $_.name })
$apps = $shown.Count
$releases = ($shown | ForEach-Object { $_.releases.totalCount } | Measure-Object -Sum).Sum
if ($apps -lt 1 -or $releases -lt 1) { throw "No apps or releases found: apps=$apps releases=$releases" }
foreach ($th in 'dark', 'light') {
  $f = (Resolve-Path (Join-Path $ProfileDir "numbers-1-$th.svg")).Path
  $svg = [IO.File]::ReadAllText($f)
  $svg = [regex]::Replace($svg, '>\d+(</text><text [^>]*>apps published<)', ">$apps`$1")
  $svg = [regex]::Replace($svg, '>\d+(</text><text [^>]*>releases shipped<)', ">$releases`$1")
  [IO.File]::WriteAllText($f, $svg, $utf8)
}
$text = [regex]::Replace($text, '\d+ apps published, \d+ releases shipped', "$apps apps published, $releases releases shipped")
[IO.File]::WriteAllText((Resolve-Path $Readme).Path, $text, $utf8)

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

# ---------- Profile graph (last 31 days, desktop and phone size, dark and light) ----------
$last = @($d.contributionsCollection.contributionCalendar.weeks.contributionDays) | Select-Object -Last 31
$n = $last.Count
$max = [math]::Max(1, ($last | Measure-Object contributionCount -Maximum).Maximum)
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
"apps=$apps releases=$releases contributions=$sum"
