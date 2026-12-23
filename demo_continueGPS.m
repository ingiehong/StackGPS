
% Demo script for continuing a StackGPS session with given fixed image
% Resolution values are default for 20X Sutter 2P microscope at 512x512
% acquisition and 1um z-steps.
% fixed_image is the (unfiltered) reference returned by demo_startGPS; in a
% fresh workspace a dialog asks for the fixed image file as well.

%[registered_image, moving_image, fixed_image, transformation, fit, movingFileName, fixedFileName ] = stackGPS(moving_image, fixed_image, moving_res, fixed_res);
if ~exist('fixed_image', 'var'), fixed_image = []; end
moving_image=[];
% These values are used also when a file stores its own pixel size (the
% reader then prints 'The metadata suggests a pixel size of ...'). To use
% the pixel size stored in the files (ImageJ/OME TIFF), set moving_res=[];
% fixed_res=[]; an image without one (also the fixed_image array of
% demo_startGPS) then gets the pixel size of the other image (warning
% stackGPS:pixelSizeAssumed), and 1x1x1 pixels are used only when neither
% image has one.
moving_res=[389/512 389/512 1 1];
fixed_res=[389/512 389/512 1 1];
channels=1;
use_highpassfilt=true;
[registered_image, moving_image, fixed_image, transformation, fit, movingFileName, fixedFileName ] = stackGPS(moving_image, fixed_image, moving_res, fixed_res, channels, use_highpassfilt);
