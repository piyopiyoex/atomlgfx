# ESP32-S3 firmware size

## Measurement

Measured on 2026-12-22 with the following configuration:

- AtomVM: `e2cacc998f455ad66b1aa9e6391f7b32928cc38d`
- ESP-IDF: `v5.5.4`
- Target: `esp32s3` on M5Stack CoreS3, ILI9342C panel
- AtomVM Elixir support and AtomLGFX direct NIF enabled
- Flash: 16 MiB

| Build | `atomvm-esp32.bin` | Free in `factory` (`0x1c0000`) |
| --- | ---: | ---: |
| 464-character font | `0x1b58b0` (1,792,176 bytes) | `0xa750` (42,832 bytes, 2.3%) |
| 14 added IoT glyphs | `0x1b59e0` (1,792,480 bytes) | `0xa620` (42,528 bytes, 2.3%) |

The build reports that the app partition is nearly full. The Japanese font data is 14,401 bytes after expansion; the added IoT glyphs account for 304 bytes.

`idf.py size-components` reported the largest archive contributions as AtomVM (`liblibAtomVM.a`, 367,690 bytes), AtomLGFX (`libatomlgfx.a`, 178,240 bytes), ESP-IDF app format (139,272 bytes), and mbedTLS crypto (128,037 bytes). These totals include different ELF sections and do not represent removable flash bytes one-to-one.

## Options

Removing the newly added glyphs would recover only 304 bytes. Larger reductions would affect AtomVM runtime, display, crypto, or networking features.

For a 256 KiB larger factory partition, the layout could be changed as follows:

| Partition | Current | Proposed |
| --- | ---: | ---: |
| `factory` size | `0x1c0000` | `0x200000` |
| `boot.avm` offset | `0x1d0000` | `0x210000` |
| `main.avm` offset | `0x250000` | `0x290000` |

This would leave about 298 KiB free in the factory partition (14.5%). The final partition would end at `0x390000`, within a 4 MiB flash. Moving AVM offsets requires reinstalling the full firmware and revalidating the device.

The build currently selects `partitions-elixir.csv` from the pinned AtomVM checkout. AtomLGFX does not have a local partition-table override, so a persistent layout change needs support in AtomVM or an explicit build override before it can be tested and adopted here.
