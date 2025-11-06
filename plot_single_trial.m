function fig = plot_single_trial(aligned_data, trial_num, varargin)
% PLOT_SINGLE_TRIAL - Plot all neurons for a single trial
%
% Syntax:
%   fig = plot_single_trial(aligned_data, trial_num)
%   fig = plot_single_trial(aligned_data, trial_num, 'neuron_subset', 1:50)
%
% Inputs:
%   aligned_data  - Structure from align_spikes_to_run_onset()
%   trial_num     - Trial number to plot (1 to n_trials)
%
% Optional Name-Value Pairs:
%   'neuron_subset'  - Vector of neuron indices (default: all)
%   'sort_by'        - 'depth' (default), 'rate', 'ID', or 'none'
%   'show_tone'      - Boolean, show tone marker (default: true)
%   'color'          - Spike color (default: 'k')
%   'marker_size'    - Spike marker size (default: 3)
%
% Output:
%   fig - Figure handle
%
% Example:
%   plot_single_trial(aligned_data, 5);              % Trial #5
%   plot_single_trial(aligned_data, 10, 'neuron_subset', 1:50);

%% Parse inputs
p = inputParser;
addRequired(p, 'aligned_data', @isstruct);
addRequired(p, 'trial_num', @isnumeric);
addParameter(p, 'neuron_subset', [], @isnumeric);
addParameter(p, 'sort_by', 'depth', @ischar);
addParameter(p, 'show_tone', true, @islogical);
addParameter(p, 'color', 'k', @ischar);
addParameter(p, 'marker_size', 3, @isnumeric);
parse(p, aligned_data, trial_num, varargin{:});

opts = p.Results;

%% Extract data
spikes = aligned_data.spikes_aligned;
n_neurons = aligned_data.n_neurons;
trial_valid = aligned_data.trial_valid;
time_window = aligned_data.time_window;
clusterTable = aligned_data.clusterTable;
tone_times = aligned_data.tone_times_rel;
latencies = aligned_data.latency_tone_to_run;

%% Validate trial
if trial_num < 1 || trial_num > length(trial_valid)
    error('Trial number must be between 1 and %d', length(trial_valid));
end

if ~trial_valid(trial_num)
    warning('Trial #%d is not valid (no run onset detected)', trial_num);
    fprintf('Valid trials: %s\n', mat2str(find(trial_valid)'));
    fig = [];
    return;
end

%% Select neurons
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
fig = figure('Name', sprintf('Single Trial #%d', trial_num), 'Color', 'w', ...
    'Position', [200, 200, 1000, 700]);

hold on;

%% Plot spikes
for i = 1:n_plot
    n = sort_idx(i);
    
    % Get spikes for this neuron in this trial
    trial_spikes = spikes{n}{trial_num};
    
    if ~isempty(trial_spikes)
        plot(trial_spikes, ones(size(trial_spikes)) * i, ...
            '.', 'Color', opts.color, 'MarkerSize', opts.marker_size);
    end
end

%% Add vertical lines
% Run onset (t=0)
plot([0, 0], [0, n_plot+1], 'r-', 'LineWidth', 2);

% Tone marker
if opts.show_tone
    tone_time = tone_times{trial_num};
    if ~isnan(tone_time)
        plot([tone_time, tone_time], [0, n_plot+1], 'b--', 'LineWidth', 1.5);
    end
end

%% Format plot
xlim(time_window);
ylim([0, n_plot+1]);
xlabel('Time from Run Onset (s)', 'FontSize', 12, 'FontWeight', 'bold');
ylabel(sprintf('Neurons (n=%d, sorted by %s)', n_plot, opts.sort_by), ...
    'FontSize', 12, 'FontWeight', 'bold');

% Title with trial info
latency_val = latencies(trial_num);
title_str = sprintf('Trial #%d | Tone→Run latency: %.3f s', trial_num, latency_val);
title(title_str, 'FontSize', 13, 'FontWeight', 'bold');

% Y-axis ticks (sample every Nth neuron)
tick_interval = max(1, floor(n_plot / 20));
ytick_pos = 1:tick_interval:n_plot;
ytick_labels = arrayfun(@(i) sprintf('N%d', clusterTable.ID(sort_idx(i))), ...
    ytick_pos, 'UniformOutput', false);
yticks(ytick_pos);
yticklabels(ytick_labels);

% Legend
if opts.show_tone
    legend({'Spikes', 'Run Onset', 'Tone'}, 'Location', 'northeast');
else
    legend({'Spikes', 'Run Onset'}, 'Location', 'northeast');
end

grid on;
box on;
hold off;

fprintf('✓ Single trial plot created (Trial #%d)\n', trial_num);

end