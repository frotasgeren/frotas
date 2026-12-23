#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT="$ROOT/Delphi7"
OUTPUT="$ROOT/dist"
ARCHIVE="$OUTPUT/Frotas_Delphi7.zip"

if [ ! -f "$PROJECT/Frotas.dpr" ]; then
  printf '%s\n' "Projeto Delphi nao encontrado: $PROJECT" >&2
  exit 1
fi

if ! command -v zip >/dev/null 2>&1; then
  printf '%s\n' "O comando zip e necessario para empacotar o projeto." >&2
  exit 1
fi

mkdir -p "$OUTPUT"
rm -f "$ARCHIVE"
(
  cd "$PROJECT"
  zip -qr "$ARCHIVE" . \
    -x 'backup/*' '*/backup/*' 'veiculos/*' '*/veiculos/*' \
    'frotas.mdb' '*/frotas.mdb' \
    '*.dcu' '*.exe' '*.~*' '*.bak'
)

printf 'Pacote criado: %s\n' "$ARCHIVE"
