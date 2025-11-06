%% ═══════════════════════════════════════════════════════════════
%%  SPIKE ALIGNMENT - COMMANDES RAPIDES (CHEAT SHEET)
%% ═══════════════════════════════════════════════════════════════

%% ────────────── SETUP (UNE FOIS) ──────────────
% Copier tous les .m dans: C:\Users\thesu\Desktop\Session01\Functions\

%% ────────────── ALIGNER LES DONNÉES ──────────────
run('main_script_modified.m');  % Charge tout automatiquement

% OU avec fenêtre custom:
aligned_data = align_spikes_to_run_onset(spikeTimes, clusterTable, ...
    tone_Rise_ts, t_ds, belt_env, -1.5, 1.5);

%% ────────────── VISUALISATION STANDARD ──────────────

% 1. RASTER - Tous neurones
plot_aligned_raster_all(aligned_data);

% 2. RASTER - Un neurone (ex: #42)
plot_aligned_raster_single(aligned_data, 42);

% 3. PSTH - Population moyenne
plot_aligned_psth(aligned_data);

% 4. HEATMAP - Neurones × Temps
plot_aligned_heatmap(aligned_data);

%% ────────────── OPTIONS FRÉQUENTES ──────────────

% Raster seulement 50 premiers neurones
plot_aligned_raster_all(aligned_data, 'neuron_subset', 1:50);

% Raster trié par firing rate
plot_aligned_raster_all(aligned_data, 'sort_by', 'rate');

% PSTH normalisé en z-score
plot_aligned_psth(aligned_data, 'normalize', 'zscore');

% PSTH avec bins plus fins (20ms)
plot_aligned_psth(aligned_data, 'bin_size', 0.02);

% Heatmap triée par pic d'activité
plot_aligned_heatmap(aligned_data, 'sort_by', 'peak_time');

% Heatmap sans normalisation
plot_aligned_heatmap(aligned_data, 'normalize', 'none');

%% ────────────── SÉLECTION PAR CRITÈRES ──────────────

% Neurones profonds (>2000 μm)
deep = find(clusterTable.channel_depth >= 2000);
plot_aligned_psth(aligned_data, 'neuron_subset', deep);

% Neurones avec firing rate élevé (>10 Hz)
high_rate = find(clusterTable.avgRate_Hz > 10);
plot_aligned_heatmap(aligned_data, 'neuron_subset', high_rate);

% Neurones dans une région spécifique (1500-2500 μm)
region = find(clusterTable.channel_depth >= 1500 & ...
              clusterTable.channel_depth <= 2500);
plot_aligned_raster_all(aligned_data, 'neuron_subset', region);

%% ────────────── ACCÈS AUX DONNÉES ──────────────

% Spikes du neurone 10, trial 5
spikes = aligned_data.spikes_aligned{10}{5};

% Trials valides
valid_trials = aligned_data.trial_valid;

% Latences tone→run
latencies = aligned_data.latency_tone_to_run(valid_trials);
mean_latency = mean(latencies);

% Métadonnées d'un neurone
neuron_info = aligned_data.clusterTable(42,:);

%% ────────────── ANALYSES COMPARATIVES ──────────────

% Comparer superficiel vs profond
shallow = find(clusterTable.channel_depth < 2000);
deep = find(clusterTable.channel_depth >= 2000);

figure('Position', [100, 100, 1400, 500]);
subplot(1,2,1); plot_aligned_psth(aligned_data, 'neuron_subset', shallow);
subplot(1,2,2); plot_aligned_psth(aligned_data, 'neuron_subset', deep);

%% ────────────── FENÊTRES TEMPORELLES MULTIPLES ──────────────

% Courte fenêtre (-0.5 à +0.5s)
data_short = align_spikes_to_run_onset(spikeTimes, clusterTable, ...
    tone_Rise_ts, t_ds, belt_env, -0.5, 0.5);

% Longue fenêtre (-3 à +3s)
data_long = align_spikes_to_run_onset(spikeTimes, clusterTable, ...
    tone_Rise_ts, t_ds, belt_env, -3, 3);

%% ────────────── PERSONNALISATION AVANCÉE ──────────────

% Raster avec couleur bleue et gros points
plot_aligned_raster_all(aligned_data, 'color', 'b', 'marker_size', 2);

% PSTH avec smoothing minimal
plot_aligned_psth(aligned_data, 'smooth_window', 0.01);

% Heatmap avec colormap 'hot'
plot_aligned_heatmap(aligned_data, 'colormap', 'hot');

% Raster d'un neurone sans marqueurs de tone
plot_aligned_raster_single(aligned_data, 42, 'show_tone', false);

%% ────────────── SAUVEGARDER ──────────────

% Sauvegarder aligned_data
save('aligned_data_run_onset.mat', 'aligned_data');

% Sauvegarder une figure
saveas(gcf, 'my_plot.png');
savefig('my_plot.fig');

%% ────────────── STATISTIQUES RAPIDES ──────────────

% Nombre de trials valides
fprintf('Valid trials: %d/%d\n', sum(aligned_data.trial_valid), ...
    aligned_data.n_trials);

% Latence moyenne et std
latencies = aligned_data.latency_tone_to_run(aligned_data.trial_valid);
fprintf('Latency: %.3f ± %.3f s\n', mean(latencies), std(latencies));

% Neurones actifs dans fenêtre
n_active = 0;
for n = 1:aligned_data.n_neurons
    spike_count = 0;
    for t = find(aligned_data.trial_valid)'
        spike_count = spike_count + length(aligned_data.spikes_aligned{n}{t});
    end
    if spike_count > 0
        n_active = n_active + 1;
    end
end
fprintf('Active neurons: %d/%d\n', n_active, aligned_data.n_neurons);

%% ═══════════════════════════════════════════════════════════════
%%  FIN - Pour plus d'infos, voir README.md
%% ═══════════════════════════════════════════════════════════════
