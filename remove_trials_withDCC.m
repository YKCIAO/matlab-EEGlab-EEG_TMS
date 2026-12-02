%% 0. Load continuous data
EEG = pop_loadset('D:\yanyan\EEG_data_analysis\1_I_ec_2\4_channel_location\sub01_withChanlocs.set');

%% 1. Define TMS trigger types and make a coarse epoch
tmsTrigType  = {'202','203','204','205','206','207','208','209'};
epochWin     = [-0.7 1.2];   % seconds (your coarse trial window)

EEG = pop_epoch(EEG, tmsTrigType, epochWin);
EEG = eeg_checkset(EEG);

fprintf('Epoched data: %.3f to %.3f s, trials = %d\n', EEG.xmin, EEG.xmax, EEG.trials);

%% 2. Find trials that contain DC Correction (DCC)

badTrials_DCC = [];

for tr = 1:EEG.trials

    etype = EEG.epoch(tr).eventtype;
    ecode = EEG.epoch(tr).eventcode;

    % ensure cell arrays
    if ~iscell(etype); etype = {etype}; end
    if ~iscell(ecode); ecode = {ecode}; end

    % type = 'boundary' and code = 'DC Correction'
    isBoundary = strcmpi(etype, 'boundary');
    isDCCcode  = strcmpi(ecode, 'DC Correction');

    if any(isBoundary & isDCCcode)
        badTrials_DCC(end+1) = tr;
    end
end

fprintf('Found %d trials containing DC Correction.\n', numel(badTrials_DCC));
disp(badTrials_DCC);

%% 3. Remove those DCC trials

if ~isempty(badTrials_DCC)
    EEG = pop_select(EEG, 'notrial', badTrials_DCC);
end

fprintf('Epochs after removing DCC trials: %d\n', EEG.trials);

% (optional) store information
EEG.reject.badDCC_trial_number = badTrials_DCC;
cleanDir='D:\yanyan\EEG_data_analysis\data_example2\5_remove_DC_trial';
EEG = pop_saveset(EEG, ...
    'filename', 'sub01_epoched_remove_DC.set', ...
    'filepath', cleanDir);

        