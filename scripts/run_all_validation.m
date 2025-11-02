% Clear previous variables and close figures
clear variables;
close all;
close hidden all;
% add function path
addpath(genpath('..\functions'));
addpath('D:\biosig\biosig\t200_FileAccess');

% Set the data path
Dir = struct();
Dir.bids_root = fullfile('..', '..', 'BIDS_ECOG_MONKEY', 'BIDS_DATASET');
Dir.eeglab_root = 'X:\toolbox\matlab\eeglab13_5_4b';

figure_root = fullfile('..', 'results');      
% Monkey B (Boss) setup
subject_config = init_subject('Boss');

% Impedance Analysis
result_folder = fullfile(figure_root, 'Figure3b');
perform_impedane_analysis(Dir, subject_config, result_folder);

% Band Power and PSD Analysis
% Rest
result_folder = fullfile(figure_root, 'Figure4b');
perform_bandpower_analysis_rest(Dir, subject_config, result_folder);

% reaching task analysis
result_folder = fullfile(figure_root, 'Figure5b');
perform_bandpower_analysis_reaching(Dir, subject_config, result_folder);

% listening task analysis
result_folder = fullfile(figure_root, 'Figure7b');
perform_bandpower_analysis_listening(Dir, subject_config, result_folder);

% SEP analysis
result_folder = fullfile(figure_root, 'Figure8b');
perform_analysis_sep(Dir, subject_config, result_folder);

% Monkey C (Carol) setup
subject_config = init_subject('Carol');

% Impedance Analysis
result_folder = fullfile(figure_root, 'Figure3a');
perform_impedane_analysis(Dir, subject_config, result_folder);

% Band Power and PSD Analysis
% resting-state
result_folder = fullfile(figure_root, 'Figure4a');
perform_bandpower_analysis_rest(Dir, subject_config, result_folder);

% reaching task analysis
result_folder = fullfile(figure_root, 'Figure5a');
perform_bandpower_analysis_reaching(Dir, subject_config, result_folder);

% pressing task analysis
% result_folder = fullfile('..', 'figures', 'Figure5');
result_folder = fullfile(figure_root, 'Figure6');
perform_bandpower_analysis_motor(Dir, subject_config, result_folder);
perform_correlation_motor(Dir, subject_config, result_folder);

% listening task analysis
result_folder = fullfile(figure_root, 'Figure7a');
perform_bandpower_analysis_listening(Dir, subject_config, result_folder);

% SEP analysis
result_folder = fullfile(figure_root, 'Figure8a');
perform_analysis_sep(Dir, subject_config, result_folder);

% table of missing data 
compute_missing_stats(Dir.bids_root)