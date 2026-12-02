% if some trials are with no pulse, I will use this code to mark this trail
% as no pulse, while the valid pulse marked as valid.
% IF all trials are valid, skip  step3.

filepath='D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\6_i_sp';
EEG=pop_loadset('D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\data\italian\6_i_sp\6.set');

for e = 1:length(EEG.event)
    EEG.event(e).TMSPulseStatus = 'valid';
end


badTrials = [
    1 1
    2 1
    3 1
    4 1
    6 1 
];

for i = 1:size(badTrials, 1)

    badBlock = badTrials(i, 1);
    badTrial = badTrials(i, 2);

    for e = 1:length(EEG.event)

        if ~isempty(EEG.event(e).Block) && ~isempty(EEG.event(e).TrialIdx)

            if EEG.event(e).Block == badBlock && EEG.event(e).TrialIdx == badTrial
                EEG.event(e).TMSPulseStatus = 'nopulse';

                fprintf('Changed event %d: Block %d, TrialIdx %d to nopulse.\n', ...
                    e, badBlock, badTrial);
            end

        end

    end

end
EEG = eeg_checkset(EEG, 'eventconsistency');

%cover the previes set file
EEG = pop_saveset(EEG, ...
    'filename', '21.set', ...
    'filepath', filepath);
