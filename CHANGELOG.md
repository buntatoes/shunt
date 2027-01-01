# Changelog

All notable changes to Shunt are documented in this file.

## [Unreleased]

### Changed
- Relicensed to **MIT + No Capture License (MITNC-1.1)** (`LicenseRef-MITNC-1.1`, source-available).

## [0.1.1] - 2026-12-27

### Changed
- Licensed under the **MIT + No Capture License (MITNC-1.1)** (`LicenseRef-MITNC-1.1`, source-available).

### Added
- Desktop GUI (`build/shunt`): Added `--theme <name>` support (live and `--headless`) and toolbar cycling across all available `hlgui` presets (dynamically picking up all 17 presets including `h-daylight`, `h-obsidian`, `hv-daylight`, `hv-midnight`, `h-wave`, and `h-workbench` alongside the 11 legacy presets) (`src/ui/theme.hln`, `src/ui/app.hln`, `src/main.hln`, `tests/ui_headless_test.hln`).

## [0.1.0] - 2026-12-19

### Added
- Initial project layout (`MITNC-1.1` license) with `README.md`, `h.toml`, and `Makefile` (`all`, `build`, `cli`, `test`, `fixtures`, `headless`, `clean`).
- Cross-platform `FileView` (`src/os/platform.hln`) supporting POSIX `mmap`/`pread` (Linux, FreeBSD, macOS) and Win32 `CreateFileMappingW`/`MapViewOfFile`/`ReadFile`, atomic file writes, and monotonic/wall clocks.
- Core primitives (`src/core/`): LE/BE/IEEE-754 half/single/double binary helpers, Intel/Motorola sawtooth unaligned bitfield extract/pack, RFC 1950 zlib wrapper over `std/compress/flate` + `std/hash/adler32` with decompression limits, MDF4 `DZ` byte transpose/untranspose, bounded-memory LRU block cache, min-max waveform bucket decimator, circular ring buffer, and `SignalSeries` stats/interpolation.
- ASAM MDF 4.00–4.30 reader, writer, and bus extractor (`src/mdf/`):
  - `DT`, `DL`, `HL`, `DZ` (Deflate, Transpose+Deflate, Zstd, Transpose+Zstd, LZ4 frame/block, Transpose+LZ4, Custom graceful error), `LD`/`DV`/`DI`/`RV`/`RI`, column-oriented `CG`, `VLSD`/`SD`, invalidation bits, virtual masters, sorted/unsorted `DG` blocks, `EV`/`FH`/`CH`/`AT` (with compressed attachment extraction), `SR`, and `MD` XML metadata via `hl_xml`.
  - MDF 4.30 `GD` Guard Block handling (`<= 430` unwrapped transparently, `> 430` skipped with warning).
  - Unfinalized (`UnFinMF`) mid-record crash recovery.
  - All 12 `CCBLOCK` conversion types (`0..11`), including safe recursive-descent algebraic expression evaluation and depth-limited `cc_ref` chains.
  - MDF 4.10/4.30 writer for filtered `SignalSeries` export and CAN/CAN-FD bus-logging recordings.
- Vector `.dbc` parser and CAN/CAN-FD codec (`src/dbc/`): `VERSION`, `BU_`, `BO_`, `SG_` (Intel/Motorola, signed/unsigned, standard & extended `SG_MUL_VAL_` multiplexing), `CM_`, `VAL_`, `SIG_VALTYPE_` (`F32`/`F64`), `BA_` (`VFrameFormat` CAN-FD detection), `line:col` errors, and multi-DBC bus decoding.
- Battery-lab analytics (`src/battery/`): auto-discovery and TOML profile loader, cell `V`/`T` min/max/spread, power, C-rate, trapezoidal `Ah`/`Wh` integration with invalidation-gap clamping, step-edge `R_int` estimation, and CC/CV/rest/discharge cycle segmentation.
- Multi-format exporters (`src/export/`): RFC 4180 CSV (optional units row & uniform resampling), JSON summary/cycles, filtered MDF 4.10/4.30, and Apache Parquet v2 writer (minimal Thrift Compact Protocol, `PLAIN DOUBLE`, RLE definition levels, min/max/`null_count` stats, optional Zstd page compression).
- Live capture (`src/can/`): Linux SocketCAN (`AF_CAN`/`SOCK_RAW` + `CAN_RAW_FD_FRAMES`, compiling to clean stubs off Linux), cross-platform virtual BMS CAN-FD & MDF4 replay sources, and bounded ring-buffer MDF4 recorder.
- Synthetic deterministic fixture generator (`src/fixtures/generator.hln`) producing `bms_pack_v41.mf4`, `bms_adas_v43.mf4`, `canfd_bus.mf4`, `ev_powertrain.dbc`, and `unfinalized_crash.mf4`.
- Headless CLI (`build/shunt-cli` and `shunt <subcommand>`) supporting `inspect`, `stats` (`--channel`, `--dbc`), `decode-can` (`--dbc`, `--limit`), `battery` (`--dbc`, `--profile`), `export-csv` (`--resample-hz`, `--channel`, `--dbc`, `-o`), `export-json` (`-o`), `export-mf4` (`--version 4.1|4.3`, `--codec none|deflate|zstd|lz4`, `--transpose`, `-o`), `export-parquet` (`--codec none|zstd`, `-o`), `record` (`--iface`, `--frames`, `--codec`, `-o`), `gen-fixtures`, `verify`, and `help`/`--help`/`-h`.
- Cross-platform desktop GUI (`build/shunt`, built on `hlgui`, `hlwin`, `hlgraphics`): dark/light/high-contrast themes, collapsible channel rail, custom min-max decimated waveform plotter with dual draggable A/B cursors, cycle bands & staggered `EV` markers, 96-cell voltage & 16-probe temperature heatmaps, clickable cycle table, CAN trace & byte/signal inspector, metadata/XML/attachment extractor, live capture dashboard, file browser modal, and `--headless <out.ppm> [--tab <name>] [--mdf <path>] [--dbc <path>]` snapshot rendering.
- Automated unit and headless pixel-readback test suites (`tests/*_test.hln`).
- Cross-platform install scripts (`scripts/install.sh` for POSIX systems and `scripts/install.ps1` for Windows, requiring `hlc` v0.5.0+; `scripts/install.ps1` has not yet been tested on Windows) and overridable `HLLIBS_DIR` in `Makefile`.
