eventLatency = 370917;      % 
chanName = 'Cz';      % ??????
win_ms = [-500 1000]; % ???? event ??????? ms

% ???
chanIdx = find(strcmpi({EEG.chanlocs.labels}, chanName));

if isempty(chanIdx)
    error('Cannot find channel %s', chanName);
end

% ?????? sample
s1 = round(eventLatency + win_ms(1) / 1000 * EEG.srate);
s2 = round(eventLatency + win_ms(2) / 1000 * EEG.srate);

% ????????
s1 = max(s1, 1);
s2 = min(s2, EEG.pnts);

% ???
dataSeg = EEG.data(chanIdx, s1:s2);

% ?????? ms
time_ms = ((s1:s2) - eventLatency) / EEG.srate * 1000;

% ??
figure;
plot(time_ms, dataSeg, 'LineWidth', 1.2);
xline(0, '--');
xlabel('Time relative to event (ms)');
ylabel('Amplitude (\muV)');
title(sprintf('%s signal around EEG.event(%d), type = %s', ...
    chanName, eventIdx, char(EEG.event(eventIdx).type)));
grid on;