function [ data_st, crop_params ] = sigproc_perform_cropping( data_st, crop_params )
% Crop data from another data in series
% Crop data from a continuous recording
% Usage :
%   [ data_st ] = sigproc_perform_cropping( data_st, crop_params )
% Input :
%   data_st
%     .signals          raw data (time * channel * 1)
%   crop_params
%     .method           method name to perform ('sigproc_perform_cropping')
%     .mode             mode to crop data. ('event_duration')
%     --- fields for 'event_duration' ---
%     .event_indices    indices of events (1 * N)
%     .event_duration   duration (in samples) to crop (actual range will be event_indices+[0:(event_duration-1)]) (1 * 1)
% Output:
%   data_st
%     .signals          raw data (time * channel * trial)
%   crop_params

if (size(data_st.signals,3)~=1)
    error('%s: number of trial for input data_st must be 1',mfilename());
end

if ~strcmp(crop_params.mode,'event_duration')
    error('%s: unknown mode',mfilename());
end

% The output structure must be identical to the input except for the 'signals' field
cropped_data_st = rmfield(data_st,'signals');

cropped_data_st.signals = nan([crop_params.event_duration size(data_st.signals,2) length(crop_params.event_indices)]);
for event_i=1:length(crop_params.event_indices)
    cropped_data_st.signals(:,:,event_i) = data_st.signals(crop_params.event_indices(event_i)+[0:(crop_params.event_duration-1)],:,1);
end

data_st = cropped_data_st;
