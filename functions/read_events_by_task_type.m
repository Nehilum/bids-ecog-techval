function event_st = read_events_by_task_type(events_fp, task_type, data_st)
% read_events_by_task_type - Read events based on task type.
%
% Inputs:
%   events_fp    - File path to the event file (e.g., .tsv).
%   task_type    - Type of task (e.g., 'rest', 'pressing').
%   data_st      - Struct containing data signals (sample * channel).
%
% Output:
%   event_st     - Struct containing event information (e.g., indices, name, duration).

% Define the class_column mapping for each task type
class_column = struct('sep', 'stim_side', 'word', 'stim_file', 'listening', 'stim_file', ...
    'pressing', 'response_type', 'reaching', 'response_type');

event_st = struct();  % Initialize the event structure

if strcmp(task_type, 'rest')
    % Read events for the 'rest' task
    event_st = readEvents(events_fp, data_st.sampling_rate);
    
    % Validate and preprocess the event structure
    if or(not(isa(event_st.duration, 'double')), event_st.duration == 0)
        error('Invalid event duration or type for rest task.');
    end
    
    % Update event indices
    event_st.duration = 100000;
    event_st.indices = event_st.indices;
else
    % Read events for tasks other than 'rest' (e.g., 'pressing', 'word', etc.)
    tableEvents = readtable(events_fp, 'FileType', 'text', 'Delimiter', '\t');
    
    % Get the correct class column based on task type
    class_column_name = class_column.(task_type);
    
    % Extract class names and onset times
    class_names_tmp = tableEvents.(class_column_name)(~cellfun('isempty', tableEvents.(class_column_name)));
    [~, class_names, ~] = cellfun(@(x) fileparts(x), class_names_tmp, 'UniformOutput', false);
    onset = tableEvents.onset(~cellfun('isempty', tableEvents.(class_column_name)));
    
    % Store event names and indices
    event_st.name = class_names;
    event_st.indices = round(onset * data_st.sampling_rate);  % Convert onset to sample indices

    if isa(tableEvents.response_time, 'double')
        event_st.response_time = tableEvents.response_time;
    end
end
end
