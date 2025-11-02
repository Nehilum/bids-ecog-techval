function perform_analysis_sep(Dir, subject_config, result_folder)
if ~isfolder(result_folder)
    mkdir(result_folder);
end
task_type = 'sep';
conditions = {'Left', 'Right'};

data_fn = fullfile(result_folder, [task_type, '_', subject_config.folderName, '.mat']);
% set parameter for time frequency analysis
window_size = 100;
timef_params = [];
timef_params.trial_average      = true; % (option) calculate trial-averaged ersp
timef_params.channel_average    = false; % (option) calculate chanel-averagd ersp
timef_params.time_range         = [-1 1] * window_size; % (option) time range of the data (ms). If not specified, time of the first sample will be set to zero. ([t_min t_max])
timef_params.freqs              = [0 300]; % frequency limits. (default [minfreq 50])
timef_params.baseline           = [-30 -1]; % Spectral baseline end-time (in ms). A [min max] range may also be entered. (default: No baseline)
timef_params.plotersp = 'off';
timef_params.plotitc = 'off';

if isfile(data_fn)
    load(data_fn, 'processed_data');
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
    
    crop_params = [];
    crop_params.mode           = 'event_duration';
    crop_params.event_duration = window_size*2;
    % Get all valid dates and file lists
    date_file_list = get_bids_date_file_list(Dir.bids_root, subject_config, {task_type});   % Get task data
    
    % Initialize power_results structure
    % power_results stores all the relevant data for power analysis, including date, file paths, PSD, and band power
    processed_data = struct();
    processed_data.date = {date_file_list.date};
    processed_data.condition_names = conditions;
    processed_data.channel_names = []; % To be set after processing
    processed_data.plot_z_signals = cell(length(date_file_list), length(conditions));
    processed_data.plot_tfm = cell(length(date_file_list), length(conditions));  
    
    delete_indices = [];  % Store indices of invalid entries
    % Iterate over each date and process corresponding files
    for i_date = 1:length(date_file_list)
        file_list = date_file_list(i_date).file_paths;
        % Initialize variables to collect data
        data_signals_tmp = [];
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
            catch ME
                fprintf(logFileID, '%s, %s - Events reading Error or Data Cropping Error:\n %s\n', edf_file_path, ME.message);
                continue;
            end
            % Collect data signals: samples * channels * trials
            data_signals_tmp = cat(3, data_signals_tmp, data_crop_st.signals);
            % Collect event names
            events_names_tmp = cat(1, events_names_tmp, event_st.name);
        end
        if ~isempty(data_signals_tmp) && numel(unique(events_names_tmp)) == 2
            data_st_tfa = data_crop_st;
            % Perform time-frequency analysis
            for i_cond = 1:length(conditions)
                condition_str = conditions{i_cond};  % 'left' or 'right'
                idx = strcmp(events_names_tmp, condition_str);
                
                data_st_tfa.signals = data_signals_tmp(:, :, idx);
                
                % Normalize data
                [data_ave_z_st, ~] = normalize_data(data_st_tfa, window_size, task_type);

                % Perform time-frequency analysis
                [plot_data_tfm, ~] = sigproc_calculate_timef(data_ave_z_st, timef_params);
                % Store accumulated signals
                processed_data.plot_z_signals{i_date, i_cond} = mean(data_ave_z_st.signals, 3);
                processed_data.plot_tfm{i_date, i_cond} = plot_data_tfm.ersp;
                % Store channel names
                if isempty(processed_data.channel_names) && ~isempty(data_ave_z_st.signals)
                    processed_data.channel_names = data_ave_z_st.channel_names;
                    processed_data.timef_info = plot_data_tfm;
                end
            end
        else
            % Mark the invalid date entry for deletion
            delete_indices = [delete_indices, i_date];
        end
    end
    processed_data.date(delete_indices) = [];
    processed_data.plot_z_signals(delete_indices,:) = [];
    processed_data.plot_tfm(delete_indices,:) = [];  
    save(data_fn, 'processed_data');
end

% Visualize band power Change
create_plot_sep(processed_data, result_folder, timef_params, subject_config);
end