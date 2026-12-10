%% Item 3. Candidate models (Table 3, Figure 3, Table 4, and the added terms)
here = fileparts(mfilename('fullpath'));
if isempty(here), here = pwd; end
T = readtable(fullfile(here, 'Questions, 7Dec2026, cdi_data-2.csv'), 'TextType', 'string');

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

%% Table 3
forms = {'Poverty only', 'crm1000 ~ poverty'; ...
    'Demographic', 'crm1000 ~ logpop + logdensity + pop18 + pop65'; ...
    'Socioeconomic', 'crm1000 ~ poverty + pcincome + unemp + hsgrad + bagrad'; ...
    'Health care', 'crm1000 ~ docs1000 + beds1000'; ...
    'Region only', 'crm1000 ~ regionC'; ...
    'All predictors', ['crm1000 ~ logpop + logdensity + pop18 + pop65 + docs1000 + beds1000 + hsgrad + bagrad', ...
    ' + poverty + unemp + pcincome + regionC']};
nM = size(forms, 1);
Table3 = table('Size', [nM 8], 'VariableTypes', [{'string'} repmat({'double'}, 1, 7)], ...
    'VariableNames', {'Model', 'R2', 'adj_R2', 'F', 'df1', 'df2', 'p', 's_YX'});
for k = 1:nM
    m = fitlm(D, forms{k, 2});
    Table3(k, :) = {forms{k, 1}, m.Rsquared.Ordinary, m.Rsquared.Adjusted, m.ModelFitVsNullModel.Fstat, ...
        m.NumEstimatedCoefficients-1, m.DFE, m.ModelFitVsNullModel.Pvalue, m.RMSE};
end
Table3
full_model = fitlm(D, forms{end, 2});

%% Figure 3
blue = [39 116 174]/255;
f = figure('Color', 'w', 'Units', 'pixels', 'Position', [40 40 800 500]);
if exist('theme', 'file'), theme(f, 'light'); end
ax = axes(f);
barh(ax, Table3.adj_R2, 0.6, 'FaceColor', blue, 'EdgeColor', 'none');
set(ax, 'YDir', 'reverse', 'YTick', 1:nM, 'YTickLabel', forms(:, 1), 'XLim', [0 0.6], 'XTick', 0:0.1:0.6, ...
    'Box', 'off', 'TickDir', 'out', 'FontName', 'Arial', 'FontSize', 10, ...
    'XColor', [0.2 0.2 0.2], 'YColor', [0.2 0.2 0.2], 'LineWidth', 0.8);
xlabel(ax, 'Adjusted R^2');

%% Reduced model: stepwise selection from all predictors, then the partial F-test for the dropped ones
step_model = stepwiselm(D, forms{end, 2}, 'Lower', 'crm1000 ~ 1', 'Upper', forms{end, 2}, ...
    'PEnter', 0.05, 'PRemove', 0.10, 'Verbose', 0)
reduced_form = 'crm1000 ~ logpop + logdensity + pop18 + beds1000 + poverty + regionC';
reduced = fitlm(D, reduced_form)
F_dropped = ((reduced.SSE-full_model.SSE)/(reduced.DFE-full_model.DFE))/(full_model.SSE/full_model.DFE)
df_dropped = [reduced.DFE-full_model.DFE full_model.DFE]
p_dropped = fcdf(F_dropped, df_dropped(1), df_dropped(2), 'upper')

%% Table 4
CI = coefCI(reduced);
Table4 = table(reduced.CoefficientNames', reduced.Coefficients.Estimate, reduced.Coefficients.SE, ...
    reduced.Coefficients.tStat, reduced.Coefficients.pValue, CI(:, 1), CI(:, 2), ...
    'VariableNames', {'Term', 'b', 'se', 't', 'p', 'CI_low', 'CI_high'})

%% Added terms, each tested against the reduced model with all counties and without Kings County
extra = {'poverty x region', [reduced_form ' + poverty:regionC']; ...
    'poverty x log density', [reduced_form ' + poverty:logdensity']; ...
    'poverty squared', [reduced_form ' + poverty^2']; ...
    'aged 18-34 squared', [reduced_form ' + pop18^2']};
reduced_k = fitlm(D(~kings, :), reduced_form);
Table5 = table('Size', [size(extra, 1) 6], 'VariableTypes', [{'string'} repmat({'double'}, 1, 5)], ...
    'VariableNames', {'Added_term', 'df', 'F', 'p', 'F_without_Kings', 'p_without_Kings'});
for k = 1:size(extra, 1)
    m = fitlm(D, extra{k, 2});
    mk = fitlm(D(~kings, :), extra{k, 2});
    df = reduced.DFE-m.DFE;
    F = ((reduced.SSE-m.SSE)/df)/(m.SSE/m.DFE);
    Fk = ((reduced_k.SSE-mk.SSE)/df)/(mk.SSE/mk.DFE);
    Table5(k, :) = {extra{k, 1}, df, F, fcdf(F, df, m.DFE, 'upper'), Fk, fcdf(Fk, df, mk.DFE, 'upper')};
end
Table5
