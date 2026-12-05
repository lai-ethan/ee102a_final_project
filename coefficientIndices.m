function [keepIndex, partnerIndex] = coefficientIndices(K, smallRows, smallCols)
%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This function picks which Fourier coefficients we send. The encoder and
% the decoder both call it so they always agree on the order. 

%% --------------------------------------------------------------------- %%
% Since the image is real, F(-u, -v) = conj(F(u, v)). So we only send the
% top half of the low frequency block, u = 0 to K-1 and v = -(K-1) to K-1,
% and the decoder fills in the conjugate partners. In the u = 0 row we only
% keep v > 0, since v = 0 is the DC term and v < 0 are the conjugates. 

u = zeros(1, K - 1); 
v = 1:(K - 1); 

for row = 1:(K - 1)
    u = [u, row * ones(1, 2 * K - 1)]; 
    v = [v, -(K - 1):(K - 1)]; 
end

%% --------------------------------------------------------------------- %%
% MATLAB indexes from 1, and the negative frequencies wrap around to the
% end of the fft, so we use mod to get the actual rows and columns. 

keepRows        = mod(u, smallRows) + 1; 
keepCols        = mod(v, smallCols) + 1; 

partnerRows     = mod(-u, smallRows) + 1; 
partnerCols     = mod(-v, smallCols) + 1; 

keepIndex       = sub2ind([smallRows, smallCols], keepRows, keepCols); 
partnerIndex    = sub2ind([smallRows, smallCols], partnerRows, partnerCols); 
