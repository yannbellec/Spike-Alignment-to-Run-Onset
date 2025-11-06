function fig = plot_aligned_psth(aligned_data, varargin)
% PLOT_ALIGNED_PSTH - Peri-Stimulus Time Histogram (PSTH) averaged across neurons/trials
%
% Syntax:
%   fig = plot_aligned_psth(aligned_data)
%   fig = plot_aligned_psth(aligned_data, 'bin_size', 0.05, 'smooth_window', 0.1)
%
% Inputs:
%   aligned_data     - Structure from align_spikes_to_run_onset()
%   
% Optional Name-Value Pairs:
%   'bin_size'       - PSTH bin size in seconds (default: 0.05)
%   'smooth_window'  - Gaussian smoothing window in seconds (default: 0.1)
%   'neuron_subset'  - Vector of neuron indices to include (default: all)
%   'show_tone'      - Boolean, show tone time marker (default: true)
%   'show_sem'       - Boolean, show SEM shading (default: true)
%   'normalize'      - 'none', 'zscore', or 'baseline' (default: 'none')
%
% Output:
%   fig - Figure handle
%
% Example:
%   plot_aligned_psth(aligned_data);
%   plot_aligned_psth(aligned_data, 'bin_size', 0.02, 'normalize', 'zscore');

%% Parse inputs
p = inputParser;
addRequired(p, 'aligned_data', @isstruct);
addParameter(p, 'bin_size', 0.05, @isnumeric);
addParameter(p, 'smooth_window', 0.1, @isnumeric);
addParameter(p, 'neuron_subset', [], @isnumeric);
addParameter(p, 'show_tone', true, @islogical);
addParameter(p, 'show_sem', true, @islogical);
addParameter(p, 'normalize', 'none', @ischar);
parse(p, aligned_data, varargin{:});

opts = p.Results;

%% Extract data
spikes = aligned_data.spikes_aligned;
n_neurons = aligned_data.n_neurons;
n_trials = aligned_data.n_trials;
trial_valid = aligned_data.trial_valid;
time_window = aligned_data.time_window;
tone_times = aligned_data.tone_times_rel;

% Select neurons
if isempty(opts.neuron_subset)
    neuron_idx = 1:n_neurons;
else
    neuron_idx = opts.neuron_subset;
end

n_plot = length(neuron_idx);
n_valid = sum(trial_valid);

%% Create time bins
bin_edges = time_window(1):opts.bin_size:time_window(2);
bin_centers = bin_edges(1:end-1) + opts.bin_size/2;
n_bins = length(bin_centers);

%% Compute PSTH for each neuron
psth_all = zeros(n_plot, n_bins);

for i = 1:n_plot
    n = neuron_idx(i);
    
    % Collect all spikes across valid trials for this neuron
    all_spikes = [];
    for t = 1:n_trials
        if trial_valid(t)
            all_spikes = [all_spikes; spikes{n}{t}(:)];
        end
    end
    
    % Compute histogram
    spike_counts = histcounts(all_spikes, bin_edges);
    
    % Convert to firing rate (Hz)
    firing_rate = spike_counts / (opts.bin_size * n_valid);
    
    psth_all(i, :) = firing_rate;
end

%% Normalize if requested
psth_normalized = psth_all;

switch lower(opts.normalize)
    case 'zscore'
        % Z-score each neuron
        for i = 1:n_plot
            psth_normalized(i, :) = (psth_all(i, :) - mean(psth_all(i, :))) / std(psth_all(i, :));
        end
        ylabel_str = 'Normalized Firing Rate (Z-score)';
        
    case 'baseline'
        % Normalize to baseline (pre-tone period)
        baseline_idx = bin_centers < mean([tone_times{trial_valid}]);
        for i = 1:n_plot
            baseline_mean = mean(psth_all(i, baseline_idx));
            if baseline_mean > 0
                psth_normalized(i, :) = (psth_all(i, :) - baseline_mean) / baseline_mean;
            end
        end
        ylabel_str = 'Δ Firing Rate (% baseline)';
        
    otherwise
        ylabel_str = 'Firing Rate (Hz)';
end

%% Average across neurons
psth_mean = mean(psth_normalized, 1);
psth_sem = std(psth_normalized, 0, 1) / sqrt(n_plot);

%% Smooth if requested
if opts.smooth_window > 0
    % Gaussian smoothing
    sigma = opts.smooth_window / opts.bin_size;  % in bins
    gauss_window = gausswin(round(6*sigma), sigma/3);
    gauss_window = gauss_window / sum(gauss_window);
    
    psth_mean = conv(psth_mean, gauss_window, 'same');
    psth_sem = conv(psth_sem, gauss_window, 'same');
end

%% Create figure
fig = figure('Name', 'PSTH - Population Average', 'Color', 'w', ...
    'Position', [200, 200, 1000, 600]);

hold on;

%% Plot PSTH with SEM
if opts.show_sem
    % Shaded error region
    fill([bin_centers, fliplr(bin_centers)], ...
        [psth_mean + psth_sem, fliplr(psth_mean - psth_sem)], ...
        [0.7, 0.7, 0.7], 'EdgeColor', 'none', 'FaceAlpha', 0.3);
end

% Main PSTH line
plot(bin_centers, psth_mean, 'k-', 'LineWidth', 2);

%% Add vertical lines
% Run onset (t=0)
yl = ylim;
plot([0, 0], yl, 'r-', 'LineWidth', 2);

% Tone time (mean)
if opts.show_tone
    valid_tone_times = [tone_times{trial_valid}];
    mean_tone_time = mean(valid_tone_times);
    plot([mean_tone_time, mean_tone_time], yl, 'b--', 'LineWidth', 1.5);
end

%% Format plot
xlim(time_window);
xlabel('Time from Run Onset (s)', 'FontSize', 12, 'FontWeight', 'bold');
ylabel(ylabel_str, 'FontSize', 12, 'FontWeight', 'bold');

% Title
title_str = sprintf('Population PSTH (n=%d neurons, %d trials)', n_plot, n_valid);
if opts.smooth_window > 0
    title_str = [title_str, sprintf(' | Smoothed (%.0f ms)', opts.smooth_window*1000)];
end
title(title_str, 'FontSize', 13, 'FontWeight', 'bold');

% Legend
if opts.show_tone
    if opts.show_sem
        legend({'SEM', 'Mean FR', 'Run Onset', 'Tone (mean)'}, 'Location', 'best');
    else
        legend({'Mean FR', 'Run Onset', 'Tone (mean)'}, 'Location', 'best');
    end
else
    if opts.show_sem
        legend({'SEM', 'Mean FR', 'Run Onset'}, 'Location', 'best');
    else
        legend({'Mean FR', 'Run Onset'}, 'Location', 'best');
    end
end

grid on;
box on;
hold off;

fprintf('✓ PSTH plot created (bin=%.0f ms, smooth=%.0f ms)\n', ...
    opts.bin_size*1000, opts.smooth_window*1000);

end
