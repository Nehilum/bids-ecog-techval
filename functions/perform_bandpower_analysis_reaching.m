function perform_bandpower_analysis_reaching(Dir, subject_config, result_folder)
% 按“reaching”任务对 EEG 进行频带功率与SCP特征分析，输出每日/左右手/通道的指标，并绘图。
%
% 输入：
%   Dir: 结构体，包含 bids_root, eeglab_root 等路径
%   subject_config: 受试者配置（folderName, BrokenChannels, ReferenceChannels, new_chair_date 可选）
%   result_folder: 结果输出目录
% 输出：
%   power_results_All_<subject>.mat  % 全部日期
%   data_signals_<subject>.mat       % 逐日、逐条件的试次均值原始信号

if ~isfolder(result_folder)
    mkdir(result_folder);
end
task_type = 'reaching';
conditions = {'left', 'right'};

data_fn = fullfile(result_folder, [task_type, '_', subject_config.folderName, '.mat']);
% Set band frequencies and names in a structured manner
% Combine band frequencies and names for better clarity and consistency
bands = struct('name', {'\theta', '\alpha', '\beta', 'l\gamma', 'h\gamma'}, ...
    'frequency', {[4 8], [8 13], [13 30], [30 60], [60 90]});

if isfile(data_fn)
    load(data_fn, 'power_results');
    load(fullfile(result_folder, ['data_signals_', subject_config.folderName, '.mat']), 'data_signals');
else
    % 打开一个日志文件用于记录错误信息
    logDir = fullfile('..','log');
    if ~exist(logDir,'dir'); mkdir(logDir); end
    logFileName = fullfile(logDir, sprintf('%s_%s.txt', mfilename, datestr(now, 'yyyymmddHHMM')));
    logFileID = fopen(logFileName, 'a');
    
    addpath(fullfile(Dir.eeglab_root,'functions/timefreqfunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/sigprocfunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/adminfunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/guifunc'));
    addpath(fullfile(Dir.eeglab_root,'functions/popfunc'));
    % Set preprocessing parameters
    % Common averaging reference
    convert_params_list = {struct('method', 'sigproc_preprocess_referencing')};
    
    window_size = 2000; % 主epoch半窗（样本=毫秒）
    task_range = [-499, 500];
    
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
    timef_params.baseline           = [-1000 -500]; % Spectral baseline end-time (in ms). A [min max] range may also be entered. (default: No baseline)
    % timef_params.winsize            If cycles==0: data subwindow length (fastest, 2^n<frames);
    
    %% Setting parameters for FFT
    feat_params = [];
    feat_params.window_fcn  = 'hamming';
    feat_params.unit        = 'asd';	% amplitude spectrum density
    feat_params.freq_sel    = 'exact';
    feat_params.cutoff_freq = [0 0];
    
    crop_params = [];
    crop_params.mode           = 'event_duration';
    crop_scp_params = crop_params;
    crop_base_params = crop_params;
    
    crop_params.event_duration = window_size*2;
    crop_scp_params.event_duration = 1000;
    crop_base_params.event_duration = timef_params.baseline(2) - timef_params.baseline(1);
    
    % Get all valid dates and file lists
    date_file_list = get_bids_date_file_list(Dir.bids_root, subject_config, {task_type});   % Get task data
    
    % Initialize power_results structure
    % power_results stores all the relevant data for power analysis, including date, file paths, PSD, and band power
    power_results = date_file_list;
    % Step 3: Add an empty 'power' field to store the calculation results
    [power_results.left] = deal(struct('timef_distribution', [], 'band_power', []));
    [power_results.right] = deal(struct('timef_distribution', [], 'band_power', []));
    
    % data_signals用来储存所有的raw data
    data_signals = date_file_list;
    [data_signals.left] = deal([]);
    [data_signals.right] = deal([]);
    
    % Iterate over each date and process corresponding files
    % Use a single loop to handle the processing logic
    delete_indices = [];  % Store indices of invalid entries
    for i_date = 1:length(power_results)
        file_list = power_results(i_date).file_paths;
        % 初始化变量以收集数据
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
                
                % 使用sigproc_perform_cropping剪切数据
                crop_params.event_indices = event_st.indices - window_size;
                data_crop_st = sigproc_perform_cropping(data_st, crop_params);
                
                % scp calculation: crop data task_range
                crop_scp_params.event_indices = event_st.indices + task_range(1);
                scp_crop_st = sigproc_perform_cropping(data_st, crop_scp_params);
                % 基线窗（[-1000,-500] ms，时长500 ms）
                crop_base_params.event_indices = event_st.indices - 1000;
                base_crop_st = sigproc_perform_cropping(data_st, crop_base_params);
                
            catch ME
                fprintf(logFileID, '%s - Events reading Error or Data Cropping Error:\n %s\n', edf_file_path, ME.message);
                continue;
            end
            % 合并到日期级容器（样本×通道×试次）
            data_signals_tmp = cat(3, data_signals_tmp, data_crop_st.signals);
            scp_signals_tmp = cat(3, scp_signals_tmp, scp_crop_st.signals);
            base_signals_tmp = cat(3, base_signals_tmp, base_crop_st.signals);
            events_names_tmp = cat(1, events_names_tmp, event_st.name);
        end
        % ——仅在左右条件都存在时进行计算——
        if ~isempty(data_signals_tmp) && numel(unique(events_names_tmp)) == 2
            data_st_tfa = data_crop_st; % 仅用于携带元信息
            for c = 1:length(conditions)
                condition_str = conditions{c};  % 'left' or 'right'
                idx = strcmp(events_names_tmp, [condition_str, '_hand']);
                
                data_st_tfa.signals = data_signals_tmp(:, :, idx);
                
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
                    %                 band_tmp = plot_data_tmf.ersp((flf<=plot_data_tmf.freqs) & (plot_data_tmf.freqs<=upf),(task_range(1)<=plot_data_tmf.times) & (plot_data_tmf.times<=task_range(2)), :);
                    %                 band_averaged = squeeze(mean(band_tmp,[1 2]));
                    
                    % Average LINEAR power ratio over frequency and time (ARITHMETIC mean in linear domain).
                    ersp_db = plot_data_tmf.ersp;
                    ratio_lin = 10.^(ersp_db/10);
                    band_ratio_lin = squeeze(mean(ratio_lin(fi, ti,:), [1 2]));
                    band_ratio_db  = 10*log10(band_ratio_lin);
                    
                    bandpower_newtimef(i_band, :) = band_ratio_db;
                end
                % 2) 宽频SCP特征（z-score对基线），追加为第6行
                scp_normalized = (scp_signals_tmp - mean(base_signals_tmp, 1))./ std(base_signals_tmp, [], 1);
                data_crop_all = plot_data_tmf;
                data_crop_all.signals = scp_normalized;
                feat_cell_tmp = featwrapper_calculate_band_power(data_crop_all, feat_params);
                feat_normalized = feat_cell_tmp{1};
                bandpower_newtimef(length(bands)+1, :) = mean(feat_normalized, 1);
                
                % 将结果存储到 power_results 中
                power_results(i_date).(condition_str).band_power = bandpower_newtimef;
                
                power_results(i_date).(condition_str).timef_distribution = plot_data_tmf;
                power_results(i_date).channel_names = data_st_tfa.channel_names;
                
                data_signals(i_date).(condition_str) = mean(data_st_tfa.signals, 3);
            end
        else
            % Mark the invalid date entry for deletion
            delete_indices = [delete_indices, i_date];
        end
    end
    fclose(logFileID);
    % Delete invalid date entries
    power_results(delete_indices) = [];
    data_signals(delete_indices) = [];
    % 备份全集
    power_results_all = power_results;
    
    if isfield(subject_config, 'new_chair_date')
        index_new_chair = find_dates_after({power_results.date}, subject_config.new_chair_date);
        power_results = power_results(index_new_chair);
        data_signals = data_signals(index_new_chair);
    end
    % Save power results
    save(fullfile(result_folder, ['power_results_All_', subject_config.folderName, '.mat']), 'power_results_all');
    save(data_fn, 'power_results');
    save(fullfile(result_folder, ['data_signals_', subject_config.folderName, '.mat']), 'data_signals');
end

% Visualize band power Change
create_band_power_plot_reaching(power_results, data_signals, subject_config, result_folder, bands);
end