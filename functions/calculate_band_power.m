function band_power_welch = calculate_band_power(pxx, f, bandFrequencies)
    % calculate_band_power - Calculate band power using the Welch PSD estimates.
    %
    % Inputs:
    %   pxx             - Power spectral density (PSD) estimates [nFreq x nChan].
    %   f               - Frequency vector.
    %   bandFrequencies - Cell array of frequency bands (e.g., {[0.5 4], [4 8]}).
    %
    % Outputs:
    %   band_power_welch - Band power calculated using trapz integration.

    num_channels = size(pxx, 2);
    num_bands = length(bandFrequencies);
    band_power_welch = nan(num_bands, num_channels);
    
    % Loop over each band and calculate band power
    for i_band = 1:num_bands
        band_freq = bandFrequencies{i_band};
        band_power_welch(i_band, :) = bandpower(pxx, f, band_freq, 'psd').';
    end
end
