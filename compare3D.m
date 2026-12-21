function compare3D(fixed_image,registered_image)

% Use imshowpair to visualize registration results
% Slice by slice (press a key for the next slice): blend of the fixed and
% the registered moving image, and their difference. Without the Image
% Processing Toolbox (imshowpair) the same views are drawn with image():
% each frame is scaled to [0 1] on its own, green = fixed, magenta =
% registered moving image; the difference is shown in gray.

use_toolbox = exist('imshowpair', 'file') == 2;
scrsz = get(0,'ScreenSize');
figure('Position',[50 50 scrsz(3)-100 scrsz(4)-200])
set(gcf,'Units','normalized')

for i=1:size(registered_image,3)
    scale_ratio=squeeze(mean(mean(registered_image(:,:,i),2),1))/squeeze(mean(mean(fixed_image(:,:,i),2),1));
    subplot(1,2,1)
    set(gca,'Position',[0 0 0.5 1])
    if use_toolbox
        imshowpair(fixed_image(:,:,i)*scale_ratio,uint16(registered_image(:,:,i))); %, 'montage')
    else
        a = scale01(double(fixed_image(:,:,i))*scale_ratio);
        b = scale01(double(uint16(registered_image(:,:,i))));
        image(cat(3, b, a, b));          % R = moving, G = fixed, B = moving
        axis image off
    end
    title(['Blend of fixed image (green) and registered moving image (magenta). Z=' num2str(i)])
    subplot(1,2,2)
    set(gca,'Position',[0.5 0 0.5 1])
    if use_toolbox
        imshowpair(fixed_image(:,:,i)*scale_ratio,uint16(registered_image(:,:,i)), 'diff'); %, 'montage')
    else
        d = abs(a - b);
        image(repmat(d, [1 1 3]));
        axis image off
    end
    title(['Difference between two images. Z=' num2str(i)])
    pause;
end

close(gcf)
end

function x = scale01(x)
x = (x - min(x(:))) / max(max(x(:)) - min(x(:)), eps);
end
