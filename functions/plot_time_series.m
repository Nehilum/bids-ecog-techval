function plot_time_series(data_values, subject_config, figure_config, result_folder, date_list, ax_params)
% Plot time series of data over days post-operation (mean ± confidence interval)
%
% Inputs:
%   data_values     - numeric matrix [samples x data_points]
%                     first dimension are samples (e.g. channels or trials), second dimension are time points or date points
%   subject_config  - subject info struct, must include:
%                       • OperationDay: surgery date ('yyyyMMdd' format)
%                       • FunctionalMappingDays: functional mapping dates (one or more, 'yyyyMMdd' format)
%   figure_config   - figure parameter struct, includes:
%                       • line_width: line width
%                       • resolution: output resolution
%                       • savename: save filename identifier
%   result_folder   - path to save results
%   date_list       - list of dates corresponding to the data ('yyyyMMdd' string array)
%   ax_params       - axis parameter struct (labels, limits, ticks, etc.)

    % Compute days post-operation
    % Convert date strings to datetime
    DataDateDT = datetime(date_list, 'InputFormat', 'yyyyMMdd');
    OperationDateDT = datetime(subject_config.OperationDay, 'InputFormat', 'yyyyMMdd');
    % Compute the number of days from operation date for each data point
    PostOpDays = days(DataDateDT - OperationDateDT);
    
    ax_params.xticks = 0:100:100*(floor(PostOpDays(end)/100));
    
    % Compute functional mapping days relative to the operation date
    FunctionalMappingDT = datetime(subject_config.FunctionalMappingDays, 'InputFormat', 'yyyyMMdd');
    MappingOpDays = days(FunctionalMappingDT - OperationDateDT);
    
    % Compute mean and confidence interval using bootstrap
    num_bootstrap = 1000;
    [mean_values, errBar] = calculate_mean_and_ci(data_values, num_bootstrap, @nanmean);

    % Create figure
    fig = figure;
    hold on;

    % Plot mean curve with shaded confidence interval
    % Set line style and color in 'lineProps'
    shadedErrorBar(PostOpDays, mean_values, errBar, 'lineProps', ...
        {'k-', 'markerfacecolor', [0.5 0.5 0.5], 'LineWidth', figure_config.line_width});

    % Plot vertical lines for functional mapping days
    for i_day = 1:length(MappingOpDays)
        xline(MappingOpDays(i_day), '-.r', 'LineWidth', figure_config.line_width);
    end
    
    % Standardize figure appearance
    standardize_figure(fig, figure_config, false);
    % Set axis properties
    % If x-axis limits are not specified, use data min and max
    if ~isfield(ax_params, 'xlim') || isempty(ax_params.xlim)
        ax_params.xlim = [min(PostOpDays), max(PostOpDays)];
    end
    % Apply axis parameters
    set_axes_properties(gca, ax_params);

    % Construct save filename
    filename = fullfile(result_folder, ['Line', figure_config.savename, subject_config.folderName]);
    % Save as TIFF format
    print(fig, '-dtiff', [filename, '.tiff'], ['-r', num2str(figure_config.resolution)]);
%     % Save as EPS vector format
%     print(fig, '-depsc', [filename, '.eps'], ['-r', num2str(figure_config.resolution)]);
    % Close figure
    close(fig);    
end