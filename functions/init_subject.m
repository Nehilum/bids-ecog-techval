function subject_config = init_subject(subject_name)
    % init_config - Read and return the specified subject's configuration from the config file.
    %
    % Outputs:
    %   subject_config (struct)    Configuration struct for the specified subject

    json_file_path = fullfile('..', 'subject_config.json'); 

    fid = fopen(json_file_path);
    raw = fread(fid, inf);
    fclose(fid);
    str = char(raw');
    config = jsondecode(str); 
   
    % Check whether the subject exists
    if isfield(config.subjects, subject_name)
        subject_config = config.subjects.(subject_name);  % Extract subject configuration
    else
        error('Subject "%s" not found in the configuration file.', subject_name);
    end
end
