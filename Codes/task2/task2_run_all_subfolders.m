%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%              LABORATORY 1
%%%              COMPUTER VISION 2025-2026
%%%              TASK 2 (SECTION 1.2) - SIFT + RANSAC OVER DATASET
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

addpath(fullfile(root_dir, 'lib'));
addpath(fullfile(root_dir, 'Lowe_SIFT'));

subfolders = {'bikes','boat','graf','leuven'};

subset_col = {};
pair_col = {};
matches_col = [];
inliers_col = [];
err_col = [];
runtime_col = [];
backend_col = {};
status_col = {};

for s = 1:numel(subfolders)
    subset = subfolders{s};
    subset_dir = fullfile(data_dir, subset);
    subset_out = fullfile(out_dir, subset);
    if ~exist(subset_out, 'dir')
        mkdir(subset_out);
    end

    ref_path = resolve_image_path(subset_dir, 1);
    ref_img = imread(ref_path);

    fprintf('\n==== Processing subset: %s ====\n', subset);

    for k = 2:6
        tgt_path = resolve_image_path(subset_dir, k);
        gt_path = fullfile(subset_dir, sprintf('H1to%dp', k));
        status = 'ok';
        backend = '';
        num_matches = NaN;
        num_inliers = NaN;
        err_gt = NaN;
        run_t = NaN;
        try
            [H_est, err_gt, details] = task2_estimate_homography(ref_path, tgt_path, gt_path);
            H_gt = read_gt_homography(gt_path);

            % Transform image #1 with estimated and GT homographies
            [im_est, ~] = imTrans(ref_img, H_est);
            [im_gt, ~] = imTrans(ref_img, H_gt);

            % Side-by-side comparison figure
            fig = figure('Visible','off');
            subplot(1,2,1);
            imshow(im_est, []);
            title(sprintf('Estimated H (1->%d)', k), 'Interpreter', 'none');
            subplot(1,2,2);
            imshow(im_gt, []);
            title(sprintf('GT H1to%d | Err=%.4f px', k, err_gt), 'Interpreter', 'none');

            exportgraphics(fig, fullfile(subset_out, sprintf('compare_1_to_%d.png', k)), ...
                'Resolution', 220);
            close(fig);

            num_matches = details.num_matches_pts;
            num_inliers = details.num_inliers;
            run_t = details.runtime_sec;
            backend = details.backend;

            fprintf('Pair 1->%d | backend=%s matches=%d inliers=%d err=%.4f px time=%.3fs\n', ...
                k, backend, num_matches, num_inliers, err_gt, run_t);
        catch ME
            status = ['failed: ' ME.message];
            fprintf('Pair 1->%d FAILED: %s\n', k, ME.message);
        end

        subset_col{end+1,1} = subset;
        pair_col{end+1,1} = sprintf('1->%d', k);
        matches_col(end+1,1) = num_matches;
        inliers_col(end+1,1) = num_inliers;
        err_col(end+1,1) = err_gt;
        runtime_col(end+1,1) = run_t;
        backend_col{end+1,1} = backend;
        status_col{end+1,1} = status;
    end
end

results_table = table(subset_col, pair_col, matches_col, inliers_col, err_col, runtime_col, backend_col, status_col, ...
    'VariableNames', {'Subset','Pair','NumMatches','NumInliers','GTErrorPx','RuntimeSec','Backend','Status'});

disp(' ')
disp('===== Task 2 Results =====')
disp(results_table)

writetable(results_table, fullfile(out_dir, 'task2_results.csv'));
summary_table = groupsummary(results_table, 'Subset', {'mean','std'}, {'GTErrorPx','RuntimeSec','NumInliers'});
writetable(summary_table, fullfile(out_dir, 'task2_summary.csv'));

fprintf('\nSaved: %s\n', fullfile(out_dir, 'task2_results.csv'));
fprintf('Saved: %s\n', fullfile(out_dir, 'task2_summary.csv'));

function img_path = resolve_image_path(subset_dir, idx)
% Dataset can use ppm or pgm depending on subset.
ppm_path = fullfile(subset_dir, sprintf('img%d.ppm', idx));
pgm_path = fullfile(subset_dir, sprintf('img%d.pgm', idx));

if exist(ppm_path, 'file')
    img_path = ppm_path;
elseif exist(pgm_path, 'file')
    img_path = pgm_path;
else
    error('Cannot find img%d.(ppm/pgm) in %s', idx, subset_dir);
end
end
