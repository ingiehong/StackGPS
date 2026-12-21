function [transformation, fit, registered_image, t] = reg2D(fixed, target, bVerbose)
% reg2D is a wrapper for ELASTIX for 2D-to-2D registration
% Given two 2D matrix images (fixed, target) it finds a Euler transfomation
% that minimizes a fit function through ELASTIX registration.
%
% t is the elastix transform struct (in pixel units, as the images are
% passed without a pixel size); transformix(t, frame) resamples another
% frame of the same size in the same way.

%tic
[execution_path,~,~] = fileparts( mfilename('fullpath') );

if nargin<3 || isempty(bVerbose)
    options.verbose=false;
else
    options.verbose=bVerbose;
end

% The parameter file lives next to this function (fullfile: any platform)
[t, immreg, iterinfo] = elastix(fullfile(execution_path, 'Parameters_Rigid_2Dto2D.txt'), fixed, target, options);
%elapsed_time=toc;

transformation=t.TransformParameters;
registered_image=immreg.data;
%imagesc(immreg.data)
% Final elastix metric value: that of the finest resolution level, which
% gives the result. The top fields of iterinfo describe the coarsest level
% (R0); iterinfo.Level{end} is the finest (gerardus fork, December 2026).
if isfield(iterinfo, 'Level') && ~isempty(iterinfo.Level) && ~isempty(iterinfo.Level{end}.Metric)
    fit = iterinfo.Level{end}.Metric(end);
else
    fit = iterinfo.Metric(end);
end
