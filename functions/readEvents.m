function events = readEvents(eventSavePath, sampling_rate)
% Read events from events files

eventsFileId = fopen(eventSavePath, 'r');
if eventsFileId == -1
    error('Could not open file %s for reading.', eventSavePath);
end
% Read the first line (title) and ignore it
fgetl(eventsFileId);
% Initialize the events structure
events = struct('indices', [], 'duration', []);

% Read the rest of the file line by line
while ~feof(eventsFileId)
    line = fgetl(eventsFileId);
    if ischar(line)
        values = strsplit(line, '\t');
        event_onset = round(str2double(values{1}) * sampling_rate);
        event_duration = round(str2double(values{2}) * sampling_rate);
        events.indices = [events.indices; event_onset];
        events.duration = [events.duration; event_duration];
    end
end

% Close the file
fclose(eventsFileId);
end