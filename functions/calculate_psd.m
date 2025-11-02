function [pxx, f] = calculate_psd(data_signals, Fs)
    % calculate_psd - Calculate the power spectral density using Welch's method
    %
    % Inputs:
    %   data_signals    - Signals matrix (time * channel).
    %   Fs   - Sampling rate of the signal.
    %
    % Outputs:
    %   pxx             - Power spectral density (PSD) estimates.
    %   f               - Frequency vector.
    
    window = hamming(2000);  % 2-second Hamming window
    noverlap = 1000;         % 50% overlap
    nfft = 4096;             % FFT length is 4096

    [pxx, f] = pwelch(data_signals, window, noverlap, nfft, Fs);
end
