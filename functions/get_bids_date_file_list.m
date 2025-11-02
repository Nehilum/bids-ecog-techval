function date_file_list = get_bids_date_file_list(bids_root, subject_config, task_type)
% get_bids_date_file_list - Return BIDS data file paths aggregated by date (ieeg.edf and *_events.tsv)
%
% Inputs:
%   bids_root          - BIDS root directory
%   subject_config     - struct containing at minimum:
%       .bidsID        - string, e.g. 'M01' (no 'sub-' prefix; this function will prepend 'sub-')
%       .OperationDay  - operation day string 'yyyymmdd' (used like python get_post_op_day second arg)
%       .start_date    - start date 'yyyymmdd'
%       .end_date      - end date 'yyyymmdd'
%   task_type          - cell array of task names as they appear in BIDS filenames (e.g. {'rest','pressing'})
%
% Output:
%   date_file_list(i).date        - 'yyyymmdd'
%   date_file_list(i).file_paths{j}.data   - full path to the BIDS EDF file
%   date_file_list(i).file_paths{j}.events - corresponding *_events.tsv path (if exists)

% Prepare basic variables
sub_id    = subject_config.bidsID;
sub_dir = ['sub-' sub_id];
if ~isfield(subject_config,'OperationDay') || isempty(subject_config.OperationDay)
    error('subject_config.OperationDay is required (Day0).');
end
opDay = datetime(subject_config.OperationDay, 'InputFormat','yyyyMMdd');

% ---- Find all ses-day* folders ----
[ses_dirs, dayNums] = find_ses_day_folders(bids_root, sub_dir);

if isempty(ses_dirs)
    warning('No session folders found under %s', fullfile(bids_root, sub_dir));
    return;
end

% ---- Iterate sessions ----
date_file_list = struct('date', {}, 'file_paths', {});

idx = 0;
for i_dir = 1:numel(ses_dirs)
    sesPath = fullfile(ses_dirs(i_dir).folder, ses_dirs(i_dir).name, 'ieeg');
    
    % Collect all runs matching the tasks for this day (any run-XX)
    tmp_paths = {};
    for k = 1:numel(task_type)
        tname = task_type{k};
        ses_id = sprintf('day%02d', dayNums(i_dir)); 
        % Filename pattern: sub-<sub>_ses-<ses>_task-<task>_run-??_ieeg.edf
        patt = sprintf('sub-%s_ses-%s_task-%s_run-*_ieeg.edf', sub_id, ses_id, tname);
        edf_list = dir(fullfile(sesPath, patt));
        if isempty(edf_list), continue; end
        
        for m = 1:numel(edf_list)
            edf_fp = fullfile(edf_list(m).folder, edf_list(m).name);
            base = erase(edf_list(m).name, '_ieeg.edf');  % base name without suffix
            % Corresponding events file is usually the same base with '_events.tsv' in the same directory (common BIDS layout)
            events_fp = fullfile(sesPath, [base '_events.tsv']);
            if ~isfile(events_fp)
                events_fp = '';
            end
            tmp_paths{end+1} = struct('events', events_fp, 'data', edf_fp); 
        end
    end
    
    if ~isempty(tmp_paths)
        idx = idx + 1;
        sessionDate = dateshift(opDay + days(dayNums(i_dir)), 'start', 'day');
        dateStr = datestr(sessionDate, 'yyyymmdd');
        date_file_list(idx).date = dateStr;
        date_file_list(idx).file_paths = tmp_paths;
    end
end
end