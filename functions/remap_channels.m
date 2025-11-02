function remapped_data_st = remap_channels(data_st, subject_config)
% remap_channels - Remap channels back to their actual positions according to RemappedChannels configuration
%
% Inputs:
%   data_st - Original EEG data struct containing fields:
%       data_st.signals       - (timepoints x channels) EEG signal matrix
%       data_st.channel_names - (1 x nChannels) all channel names in the data (column order)
%   subject_config - Subject configuration struct, expected to contain:
%       RemappedChannels - mapping as key-value pairs where keys are actual electrode names
%                          and values are the measured channel names
%       Example:
%         "RemappedChannels": {
%            "CH01": "CH09",  % actual electrode CH01 was measured on channel CH09
%            "CH09": "CH01"   % actual electrode CH09 was measured on channel CH01
%         }
%
% Output:
%   remapped_data_st - Updated EEG data struct with channels remapped to actual electrode positions

% Initialize output as a copy of the input to preserve original data
remapped_data_st = data_st;

% If RemappedChannels exists, perform mapping
if isfield(subject_config, 'RemappedChannels')
    remapped_channels = subject_config.RemappedChannels;
    
    % Iterate over each mapping entry in RemappedChannels
    for actual_channel_cell = fieldnames(remapped_channels)'
        actual_channel = actual_channel_cell{1};  % actual electrode name
        measured_channel = remapped_channels.(actual_channel);  % measured channel name
        
        % Find indices of actual and measured channels in the data
        actual_idx = find(strcmp(data_st.channel_names, actual_channel));
        measured_idx = find(strcmp(data_st.channel_names, measured_channel));
        
        % If both channels are present, copy measured data to the actual channel location
        if ~isempty(actual_idx) && ~isempty(measured_idx)
            remapped_data_st.signals(:, actual_idx) = data_st.signals(:, measured_idx);
        else
            warning('Channel %s or %s not found in the data', actual_channel, measured_channel);
        end
    end
end

end
