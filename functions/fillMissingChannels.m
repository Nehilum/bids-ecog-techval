function allEEGSignals = fillMissingChannels(totalChannels, channelNames, EEGSignals)
% fillMissingChannels - Function to fill missing EEG channels with NaN
%
% Syntax:
%   allEEGSignals = fillMissingChannels(totalChannels, channelNames, EEGSignals)
%
% Inputs:
%   totalChannels - (integer) The total number of EEG channels in the recording system.
%                   This is the maximum number of channels to be represented in the output.
%
%   channelNames  - (cell array of strings) A cell array of size [available channels x 1],
%                   where each element is the name of an available channel (e.g., 'CH01', 'CH02').
%                   The channel names follow the format 'CHXX', where 'XX' is a two-digit channel number.
%
%   EEGSignals    - (matrix) A matrix of size [sample size x available channels], where each row corresponds
%                   to an available channel's EEG data. The number of rows matches the number of elements in
%                   `channelNames`, and the number of columns corresponds to the number of signal points (samples).
%
% Output:
%   allEEGSignals - (matrix) A matrix of size [sample size x totalChannels], containing the EEG signals for
%                   all channels. Channels that were not available are filled with NaN values.
%                   The rows correspond to the channel numbers, with unavailable channels represented as NaN.
%
% Description:
%   This function takes the total number of EEG channels, the available channel names, and the EEG signals
%   for those available channels. It outputs a matrix that represents the EEG signals for all channels,
%   filling any missing channels with NaN values. This ensures that all channels are represented when
%   plotting topographs or further analysis, even if some channels were not recorded.

    % Initialize the output matrix with NaN
    allEEGSignals = NaN(size(EEGSignals, 1), totalChannels);
    
    % Iterate through available channels and fill in the corresponding signals
    for i = 1:length(channelNames)
        channelName = channelNames{i};
        
        % Extract channel number from the channel name, assuming format is 'CHXX'
        channelNumber = str2double(channelName(3:4));
        
        % Assign the EEG signals to the correct column in the output matrix
        allEEGSignals(:, channelNumber) = EEGSignals(:, i);
    end
end
