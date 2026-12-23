function txt = sg_num2str(x)
% SG_NUM2STR  Decimal text for numbers, exact to the last bit.
%
%   txt = sg_num2str(x) writes the elements of x separated by spaces, each
%   with 15 significant digits if str2double of that text is exactly the
%   same double, otherwise with 17 digits (enough for any double).
%   Integers come out without a decimal point, e.g. '256 256 81'.

x = double(x(:)');
if any(~isfinite(x))
    error('stackGPS:number', 'Cannot write %s for elastix: only finite numbers.', mat2str(x));
end
c = cell(1, numel(x));
for k = 1:numel(x)
    c{k} = sprintf('%.15g', x(k));
    if str2double(c{k}) ~= x(k)
        c{k} = sprintf('%.17g', x(k));
    end
end
txt = strjoin(c, ' ');
