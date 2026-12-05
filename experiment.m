%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This script tries different numbers of bits per coefficient, and for
% each one it keeps as many coefficients as will fit in 30 seconds. Every
% setting goes through the same fake room as main.m a few times. 

% We measure quality with PSNR against the original grayscale image, where
% higher is better. 
% ----------------------------------------------------------------------- %
clear; clc; close all; 

%% --------------------------------------------------------------------- %%
% Choose the image and experiment settings 

settings = audioSettings(); 

imagePath   = fullfile('input_images', 'tower.jpg'); 
photo       = imread(imagePath); 

maskSize            = 10; 
downsampleFactor    = 4; 

bitChoices  = [3, 4, 5, 6, 8, 10]; 
numTrials   = 5; 
noiseLevel  = 0.02; 

[downsampledPhoto, numRows, numCols, D] = ...
    deconstructor(photo, maskSize, downsampleFactor, imagePath); 

originalGray = im2double(im2gray(photo)); 

[smallRows, smallCols] = size(downsampledPhoto); 

%% --------------------------------------------------------------------- %%
% Here we figure out how many bits fit in 30 seconds. The transmission is
% silence, chirp, gap, training symbols, data, and silence, so we take out
% everything that isn't data first. 

numTraining = settings.tonesPerChannel * settings.trainingRepeats; 

fixedTime   = 2 * settings.silenceTime + settings.chirpTime + settings.gapTime; 
fixedTime   = fixedTime + numTraining * settings.symbolTime; 

maxSymbols  = floor((settings.timeLimit - fixedTime) / settings.symbolTime); 
maxBits     = maxSymbols * settings.bitsPerSymbol; 

headerLength = settings.headerBits * settings.headerCopies; 

% With the Hamming code, every 4 bits turn into 7. 
if settings.useHamming
    headerLength = ceil(headerLength / 4) * 7; 
end

%% --------------------------------------------------------------------- %%
% Now, for each bit choice we find the largest K that still fits. Each K
% sends 2K(K - 1) coefficients, and each one has a real and imaginary part. 

bestK = zeros(size(bitChoices)); 
maxK  = floor(min(smallRows, smallCols) / 2); 

for i = 1:numel(bitChoices)
    for K = 2:maxK
        payloadLength = 2 * (2 * K * (K - 1)) * bitChoices(i); 

        if settings.useHamming
            payloadLength = ceil(payloadLength / 4) * 7; 
        end

        if headerLength + payloadLength <= maxBits
            bestK(i) = K; 
        end
    end
end

%% --------------------------------------------------------------------- %%
% Run every setting through the fake room a few times 

psnrSmall       = zeros(numel(bitChoices), numTrials); 
psnrFinal       = zeros(numel(bitChoices), numTrials); 
bitErrorRate    = zeros(numel(bitChoices), numTrials); 
duration        = zeros(size(bitChoices)); 
finalPhotos     = cell(size(bitChoices)); 

for i = 1:numel(bitChoices)
    [waveform, fs, sentBits] = encoder(downsampledPhoto, numRows, numCols, ...
                                       D, bestK(i), bitChoices(i)); 

    duration(i) = numel(waveform) / fs; 

    for trial = 1:numTrials
        delay       = zeros(round(fs * (1 + rand)), 1); 
        echoDelay   = round(0.008 * fs); 

        received    = 0.3 * [delay; waveform]; 
        echo        = [zeros(echoDelay, 1); received(1:end - echoDelay)]; 
        recording   = received + 0.3 * echo + noiseLevel * randn(size(received)); 

        [decodedPhoto, ~, ~, ~, receivedBits] = decoder(recording, fs); 
        [~, sharpenedPhoto] = constructor(decodedPhoto, numRows, numCols, D); 

        smallError  = mean((decodedPhoto(:) - downsampledPhoto(:)).^2); 
        finalError  = mean((sharpenedPhoto(:) - originalGray(:)).^2); 

        psnrSmall(i, trial)     = 10 * log10(1 / smallError); 
        psnrFinal(i, trial)     = 10 * log10(1 / finalError); 
        bitErrorRate(i, trial)  = mean(sentBits ~= receivedBits); 
    end

    finalPhotos{i} = sharpenedPhoto; 
end

%% --------------------------------------------------------------------- %%
% Print a table of the results 

clc; 
disp('Bits   K   Coeffs   Time (s)   PSNR small (dB)   PSNR final (dB)   BER'); 

for i = 1:numel(bitChoices)
    numCoeffs = 2 * bestK(i) * (bestK(i) - 1); 

    fprintf('%4d %4d %7d %9.2f %13.2f %17.2f %12.5f\n', ...
            bitChoices(i), bestK(i), numCoeffs, duration(i), ...
            mean(psnrSmall(i, :)), mean(psnrFinal(i, :)), ...
            mean(bitErrorRate(i, :))); 
end

%% --------------------------------------------------------------------- %%
% Save the plots 

resultsFolder = 'results'; 

if ~isfolder(resultsFolder)
    mkdir(resultsFolder); 
end

figure; 
errorbar(bitChoices, mean(psnrSmall, 2), std(psnrSmall, 0, 2), 'o-'); 
xlabel('Bits per real/imaginary part'); 
ylabel('PSNR of decoded downsampled image (dB)'); 
title('Image quality in a 30 second budget'); 
grid on; 
saveas(gcf, fullfile(resultsFolder, 'psnr_vs_bits.png')); 

figure; 

for i = 1:numel(bitChoices)
    subplot(2, ceil(numel(bitChoices) / 2), i); 
    imshow(finalPhotos{i}, [0 1]); 
    title(sprintf('%d bits, K = %d', bitChoices(i), bestK(i))); 
end

saveas(gcf, fullfile(resultsFolder, 'reconstructions.png')); 
