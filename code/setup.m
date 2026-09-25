function setup()
%SETUP  Put the package on the path and create the output folders.
%
%   The screening layer (src/screening) is pure MATLAB and needs nothing else.
%   The simulation layer (src/eor) needs MRST 2026a, found by mrst_root.m
%   through the MRST_ROOT environment variable or a copy in code/MRST-2026a.

here = fileparts(mfilename('fullpath'));
addpath(here);
addpath(genpath(fullfile(here, 'src')));
if ~exist(fullfile(here, 'results'), 'dir'), mkdir(fullfile(here, 'results')); end
if ~exist(fullfile(here, 'figures'), 'dir'), mkdir(fullfile(here, 'figures')); end
fprintf('Paths set. Outputs: results/ and figures/, relative to the package root.\n');
r = getenv('MRST_ROOT');
if isempty(r)
    fprintf(['Note: MRST_ROOT is not set. The screening layer runs without it;\n' ...
             'the simulation layer will need it.\n']);
end
end
