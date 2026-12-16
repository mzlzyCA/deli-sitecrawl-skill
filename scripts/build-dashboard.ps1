# build-dashboard.ps1 - rebuild dev-site-crawls/index.html from existing data.
#
# Output layout: one collapsible <details> row per crawl date, newest date on
# top; within a day, pages with real changes come first (noise entries last),
# then a collapsed "failed" group and a collapsed "no change" group. Only the
# newest day is expanded by default. Each change entry gets rule-based tags
# (tag definitions are fully user-configurable in dashboard-strings.json) and
# a short bullet brief distilled from the added lines of its diff file.
#
# Data sources:
#   <OutputRoot>/<company>/<site>[/pages/<slug>]/changes/YYYY-MM-DD.md   (diffs)
#   <OutputRoot>/crawl-YYYY-MM-DD.log                                   (no-change/failed)
#
# Called automatically at the end of every crawl run; also runnable standalone:
#   powershell -ExecutionPolicy Bypass -File build-dashboard.ps1
#
# PowerShell 5 compatible (ASCII-only comments; all Chinese UI strings live in
# config/dashboard-strings.json and are read with explicit UTF-8 decoding).

param(
    [string]$OutputRoot = (Join-Path $PSScriptRoot "../../../../dev-site-crawls")
)

$ErrorActionPreference = 'Stop'

$OutputRoot = (Resolve-Path $OutputRoot).Path
$Utf8 = [System.Text.UTF8Encoding]::new($false)

# ---- UI strings (UTF-8 JSON so this script file itself stays ASCII) ----
$stringsFile = Join-Path $PSScriptRoot "../config/dashboard-strings.json"
$S = [System.IO.File]::ReadAllText($stringsFile, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
# Chinese junk-line patterns (external so this file stays ASCII), joined for -match
$ZhNoise = ''
if ($S.zhNoisePatterns) { $ZhNoise = ($S.zhNoisePatterns -join '|') }

# ---- Tag engine: definitions live in dashboard-strings.json "tags" (ordered
# array of {key,name,match[],added[],minAdded,group}). Array order IS the
# priority order (display tag, daily sorting, insights rendering). Users
# add/remove/reorder tags purely by editing that JSON; this script never
# hardcodes tag rules. "match" regexes run against "Display Url" text,
# "added" regexes against the joined added-lines text, "minAdded" fires when
# the added-line count reaches the value, "group" makes same-group tags
# mutually exclusive (first hit in array order wins). ----
$tagDefs = @($S.tags)
$tagName = @{}
$tagClass = @{}
$tagKeysOrdered = @()
foreach ($td in $tagDefs) {
    $k = [string]$td.key
    if (-not $k) { continue }
    $tagName[$k] = [string]$td.name
    $tagClass[$k] = 'tag-' + ($k -replace '[^a-z0-9-]', '')
    $tagKeysOrdered += $k
}
$fallbackTagKey = ''
if ($S.fallbackTag) { $fallbackTagKey = [string]$S.fallbackTag }

function Escape-Html {
    param([string]$s)
    if (-not $s) { return '' }
    $s = $s -replace '&', '&amp;'
    $s = $s -replace '<', '&lt;'
    $s = $s -replace '>', '&gt;'
    return $s
}

# External-link icon (SVG) that opens the changed page itself in a new tab
function Get-PageLinkHtml {
    param([string]$Url)
    if (-not $Url) { return '' }
    $icon = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/><polyline points="15 3 21 3 21 9"/><line x1="10" y1="14" x2="21" y2="3"/></svg>'
    return ('<a class="urllink" href="' + (Escape-Html $Url) + '" target="_blank" rel="noopener" title="' + (Escape-Html $Url) + '">' + $icon + '</a>')
}

# ---- Chinese display-name helpers ----
# Sub-page slug -> readable label via ordered slugRules from strings JSON,
# with a generic fallback (strip host noise, hyphens to spaces, truncate)
function Get-SlugZh {
    param([string]$Slug)
    if (-not $Slug) { return '' }
    foreach ($r in $S.slugRules) {
        if ($Slug -match $r[0]) {
            $out = ($Slug -replace $r[0], $r[1])
            if ($out.Length -gt 48) { $out = $out.Substring(0, 48) + '...' }
            return $out
        }
    }
    # generic cleanup: drop common host/extension noise, hyphens to spaces,
    # then drop a lone tld word (com/net/org/io) left at the end
    $g = $Slug -replace '^(www|docs|developer|platform)-', '' -replace '-(html|en|zh)$', '' -replace '-', ' ' -replace '\s+(com|net|org|io)$', ''
    if ($g.Length -gt 40) { $g = $g.Substring(0, 40) + '...' }
    return $g
}

# "company/site[/pages]/slug" or "company/site/slug" -> "站点中文名 · 子页中文名"
function Get-DisplayZh {
    param([string]$Display)
    if (-not $Display) { return $Display }
    $segs = @($Display -split '/')
    if ($segs.Count -lt 2) { return $Display }
    $key = ($segs[0] + '/' + $segs[1])
    $siteZh = $key
    $siteNamesProp = $S.siteNames.PSObject.Properties[$key]
    if ($siteNamesProp) { $siteZh = $siteNamesProp.Value }
    $rest = @()
    if ($segs.Count -gt 2) { $rest = @($segs[2..($segs.Count - 1)] | Where-Object { $_ -ne 'pages' }) }
    if ($rest.Count -eq 0) { return $siteZh }
    return ($siteZh + ' - ' + (Get-SlugZh ($rest -join '-')))
}

# Translate a brief line's leading English verb phrase to Chinese via zhRules.
# First matching rule wins; proprietary nouns inside the line stay as-is.
function Convert-BriefZh {
    param([string]$Line)
    if (-not $Line) { return $Line }
    foreach ($r in $S.zhRules) {
        if ($Line -match $r[0]) { return ($Line -replace $r[0], $r[1]) }
    }
    return $Line
}

# Pick the most title-like line from an entry's brief for the daily highlights.
# The highlights block must be 100% Chinese: Pass 1 takes already-Chinese
# lines; Pass 2 takes English lines ONLY if zhRules translate them into
# Chinese; Pass 3 falls back to "[tag] Chinese site name". $Seen dedupes
# across entries of the same company.
function Select-PointText {
    param($Entry, [hashtable]$Seen)
    $noise = '(?i)unavailable in region|manage cookies|all rights reserved|opens in a new window|skip to (main|content)|claude platform docs|claude by anthropic|talk with chatgpt|researchapi|offer ends|^region:|privacy choices|last updated|browser version|make a purchase|\(red\) collection|cyber monday|gift card|apple music free|^animation|^drama|company\s*dec|\u00a9|gifts they|perfect match|holiday|navigation menu|^models? list$|^documentation \|'
    foreach ($b in $Entry.Brief) {
        if (-not $b) { continue }
        if ($b -match '[\u4e00-\u9fff]' -and $b -notmatch $noise -and -not ($ZhNoise -and $b -match $ZhNoise) -and -not $Seen.ContainsKey($b)) { $Seen[$b] = $true; return $b }
    }
    foreach ($b in $Entry.Brief) {
        if (-not $b) { continue }
        if ($b -match '[\u4e00-\u9fff]') { continue }
        if ($b -notmatch $noise -and -not $Seen.ContainsKey($b) -and $b.Length -ge 10 -and $b.Length -le 90 -and $b -match ' ') {
            $zh = Convert-BriefZh $b
            if ($zh -match '[\u4e00-\u9fff]') { $Seen[$b] = $true; return $zh }
        }
    }
    # Pass 3: categorized Chinese summary - never leaks raw English
    # (tag priority = config tags array order)
    $tagZh = ''
    foreach ($tk in $tagKeysOrdered) {
        if (@($Entry.Tags) -contains $tk) { $tagZh = $tagName[$tk]; break }
    }
    # first segment of DisplayZh is the mapped Chinese site name (always CJK);
    # for legacy single-segment displays without a mapping, fall back to the
    # company display name so no raw slug ever leaks into the highlights
    $siteZh = (@($Entry.DisplayZh -split ' - '))[0]
    if ($siteZh -notmatch '[\u4e00-\u9fff]') {
        $coProp = $S.companyNames.PSObject.Properties[$Entry.Company]
        if ($coProp) { $siteZh = $coProp.Value }
    }
    $txt = ''
    if ($tagZh) { $txt = '[' + $tagZh + '] ' + $siteZh } else { $txt = $siteZh + ' 内容更新' }
    if (-not $Seen.ContainsKey($txt)) { $Seen[$txt] = $true; return $txt }
    return ''
}

# ---- Rule-based tagging: returns tag keys; ALL rules come from $S.tags ----
function Get-TagKeys {
    param([string]$Display, [string]$Url, [string]$AddedText, [int]$AddedCount, [bool]$IsInitial)
    $t = New-Object System.Collections.Generic.List[string]
    if ($IsInitial) { $t.Add('initial') }

    $pathText = "$Display $Url"
    $groupHit = @{}
    foreach ($td in $tagDefs) {
        $k = [string]$td.key
        if (-not $k) { continue }
        $g = ''
        if ($td.group) { $g = [string]$td.group }
        if ($g -and $groupHit.ContainsKey($g)) { continue }
        $hit = $false
        if ($td.match) {
            foreach ($m in @($td.match)) { if ($m -and $pathText -match [string]$m) { $hit = $true; break } }
        }
        if (-not $hit -and $td.added) {
            foreach ($a in @($td.added)) { if ($a -and $AddedText -match [string]$a) { $hit = $true; break } }
        }
        if (-not $hit -and $td.minAdded) {
            if ($AddedCount -ge [int]$td.minAdded) { $hit = $true }
        }
        if ($hit) {
            $t.Add($k)
            if ($g) { $groupHit[$g] = $true }
        }
    }
    if ($t.Count -eq 0 -and $fallbackTagKey) { $t.Add($fallbackTagKey) }
    return $t
}

# ---- Distill a short brief from added lines: keep title-ish lines only ----
function Get-Brief {
    param([string[]]$AddedLines, [int]$Max = 5)
    $brief = New-Object System.Collections.Generic.List[string]
    $seen = @{}
    $monthRe = '^(January|February|March|April|May|June|July|August|September|October|November|December)\s+\d{1,2},\s*\d{4}$'
    foreach ($l in $AddedLines) {
        $t = $l.Trim()
        # strip markdown heading/hash noise and inline <br> tags
        $t = $t -replace '^[#*\-_=~`\[\]]+\s*', '' -replace '\s*[#*_=~`]+$', '' -replace '<br\s*/?>', ' ' -replace '\s{2,}', ' '
        if ($t.Length -lt 15 -or $t.Length -gt 170) { continue }
        if ($t -match $monthRe) { continue }
        # Chinese junk lines (e.g. browser-version banners) come via $ZhNoise
        if ($ZhNoise -and $t -match $ZhNoise) { continue }
        # Skip pure numbers/dates/garbled lines: need real words (latin or CJK)
        if ($t -notmatch '[A-Za-z]{3}') { if ($t -notmatch '[\u4e00-\u9fff]{4}') { continue } }
        $k = $t.ToLower()
        if ($seen.ContainsKey($k)) { continue }
        $seen[$k] = $true
        $brief.Add($t)
        if ($brief.Count -ge $Max) { break }
    }
    return $brief
}

# ================= 1. Collect change entries from changes/*.md =================
$entries = New-Object System.Collections.Generic.List[object]
$mdFiles = @(Get-ChildItem -Path $OutputRoot -Recurse -Filter '*.md' | Where-Object { $_.FullName -match '[/\\]changes[/\\]' })
foreach ($f in $mdFiles) {
    $rel = $f.FullName.Substring($OutputRoot.Length + 1)
    $date = $f.BaseName
    if ($date -notmatch '^\d{4}-\d{2}-\d{2}$') { continue }
    # Normalize separators once: Windows yields '\', Unix yields '/'
    $rel = $rel -replace '\\', '/'
    $siteRel = $rel -replace '/changes/[^/]+\.md$', ''
    $isSub = ($siteRel -match '/pages/')

    $raw = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
    $display = $siteRel
    $url = ''
    $addedCount = 0
    $removedCount = 0
    $isInitial = $false
    $addedLines = New-Object System.Collections.Generic.List[string]
    $inAdded = $false

    $lines = $raw -split "`r?`n"
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        if ($i -eq 0) {
            if ($l -match '^# Initial snapshot for (.+?) on ') { $isInitial = $true; $display = $Matches[1] }
            elseif ($l -match '^# Diff for (.+?) on ') { $display = $Matches[1] }
        }
        if ($l -match '^- URL:\s*(.+)$') { $url = $Matches[1].Trim() }
        if ($l -match '^- Added:\s*(\d+)') { $addedCount = [int]$Matches[1] }
        if ($l -match '^- Removed:\s*(\d+)') { $removedCount = [int]$Matches[1] }
        if ($l -match '^## Added lines') { $inAdded = $true; continue }
        if ($l -match '^## ') { $inAdded = $false; continue }
        if ($inAdded -and $l.StartsWith('+ ')) { $addedLines.Add($l.Substring(2)) }
    }

    $tagKeys = Get-TagKeys -Display $display -Url $url -AddedText (($addedLines | Select-Object -First 150) -join ' ') -AddedCount $addedCount -IsInitial $isInitial
    $briefLines = @()
    if ($isInitial) {
        $briefLines = @($S.initialNote)
    }
    else {
        $briefLines = @(Get-Brief -AddedLines $addedLines | ForEach-Object { Convert-BriefZh $_ })
    }

    # company dir from the diff path (reliable even for old-format headers)
    $companyDir = (($rel -split '/')[0])

    $entries.Add([pscustomobject]@{
        Date = $date; Display = $display; DisplayZh = (Get-DisplayZh $display)
        Company = $companyDir; Url = $url
        Added = $addedCount; Removed = $removedCount
        Tags = @($tagKeys); Brief = @($briefLines)
        IsInitial = $isInitial; IsSub = $isSub
        Noise = (@($tagKeys) -contains 'noise')
        DiffRel = $rel
    })
}

# ================= 2. Parse logs for no-change / failed pages per day =================
$logDays = @{}
$logFiles = @(Get-ChildItem -Path $OutputRoot -Filter 'crawl-*.log')
foreach ($lf in $logFiles) {
    $d = $lf.BaseName -replace '^crawl-', ''
    if ($d -notmatch '^\d{4}-\d{2}-\d{2}$') { continue }
    if (-not $logDays.ContainsKey($d)) {
        $logDays[$d] = @{ NoChange = @{}; Failed = @{} }
    }
    foreach ($l in [System.IO.File]::ReadAllLines($lf.FullName)) {
        if ($l -match 'no change \[(.+?)\]') { $logDays[$d].NoChange[$Matches[1]] = $true }
        elseif ($l -match 'ERROR fetching (\S+)') { $logDays[$d].Failed[$Matches[1]] = $true }
    }
}

# url -> "company/name" map (to label failed seed pages nicely)
# NOTE: loop var must NOT be $s/$S - $S is the strings object (PS is
# case-insensitive, a $s loop var here silently clobbers every $S.xxx below)
$sitesFile = Join-Path $PSScriptRoot "..\config\sites.json"
$urlToSite = @{}
if (Test-Path $sitesFile) {
    $cfg = [System.IO.File]::ReadAllText($sitesFile, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
    foreach ($st in $cfg.sites) { $urlToSite[[string]$st.url] = "$($st.company)/$($st.name)" }
}

# ================= 3. Assemble HTML =================
$allDates = New-Object System.Collections.Generic.List[string]
foreach ($e in $entries) { if (-not $allDates.Contains($e.Date)) { $allDates.Add($e.Date) } }
foreach ($k in $logDays.Keys) { if (-not $allDates.Contains($k)) { $allDates.Add($k) } }
$sortedDates = @($allDates | Sort-Object -Descending)

$totalChanges = $entries.Count
$companySet = @{}
foreach ($e in $entries) {
    # DiffRel starts with the company dir ("company/site/..."), reliable even
    # for old-format diffs whose Display header lacks the company prefix
    $companySet[(($e.DiffRel -split '/')[0])] = $true
}

# ---- Tag colors: three hues only (blue / green / yellow), each at several
# alpha tiers. Hue rotates by config order, alpha deepens every 3 tags, so
# every tag in dashboard-strings.json renders a distinct tint inside the
# 3-color palette. CSS is generated per run - no hardcoded per-tag CSS. ----
$hueRgb = @('0,82,217', '0,158,102', '255,178,0')
$hueText = @('#0052d9', '#0c8a5f', '#a16207')
$alphaTiers = @(0.10, 0.16, 0.24)
$tagCss = New-Object System.Text.StringBuilder
$i = 0
foreach ($k in $tagKeysOrdered) {
    $hue = $i % 3
    $tier = [int][math]::Floor($i / 3) % $alphaTiers.Count
    [void]$tagCss.AppendLine('.' + $tagClass[$k] + '{background:rgba(' + $hueRgb[$hue] + ',' + $alphaTiers[$tier] + ');color:' + $hueText[$hue] + '}')
    $i++
}
# built-in UI marks (not part of the configurable tags array)
[void]$tagCss.AppendLine('.tag-initial{background:rgba(100,116,139,.14);color:#5a6b85}')
[void]$tagCss.AppendLine('.tag-sub{background:rgba(0,82,217,.08);color:#44689e;border:1px solid rgba(0,82,217,.18)}')
# neutral fallback for keys that no longer have a definition (e.g. stale
# "## <key>" sections in an old insights/*.md)
[void]$tagCss.AppendLine('.tag-fallback{background:rgba(100,116,139,.12);color:#6b7280}')

# Shared page CSS (both index.html and insights.html) - ASCII only.
# Visual language: light blue-gray canvas, white "floor" cards with large
# rounded corners, thin borders and soft shadows; deep-blue gradient hero
# carrying a repeating inline-SVG isometric-cube texture (3D pattern).
$css = @'
body{font-family:"Segoe UI",system-ui,-apple-system,"Microsoft YaHei",sans-serif;background:#f5f7fc;margin:0;color:#1f2328}
header{color:#fff;padding:36px 40px 30px;text-align:center;background-color:#0b1e44;background-image:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='170' height='170' viewBox='0 0 170 170'%3E%3Cg fill='none' stroke='rgba(255,255,255,0.06)' stroke-width='1'%3E%3Cpath d='M0 60h170M0 130h170M60 0v170M130 0v170'/%3E%3Cpath d='M152 18l14 7-14 7-14-7z' stroke='rgba(255,255,255,0.10)'/%3E%3Cpath d='M10 92l11 5.5-11 5.5-11-5.5z' stroke='rgba(255,255,255,0.08)'/%3E%3C/g%3E%3Cg%3E%3Cpath d='M85 34l25 12.5-25 12.5-25-12.5z' fill='rgba(255,255,255,0.16)'/%3E%3Cpath d='M60 46.5l25 12.5v15l-25-12.5z' fill='rgba(255,255,255,0.05)'/%3E%3Cpath d='M110 46.5l-25 12.5v15l25-12.5z' fill='rgba(255,255,255,0.09)'/%3E%3C/g%3E%3Cg%3E%3Cpath d='M40 118l16 8-16 8-16-8z' fill='rgba(255,255,255,0.12)'/%3E%3Cpath d='M24 126l16 8v10l-16-8z' fill='rgba(255,255,255,0.04)'/%3E%3Cpath d='M56 126l-16 8v10l16-8z' fill='rgba(255,255,255,0.07)'/%3E%3C/g%3E%3Cg%3E%3Cpath d='M140 108l12 6-12 6-12-6z' fill='rgba(255,255,255,0.10)'/%3E%3Cpath d='M128 114l12 6v8l-12-6z' fill='rgba(255,255,255,0.04)'/%3E%3Cpath d='M152 114l-12 6v8l12-6z' fill='rgba(255,255,255,0.06)'/%3E%3C/g%3E%3C/svg%3E"),linear-gradient(135deg,#14396e 0%,#0b1e44 55%,#0a1a3a 100%)}
header h1{margin:0 0 6px;font-size:26px;letter-spacing:.5px}
header p{margin:0;opacity:.75;font-size:13px}
.meta{display:flex;justify-content:center;gap:22px;margin-top:16px;font-size:13px;opacity:.9}
.meta b{font-size:20px;font-weight:600}
.wrap{max-width:900px;margin:24px auto 60px;padding:0 18px}
.day{background:#fff;border-radius:16px;border:1px solid #e6ebf4;box-shadow:0 4px 16px rgba(13,38,76,.06);margin-bottom:16px;overflow:hidden}
.day>summary{cursor:pointer;padding:16px 22px;font-size:16px;font-weight:600;list-style:none;display:flex;align-items:center;flex-wrap:wrap;gap:8px}
.day>summary::-webkit-details-marker{display:none}
.day>summary .arrow{transition:transform .2s;font-size:12px;color:#8a94a3}
.day[open]>summary .arrow{transform:rotate(90deg)}
.dates{color:#14213e}
.badge{display:inline-block;padding:3px 10px;border-radius:999px;font-size:12px;font-weight:500}
.b-changed{background:#e3eeff;color:#0b54d6}
.b-nochange{background:#eef1f6;color:#6b7280}
.b-failed{background:#ffe3e3;color:#b91c1c}
.site{border-top:1px solid #eef1f6;padding:13px 22px}
.site.sub{background:#fafbff}
.site-head{display:flex;align-items:center;flex-wrap:wrap;gap:6px}
.site-name{font-weight:600;font-size:14.5px;color:#14213e}
.site-count{font-size:12.5px;color:#6b7280}
.tag{display:inline-block;padding:2px 9px;border-radius:999px;font-size:11.5px;font-weight:500;white-space:nowrap}
a.difflink{font-size:12px;color:#0052d9;text-decoration:none;margin-left:8px;white-space:nowrap}
a.difflink:hover{text-decoration:underline}
a.urllink{display:inline-flex;align-items:center;margin-left:auto;color:#8a94a3;text-decoration:none;line-height:1}
a.urllink:hover{color:#0052d9}
a.urllink svg{width:14px;height:14px;display:block}
.brief{margin:8px 0 0 0;padding-left:22px;color:#374151;font-size:13.5px}
.brief li{margin:4px 0;line-height:1.45}
.brief.none{list-style:none;padding-left:0;color:#9aa7b8;font-style:italic}
.daypoints{margin:14px 22px 2px;background:#eef4ff;border:1px solid #d6e3f8;border-radius:12px;padding:12px 16px}
.dp-title{font-size:13px;font-weight:600;color:#0052d9;margin-bottom:8px;letter-spacing:.5px}
.dp-row{display:flex;gap:10px;font-size:13px;line-height:1.7;margin:3px 0;align-items:baseline}
.dp-co{flex:0 0 88px;font-weight:600;color:#14213e}
.dp-items{color:#374151}
.dp-num{display:inline-block;min-width:20px;color:#0052d9;font-weight:600}
.dp-items .sep{display:inline-block;width:12px}
.group{border-top:1px solid #eef1f6;padding:10px 22px;background:#f8fafd}
.group summary{cursor:pointer;font-size:13px;color:#6b7280}
.group .items{margin-top:8px;display:flex;flex-wrap:wrap;gap:6px}
.group .item{font-size:12px;color:#4b5563;background:#edf1f7;padding:2px 8px;border-radius:8px}
.empty{color:#9aa7b8;text-align:center;padding:40px;font-size:14px}
footer{text-align:center;color:#9aa7b8;font-size:12px;padding:20px}
'@

# Tab navigation (shared by both pages): sticky bar below the header, two
# equal-width tabs filling the whole width
$cssTabs = @'
.tabs{position:sticky;top:0;z-index:50;display:flex;background:#fff;border-bottom:1px solid #e6ebf4;box-shadow:0 2px 8px rgba(15,23,42,.06)}
.tab{flex:1;text-align:center;padding:15px 0;font-size:16px;font-weight:500;color:#6b7280;text-decoration:none;border-bottom:3px solid transparent;margin-bottom:-1px}
.tab:hover{color:#14213e;background:#f8fafd}
.tab.active{color:#14213e;font-weight:700;border-bottom-color:#0052d9}
'@

# Monthly insights page specific
$cssIns = @'
.ins-stats{margin:12px 22px 2px;background:#f8fafd;border:1px solid #eef2f8;border-radius:12px;padding:10px 14px}
.ins-chips{display:flex;flex-wrap:wrap;gap:6px}
.ins-chip .n{opacity:.75;font-weight:600}
.ins-section{margin:14px 22px 2px}
.ins-h{display:flex;align-items:center;gap:8px;margin-bottom:8px}
.ins-h .t{font-weight:600;font-size:15px;color:#14213e}
.ins-bullets{margin:0;padding-left:26px;color:#374151;font-size:13px;list-style:disc}
.ins-bullets li{margin:0 0 16px 0;line-height:1.7}
.ins-bullets li:last-child{margin-bottom:0}
.ins-bullets li .p{margin:0 0 7px 0}
.ins-bullets li .p:last-child{margin-bottom:0}
.ins-bullets b{color:#1f2328}
.ins-stats .h{font-size:13px;color:#6b7280;margin-bottom:6px}
.ins-chip{font-size:12.5px;padding:3px 10px;border-radius:11px;font-weight:500;white-space:nowrap}
.ins-empty{margin:12px 22px;color:#9ca3af;font-style:italic;font-size:13px}
'@

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('<!DOCTYPE html>')
[void]$sb.AppendLine('<html lang="zh-CN">')
[void]$sb.AppendLine('<head>')
[void]$sb.AppendLine('<meta charset="utf-8">')
[void]$sb.AppendLine('<meta name="viewport" content="width=device-width, initial-scale=1">')
[void]$sb.AppendLine(('<title>' + (Escape-Html $S.title) + '</title>'))
[void]$sb.AppendLine('<style>')
[void]$sb.AppendLine($css)
[void]$sb.AppendLine($cssTabs)
[void]$sb.AppendLine($tagCss)
[void]$sb.AppendLine('</style>')
[void]$sb.AppendLine('</head>')
[void]$sb.AppendLine('<body>')

[void]$sb.AppendLine('<header>')
[void]$sb.AppendLine(('<h1>' + (Escape-Html $S.title) + '</h1>'))
[void]$sb.AppendLine(('<p>' + (Escape-Html $S.subtitle) + '</p>'))
[void]$sb.AppendLine('<div class="meta">')
[void]$sb.AppendLine(('<div><b>' + $sortedDates.Count + '</b> ' + (Escape-Html $S.totalDays) + '</div>'))
[void]$sb.AppendLine(('<div><b>' + $totalChanges + '</b> ' + (Escape-Html $S.totalChanges) + '</div>'))
[void]$sb.AppendLine(('<div><b>' + $companySet.Count + '</b> ' + (Escape-Html $S.companies) + '</div>'))
[void]$sb.AppendLine('</div></header>')
[void]$sb.AppendLine('<nav class="tabs">')
[void]$sb.AppendLine(('<a class="tab active" href="index.html">' + (Escape-Html $S.tabDaily) + '</a>'))
[void]$sb.AppendLine(('<a class="tab" href="insights.html">' + (Escape-Html $S.tabInsights) + '</a>'))
[void]$sb.AppendLine('</nav>')

[void]$sb.AppendLine('<div class="wrap">')

$dayIndex = 0
foreach ($date in $sortedDates) {
    $dayEntries = @($entries | Where-Object { $_.Date -eq $date })
    $noChangeNames = @()
    $failedNames = @()
    if ($logDays.ContainsKey($date)) {
        $noChangeNames = @($logDays[$date].NoChange.Keys | Sort-Object)
        $failedNames = @($logDays[$date].Failed.Keys | Sort-Object)
    }

    # changed first (most added lines first, noise last)
    $changed = @($dayEntries | Where-Object { -not $_.Noise } | Sort-Object -Property @{ Expression = 'Added'; Descending = $true })
    $noise = @($dayEntries | Where-Object { $_.Noise })

    $openAttr = ''
    if ($dayIndex -eq 0) { $openAttr = ' open' }

    [void]$sb.AppendLine(('<details class="day"' + $openAttr + '>'))
    [void]$sb.AppendLine('<summary>')
    [void]$sb.AppendLine('<span class="arrow">&#9654;</span>')
    [void]$sb.AppendLine(('<span class="dates">' + $date + '</span>'))
    if ($dayEntries.Count -gt 0) {
        [void]$sb.AppendLine(('<span class="badge b-changed">' + $dayEntries.Count + ' ' + (Escape-Html $S.changedBadge) + '</span>'))
    }
    if ($noChangeNames.Count -gt 0) {
        [void]$sb.AppendLine(('<span class="badge b-nochange">' + $noChangeNames.Count + ' ' + (Escape-Html $S.noChangeBadge) + '</span>'))
    }
    if ($failedNames.Count -gt 0) {
        [void]$sb.AppendLine(('<span class="badge b-failed">' + $failedNames.Count + ' ' + (Escape-Html $S.failedBadge) + '</span>'))
    }
    [void]$sb.AppendLine('</summary>')

    # ---- "today's highlights": one Chinese line per company, distilled from
    # the day's non-noise entries (higher-priority tags first) ----
    $highlight = @($dayEntries | Where-Object { -not $_.Noise -and -not $_.IsInitial })
    if ($highlight.Count -gt 0) {
        # tag priority = position in the config tags array
        $tagRank = @{}
        $rankIdx = 0
        foreach ($k in $tagKeysOrdered) { $tagRank[$k] = $rankIdx; $rankIdx++ }
        $tagRankCount = $tagRank.Count + 1
        $byCompany = @{}
        foreach ($e in $highlight) {
            if (-not $byCompany.ContainsKey($e.Company)) { $byCompany[$e.Company] = New-Object System.Collections.Generic.List[object] }
            $byCompany[$e.Company].Add($e)
        }
        $coOrder = @($byCompany.Keys | Sort-Object -Property @{ Expression = { -($byCompany[$_][0].Added) } })
        [void]$sb.AppendLine('<div class="daypoints">')
        [void]$sb.AppendLine(('<div class="dp-title">' + (Escape-Html $S.dayPointsTitle) + '</div>'))
        foreach ($co in $coOrder) {
            $sorted = @($byCompany[$co] | Sort-Object -Property @{ Expression = { $minRank = $tagRankCount; foreach ($tk in $_.Tags) { if ($tagRank.ContainsKey($tk) -and $tagRank[$tk] -lt $minRank) { $minRank = $tagRank[$tk] } }; $minRank } }, @{ Expression = 'Added'; Descending = $true })
            $coName = $co
            $coProp = $S.companyNames.PSObject.Properties[$co]
            if ($coProp) { $coName = $coProp.Value }
            $seenPts = @{}
            $parts = New-Object System.Collections.Generic.List[string]
            foreach ($e in $sorted) {
                if ($parts.Count -ge 3) { break }
                $txt = Select-PointText -Entry $e -Seen $seenPts
                if (-not $txt) { continue }
                if ($txt.Length -gt 80) { $txt = $txt.Substring(0, 80) + '...' }
                $parts.Add($txt)
            }
            if ($parts.Count -eq 0) { continue }
            [void]$sb.AppendLine('<div class="dp-row">')
            [void]$sb.AppendLine(('<span class="dp-co">' + (Escape-Html $coName) + '</span>'))
            $numIdx = 0
            $numHtml = @()
            foreach ($p in $parts) {
                $numIdx++
                $numHtml += (('<span class="dp-num">' + $numIdx + '.</span>' + (Escape-Html $p)))
            }
            [void]$sb.AppendLine(('<span class="dp-items">' + ($numHtml -join '<span class="sep"></span>') + '</span>'))
            [void]$sb.AppendLine('</div>')
        }
        [void]$sb.AppendLine('</div>')
    }

    foreach ($e in $changed) {
        [void]$sb.AppendLine(('<div class="site' + ($(if ($e.IsSub) { ' sub' } else { '' })) + '">'))
        [void]$sb.AppendLine('<div class="site-head">')
        [void]$sb.AppendLine(('<span class="site-name" title="' + (Escape-Html $e.Display) + '">' + (Escape-Html $e.DisplayZh) + '</span>'))
        if ($e.IsSub) { [void]$sb.AppendLine(('<span class="tag tag-sub">' + (Escape-Html $S.subpageMark) + '</span>')) }
        foreach ($tk in $e.Tags) {
            if ($tk -eq 'initial') { $label = $S.initialTag; $cls = 'tag-initial' }
            else {
                $label = $tagName[$tk]
                if (-not $label) { $label = $tk }
                $cls = $tagClass[$tk]
                if (-not $cls) { $cls = 'tag-fallback' }
            }
            [void]$sb.AppendLine(('<span class="tag ' + $cls + '">' + (Escape-Html $label) + '</span>'))
        }
        if ($e.IsInitial) {
            [void]$sb.AppendLine(('<span class="site-count">' + (Escape-Html $S.baselineMark) + '</span>'))
        }
        else {
            [void]$sb.AppendLine(('<span class="site-count">+' + $e.Added + ' / -' + $e.Removed + '</span>'))
        }
        [void]$sb.AppendLine((Get-PageLinkHtml $e.Url))
        [void]$sb.AppendLine(('<a class="difflink" href="' + (Escape-Html $e.DiffRel) + '">' + (Escape-Html $S.viewDiff) + ' &rarr;</a>'))
        [void]$sb.AppendLine('</div>')
        if ($e.Brief.Count -gt 0) {
            [void]$sb.AppendLine('<ul class="brief">')
            foreach ($b in $e.Brief) { [void]$sb.AppendLine('<li>' + (Escape-Html $b) + '</li>') }
            [void]$sb.AppendLine('</ul>')
        }
        [void]$sb.AppendLine('</div>')
    }

    foreach ($e in $noise) {
        [void]$sb.AppendLine(('<div class="site sub"><div class="site-head">'))
        [void]$sb.AppendLine(('<span class="site-name" title="' + (Escape-Html $e.Display) + '">' + (Escape-Html $e.DisplayZh) + '</span>'))
        if ($e.IsSub) { [void]$sb.AppendLine(('<span class="tag tag-sub">' + (Escape-Html $S.subpageMark) + '</span>')) }
        $noiseCls = $tagClass['noise']
        if (-not $noiseCls) { $noiseCls = 'tag-fallback' }
        $noiseLabel = $tagName['noise']
        if (-not $noiseLabel) { $noiseLabel = 'noise' }
        [void]$sb.AppendLine(('<span class="tag ' + $noiseCls + '">' + (Escape-Html $noiseLabel) + '</span>'))
        [void]$sb.AppendLine(('<span class="site-count">+' + $e.Added + ' / -' + $e.Removed + '</span>'))
        [void]$sb.AppendLine((Get-PageLinkHtml $e.Url))
        [void]$sb.AppendLine(('<a class="difflink" href="' + (Escape-Html $e.DiffRel) + '">' + (Escape-Html $S.viewDiff) + ' &rarr;</a>'))
        [void]$sb.AppendLine('</div></div>')
    }

    if ($failedNames.Count -gt 0) {
        [void]$sb.AppendLine('<details class="group">')
        [void]$sb.AppendLine(('<summary>' + $failedNames.Count + ' ' + (Escape-Html $S.failedGroupTitle) + '</summary>'))
        [void]$sb.AppendLine('<div class="items">')
        foreach ($u in $failedNames) {
            $label = $u
            if ($urlToSite.ContainsKey($u)) {
                $label = $urlToSite[$u]
                $siteProp = $S.siteNames.PSObject.Properties[$urlToSite[$u]]
                if ($siteProp) { $label = $siteProp.Value }
            }
            [void]$sb.AppendLine(('<span class="item">' + (Escape-Html $label) + '</span>'))
        }
        [void]$sb.AppendLine('</div></details>')
    }

    if ($noChangeNames.Count -gt 0) {
        [void]$sb.AppendLine('<details class="group">')
        [void]$sb.AppendLine(('<summary>' + $noChangeNames.Count + ' ' + (Escape-Html $S.noChangeGroupTitle) + '</summary>'))
        [void]$sb.AppendLine('<div class="items">')
        foreach ($n in $noChangeNames) { [void]$sb.AppendLine(('<span class="item">' + (Escape-Html $n) + '</span>')) }
        [void]$sb.AppendLine('</div></details>')
    }

    if ($dayEntries.Count -eq 0 -and $noChangeNames.Count -eq 0 -and $failedNames.Count -eq 0) {
        [void]$sb.AppendLine(('<div class="empty">' + (Escape-Html $S.noData) + '</div>'))
    }

    [void]$sb.AppendLine('</details>')
    $dayIndex = $dayIndex + 1
}

if ($sortedDates.Count -eq 0) {
    [void]$sb.AppendLine(('<div class="empty">' + (Escape-Html $S.emptyHint) + '</div>'))
}

[void]$sb.AppendLine('</div>')
[void]$sb.AppendLine(('<footer>' + (Escape-Html $S.generatedAt) + ': ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '</footer>'))
[void]$sb.AppendLine('</body>')
[void]$sb.AppendLine('</html>')

$htmlFile = Join-Path $OutputRoot 'index.html'
[System.IO.File]::WriteAllText($htmlFile, $sb.ToString(), $Utf8)
Write-Output ("Dashboard -> " + $htmlFile)

# ================= 4. Monthly insights page (insights.html) =================
# Stats are computed from $entries (pages with real changes per month and
# their tag distribution). Insight bullets: every CLOSED month that has
# change data but no insights/YYYY-MM.md file yet gets a rule-based factual
# auto-draft written below (drafts are never regenerated/overwritten once
# the file exists, so AI/human refinements stay). AI/humans refine the file
# using "## <tag-key>" sections with "- bullet" lines, rendered here.

$insTagOrder = $tagKeysOrdered

# ---- Auto-draft monthly insights: runs on every rebuild, so the first crawl
# (or rebuild) in a new month drafts the previous closed month automatically.
# One factual bullet per tag: update count, companies involved, top updates
# by added-line count. Current (still-open) month is skipped; noise entries
# and first-capture baselines are excluded. ----
$curMonth = (Get-Date -Format 'yyyy-MM')
$insDir = Join-Path $OutputRoot 'insights'
$draftMonths = @{}
foreach ($e in $entries) {
    if ($e.IsInitial) { continue }
    $em = $e.Date.Substring(0, 7)
    if (-not $draftMonths.ContainsKey($em)) { $draftMonths[$em] = New-Object System.Collections.Generic.List[object] }
    $draftMonths[$em].Add($e)
}
foreach ($em in @($draftMonths.Keys)) {
    if ($em -ge $curMonth) { continue }          # only closed months get a draft
    $draftFile = Join-Path $insDir ($em + '.md')
    if (Test-Path $draftFile) { continue }       # never overwrite existing work
    $me = $draftMonths[$em]
    $sbIns = New-Object System.Text.StringBuilder
    [void]$sbIns.AppendLine(('# Monthly Insights Draft - ' + $em))
    [void]$sbIns.AppendLine('')
    [void]$sbIns.AppendLine(('> ' + $S.insDraftNote))
    [void]$sbIns.AppendLine('')
    foreach ($tk in $tagKeysOrdered) {
        if ($tk -eq 'noise') { continue }
        $tagged = @($me | Where-Object { @($_.Tags) -contains $tk -and -not $_.Noise })
        if ($tagged.Count -eq 0) { continue }
        $coSet = @{}
        foreach ($te in $tagged) { $coSet[$te.Company] = $true }
        $coNames = @()
        foreach ($co in @($coSet.Keys)) {
            $coProp = $S.companyNames.PSObject.Properties[$co]
            if ($coProp) { $coNames += [string]$coProp.Value } else { $coNames += $co }
        }
        $topParts = @()
        $top = @($tagged | Sort-Object -Property @{ Expression = 'Added'; Descending = $true } | Select-Object -First 2)
        foreach ($te in $top) { $topParts += ($S.insDraftTopFmt -f $te.DisplayZh, $te.Added) }
        [void]$sbIns.AppendLine(('## ' + $tk))
        [void]$sbIns.AppendLine(('- ' + ($S.insDraftTagFmt -f $tagName[$tk], $tagged.Count, ($coNames -join $S.insDraftJoiner), ($topParts -join $S.insDraftJoiner))))
        [void]$sbIns.AppendLine('')
    }
    if (-not (Test-Path $insDir)) { New-Item -ItemType Directory -Path $insDir | Out-Null }
    [System.IO.File]::WriteAllText($draftFile, $sbIns.ToString(), $Utf8)
    Write-Output ("Insight draft -> " + $draftFile)
}

# months that have data (from change entries)
$insMonths = New-Object System.Collections.Generic.List[string]
foreach ($e in $entries) {
    $m = $e.Date.Substring(0, 7)
    if (-not $insMonths.Contains($m)) { $insMonths.Add($m) }
}
# months covered by an insights file but lacking change entries (keep them visible)
$insDir = Join-Path $OutputRoot 'insights'
$insightFiles = @{}
if (Test-Path $insDir) {
    foreach ($f in @(Get-ChildItem -Path $insDir -Filter '*.md')) {
        if ($f.BaseName -notmatch '^\d{4}-\d{2}$') { continue }
        if (-not $insMonths.Contains($f.BaseName)) { $insMonths.Add($f.BaseName) }
        # parse "## <tag-key>" sections -> list of "- bullet" lines
        $sections = @{}
        $cur = ''
        foreach ($l in [System.IO.File]::ReadAllLines($f.FullName, [System.Text.Encoding]::UTF8)) {
            if ($l -match '^##\s+(\S+)') {
                $cur = $Matches[1]
                if (-not $sections.ContainsKey($cur)) { $sections[$cur] = New-Object System.Collections.Generic.List[string] }
                continue
            }
            if ($l -match '^#\s') { continue }  # month title line
            if ($cur -and $l -match '^\s*-\s+(.+)$') { $sections[$cur].Add($Matches[1].Trim()) }
        }
        $insightFiles[$f.BaseName] = $sections
    }
}
$sortedInsMonths = @($insMonths | Sort-Object -Descending)

# per-month stats: changed pages, companies, tag counts (initial captures excluded)
$monthStats = @{}
$totalInsPages = 0
foreach ($e in $entries) {
    if ($e.IsInitial) { continue }
    $m = $e.Date.Substring(0, 7)
    if (-not $monthStats.ContainsKey($m)) { $monthStats[$m] = @{ Pages = 0; Companies = @{}; Tags = @{} } }
    $monthStats[$m].Pages++
    $totalInsPages++
    $monthStats[$m].Companies[$e.Company] = $true
    foreach ($tk in $e.Tags) {
        if ($tk -eq 'initial') { continue }
        if (-not $monthStats[$m].Tags.ContainsKey($tk)) { $monthStats[$m].Tags[$tk] = 0 }
        $monthStats[$m].Tags[$tk]++
    }
}

$sb2 = New-Object System.Text.StringBuilder
[void]$sb2.AppendLine('<!DOCTYPE html>')
[void]$sb2.AppendLine('<html lang="zh-CN">')
[void]$sb2.AppendLine('<head>')
[void]$sb2.AppendLine('<meta charset="utf-8">')
[void]$sb2.AppendLine('<meta name="viewport" content="width=device-width, initial-scale=1">')
[void]$sb2.AppendLine(('<title>' + (Escape-Html $S.insightsTitle) + '</title>'))
[void]$sb2.AppendLine('<style>')
[void]$sb2.AppendLine($css)
[void]$sb2.AppendLine($cssTabs)
[void]$sb2.AppendLine($cssIns)
[void]$sb2.AppendLine($tagCss)
[void]$sb2.AppendLine('</style>')
[void]$sb2.AppendLine('</head>')
[void]$sb2.AppendLine('<body>')
[void]$sb2.AppendLine('<header>')
[void]$sb2.AppendLine(('<h1>' + (Escape-Html $S.insightsTitle) + '</h1>'))
[void]$sb2.AppendLine(('<p>' + (Escape-Html $S.insightsSubtitle) + '</p>'))
[void]$sb2.AppendLine('<div class="meta">')
[void]$sb2.AppendLine(('<div><b>' + $sortedInsMonths.Count + '</b> ' + (Escape-Html $S.insightsMetaMonths) + '</div>'))
[void]$sb2.AppendLine(('<div><b>' + $totalInsPages + '</b> ' + (Escape-Html $S.insightsMetaPages) + '</div>'))
[void]$sb2.AppendLine('</div></header>')
[void]$sb2.AppendLine('<nav class="tabs">')
[void]$sb2.AppendLine(('<a class="tab" href="index.html">' + (Escape-Html $S.tabDaily) + '</a>'))
[void]$sb2.AppendLine(('<a class="tab active" href="insights.html">' + (Escape-Html $S.tabInsights) + '</a>'))
[void]$sb2.AppendLine('</nav>')
[void]$sb2.AppendLine('<div class="wrap">')

$insIdx = 0
foreach ($m in $sortedInsMonths) {
    $openAttr = ''
    if ($insIdx -eq 0) { $openAttr = ' open' }
    [void]$sb2.AppendLine(('<details class="day"' + $openAttr + '>'))
    [void]$sb2.AppendLine('<summary>')
    [void]$sb2.AppendLine('<span class="arrow">&#9654;</span>')
    [void]$sb2.AppendLine(('<span class="dates">' + $m + '</span>'))
    if ($monthStats.ContainsKey($m)) {
        [void]$sb2.AppendLine(('<span class="badge b-changed">' + $monthStats[$m].Pages + ' ' + (Escape-Html $S.monthChangedPages) + '</span>'))
        [void]$sb2.AppendLine(('<span class="badge b-nochange">' + $monthStats[$m].Companies.Count + ' ' + (Escape-Html $S.monthCompanies) + '</span>'))
    }
    [void]$sb2.AppendLine('</summary>')

    # auto-computed tag distribution chips
    if ($monthStats.ContainsKey($m) -and $monthStats[$m].Tags.Count -gt 0) {
        [void]$sb2.AppendLine('<div class="ins-stats">')
        [void]$sb2.AppendLine(('<div class="h">' + (Escape-Html $S.monthTagDistTitle) + '</div>'))
        [void]$sb2.AppendLine('<div class="ins-chips">')
        $tagPairs = @($monthStats[$m].Tags.GetEnumerator() | Sort-Object -Property Value -Descending)
        foreach ($tp in $tagPairs) {
            $cls = $tagClass[$tp.Key]
            if (-not $cls) { $cls = 'tag-fallback' }
            $label = $tagName[$tp.Key]
            if (-not $label) { $label = $tp.Key }
            [void]$sb2.AppendLine(('<span class="ins-chip ' + $cls + '">' + (Escape-Html $label) + ' <span class="n">&times;' + $tp.Value + '</span></span>'))
        }
        [void]$sb2.AppendLine('</div></div>')
    }

    # AI-written insight bullets grouped by tag
    $hasIns = $false
    if ($insightFiles.ContainsKey($m)) {
        $sections = $insightFiles[$m]
        $orderedKeys = @()
        foreach ($k in $insTagOrder) { if ($sections.ContainsKey($k) -and $sections[$k].Count -gt 0) { $orderedKeys += $k } }
        foreach ($k in @($sections.Keys)) { if ($orderedKeys -notcontains $k -and $sections[$k].Count -gt 0) { $orderedKeys += $k } }
        foreach ($k in $orderedKeys) {
            $cls = $tagClass[$k]
            if (-not $cls) { $cls = 'tag-fallback' }
            $label = $tagName[$k]
            if (-not $label) { $label = $k }
            [void]$sb2.AppendLine('<div class="ins-section">')
            [void]$sb2.AppendLine('<div class="ins-h"><span class="tag ' + $cls + '">' + (Escape-Html $label) + '</span></div>')
            [void]$sb2.AppendLine('<ul class="ins-bullets">')
            foreach ($b in $sections[$k]) {
                $bh = (Escape-Html $b)
                # render summary/opinion/advice as separate blocks with real
                # spacing between them (keys externalized via insBoldKeys)
                $isStructured = $false
                if ($S.insBoldKeys) {
                    foreach ($bk in $S.insBoldKeys) { if ($bh.Contains($bk)) { $isStructured = $true; break } }
                }
                if ($isStructured) {
                    foreach ($bk in $S.insBoldKeys) {
                        $bh = $bh.Replace($bk, '</div><div class="p"><b>' + $bk + '</b>')
                    }
                    # drop the leading </div> left by the first key; if any
                    # plain text precedes the first key, wrap it too
                    $bh = $bh -replace '^(</div>)+', ''
                    if (-not $bh.StartsWith('<div class="p">')) { $bh = '<div class="p">' + $bh }
                    $bh = $bh + '</div>'
                }
                [void]$sb2.AppendLine('<li>' + $bh + '</li>')
            }
            [void]$sb2.AppendLine('</ul></div>')
            $hasIns = $true
        }
    }
    if (-not $hasIns) {
        [void]$sb2.AppendLine(('<div class="ins-empty">' + (Escape-Html $S.monthInsightEmpty) + '</div>'))
    }

    [void]$sb2.AppendLine('</details>')
    $insIdx++
}

if ($sortedInsMonths.Count -eq 0) {
    [void]$sb2.AppendLine(('<div class="empty">' + (Escape-Html $S.emptyHint) + '</div>'))
}

[void]$sb2.AppendLine('</div>')
[void]$sb2.AppendLine(('<footer>' + (Escape-Html $S.generatedAt) + ': ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '</footer>'))
[void]$sb2.AppendLine('</body>')
[void]$sb2.AppendLine('</html>')

$insFile = Join-Path $OutputRoot 'insights.html'
[System.IO.File]::WriteAllText($insFile, $sb2.ToString(), $Utf8)
Write-Output ("Insights  -> " + $insFile)
