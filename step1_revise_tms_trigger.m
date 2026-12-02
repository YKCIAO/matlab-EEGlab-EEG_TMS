clc; clear;
%% 1. Select one subject for this fixed experiment
rootDir = 'E:\Data_analysis\chinese';
subjName = '10_c_mjl'; % Change this name when processing another subject

fileDir = fullfile(rootDir, subjName);
rawDir = fullfile(fileDir, '00_raw');
outDir = fullfile(fileDir, '01_reco_trigger');

assert(isfolder(rawDir), 'Raw data folder does not exist: %s', rawDir);
if ~exist(outDir, 'dir')
    mkdir(outDir);
end

timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
logFile = fullfile(outDir, ['TMS_trigger_revision_' timestamp '.txt']);
diary(logFile);
fprintf('Processing subject: %s\n', subjName);

excelList = dir(fullfile(rawDir, '*.xlsx'));
assert(numel(excelList) == 1, ...
    'Expected one Excel trial file in %s; found %d.', rawDir, numel(excelList));
excelFile = fullfile(rawDir, excelList(1).name);

%% 2. Recode each block of the selected subject
doWrite = true;
for blockNum = 1:6
    vhdrName = sprintf('block%d.vhdr', blockNum);
    assert(isfile(fullfile(rawDir, vhdrName)), ...
        'Missing BrainVision header: %s', fullfile(rawDir, vhdrName));

    % Load exactly the block whose Excel trials are being processed.
    EEG = pop_loadbv(rawDir, vhdrName);
    [EEG, checkTable] = revise_tms_trigger_oneblock_excel( ...
        EEG, excelFile, blockNum, doWrite, outDir);

    outName = sprintf('block%d.set', blockNum);
    pop_saveset(EEG, 'filename', outName, 'filepath', outDir);
    fprintf('Revised EEG dataset saved to:\n%s\n', fullfile(outDir, outName));
end
diary off;
