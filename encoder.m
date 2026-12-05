function [waveform, fs, sentBits] = encoder(downsampledPhoto, numRows, numCols, D, K, numBits)
%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This function takes the outputs of the deconstructor, compresses the
% downsampled image into quantized Fourier coefficients, and encodes the
% data as audio tones. K is how many low frequencies we keep and numBits is
% how many bits we use for each real and imaginary part. 

settings = audioSettings(); 
fs = settings.fs; 

%% --------------------------------------------------------------------- %%
% Here, we take the 2D Fourier transform of the downsampled image. We
% divide by the number of pixels so the DC term is the average brightness. 

[smallRows, smallCols] = size(downsampledPhoto); 

if K > floor(smallRows / 2) || K > floor(smallCols / 2)
    error('K is too big for this image.'); 
end

F = fft2(downsampledPhoto) / (smallRows * smallCols); 

dcValue = real(F(1, 1)); 

% Keep only the low frequency coefficients, in the order from
% coefficientIndices. 
keepIndex   = coefficientIndices(K, smallRows, smallCols); 
coeffs      = F(keepIndex); 
numCoeffs   = numel(coeffs); 

%% --------------------------------------------------------------------- %%
% Now, we quantize the real and imaginary parts. The low frequencies are a
% lot bigger than the high ones, so if we round them all the same way most
% of the high frequencies become zero. To fix this, I use mu-law first so
% the small values get more of the levels. 

parts = [real(coeffs(:)); imag(coeffs(:))]; 
scale = max(abs(parts)); 

mu          = settings.mu; 
companded   = sign(parts) .* log(1 + mu * abs(parts) / scale) / log(1 + mu); 

% We round to the levels -L to L, then add L so every code is positive. 
L       = 2^(numBits - 1) - 1; 
codes   = round(companded * L) + L; 

%% --------------------------------------------------------------------- %%
% Here we build the header with everything the decoder needs: numRows (16
% bits), numCols (16), D (8), K (8), numBits (8), scale (32), and DC (16). 

scaleBits   = double(typecast(single(scale), 'uint32')); 
dcCode      = round(min(max(dcValue, 0), 1) * 65535); 

headerValues    = [numRows, numCols, D, K, numBits, scaleBits, dcCode]; 
headerWidths    = [16, 16, 8, 8, 8, 32, 16]; 

headerBits = []; 

for i = 1:numel(headerValues)
    headerBits = [headerBits; toBits(headerValues(i), headerWidths(i))]; 
end

% If any of the header is wrong, the whole image is wrong, so we send it 3
% times and the decoder takes a vote on each bit. 
headerBits  = repmat(headerBits, settings.headerCopies, 1); 
payloadBits = toBits(codes, numBits); 

%% --------------------------------------------------------------------- %%
% Here, we add a Hamming (7,4) code, which can fix one wrong bit out of
% every 7. We code the header and the payload separately so the decoder
% can read the header first. 

if settings.useHamming
    headerBits  = hammingEncode(headerBits); 
    payloadBits = hammingEncode(payloadBits); 
end

sentBits = [headerBits; payloadBits]; 

% Pad with zeros so the bits fill up the last symbol. 
bitsPerSymbol   = settings.bitsPerSymbol; 
numSymbols      = ceil(numel(sentBits) / bitsPerSymbol); 
numPadding      = numSymbols * bitsPerSymbol - numel(sentBits); 

sentBits        = [sentBits; zeros(numPadding, 1)]; 

%% --------------------------------------------------------------------- %%
% Now, we turn the bits into tones. Every 4 bits pick 1 of the 16 tones in
% a channel. We use a Gray code so tones next to each other only differ by
% one bit. 

bitGroups   = reshape(sentBits, settings.bitsPerTone, []); 
groupValues = (2.^(settings.bitsPerTone - 1:-1:0)) * bitGroups; 

[~, toneNumbers]    = ismember(groupValues, settings.grayTable); 
toneNumbers         = reshape(toneNumbers - 1, settings.numChannels, numSymbols); 

% Before the data, we play every tone a couple of times. The decoder skips
% over these symbols. 
trainingTones   = repmat(0:settings.tonesPerChannel - 1, ...
                         settings.numChannels, settings.trainingRepeats); 

toneNumbers     = [trainingTones, toneNumbers]; 
numSymbols      = size(toneNumbers, 2); 

%% --------------------------------------------------------------------- %%
% Here we make the waveform for each symbol. I fade every symbol in and
% out so the tones don't click when they switch. 

symbolLength    = settings.symbolLength; 
rampLength      = round(settings.rampTime * fs); 
ramp            = 0.5 - 0.5 * cos(pi * (0:rampLength - 1).' / rampLength); 

symbolWindow                            = ones(symbolLength, 1); 
symbolWindow(1:rampLength)              = ramp; 
symbolWindow(end - rampLength + 1:end)  = flipud(ramp); 

t           = (0:symbolLength - 1).' / fs; 
dataWave    = zeros(numSymbols * symbolLength, 1); 

for s = 1:numSymbols
    symbol = zeros(symbolLength, 1); 

    for c = 1:settings.numChannels
        toneIndex   = (c - 1) * settings.tonesPerChannel + toneNumbers(c, s) + 1; 
        symbol      = symbol + sin(2 * pi * settings.toneFreqs(toneIndex) * t); 
    end

    first   = (s - 1) * symbolLength + 1; 
    last    = first + symbolLength - 1; 

    dataWave(first:last) = symbol .* symbolWindow / settings.numChannels; 
end

%% --------------------------------------------------------------------- %%
% Put it all together: silence, chirp, gap, data, and silence again. The
% chirp gets the same fade in and out as the symbols. 

chirpWave                           = settings.chirp; 
chirpWave(1:rampLength)             = chirpWave(1:rampLength) .* ramp; 
chirpWave(end - rampLength + 1:end) = chirpWave(end - rampLength + 1:end) .* flipud(ramp); 

silence     = zeros(round(settings.silenceTime * fs), 1); 
gap         = zeros(round(settings.gapTime * fs), 1); 

waveform    = [silence; chirpWave; gap; dataWave; silence]; 
waveform    = 0.9 * waveform / max(abs(waveform)); 

duration    = numel(waveform) / fs; 

fprintf('Kept %d coefficients at %d bits\n', numCoeffs, numBits); 
fprintf('Transmission length: %.2f seconds\n', duration); 

if duration > settings.timeLimit
    warning('This is over our time limit. Try a smaller K or numBits.'); 
end
