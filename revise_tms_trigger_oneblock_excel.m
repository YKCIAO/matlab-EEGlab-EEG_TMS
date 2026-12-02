function [EEG, checkTable] = revise_tms_trigger_oneblock_excel(EEG, excelFile, blockNum, doWrite, outDir)

    maxBack = 5;

    %% 1. Read the Excel trial information file
    tbl = readtable(excelFile);

    %% 2. Select only the trials from the current block
    tbl_b = tbl(tbl.Block == blockNum, :);
    tbl_b = sortrows(tbl_b, 'TrialIdx'); % Sort trials by TrialIdx in ascending order

    fprintf('Block %d contains %d trials in the Excel file.\n', blockNum, height(tbl_b));

    %% 3. Back up the original event types
    if ~isfield(EEG.event, 'origtype')
        for i = 1:length(EEG.event)
            EEG.event(i).origtype = EEG.event(i).type;
        end
    end

    %% 4. Find all TMS triggers in the current EEG dataset: S 10
    tmsIdx = []; % Store the indices of all TMS triggers in EEG.event

    for e = 1:length(EEG.event)
        thisType = clean_type(EEG.event(e).type); % Clean spaces in the event type

        if strcmp(thisType, 'S 10')
            tmsIdx(end+1) = e; % Append the current event index to tmsIdx
        end
    end

    fprintf('Current EEG dataset contains %d TMS triggers.\n', length(tmsIdx));

    if length(tmsIdx) ~= height(tbl_b)
         error(['Block %d: Number of TMS triggers (%d) ' ...
           'does not match Excel trials (%d).'], ...
           blockNum, length(tmsIdx), height(tbl_b));
     end
    %% 5. Create an empty check table
    checkTable = table();

    %% 6. Process each TMS trigger
    for k = 1:length(tmsIdx)

        evIdx = tmsIdx(k); % Index of the current TMS trigger in EEG.event

        %% 6.1 Get condition information from the preceding EEG events
        % Restrict the check to events after the preceding TMS pulse.
        % The Excel file remains the source of condition labels.
        if k == 1
            prevTmsIdx = 0;
        else
            prevTmsIdx = tmsIdx(k-1);
        end
        [race_event, pain_event] = get_condition_from_previous_events( ...
            EEG, evIdx, maxBack, prevTmsIdx);

        %% 6.2 Read the corresponding trial information from Excel
        trialIdx = tbl_b.TrialIdx(k);

        race_xls = clean_text(tbl_b.FaceRace(k));
        pain_xls = clean_text(tbl_b.IsPain(k));

        % Check whether the Excel table contains an EarlyLate_bin column
        if ismember('EarlyLate_bin', tbl_b.Properties.VariableNames)
            timing_xls = clean_text(tbl_b.EarlyLate_bin(k));
        else
            timing_xls = '';
        end

        %% 6.3 Define the final condition information
        % Here, the Excel file is treated as the primary source of condition information.
        % The EEG event information is used for double-checking.
        race_final = race_xls;
        pain_final = pain_xls;
        timing_final = timing_xls;

        %% 6.4 Check EEG events against the manually verified Excel record
        % Keep all flags, rather than replacing earlier mismatches.
        flags = {};

        if isempty(race_event) || isempty(pain_event)
            flags{end+1} = 'missing_event';
        end
        if ~isempty(race_event) && ~strcmpi(race_event, race_xls)
            flags{end+1} = 'mismatch_race';
        end
        if ~isempty(pain_event) && ~strcmpi(pain_event, pain_xls)
            flags{end+1} = 'mismatch_pain';
        end

        %% 6.5 Generate the condition-specific TMS trigger
        if isempty(race_final) || isempty(pain_final)
            flags{end+1} = 'incomplete';
            newCode = 'S 10';
        else
            newCode = make_new_trigger(race_final, pain_final, timing_final);
            if isempty(newCode)
                flags{end+1} = 'unknown_combination';
                newCode = 'S 10';
            end
        end

        if isempty(flags)
            status = 'ok';
        else
            status = strjoin(flags, '+');
        end

        %% 6.6 Store trial-level information in checkTable
        checkTable.Block(k,1)        = blockNum;
        checkTable.TrialInBlock(k,1) = k;
        checkTable.TrialIdx(k,1)     = trialIdx;
        checkTable.EventIndex(k,1)   = evIdx;

        checkTable.EventRace{k,1}    = race_event;
        checkTable.ExcelRace{k,1}    = race_xls;
        checkTable.FinalRace{k,1}    = race_final;

        checkTable.EventPain{k,1}    = pain_event;
        checkTable.ExcelPain{k,1}    = pain_xls;
        checkTable.FinalPain{k,1}    = pain_final;

        checkTable.ExcelTiming{k,1}  = timing_final;
        checkTable.NewCode{k,1}      = newCode;
        checkTable.Status{k,1}       = status;
        
        %% 6.7 If doWrite is true, write the new trigger code back to EEG.event
        if doWrite
            EEG.event(evIdx).type = newCode;

            EEG.event(evIdx).Block        = blockNum;
            EEG.event(evIdx).TrialIdx     = trialIdx;
            EEG.event(evIdx).FaceRace     = race_final;
            EEG.event(evIdx).IsPain       = pain_final;
            EEG.event(evIdx).EarlyLate    = timing_final;
            EEG.event(evIdx).RecodeStatus = status;
        end
    end
     tabulate(checkTable.Status)
    %% 7. Save the check table as an Excel file
    %outFile = sprintf('block%d_tms_trigger_checkTable.xlsx', blockNum);
    outFile = fullfile(outDir, ...
    sprintf('block%d_tms_trigger_checkTable.xlsx', blockNum));
    writetable(checkTable, outFile);
    fprintf('Check table saved to: %s\n', outFile);

    %% 8. Check EEG event consistency
    if doWrite
        EEG = eeg_checkset(EEG, 'eventconsistency');
        fprintf('\nThe new trigger codes have been written back to EEG.event.type.\n');
    else
        fprintf('\nPreview mode: EEG.event.type was not modified.\n');
    end

end


%% Subfunctions

function out = clean_type(x)

    % Convert the event type to a character array and remove leading/trailing spaces
    out = strtrim(char(x));

    % Replace multiple consecutive whitespace characters with a single space
    out = regexprep(out, '\s+', ' ');

end


function out = clean_text(x)

    % Convert the input to text and remove leading/trailing spaces
    out = char(string(x));
    out = strtrim(out);

    % Treat missing or NaN-like text values as empty strings
    if strcmpi(out, '<missing>') || strcmpi(out, 'nan') || strcmpi(out, 'NaN')
        out = '';
    end

end


function [race_event, pain_event] = get_condition_from_previous_events(EEG, evIdx, maxBack, prevTmsIdx)

    race_event = '';
    pain_event = '';

    % Define the earliest event index to search.
    % Search backward from the current TMS trigger, but do not go before event 1.
    startIdx = max([evIdx - maxBack, prevTmsIdx + 1, 1]);

    % Search backward from the event immediately before the TMS trigger
    for j = evIdx-1 : -1 : startIdx

        t = clean_type(EEG.event(j).type); % Read and clean the event type

        % Identify face race from face triggers
        if isempty(race_event)
            if strcmp(t, 'S101') || strcmp(t, 'S 101')
                race_event = 'Asian';
            elseif strcmp(t, 'S102') || strcmp(t, 'S 102')
                race_event = 'European';
            end
        end

        % Identify pain condition from target triggers
        if isempty(pain_event)
            if strcmp(t, 'S 12') || strcmp(t, 'S 22')
                pain_event = 'painful';
            elseif strcmp(t, 'S 11') || strcmp(t, 'S 21')
                pain_event = 'neutral';
            end
        end

        % Stop searching once both race and pain information have been found
        if ~isempty(race_event) && ~isempty(pain_event)
            break;
        end
    end

end


function code = make_new_trigger(race, pain, timing)

    code = '';

    if ~isempty(timing)

        % Generate 8 condition-specific trigger codes when Early/Late timing is available
        if strcmpi(race,'Asian') && strcmpi(pain,'painful') && strcmpi(timing,'EARLY')
            code = '202';
        elseif strcmpi(race,'Asian') && strcmpi(pain,'painful') && strcmpi(timing,'LATE')
            code = '203';
        elseif strcmpi(race,'Asian') && strcmpi(pain,'neutral') && strcmpi(timing,'EARLY')
            code = '204';
        elseif strcmpi(race,'Asian') && strcmpi(pain,'neutral') && strcmpi(timing,'LATE')
            code = '205';
        elseif strcmpi(race,'European') && strcmpi(pain,'painful') && strcmpi(timing,'EARLY')
            code = '206';
        elseif strcmpi(race,'European') && strcmpi(pain,'painful') && strcmpi(timing,'LATE')
            code = '207';
        elseif strcmpi(race,'European') && strcmpi(pain,'neutral') && strcmpi(timing,'EARLY')
            code = '208';
        elseif strcmpi(race,'European') && strcmpi(pain,'neutral') && strcmpi(timing,'LATE')
            code = '209';
        end

    else

        % Generate 4 condition-specific trigger codes when Early/Late timing is not available
        if strcmpi(race,'Asian') && strcmpi(pain,'painful')
            code = '212';
        elseif strcmpi(race,'Asian') && strcmpi(pain,'neutral')
            code = '213';
        elseif strcmpi(race,'European') && strcmpi(pain,'painful')
            code = '214';
        elseif strcmpi(race,'European') && strcmpi(pain,'neutral')
            code = '215';
        end
    end

end