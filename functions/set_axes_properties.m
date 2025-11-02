function set_axes_properties(ax_handle, config)
    % Default settings
    default_config.xlabel = '';
    default_config.ylabel = '';
    default_config.title = '';
    default_config.xlim = [];
    default_config.ylim = [];
    default_config.xticks = [];
    default_config.xticklabels = [];
    default_config.yticks = [];
    default_config.xtick_dist = [];
    default_config.yrotation = 0;
    default_config.xrotation = 0;
    default_config.xticklabels = [];
    default_config.yticklabels = [];
    % Merge default configuration and input configuration
    config = merge_structs(default_config, config);
    
    % Set axis properties
    if ~isempty(config.xlabel)
        xlabel(ax_handle, config.xlabel);
    end
    if ~isempty(config.ylabel)
        ylabel(ax_handle, config.ylabel);
    end
    if ~isempty(config.title)
        title(ax_handle, config.title);
    end
    if ~isempty(config.xlim)
        xlim(ax_handle, config.xlim);
    end
    if ~isempty(config.ylim)
        ylim(ax_handle, config.ylim);
    end
    if ~isempty(config.xticks)
        set(ax_handle, 'XTick', config.xticks);
    end
    if ~isempty(config.xticklabels)
        set(ax_handle, 'XTickLabel', config.xticklabels);
%         ax_handle.XTickLabelRotation = 30;
    end
    
    if ~isempty(config.yticks)
        set(ax_handle, 'YTick', config.yticks);
    end
    if ~isempty(config.yticklabels)
        set(ax_handle, 'YTickLabel', config.yticklabels);
    end
    if ~isempty(config.yrotation)
        ax_handle.YTickLabelRotation = config.yrotation;
    end
    if ~isempty(config.xrotation)
        ax_handle.XTickLabelRotation = config.xrotation;
    end
    set(ax_handle, 'LabelFontSizeMultiplier', 1);
    if ~isempty(config.xtick_dist)
        xticks = ax_handle.XTick; % Get existing xticks
        xticklabels = ax_handle.XTickLabel; % Get existing xticklabels
        ax_handle.XTickLabel = []; % Clear default x-axis labels
        
        % Manually draw new x-axis labels; offset can be adjusted manually
        for i = 1:length(xticks)
            text(xticks(i), ax_handle.YLim(1) - config.xtick_dist * (ax_handle.YLim(2) - ax_handle.YLim(1)), xticklabels{i}, ...
                'HorizontalAlignment', 'center', 'VerticalAlignment', 'top');
        end
    end
end

function out_struct = merge_structs(default_struct, custom_struct)
    % Merge default struct and custom struct
    out_struct = default_struct;
    fields = fieldnames(custom_struct);
    for i = 1:length(fields)
        out_struct.(fields{i}) = custom_struct.(fields{i});
    end
end
