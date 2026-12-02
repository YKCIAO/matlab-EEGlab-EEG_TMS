clc; clear
%% QC: Check delay between experimental TMS triggers and detected TMS pulses
% This script does NOT delete anything.
% It only checks whether +/-30 ms is a reasonable matching window.
% It also saves Block and TrialIdx information for each TMS trigger.
dataPath = 'E:\Data_analysis\chinese\1_c_cyk\03_ch_loc';
fileName = '1_c.set';

EEG = pop_loadset('filename', fileName, 'filepath', dataPath);

realTriggers = {'202','203','204','205','206','207','208','209'};
%% 2. Detect TMS pulses using TESA

pulseName  = 'TMS';
tmsChannel = 'Cz';

EEG = pop_tesa_findpulse(EEG, tmsChannel, ...
    'refract', 4, ...       % Minimum interval between two detected pulses: 4 ms
    'rate', 20000, ...      % Detection threshold
    'tmsLabel', pulseName, ...
    'plots', 'off');

%% Get all detected TMS pulse latencies

pulseLat = [];

for e = 1:length(EEG.event)

    eventType = strtrim(char(EEG.event(e).type));

    if strcmp(eventType, pulseName)
        pulseLat(end+01) = EEG.event(e).latency;
    end
end

fprintf('Detected TMS pulses: %d\n', length(pulseLat));

%% For each real TMS trigger, find the nearest detected pulse

delayTable = table();
row = 0;

for e = 1:length(EEG.event)

    eventType = strtrim(char(EEG.event(e).type));

    if any(strcmp(eventType, realTriggers))

        triggerLat = EEG.event(e).latency;

        % Delay from this TMS trigger to all detected TMS pulses
        delayMs = (pulseLat - triggerLat) / EEG.srate * 1000;

        if ~isempty(delayMs)

            % Find the detected pulse nearest to this trigger
            [absMinDelay, nearestPos] = min(abs(delayMs));

            row = row + 1;

            %% Save basic trigger information

            delayTable.Type{row,1} = char(EEG.event(e).type);

            % Save Block information if available
            if isfield(EEG.event(e), 'Block') && ~isempty(EEG.event(e).Block)
                delayTable.Block(row,1) = EEG.event(e).Block;
            else
                delayTable.Block(row,1) = NaN;
            end

            % Save TrialIdx information if available
            if isfield(EEG.event(e), 'TrialIdx') && ~isempty(EEG.event(e).TrialIdx)
                delayTable.TrialIdx(row,1) = EEG.event(e).TrialIdx;
            else
                delayTable.TrialIdx(row,1) = NaN;
            end

            %% Save latency and delay information

            delayTable.TriggerLatency(row,1) = triggerLat;
            delayTable.NearestPulseLatency(row,1) = pulseLat(nearestPos);
            delayTable.DelayMs(row,1) = delayMs(nearestPos);
            delayTable.AbsDelayMs(row,1) = absMinDelay;

            %% Save whether the matched pulse is within +/-30 ms

            if absMinDelay <= 30
                delayTable.Within30ms{row,1} = 'yes';
            else
                delayTable.Within30ms{row,1} = 'no';
            end

        end
    end
end

%% Print summary

fprintf('\nNumber of real TMS triggers checked: %d\n', height(delayTable));

fprintf('Delay range: %.2f to %.2f ms\n', ...
    min(delayTable.DelayMs), max(delayTable.DelayMs));

fprintf('Absolute delay range: %.2f to %.2f ms\n', ...
    min(delayTable.AbsDelayMs), max(delayTable.AbsDelayMs));

fprintf('Mean absolute delay: %.2f ms\n', mean(delayTable.AbsDelayMs));
fprintf('Median absolute delay: %.2f ms\n', median(delayTable.AbsDelayMs));

fprintf('Triggers within +/-30 ms: %d / %d\n', ...
    sum(delayTable.AbsDelayMs <= 30), height(delayTable));

%% Plot delay distribution

figure;
histogram(delayTable.DelayMs);
xlabel('Delay from TMS trigger to detected TMS pulse (ms)');
ylabel('Number of triggers');
title('TMS trigger-to-pulse delay distribution');

%% Save QC table
dataPath='E:\Data_analysis\chinese\1_c_cyk\04_check_pulse_delay';
mkdir(dataPath);
outFile = fullfile(dataPath, '1_c_TMS_trigger_pulse_delay_QC.xlsx');
writetable(delayTable, outFile);
fprintf('Saved 1_c_TMS_trigger_pulse_delay_QC.xlsx\n');



















