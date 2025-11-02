function [data_z_st, data_mean_st] = normalize_data(data_st, timewindow, taskType)
signals = data_st.signals;
if strcmp(taskType, 'sep')
    norm_baseline = [(timewindow - 30) : (timewindow - 1)];
elseif strcmp(taskType, 'listening')
    norm_baseline = [(timewindow - 1000) : (timewindow - 1)];
elseif strcmp(taskType, 'pressing')
    norm_baseline = [(timewindow - 1000) : (timewindow - 501)];
end
signals_norm = (signals - mean(signals(norm_baseline,:,:))) ./ std(signals(norm_baseline,:,:), 0, 1);
data_z_st = data_st; % Copy structure to retain metadata
data_z_st.signals = signals_norm;

data_mean_st = data_st;
data_mean_st.signals = signals - mean(signals(norm_baseline,:,:));
end