function create_band_power_plot_listening(power_results, plot_signals, subject_config, result_folder, bands)
% create_band_power_plot - Visualize band power over time for different frequency bands
%
% Inputs:
%   power_results  - Structure containing band power data, dates, and other information.
%   subject_config - Configuration structure for the subject.
%   result_folder  - Folder to save the resulting plots.
%   bandFrequencies - Cell array of frequency bands to visualize.
date_list = {power_results.date};
% stageIndex = define_stimulation_stages(date_list, subject_config);
% bandFrequencies = {bands.frequency};
bandNames = {'theta', 'alpha', 'beta', 'lgamma', 'hgamma', 'scp'};
channel_names = power_results(1).channel_names;
% Step 1: Set up figure configuration
% color_index = [11 10];
color_index = [3 7 2 8];

switch subject_config.folderName
    case 'Boss'
        plot_channel_names = {'CH10'};
        task_channel_names = {'CH10', 'CH26'};
    case 'Carol'
        plot_channel_names = {'CH10'};
        task_channel_names = {'CH10', 'CH25'};
end
%
% z_indices = 1:10;
% baseline_indices = 37:45;
% Step 2: Extract relevant data for visualization
DataDateDT = datetime(date_list, 'InputFormat', 'yyyyMMdd');
OperationDateDT = datetime(subject_config.OperationDay, 'InputFormat', 'yyyyMMdd');

PostOpDays = days(DataDateDT - OperationDateDT);

% initialize for multiple comparison
data_regression = [];

% band power calculated from sigproc_calculate_timef, thus unit [dB]
power_st = cell2mat({power_results.power}); % power_st(1).band_power: band*channel
signal_st = {plot_signals.data_st};
% Step 3: Plot Mean Band Power Time Series and Z-score Time Series
for i_band = 1:length(bandNames)
    
    figure_config = setup_figure_settings('Scientific Data', 1, color_index, 2, 1/2);
    % The band power plot is very compact, so the margins need to be reduced
    figure_config.axes_left = 0.2;
    figure_config.axes_bottom = 0.2;
    figure_config.axes_width = 0.75;  % Width of the axes area relative to the figure
    figure_config.axes_height = 0.7; % Height of the axes area relative to the figure
    % Extract band power for the current band
    % date * channel, no need to transform to [dB]
    specified_band_db = cell2mat(arrayfun(@(x) x.band_power(i_band, :), power_st, 'UniformOutput', false)');
    
    % store results for linear regression and multiple comparison
    data_regression = cat(2, data_regression, specified_band_db);
    
    % Plot Mean Band Power
    plot_time_series_band(date_list, specified_band_db, figure_config, result_folder, subject_config, bandNames{i_band}, []);

    allEEGSignals = fillMissingChannels(32, channel_names, specified_band_db); % allEEGSignals: date * channel

    % Step 5: Plot electrode maps
    figure_config = setup_figure_settings('Scientific Data', 1, color_index, 3, 1/2);
    figure_config.savename = ['Power' bandNames{i_band}];
    figure_config.plot_scale = [];
    figure_config.bar_legend = 'Power [dB]';
    for i_ch = 1:length(task_channel_names)
        figure_config.topo_edge.k(i_ch) = str2double(task_channel_names{i_ch}(3:4));
    end
    figure_config.topo_edge.r = str2double(plot_channel_names{1}(3:4));
    power_mean = nanmean(allEEGSignals,1);
    save_fn_root = ['MeanPower_' bandNames{i_band}];
    figure_config.bar_st.legend_text = 'Power [dB]';
    plot_topography_map(power_mean, result_folder, save_fn_root, figure_config);
end

% Step 4 Generate baseline averagse PSD visualization
figure_config = setup_figure_settings('Scientific Data', 1, color_index, 2, 3/4);
figure_config.axes_bottom = 0.25;
figure_config.axes_height = 0.65;
figure_config.axes_left = 0.25;
figure_config.axes_width = 0.6;
figure_config.savename = 'BandPower';

generate_average_tfm(power_st, channel_names, plot_channel_names, figure_config, result_folder);
figure_config.axes_left = 0.22;
figure_config.axes_width = 0.7;
generate_baseline_average_plot(signal_st, channel_names, plot_channel_names, figure_config, result_folder);

% Step 5: Generate heatmap for Band Power
generate_band_power_heatmap(power_st, channel_names, bands, date_list, subject_config, figure_config, result_folder);

% Step 6: regression
data_values = data_regression'; % channel (&band) * date
% fit linear regression model and perform multiple comparison
doRegression(PostOpDays, data_values, fullfile(result_folder, 'MotorBandHB.csv'));
end

function plot_time_series_band(date_list, band_power_values, figure_config, result_folder, subject_config, bandName, baseline_indices)
% plot_time_series - Plot time series for mean band power or z-score
%
% Inputs:
%   PostOpDays        - Days post-operation
%   data_values       - Data values to plot (mean band power or z-score)
%   band_power_values - Band power values for confidence interval calculation
%   figure_config     - Configuration for the figure
%   result_folder     - Folder to save the resulting plots
%   subject_config    - Configuration structure for the subject
%   bandFrequency     - Frequency band to visualize
%   plot_type         - Type of plot ('BandPower' or 'ZScore')

% Step 2: Extract relevant data for visualization
DataDateDT = datetime(date_list, 'InputFormat', 'yyyyMMdd');
OperationDateDT = datetime(subject_config.OperationDay, 'InputFormat', 'yyyyMMdd');

PostOpDays = days(DataDateDT - OperationDateDT);

% Calculate confidence intervals for each time point
num_bootstrap = 1000;
% band_power_values: date * channel
plot_values = transpose(nanmean(band_power_values, 2)); % 1*date
% band_power_values: date * channel
ci = bootci(num_bootstrap, @nanmean, band_power_values'); % ci: 2*date
lower_err = plot_values - ci(1, :); % Lower error relative to the mean
upper_err = ci(2, :) - plot_values; % Upper error relative to the mean
% shadedErrorBar function: row 1 upper bar, row 2 the lower bar
errBar = [upper_err; lower_err];

% Create line plot with shaded error bar
fig = figure;
shadedErrorBar(PostOpDays, plot_values, errBar, 'lineProps', {'-k', 'markerfacecolor', [0.5, 0.5, 0.5]});
hold on;

% % Plot important functional mapping days
% FunctionalMappingDT = datetime(subject_config.FunctionalMappingDays, 'InputFormat', 'yyyyMMdd');
% MappingOpDays = days(FunctionalMappingDT - datetime(subject_config.OperationDay, 'InputFormat', 'yyyyMMdd'));
% for i_day = 1:length(MappingOpDays)
%     xline(MappingOpDays(i_day), '-.r', 'LineWidth', figure_config.line_width);
% end

% Set up labels and axis limits
ax_config.xlabel = 'Time [Day]';
if isempty(baseline_indices)
    plot_type = 'Power';
    ax_config.ylabel = 'Power [dB]';
else
    plot_type = 'ZScore';
    ax_config.ylabel = 'Z-score';
    yline(0, '--r');
    ax_config.ylim = [-5 5];
    plot(PostOpDays(baseline_indices([1 end])), [ax_config.ylim(1) ax_config.ylim(1)], 'LineWidth', figure_config.line_width+0.5, 'Color', 'r');
end
ax_config.xlim = [PostOpDays(1) PostOpDays(end)];
ax_config.xticks = [ceil(PostOpDays(1)/100)*100:200:floor(PostOpDays(end)/100)*100];
set_axes_properties(gca, ax_config);

% Adjust figure settings
standardize_figure(fig, figure_config, false);

% Save the figure
filename = fullfile(result_folder, sprintf('%s_%s', plot_type, bandName));
print(fig, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
print(fig, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
close;
end

function generate_band_power_heatmap(power_st, channel_names, bands, date_list, subject_config, figure_config, result_folder)
% Generate heatmap to visualize changes in power across different bands over time

DataDateDT = datetime(date_list, 'InputFormat', 'yyyyMMdd');
OperationDateDT = datetime(subject_config.OperationDay, 'InputFormat', 'yyyyMMdd');

PostOpDays = days(DataDateDT - OperationDateDT);

bandFrequencies = {bands.frequency};
bandNames = {bands.name};

band_power_values = cell2mat(reshape({power_st.band_power}, 1, 1, []));% band * channel * date

% Version 1: Band-wise representation (i_band on y-axis)
fig1 = figure;
% no need transforming power to dB
mean_band_power = squeeze(nanmean(band_power_values, 2)); % band * date
imagesc(PostOpDays, 1:length(bandFrequencies), mean_band_power);
colormap(figure_config.colormap);
set(gca, 'YTick', 1:length(bandFrequencies), 'YTickLabel', bandNames, 'YDir','normal');
colorbar;
ax_config.xlabel = 'Time [Day]';
ax_config.ylabel = 'Frequency Band';
ax_config.yrotation = 0;

set_axes_properties(gca, ax_config);
standardize_figure(fig1, figure_config, true);
filename = fullfile(result_folder, 'BandPowerHeatmap_BandRange');
print(fig1, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
print(fig1, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
close;

% Version 3: Full PSD heatmap
fig2 = figure;
task_range = [1, 2000];
plot_data_tmf = power_st(1).timef_distribution;
pxx_values = nan(length(channel_names), length(plot_data_tmf.freqs), length(power_st));

for i_date = 1:length(power_st)
    pxx_tmp = power_st(i_date).timef_distribution.ersp(:,(task_range(1)<=plot_data_tmf.times) & (plot_data_tmf.times<=task_range(2)), :);
    pxx_values(:,:, i_date) = transpose(squeeze(nanmean(pxx_tmp, 2)));
end

% transform to db
mean_psd = squeeze(mean(pxx_values, 1)); % frequency * date
imagesc(PostOpDays, plot_data_tmf.freqs, mean_psd, [-2 2]);
colormap(figure_config.colormap);
c = colorbar;
c.Label.String = 'Power [db]';
box off;
set(gca, 'YDir','normal');
ax2_config.ylim = [0 150];
set_axes_properties(gca, ax2_config);
xlabel('Time [Day]');
ylabel('Frequency (Hz)');

standardize_figure(fig2, figure_config, 0.85);
filename = fullfile(result_folder, 'FullPSDHeatmap');
print(fig2, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
print(fig2, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
close;
end

function generate_average_tfm(power_st, channel_names, plot_channel, figure_config, result_folder)
% Initialize variable to store data from all days
all_ersp = [];
for i = length(power_st)
    % Extract plot_data_tmf for each day
    plot_data_tmf = power_st(i).timef_distribution;
    
    % Extract ersp data, size [frequency × time × channel]
    ersp = plot_data_tmf.ersp;
    
    % Accumulate ersp data into all_ersp, adding a dimension
    all_ersp = cat(4, all_ersp, ersp);
    
    % Store times and freqs (assuming all days have the same times and freqs)
    times = plot_data_tmf.times;
    freqs = plot_data_tmf.freqs;
end

% Calculate mean ersp along the 4th dimension (days)
mean_ersp = mean(all_ersp, 4);

for i_channel = 1:length(plot_channel)
    % Get electrode index
    electrode_index = strcmp(channel_names, plot_channel{i_channel});
    % time frequency map
    figure_handle = figure;
    hold on;
    
    % Draw background line
    plot([-500, -1], [0, 0], 'LineWidth', 2, 'Color', 'r');
    plot([0, 2000], [0, 0], 'LineWidth', 4, 'Color', [0.4940 0.1840 0.5560]);
    
    % Plot time-frequency map of mean ersp
    imagesc(times, freqs, mean_ersp(:, :, electrode_index), [-4, 4]);
    colormap(figure_config.colormap);
    
    % Draw other lines
%     plot([11, 40], [0, 0], 'LineWidth', 4, 'Color', 'k');
%     
    xline(0, 'r');
    ylim([0, 200]);
    ylabel('Frequency (Hz)');
    xlabel('Onset (ms)');
    xlim([-500, 1750]);
    c = colorbar;
    c.Label.String = 'Power [db]';
    box off;
    standardize_figure(figure_handle, figure_config, 0.85);
    % Save figure
    filename = fullfile(result_folder, ['baseline_average_', plot_channel{i_channel}]);
    print(figure_handle, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
    print(figure_handle, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
    close;
end
end

function generate_baseline_average_plot(data_signals, channel_names, plot_channel, figure_config, result_folder)
% Initialize variable to store signals from all days
all_signals = [];

for i = 1:length(data_signals)
    % Extract data_st_tfa.signals for each day
    data_tmp = data_signals{i};
    
    % Accumulate signals, adding a dimension
    all_signals = cat(3, all_signals, data_tmp);
end

% Calculate mean signal along the 4th dimension (days)
mean_signals = all_signals;
for i_channel = 1:length(plot_channel)
    % Get electrode index
    electrode_index = strcmp(channel_names, plot_channel{i_channel});
    
    % line plot
    figure_handle = figure;
    hold on;
    
%     % Draw background line
%     plot([-500, -1], [-1, -1], 'LineWidth', 2, 'Color', 'r');
%     plot([0, 2000], [-1, -1], 'LineWidth', 2, 'Color', [0.4940 0.1840 0.5560]);
%     
    % Calculate baseline mean and standard deviation (assuming baseline is 1001:1500)
    base_mean = mean(mean_signals(1501:2000, electrode_index), 1);
    base_std = std(mean_signals(1501:2000, electrode_index), [], 1);
    
    % Calculate z-score
    z_plot_line = (mean_signals(:, electrode_index) - base_mean) ./ base_std;
  
    % Plot z-score curve
    window_size = size(mean_signals, 1) / 2; % Adjust according to your data
    plot(-window_size:window_size-1, z_plot_line, 'k');
    
    xlim([-500, 2000]);
    % ylim([-1, 1]);
    % yticks(-0.5:0.5:0.5);
    xline(0, 'r');
    xticks([-500:500:1500]);
    xlabel('Onset (ms)');
    ylabel('z-score');
    box off;
    standardize_figure(figure_handle, figure_config, false);
    % Draw background line
    ax = gca;
    plot([-500, -1], [ax.YLim(1), ax.YLim(1)], 'LineWidth', ax.LineWidth*1.5, 'Color', 'r');
    plot([0, 2000], [ax.YLim(1), ax.YLim(1)], 'LineWidth', ax.LineWidth*1.5, 'Color', [0.4940 0.1840 0.5560]);

    % Save figure
    filename = fullfile(result_folder, ['baseline_average_line_', plot_channel{i_channel}]);
    print(figure_handle, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
    print(figure_handle, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
    close;
end
end