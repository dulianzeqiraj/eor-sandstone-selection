function progress_write(stage, pct, detail)
%PROGRESS_WRITE  Write the job's progress to results/progress.json.
%
%   Writes results/progress.json atomically, write to a temporary file then
%   rename, so that a reader never sees a half written file.

here = fileparts(fileparts(fileparts(mfilename('fullpath'))));   % package root
outd = fullfile(here, 'results');
if ~exist(outd, 'dir'), mkdir(outd); end
tmp = fullfile(outd, 'progress.tmp');
fin = fullfile(outd, 'progress.json');
fid = fopen(tmp, 'w');
fprintf(fid, '{"stage":"%s","pct":%.1f,"detail":"%s","t":"%s"}', ...
        strrep(stage, '"', ''''), max(0, min(100, pct)), ...
        strrep(detail, '"', ''''), datestr(now, 'HH:MM:SS')); %#ok<TNOW1,DATST>
fclose(fid);
movefile(tmp, fin, 'f');
end
