function fig = plot_aligned_heatmap(aligned_data, varargin)
% PLOT_ALIGNED_HEATMAP - Heatmap showing firing rate for all neurons over time
%
% Syntax:
%   fig = plot_aligned_heatmap(aligned_data)
%   fig = plot_aligned_heatmap(aligned_data, 'bin_size', 0.05, 'sort_by', 'depth')
%
% Inputs:
%   aligned_data     - Structure from align_spikes_to_run_onset()
%   
% Optional Name-Value Pairs:
%   'bin_size'       - Time bin size in seconds (default: 0.05)
%   'smooth_window'  - Gaussian smoothing window in seconds (default: 0.1)
%   'neuron_subset'  - Vector of neuron indices to include (default: all)
%   'sort_by'        - 'depth' (default), 'rate', 'peak_time', or 'none'
%   'normalize'      - 'row' (per neuron), 'zscore', or 'none' (default: 'row')
%   'colormap'       - Colormap name (default: 'viridis')
%   'show_tone'      - Boolean, show tone time marker (default: true)
%
% Output:
%   fig - Figure handle
%
% Example:
%   plot_aligned_heatmap(aligned_data);
%   plot_aligned_heatmap(aligned_data, 'sort_by', 'peak_time', 'colormap', 'hot');

%% Parse inputs
p = inputParser;
addRequired(p, 'aligned_data', @isstruct);
addParameter(p, 'bin_size', 0.05, @isnumeric);
addParameter(p, 'smooth_window', 0.1, @isnumeric);
addParameter(p, 'neuron_subset', [], @isnumeric);
addParameter(p, 'sort_by', 'depth', @ischar);
addParameter(p, 'normalize', 'row', @ischar);
addParameter(p, 'colormap', 'viridis', @ischar);
addParameter(p, 'show_tone', true, @islogical);
parse(p, aligned_data, varargin{:});

opts = p.Results;

%% Extract data
spikes = aligned_data.spikes_aligned;
n_neurons = aligned_data.n_neurons;
n_trials = aligned_data.n_trials;
trial_valid = aligned_data.trial_valid;
time_window = aligned_data.time_window;
clusterTable = aligned_data.clusterTable;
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

%% Compute firing rate matrix
fr_matrix = zeros(n_plot, n_bins);

for i = 1:n_plot
    n = neuron_idx(i);
    
    % Collect all spikes across valid trials
    all_spikes = [];
    for t = 1:n_trials
        if trial_valid(t)
            all_spikes = [all_spikes; spikes{n}{t}(:)];
        end
    end
    
    % Compute histogram and convert to firing rate
    spike_counts = histcounts(all_spikes, bin_edges);
    fr_matrix(i, :) = spike_counts / (opts.bin_size * n_valid);
end

%% Smooth if requested
if opts.smooth_window > 0
    sigma = opts.smooth_window / opts.bin_size;
    gauss_window = gausswin(round(6*sigma), sigma/3);
    gauss_window = gauss_window / sum(gauss_window);
    
    for i = 1:n_plot
        fr_matrix(i, :) = conv(fr_matrix(i, :), gauss_window, 'same');
    end
end

%% Normalize
fr_normalized = fr_matrix;

switch lower(opts.normalize)
    case 'row'
        % Normalize each neuron to its own max
        for i = 1:n_plot
            max_val = max(fr_matrix(i, :));
            if max_val > 0
                fr_normalized(i, :) = fr_matrix(i, :) / max_val;
            end
        end
        colorbar_label = 'Normalized FR (0-1)';
        
    case 'zscore'
        % Z-score each neuron
        for i = 1:n_plot
            fr_normalized(i, :) = (fr_matrix(i, :) - mean(fr_matrix(i, :))) / std(fr_matrix(i, :));
        end
        colorbar_label = 'Z-score';
        
    otherwise
        colorbar_label = 'Firing Rate (Hz)';
end

%% Sort neurons
sort_idx = 1:n_plot;

switch lower(opts.sort_by)
    case 'depth'
        [~, sort_order] = sort(clusterTable.channel_depth(neuron_idx), 'descend');
        sort_idx = sort_order;
        
    case 'rate'
        [~, sort_order] = sort(clusterTable.avgRate_Hz(neuron_idx), 'descend');
        sort_idx = sort_order;
        
    case 'peak_time'
        % Sort by time of peak firing rate
        [~, peak_bins] = max(fr_normalized, [], 2);
        [~, sort_order] = sort(peak_bins);
        sort_idx = sort_order;
        
    case 'none'
        % Keep original order
end

%% Create figure
fig = figure('Name', 'Heatmap - Population Activity', 'Color', 'w', ...
    'Position', [250, 250, 1100, 700]);

%% Plot heatmap
imagesc(bin_centers, 1:n_plot, fr_normalized(sort_idx, :));

% Apply colormap
try
    colormap(opts.colormap);
catch
    colormap('parula');
    warning('Colormap "%s" not found, using parula', opts.colormap);
end

% Colorbar
cb = colorbar;
cb.Label.String = colorbar_label;
cb.Label.FontSize = 11;
cb.Label.FontWeight = 'bold';

%% Add vertical lines for events
hold on;

% Run onset (t=0)
plot([0, 0], [0.5, n_plot+0.5], 'r-', 'LineWidth', 2);

% Tone time (mean)
if opts.show_tone
    valid_tone_times = [tone_times{trial_valid}];
    mean_tone_time = mean(valid_tone_times);
    plot([mean_tone_time, mean_tone_time], [0.5, n_plot+0.5], 'b--', 'LineWidth', 1.5);
end

hold off;

%% Format plot
xlim(time_window);
ylim([0.5, n_plot+0.5]);
xlabel('Time from Run Onset (s)', 'FontSize', 12, 'FontWeight', 'bold');
ylabel(sprintf('Neurons (n=%d, sorted by %s)', n_plot, opts.sort_by), ...
    'FontSize', 12, 'FontWeight', 'bold');

% Title
title_str = sprintf('Population Activity Heatmap | %d trials', n_valid);
if opts.smooth_window > 0
    title_str = [title_str, sprintf(' | Smoothed (%.0f ms)', opts.smooth_window*1000)];
end
title(title_str, 'FontSize', 13, 'FontWeight', 'bold');

% Y-axis ticks (show every Nth neuron)
tick_interval = max(1, floor(n_plot / 20));
ytick_pos = 1:tick_interval:n_plot;
ytick_labels = arrayfun(@(i) sprintf('N%d', clusterTable.ID(neuron_idx(sort_idx(i)))), ...
    ytick_pos, 'UniformOutput', false);
yticks(ytick_pos);
yticklabels(ytick_labels);

axis xy;  % Standard orientation (not reversed)
box on;

fprintf('✓ Heatmap created (bin=%.0f ms, sort=%s)\n', opts.bin_size*1000, opts.sort_by);

end
