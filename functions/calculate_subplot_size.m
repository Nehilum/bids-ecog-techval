function [subplot_width, subplot_height] = calculate_subplot_size(total_width_mm, num_subplots_per_row, aspect_ratio, margin_mm)
    % calculate_subplot_size - Calculate the size of each subplot given the total figure width.
    %
    % Inputs:
    %   total_width_mm - Total width of the figure in millimeters (e.g., 88 mm or 180 mm).
    %   num_subplots_per_row - Number of subplots per row.
    %   aspect_ratio - Desired aspect ratio of each subplot (height/width).
    %   margin_mm - Margin size in millimeters between subplots.
    %
    % Outputs:
    %   subplot_width_in      - Width of each subplot in inches.
    %   subplot_height_in     - Height of each subplot in inches.

    % Calculate total margin width for a row of subplots
    total_margin_width = (num_subplots_per_row - 1) * margin_mm;

    % Calculate the available width for all subplots combined
    available_width_mm = total_width_mm - total_margin_width;
    subplot_width_mm = available_width_mm / num_subplots_per_row;

    % Convert mm to inches
    subplot_width_inch = subplot_width_mm / 25.4;

    % Calculate height based on aspect ratio
    subplot_height_mm = subplot_width_mm * aspect_ratio;
    subplot_height_inch = subplot_height_mm / 25.4;

    subplot_width = subplot_width_inch;
    subplot_height = subplot_height_inch;
end
