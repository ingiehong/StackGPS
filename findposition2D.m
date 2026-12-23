function [registered_image, transformation, fit, best_slice, info] = findposition2D( moving_image, fixed_image, bVerbose, res)
% findposition2D.m : matches moving_image (2D) to individual stacks of
% fixed_image (2D or 3D) with rigid registration and finds best fit &
% transformation.
%
%   moving_image: 2D frame (rows x cols); fixed_image: rows x cols x slices
%   bVerbose (optional): show the elastix output
%   res (optional): voxel size of fixed_image [rows cols slices] for the
%       depth and the shift in physical units (default [1 1 1])
%
% The frame is registered to every slice (rigid 2D, elastix). The best
% slice is the one whose registered frame has the highest normalized
% cross-correlation (NCC) with the fixed slice at full resolution, over
% their overlap. elastix's metric value (fit), estimated from random
% samples, does not rank the slices reliably: on the demo data that of
% the finest level picked a neighbouring slice.
%
% Outputs:
%   registered_image  the frame resampled onto the best slice (single)
%   transformation    [theta tx ty] of the best slice (elastix: radians,
%                     pixels; maps fixed-slice pixels to frame pixels)
%   fit               elastix metric value of the best slice
%   best_slice        1-based index into fixed_image(:,:,k)
%   info              struct:
%     best_slice, z_subslice (fractional, from a parabola through the NCC
%     peak), z_um (depth from the first slice, units of res),
%     translation_px, translation_um ([x y]), angle_deg (the rotation to
%     apply to the specimen, i.e. -theta: the sign the GUI shows),
%     ncc and fit_elastix (per slice), transformation_per_slice,
%     t (elastix transform struct of the best slice, for transformix),
%     cancelled, n_registered (slices registered).
%
% The progress is plotted into a figure of its own. Closing it stops the
% plotting, not the search. Cancel in the waitbar stops the search: the
% result is then the best of the slices registered so far, and the warning
% findposition2D:cancelled is issued (an error with the same identifier if
% no slice was registered yet).

if nargin < 3 || isempty(bVerbose), bVerbose = false; end
if nargin < 4 || isempty(res), res = [1 1 1]; end
res = double(res(:)');
res(end+1:3) = 1;

nz = size(fixed_image, 3);
transformation = nan(nz, 3);
fit = nan(1, nz);
ncc = nan(1, nz);
t_slice = cell(1, nz);
registered_image = zeros(size(fixed_image, 1), size(fixed_image, 2), nz, 'single');

h = waitbar(0,'Initializing registration...','Name','Finding position within stack image',...
            'CreateCancelBtn',...
            'setappdata(gcbf,''canceling'',1)');
% the waitbar is deleted on exit, also when an error occurs
waitbar_cleanup = onCleanup(@() delete_if_valid(h));
plt = init_plot();

cancelled = false;
n_registered = 0;
for i=1:nz
    % Check for Cancel button press
    if cancel_requested(h)
        cancelled = true;
        break
    end
    % Update progress bar
    if ishandle(h)
        waitbar(i/nz,h,sprintf('Registering individual stacks...%d of %d', i, nz));
    end

    % Register with the elastix program (private/sg_elastix)
    [transformation(i,:), fit(i), registered_image(:,:,i), t_slice{i}] = reg2D(fixed_image(:,:,i), moving_image, bVerbose);
    ncc(i) = overlap_ncc(fixed_image(:,:,i), registered_image(:,:,i));
    n_registered = i;

    %Plot results
    [~,best_i] = max(ncc);
    plt = update_plot(plt, ncc, transformation, registered_image, i, best_i);
end

delete_if_valid(h)       % DELETE the waitbar; don't try to CLOSE it.

if n_registered == 0
    error('findposition2D:cancelled', 'The 2D search was cancelled before the first slice was registered.');
end
if cancelled
    warning('findposition2D:cancelled', ['The 2D search was cancelled after %d of %d slices: the best ' ...
        'slice below is the best of those %d only.'], n_registered, nz, n_registered);
end

[~, best_slice] = max(ncc);

% sub-slice depth: vertex of the parabola through the NCC peak and its neighbours
z_sub = best_slice;
if best_slice > 1 && best_slice < nz && all(isfinite(ncc(best_slice-1:best_slice+1)))
    y0 = ncc(best_slice-1); y1 = ncc(best_slice); y2 = ncc(best_slice+1);
    den = y0 - 2*y1 + y2;
    if den < 0
        z_sub = best_slice + 0.5 * (y0 - y2) / den;
    end
end

if abs(res(1) - res(2)) > 1e-6 * max(res(1:2))
    warning('findposition2D:anisotropic', ['Pixels are not square (%g x %g): the 2D registration ' ...
        'runs in pixel units, so the rotation is only approximate.'], res(1), res(2));
end

info = struct();
info.best_slice = best_slice;                         % 1-based index into fixed_image(:,:,k)
info.z_subslice = z_sub;                              % 1-based, fractional
info.z_um = (z_sub - 1) * res(3);                     % depth from the first slice (physical units)
info.translation_px = transformation(best_slice, 2:3);            % elastix x (columns), y (rows)
info.translation_um = transformation(best_slice, 2:3) .* res([2 1]);
info.angle_deg = -transformation(best_slice, 1) * 180 / pi;       % rotation to apply (GUI sign)
info.ncc = ncc;                                       % per-slice NCC curve (NaN: not registered)
info.fit_elastix = fit;                               % per-slice elastix metric as returned by reg2D: noisy
info.transformation_per_slice = transformation;
info.t = t_slice{best_slice};                         % elastix transform of the best slice
info.cancelled = cancelled;
info.n_registered = n_registered;

% Present transformation parameters
disp(['Slice ' num2str(best_slice) ' of the fixed reference image corresponds best to the moving image' ...
    ' (sub-slice estimate ' num2str(z_sub, '%.2f') ', depth ' num2str(info.z_um, '%.2f') ' units).']);
disp(['Transformation X-Y (pixels): ' num2str(info.translation_px) ...
    '   (units: ' num2str(info.translation_um) ')']);
disp(['Rotation to apply (deg, same sign as GUI): ' num2str(info.angle_deg)])

registered_image = registered_image(:,:,best_slice);
transformation = transformation(best_slice,:);
fit = fit(best_slice);
end

function c = overlap_ncc(a, b)
% Pearson correlation over the pixels where the resampled frame is defined
% (elastix fills pixels outside the moving image with DefaultPixelValue = 0).
m = b ~= 0;
if nnz(m) < 100
    c = -Inf;
    return
end
a = double(a(m)); b = double(b(m));
a = a - mean(a); b = b - mean(b);
c = sum(a .* b) / sqrt(sum(a .^ 2) * sum(b .^ 2) + eps);
end

function tf = cancel_requested(h)
% true once the waitbar's Cancel button was pressed (a deleted waitbar
% only stops the progress display)
tf = false;
if ishandle(h)
    c = getappdata(h, 'canceling');
    tf = ~isempty(c) && isequal(c(1), 1);
end
end

function delete_if_valid(h)
if ~isempty(h) && ishandle(h)
    delete(h)
end
end

function plt = init_plot()
% Figure with four axes for the search progress. The axes are addressed
% explicitly, so another figure (e.g. the StackGPS GUI) becoming current
% during the search does not receive the plots.
plt = struct('ok', true, 'fig', [], 'ax', {cell(1, 4)});
try
    plt.fig = figure('Name', 'StackGPS 2D search', 'NumberTitle', 'off');
    for k = 1:4
        plt.ax{k} = subplot(2, 2, k, 'Parent', plt.fig);
    end
catch err
    plt.ok = false;
    warning('findposition2D:plot', 'Cannot plot the search progress (%s).', err.message);
end
end

function plt = update_plot(plt, ncc, transformation, registered_image, i, best_i)
if ~plt.ok
    return
end
if ~ishandle(plt.fig)                 % closed by the user: stop plotting
    plt.ok = false;
    return
end
try
    % Current figure and axes are set as well: GNU Octave's imagesc draws
    % into the current axes whatever axes it is given.
    set(0, 'CurrentFigure', plt.fig);

    ax = plt.ax{1};
    set(plt.fig, 'CurrentAxes', ax);
    cla(ax)
    plot(ax, ncc)
    title(ax, 'NCC of registered frame vs. slice')
    hold(ax, 'on')
    plot(ax, best_i, ncc(best_i), 'ro')

    ax = plt.ax{2};
    set(plt.fig, 'CurrentAxes', ax);
    cla(ax)
    plot(ax, transformation(1:i,2), transformation(1:i,3), 'b-o')
    title(ax, 'Transformation X-Y (pixels)')
    hold(ax, 'on')
    plot(ax, transformation(best_i,2), transformation(best_i,3), 'ro')

    ax = plt.ax{3};
    set(plt.fig, 'CurrentAxes', ax);
    cla(ax)
    plot(ax, -transformation(1:i,1)*180/pi)
    title(ax, 'Rotation to apply (deg)')
    hold(ax, 'on')
    plot(ax, best_i, -transformation(best_i,1)*180/pi, 'ro')

    ax = plt.ax{4};
    set(plt.fig, 'CurrentAxes', ax);
    imagesc(registered_image(:,:,best_i))
    title(ax, 'Best fitted image')
catch err
    plt.ok = false;
    warning('findposition2D:plot', 'Plotting the search progress failed (%s); the search goes on without it.', err.message);
end
end
