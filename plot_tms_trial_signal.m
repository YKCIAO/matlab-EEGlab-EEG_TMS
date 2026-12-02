function plot_tms_trial_signal(EEG, trialNum, cfg)
% plot_tms_trial_signal
%
% Purpose:
%   Plot EEG signal around a specific original TMS trigger/trial.
%   Useful for checking whether a real TMS pulse exists and whether
%   the detected TMS_pulse is correctly matched.
%
% Inputs:
%   EEG      : EEGLAB EEG structure
%   trialNum : the N-th original TMS trigger, e.g., 1, 3, 241
%   cfg      : configuration structure
%
% Required / optional cfg fields:
%   cfg.origTmsTriggers : original TMS trigger codes, e.g. [202 203 204 205 206 207 208 209]
%   cfg.pulseLabel      : label of detected TMS pulse, e.g. 'TMS_pulse'
%   cfg.chanName        : channel to plot, e.g. 'Cz'
%   cfg.plotWindowMs    : plot window around original trigger, e.g. 100
%   cfg.matchWindowMs   : window to look for matched TMS_pulse, e.g. 50
%   cfg.showNeighborEvents : true/false, print nearby events
%   cfg.nNeighborEvents : number of neighboring events to print
%
% Example:
%   cfg = [];
%   cfg.origTmsTriggers = [202 203 204 205 206 207 208 209];
%   cfg.pulseLabel = 'TMS_pulse';
%   cfg.chanName = 'Cz';
%   cfg.plotWindowMs = 100;
%   cfg.matchWindowMs = 50;
%   cfg.showNeighborEvents = true;
%   cfg.nNeighborEvents = 8;
%
%   plot_tms_trial_signal(EEG, 3, cfg);

%% ===== default settings =====

if nargin < 3
    cfg = [];
end

if ~isfield(cfg, 'origTmsTriggers')
    cfg.origTmsTriggers = [202 203 204 205 206 207 208 209];
end

if ~isfield(cfg, 'pulseLabel')
    cfg.pulseLabel = 'TMS_pulse';
end

if ~isfield(cfg, 'chanName')
    cfg.chanName = 'Cz';
end

if ~isfield(cfg, 'plotWindowMs')
    cfg.plotWindowMs = 100;
end

if ~isfield(cfg, 'matchWindowMs')
    cfg.matchWindowMs = 50;
end

if ~isfield(cfg, 'showNeighborEvents')
    cfg.showNeighborEvents = true;
end

if ~isfield(cfg, 'nNeighborEvents')
    cfg.nNeighborEvents = 8;
end

%% ===== basic info =====

EEG = eeg_checkset(EEG);

fs = EEG.srate;
nEvents = numel(EEG.event);

%% ===== extract event types and latencies =====

eventTypesStr = strings(1, nEvents);
eventLatencies = nan(1, nEvents);

for i = 1:nEvents
    eventTypesStr(i) = local_type_to_string(EEG.event(i).type);
    eventLatencies(i) = EEG.event(i).latency;
end

%% ===== find original TMS triggers =====

isOrigTMS = false(1, nEvents);

for i = 1:nEvents
    thisType = EEG.event(i).type;

    if isnumeric(thisType)
        isOrigTMS(i) = ismember(thisType, cfg.origTmsTriggers);
    else
        isOrigTMS(i) = ismember(local_type_to_string(thisType), string(cfg.origTmsTriggers));
    end
end

origIdxAll = find(isOrigTMS);

if isempty(origIdxAll)
    error('No original TMS triggers found. Please check cfg.origTmsTriggers.');
end

if trialNum < 1 || trialNum > numel(origIdxAll)
    error('trialNum is out of range. There are only %d original TMS triggers.', numel(origIdxAll));
end

origEventIdx = origIdxAll(trialNum);
origLat = eventLatencies(origEventIdx);
origType = eventTypesStr(origEventIdx);

%% ===== find TMS_pulse events =====

pulseLabelStr = string(cfg.pulseLabel);
isPulse = eventTypesStr == pulseLabelStr;

pulseIdxAll = find(isPulse);
pulseLatAll = eventLatencies(pulseIdxAll);

matchWindowSamples = round(cfg.matchWindowMs / 1000 * fs);

candidatePulseIdx = pulseIdxAll(abs(pulseLatAll - origLat) <= matchWindowSamples);

matchedPulseIdx = NaN;
matchedPulseLat = NaN;
offsetMs = NaN;

if ~isempty(candidatePulseIdx)
    candidatePulseLat = eventLatencies(candidatePulseIdx);
    [~, minIdx] = min(abs(candidatePulseLat - origLat));

    matchedPulseIdx = candidatePulseIdx(minIdx);
    matchedPulseLat = eventLatencies(matchedPulseIdx);
    offsetMs = (matchedPulseLat - origLat) / fs * 1000;
end

%% ===== find channel =====

chanIdx = find(strcmpi({EEG.chanlocs.labels}, cfg.chanName), 1);

if isempty(chanIdx)
    error('Channel %s not found in EEG.chanlocs.', cfg.chanName);
end

%% ===== plot signal =====

plotWindowSamples = round(cfg.plotWindowMs / 1000 * fs);

centerLat = round(origLat);

idx1 = max(1, centerLat - plotWindowSamples);
idx2 = min(EEG.pnts, centerLat + plotWindowSamples);

t = ((idx1:idx2) - centerLat) / fs * 1000;
y = EEG.data(chanIdx, idx1:idx2);

figure;
plot(t, y, 'LineWidth', 1);
hold on;

xline(0, '--', 'Original trigger', 'LineWidth', 1.2);

if ~isnan(matchedPulseLat)
    pulseOffsetMs = (matchedPulseLat - origLat) / fs * 1000;
    xline(pulseOffsetMs, '--', 'Matched TMS\_pulse', 'LineWidth', 1.2);
end

xlabel('Time relative to original TMS trigger (ms)');
ylabel([cfg.chanName ' amplitude']);
title(sprintf('Trial #%d | Orig trigger: %s | Channel: %s', ...
    trialNum, origType, cfg.chanName));

grid on;
hold off;

%% ===== print summary =====

fprintf('\n====================================================\n');
fprintf('Trial #%d signal check\n', trialNum);
fprintf('Original event index: %d\n', origEventIdx);
fprintf('Original trigger type: %s\n', origType);
fprintf('Original latency: %.1f samples / %.3f s\n', origLat, origLat / fs);

if isnan(matchedPulseIdx)
    fprintf('Matched TMS_pulse: NOT FOUND within ±%.1f ms\n', cfg.matchWindowMs);
else
    fprintf('Matched TMS_pulse event index: %d\n', matchedPulseIdx);
    fprintf('Matched TMS_pulse latency: %.1f samples / %.3f s\n', ...
        matchedPulseLat, matchedPulseLat / fs);
    fprintf('Pulse offset from original trigger: %.3f ms\n', offsetMs);
end

fprintf('Plot window: ±%.1f ms\n', cfg.plotWindowMs);
fprintf('====================================================\n');

%% ===== print neighboring events =====

if cfg.showNeighborEvents

    nNeighbor = cfg.nNeighborEvents;

    idxRange = max(1, origEventIdx - nNeighbor) : ...
               min(nEvents, origEventIdx + nNeighbor);

    fprintf('\nNeighboring events around original trigger:\n');
    fprintf('%10s %20s %15s %12s\n', ...
        'EventIdx', 'Type', 'Latency', 'OffsetMs');

    for j = idxRange
        thisOffsetMs = (eventLatencies(j) - origLat) / fs * 1000;

        fprintf('%10d %20s %15.1f %12.3f\n', ...
            j, eventTypesStr(j), eventLatencies(j), thisOffsetMs);
    end

    fprintf('\n');
end

end

%% ===== local helper function =====

function typeStr = local_type_to_string(thisType)

if isnumeric(thisType)
    typeStr = string(thisType);
elseif ischar(thisType)
    typeStr = string(thisType);
elseif isstring(thisType)
    typeStr = thisType;
else
    try
        typeStr = string(thisType);
    catch
        typeStr = "";
    end
end

typeStr = strtrim(typeStr);

end