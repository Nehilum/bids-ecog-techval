function [ feat_cell, feat_params ] = featwrapper_calculate_band_power_process( data_st, feat_params )
% Internal function to generate power/SCP features
% This function only computes features; it does not handle channel/kernel processing or referencing.
% Usage:
%   [ feat_cell, feat_params ] = featwrapper_calculate_band_power_process( data_st, feat_params )
% Input:
%   data_st
%     .signals          raw data (time * channel * trial)
%     .sampling_rate    sampling rate of data
%   feat_params
%     .window_fcn       (option) name of window function ('hamming','rectangular')
%                         default is hamming window.
%     .n_fft            (option) number of time point for FFT
%                         default is next power of 2 from time length of data
%     .unit             (option) unit of result (spectral_density). If input unit is V
%                         'psd' : power spectral density [V^2/Hz]
%                         'asd' : amplitude spectral density [V/sqrt(Hz)]
%                         'bin' : no normalisation [V^2]
%                         default is 'psd'
%     .cutoff_freq      band definition (number of band * 2)
%                       set frequency range in following example formats
%                         SCP           : [0 0]
%                         band-pass     : [8 13]
%                         low-pass      : [0 8] (be careful as DC component is also included during averaging)
%                         high-pass     : [80 inf]
%                         band-reject   : [13 8]
%     .freq_sel         method to choose frequency bin ('exact','round')
%                         'exact'       : use frequency bin exactly in frequency bound
%                         'round'       : use frequency bin between nearest frequency bound
%                         default is 'exact'.
% Output:
%   feat_cell           features in cell array ({trial * dim})
%   feat_params
%     .signal_len       signal length used to calculate features
% 
% Note:
%   feat_params.signal_len and feat_params.ignore_channels may be accessed by the online decoder program

feat_num = size(feat_params.cutoff_freq,1);
feat_cell = cell(1,feat_num);

% SCP requires special handling
% When SCP is present, feat_params.cutoff_freq will have a row [0 0]; find it
scp_ind = find(all(feat_params.cutoff_freq==0,2));

if ~isempty(scp_ind)
    % Compute SCP
    % Convert from 1 * channel * trial to trial * channel
    % When the number of trials is 1, squeeze does not work, so use permute
    feat_cell{scp_ind} = permute(mean(data_st.signals,1),[3 2 1]);
    % Prepare storage indices for the remaining features
    freq_ind = [1:(scp_ind-1) (scp_ind+1):feat_num];
    if isempty(freq_ind)
        % If there are no remaining outputs, we're done
        return;
    end
else
    freq_ind = [1:feat_num];
end

% Create fft_params
fft_params = [];
fft_params.window_fcn = feat_params.window_fcn;
fft_params.cutoff_freq = feat_params.cutoff_freq;
fft_params.cutoff_freq(scp_ind,:) = [];
fft_params.freq_sel = feat_params.freq_sel;

if isfield(feat_params,'window_fcn')
    fft_params.window_fcn = feat_params.window_fcn;
end
if isfield(feat_params,'n_fft')
    fft_params.n_fft = feat_params.n_fft;
end
if isfield(feat_params,'unit')
    fft_params.unit = feat_params.unit;
end

% Execute FFT-based band power calculation
[fft_power,fft_params] = sigproc_calculate_band_power(data_st,fft_params);

for band_i=1:size(fft_power,1)
    % Convert from 1 * channel * trial to trial * channel
    % When the number of trials is 1, squeeze does not work, so use permute
    feat_cell{freq_ind(band_i)} = permute(fft_power(band_i,:,:),[3 2 1]);
end

% Write back parameters that may have been updated
feat_params.window_fcn = fft_params.window_fcn;
feat_params.n_fft = fft_params.n_fft;
feat_params.unit = fft_params.unit;
feat_params.cutoff_freq_sel = fft_params.cutoff_freq_sel;

end
