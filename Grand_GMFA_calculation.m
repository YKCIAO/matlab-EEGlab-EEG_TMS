%% =========================================================
%  Compute subject-level GMFA using TESA and plot group GMFA
%  Logic:
%  1. For each subject: pop_tesa_tepextract(EEG,'GMFA')
%  2. Save subject EEG with GMFA
%  3. Load all subject GMFA
%  4. Compute group mean GMFA and SEM
%  5. Find group-level GMFA peak within 20–80 ms
% =========================================================

clear; clc;

%% ===== 1. Path settings =====

% Folder containing cleaned TMS-locked epoched .set files
inputDir = 'E:\Data_analysis\GMFA\1_preprocessed_data\';

% Folder to save datasets with GMFA
gmfaOutDir = 'E:\Data_analysis\GMFA\2_gmfa_result\';

if ~exist(gmfaOutDir, 'dir')
    mkdir(gmfaOutDir);
end

% Get all .set files
fileList = dir(fullfile(inputDir, '*.set'));
nSubj = length(fileList);

fprintf('Found %d subjects.\n', nSubj);

%% ===== 2. Start EEGLAB =====

[ALLEEG, EEG, CURRENTSET] = eeglab;

%% ===== 3. Compute GMFA for each subject using TESA =====

for s = 1:nSubj

    fprintf('\nProcessing subject %d/%d: %s\n', ...
        s, nSubj, fileList(s).name);

    % Load subject data
    EEG = pop_loadset('filename', fileList(s).name, ...
                      'filepath', inputDir);

    EEG = eeg_checkset(EEG);

    % Optional: remove previous GMFA field to avoid R2, R3, etc.
    % This makes sure the new GMFA is stored as R1.
    if isfield(EEG, 'GMFA')
        EEG = rmfield(EEG, 'GMFA');
    end

    % Compute GMFA using TESA built-in function
    % TESA usually stores the result as EEG.GMFA.R1
    EEG = pop_tesa_tepextract(EEG, 'GMFA');

    EEG = eeg_checkset(EEG);

    % Save dataset with GMFA
    [~, baseName, ~] = fileparts(fileList(s).name);
    outName = [baseName '_GMFA.set'];

    EEG = pop_saveset(EEG, 'filename', outName, ...
                           'filepath', gmfaOutDir);

    fprintf('Saved: %s\n', outName);
end

%% ===== 4. Load GMFA from all subjects =====

gmfaFiles = dir(fullfile(gmfaOutDir, '*_GMFA.set'));

allGMFA = [];

for s = 1:length(gmfaFiles)

    fprintf('\nLoading GMFA %d/%d: %s\n', ...
        s, length(gmfaFiles), gmfaFiles(s).name);

    EEG = pop_loadset('filename', gmfaFiles(s).name, ...
                      'filepath', gmfaOutDir);

    EEG = eeg_checkset(EEG);

    % Extract GMFA vector from EEG.GMFA
    % Usually this will read EEG.GMFA.R1
    gmfaVec = double(EEG.GMFA.R1.tseries);% GMFA value
    gmfaVec = gmfaVec(:); %change it from line variable to column variable

    % Store time vector
    if s == 1
        allTimes = EEG.times;
    else
        if length(EEG.times) ~= length(allTimes) || any(abs(EEG.times - allTimes) > 1e-6)
             %If the number of time points or the timeline 
             %for the current participant differs from that of the previous participant, 
             %an error is reported.
            error('Time vectors are not identical across subjects.');
        end
    end

    % Store GMFA
    allGMFA(s, :) = gmfaVec(:);

end

nSubjGMFA = size(allGMFA, 1);% the number of subjects

fprintf('\nLoaded GMFA from %d subjects.\n', nSubjGMFA);

%% ===== 5. Compute group-level GMFA =====

groupGMFA = mean(allGMFA, 1);
semGMFA   = std(allGMFA, 0, 1) ./ sqrt(nSubjGMFA);


%% ===== 6. Plot group-level GMFA =====

figure('Color','w'); 
hold on;

x = allTimes(:)';
yMean = groupGMFA(:)';
yLow  = groupGMFA(:)' - semGMFA(:)';
yHigh = groupGMFA(:)' + semGMFA(:)';

% SEM shading
fill([x fliplr(x)], ...
     [yLow fliplr(yHigh)], ...
     [0.85 0.85 0.85], ...
     'EdgeColor', 'none', ...
     'FaceAlpha', 0.5);

% Mean GMFA line
plot(x, yMean, 'k', 'LineWidth', 2);

% Set x-axis first
xlim([-100 300]);

% TMS pulse onset at 0 ms
yl = ylim;
line([0 0], yl, ...
     'Color', 'r', ...
     'LineStyle', '--', ...
     'LineWidth', 1.5);

% Add text label for TMS
text(2, yl(2)*0.95, 'TMS', ...
     'Color', 'r', ...
     'FontSize', 10);

% Labels and title
xlabel('Time after TMS pulse (ms)');
ylabel('GMFA (\muV)');
title('Group-level GMFA');

grid on;
box off;
%% ===== 7. Find local positive GMFA peak within 20-100 ms =====

% Search window
%earlyWin = [10 30];
earlyWin = [225 245];
% Expected peak latency
% Only used if peakMethod = 'centre'
%peakGuess = 20;% i expect early peak is around 
peakGuess = 235;
% Peak selection method:
% 'largest' = choose the largest local peak in the window
% 'centre'  = choose the local peak closest to peakGuess
peakMethod = 'largest';

% Number of samples for defining local peak
% Equivalent to TESA GUI: Number of samples for defining peak = 5
nSamples = 5;

% Select time window
idxWin = find(allTimes >= earlyWin(1) & allTimes <= earlyWin(2));% the position of time point

timeInWin = allTimes(idxWin);
gmfaInWin = groupGMFA(idxWin);

% Find local positive peaks
candidateIdx = [];

for i = (1+nSamples):(length(gmfaInWin)-nSamples)% from the time point 6,
    %because there is not 5 time points on the left

    thisValue = gmfaInWin(i);

    leftValues  = gmfaInWin(i-nSamples:i-1);
    rightValues = gmfaInWin(i+1:i+nSamples);

    % A positive local peak must be larger than nSamples points
    % on both the left and right sides
    if all(thisValue > leftValues) && all(thisValue > rightValues)
        candidateIdx = [candidateIdx i];
    end

end

% Select peak
if isempty(candidateIdx)

    warning('No local GMFA peak found within %d-%d ms using nSamples = %d.', ...
        earlyWin(1), earlyWin(2), nSamples);

    % Fallback: use maximum value in the window
    [peakAmp, localIdx] = max(gmfaInWin);
    peakLatency = timeInWin(localIdx);

else

    candidateAmps = gmfaInWin(candidateIdx);
    candidateLats = timeInWin(candidateIdx);

    switch peakMethod

        case 'largest'

            % Select largest local peak
            [peakAmp, bestIdx] = max(candidateAmps);
            peakLatency = candidateLats(bestIdx);

        case 'centre'

            % Select local peak closest to expected latency
            [~, bestIdx] = min(abs(candidateLats - peakGuess));
            peakAmp = candidateAmps(bestIdx);
            peakLatency = candidateLats(bestIdx);

        otherwise

            error('Unknown peakMethod. Use ''largest'' or ''centre''.');

    end

end

fprintf('\nGroup-level local GMFA peak within %d-%d ms:\n', ...
    earlyWin(1), earlyWin(2));
fprintf('Peak latency = %.2f ms\n', peakLatency);
fprintf('Peak amplitude = %.4f uV\n', peakAmp);

% Mark peak on plot
plot(peakLatency, peakAmp, 'ro', ...
     'MarkerSize', 8, ...
     'LineWidth', 2);

text(peakLatency, peakAmp, ...
     sprintf('  %.1f ms', peakLatency), ...
     'FontSize', 10, ...
     'Color', 'r');

%% ===== 8. Save group GMFA results =====

save(fullfile(gmfaOutDir, 'group_GMFA_results.mat'), ...
     'allGMFA', ...
     'groupGMFA', ...
     'semGMFA', ...
     'allTimes', ...
     'peakLatency', ...
     'peakAmp', ...
     'earlyWin', ...
     'peakMethod', ...
     'nSamples');

fprintf('\nSaved group GMFA results to group_GMFA_results.mat\n');