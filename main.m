%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This runs the whole pipeline on one computer without a speaker or a mic.
% It deconstructs the image, encodes it as audio, sends the audio through
% a fake room (delay, echo, and noise), decodes it, and reconstructs it. 
% ----------------------------------------------------------------------- %
clear; clc; close all; 

%% --------------------------------------------------------------------- %%
% Get user input 

[fileName, folderPath] = uigetfile(...
    {'*.jpg;*.jpeg;*.png;*.bmp;*.tif;*.tiff', 'Image Files'}, ...
    'Choose an image to deconstruct and rebuild', ...
    fullfile(pwd, 'input_images', '*.*')); 

if isequal(fileName, 0)
    disp('No image selected.'); 
    return; 
end

imagePath = fullfile(folderPath, fileName); 
photo = imread(imagePath); 

%% --------------------------------------------------------------------- %%
% Choose the factors and preparation settings 
maskSize = 10; 
downsampleFactor = 4; 

% Compression settings. K = 28 at 6 bits fits in our 30 second limit. 
K = 28; 
numBits = 6; 

[downsampledPhoto, numRows, numCols, D] = ...
    deconstructor(photo, maskSize, downsampleFactor, imagePath); 

[waveform, fs, sentBits] = ...
    encoder(downsampledPhoto, numRows, numCols, D, K, numBits); 

%% --------------------------------------------------------------------- %%
% Fake room. We add a random delay before the transmission starts, make it
% quieter, add one echo, and add some background noise. 

delay       = zeros(round(fs * (1 + rand)), 1); 
echoDelay   = round(0.008 * fs); 
noiseLevel  = 0.02; 

received    = 0.3 * [delay; waveform]; 
echo        = [zeros(echoDelay, 1); received(1:end - echoDelay)]; 
recording   = received + 0.3 * echo + noiseLevel * randn(size(received)); 

%% --------------------------------------------------------------------- %%
% Decode and reconstruct 

[decodedPhoto, numRows, numCols, D, receivedBits] = decoder(recording, fs); 

[reconstructedPhoto, sharpenedPhoto] = ...
    constructor(decodedPhoto, numRows, numCols, D); 

bitErrors = sum(sentBits ~= receivedBits); 
fprintf('Bit errors: %d out of %d\n', bitErrors, numel(sentBits)); 

%% --------------------------------------------------------------------- %%
% Filesaver 
outputFolder = 'output_images'; 

if ~isfolder(outputFolder)
    mkdir(outputFolder); 
end

[~, imageName, ~] = fileparts(imagePath); 

imwrite(sharpenedPhoto, ...
        fullfile(outputFolder, [imageName '_reconstructed.png'])); 

%% --------------------------------------------------------------------- %%
% Compare the original and final images 
originalGray = im2double(im2gray(photo)); 

figure; 

subplot(1, 2, 1); 
imshow(originalGray, [0 1]); 
title('Original Grayscale Image'); 

subplot(1, 2, 2); 
imshow(sharpenedPhoto, [0 1]); 
title('Reconstructed and Sharpened Image'); 
