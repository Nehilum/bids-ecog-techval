function [ timef_st, timef_params ] = sigproc_calculate_timef( data_st, timef_params )
% sigproc_perform_timef performs time-frequency analysis
% Usage :
%   [ timef_st, timef_params ] = sigproc_calculate_timef( data_st, timef_params )
% Output:
%   timef_st
%     .ersp               ersp (time * frequency * channel * trial)
%     .itc
%     .powbase
%     .times
%     .freqs
%     .erspboot
%     .itcboot
%   timef_params
% Input :
%   data_st
%     .signals            signal (time * channel * trial)
%     .sampling_rate      sampling rate of data
%   timef_params
%     .trial_average      (option) calculate trial-averaged ersp
%     .channel_average    (option) calculate chanel-averagd ersp
%     .time_range         (option) time range of the data (ms). If not specified, time of the first sample will be set to zero. ([t_min t_max])
%                          c.f. epochlim of newtimef function
%     .cycles             (option) method for time-frequency decomposition (default: 0)
%                          c.f. cycles of newtimef function
%     (Other fields are directly passed to newtimef function. Recommended fields are shown below)
%     .freqs              [min max] frequency limits. (default [minfreq 50])
%     .baseline           Spectral baseline end-time (in ms). A [min max] range may also be entered. (default: No baseline)
%     .winsize            If cycles==0: data subwindow length (fastest, 2^n<frames);
% 
% Note:
%   typical addpath commands are follows:
%     % eeglab newtimef
%     addpath('/work/toolbox/matlab/eeglab13_5_4b/functions/timefreqfunc');
%     addpath('/work/toolbox/matlab/eeglab13_5_4b/functions/sigprocfunc');
%     addpath('/work/toolbox/matlab/eeglab13_5_4b/functions/adminfunc');
%     addpath('/work/toolbox/matlab/eeglab13_5_4b/functions/guifunc');
%     addpath('/work/toolbox/matlab/eeglab13_5_4b/functions/popfunc');

% set default parameters for averaging
if ~isfield(timef_params,'trial_average')
    timef_params.trial_average = false;
end
if ~isfield(timef_params,'channel_average')
    timef_params.channel_average = false;
end
if ~isfield(timef_params,'time_range')
    timef_params.time_range = [0 (size(data_st.signals,1)-1)/data_st.sampling_rate] * 1000;
end
if ~isfield(timef_params,'cycles')
    timef_params.cycles = 0;
end

% set default parameters for newtimef
if ~isfield(timef_params,'plotersp')
    timef_params.plotersp = 'off';
end
if ~isfield(timef_params,'plotitc')
    timef_params.plotitc = 'off';
end

% create parameter list for newtimef()
param_list = rmfield(timef_params,{'trial_average','channel_average','time_range','cycles'});
param_list = [fieldnames(param_list) struct2cell(param_list)]';

trial_num = size(data_st.signals,3);
ch_num = size(data_st.signals,2);

if (timef_params.trial_average)
    if (timef_params.channel_average)
        % trial and channel average
        [ersp,itc,powbase,times,freqs,erspboot,itcboot] = newtimef(data_st.signals(:)',size(data_st.signals,1),timef_params.time_range,data_st.sampling_rate,timef_params.cycles,param_list{:});
        timef_st.ersp = ersp;
    else
        % trial_average
        ersp = cell(1,ch_num);
        for ch_i=1:ch_num
            [ersp{ch_i},itc,powbase,times,freqs,erspboot,itcboot] = newtimef(reshape(data_st.signals(:,ch_i,:),1,[]),size(data_st.signals,1),timef_params.time_range,data_st.sampling_rate,timef_params.cycles,param_list{:});
        end
        timef_st.ersp = cat(3,ersp{:});
    end
else
    if (timef_params.channel_average)
        % channel average
        ersp = cell(1,trial_num);
        for trial_i=1:trial_num
            [ersp{trial_i},itc,powbase,times,freqs,erspboot,itcboot] = newtimef(reshape(data_st.signals(:,:,trial_i),1,[]),size(data_st.signals,1),timef_params.time_range,data_st.sampling_rate,timef_params.cycles,param_list{:});
        end
        timef_st.ersp = cat(4,ersp{:});
    else
        % no averaging
        ersp = cell(1,trial_num);
        for trial_i=1:trial_num
            ersp{trial_i} = cell(1,ch_num);
            for ch_i=1:ch_num
                [ersp{trial_i}{ch_i},itc,powbase,times,freqs,erspboot,itcboot] = newtimef(reshape(data_st.signals(:,ch_i,trial_i),1,[]),size(data_st.signals,1),timef_params.time_range,data_st.sampling_rate,timef_params.cycles,param_list{:});
            end
            ersp{trial_i} = cat(3,ersp{trial_i}{:});
        end
        timef_st.ersp = cat(4,ersp{:});
    end
end

timef_st.itc        = itc;
timef_st.powbase    = powbase;
timef_st.times      = times;
timef_st.freqs      = freqs;
timef_st.erspboot   = erspboot;
timef_st.itcboot    = itcboot;
