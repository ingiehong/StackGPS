
% Demo script for starting a StackGPS session 
% Resolution values are default for 20X Sutter 2P microscope at 512x512
% acquisition and 1um z-steps.
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016

%[registered_image, moving_image, fixed_image, transformation, fit, movingFileName, fixedFileName ] = stackGPS(moving_image, fixed_image, moving_res, fixed_res);
moving_image=[];
fixed_image=[];
% These values are used for both files, also when a file stores its own
% pixel size (the reader then prints 'The metadata suggests a pixel size of
% ...'). To use the pixel size stored in each file (ImageJ/OME TIFF), set
% moving_res=[]; fixed_res=[]; a file without one then gets the pixel size
% of the other image (warning stackGPS:pixelSizeAssumed), and 1x1x1 pixels
% are used only when neither the fixed nor the moving file stores one.
moving_res=[389/512 389/512 1 1];
fixed_res=[389/512 389/512 1 1];
channels=1;
use_highpassfilt=true;
[registered_image, moving_image, fixed_image, transformation, fit, movingFileName, fixedFileName ] = stackGPS( moving_image, fixed_image, moving_res, fixed_res, channels, use_highpassfilt);
