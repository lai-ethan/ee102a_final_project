function [downsampledPhoto, numRows, numCols, D] = deconstructor(photo, k, D, imagePath)
%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This function converts an input image to grayscale, filters it, and
% downsamples it. Fourier compression and audio encoding come later. 

%% --------------------------------------------------------------------- %%
% Here, we read the image and generate a low pass filter. 

grayPhoto       = im2gray(photo); 
grayPhoto       = im2double(grayPhoto); 

[~, imageName, ~] = fileparts(imagePath); 
imwrite(grayPhoto, ...
        fullfile('grayscale_inputs', [imageName '_grayscale.png'])); 

% Creating a k x k averaging mask 
lowpassMask = (1/(k^2)) * ones(k, k);

[numRows, numCols]  = size(grayPhoto); 
maskWidth           = size(lowpassMask, 1); 

%% --------------------------------------------------------------------- %%
% Here we pad the image and filter to prevent distortion at the edges
% before using the convolution theorem to convolve the image with the
% filter using fft instead of conv2. 

padBefore   = floor((maskWidth - 1) / 2); 
padAfter    = maskWidth - 1 - padBefore; 

% Repeat the first and last rows above and below the image.
topRows     = repmat(grayPhoto(1, :), padBefore, 1);
bottomRows  = repmat(grayPhoto(end, :), padAfter, 1);

paddedPhoto = [topRows; grayPhoto; bottomRows];

% Repeat the first and last columns on the left and right.
leftCols    = repmat(paddedPhoto(:, 1), 1, padBefore);
rightCols   = repmat(paddedPhoto(:, end), 1, padAfter);

paddedPhoto = [leftCols, paddedPhoto, rightCols]; 

fftRows     = size(paddedPhoto, 1) + maskWidth - 1; 
fftCols     = size(paddedPhoto, 2) + maskWidth - 1; 

photoFFT    = fft2(paddedPhoto, fftRows, fftCols); 
maskFFT     = fft2(lowpassMask, fftRows, fftCols); 

fullResult  = real(ifft2(photoFFT .* maskFFT)); 

%% --------------------------------------------------------------------- %%
% Here we get the low-pass filtered image result. 

filteredPhoto = fullResult(maskWidth:(maskWidth + numRows - 1), ...
                           maskWidth:(maskWidth + numCols - 1)); 

% figure; 

% subplot(1, 2, 1); 
% imshow(grayPhoto, [0 1]); 
% title('Before Filtering'); 

% subplot(1, 2, 2); 
% imshow(filteredPhoto, [0 1]); 
% title('After Low-Pass Filtering'); 

%% --------------------------------------------------------------------- %%
% Downsample our image by keeping every D'th row and column. 

downsampledPhoto = filteredPhoto(1:D:end, 1:D:end); 

% figure; 
% imshow(downsampledPhoto, [0 1]); 
% title('Downsampled Image'); 
% size(downsampledPhoto)
