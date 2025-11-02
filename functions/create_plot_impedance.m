function create_plot_impedance(impedance_data, subject_config, result_folder)
% Plot electrode impedance over time in units of kilo-ohms (kΩ).
%
% ---- input ----
% impedance_data(i).date  : Date (date string)
% impedance_data(i).value : Impedance of each channel on that date, in ohms (Ω), as a column vector
% The data_values passed to plot_time_series has shape: channels × dates, unit: kΩ
% subject_config          : Passed through to plot_time_series (this function does not modify it)
% result_folder           : Output folder for saving plots (handled by downstream functions)

% Initialize figure settings for line plot
color_index = [3 7 2 8];
figure_config = setup_figure_settings('Scientific Data', 1, color_index, 2, 3/4);
date_list = {impedance_data.date};
% Impedance data processing
data_values = cell2mat({impedance_data.value}); % channels x dates
data_values_kohm = data_values / 1000;           % now in kΩ

figure_config.savename = 'Impedance';
ax_params = struct('xlabel', 'Time [Day]', ...
    'ylabel', 'Impedance [k\Omega]', ...
    'yticks', 1:1:3, ...
    'ylim', [0 3]);
figure_config.axes_bottom = 0.27;
figure_config.axes_height = 0.68;
plot_time_series(data_values_kohm, subject_config, figure_config, result_folder, date_list, ax_params);
end