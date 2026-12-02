%% =========================================================
%  Load 6 single-block EEGLAB .set files
%  -> Merge all blocks
%  -> Save the merged dataset as a new .set file
% =========================================================

clear; clc;

%% ===== 1. Path settings =====

rawDir = 'E:\Data_analysis\chinese\1_c_cyk\01_reco_trigger';

merged_outDir = 'E:\Data_analysis\chinese\1_c_cyk\02_merge';

if ~exist(merged_outDir, 'dir')
    mkdir(merged_outDir);
end

% Input file names: block1.set, block2.set, ..., block6.set
setPrefix = 'block';
setSuffix = '.set';
fileList = {
    'block1.set'
    'block3.set'
    'block4.set'
    'block5.set'
    'block6.set'
};
nBlocks  = length(fileList);

% Output merged file name
mergedName = '1_c.set';

% Start logging before EEGLAB loads the datasets
[~, mergedStem] = fileparts(mergedName);
timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss_SSS'));
logFile = fullfile(merged_outDir, [mergedStem '_merge_' timestamp '.txt']);

diary(logFile);
fprintf('Merge log: %s\n', logFile);
fprintf('Input folder: %s\n', rawDir);
fprintf('Input datasets (%d): %s\n', nBlocks, strjoin(fileList, ', '));

%% ===== 2. Start EEGLAB =====

[ALLEEG, EEG, CURRENTSET] = eeglab;

ALLEEG = [];
CURRENTSET = 0;


%% ===== 3. Load each block and add block labels =====

for blockNum = 1:length(fileList)
    % Build file name, for example: block1.set
    setName = fileList{blockNum};

    fprintf('\n==== Loading Block %d: %s ====\n', blockNum, setName);

    % Load current block
    EEG = pop_loadset('filename', setName, 'filepath', rawDir);
    EEG = eeg_checkset(EEG);%Check whether there are any issues with the EEG structure 
    %and make any necessary minor adjustments.

    % Store current EEG dataset into ALLEEG
    [ALLEEG, EEG, CURRENTSET] = eeg_store(ALLEEG, EEG, blockNum);

end

fprintf('\nAll blocks have been loaded. Start merging...\n');

%% ===== 4. Merge all blocks =====
    EEG = pop_mergeset(ALLEEG, 1:nBlocks, 0);
    EEG = eeg_checkset(EEG);


%% ===== 5. Save merged dataset =====

EEG = pop_saveset(EEG, ...
    'filename', mergedName, ...
    'filepath', merged_outDir);

fprintf('\n>>> Done. Merged dataset saved as:\n%s\n', fullfile(merged_outDir, mergedName));
diary off