# savid

Save an HLS stream, name it nicely, and tag metadata.

Downloads a video from an `.m3u8` playlist URL using [yt-dlp](https://github.com/yt-dlp/yt-dlp), builds a clean filename from show/season/episode/artist/title, and writes matching metadata tags via [exiftool](https://exiftool.org/).

## Install

With [Fisher](https://github.com/jorgebucaran/fisher):

```
fisher install laermannjan/savid
```

## Dependencies

- [yt-dlp](https://github.com/yt-dlp/yt-dlp)
- [exiftool](https://exiftool.org/) (optional, for metadata tagging)

## Usage

```
savid [OPTIONS] URL
```

### Options

| Flag | Description |
|---|---|
| `-r`, `--referer` | Referer URL |
| `-c`, `--cookie` | Cookie header string (or set `DLCOOKIE` env var) |
| `-t`, `--title` | Episode title (required) |
| `-s`, `--show` | Show name |
| `-y`, `--year` | Year / season |
| `-e`, `--episode` | Episode number |
| `-a`, `--artist` | Artist name |
| `-f`, `--force` | Ignore yt-dlp download cache (re-download) |
| `-T`, `--no-artist-title` | Don't prefix title tag with artist name |
| `-h`, `--help` | Show help |

### Examples

```fish
savid 'https://example.com/playlist.m3u8' -t 'My Episode' \
    -r 'https://example.com/watch' -s 'Cool Show' -y 2026 -e 3 -a 'John Doe'

savid 'https://example.com/playlist.m3u8' -t 'My Episode'

DLCOOKIE='session=abc123' savid 'https://example.com/playlist.m3u8' -t 'My Episode'
```

### Filename patterns

The output filename is built from the metadata you provide:

| Provided | Filename |
|---|---|
| All fields | `Show - S2026E03 - Artist - Title.mp4` |
| No artist | `Show - S2026E03 - Title.mp4` |
| Show + year | `Show - S2026 - Title.mp4` |
| Show + episode | `Show - E03 - Title.mp4` |
| Show only | `Show - Title.mp4` |
| Year only (no show) | `2026 - Title.mp4` |
| Title only | `Title.mp4` |

### Metadata title

When an artist is provided, the exiftool `Title` tag is written as `Artist: Title` by default. Use `--no-artist-title` to write only the title.

## savid-retag

Re-tag existing MP4 files in a directory by parsing metadata from savid-style filenames.

```
savid-retag [OPTIONS] [DIRECTORY]
```

Expects filenames matching `Show - S{year}E{episode} - Artist - Title.mp4`. If no directory is given, the current directory is used.

| Flag | Description |
|---|---|
| `-T`, `--no-artist-title` | Don't prefix title tag with artist name |
| `-h`, `--help` | Show help |

### Finding the `.m3u8` URL

Open your browser's developer tools (F12) and go to the Network tab. Filter by `m3u8`. Start playing the video — the playlist request will appear in the list. Right-click it and copy the URL. While you're there, you can also grab the Referer from the request headers. This works the same in both Chrome and Firefox.

### Cookies

Some sites require authentication cookies to serve the stream. In the Network tab, click the `.m3u8` request, find the `Cookie` header under Request Headers, and copy its value. You can also find cookies under Application > Cookies (Chrome) or Storage > Cookies (Firefox).

Pass it via `-c`/`--cookie` or the `DLCOOKIE` environment variable. The env var is handy when downloading multiple episodes from the same site.

## License

MIT
