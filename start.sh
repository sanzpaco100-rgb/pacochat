#!/bin/sh
# PacoChat for macOS and Linux: run  sh start.sh
cd "$(dirname "$0")" || exit 1
PY=python3
command -v "$PY" >/dev/null 2>&1 || PY=python
if ! command -v "$PY" >/dev/null 2>&1 || ! "$PY" -c 'import sys; sys.exit(sys.version_info < (3, 10))' 2>/dev/null; then
  echo "PacoChat needs Python 3.10 or newer. Install it from https://www.python.org/downloads/"
  echo "(Mac: or run  brew install python), then run  sh start.sh  again."
  exit 1
fi
if [ ! -x .venv/bin/python ]; then
  echo "Setting up PacoChat for the first time. This takes a minute..."
  "$PY" -m venv .venv || {
    rm -rf .venv
    echo "Could not create the Python environment. On Ubuntu or Debian, run:  sudo apt install python3-venv"
    echo "then run  sh start.sh  again."
    exit 1
  }
fi
.venv/bin/python -m pip install --quiet --disable-pip-version-check -r requirements.txt \
  || { echo "Installing the packages failed. Check your internet connection and run  sh start.sh  again."; exit 1; }
exec .venv/bin/python app.py --open
