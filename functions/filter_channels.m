function filtered_channels = filter_channels(channel_names, keywords, broken_channels, reference_channels)
    % filter_channels - Filter channel names by keyword and exclude broken channels
    % Optionally exclude reference channels as well.
    %
    % Inputs:
    %   channel_names      - cell array of all channel names
    %   keywords           - cell array of keywords to match (e.g. 'CH', 'TR')
    %   broken_channels    - cell array of channels to exclude (broken channels)
    %   reference_channels - (optional) cell array of reference channels to exclude
    %
    % Output:
    %   filtered_channels  - filtered channel names with broken and optional reference channels removed
    
    % If reference channels are not provided, default to empty
    if nargin < 4
        reference_channels = {};
    end
    
    % Initialize output cell array
    filtered_channels = {};
    
    % Iterate over each channel name
    for i = 1:length(channel_names)
        channel_name = channel_names{i};
        
        % Check if the channel name contains any of the keywords
        matches_keyword = any(cellfun(@(kw) contains(channel_name, kw), keywords));
        
        % Ensure the channel matches keywords and is not in broken or reference lists (exact match)
        if matches_keyword && ~ismember(channel_name, broken_channels) && ~ismember(channel_name, reference_channels)
            filtered_channels{end+1} = channel_name;  % add to result list
        end
    end
end

