function impedance_data = load_impedance_data(bids_root, subject_config)
% Load and clean electrode impedances from BIDS iEEG sessions.
% OUTPUT
%   impedance_data: struct array with fields
%       - filepath: path to *_electrodes.tsv file
%       - date:     'yyyymmdd' string (OperationDay + dayNum)
%       - value:    32×1 double, cleaned impedances (Ohms)
%
% INPUTS
%   bids_root (char): path to BIDS dataset root
%   subject_config (struct) with fields:
%       - bidsID: subject ID used in sub-<bidsID> folder
%       - OperationDay: surgery day (char 'yyyymmdd' or datetime)
%       - folderName: subject name used for channel-specific masking

    % ---- get subject id ----
    sub_id = char(string(subject_config.bidsID));
    sub_dir = ['sub-' sub_id];

    % ---- Resolve OperationDay to datetime (Day0) ----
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
    k = 0;
    impedance_data = struct('filepath', {}, 'date', {}, 'value', {});
    for i = 1:numel(ses_dirs)
        sesPath = fullfile(ses_dirs(i).folder, ses_dirs(i).name, 'ieeg');
        
        % Compute calendar date = OperationDay + dayNum
        dayNum = dayNums(i);
        sessionDate = dateshift(opDay + days(dayNum), 'start', 'day');
        dateStr = datestr(sessionDate, 'yyyymmdd');
        
        if ~isfolder(sesPath)
            continue % no ieeg folder
        end
        % find *_electrodes.tsv (expect exactly one)
        tsvs = dir(fullfile(sesPath, '*_electrodes.tsv'));
        if isempty(tsvs)
            warning('No *_electrodes.tsv under %s', sesPath);
            continue
        elseif numel(tsvs) > 1
            warning('Multiple *_electrodes.tsv found under %s', sesPath);
            continue
        end
        tsvPath = fullfile(tsvs(1).folder, tsvs(1).name);

        % Read impedance
        impedance_value = read_impedance(tsvPath);
        if all(isnan(impedance_value))
            fprintf('All 32 impedances are n/a in %s, skipping.\n', tsvPath);
            continue
        end
        
        if strcmp(subject_config.folderName, 'Boss')
            impedance_value(1) = nan;
        else
            impedance_value(26) = nan;
        end
        
        if any(impedance_value>3800)
            [m,~] = find(impedance_value>3800);
            impedance_value(impedance_value>3800) = nan;
            fprintf('Channel %d, impedance > 3800, %s\n', m, dateStr)
        end
        % Reference channels with opposite orientation (exclude)
        impedance_value(11) = nan;
        impedance_value(27) = nan;
        
        k = k + 1;
        impedance_data(k).filepath = tsvPath;
        impedance_data(k).date     = dateStr; 
        impedance_data(k).value    = impedance_value;
    end

    % Sort output by date (already sorted by day, but ensure stable)
    if ~isempty(impedance_data)
        dcell = {impedance_data.date};
        d = datetime(dcell, 'InputFormat','yyyyMMdd');
        assert(issorted(d,'ascend'), 'impedance_data must be sorted by date (ascending).');
    end
end

% ---- get impedance column ----
function vals = read_impedance(tsv_path)
% vals: 32 * 1 double
T = readtable(tsv_path, 'FileType','text', 'Delimiter','\t', 'TextType','string');

% Find impedance column
idx_imp = find(strcmp(T.Properties.VariableNames, 'impedance'), 1);

idx_lab = find(strcmpi(T.Properties.VariableNames, 'name'), 1);
assert(~isempty(idx_lab), 'No "name" column.');
assert(height(T) == 32, 'Expected exactly 32 channels, got %d.', height(T));

labels = upper(string(T.(idx_lab)));
target = "CH" + compose("%02d", 1:32);
assert(isequal(labels(:).', target), 'Name column must be CH01..CH32 in ascending order.');

% Extract and convert to double
raw = T.(idx_imp);
if isstring(raw) || ischar(raw) || iscellstr(raw)
    vals = str2double(string(raw));
else
    vals = double(raw);
end
end