function [ses_dirs, dayNums] = find_ses_day_folders(bids_root, sub_dir)
%FIND_SES_DAY_FOLDERS  Locate and sort BIDS sessions matching ses-day*
%   [ses_dirs, dayNums] = find_ses_day_folders(bids_root, sub_dir)
%   - ses_dirs: result of dir() (directories only, sorted by day ascending)
%   - dayNums : numeric surgical-day offsets aligned with ses_dirs

    ses_glob = fullfile(bids_root, sub_dir, 'ses-day*');
    ses_dirs = dir(ses_glob);
    ses_dirs = ses_dirs([ses_dirs.isdir]);

    % Parse day numbers
    dayNums = nan(numel(ses_dirs),1);
    for i = 1:numel(ses_dirs)
        tok = regexp(ses_dirs(i).name, '^ses-day(\d+)$', 'tokens', 'once');
        if ~isempty(tok)
            dayNums(i) = str2double(tok{1});
        end
    end

    % Keep only valid days and sort in ascending order
    valid = ~isnan(dayNums);
    ses_dirs = ses_dirs(valid);
    dayNums  = dayNums(valid);
    [dayNums, order] = sort(dayNums, 'ascend');
    ses_dirs = ses_dirs(order);
end
