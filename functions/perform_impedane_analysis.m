function perform_impedane_analysis(Dir, subject_config, result_folder)

if ~isfolder(result_folder)
    mkdir(result_folder);
end

data_fn = fullfile(result_folder, ['impedance_', subject_config.bidsID, '.mat']);

if isfile(data_fn)
    load(data_fn, 'impedance_data')
else
    % Load impedance data
    impedance_data = load_impedance_data(Dir.bids_root, subject_config);
    
    % Save impedance data
    save(data_fn, 'impedance_data');
end
% Visualize Impedance Change
create_plot_impedance(impedance_data, subject_config, result_folder);
end