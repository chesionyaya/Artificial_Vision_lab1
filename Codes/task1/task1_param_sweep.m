%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%              LABORATORY 1
%%%              COMPUTER VISION 2025-2026
%%%              TASK 1 PARAMETER SWEEP (SECTION 1.1)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

clear all
clc
close all

script_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(script_dir);
addpath(fullfile(root_dir,'data_set'))

% Load image from script directory (stable output/input paths)
image_path_1 = fullfile(script_dir,'sunflower.jpg');
image_path_2 = fullfile(root_dir,'data_set','sunflower.jpg');
if exist(image_path_1,'file')
    image = imread(image_path_1);
elseif exist(image_path_2,'file')
    image = imread(image_path_2);
else
    error('Cannot find sunflower.jpg in %s or %s', image_path_1, image_path_2);
end

if size(image,3) > 1
    image = rgb2gray(image);
end

out_dir = fullfile(script_dir,'output');
img_dir = fullfile(out_dir,'param_sweep_images');
if ~exist(out_dir,'dir')
    mkdir(out_dir);
end
if ~exist(img_dir,'dir')
    mkdir(img_dir);
end

% -------------------------------------------------------------------------
% Parameter sweeps (compact version): 1-2 key parameters per detector,
% 2 values per parameter to keep the report concise.
% -------------------------------------------------------------------------
cfg = {};

cfg{end+1} = struct( ...
    'method','FAST', ...
    'base',struct('MinContrast',0.08,'MinQuality',0.01), ...
    'sweeps',{{ ...
        struct('name','MinContrast','values',[0.06 0.10]) ...
    }});

cfg{end+1} = struct( ...
    'method','SIFT', ...
    'base',struct('ContrastThreshold',0.008,'EdgeThreshold',12,'NumLayersInOctave',4,'Sigma',1.2), ...
    'sweeps',{{ ...
        struct('name','ContrastThreshold','values',[0.004 0.012]), ...
        struct('name','EdgeThreshold','values',[8 14]) ...
    }});

cfg{end+1} = struct( ...
    'method','SURF', ...
    'base',struct('MetricThreshold',300,'NumOctaves',4,'NumScaleLevels',6), ...
    'sweeps',{{ ...
        struct('name','MetricThreshold','values',[200 500]), ...
        struct('name','NumScaleLevels','values',[4 7]) ...
    }});

cfg{end+1} = struct( ...
    'method','KAZE', ...
    'base',struct('Threshold',8e-4,'NumOctaves',4,'NumScaleLevels',4,'Diffusion','region'), ...
    'sweeps',{{ ...
        struct('name','Threshold','values',[5e-4 1.2e-3]) ...
    }});

cfg{end+1} = struct( ...
    'method','BRISK', ...
    'base',struct('MinContrast',0.08,'MinQuality',0.01), ...
    'sweeps',{{ ...
        struct('name','MinContrast','values',[0.06 0.10]) ...
    }});

cfg{end+1} = struct( ...
    'method','ORB', ...
    'base',struct('ScaleFactor',1.2,'NumLevels',8), ...
    'sweeps',{{ ...
        struct('name','ScaleFactor','values',[1.1 1.3]) ...
    }});

cfg{end+1} = struct( ...
    'method','HARRIS', ...
    'base',struct('MinQuality',0.01,'FilterSize',5), ...
    'sweeps',{{ ...
        struct('name','MinQuality','values',[0.007 0.015]) ...
    }});

cfg{end+1} = struct( ...
    'method','MSER', ...
    'base',struct('ThresholdDelta',2,'RegionAreaRange',[50 8000],'MaxAreaVariation',0.25), ...
    'sweeps',{{ ...
        struct('name','ThresholdDelta','values',[1 3]), ...
        struct('name','RegionAreaRange','values',{{[40 6000],[70 10000]}}) ...
    }});

% -------------------------------------------------------------------------
% Run sweeps and collect metrics
% -------------------------------------------------------------------------
methods = {};
parameters = {};
values = {};
all_params_used = {};
num_features = [];
time_sec = [];
occupancy = [];

for i = 1:numel(cfg)
    method = cfg{i}.method;
    base = cfg{i}.base;
    sweeps = cfg{i}.sweeps;

    fprintf('\n==================== %s ====================\n', method);

    for j = 1:numel(sweeps)
        param_name = sweeps{j}.name;
        param_values = sweeps{j}.values;
        if ~iscell(param_values)
            param_values = num2cell(param_values);
        end

        for k = 1:numel(param_values)
            params = base;
            params.(param_name) = param_values{k};
            param_text = value_to_text(param_values{k});
            params_text = struct_to_text(params);

            try
                tic;
                f = run_detector(method, image, params);
                t = toc;
                loc = get_feature_locations(f);
                n = size(loc,1);
                occ = compute_occupancy(loc, size(image), 8, 8);
            catch ME
                warning('Detection failed: Method=%s, %s=%s | %s', ...
                    method, param_name, param_text, ME.message);
                t = NaN;
                n = NaN;
                occ = NaN;
                loc = [];
            end

            % Do not invalidate numeric results if only image export fails
            try
                fig = figure('Visible','off');
                imshow(image); hold on;
                if ~isempty(loc)
                    plot(loc(:,1),loc(:,2),'*r','MarkerSize',3);
                end
                hold off;
                title(sprintf('%s | %s=%s | N=%d', ...
                    method, param_name, param_text, n), ...
                    'Interpreter','none');
                fname = sprintf('%s_%s_%s.png', ...
                    method, param_name, sanitize_filename(param_text));
                exportgraphics(fig, fullfile(img_dir,fname), 'Resolution', 220);
                close(fig);
            catch ME
                warning('Image export failed: %s', ME.message);
            end

            methods{end+1,1} = method;
            parameters{end+1,1} = param_name;
            values{end+1,1} = param_text;
            all_params_used{end+1,1} = params_text;
            num_features(end+1,1) = n;
            time_sec(end+1,1) = t;
            occupancy(end+1,1) = occ;
        end
    end
end

sweep_table = table(methods, parameters, values, all_params_used, num_features, time_sec, occupancy, ...
    'VariableNames',{'Method','Parameter','Value','AllParamsUsed','NumFeatures','TimeSec','GridOccupancy'});

disp(' ')
disp('===== Full Sweep Table =====')
disp(sweep_table)

% Compact view: mean metrics by method and tuned parameter
summary_table = groupsummary(sweep_table, {'Method','Parameter'}, 'mean', {'NumFeatures','TimeSec','GridOccupancy'});
disp(' ')
disp('===== Compact Summary (mean over tested values) =====')
disp(summary_table)

param_catalog = build_param_catalog(cfg);
disp(' ')
disp('===== Parameter Catalog =====')
disp(param_catalog)

% Save tables for report integration
writetable(sweep_table, 'task1_sweep_results.csv');
writetable(summary_table, 'task1_sweep_summary.csv');
writetable(param_catalog, 'task1_parameter_catalog.csv');
writetable(sweep_table, fullfile(out_dir,'task1_sweep_results.csv'));
writetable(summary_table, fullfile(out_dir,'task1_sweep_summary.csv'));
writetable(param_catalog, fullfile(out_dir,'task1_parameter_catalog.csv'));
fprintf('\nSaved: task1_sweep_results.csv, task1_sweep_summary.csv and task1_parameter_catalog.csv\n');

% -------------------------------------------------------------------------
% Final baseline comparison requested by Task 1:
% one chosen parameter set per method + 8-method visualization grid.
% -------------------------------------------------------------------------
[final_table, final_fig] = run_final_baseline(cfg, image);
writetable(final_table, fullfile(out_dir,'task1_detection_summary.csv'));
exportgraphics(final_fig, fullfile(out_dir,'task1_feature_detectors_grid.png'), ...
    'Resolution', 300);
close(final_fig);
disp(' ')
disp('===== Final 8-Method Comparison (chosen parameters) =====')
disp(final_table)
fprintf('Saved: task1_detection_summary.csv and task1_feature_detectors_grid.png\n');

% -------------------------------------------------------------------------
% Local helper functions
% -------------------------------------------------------------------------
function f = run_detector(method, image, p)
switch upper(method)
    case 'FAST'
        f = detectFASTFeatures(image, ...
            'MinContrast',p.MinContrast,'MinQuality',p.MinQuality);
    case 'SIFT'
        f = detectSIFTFeatures(image, ...
            'ContrastThreshold',p.ContrastThreshold, ...
            'EdgeThreshold',p.EdgeThreshold, ...
            'NumLayersInOctave',p.NumLayersInOctave, ...
            'Sigma',p.Sigma);
    case 'SURF'
        f = detectSURFFeatures(image, ...
            'MetricThreshold',p.MetricThreshold, ...
            'NumOctaves',p.NumOctaves, ...
            'NumScaleLevels',p.NumScaleLevels);
    case 'KAZE'
        f = detectKAZEFeatures(image, ...
            'Threshold',p.Threshold, ...
            'NumOctaves',p.NumOctaves, ...
            'NumScaleLevels',p.NumScaleLevels, ...
            'Diffusion',p.Diffusion);
    case 'BRISK'
        f = detectBRISKFeatures(image, ...
            'MinContrast',p.MinContrast,'MinQuality',p.MinQuality);
    case 'ORB'
        f = detectORBFeatures(image, ...
            'ScaleFactor',p.ScaleFactor,'NumLevels',p.NumLevels);
    case 'HARRIS'
        f = detectHarrisFeatures(image, ...
            'MinQuality',p.MinQuality,'FilterSize',p.FilterSize);
    case 'MSER'
        f = detectMSERFeatures(image, ...
            'ThresholdDelta',p.ThresholdDelta, ...
            'RegionAreaRange',p.RegionAreaRange, ...
            'MaxAreaVariation',p.MaxAreaVariation);
    otherwise
        error('Unknown method: %s', method);
end
end

function loc = get_feature_locations(f)
% Most MATLAB point feature objects expose Location; keep fallback for MSER.
if isprop(f,'Location')
    loc = f.Location;
elseif isprop(f,'Centroid')
    loc = f.Centroid;
else
    error('Cannot find feature locations for class %s', class(f));
end
end

function occ = compute_occupancy(loc, im_size, gx, gy)
if isempty(loc)
    occ = 0;
    return
end

h = im_size(1);
w = im_size(2);
x = min(max(loc(:,1),1),w);
y = min(max(loc(:,2),1),h);

xb = min(ceil(x / (w / gx)), gx);
yb = min(ceil(y / (h / gy)), gy);

occupied = unique([yb xb],'rows');
occ = size(occupied,1) / (gx * gy);
end

function txt = value_to_text(v)
if isnumeric(v)
    if isscalar(v)
        txt = num2str(v);
    else
        txt = mat2str(v);
    end
elseif ischar(v)
    txt = v;
elseif isstring(v)
    txt = char(v);
else
    txt = char(string(v));
end
end

function s = sanitize_filename(txt)
s = regexprep(txt,'[^a-zA-Z0-9]','_');
s = regexprep(s,'_+','_');
s = regexprep(s,'^_|_$','');
if isempty(s)
    s = 'value';
end
end

function txt = struct_to_text(s)
f = fieldnames(s);
parts = cell(numel(f),1);
for i = 1:numel(f)
    parts{i} = [f{i} '=' value_to_text(s.(f{i}))];
end
txt = strjoin(parts, ', ');
end

function T = build_param_catalog(cfg)
methods = {};
parameter_names = {};
tested_values = {};
for i = 1:numel(cfg)
    method = cfg{i}.method;
    sweeps = cfg{i}.sweeps;
    for j = 1:numel(sweeps)
        methods{end+1,1} = method;
        parameter_names{end+1,1} = sweeps{j}.name;
        vals = sweeps{j}.values;
        if ~iscell(vals)
            vals = num2cell(vals);
        end
        vv = cellfun(@value_to_text, vals, 'UniformOutput', false);
        tested_values{end+1,1} = strjoin(vv, ' | ');
    end
end
T = table(methods, parameter_names, tested_values, ...
    'VariableNames', {'Method','Parameter','TestedValues'});
end

function [T, fig] = run_final_baseline(cfg, image)
method = strings(numel(cfg),1);
selected_params = strings(numel(cfg),1);
num_features = zeros(numel(cfg),1);
time_sec = zeros(numel(cfg),1);
grid_occ = zeros(numel(cfg),1);

fig = figure('Visible','off');
for i = 1:numel(cfg)
    method(i) = string(cfg{i}.method);
    p = cfg{i}.base;
    selected_params(i) = string(struct_to_text(p));

    tic;
    f = run_detector(cfg{i}.method, image, p);
    time_sec(i) = toc;
    loc = get_feature_locations(f);
    num_features(i) = size(loc,1);
    grid_occ(i) = compute_occupancy(loc, size(image), 8, 8);

    subplot(2,4,i);
    imshow(image); hold on;
    if ~isempty(loc)
        plot(loc(:,1),loc(:,2),'*r','MarkerSize',3);
    end
    hold off;
    title(char(method(i)), 'Interpreter','none');
end

T = table(method, selected_params, num_features, time_sec, grid_occ, ...
    'VariableNames', {'Method','SelectedParams','NumFeatures','TimeSec','GridOccupancy'});
end
