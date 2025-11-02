function noise_floor_db = plot_noise_floor(power_results, PostOpDays, save_fn)

f = power_results(1).power.f;
f = f(:); % Ensure f is a column vector

pxx_values = cell2mat({power_results.power});
pxx_values = cat(3, pxx_values.pxx);

[~, num_channels, num_dates] = size(pxx_values);
noise_floor_values = zeros(num_channels, num_dates);

for d = 1:num_dates
    % Extract PSD values for the current date
    pxx = squeeze(pxx_values(:, :, d));
    % Compute noise floor
    noise_floor_values(:, d) = bandpower(pxx, f, [200 500], 'psd');
end

% Convert noise floor power values to dB, size [num_channels x num_dates]
noise_floor_db = pow2db(noise_floor_values);
mean_nf = mean(noise_floor_db, 1);
std_nf = std(noise_floor_db, [], 1);
h = figure;
shadedErrorBar(PostOpDays, mean_nf, std_nf);

xlabel('Days');
ylabel('Power [dB]');

saveas(h, [save_fn, '.png']);
close(h)
end