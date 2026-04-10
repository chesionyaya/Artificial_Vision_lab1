%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%              LABORATORY 1
%%%              COMPUTER VISION 2025-2026
%%%              TASK 3 (SECTION 1.3) - COMPARISON OF DESCRIPTORS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

clear all
clc
close all

script_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(script_dir);
data_dir = fullfile(root_dir, 'data_set');
out_dir = fullfile(script_dir, 'output');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

% Baseline image for synthetic transformations
img_path = fullfile(data_dir, 'sunflower.jpg');
image = imread(img_path);
if size(image,3) > 1
    image = rgb2gray(image);
end

% Task requirement: scale={1.2:0.4:2}, rotation={-60:20:60}
scales = 1.2:0.4:2.0;                 % [1.2 1.6 2.0]
rotations = -60:20:60;                % 7 values

methods = {'FAST','SIFT','SURF','KAZE','BRISK','ORB','HARRIS','MSER'};

case_id_col = [];
method_col = {};
scale_col = [];
rotation_col = [];
num_kp1_col = [];
num_kp2_col = [];
num_raw_matches_col = [];
num_inliers_col = [];
time_sec_col = [];
status_col = {};

case_id = 0;
for si = 1:numel(scales)
    for ri = 1:numel(rotations)
        case_id = case_id + 1;
        sc = scales(si);
        rot = rotations(ri);

        img2 = imrotate(imresize(image, sc), rot, 'bilinear', 'loose');

        for mi = 1:numel(methods)
            method = methods{mi};

            n1 = NaN; n2 = NaN; nraw = NaN; ninl = NaN; t = NaN;
            status = "ok";

            try
                tic;
                pts1 = detect_points(method, image);
                pts2 = detect_points(method, img2);
                n1 = num_points(pts1);
                n2 = num_points(pts2);

                [f1, v1] = extractFeatures(image, pts1);
                [f2, v2] = extractFeatures(img2, pts2);
                idx = matchFeatures(f1, f2, 'Unique', true);
                nraw = size(idx,1);

                if nraw >= 4
                    m1 = v1(idx(:,1));
                    m2 = v2(idx(:,2));
                    [~, inlierIdx] = estimateGeometricTransform2D( ...
                        m2, m1, 'similarity', 'MaxDistance', 4, 'MaxNumTrials', 2000);
                    ninl = nnz(inlierIdx);
                else
                    ninl = 0;
                    status = "few_raw_matches";
                end

                t = toc;
            catch ME
                status = string(['failed: ' ME.message]);
            end

            case_id_col(end+1,1) = case_id;
            method_col{end+1,1} = method;
            scale_col(end+1,1) = sc;
            rotation_col(end+1,1) = rot;
            num_kp1_col(end+1,1) = n1;
            num_kp2_col(end+1,1) = n2;
            num_raw_matches_col(end+1,1) = nraw;
            num_inliers_col(end+1,1) = ninl;
            time_sec_col(end+1,1) = t;
            status_col{end+1,1} = char(status);
        end
    end
end

results = table(case_id_col, method_col, scale_col, rotation_col, ...
    num_kp1_col, num_kp2_col, num_raw_matches_col, num_inliers_col, time_sec_col, status_col, ...
    'VariableNames', {'CaseID','Method','Scale','Rotation','NumKP1','NumKP2','NumRawMatches','NumInlierMatches','TimeSec','Status'});

disp(' ')
disp('===== Task 3 Detailed Results =====')
disp(results)

writetable(results, fullfile(out_dir, 'task3_results_detailed.csv'));

% Pivot-like summaries (mean per method)
summary_method = groupsummary(results, 'Method', {'mean','std'}, {'NumInlierMatches','TimeSec','NumRawMatches'});
writetable(summary_method, fullfile(out_dir, 'task3_summary_by_method.csv'));

% Matrix tables: rows=case, cols=methods (for inliers and runtime)
[inlier_matrix, case_table] = build_matrix(results, methods, 'NumInlierMatches');
[time_matrix, ~] = build_matrix(results, methods, 'TimeSec');

inlier_tbl = [case_table, array2table(inlier_matrix, 'VariableNames', methods)];
time_tbl = [case_table, array2table(time_matrix, 'VariableNames', methods)];
writetable(inlier_tbl, fullfile(out_dir, 'task3_inlier_matrix.csv'));
writetable(time_tbl, fullfile(out_dir, 'task3_time_matrix.csv'));

% Optional quick heatmaps for report support
save_heatmap(inlier_matrix, methods, case_table, ...
    'Num Inlier Matches', fullfile(out_dir, 'task3_inlier_heatmap.png'));
save_heatmap(time_matrix, methods, case_table, ...
    'Runtime (s)', fullfile(out_dir, 'task3_time_heatmap.png'));

fprintf('\nSaved outputs in: %s\n', out_dir);

% -------------------------------------------------------------------------
function pts = detect_points(method, im)
switch upper(method)
    case 'FAST'
        pts = detectFASTFeatures(im);
    case 'SIFT'
        pts = detectSIFTFeatures(im);
    case 'SURF'
        pts = detectSURFFeatures(im);
    case 'KAZE'
        pts = detectKAZEFeatures(im);
    case 'BRISK'
        pts = detectBRISKFeatures(im);
    case 'ORB'
        pts = detectORBFeatures(im);
    case 'HARRIS'
        pts = detectHarrisFeatures(im);
    case 'MSER'
        pts = detectMSERFeatures(im);
    otherwise
        error('Unknown method: %s', method);
end
end

function n = num_points(pts)
if isprop(pts, 'Count')
    n = pts.Count;
elseif isprop(pts, 'Location')
    n = size(pts.Location,1);
else
    n = NaN;
end
end

function [M, case_table] = build_matrix(results, methods, value_name)
case_keys = unique(results(:, {'CaseID','Scale','Rotation'}), 'rows');
num_cases = height(case_keys);
M = NaN(num_cases, numel(methods));

for i = 1:num_cases
    cid = case_keys.CaseID(i);
    rows_i = results.CaseID == cid;
    sub = results(rows_i, :);
    for j = 1:numel(methods)
        m = methods{j};
        idx = strcmp(sub.Method, m);
        if any(idx)
            M(i,j) = sub.(value_name)(find(idx,1));
        end
    end
end

case_table = case_keys;
end

function save_heatmap(M, methods, case_table, ttl, out_png)
fig = figure('Visible', 'off');
imagesc(M);
colormap(parula);
colorbar;
xticks(1:numel(methods));
xticklabels(methods);
ylabel('CaseID');
xlabel('Method');
title(ttl);

% Label y-axis with case id and transform
labels = strings(height(case_table),1);
for i = 1:height(case_table)
    labels(i) = sprintf('%d (s=%.1f,r=%d)', ...
        case_table.CaseID(i), case_table.Scale(i), case_table.Rotation(i));
end
yticks(1:height(case_table));
yticklabels(labels);

exportgraphics(fig, out_png, 'Resolution', 220);
close(fig);
end
