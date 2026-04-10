%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%              LABORATORY #2 
%%%              COMPUTER VISION 2025-2026
%%%              CREATING IMAGE MOSAICS based on SIFT features
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

clear all
close all
clc

% ===== Original template lines from instructor (kept for traceability) =====
% addpath('../lib/');
% addpath('../Lowe_SIFT/');
% NOTE: The above relative paths only work if MATLAB current folder is
% .../Codes/Mosaic_SIFT before running this script.

% Make paths robust regardless of the current MATLAB working directory.
script_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(script_dir);  % .../Codes
prev_dir = pwd;
cleanup_obj = onCleanup(@() cd(prev_dir)); %#ok<NASGU>
cd(script_dir);

addpath(fullfile(root_dir, 'lib'));
addpath(fullfile(root_dir, 'Lowe_SIFT'));

% INPUT DATA: reading pictures
I1=imread('picture1.jpg'); % <-- Introduce your picture 1
I2=imread('picture2.jpg'); % <-- Introduce your picture 2
imwrite(I1,'image1.pgm');
imwrite(I2,'image2.pgm');


  %%%%%%%%%%%%%%%%%%%%%%%%%%%
	%%%% MISSING CODE HERE; compute matches based on SIFT
	%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Try Lowe SIFT executable first (Linux/Windows); if unavailable, use
% MATLAB SIFT detector/extractor fallback (works on macOS).
use_lowe = false;
if isunix && ~ismac
    % Original template style:
    % use_lowe = (exist('../Lowe_SIFT/sift', 'file') == 2);
    use_lowe = (exist(fullfile(root_dir, 'Lowe_SIFT', 'sift'), 'file') == 2);
elseif ispc
    % Original template style:
    % use_lowe = (exist('../Lowe_SIFT/siftWin32.exe', 'file') == 2);
    use_lowe = (exist(fullfile(root_dir, 'Lowe_SIFT', 'siftWin32.exe'), 'file') == 2);
end

if use_lowe
    [~, loca1, ~, loca2, matchings, ~] = match('image1.pgm', 'image2.pgm');
else
    if size(I1,3) > 1, I1g = rgb2gray(I1); else, I1g = I1; end
    if size(I2,3) > 1, I2g = rgb2gray(I2); else, I2g = I2; end

    pts1 = detectSIFTFeatures(I1g);
    pts2 = detectSIFTFeatures(I2g);
    [f1, v1] = extractFeatures(I1g, pts1);
    [f2, v2] = extractFeatures(I2g, pts2);
    indexPairs = matchFeatures(f1, f2, 'MaxRatio', 0.6, 'Unique', true);

    loca1 = zeros(v1.Count, 4);
    loca2 = zeros(v2.Count, 4);
    loca1(:,1:2) = [v1.Location(:,2), v1.Location(:,1)];  % row, col
    loca2(:,1:2) = [v2.Location(:,2), v2.Location(:,1)];  % row, col
    loca1(:,3) = v1.Scale; loca1(:,4) = v1.Orientation * pi/180;
    loca2(:,3) = v2.Scale; loca2(:,4) = v2.Orientation * pi/180;

    matchings = zeros(1, v1.Count);
    if ~isempty(indexPairs)
        matchings(indexPairs(:,1)) = indexPairs(:,2);
    end
end


idx1 = find(matchings);
idx2 = matchings(idx1);
loca1 = [loca1(idx1,2),loca1(idx1,1)];
loca2 = [loca2(idx2,2),loca2(idx2,1)];


  %%%%%%%%%%%%%%%%%%%%%%%%%%%
	%%%% MISSING CODE HERE; compute the Homography H, and the inliers
	%%%%%%%%%%%%%%%%%%%%%%%%%%%
pts1 = loca1';
pts2 = loca2';
if size(pts1,2) < 4
    error('Not enough matches to estimate homography.');
end
[H, inliers] = ransacfithomography(pts1, pts2, 0.005);
H = H ./ H(3,3);
 

tform = maketform('projective',H');
I21 = imtransform(I2,tform); 
figure(2),imshow(I1)
figure(3),imshow(I21)

% adjust color or grayscale linearly, using corresponding infomation
[M1, N1, dim] = size(I1);
[M2, N2, ~] = size(I2);
radius = 2;
x1ctrl = loca1(inliers,1);
y1ctrl = loca1(inliers,2);
x2ctrl = loca2(inliers,1);
y2ctrl = loca2(inliers,2);
ctrlLen = length(inliers);
s1 = zeros(1,ctrlLen);
s2 = zeros(1,ctrlLen);
for color = 1:dim
		for p = 1:ctrlLen
			left = round(max(1,x1ctrl(p)-radius));
			right = round(min(N1,left+radius+1));
			up = round(max(1,y1ctrl(p)-radius));
			down = round(min(M1,up+radius+1));
			s1(p) = sum(sum(I1(up:down,left:right,color))); 
		end
		for p = 1:ctrlLen
			left = round(max(1,x2ctrl(p)-radius));
			right = round(min(N2,left+radius+1));
			up = round(max(1,y2ctrl(p)-radius));
			down = round(min(M2,up+radius+1));
			s2(p) = sum(sum(I2(up:down,left:right,color)));
		end
		sc = (radius*2+1)^2*ctrlLen;
		adjcoef = polyfit(s1/sc,s2/sc,1);
		I1(:,:,color) = I1(:,:,color)*adjcoef(1)+adjcoef(2);
end


% Building the image mosaic
pt = zeros(3,4);
pt(:,1) = H*[1;1;1];
pt(:,2) = H*[N2;1;1];
pt(:,3) = H*[N2;M2;1];
pt(:,4) = H*[1;M2;1];
x2 = pt(1,:)./pt(3,:);
y2 = pt(2,:)./pt(3,:);

up = round(min(y2));
Y_offset = 0;
if up <= 0
	Y_offset = -up+1;
	up = 1;
end

left = round(min(x2));
X_offset = 0;
if left<=0
	X_offset = -left+1;
	left = 1;
end

% Showing results
[M3, N3, ~] = size(I21);
I_output(up:up+M3-1,left:left+N3-1,:) = I21;
I_output(Y_offset+1:Y_offset+M1,X_offset+1:X_offset+N1,:) = I1;
figure(10),imshow(I_output)

% Save outputs for report usage.
% Original template did not save files automatically; it only displayed
% figure(10). The following block is added only to export report figures.
out_dir = fullfile(script_dir, 'output');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end
imwrite(uint8(I_output), fullfile(out_dir, 'mosaic_result.png'));
imwrite(uint8(I21), fullfile(out_dir, 'warped_image2.png'));
try
    exportgraphics(gcf, fullfile(out_dir, 'mosaic_result_figure.png'), 'Resolution', 220);
catch
    saveas(gcf, fullfile(out_dir, 'mosaic_result_figure.png'));
end
