%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This is the transmitting side. It deconstructs an image, encodes it,
% saves the audio as a .wav file, and plays it through the speaker. Start
% receiver.m on the other computer first, then run this one. 
% ----------------------------------------------------------------------- %
clear; clc; close all; 

%% --------------------------------------------------------------------- %%
% Get user input 

[fileName, folderPath] = uigetfile(...
    {'*.jpg;*.jpeg;*.png;*.bmp;*.tif;*.tiff', 'Image Files'}, ...
    'Choose an image to transmit', ...
    fullfile(pwd, 'input_images', '*.*')); 

if isequal(fileName, 0)
    disp('No image selected.'); 
    return; 
end

imagePath = fullfile(folderPath, fileName); 
photo = imread(imagePath); 

%% --------------------------------------------------------------------- %%
% Choose the factors and compression settings 
maskSize = 10; 
downsampleFactor = 4; 

K = 28; 
numBits = 6; 

[downsampledPhoto, numRows, numCols, D] = ...
    deconstructor(photo, maskSize, downsampleFactor, imagePath); 

[waveform, fs, sentBits] = ...
    encoder(downsampledPhoto, numRows, numCols, D, K, numBits); 

%% --------------------------------------------------------------------- %%
% Save the audio, and the bits we sent so the receiver can count errors 

audioFolder = 'audio_files'; 

if ~isfolder(audioFolder)
    mkdir(audioFolder); 
end

[~, imageName, ~] = fileparts(imagePath); 

audiowrite(fullfile(audioFolder, [imageName '_tones.wav']), waveform, fs); 
save(fullfile(audioFolder, [imageName '_sent.mat']), 'sentBits', 'K', 'numBits'); 

%% --------------------------------------------------------------------- %%
% Play it 

input('Press Enter to start playing...', 's'); 

player = audioplayer(waveform, fs); 
playblocking(player); 

disp('Done playing.'); 

