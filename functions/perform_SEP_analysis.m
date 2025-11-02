function perform_SEP_analysis(Dir, subject_config, result_folder)
if ~isfolder(result_folder)
    mkdir(result_folder);
end
task_type = 'SEP';
data_fn = fullfile(result_folder, ['SEP_results_', subject_config.folderName, '.mat']);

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
    addpath(fullfile(Dir.eeglab_root,'functions/timefreqfunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/sigprocfunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/adminfunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/guifunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/popfunc'));
    
    % Set preprocessing parameters
    convert_params_list = {};
    convert_params_list{end+1} = [];
    convert_params_list{end}.method = 'sigproc_preprocess_referencing';

    % Get task dates and file names
    [task_date, plot_files, condition_names] = read_task_file_list('../sep_config.json', subject_config.folderName, task_type);
    % Get all valid dates and file lists
    date_file_list = get_bids_date_file_list(Dir.bids_root, subject_config, {task_type});   % Get task data
    
    % Initialize processed_data structure
    processed_data = date_file_list;
    processed_data.date = task_date;
    processed_data.condition_names = {'Left', 'Right'};
    processed_data.channel_names = []; % To be set after processing
    processed_data.plot_z_signals = cell(length(date_file_list.date), length(condition_namesprocessed_data.condition_names));
    processed_data.plot_tfm = cell(size(processed_data.plot_z_signals));  
    % Loop over dates and conditions
     for i_date = 1:length(processed_data)
        file_list = processed_data(i_date).file_paths;
        for i_cond = 1:length(condition_names)
            data_accum = [];
            % Get file list for current date and condition
            file_list = plot_files{i_cond}{i_date};

            % Loop through sessions
            for i_ses = 1:length(file_list)
                dataFileName = file_list{i_ses};
                
                % Construct file paths
                bin_fp = fullfile(Dir.data_cortec, subject_config.folderName, current_date, [dataFileName, '.bin']);
                events_fp = fullfile(Dir.events, subject_config.folderName, current_date, [dataFileName, '_events.tsv']);
                
                % Load and process data
                % Load data with reference correction (important to ensure correct referencing before further processing)
                data_st = load_data_with_reference_correction(bin_fp);
            
                % Remap channels after reference correction
                data_st = remap_channels(data_st, subject_config);
                
                % Read events
                event_st = readEvents(events_fp, data_st.sampling_rate);
                
                % Filter out channels based on broken channels and reference channels
                convert_params_list{end}.channel_names = filter_channels(data_st.channel_names, {'CH'}, subject_config.BrokenChannels, subject_config.ReferenceChannels);
            
                % Preprocess data
                data_ave_st = preprocess_data(data_st, event_st, window_size, convert_params_list);
                
                % Normalize data
                [data_ave_z_st, ~] = normalize_data(data_ave_st, window_size, task_type);
                
                % Accumulate signals
                data_accum = cat(3, data_accum, data_ave_z_st.signals);
                
                % Perform time-frequency analysis
                [plot_data_tfm, ~] = sigproc_calculate_timef(data_ave_st, timef_params);
            end
            % Store accumulated signals
            processed_data.plot_z_signals{i_date, i_cond} = mean(data_accum, 3);
            processed_data.plot_tfm{i_date, i_cond} = plot_data_tfm.ersp;
            % Store channel names
            if isempty(processed_data.channel_names) && ~isempty(data_accum)
                processed_data.channel_names = data_ave_z_st.channel_names;
                processed_data.timef_info = plot_data_tfm;
            end
        end
     end
     save(data_fn, 'processed_data');
end

% Visualize band power Change
create_SEP_plot(processed_data, result_folder, timef_params, subject_config);
end