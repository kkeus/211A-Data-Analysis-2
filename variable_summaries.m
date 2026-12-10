%% VARIABLE SUMMARY
% Variables in Use (Compiled here for reference)

% Main Input Variables
    % T:                 Full dataset & derived variables (Table)
    % vars:              All selected quantitative variables & their descriptions (cell)
    % predictorVars:     Quantitative predictors & their descriptions (cell)
    % X:                 All selected quantitative data (array)
    % Xpred:             Quantitative predictor data
    % Y:                 Crime rate data (array)
    % D:                 Table of candidate predictors for regression models (table)

% Output Variables
    % r:                Pearson correlation of untransformed variables (array)
    % p:                Correlation p of untransformed variables (array)
    % r_log:            Correlation of log variables (array)
    % p_log:            Correlation p of log variables (array)
    % models:           Cell array containing one candidate model (cell)
    % full_model:       Full linear model (LinearModel)

% Supplemental variables
    % kings:            Indices of Kings, NY (logical array)
    % predictorLabels:  Labels for predictor variables (cell array)
    