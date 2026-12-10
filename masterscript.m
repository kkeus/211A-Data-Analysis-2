%% 211A Data Analysis 2 - Master Script
% kkeus

%% Data Set Up

% import csv of crime data
T = readtable("cdi_data-2.csv"); 

% CHANGE VARIABLE NAME TO MATCH ASSIGNMENT
%T.crm1000 = T.crimes./T.pop*1000;
%T.density = T.pop./T.area;           % people per square mile
%T.docs1000 = T.docs./T.pop*1000;     % active physicians per 1,000 population
%T.beds1000 = T.beds./T.pop*1000;     % hospital beds per 1,000 population

%% Table 1

%% Table 1

% vars selects variables of interest/ attaches them to full variable name
vars = {'crm1000', 'Number of crimes per 1,000 population'; 'area', 'Land area (square miles)'; ...
    'pop', 'Total population'; 'density', 'Population density (per square mile)'; ...
    'pop18', 'Percent of population aged 18-34'; 'pop65', 'Percent of population aged 65+'; ...
    'docs1000', 'Number of active physicians per 1,000 population'; ...
    'beds1000', 'Number of hospital beds per 1,000 population'; 'hsgrad', 'Percent high school graduates'; ...
    'bagrad', 'Percent bachelor''s degrees'; 'poverty', 'Percent below poverty level'; ...
    'unemp', 'Percent unemployment'; 'pcincome', 'Per capita income ($)'; ...
    'totalinc', 'Total personal income ($ millions)'};


% X takes all rows from T and indexes just the columns of interest in vars
X = T{:, vars(:, 1)'}; % selected data
Table1 = table(vars(:, 2), sum(~isnan(X))', mean(X)', std(X)', min(X)', ...
    max(X)', skewness(X, 0)', ...
    'VariableNames', {'Variable', 'n', 'Mean', 'SD', 'Min', 'Max', 'Skew'});
counties_per_region = accumarray(T.region, 1)';   % 1 Northeast, 2 North Central, 3 South, 4 West

disp(Table1)
disp(counties_per_region)

writetable(Table1, "Table 1: Summary Statistics.xlsx")