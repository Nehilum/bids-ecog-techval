function [ data_st, convert_params_list ] = sigproc_process_run( data_st, convert_params_list )
% Apply various signal processing procedures sequentially to the signal (data_st).
% Usage:
%   [ data_st, convert_params_list ] = sigproc_process_run( data_st, convert_params_list )
% Input:
%   data_st                Signal to process
%   convert_params_list    List of signal processing parameter structures to apply ({1 x n} array)
%     .method              Name of the function to apply
%                          Refer to each function for other parameters
% Output:
%   data_st                Processed signal
%   convert_params_list    Parameter list
% Note:
%   1. Apply functions sigproc_preprocess_*** and sigproc_perform_*** in order.
%   2. sigproc_preprocess_*** is processed with 'convert_once'.


    convert_count = length(convert_params_list);
    for convert_i=1:convert_count
        convert_params = convert_params_list{convert_i};
        
        if strncmp(convert_params.method, 'sigproc_preprocess_', 19)
            % Specify 'convert_once' for 'sigproc_preprocess_***'.
            [data_st, convert_params] = feval(convert_params.method, 'convert_once', data_st, convert_params);
        else
            [data_st, convert_params] = feval(convert_params.method, data_st, convert_params);
        end
        
        convert_params_list{convert_i} = convert_params;
    end

end
