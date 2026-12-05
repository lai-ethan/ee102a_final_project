function codedBits = hammingEncode(bits)
%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This function adds a Hamming (7,4) code to the bits. Every 4 data bits
% get 3 parity bits, and the decoder can fix one wrong bit out of the 7. 

%% --------------------------------------------------------------------- %%
% Here we split the bits into blocks of 4, padding with zeros if needed. 

bits = bits(:); 
bits = [bits; zeros(mod(-numel(bits), 4), 1)]; 

dataBlocks = reshape(bits, 4, []).'; 

%% --------------------------------------------------------------------- %%
% The bits in each block go p1 p2 d1 p3 d2 d3 d4, so the parity bits are
% at positions 1, 2, and 4. Each row of G is what one data bit adds to the
% block. 

G = [1 1 1 0 0 0 0; 
     1 0 0 1 1 0 0; 
     0 1 0 1 0 1 0; 
     1 1 0 1 0 0 1]; 

codeBlocks = mod(dataBlocks * G, 2); 

%% --------------------------------------------------------------------- %%
% One wrong tone can mess up 4 bits in a row, so we interleave the blocks.
% Reading down the columns sends the 1st bit of every block, then the 2nd
% bit of every block, and so on. 

codedBits = codeBlocks(:); 
