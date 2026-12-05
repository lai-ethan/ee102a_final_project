function [reconstructedPhoto, sharpenedPhoto] = constructor(downsampledPhoto, numRows, numCols, D)
%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This function reconstructs and sharpens a downsampled grayscale image.
% The input currently comes directly from deconstructor. 

%% --------------------------------------------------------------------- %%
% Now, using 2nd order interpolation, we can fill in the missing points. 

h = ones(D, D); 
h = h / sum(h(:)); 

kernelWidth = 3 * (D - 1) + 1; 

%% --------------------------------------------------------------------- %%
% To prevent distortion at the edges, I add padding of repeated edge
% pixels, instead of using zero edge padding. 

padSmall = ceil((kernelWidth - 1) / D); 

topRows             = repmat(downsampledPhoto(1, :), padSmall, 1); 
bottomRows          = repmat(downsampledPhoto(end, :), padSmall, 1); 

paddedSmallPhoto    = [topRows; downsampledPhoto; bottomRows]; 

leftCols            = repmat(paddedSmallPhoto(:, 1), 1, padSmall); 
rightCols           = repmat(paddedSmallPhoto(:, end), 1, padSmall); 

paddedSmallPhoto    = [leftCols, paddedSmallPhoto, rightCols]; 

[smallRows, smallCols] = size(paddedSmallPhoto); 

expandedPhoto = zeros(D * smallRows, D * smallCols); 
expandedPhoto(1:D:end, 1:D:end) = paddedSmallPhoto; 

%% --------------------------------------------------------------------- %%
% Now, we apply second order interpolation using FFTs. 

P = size(expandedPhoto, 1) + kernelWidth - 1; 
Q = size(expandedPhoto, 2) + kernelWidth - 1; 

F = fft2(expandedPhoto, P, Q); 
H = fft2(h, P, Q); 

H2 = H .* H;
H3 = H2 .* H;

fullResult = D^2 * real(ifft2(F .* H3)); 

%% --------------------------------------------------------------------- %%
% Cropping down our image to original dimensions. 

first = padSmall * D + floor((kernelWidth - 1) / 2) + 1; 

reconstructedPhoto = fullResult(first:first + numRows - 1, ...
                                first:first + numCols - 1); 

%% --------------------------------------------------------------------- %%
% Refine the image details using an edge detector

photoToSharpen = reconstructedPhoto;

maskWidth = 9;   % Keep this an odd number.
radius = (maskWidth - 1) / 2;
center = radius + 1;

edgeMask = -ones(maskWidth, maskWidth) / maskWidth^2;
edgeMask(center, center) = edgeMask(center, center) + 1;

[nRows, nCols] = size(photoToSharpen);

rowIndices = [ones(1, radius), 1:nRows, ...
              nRows * ones(1, radius)];

colIndices = [ones(1, radius), 1:nCols, ...
              nCols * ones(1, radius)];

extendedPhoto = photoToSharpen(rowIndices, colIndices);

[maskRows, maskCols] = size(edgeMask);

fftRows = size(extendedPhoto, 1) + maskRows - 1; 
fftCols = size(extendedPhoto, 2) + maskCols - 1; 

photoFFT = fft2(extendedPhoto, fftRows, fftCols); 
edgeFFT  = fft2(edgeMask, fftRows, fftCols); 

fullEdges = real(ifft2(photoFFT .* edgeFFT)); 

edgeDetail = fullEdges(maskRows:(maskRows + nRows - 1), ...
                       maskCols:(maskCols + nCols - 1));

amount = 5; 
sharpenedPhoto = photoToSharpen + amount * edgeDetail; 

sharpenedPhoto = min(max(sharpenedPhoto, 0), 1); 

%% --------------------------------------------------------------------- %%
% Display 

% figure; 
% 
% subplot(1, 2, 1); 
% imshow(photoToSharpen, [0 1]); 
% title('Before Sharpening'); 
% 
% subplot(1, 2, 2); 
% imshow(sharpenedPhoto, [0 1]); 
% title('After Sharpening'); 


