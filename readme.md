# FIFO Library

This repository collects various First-In-First-Out (FIFO) buffer implementations suitable for different use cases in digital design.

## Library Contents

### 1. AXI-Stream FIFO (`AXIS_fifo`)
A synchronous FIFO compliant with the AXI4-Stream protocol.
- **File**: `axis_fifo.sv`
- **Language**: SystemVerilog
- **Features**:
  - Configurable Data Width and Depth.
  - Supports `tvalid`, `tready`, `tlast` protocol signals.
  - Credit/Count-based full/empty logic.
  - No bubbles: optimized for high throughput.

### 2. Async FIFO (`async_fifo`)
A robust Cross-Clock Domain (CDC) FIFO implementation.
- **Files**: `async_fifo.vhd`, `bin2gray.vhd`, `gray2bin.vhd`, `ptr_gray_bin_sync.vhd`, `synchronizer.vhd` (VHDL).
- **Language**: VHDL
- **Features**:
  - Uses Gray-coding for safe pointer exchanging between clock domains.
  - Multi-bit synchronizers for pointer stability.
  - Generic parameters for Data Width (`DW`) and Address Width (`AW`).

### 3. Sync FIFO (`sync_fifo`)
A standard synchronous FIFO implementation.
- **File**: `fifo.sv`
- **Language**: SystemVerilog
- **Features**:
  - Standard write/read enable interface with full/empty flags.
  - Configurable Data Width and Depth.
  - Count-based occupancy tracking.

## Usage

Each module is self-contained. See the specific source files for parameter definitions and I/O descriptions.
