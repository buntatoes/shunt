#!/usr/bin/env sh
# SPDX-License-Identifier: LicenseRef-MITNC-1.1
#
# Build and install shunt and shunt-cli into PREFIX/bin (default: $HOME/.local/bin).
#
# Remote usage:
#   curl -fsSL https://raw.githubusercontent.com/buntatoes/shunt/main/scripts/install.sh | sh
#
# Local checkout usage:
#   ./scripts/install.sh --local [--prefix DIR] [--bindir DIR] [--skip-test]

set -eu

REPO_URL="${SHUNT_REPO:-https://github.com/buntatoes/shunt.git}"
REF="${SHUNT_REF:-main}"
TARBALL_URL="${SHUNT_TARBALL:-https://github.com/buntatoes/shunt/archive/refs/heads/${REF}.tar.gz}"
HLLIBS_REPO="${HLLIBS_REPO:-https://github.com/hlangdev/hllibs.git}"
HLLIBS_TAG="${HLLIBS_TAG:-v0.5.0}"
HLLIBS_TARBALL="https://github.com/hlangdev/hllibs/archive/refs/tags/${HLLIBS_TAG}.tar.gz"
PREFIX="${PREFIX:-$HOME/.local}"
BINDIR="${BINDIR:-}"
HLLIBS_DIR="${HLLIBS_DIR:-}"
LOCAL_MODE=0
SKIP_TEST=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --prefix)
      [ "$#" -ge 2 ] || { echo "shunt install: missing argument after --prefix" >&2; exit 1; }
      PREFIX="$2"
      shift 2
      ;;
    --prefix=*)
      PREFIX="${1#--prefix=}"
      shift
      ;;
    --bindir)
      [ "$#" -ge 2 ] || { echo "shunt install: missing argument after --bindir" >&2; exit 1; }
      BINDIR="$2"
      shift 2
      ;;
    --bindir=*)
      BINDIR="${1#--bindir=}"
      shift
      ;;
    --ref)
      [ "$#" -ge 2 ] || { echo "shunt install: missing argument after --ref" >&2; exit 1; }
      REF="$2"
      TARBALL_URL="https://github.com/buntatoes/shunt/archive/refs/heads/${REF}.tar.gz"
      shift 2
      ;;
    --ref=*)
      REF="${1#--ref=}"
      TARBALL_URL="https://github.com/buntatoes/shunt/archive/refs/heads/${REF}.tar.gz"
      shift
      ;;
    --hllibs-dir)
      [ "$#" -ge 2 ] || { echo "shunt install: missing argument after --hllibs-dir" >&2; exit 1; }
      HLLIBS_DIR="$2"
      shift 2
      ;;
    --hllibs-dir=*)
      HLLIBS_DIR="${1#--hllibs-dir=}"
      shift
      ;;
    --local)
      LOCAL_MODE=1
      shift
      ;;
    --skip-test)
      SKIP_TEST=1
      shift
      ;;
    -h|--help)
      cat <<'EOF'
Usage: install.sh [--local] [--prefix DIR] [--bindir DIR] [--ref REF] [--hllibs-dir DIR] [--skip-test]

Builds and installs shunt and shunt-cli (requires the H compiler 'hlc' v0.5.0+).
EOF
      exit 0
      ;;
    *)
      echo "shunt install: unknown option '$1'" >&2
      exit 1
      ;;
  esac
done

if [ -z "$BINDIR" ]; then
  BINDIR="$PREFIX/bin"
fi

if command -v hlc >/dev/null 2>&1; then
  HLC_BIN="$(command -v hlc)"
elif [ -x "$HOME/.local/bin/hlc" ]; then
  HLC_BIN="$HOME/.local/bin/hlc"
else
  echo "shunt install: 'hlc' not found in PATH or \$HOME/.local/bin/hlc." >&2
  echo "Install H first: curl -fsSL https://h-lang.dev/install.sh | sh" >&2
  exit 1
fi

run_make() {
  if [ "$(uname -s)" = "FreeBSD" ] && command -v gmake >/dev/null 2>&1; then
    gmake "$@"
  elif command -v make >/dev/null 2>&1; then
    make "$@"
  elif command -v gmake >/dev/null 2>&1; then
    gmake "$@"
  else
    echo "shunt install: 'make' not found in PATH." >&2
    return 1
  fi
}

fetch_url() {
  url="$1"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$url"
  elif command -v fetch >/dev/null 2>&1; then
    fetch -qo - "$url"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO- "$url"
  else
    echo "shunt install: curl, fetch, or wget is required." >&2
    return 1
  fi
}

TMP_DIR=""
cleanup() {
  if [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ]; then
    rm -rf "$TMP_DIR"
  fi
}
trap cleanup EXIT INT TERM

if [ "$LOCAL_MODE" -eq 1 ]; then
  SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
  SRC_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)"
else
  TMP_DIR="$(mktemp -d)"
  if command -v git >/dev/null 2>&1 && git clone --depth 1 --branch "$REF" "$REPO_URL" "$TMP_DIR/shunt" >/dev/null 2>&1; then
    SRC_DIR="$TMP_DIR/shunt"
  else
    echo "Downloading shunt source archive..."
    fetch_url "$TARBALL_URL" | tar -xz -C "$TMP_DIR"
    SRC_DIR=""
    for d in "$TMP_DIR"/shunt-*; do
      if [ -d "$d" ] && [ -f "$d/Makefile" ] && [ -f "$d/src/main.hln" ]; then
        SRC_DIR="$d"
        break
      fi
    done
    if [ -z "$SRC_DIR" ]; then
      echo "shunt install: failed to locate extracted source directory." >&2
      exit 1
    fi
  fi
fi

PARENT_DIR="$(CDPATH= cd -- "$(dirname -- "$SRC_DIR")" && pwd)"
if [ -n "$HLLIBS_DIR" ]; then
  RESOLVED_HLLIBS="$HLLIBS_DIR"
elif [ -d "$PARENT_DIR/hllibs/hlgui" ] && [ -d "$PARENT_DIR/hllibs/hlwin" ]; then
  RESOLVED_HLLIBS="$PARENT_DIR/hllibs"
else
  if [ -z "$TMP_DIR" ]; then
    TMP_DIR="$(mktemp -d)"
  fi
  RESOLVED_HLLIBS="$TMP_DIR/hllibs"
  if command -v git >/dev/null 2>&1 && git clone --depth 1 --branch "$HLLIBS_TAG" "$HLLIBS_REPO" "$RESOLVED_HLLIBS" >/dev/null 2>&1; then
    :
  else
    echo "Downloading hllibs ($HLLIBS_TAG)..."
    mkdir -p "$TMP_DIR/hllibs-arc"
    fetch_url "$HLLIBS_TARBALL" | tar -xz -C "$TMP_DIR/hllibs-arc"
    EXTRACTED_HL=""
    for d in "$TMP_DIR/hllibs-arc"/hllibs-*; do
      if [ -d "$d/hlgui" ]; then
        EXTRACTED_HL="$d"
        break
      fi
    done
    if [ -z "$EXTRACTED_HL" ]; then
      echo "shunt install: failed to fetch hllibs ($HLLIBS_TAG)." >&2
      exit 1
    fi
    RESOLVED_HLLIBS="$EXTRACTED_HL"
  fi
fi

if [ "$LOCAL_MODE" -eq 0 ] && [ "$RESOLVED_HLLIBS" != "$PARENT_DIR/hllibs" ]; then
  ln -sfn "$RESOLVED_HLLIBS" "$PARENT_DIR/hllibs"
fi

if [ "$LOCAL_MODE" -eq 1 ] && [ ! -d "$PARENT_DIR/hllibs/hlgui" ]; then
  if [ -z "$TMP_DIR" ]; then
    TMP_DIR="$(mktemp -d)"
  fi
  BUILD_STAGE="$TMP_DIR/shunt"
  mkdir -p "$BUILD_STAGE"
  cp -R "$SRC_DIR/." "$BUILD_STAGE/"
  rm -rf "$BUILD_STAGE/build"
  ln -sfn "$RESOLVED_HLLIBS" "$TMP_DIR/hllibs"
  SRC_DIR="$BUILD_STAGE"
fi

echo "Building shunt and shunt-cli..."
(cd "$SRC_DIR" && run_make build cli HLC="$HLC_BIN" HLLIBS_DIR="$RESOLVED_HLLIBS")

if [ "$SKIP_TEST" -eq 0 ]; then
  echo "Running fixture verification..."
  if [ -z "$TMP_DIR" ]; then
    TMP_DIR="$(mktemp -d)"
  fi
  FIX_DIR="$TMP_DIR/fixtures"
  mkdir -p "$FIX_DIR"
  "$SRC_DIR/build/shunt-cli" gen-fixtures "$FIX_DIR" >/dev/null
  "$SRC_DIR/build/shunt-cli" verify "$FIX_DIR/bms_adas_v43.mf4" >/dev/null
fi

mkdir -p "$BINDIR"
cp -f "$SRC_DIR/build/shunt" "$BINDIR/shunt"
cp -f "$SRC_DIR/build/shunt-cli" "$BINDIR/shunt-cli"
chmod 0755 "$BINDIR/shunt" "$BINDIR/shunt-cli"
echo "Installed shunt and shunt-cli to $BINDIR"

case ":${PATH:-}:" in
  *":$BINDIR:"*) ;;
  *)
    echo "Note: $BINDIR is not currently in your PATH."
    echo "Add it with: export PATH=\"$BINDIR:\$PATH\""
    ;;
esac
