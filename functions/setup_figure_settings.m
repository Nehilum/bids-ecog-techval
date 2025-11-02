function config = setup_figure_settings(journal, column_num, item_index, num_subplots_per_row, aspect_ratio)
    % setup_figure_settings - Configures figure settings based on journal requirements.
    %
    % Inputs:
    %   journal              - The name of the journal (e.g., 'Nature Communications').
    %   column_num           - Number of columns the figure spans (1 or 2).
    %   item_index           - Color index used in the figure, specified by the condition.
    %   num_subplots_per_row - Number of subplots per row.
    %   aspect_ratio         - Height/width
    %
    % Output:
    %   config   - A structure containing figure settings such as font, colors, resolution, and more.

    % Initialize default settings
    config.font = 'Arial';
    config.font_size = 8;
    config.line_width = 0.8; % Line width in points
    config.resolution = 600; % DPI
    config.color_mode = 'RGB';
    config.label_format = 'sentence case';

    % Define axes position (normalized units)
    config.axes_left = 0.15;
    config.axes_bottom = 0.15;
    config.axes_width = 0.8;  % Width of the axes area relative to the figure
    config.axes_height = 0.8; % Height of the axes area relative to the figure

    % Customize based on journal
    switch journal
        case 'Scientific Data'
            journal_width = [88, 180]; % Size in millimeters for 1 and 2 columns
            config.font = 'Helvetica';
        case 'Another Journal'
            config.font = 'Helvetica';
            journal_width = [90, 185]; % Example values for another journal
        otherwise
            journal_width = [88, 180]; % Default to Nature Communications sizes if journal is unknown
    end
    
    % Set figure size based on column number
    total_width_mm = journal_width(column_num);
    % aspect_ratio: height/width = 3/4; margin_mm = 5; dpi = 300;
    [subplot_width, subplot_height] = calculate_subplot_size(total_width_mm, num_subplots_per_row, aspect_ratio, 5);
    config.figure_size = [subplot_width, subplot_height];

    % Define color palette
    color_pool = [
        0, 0, 0;          % Black
        230, 159, 0;      % Orange
        86, 180, 233;     % Light Blue
        0, 158, 115;      % Green
        240, 228, 66;     % Yellow
        0, 114, 178;      % Dark Blue
        213, 94, 0;       % Red
        204, 121, 167     % Purple
    ] / 255;  % Normalize RGB values
    color_pool = cat(1, color_pool, [[0.9290 0.6940 0.1250]; [0.8500 0.3250 0.0980]; [0 0.4470 0.7410]; [0.4660 0.6740 0.1880]]);
    config.colors = color_pool(item_index, :); % Select color based on the item index

    % Color map parameters
    cmap = parula(1024);
    
    % Color bar settings
    bar_st = struct();
    bar_st.bar_dir = 'vertical';
    bar_st.bar_size = [0.2 2];
    bar_st.cmap = cmap;
    bar_st.label_indices = [1, size(cmap, 1)];
    bar_st.label2bar_dist = 0.1;
    bar_st.label_params = {'FontSize',config.font_size,'FontName',config.font};
    bar_st.legend2bar_dist = 0.1;
    bar_st.legend_params = {'FontSize', config.font_size, 'FontName', config.font};
    bar_st.dpi = 600;
    
    config.bar_st = bar_st;
    config.colormap = cmap;
end