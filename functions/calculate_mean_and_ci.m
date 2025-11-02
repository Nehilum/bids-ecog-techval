function [mean_values, errBar] = calculate_mean_and_ci(data_values, num_bootstrap, stat_func)
% calculate_mean_and_ci - Calculate mean and error bars (confidence
% intervals), default 95% CI（alpha=0.05）
%
% Input parameters:
%   data_values   - Input data matrix, size [num_samples x num_data_points]
%                   - num_samples (N_samples): e.g., electrode channels, dates.
%                   - num_data_points (N_data_points): e.g., dates, frequency.
%   num_bootstrap - Number of bootstrap iterations, e.g., 1000.
%   stat_func     - Statistical function handle, e.g., @mean or @nanmean.
%
% Output parameters:
%   mean_values - Calculated mean, size [1 x num_data_points], corresponding to the mean for each date.
%   errBar      - Error bars, size [2 x num_data_points], for plotting confidence intervals, where:
%                   - errBar(1, :) is the upper error, i.e., upper confidence limit minus mean.
%                   - errBar(2, :) is the lower error, i.e., mean minus lower confidence limit.

% Check input parameters
if nargin < 3
    error('You must provide data_values, num_bootstrap, and stat_func parameters');
end
if ~ismatrix(data_values)
    error('data_values must be a 2D matrix, size [num_samples x num_data_points]');
end

% Calculate the mean for each data point (column)
mean_values = stat_func(data_values, 1); % Size [1 x num_data_points]
% Use bootci to calculate confidence intervals
% data_values size is [num_samples x num_data_points], resample along the sample (channel) dimension
ci = bootci(num_bootstrap, {@(x) stat_func(x, 1), data_values}, 'type', 'bca');

% Calculate error bars
lower_err = mean_values - ci(1, :); % Lower error, size [1 x num_data_points]
upper_err = ci(2, :) - mean_values; % Upper error, size [1 x num_data_points]
% shadedErrorBar function: row 1 upper bar, row 2 the lower bar
errBar = [upper_err; lower_err];    % Size [2 x num_data_points]
end

