function res = waitkeys_test(varargin)
% RES = WAITKEYS_TEST  How many trigger keys do we see using the choosen keyboard method
%   WAITFUNC 'kbcheck' (default) or 'kbqueue'.
%   NSECS    how many seconds to collect keypress (default: 5).
%   Example:
%     waitkeys_test('kbqueue', 10)
%
%   RES is vector of keypress times.
%
% 20261217WF - created after trigger missed on P3 Win11 PTB Pecina NBFTask

  %% arguments
  % can't use `arguments` without losing compatability with octave
  %arguments
  %    waitfunc string {mustBeMember(waitfunc, ["kbcheck","kbqueue"])} = "kbcheck";
  %    nSecs (1,1) double {mustBePositive, mustBeInteger} = 5;
  %end
  p = inputParser;
  vfuncs = {'kbcheck', 'kbqueue'};
  addOptional(p, 'waitfunc', vfuncs{1}, @(x) ismember(lower(x), vfuncs));
  addOptional(p, 'nSecs', 5, @(x) isnumeric(x) && isscalar(x) && x > 0 && mod(x,1)==0);
  parse(p, varargin{:});

  %% setup
  KbName('UnifyKeyNames');
  TriggerKey = KbName('=+'); % 22
  start_time = GetSecs();
  end_time = start_time + p.Results.nSecs;

  prefix = sprintf('task_data/ptb-kbd-test/%s_func-%s',...
      datetime('now','Format','ymd-hms'), p.Results.waitfunc);
  log_fname = [prefix '.log'];
  diary(log_fname);
  switch p.Results.waitfunc
    case 'kbcheck', waitfunc = @() wait_kbcheck(TriggerKey, end_time);
    case 'kbqueue', waitfunc = @() waitForScannerTrigger(TriggerKey, end_time);
  end
  fprintf("## START: %s for %.3f secs (end @ %f)\n",...
          p.Results.waitfunc, p.Results.nSecs, end_time)

  %% get time (and count) of trigger pushes
  res = [];
  while GetSecs() < end_time
      trg_on=waitfunc();
      if trg_on > 0;
        res(end+1)=trg_on;
        fprintf('\n%.3f\tsecs since function start [trigger caught]\n', trg_on-start_time);
      end
      % for testing, give some time to release key.
      % TR should always be >.5secs, so .2 should be a safe wait time
      pause(0.2);
  end

  delta = diff(res);
  %fprintf('RECIEVED = timestapms:\n')
  %fprintf("%.3f\n", res);
  fprintf('\n## DONE. from %f to %f\n', ...
          start_time, GetSecs());
  fprintf('STATS\t%d pushes seen.\t%.3f mean diff.\t%.3f diff std.\n',...
           numel(res), mean(delta), std(delta));
  diary OFF
  % include how long we waited and how many pushes we see in filename
  mat_fname = [prefix ...
              '_nsec-'  num2str(p.Results.nSecs) ...
              '_nresp-' num2str(length(res))...
              '.mat'];

  save(mat_fname, 'res');
  fprintf('# see "type %s" for log; res=load(''%s'') for data;\n',...
      log_fname, mat_fname);
end


function trgrtime=wait_kbcheck(TriggerKey, endtime)
trgrtime=NaN;
while GetSecs() < endtime
   [Pressed, Secs, KeyCode] = KbCheck;
   if Pressed && KeyCode(TriggerKey)
       trgrtime = GetSecs();
       break;
   %elseif Pressed
   %   fprintf('%d pushed while waiting for trigger\n', find(KeyCode))
   end
   pause(0.001);
end
end


function trgrtime = waitForScannerTrigger(triggerIdx, endtime)
% 20180103 WF - wait for trigger keypess
% 20261217 WF - add endtime stop, remove ListenChar(2)
%  use PTB's KbQueue for new Psychology Software Tools button box
%  because simulated keypress is too fast to be consistently captured by ListenChar/KbWait/KbCheck
%  trigger is a simulated "=" keypress

trgrtime=NaN;
scannerTrigger=0;

% setup: var, keys, and queue
KbQueueCreate(); KbQueueStart();
 
% keep checking until the scanner says it started
while ~scannerTrigger && GetSecs() < endtime
    % PTB docs: [pressed, firstPress, firstRelease, lastPress, lastRelease]
    [pressed, firstPress, ~,~,~] = KbQueueCheck();
    if pressed, fprintf('t %d p %f\n', triggerIdx, firstPress(triggerIdx)); end
    scannerTrigger = pressed && firstPress(triggerIdx)>0;
end
 
% grab the time of the button push. look at press of first (by key order) trigger key
[~,~, trgrtime ] = find(firstPress(triggerIdx),1);
 
% release queue -- unblock listening to keyboard -- so we can use KbWait later
% this takes about .090 seconds
% which is why we grab time above
KbQueueStop(); KbQueueRelease()
 
% % previously trigger simulated "key press" was long enough to be captured by KbWait
% while ~ scannerTrigger
%   [~, keyCode, ~]  = KbWait;
%   scannerTrigger = any(ismember({'=','=+'}, KbName(keyCode)));
% end
 
end

