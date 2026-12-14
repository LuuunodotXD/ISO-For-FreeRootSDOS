# ISO-For-FreeRootSDOS

Builds a bootable FreeRootSDOS ISO using isolinux 4.07 + memdisk. memdisk loads the gzipped floppy image (`os_image.img`) into RAM and the system boots from it.

**Main project (FreeRootSDOS):** <https://github.com/LuuunodotXD/The-FreeRootSDOS>

## How it works

- The FreeRootSDOS loader detects memdisk by itself (`$INT13SF` / `MEMDISK ` signature on the INT 13h handler). No build flag is needed: the same image boots from floppy, hard disk and CD.
- Under memdisk the boot floppy is **not** treated as the system disk (the image lives in RAM and the FDC can't see it):
  - **A:** and **B:** are free for real floppies (FAT12), if the BIOS reports the drives.
  - **C:** becomes just another letter for the heap drive **H:** (same filesystem)
  - It is possible to place files inside the image and create an ISO from it; this way, you can access and modify the files from within the live system
  - Nothing persists across reboots, including modified files.

## Layout

```
ISO-For-FreeRootSDOS/
├── compress.sh     # os_image.img -> iso/boot.img.gz
├── mkiso.sh        # iso/ -> freerootsdos.iso
└── iso/
    ├── isolinux.bin
    ├── isolinux.cfg
    └── memdisk
```

`iso/isolinux.cfg`:

```
DEFAULT freerootsdos
PROMPT 0
TIMEOUT 30

LABEL freerootsdos
  KERNEL memdisk
  INITRD boot.img.gz
  APPEND floppy
```

## Usage

1. Build the image in the FreeRootSDOS project and copy it here:

   ```bash
   cd FreeRootSDOS && ./build.sh        # or ./crossb.sh
   cp os_image.img ../ISO-For-FreeRootSDOS/
   ```

2. Compress it and build the ISO:

   ```bash
   cd ../ISO-For-FreeRootSDOS
   ./compress.sh
   ./mkiso.sh
   ```

3. Run it in QEMU:

   ```bash
   qemu-system-i386 -cdrom freerootsdos.iso -boot d \
     -netdev user,id=net0 -device rtl8139,netdev=net0
   ```

   To test A: with a floppy image, add `-fda disk.img` (and `-fdb other.img` for B:).

## Scripts

### compress.sh

Compresses the image with gzip (no name/timestamp in the header, so the output is reproducible) and verifies it with `gzip -t`.

```
./compress.sh [-s source] [-d target] [-l level]
  -s source   floppy image (default: ./os_image.img)
  -d target   output .gz file (default: iso/boot.img.gz)
  -l level    gzip level, 1-9 (default: 9)
```

Warns if the image is not 1474560 bytes (1.44 MB floppy).

### mkiso.sh

Builds the ISO with `isolinux.bin` and `boot.cat` at the root and, by default, runs `isohybrid` (the ISO also boots from a USB stick/disk).

```
./mkiso.sh [-t tool] [-o output.iso] [-V label] [-n]
  -t tool        xorriso, genisoimage or mkisofs (default: first one available, in that order)
  -o output.iso  output file (default: freerootsdos.iso)
  -V label       volume label (default: FREEROOTSDOS)
  -n             non-hybrid: skip isohybrid
```

Hybrid mode in QEMU:

```bash
qemu-system-i386 -drive format=raw,file=freerootsdos.iso \
  -netdev user,id=net0 -device rtl8139,netdev=net0
```

## Dependencies

```bash
sudo apt install xorriso syslinux-utils gzip    # syslinux-utils provides isohybrid
```

Use `-n` with `mkiso.sh` if you don't want to install `isohybrid`.

## Notes

- memdisk serves the image through INT 13h; the kernel only uses the boot floppy during the loader stage. After that there is no system disk: Balloon settings and `C:/.VAR` live in RAM only.
- In CD mode the 1.44 MB image carries 2000 unused FS sectors; for a smaller ISO, reduce `FS_SECS` in the FreeRootSDOS `build.sh`.

Thanks to H. Peter Anvin, the creator of SYSLINUX, ISOLINUX and MEMDISK.

- The Official Project is under the GPL-v2 License
- You can download all sources and binaries from [kernel.org mirror](https://mirrors.edge.kernel.org/pub/linux/utils/boot/syslinux/).