function [H_est, err_gt, details] = task2_estimate_homography(im1_path, im2_path, gt_h)
%TASK2_ESTIMATE_HOMOGRAPHY Estimate homography with SIFT + RANSAC.
%   [H_est, err_gt, details] = task2_estimate_homography(im1_path, im2_path, gt_h)
%
% Inputs:
%   im1_path : path to image #1
%   im2_path : path to image #2
%   gt_h     : optional. 3x3 GT matrix OR GT file path
%
% Outputs:
%   H_est    : estimated 3x3 homography (maps im1 -> im2)
%   err_gt   : mean reprojection error (pixels) wrt GT
%   details  : struct with stats

script_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(script_dir);
lowe_dir = fullfile(root_dir, 'Lowe_SIFT');
addpath(lowe_dir);
addpath(fullfile(root_dir, 'lib'));

if nargin < 3
    gt_h = [];
end

tic;
[desc1, loc1, desc2, loc2, matchings, backend] = compute_sift_and_matches(im1_path, im2_path, lowe_dir);

[pts1, pts2] = get_matching_pts(loc1, loc2, matchings);
if size(pts1,2) < 4
    error('Not enough tentative matches (%d) to estimate homography.', size(pts1,2));
end

[H_est, inliers] = ransacfithomography(pts1, pts2, 0.005);
elapsed = toc;

H_gt = [];
if ~isempty(gt_h)
    if ischar(gt_h) || (exist('isstring','builtin') && isstring(gt_h))
        H_gt = read_gt_homography(char(gt_h));
    else
        H_gt = gt_h;
    end
end

if isempty(H_gt)
    err_gt = NaN;
else
    err_gt = reprojection_error_wrt_gt(pts1, H_est, H_gt);
end

details = struct();
details.num_keypoints_im1 = size(loc1,1);
details.num_keypoints_im2 = size(loc2,1);
details.num_tentative_matches = sum(matchings > 0);
details.num_matches_pts = size(pts1,2);
details.num_inliers = numel(inliers);
details.runtime_sec = elapsed;
details.backend = backend;
details.inliers = inliers;
details.H_gt = H_gt;

% Keep outputs consistent even if descriptors are not otherwise used.
details.desc_dim_im1 = size(desc1,2);
details.desc_dim_im2 = size(desc2,2);
end

function [desc1, loc1, desc2, loc2, matchings, backend] = compute_sift_and_matches(im1_path, im2_path, lowe_dir)
if lowe_backend_available(lowe_dir)
    try
        [desc1, loc1, desc2, loc2, matchings] = run_lowe_sift(im1_path, im2_path, lowe_dir);
        backend = 'lowe_sift';
        return
    catch
        % fallback below
    end
end

[desc1, loc1, desc2, loc2, matchings] = matlab_sift_fallback(im1_path, im2_path);
backend = 'matlab_sift_fallback';
end

function tf = lowe_backend_available(lowe_dir)
% Repository binary is Linux ELF; skip on macOS.
if ismac
    tf = false;
    return
end

if isunix
    bin_path = fullfile(lowe_dir, 'sift');
else
    bin_path = fullfile(lowe_dir, 'siftWin32.exe');
end
tf = exist(bin_path, 'file') == 2;
end

function [desc1, loc1, desc2, loc2, matchings] = run_lowe_sift(im1_path, im2_path, lowe_dir)
% sift.m expects ./sift and writes tmp files in current dir.
prev = pwd;
c = onCleanup(@() cd(prev));
cd(lowe_dir);

[~, desc1, loc1] = sift(im1_path);
[~, desc2, loc2] = sift(im2_path);
matchings = lowe_ratio_match(desc1, desc2, 0.6);
end

function [desc1, loc1, desc2, loc2, matchings] = matlab_sift_fallback(im1_path, im2_path)
im1 = imread(im1_path);
im2 = imread(im2_path);
if size(im1,3) > 1, im1 = rgb2gray(im1); end
if size(im2,3) > 1, im2 = rgb2gray(im2); end

pts1 = detectSIFTFeatures(im1);
pts2 = detectSIFTFeatures(im2);

[f1, v1] = extractFeatures(im1, pts1);
[f2, v2] = extractFeatures(im2, pts2);
indexPairs = matchFeatures(f1, f2, 'MaxRatio', 0.6, 'Unique', true);

desc1 = get_feature_matrix(f1);
desc2 = get_feature_matrix(f2);

n1 = size(v1.Location,1);
n2 = size(v2.Location,1);
loc1 = zeros(n1,4);
loc2 = zeros(n2,4);

loc1(:,1) = v1.Location(:,2);       % row
loc1(:,2) = v1.Location(:,1);       % col
loc1(:,3) = v1.Scale;
loc1(:,4) = v1.Orientation * pi/180;

loc2(:,1) = v2.Location(:,2);       % row
loc2(:,2) = v2.Location(:,1);       % col
loc2(:,3) = v2.Scale;
loc2(:,4) = v2.Orientation * pi/180;

matchings = zeros(1, size(desc1,1));
if ~isempty(indexPairs)
    matchings(indexPairs(:,1)) = indexPairs(:,2);
end
end

function D = get_feature_matrix(f)
if isnumeric(f)
    D = double(f);
elseif isobject(f) && isprop(f,'Features')
    D = double(f.Features);
else
    error('Unsupported feature container returned by extractFeatures.');
end
end

function matchings = lowe_ratio_match(des1, des2, distRatio)
if nargin < 3
    distRatio = 0.6;
end

matchings = zeros(1, size(des1,1));
des2t = des2';

for i = 1:size(des1,1)
    dotprods = des1(i,:) * des2t;
    dotprods = min(max(dotprods, -1), 1);
    [vals, idx] = sort(acos(dotprods));

    if numel(vals) >= 2 && vals(1) < distRatio * vals(2)
        matchings(i) = idx(1);
    else
        matchings(i) = 0;
    end
end
end

function err = reprojection_error_wrt_gt(pts1, H_est, H_gt)
H_est = H_est / H_est(3,3);
H_gt = H_gt / H_gt(3,3);

p1 = [pts1; ones(1,size(pts1,2))];
p2_est = hnormalise(H_est * p1);
p2_gt = hnormalise(H_gt * p1);

d = p2_est(1:2,:) - p2_gt(1:2,:);
err = mean(sqrt(sum(d.^2, 1)));
end

function H = read_gt_homography(gt_path)
fid = fopen(gt_path, 'r');
if fid == -1
    error('Could not open GT file: %s', gt_path);
end
c = onCleanup(@() fclose(fid));
vals = fscanf(fid, '%f');
if numel(vals) ~= 9
    error('GT file %s does not contain 9 numeric values.', gt_path);
end
H = reshape(vals, [3,3])';
end
