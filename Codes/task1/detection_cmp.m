%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%              LABORATORY 1
%%%              COMPUTER VISION 2025-2026
%%%              FEATURE DETECTION AND COMPARISON
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


clear all
clc
close all

script_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(script_dir);
addpath(fullfile(root_dir,'data_set'))


% Load input image
image_path_1 = fullfile(root_dir,'sunflower.jpg');
image_path_2 = fullfile(root_dir,'data_set','sunflower.jpg');
if exist(image_path_1,'file')
    image=imread(image_path_1);
else
    image=imread(image_path_2);
end

if (size(image,3))
    image=rgb2gray(image);
end

% Computing point features by using different detection strategies
%
% MISSING CODE: TUNE THE ARGUMENTS FOR every XXX
% Tuned values to get a meaningful amount of points with good spatial
% coverage on sunflower.jpg.
tic; features_fast=detectFASTFeatures(image, ...
    'MinContrast',0.08,'MinQuality',0.01); t_fast=toc;
tic; features_sift=detectSIFTFeatures(image, ...
    'ContrastThreshold',0.008,'EdgeThreshold',12, ...
    'NumLayersInOctave',4,'Sigma',1.2); t_sift=toc;
tic; features_surf=detectSURFFeatures(image, ...
    'MetricThreshold',300,'NumOctaves',4,'NumScaleLevels',6); t_surf=toc;
tic; features_kaze=detectKAZEFeatures(image, ...
    'Threshold',8e-4,'NumOctaves',4,'NumScaleLevels',4, ...
    'Diffusion','region'); t_kaze=toc;
tic; features_brisk=detectBRISKFeatures(image, ...
    'MinContrast',0.08,'MinQuality',0.01); t_brisk=toc;
tic; features_orb=detectORBFeatures(image, ...
    'ScaleFactor',1.2,'NumLevels',8); t_orb=toc;
tic; features_harris=detectHarrisFeatures(image, ...
    'MinQuality',0.01,'FilterSize',5); t_harris=toc;
tic; features_mser=detectMSERFeatures(image, ...
    'ThresholdDelta',2,'RegionAreaRange',[50 8000], ...
    'MaxAreaVariation',0.25); t_mser=toc;
%
%%

% Summary table for the report (number of points + runtime in seconds)
n_fast   = size(features_fast.Location,1);
n_sift   = size(features_sift.Location,1);
n_surf   = size(features_surf.Location,1);
n_kaze   = size(features_kaze.Location,1);
n_brisk  = size(features_brisk.Location,1);
n_orb    = size(features_orb.Location,1);
n_harris = size(features_harris.Location,1);
n_mser   = size(features_mser.Location,1);

results_table = table( ...
    ["FAST";"SIFT";"SURF";"KAZE";"BRISK";"ORB";"HARRIS";"MSER"], ...
    [ ...
    "MinContrast=0.08, MinQuality=0.01"; ...
    "ContrastThreshold=0.008, EdgeThreshold=12, NumLayersInOctave=4, Sigma=1.2"; ...
    "MetricThreshold=300, NumOctaves=4, NumScaleLevels=6"; ...
    "Threshold=8e-4, NumOctaves=4, NumScaleLevels=4, Diffusion=region"; ...
    "MinContrast=0.08, MinQuality=0.01"; ...
    "ScaleFactor=1.2, NumLevels=8"; ...
    "MinQuality=0.01, FilterSize=5"; ...
    "ThresholdDelta=2, RegionAreaRange=[50 8000], MaxAreaVariation=0.25" ...
    ], ...
    [n_fast;n_sift;n_surf;n_kaze;n_brisk;n_orb;n_harris;n_mser], ...
    [t_fast;t_sift;t_surf;t_kaze;t_brisk;t_orb;t_harris;t_mser], ...
    'VariableNames',{'Method','SelectedParams','NumFeatures','TimeSec'});

disp(results_table);

% Save numeric results for report usage
out_dir = fullfile(script_dir,'output');
if ~exist(out_dir,'dir')
    mkdir(out_dir);
end
writetable(results_table, fullfile(out_dir,'task1_detection_summary.csv'));


%--------------------------------------------------------------------------
% Visualize a qualitative comparison between feature detection methods
figure(1)
subplot(241)
imshow(image)
hold on
plot(features_fast.Location(:,1),features_fast.Location(:,2),'*r','MarkerSize',4)
hold off
title('FAST')
subplot(242)
imshow(image)
hold on
plot(features_sift.Location(:,1),features_sift.Location(:,2),'*r','MarkerSize',4)
hold off
title('SIFT')
subplot(243)
imshow(image)
hold on
plot(features_surf.Location(:,1),features_surf.Location(:,2),'*r','MarkerSize',4)
hold off
title('SURF')
subplot(244)
imshow(image)
hold on
plot(features_kaze.Location(:,1),features_kaze.Location(:,2),'*r','MarkerSize',4)
hold off
title('KAZE')
subplot(245)
imshow(image)
hold on
plot(features_brisk.Location(:,1),features_brisk.Location(:,2),'*r','MarkerSize',4)
hold off
title('BRISK')
subplot(246)
imshow(image)
hold on
plot(features_orb.Location(:,1),features_orb.Location(:,2),'*r','MarkerSize',4)
hold off
title('ORB')
subplot(247)
imshow(image)
hold on
plot(features_harris.Location(:,1),features_harris.Location(:,2),'*r','MarkerSize',4)
hold off
title('HARRIS')
subplot(248)
imshow(image)
hold on
plot(features_mser.Location(:,1),features_mser.Location(:,2),'*r','MarkerSize',4)
hold off
title('MSER')
%--------------------------------------------------------------------------

% Save qualitative figure automatically (for report)
exportgraphics(gcf, fullfile(out_dir,'task1_feature_detectors_grid.png'), ...
    'Resolution',300);

