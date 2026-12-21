function filtered_image = highpassfilt2(raw_image,sigma) 
% Highpass-filters an image by subtracting a gaussian filtered image (2-D
% filter: a 3d stack is filtered plane by plane; see highpassfilt3 for 3-D)
% 
% raw_image: uint16 2d image or 3d stack
% sigma: gaussian filter kernel width
% filtered_image: int16, or single when a value exceeds 32767 (bright data)
%
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016

if exist('imgaussfilt', 'file') == 2
    smoothed_image = imgaussfilt(raw_image,sigma);
else
    % the same 2-D filter in base MATLAB (imgaussfilt defaults: kernel size
    % 2*ceil(2*sigma)+1, replicated borders), plane by plane
    r = ceil(2*sigma);
    k = exp(-(-r:r).^2/(2*sigma^2));
    k = k/sum(k);
    padded = double(raw_image([ones(1,r) 1:end end*ones(1,r)], [ones(1,r) 1:end end*ones(1,r)], :));
    smoothed_image = zeros(size(raw_image));
    for z = 1:size(raw_image,3)
        smoothed_image(:,:,z) = conv2(k, k, padded(:,:,z), 'valid');
    end
    smoothed_image = cast(smoothed_image, class(raw_image));
end
% The difference in double precision: int16 arithmetic clipped values of
% 32768 and more. Both terms are rounded as int16() rounded them, so for
% input below 32768 the result is the same as before when it fits in
% int16. The result is int16 when it fits, otherwise single, as in
% highpassfilt3.
filtered_image = round(double(raw_image)) - round(double(smoothed_image));
filtered_image = filtered_image - min(filtered_image(:));
if max(filtered_image(:)) <= 32767
    filtered_image = int16(filtered_image);
else
    filtered_image = single(filtered_image);
end
