%% Plot selected channel around no-pulse triggers

badEventIdx = [1224 2390];
chanName = 'Cz';      % change to FC2 if needed
winMs = [-100 100];   % around trigger

chanIdx = find(strcmpi({EEG.chanlocs.labels}, chanName));

for k = 2:length(badEventIdx)

    evIdx = badEventIdx(k);
    trigLat = round(EEG.event(evIdx).latency);

    s1 = trigLat + round(winMs(1)/1000*EEG.srate);
    s2 = trigLat + round(winMs(2)/1000*EEG.srate);

    data = EEG.data(chanIdx, s1:s2);
    t = linspace(winMs(1), winMs(2), length(data));

    figure;
    plot(t, data);
    xline(0, '--');
    xlabel('Time relative to trigger (ms)');
    ylabel('Amplitude (\muV)');
    title(sprintf('%s around no-pulse trigger | EventIndex=%d | Type=%s', ...
        chanName, evIdx, string(EEG.event(evIdx).type)));
end