#!/bin/bash
# ============================================================
# ISO-For-FreeRootSDOS - mkiso.sh
# Gera a ISO bootável (isolinux 4.07 + memdisk + boot.img.gz).
# Ferramenta: xorriso > genisoimage > mkisofs (ou escolha com -t).
# Por padrão a ISO fica híbrida (isohybrid); use -n para pular.
# ============================================================
set -e
cd "$(dirname "$0")"

ISODIR="iso"
OUT="freerootsdos.iso"
LABEL="FREEROOTSDOS"
TOOL=""
HYBRID=1

usage() {
    cat <<EOF
Uso: $0 [-t ferramenta] [-o saida.iso] [-V rotulo] [-n]
  -t ferramenta  xorriso, genisoimage ou mkisofs (padrão: primeira disponível, nessa ordem)
  -o saida.iso   arquivo de saída (padrão: $OUT)
  -V rotulo      rótulo do volume (padrão: $LABEL)
  -n             não-híbrida: não roda o isohybrid
  -h             esta ajuda
EOF
}

while getopts "t:o:V:nh" opt; do
    case $opt in
        t) TOOL=$OPTARG ;;
        o) OUT=$OPTARG ;;
        V) LABEL=$OPTARG ;;
        n) HYBRID=0 ;;
        h) usage; exit 0 ;;
        *) usage; exit 1 ;;
    esac
done

# ------------------------------------------------------------
# Arquivos necessários
# ------------------------------------------------------------
for f in isolinux.bin memdisk isolinux.cfg boot.img.gz; do
    if [ ! -f "$ISODIR/$f" ]; then
        echo "ERRO: $ISODIR/$f não encontrado."
        [ "$f" = "boot.img.gz" ] && echo "Rode ./compress.sh primeiro."
        exit 1
    fi
done

# ------------------------------------------------------------
# Escolha da ferramenta
# ------------------------------------------------------------
if [ -n "$TOOL" ]; then
    case $TOOL in
        xorriso|genisoimage|mkisofs) ;;
        *) echo "ERRO: ferramenta desconhecida '$TOOL' (use xorriso, genisoimage ou mkisofs)."; exit 1 ;;
    esac
    command -v "$TOOL" >/dev/null 2>&1 || { echo "ERRO: '$TOOL' não encontrado."; exit 1; }
else
    for t in xorriso genisoimage mkisofs; do
        if command -v "$t" >/dev/null 2>&1; then TOOL=$t; break; fi
    done
    if [ -z "$TOOL" ]; then
        echo "ERRO: nenhuma ferramenta de ISO encontrada. Instale uma:"
        echo "  sudo apt install xorriso     (ou genisoimage)"
        exit 1
    fi
fi

# Checa o isohybrid antes de gastar tempo montando a ISO
if [ "$HYBRID" -eq 1 ] && ! command -v isohybrid >/dev/null 2>&1; then
    echo "ERRO: 'isohybrid' não encontrado (vem no pacote syslinux/syslinux-utils)."
    echo "Instale-o ou use -n para gerar a ISO sem o modo híbrido."
    exit 1
fi

echo "==> Ferramenta: $TOOL"

# ------------------------------------------------------------
# Monta a ISO (isolinux.bin e boot.cat na raiz do ISO)
# ------------------------------------------------------------
ARGS=(-o "$OUT" -V "$LABEL"
      -b isolinux.bin -c boot.cat
      -no-emul-boot -boot-load-size 4 -boot-info-table
      -R -J "$ISODIR")

rm -f "$OUT"
if [ "$TOOL" = "xorriso" ]; then
    xorriso -as mkisofs "${ARGS[@]}"
else
    "$TOOL" "${ARGS[@]}"
fi

# ------------------------------------------------------------
# Híbrida (bootável também como pendrive/disco)
# ------------------------------------------------------------
if [ "$HYBRID" -eq 1 ]; then
    echo "==> isohybrid $OUT"
    isohybrid "$OUT"
fi

# ------------------------------------------------------------
# Resumo
# ------------------------------------------------------------
echo ""
echo "==> ISO gerada: $OUT ($(wc -c < "$OUT") bytes)"
echo ""
echo "Para rodar no QEMU:"
echo "  qemu-system-i386 -cdrom $OUT -boot d \\"
echo "    -netdev user,id=net0 -device rtl8139,netdev=net0"
if [ "$HYBRID" -eq 1 ]; then
    echo ""
    echo "Como disco (modo híbrido):"
    echo "  qemu-system-i386 -drive format=raw,file=$OUT \\"
    echo "    -netdev user,id=net0 -device rtl8139,netdev=net0"
fi
