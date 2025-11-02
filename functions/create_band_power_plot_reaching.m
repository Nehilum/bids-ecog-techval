function create_band_power_plot_reaching(power_results, plot_signals, subject_config, result_folder, bands)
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
        plot_channel_names = {'CH29', 'CH13'};
    case 'Carol'
        plot_channel_names = {'CH21', 'CH05'};
end
plot_tasks = {[21 22 28 29], [5 6 12 13]};
%
% z_indices = 1:10;
% baseline_indices = 37:45;
% Step 2: Extract relevant data for visualization
DataDateDT = datetime(date_list, 'InputFormat', 'yyyyMMdd');
OperationDateDT = datetime(subject_config.OperationDay, 'InputFormat', 'yyyyMMdd');

PostOpDays = days(DataDateDT - OperationDateDT);

% start iteration
conditions = {'left', 'right'};
for c = 1:length(conditions)
    condition_str = conditions{c};  % 'left' or 'right'
    % initialize for multiple comparison
    data_regression = [];
    
    % band power calculated from sigproc_calculate_timef, thus unit [dB]
    power_st = cell2mat({power_results.(condition_str)}); % power_st(1).band_power: band*channel
    signal_st = {plot_signals.(condition_str)};
    % Step 3: Plot Mean Band Power Time Series and Z-score Time Series
    for i_band = 1:length(bandNames)
        
        figure_config = setup_figure_settings('Scientific Data', 1, color_index, 2, 1/2);
        % The band power plot is very compact, so margins need to be reduced
        figure_config.axes_left = 0.2;
        figure_config.axes_bottom = 0.25;
        figure_config.axes_width = 0.75;  % Width of the axes area relative to the figure
        figure_config.axes_height = 0.7; % Height of the axes area relative to the figure
        % Extract band power for the current band
        % date * channel, no need to transform to [dB]
        specified_band_db = cell2mat(arrayfun(@(x) x.band_power(i_band, :), power_st, 'UniformOutput', false)');
        
        % store results for linear regression and multiple comparison
        data_regression = cat(2, data_regression, specified_band_db);
        
        % Plot Mean Band Power
        plot_time_series_band(date_list, condition_str, specified_band_db, figure_config, result_folder, subject_config, bandNames{i_band}, []);
 
        allEEGSignals = fillMissingChannels(32, channel_names, specified_band_db); % allEEGSignals: date * channel
    
        % Step 5: Plot electrode maps
        figure_config = setup_figure_settings('Scientific Data', 1, color_index, 3, 1/2);
        figure_config.savename = ['Power' bandNames{i_band}];
        figure_config.plot_scale = [];
        figure_config.bar_legend = 'Power [dB]';
        figure_config.topo_edge.r = str2double(plot_channel_names{c}(3:4));
        figure_config.topo_edge.k = plot_tasks{c};
        power_mean = nanmean(allEEGSignals,1);
        if i_band == 5
            figure_config.plot_scale = [0 3];
        end
        save_fn_root = ['MeanPower_' condition_str '_' bandNames{i_band}];
        figure_config.bar_st.legend_text = 'Power [dB]';
        plot_topography_map(power_mean, result_folder, save_fn_root, figure_config);
    end
    
    % Step 4 Generate baseline average PSD visualization
    figure_config = setup_figure_settings('Scientific Data', 1, color_index, 2, 3/4);
    figure_config.axes_bottom = 0.25;
    figure_config.axes_height = 0.6;
    figure_config.axes_left = 0.25;
    figure_config.axes_width = 0.55;
    figure_config.savename = ['BandPower' condition_str];
    
    generate_average_tfm(power_st, channel_names, plot_channel_names{c}, figure_config, result_folder);
    figure_config.axes_left = 0.22;
    figure_config.axes_width = 0.7;
    generate_baseline_average_plot(signal_st, channel_names, plot_channel_names{c}, figure_config, result_folder);
    
    % Step 5: Generate heatmap for Band Power
    generate_band_power_heatmap(power_st, channel_names, bands, date_list, subject_config, result_folder);
    
    % Step 6: regression
    data_values = data_regression'; % channel (&band) * date
    % fit linear regression model and perform multiple comparison
    doRegression(PostOpDays, data_values, fullfile(result_folder, 'MotorBandHB.csv'));
end
end


function plot_time_series_band(date_list, condition_str, band_power_values, figure_config, result_folder, subject_config, bandName, baseline_indices)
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

%% 1. Re-encode the x-axis and detect break positions
gap_threshold = 100;     % define a gap threshold: difference > 100 indicates an axis break
compressed_gap = 10;     % fixed spacing on the new x-axis for a break

newX = zeros(size(PostOpDays));
newX(1) = PostOpDays(1);
break_positions = [];    % record indices where a break occurs (index of previous point in newX)
for i = 2:length(PostOpDays)
    diff_val = PostOpDays(i) - PostOpDays(i-1);
    if diff_val > gap_threshold
        newX(i) = newX(i-1) + compressed_gap;
        break_positions = [break_positions, i-1];  % record break location (previous point)
    else
        newX(i) = newX(i-1) + diff_val;
    end
end

%% 2. Plot the line with shaded error band using re-encoded newX as x-axis
fig = figure;
shadedErrorBar(newX, plot_values, errBar, 'lineProps', {'-k', 'markerfacecolor', [0.5,0.5,0.5]});
hold on;

%% 3. Set labels, axis limits and other axis properties
ax_config.xlabel = 'Time [Day]';
if isempty(baseline_indices)
    plot_type = 'Power';
    ax_config.ylabel = 'Power [dB]';
else
    plot_type = 'ZScore';
    ax_config.ylabel = 'Z-score';
    yline(0, '--r');
    ax_config.ylim = [-5 5];
    % Draw a red baseline at the baseline positions
    plot(PostOpDays(baseline_indices([1 end])), [ax_config.ylim(1) ax_config.ylim(1)], ...
         'LineWidth', figure_config.line_width+0.5, 'Color', 'r');
end

% Set x-axis ticks — use start, the first data point after a break (if any), and the end as representative ticks
if isempty(break_positions)
    tickPositions = [newX(1), newX(end)];
    tickLabels = {num2str(PostOpDays(1)), num2str(PostOpDays(end))};
else
    tickPositions = [newX(1), newX(break_positions(1)+1), newX(end)];
    tickLabels = {num2str(PostOpDays(1)), num2str(PostOpDays(break_positions(1)+1)), num2str(PostOpDays(end))};
end
ax_config.xticks = tickPositions;
ax_config.xticklabels = tickLabels;  % assumes set_axes_properties handles this field
set_axes_properties(gca, ax_config);

%% 4. Adjust overall figure settings (axes position, font, line width, etc.)
standardize_figure(fig, figure_config, false);

%% 5. Add zigzag break markers on the standardized figure
ax = gca;
yl = get(ax, 'YLim');
y_pos = yl(1);                       % use lower y-limit as the baseline for the zigzag marker
markerHeight = (yl(2)-yl(1)) * 0.03;   % define marker height as 3% of axis height

for i = 1:length(break_positions)
    % The break lies between newX(break_positions(i)) and newX(break_positions(i)+1)
    x_left = newX(break_positions(i));
    x_right = newX(break_positions(i)+1);
    x_break = (x_left + x_right) / 2;  % draw the zigzag at the midpoint
    deltaX = (x_right - x_left) * 0.2;   % use 20% of the horizontal gap for the zigzag width
    plot([x_break - deltaX, x_break, x_break + deltaX], ...
         [y_pos, y_pos + markerHeight, y_pos], 'k', 'LineWidth', 1.5, 'Clipping', 'off');
end
% 
% Save the figure
filename = fullfile(result_folder, sprintf('%s_%s_%s', condition_str, plot_type, bandName));
print(fig, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
print(fig, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
close;
end

function generate_band_power_heatmap(power_st, channel_names, bands, date_list, subject_config, result_folder)
% Generate heatmap to visualize changes in power across different bands over time

DataDateDT = datetime(date_list, 'InputFormat', 'yyyyMMdd');
OperationDateDT = datetime(subject_config.OperationDay, 'InputFormat', 'yyyyMMdd');

PostOpDays = days(DataDateDT - OperationDateDT);

bandFrequencies = {bands.frequency};
bandNames = {bands.name};
figure_config = setup_figure_settings('Scientific Data', 1, 1, 2, 3/4);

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
task_range = [-499, 500];
plot_data_tmf = power_st(1).timef_distribution;
pxx_values = nan(length(channel_names), length(plot_data_tmf.freqs), length(power_st));

for i_date = 1:length(power_st)
    pxx_tmp = power_st(i_date).timef_distribution.ersp(:,(task_range(1)<=plot_data_tmf.times) & (plot_data_tmf.times<=task_range(2)), :);
    pxx_values(:,:, i_date) = transpose(squeeze(nanmean(pxx_tmp, 2)));
end

% transform to db
mean_psd = squeeze(mean(pxx_values, 1)); % frequency * date
imagesc(PostOpDays, plot_data_tmf.freqs, mean_psd, [-10 10]);
colormap(figure_config.colormap);
colorbar;
set(gca, 'YDir','normal');
ax2_config.ylim = [0 150];
set_axes_properties(gca, ax2_config);
xlabel('Time [Day]');
ylabel('Frequency (Hz)');

standardize_figure(fig2, figure_config, true);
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

% Get electrode index
electrode_index = strcmp(channel_names, plot_channel);
% time frequency map
figure_handle = figure;
hold on;

% Draw background lines
plot([-1000, -500], [0, 0], 'LineWidth', 2, 'Color', 'r');
plot([-500, 500], [0, 0], 'LineWidth', 4, 'Color', [0.4940 0.1840 0.5560]);

% Plot time-frequency map of mean ersp
imagesc(times, freqs, mean_ersp(:, :, electrode_index), [-10, 10]);
colormap(figure_config.colormap);

% Draw other lines
plot([-1000 -500], [0, 0], 'LineWidth', 2, 'Color', 'r');
plot([11, 40], [0, 0], 'LineWidth', 4, 'Color', 'k');

xline(0, 'r');
ylim([0, 200]);
ylabel('Frequency (Hz)');
xlabel('Onset (ms)');
xlim([-1000, 1000]);
c = colorbar;
c.Label.String = 'Power [db]';
box off;
standardize_figure(figure_handle, figure_config, 0.8);
% Save figure
filename = fullfile(result_folder, ['baseline_average_', plot_channel]);
print(figure_handle, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
print(figure_handle, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
close;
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

% sample size * channels * days
mean_signals = all_signals;
% Get electrode index
electrode_index = strcmp(channel_names, plot_channel);

% line plot
figure_handle = figure;
hold on;

% Calculate baseline mean and standard deviation (assuming baseline is 1001:1500)
base_mean = mean(mean_signals(1001:1500, electrode_index), 1);
base_std = std(mean_signals(1001:1500, electrode_index), [], 1);

% Calculate z-score
z_plot_line = (mean_signals(:, electrode_index) - base_mean) ./ base_std;

% Plot z-score curve
window_size = size(mean_signals, 1) / 2; % Adjust according to your data
plot(-window_size:window_size-1, z_plot_line, 'k');

xlim([-1000, 1000]);
% ylim([-1, 1]);
% yticks(-0.5:0.5:0.5);
xline(0, 'r');
xticks([-1000 0 500]);
xlabel('Onset (ms)');
ylabel('z-score');
box off;
standardize_figure(figure_handle, figure_config, false);
% Draw background lines
ax = gca;
plot([-1000, -500], [ax.YLim(1), ax.YLim(1)], 'LineWidth', ax.LineWidth*1.5, 'Color', 'r');
plot([-500, 500], [ax.YLim(1), ax.YLim(1)], 'LineWidth', ax.LineWidth*1.5, 'Color', [0.4940 0.1840 0.5560]);

% Save figure
filename = fullfile(result_folder, ['baseline_average_line_', plot_channel]);
print(figure_handle, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
print(figure_handle, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
close;
end