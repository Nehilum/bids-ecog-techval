function create_plot_sep(processed_data, result_folder, timef_params, subject_config)
% Create plots from the processed SEP data
subjectName = subject_config.folderName;

figure_config_l = setup_figure_settings('Scientific Data', 1, [11 10], 2, 3/4);
figure_config_s = setup_figure_settings('Scientific Data', 1, [11 10], 3, 1/2);
figure_config_s.axes_left = 0.3;
figure_config_s.axes_width = 0.6;
figure_config_s.axes_height = 0.65;
figure_config_s.axes_bottom = 0.3;
figure_config_l.axes_bottom = 0.25;
figure_config_l.axes_left = 0.2;
figure_config_l.axes_width = 0.7;
figure_config_l.axes_height = 0.7;
% Unpack data
task_date = processed_data.date;
condition_names = processed_data.condition_names;
plot_z_signals = processed_data.plot_z_signals;
plot_tfm = processed_data.plot_tfm;
channel_names = processed_data.channel_names;

% Date
DataDateDT = datetime(task_date, 'InputFormat', 'yyyyMMdd');
OperationDateDT = datetime(subject_config.OperationDay, 'InputFormat', 'yyyyMMdd');

PostOpDays = days(DataDateDT - OperationDateDT);
legend_tmp = days(datetime(task_date, 'InputFormat', 'yyyyMMdd') - OperationDateDT);
    legend_strings = cellfun(@(x) sprintf('%d', x), num2cell(legend_tmp), 'UniformOutput', false);

target_channels = {'CH01', 'CH05', 'CH21', 'CH06', 'CH22', 'CH13', 'CH18'};
% 查找 processed_data.channel_names 中 'CH05', 'CH21', 'CH06', 'CH22' 的索引
[is_found, electrode_plot] = ismember(target_channels, channel_names);
electrode_plot = electrode_plot(is_found); % 仅保留找到的索引

% plot line max (mm)
window_size = size(plot_z_signals{1,1},1)/2;
max_time = struct('Boss', 22, 'Carol', 22); 
map_plot_times = max_time.(subjectName) + window_size +1;

gamma_freq_ind = (60<=processed_data.timef_info.freqs) & (processed_data.timef_info.freqs<=150);
gamma_time_ind = (11<=processed_data.timef_info.times) & (processed_data.timef_info.times<=40);

plot_edge.Boss = {[18], [6]};

plot_edge.Carol = {[21], [1]};

plot_tasks = {[17 18 21 22], [1 2 5 6]};

x_ticks.Boss = [1,5,9];
x_ticks.Carol = [1,6,10];
y_ticks.Boss = {[15], [10]};
% y_ticks.Carol = {[16 17 20 25], [1 2 5]};
y_ticks.Carol = {[20], [1]};
% condition 1: left wrist, right electrodes 
peak_peakch = nan(2, length(PostOpDays)); % to store the ECoG data in the peak amplitude channel
gamma_peakch = nan(2, length(PostOpDays)); 

% Loop over conditions to generate plots
for i_cond = 1:length(condition_names)
    cond_name = condition_names{i_cond};
    data_line_cell = plot_z_signals(:, i_cond);
    data_line = cat(3, data_line_cell{:}); % time *channel * date
    data_line_mean = mean(data_line, 3);
    
    data_tfm_cell = plot_tfm(:, i_cond);
    data_tfm = cat(4, data_tfm_cell{:}); % frequency * time *channel * date
    data_tfm_mean = mean(data_tfm, 4);
    
    % Generate plots for specific electrodes
    for plot_i = electrode_plot
        tfm_tmp = processed_data.timef_info;
        tfm_tmp.ersp = squeeze(data_tfm_mean(:,:, plot_i));
        % Plot time-frequency map
        plot_time_frequency_map(tfm_tmp, timef_params, result_folder, cond_name, processed_data.channel_names{plot_i}, figure_config_s);
        
        % Plot line plot
        plot_line_plot(data_line_mean(:, plot_i), max_time.(subjectName), timef_params, result_folder, cond_name, processed_data.channel_names{plot_i}, figure_config_s);
        
    end
    
    % plot peak topograph
    figure_config_l.topo_edge.r = plot_edge.(subjectName){i_cond};
    figure_config_s.topo_edge.r = plot_edge.(subjectName){i_cond};
    figure_config_l.topo_edge.k = plot_tasks{i_cond};
    figure_config_s.topo_edge.k = plot_tasks{i_cond};

    topo_peak = squeeze(data_line(map_plot_times, :, :)); 
    [M, I] = max(topo_peak);
    if numel(unique(I)) ~= 1
       fprintf('peak channel not equal across days, condition %d, %s \n', i_cond, subjectName);
       peak_channel = mode(I);
       M = topo_peak(peak_channel, :);
    end
    peak_peakch(i_cond, :) = M;
    
    all_topo_peak = fillMissingChannels(32, channel_names, topo_peak'); % allEEGSignals: date * channels
    
    topo_peak_mean = nanmean(all_topo_peak, 1); % across date
    % all_topo_peak = fillMissingChannels(32, channel_names, topo_peak_mean'); % allEEGSignals: channel * date
    save_fn_root = sprintf('topo_peak_%s', cond_name);
    figure_config_s.bar_st.legend_text = 'z-Score';
    plot_topography_map(topo_peak_mean, result_folder, save_fn_root, figure_config_s);
    
    % plot peak scaling map across days
    fig = figure;
    scale_max = ceil(max(max(topo_peak)));
    imagesc(topo_peak, [-1 1]*scale_max);
    colormap(figure_config_l.colormap);

    y_tick_ind = y_ticks.(subjectName){i_cond};
    yticks(y_tick_ind);
    xticks(x_ticks.(subjectName));
    xticklabels(legend_strings(x_ticks.(subjectName)));
    yticklabels(channel_names(y_tick_ind));

    standardize_figure(fig, figure_config_l, 0.72);
    xlabel('Time [days]')
    box off
    hColorbars = findobj(gcf, 'Type', 'Colorbar');
    hColorbars.Label.String = 'z-score';
    filename = fullfile(result_folder, sprintf('colormap_z_days_%s', cond_name));
    print(fig, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config_l.resolution)]);
    print(fig, '-deps', [filename, '.eps'], ['-r', num2str(figure_config_l.resolution)]);
    close;

    % plot gamma
    % average db
%     gamma_tmp = data_tfm(gamma_freq_ind,gamma_time_ind, :, :);
%     gamma_power = squeeze(mean(gamma_tmp,[1 2]));
    
    % Average LINEAR power ratio over frequency and time (ARITHMETIC mean in linear domain).
    ratio_lin = 10.^(data_tfm/10);
    gamma_ratio_lin = squeeze(mean(ratio_lin(gamma_freq_ind, gamma_time_ind,:, :), [1 2]));
    gamma_power  = 10*log10(gamma_ratio_lin);
    
    [M, I] = max(gamma_power);
    if numel(unique(I)) ~= 1
       fprintf('gamma peak channel not equal across days, condition %d, %s \n', i_cond, subjectName);
       peak_channel = mode(I);
       M = topo_peak(peak_channel, :);
    end
    gamma_peakch(i_cond, :) = M;
    
    all_topo_gamma = fillMissingChannels(32, channel_names, gamma_power'); % allEEGSignals: date * channel

    gamma_mean_date = mean(all_topo_gamma, 1);
    
    % all_topo_gamma = fillMissingChannels(32, channel_names, gamma_mean_date'); % allEEGSignals: date * channel
    figure_config_s.bar_st.legend_text = 'Power [dB]';
    save_fn_root = sprintf('topo_gamma_%s', cond_name);
    plot_topography_map(gamma_mean_date, result_folder, save_fn_root, figure_config_s);

    fig = figure;
    scale_max = ceil(max(max(gamma_power)));
    imagesc(gamma_power, [-1 1]*scale_max);
    colormap(figure_config_l.colormap);
    
    y_tick_ind = y_ticks.(subjectName){i_cond};
    yticks(y_tick_ind);
    xticks(x_ticks.(subjectName));
    xticklabels(legend_strings(x_ticks.(subjectName)));
    yticklabels(channel_names(y_tick_ind));
   
    xlabel('Time [days]')
    box off

    standardize_figure(fig, figure_config_l, 0.72);
    hColorbars = findobj(gcf, 'Type', 'Colorbar');
    hColorbars.Label.String = 'Power [dB]';
    filename = fullfile(result_folder, sprintf('colormap_gamma_days_%s', cond_name));
    print(fig, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config_l.resolution)]);
    print(fig, '-deps', [filename, '.eps'], ['-r', num2str(figure_config_l.resolution)]);
    close;    
end
end


function plot_line_plot(data, max_time, timef_params, result_folder, cond_name, electrode_name, figure_config)
% Create the figure
fig = figure;
hold on;
baseline_y = -4;
plot(timef_params.baseline, [baseline_y, baseline_y], 'LineWidth', 1, 'Color', 'r');

% Plot the data
time_axis = timef_params.time_range(1):timef_params.time_range(2) - 1;
plot_line = data;
plot(time_axis, plot_line, 'k');

set(gca, 'YDir', 'normal');
xlim([timef_params.baseline(1), time_axis(end)]);
ylim([baseline_y, -baseline_y]);
yticks([(baseline_y+0.5), -(baseline_y+0.5)]);
xline(0, 'r');
xticks([0 20 50]);

ymax = max(plot_line);
text(max_time, ymax+0.5, '\leftarrow', 'Color', 'k');

xlabel('Onset (ms)');
ylabel('z-score');
box off;

standardize_figure(fig, figure_config, false);
% 设置 xlabel 的位置
l = xlabel('[ms]');
set(l, 'Position', [100, -4, 0], 'HorizontalAlignment', 'right', 'VerticalAlignment', 'top');

% Save the figure
filename = fullfile(result_folder, sprintf('DateAverage_%s_%s_line', cond_name, electrode_name));
print(fig, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
print(fig, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
close;
end

function plot_time_frequency_map(plot_data_tmf, timef_params, result_folder, cond_name, electrode_name, figure_config)
% Perform time-frequency analysis

% Create the figure
fig = figure;
hold on;
imagesc(plot_data_tmf.times, plot_data_tmf.freqs, plot_data_tmf.ersp(:, :), [-10, 10]);
% imagesc(plot_data_tmf.times, plot_data_tmf.freqs, plot_data_tmf.ersp(:, :));
plot(timef_params.baseline, [0, 0], 'LineWidth', 1, 'Color', 'r');
plot([11, 40], [0, 0], 'LineWidth', 1.5, 'Color', 'k');

set(gca, 'YDir', 'normal');
xline(0, 'r');
xticks([0 20 50]);
ylim([0, 200]);
ylabel('Freq [Hz]');

xlim([-30, plot_data_tmf.times(end)]);
c = colorbar;
c.Label.String = 'Power [dB]';
box off;

% Save the figure
standardize_figure(fig, figure_config, 0.82);

% 设置 xlabel 的位置
l = xlabel('[ms]');
set(l, 'Position', [100, -5, 0], 'HorizontalAlignment', 'right', 'VerticalAlignment', 'top');

% Save the figure
filename = fullfile(result_folder, sprintf('TMFAverage_%s_%s_timefreq', cond_name, electrode_name));
print(fig, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
print(fig, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
close;
end
