function aligned_data = align_spikes_to_run_onset(spikeTimes, clusterTable, tone_Rise_ts, t_ds, belt_env, time_before, time_after)
% ALIGN_SPIKES_TO_RUN_ONSET - Align spikes to first run onset after each tone
%
% Syntax:
%   aligned_data = align_spikes_to_run_onset(spikeTimes, clusterTable, tone_Rise_ts, t_ds, belt_env, time_before, time_after)
%
% Inputs:
%   spikeTimes    - Cell array {N,1} where each cell contains spike times for one neuron
%   clusterTable  - Table with neuron metadata (ID, avgRate_Hz, channel_ID, channel_depth)
%   tone_Rise_ts  - Vector of tone event times (seconds)
%   t_ds          - Time vector for belt speed (seconds)
%   belt_env      - Belt speed envelope (cm/s)
%   time_before   - Time window before run onset (negative, e.g., -1.5)
%   time_after    - Time window after run onset (positive, e.g., 1.5)
%
% Output:
%   aligned_data  - Structure containing:
%       .spikes_aligned{neuron}{trial}  - Spike times relative to run onset (t=0)
%       .tone_times_rel{trial}          - Tone time relative to run onset
%       .run_onset_times{trial}         - Run onset time (absolute, for reference)
%       .trial_valid(trial)             - Boolean, true if trial has valid run onset
%       .time_window                    - [time_before, time_after]
%       .n_neurons                      - Number of neurons
%       .n_trials                       - Number of trials
%       .clusterTable                   - Original cluster metadata
%       .latency_tone_to_run(trial)     - Latency from tone to run onset (s)
%
% Example:
%   aligned_data = align_spikes_to_run_onset(spikeTimes, clusterTable, tone_Rise_ts, t_ds, belt_env, -1.5, 1.5);

fprintf('=== Aligning Spikes to Run Onset ===\n');

%% Parameters for robust movement detection
speed_thresh = 2;           % cm/s threshold
min_duration = 0.2;         % minimum sustained movement (s)
fs_speed = 1 / mean(diff(t_ds));  % sampling rate
min_samples = round(min_duration * fs_speed);

%% Detect sustained movement onsets
above_thresh = belt_env >= speed_thresh;
se = strel('line', min_samples, 0);
movement_regions = imclose(above_thresh, se);
movement_diff = diff([0; movement_regions(:)]);
movement_onsets_idx = find(movement_diff == 1);

% Verify sustained movement
valid_onsets = false(size(movement_onsets_idx));
for i = 1:length(movement_onsets_idx)
    idx = movement_onsets_idx(i);
    end_idx = min(idx + min_samples - 1, length(belt_env));
    if mean(belt_env(idx:end_idx) >= speed_thresh) > 0.8
        valid_onsets(i) = true;
    end
end

movement_onsets_idx = movement_onsets_idx(valid_onsets);
movement_onset_times = t_ds(movement_onsets_idx);

%% Find first run onset after each tone
n_trials = length(tone_Rise_ts);
n_neurons = length(spikeTimes);

first_run_onset = zeros(n_trials, 1);
run_onset_latency = zeros(n_trials, 1);

for i = 1:n_trials
    tone_time = tone_Rise_ts(i);
    valid_onsets = movement_onset_times(movement_onset_times > tone_time);
    
    if ~isempty(valid_onsets)
        first_run_onset(i) = valid_onsets(1);
        run_onset_latency(i) = valid_onsets(1) - tone_time;
    else
        first_run_onset(i) = NaN;
        run_onset_latency(i) = NaN;
    end
end

% Identify valid trials
trial_valid = ~isnan(first_run_onset);
n_valid = sum(trial_valid);

fprintf('Valid trials: %d / %d (%.1f%%)\n', n_valid, n_trials, 100*n_valid/n_trials);
fprintf('Mean tone→run latency: %.3f ± %.3f s\n', ...
    mean(run_onset_latency(trial_valid)), std(run_onset_latency(trial_valid)));

%% Align spikes for each neuron and trial
spikes_aligned = cell(n_neurons, 1);
tone_times_rel = cell(n_trials, 1);
run_onset_times = cell(n_trials, 1);

fprintf('Aligning spikes for %d neurons across %d trials...\n', n_neurons, n_valid);

for n = 1:n_neurons
    spikes_aligned{n} = cell(n_trials, 1);
    
    for t = 1:n_trials
        if trial_valid(t)
            % Get run onset time for this trial (t=0 reference)
            t_run = first_run_onset(t);
            
            % Get all spikes for this neuron
            all_spikes = spikeTimes{n};
            
            % Find spikes within time window relative to run onset
            rel_spikes = all_spikes - t_run;  % relative to run onset
            in_window = (rel_spikes >= time_before) & (rel_spikes <= time_after);
            
            % Store aligned spikes
            spikes_aligned{n}{t} = rel_spikes(in_window);
            
            % Store tone time relative to run onset (for plotting)
            if t == 1 || isempty(tone_times_rel{t})
                tone_times_rel{t} = tone_Rise_ts(t) - t_run;
            end
            
            % Store absolute run onset time (for reference)
            if t == 1 || isempty(run_onset_times{t})
                run_onset_times{t} = t_run;
            end
        else
            spikes_aligned{n}{t} = [];
            tone_times_rel{t} = NaN;
            run_onset_times{t} = NaN;
        end
    end
    
    % Progress indicator
    if mod(n, 50) == 0
        fprintf('  Processed %d/%d neurons\n', n, n_neurons);
    end
end

%% Package output structure
aligned_data = struct();
aligned_data.spikes_aligned = spikes_aligned;
aligned_data.tone_times_rel = tone_times_rel;
aligned_data.run_onset_times = run_onset_times;
aligned_data.trial_valid = trial_valid;
aligned_data.time_window = [time_before, time_after];
aligned_data.n_neurons = n_neurons;
aligned_data.n_trials = n_trials;
aligned_data.n_valid_trials = n_valid;
aligned_data.clusterTable = clusterTable;
aligned_data.latency_tone_to_run = run_onset_latency;

fprintf('✓ Alignment complete!\n');
fprintf('  Total spikes aligned: ');

% Count total spikes
total_spikes = 0;
for n = 1:n_neurons
    for t = 1:n_trials
        if trial_valid(t)
            total_spikes = total_spikes + length(spikes_aligned{n}{t});
        end
    end
end
fprintf('%d\n', total_spikes);
fprintf('\n');

end
