
%% epoch
%step2:extract epoch
EEG=pop_loadset('E:\Data_analysis\19_i_zb\05_find_tms_pulse\19.set');
subID='19';
epoch_time=[-0.5,1];% from-1s to 1s around event
EEG = pop_epoch(EEG, {'TMS'}, epoch_time);
fprintf('Number of epochs after TMS_pulse epoching: %d\n', EEG.trials);
EEG = pop_saveset(EEG, ...
    'filename', '19.set', ...
    'filepath', 'E:\Data_analysis\19_i_zb\06_epoch');
% pop_tesa_plot(EEG);
% pop_eegplot(EEG);


%% remove tms artifact 
%EEG=pop_loadset('E:\Data_analysis\15_i_mg\06_epoch\15.set');
EEG = pop_tesa_removedata( EEG, [-2,15], [], {'TMS'} );%根据实际情况选择剔除窗口

EEG = pop_saveset(EEG, ...
    'filename', '19.set', ...
    'filepath', 'E:\Data_analysis\19_i_zb\07_remo_tms_artifact');


%%  removing the bad trials by eyes
EEG=pop_loadset('D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\06_RemoveData_2_15\remove_2to15.set');

pop_eegplot(EEG);

%% detect and remove bad channel automatically
EEG=pop_loadset('D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\remove_badtrials.set');

disp('Identifying noisy channels...');
[~, badChannels] = pop_rejchan(EEG, 'elec', 1:EEG.nbchan, ...
                               'threshold', 3, 'norm', 'on', 'measure', 'kurt');
if ~isempty(badChannels)
    disp(['Channels identified as noisy: ', num2str(badChannels)]);
    pop_eegplot(EEG, 1, 1, 0);
    pause;  
    % Removal of noisy channels
    decision = input('Do you want to remove bad channels before ICA? (y/n): ','s');
    if strcmpi(decision, 'y')
        EEG = pop_select(EEG, 'nochannel', badChannels);
        disp('Noisy channels removed from the dataset with pop_select.');
        removedChannels = badChannels;
    else
        disp('Removal of noisy channels canceled.');
        removedChannels = [];
    end
else
    disp('No noisy channels identified.');
    removedChannels = [];
end
EEG = pop_saveset(EEG, 'filename', '2_15_remove_bad_channel.set', 'filepath', 'D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\8_BadChannel');

%% First ICA (before filtering)
EEG=pop_loadset('D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\8_BadChannel\2_15_remove_bad_channel.set');

%Run FastICA on the EEG data using symmetric mode, tanh nonlinearity, with a maximum of 100 iterations, and do not display the graphical window.
EEG=pop_tesa_fastica(EEG);
EEG = pop_runica(EEG, 'icatype', 'fastica', ...
    'approach', 'symm', ...
    'g', 'tanh', ...
    'maxNumIterations', 100, ...
    'displayMode', 'off');
EEG = pop_saveset(EEG, 'filename', 'ica1.set', 'filepath', 'D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\09_ICA1');

%% TESA component selection for first ICA
EEG=pop_tesa_compselect(EEG);
EEG = pop_tesa_compselect(EEG, 'comps', 15, 'figSize', 'large', ...
    'plotTimeX', [-200 200], 'plotFreqX', [1 48], ...
    'tmsMuscle', 'on', 'tmsMuscleThresh', 8, ...
    'tmsMuscleWin', [11,30], 'tmsMuscleFeedback', 'off', ...
    'blink', 'off', 'blinkThresh', 2.5, 'blinkElecs', {'Fp1', 'Fp2'}, ...
    'blinkFeedback', 'off', 'move', 'off', 'moveThresh', 2, ...
    'moveElecs', {'F7', 'F8'}, 'moveFeedback', 'off', ...
    'muscle', 'off', 'muscleThresh', 0.6, 'muscleFreqWin', [30,100], ...
    'muscleFeedback', 'off', 'elecNoise', 'on', ...
    'elecNoiseThresh', 4, 'elecNoiseFeedback', 'off');

EEG = pop_saveset(EEG, 'filename', 'ICA1-comp.set', 'filepath', 'D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\10_ICA1_Remove1IC');

%% step9: filtering
pop_loadset('D:\yanyan\EEG_data_analysis\data_example2\9_ICA1\ICA1-comp.set');
EEG = tesa_filtbutter(EEG, 1, 80, 4, 'bandpass');
EEG = tesa_filtbutter(EEG, 48, 52, 4, 'bandstop');
%EEG = pop_eegfiltnew(EEG, 1, []);

EEG = pop_saveset(EEG, 'filename', 'filtering.set', 'filepath', 'D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\11_filtering');

%% Second ICA (after filtering)
pop_loadset('D:\yanyan\EEG_data_analysis\data_example2\10_filtering\filtering.set');
EEG=pop_tesa_compselect(EEG);

EEG = pop_runica(EEG, 'icatype', 'fastica', ...
    'approach', 'symm', ...
    'g', 'tanh', ...
    'maxNumIterations', 100, ...
    'displayMode', 'off');
EEG = pop_saveset(EEG, 'filename', 'ICA2.set', 'filepath', 'D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\12_ICA2');

EEG=pop_tesa_compselect(EEG);

EEG = pop_tesa_compselect(EEG, 'comps', 15, 'figSize', 'medium', ...
    'plotTimeX', [-200 500], 'plotFreqX', [1 48], ...
    'tmsMuscle', 'on', 'tmsMuscleThresh', 8, ...
    'tmsMuscleWin', [11,30], 'tmsMuscleFeedback', 'off', ...
    'blink', 'on', 'blinkThresh', 2.5, 'blinkElecs', {'Fp1', 'Fp2'}, ...
    'blinkFeedback', 'off', 'move', 'on', 'moveThresh', 2, ...
    'moveElecs', {'F7', 'F8'}, 'moveFeedback', 'off', ...
    'muscle', 'on', 'muscleThresh', 0.6, 'muscleFreqWin', [30 100], ...
    'muscleFeedback', 'off', 'elecNoise', 'on', ...
    'elecNoiseThresh', 4, 'elecNoiseFeedback', 'off');
EEG = pop_saveset(EEG, 'filename', 'ICA2.set', 'filepath', 'D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\13_ICA2_IC removal');

   
%% Interpolate removed data and channels
EEG=pop_loadset('D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\13_ICA2_IC removal\ICA2.set');

EEG = tesa_interpdata(EEG, 'cubic'); % 或 'linear'
EEG = pop_saveset(EEG, 'filename', 'interpolate_data.set', 'filepath', 'D:\yanyan\EEG_data_analysis\data_example2\12_interpolate_data');


removedChans = EEG.chaninfo.removedchans;
interpLabels = {'Fz','Cz','FCz','TP8'};
removedLabels = {removedChans.labels};
idx = ismember(removedLabels, interpLabels);
chansToInterp = removedChans(idx);
EEG = pop_interp(EEG, chansToInterp, 'spherical');
EEG = eeg_checkset(EEG);

EEG = pop_saveset(EEG, 'filename', 'interpolated.set', 'filepath', 'D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\14_interpolate');

%% Re-reference and resampling 
EEG = pop_reref(EEG, []);
EEG = pop_saveset(EEG, 'filename', 're_reference.set', 'filepath', 'D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\15_rereference');

EEG = pop_resample(EEG, 1000);

EEG = pop_saveset(EEG, 'filename', 'resampling.set', 'filepath', 'D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\16_resampling');
% step11: filtering
EEG = tesa_filtbutter(EEG, 1, 35, 4, 'bandpass');
EEG = pop_saveset(EEG, 'filename', 'filtering.set', 'filepath', '');

% step10: Baseline correction（-200/-100，10）
EEG=pop_loadset('D:\yanyan\EEG_data_analysis\data_example2\14_resampling\resampling.set');

%11 bad trial detection

%baseline correction
EEG = pop_rmbase(EEG, [-0.2, -0.01]*1000);
EEG = pop_rmbase(EEG, [-0.1, -0.01]*1000);

EEG = pop_saveset(EEG, 'filename', 'baseline_correction.set', 'filepath', 'D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\1_i_ec\07_remove_bad_trials\17_Baseline_correction');
