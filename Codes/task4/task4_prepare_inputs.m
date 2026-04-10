%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% TASK 4 INPUT PREPARATION (LoFTR + LightGlue)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

clear; clc; close all;

script_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(script_dir);
data_dir = fullfile(root_dir, 'data_set');
out_dir = fullfile(script_dir, 'input_pairs');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

% Pair 1: global and well-textured (real pair)
I1 = imread(fullfile(data_dir, 'landscape-a.jpg'));
I2 = imread(fullfile(data_dir, 'landscape-b.jpg'));
imwrite(I1, fullfile(out_dir, 'pair1_textured_a.jpg'));
imwrite(I2, fullfile(out_dir, 'pair1_textured_b.jpg'));

% Pair 2: textureless-ish scene (same scene, smoothed to reduce texture)
I3 = imread(fullfile(data_dir, 'img3.jpg'));
I4 = imread(fullfile(data_dir, 'img5.jpg'));
I3_s = imgaussfilt(I3, 2.5);
I4_s = imgaussfilt(I4, 2.5);
imwrite(I3_s, fullfile(out_dir, 'pair2_textureless_a.jpg'));
imwrite(I4_s, fullfile(out_dir, 'pair2_textureless_b.jpg'));

% Pair 3: motion blur case (synthetic directional blur)
psf = make_motion_psf(25, 15);
I5 = imfilter(I1, psf, 'replicate');
I6 = imfilter(I2, psf, 'replicate');
imwrite(I5, fullfile(out_dir, 'pair3_motionblur_a.jpg'));
imwrite(I6, fullfile(out_dir, 'pair3_motionblur_b.jpg'));

fprintf('Task 4 inputs saved to: %s\n', out_dir);

function psf = make_motion_psf(len, angle_deg)
% Create a normalized motion-blur PSF without relying on fspecial('motion'),
% because this project ships a custom fspecial.m that does not support it.
if nargin < 1, len = 25; end
if nargin < 2, angle_deg = 15; end

n = max(3, ceil(len));
psf = zeros(n, n);

cx = (n+1)/2;
cy = (n+1)/2;
theta = angle_deg * pi / 180;
dx = cos(theta);
dy = sin(theta);

t = linspace(-(len-1)/2, (len-1)/2, n*4);
x = cx + t * dx;
y = cy + t * dy;

for i = 1:numel(x)
    xi = round(x(i));
    yi = round(y(i));
    if xi >= 1 && xi <= n && yi >= 1 && yi <= n
        psf(yi, xi) = psf(yi, xi) + 1;
    end
end

s = sum(psf(:));
if s <= 0
    psf(round(cy), round(cx)) = 1;
    s = 1;
end
psf = psf / s;
end
