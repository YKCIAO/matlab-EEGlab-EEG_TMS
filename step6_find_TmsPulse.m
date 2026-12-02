%% Find valid TMS pulses based on experimental trigger events
clear; clc;

%% 1. Load EEG data
dataPath = 'E:\Data_analysis\chinese\1_c_cyk\03_ch_loc';
fileName = '1_c.set';

EEG = pop_loadset('filename', fileName, 'filepath', dataPath);

%% 2. Detect TMS pulses using TESA
pulseName  = 'TMS';
tmsChannel = 'Cz';

EEG = pop_tesa_findpulse(EEG, tmsChannel, ...
    'refract', 4, ...
    'rate', 20000, ...
    'tmsLabel', pulseName, ...
    'plots', 'off');

EEG = eeg_checkset(EEG);

%% 3. Define real TMS trigger codes and gate window
realTriggers = {'202','203','204','205','206','207','208','209'};

gateMs  = 20;                         % +/- 30 ms
gatePts = round(gateMs / 1000 * EEG.srate);

%% 4. Get event information
allType = cell(1, length(EEG.event));
allLat  = nan(1, length(EEG.event));

for e = 1:length(EEG.event)
    allType{e} = strtrim(char(EEG.event(e).type));
    allLat(e)  = EEG.event(e).latency;
end

triggerIdx = find(ismember(allType, realTriggers)); %not trialidx, its the position
pulseIdx   = find(strcmp(allType, pulseName));

triggerLat = allLat(triggerIdx);
pulseLat   = allLat(pulseIdx);

fprintf('Real TMS triggers: %d\n', length(triggerIdx));
fprintf('Detected TMS pulses: %d\n', length(pulseIdx));

if isempty(triggerIdx)
    error('No real TMS triggers found.');
end

if isempty(pulseIdx)
    error('No detected TMS pulses found.');
end

%% 5. Trigger-based matching: for each trigger, find nearest pulse
matchTable   = table();
noPulseTable = table();

keepPulseIdx       = [];
matchedTriggerIdx  = [];

for t = 1:length(triggerIdx)

    thisTrigIdx = triggerIdx(t);
    thisTrigLat = triggerLat(t);

    % Distance from this trigger to all detected TMS pulses
    dist = abs(pulseLat - thisTrigLat);

    [minDist, nearestPulsePos] = min(dist);

    if minDist <= gatePts

        % This trigger has a valid TMS pulse nearby
        thisPulseIdx = pulseIdx(nearestPulsePos);
        thisPulseLat = pulseLat(nearestPulsePos);
         %Record this TMS pulse that has already been successfully matched to the trigger
        keepPulseIdx(end+1)      = thisPulseIdx; 
        matchedTriggerIdx(end+1) = thisTrigIdx;

        row = height(matchTable) + 1;

        matchTable.TrialOrder(row,1) = t;
        matchTable.TriggerEventIndex(row,1) = thisTrigIdx;
        matchTable.TriggerType{row,1} = char(EEG.event(thisTrigIdx).type);
        matchTable.TriggerLatency(row,1) = thisTrigLat;

        matchTable.PulseEventIndex(row,1) = thisPulseIdx;
        matchTable.PulseLatency(row,1) = thisPulseLat;

        matchTable.DelayMs(row,1) = ...
            (thisPulseLat - thisTrigLat) / EEG.srate * 1000;

        matchTable.AbsDelayMs(row,1) = ...
            minDist / EEG.srate * 1000;

    else

        % This trigger has no TMS pulse nearby
        row = height(noPulseTable) + 1;

        noPulseTable.TrialOrder(row,1) = t;
        noPulseTable.TriggerEventIndex(row,1) = thisTrigIdx;
        noPulseTable.TriggerType{row,1} = char(EEG.event(thisTrigIdx).type);
        noPulseTable.TriggerLatency(row,1) = thisTrigLat;
        noPulseTable.NearestDistanceMs(row,1) = ...
            minDist / EEG.srate * 1000;

        if isfield(EEG.event(thisTrigIdx), 'Block') && ~isempty(EEG.event(thisTrigIdx).Block)
            noPulseTable.Block(row,1) = EEG.event(thisTrigIdx).Block;
        else
            noPulseTable.Block(row,1) = NaN;
        end

        if isfield(EEG.event(thisTrigIdx), 'TrialIdx') && ~isempty(EEG.event(thisTrigIdx).TrialIdx)
            noPulseTable.TrialIdx(row,1) = EEG.event(thisTrigIdx).TrialIdx;
        else
            noPulseTable.TrialIdx(row,1) = NaN;
        end
    end
end

keepPulseIdx      = unique(keepPulseIdx);
matchedTriggerIdx = unique(matchedTriggerIdx);

fprintf('\n==== Trigger-based pulse QC ====\n');
fprintf('Triggers total: %d\n', length(triggerIdx));
fprintf('Triggers with valid pulse: %d\n', length(matchedTriggerIdx));
fprintf('Triggers without pulse: %d\n', height(noPulseTable));
fprintf('Detected pulses kept: %d\n', length(keepPulseIdx));

%% 6. Delete extra detected TMS pulse markers + no-pulse trigger markers
% deletePulseIdx = setdiff(pulseIdx, keepPulseIdx);
% %deleteTriggerIdx = noPulseTable.TriggerEventIndex;
% fprintf('Extra detected TMS pulse markers to delete: %d\n', length(deletePulseIdx));
% %fprintf('No-pulse trigger markers to delete: %d\n', length(deleteTriggerIdx));
% 
% %define the event idx that to be deleted
% %deleteEventIdx = [deletePulseIdx(:); deleteTriggerIdx(:)]; % pulse +event trial
% deleteEventIdx=deletePulseIdx(:);
% deleteEventIdx = unique(deleteEventIdx);
% deleteEventIdx = sort(deleteEventIdx, 'descend');

% EEG.event(deleteEventIdx) = [];%Delete the element at the specified index in the array of EEG.event structures.
EEG = eeg_checkset(EEG, 'eventconsistency');

%% 7. Save QC tables
QCpath = 'E:\Data_analysis\chinese\1_c_cyk\05_find_tms_pulse';

if ~exist(QCpath, 'dir')
    mkdir(QCpath);
end

writetable(matchTable, fullfile(QCpath, 'trigger_based_matched_pulse_QC.xlsx'));
%writetable(noPulseTable, fullfile(QCpath, 'trigger_based_no_pulse_trials.xlsx'));

%% 8. Save cleaned continuous dataset
EEG = pop_saveset(EEG, ...
    'filename', '1_c.set', ...
    'filepath', QCpath);

fprintf('Done. Trigger-based cleaned dataset and QC tables saved.\n');