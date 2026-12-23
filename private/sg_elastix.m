function [t, reg, iterinfo] = sg_elastix(paramfile, fixed, moving, opts)
% SG_ELASTIX  Register an image to another one with the elastix program.
%
%   [t, reg, iterinfo] = sg_elastix(paramfile, fixed, moving, opts)
%
%   paramfile      elastix parameter file; elastix gets an unchanged copy in
%                  the temporary folder, so that on Windows only the
%                  folders of elastix and of the temporary files reach the
%                  cmd.exe command line (see sg_command_line)
%   fixed, moving  image structs from sg_image, or plain arrays (voxel size
%                  1: a 2D frame is registered in pixels); Y-X, Y-X-Z or
%                  Y-X-Z-1-C. Several channels C are registered together
%                  (elastix -f0 -m0 -f1 -m1 ...; the parameter file sets
%                  up one metric per channel).
%   opts           settings, see sg_settings (e.g. struct('verbose', true))
%
%   t         the transform found: TransformParameters.0.txt as a struct
%             (sg_param_read), e.g. t.TransformParameters, t.Spacing (x y z);
%             sg_transformix applies it to other images
%   reg       image struct (sg_image) of the moving image resampled onto the
%             grid of the fixed image: .data in the ResultImagePixelType of
%             the parameter file (single for "float"), DefaultPixelValue
%             outside the moving image; channels 2.. are resampled with
%             transformix
%   iterinfo  iterinfo.Level{L}: iterations of resolution level L, the
%             last one the finest (IterationInfo.0.R<L-1>.txt): .Metric,
%             .ItNr, .columns (names) and .values (all columns)
%
% The images are written for elastix as MetaImage files (sg_mha_write) in
% a temporary folder (sg_workdir), in which elastix runs (sg_run) and
% which is deleted afterwards.

if nargin < 4
    opts = struct();
end
s = sg_settings(opts);
[F, fspacing, forigin] = sg_image_geometry(fixed, 'fixed');
[M, mspacing, morigin] = sg_image_geometry(moving, 'moving');
nc = size(F, 5);
if size(M, 5) ~= nc
    error('stackGPS:channels', 'The fixed image has %d channel(s), the moving image %d.', nc, size(M, 5));
end
if exist(paramfile, 'file') ~= 2
    error('stackGPS:parameterFile', 'The elastix parameter file %s does not exist.', paramfile);
end

[w, cleanup] = sg_workdir(s); %#ok<ASGLU> deletes w when this function ends
outdir = fullfile(w, 'out');
make_folder(outdir);
pcopy = fullfile(w, 'parameters.txt');
copy_bytes(paramfile, pcopy);
args = {};
mfile = cell(1, nc);
for c = 1:nc
    ffile = fullfile(w, sprintf('fixed_%d.mha', c - 1));
    mfile{c} = fullfile(w, sprintf('moving_%d.mha', c - 1));
    sg_mha_write(ffile, F(:, :, :, 1, c), fspacing, forigin);
    sg_mha_write(mfile{c}, M(:, :, :, 1, c), mspacing, morigin);
    args = [args {sprintf('-f%d', c - 1), ffile, sprintf('-m%d', c - 1), mfile{c}}]; %#ok<AGROW>
end
args = [args {'-out', outdir, '-p', pcopy}];
sg_run('elastix', args, s, outdir, 'Registration failed', w);

tfile = fullfile(outdir, 'TransformParameters.0.txt');
if exist(tfile, 'file') ~= 2
    error('stackGPS:noResult', 'Registration failed: elastix wrote no TransformParameters.0.txt.');
end
t = sg_param_read(tfile);
fmt = 'mhd';
if isfield(t, 'ResultImageFormat') && ischar(t.ResultImageFormat)
    fmt = t.ResultImageFormat;
end
result = fullfile(outdir, ['result.0.' fmt]);
if exist(result, 'file') ~= 2
    error('stackGPS:noResult', ['Registration failed: elastix wrote no result image %s. The ' ...
        'parameter file must ask for a MetaImage result: (WriteResultImage "true") and ' ...
        '(ResultImageFormat "mhd").'], ['result.0.' fmt]);
end
[data, info] = sg_mha_read(result);
for c = 2:nc
    % elastix resamples only the first moving channel
    cdir = fullfile(w, sprintf('channel_%d', c - 1));
    make_folder(cdir);
    what = sprintf('Registration failed (resampling channel %d of %d)', c, nc);
    sg_run('transformix', {'-in', mfile{c}, '-out', cdir, '-tp', tfile}, s, cdir, what, w);
    cresult = fullfile(cdir, ['result.' fmt]);
    if exist(cresult, 'file') ~= 2
        error('stackGPS:noResult', '%s: transformix wrote no result.%s.', what, fmt);
    end
    data = cat(5, data, sg_mha_read(cresult));
end
xyz = [2 1 3];
n = numel(info.spacing);
reg = sg_image(data, info.spacing(xyz(1:n)), info.origin(xyz(1:n)));
iterinfo = read_iterations(outdir);
end

function make_folder(d)
[ok, msg] = mkdir(d);
if ~ok
    error('stackGPS:tempFolder', 'Cannot make the temporary folder %s: %s', d, strtrim(msg));
end
end

function copy_bytes(src, dst)
% byte copy with fopen/fread/fwrite: GNU Octave's copyfile runs xcopy or
% cp through the shell, which a path with % or ! could break
fid = fopen(src, 'r');
if fid < 0
    error('stackGPS:parameterFile', 'Cannot read the elastix parameter file %s.', src);
end
b = fread(fid, Inf, '*uint8');
fclose(fid);
fid = fopen(dst, 'w');
if fid < 0
    error('stackGPS:tempFolder', 'Cannot write the temporary file %s.', dst);
end
n = fwrite(fid, b, 'uint8');
fclose(fid);
if n ~= numel(b)
    error('stackGPS:tempFolder', 'Could not write all of %s (disk full?).', dst);
end
end

function iterinfo = read_iterations(outdir)
% IterationInfo.0.R<level>.txt, levels in numerical order (R10 after R9)
d = dir(fullfile(outdir, 'IterationInfo.0.R*.txt'));
level = nan(1, numel(d));
for k = 1:numel(d)
    tok = regexp(d(k).name, '^IterationInfo\.0\.R(\d+)\.txt$', 'tokens', 'once');
    if ~isempty(tok)
        level(k) = str2double(tok{1});
    end
end
d = d(~isnan(level));
[~, order] = sort(level(~isnan(level)));
d = d(order);
levels = cell(1, numel(d));
for k = 1:numel(d)
    levels{k} = read_iteration_file(fullfile(outdir, d(k).name));
end
iterinfo = struct('Level', {levels});
end

function L = read_iteration_file(file)
% tab-separated columns with a header line, e.g. 1:ItNr 2:Metric 3a:Time ...
txt = fileread(file);
lines = regexp(txt, '\r\n|\n|\r', 'split');
lines = lines(~cellfun(@isempty, strtrim(lines)));
L.columns = {};
L.values = zeros(0, 0);
if ~isempty(lines)
    L.columns = strtrim(regexp(lines{1}, '\t', 'split'));
    nc = numel(L.columns);
    rows = lines(2:end);
    words = regexp(strjoin(rows, ' '), '\S+', 'match');
    if numel(words) == nc * numel(rows)
        L.values = reshape(str2double(words), nc, numel(rows))';
    else
        L.values = nan(numel(rows), nc);   % a line with missing columns
        for i = 1:numel(rows)
            v = str2double(regexp(strtrim(rows{i}), '\s+', 'split'));
            n = min(numel(v), nc);
            L.values(i, 1:n) = v(1:n);
        end
    end
end
L.ItNr = column(L, '1:ItNr', 1);
L.Metric = column(L, '2:Metric', 2);   % with several metrics: their combination
end

function v = column(L, name, default)
% the column with this name (elastix 4.9 and 5.x name them alike), else
% column number default
k = find(strcmp(L.columns, name), 1);
if isempty(k) && default <= numel(L.columns)
    k = default;
end
if isempty(k)
    v = zeros(0, 1);
else
    v = L.values(:, k);
end
end
