%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This is the receiving side. It records from the microphone (or opens a
% saved .wav file), decodes the tones, and reconstructs the image. If we
% pick the _sent.mat file from the transmitter, it also counts bit errors. 
% ----------------------------------------------------------------------- %
clear; clc; close all; 

settings = audioSettings(); 

% Set this to false to decode a saved .wav file instead of recording. 
useMic = true; 

% Record longer than our limit so there's time to start the transmitter on
% the other computer without cutting off the end. 
recordTime = settings.timeLimit + 15; 

%% --------------------------------------------------------------------- %%
% Get the recording 

audioFolder = 'audio_files'; 

if ~isfolder(audioFolder)
    mkdir(audioFolder); 
end

timeStamp = char(datetime('now', 'Format', 'MMdd_HHmmss')); 

if useMic
    recorder = audiorecorder(settings.fs, 16, 1); 

    disp('Recording... start the transmitter now.'); 
    recordblocking(recorder, recordTime); 
    disp('Done recording.'); 

    recording   = getaudiodata(recorder); 
    fs          = settings.fs; 

    audiowrite(fullfile(audioFolder, ['recording_' timeStamp '.wav']), recording, fs); 
else
    [fileName, folderPath] = uigetfile('*.wav', 'Choose a recording', ...
                                       fullfile(pwd, audioFolder, '*.wav')); 

    if isequal(fileName, 0)
        disp('No recording selected.'); 
        return; 
    end

    [recording, fs] = audioread(fullfile(folderPath, fileName)); 
end

%% --------------------------------------------------------------------- %%
% Decode and reconstruct 

[downsampledPhoto, numRows, numCols, D, receivedBits] = decoder(recording, fs); 

[reconstructedPhoto, sharpenedPhoto] = ...
    constructor(downsampledPhoto, numRows, numCols, D); 

%% --------------------------------------------------------------------- %%
% Filesaver 
outputFolder = 'output_images'; 

if ~isfolder(outputFolder)
    mkdir(outputFolder); 
end

imwrite(sharpenedPhoto, fullfile(outputFolder, ['received_' timeStamp '.png'])); 

%% --------------------------------------------------------------------- %%
% Display 

figure; 

subplot(1, 2, 1); 
imshow(downsampledPhoto, [0 1]); 
title('Decoded Downsampled Image'); 

subplot(1, 2, 2); 
imshow(sharpenedPhoto, [0 1]); 
title('Reconstructed and Sharpened Image'); 

%% --------------------------------------------------------------------- %%
% Count bit errors if we have the bits that were sent 

[sentFile, sentFolder] = uigetfile('*.mat', ...
    'Choose the _sent.mat file to count bit errors (or cancel)', ...
    fullfile(pwd, audioFolder)); 

if ~isequal(sentFile, 0) && ~endsWith(sentFile, '_sent.mat')
    disp('That is not a _sent.mat file, so we skip counting bit errors.'); 
    sentFile = 0; 
end

if ~isequal(sentFile, 0)
    sent        = load(fullfile(sentFolder, sentFile)); 
    numCompare  = min(numel(sent.sentBits), numel(receivedBits)); 
    bitErrors   = sum(sent.sentBits(1:numCompare) ~= receivedBits(1:numCompare)); 

    fprintf('Bit errors: %d out of %d (BER = %.4f)\n', ...
            bitErrors, numCompare, bitErrors / numCompare); 
end
