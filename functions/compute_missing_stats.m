function compute_missing_stats(bids_root)
% compute_missing_stats - Compute missing data statistics for two subjects (overall + by task)
% Required files located at:
%   bids_root\derivatives\qc\sub-monkeyb_missingdata_qc.tsv
%   bids_root\derivatives\qc\sub-monkeyc_missingdata_qc.tsv

%% === Path setup ===
qc_dir    = fullfile(bids_root, 'derivatives', 'qc');
out_dir   = fullfile('..', 'results', 'stats');
if ~exist(out_dir, 'dir'); mkdir(out_dir); end

files = { ...
    'sub-monkeyb_missingdata_qc.tsv', ...
    'sub-monkeyc_missingdata_qc.tsv' ...
};

for i = 1:numel(files)
    fpath = fullfile(qc_dir, files{i});
    if ~exist(fpath, 'file')
        warning('File not found: %s (skipping subject)', fpath);
        continue;
    end

    fprintf('\n=== Processing %s ===\n', files{i});
    T = readtable(fpath, 'FileType','text', 'Delimiter','\t', 'TreatAsEmpty',{'NA','na',''});
    
    % Ensure required columns exist (matching the header you provided)
    neededVars = ["subject","session","task","run","n_samples","missing_samples","missing_pct","interpolated_samples","interpolated_pct","missing_reason","loss_rate","loss_event_count","loss_gap_len_mean","loss_gap_len_median","loss_gap_len_std","loss_gap_len_cv","loss_gap_len_p90","loss_gap_len_max","contig_run_len_mean","contig_run_len_std","contig_run_len_cv"];
    missingVars = setdiff(neededVars, string(T.Properties.VariableNames));
    if ~isempty(missingVars)
        error('File %s is missing columns: %s', files{i}, strjoin(missingVars, ', '));
    end

    % Convert numeric columns that might have been read as text to double
    numericVars = ["n_samples","missing_samples","missing_pct","interpolated_samples","interpolated_pct","loss_rate","loss_event_count","loss_gap_len_mean","loss_gap_len_median","loss_gap_len_std","loss_gap_len_cv","loss_gap_len_p90","loss_gap_len_max","contig_run_len_mean","contig_run_len_std","contig_run_len_cv"];
    for v = numericVars
        if ~isnumeric(T.(v))
            T.(v) = str2double(string(T.(v)));
        end
    end

    %% === Overall (all runs combined) ===
    overall = struct();
    overall.subject           = unique(string(T.subject));
    overall.n_runs_total      = height(T);
    overall.tasks_unique      = strjoin(unique(string(T.task)), ', ');
    % Mean & standard deviation
    overall.missing_pct_mean  = mean(T.missing_pct, 'omitnan');
    overall.missing_pct_sd    = std(T.missing_pct,  'omitnan');
    overall.loss_rate_mean    = mean(T.loss_rate,   'omitnan');
    overall.loss_rate_sd      = std(T.loss_rate,    'omitnan');
    overall.loss_gap_mean_mean = mean(T.loss_gap_len_mean, 'omitnan');
    overall.loss_gap_mean_sd   = std(T.loss_gap_len_mean,  'omitnan');
    overall.contig_mean_mean   = mean(T.contig_run_len_mean, 'omitnan');
    overall.contig_mean_sd     = std(T.contig_run_len_mean,  'omitnan');

    % Consistency check (missing_pct vs loss_rate)
    diff_vec = T.missing_pct - T.loss_rate;
    overall.missing_vs_lossrate_mean_diff = mean(diff_vec, 'omitnan');
    overall.missing_vs_lossrate_abs_mean  = mean(abs(diff_vec), 'omitnan');
    overall.missing_vs_lossrate_sd_diff   = std(diff_vec, 'omitnan');
    overall.missing_vs_lossrate_max_abs   = max(abs(diff_vec), [], 'omitnan');

    % Convert to table and save
    overall_tbl = struct2table(overall);
    writetable(overall_tbl, fullfile(out_dir, replace(files{i}, '.tsv', '_overall_stats.tsv')), 'FileType','text','Delimiter','\t');

    %% === Group statistics by task ===
    % Compute number of runs per task and mean/SD of four metrics
    groupVars = "task";
    statsVars = ["missing_pct","loss_rate","loss_gap_len_mean","contig_run_len_mean"];
    % groupsummary will produce mean and std columns
    byTask_mean = groupsummary(T, groupVars, "mean", statsVars);
    byTask_std  = groupsummary(T, groupVars, "std",  statsVars);

    % Merge mean and std (aligned by task)
    byTask = byTask_mean(:, ["task","GroupCount"]);
    byTask.Properties.VariableNames{'GroupCount'} = 'n_runs';

    % Append mean columns
    byTask.missing_pct_mean       = byTask_mean.("mean_missing_pct");
    byTask.loss_rate_mean         = byTask_mean.("mean_loss_rate");
    byTask.loss_gap_len_mean_mean = byTask_mean.("mean_loss_gap_len_mean");
    byTask.contig_run_len_mean_mean = byTask_mean.("mean_contig_run_len_mean");

    % Append sd columns
    byTask.missing_pct_sd         = byTask_std.("std_missing_pct");
    byTask.loss_rate_sd           = byTask_std.("std_loss_rate");
    byTask.loss_gap_len_mean_sd   = byTask_std.("std_loss_gap_len_mean");
    byTask.contig_run_len_mean_sd = byTask_std.("std_contig_run_len_mean");

    % Consistency checks (within-task difference metrics)
    taskList = byTask.task;
    miss_mean_diff   = nan(height(byTask),1);
    miss_abs_mean    = nan(height(byTask),1);
    miss_sd_diff     = nan(height(byTask),1);
    miss_max_abs     = nan(height(byTask),1);
    for k = 1:numel(taskList)
        idx = strcmp(string(T.task), string(taskList{k}));
        d   = T.missing_pct(idx) - T.loss_rate(idx);
        miss_mean_diff(k) = mean(d, 'omitnan');
        miss_abs_mean(k)  = mean(abs(d), 'omitnan');
        miss_sd_diff(k)   = std(d, 'omitnan');
        miss_max_abs(k)   = max(abs(d), [], 'omitnan');
    end
    byTask.missing_vs_lossrate_mean_diff = miss_mean_diff;
    byTask.missing_vs_lossrate_abs_mean  = miss_abs_mean;
    byTask.missing_vs_lossrate_sd_diff   = miss_sd_diff;
    byTask.missing_vs_lossrate_max_abs   = miss_max_abs;

    % Save
    writetable(byTask, fullfile(out_dir, replace(files{i}, '.tsv', '_byTask_stats.tsv')), 'FileType','text','Delimiter','\t');

    %% === Runs list (optional: for checking and tracking) ===
    % Keep key info: subject/session/task/run and four metrics
    runs_view = T(:, {'subject','session','task','run','missing_pct','loss_rate','loss_gap_len_mean','contig_run_len_mean'});
    % Sort by task and run
    runs_view = sortrows(runs_view, {'task','run'});
    writetable(runs_view, fullfile(out_dir, replace(files{i}, '.tsv', '_runs_view.tsv')), 'FileType','text','Delimiter','\t');

    %% Console summary
    fprintf('Subject: %s | Runs: %d\n', overall.subject, overall.n_runs_total);
    fprintf('Overall missing_pct mean±sd: %.4f ± %.4f\n', overall.missing_pct_mean, overall.missing_pct_sd);
    fprintf('Overall loss_rate   mean±sd: %.4f ± %.4f\n', overall.loss_rate_mean,   overall.loss_rate_sd);
    fprintf('Overall loss_gap_len_mean (per-run mean) mean±sd: %.4f ± %.4f\n', overall.loss_gap_mean_mean, overall.loss_gap_mean_sd);
    fprintf('Overall contig_run_len_mean (per-run mean) mean±sd: %.4f ± %.4f\n', overall.contig_mean_mean, overall.contig_mean_sd);
end

fprintf('\nStatistics complete. Results written to: %s\n', out_dir);
end
