% Quick parse to table of waitkeys_test.m output.
% mat files saved based on computer (win11 or win7)
% tested two functions. kbqueue and kbcheck. 
% kbcheck fails to see '=' TTL pulse from scanner 16-19% of the time
%   took 10 tries to miss a start on Win7
% 20261222WF - init
x=struct();
ttl_times={};
d = dir('*/*.mat');
expectTR = 1.330;
figure(1);
for i=1:numel(d)
    f=d(i);
    res = load(fullfile(f.folder,f.name));
    missed_array = diff(res.res) > expectTR+0.2;
    nmiss = sum(missed_array);
    [~,x(i).folder] = fileparts(f.folder);
    x(i).func = regexp(f.name,'(?<=func-)[a-z]+','match')
    x(i).ncalc=nmiss + length(res.res);
    x(i).nmiss = nmiss;
    x(i).nexpect = round((res.res(end)-res.res(1) )/ expectTR +1.01);
    x(i).misspercent = nmiss / x(i).nexpect * 100;
    plot(1:length(res.res),[0 missed_array]*i,'.'); hold on;
    ttl_times{i} = res.res;
end
title('TR too large'); ylabel('run'); xlabel('index of recorded "="'); hold off;
saveas(figure(1), 'missing_at_index.png')
kbmisses=struct2table(x),
writetable(kbmisses);

%  folder         func       ncalc   nmiss    nexpect    misspercent
% _________    ___________    ___    _____    _______    ___________
% 
% {'win11'}    {'kbcheck'}    140     23        143        16.084   
% {'win11'}    {'kbcheck'}    135     23        139        16.547   
% {'win11'}    {'kbqueue'}    143      0        143             0   
% {'win7' }    {'kbcheck'}    139     27        142        19.014   
% {'win7' }    {'kbcheck'}    134     24        142        16.901   

%% total
d = readtable('kbmisses.txt');
d = d(strmatch('kbcheck',d.func),:);
avgmiss = sum(d.nmiss) / sum(d.nexpect) * 100 %   17.13

%% double misses
x = cellfun(@diff,ttl_times,'UniformOutput',false);
tr_between = round([x{:}]/1.33);
figure(2); hist(tr_between,0:4); title('diff between "=" in TRs'); xlabel('TRs');ylabel('count');
saveas(gcf, 'diff_hist.png')