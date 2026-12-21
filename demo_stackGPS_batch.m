
% Demo script for starting a StackGPS_batch session 
% Resolution values are default for 20X Sutter 2P microscope at 1024x1024,3x zoom
% acquisition and 1um z-steps.
% If multi-channel, StackGPS_batch will attempt to do multichannel
% registration.
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016

moving_image=[];
fixed_image=[];
% 3x zoom on 20x objective 
% These values are used for every file, also when a file stores its own
% pixel size (the reader then prints 'The metadata suggests a pixel size of
% ...'). To use the pixel size stored in each file (ImageJ/OME TIFF), set
% moving_res=[]; fixed_res=[]; a file without one then gets the pixel size
% of the other image (warning stackGPS:pixelSizeAssumed), and 1x1x1 pixels
% are used only when neither the fixed nor the moving file stores one.
moving_res=[389/3/1024 389/3/1024 1 1 ];
fixed_res=[389/3/1024 389/3/1024 1 1 ];
channels=0;
use_highpassfilt=false;

[registered_image, moving_image, fixed_image, transformation, fit, movingFileName, fixedFileName ] = stackGPS_batch( moving_image, fixed_image, moving_res, fixed_res, channels, use_highpassfilt);
% 5x zoom on 40x objective of in vitro scope
%[registered_image, moving_image, fixed_image, transformation, fit, movingFileName, fixedFileName ] = stackGPS_batch([], [],  [80/1024 80/1024 1 1 ] , [80/1024 80/1024 1 1] );