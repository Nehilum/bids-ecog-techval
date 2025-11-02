function [] = figfunc_create_colourbar( save_fpath, bar_st )
% Create legend with colourbar
% Usage:
%   [] = figfunc_create_colourbar( save_fpath, bar_st )
% Input:
%   save_fpath  file name to save
%   bar_st
%     .bar_dir          direction of colourbar 'horizontal' or 'vertical'
%     .bar_size         size of colorbar in cm (1 * 2)
%     .cmap             colour map (N * 3)
%     .label_indices    indices in colour map to write labels (1 * M)
%     .label_text       texts to be written at label_indices (in 1 * M cell array)
%     .label2bar_dist   distance between label and colorbar (cm)
%     .label_params     parameters for labels (specify as {'FontSize',5,'FontName','Arial',...})
%     .legend_text      text for legend
%     .legend2bar_dist  distance between legend and colorbar (cm)
%     .legend_params    parameters for legend (specify as {'FontSize',5,'FontName','Arial',...})
%     .dpi              dpi

% Default parameters change slightly depending on colourbar orientation, so set them here
if strcmpi(bar_st.bar_dir,'horizontal')
    is_horizontal = true;
    label_default_params = {'HorizontalAlignment','center','VerticalAlignment','cap','Visible','on'};
    lagend_default_params = {'HorizontalAlignment','center','VerticalAlignment','bottom','Visible','on'};
elseif strcmpi(bar_st.bar_dir,'vertical')
    is_horizontal = false;
    label_default_params = {'HorizontalAlignment','left','VerticalAlignment','middle','Visible','on'};
    lagend_default_params = {'HorizontalAlignment','center','VerticalAlignment','top','Rotation',90,'Visible','on'};
else
    error('%s: bar_st.bar_dir must be ''horizontal'' or ''vertical''',mfilename());
end
% Also set default font parameters
label_default_params = [label_default_params {'FontSize',5,'FontName','Arial','FontWeight','normal'}];
lagend_default_params = [lagend_default_params {'FontSize',7,'FontName','Arial','FontWeight','normal'}];

f = figure();

% Create the colourbar
% The built-in colourbar creates borders, so create it manually
ax_colour = axes('Position',[0.4 0.4 0.2 0.2]);
if is_horizontal
    imagesc([1:size(bar_st.cmap,1)],[1 size(bar_st.cmap,1)]);
    xlim([1.5 (size(bar_st.cmap,1)-0.5)]);
else
    imagesc([1:size(bar_st.cmap,1)]',[1 size(bar_st.cmap,1)]);
    set(ax_colour,'YDir','normal');
    ylim([1.5 (size(bar_st.cmap,1)-0.5)]);
end
colormap(bar_st.cmap);
axis off;

% Create an axes to write text directly onto the figure
ax_child = axes('Position',[0 0 1 1],'Unit','normalized');
set(ax_child,'Visible','off');

h_labels = nan(1,length(bar_st.label_text));
for label_i=1:length(bar_st.label_text)
    % Set a minimal set of default options
    h_labels(label_i) = text('Position',[0.5 0.5],'String',bar_st.label_text{label_i});
    % Apply default values
    set(h_labels(label_i),label_default_params{:});
    % Apply user-specified parameters
    set(h_labels(label_i),bar_st.label_params{:});
end
h_legend = text('Position',[0.5 0.5],'String',bar_st.legend_text);
% Apply default values
set(h_legend,lagend_default_params{:});
% Apply user-specified parameters
set(h_legend,bar_st.legend_params{:});

% Get dimensions of labels and legend
set(h_labels,'Units','centimeters');
label_size = get(h_labels,'Extent');
label_size = cellfun(@(x) x(3:4),label_size,'UniformOutput',false);
set(h_labels,'Units','data');

set(h_legend,'Units','centimeters');
legend_size = get(h_legend,'Extent');
legend_size = legend_size(3:4);
set(h_legend,'Units','data');

% Compute maximum label height and width
label_max_h = max(cellfun(@(x) x(2),label_size,'UniformOutput',true));
label_max_w = max(cellfun(@(x) x(1),label_size,'UniformOutput',true));

% Determine figure size and positions of elements
if is_horizontal
    fig_w = max(bar_st.bar_size(1)+label_max_w,legend_size(1));
    fig_h = legend_size(2) + bar_st.legend2bar_dist + bar_st.bar_size(2) + bar_st.label2bar_dist + label_max_h;
    set(f,'PaperUnits','centimeters');
    set(f,'PaperPosition',[0 0 fig_w fig_h]);
    
    fig_w_offset = (fig_w - bar_st.bar_size(1)) / (2 * fig_w); % Offset to left edge of colourbar (normalized units)
    set(ax_colour,'Position',[fig_w_offset ((bar_st.label2bar_dist + label_max_h)/fig_h) (bar_st.bar_size(1)/fig_w) (bar_st.bar_size(2)/fig_h)]);
    
    update_position(h_legend,[0.5 ((bar_st.legend2bar_dist + bar_st.bar_size(2) + bar_st.label2bar_dist + label_max_h)/fig_h)]);
    
    for label_i=1:length(bar_st.label_text)
        update_position(h_labels(label_i),[(fig_w_offset+bar_st.bar_size(1)*(bar_st.label_indices(label_i)-1)/((size(bar_st.cmap,1)-1)*fig_w)) (label_max_h/fig_h)]);
    end
else
    fig_w = legend_size(1) + bar_st.legend2bar_dist + bar_st.bar_size(1) + bar_st.label2bar_dist + label_max_w;
    fig_h = max(bar_st.bar_size(2)+label_max_h,legend_size(2));
    set(f,'PaperUnits','centimeters');
    set(f,'PaperPosition',[0 0 fig_w fig_h]);
    
    fig_h_offset = (fig_h - bar_st.bar_size(2)) / (2 * fig_h); % Offset to bottom edge of colourbar (normalized units)
    set(ax_colour,'Position',[((legend_size(1) + bar_st.legend2bar_dist)/fig_w) fig_h_offset (bar_st.bar_size(1)/fig_w) (bar_st.bar_size(2)/fig_h)]);
    
    update_position(h_legend,[0 0.5]);
    
    for label_i=1:length(bar_st.label_text)
        update_position(h_labels(label_i),[((legend_size(1) + bar_st.legend2bar_dist + bar_st.bar_size(1) + bar_st.label2bar_dist)/fig_w) (fig_h_offset+bar_st.bar_size(2)*(bar_st.label_indices(label_i)-1)/((size(bar_st.cmap,1)-1)*fig_h))]);
    end
end

if endsWith(save_fpath,'.png')
    print(save_fpath,'-dpng',sprintf('-r%d',bar_st.dpi));
else
    error('%s: unknown extension to save',mfilename());
end


close(f);
end

function [] = update_position( h, pos )
% Update position without changing the size
tmp_pos = get(h,'Position');
tmp_pos(1:2) = pos;
set(h,'Position',tmp_pos);
end