function perform_bandpower_analysis_listening(Dir, subject_config, result_folder)
if ~isfolder(result_folder)
    mkdir(result_folder);
end
task_type = 'listening';
data_fn = fullfile(result_folder, ['power_results_', subject_config.folderName, '.mat']);
% Set band frequencies and names in a structured manner
% Combine band frequencies and names for better clarity and consistency
bands = struct('name', {'\theta', '\alpha', '\beta', 'l\gamma', 'h\gamma'}, ...
    'frequency', {[4 8], [8 13], [13 30], [30 60], [60 150]});

if isfile(data_fn)
    load(data_fn, 'power_results');
    load(fullfile(result_folder, ['data_signals_', subject_config.folderName, '.mat']), 'data_signals');
else
    % Open a log file to record error messages
    logFileName = fullfile('../log', sprintf('%s_%s.txt', mfilename, datestr(now, 'yyyymmddHHMM')));
    logFileID = fopen(logFileName, 'a');
    addpath(fullfile(Dir.eeglab_root,'functions/timefreqfunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/sigprocfunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/adminfunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/guifunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/popfunc'));
    % Set preprocessing parameters
    % Common averaging reference
    convert_params_list = {struct('method', 'sigproc_preprocess_referencing')};
    
    window_size = 2000;
    task_range = [0, 1999];
    
    % set parameter for time frequency analysis
    timef_params = [];
    timef_params.trial_average      = true; % (option) calculate trial-averaged ersp
    timef_params.channel_average    = false; % (option) calculate chanel-averagd ersp
    timef_params.time_range         = [-1 1] * window_size; % (option) time range of the data (ms). If not specified, time of the first sample will be set to zero. ([t_min t_max])
    % c.f. epochlim of newtimef functio
    % timef_params.cycles             (option) method for time-frequency decomposition (default: 0)
    %                          c.f. cycles of newtimef function
    %     (Other fields are directly passed to newtimef function. Recommended fields are shown below)
    timef_params.freqs              = [0 300]; % frequency limits. (default [minfreq 50])
    timef_params.baseline           = [-501 -1]; % Spectral baseline end-time (in ms). A [min max] range may also be entered. (default: No baseline)
    % timef_params.winsize            If cycles==0: data subwindow length (fastest, 2^n<frames);
    
    %% Setting parameters for FFT
    feat_params = [];
    feat_params.window_fcn  = 'hamming';
    feat_params.unit        = 'asd';	% amplitude spectrum density
    feat_params.freq_sel    = 'exact';
    feat_params.cutoff_freq = [0 0];
    
    % Set common parameters for event-based cropping.
    crop_params = [];
    crop_params.mode           = 'event_duration';
    crop_scp_params = crop_params;
    crop_base_params = crop_params;
    
    crop_params.event_duration = window_size*2;
    crop_scp_params.event_duration = 2000;
    crop_base_params.event_duration = timef_params.baseline(2) - timef_params.baseline(1);
    
    % Get all valid dates and file lists
    date_file_list = get_bids_date_file_list(Dir.bids_root, subject_config, {task_type});   % Get task data
    
    % Initialize power_results structure
    % power_results stores all the relevant data for power analysis, including date, file paths, PSD, and band power
    power_results = date_file_list;
    % Step 3: Add an empty 'power' field to store the calculation results
    [power_results.power] = deal(struct('timef_distribution', [], 'band_power', []));
    
    % data_signals is used to store all raw data
    data_signals = date_file_list;
    [data_signals.data_st] = deal([]);
    
    % Iterate over each date and process corresponding files
    % Use a single loop to handle the processing logic
    delete_indices = [];  % Store indices of invalid entries
    for i_date = 1:length(power_results)
        file_list = power_results(i_date).file_paths;
        % Initialize variables to collect data
        data_signals_tmp = [];
        scp_signals_tmp = [];
        base_signals_tmp = [];
        events_names_tmp = [];
        
        % Step 1: load data
        % Process and merge signals for the current date
        for i_file = 1:length(file_list)
            edf_file_path = file_list{i_file}.data;
            % Load data
            data_st = read_edf_as_struct(edf_file_path);
            
            % Remap channels after reference correction
            data_st = remap_channels(data_st, subject_config);
            % Filter out channels based on broken channels and reference channels
            convert_params_list{end}.channel_names = filter_channels(data_st.channel_names, {'CH'}, subject_config.BrokenChannels, subject_config.ReferenceChannels);
            
            % preprocess data signals
            [data_st, convert_params_list] = sigproc_process_run(data_st, convert_params_list);
            
            % Load and process the event file
            % Event file is used to identify task-related events and ensure we are analyzing the correct segments
            events_fp = file_list{i_file}.events;
            try
                event_st = read_events_by_task_type(events_fp, task_type, data_st);

                % Use sigproc_perform_cropping to crop data
                crop_params.event_indices = event_st.indices - window_size;
                data_crop_st = sigproc_perform_cropping(data_st, crop_params);
                
                % scp calculation: crop data for task_range
                crop_scp_params.event_indices = event_st.indices + task_range(1);
                scp_crop_st = sigproc_perform_cropping(data_st, crop_scp_params);
                crop_base_params.event_indices = event_st.indices + timef_params.baseline(1);
                base_crop_st = sigproc_perform_cropping(data_st, crop_base_params);
                
            catch ME
                 fprintf(logFileID, '%s, %s - Events reading Error or Data Cropping Error:\n %s\n', bin_fp, ME.message);
                continue;
            end
            % Collect data signals: samples * channels * trials
            data_signals_tmp = cat(3, data_signals_tmp, data_crop_st.signals);
            scp_signals_tmp = cat(3, scp_signals_tmp, scp_crop_st.signals);
            base_signals_tmp = cat(3, base_signals_tmp, base_crop_st.signals);
            % Collect event names
            events_names_tmp = cat(1, events_names_tmp, event_st.name);
        end
        if ~isempty(data_signals_tmp)
            % Perform time-frequency analysis
            data_st_tfa = data_crop_st;
            data_st_tfa.signals = data_signals_tmp;
            
            [ plot_data_tmf, ~ ] = sigproc_calculate_timef( data_st_tfa, timef_params );
            bandpower_newtimef = nan(length(bands), size(data_signals_tmp,2));
            for i_band = 1:length(bands)
                flf = bands(i_band).frequency(1);
                upf = bands(i_band).frequency(2);
                fi = (flf<=plot_data_tmf.freqs) & (plot_data_tmf.freqs<=upf);
                ti = (task_range(1)<=plot_data_tmf.times) & (plot_data_tmf.times<=task_range(2));
                %   Directly average ERSP values in dB across the selected frequencies and times.
                %   This is equivalent to taking the GEOMETRIC mean of power ratios, which
                %   biases results downward relative to the arithmetic mean of power.
%                 band_tmp = tf_result.ersp((flf<=plot_data_tmf.freqs) & (plot_data_tmf.freqs<=upf),(task_range(1)<=plot_data_tmf.times) & (plot_data_tmf.times<=task_range(2)), :);
%                 band_averaged = squeeze(mean(band_tmp,[1 2]));    
                
                % Average LINEAR power ratio over frequency and time (ARITHMETIC mean in linear domain).
                ersp_db = plot_data_tmf.ersp;
                ratio_lin = 10.^(ersp_db/10);
                band_ratio_lin = squeeze(mean(ratio_lin(fi, ti,:), [1 2]));
                band_ratio_db  = 10*log10(band_ratio_lin);
                
                bandpower_newtimef(i_band, :) = band_ratio_db;
            end
            % scp_normalized: task range * channel * trial
            scp_normalized = (scp_signals_tmp - mean(base_signals_tmp, 1))./ std(base_signals_tmp, [], 1);
            data_crop_all = plot_data_tmf;
            data_crop_all.signals = scp_normalized;
            feat_cell_tmp = featwrapper_calculate_band_power(data_crop_all, feat_params);
            feat_normalized = feat_cell_tmp{1};
            bandpower_newtimef(length(bands)+1, :) = mean(feat_normalized, 1);
            
            % Store results into power_results
            power_results(i_date).power.band_power = bandpower_newtimef;
            
            power_results(i_date).power.timef_distribution = plot_data_tmf;
            power_results(i_date).channel_names = data_st_tfa.channel_names;
            
            data_signals(i_date).data_st = mean(data_st_tfa.signals, 3);
        else
            % Mark the invalid date entry for deletion
            delete_indices = [delete_indices, i_date];
        end
    end
    fclose(logFileID);
    % Delete invalid date entries
    power_results(delete_indices) = [];
    data_signals(delete_indices) = [];
    
    power_results_all = power_results;
    
    if isfield(subject_config, 'new_chair_date')
        index_new_chair = find_dates_after({power_results.date}, subject_config.new_chair_date);
        power_results = power_results(index_new_chair);
        data_signals = data_signals(index_new_chair);
    end
    %     baseline_signals = data_signals(36:45);
    % Save power results
    save(fullfile(result_folder, ['power_results_All_', subject_config.folderName, '.mat']), 'power_results_all');
    save(data_fn, 'power_results');
    save(fullfile(result_folder, ['data_signals_', subject_config.folderName, '.mat']), 'data_signals');

%     save(fullfile(result_folder, ['data_signals_35_45_', subject_config.folderName, '.mat']), 'baseline_signals');
end

% Visualize band power Change
create_band_power_plot_listening(power_results, data_signals, subject_config, result_folder, bands);
end