function plot_cluster_height_histogram(cluster_data)
    % plot_cluster_height_histogram displays fitted NPC inter-ring height statistics.

    if isempty(cluster_data) || ~isfield(cluster_data, 'height')
        disp('   No fitted cluster heights available to plot.');
        return;
    end

    heights = vertcat(cluster_data.height);
    heights = heights(isfinite(heights));
    if isempty(heights)
        disp('   No finite fitted cluster heights available to plot.');
        return;
    end

    median_height = median(heights);
    mean_height = mean(heights);
    std_height = std(heights);

    if ~ishandle(905)
        fig = figure(905);
        fig.NumberTitle = 'off';
        fig.Name = 'Fitted NPC height distribution';
    else
        fig = findobj('Type', 'Figure', 'Number', 905);
    end

    figure(fig);
    clf(fig);
    ax = axes('Parent', fig);
    histogram(ax, heights);
    hold(ax, 'on');
    xline(ax, median_height, 'r-', sprintf('median %.2f nm', median_height), 'LineWidth', 1.5);
    xline(ax, mean_height, 'b-', sprintf('mean %.2f nm', mean_height), 'LineWidth', 1.5);

    stats_text = sprintf('median = %.2f nm\nmean = %.2f nm\nstd = %.2f nm\nn = %d', ...
        median_height, mean_height, std_height, numel(heights));
    text(ax, 0.98, 0.95, stats_text, ...
        'Units', 'normalized', ...
        'HorizontalAlignment', 'right', ...
        'VerticalAlignment', 'top', ...
        'BackgroundColor', 'w', ...
        'EdgeColor', [0.7 0.7 0.7]);

    xlabel(ax, 'Fitted inter-ring height (nm)');
    ylabel(ax, 'Cluster count');
    title(ax, 'Fitted NPC height distribution');
    grid(ax, 'on');
    hold(ax, 'off');
end
