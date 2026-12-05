function values = fromBits(bitMatrix)
%% EE102A Final Project 
% By Ethan Lai and Brian Chen 
% ----------------------------------------------------------------------- %
% This function undoes toBits. Each row of bitMatrix is one value with the
% most significant bit first. A single column of bits counts as one value. 

bitMatrix = double(bitMatrix); 

if size(bitMatrix, 2) == 1
    bitMatrix = bitMatrix.'; 
end

numBits = size(bitMatrix, 2); 
values  = bitMatrix * (2.^(numBits - 1:-1:0)).'; 
