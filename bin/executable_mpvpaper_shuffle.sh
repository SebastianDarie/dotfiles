#!/usr/bin/env bash
# Play short video clips from a directory as a live wallpaper via mpvpaper.
#
# Usage:
#   wallpaper-video.sh [start] [options]    Start (or resume) the wallpaper
#   wallpaper-video.sh pause                Toggle play/pause
#   wallpaper-video.sh next                 Skip to next clip
#   wallpaper-video.sh prev                 Go to previous clip
#   wallpaper-video.sh stop                 Stop the running instance (saves position)
#   wallpaper-video.sh status               Show current clip / index / pause state
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

# ---- Defaults (overridable via flags or env vars) --------------------------
MAX_DURATION="${MAX_DURATION:-30}"
MIN_DURATION="${MIN_DURATION:-0}"
VIDEO_DIR="${VIDEO_DIR:-$HOME/Videos/rule34}"
EXTENSIONS="${EXTENSIONS:-mp4}" # comma-separated: mp4,mkv,webm
OUTPUT="${OUTPUT:-*}"           # monitor name, or "*" for all
VOLUME="${VOLUME:-50}"
PARALLEL="${PARALLEL:-$(nproc)}"
HWDEC="${HWDEC:-no}"
CACHE_FILE="${CACHE_FILE:-$HOME/.cache/wallpaper-video-durations.tsv}"
NO_CACHE=0
RESTART=0

# Playlist / resume / IPC state lives next to the script, as requested.
PLAYLIST="$SCRIPT_DIR/.wallpaper-playlist.txt"
RESUME_FILE="$SCRIPT_DIR/.wallpaper-resume"
SOCKET="$SCRIPT_DIR/.wallpaper.sock"

usage() {
  cat <<EOF
Usage: $(basename "$0") [command] [options]

Commands:
  start (default)     Start or resume the wallpaper
  pause                Toggle play/pause on the running instance
  next                 Skip to the next clip
  prev                 Go back to the previous clip
  stop                 Stop the running instance (position is saved)
  status               Show current clip, index, and pause state

Options (only apply to 'start'):
  -d, --dir DIR        Video directory (default: $VIDEO_DIR)
  -m, --max SECONDS     Max clip duration (default: $MAX_DURATION)
      --min SECONDS      Min clip duration (default: $MIN_DURATION)
  -o, --output NAME     Wallpaper output/monitor, "*" for all (default: $OUTPUT)
  -e, --ext LIST        Comma-separated extensions (default: $EXTENSIONS)
  -v, --volume N        Volume percent (default: $VOLUME)
  -p, --parallel N      Parallel ffprobe workers (default: $PARALLEL)
  -w, --hwdec MODE      mpv hwdec setting (default: $HWDEC)
      --no-cache        Ignore/rebuild the ffprobe duration cache
      --restart          Rescan & reshuffle the playlist instead of resuming
  -h, --help            Show this help
EOF
}

# ---- IPC helpers -------------------------------------------------------
mpv_ipc_send() {
  local payload="$1"
  if command -v socat >/dev/null 2>&1; then
    echo "$payload" | socat -T 2 - "UNIX-CONNECT:$SOCKET" 2>/dev/null
  elif command -v nc >/dev/null 2>&1; then
    echo "$payload" | nc -U -q1 -w2 "$SOCKET" 2>/dev/null
  else
    echo "Error: 'socat' or 'nc' (with unix-socket support) is required for this command." >&2
    return 1
  fi
}

mpv_get_property() {
  local prop="$1" resp
  resp=$(mpv_ipc_send "{ \"command\": [\"get_property\", \"$prop\"] }") || return 1
  [[ -n "$resp" ]] || return 1
  printf '%s' "$resp" | grep -oP '"data":\s*\K[^,}]+' | head -n1 | tr -d '"'
}

require_running_instance() {
  if [[ ! -S "$SOCKET" ]]; then
    echo "No running wallpaper instance found." >&2
    exit 1
  fi
}

stop_running_instance() {
  [[ -S "$SOCKET" ]] || return 1
  local pos
  pos=$(mpv_get_property "playlist-pos") || {
    rm -f "$SOCKET"
    return 1
  }
  if [[ "$pos" =~ ^[0-9]+$ ]]; then
    printf '%s\n' "$pos" >"$RESUME_FILE"
  fi
  mpv_ipc_send '{ "command": ["quit"] }' >/dev/null || true
  sleep 0.3
  rm -f "$SOCKET"
  return 0
}

# ---- Control subcommands ------------------------------------------------
case "${1:-}" in
pause | toggle)
  require_running_instance
  mpv_ipc_send '{ "command": ["cycle", "pause"] }' >/dev/null
  echo "Toggled pause."
  exit 0
  ;;
next)
  require_running_instance
  mpv_ipc_send '{ "command": ["playlist-next", "force"] }' >/dev/null
  echo "Skipped to next clip."
  exit 0
  ;;
prev)
  require_running_instance
  mpv_ipc_send '{ "command": ["playlist-prev", "force"] }' >/dev/null
  echo "Went to previous clip."
  exit 0
  ;;
stop)
  if stop_running_instance; then
    echo "Stopped (position saved for next run)."
  else
    echo "No running wallpaper instance found." >&2
    exit 1
  fi
  exit 0
  ;;
status)
  require_running_instance
  file=$(mpv_get_property "path" || echo "unknown")
  pos=$(mpv_get_property "playlist-pos" || echo "?")
  count=$(mpv_get_property "playlist-count" || echo "?")
  paused=$(mpv_get_property "pause" || echo "?")
  echo "Clip:   $file"
  echo "Index:  $pos / $count"
  echo "Paused: $paused"
  exit 0
  ;;
-h | --help)
  usage
  exit 0
  ;;
start)
  shift
  ;;
esac

# ---- Flag parsing (start flow) ------------------------------------------
while [[ $# -gt 0 ]]; do
  case "$1" in
  -d | --dir)
    VIDEO_DIR="$2"
    shift 2
    ;;
  -m | --max)
    MAX_DURATION="$2"
    shift 2
    ;;
  --min)
    MIN_DURATION="$2"
    shift 2
    ;;
  -o | --output)
    OUTPUT="$2"
    shift 2
    ;;
  -e | --ext)
    EXTENSIONS="$2"
    shift 2
    ;;
  -v | --volume)
    VOLUME="$2"
    shift 2
    ;;
  -p | --parallel)
    PARALLEL="$2"
    shift 2
    ;;
  -w | --hwdec)
    HWDEC="$2"
    shift 2
    ;;
  --no-cache)
    NO_CACHE=1
    shift
    ;;
  --restart)
    RESTART=1
    shift
    ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    echo "Unknown option: $1" >&2
    usage
    exit 1
    ;;
  esac
done

# ---- Sanity checks -------------------------------------------------------
for cmd in fd ffprobe mpvpaper xargs; do
  command -v "$cmd" >/dev/null 2>&1 || {
    echo "Error: '$cmd' is required but not found in PATH." >&2
    exit 1
  }
done
if ! command -v socat >/dev/null 2>&1 && ! command -v nc >/dev/null 2>&1; then
  echo "Warning: neither 'socat' nor 'nc' found — pause/next/prev/status/resume will be unavailable." >&2
fi

[[ -d "$VIDEO_DIR" ]] || {
  echo "Error: video directory '$VIDEO_DIR' does not exist." >&2
  exit 1
}

mkdir -p "$(dirname "$CACHE_FILE")"
[[ -f "$CACHE_FILE" ]] || : >"$CACHE_FILE"

export MAX_DURATION MIN_DURATION PLAYLIST CACHE_FILE NO_CACHE

IFS=',' read -ra EXT_ARR <<<"$EXTENSIONS"
FD_ARGS=()
for ext in "${EXT_ARR[@]}"; do
  FD_ARGS+=(-e "$ext")
done

process_file() {
  local file="$1"
  local mtime size cached duration duration_int

  mtime=$(stat -c '%Y' "$file" 2>/dev/null) || return
  size=$(stat -c '%s' "$file" 2>/dev/null) || return

  if [[ "$NO_CACHE" -eq 0 ]]; then
    cached=$(awk -F'\t' -v p="$file" -v m="$mtime" -v s="$size" \
      '$1==p && $2==m && $3==s {print $4; exit}' "$CACHE_FILE" 2>/dev/null)
  fi

  if [[ -n "${cached:-}" ]]; then
    duration="$cached"
  else
    duration=$(ffprobe -v error -show_entries format=duration \
      -of default=noprint_wrappers=1:nokey=1 "$file" 2>/dev/null)
    if [[ -z "$duration" ]]; then
      echo "[SKIP] No duration for: $file" >&2
      return
    fi
    (
      flock -x 200
      printf '%s\t%s\t%s\t%s\n' "$file" "$mtime" "$size" "$duration" >>"$CACHE_FILE"
    ) 200>>"$CACHE_FILE"
  fi

  duration_int=${duration%.*}
  [[ "$duration_int" =~ ^[0-9]+$ ]] || return

  if ((duration_int >= MIN_DURATION && duration_int <= MAX_DURATION)); then
    printf '%s\n' "$file"
  fi
}
export -f process_file

build_playlist() {
  echo "Scanning $VIDEO_DIR ..."
  local tmp
  tmp=$(mktemp --suffix=.txt)
  fd "${FD_ARGS[@]}" -t f -0 . "$VIDEO_DIR" |
    xargs -0 -n1 -P "$PARALLEL" bash -c 'process_file "$1"' _ >>"$tmp"

  if [[ ! -s "$tmp" ]]; then
    echo "No videos found between ${MIN_DURATION}s and ${MAX_DURATION}s under $VIDEO_DIR" >&2
    rm -f "$tmp"
    exit 1
  fi

  shuf "$tmp" >"$PLAYLIST"
  rm -f "$tmp"
  echo 0 >"$RESUME_FILE"
  echo "Built playlist with $(wc -l <"$PLAYLIST") clip(s)."
}

# ---- Build or reuse the playlist ----------------------------------------
if [[ "$RESTART" -eq 1 || ! -s "$PLAYLIST" ]]; then
  build_playlist
else
  echo "Reusing existing playlist ($(wc -l <"$PLAYLIST") clips). Use --restart to rescan."
fi

TOTAL=$(wc -l <"$PLAYLIST")
START_INDEX=0
if [[ -f "$RESUME_FILE" ]]; then
  raw=$(<"$RESUME_FILE")
  [[ "$raw" =~ ^[0-9]+$ ]] && START_INDEX="$raw"
fi
((START_INDEX >= TOTAL)) && START_INDEX=0

# ---- Stop any previous instance (saving its position first) -------------
if [[ -S "$SOCKET" ]]; then
  echo "Stopping previous instance..."
  stop_running_instance || pkill -x mpvpaper 2>/dev/null || true
  START_INDEX=0
  if [[ -f "$RESUME_FILE" ]]; then
    raw=$(<"$RESUME_FILE")
    [[ "$raw" =~ ^[0-9]+$ ]] && START_INDEX="$raw"
  fi
  ((START_INDEX >= TOTAL)) && START_INDEX=0
else
  pkill -x mpvpaper 2>/dev/null || true
fi
rm -f "$SOCKET"

echo "Starting wallpaper on output '$OUTPUT' at clip $((START_INDEX + 1))/$TOTAL..."

# ---- Background watcher: periodically save playback position ------------
WATCHER_PID=""
if command -v socat >/dev/null 2>&1 || command -v nc >/dev/null 2>&1; then
  (
    while true; do
      sleep 5
      [[ -S "$SOCKET" ]] || continue
      pos=$(mpv_get_property "playlist-pos" 2>/dev/null) || continue
      [[ "$pos" =~ ^[0-9]+$ ]] && printf '%s\n' "$pos" >"$RESUME_FILE"
    done
  ) &
  WATCHER_PID=$!
fi

cleanup() {
  if [[ -S "$SOCKET" ]]; then
    pos=$(mpv_get_property "playlist-pos" 2>/dev/null) || true
    [[ "${pos:-}" =~ ^[0-9]+$ ]] && printf '%s\n' "$pos" >"$RESUME_FILE"
  fi
  [[ -n "$WATCHER_PID" ]] && kill "$WATCHER_PID" 2>/dev/null || true
  rm -f "$SOCKET"
}
trap cleanup EXIT INT TERM

mpvpaper "$OUTPUT" -o "--loop-playlist --volume=$VOLUME --playlist=$PLAYLIST --playlist-start=$START_INDEX --hwdec=$HWDEC --input-ipc-server=$SOCKET"
