function plot_topography_map(plot_data, result_folder, save_fn_root, figure_config)

if isfield(figure_config, 'plot_scale')&&~isempty(figure_config.plot_scale)
    plot_scale = figure_config.plot_scale;
else
    plot_scale_max = ceil(max(plot_data));
    plot_scale_min = floor(min(plot_data));
    plot_scale = [plot_scale_min plot_scale_max];
end
figure_config.bar_st.label_text = cellfun(@(x) sprintf('%g',x),num2cell(plot_scale),'UniformOutput',false);
save_fn = fullfile(result_folder, sprintf('%s.tiff', save_fn_root));
show_elecmap(plot_data, plot_scale, save_fn, figure_config);
figfunc_create_colourbar( fullfile(result_folder, sprintf('%s_cb.png', save_fn_root)), figure_config.bar_st );
end
