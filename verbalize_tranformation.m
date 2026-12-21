function verbalize_tranformation(transformation, goniometer_cfg)
% Present transformation parameters
%
%   transformation: elastix Euler parameters [rx ry rz tx ty tz] (radians;
%       shift in units of the voxel size) from stackGPS / findposition3D
%   goniometer_cfg (optional): passed on to goniometer_settings
%
% Prints the shift and the Euler angles (2 decimals, with their sign
% conventions), the optical-axis tilt and the two-goniometer settings that
% null it (goniometer_settings.m).
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016

if nargin < 2, goniometer_cfg = struct(); end
p = transformation(:)';

disp([num2str(round(100*p(6))/100) ' unit Z-shift between moving and fixed reference image corresponds to best registration.' ]);
disp(['Transformation X-Y-Z (units; displacement of the specimen in the new stack): ' num2str(round(100*p(4:6))/100)]);
disp(['Euler Angles (deg, X-Y-Z axis; negated, i.e. the rotation to apply - exact only for small angles): ' ...
    num2str(round(-100*p(1:3)*360/pi/2)/100)])
g = goniometer_settings(p(1:3), goniometer_cfg);
% Goniometers are named by their rotation axis in image coordinates. The one
% that rotates about image X levels the slope along Y, and vice versa (the
% manuscript's step 37 names a goniometer by the slope it levels).
disp(['Optical-axis tilt: ' num2str(g.tilt_deg, '%.2f') ' deg. To remove it, turn the goniometers by: ' ...
    num2str(g.dx_deg, '%.2f') ' deg about image X (levels the slope along Y), ' ...
    num2str(g.dy_deg, '%.2f') ' deg about image Y (levels the slope along X); computed for the ' ...
    upper(g.lower) '-axis goniometer mounted below the other.'])
disp(['Dialling the Euler angles instead would leave ' num2str(g.naive_residual_tilt_deg, '%.2f') ...
    ' deg of tilt. In-plane rotation (about Z) left, which the goniometers cannot remove: ' ...
    num2str(g.yaw_left_deg, '%.2f') ' deg.'])
