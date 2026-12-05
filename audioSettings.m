function settings = audioSettings()
%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This function holds the audio settings that the encoder and the decoder
% both need. If we change something here, it has to be the same on the
% transmitting and the receiving computer. 

%% --------------------------------------------------------------------- %%
% Tone settings. Every symbol is 40 ms long and plays 12 tones at once, one
% in each channel. Each channel picks 1 of 16 tones, so every channel
% sends 4 bits per symbol. 

settings.fs                 = 44100; 
settings.symbolTime         = 0.04; 
settings.numChannels        = 12; 
settings.tonesPerChannel    = 16; 
settings.baseFreq           = 800; 
settings.toneSpacing        = 50; 
settings.rampTime           = 0.004; 

settings.bitsPerTone        = log2(settings.tonesPerChannel); 
settings.bitsPerSymbol      = settings.numChannels * settings.bitsPerTone; 
settings.symbolLength       = round(settings.fs * settings.symbolTime); 

% The highest tone is 800 + 191 * 50 = 10350 Hz, which is well below the
% Nyquist frequency of 22050 Hz. 
numTones            = settings.numChannels * settings.tonesPerChannel; 
settings.toneFreqs  = settings.baseFreq + (0:numTones - 1) * settings.toneSpacing; 

%% --------------------------------------------------------------------- %%
% Sync settings. We play a chirp from 600 Hz to 10000 Hz before the data
% so the decoder can find where the transmission starts. 

settings.chirpTime          = 0.5; 
settings.chirpStart         = 600; 
settings.chirpEnd           = 10000; 
settings.gapTime            = 0.1; 
settings.silenceTime        = 0.2; 

chirpLength = round(settings.fs * settings.chirpTime); 
t           = (0:chirpLength - 1).' / settings.fs; 
sweepRate   = (settings.chirpEnd - settings.chirpStart) / settings.chirpTime; 

settings.chirp = sin(2 * pi * (settings.chirpStart * t + 0.5 * sweepRate * t.^2)); 

%% --------------------------------------------------------------------- %%
% Packet settings. The header is 16 + 16 + 8 + 8 + 8 + 32 + 16 = 104 bits
% (see the encoder) and gets sent 3 times. 

settings.timeLimit          = 30; 
settings.headerCopies       = 3; 
settings.headerBits         = 104; 
settings.mu                 = 255; 
settings.useHamming         = true; 
settings.trainingRepeats    = 2; 
settings.echoFactor         = 0.5; 
settings.outlierFactor      = 10; 

% Gray code table, so if the decoder mixes up two tones next to each other
% only one bit ends up wrong. 
values              = 0:settings.tonesPerChannel - 1; 
settings.grayTable  = bitxor(values, bitshift(values, -1)); 
