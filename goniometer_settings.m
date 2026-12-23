function g = goniometer_settings(euler_rad, cfg)
% GONIOMETER_SETTINGS  Two-goniometer correction that puts the tissue's optical
% axis back where it was in the reference session, from a StackGPS 3D result.
%
%   g = goniometer_settings(transformation(1:3))
%   g = goniometer_settings(transformation(1:3), cfg)
%
% euler_rad : transformation(1:3) returned by stackGPS / reg3D (elastix
%   EulerTransform, R = Rz*Rx*Ry, mapping reference (fixed) coordinates to the
%   new session (moving)).
% cfg (optional struct):
%   lower             'x' or 'y' : which goniometer is the lower (carrying)
%                     stage of the Go2-stage. Default 'y'. Goniometers are named
%                     by their rotation axis in image coordinates: 'x' rotates
%                     about image X and so levels the slope along Y. (Protocol
%                     step 37 names a goniometer by the slope it levels, so its
%                     'x-axis goniometer' is this function's 'y'.)
%   lower_reading_deg current reading of the lower goniometer relative to the
%                     position where the upper axis is perpendicular to the
%                     optical axis (default 0; matters only for large angles).
%   sign_x, sign_y    +1/-1 mapping between a positive rotation about the
%                     image x/y axis and the dial direction. Determine once:
%                     turn one goniometer by e.g. +2 deg, take a stack, register,
%                     and compare with the reported rotation (default +1).
%
% Returns (degrees):
%   g.dx_deg, g.dy_deg   what to add to the goniometers rotating about image
%                        X and Y (see cfg.lower for the naming)
%   g.tilt_deg           current tilt between reference and new optical axes
%   g.yaw_left_deg       in-plane rotation that two goniometers cannot remove
%   g.naive_dx_deg, g.naive_dy_deg  the displayed -theta_x, -theta_y
%   g.naive_residual_tilt_deg       tilt left if those were dialled instead
%   g.residual_tilt_deg  tilt left after these settings (~0 by construction)
%   g.lower              cfg.lower ('x' or 'y'; not an angle)
%
% Why: StackGPS displays -theta of a Z-X-Y Euler decomposition with the
% in-plane rotation applied LAST. The Go2-stage has no in-plane axis and its
% goniometers are stacked, so dialling -theta_x and -theta_y leaves a tilt of
% roughly (tilt x yaw in radians): ~1.3-1.5 deg for the 15 deg demo data
% (yaw 6 deg), ~0.01 deg for the 1 deg demo. These settings null the tilt in
% one round (in silico 0.04 deg; reading the dials to 0.1 deg keeps later
% rounds at 0.04-0.11 deg).

if nargin < 2 || isempty(cfg), cfg = struct(); end
if ~isfield(cfg, 'lower'), cfg.lower = 'y'; end
if ~isfield(cfg, 'lower_reading_deg'), cfg.lower_reading_deg = 0; end
if ~isfield(cfg, 'sign_x'), cfg.sign_x = 1; end
if ~isfield(cfg, 'sign_y'), cfg.sign_y = 1; end

R = euler_zxy(euler_rad);
n = R(:, 3);                           % reference optical axis seen in the new session
a0 = cfg.lower_reading_deg * pi / 180;

switch lower(cfg.lower)
    case 'x'        % C = Rx(a0+dx) * Ry(dy) * Rx(-a0)
        m = rotx(-a0) * n;
        dx = asin(max(-1, min(1, m(2)))) - a0;
        dy = atan2(-m(1), m(3));
        C = rotx(a0 + dx) * roty(dy) * rotx(-a0);
    case 'y'        % C = Ry(b0+dy) * Rx(dx) * Ry(-b0)
        m = roty(-a0) * n;
        dy = -asin(max(-1, min(1, m(1)))) - a0;
        dx = atan2(m(2), m(3));
        C = roty(a0 + dy) * rotx(dx) * roty(-a0);
    otherwise
        error('cfg.lower must be ''x'' or ''y''.');
end

R2 = C * R;                            % pose after the correction: a rotation about z
g.tilt_deg = acosd(max(-1, min(1, n(3))));
g.dx_deg = cfg.sign_x * dx * 180 / pi;
g.dy_deg = cfg.sign_y * dy * 180 / pi;
g.yaw_left_deg = atan2(R2(2, 1), R2(1, 1)) * 180 / pi;
g.residual_tilt_deg = acosd(max(-1, min(1, R2(3, 3))));      % ~0 by construction

% what dialling the displayed values would leave
nx = -euler_rad(1); ny = -euler_rad(2);
if lower(cfg.lower) == 'x'
    Cn = rotx(a0 + nx) * roty(ny) * rotx(-a0);
else
    Cn = roty(a0 + ny) * rotx(nx) * roty(-a0);
end
Rn = Cn * R;
g.naive_dx_deg = cfg.sign_x * nx * 180 / pi;
g.naive_dy_deg = cfg.sign_y * ny * 180 / pi;
g.naive_residual_tilt_deg = acosd(max(-1, min(1, Rn(3, 3))));
g.lower = cfg.lower;
end

function R = euler_zxy(p)
R = rotz(p(3)) * rotx(p(1)) * roty(p(2));
end

function R = rotx(a)
R = [1 0 0; 0 cos(a) -sin(a); 0 sin(a) cos(a)];
end

function R = roty(a)
R = [cos(a) 0 sin(a); 0 1 0; -sin(a) 0 cos(a)];
end

function R = rotz(a)
R = [cos(a) -sin(a) 0; sin(a) cos(a) 0; 0 0 1];
end
