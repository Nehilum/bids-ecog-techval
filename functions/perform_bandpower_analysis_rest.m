function perform_bandpower_analysis_rest(Dir, subject_config, result_folder)
if ~isfolder(result_folder)
    mkdir(result_folder);
end

task_type = {'rest'};
data_fn = fullfile(result_folder, ['power_results_', subject_config.bidsID, '.mat']);
% Set band frequencies and names
bands = struct('name', {'\theta', '\alpha', '\beta', 'l\gamma', 'h\gamma'}, ...
    'frequency', {[4 8], [8 13], [13 30], [30 60], [60 150]});

if isfile(data_fn)
    load(data_fn, 'power_results');
else
    % Set cropping parameters in a single line to reduce redundancy
    crop_params = struct('mode', 'event_duration', 'event_duration', 100000);
    
    % Set preprocessing parameters
    % Common averaging reference
    convert_params_list = {struct('method', 'sigproc_preprocess_referencing')};
    
    % Get all valid dates and file lists
    date_file_list = get_bids_date_file_list(Dir.bids_root, subject_config, task_type);   % Get task data
    
    % Initialize power_results structure
    % power_results stores all the relevant data for power analysis, including date, file paths, PSD, and band power
    power_results = date_file_list;
    % Step 3: Add an empty 'power' field to store the calculation results
    [power_results.power] = deal(struct('pxx', [], 'band_power', [], 'f', []));
    
    % Iterate over each date and process corresponding files
    % Use a single loop to handle the processing logic
    delete_indices = [];  % Store indices of invalid entries
    for i_date = 1:length(power_results)
        current_date = power_results(i_date).date;
        file_list = power_results(i_date).file_paths;
        % Temporary list to store valid files and data (for other task types)
        valid_files = {};
        
        % Step 1: load data
        % Process and merge signals for the current date
        for i_file = 1:length(file_list)
            edf_file_path = file_list{i_file}.data;
            % Load data
            data_st = read_edf_as_struct(edf_file_path);
            if length(data_st.sample_index) < 150000
                warning('File does not have enough samples: %s', file_list{i_file}.data);
                continue;  % Skip invalid files
            end
            % Remap channels after reference correction
            data_st = remap_channels(data_st, subject_config);
            % Filter out channels based on broken channels and reference channels
            convert_params_list{end}.channel_names = filter_channels(data_st.channel_names, {'CH'}, subject_config.BrokenChannels, subject_config.ReferenceChannels);
            
            % Load and process the event file
            % Event file is used to identify task-related events and ensure we are analyzing the correct segments
            events_fp = file_list{i_file}.events;
            event_st = read_events_by_task_type(events_fp, task_type, data_st);
            % preprocess data signals
            [data_st, convert_params_list] = sigproc_process_run(data_st, convert_params_list);
            % Set cropping time point and crop data based on event indices
            crop_params.event_indices = event_st.indices;
            % Crop data
            data_crop_st = sigproc_perform_cropping(data_st, crop_params);
            
            % For rest task, stop after finding one valid session to avoid redundancy
            valid_files = {file_list{i_file}};  % 直接保存该文件为有效文件
            break;  % 找到一个符合条件的 session 后即可停止
        end
        
        if ~ (isempty(valid_files) || strcmp(current_date, '20230929'))
            power_results(i_date).file_paths = valid_files;
            power_results(i_date).channel_names = convert_params_list{end}.channel_names;
            
            % Step 2: Calculate the PSD using Welch's method
            [pxx, f] = calculate_psd(data_crop_st.signals, data_st.sampling_rate);
            
            % Step 3: Calculate the band power for specific frequency ranges
            %         band_power_welch = calculate_band_power(pxx, f, bandFrequencies);
            band_power_welch = calculate_band_power(pxx, f, {bands.frequency});
            
            % Step 4: Store the PSD and band power into the power structure
            power_results(i_date).power.pxx = pxx;
            power_results(i_date).power.f = f;
            power_results(i_date).power.band_power = band_power_welch;
        else
            % Mark the invalid date entry for deletion
            delete_indices = [delete_indices, i_date];
        end
    end
    % Delete invalid date entries
    power_results(delete_indices) = [];
    
    % Save power results
    save(data_fn, 'power_results');
end
% Visualize band power Change
create_band_power_plot_rest(power_results, subject_config, result_folder, bands);
end