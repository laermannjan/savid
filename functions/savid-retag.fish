function savid-retag --description "Re-tag MP4 files in a directory using metadata parsed from savid filenames"
    argparse 'T/no-artist-title' 'h/help' -- $argv
    or return 1

    if set -q _flag_help
        echo "savid-retag — re-tag MP4 files from savid-style filenames."
        echo
        echo "Parses filenames matching the pattern:"
        echo "  Show - S{year}E{episode} - Artist - Title.mp4"
        echo
        echo "and writes matching metadata tags via exiftool."
        echo
        echo "Usage: savid-retag [OPTIONS] [DIRECTORY]"
        echo
        echo "Options:"
        echo "  -T, --no-artist-title  Don't prefix title tag with artist name"
        echo "  -h, --help             Show this help"
        echo
        echo "If no directory is given, the current directory is used."
        return 0
    end

    if not command -q exiftool
        echo "Error: exiftool is required but not found." >&2
        return 1
    end

    set -l dir .
    if test (count $argv) -ge 1
        set dir $argv[1]
    end

    set -l count 0

    for file in $dir/*.mp4
        # glob returns the pattern literally when nothing matches
        if not test -f "$file"
            continue
        end

        set -l name (string replace -r '\.mp4$' '' (path basename "$file"))

        # Split on " - "
        set -l parts (string split " - " "$name")

        if test (count $parts) -lt 4
            echo "Skipping (unexpected format): "(path basename "$file") >&2
            continue
        end

        set -l show $parts[1]
        set -l tag $parts[2]
        set -l artist $parts[3]
        # Title may contain " - " so rejoin remaining parts
        set -l title (string join " - " $parts[4..])

        # Parse S{year}E{episode} from tag
        set -l year ""
        set -l episode ""
        if string match -rq '^S(\d+)E(\d+)$' "$tag"
            set year (string match -r '^S(\d+)E(\d+)$' "$tag")[2]
            set episode (string match -r '^S(\d+)E(\d+)$' "$tag")[3]
        else
            echo "Skipping (cannot parse season/episode from '$tag'): "(path basename "$file") >&2
            continue
        end

        set -l exif_args -overwrite_original

        if not set -q _flag_no_artist_title
            set -a exif_args -Title="$artist: $title"
        else
            set -a exif_args -Title="$title"
        end

        set -a exif_args -Artist="$artist"
        set -a exif_args -TVShow="$show"
        set -a exif_args -Year="$year"
        set -a exif_args -TVSeason="$year"
        set -a exif_args -TVEpisode="$episode"

        echo "Tagging: "(path basename "$file")
        exiftool $exif_args "$file"

        if test $status -ne 0
            echo "Warning: exiftool tagging failed for "(path basename "$file") >&2
        else
            set count (math $count + 1)
        end
    end

    echo
    echo "Done: $count file(s) tagged."
end
