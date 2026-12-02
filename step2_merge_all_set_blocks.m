%% =========================================================
% Step 2: Merge selected, trigger-recoded EEGLAB blocks
% Quality control (QC): input compatibility, samples, events,
% condition-specific TMS triggers, and boundary events.
% =========================================================

clear; clc;

%% ===== 1. Path settings =====
subjectDir = 'E:\Data_analysis\chinese\1_c_cyk';
rawDir = fullfile(subjectDir, '01_reco_trigger');
merged_outDir = fullfile(subjectDir, '02_merge');

if ~exist(merged_outDir, 'dir')
    mkdir(merged_outDir);
end

% Deliberately exclude block2 for this subject.
% The list order determines the concatenation order.
fileList = {
    'block1.set'
    'block3.set'
    'block4.set'
    'block5.set'
    'block6.set'
};
nBlocks = numel(fileList);
mergedName = '1_c.set';

[~, mergedStem] = fileparts(mergedName);
timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss_SSS'));
logFile = fullfile(merged_outDir, [mergedStem '_merge_' timestamp '.txt']);
diary(logFile);

fprintf('Merge log: %s\n', logFile);
fprintf('Input folder: %s\n', rawDir);
fprintf('Input datasets (%d): %s\n', nBlocks, strjoin(fileList, ', '));
fprintf('Excluded block: block2 (intentional)\n');

%% ===== 2. Start EEGLAB =====
[ALLEEG, EEG, CURRENTSET] = eeglab;
ALLEEG = [];
CURRENTSET = 0;

%% ===== 3. Load blocks and check compatibility =====
inputSamples = zeros(nBlocks, 1);
inputEvents = zeros(nBlocks, 1);
inputTms = zeros(nBlocks, 1);
inputOriginalTms = zeros(nBlocks, 1);
inputBoundaries = zeros(nBlocks, 1);
referenceLabels = {};
referenceRate = [];

for fileIdx = 1:nBlocks
    setName = fileList{fileIdx};
    assert(isfile(fullfile(rawDir, setName)), ...
        'Missing input file: %s', fullfile(rawDir, setName));

    fprintf('\n==== Loading %s (%d/%d) ====\n', setName, fileIdx, nBlocks);
    EEG = pop_loadset('filename', setName, 'filepath', rawDir);
    EEG = eeg_checkset(EEG);

    assert(EEG.trials == 1, ...
        'Expected continuous data in %s, found %d epochs.', setName, EEG.trials);
    assert(numel(EEG.chanlocs) == EEG.nbchan, ...
        'Missing/inconsistent channel location entries in %s.', setName);

    labels = {EEG.chanlocs.labels};
    if fileIdx == 1
        referenceLabels = labels;
        referenceRate = EEG.srate;
    else
        assert(EEG.srate == referenceRate, ...
            'Sampling rate differs in %s (%.6g vs %.6g Hz).', ...
            setName, EEG.srate, referenceRate);
        assert(isequal(labels, referenceLabels), ...
            'Channel names or ordering differ in %s.', setName);
    end

    inputSamples(fileIdx) = EEG.pnts;
    inputEvents(fileIdx) = numel(EEG.event);
    [inputTms(fileIdx), inputOriginalTms(fileIdx), inputBoundaries(fileIdx)] = ...
        count_merge_events(EEG.event);

    fprintf('  Rate: %.6g Hz; channels: %d; samples: %d\n', ...
        EEG.srate, EEG.nbchan, EEG.pnts);
    fprintf('  Events: %d; recoded TMS: %d; remaining S 10: %d; boundaries: %d\n', ...
        inputEvents(fileIdx), inputTms(fileIdx), ...
        inputOriginalTms(fileIdx), inputBoundaries(fileIdx));

    [ALLEEG, EEG, CURRENTSET] = eeg_store(ALLEEG, EEG, fileIdx);
end

%% ===== 4. Merge and validate output =====
fprintf('\nAll selected blocks loaded. Starting merge...\n');
EEG = pop_mergeset(ALLEEG, 1:nBlocks, 0);
EEG = eeg_checkset(EEG);

[mergedTms, mergedOriginalTms, mergedBoundaries] = ...
    count_merge_events(EEG.event);
mergedSamples = EEG.pnts;
mergedEvents = numel(EEG.event);

expectedSamples = sum(inputSamples);
expectedTms = sum(inputTms);
expectedOriginalTms = sum(inputOriginalTms);
expectedBoundaries = sum(inputBoundaries) + nBlocks - 1;
expectedEvents = sum(inputEvents) + nBlocks - 1;

qcNames = {
    'Number of samples'
    'Condition-specific TMS triggers'
    'Remaining original S 10 triggers'
    'Boundary events'
    'Total events'
};
expected = [expectedSamples; expectedTms; expectedOriginalTms; ...
    expectedBoundaries; expectedEvents];
observed = [mergedSamples; mergedTms; mergedOriginalTms; ...
    mergedBoundaries; mergedEvents];
qcPassed = expected == observed;

qcTable = table(qcNames, expected, observed, qcPassed, ...
    'VariableNames', {'Check', 'Expected', 'Observed', 'Passed'});
disp(qcTable);

qcFile = fullfile(merged_outDir, [mergedStem '_merge_QC_' timestamp '.csv']);
writetable(qcTable, qcFile);
fprintf('QC results saved: %s\n', qcFile);

assert(all(qcPassed), ...
    'Merged data failed QC; inspect the log and QC table. File was not saved.');

if mergedOriginalTms > 0
    warning('%d S 10 triggers remain unrecoded. Review the Step 1 QC records.', ...
        mergedOriginalTms);
end

%% ===== 5. Save merged dataset only after QC passes =====
EEG = pop_saveset(EEG, 'filename', mergedName, 'filepath', merged_outDir);
fprintf('\n>>> Merge QC passed. Saved as:\n%s\n', ...
    fullfile(merged_outDir, mergedName));
diary off;

%% ===== Local helper: counts events used by Step 1 / Step 2 =====
function [nRecoded, nOriginal, nBoundary] = count_merge_events(events)
    nRecoded = 0;
    nOriginal = 0;
    nBoundary = 0;
    codes = string([202:209, 212:215]);

    for eventIdx = 1:numel(events)
        eventType = regexprep(strtrim(char(string(events(eventIdx).type))), '\s+', '');
        if any(strcmp(eventType, codes))
            nRecoded = nRecoded + 1;
        elseif strcmpi(eventType, 'S10')
            nOriginal = nOriginal + 1;
        elseif strcmpi(eventType, 'boundary')
            nBoundary = nBoundary + 1;
        end
    end
end
