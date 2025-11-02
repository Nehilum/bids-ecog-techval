function summarize_tasks(bids_root)

summary_dir = fullfile(bids_root, 'derivatives', 'summary');
in_tsv      = fullfile(summary_dir, 'task_summary.tsv');
out_tsv     = fullfile('..', 'results', 'stats', 'task_stats.tsv');

%% === Load ===
opts = detectImportOptions(in_tsv, 'FileType', 'text', 'Delimiter', '\t');
% Force types: strings for certain variables, trial_number as double
mustStr = {'subject','session','task','run','events_tsv'};
for i = 1:numel(mustStr)
    if any(strcmp(opts.VariableNames, mustStr{i}))
        opts = setvartype(opts, mustStr{i}, 'string');
    end
end
if any(strcmp(opts.VariableNames, 'trial_number'))
    opts = setvartype(opts, 'trial_number', 'double');
end
T = readtable(in_tsv, opts);

% Basic cleaning
T = rmmissing(T, 'DataVariables', {'subject','task'});   % Ensure grouping keys exist
if ~ismember('session', T.Properties.VariableNames), T.session = strings(height(T),1); end
if ~ismember('run',     T.Properties.VariableNames), T.run     = strings(height(T),1); end
if ~ismember('trial_number', T.Properties.VariableNames), T.trial_number = NaN(height(T),1); end

%% === Per-subject totals for frequency denominators ===
[subG, subKeys] = findgroups(T.subject);

% Number of unique sessions per subject
totSess_perSub = splitapply(@(s) numel(unique(s)), T.session, subG);

% Number of runs per subject (counting rows; to count unique runs use unique(run))
totRuns_perSub = splitapply(@numel, T.run, subG);

% Make a lookup table
SubTotalTbl = table(subKeys, totSess_perSub, totRuns_perSub, ...
    'VariableNames', {'subject','TotalSessions_Subject','TotalRuns_Subject'});

%% === subject × task statistics ===
[grp, key_subject, key_task] = findgroups(T.subject, T.task);

% Number of unique sessions for each subject×task
numSessions = splitapply(@(s) numel(unique(s)), T.session, grp);

% Number of runs for each subject×task (counting rows; for unique runs use @(r) numel(unique(r)))
numRuns = splitapply(@numel, T.run, grp);

% Average trial_number per run for each subject×task
avgTrials = splitapply(@(x) mean(x,'omitnan'), T.trial_number, grp);

Stats = table(key_subject, key_task, numSessions, numRuns, avgTrials, ...
    'VariableNames', {'subject','task','Number_of_Sessions','Number_of_Runs','Average_Trials_per_Run'});

%% === Compute frequencies ===
Stats = outerjoin(Stats, SubTotalTbl, 'Keys','subject', 'MergeKeys', true);

% Frequencies (percent)
Stats.Frequency_of_Sessions_pct = 100 * (Stats.Number_of_Sessions ./ Stats.TotalSessions_Subject);
Stats.Frequency_of_Runs_pct     = 100 * (Stats.Number_of_Runs     ./ Stats.TotalRuns_Subject);

% Arrange column order and numeric formats
Stats = movevars(Stats, {'Frequency_of_Sessions_pct','Frequency_of_Runs_pct'}, 'After', 'Number_of_Runs');

% Optional: round for display (does not affect internal precision)
Stats.Average_Trials_per_Run     = round(Stats.Average_Trials_per_Run, 3);
Stats.Frequency_of_Sessions_pct  = round(Stats.Frequency_of_Sessions_pct, 2);
Stats.Frequency_of_Runs_pct      = round(Stats.Frequency_of_Runs_pct, 2);

% Sort (by subject, task)
Stats = sortrows(Stats, {'subject','task'});

%% === Output ===
% Remove total columns (if you don't want them in the output)
StatsOut = removevars(Stats, {'TotalSessions_Subject','TotalRuns_Subject'});

% Write out as TSV
writetable(StatsOut, out_tsv, 'FileType','text', 'Delimiter','\t');

% Print a preview to the command window
disp('==== Preview of subject × task stats ====');
disp(head(StatsOut, 10));

prettyNames = {'subject','task', ...
    'Number of Sessions','Number of Runs', ...
    'Frequency of Sessions (%)','Frequency of Runs (%)', ...
    'Average Number of Trials per Run'};
StatsPretty = StatsOut;
StatsPretty.Properties.VariableNames = matlab.lang.makeUniqueStrings( ...
    {'subject','task','Number_of_Sessions','Number_of_Runs', ...
     'Frequency_of_Sessions_pct','Frequency_of_Runs_pct', ...
     'Average_Trials_per_Run'});
% Write prettier header names to the file
fid = fopen(out_tsv, 'w');
fprintf(fid, '%s\t%s\t%s\t%s\t%s\t%s\t%s\n', prettyNames{:});
fmt = "%s\t%s\t%d\t%d\t%.2f\t%.2f\t%.3f\n";
for i = 1:height(StatsOut)
    fprintf(fid, fmt, string(StatsOut.subject(i)), string(StatsOut.task(i)), ...
        StatsOut.Number_of_Sessions(i), StatsOut.Number_of_Runs(i), ...
        StatsOut.Frequency_of_Sessions_pct(i), StatsOut.Frequency_of_Runs_pct(i), ...
        StatsOut.Average_Trials_per_Run(i));
end
fclose(fid);
disp("Saved stats to: " + out_tsv);
