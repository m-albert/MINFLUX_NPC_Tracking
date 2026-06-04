function plot_trace_average_localizations_3D(cluster_data)
    % plot_trace_average_localizations_3D plots one averaged 3D point per trace ID.

    if isempty(cluster_data) || ~isfield(cluster_data, 'tid')
        disp('   No trace IDs available to plot trace-averaged localizations.');
        return;
    end

    loc_all = [];
    tid_all = [];
    cluster_id_all = [];

    for i = 1:numel(cluster_data)
        if isfield(cluster_data, 'loc_norm') && ~isempty(cluster_data(i).loc_norm)
            loc = cluster_data(i).loc_norm;
        elseif isfield(cluster_data, 'loc_nm') && ~isempty(cluster_data(i).loc_nm)
            loc = cluster_data(i).loc_nm;
        else
            continue;
        end

        tid = cluster_data(i).tid(:);
        if isempty(tid)
            continue;
        end

        if size(loc, 1) ~= numel(tid)
            n_points = min(size(loc, 1), numel(tid));
            loc = loc(1:n_points, :);
            tid = tid(1:n_points);
        end

        loc_all = [loc_all; loc]; %#ok<AGROW>
        tid_all = [tid_all; tid]; %#ok<AGROW>
        cluster_id_all = [cluster_id_all; repmat(cluster_data(i).cluster_ID, size(loc, 1), 1)]; %#ok<AGROW>
    end

    if isempty(loc_all)
        disp('   No trace-averaged localizations available to plot.');
        return;
    end

    [~, ~, group_idx] = unique(tid_all);
    loc_avg = [
        accumarray(group_idx, loc_all(:, 1), [], @mean), ...
        accumarray(group_idx, loc_all(:, 2), [], @mean), ...
        accumarray(group_idx, loc_all(:, 3), [], @mean)];
    cluster_id_avg = accumarray(group_idx, cluster_id_all, [], @mode);

    if ~ishandle(906)
        fig = figure(906);
        fig.NumberTitle = 'off';
        fig.Name = 'Trace-averaged NPC localizations';
    else
        fig = findobj('Type', 'Figure', 'Number', 906);
    end

    figure(fig);
    clf(fig);
    ax = axes('Parent', fig);
    scatter3(ax, loc_avg(:, 1), loc_avg(:, 2), loc_avg(:, 3), 20, cluster_id_avg, 'filled');
    axis(ax, 'equal');
    grid(ax, 'on');
    view(ax, 3);
    xlabel(ax, 'X (nm)');
    ylabel(ax, 'Y (nm)');
    zlabel(ax, 'Z (nm)');
    title(ax, sprintf('Trace-averaged NPC localizations (%d traces)', size(loc_avg, 1)));
    cb = colorbar(ax);
    ylabel(cb, 'Cluster ID');
end
