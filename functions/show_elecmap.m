function [] = show_elecmap(plot_vals, plot_rng, save_fn, figure_config)
    % show_elecmap - Display electrode map and color electrodes according to provided values
    %
    % Inputs:
    %   plot_vals - values for each electrode (1×32), used to determine color
    %   plot_rng  - numeric range for color mapping (e.g. [min, max])
    %   figure_config.colormap - colormap used for color mapping
    %   save_fn   - filename to save the image
    %   figure_config.plot_edge - indices of electrodes that should be outlined
    
    if ~isnan(plot_vals(11)) || ~isnan(plot_vals(27))
        error('Channel 11 and 27 is a reference channel and must be NaN.');
    end
    
    cmap = figure_config.colormap;
    plot_edge = figure_config.topo_edge;
    %% Set figure size and electrode positions
    plot_rng_x = [-110 110]; % x-axis range for plotting
    plot_rng_y = [-29 81];   % y-axis range for plotting
    
    % plot_size = figure_config.figure_size; % figure size (inches)
    plot_size_w = figure_config.figure_size(1); % width (inches)
    plot_size_h = plot_size_w / (plot_rng_x(2) - plot_rng_x(1)) * (plot_rng_y(2) - plot_rng_y(1));
    plot_size = [plot_size_w plot_size_h];
    
    % Electrode positions (right and left), units in mm. Left side is mirror of right.
    loc_elec_R = [...
          0   0;  14 -14;  28 -28;  42 -42;
         -7 -14;   4 -25;  15 -36;  26 -47;
         40 -61;  54 -75;  50 -58; -14 -28;
         -3 -39;   8 -50;  19 -61;  32 -74] * -1;  % rotated to fit layout
%     loc_elec_R(:,2) = loc_elec_R(:,2)*1.5;
    loc_elec_R = loc_elec_R + [-35 0]; % translate to new origin
    loc_elec_L = loc_elec_R;
    loc_elec_L(:,1) = -loc_elec_L(:,1); % left side is mirrored
    loc_elec = [loc_elec_R ; loc_elec_L]; % combine left and right positions
    
    % Electrode sheet outline vertices (right and left)
    sheet_vertices_R = [-14 28; 48 -32; 63 -80; 29 -79; -20 -30; -30 5; -14 28] * -1;
%     sheet_vertices_R(:,2) = sheet_vertices_R(:,2)*1.5;
    sheet_vertices_R = sheet_vertices_R + [-35 0]; % translate to new origin
    sheet_vertices_L = sheet_vertices_R;
    sheet_vertices_L(:,1) = -sheet_vertices_L(:,1); % mirror for left side

    %% Map values to colors
    col_nan = [0.5 0.5 0.5]; % color for electrodes with NaN
    mask = ~isnan(plot_vals); % only mark non-NaN values
    vals = plot_vals;
    vals(mask) = min(max(vals(mask), plot_rng(1)), plot_rng(2));  % clamp non-NaN values
    plot_col = repmat(col_nan, numel(plot_vals), 1);  % initialize all to NaN color
    idx = round(interp1(plot_rng, [1 size(cmap,1)], vals(mask)));
    idx = max(1, min(size(cmap,1), idx));             % ensure indices are valid
    plot_col(mask, :) = cmap(idx, :);                 % color only non-NaN entries

    %% Create figure
    f = figure();
%     set(f, 'PaperSize', plot_size, 'PaperPosition', [0 0 plot_size]);
    set(f, 'Units', 'inches', 'Position', [0 0 plot_size]);
    set(f, 'PaperUnits', 'inches', 'PaperSize', plot_size, 'PaperPosition', [0 0 plot_size]);
    % background axes
    ax_bg = axes('Position', [0 0 1 1], 'Color', 'none', 'Visible', 'off');
    hold on;
    xlim(ax_bg, plot_rng_x);
    ylim(ax_bg, plot_rng_y);
    axis(ax_bg, 'equal');
    
    % Draw electrode sheet outlines
    plot(ax_bg, sheet_vertices_R(:, 1), sheet_vertices_R(:, 2), 'k-', 'LineWidth', 0.3);
    plot(ax_bg, sheet_vertices_L(:, 1), sheet_vertices_L(:, 2), 'k-', 'LineWidth', 0.3);
    
    %% Draw electrodes
    marker_size = plot_size(1)*6; % marker size for the circles
    elec_num = size(loc_elec, 1); % number of electrodes
    for elec_i = 1:elec_num
        s = scatter(ax_bg, loc_elec(elec_i, 1), loc_elec(elec_i, 2), marker_size, plot_col(elec_i, :), 'filled');
        if ismember(elec_i, plot_edge.k)
            s.MarkerEdgeColor = 'k'; % add black border for specified electrodes
        end
        if ismember(elec_i, plot_edge.r)
            s.MarkerEdgeColor = 'r'; % add red border for specified electrodes
        end
        s.LineWidth = 0.3;
    end
    
    %% Save image
    print(f, save_fn, '-dtiff', '-r600'); % save as TIFF
    set(f, 'Color', 'none', 'InvertHardCopy', 'off');
    print(f, '-painters', '_img.pdf', '-dpdf'); % also save as PDF
    close(f); % close figure
end
