function [adjustedPValues, significant] = holmBonferroni(pValues)
% holmBonferroni: Apply Holm–Bonferroni correction for multiple comparisons on p-values.
%
% Input:
%   pValues - array of raw p-values
%
% Output:
%   adjustedPValues - array of adjusted p-values
%   significant     - array indicating significance (1 = significant, 0 = not significant)

% Find indices of non-NaN p-values
validIndices = find(~isnan(pValues));
validPValues = pValues(validIndices);

% Sort valid p-values and obtain sort indices
[sortedPValues, sortIdx] = sort(validPValues);
m = length(sortedPValues);
adjustedPValues = nan(size(pValues)); % initialize adjusted p-values array
significant = nan(size(pValues));     % initialize significance array

% Initial adjustment
for i = 1:m
    adjustedPValues(validIndices(sortIdx(i))) = sortedPValues(i) * (m - i + 1);
end

% Ensure adjusted p-values are non-decreasing
for i = 2:m
    idx_current = validIndices(sortIdx(i));
    idx_prev = validIndices(sortIdx(i-1));
    adjustedPValues(idx_current) = max(adjustedPValues(idx_current), adjustedPValues(idx_prev));
end

% Cap adjusted p-values at 1
adjustedPValues = min(adjustedPValues, 1);

% Check significance using the Holm–Bonferroni procedure
significant(validIndices) = 0; % initialize as not significant
for i = 1:m
    if sortedPValues(i) <= 0.05 / (m - i + 1)
        significant(validIndices(sortIdx(i))) = 1; % mark as significant
    else
        break; % stop the sequential rejection once a non-significant item is found
    end
end
end