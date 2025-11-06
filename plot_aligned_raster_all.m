function fig = plot_aligned_raster_all(aligned_data, varargin)
% PLOT_ALIGNED_RASTER_ALL - Raster plot with all neurons and all trials
%
% Syntax:
%   fig = plot_aligned_raster_all(aligned_data)
%   fig = plot_aligned_raster_all(aligned_data, 'neuron_subset', [1:50])
%   fig = plot_aligned_raster_all(aligned_data, 'sort_by', 'depth')
%
% Inputs:
%   aligned_data     - Structure from align_spikes_to_run_onset()
%   
% Optional Name-Value Pairs:
%   'neuron_subset'  - Vector of neuron indices to plot (default: all)
%   'sort_by'        - 'depth' (default), 'rate', 'ID', or 'none'
%   'show_tone'      - Boolean, show tone time marker (default: true)
%   'color'          - Spike color (default: 'k')
%   'marker_size'    - Spike marker size (default: 1)
%
% Output:
%   fig - Figure handle
%
% Example:
%   plot_aligned_raster_all(aligned_data);
%   plot_aligned_raster_all(aligned_data, 'sort_by', 'rate', 'color', 'b');

%% Parse inputs
p = inputParser;
addRequired(p, 'aligned_data', @isstruct);
addParameter(p, 'neuron_subset', [], @isnumeric);
addParameter(p, 'sort_by', 'depth', @ischar);
addParameter(p, 'show_tone', true, @islogical);
addParameter(p, 'color', 'k', @ischar);
addParameter(p, 'marker_size', 1, @isnumeric);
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

%% Sort neurons
sort_idx = neuron_idx;

switch lower(opts.sort_by)
    case 'depth'
        [~, sort_order] = sort(clusterTable.channel_depth(neuron_idx), 'descend');
        sort_idx = neuron_idx(sort_order);
    case 'rate'
        [~, sort_order] = sort(clusterTable.avgRate_Hz(neuron_idx), 'descend');
        sort_idx = neuron_idx(sort_order);
    case 'id'
        [~, sort_order] = sort(clusterTable.ID(neuron_idx));
        sort_idx = neuron_idx(sort_order);
    case 'none'
        % Keep original order
end

%% Create figure
fig = figure('Name', 'Raster Plot - All Neurons', 'Color', 'w', ...
    'Position', [100, 100, 1200, 800]);

hold on;

%% Plot spikes
y_offset = 0;
y_ticks = [];
y_labels = {};

for i = 1:n_plot
    n = sort_idx(i);
    
    % Collect all spikes for this neuron across valid trials
    all_spikes_neuron = [];
    
    for t = 1:n_trials
        if trial_valid(t)
            trial_spikes = spikes{n}{t};
            if ~isempty(trial_spikes)
                % Plot spikes at y_offset
                plot(trial_spikes, ones(size(trial_spikes)) * y_offset, ...
                    '.', 'Color', opts.color, 'MarkerSize', opts.marker_size);
            end
            y_offset = y_offset + 1;
        end
    end
    
    % Store tick position (middle of this neuron's trials)
    y_ticks(end+1) = y_offset - sum(trial_valid)/2;
    y_labels{end+1} = sprintf('N%d', clusterTable.ID(n));
    
    % Horizontal line to separate neurons
    if i < n_plot
        plot(time_window, [y_offset, y_offset], 'k-', 'LineWidth', 0.5);
    end
end

%% Add vertical lines
% Run onset (t=0)
plot([0, 0], [0, y_offset], 'r-', 'LineWidth', 2);

% Tone time (mean across trials)
if opts.show_tone
    valid_tone_times = [tone_times{trial_valid}];
    mean_tone_time = mean(valid_tone_times);
    plot([mean_tone_time, mean_tone_time], [0, y_offset], 'b--', 'LineWidth', 1.5);
end

%% Format plot
xlim(time_window);
ylim([0, y_offset]);
xlabel('Time from Run Onset (s)', 'FontSize', 12, 'FontWeight', 'bold');
ylabel('Neuron ID (sorted)', 'FontSize', 12, 'FontWeight', 'bold');

% Set y-axis ticks (sample every Nth neuron to avoid clutter)
tick_interval = max(1, floor(n_plot / 20));
yticks(y_ticks(1:tick_interval:end));
yticklabels(y_labels(1:tick_interval:end));

% Title
title(sprintf('Spike Raster - All Neurons (n=%d) & Trials (n=%d)', ...
    n_plot, sum(trial_valid)), 'FontSize', 14, 'FontWeight', 'bold');

% Legend
if opts.show_tone
    legend({'', '', 'Run Onset', 'Tone (mean)'}, 'Location', 'northeast');
else
    legend({'', 'Run Onset'}, 'Location', 'northeast');
end

grid on;
box on;
hold off;

fprintf('✓ Raster plot (all neurons) created\n');

end
