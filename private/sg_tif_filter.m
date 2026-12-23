function f = sg_tif_filter()
% SG_TIF_FILTER  File filter of the dialogs that ask for TIFF stacks.
%
%   f = sg_tif_filter() is given to uigetfile. MATLAB: '*.tif;*.tiff', as
%   before (MATLAB lists .tif and .tiff files and adds All Files). GNU
%   Octave reads a char filter as a file name and would list only the
%   *.tiff files, so there the cell form is used, which Octave reads as a
%   filter (and adds All Files): {'*.tif;*.tiff', 'TIFF files (*.tif, *.tiff)'}.

if exist('OCTAVE_VERSION', 'builtin')
    f = {'*.tif;*.tiff', 'TIFF files (*.tif, *.tiff)'};
else
    f = '*.tif;*.tiff';
end
