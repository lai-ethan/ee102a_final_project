function [bits, numFixed] = hammingDecode(codedBits)
%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This function undoes hammingEncode. It un-interleaves the bits, fixes up
% to one wrong bit in each block of 7, and returns the data bits. 

%% --------------------------------------------------------------------- %%
% Here we undo the interleaving. 

codedBits   = codedBits(:); 
numBlocks   = floor(numel(codedBits) / 7); 

codeBlocks  = reshape(codedBits(1:7 * numBlocks), numBlocks, 7); 

%% --------------------------------------------------------------------- %%
% Column j of H is j written in binary, so the syndrome tells us the
% position of the wrong bit. A syndrome of 0 means nothing is wrong. 

H = [1 0 1 0 1 0 1; 
     0 1 1 0 0 1 1; 
     0 0 0 1 1 1 1]; 

syndrome    = mod(codeBlocks * H.', 2); 
errorPlace  = syndrome * [1; 2; 4]; 

for b = find(errorPlace > 0).'
    codeBlocks(b, errorPlace(b)) = 1 - codeBlocks(b, errorPlace(b)); 
end

numFixed = sum(errorPlace > 0); 

%% --------------------------------------------------------------------- %%
% The data bits are at positions 3, 5, 6, and 7. 

dataBlocks  = codeBlocks(:, [3 5 6 7]); 
bits        = reshape(dataBlocks.', [], 1); 
