function standardize_figure(fig_handle, config, colormap_left)
    % standardize_figure - Standardizes the figure size, axes size, and font settings.
    % Optionally adjusts the color bar if present, and increases figure width to accommodate it.
    %
    % Inputs:
    %   fig_handle - Handle to the figure to be adjusted.
    %   config - Configuration structure containing figure settings (including size, font, etc.)
    %   include_colorbar - Boolean flag to indicate whether a color bar should be added.
    
    width_inch = config.figure_size(1);
    height_inch = config.figure_size(2);
    
%     % Adjust figure width if including a color bar
%     if include_colorbar
%         % Increase width to accommodate the color bar
%         width_inch = width_inch * 1.15; % Extend width by 15% to make space for the color bar
%     end
    
    % Set the figure size
    set(fig_handle, 'Units', 'inches', 'Position', [5, 5, width_inch, height_inch]);

    % Adjust the axes position to maintain a consistent size
    ax = gca; % Get the current axes
    ax.Units = 'normalized';
  
    % Apply standard font size and font name
    ax.FontSize = config.font_size;
    ax.FontName = config.font;
    ax.LineWidth = config.line_width;
    
    if colormap_left
        % For colormap, keep axis proportional without strict limits
        % Set the axes position considering the figure size and colorbar (if present)
        ax.Position = [config.axes_left, config.axes_bottom, 0.5, config.axes_height]; % Adjust to leave room for colorbar
    else
        % For line plots, use specified axes size from config
        ax.Position = [config.axes_left, config.axes_bottom, config.axes_width, config.axes_height];
    end
    
    % Optionally, add and adjust the color bar
    if colormap_left
        cbar = colorbar;
        cbar.Units = 'normalized';
        cbar.Position = [colormap_left, config.axes_bottom, 0.03, config.axes_height]; % Adjust these values for color bar position [left, bottom, width, height]
        cbar.FontSize = config.font_size;
        cbar.FontName = config.font;
    end
end
