function perform_correlation_motor(Dir, subject_config, result_folder)
if ~isfolder(result_folder)
    mkdir(result_folder);
end
task_type = 'pressing';
% Set band frequencies
flf = 13;
upf = 30;
data_fn = fullfile(result_folder, ['correlation_', num2str(flf), '_', num2str(upf), '_', subject_config.folderName, '.mat']);

% button distance
LEFT_LEN  = 150;  % mm
RIGHT_LEN = 120;  % mm
    
if isfile(data_fn)
    load(data_fn, 'gamma_results');
else
    % 打开一个日志文件用于记录错误信息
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
    
    % set parameter for time frequency analysis
    timef_params = [];
    timef_params.trial_average      = false; % (option) calculate trial-averaged ersp
    timef_params.channel_average    = false; % (option) calculate chanel-averagd ersp
    timef_params.time_range         = [-1 1] * window_size; % (option) time range of the data (ms). If not specified, time of the first sample will be set to zero. ([t_min t_max])
    % c.f. epochlim of newtimef functio
    % timef_params.cycles             (option) method for time-frequency decomposition (default: 0)
    %                          c.f. cycles of newtimef function
    %     (Other fields are directly passed to newtimef function. Recommended fields are shown below)
    timef_params.freqs              = [0 300]; % frequency limits. (default [minfreq 50])
    timef_params.baseline           = [-1000 -500]; % Spectral baseline end-time (in ms). A [min max] range may also be entered. (default: No baseline)
    % timef_params.winsize            If cycles==0: data subwindow length (fastest, 2^n<frames);

    % データをイベントベースで切り出す，共通のパラメータを設定します．
    crop_params = [];
    crop_params.mode           = 'event_duration';
    
    crop_params.event_duration = window_size*2;

    % Get all valid dates and file lists
    date_file_list = get_bids_date_file_list(Dir.bids_root, subject_config, {task_type});   % Get task data
    
    % Initialize power_results structure
    % power_results stores all the relevant data for power analysis, including date, file paths, PSD, and band power
    gamma_results = date_file_list;
  
    index_new_chair = find_dates_after({gamma_results.date}, subject_config.new_chair_date);
    gamma_results = gamma_results(index_new_chair);
    % Iterate over each date and process corresponding files
    delete_indices = [];  % Store indices of invalid entries
    for i_date = 1:length(gamma_results)
        file_list = gamma_results(i_date).file_paths;
        % 初始化变量以收集数据
        data_signals_tmp = [];
        events_names_tmp = [];
        response_time_tmp = [];
        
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

                % 使用sigproc_perform_cropping剪切数据
                crop_params.event_indices = event_st.indices - window_size;
                data_crop_st = sigproc_perform_cropping(data_st, crop_params);

            catch ME
                 fprintf(logFileID, '%s, %s - Events reading Error or Data Cropping Error:\n %s\n', edf_file_path, ME.message);
                continue;
            end
            % 收集数据信号: samples * channels * trials
            data_signals_tmp = cat(3, data_signals_tmp, data_crop_st.signals);
           
            % 收集事件名称
            events_names_tmp = cat(1, events_names_tmp, event_st.name);
            % event_st.response_time: s; response time_tmp: mm
            response_time_tmp =  cat(1, response_time_tmp, event_st.response_time * data_crop_st.sampling_rate);
        end
        if ~isempty(data_signals_tmp)
            
            idxLeft = strcmp(events_names_tmp, 'left_button');
            idxRight = strcmp(events_names_tmp, 'right_button');
            
            N = numel(events_names_tmp);
            len_mm = nan(N,1);
            len_mm(idxLeft)  = LEFT_LEN;
            len_mm(idxRight) = RIGHT_LEN;
            speed_tmp = len_mm ./ response_time_tmp;
            speed_x = log(speed_tmp);
            medx = median(speed_x);
            MADx = median(abs(speed_x - medx));
            modZ = 0.6745 * (speed_x - medx) / MADx;
            is_valid = abs(modZ) < 2.5;
            
            v = speed_tmp(is_valid);
            % Perform time-frequency analysis
            data_st_tfa = data_crop_st;
            data_st_tfa.signals = data_signals_tmp(:,:,is_valid);
            min_response_time_ms = min(response_time_tmp(is_valid));
            [ plot_data_tmf, ~ ] = sigproc_calculate_timef( data_st_tfa, timef_params );
            
            fi = (flf<=plot_data_tmf.freqs) & (plot_data_tmf.freqs<=upf);
            ti = (0 <=plot_data_tmf.times) & (plot_data_tmf.times<=min_response_time_ms);
            
            ersp_db = plot_data_tmf.ersp;
            ratio_lin = 10.^(ersp_db/10);
            gamma_ratio_lin = squeeze(mean(ratio_lin(fi, ti,:,:), [1 2]));
            gamma_ratio_db  = 10*log10(gamma_ratio_lin);
            
            [R_pearson, P_pearson] = corr(gamma_ratio_lin', v, ...
                'Type','Pearson', 'Rows','pairwise');

            gamma_results(i_date).channel_names = data_st_tfa.channel_names;
            gamma_results(i_date).power = gamma_ratio_lin;
            gamma_results(i_date).ersp = gamma_ratio_db;
            gamma_results(i_date).R_pearson = R_pearson;
            gamma_results(i_date).P_pearson = P_pearson;
            gamma_results(i_date).speed = v;
            
%             % gamma_tmp: frequency * time (0-min(response time))* channel * trial
%             gamma_tmp = plot_data_tmf.ersp((flf<=plot_data_tmf.freqs) & (plot_data_tmf.freqs<=upf),(0 <=plot_data_tmf.times) & (plot_data_tmf.times<=min_response_time_ms), :, :);
%             % gamma_newtimef: channel * trial
%             gamma_newtimef = squeeze(mean(gamma_tmp,[1 2]));
        else
            % Mark the invalid date entry for deletion
            delete_indices = [delete_indices, i_date];
        end
    end
    fclose(logFileID);
    % Delete invalid date entries
    gamma_results(delete_indices) = [];
    
    % Save power results
    save(data_fn, 'gamma_results');
end

% visualization
cell_power = cellfun(@(x) mean(x, 2), {gamma_results.power}, 'UniformOutput', false);
mat_power = cat(2,cell_power{:}); % channel * days
cell_r = {gamma_results.R_pearson};
mat_r = cat(2,cell_r{:});
cell_speed = cellfun(@(x) mean(x), {gamma_results.speed}, 'UniformOutput', false);
mat_speed = cell2mat(cell_speed);

[R_acrossday, P_acrossday] = corr(mat_power', mat_speed', ...
'Type','Spearman', 'Rows','pairwise');

[h, crit_p, q] = bh_fdr(P_acrossday, 0.05, 'pdep');

motor_channel_set = {'CH05', 'CH06', 'CH07', 'CH12', 'CH13', 'CH14'};
[isMotor, ~] = ismember(gamma_results(1).channel_names, motor_channel_set);

figure; plot(mean(mat_r(isMotor,:),1));
figure; plot(mean(mat_power(isMotor,:),1));

figure_config = setup_figure_settings('Scientific Data', 1, [3 7 2 8], 3, 1/2);
figure_config.topo_edge.r = [];
figure_config.topo_edge.k = [5 6 12 13];

figure_config.bar_st.legend_text = 'correlation coefficient';
figure_config.plot_scale = [-0.6 0.6];
plotR = fillMissingChannels(32, gamma_results(1).channel_names, R_acrossday');
plot_topography_map(plotR, result_folder, ['acrossday_r_', num2str(flf), '_', num2str(upf)], figure_config);

figure_config.bar_st.legend_text = '-log10(p)';
plot_p = -log10(P_acrossday);
figure_config.plot_scale = [0 3];
plotP = fillMissingChannels(32, gamma_results(1).channel_names, plot_p');
plot_topography_map(plotP, result_folder, ['acrossday_p', num2str(flf), '_', num2str(upf)], figure_config);
end