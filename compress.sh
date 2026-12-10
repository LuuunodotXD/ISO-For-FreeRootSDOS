#!/bin/bash
# ============================================================
# ISO-For-FreeRootSDOS - compress.sh
# Comprime a imagem de disquete (os_image.img) com gzip e coloca
# em iso/boot.img.gz. O memdisk reconhece gzip pelo cabeçalho.
# ============================================================
set -e
cd "$(dirname "$0")"

SRC="./os_image.img"        # origem padrão: diretório atual
DST="iso/boot.img.gz"       # alvo padrão
LEVEL=9

usage() {
    cat <<EOF
Uso: $0 [-s origem] [-d alvo] [-l nivel]
  -s origem   imagem de disquete (padrão: $SRC)
  -d alvo     arquivo .gz de saída (padrão: $DST)
  -l nivel    nível do gzip, 1-9 (padrão: $LEVEL)
  -h          esta ajuda
EOF
}

while getopts "s:d:l:h" opt; do
    case $opt in
        s) SRC=$OPTARG ;;
        d) DST=$OPTARG ;;
        l) LEVEL=$OPTARG ;;
        h) usage; exit 0 ;;
        *) usage; exit 1 ;;
    esac
done

case $LEVEL in
    [1-9]) ;;
    *) echo "ERRO: nível do gzip inválido: '$LEVEL' (use 1-9)."; exit 1 ;;
esac

command -v gzip >/dev/null 2>&1 || { echo "ERRO: 'gzip' não encontrado."; exit 1; }

if [ ! -f "$SRC" ]; then
    echo "ERRO: imagem de origem não encontrada: $SRC"
    echo "Rode o build.sh (ou crossb.sh) do FreeRootSDOS e copie para './', ou use -s <arquivo>."
    exit 1
fi

SIZE=$(wc -c < "$SRC")
if [ "$SIZE" -ne 1474560 ]; then
    echo "AVISO: $SRC tem $SIZE bytes (disquete de 1,44 MB tem 1474560)."
    echo "       O memdisk aceita outros tamanhos, mas confira a geometria."
fi

mkdir -p "$(dirname "$DST")"

# -n: não grava nome/data no cabeçalho (saída reprodutível)
gzip -"$LEVEL" -n -c "$SRC" > "$DST"
gzip -t "$DST"

printf "==> %s (%s bytes) -> %s (%s bytes)\n" \
    "$SRC" "$SIZE" "$DST" "$(wc -c < "$DST")"
