function QRS_detection(record)
    t=cputime();
    system(sprintf('wfdb2mat -r %s', record));
    fileName = sprintf('%sm.mat', record);
    load(fileName);
    ecg_signal = val(1,:);
    fs = 250;
    ratio = fs / 250;
    window_size = round(15 * ratio);

    % noise filter
    K = round(5 * ratio); % Shorter window
    L = round(200 * ratio); % Longer window
    ecg_filtered = bandpass_filter(ecg_signal, K, L);
  
    % differentiator
    hd = (1/3) * [-1, -2, 0, 2, 1];
    ecg_diff = conv(ecg_filtered, hd, 'same');
    
    % energy collector
    % [-- multiplicator
    squared_signal = ecg_diff .^ 2;
    ecg_energy = integrator(squared_signal, window_size);
    %ecg_energy = conv(squared_signal, ones(1, window_size)/window_size, 'same');  % Output energy signal

    % Minimum distance classifier for QRS detection
    qrs_indices = amd_classifier(ecg_energy, window_size, fs);
    %qrs_indices
    [R_peaks, S_peaks] = minimax_search(ecg_signal, ecg_diff, qrs_indices);
    R_peaks = unique(R_peaks);
    %R_peaks = R_peaks(ecg_signal(R_peaks) >= 0);
    % Plot the squared signal and ECG energy
    % figure;
    % subplot(2, 1, 1);
    % plot(squared_signal);
    % title('Squared ECG Signal');
    % xlabel('Time (s)');
    % ylabel('Amplitude');
    
    % plot(ecg_energy);
    % hold on;
    % plot(qrs_indices, ecg_energy(qrs_indices), 'ro');  % Mark QRS detections
    % title('ECG Energy with QRS Detections');
    % xlabel('Time (s)');
    % ylabel('Energy');
    % hold off;
    
   
    % Plot Original ECG Signal with Detected R and S Peaks
    % figure;
    % plot(ecg_signal, 'k', 'LineWidth', 1.2); % Plot the raw ECG signal
    % hold on;
    % 
    % % Plot R-peaks
    % plot(R_peaks, ecg_signal(R_peaks), 'ro', 'MarkerSize', 2, 'MarkerFaceColor', 'r');
    % % Plot S-peaks
    % plot(S_peaks, ecg_signal(S_peaks), 'bo', 'MarkerSize', 2, 'MarkerFaceColor', 'b');
    % 
    % % Add labels and legend
    % title('ECG Signal with Detected R and S Peaks');
    % xlabel('Sample Number');
    % ylabel('Amplitude');
    % legend('ECG Signal', 'R Peaks', 'S Peaks');
    % grid on;

    asciName = sprintf('%s.asc',record);
    fid = fopen(asciName, 'wt');
    for i=1:size(R_peaks,2)
        fprintf(fid,'0:00:00.00 %d N 0 0 0\n', R_peaks(1,i) );
    end
    fclose(fid);
    system(sprintf('wrann -r %s -a qrs <%s.asc', record, record));
end

function y = bandpass_filter(x, K, L)
    % Ensure the signal is a row vector
    x = x(:)';

    % Initialize the output array
    N = length(x);
    y = zeros(1, N);

    % Precompute the cumulative sums for efficient summation
    cum_sum_K = cumsum([0, x]);  % Cumulative sum for K
    cum_sum_L = cumsum([0, x]);  % Cumulative sum for L

    for k = 1:N
        % Calculate first term: sum over short window (K)
        sum_K = 0;
        for m = max(k-K+1, 1):k
            sum_K = sum_K + (cum_sum_K(m+1) - cum_sum_K(max(m-K+1, 1)));
        end
        term1 = sum_K / K^2;

        % Calculate second term: sum over long window (L)
        sum_L = 0;
        for m = max(k-L+1, 1):k
            sum_L = sum_L + (cum_sum_L(m+1) - cum_sum_L(max(m-L+1, 1)));
        end
        term2 = sum_L / L^2;

        % Final result for this k
        y(k) = term1 - term2;
    end
end

% adaptive minimum distance classifier improved
function qrs_indices = amd_classifier(ecg_energy, window_size, fs)
    initial_window = ecg_energy(1:2*fs); 
    QRS = max(initial_window);         
    nonQRS = min(initial_window);      

    qrs_indices = [];
    N = length(ecg_energy);
    refractory_period = round(0.2 * fs); % 200 ms refractory period

    for k = 1:window_size:N-window_size
        window_values = ecg_energy(k:k + window_size - 1);
        [max_value, max_idx] = max(window_values);
        max_idx = max_idx + k - 1;

        if max_value > 0.35 * QRS  % Minimum energy threshold
            if isempty(qrs_indices) || (max_idx - qrs_indices(end)) > refractory_period
                qrs_indices = [qrs_indices, max_idx];
                QRS = 0.9 * QRS + 0.1 * max_value;
            end
        else
            nonQRS = 0.9 * nonQRS + 0.1 * max_value;
        end
    end
end

% adaptive minimum distance classifier old
% function qrs_indices = amd_classifier(ecg_energy, window_size, fs)
%     % get first 2 seconds of signal
%     initial_window = ecg_energy(1:2*fs);  % First 2 seconds of signal
%     QRS = max(initial_window);         % Initialize QRS mean
%     nonQRS = min(initial_window);      % Initialize non-QRS mean
% 
%     qrs_indices = [];
%     N = length(ecg_energy);
% 
%     for k = 1:window_size:N-window_size
%         window_values = ecg_energy(k:k + window_size - 1);
%         [max_value, max_idx] = max(window_values);
%         max_idx = max_idx + k - 1;
% 
%         % Compute distances to QRS and non-QRS class centers
%         QRS_dist = abs(max_value - QRS);
%         nonQRS_dist = abs(max_value - nonQRS);
% 
%         if QRS_dist < nonQRS_dist
%             qrs_indices = [qrs_indices, max_idx];
%             QRS = 0.9 * QRS + 0.1 * max_value;  % by equation
%         else
%             nonQRS = 0.9 * nonQRS + 0.1 * max_value;  % by equation
%         end
%     end
% end

function [R_peaks, S_peaks] = minimax_search(ecg_signal, derivative_signal, qrs_indices)
    R_peaks = [];
    S_peaks = [];
    search_window = round(0.1 * 250); % ~100 ms around QRS

    for i = 1:length(qrs_indices)
        qrs_index = qrs_indices(i);
        start_idx = max(qrs_index - search_window, 1);
        end_idx = min(qrs_index + search_window, length(ecg_signal));

        [R_value, R_index] = max(ecg_signal(start_idx:end_idx));
        R_peaks = [R_peaks, start_idx + R_index - 1];

        [S_value, S_index] = min(ecg_signal(start_idx:end_idx));
        S_peaks = [S_peaks, start_idx + S_index - 1];
    end
end

% old
% function [R_peaks, S_peaks] = minimax_search(ecg_signal, derivative_signal, qrs_indices)
%     % Initialize outputs
%     R_peaks = [];
%     S_peaks = [];
% 
%     % Iterate over each QRS complex
%     for i = 1:length(qrs_indices)
%         qrs_index = qrs_indices(i);
% 
%         % Find zero crossings in the derivative
%         zero_crossings = find_zero_crossings(derivative_signal, qrs_index);
% 
%         if length(zero_crossings) < 2
%             continue;  % Skip if not enough zero crossings are found
%         end
% 
%         % Define the segment between the nearest zero crossings
%         segment_start = zero_crossings(1);
%         segment_end = zero_crossings(2);
% 
%         % Search for R peak (maximum) in the segment
%         [R_value, R_index] = max(ecg_signal(segment_start:segment_end));
%         R_peaks = [R_peaks, segment_start + R_index - 1];
% 
%         % Search for S peak (minimum) in the segment
%         [S_value, S_index] = min(ecg_signal(segment_start:segment_end));
%         S_peaks = [S_peaks, segment_start + S_index - 1];
%     end
% end

function zero_crossings = find_zero_crossings(derivative_signal, qrs_index)
    % Locate zero crossings near a QRS index in the derivative signal
    N = length(derivative_signal);

    % Search backward for the previous zero crossing
    prev_zero = qrs_index;
    while prev_zero > 1 && derivative_signal(prev_zero) * derivative_signal(prev_zero - 1) >= 0
        prev_zero = prev_zero - 1;
    end

    % Search forward for the next zero crossing
    next_zero = qrs_index;
    while next_zero < N && derivative_signal(next_zero) * derivative_signal(next_zero + 1) >= 0
        next_zero = next_zero + 1;
    end

    % Collect zero crossings
    zero_crossings = [prev_zero, next_zero];
end

function y_b = integrator(x_b, N)
    % x_b: Input signal
    % N: Window size for integration
    % y_b: Output signal after moving average integration

    % Ensure the input is a row vector
    if size(x_b, 1) > 1
        x_b = x_b';
    end

    % Preallocate the output signal
    y_b = zeros(size(x_b));

    % Compute the moving average
    for k = 1:length(x_b)
        % Determine the range for summation
        start_idx = max(k - N + 1, 1); % Prevent indexing out of bounds
        y_b(k) = sum(x_b(start_idx:k));
    end
end