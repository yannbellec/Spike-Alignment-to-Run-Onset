# Spike Alignment to Run Onset – Complete Package

Aligns neuronal spikes to the first run onset following each tone.

---

## 📦 Package Content

| File | Description |
|------|-------------|
| `main_script_modified.m` | Main script (loads data + detection) |
| `align_spikes_to_run_onset.m` | Robust alignment function |
| `plot_aligned_raster_all.m` | Visualization: all neurons raster |
| `plot_aligned_raster_single.m` | Visualization: single neuron raster |
| `plot_aligned_psth.m` | Visualization: population PSTH |
| `plot_aligned_heatmap.m` | Visualization: neuron×time heatmap |
| `test_alignment_system.m` | Quick test script |
| `CHEAT_SHEET.m` | Command reference |
| `README.md` | Full documentation |

---

## 🚀 Installation (3 Steps)

1. **Extract** the file `spike_alignment_package.zip`

2. **Copy** ALL `.m` files into your Functions folder:
   ```
   C:\Users\thesu\Desktop\Session01\Functions\
   ```

3. **Run** the test in MATLAB:
   ```matlab
   run('test_alignment_system.m')
   ```

---

## ✨ Quick Start

```matlab
% Run main script
run('main_script_modified.m');

% Align spikes to run onset
aligned_data = align_spikes_to_run_onset(spikeTimes, clusterTable, ...
    tone_Rise_ts, t_ds, belt_env, -1.5, 1.5);

% Visualize
plot_aligned_raster_all(aligned_data);        % All neurons raster
plot_aligned_raster_single(aligned_data, 42); % Neuron #42 raster
plot_aligned_psth(aligned_data);              % Population PSTH
plot_aligned_heatmap(aligned_data);           % Heatmap
```

---

## 📊 System Overview

### 1. Robust Movement Detection
- **Threshold**: 2 cm/s
- **Sustained motion**: ≥200 ms
- **Morphological closing** to remove gaps
- **Validation**: 80% of samples above threshold

### 2. Spike Alignment
- For each tone: detects first run onset after the tone
- Aligns all spikes from all neurons to that event (t=0)
- Excludes trials without detected run onset
- Configurable time window (e.g., -1.5s to +1.5s)

### 3. Multiple Visualizations
- Raster plots (all or single neurons)
- PSTH with Gaussian smoothing
- Heatmap with normalization and flexible sorting
- Markers for tone and run onset

---

## 🎯 Expected Results (Your Data)

Based on your dataset:
- **325 neurons**
- **288 tones detected**
- **~274 valid trials expected** (95%)
- **Tone→run latency**: ~1–2 seconds (avg)
- **Recording duration**: 33 minutes

---

## ⚙️ Main Parameters

### Time Window
```matlab
time_before = -1.5  % seconds before run onset
time_after  = +1.5  % seconds after run onset
```

### Movement Detection (in `align_spikes_to_run_onset.m`)
```matlab
speed_thresh = 2      % cm/s
min_duration = 0.2    % seconds
```

### Visualization
```matlab
bin_size       = 0.05    % PSTH/heatmap, seconds
smooth_window  = 0.1     % Gaussian, seconds
```

---

## 🔧 Customization

### Change Window
```matlab
aligned_data = align_spikes_to_run_onset(..., -3, 3);  % -3s to +3s
```

### Filter by Depth
```matlab
deep = find(clusterTable.channel_depth >= 2000);
plot_aligned_psth(aligned_data, 'neuron_subset', deep);
```

### Normalized PSTH
```matlab
plot_aligned_psth(aligned_data, 'normalize', 'zscore');
```

### Heatmap Sorted by Peak
```matlab
plot_aligned_heatmap(aligned_data, 'sort_by', 'peak_time');
```

### Finer Bins (20 ms)
```matlab
plot_aligned_psth(aligned_data, 'bin_size', 0.02);
```

---

## 📚 Full Documentation

- **README.md** – Complete documentation with all parameters
- **CHEAT_SHEET.m** – Quick commands and examples
- **Source code** – Fully commented

---

## 🐛 Troubleshooting

### ERROR: "Index exceeds array bounds"
→ Check file paths in `main_script_modified.m`

### Few Valid Trials
→ Adjust `speed_thresh` and `min_duration` in `align_spikes_to_run_onset.m`

### Slow Figures
→ Limit neurons:
```matlab
plot_aligned_raster_all(data, 'neuron_subset', 1:100);
```

---

## 💡 Pro Tips

1. **ALWAYS** start with the test:
   ```matlab
   run('test_alignment_system.m')
   ```

2. Keep `CHEAT_SHEET.m` open for quick reference

3. Save `aligned_data` after alignment:
   ```matlab
   save('aligned_data.mat', 'aligned_data');
   ```

4. Explore structure:
   ```matlab
   fieldnames(aligned_data)
   aligned_data.clusterTable
   ```

5. For advanced analysis, access data directly:
   ```matlab
   spikes_neuron_10_trial_5 = aligned_data.spikes_aligned{10}{5};
   ```

---

## 📈 Recommended Workflow

1. **Load and align:**
   ```matlab
   run('main_script_modified.m')
   aligned_data = align_spikes_to_run_onset(...);
   ```

2. **Overview:**
   ```matlab
   plot_aligned_heatmap(aligned_data);
   ```

3. **Population dynamics:**
   ```matlab
   plot_aligned_psth(aligned_data, 'normalize', 'zscore');
   ```

4. **Explore single neurons:**
   ```matlab
   plot_aligned_raster_single(aligned_data, 42);
   ```

5. **Regional analysis:**
   ```matlab
   deep = find(clusterTable.channel_depth >= 2000);
   plot_aligned_psth(aligned_data, 'neuron_subset', deep);
   ```

---

## 🎓 Structure of `aligned_data`

```matlab
aligned_data.spikes_aligned{neuron}{trial}  % Spikes relative to run onset
aligned_data.tone_times_rel{trial}          % Tone time relative to run
aligned_data.run_onset_times{trial}         % Absolute run onset times
aligned_data.trial_valid(trial)             % Boolean (valid trial?)
aligned_data.time_window                    % [t_before, t_after]
aligned_data.n_neurons                      % Number of neurons
aligned_data.n_trials                       % Total number of trials
aligned_data.n_valid_trials                 % Valid trial count
aligned_data.clusterTable                   % Neuron metadata
aligned_data.latency_tone_to_run(trial)     % Tone→run latency (s)
```

---

## ✅ Validation

After installation, you should see:
- ✓ ~274 valid trials out of 288 (95%)
- ✓ Tone→run latency: ~1–2s average
- ✓ Spikes correctly aligned at t=0 (run onset)
- ✓ Blue marker (tone) before t=0
- ✓ Red marker (run) at t=0

---

## 📞 Support

For questions, bugs, or improvements:
- See `README.md` for details
- Check `CHEAT_SHEET.m` for examples
- Review the well-commented source code

---

## 📝 Metadata

- **Version**: 1.0
- **Date**: 2025-11-05
- **Author**: Yann V. Bellec (Leutgeb Laboratory)

---

**Happy analyzing! 🧠⚡**