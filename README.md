# Shunt

[![License: MITNC-1.1](https://img.shields.io/badge/License-MITNC--1.1-blueviolet.svg)](LICENSE)

An automotive and battery-lab measurement viewer, live CAN logger, and CLI written in [H](https://github.com/hlangdev/h-lang).

Shunt reads and writes ASAM MDF4 / MDF4.3 measurement files, decodes Vector `.dbc` CAN and CAN-FD bus logs, computes battery-pack cell statistics and charge/discharge cycles, captures live CAN traffic, exports to CSV, JSON, MDF4, and Apache Parquet, and renders synchronized multi-axis waveforms in a native desktop window.

## Key Capabilities

- **ASAM MDF4 & MDF4.3:** Lazy block-indexed reader and writer supporting `DT`, `DL`, `HL`, `DZ` (Deflate, Zstandard, LZ4, and byte transposition), `LD`/`DV`/`DI`/`RV`/`RI`, column-oriented channel groups, `GD` Guard Blocks, `VLSD`/`SD`, invalidation bits, `CC` conversions (`0..11`), `SR`, `EV`, `FH`, `CH`, `AT` attachments, `MD` XML metadata, and unfinalized file recovery.
- **CAN / CAN-FD & DBC:** Vector `.dbc` parser and bit-level codec supporting Intel and Motorola byte orders, 1..64-bit integer and IEEE float/double signals, standard and extended multiplexing (`SG_MUL_VAL_`), value tables, multi-DBC bus bindings, and ASAM MDF4 bus-logging extraction.
- **Battery Lab Analytics:** Pack channel auto-discovery and TOML profiles, cell voltage/temperature min/max/spread heatmaps, instantaneous power and C-rate, trapezoidal `Ah`/`Wh` integration with gap clamping, step-edge DC internal resistance estimates, and charge/discharge/rest cycle segmentation.
- **Live Capture & Recording:** Linux SocketCAN (CAN 2.0 and CAN-FD) plus a cross-platform virtual BMS and MDF4 replay source feeding a bounded ring buffer and chunked MDF4 recorder.
- **Exports & CLI:** Headless `shunt-cli` and unified `shunt` subcommands for `inspect`, `stats`, `decode-can`, `battery`, `export-csv`, `export-json`, `export-mf4`, `export-parquet`, `record`, `gen-fixtures`, and `verify`.
- **Desktop GUI:** Cross-platform `hlgui` / `hlwin` / `hlgraphics` interface with min-max decimated waveform plotting, dual A/B cursors, battery heatmaps, CAN frame and bit-layout inspector, metadata/block browser, live capture dashboard, built-in `hlgui` theme presets (`--theme <name>` or toolbar cycling), and headless PPM snapshot output.

## Install

With [Homebrew](https://brew.sh) (Linux and macOS):

```sh
brew install hlangdev/hlang/shunt
```

With `curl` (Linux, FreeBSD, and macOS; requires `hlc` v0.5.0+):

```sh
curl -fsSL https://raw.githubusercontent.com/buntatoes/shunt/main/scripts/install.sh | sh
```

With PowerShell (Windows; requires `hlc` v0.5.0+; not yet tested on Windows):

```powershell
irm https://raw.githubusercontent.com/buntatoes/shunt/main/scripts/install.ps1 | iex
```

## Building & Usage

Requires the [H toolchain](https://github.com/hlangdev/h-lang) (`hlc`, `v0.5.0+`) and a sibling checkout of [`hllibs`](https://github.com/hlangdev/hllibs) at `../hllibs`.

```sh
# Build desktop GUI (with CLI subcommands) and standalone CLI
make build
make cli

# Run test suite
make test

# Generate synthetic MDF4.1/MDF4.3 + CAN-FD + DBC fixtures
./build/shunt-cli gen-fixtures build/fixtures

# Inspect or verify a recording
./build/shunt-cli inspect build/fixtures/bms_pack_v41.mf4
./build/shunt-cli verify build/fixtures/bms_adas_v43.mf4

# Launch the desktop viewer
./build/shunt build/fixtures/canfd_bus.mf4 build/fixtures/ev_powertrain.dbc
```

## Trademarks & Independence

**ASAM**, **ASAM MDF**, and **MDF4** are trademarks of ASAM e.V. **Vector** and the **DBC** database format are associated with Vector Informatik GmbH. Apache Parquet™ is a trademark of the Apache Software Foundation. Format names identify file compatibility only; `shunt` is an independent project written in H with no affiliation with or endorsement by ASAM e.V. or Vector Informatik GmbH.

## License

Licensed under the **MIT + No Capture License (MITNC-1.1)** (`LicenseRef-MITNC-1.1`, source-available) — see [LICENSE](LICENSE). Version history is tracked in [CHANGELOG.md](CHANGELOG.md).
