function sg_mha_write(file, data, spacing, origin)
% SG_MHA_WRITE  Write one image channel as a MetaImage file (.mha) for elastix.
%
%   sg_mha_write(file, data, spacing, origin)
%   data     Y-X or Y-X-Z array: uint8 or logical, int8, uint16, int16,
%            uint32, int32, single or double; written in its own type
%            (no scaling)
%   spacing  voxel size, origin centre of the first voxel, both in the
%            order rows(Y) cols(X) slices(Z) (1 x 3; a 2D image uses the
%            first two)
%
% MetaImage stores x (columns) fastest, then y (rows), then z, so the data
% are written in the order of permute(data, [2 1 3]) and the header gives
% DimSize, ElementSpacing and Offset as x y z. The header is text (LF line
% ends, the keys that ITK and so elastix itself write) followed by the
% little-endian binary data in the same file (ElementDataFile = LOCAL).
% The orientation is the identity. Voxel size and origin are written with
% 13 significant digits, the precision with which earlier StackGPS
% versions (through the gerardus toolbox) gave them to elastix, so that
% registrations give the same results as before.

if ndims(data) > 3
    error('stackGPS:image', 'sg_mha_write writes one 2D or 3D channel at a time.');
end
if size(data, 3) > 1
    n = 3;
else
    n = 2;
end
xyz = [2 1 3];
xyz = xyz(1:n);
dims = [size(data, 1) size(data, 2) size(data, 3)];
switch class(data)
    case {'uint8', 'logical'}
        etype = 'MET_UCHAR';  prec = 'uint8';
    case 'int8'
        etype = 'MET_CHAR';   prec = 'int8';
    case 'uint16'
        etype = 'MET_USHORT'; prec = 'uint16';
    case 'int16'
        etype = 'MET_SHORT';  prec = 'int16';
    case 'uint32'
        etype = 'MET_UINT';   prec = 'uint32';
    case 'int32'
        etype = 'MET_INT';    prec = 'int32';
    case 'single'
        etype = 'MET_FLOAT';  prec = 'float32';
    case 'double'
        etype = 'MET_DOUBLE'; prec = 'float64';
    otherwise
        error('stackGPS:imageClass', 'Images of class %s cannot be given to elastix.', class(data));
end
if islogical(data)
    data = uint8(data);
end
eyen = eye(n);
hdr = {'ObjectType = Image'
       sprintf('NDims = %d', n)
       'BinaryData = True'
       'BinaryDataByteOrderMSB = False'
       'CompressedData = False'
       ['TransformMatrix = ' sg_num2str(eyen(:))]
       ['Offset = ' digits13(origin(xyz))]
       ['ElementSpacing = ' digits13(spacing(xyz))]
       ['DimSize = ' sg_num2str(dims(xyz))]
       ['ElementType = ' etype]
       'ElementDataFile = LOCAL'};

fid = fopen(file, 'w', 'ieee-le');
if fid < 0
    error('stackGPS:writeImage', 'Cannot write the temporary image %s.', file);
end
closer = onCleanup(@() fclose(fid));
fprintf(fid, '%s\n', hdr{:});
count = fwrite(fid, permute(data, [2 1 3]), prec);
if count ~= numel(data)
    error('stackGPS:writeImage', 'Could not write all of %s (disk full?).', file);
end
end

function txt = digits13(x)
x = double(x(:)');
if any(~isfinite(x))
    error('stackGPS:image', 'The voxel size and origin must be finite: %s.', mat2str(x));
end
txt = strtrim(sprintf('%.13g ', x));
end
