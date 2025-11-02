function [ feat_cell, feat_params ] = featwrapper_calculate_band_power( data_st, feat_params, convert_params )
% Calculate power/SCP features
% In order to reduce memory usage, preprocessing parameters can be specified
% Generate power/SCP features
% However, preprocessing parameters can be specified to reduce memory usage.
% Usage:
%   [ feat_cell, feat_params ] = featwrapper_calculate_band_power( data_st, feat_params )
%   [ feat_cell, feat_params ] = featwrapper_calculate_band_power( data_st, feat_params, convert_params )
% Input:
%   data_st
%     .signals                  raw data (time * channel * trial)
%     .sampling_rate            sampling rate of data
%     .channel_names            channel names of data (1 * channels)
%   feat_params
%     .window_fcn               (option) name of window function ('hamming','rectangular')
%                                 default is hamming window.
%     .n_fft                    (option) number of time point for FFT
%                                 default is next power of 2 from time length of data
%     .unit                     (option) unit of result (spectral_density). If input unit is V
%                                 'psd' : power spectral density [V^2/Hz]
%                                 'asd' : amplitude spectral density [V/sqrt(Hz)]
%                                 'bin' : no normalisation [V^2]
%                                 default is 'psd'
%     .cutoff_freq              band definition (number of band * 2)
%                               set frequency range in following example formats
%                                 SCP           : [0 0]
%                                 band-pass     : [8 13]
%                                 low-pass      : [0 8] (be careful as DC component is also included during averaging)
%                                 high-pass     : [80 inf]
%                                 band-reject   : [13 8]
%     .freq_sel                 method to choose freqeuncy bin ('exact','round')
%                                 'exact'       : use frequency bin exactly in frequency bound
%                                 'round'       : use frequency bin between nearest frequency bound
%                                 default is 'exact'.
%   convert_params              conversion parameter
%     .method                   name for conversion function
%                               for other fields, see documents of the conversion functions
%     .sequential_conversion    (option) if true, features are calculated for each channel/vertex, and then concatenated to reduce memory usage
%                                 default is false
% 
% Output:
%   feat_cell           features in cell array ({trial * dim})
%   feat_params
%     .signal_len       signal length used to calculate features
% 
% If signal length is already stored, check that it matches the current data length
if isfield(feat_params,'signal_len') && (size(data_st.signals,1) ~= feat_params.signal_len)
    error('%s: time length of data differs from previous calculation',mfilename());
end
feat_params.signal_len = size(data_st.signals,1);

if ~exist('convert_params','var')
    % If convert_params does not exist, compute directly
    [feat_cell,feat_params] = featwrapper_calculate_band_power_process(data_st,feat_params);
    return;
end

if ~isfield(convert_params,'sequential_conversion') || (convert_params.sequential_conversion~=true)
    % Apply convert_params to the whole data, then compute features
    data_st = feval(convert_params.method,'convert_once',data_st,convert_params);
    [feat_cell,feat_params] = featwrapper_calculate_band_power_process(data_st,feat_params);
    return;
end

% Sequential conversion requested: perform conversion and feature calculation per channel/vertex
% First, obtain the number of sequential calls required
seq_num = feval(convert_params.method,'sequential_proc_num',data_st,convert_params);

feat_cells = cell(1,seq_num);
for seq_i=1:seq_num
    [data_st_tmp,convert_params] = feval(convert_params.method,'convert_sequential',data_st,convert_params,[seq_i]);
    [feat_cells{seq_i},feat_params] = featwrapper_calculate_band_power_process(data_st_tmp,feat_params);
end

% Concatenate the generated features
feat_cell = cell(1,length(feat_cells{1}));
for feat_i=1:length(feat_cells{1})
    feat_cell{feat_i} = cellfun(@(x) x{feat_i},feat_cells,'UniformOutput',false);
    feat_cell{feat_i} = cat(2,feat_cell{feat_i}{:});
end

end
