#!/usr/bin/env fish

# Test suite for savid

set -g passes 0
set -g failures 0

function pass
    set -g passes (math $passes + 1)
    echo "  ok - $argv[1]"
end

function fail
    set -g failures (math $failures + 1)
    echo "  FAIL - $argv[1]"
    if set -q argv[2]; and set -q argv[3]
        echo "    expected: $argv[2]"
        echo "    got:      $argv[3]"
    end
end

function assert_equal
    if test "$argv[1]" = "$argv[2]"
        pass "$argv[3]"
    else
        fail "$argv[3]" "$argv[1]" "$argv[2]"
    end
end

# Source the functions under test
set -l repo_root (status dirname)/..
source $repo_root/functions/_savid_sanitize.fish
source $repo_root/functions/savid.fish

# Create mock executables so `command -q` checks pass
set -g mock_bin (mktemp -d)
printf '#!/bin/sh\n' > $mock_bin/yt-dlp
chmod +x $mock_bin/yt-dlp
printf '#!/bin/sh\n' > $mock_bin/exiftool
chmod +x $mock_bin/exiftool
set -gx PATH $mock_bin $PATH

# ============================================================
echo "# _savid_sanitize"
# ============================================================

assert_equal "hello world" (_savid_sanitize "hello world") "passthrough clean string"
assert_equal "hello world" (_savid_sanitize "hello  world") "collapse multiple spaces"
assert_equal "hello world" (_savid_sanitize "  hello world  ") "trim whitespace"
assert_equal "helloworld" (_savid_sanitize 'hello<>:"/\\|?*world') "strip forbidden chars"
assert_equal "file name" (_savid_sanitize "  file   name  ") "combined trim and collapse"

set -l result (_savid_sanitize "")
assert_equal "" "$result" "empty string stays empty"

# ============================================================
echo "# savid - argument validation"
# ============================================================

set -l output (savid 2>&1)
set -l st $status
assert_equal 1 $st "missing URL returns error"

set -l output (savid 'http://example.com/test.m3u8' 2>&1)
set -l st $status
assert_equal 1 $st "missing title returns error"

set -l output (savid --help 2>&1)
set -l st $status
assert_equal 0 $st "help returns success"

# ============================================================
echo "# savid - filename generation"
# ============================================================

# Override yt-dlp and exiftool with Fish functions (take priority over PATH)
function yt-dlp
    for i in (seq (count $argv))
        if test "$argv[$i]" = "-o"
            set -g captured_filename $argv[(math $i + 1)]
        end
    end
    set -g captured_yt_args $argv
    return 0
end

function exiftool
    set -g captured_exif_args $argv
    return 0
end

set -g captured_filename ""
savid 'http://example.com/test.m3u8' --title 'My Episode' >/dev/null 2>&1
assert_equal "My Episode.mp4" "$captured_filename" "title only"

set -g captured_filename ""
savid 'http://example.com/test.m3u8' --title 'My Episode' --show 'Cool Show' >/dev/null 2>&1
assert_equal "Cool Show - My Episode.mp4" "$captured_filename" "show + title"

set -g captured_filename ""
savid 'http://example.com/test.m3u8' --title 'My Episode' --show 'Cool Show' --year 2026 >/dev/null 2>&1
assert_equal "Cool Show - S2026 - My Episode.mp4" "$captured_filename" "show + year + title"

set -g captured_filename ""
savid 'http://example.com/test.m3u8' --title 'My Episode' --show 'Cool Show' --episode 3 >/dev/null 2>&1
assert_equal "Cool Show - E03 - My Episode.mp4" "$captured_filename" "show + episode + title"

set -g captured_filename ""
savid 'http://example.com/test.m3u8' --title 'My Episode' --show 'Cool Show' --year 2026 --episode 3 >/dev/null 2>&1
assert_equal "Cool Show - S2026E03 - My Episode.mp4" "$captured_filename" "show + year + episode + title"

set -g captured_filename ""
savid 'http://example.com/test.m3u8' --title 'My Episode' --show 'Cool Show' --year 2026 --episode 3 --artist 'John Doe' >/dev/null 2>&1
assert_equal "Cool Show - S2026E03 - John Doe - My Episode.mp4" "$captured_filename" "all fields"

set -g captured_filename ""
savid 'http://example.com/test.m3u8' --title 'My Episode' --year 2026 >/dev/null 2>&1
assert_equal "2026 - My Episode.mp4" "$captured_filename" "year only (no show)"

set -g captured_filename ""
savid 'http://example.com/test.m3u8' --title 'My Episode' --artist 'John Doe' >/dev/null 2>&1
assert_equal "John Doe - My Episode.mp4" "$captured_filename" "artist + title"

set -g captured_filename ""
savid 'http://example.com/test.m3u8' --title 'Episode: "Test"' --show 'My<Show' >/dev/null 2>&1
assert_equal "MyShow - Episode Test.mp4" "$captured_filename" "special chars stripped from filename"

set -g captured_filename ""
savid 'http://example.com/test.m3u8' --title 'Ep' --show 'S' --episode 5 >/dev/null 2>&1
assert_equal "S - E05 - Ep.mp4" "$captured_filename" "single-digit episode zero-padded"

set -g captured_filename ""
savid 'http://example.com/test.m3u8' --title 'Ep' --show 'S' --episode 12 >/dev/null 2>&1
assert_equal "S - E12 - Ep.mp4" "$captured_filename" "two-digit episode unchanged"

# ============================================================
echo "# savid - yt-dlp arguments"
# ============================================================

set -g captured_yt_args
savid 'http://example.com/test.m3u8' --title 'Test' >/dev/null 2>&1
assert_equal "--" "$captured_yt_args[-2]" "-- separator before URL"
assert_equal "http://example.com/test.m3u8" "$captured_yt_args[-1]" "URL is last argument"

set -g captured_yt_args
savid 'http://example.com/test.m3u8' --title 'Test' --referer 'http://example.com' >/dev/null 2>&1
if contains -- "--referer" $captured_yt_args
    pass "referer passed to yt-dlp"
else
    fail "referer passed to yt-dlp"
end

set -g captured_yt_args
savid 'http://example.com/test.m3u8' --title 'Test' --cookie 'session=abc' >/dev/null 2>&1
if contains -- "Cookie: session=abc" $captured_yt_args
    pass "cookie passed as header"
else
    fail "cookie passed as header"
end

set -g captured_yt_args
set -gx DLCOOKIE "env_cookie=xyz"
savid 'http://example.com/test.m3u8' --title 'Test' >/dev/null 2>&1
if contains -- "Cookie: env_cookie=xyz" $captured_yt_args
    pass "DLCOOKIE env var used"
else
    fail "DLCOOKIE env var used"
end
set -e DLCOOKIE

set -g captured_yt_args
savid 'http://example.com/test.m3u8' --title 'Test' --force >/dev/null 2>&1
if contains -- "--force-overwrites" $captured_yt_args; and contains -- "--no-download-archive" $captured_yt_args
    pass "force flags passed"
else
    fail "force flags passed"
end

# ============================================================
# Cleanup
# ============================================================
functions -e yt-dlp
functions -e exiftool
rm -rf $mock_bin

# ============================================================
echo
echo "Results: $passes passed, $failures failed"
if test $failures -gt 0
    exit 1
end
