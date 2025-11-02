function varargout = sigproc_preprocess_referencing( proc_type, data_st, convert_params, channel_indices )
% Extract specified channels from the signal (data_st) and subtract the mean (common-average).
% If the channel specification is 2xn, subtract the lower row channel from the upper row channel (bipolar).
% Usage:
%   [ seq_num ] = sigproc_preprocess_referencing('sequential_proc_num', data_st, convert_params)
%   [ data_st, convert_params ] = sigproc_preprocess_referencing('convert_once', data_st, convert_params)
%   [ data_st, convert_params ] = sigproc_preprocess_referencing('convert_sequential', data_st, convert_params, channel_indices)
% Input:
%   data_st
%     .signals            Data to process ([ time x channels x trials ] array)
%     .channel_names      Channel names ({ 1 x channels } cell array)
%   convert_params
%     .method             Name of the function used for conversion ('sigproc_preprocess_referencing')
%     .channel_names      Channel names to use (common_average: { 1 x channels } cell array, bipolar: { 2 x channels } cell array)
%     .ignore_channels    (option) Channel names to ignore ({ 1 x channels } cell array)
%   channel_indices       Indices for sequential processing ([ 1 x n ] array)
% Output:
%   seq_num               Number of sequential calls
%   data_st
%     .signals            Converted data ([ time x channels x trials ] array)
%     .channel_names      Channel names ({ 1 x channels } cell array)
%   convert_params        Conversion parameters


    %% Decide whether processing is common-average or bipolar.
    if size(convert_params.channel_names,1) == 1
        bipolar_flag = false;
    else
        bipolar_flag = true;
    end

     %% Processing
    switch proc_type
        case 'sequential_proc_num'
            %% Return the number of sequential calls required.
            if bipolar_flag
                varargout{1} = size(convert_params.channel_names,2);
            else
                varargout{1} = length(convert_params.channel_names);
            end
            return;

        case { 'convert_once', 'convert_sequential' }
            %% Perform batch or sequential conversion.
            
            % bipolar
            if bipolar_flag
                % Extract the specified channels.
                if strcmpi(proc_type, 'convert_once')
                    channel_names = convert_params.channel_names;
                else
                    channel_names = convert_params.channel_names(:, channel_indices);
                end
                select_indices = cellfun(@(x) find(strcmp(x, data_st.channel_names)), channel_names, 'UniformOutput', false);
                if any(any(cellfun(@length, select_indices, 'UniformOutput', true) ~= 1))
                    error('%s: some specified channels not found or found multiple times', mfilename());
                end
                select_indices = cell2mat(select_indices);
                
                % Set signals of ignored channels to NaN.
                if isfield(convert_params, 'ignore_channels') && ~isempty(convert_params.ignore_channels)
                    ignore_indices = cellfun(@(x) find(strcmp(x, data_st.channel_names)), convert_params.ignore_channels, 'UniformOutput', true);
                    data_st.signals(:, ignore_indices, :) = nan;
                end
                
                % Subtract reference channel from target channels.
                data_st.signals = data_st.signals(:,select_indices(1,:),:) - data_st.signals(:,select_indices(2,:),:);
                
                % Update channel names.
                data_st.channel_names = strcat(channel_names(1,:), '-', channel_names(2,:));
                
            % common-average
            else
                % Extract the specified channels.
                select_indices = cellfun(@(x) find(strcmp(x, data_st.channel_names)), convert_params.channel_names, 'UniformOutput', false);
                if any(cellfun(@length, select_indices, 'UniformOutput', true) ~= 1)
                    error('%s: some specified channels not found or found multiple times', mfilename());
                end
                select_indices = cell2mat(select_indices);
                data_st.signals = data_st.signals(:, select_indices, :);
                
                % Set signals of ignored channels to NaN.
                if isfield(convert_params, 'ignore_channels') && ~isempty(convert_params.ignore_channels)
                    ignore_indices = ismember(convert_params.channel_names, convert_params.ignore_channels);
                    if any(ignore_indices)
                        data_st.signals(:, ignore_indices, :) = nan;
                    end
                end
                
                % Subtract the mean.
                data_average = nanmean(data_st.signals, 2);
                if strcmpi(proc_type, 'convert_sequential')
                    data_st.signals = data_st.signals(:, channel_indices, :);
                end
                data_st.signals = data_st.signals - repmat(data_average, [1, size(data_st.signals,2), 1]);
                
                % Extract channel names.
                if strcmpi(proc_type, 'convert_once')
                    data_st.channel_names = data_st.channel_names(select_indices);
                else 
                    data_st.channel_names = data_st.channel_names(select_indices(channel_indices));
                end
            end
            
            % Set outputs.
            varargout{1} = data_st;
            varargout{2} = convert_params;
            return;

        otherwise
            error('%s: wrong proc type', mfilename());
    end
end
