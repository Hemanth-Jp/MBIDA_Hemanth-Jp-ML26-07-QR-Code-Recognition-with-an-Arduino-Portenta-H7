#!/usr/bin/env python3
"""
QR Code Scanner Performance Analysis - Plot Generation
Generates comprehensive visualizations comparing desktop libraries 
(OpenCV, pyzbar, qreader) with embedded OpenMV img.find_qrcodes() (quirc firmware)

Author: Hemanth Jadiswami Prabhakaran
Date: 2025-01-11
"""

import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns
import numpy as np
from supabase import create_client
import warnings
import os

warnings.filterwarnings('ignore')

# =============================================================================
# CONFIGURATION
# =============================================================================

# Create plots directory
PLOTS_DIR = 'plots'
os.makedirs(PLOTS_DIR, exist_ok=True)

# Supabase credentials
SUPABASE_URL = "https://zqgbeykfgfuxviyiwqbk.supabase.co"
SUPABASE_KEY = "sb_publishable_ZMEOi8Lk_GNFVtdT8Ssnsg_5Dc5UPxT"

# Visualization settings
sns.set_style("whitegrid")
sns.set_palette("husl")
plt.rcParams['figure.figsize'] = (14, 10)
plt.rcParams['font.size'] = 10
plt.rcParams['axes.titlesize'] = 14
plt.rcParams['axes.labelsize'] = 11

print("=" * 80)
print("QR Code Performance Analysis - Plot Generation")
print("=" * 80)

# =============================================================================
# DATA LOADING
# =============================================================================

print("\n[1/8] Loading data from Supabase...")
supabase = create_client(SUPABASE_URL, SUPABASE_KEY)
response = supabase.table('qrscansbkp').select('*').execute()
df = pd.DataFrame(response.data)

# Rename CNN-OpenMV to CNN+OpenMV for consistent display
df['decode_method'] = df['decode_method'].str.replace('CNN-OpenMV', 'CNN+OpenMV', regex=False)

print(f"✓ Loaded {len(df):,} scan records")
print(f"\n📊 Dataset Overview:")
print(f"  Libraries: {', '.join(df['decode_method'].unique())}")
print(f"  QR Versions: {min(df['qr_version'])} to {max(df['qr_version'])}")
print(f"  ECC Levels: {', '.join(sorted(df['qr_ecc_level'].unique()))}")
print(f"  Total unique QR codes: {df['qr_payload'].nunique()}")

# =============================================================================
# PLOT 1: STATISTICAL ANALYSIS
# =============================================================================

print("\n[2/8] Generating statistical analysis plots...")

fig, axes = plt.subplots(1, 2, figsize=(16, 8))

# Left plot: Sample size by library
ax1 = axes[0]
sample_sizes = df['decode_method'].value_counts().sort_values(ascending=True)
colors_sample = plt.cm.viridis(np.linspace(0.3, 0.9, len(sample_sizes)))
bars = ax1.barh(range(len(sample_sizes)), sample_sizes.values, color=colors_sample,
                edgecolor='black', linewidth=1.2)

# Create y-axis labels with platform annotations
yaxis_labels = []
for lib in sample_sizes.index:
    if lib in ['OpenMV', 'CNN-OpenMV']:
        yaxis_labels.append(f'{lib}\n(Portenta H7)')
    else:
        yaxis_labels.append(f'{lib}\n(MacBook Air)')

ax1.set_yticks(range(len(sample_sizes)))
ax1.set_yticklabels(yaxis_labels, fontsize=9)
ax1.set_title('Dataset Size by Implementation', fontsize=14, fontweight='bold', pad=15)
ax1.set_xlabel('Number of Scans', fontsize=12, fontweight='bold')
ax1.set_ylabel('Implementation (Platform)', fontsize=12, fontweight='bold')
ax1.grid(axis='x', alpha=0.3, linestyle=':')

# Add value labels
for i, (bar, val) in enumerate(zip(bars, sample_sizes.values)):
    ax1.text(val + max(sample_sizes)*0.02, i, f'{val:,}',
             va='center', fontweight='bold', fontsize=11)

# Right plot: Test coverage heatmap
ax2 = axes[1]
success_matrix = df.groupby(['qr_version', 'qr_ecc_level']).size().unstack(fill_value=0)
success_matrix = success_matrix.reindex(columns=['L', 'M', 'Q', 'H'])
sns.heatmap(success_matrix, annot=True, fmt='d', cmap='Greens', ax=ax2,
            cbar_kws={'label': 'Total Scans (All Implementations)'}, 
            linewidths=0.5)
ax2.set_title('Test Coverage: Total Scans per QR Type\n' +
              'Desktop: 320 scans | Embedded: 25-30 scans (version ≤7)',
              fontsize=13, fontweight='bold', pad=15)
ax2.set_xlabel('ECC Level', fontsize=12, fontweight='bold')
ax2.set_ylabel('QR Version', fontsize=12, fontweight='bold')

plt.tight_layout()
plt.savefig(f'{PLOTS_DIR}/statisticalAnalysis.png', dpi=300, bbox_inches='tight')
plt.close()
print(f"  ✓ Saved: {PLOTS_DIR}/statisticalAnalysis.png")

# =============================================================================
# PLOT 2: OPENMV CNN IMPACT - TIME COMPARISON
# =============================================================================

print("\n[3/8] Generating OpenMV CNN impact analysis...")

# Filter for OpenMV data
openmvData = df[df['decode_method'].str.contains('OpenMV img.find_qrcodes()', regex=False)]

if not openmvData.empty and 'cnn_enabled' in openmvData.columns:
    fig, ax = plt.subplots(figsize=(12, 6))
    
    cnnComparison = openmvData.groupby('cnn_enabled').agg({
        'qr_decoding_time_ms': 'mean',
        'cnn_detection_time_ms': 'mean'
    })
    
    x = np.arange(len(cnnComparison))
    width = 0.35
    bars1 = ax.bar(x - width/2, cnnComparison['qr_decoding_time_ms'], width,
                   label='OpenMV img.find_qrcodes() Time', color='#3498db', edgecolor='black')
    bars2 = ax.bar(x + width/2, cnnComparison['cnn_detection_time_ms'], width,
                   label='CNN Detection Time', color='#e74c3c', edgecolor='black')
    
    ax.set_title('CNN Impact on OpenMV img.find_qrcodes() Performance', 
                 fontsize=14, fontweight='bold', pad=15)
    ax.set_xlabel('CNN Status', fontsize=12, fontweight='bold')
    ax.set_ylabel('Time (ms)', fontsize=12, fontweight='bold')
    ax.set_xticks(x)
    ax.set_xticklabels(['CNN Disabled', 'CNN Enabled'])
    ax.legend(fontsize=11)
    ax.grid(axis='y', alpha=0.3, linestyle=':')
    
    # Add value labels
    for bars in [bars1, bars2]:
        for bar in bars:
            height = bar.get_height()
            if not np.isnan(height):
                ax.text(bar.get_x() + bar.get_width()/2., height,
                        f'{height:.1f}', ha='center', va='bottom', fontweight='bold')
    
    plt.tight_layout()
    plt.savefig(f'{PLOTS_DIR}/openmvCnnComparison.png', dpi=300, bbox_inches='tight')
    plt.close()
    print(f"  ✓ Saved: {PLOTS_DIR}/openmvCnnComparison.png")
else:
    print("  ⚠ Skipped: openmvCnnComparison.png (no OpenMV data or missing cnn_enabled column)")

# =============================================================================
# PLOT 3: OPENMV TIME BREAKDOWN
# =============================================================================

if not openmvData.empty and 'cnn_enabled' in openmvData.columns:
    fig, ax = plt.subplots(figsize=(12, 6))
    
    breakdown = openmvData.groupby('cnn_enabled')[['cnn_detection_time_ms', 'qr_decoding_time_ms']].mean()
    breakdown.plot(kind='bar', stacked=True, ax=ax,
                   color=['#ff7f0e', '#1f77b4'], edgecolor='black', linewidth=1.2)
    
    ax.set_title('Total Time Breakdown (Detection + Decoding)', 
                 fontsize=14, fontweight='bold', pad=15)
    ax.set_xlabel('CNN Status', fontsize=12, fontweight='bold')
    ax.set_ylabel('Total Time (ms)', fontsize=12, fontweight='bold')
    ax.set_xticklabels(['CNN Disabled', 'CNN Enabled'], rotation=0)
    ax.legend(['CNN Detection', 'OpenMV img.find_qrcodes()'], fontsize=11)
    ax.grid(axis='y', alpha=0.3, linestyle=':')
    
    # Add value labels on stacked bars
    for container in ax.containers:
        ax.bar_label(container, fmt='%.1f', label_type='center', fontsize=10, fontweight='bold')
    
    plt.tight_layout()
    plt.savefig(f'{PLOTS_DIR}/openmvTimeBreakdown.png', dpi=300, bbox_inches='tight')
    plt.close()
    print(f"  ✓ Saved: {PLOTS_DIR}/openmvTimeBreakdown.png")
else:
    print("  ⚠ Skipped: openmvTimeBreakdown.png (no OpenMV data or missing cnn_enabled column)")

# =============================================================================
# PLOT 4: OPENMV SPECIFICATION SUMMARY
# =============================================================================

if not openmvData.empty:
    fig, ax = plt.subplots(figsize=(10, 6))
    ax.axis('off')
    
    summaryStats = [
        ('Max QR Version Detected', f"{openmvData['qr_version'].max()}"),
        ('Total Successful Scans', f"{len(openmvData):,}"),
        ('Average Decode Time', f"{openmvData['qr_decoding_time_ms'].mean():.1f} ms"),
    ]
    
    tableData = [[stat[0], stat[1]] for stat in summaryStats]
    table = ax.table(cellText=tableData,
                     colLabels=['Metric', 'Value'],
                     cellLoc='left',
                     loc='center',
                     colWidths=[0.6, 0.4])
    table.auto_set_font_size(False)
    table.set_fontsize(12)
    table.scale(1, 3)
    
    # Style header
    for i in range(2):
        table[(0, i)].set_facecolor('#34495e')
        table[(0, i)].set_text_props(weight='bold', color='white')
    
    # Alternate row colors
    for i in range(1, len(summaryStats) + 1):
        for j in range(2):
            table[(i, j)].set_facecolor('#ecf0f1' if i % 2 == 0 else 'white')
    
    ax.set_title('OpenMV img.find_qrcodes() Performance Summary\n' +
                 'Platform: Portenta H7 | Camera: Himax HM01B0\n' +
                 'Version limit: Sensor resolution, not quirc firmware', 
                 fontsize=12, fontweight='bold', pad=20)
    
    plt.tight_layout()
    plt.savefig(f'{PLOTS_DIR}/openmvSpecificationSummary.png', dpi=300, bbox_inches='tight')
    plt.close()
    print(f"  ✓ Saved: {PLOTS_DIR}/openmvSpecificationSummary.png")
    
else:
    print("  ⚠ Skipped: openmvSpecificationSummary.png (no OpenMV data available)")

# =============================================================================
# PLOT 5: LIBRARY PERFORMANCE RANKING
# =============================================================================

print("\n[4/8] Generating implementation performance ranking...")

fig, ax = plt.subplots(figsize=(12, 7))

speedRanking = df.groupby('decode_method')['qr_decoding_time_ms'].agg(['mean', 'std'])
speedRanking = speedRanking.sort_values('mean')

# Color code: Green (fast), Orange (medium), Red (slow)
colors = ['#2ecc71' if x < 50 else '#f39c12' if x < 100 else '#e74c3c'
          for x in speedRanking['mean']]

speedRanking['mean'].plot(kind='barh', xerr=speedRanking['std'],
                          color=colors, ax=ax, alpha=0.85, edgecolor='black', linewidth=1.2)

# Create y-axis labels with platform context
yaxis_labels = []
for lib in speedRanking.index:
    if lib in ['OpenMV', 'CNN-OpenMV']:
        yaxis_labels.append(f'{lib}\n(Portenta H7 + Camera)')
    else:
        yaxis_labels.append(f'{lib}\n(MacBook Air + PNG files)')

ax.set_yticklabels(yaxis_labels, fontsize=9)

ax.set_title('Implementation Performance Ranking\n(Lower decode time = Better)\n' +
             'Note: Times reflect platform capabilities + algorithm efficiency',
             fontsize=14, fontweight='bold', pad=20)
ax.set_xlabel('Average Decode Time (ms)', fontsize=12, fontweight='bold')
ax.set_ylabel('Implementation (Platform + Input)', fontsize=11, fontweight='bold')

# Reference lines
ax.axvline(x=50, color='green', linestyle='--', alpha=0.6, linewidth=2, label='Fast (<50ms)')
ax.axvline(x=100, color='orange', linestyle='--', alpha=0.6, linewidth=2, label='Medium (<100ms)')
ax.legend(fontsize=11, loc='lower right')
ax.grid(axis='x', alpha=0.3, linestyle=':')

# Add value labels
for i, (v, std) in enumerate(zip(speedRanking['mean'], speedRanking['std'])):
    ax.text(v + std + 5, i, f'{v:.1f} ms', va='center', fontsize=11, fontweight='bold')

plt.tight_layout()
plt.savefig(f'{PLOTS_DIR}/librarySpeedRanking.png', dpi=300, bbox_inches='tight')
plt.close()
print(f"  ✓ Saved: {PLOTS_DIR}/librarySpeedRanking.png")

print("\n📈 Performance Ranking (Fastest to Slowest):")
for lib, row in speedRanking.iterrows():
    platform = "(Portenta H7)" if lib in ['OpenMV', 'CNN-OpenMV'] else "(MacBook Air)"
    print(f"  {lib} {platform}: {row['mean']:.1f} ± {row['std']:.1f} ms")

# =============================================================================
# PLOT 6: SUCCESS RATE BY VERSION
# =============================================================================

print("\n[5/8] Generating success rate analysis...")

fig, ax = plt.subplots(figsize=(16, 7))

versionSuccess = df.groupby(['qr_version', 'decode_method']).size().unstack(fill_value=0)

colors_lib = ['#e74c3c', '#3498db', '#2ecc71', '#f39c12', '#9b59b6', '#1abc9c']

versionSuccess.plot(kind='bar', ax=ax, width=0.85, edgecolor='black', linewidth=0.8, color=colors_lib)

ax.set_title('Detection Success Rate by QR Version\n' +
             'OpenMV limited to version ≤7 (Himax HM01B0 camera sensor)',
             fontsize=13, fontweight='bold', pad=15)
ax.set_xlabel('QR Version', fontsize=12, fontweight='bold')
ax.set_ylabel('Number of Successful Detections', fontsize=12, fontweight='bold')
ax.legend(title='Implementation', bbox_to_anchor=(1.05, 1), fontsize=9, title_fontsize=10)
ax.grid(axis='y', alpha=0.3, linestyle=':')
ax.tick_params(axis='x', rotation=0)

plt.tight_layout()
plt.savefig(f'{PLOTS_DIR}/performanceSuccessByVersion.png', dpi=300, bbox_inches='tight')
plt.close()
print(f"  ✓ Saved: {PLOTS_DIR}/performanceSuccessByVersion.png")

# =============================================================================
# PLOT 7: DECODE TIME BY VERSION
# =============================================================================

print("\n[6/8] Generating decode time by version analysis...")

fig, ax = plt.subplots(figsize=(14, 7))

avgTime = df.groupby(['qr_version', 'decode_method'])['qr_decoding_time_ms'].mean().unstack()
avgTime.plot(kind='line', marker='o', ax=ax, linewidth=2.5, markersize=8)

ax.set_title('Average Decode Time by QR Version\n' +
             'Desktop: MacBook Air + PNG files | Embedded: Portenta H7 + Live Camera',
             fontsize=13, fontweight='bold', pad=15)
ax.set_xlabel('QR Version', fontsize=12, fontweight='bold')
ax.set_ylabel('Average Decode Time (ms)', fontsize=12, fontweight='bold')

# Update legend to include platform info
handles, labels = ax.get_legend_handles_labels()
new_labels = []
for label in labels:
    if 'img.find_qrcodes()' in label:
        new_labels.append(f'{label} (Portenta H7)')
    else:
        new_labels.append(f'{label} (MacBook Air)')
ax.legend(handles, new_labels, title='Implementation (Platform)', fontsize=9, title_fontsize=10)

ax.grid(True, alpha=0.3, linestyle=':')

plt.tight_layout()
plt.savefig(f'{PLOTS_DIR}/performanceTimeByVersion.png', dpi=300, bbox_inches='tight')
plt.close()
print(f"  ✓ Saved: {PLOTS_DIR}/performanceTimeByVersion.png")

# =============================================================================
# PLOT 8: DECODE TIME BY ECC LEVEL
# =============================================================================

print("\n[7/8] Generating decode time by ECC level analysis...")

fig, ax = plt.subplots(figsize=(12, 7))

eccImpact = df.groupby(['qr_ecc_level', 'decode_method'])['qr_decoding_time_ms'].mean().unstack()
eccImpact = eccImpact.reindex(['L', 'M', 'Q', 'H'])  # Order by ECC level

eccImpact.plot(kind='bar', ax=ax, width=0.85, edgecolor='black', linewidth=1.2)

ax.set_title('Decode Time by ECC Level\n(L=7%, M=15%, Q=25%, H=30% error correction)\n' +
             'Desktop: MacBook Air + PNG | Embedded: Portenta H7 + Camera',
             fontsize=13, fontweight='bold', pad=15)
ax.set_xlabel('ECC Level', fontsize=12, fontweight='bold')
ax.set_ylabel('Average Decode Time (ms)', fontsize=12, fontweight='bold')
ax.set_xticklabels(ax.get_xticklabels(), rotation=0)

# Update legend to include platform info
handles, labels = ax.get_legend_handles_labels()
new_labels = []
for label in labels:
    if 'img.find_qrcodes()' in label:
        new_labels.append(f'{label} (Portenta H7)')
    else:
        new_labels.append(f'{label} (MacBook Air)')
ax.legend(handles, new_labels, title='Implementation (Platform)', 
          bbox_to_anchor=(1.05, 1), fontsize=9, title_fontsize=10)

ax.grid(axis='y', alpha=0.3, linestyle=':')

plt.tight_layout()
plt.savefig(f'{PLOTS_DIR}/performanceTimeByEcc.png', dpi=300, bbox_inches='tight')
plt.close()
print(f"  ✓ Saved: {PLOTS_DIR}/performanceTimeByEcc.png")

# =============================================================================
# PLOT 9: HEATMAPS FOR EACH LIBRARY
# =============================================================================

print("\n[8/8] Generating individual heatmaps for each implementation...")

libraries = df['decode_method'].unique()

for library in libraries:
    libData = df[df['decode_method'] == library].copy()
    
    if not libData.empty:
        fig, ax = plt.subplots(figsize=(10, 9))  # Increased height for subtitle
        
        pivot = libData.pivot_table(
            values='qr_decoding_time_ms',
            index='qr_version',
            columns='qr_ecc_level',
            aggfunc='mean'
        )
        
        # Reorder columns to L, M, Q, H
        pivot = pivot.reindex(columns=['L', 'M', 'Q', 'H'])
        
        sns.heatmap(pivot, annot=True, fmt='.1f', cmap='YlOrRd', ax=ax,
                    cbar_kws={'label': 'Decode Time (ms)'}, linewidths=0.5)
        
        # Create titles with platform and input method context
        if library == 'OpenMV img.find_qrcodes()':
            title = ('OpenMV img.find_qrcodes() Decode Time (Version × ECC)\n'
                    'Platform: Portenta H7 | Input: Himax HM01B0 Camera (Live)')
        elif library == 'CNN-OpenMV img.find_qrcodes()':  # Legacy: Database with hyphen
            title = ('CNN+OpenMV img.find_qrcodes() Decode Time (Version × ECC)\n'
                    'Platform: Portenta H7 | Input: Himax HM01B0 Camera (Live)')
        elif library == 'CNN+OpenMV img.find_qrcodes()':  # Current: Database with plus
            title = ('CNN+OpenMV img.find_qrcodes() Decode Time (Version × ECC)\n'
                    'Platform: Portenta H7 | Input: Himax HM01B0 Camera (Live)')
        elif library == 'opencv':
            title = ('OpenCV Decode Time (Version × ECC)\n'
                    'Platform: MacBook Air | Input: PNG Files (Pre-captured)')
        elif library == 'pyzbar':
            title = ('pyzbar Decode Time (Version × ECC)\n'
                    'Platform: MacBook Air | Input: PNG Files (Pre-captured)')
        elif library == 'qreader':
            title = ('qreader Decode Time (Version × ECC)\n'
                    'Platform: MacBook Air | Input: PNG Files (Pre-captured)')
        else:
            # Fallback for unknown libraries
            title = f'{library} Decode Time (Version × ECC)'
            
        ax.set_title(title, fontsize=11, fontweight='bold', pad=20)  # Increased pad
        ax.set_xlabel('ECC Level', fontsize=11, fontweight='bold')
        ax.set_ylabel('QR Version', fontsize=11, fontweight='bold')
        
        plt.tight_layout()
        
        # Hardcode filenames - check for both original and renamed library names
        if library in ['OpenMV', 'OpenMV img.find_qrcodes()']:
            filename = 'heatmapOpenmv.png'
        elif library in ['CNN-OpenMV', 'CNN-OpenMV img.find_qrcodes()', 'CNN+OpenMV img.find_qrcodes()']:
            filename = 'heatmapCnnOpenmv.png'
        elif library == 'opencv':
            filename = 'heatmapOpencv.png'
        elif library == 'pyzbar':
            filename = 'heatmapPyzbar.png'
        elif library == 'qreader':
            filename = 'heatmapQreader.png'
        else:
            # Fallback - sanitize the library name
            safe_name = library.replace(' ', '').replace('.', '').replace('(', '').replace(')', '').replace('+', '').replace('-', '')
            filename = f'heatmap{safe_name}.png'
            print(f"  ⚠ Warning: Unknown library '{library}', using fallback filename")
            
        plt.savefig(f'{PLOTS_DIR}/{filename}', dpi=300, bbox_inches='tight')
        plt.close()
        print(f"  ✓ Saved: {PLOTS_DIR}/{filename}")

# =============================================================================
# COMPLETION SUMMARY
# =============================================================================

print("\n" + "=" * 80)
print("✅ All visualizations generated successfully!")
print("=" * 80)
print(f"\n📁 Plots saved to: {PLOTS_DIR}/")
print("\nGenerated files:")
print("  1. statisticalAnalysis.png")
print("  2. openmvCnnComparison.png")
print("  3. openmvTimeBreakdown.png")
print("  4. openmvSpecificationSummary.png")
print("  5. librarySpeedRanking.png")
print("  6. performanceSuccessByVersion.png")
print("  7. performanceTimeByVersion.png")
print("  8. performanceTimeByEcc.png")
print("  9. heatmapPyzbar.png")
print(" 10. heatmapQreader.png")
print(" 11. heatmapOpencv.png")
print(" 12. heatmapOpenmv.png")
print(" 13. heatmapCnnOpenmv.png")
print("\n" + "=" * 80)