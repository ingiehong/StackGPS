function p = sg_param_read(file)
% SG_PARAM_READ  Read an elastix parameter file into a struct.
%
%   p = sg_param_read(file), e.g. for the TransformParameters.0.txt that
%   elastix writes, has one field per line "(Name value value ...)", in
%   the order of the file. Text after // (outside quotes) is a comment.
%   Values: unquoted numbers -> double row vector, e.g. p.Size = [256 256 81];
%   one quoted word -> char, e.g. p.Transform = 'EulerTransform' (also
%   'true' and 'false'); several quoted words -> cell of char.
%   elastix 4.x (fixed decimals) and 5.x (round-trip doubles) files read
%   alike. sg_param_write writes such a struct back.

txt = fileread(file);
lines = regexp(txt, '\r\n|\n|\r', 'split');
p = struct();
for k = 1:numel(lines)
    line = lines{k};
    q = cumsum(line == '"');
    c = strfind(line, '//');
    c = c(mod(q(c), 2) == 0);           % // outside quotes
    if ~isempty(c)
        line = line(1:c(1) - 1);
    end
    line = strtrim(line);
    if numel(line) < 2 || line(1) ~= '(' || line(end) ~= ')'
        continue
    end
    words = regexp(line(2:end - 1), '"[^"]*"|[^\s"]+', 'match');
    if isempty(words)
        continue
    end
    name = words{1};
    if ~isvarname(name)
        error('stackGPS:parameterFile', 'Unexpected parameter name %s in %s.', name, file);
    end
    v = words(2:end);
    quoted = strncmp(v, '"', 1);
    v(quoted) = cellfun(@(w) w(2:end - 1), v(quoted), 'UniformOutput', false);
    numeric = cellfun(@(w) ~isempty(regexp(w, '^[-+]?(\d+\.?\d*|\.\d+)([eE][-+]?\d+)?$', 'once')), v);
    if isempty(v)
        p.(name) = [];
    elseif ~any(quoted) && all(numeric)
        p.(name) = str2double(v);
    elseif numel(v) == 1
        p.(name) = v{1};
    else
        p.(name) = v;
    end
end
