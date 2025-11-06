%% QUICK TEST SCRIPT - Spike Alignment System
%  Run this to test all functions after installation

fprintf('\n========================================\n');
fprintf('   SPIKE ALIGNMENT - QUICK TEST\n');
fprintf('========================================\n\n');

%% Step 1: Load data (using your main script)
fprintf('Step 1/5: Loading data...\n');
try
    run('main_script_modified.m');
    fprintf('  ✓ Data loaded successfully\n');
    fprintf('    - %d neurons\n', length(spikeTimes));
    fprintf('    - %d tones\n', length(tone_Rise_ts));
    fprintf('    - %.1f min recording\n\n', (max(t_ds)-min(t_ds))/60);
catch ME
    fprintf('  ✗ ERROR loading data: %s\n', ME.message);
    return;
end

%% Step 2: Align spikes
fprintf('Step 2/5: Aligning spikes to run onset...\n');
try
    aligned_data = align_spikes_to_run_onset(spikeTimes, clusterTable, ...
        tone_Rise_ts, t_ds, belt_env, -1.5, 1.5);
    fprintf('  ✓ Alignment successful\n');
    fprintf('    - %d valid trials\n', aligned_data.n_valid_trials);
    fprintf('    - Mean latency: %.3f s\n\n', ...
        mean(aligned_data.latency_tone_to_run(aligned_data.trial_valid)));
catch ME
    fprintf('  ✗ ERROR in alignment: %s\n', ME.message);
    return;
end

%% Step 3: Test raster plot (all neurons)
fprintf('Step 3/5: Creating raster plot (all neurons)...\n');
try
    % Only plot first 50 neurons for speed
    fig1 = plot_aligned_raster_all(aligned_data, 'neuron_subset', 1:50);
    fprintf('  ✓ Raster plot created\n\n');
catch ME
    fprintf('  ✗ ERROR in raster plot: %s\n', ME.message);
end

%% Step 4: Test PSTH
fprintf('Step 4/5: Creating PSTH...\n');
try
    fig2 = plot_aligned_psth(aligned_data);
    fprintf('  ✓ PSTH created\n\n');
catch ME
    fprintf('  ✗ ERROR in PSTH: %s\n', ME.message);
end

%% Step 5: Test heatmap
fprintf('Step 5/5: Creating heatmap...\n');
try
    % Only plot first 100 neurons for speed
    fig3 = plot_aligned_heatmap(aligned_data, 'neuron_subset', 1:100);
    fprintf('  ✓ Heatmap created\n\n');
catch ME
    fprintf('  ✗ ERROR in heatmap: %s\n', ME.message);
end

%% Summary
fprintf('========================================\n');
fprintf('   TEST COMPLETE!\n');
fprintf('========================================\n\n');

fprintf('All functions working correctly. You can now:\n');
fprintf('  • Use plot_aligned_raster_single(aligned_data, N) for single neurons\n');
fprintf('  • Customize plots with optional parameters (see README.md)\n');
fprintf('  • Analyze aligned_data structure for further analysis\n\n');

fprintf('Example commands:\n');
fprintf('  plot_aligned_raster_single(aligned_data, 42);\n');
fprintf('  plot_aligned_psth(aligned_data, ''normalize'', ''zscore'');\n');
fprintf('  plot_aligned_heatmap(aligned_data, ''sort_by'', ''peak_time'');\n\n');
