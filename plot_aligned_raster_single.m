function fig = plot_aligned_raster_single(aligned_data, neuron_id, varargin)
% PLOT_ALIGNED_RASTER_SINGLE - Raster plot for a single neuron with trials separated
%
% Syntax:
%   fig = plot_aligned_raster_single(aligned_data, neuron_id)
%   fig = plot_aligned_raster_single(aligned_data, neuron_id, 'show_tone', true)
%
% Inputs:
%   aligned_data  - Structure from align_spikes_to_run_onset()
%   neuron_id     - Cluster ID or index of neuron to plot
%   
% Optional Name-Value Pairs:
%   'show_tone'      - Boolean, show tone time markers (default: true)
%   'color'          - Spike color (default: 'k')
%   'marker_size'    - Spike marker size (default: 3)
%   'sort_trials'    - 'latency' (default), 'chronological', or 'none'
%
% Output:
%   fig - Figure handle
%
% Example:
%   plot_aligned_raster_single(aligned_data, 42);
%   plot_aligned_raster_single(aligned_data, 42, 'sort_trials', 'latency');

%% Parse inputs
p = inputParser;
addRequired(p, 'aligned_data', @isstruct);
addRequired(p, 'neuron_id', @isnumeric);
addParameter(p, 'show_tone', true, @islogical);
addParameter(p, 'color', 'k', @ischar);
addParameter(p, 'marker_size', 3, @isnumeric);
addParameter(p, 'sort_trials', 'latency', @ischar);
parse(p, aligned_data, neuron_id, varargin{:});

opts = p.Results;

%% Extract data
spikes = aligned_data.spikes_aligned;
clusterTable = aligned_data.clusterTable;
trial_valid = aligned_data.trial_valid;
time_window = aligned_data.time_window;
tone_times = aligned_data.tone_times_rel;
latencies = aligned_data.latency_tone_to_run;

% Find neuron index
if neuron_id <= length(spikes)
    % Assume it's an index
    n_idx = neuron_id;
    neuron_ID = clusterTable.ID(n_idx);
else
    % Assume it's a cluster ID
    n_idx = find(clusterTable.ID == neuron_id, 1);
    if isempty(n_idx)
        error('Neuron ID %d not found in clusterTable', neuron_id);
    end
    neuron_ID = neuron_id;
end

% Get neuron metadata
neuron_info = clusterTable(n_idx, :);

%% Get valid trials
valid_trial_idx = find(trial_valid);
n_valid = length(valid_trial_idx);

%% Sort trials
trial_order = 1:n_valid;

switch lower(opts.sort_trials)
    case 'latency'
        % Sort by tone→run latency
        valid_latencies = latencies(trial_valid);
        [~, sort_order] = sort(valid_latencies);
        trial_order = sort_order;
    case 'chronological'
        % Keep chronological order
        trial_order = 1:n_valid;
    case 'none'
        % Keep original order
end

%% Create figure
fig = figure('Name', sprintf('Raster - Neuron %d', neuron_ID), 'Color', 'w', ...
    'Position', [150, 150, 1000, 700]);

hold on;

%% Plot spikes for each trial
for i = 1:n_valid
    t_idx = valid_trial_idx(trial_order(i));
    
    % Get spikes for this trial
    trial_spikes = spikes{n_idx}{t_idx};
    
    if ~isempty(trial_spikes)
        % Plot spikes at row i
        plot(trial_spikes, ones(size(trial_spikes)) * i, ...
            '.', 'Color', opts.color, 'MarkerSize', opts.marker_size);
    end
    
    % Plot tone marker
    if opts.show_tone
        tone_time = tone_times{t_idx};
        if ~isnan(tone_time)
            plot(tone_time, i, 'b^', 'MarkerSize', 4, 'MarkerFaceColor', 'b');
        end
    end
end

%% Add vertical line at run onset (t=0)
plot([0, 0], [0, n_valid+1], 'r-', 'LineWidth', 2);

%% Format plot
xlim(time_window);
ylim([0, n_valid+1]);
xlabel('Time from Run Onset (s)', 'FontSize', 12, 'FontWeight', 'bold');
ylabel('Trial #', 'FontSize', 12, 'FontWeight', 'bold');

% Title with neuron info
title_str = sprintf('Neuron ID=%d | Rate=%.1f Hz | Depth=%.0f μm | %d trials', ...
    neuron_info.ID, neuron_info.avgRate_Hz, neuron_info.channel_depth, n_valid);
title(title_str, 'FontSize', 13, 'FontWeight', 'bold');

% Legend
if opts.show_tone
    legend({'Spikes', 'Tone', 'Run Onset'}, 'Location', 'northeast');
else
    legend({'Spikes', 'Run Onset'}, 'Location', 'northeast');
end

grid on;
box on;
hold off;

% Add text annotation with sorting info
if strcmp(opts.sort_trials, 'latency')
    annotation('textbox', [0.15, 0.02, 0.7, 0.04], ...
        'String', 'Trials sorted by tone→run latency (shortest at bottom)', ...
        'EdgeColor', 'none', 'FontSize', 9, 'FontAngle', 'italic');
end

fprintf('✓ Single neuron raster plot created (Neuron ID=%d)\n', neuron_ID);

end
