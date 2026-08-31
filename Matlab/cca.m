function [predictions, accuracy] = cca(filtered_data, labels, freq_list, phase_list, t)
% CCA Function - Exact match to your original high-accuracy script

harmonics = 5;
n_trials = size(filtered_data,1);
n_targets = length(freq_list);

predictions = zeros(n_trials,1);

fprintf('=== Running Basic CCA ===\n');

for trial = 1:n_trials
    eeg_win = squeeze(filtered_data(trial,:,:));
    
    max_rho = -Inf;
    pred = 1;
    
    for tgt = 1:n_targets
        f = freq_list(tgt);
        phi = phase_list(tgt);
        
        Y_ref = zeros(2*harmonics, size(eeg_win,2));
        for h = 1:harmonics
            Y_ref(2*h-1,:) = sin(2*pi*h*f*t + phi);
            Y_ref(2*h,:)   = cos(2*pi*h*f*t + phi);
        end
        
        rho = custom_cca_weighted(eeg_win, Y_ref, harmonics);
        
        if rho > max_rho
            max_rho = rho;
            pred = tgt;
        end
    end
    predictions(trial) = pred;
end

accuracy = mean(predictions == labels) * 100;
fprintf('CCA Accuracy: %.2f%%\n', accuracy);

end

%% ==================== Helper Functions (exact from your original) ====================
function rho = custom_cca_weighted(X, Y, harmonics)
    rho_h = zeros(harmonics, 1);
    for h = 1:harmonics
        Y_h = Y((2*h-1):2*h, :);
        rho_h(h) = custom_cca_single(X, Y_h);
    end
    rho = sum(rho_h ./ (1:harmonics)');
end

function rho = custom_cca_single(X, Y)
    n = size(X,2);
    X = X - mean(X,2);
    Y = Y - mean(Y,2);
    Sxx = (X*X')/n;
    Syy = (Y*Y')/n;
    Sxy = (X*Y')/n;
    eps_val = 1e-10;
    Sxx_inv_sqrt = inv(sqrtm(Sxx + eps_val*eye(size(Sxx))));
    Syy_inv_sqrt = inv(sqrtm(Syy + eps_val*eye(size(Syy))));
    M = Sxx_inv_sqrt * Sxy * Syy_inv_sqrt;
    [~,S,~] = svd(M);
    rho = max(diag(S));
end