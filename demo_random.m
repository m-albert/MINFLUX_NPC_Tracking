    % This script is designed to demo the workflow of 
    % MINFLUX Nuclear Pore transport data processing
    %
    % It sets several parameters with the default value, that specific to the 
    % MINFLUX NPC transport project and data:
    % e.g.: refractive index mismatch factor, RIMF; and the data filtering criterions
    %
    % Ziqiang Huang: <ziqiang.huang@embl.de>
    % Last update: 2024.11.04
    
    %% add sub-folder to MATLAB path, refresh MATLAB working environment 
    addpath(genpath(pwd));
    % Clear all variables from the workspace
    %clear;
    % Close all open figure windows
    %close all;
    % Clear the command window
    %clc;

    %% Generate random MINFLUX NPC localization data

    % User-tweakable random input parameters.
    numberOfInitialLocalizations = 50;     % N
    initialDistanceNm = 1000;                % D1, minimum spacing between initial localizations in nm
    nearbyDistanceNm = 60;                 % D2, maximum distance around each initial localization in nm
    localizationsPerInitial = 15;           % Ni
    minClusterLocalizations = 3;            % keep random clusters after filtering

    % the referactive index mismatch factor, as measured experimentally
    % this value will be applied to Z-axis localization values prior to
    % 3d quantitative analysis
    RIMF = 0.67;    % assume to be 0.67 for demo, as of 2024.10.23

    % whether to show and save intermediate results or not
    showResultofEachStep = true;
    saveResultofEachStep = true;

    if numberOfInitialLocalizations < 1 || fix(numberOfInitialLocalizations) ~= numberOfInitialLocalizations
        error('numberOfInitialLocalizations must be a positive integer.');
    end
    if initialDistanceNm <= 0
        error('initialDistanceNm must be positive.');
    end
    if nearbyDistanceNm <= 0
        error('nearbyDistanceNm must be positive.');
    end
    if localizationsPerInitial < 0 || fix(localizationsPerInitial) ~= localizationsPerInitial
        error('localizationsPerInitial must be a non-negative integer.');
    end
    if minClusterLocalizations < 1 || fix(minClusterLocalizations) ~= minClusterLocalizations
        error('minClusterLocalizations must be a positive integer.');
    end

    % Initial localizations are grown in the XY plane from existing points,
    % but accepted only when they are at least D1 away from every previously
    % placed initial point. Initial z values remain fixed at 0.
    initial_loc_nm = zeros(numberOfInitialLocalizations, 3); % first point starts at the origin
    maxPlacementAttempts = 10000;
    minSquaredDistanceNm = initialDistanceNm^2;
    for pointIdx = 2:numberOfInitialLocalizations
        placedPoint = false;
        for attemptIdx = 1:maxPlacementAttempts
            anchorIdx = randi(pointIdx - 1);
            direction = [randn(1, 2), 0];
            direction = direction ./ norm(direction);
            radius_nm = initialDistanceNm * (1 + rand());
            candidate_loc_nm = initial_loc_nm(anchorIdx, :) + radius_nm * direction;

            squaredDistancesNm = sum(bsxfun(@minus, initial_loc_nm(1:pointIdx - 1, 1:2), candidate_loc_nm(1:2)).^2, 2);
            if all(squaredDistancesNm >= minSquaredDistanceNm)
                initial_loc_nm(pointIdx, :) = candidate_loc_nm;
                placedPoint = true;
                break;
            end
        end

        if ~placedPoint
            error('Could not place localization %d after %d attempts. Reduce N or D1.', ...
                pointIdx, maxPlacementAttempts);
        end
    end

    numberOfAddedLocalizations = numberOfInitialLocalizations * localizationsPerInitial;
    if numberOfAddedLocalizations > 0
        anchor_idx = repelem((1:numberOfInitialLocalizations)', localizationsPerInitial);
        directions = randn(numberOfAddedLocalizations, 3);
        direction_norms = sqrt(sum(directions.^2, 2));
        direction_norms(direction_norms == 0) = 1;
        directions = bsxfun(@rdivide, directions, direction_norms);
        radii_nm = nearbyDistanceNm * rand(numberOfAddedLocalizations, 1).^(1/3);
        added_loc_nm = initial_loc_nm(anchor_idx, :) + bsxfun(@times, directions, radii_nm);
        loc_nm = [initial_loc_nm; added_loc_nm];
    else
        loc_nm = initial_loc_nm;
    end

    numberOfPoints = size(loc_nm, 1);
    trace_id = (1:numberOfPoints)';
    time_s = (0:numberOfPoints - 1)' * 1e-3;
    data_array = [trace_id, time_s, loc_nm * 1e-9]; % coordinates stored in meters

    fprintf('   Generated %d total localizations: %d initial at least %.0f nm apart and %d nearby within %.0f nm.\n', ...
        numberOfPoints, numberOfInitialLocalizations, initialDistanceNm, ...
        numberOfAddedLocalizations, nearbyDistanceNm);
    
    %% perform the semi-automated clustering on NPC localization data (2D)
    semi_automated_clustering (data_array, RIMF, 55);  % RIMF correction applied here, for the NPC model data
    disp("   Use 'Save' button on 'Interactive Clustering...' figure to save clustering result");
    disp("   A variable with name 'cluster_data' should be saved to workspace for further processing");
    disp("   Once finished, click 'Enter' in the Command Window to continue.");
    pause; % wait for user press 'Enter' to continue;

    if ~exist('cluster_data', 'var') || isempty(cluster_data)
        warning('No clusters were saved. Stop the random demo before NPC fitting steps.');
        return;
    end
    
    %%
    % From this point on, the cluster data should be stored in MATLAB base workspace.
    % Each step will then modify the result data stored in variable "cluster_data",
    % if 'saveResultofEachStep' is set to true, then a new result variable will be created
    % instead. The intermediate results will be named with the operation and save
    % to MATLAB base workspace next to "cluster_data"
    %%

    % parse save_mode for the following steps
    save_mode = 'overwrite';    %#ok<NASGU>
    if (saveResultofEachStep)
        save_mode = 'new';      % keep the intermediate results in base workspace
    end
    
    
    %% fit double-ring model (cylinder) to each cluster
    disp( "  - fitting cylinder to cluster..." );
    fit_cylinder_to_cluster (cluster_data, showResultofEachStep, save_mode);
    if (saveResultofEachStep)
        cluster_data = cluster_data_cylinderFitted;
    end
    
    %% filter clusters based on the cylinder fit results
    disp( "  - filtering cluster..." );
    filter_NPC_cluster (cluster_data, save_mode,...
        'heightMin', -Inf,...   % random clusters are not constrained to NPC geometry
        'heightMax', Inf,...
        'diameterMin', -Inf,...
        'diameterMax', Inf,...
        'zCenterMin', -Inf,...
        'zCenterMax', Inf,...
        'nLocMin', minClusterLocalizations);
    if (saveResultofEachStep)
        cluster_data = cluster_data_filtered;
    end
    if isempty(cluster_data)
        warning('No clusters passed filtering. Stop before circle fitting, rotation, and merging.');
        return;
    end
    
    %% fit circle to 2D projection of clusters
    disp( "  - fitting circle to cluster..." );
    fit_circle_to_cluster (cluster_data, showResultofEachStep, save_mode);
    if (saveResultofEachStep)
        cluster_data = cluster_data_circleFitted;                              
    end
    
    %% compute 0-45 degree cluster rotation histogram, and align the clusters to same angle
    disp( "  - computing rotation phase angle of each cluster..." );
    rotate_cluster (cluster_data, 5, 0, showResultofEachStep, save_mode);
    if (saveResultofEachStep)
        cluster_data = cluster_data_rotated;
    end
    
    %% merge the clusters together
    disp( "  - transform and merge clusters together..." );
    merge_cluster (cluster_data, showResultofEachStep, save_mode);
    if (saveResultofEachStep)
        cluster_data = cluster_data_merged;
    end
    
    %% assign preloaded track data to NPC clusters, if available
    %  Random localization input has no paired data folder for track/bead files.
    %  If track_data already exists in the MATLAB base workspace, use it.
    track_data_exist = evalin('base', 'exist(''track_data'',''var'') == 1');
    if track_data_exist
        track_data = evalin('base', 'track_data');
        track_data_exist = ~isempty(track_data);
    else
        track_data = [];
    end
    
    % assign the tracks to recognized NPC clusters
    % a track would be only recongnized if it located onto / next to a previsouly
    % segmented and processed NPC, so that the center of rotation angle of
    % the NPC can be extracted, and apply onto the localizations of the
    % track data
    if track_data_exist
        track_data = assign_track_to_cluster (track_data, cluster_data);
    else
        track_data = [];
    end
    
    %% Display reconstructed NPC and reconginzed tracks 
    %  with the visualziation UI that facilitate qualitative check on the result
    disp( "  - display the final merged NPC cluster with NPC visualization GUI..." );
    fprintf('\n');
    
    NPC_trafficking_visualizationUI(cluster_data, track_data);

    %% Display additional clustering summary plots
    plot_cluster_height_histogram(cluster_data);
    save_cluster_data_to_csv(cluster_data);
    plot_trace_average_localizations_3D(cluster_data);
