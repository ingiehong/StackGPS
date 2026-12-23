function [data, info] = sg_mha_read(file)
% SG_MHA_READ  Read a MetaImage file (.mha, or .mhd with its data file).
%
%   [data, info] = sg_mha_read(file) reads the images that elastix and
%   transformix write (one channel, uncompressed). data is Y-X or Y-X-Z,
%   in the class of the element type (single for MET_FLOAT).
%   info.spacing, info.origin  voxel size and centre of the first voxel,
%                              x y z order as in the file
%   info.dims                  DimSize (x y z)
%   info.direction             TransformMatrix as an NDims x NDims matrix
%   The data file (ElementDataFile) is LOCAL (after the header) or a file
%   name relative to the folder of the header.

fid = fopen(file, 'r');
if fid < 0
    error('stackGPS:readImage', 'Cannot open the elastix result %s.', file);
end
closer = onCleanup(@() fclose(fid));
h = struct();
while true
    line = fgetl(fid);
    if ~ischar(line)
        error('stackGPS:readImage', 'No ElementDataFile line in %s.', file);
    end
    tok = regexp(line, '^\s*(\w+)\s*=\s*(.*?)\s*$', 'tokens', 'once');
    if isempty(tok)
        continue
    end
    h.(tok{1}) = tok{2};
    if strcmp(tok{1}, 'ElementDataFile')
        break
    end
end
pos = ftell(fid);

n = header_numbers(h, 'NDims', []);
dims = header_numbers(h, 'DimSize', []);
if isempty(n) || numel(dims) ~= n
    error('stackGPS:readImage', 'Bad NDims or DimSize in %s.', file);
end
info.dims = dims;
info.spacing = header_numbers(h, 'ElementSpacing', ones(1, n));
info.origin = header_numbers(h, {'Offset', 'Position', 'Origin'}, zeros(1, n));
direction = header_numbers(h, {'TransformMatrix', 'Rotation', 'Orientation'}, reshape(eye(n), 1, []));
info.direction = reshape(direction, n, n)';
if header_numbers(h, 'ElementNumberOfChannels', 1) ~= 1
    error('stackGPS:readImage', '%s has several channels per voxel.', file);
end
if strcmpi(header_text(h, 'CompressedData'), 'True')
    error('stackGPS:readImage', ['%s is compressed: set (CompressResultImage "false") in the ' ...
        'elastix parameter file.'], file);
end
types = {'MET_UCHAR', 'uint8'; 'MET_CHAR', 'int8'; 'MET_USHORT', 'uint16'; 'MET_SHORT', 'int16'; ...
    'MET_UINT', 'uint32'; 'MET_INT', 'int32'; 'MET_FLOAT', 'float32'; 'MET_DOUBLE', 'float64'; ...
    'MET_LONG_LONG', 'int64'; 'MET_ULONG_LONG', 'uint64'};
bytes = [1 1 2 2 4 4 4 8 8 8];
k = find(strcmp(types(:, 1), header_text(h, 'ElementType')));
if isempty(k)
    error('stackGPS:readImage', 'Element type %s of %s is not supported.', header_text(h, 'ElementType'), file);
end
if strcmpi(header_text(h, 'BinaryDataByteOrderMSB'), 'True') || strcmpi(header_text(h, 'ElementByteOrderMSB'), 'True')
    order = 'ieee-be';
else
    order = 'ieee-le';
end
count = prod(dims);

datafile = header_text(h, 'ElementDataFile');
if strcmpi(datafile, 'LOCAL')
    datafile = file;
else
    if any(datafile == '%') || strncmpi(datafile, 'LIST', 4)
        error('stackGPS:readImage', 'Image slices in several files (%s) are not supported.', file);
    end
    folder = fileparts(file);
    if ~isempty(folder)
        datafile = fullfile(folder, datafile);
    end
    pos = 0;
end
fd = fopen(datafile, 'r', order);
if fd < 0
    error('stackGPS:readImage', 'Cannot open the image data file %s.', datafile);
end
closer2 = onCleanup(@() fclose(fd));
skip = header_numbers(h, 'HeaderSize', 0);
if skip == -1
    status = fseek(fd, -count * bytes(k), 'eof');   % the data end the file
else
    status = fseek(fd, pos + skip, 'bof');
end
if status ~= 0
    error('stackGPS:readImage', 'The image data in %s are too short.', datafile);
end
data = fread(fd, count, ['*' types{k, 2}]);
if numel(data) ~= count
    error('stackGPS:readImage', 'The image data in %s are too short.', datafile);
end
if n == 2
    data = reshape(data, dims(1), dims(2)).';
else
    data = permute(reshape(data, dims), [2 1 3:n]);
end
end

function v = header_numbers(h, keys, default)
% numbers of the first key of keys that the header has, else default
if ischar(keys)
    keys = {keys};
end
v = default;
for k = 1:numel(keys)
    if isfield(h, keys{k})
        v = str2double(regexp(strtrim(h.(keys{k})), '\s+', 'split'));
        return
    end
end
end

function t = header_text(h, key)
t = '';
if isfield(h, key)
    t = h.(key);
end
end
