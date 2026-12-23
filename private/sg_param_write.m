function sg_param_write(file, p)
% SG_PARAM_WRITE  Write a struct as an elastix parameter file.
%
%   sg_param_write(file, p) writes one line "(Name value ...)" per field of
%   p, in the order of the fields: char values and cells of char in
%   quotes, logical values as "true"/"false", numbers unquoted and
%   without loss of precision (sg_num2str). Empty fields are left out.
%   sg_param_read reads such files.

names = fieldnames(p);
lines = cell(numel(names), 1);
for k = 1:numel(names)
    v = p.(names{k});
    if ischar(v)
        w = quote(v, names{k});
    elseif iscellstr(v)
        w = strjoin(cellfun(@(x) quote(x, names{k}), v(:)', 'UniformOutput', false), ' ');
    elseif islogical(v)
        tf = {'"false"', '"true"'};
        w = strjoin(tf(double(v(:)') + 1), ' ');
    elseif isnumeric(v) && isreal(v)
        w = sg_num2str(v);
    else
        error('stackGPS:parameterFile', 'The transform field %s cannot be written for transformix.', names{k});
    end
    if ~isempty(v)
        lines{k} = ['(' names{k} ' ' w ')'];
    end
end
lines = lines(~cellfun(@isempty, lines));
fid = fopen(file, 'w');
if fid < 0
    error('stackGPS:parameterFile', 'Cannot write the parameter file %s.', file);
end
closer = onCleanup(@() fclose(fid));
fprintf(fid, '%s\n', lines{:});
end

function w = quote(v, name)
if size(v, 1) > 1 || any(v == '"') || any(v == 10) || any(v == 13)
    error('stackGPS:parameterFile', 'The transform field %s has text that cannot be written for transformix.', name);
end
w = ['"' v '"'];
end
