function H = read_gt_homography(gt_path)
%READ_GT_HOMOGRAPHY Read a 3x3 GT homography from text file.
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
