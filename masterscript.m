%% 211A Data Analysis 2 - Master Script
% karina, sam, and natella

%% Initialization:

% prepare workspace
clearvars; close all; clc

% visuals:
blue = [39 116 174]/255;
grey = [0.35 0.35 0.35];

axStyle = {'Box', 'off', 'TickDir', 'out', ...
    'FontName', 'Arial', 'FontSize', 10, ...
    'XColor', [0.2 0.2 0.2], 'YColor', [0.2 0.2 0.2], ...
    'LineWidth', 0.8};

%% Data Import & Set Up

% import csv of crime data
here = fileparts(mfilename('fullpath'));
if isempty(here), here = pwd; end
T = readtable(fullfile(here, 'cdi_data-2.csv'), 'TextType', 'string');

% derived variables
T.crm1000 = T.crimes./T.pop*1000;    % crimes per 1,000 population (CRM_1000)
T.density = T.pop./T.area;           % people per square mile
T.docs1000 = T.docs./T.pop*1000;     % active physicians per 1,000 population
T.beds1000 = T.beds./T.pop*1000;     % hospital beds per 1,000 population

% log-transformed predictors
T.logpop = log10(T.pop);            % log population
T.logdensity = log10(T.density);    % log density

% categorical region variable (Northeast = reference)
T.regionC = categorical(T.region, 1:4, ...
    {'Northeast', 'NorthCentral', 'South', 'West'});

% identify Kings County, NY
kings = T.cty == "Kings" & T.state == "NY";

% data validation
fprintf('Number of counties: %d\n', height(T));
fprintf('Missing values: %d\n', sum(sum(ismissing(T))));
fprintf('Kings County matches: %d\n', sum(kings));

% predictor names
predictorNames = [
    "Intercept"
    "Log Population"
    "Log Population Density"
    "Population Aged 18-34 (%)"
    "Hospital Beds per 1,000 Residents"
    "Population Below Poverty Level (%)"
    "Region: North Central"
    "Region: South"
    "Region: West"];

%% 1. Marginal Distributions

% vars selects variables of interest/ attaches them to full variable name
vars = {'crm1000', 'Number of crimes per 1,000 population'; 'area', 'Land area (square miles)'; ...
    'pop', 'Total population'; 'density', 'Population density (per square mile)'; ...
    'pop18', 'Percent of population aged 18-34'; 'pop65', 'Percent of population aged 65+'; ...
    'docs1000', 'Number of active physicians per 1,000 population'; ...
    'beds1000', 'Number of hospital beds per 1,000 population'; 'hsgrad', 'Percent high school graduates'; ...
    'bagrad', 'Percent bachelor''s degrees'; 'poverty', 'Percent below poverty level'; ...
    'unemp', 'Percent unemployment'; 'pcincome', 'Per capita income ($)'; ...
    'totalinc', 'Total personal income ($ millions)'};

% Extract quantitative variables of interest
X = T{:, vars(:, 1)'}; % selected data

% Calculate quartiles
quartiles = prctile(X, [25 50 75]);

%% Table 1: Summary Statistics

% Create output table
Table1 = table(vars(:, 2), sum(~isnan(X))', mean(X)', std(X)', min(X)', max(X)', ...
    quartiles(1,:)', quartiles(2,:)', quartiles(3,:)', skewness(X, 0)', ...
    'VariableNames', {'Variable', 'n', 'Mean', 'SD', 'Min', 'Max', 'Q1', ...
    'Median', 'Q3', 'Skew'});
disp(Table1)
%writetable(Table1, "Table 1A: Summary Statistics.xlsx")

% Summary Region Statistics
regionNames = ["Northeast"; "North Central"; "South"; "West"];
counties_per_region = accumarray(T.region, 1, [4 1])';   % 1 Northeast, 2 North Central, 3 South, 4 West

Table1_region = table(regionNames, counties_per_region', ...
    (100*counties_per_region/height(T))', ...
    'VariableNames', {'Region', 'n', 'Percent'});
disp(Table1_region)
%writetable(Table1_region, "Table 1B: Region Summary.xlsx")

%% Figure 1: Summary Histograms & Bar Chart

% create x axis labels
labels = {'Number of crimes per 1,000 population', 'Land area (square miles)', 'Total population (millions)', ...
    'Population density (per square mile)', 'Percent of population aged 18-34', ...
    'Percent of population aged 65+', {'Number of active physicians', 'per 1,000 population'}, ...
    {'Number of hospital beds', 'per 1,000 population'}, 'Percent high school graduates', ...
    'Percent bachelor''s degrees', 'Percent below poverty level', 'Percent unemployment', ...
    'Per capita income ($1,000s)', 'Total personal income ($ billions)'};
scale = containers.Map({'pop', 'pcincome', 'totalinc'}, {1e-6, 1e-3, 1e-3});   % to the units in the labels
decades = {[10 1000 100000], {'10', '1,000', '100,000'}};

logged = {'area', 'pop', 'density', 'totalinc'}; % selected log variables
logTicks = containers.Map(logged, ...
    {decades, {[0.1 1 10], {'0.1', '1', '10'}}, decades, {[1 10 100 1000], {'1', '10', '100', '1,000'}}});

% Create Figure 1:
numQuant = size(vars,1); % number of quantitative variables
f = figure('Color', 'w', 'Units', 'pixels', ...
    'Position', [40 40 1500 900]);
if exist('theme', 'file'), theme(f, 'light'); end

tl = tiledlayout(f, 3, 5, 'TileSpacing', 'compact', 'Padding', 'compact');

for k = 1:numQuant+1
    ax = nexttile(tl);
    if k <= numQuant % ID quant variables
        v = T.(vars{k, 1}); % extract variables
        if isKey(scale, vars{k, 1}), v = v*scale(vars{k, 1}); end
       
        if isKey(logTicks, vars{k, 1}) % plot log histograms
            edges = logspace(log10(min(v))-0.01, log10(max(v))+0.01, 31);
            histogram(ax, v, edges, 'FaceColor', blue, 'EdgeColor', 'w', 'FaceAlpha', 1);
            tk = logTicks(vars{k, 1});
            set(ax, 'XScale', 'log', 'XTick', tk{1}, 'XTickLabel', tk{2});
            xlim(ax, tk{1}([1 end]));
            xlabel(ax, {labels{k}, '(log scale)'});
        else % plot linear histograms
            histogram(ax, v, 30, 'FaceColor', blue, 'EdgeColor', 'w', 'FaceAlpha', 1);
            xlabel(ax, labels{k});
        end
    
    else % bar chart for region variable
        bar(ax, counties_per_region, 0.6, 'FaceColor', blue, 'EdgeColor', 'none');
        set(ax, 'XTick', 1:4, 'XTickLabel', {'NE', 'NC', 'S', 'W'});
        xlabel(ax, 'Geographic region');
    end
    
    % label y axis on first column
    if mod(k, 5) == 1, ylabel(ax, 'Counties'); end 
    set(ax, axStyle{:}); % apply axis style to all
end

%% 2. Pairwise Relationships


%% Table 2: Correlations with Crime Rate

% Select predictors of interest by excluding the response variable
isPredictor = ~strcmp(vars(:,1), 'crm1000'); % predictor indices
predictorVars = vars(isPredictor, :);

Xpred = T{:, predictorVars(:,1)'}; % X data for predictors
Y = T.crm1000; % CRM 1000 data

% Pearson correlation with untransformed predictors
[r, p] = corr(Xpred, Y);

% Identify predictors selected for log transformation
isLog = ismember(predictorVars(:,1), logged); % grab indices

% Preallocate log correlations
r_log = nan(size(r));
p_log = nan(size(p));

% Pearson correlation with log transformed variables
[r_log(isLog), p_log(isLog)] = corr(log10(Xpred(:,isLog)), Y);

% OUTPUT TABLE: Correlation
Table2 = table(predictorVars(:,2), r, p, r_log, p_log, ...
    'VariableNames', {'Variable', 'r', 'p', 'r (log)', 'p (log)'});
disp(Table2)
%writetable(Table2, "Table 2: Correlations with Crime Rate.xlsx")

% Sensitivity Analysis: Kings County, NY

% Correlation between density and crime rate w/o kings county
[r_density_without_Kings, p_density_without_Kings] = ...
    corr(T.density(~kings), Y(~kings));

% Correlation using log-transformed density w/o kings county
[rLog_density_without_Kings, pLog_density_without_Kings] = ...
    corr(log10(T.density(~kings)), Y(~kings));

% pearson correlations between quant variables
[r_all, p_all] = corr(X);

disp(r_density_without_Kings)
disp(rLog_density_without_Kings)


%% Figure 2: Pairwise Relationships with Crime Rate

% Select axis labels corresponding to predictors
predictorLabels = labels(isPredictor); 
numPred = size(predictorVars, 1);

% Calculate mean crime rate for each geographic region
mean_regionCrime = accumarray(T.region, Y, [4 1], @mean);

% Create figure
f = figure('Color', 'w', 'Units', 'pixels', 'Position', [40 40 1500 900]);
if exist('theme', 'file'), theme(f, 'light'); end
tl = tiledlayout(f, 3, 5, 'TileSpacing', 'compact', 'Padding', 'compact');

for k = 1:numPred+1
    ax = nexttile(tl);
    hold(ax, 'on');

    if k <= numPred

        % extract predictor
        varName = predictorVars{k,1};
        x = Xpred(:,k);

        % rescale units for visualization
        if isKey(scale, varName), x = x*scale(varName); end

        % plot individual counties
        scatter(ax, x, Y, 8, grey, 'filled', 'MarkerFaceAlpha', 0.6);

        % highlight King's County
        scatter(ax, x(kings), Y(kings), 20, blue, 'filled');

        if isLog(k)         
            % fit regression with log-transformed predictor
            b = polyfit(log10(x), Y, 1);
            g = linspace(min(log10(x)), max(log10(x)), 50);
            
            % plot fitted regression line
            plot(ax, 10.^g, polyval(b, g), '-', 'Color', blue, ...
                'LineWidth', 1.5);

            % format logarithmic x-axis
            tk = logTicks(varName);
            set(ax, 'XScale', 'log', 'XTick', tk{1}, 'XTickLabel', tk{2}, ...
                'XLim', tk{1}([1 end]));
            xlabel(ax, {predictorLabels{k}, '(log scale)'});
        else
            % fit regression with untransformed predictor
            b = polyfit(x, Y, 1);
            g = linspace(min(x), max(x), 50);

            % plot fitted regression line
            plot(ax, g, polyval(b, g), '-', 'Color', blue, 'LineWidth', 1.5);
            xlabel(ax, predictorLabels{k});
        end
    else
        % plot crime rate by geographic region
        swarmchart(ax, T.region, Y, 8, grey, 'filled', 'XJitterWidth', 0.5, ...
            'MarkerFaceAlpha', 0.6);

        % plot mean crime rate for each region
        for j = 1:4
            plot(ax, [j-0.3 j+0.3], ...
                [mean_regionCrime(j) mean_regionCrime(j)], ...
                'k-', 'LineWidth', 2); 
        end

        % format categorical axis
        set(ax, 'XTick', 1:4, 'XTickLabel', {'NE', 'NC', 'S', 'W'});
        xlim(ax, [0.4 4.6]);
        xlabel(ax, 'Geographic region');
    end

    % consistent y-axis limits across panels & label y axis
    ylim(ax, [0 300]);
    yticks(ax, 0:100:300);
    if mod(k, 5) == 1
        ylabel(ax, {'Number of crimes', 'per 1,000 population'});
    end

    % apply consistent axis formatting
    set(ax, axStyle{:});
    hold(ax, 'off')
end

%% 3. Candidate Regression Models

% Select variables for candidate regression models
modelVars = {'crm1000', 'logpop', 'logdensity', 'pop18', 'pop65', ...
    'docs1000', 'beds1000', 'hsgrad', 'bagrad', 'poverty', ...
    'unemp', 'pcincome', 'regionC'};

%% Table 3: Candidate Regression Models

% Create Data Table for Models
D = T(:, modelVars);

% confirm complete data for model comparisons
assert(~any(any(ismissing(D))), ...
    'Missing values in regression data');

% Create list of candidate models
modelForms = ...
    {'Poverty only', ...
        'crm1000 ~ poverty'; ...
    'Demographic', ...
        'crm1000 ~ logpop + logdensity + pop18 + pop65'; ...
    'Socioeconomic', ...
        'crm1000 ~ poverty + pcincome + unemp + hsgrad + bagrad'; ...
    'Health care', ...
        'crm1000 ~ docs1000 + beds1000'; ...
    'Region only', ...
        'crm1000 ~ regionC'; ...
    'All predictors', ...
        ['crm1000 ~ logpop + logdensity + pop18 + pop65 + docs1000 + beds1000 ' ...
        '+ hsgrad + bagrad + poverty + unemp + pcincome + regionC']};

numModels = size(modelForms, 1);

% preallocate cell to store models
models = cell(numModels,1); 

% preallocate summary table
Table3 = table('Size', [numModels 8], ...
    'VariableTypes', [{'string'} repmat({'double'}, 1, 7)], ...
    'VariableNames', {'Model', 'R2', 'adj_R2', 'F', 'df1', 'df2', 'p', 's_YX'});

% Fit candidate models and extract model statistics
for k = 1:numModels

    m = fitlm(D, modelForms{k, 2}); % fit model
    models{k} = m; % store model
    
    Table3(k, :) = {
        string(modelForms{k, 1}), ...
        m.Rsquared.Ordinary, ...
        m.Rsquared.Adjusted, ...
        m.ModelFitVsNullModel.Fstat, ...
        m.NumEstimatedCoefficients-1, ...
        m.DFE, ...
        m.ModelFitVsNullModel.Pvalue, ...
        m.RMSE};
end

disp(Table3)

% Store full models for subsequent analyses
full_model = models{end};

%writetable(Table3, "Table 3: Candidate Regression Models.xlsx")

%% Figure 3: Comparison of Candidate Regression Models

% Create Figure:
f = figure('Color', 'w', 'Units', 'pixels', 'Position', [40 40 800 500]);
if exist('theme', 'file'), theme(f, 'light'); end
ax = axes(f);

% plot adjusted r-squared for each candidate model
barh(ax, Table3.adj_R2, 0.6, ...
    'FaceColor', blue, 'EdgeColor', 'none');

% format axes
set(ax, 'YDir', 'reverse', ...
    'YTick', 1:height(Table3), ...
    'YTickLabel', Table3.Model, ...
    'XLim', [0 0.6], 'XTick', 0:0.1:0.6);
xlabel(ax, 'Adjusted R^2');

% ADDED: ANNOTATE BARS WITH ADJUSTED R2 VALUES
text(ax, Table3.adj_R2 + 0.01, ...
    (1:height(Table3))', ...
    compose('%.3f', Table3.adj_R2), ...
    'VerticalAlignment', 'middle', ...
    'FontName', 'Arial', 'FontSize', 10);

% apply consistent axis formatting
set(ax, axStyle{:});

%% 4. Reduced Regression Model

% stepwise selection starting with the full model
step_model = stepwiselm(D, modelForms{end, 2}, ... 
    'Lower', 'crm1000 ~ 1', ...
    'Upper', modelForms{end, 2}, ...
    'PEnter', 0.05, 'PRemove', 0.10, ...
    'Verbose', 0);
disp(step_model)

% fit selected reduced model
reduced_form = ['crm1000 ~ logpop + logdensity + pop18 ' ...
    '+ beds1000 + poverty + regionC'];

reduced = fitlm(D, reduced_form);
disp(reduced)

% confirm step model = reduced form
disp(step_model.Formula)
disp(reduced.Formula)

% confirm identical coefficient terms
assert(isequal(sort(string(step_model.CoefficientNames(:))), ...
    sort(string(reduced.CoefficientNames(:)))), ...
    'Stepwise terms differ from the specified reduced model.')

% confirm identical fitted values
assert(max(abs(step_model.Fitted - reduced.Fitted)) < 1e-6, ...
    'Stepwise and reduced fitted values differ.')

% partial F-test for predictors excluded from reduced model
df_dropped = reduced.DFE - full_model.DFE;
assert(df_dropped == 6 && full_model.NumObservations == reduced.NumObservations, ...
    'Check full and reduced model ranks and samples.') % check expected diff in df

MS_dropped = (reduced.SSE - full_model.SSE)/df_dropped;
MS_error = full_model.SSE/full_model.DFE;

F_dropped = MS_dropped/MS_error;
p_dropped = fcdf(F_dropped, df_dropped, full_model.DFE, 'upper');

% display partial F-test results
fprintf('\nPartial F-Test: Full vs. Reduced Model\n');
fprintf('F(%d, %d) = %.4f, p = %.4g\n', ...
    df_dropped, full_model.DFE, F_dropped, p_dropped);

%% Table 4: Reduced Model Coefficients

% calculate 95% confidence intervals
CI = coefCI(reduced);

% extract model coefficients and statistics
Table4_OLS = table(reduced.CoefficientNames', ...
    reduced.Coefficients.Estimate, ...
    reduced.Coefficients.SE, ...
    reduced.Coefficients.tStat, ...
    reduced.Coefficients.pValue, ...
    CI(:,1), CI(:,2), ...
    'VariableNames', {'Term', 'b', 'SE', 't', 'p', 'CI_low', 'CI_high'});
disp(Table4_OLS)

%writetable(Table4_OLS, "Table 4 OLS.xlsx")

% reduced model fit statistics
ReducedFit = table(...
    reduced.Rsquared.Ordinary, ...
    reduced.Rsquared.Adjusted, ...
    reduced.ModelFitVsNullModel.Fstat, ...
    reduced.NumEstimatedCoefficients-1, ...
    reduced.DFE, ...
    reduced.ModelFitVsNullModel.Pvalue, ...
    reduced.RMSE, ...
    'VariableNames', {'R2', 'adj_R2', 'F', 'df1', 'df2', 'p', 's_YX'});
disp(ReducedFit)

%% 5. Influential Observations

% sample size and number of estimated coefficients
n = reduced.NumObservations;
numCoef = reduced.NumEstimatedCoefficients;     % includes intercept 
numSlopes = numCoef - 1;                        % excludes intercept

% diagnostic thresholds
studres_cut = 3;
lev_cut     = 2*(numCoef)/n;
cooks_cut   = 4/n;
dffits_cut  = 2*sqrt(numCoef/n);
dfbetas_cut = 2/sqrt(n);

% extract diagnostic statistics
studRes = reduced.Residuals.Studentized;
leverage = reduced.Diagnostics.Leverage;
cooksD = reduced.Diagnostics.CooksDistance;
dffits = reduced.Diagnostics.Dffits;
dfbetas = reduced.Diagnostics.Dfbetas;

% maximum absolute DFBETAS across coefficients for each county
maxDfbetas = max(abs(dfbetas), [], 2);

%% Table 5: Influential Observations

% diagnostic statistics for each county
Table5 = table(T.cty, T.state, T.crm1000, ...
    studRes, leverage, cooksD, dffits, maxDfbetas, ...
    'VariableNames', {'County', 'State', 'Crimerate', 'StudRes', ...
    'Leverage', 'CooksD', 'DFFITS', 'MaxDFBETAS'});

% identify observations exceeding diagnostic thresholds
Table5.flagStudRes = abs(Table5.StudRes) > studres_cut;
Table5.flagLeverage = Table5.Leverage > lev_cut;
Table5.flagCooksD = Table5.CooksD > cooks_cut;
Table5.flagDFFITS = abs(Table5.DFFITS) > dffits_cut;
Table5.flagDFBETAS = Table5.MaxDFBETAS > dfbetas_cut;

% count the number of thresholds exceeded per county
Table5.nFlags = Table5.flagStudRes + Table5.flagLeverage + ...
    Table5.flagCooksD + Table5.flagDFFITS + Table5.flagDFBETAS;

% rank counties by cooks distance
Table5 = sortrows(Table5, 'CooksD', 'descend');

% format county labels
Table5.Label = replace(Table5.County, ...
    ["St._Loui", "Los_Ange", "Wyandott"], ...
    ["St. Louis", "Los Angeles", "Wyandotte"]) ...
    + ", " + Table5.State;

% display ten counties with highest Cook's distance
disp(Table5(1:10,:))

% number of counties exceeding each diagnostic threshold
flagCounts = sum(Table5{:, ...
    {'flagStudRes', 'flagLeverage', 'flagCooksD', ...
    'flagDFFITS', 'flagDFBETAS'}}, 1);

DiagnosticSummary = table( ...
    ["Studentized residual"; "Leverage"; "Cook's distance"; ...
    "DFFITS"; "DFBETAS"], ...
    flagCounts', 100*flagCounts'/n, ...
    'VariableNames', {'Diagnostic', 'nFlagged', 'Percent'});
disp(DiagnosticSummary)

% select ten counties with highest Cook's distance
top10 = Table5(1:10,:);

% format diagnostic statistics for reporting
Report5 = table(top10.Label, ...
    compose("%.1f", top10.Crimerate), ...
    compose("%.2f", top10.StudRes), ...
    compose("%.3f", top10.Leverage), ...
    compose("%.3f", top10.CooksD), ...
    compose("%.2f", top10.DFFITS), ...
    compose("%.2f", top10.MaxDFBETAS), ...
    compose("%d", top10.nFlags), ...
    'VariableNames', {'County', 'Crimes per 1,000', 'Studentized residual', ...
    'Leverage', 'Cook''s distance', 'DFFITS', 'Max abs DFBETAS', 'Cutoffs exceeded'});
disp(Report5)

%writetable(Report5, fullfile(here, 'Table5.xlsx'));

%% Figure 4: Influential Observations

% create figure
f = figure('Color', 'w', 'Units', 'pixels', 'Position', [40 40 800 500]);
if exist('theme', 'file'), theme(f, 'light'); end
ax = axes(f);
hold(ax, 'on');

% scale marker area according to cooks distance
sz = 10 + 400*Table5.CooksD/max(Table5.CooksD);

% plot all counties
scatter(ax, Table5.Leverage, Table5.StudRes, ...
    sz, grey, 'filled', 'MarkerFaceAlpha', 0.5);

% highlight three counties with highest cook
top = 1:3;
scatter(ax, Table5.Leverage(top), Table5.StudRes(top), ...
    sz(top), blue, 'filled');

% diagnostic thresholds
yline(ax, [-studres_cut studres_cut], '--', 'Color', grey);
xline(ax, lev_cut, '--', 'Color', grey);

% label most influential counties
text(ax, Table5.Leverage(top) + 0.006, ...
    Table5.StudRes(top), Table5.Label(top), ...
    'FontName', 'Arial', 'FontSize', 9);

% format axes
xlabel(ax, 'Leverage');
ylabel(ax, 'Studentized residual');

xlim(ax, [0 0.2]);
ylim(ax, [-5 14]);

set(ax, axStyle{:});
hold(ax, 'off')

%exportgraphics(f, fullfile(here, 'Figure4.png'), 'Resolution', 300);


%% 6. Linearity & Additivity

% Additional interaction and quadratic terms
extraTerms = {
    'poverty x region',         [reduced_form ' + poverty:regionC']; ...
    'poverty x log density',    [reduced_form ' + poverty:logdensity']; ...
    'poverty squared',          [reduced_form ' + poverty^2']; ...
    'aged 18-34 squared',       [reduced_form ' + pop18^2']};

% fit reduced model excluding Kings county
reduced_k = fitlm(D(~kings, :), reduced_form);

expectedDF = [3 1 1 1];
numExtra = size(extraTerms, 1);

% preallocate summary table
Table6 = table('Size', [numExtra 6], ...
    'VariableTypes', [{'string'} repmat({'double'}, 1, 5)], ...
    'VariableNames', {'Added_term', 'df', 'F', 'p', ...
    'F_without_Kings', 'p_without_Kings'});

% fit expanded models and conduct partial F tests
for k = 1:numExtra

    % fit expanded models
    m = fitlm(D, extraTerms{k, 2});
    mk = fitlm(D(~kings, :), extraTerms{k, 2});

    % degrees of freedom for added terms
    df = reduced.DFE-m.DFE;
    df_k = reduced_k.DFE - mk.DFE;

    % partial F test with all counties
    F = ((reduced.SSE - m.SSE)/df)/(m.SSE/m.DFE);
    p_extra = fcdf(F, df, m.DFE, 'upper');

    % partial f test without kings county
    Fk = ((reduced_k.SSE - mk.SSE)/df_k)/(mk.SSE/mk.DFE);
    pk_extra = fcdf(Fk, df_k, mk.DFE, 'upper');
    
    % confirm equal numerator df
    assert(df == expectedDF(k) && df_k == expectedDF(k), ...
        'Unexpected degrees of freedom for %s', extraTerms{k,1});

    % store results
    Table6(k, :) = { ...
        string(extraTerms{k, 1}), ...
        df, F, p_extra, Fk, pk_extra};
end
disp(Table6)

%writetable(Table6, fullfile(here, "Table6.xlsx"))

%% 7. Multicollinearity

% create indicator variables for geographic region
R = dummyvar(D.regionC);       % one 0/1 column per region


% exclude Northeast (refernce) 
region = array2table(R(:, 2:4), ...
    'VariableNames', {'NorthCentral', 'South', 'West'});

% predictors in full regression model
Xfull = [D(:, {'logpop', 'logdensity', 'pop18', ...
    'pop65', 'docs1000', 'beds1000', 'hsgrad', 'bagrad', ...
    'poverty', 'unemp', 'pcincome'}), region];

% predictors in reduced regression model
Xred  = [D(:, {'logpop', 'logdensity', 'pop18', ...
    'beds1000', 'poverty'}), region];

% calculate predictor correlation matrices
corrFull = corrcoef(Xfull{:,:});
corrRed  = corrcoef(Xred{:,:});

% calculate variance inflation factors
vifFull = diag(corrFull \ eye(width(Xfull)));
vifRed  = diag(corrRed \ eye(width(Xred)));

%% Table 8: Variance inflation factors

% create summary table for full and reduced models
Table8 = table(Xfull.Properties.VariableNames', ...
    vifFull, NaN(size(vifFull)), ...
    'VariableNames', {'Predictor', 'VIF_full', 'VIF_reduced'});

% ID predictors retained in reduced model
[~, rows] = ismember(Xred.Properties.VariableNames, Table8.Predictor);

% populate vif values for retained predictors
Table8.VIF_reduced(rows) = vifRed;
disp(Table8)

%writetable(Table8, fullfile(here, 'Table8.xlsx'));

% summarize multicollinearity across models
VIFsummary = table( ...
    ["Full"; "Reduced"], ...
    [max(vifFull); max(vifRed)], ...
    [mean(vifFull); mean(vifRed)], ...
    [sum(vifFull > 5); sum(vifRed > 5)], ...
    [sum(vifFull > 10); sum(vifRed > 10)], ...
    'VariableNames', {'Model', 'MaxVIF', 'MeanVIF', ...
    'nAbove5', 'nAbove10'});
disp(VIFsummary)

%% 8. Sensitivity Analysis

% identify largest cook d counties (3)
[~, cookOrder] = sort(cooksD, 'descend');

% logical index in original data order
top3 = false(height(D), 1);
top3(cookOrder(1:3)) = true;

% display selected counties
disp(T(top3, {'cty', 'state'}))


% top3 = reduced.Diagnostics.CooksDistance > 0.05;
% T(top3, {'cty', 'state'})      % Kings, St. Louis, Hidalgo
% check same value:
isequal(top3, cooksD > 0.05)

% reduced model excluding kings from section 6
reduced_noKings = reduced_k;

% reduced model excluding top 3 counties
reduced_noTop3 = fitlm(D(~top3,:), reduced_form);

%% Table 7: Sensitivity Analysis

% models without and without influential observations
sensitivityModels = {reduced; reduced_noKings; reduced_noTop3};
sensitivityIdx = {true(height(D),1); ~kings; ~top3};

% reduced model design matrix
Xbase = [ones(height(D),1), Xred{:,:}];

% preallocate results
numSensitivity = numel(sensitivityModels);
CI_sensitivity = cell(numSensitivity,1);
covHC3_sensitivity = cell(numSensitivity,1);

% calculate HC3 confidence intervals for each model
for k = 1:numSensitivity

    % select model and observations
    mdl = sensitivityModels{k};
    idx = sensitivityIdx{k};

    % construct design matrix
    Xsens = Xbase(idx,:);

    % extract coefficients, residuals, and leverage
    bSens = mdl.Coefficients.Estimate;
    eSens = mdl.Residuals.Raw;
    hSens = mdl.Diagnostics.Leverage;

    % verify coefficient ordering
    assert(isequal(mdl.CoefficientNames, ...
        reduced.CoefficientNames), ...
        'Sensitivity model coefficient order differs')
    % verify design matrix
    assert(max(abs(Xsens*bSens - mdl.Fitted)) < 1e-6, ...
        'Sensitivity model fitted values do not match')
    % verify full rank and valid leverage
    assert(rank(Xsens) == size(Xsens,2) && all(hSens < 1), ...
        'Check sensitivity model rank and leverage')

    % HC3 residual adjustment
    omegaSens = (eSens./(1-hSens)).^2;

    % calculate HC3 covariance matrix
    [Qsens, Rsens] = qr(Xsens,0);

    Asens = Rsens \ ...
        (Qsens' .* sqrt(omegaSens)');

    covSens = Asens*Asens';

    % robust standard errors
    seSens = sqrt(diag(covSens));

    % calculate 95% confidence intervals
    tcritSens = tinv(0.975, mdl.DFE);

    CI_sensitivity{k} = [ ...
        bSens - tcritSens*seSens, ...
        bSens + tcritSens*seSens];

    % store robust covariance matrix
    covHC3_sensitivity{k} = covSens;

end

% extract HC3 confidence intervals
CI_all = CI_sensitivity{1};
CI_noKings = CI_sensitivity{2};
CI_noTop3 = CI_sensitivity{3};

% compare coefficient estimates and confidence intervals
Table7 = table(reduced.CoefficientNames', ...
    reduced.Coefficients.Estimate, CI_all, ...
    reduced_noKings.Coefficients.Estimate, CI_noKings, ...
    reduced_noTop3.Coefficients.Estimate, CI_noTop3, ...
    'VariableNames', {'Term', ...
    'b_all', 'CI_all', ...
    'b_noKings', 'CI_noKings', ...
    'b_noTop3', 'CI_noTop3'});
disp(Table7)

%writetable(Table7, fullfile(here, 'Table7.xlsx'));

% format coefficient estimates and 95% CIs for reporting
Report7 = table(string(predictorNames), ...
    compose("%.2f [%.2f, %.2f]", ...
    Table7.b_all, CI_all(:,1), CI_all(:,2)), ...
    compose("%.2f [%.2f, %.2f]", ...
    Table7.b_noKings, CI_noKings(:,1), CI_noKings(:,2)), ...
    compose("%.2f [%.2f, %.2f]", ...
    Table7.b_noTop3, CI_noTop3(:,1), CI_noTop3(:,2)), ...
    'VariableNames', {'Term', 'All counties', ...
    'Without Kings', 'Without top 3'});
disp(Report7)

%writetable(Report7, fullfile(here, 'Table7_formatted.xlsx'));

% examine influence on individual regression coefficients
DFBETAS_top3 = array2table(dfbetas(top3,:), ...
    'VariableNames', reduced.CoefficientNames, ...
    'RowNames', cellstr(T.cty(top3) + ", " + T.state(top3)));

disp(DFBETAS_top3)

sensitivityFit = table( ...
    ["All counties"; "Without Kings"; "Without top 3"], ...
    cellfun(@(m) m.NumObservations, sensitivityModels), ...
    cellfun(@(m) m.Rsquared.Ordinary, sensitivityModels), ...
    cellfun(@(m) m.Rsquared.Adjusted, sensitivityModels), ...
    cellfun(@(m) m.RMSE, sensitivityModels), ...
    'VariableNames', {'Model', 'n', 'R2', 'adj_R2', 's_YX'});
disp(sensitivityFit)

%% 9. Residual Diagnostics

% confirm Kings County index
assert(nnz(kings) == 1, 'Kings County not uniquely identified');

% select models for comparison
diagnosticModels = {reduced, reduced_noKings};
numDiagnosticModels = numel(diagnosticModels);

% column titles
modelTitles = {
    sprintf('All counties (n = %d)', reduced.NumObservations), ...
    sprintf('Excluding Kings County (n = %d)', reduced_noKings.NumObservations)};

%% Figure 5: Residual Diagnostics

% create figure
f = figure('Color', 'w', 'Units', 'pixels', ...
    'Position', [40 40 1100 850]);
if exist('theme', 'file'), theme(f, 'light'); end

tl = tiledlayout(f, 2, 2, ...
    'TileSpacing', 'compact', 'Padding', 'compact');

% preallocate axes handles
axResidual = gobjects(numDiagnosticModels, 1);
axQQ = gobjects(numDiagnosticModels, 1);

% panel labels
panelLabels = {'A', 'B', 'C', 'D'};

for k = 1:numDiagnosticModels

    % extract model and residuals
    mdl = diagnosticModels{k};
    fitted = mdl.Fitted;
    rawRes = mdl.Residuals.Raw;
    studentRes = mdl.Residuals.Studentized;

    % Residuals versus fitted values (top row)
    ax = nexttile(tl, k);
    axResidual(k) = ax;
    hold(ax, 'on');

    % plot residuals
    scatter(ax, fitted, rawRes, 12, grey, ...
        'filled', 'MarkerFaceAlpha', 0.6);

    % horizontal reference line
    yline(ax, 0, '-', 'Color', blue, 'LineWidth', 1.5);

    % highlight Kings County in model with all counties
    if k == 1
        scatter(ax, fitted(kings), rawRes(kings), ...
            30, blue, 'filled');

        text(ax, fitted(kings) + 3, rawRes(kings), ...
            'Kings, NY', 'FontName', 'Arial', 'FontSize', 9);
    end

    % format axes
    title(ax, modelTitles{k}, 'FontWeight', 'bold', ...
        'FontName', 'Arial', 'FontSize', 12);
    xlabel(ax, 'Fitted crimes per 1,000 population');
    ylabel(ax, 'Residual');
    set(ax, axStyle{:});

    % panel label
    text(ax, 0.02, 0.97, panelLabels{k}, ...
        'Units', 'normalized', ...
        'FontWeight', 'bold', ...
        'VerticalAlignment', 'top');

    hold(ax, 'off');

    % Normal Q-Q plots (bottom row)

    ax = nexttile(tl, k+2);
    axQQ(k) = ax;

    % plot studentized residuals against normal quantiles
    h = qqplot(ax, studentRes);

    % format data points
    set(h(1), 'Marker', '.', ...
        'MarkerSize', 10, 'MarkerEdgeColor', grey);

    % format reference lines
    set(h(2:3), 'Color', blue, 'LineWidth', 1.5);

    % highlight Kings County in model with all counties
    if k == 1
        hold(ax, 'on');

        [~, resOrder] = sort(studentRes);
        kingsRank = find(resOrder == find(kings));

        scatter(ax, h(1).XData(kingsRank), ...
            h(1).YData(kingsRank), ...
            30, blue, 'filled');

        text(ax, h(1).XData(kingsRank), h(1).YData(kingsRank), ...
            '   Kings, NY', 'FontName', 'Arial', 'FontSize', 9, ...
            'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle');

        hold(ax, 'off');
    end

    % format axes
    title(ax, '');
    xlabel(ax, 'Standard normal quantile');
    ylabel(ax, 'Studentized residual');
    set(ax, axStyle{:});

    % panel label
    text(ax, 0.02, 0.97, panelLabels{k+2}, ...
        'Units', 'normalized', ...
        'FontWeight', 'bold', ...
        'VerticalAlignment', 'top');

end

% standardize horizontal axes within each row
linkaxes(axResidual, 'x');
linkaxes(axQQ, 'x');

% standardize vertical axes (maybe)
% linkaxes(axResidual, 'xy');
% linkaxes(axQQ, 'xy');

% export figure
%exportgraphics(f, fullfile(here, 'Figure5.png'), ...
%    'Resolution', 300);


% Figure 5. Residual diagnostics for the reduced multiple linear regression
% model using all counties (A, C) and excluding Kings County, NY (B, D).
% Raw residuals are plotted against fitted crime rates (A, B), and normal Q
% –Q plots display studentized residuals (C, D). Kings County is
% highlighted in blue. Vertical axis scales differ between models.

% Residual plots suggested heteroscedasticity, while normal Q–Q plots
% revealed substantial departures from normality in the upper tail (Figure
% 5). Kings County exhibited an exceptionally large positive studentized
% residual (12.5). Although excluding Kings County reduced the severity of
% departures from normality, heteroscedasticity and upper-tail departures
% persisted.

%% Section 10. Robust statistics inference (HC3)

% construct reduced model design matrix
X = [ones(height(D),1), Xred{:,:}];

% verify coefficient ordering
designTerms = ["(Intercept)", string(Xred.Properties.VariableNames)];
designTerms = replace(designTerms, ...
    ["NorthCentral", "South", "West"], ...
    ["regionC_NorthCentral", "regionC_South", "regionC_West"]);
assert(isequal(designTerms(:), ...
    string(reduced.CoefficientNames(:))), ...
    'Design matrix and coefficient ordering do not match')

% extract residuals and leverage from reduced model
e = reduced.Residuals.Raw;
h = reduced.Diagnostics.Leverage;

% verify fitted values
assert(max(abs(X*reduced.Coefficients.Estimate - reduced.Fitted)) < 1e-6, ...
    'Design matrix does not reproduce fitted values.')

% HC3 residual variance adjustment
omega = (e./(1-h)).^2;
assert(all(h < 1) && rank(X) == size(X,2), 'Check leverage and rank.') % confirm full rank/valid leverage

%QR decomp
[Qhc, Rhc] = qr(X,0);
assert(max(abs(sum(Qhc.^2,2)-h)) < 1e-8, 'Leverage mismatch') % verify leverage

% calc HC3 covariance matrix
A = Rhc \ (Qhc' .* sqrt(omega)');
covHC3 = A*A';

% robust standard errors
seHC3 = sqrt(diag(covHC3));

% extract coefficient estimates
b = reduced.Coefficients.Estimate;

% robust tstats
tHC3 = b./seHC3;

% robust p values two sided
df = reduced.DFE;
pHC3 = 2*tcdf(-abs(tHC3), df);

% robust 95% confidence intervals
tcrit = tinv(0.975, df);
CI_HC3 = [b-tcrit*seHC3, b+tcrit*seHC3];

% verify consistency between Table 4 and Table 7
assert(max(abs(CI_HC3 - CI_all), [], 'all') < 1e-8, ...
    'HC3 confidence intervals differ between Tables 4 and 7');
%% Table 9: Conventional vs. Robust Inference

Table9 = table( ...
    reduced.CoefficientNames', ...
    b, ...
    reduced.Coefficients.SE, ...
    seHC3, ...
    reduced.Coefficients.pValue, ...
    pHC3, ...
    coefCI(reduced), ...
    CI_HC3, ...
    'VariableNames', {'Term', 'b', ...
    'SE_OLS', 'SE_HC3', ...
    'p_OLS', 'p_HC3', ...
    'CI_OLS', 'CI_HC3'});

% prct change in standard errors
Table9.SE_pctChange = ...
    100*(Table9.SE_HC3./Table9.SE_OLS - 1);

% identify changes in statistical significance
Table9.sig_OLS = Table9.p_OLS < 0.05;
Table9.sig_HC3 = Table9.p_HC3 < 0.05;
Table9.sigChanged = Table9.sig_OLS ~= Table9.sig_HC3;
disp(Table9)
disp(Table9(Table9.sigChanged,:)) % display coefficients with changed significance

%writetable(Table9, fullfile(here, 'Table9.xlsx'));

% verify design matrix reproduces fitted values
assert(max(abs(X*b - reduced.Fitted)) < 1e-6, ...
    'Design matrix does not reproduce fitted values');


%% Revised Table 4: Reduced Model with HC3 Inference

%store numeric results
Table4_HC3 = table( ...
    reduced.CoefficientNames', ...
    b, seHC3, tHC3, pHC3, ...
    CI_HC3(:,1), CI_HC3(:,2), ...
    'VariableNames', {'Term', 'b', 'SE_HC3', 't_HC3', 'p_HC3', ...
    'CI_low', 'CI_high'});

% format coef est, test stats, p; combine CI limits
bFormatted = compose('%.3f', b);
seFormatted = compose('%.3f', seHC3);
tFormatted = compose('%.2f', tHC3);

pFormatted = compose('%.4f', pHC3);
pFormatted(pHC3 < 0.001) = {'<0.001'};

ciFormatted = compose('[%.3f, %.3f]', ...
    CI_HC3(:,1), CI_HC3(:,2));

% produce report table
Report4 = table( ...
    predictorNames, bFormatted, seFormatted, ...
    tFormatted, pFormatted, ciFormatted, ...
    'VariableNames', {'Predictor', 'Estimate', 'Robust SE', ...
    't-stat', 'p-value', '95% CI'});
disp(Report4)

%writetable(Report4, "Table 4.xlsx");

% Following evidence of heteroscedasticity in the residual diagnostics,
% heteroscedasticity-consistent standard errors (HC3) were calculated for
% the reduced regression model. Robust standard errors, hypothesis tests,
% and 95% confidence intervals were compared with conventional ordinary
% least squares estimates to assess the sensitivity of statistical
% inference to unequal residual variance.

%HC3 adjustment substantially increased the estimated standard errors for
%poverty (147.6%), log population density (99.5%), hospital beds per 1,000
%residents (60.7%), and the Southern region (46.9%). The largest change in
%statistical evidence occurred for log population density (p < 0.001 to p =
%0.0313). Nevertheless, all retained coefficients remained statistically
%significant at the 0.05 level (Table 4).

%Although heteroscedasticity affected the estimated precision of several
%regression coefficients, the statistical significance of the retained
%predictors was preserved under HC3 robust inference. These findings
%support the stability of the coefficient-level conclusions with respect to
%unequal residual variance.

%% HC3 Robust Joint Wald Test (dropped predictors)

% construct full model design matrix
X_full = [ones(height(D),1), Xfull{:,:}];

%match design matrix cols to coef names
designTermsFull = ["(Intercept)", ...
    string(Xfull.Properties.VariableNames)];
designTermsFull = replace(designTermsFull, ...
    ["NorthCentral", "South", "West"], ...
    ["regionC_NorthCentral", "regionC_South", "regionC_West"]);

% reorder matrix to match full model coef
[matched, colOrder] = ismember( ...
    string(full_model.CoefficientNames), designTermsFull);
assert(all(matched) && numel(unique(colOrder)) == size(X_full,2), ...
    'Full model deesign matrix and coefficient names do not match')

X_full = X_full(:,colOrder);

% extract coefficients, residuals, and leverage
bFull = full_model.Coefficients.Estimate;
eFull = full_model.Residuals.Raw;
hFull = full_model.Diagnostics.Leverage;

% verify full model design matrix
assert(max(abs(X_full*bFull - full_model.Fitted)) < 1e-6, ...
    'Full model fitted values do not match')

% HC3 residual adjustment
omegaFull = (eFull./(1-hFull)).^2;

% calculate HC3 covariance matrix using QR decomposition
[Qfull, Rfull] = qr(X_full,0);
AFull = Rfull \ (Qfull' .* sqrt(omegaFull)');

covHC3Full = AFull*AFull';

% identify coefficients excluded from reduced model
fullTerms = string(full_model.CoefficientNames);
reducedTerms = string(reduced.CoefficientNames);

droppedIdx = ~ismember(fullTerms, reducedTerms);
droppedTerms = fullTerms(droppedIdx);
q = sum(droppedIdx);
assert(q == df_dropped && q == 6, ...
    'Unexpected number of dropped perdictors');

disp('Dropped predictors:')
disp(droppedTerms')

% make restriction matrix
Rm = eye(length(bFull));
Rm = Rm(droppedIdx,:);

%restricted coef and cov
Rb = Rm*bFull;
RcovR = Rm*covHC3Full*Rm';

% robust wald statistic, F, and p
W_dropped = Rb'*(RcovR\Rb); % wald stat
F_dropped_HC3 = W_dropped/q;
df_error = full_model.DFE;
p_dropped_HC3 = fcdf(F_dropped_HC3, q, df_error, 'upper');

%disp results
fprintf('\nHC3 Robust Joint Wald Test:\n')
fprintf('Wald statistic = %.4f\n', W_dropped)
fprintf('F(%d, %d) = %.4f, p = %.4f\n', ...
    q, df_error, F_dropped_HC3, p_dropped_HC3)

% comparison table
testName = [
    "Conventional Partial F-Test"
    "HC3 Robust Wald F-Test"];

testComparison = table( ...
    testName, ...
    [df_dropped; q], ...
    [full_model.DFE; df_error], ...
    [F_dropped; F_dropped_HC3], ...
    [p_dropped; p_dropped_HC3], ...
    [p_dropped; p_dropped_HC3] < 0.05, ...
    'VariableNames', {'Test', 'DF1', 'DF2', ...
    'F', 'p-value', 'Significant'});
disp(testComparison)

% A partial F-test was conducted to assess the joint contribution of the
% six predictors excluded during stepwise selection. Given evidence of
% heteroscedasticity, an HC3 robust Wald test was additionally conducted as
% a sensitivity analysis.

% The six excluded predictors did not jointly provide a statistically
% significant improvement in model fit (partial F(6, 425) = 0.523, p =
% 0.7912). This conclusion was unchanged following HC3 adjustment (Wald
% F(6, 425) = 0.619, p = 0.7152). The reduced model was retained for
% parsimony.

%% HC3 robust joint wald test for geographic region

% ID regional coef in reduced model
regionIdx = startsWith(reducedTerms, "regionC_");
regionTerms = reducedTerms(regionIdx);

q_region = sum(regionIdx); % num of restrictions

% verify 3 regional coefficients
assert(q_region == 3, ...
    'Unexpected number of regional coefficients')
disp('Regional predictors:')
disp(regionTerms')

% region restriction matrix
Rm_Region = eye(length(b));
Rm_Region = Rm_Region(regionIdx,:);

% calc region restricted coef and cov, wald, f, and p
Rb_region = Rm_Region*b;
RcovR_region = Rm_Region*covHC3*Rm_Region';

W_region = Rb_region'*(RcovR_region\Rb_region); % wald stat
F_region_HC3 = W_region/q_region; % f stat
df_region = reduced.DFE;
p_region_HC3 = fcdf(F_region_HC3, q_region, df_region, 'upper');

%disp results
fprintf('\nHC3 Robust Joint Wald Test for Region:\n')
fprintf('Wald statistic = %.4f\n', W_region)
fprintf('F(%d, %d) = %.4f, p = %.4g\n', ...
    q_region, df_region, F_region_HC3, p_region_HC3)

%% Compare Conventional and HC3 Regional Tests

% conventional joint f test
[p_region, F_region] = coefTest(reduced, Rm_Region);

% compare conventional vs. robust
testName = [
    "Conventional Joint F-Test"
    "HC3 Robust Wald F-Test"];

regionTestComparison = table( ...
    testName, ...
    [q_region; q_region], ...
    [df_region; df_region], ...
    [F_region; F_region_HC3], ...
    [p_region; p_region_HC3], ...
    [p_region; p_region_HC3] < 0.05, ...
    'VariableNames', {'Test', 'DF1', 'DF2', ...
    'F', 'p-value', 'Significant'});
disp(regionTestComparison)

% outcome showed that region is significantly associated with crime rate
% after controlling for other retained predictors. the three regions also
% have higher adjusted crime rate than northeast. significance of region is
% generally robust to heteroscedasticity. retaining region is justified in
% full mdl

% Geographic region was jointly associated with crime rate after adjustment
% for the other retained predictors (HC3 robust Wald F(3, 431) = 24.72, p <
% 0.001). Relative to the Northeast, adjusted crime rates were higher by
% 8.55, 23.20, and 21.50 crimes per 1,000 residents in the North Central,
% South, and West regions, respectively (Table 4).

%% HC3 robust tests for linearity and additivity

% extract regional indicator variables
regionDummy = Xred{:, {'NorthCentral', 'South', 'West'}};

% additional predictors
extraX = {
    D.poverty .* regionDummy
    D.poverty .* D.logdensity
    D.poverty.^2
    D.pop18.^2};

% observations with and without kings
obs = {true(height(D),1), ~kings};

% preallocate results
F_extra_HC3 = zeros(numExtra,2);
p_extra_HC3 = zeros(numExtra,2);
df_extra_HC3 = zeros(numExtra,2);

% fit expanded models and do wald tests
for k = 1:numExtra

    %append additional predictors
    Xexpanded = [Xbase, extraX{k}];

    % number of additional coef
    q_extra = size(extraX{k}, 2);
    assert(q_extra == expectedDF(k), ...
        'Unexpected number of additional coefficients')

    for j = 1:2

        % select obs
        idx = obs{j};

        Xextra = Xexpanded(idx,:);
        Yextra = D.crm1000(idx);
        [nExtra, pExtra] = size(Xextra);
        dfExtra = nExtra - pExtra;

        assert(rank(Xextra) == pExtra, ...
            'Expanded design matrix is rank deficient')

        % estimate coef using QR decomp
        [Qextra, Rextra] = qr(Xextra,0);
        bExtra = Rextra \ (Qextra'*Yextra);

        % calculate residuals and leverage
        eExtra = Yextra - Xextra*bExtra;
        hExtra = sum(Qextra.^2,2);

        % HC3 residual adjustment
        omegaExtra = (eExtra./(1-hExtra)).^2;

        % calculate HC3 covariance matrix
        AExtra = Rextra \ ...
            (Qextra' .* sqrt(omegaExtra)');

        covHC3Extra = AExtra*AExtra';

        % select additional coefficients
        addedIdx = (pExtra-q_extra+1):pExtra;

        bAdded = bExtra(addedIdx);
        covAdded = covHC3Extra(addedIdx,addedIdx);

        % calculate robust Wald statistic
        W_extra = bAdded'*(covAdded\bAdded);

        % approximate F-statistic and p-value
        F_extra_HC3(k,j) = W_extra/q_extra;

        p_extra_HC3(k,j) = fcdf( ...
            F_extra_HC3(k,j), q_extra, dfExtra, 'upper');

        % store residual degrees of freedom
        df_extra_HC3(k,j) = dfExtra;

    end
end

%% compare conventional and hc3 linearity tests

linearityComparison = table ( ...
    Table6.Added_term, ...
    Table6.df, ...
    Table6.p, ...
    p_extra_HC3(:,1), ...
    Table6.p_without_Kings, ...
    p_extra_HC3(:,2), ...
    'VariableNames', {'Added_term', 'df', 'p_OLS', 'p_HC3', ...
    'p_OLS_noKings', 'p_HC3_noKings'});

% ID changes to significance
alpha = 0.05;

linearityComparison.sigChanged = ...
    (linearityComparison.p_OLS < alpha) ~= ...
    (linearityComparison.p_HC3 < alpha);

linearityComparison.sigChanged_noKings = ...
    (linearityComparison.p_OLS_noKings < alpha) ~= ...
    (linearityComparison.p_HC3_noKings < alpha);

disp(linearityComparison)

%% Revised Table 6: HC3 linearity and additivity tests
Table6_HC3 = table( ...
    Table6.Added_term, ...
    Table6.df, ...
    F_extra_HC3(:,1), ...
    p_extra_HC3(:,1), ...
    F_extra_HC3(:,2), ...
    p_extra_HC3(:,2), ...
    'VariableNames', {'Added_term', 'df', ...
    'F_HC3', 'p_HC3', ...
    'F_HC3_noKings', 'p_HC3_noKings'});
disp(Table6_HC3)

%% 11. Investigation of Nonlinearity in Poverty

% mean-center poverty
povertyMean = mean(D.poverty);

% ID poverty column in design matrix
povertyCol = find(strcmp(Xred.Properties.VariableNames, 'poverty')) + 1;
assert(isscalar(povertyCol), 'Poverty column not uniquely identified')

% construct centered linear design matrix
Xlin = Xbase;
Xlin(:,povertyCol) = D.poverty - povertyMean;

% quadratic design matrix
Xquad = [Xlin, Xlin(:, povertyCol).^2];

% sanity check... compare correlations before/after centering
r_uncentered = corr(D.poverty, D.poverty.^2);
r_centered = corr(Xlin(:, povertyCol), Xquad(:, end));
disp([r_uncentered, r_centered]) % 0.9251 vs. 0.6024

% define model design matrix
povertyDesigns = {Xlin, Xquad};

povertySamples = [
    "All counties"
    "Without Kings, NY"
    "Without top three"];
povertyForms = [
    "Linear"
    "Quandratic"];

% preallocate
povertyStats = zeros(6,5);
curveStats = zeros(3,6);
povertyCoefficients = cell(3,1);

% poverty values for adjusted regression curves
povertyGrid = linspace(min(D.poverty), max(D.poverty), 250)';
gridCentered = povertyGrid - povertyMean;
povertyFit = zeros(numel(povertyGrid), 2); % preallocate

% fit linear/quad models
for k = 1:3

    % select observations
    idx = sensitivityIdx{k};
    yP = D.crm1000(idx);

    for j = 1:2

        % select design matrix
        XP = povertyDesigns{j}(idx,:);

        % dims and residual dfs
        [nP, pP] = size(XP);
        dfP = nP - pP;

        % QR decomp
        [QP, RP] = qr(XP,0);
        hP = sum(QP.^2,2); % leverage

        % regression coef
        BP = RP \ QP';
        bP = BP*yP;

        % raw residuals
        eP = yP - XP*bP;

        % verify equivalence to original linear models
        if j == 1
            assert(max(abs(XP*bP - ...
                sensitivityModels{k}.Fitted)) < 1e-6, ...
                'Centered linear model fitted values differ')
        end

        % leave one out cross validation
        looP = eP./(1-hP);

        sP = sqrt(sum(eP.^2)/dfP); % residual SE
        adjR2P = 1 - sP^2/var(yP); % adjusted r2

        looRMSE = sqrt(mean(looP.^2));
        looMAE = mean(abs(looP));

        % store results
        rowP = 2*(k-1) + j;
        povertyStats(rowP,:) = [nP, adjR2P, sP, looRMSE, looMAE];

        % adjusted predictions using all counties
        if k == 1              % linear
            GP = repmat(mean(XP,1), numel(povertyGrid),1);
            GP(:,povertyCol) = gridCentered; 
            if j == 2          % update quad term for expanded model
                GP(:,end) = gridCentered.^2;
            end

            povertyFit(:,j) = GP*bP; % adj fitted values
        end

        if j == 2 % quadratic model
            
            % HC3 covariance matrix
            AP = BP .* looP';
            VP = AP*AP';
            
            % robust stats
            seP = sqrt(diag(VP)); % robust SE
            tP = bP./seP;
            pValP = 2*tcdf(-abs(tP), dfP);
            critP = tinv(0.975, dfP);
            ciP = [bP - critP * seP, bP + critP * seP];

            if k == 1
                varFitP = sum((GP*VP).*GP, 2); % variance of estimated mean response
                seFitP = sqrt(varFitP); % SE of estimated mean response
                
                bandP = critP*seFitP; % CI half width
                lowerP = povertyFit(:,2) - bandP;
                upperP = povertyFit(:,2) + bandP;
                
                % prediction matrix at observed poverty levels
                Gobs = repmat(mean(XP,1), nP, 1);
                Gobs(:,povertyCol) = XP(:,povertyCol);
                Gobs(:,end) = XP(:,end);

                % calculate adjusted county observations
                adjustedCrime = Gobs*bP + eP;
            end

            % quadratric coef names
            termsP = ["(Intercept)"; 
                string(Xred.Properties.VariableNames)';
                "povertyCenteredSquared"];
            termsP(povertyCol) = "povertyCentered";

            % store robust info
            povertyCoefficients{k} = table( ...
                termsP, bP, seP, tP, pValP, ciP, ...
                'VariableNames', {'Term', 'Estimate', 'SE_HC3', ...
                't', 'p_HC3', 'CI95'});
            
            % extract linear/quad poverty coef
            bLinearP = bP(povertyCol);
            bQuadP = bP(end);
            vertexP = povertyMean - bLinearP/(2*bQuadP); % turning point original pov scale

            % store curve stats
            curveStats(k,:) = [
                bLinearP, bQuadP, ciP(end,1), ciP(end,2), pValP(end), vertexP];
        end
    end
end
disp(povertyStats)

% just some checks
    % number of counties above estimated turning point
    numAboveVertex = nnz(D.poverty > curveStats(1,6));
    
    % percentage of counties above estimated turning point
    pctAboveVertex = 100*numAboveVertex/height(D);
    
    fprintf('Counties above turning point: %d (%.2f%%)\n', ...
        numAboveVertex, pctAboveVertex)

linearRows = 1:2:6;
quadRows = 2:2:6;

% change in adj R2, prediction error
deltaAdjR2 = povertyStats(quadRows,2) - povertyStats(linearRows,2);
pctReduction = 100*(1 - ...
    povertyStats(quadRows, 3:5)./povertyStats(linearRows, 3:5));

povertyImprovement = table( ...
    povertySamples, deltaAdjR2, ...
    pctReduction(:,1), pctReduction(:,2), pctReduction(:,3), ...
    'VariableNames', {'Sample', 'DeltaAdjR2', ...
    'ResidualSE_pct', 'RMSE_pct', 'MAE_pct'});
disp(povertyImprovement)

%% Summary of Quadratic Poverty Estimates

povertyCurvature = array2table(curveStats, ...
    'VariableNames', {'SlopeAtMean', 'Quadratic', ...
    'CI_low', 'CI_high', 'p_HC3', 'VertexPct'});
povertyCurvature = addvars(povertyCurvature, ...
    povertySamples, 'Before', 1, 'NewVariableNames', {'Sample'});

disp(povertyCurvature)

%% Comparison of Linear and Quadratic Model Performance

povertyComparison = array2table(povertyStats, ...
    'VariableNames', {'n', 'Adjusted_R2', ...
    'Residual_SE', 'LOO_RMSE', 'LOO_MAE'});
povertyComparison = addvars(povertyComparison, ...
    repelem(povertySamples,2), ...
    repmat(povertyForms,3,1), ...
    'Before', 1, ...
    'NewVariableNames', {'Sample', 'Model'});
disp(povertyComparison)

%% Figure 6: Adjusted Crime Rate and Poverty

% create figure
f = figure('Color', 'w', 'Units', 'pixels', ...
    'Position', [40 40 900 520]);

if exist('theme', 'file'), theme(f, 'light'); end

ax = axes(f);
hold(ax, 'on');

% define axis limits
xLimits = [0 38];
yLimits = [0 160];

xlim(ax, xLimits);
ylim(ax, yLimits);

% verify only Kings County exceeds plotting range
assert(isequal(adjustedCrime > yLimits(2) | ...
    adjustedCrime < yLimits(1), kings), ...
    'Unexpected observations outside Figure 6 limits')

% HC3 confidence band
band = fill(ax, ...
    [povertyGrid; flipud(povertyGrid)], ...
    [lowerP; flipud(upperP)], ...
    blue, ...
    'FaceAlpha', 0.15, ...
    'EdgeColor', 'none');

% adjusted county observations
pts = scatter(ax, ...
    D.poverty(~kings), adjustedCrime(~kings), ...
    12, grey, 'filled', ...
    'MarkerFaceAlpha', 0.45);

% linear regression curve
lin = plot(ax, povertyGrid, povertyFit(:,1), ...
    '--', 'Color', grey, ...
    'LineWidth', 1.8);

% quadratic regression curve
quadLine = plot(ax, povertyGrid, povertyFit(:,2), ...
    '-', 'Color', blue, ...
    'LineWidth', 2.3);

% Kings County off-scale annotation
kingsX = D.poverty(kings);
kingsY = adjustedCrime(kings);

% arrow shaft
plot(ax, [kingsX kingsX], [138 156], ...
    'Color', blue, ...
    'LineWidth', 1.5, ...
    'HandleVisibility', 'off');

% arrowhead
plot(ax, kingsX, 157, '^', ...
    'MarkerSize', 7, ...
    'MarkerFaceColor', blue, ...
    'MarkerEdgeColor', blue, ...
    'HandleVisibility', 'off');

% label Kings County
text(ax, kingsX + 0.6, 147, ...
    sprintf('Kings, NY: %.1f (off scale)', kingsY), ...
    'Color', blue, ...
    'FontName', 'Arial', ...
    'FontSize', 10, ...
    'HorizontalAlignment', 'left', ...
    'VerticalAlignment', 'middle');

% format axes
xlabel(ax, 'Population below poverty level (%)');
ylabel(ax, 'Adjusted crimes per 1,000 residents');

xticks(ax, 0:5:35);
yticks(ax, 0:20:160);

% legend
legend(ax, [pts, lin, quadLine, band], ...
    {'Adjusted county observations', ...
    'Linear model', ...
    'Quadratic model', ...
    '95% HC3 CI (quadratic model)'}, ...
    'Location', 'northwest', ...
    'FontName', 'Arial', ...
    'FontSize', 9, ...
    'Box', 'off');

set(ax, axStyle{:});

hold(ax, 'off');

%exportgraphics(f, fullfile(here, 'Figure6.png'), ...
%    'Resolution', 300);




%% data validation checks

assert(height(T) == 440, ...
    'Unexpected number of counties');

assert(nnz(kings) == 1, ...
    'Kings County not uniquely identified');



