function bits = toBits(values, numBits)
%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This function writes each value as numBits bits, with the most
% significant bit first, and returns all of them as one column. 

positions   = repmat(numBits:-1:1, numel(values), 1); 
bitMatrix   = bitget(repmat(values(:), 1, numBits), positions); 

bits        = reshape(bitMatrix.', [], 1); 
