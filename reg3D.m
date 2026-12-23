function [transformation, fit, registered_image, t] = reg3D(fixed, target, bVerbose)
% reg3D is a wrapper for ELASTIX for 3D-to-3D registration
% Given two 3D images (fixed, target) it finds a Euler transformation
% that minimizes a fit function through ELASTIX registration.
% Multi-channel images also supported (Y-X-Z-1-C). fixed and target are
% image structs (.data, .axis(k).spacing), as findposition3D makes them
% (private/sg_image), not plain arrays.

%tic
[execution_path,~,~] = fileparts( mfilename('fullpath') );

if nargin<3 || isempty(bVerbose)
    options.verbose=false;
else
    options.verbose=bVerbose;
end

% The parameter files live next to this function (fullfile: any platform)
if ndims(fixed.data)==5 % Multimodal or monomodal registration
    [t, immreg, iterinfo] = sg_elastix(fullfile(execution_path, 'Parameters_Rigid_3Dto3D_MultiChannel.txt'), fixed, target, options);
else
    [t, immreg, iterinfo] = sg_elastix(fullfile(execution_path, 'Parameters_Rigid_3Dto3D.txt'), fixed, target, options);
end

%elapsed_time=toc;

transformation=t.TransformParameters;
registered_image=immreg.data;
%imagesc(immreg.data)
% Final elastix metric value: that of the last iteration of the finest
% resolution level (iterinfo.Level{end}), which gives the result; NaN if
% elastix logged no iteration.
fit = NaN;
if ~isempty(iterinfo.Level) && ~isempty(iterinfo.Level{end}.Metric)
    fit = iterinfo.Level{end}.Metric(end);
end
