function root = mrst_root()
%MRST_ROOT  Locate MRST 2026a for this package.
%
%   The copy shipped inside the package, code/MRST-2026a, wins. The MRST_ROOT
%   environment variable overrides it, which is how a second machine points the
%   package at its own installation without editing any file.

here = fileparts(mfilename('fullpath'));
cand = {getenv('MRST_ROOT'), fullfile(here, 'MRST-2026a')};
for i = 1:numel(cand)
    if ~isempty(cand{i}) && exist(fullfile(cand{i}, 'startup.m'), 'file') == 2
        root = cand{i};
        return
    end
end
error(['mrst_root: MRST not found. Place the MRST-2026a folder, the one ' ...
       'holding startup.m, inside the package next to setup.m, or set the ' ...
       'MRST_ROOT environment variable.']);
end
