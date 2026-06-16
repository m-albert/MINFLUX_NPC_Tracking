function csv_path = save_cluster_data_to_csv(cluster_data, csv_path)
    % save_cluster_data_to_csv writes a cluster_data struct array to CSV.
    %
    % Scalar numeric/logical fields are written as numeric columns. Non-scalar
    % values, structs, cells, and objects are written as JSON/text in one CSV
    % cell per cluster.
    %
    % Optional:
    %   csv_path - directory or .csv file path. If a directory is provided,
    %              cluster_data.csv is written in that directory. If omitted,
    %              cluster_data.csv is written in the current directory.

    if nargin < 2 || isempty(csv_path)
        csv_path = fullfile(pwd, 'cluster_data.csv');
    else
        csv_path = normalize_cluster_csv_path(csv_path);
    end

    if ~isstruct(cluster_data)
        error('cluster_data must be a struct array.');
    end

    csv_dir = fileparts(csv_path);
    if ~isempty(csv_dir) && ~isfolder(csv_dir)
        mkdir(csv_dir);
    end

    cluster_data = cluster_data(:);
    num_clusters = numel(cluster_data);
    cluster_table = table((1:num_clusters)', 'VariableNames', {'cluster_index'});
    field_names = fieldnames(cluster_data);

    for field_idx = 1:numel(field_names)
        field_name = field_names{field_idx};
        field_values = cell(num_clusters, 1);
        for cluster_idx = 1:num_clusters
            field_values{cluster_idx} = cluster_data(cluster_idx).(field_name);
        end

        cluster_table.(field_name) = make_csv_column(field_values);
    end

    writetable(cluster_table, csv_path);
    fprintf('   Wrote cluster data to %s\n', csv_path);
end

function csv_path = normalize_cluster_csv_path(csv_path)
    if isstring(csv_path)
        if ~isscalar(csv_path)
            error('csv_path must be a string scalar or character vector.');
        end
        csv_path = char(csv_path);
    end

    if ~ischar(csv_path)
        error('csv_path must be a string scalar or character vector.');
    end

    csv_path = strtrim(csv_path);
    if isempty(csv_path)
        csv_path = fullfile(pwd, 'cluster_data.csv');
        return;
    end

    is_directory_path = isfolder(csv_path) || ...
        endsWith(csv_path, filesep) || ...
        endsWith(csv_path, '/') || ...
        endsWith(csv_path, '\');

    if is_directory_path
        csv_path = fullfile(csv_path, 'cluster_data.csv');
        return;
    end

    [csv_dir, csv_name, csv_ext] = fileparts(csv_path);
    if isempty(csv_ext)
        csv_path = fullfile(csv_dir, [csv_name, '.csv']);
    elseif ~strcmpi(csv_ext, '.csv')
        csv_path = fullfile(csv_dir, [csv_name, '.csv']);
    end
end

function column = make_csv_column(field_values)
    if all(cellfun(@is_empty_or_scalar_numeric, field_values))
        column = nan(numel(field_values), 1);
        for idx = 1:numel(field_values)
            value = field_values{idx};
            if ~isempty(value)
                column(idx) = double(value);
            end
        end
        return;
    end

    if all(cellfun(@is_empty_or_scalar_text, field_values))
        column = cell(numel(field_values), 1);
        for idx = 1:numel(field_values)
            column{idx} = scalar_text_to_char(field_values{idx});
        end
        return;
    end

    column = cell(numel(field_values), 1);
    for idx = 1:numel(field_values)
        column{idx} = serialize_value(field_values{idx});
    end
end

function tf = is_empty_or_scalar_numeric(value)
    tf = isempty(value) || ...
        ((isnumeric(value) || islogical(value)) && isscalar(value));
end

function tf = is_empty_or_scalar_text(value)
    tf = isempty(value) || ...
        (ischar(value) && size(value, 1) <= 1) || ...
        (isstring(value) && isscalar(value));
end

function value_text = scalar_text_to_char(value)
    if isempty(value)
        value_text = '';
    elseif isstring(value)
        value_text = char(value);
    else
        value_text = value;
    end
end

function value_text = serialize_value(value)
    if isempty(value)
        value_text = '';
        return;
    end

    if isobject(value)
        value_text = serialize_object(value);
        return;
    end

    try
        value_text = jsonencode(value);
    catch
        value_text = fallback_serialize_value(value);
    end
end

function value_text = serialize_object(value)
    object_data = struct();
    object_data.class = class(value);
    object_data.size = size(value);

    try
        object_data.valid = isvalid(value);
    catch
    end

    if isscalar(value)
        roi_props = {'Position', 'Label', 'Color', 'StripeColor', 'FaceAlpha'};
        for prop_idx = 1:numel(roi_props)
            prop_name = roi_props{prop_idx};
            if isprop(value, prop_name)
                try
                    object_data.(prop_name) = value.(prop_name);
                catch
                end
            end
        end
    end

    try
        value_text = jsonencode(object_data);
    catch
        value_text = sprintf('[%s object %s]', class(value), size_to_text(size(value)));
    end
end

function value_text = fallback_serialize_value(value)
    if isnumeric(value) || islogical(value)
        value_text = mat2str(value);
    elseif ischar(value)
        value_text = value;
    elseif isstring(value)
        value_text = char(strjoin(value(:), newline));
    else
        value_text = sprintf('[%s %s]', class(value), size_to_text(size(value)));
    end
end

function text = size_to_text(value_size)
    text = sprintf('%dx', value_size);
    text = text(1:end-1);
end
