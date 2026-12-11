%% Item 4, 5, 6 Influential Observations and Colinearity, Assumption
%% Violations (Tables 6, 7, Figure 4, 5, 6) 
% Diagnose influential observations and multicollinearity
here = fileparts(mfilename('fullpath'));
if isempty(here), here = pwd; end
T = readtable(fullfile(here, 'cdi_data-2.csv'), 'TextType', 'string');

T.crm1000 = T.crimes./T.pop*1000;    % number of crimes per 1,000 population (CRM_1000)
T.density = T.pop./T.area;           % people per square mile
T.docs1000 = T.docs./T.pop*1000;     % active physicians per 1,000 population
T.beds1000 = T.beds./T.pop*1000;     % hospital beds per 1,000 population
T.logpop = log10(T.pop);
T.logdensity = log10(T.density);
T.regionC = categorical(T.region, 1:4, {'Northeast', 'NorthCentral', 'South', 'West'});   % Northeast = reference
kings = T.cty == "Kings" & T.state == "NY";
D = T(:, {'crm1000', 'logpop', 'logdensity', 'pop18', 'pop65', 'docs1000', 'beds1000', 'hsgrad', 'bagrad', ...
    'poverty', 'unemp', 'pcincome', 'regionC'});
forms = {'Poverty only', 'crm1000 ~ poverty'; ...
    'Demographic', 'crm1000 ~ logpop + logdensity + pop18 + pop65'; ...
    'Socioeconomic', 'crm1000 ~ poverty + pcincome + unemp + hsgrad + bagrad'; ...
    'Health care', 'crm1000 ~ docs1000 + beds1000'; ...
    'Region only', 'crm1000 ~ regionC'; ...
    'All predictors', ['crm1000 ~ logpop + logdensity + pop18 + pop65 + docs1000 + beds1000 + hsgrad + bagrad', ...
    ' + poverty + unemp + pcincome + regionC']};
nM = size(forms, 1);
full_model = fitlm(D, forms{end, 2});

step_model = stepwiselm(D, forms{end, 2}, 'Lower', 'crm1000 ~ 1', 'Upper', forms{end, 2}, ...
    'PEnter', 0.05, 'PRemove', 0.10, 'Verbose', 0)
reduced_form = 'crm1000 ~ logpop + logdensity + pop18 + beds1000 + poverty + regionC';
reduced = fitlm(D, reduced_form)
F_dropped = ((reduced.SSE-full_model.SSE)/(reduced.DFE-full_model.DFE))/(full_model.SSE/full_model.DFE)
df_dropped = [reduced.DFE-full_model.DFE full_model.DFE]
p_dropped = fcdf(F_dropped, df_dropped(1), df_dropped(2), 'upper')

% full_model = all predictors model, reduced = reduced model, removed 6
% predictors 
n = reduced.NumObservations
p = reduced.NumEstimatedCoefficients - 1; % 8, counting the 3 region indicators 
studres_cut = 3;
lev_cut     = 2*(p+1)/n;
dffits_cut  = 2*sqrt(p/n);
dfbetas_cut = 2/sqrt(n);
cooks_cut   = 4/n;

maxDfbetas = max(abs(reduced.Diagnostics.Dfbetas), [], 2);

Table6 = table(T.cty, T.state, T.crm1000, ...
    reduced.Residuals.Studentized, reduced.Diagnostics.Leverage, ...
    ...
    reduced.Diagnostics.CooksDistance, ...
    reduced.Diagnostics.Dffits, maxDfbetas, ...
    'VariableNames', ...
    {'County', 'State', 'Crimerate', 'StudRes', 'Leverage', 'CooksD', 'DFFITS', 'MaxDFBETAS'});
Table6.flagStudRes = abs(Table6.StudRes) > studres_cut;
Table6.flagLeverage = Table6.Leverage > lev_cut;
Table6.flagCooksD = Table6.CooksD > cooks_cut;
Table6.flagDFFITS = abs(Table6.DFFITS) > dffits_cut;
Table6.flagDFBETAS = Table6.MaxDFBETAS > dfbetas_cut; 
Table6.nFlags = Table6.flagStudRes + Table6.flagLeverage + Table6.flagCooksD + Table6.flagDFFITS...
    + Table6.flagDFBETAS;
Table6 = sortrows(Table6, 'CooksD', 'descend');
Table6(1:10,:)
Table6.Label = replace(Table6.County, ["St._Loui" "Los_Ange" "Wyandott"], ...
    ["St. Louis" "Los Angeles" "Wyandotte"]) + ", " + Table6.State;

%% Figure 4 
%% Figure 4
blue = [39 116 174]/255;
grey = [0.35 0.35 0.35];
f = figure('Color', 'w', 'Units', 'pixels', 'Position', [40 40 800 500]);
if exist('theme', 'file'), theme(f, 'light'); end
ax = axes(f);
hold(ax, 'on');
sz = 10 + 400*Table6.CooksD/max(Table6.CooksD);
scatter(ax, Table6.Leverage, Table6.StudRes, sz, grey, 'filled', 'MarkerFaceAlpha', 0.5);
top = 1:3;
scatter(ax, Table6.Leverage(top), Table6.StudRes(top), sz(top), blue, 'filled');
yline(ax, [-studres_cut studres_cut], '--', 'Color', grey);
xline(ax, lev_cut, '--', 'Color', grey);
text(ax, Table6.Leverage(top) + 0.006, Table6.StudRes(top), Table6.Label(top), ...
    'FontName', 'Arial', 'FontSize', 9);
xlabel(ax, 'Leverage');
ylabel(ax, 'Studentized residual');
xlim(ax, [0 0.2]);
ylim(ax, [-5 14]);
set(ax, 'Box', 'off', 'TickDir', 'out', 'FontName', 'Arial', 'FontSize', 10, ...
    'XColor', [0.2 0.2 0.2], 'YColor', [0.2 0.2 0.2], 'LineWidth', 0.8);
exportgraphics(f, fullfile(here, 'Figure4.png'), 'Resolution', 300);

%% Table 6 for the report
top10 = Table6(1:10, :);
Report6 = table(top10.Label, ...
    compose("%.1f", top10.Crimerate), ...
    compose("%.2f", top10.StudRes), ...
    compose("%.3f", top10.Leverage), ...
    compose("%.3f", top10.CooksD), ...
    compose("%.2f", top10.DFFITS), ...
    compose("%d", top10.nFlags), ...
    'VariableNames', {'County', 'Crimes per 1,000', 'Studentized residual', ...
    'Leverage', 'Cook''s distance', 'DFFITS', 'Cutoffs exceeded'})
writetable(Report6, fullfile(here, 'Table6.xlsx'));

%% Table 7: sensitivity to influential counties
top3 = reduced.Diagnostics.CooksDistance > 0.05;
T(top3, {'cty', 'state'})      % Kings, St. Louis, Hidalgo

reduced_noKings = fitlm(D(~kings, :), reduced_form);
reduced_noTop3  = fitlm(D(~top3, :), reduced_form);

Table7 = table(reduced.CoefficientNames', ...
    reduced.Coefficients.Estimate, coefCI(reduced), ...
    reduced_noKings.Coefficients.Estimate, coefCI(reduced_noKings), ...
    reduced_noTop3.Coefficients.Estimate, coefCI(reduced_noTop3), ...
    'VariableNames', {'Term', 'b_all', 'CI_all', 'b_noKings', 'CI_noKings', 'b_noTop3', 'CI_noTop3'})
writetable(Table7, fullfile(here, 'Table7.xlsx'));
array2table(reduced.Diagnostics.Dfbetas(top3, :), 'VariableNames', reduced.CoefficientNames, ...
    'RowNames', T.cty(top3) + ", " + T.state(top3))

%% Table 8: variance inflation factors
R = dummyvar(D.regionC);       % one 0/1 column per region
region = array2table(R(:, 2:4), 'VariableNames', {'NorthCentral', 'South', 'West'});

Xfull = [D(:, {'logpop', 'logdensity', 'pop18', 'pop65', 'docs1000', 'beds1000', 'hsgrad', 'bagrad', ...
    'poverty', 'unemp', 'pcincome'}), region];
Xred  = [D(:, {'logpop', 'logdensity', 'pop18', 'beds1000', 'poverty'}), region];

vifFull = diag(inv(corrcoef(Xfull{:, :})));
vifRed  = diag(inv(corrcoef(Xred{:, :})));

Table8 = table(Xfull.Properties.VariableNames', vifFull, NaN(size(vifFull)), ...
    'VariableNames', {'Predictor', 'VIF_full', 'VIF_reduced'});
[~, rows] = ismember(Xred.Properties.VariableNames, Table8.Predictor);
Table8.VIF_reduced(rows) = vifRed
writetable(Table8, fullfile(here, 'Table8.xlsx'));
%% Figure 5: residual diagnostics
axStyle = {'Box', 'off', 'TickDir', 'out', 'FontName', 'Arial', 'FontSize', 10, ...
    'XColor', [0.2 0.2 0.2], 'YColor', [0.2 0.2 0.2], 'LineWidth', 0.8};
f = figure('Color', 'w', 'Units', 'pixels', 'Position', [40 40 1000 450]);
if exist('theme', 'file'), theme(f, 'light'); end
tl = tiledlayout(f, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

ax = nexttile(tl);             % left: residuals vs fitted
hold(ax, 'on');
scatter(ax, reduced.Fitted, reduced.Residuals.Raw, 12, grey, 'filled', 'MarkerFaceAlpha', 0.6);
yline(ax, 0, '-', 'Color', blue, 'LineWidth', 1.5);
text(ax, reduced.Fitted(kings) + 3, reduced.Residuals.Raw(kings), 'Kings, NY', ...
    'FontName', 'Arial', 'FontSize', 9);
xlabel(ax, 'Fitted number of crimes per 1,000 population');
ylabel(ax, 'Residual');
set(ax, axStyle{:});

ax = nexttile(tl);             % right: QQ plot
h = qqplot(ax, reduced.Residuals.Studentized);
set(h(1), 'Marker', '.', 'MarkerSize', 10, 'MarkerEdgeColor', grey);
set(h(2:3), 'Color', blue, 'LineWidth', 1.5);
title(ax, '');
xlabel(ax, 'Standard normal quantile');
ylabel(ax, 'Studentized residual');
set(ax, axStyle{:});
exportgraphics(f, fullfile(here, 'Figure5.png'), 'Resolution', 300);
%vifValuesFull = diag(inv(corrcoef(predictorMatrix)));
%highVifPredictors = predictorNames(vifValuesFull > 5);