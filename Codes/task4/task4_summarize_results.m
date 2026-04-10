%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% TASK 4 RESULT SUMMARY
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

clear; clc;
script_dir = fileparts(mfilename('fullpath'));
res_path = fullfile(script_dir, 'task4_results_template.csv');
out_dir = fullfile(script_dir, 'output');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

T = readtable(res_path, 'TextType', 'string');

% Robust numeric parsing in case CSV columns are saved as text.
if ~isnumeric(T.NumMatches)
    T.NumMatches = str2double(string(T.NumMatches));
end
if ~isnumeric(T.RuntimeSec)
    T.RuntimeSec = str2double(string(T.RuntimeSec));
end

if any(ismissing(T.NumMatches)) || any(isnan(T.NumMatches))
    warning('Some NumMatches values are missing. Fill task4_results_template.csv first.');
end
if any(ismissing(T.RuntimeSec)) || any(isnan(T.RuntimeSec))
    warning('Some RuntimeSec values are missing. Fill task4_results_template.csv first.');
end

summary_method = groupsummary(T, 'Method', {'mean','std'}, {'NumMatches','RuntimeSec'});
summary_scene = groupsummary(T, {'SceneType','Method'}, {'mean'}, {'NumMatches','RuntimeSec'});

disp('===== Task 4 Summary by Method =====');
disp(summary_method);
disp('===== Task 4 Summary by SceneType+Method =====');
disp(summary_scene);

writetable(summary_method, fullfile(out_dir, 'task4_summary_by_method.csv'));
writetable(summary_scene, fullfile(out_dir, 'task4_summary_by_scene_method.csv'));

fprintf('Saved summary CSV files to: %s\n', out_dir);
