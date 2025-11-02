function create_band_power_plot_rest(power_results, subject_config, result_folder, bands)
% create_band_power_plot - Visualize band power over time for different frequency bands
%
% Inputs:
%   power_results  - Structure containing band power data, dates, and other information.
%   subject_config - Configuration structure for the subject.
%   result_folder  - Folder to save the resulting plots.
%   bandFrequencies - Cell array of frequency bands to visualize.

bandFrequencies = {bands.frequency};
bandFrequencies{end+1} = [150 500];
% Step 1: Set up figure configuration
% color_index = [11 10];
color_index = [3 7 2 8];
date_list = {power_results.date};
% For Carol: data before ReferenceStartDay cannot be used because there is no ground or reference
if strcmp(subject_config.formalName, 'Monkey C')
    index_reference_start = find_dates_after(date_list, subject_config.ReferenceStartDay);
    baseline_indices = [1:20] + index_reference_start(1);
else
    baseline_indices = 1:20;
end
power_st = cell2mat({power_results.power}); % power_st(1).band_power: band*channel

% Step 2: Extract relevant data for visualization
DataDateDT = datetime(date_list, 'InputFormat', 'yyyyMMdd');
OperationDateDT = datetime(subject_config.OperationDay, 'InputFormat', 'yyyyMMdd');

PostOpDays = days(DataDateDT - OperationDateDT);

% Step 3: Plot Mean Band Power Time Series and Z-score Time Series
for i_band = 1:length(bandFrequencies)
    figure_config = setup_figure_settings('Scientific Data', 1, color_index, 2, 1/2);
    % The band power plot is very compact, so margins need to be reduced
    figure_config.axes_left = 0.2;
    figure_config.axes_width = 0.75;  % Width of the axes area relative to the figure
    figure_config.axes_bottom = 0.2;
    figure_config.axes_height = 0.7; % Height of the axes area relative to the figure
    if i_band == 6
        % plot noise floor, [num_channels x num_dates]
        noise_floor_db = plot_noise_floor(power_results, PostOpDays, fullfile(result_folder, [subject_config.folderName, '_noise_floor']));
        specified_band_db = noise_floor_db';
    else
        % Extract band power for the current band
        % date * channel
        specified_band_data = cell2mat(arrayfun(@(x) x.band_power(i_band, :), power_st, 'UniformOutput', false)');
        % transforming power to dB
        specified_band_db = pow2db(specified_band_data);
    end
    % Plot Mean Band Power
    plot_time_series_band(date_list, specified_band_db, figure_config, result_folder, subject_config, bandFrequencies{i_band}, []);
    
    % Plot Z-score Time Series
    baseline_values = specified_band_db(baseline_indices, :);
    baseline_mean = nanmean(baseline_values(:));
    baseline_std = nanstd(baseline_values(:));
    zscore_values = (specified_band_db  - baseline_mean) / baseline_std;
    plot_time_series_band(date_list, zscore_values, figure_config, result_folder, subject_config, bandFrequencies{i_band}, baseline_indices);
end

% Step 4 Generate baseline averagse PSD visualization
figure_config = setup_figure_settings('Scientific Data', 1, color_index, 2, 1/2);
figure_config.axes_left = 0.2;
figure_config.axes_width = 0.75;
generate_baseline_average_psd(power_results, [1:20], figure_config, result_folder);

% Step 5: Generate heatmap for Band Power
generate_band_power_heatmap(power_results, bands, {power_results.date}, subject_config, result_folder);
end


function plot_time_series_band(date_list, band_power_values, figure_config, result_folder, subject_config, bandFrequency, baseline_indices)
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
% errBar = [lower_err; upper_err];
errBar = [upper_err; lower_err];

% Create line plot with shaded error bar
fig = figure;
shadedErrorBar(PostOpDays, plot_values, errBar, 'lineProps', {'-k', 'markerfacecolor', [0.5, 0.5, 0.5]});
hold on;

% Plot important functional mapping days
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
ax_config.xlim = [0 PostOpDays(end)];
xticks_plot = floor(PostOpDays(end)/100)*100;
ax_config.xticks = [0:200:xticks_plot];
% ax_config.yrotation = 60;
set_axes_properties(gca, ax_config);

% Adjust figure settings
standardize_figure(fig, figure_config, false);

% Save the figure
filename = fullfile(result_folder, [plot_type num2str(bandFrequency(1)) '-' num2str(bandFrequency(2)) 'Hz']);
print(fig, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
print(fig, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
close;
end


function generate_baseline_average_psd(power_results, baseline_indices, figure_config, result_folder)
% Generate baseline average PSD visualization with confidence intervals
bandEdge = [4, 8, 13, 30, 60, 150];
bandNames = {' \theta', '\alpha', ' \beta', 'l\gamma', ' h\gamma', ''};

% Extract pxx values and calculate baseline average PSD
pxx_values = cell2mat({power_results.power});
pxx_values = pow2db(cat(3, pxx_values.pxx)); % frequency *  channel * date
baseline_pxx = pxx_values(:, :, baseline_indices); % frequency * channel *  date

channel_mean_baseline_pxx = squeeze(mean(baseline_pxx, 2));
mean_psd = transpose(mean(channel_mean_baseline_pxx, 2));
ci_psd = bootci(1000, @mean, channel_mean_baseline_pxx');

lower_err = mean_psd - ci_psd(1, :); % Lower error relative to the mean
upper_err = ci_psd(2, :) - mean_psd; % Upper error relative to the mean
errBar = [lower_err; upper_err];

% Create baseline average PSD plot
fig = figure;
f = power_results(1).power.f; % Frequency vector
shadedErrorBar(f, mean_psd, errBar, 'lineProps', {'-k', 'markerfacecolor', [0.5, 0.5, 0.5]});
set(gca, 'XScale', 'log');

% Set up labels and axis limits
ax_config.xlabel = 'Frequency [Hz]';
ax_config.ylabel = 'Power [dB]';

ax_config.YLim = [-20, 40];
ax_config.XLim = [0, 300];
ax_config.xticks = [1 10 100];
ax_config.yticks = [0 20];
box off
for i_bandname = 1:length(bandEdge)
    %         xline(bandEdge(i_bandname), 'k--', bandNames(i_bandname), 'LabelOrientation', 'horizontal', 'FontSize', figure_config.font_size-2);
    xline(bandEdge(i_bandname), 'k--');
    text(bandEdge(i_bandname) * 1.3, 30, bandNames{i_bandname}, 'FontSize', figure_config.font_size - 2, 'HorizontalAlignment', 'center');
end

set_axes_properties(gca, ax_config);
figure_config.axes_bottom = 0.25;
figure_config.axes_height = 0.7;
% Adjust figure settings
standardize_figure(fig, figure_config, false);

% Save the figure
filename = fullfile(result_folder, ['PSDAverage_', num2str(baseline_indices(end)), '-', num2str(baseline_indices(1))]);
print(fig, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
print(fig, '-deps', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
close;
end

function generate_band_power_heatmap(power_results, bands, date_list, subject_config, result_folder)
% Generate heatmap to visualize changes in power across different bands over time

DataDateDT = datetime(date_list, 'InputFormat', 'yyyyMMdd');
OperationDateDT = datetime(subject_config.OperationDay, 'InputFormat', 'yyyyMMdd');

PostOpDays = days(DataDateDT - OperationDateDT);

bandFrequencies = {bands.frequency};
bandNames = {bands.name};
figure_config = setup_figure_settings('Scientific Data', 1, 1, 2, 3/4);
power_st = cell2mat({power_results.power});
band_power_values = cell2mat(reshape({power_st.band_power}, 1, 1, []));% band * channel * date

% Version 1: Band-wise representation (i_band on y-axis)
fig1 = figure;
% transforming power to dB
band_power_values = pow2db(band_power_values);
mean_band_power = squeeze(nanmean(band_power_values, 2)); % band * date
imagesc(PostOpDays, 1:length(bandFrequencies), mean_band_power);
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
pxx_values = cell2mat(reshape({power_st.pxx}, 1, 1, [])); % channel * frequency * date
% transform to db
mean_psd = pow2db(squeeze(nanmean(pxx_values, 1))); % frequency * date
imagesc(PostOpDays, power_results(1).power.f, mean_psd, [0 40]);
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