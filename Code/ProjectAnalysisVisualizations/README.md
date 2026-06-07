# QR Code Performance Analysis - Visualization Generator

Automated plot generation script for comprehensive QR code scanner performance analysis comparing desktop Python libraries (OpenCV, pyzbar, qreader) with embedded OpenMV `img.find_qrcodes()` (quirc firmware in MicroPython).

## Quick Start

```bash
# Install dependencies
pip install pandas matplotlib seaborn numpy supabase

# Run script
python generateAnalysisPlots.py
```

## What It Does

Connects to Supabase database, loads QR scan performance data, and generates **13 publication-ready plots** in the `plots/` directory.

## Generated Plots

| Plot | Description |
|------|-------------|
| `StatisticalAnalysis.png` | Dataset size by implementation + test coverage heatmap |
| `OpenMvCnnComparison.png` | CNN vs non-CNN performance on Portenta H7 |
| `OpenMvTimeBreakdown.png` | Total time breakdown (detection + decoding) |
| `OpenMvSpecificationSummary.png` | OpenMV performance summary table |
| `LibrarySpeedRanking.png` | Speed ranking across all implementations |
| `PerformanceSuccessByVersion.png` | Detection success rate by QR version (1-40) |
| `PerformanceTimeByVersion.png` | Average decode time by QR version |
| `PerformanceTimeByEcc.png` | Decode time by ECC level (L/M/Q/H) |
| `HeatmapPyzbar.png` | pyzbar performance heatmap (version × ECC) |
| `HeatmapQreader.png` | qreader performance heatmap (version × ECC) |
| `HeatmapOpenCv.png` | OpenCV performance heatmap (version × ECC) |
| `HeatmapOpenMv.png` | OpenMV performance heatmap (version × ECC) |
| `HeatmapCnnOpenMv.png` | CNN+OpenMV performance heatmap (version × ECC) |

## Key Features

✅ **Proper Terminology**: Uses full method names (`OpenMV img.find_qrcodes()`)  
✅ **Platform Transparency**: Labels clearly distinguish desktop (MacBook Air + PNG files) vs embedded (Portenta H7 + live camera)  
✅ **Cross-Platform Context**: Acknowledges hardware/runtime differences in comparative plots  
✅ **Publication Quality**: 300 DPI, CamelCase filenames, consistent styling  

## Testing Environments

**Desktop Libraries** (OpenCV, pyzbar, qreader):
- Platform: MacBook Air (M1/M2, 8GB RAM)
- Runtime: Python 3.12 with compiled C/C++ backends
- Input: Pre-captured PNG files (consistent quality)

**Embedded Implementation** (OpenMV, CNN+OpenMV):
- Platform: Arduino Portenta H7 (ARM Cortex-M7 @ 480MHz, 1MB RAM)
- Runtime: MicroPython with quirc firmware
- Input: Himax HM01B0 camera (live capture with sensor noise)

## Configuration

Update Supabase credentials in the script:
```python
SUPABASE_URL = "your-url-here"
SUPABASE_KEY = "your-key-here"
```

## Output

All plots saved to `plots/` directory with progress indicators:
```
[1/8] Loading data from Supabase...
✓ Loaded 903 scan records

[2/8] Generating statistical analysis plots...
  ✓ Saved: plots/StatisticalAnalysis.png

[3/8] Generating OpenMV CNN impact analysis...
  ✓ Saved: plots/OpenMvCnnComparison.png
  ✓ Saved: plots/OpenMvTimeBreakdown.png
  ✓ Saved: plots/OpenMvSpecificationSummary.png

...

✅ All visualizations generated successfully!
```

## Requirements

```
pandas
matplotlib
seaborn
numpy
supabase
```

## Notes

- Dataset: 903 total scans (320 desktop, 55 embedded)
- QR versions: 1-40 (desktop), 1-7 (embedded - camera sensor limitation)
- ECC levels: L (7%), M (15%), Q (25%), H (30%)
- Cross-platform comparisons reflect **practical deployment scenarios**, not pure algorithmic efficiency

## Author

Hemanth Jadiswami Prabhakaran  
Date: 2025-01-11
