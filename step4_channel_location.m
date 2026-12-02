clc;clear;
% load data
EEG = pop_loadset('E:\Data_analysis\chinese\1_c_cyk\02_merge\1_c.set');  
output='E:\Data_analysis\chinese\1_c_cyk\03_ch_loc';
mkdir(output);
% 1) delete not used channel.
EEG = pop_select(EEG, 'nochannel', ...
    {'VEOG (Tp9)', 'HEOG (31)', 'MT (32)'});

% 2) 检查当前通道标签
{EEG.chanlocs.labels}

% 3) 把对应 index 的通道改名成 AFz/FCz/Fpz（前提是 index 一样）
EEG = pop_chanedit(EEG, 'changefield',{20 'labels' 'AFz'});
EEG = pop_chanedit(EEG, 'changefield',{29 'labels' 'FCz'});
EEG = pop_chanedit(EEG, 'changefield',{58 'labels' 'Fpz'});

% 4) 用 easycap 模板补全通道坐标
chan_path = 'D:\yanyan\PHD_Project\Study2_TMS-EEG\My_experiment\After_experiment\TEP_analysis\code\channel_location_file\easycap-M1-converted.sfp';
EEG = pop_chanedit(EEG, 'lookup', chan_path);
pop_saveset(EEG, 'filename', '1_c.set', ...
                 'filepath', output);

