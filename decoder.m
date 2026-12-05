function [downsampledPhoto, numRows, numCols, D, receivedBits] = decoder(recording, fs)
%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This function decodes the audio waveform picked up by the microphone and
% restores the downsampled image. The outputs of this function are the
% inputs for the constructor function. 

settings = audioSettings(); 

if fs ~= settings.fs
    error('The recording has to be sampled at 44100 Hz.'); 
end

% If the microphone recorded in stereo, we average the two channels. 
recording = mean(recording, 2); 

%% --------------------------------------------------------------------- %%
% Here, we band-pass filter the recording to get rid of noise outside the
% frequencies we use. Using the fft, we zero out everything outside the
% band. 

N       = numel(recording); 
freqs   = (0:N - 1).' * fs / N; 

% The second half of the fft is the negative frequencies. 
freqs   = min(freqs, fs - freqs); 

lowCut      = min(settings.chirpStart, settings.toneFreqs(1)) - 200; 
highCut     = max(settings.chirpEnd, settings.toneFreqs(end)) + 200; 

passBand    = (freqs >= lowCut) & (freqs <= highCut); 
filtered    = real(ifft(fft(recording) .* passBand)); 

%% --------------------------------------------------------------------- %%
% Now, we find where the transmission starts by cross-correlating the
% recording with the chirp. We use the fft again instead of xcorr, and the
% biggest peak is where the chirp starts. 

chirpWave   = settings.chirp; 
fftLength   = N + numel(chirpWave) - 1; 

recordingFFT    = fft(filtered, fftLength); 
chirpFFT        = fft(chirpWave, fftLength); 

correlation     = real(ifft(recordingFFT .* conj(chirpFFT))); 
correlation     = correlation(1:N); 

[~, chirpStart] = max(abs(correlation)); 

dataStart = chirpStart + numel(chirpWave) + round(settings.gapTime * fs); 

fprintf('Found the chirp at %.2f seconds\n', (chirpStart - 1) / fs); 

%% --------------------------------------------------------------------- %%
% Here we cut the recording into symbols. We skip the fade in and fade out
% of every symbol, which also helps with echoes from the last symbol. 

symbolLength    = settings.symbolLength; 
guard           = round(settings.rampTime * fs); 
windowSamples   = (guard + 1):(symbolLength - guard); 

numSymbols      = floor((N - dataStart + 1) / symbolLength); 
numTraining     = settings.tonesPerChannel * settings.trainingRepeats; 

if numSymbols <= numTraining
    error('The recording ends before the data. Record for longer.'); 
end

symbolStarts    = dataStart + (0:numSymbols - 1) * symbolLength; 
sampleIndex     = windowSamples.' + symbolStarts - 1; 
segments        = filtered(sampleIndex); 

%% --------------------------------------------------------------------- %%
% For every symbol, we measure how strong each tone is. This is the same as
% taking the DFT of the symbol, but only at our tone frequencies. 

t           = (windowSamples.' - 1) / fs; 
toneBasis   = exp(-1j * 2 * pi * t * settings.toneFreqs); 

toneStrength = abs(toneBasis.' * segments); 
toneStrength = reshape(toneStrength, settings.tonesPerChannel, ...
                       settings.numChannels, numSymbols); 

%% --------------------------------------------------------------------- %%
% The room keeps ringing with the last tone for a while after it stops, so
% the tone from the previous symbol can look louder than the one that was
% actually sent. To fix this, we subtract part of how strong each tone was
% in the previous symbol. 

echoStrength = zeros(size(toneStrength)); 
echoStrength(:, :, 2:end) = toneStrength(:, :, 1:end - 1); 

toneStrength = toneStrength - settings.echoFactor * echoStrength; 

% Skip the training symbols at the start, if there are any. 
toneStrength    = toneStrength(:, :, numTraining + 1:end); 
numSymbols      = numSymbols - numTraining; 

% The loudest tone in each channel is the one that was sent. 
[~, toneNumbers]    = max(toneStrength, [], 1); 
toneNumbers         = reshape(toneNumbers - 1, settings.numChannels, numSymbols); 

% Undo the Gray code and write each value back out as 4 bits. 
groupValues = settings.grayTable(toneNumbers(:) + 1); 
allBits     = toBits(groupValues, settings.bitsPerTone); 

%% --------------------------------------------------------------------- %%
% Here we read the header. With the Hamming code, every 4 bits were sent
% as 7, so we work out how long the header was on the air first. 

headerLength = settings.headerBits * settings.headerCopies; 

if settings.useHamming
    headerOnAir = ceil(headerLength / 4) * 7; 
else
    headerOnAir = headerLength; 
end

headerBits  = allBits(1:headerOnAir); 
numFixed    = 0; 

if settings.useHamming
    [headerBits, fixed] = hammingDecode(headerBits); 
    numFixed            = numFixed + fixed; 
end

% The header was sent 3 times, so we take a vote on every bit. 
headerCopies    = reshape(headerBits(1:headerLength), settings.headerBits, []); 
headerBits      = sum(headerCopies, 2) > settings.headerCopies / 2; 

headerWidths    = [16, 16, 8, 8, 8, 32, 16]; 
headerValues    = zeros(1, numel(headerWidths)); 
position        = 1; 

for i = 1:numel(headerWidths)
    last            = position + headerWidths(i) - 1; 
    headerValues(i) = fromBits(headerBits(position:last)); 
    position        = last + 1; 
end

numRows     = headerValues(1); 
numCols     = headerValues(2); 
D           = headerValues(3); 
K           = headerValues(4); 
numBits     = headerValues(5); 
scale       = double(typecast(uint32(headerValues(6)), 'single')); 
dcValue     = headerValues(7) / 65535; 

fprintf('Header: %d x %d image, D = %d, K = %d, %d bits\n', ...
        numRows, numCols, D, K, numBits); 

smallRows = ceil(numRows / D); 
smallCols = ceil(numCols / D); 

%% --------------------------------------------------------------------- %%
% Now, we read the coefficients. If the recording got cut off early, we
% fill in the missing bits with zeros so we still get an image. 

[keepIndex, partnerIndex] = coefficientIndices(K, smallRows, smallCols); 
numCoeffs = numel(keepIndex); 

payloadLength = 2 * numCoeffs * numBits; 

if settings.useHamming
    payloadOnAir = ceil(payloadLength / 4) * 7; 
else
    payloadOnAir = payloadLength; 
end

totalLength = headerOnAir + payloadOnAir; 
totalLength = ceil(totalLength / settings.bitsPerSymbol) * settings.bitsPerSymbol; 

if numel(allBits) < totalLength
    warning('The recording ended early, so some coefficients are missing.'); 
    allBits = [allBits; zeros(totalLength - numel(allBits), 1)]; 
end

receivedBits    = allBits(1:totalLength); 
payloadBits     = receivedBits(headerOnAir + 1:headerOnAir + payloadOnAir); 

if settings.useHamming
    [payloadBits, fixed] = hammingDecode(payloadBits); 
    numFixed             = numFixed + fixed; 

    fprintf('Hamming code fixed %d bits\n', numFixed); 
end

payloadBits = payloadBits(1:payloadLength); 
codes       = fromBits(reshape(payloadBits, numBits, []).'); 

%% --------------------------------------------------------------------- %%
% Here we undo the quantization. A bit error can make a code bigger than
% the encoder could send, so we clip those back to L. 

L           = 2^(numBits - 1) - 1; 
levels      = min(max(codes - L, -L), L); 
companded   = levels / L; 

mu          = settings.mu; 
parts       = sign(companded) .* scale .* ((1 + mu).^abs(companded) - 1) / mu; 

coeffs      = parts(1:numCoeffs) + 1j * parts(numCoeffs + 1:end); 

%% --------------------------------------------------------------------- %%
% A wrong top bit can turn a small coefficient into a huge one, which shows
% up as stripes across the whole image. Real coefficients get smaller as
% the frequency goes up, so we compare each one to the others at about the
% same frequency, and set it to zero if it is way too big. 

[rowIndex, colIndex] = ind2sub([smallRows, smallCols], keepIndex(:)); 

u = rowIndex - 1; 
v = colIndex - 1; 
v(v > smallCols / 2) = v(v > smallCols / 2) - smallCols; 

radius      = round(sqrt(u.^2 + v.^2)); 
magnitude   = abs(coeffs); 
typical     = zeros(size(magnitude)); 

for r = unique(radius).'
    nearby              = abs(radius - r) <= 1; 
    typical(radius == r) = median(magnitude(nearby)); 
end

tooBig          = (magnitude > settings.outlierFactor * typical) & (radius > 1); 
coeffs(tooBig)  = 0; 

fprintf('Removed %d coefficients that looked wrong\n', sum(tooBig)); 

%% --------------------------------------------------------------------- %%
% Now, we put the coefficients back along with their conjugate partners,
% and take the inverse fft to get the downsampled image back. 

F                   = zeros(smallRows, smallCols); 
F(1, 1)             = dcValue; 
F(keepIndex)        = coeffs; 
F(partnerIndex)     = conj(coeffs); 

downsampledPhoto    = real(ifft2(F)) * (smallRows * smallCols); 
downsampledPhoto    = min(max(downsampledPhoto, 0), 1); 

%% --------------------------------------------------------------------- %%
% Display 

% figure;
% imshow(downsampledPhoto, [0 1]);
% title('Decoded Downsampled Image'); 
