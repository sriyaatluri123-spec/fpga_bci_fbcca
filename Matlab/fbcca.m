function [predictions, accuracy] = fbcca(filtered_data, labels, freq_list, phase_list, t)
% FBCCA - Standard Filter Bank Canonical Correlation Analysis

n_subbands = 5;
harmonics = 5;
n_trials = size(filtered_data,1);
n_targets = 40;

predictions = zeros(n_trials,1);

fprintf('=== Running FBCCA ===\n');

%% Helper Functions
function [b, a] = fb_filter(m, fs)
    low = m * 8;
    high = 90;
    if low >= high
        low = high - 5;
    end
    [b, a] = butter(4, [low high]/(fs/2), 'bandpass');
end

function rho = custom_cca_single(X, Y)
    n = size(X,2);
    X = X - mean(X,2);
    Y = Y - mean(Y,2);
    Sxx = (X*X')/n;
    Syy = (Y*Y')/n;
    Sxy = (X*Y')/n;
    
    eps_val = 1e-8;
    Sxx = Sxx + eps_val*eye(size(Sxx));
    Syy = Syy + eps_val*eye(size(Syy));
    
    Sxx_sqrt = sqrtm(Sxx);
    Syy_sqrt = sqrtm(Syy);
    temp = Sxx_sqrt \ Sxy / Syy_sqrt;
    
    [~, S, ~] = svd(temp, 'econ');
    rho = max(diag(S));
end

%% Main FBCCA Loop
for trial = 1:n_trials
    eeg_win = squeeze(filtered_data(trial,:,:));
    
    max_rho = -Inf; 
    pred = 1;
    
    for tgt = 1:n_targets
        f = freq_list(tgt);
        phi = phase_list(tgt);
        rho_sum = 0;
        
        for m = 1:n_subbands
            [b_m, a_m] = fb_filter(m, 250);
            eeg_filt = filtfilt(b_m, a_m, eeg_win')';
            
            Y_ref = zeros(2*harmonics, length(t));
            for h = 1:harmonics
                Y_ref(2*h-1,:) = sin(2*pi*h*f*t + phi);
                Y_ref(2*h,:)   = cos(2*pi*h*f*t + phi);
            end
            
            rho_m = custom_cca_single(eeg_filt, Y_ref);
            weight = 1.25 / (m + 0.25);
            rho_sum = rho_sum + weight * rho_m;
        end
        
        if rho_sum > max_rho
            max_rho = rho_sum;
            pred = tgt;
        end
    end
    predictions(trial) = pred;
end

accuracy = mean(predictions == labels) * 100;
fprintf('FBCCA Accuracy: %.2f%%\n', accuracy);

figure;
confusionchart(labels, predictions);
title('FBCCA Confusion Matrix');

end