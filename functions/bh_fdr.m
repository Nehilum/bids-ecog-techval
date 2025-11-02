function [h, crit_p, qvals] = bh_fdr(p, alpha, method)
% BH_FDR  Benjamini–Hochberg FDR control and q-values (adjusted p)
% 
% [h, crit_p, qvals] = bh_fdr(p, alpha, method)
%
% Inputs:
%   p      : vector/matrix of p-values (NaNs are ignored)
%   alpha  : target FDR (default 0.05)
%   method : 'pdep' (default, BH for independent or positively correlated tests)
%            'dep'  (general dependence, Benjamini–Yekutieli correction)
%
% Outputs:
%   h      : logical array, true indicates rejection at FDR=alpha
%   crit_p : BH threshold (NaN if no rejection)
%   qvals  : BH adjusted p-values (q-values), same shape as p

    if nargin < 2 || isempty(alpha), alpha = 0.05; end
    if nargin < 3 || isempty(method), method = 'pdep'; end

    p = p(:);
    n_total = numel(p);
    valid = ~isnan(p);
    p_valid = p(valid);
    m = numel(p_valid);

    if m == 0
        h = false(n_total,1);
        crit_p = NaN;
        q = NaN(n_total,1);
        h = reshape(h, size(valid));
        qvals = reshape(q, size(valid));
        return;
    end

    % Dependence correction factor
    switch lower(method)
        case 'pdep'  % Independent / positive dependence (standard BH)
            c = 1;
        case 'dep'   % Arbitrary dependence (BY correction)
            c = sum(1./(1:m));  % Harmonic number H_m
        otherwise
            error('method must be ''pdep'' or ''dep''.');
    end

    % Sort
    [ps, idx] = sort(p_valid, 'ascend');
    [~, rnk] = sort(idx); % rnk maps sorted results back to original positions

    % Step-up BH critical line
    crit_line = ( (1:m)'/m ) * (alpha / c);

    % Find the largest k such that p_(k) <= crit_line(k)
    k = find(ps <= crit_line, 1, 'last');
    h_valid = false(m,1);
    if ~isempty(k), h_valid(1:k) = true; end
    crit_p = NaN; 
    if ~isempty(k), crit_p = ps(k); end

    % q-values (adjusted p): step-up calculation ensuring monotonicity
    % First scale by the BH proportion, then perform cumulative minimum from largest to smallest
    ratio = (m./(1:m)') .* ps;
    q_sorted = flipud(cummin(flipud(ratio)));  % enforce monotonicity
    q_sorted = min(q_sorted * c, 1);           % multiply by c for BY case, cap at 1

    % Map back to original positions
    q_all = NaN(n_total,1);
    q_all(valid) = q_sorted(rnk);

    h_all = false(n_total,1);
    h_all(valid) = h_valid(rnk);

    % Reshape to the input shape
    h = reshape(h_all, size(valid));
    qvals = reshape(q_all, size(valid));
end
