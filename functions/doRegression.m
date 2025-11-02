function mdl = doRegression(Days, value_matrix, save_fn)
% doRegression - Perform linear regression on each row (first dimension) of the input data and save results to a CSV file.
%
% Inputs:
%   Days         - Vector of time points or the independent variable used for regression
%   value_matrix - Data matrix, each row corresponds to a separate regression
%   save_fn      - Filename (string) where the output CSV will be saved
%
% Output:
%   mdl          - Struct containing regression results such as p-values, R^2, etc.

% Get number of rows in the data matrix (number of regressions to run)
channel_number = size(value_matrix, 1);

% Initialize output struct
mdl = struct();
mdl.pValues = nan(1, channel_number);
mdl.R2 = nan(1, channel_number);
mdl.tValues = nan(1, channel_number);
mdl.Estimates = nan(1, channel_number);
mdl.DFE = nan(1, channel_number);

% Loop over each channel/row and perform linear regression
for i_ch = 1:channel_number
    data_tmp = value_matrix(i_ch,:);
    % Perform regression only when there are no NaNs in the data
    if not(any(isnan(data_tmp)))
        mdl_tmp = fitlm(Days, value_matrix(i_ch,:));
        mdl.pValues(1, i_ch) = mdl_tmp.Coefficients{2,4};
        mdl.Estimates(1, i_ch) = mdl_tmp.Coefficients{2,1};
        mdl.tValues(1, i_ch) = mdl_tmp.Coefficients{2,3};
        mdl.R2(1, i_ch) = mdl_tmp.Rsquared.Ordinary;
        mdl.DFE(1, i_ch) = mdl_tmp.DFE;
    end
end

% Apply Holm-Bonferroni correction for multiple comparisons
[adjustedPValues, significant] = holmBonferroni(mdl.pValues);

% Create a table containing original and adjusted p-values and other stats
resultsTable = table((1:channel_number)', mdl.Estimates', mdl.DFE', mdl.tValues', mdl.pValues', adjustedPValues', mdl.R2', significant', ...
    'VariableNames', {'Channel', 'Estimate', 'DFE', 'tValue', 'pValue', 'AdjustedPValue', 'R2', 'Significant'});

% Save results to CSV
writetable(resultsTable, save_fn);
end