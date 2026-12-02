clc; clear;
%% 1. Get all subject folders
rootDir = 'E:\Data_analysis\chinese';
timestamp = char(datetime('now', ...
    'Format', 'yyyyMMdd_HHmmss'));

logFile = fullfile(rootDir, ...
    ['TMS_trigger_revision_' timestamp '.txt']);

diary(logFile);
subFolders = dir(rootDir);
subFolders = subFolders([subFolders.isdir]);
subFolders = subFolders(~ismember({subFolders.name}, {'.', '..'}));

%% 2. Loop over subjects
for subj=1
    subjName=subFolders(subj).name;
   fileDir=fullfile(rootDir, subjName);
   rawDir = fullfile(fileDir, '00_raw');
    % Find the Excel file
    excelList = dir(fullfile(rawDir, '*.xlsx'));
    excelFile = fullfile(rawDir, excelList(1).name);
    fprintf('\nProcessing subject: %s\n', subjName);
    outDir = [fileDir filesep '01_reco_trigger'];
    mkdir(outDir);
    % do write setting
    doWrite=true;

    
    for blockNum=1:6
    vhdrPrefix = 'block';vhdrSuffix = '.vhdr';
    vhdrName = sprintf('%s%d%s', vhdrPrefix, blockNum, vhdrSuffix);
    EEG = pop_loadbv(rawDir, vhdrName);
    EEG = pop_loadbv('E:\Data_analysis\chinese\10_c_mjl\00_raw\block6.vhdr');
    %EEG=pop_loadset('E:\Data_analysis\12_i_sd\00_raw\block_delete_one_trial\block1.set');

    %EEG=pop_writebva(EEG, ...
       % 'E:\Data_analysis\12_i_sd\block1_de_trial1');

   
    [EEG, checkTable] = revise_tms_trigger_oneblock_excel(EEG, excelFile, blockNum,doWrite,outDir);

     %save file


    outName=['block' num2str(blockNum)];
    pop_saveset(EEG, ...
        'filename', outName, ...
        'filepath', outDir);
    fprintf('Revised EEG dataset saved to:\n%s\n', fullfile(outDir, outName));


    end


end
diary off;
