addpath(genpath('C:\Users\thesu\Desktop\Session01\Functions'));
addpath('C:\Users\thesu\Desktop\Session01\Inputs');

%   ***********************   SPIKE ALIGNMENT TO RUN ONSET   ***********************   %
%   
%   This script aligns neural spikes to the first run onset following each tone event.
%   It creates aligned data structures and provides 4 visualization options.
%
%   Quick Commands:
%   ---------------
%   aligned_data = align_spikes_to_run_onset(spikeTimes, clusterTable, tone_Rise_ts, t_ds, belt_env, -1.5, 1.5);
%   plot_aligned_raster_all(aligned_data);                    % All neurons, all trials
%   plot_aligned_raster_single(aligned_data, 42);             % Single neuron #42
%   plot_aligned_psth(aligned_data);                          % PSTH average
%   plot_aligned_heatmap(aligned_data);                       % Heatmap
%
%   *******************************************************************************   %

%   ***************   Load Spikes from PixelCluster   ***************   %

load("pixelCluster_imec0.mat");
data = pixelCluster_imec0;

%   ***   Extract cluster info   ***  %
CI   =  data.clusterInfo;
CN   =  data.clusterNum;
N    =  numel(CI); % cluster number

%   ***   Storage   ***  %
spikeTimes = cell(N,1);
IDs        = zeros(N,1);
avgRate    = zeros(N,1);
chanID     = zeros(N,1);
chanDepth  = zeros(N,1);

%   ***   Loop to fill   ***  %
for i = 1:N
    c = CI{i};                                 % c = this cluster
    spikeTimes{i} = c.spkTs;                   % Spike Times
    IDs(i)        = c.ID;                      % Cluster ID
    avgRate(i)    = c.avgRate;                 % average HZ
    chanID(i)     = c.channel.channel_ID;      % channel
    chanDepth(i)  = c.channel.channel_depth;   % depth
end

%   ***   Build Cluster Table   ***  %
clusterTable = table(IDs, avgRate, chanID, chanDepth, ...
    'VariableNames', {'ID', 'avgRate_Hz', 'channel_ID', 'channel_depth'});

format shortG  % avoid errors

%   ***************   Load Belt Speed Data   ***************   %

speedFile = 'C:\Users\thesu\Desktop\Selena\MitoPark_COH21\5715314\D17\14_DLS_2_g0\Processed\belt_speed.mat';
load(speedFile, 'belt_speed');

t_ds     = belt_speed.t_ds;
belt_env = belt_speed.belt_env;
fs_speed = belt_speed.fs;

%   ***************   Load Tone Events from NIDQ   ***************   %

%   ***   Parameters   ***  %   
toneCh = 5;           % tone channel
toneThres = 1;        % tone threshold
tone_gap_min = 0.5;   % min gap between events (s)

%   ***   Load NIDQ Data   ***  %   
nidq_fileFolder = 'C:\Users\thesu\Desktop\Selena\MitoPark_COH21\5715314\D17\14_DLS_2_g0';
nidqFile = dir(fullfile(nidq_fileFolder, '*.nidq.bin'));
metaFile = dir(fullfile(nidq_fileFolder, '*.nidq.meta'));
nidqFileName = nidqFile.name;
metaFileName = metaFile.name;
meta_nidq = ReadMeta(metaFileName, nidq_fileFolder);

%   ***   Read entire bin file   ***  %
samp0 = 0;
nSamp = str2double(meta_nidq.fileSizeBytes) / (2 * str2double(meta_nidq.nSavedChans));
dataArray = ReadBin(samp0, nSamp, meta_nidq, nidqFileName, nidq_fileFolder);

%   ***   Extract and filter Tone signal   ***  %   
syncFile = fullfile(nidq_fileFolder, 'Processed', 'syncTime.mat');
sync_ts = load(syncFile);
nidq_ts = sync_ts.Nrp.nidq_Ts;
nidq_fs = sync_ts.Nrp.nidq_Fs;
analogData = GainCorrectNI(dataArray, 1:9, meta_nidq); 
tone_sig = analogData(toneCh, :); 

%   ***   Highpass filter to remove baseline   ***  %   
hpFilt = designfilt('highpassiir', 'FilterOrder', 8, ... 
    'HalfPowerFrequency', 0.1, 'SampleRate', nidq_fs); 
tone_sig = filtfilt(hpFilt, tone_sig); 

%   ***   Detect Tone Events   ***  %   
tone_filtered = tone_sig > toneThres; 
toneDiff = diff(tone_filtered); 
toneInd = find(toneDiff > 0) + 1; 
tone_Rise_ts = nidq_ts(toneInd); 

%   ***   Filter out events too close together   ***  %  
valid_idx = [true, diff(tone_Rise_ts) > tone_gap_min]; 
tone_Rise_ts = tone_Rise_ts(valid_idx);

fprintf('=== Data Loaded Successfully ===\n');
fprintf('Neurons: %d\n', N);
fprintf('Tones: %d\n', length(tone_Rise_ts));
fprintf('Recording duration: %.2f min\n', (max(t_ds)-min(t_ds))/60);
fprintf('\n');

%   ***************   DETECT RUN ONSET (ROBUST METHOD)   ***************   %

%   ***   Parameters for movement detection   ***  %
speed_thresh = 2;           % cm/s threshold for movement
min_duration = 0.2;         % minimum sustained movement duration (seconds)
min_samples = round(min_duration * fs_speed);  % convert to samples

%   ***   Detect sustained movement periods   ***  %
% First, find all samples above threshold
above_thresh = belt_env >= speed_thresh;

% Use morphological closing to fill small gaps
se = strel('line', min_samples, 0);
movement_regions = imclose(above_thresh, se);

% Find transitions: immobile (0) -> moving (1)
movement_diff = diff([0; movement_regions(:)]);
movement_onsets_idx = find(movement_diff == 1);

% Verify each onset has sustained movement
valid_onsets = false(size(movement_onsets_idx));
for i = 1:length(movement_onsets_idx)
    idx = movement_onsets_idx(i);
    % Check if movement is sustained for min_duration
    end_idx = min(idx + min_samples - 1, length(belt_env));
    if mean(belt_env(idx:end_idx) >= speed_thresh) > 0.8  % 80% above threshold
        valid_onsets(i) = true;
    end
end

movement_onsets_idx = movement_onsets_idx(valid_onsets);
movement_onset_times = t_ds(movement_onsets_idx);

fprintf('=== Movement Detection ===\n');
fprintf('Total sustained movement onsets detected: %d\n', length(movement_onset_times));
fprintf('Threshold: %.1f cm/s, Min duration: %.2f s\n', speed_thresh, min_duration);
fprintf('\n');

%   ***************   ALIGN RUN ONSET TO EACH TONE   ***************   %

first_run_onset = zeros(size(tone_Rise_ts));
run_onset_latency = zeros(size(tone_Rise_ts));  % latency from tone to run

for i = 1:length(tone_Rise_ts)
    tone_time = tone_Rise_ts(i);
    
    % Find first movement onset after this tone
    valid_onsets = movement_onset_times(movement_onset_times > tone_time);
    
    if ~isempty(valid_onsets)
        first_run_onset(i) = valid_onsets(1);
        run_onset_latency(i) = valid_onsets(1) - tone_time;
    else
        first_run_onset(i) = NaN;
        run_onset_latency(i) = NaN;
    end
end

% Remove trials with no run onset detected
valid_trials = ~isnan(first_run_onset);
n_valid = sum(valid_trials);
n_invalid = sum(~valid_trials);

fprintf('=== Trial Validation ===\n');
fprintf('Valid trials (with run onset): %d / %d (%.1f%%)\n', ...
    n_valid, length(tone_Rise_ts), 100*n_valid/length(tone_Rise_ts));
fprintf('Excluded trials (no run onset): %d\n', n_invalid);
fprintf('Mean latency tone→run: %.3f ± %.3f s\n', ...
    mean(run_onset_latency(valid_trials)), std(run_onset_latency(valid_trials)));
fprintf('\n');

%   ***************   READY FOR ALIGNMENT   ***************   %

fprintf('=== Ready to Align Spikes ===\n');
fprintf('Use: aligned_data = align_spikes_to_run_onset(spikeTimes, clusterTable, tone_Rise_ts, t_ds, belt_env, -1.5, 1.5);\n');
fprintf('\nVisualization commands:\n');
fprintf('  plot_aligned_raster_all(aligned_data);         %% All neurons\n');
fprintf('  plot_aligned_raster_single(aligned_data, 42);  %% Single neuron\n');
fprintf('  plot_aligned_psth(aligned_data);               %% PSTH\n');
fprintf('  plot_aligned_heatmap(aligned_data);            %% Heatmap\n');
