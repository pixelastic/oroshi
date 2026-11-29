# Print the subtitle candidates of a video as JSON, using subliminal's API
# Usage:
# $ subtitle-search.py ./video.mkv --language fr
# $ subtitle-search.py ./video.mkv --language fr --download ./candidates
# The subliminal CLI cannot list candidates, only download the best one.
# Run it with the Python interpreter of the subliminal install.
import argparse
import json
import re
import sys
from pathlib import Path

from babelfish import Language
from subliminal import (
    compute_score,
    download_subtitles,
    list_subtitles,
    scan_video,
)


# Read the video path, the language (default en) and the download folder
def parse_args():
    parser = argparse.ArgumentParser()
    parser.add_argument("video")
    parser.add_argument("--language", default="en")
    parser.add_argument("--download")
    return parser.parse_args()


# Name of the file a candidate is saved to (ids are not unique per provider)
def candidate_filename(index, subtitle):
    slug = re.sub(r"[^A-Za-z0-9._-]+", "_", f"{subtitle.provider_name}-{subtitle.id}")
    return f"{index:02d}-{slug}.{subtitle.language.alpha2}.srt"


# Convert a subtitle to a JSON-ready dictionary
def to_candidate(subtitle, video):
    return {
        "provider": subtitle.provider_name,
        "id": subtitle.id,
        "language": str(subtitle.language),
        "info": subtitle.info,
        "score": compute_score(subtitle, video),
    }


# Write the content of each downloaded subtitle into the folder
def save_candidates(subtitles, candidates, folder):
    download_subtitles(subtitles)
    for index, (subtitle, candidate) in enumerate(zip(subtitles, candidates)):
        if subtitle.content is None:
            continue
        path = folder / candidate_filename(index, subtitle)
        path.write_bytes(subtitle.content)
        candidate["file"] = str(path)


# Print the ranked candidates as JSON, saving them when asked
def main():
    args = parse_args()
    video = scan_video(args.video)
    subtitles = list_subtitles([video], {Language.fromietf(args.language)})[video]
    candidates = [to_candidate(subtitle, video) for subtitle in subtitles]

    if args.download:
        save_candidates(subtitles, candidates, Path(args.download))

    json.dump(candidates, sys.stdout)


if __name__ == "__main__":
    main()
