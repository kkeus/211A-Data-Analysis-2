%% Item 2. Pairwise relationships (Table 2 and Figure 2)
here = fileparts(mfilename('fullpath'));
if isempty(here), here = pwd; end
T = readtable(fullfile(here, 'Questions, 7Dec2026, cdi_data-2.csv'), 'TextType', 'string');

T.crm1000 = T.crimes./T.pop*1000;    % number of crimes per 1,000 population (CRM_1000)
T.density = T.pop./T.area;           % people per square mile
T.docs1000 = T.docs./T.pop*1000;     % active physicians per 1,000 population
T.beds1000 = T.beds./T.pop*1000;     % hospital beds per 1,000 population
kings = T.cty == "Kings" & T.state == "NY";

%% Table 2
vars = {'area', 'Land area (square miles)'; 'pop', 'Total population'; ...
    'density', 'Population density (per square mile)'; 'pop18', 'Percent of population aged 18-34'; ...
    'pop65', 'Percent of population aged 65+'; 'docs1000', 'Number of active physicians per 1,000 population'; ...
    'beds1000', 'Number of hospital beds per 1,000 population'; 'hsgrad', 'Percent high school graduates'; ...
    'bagrad', 'Percent bachelor''s degrees'; 'poverty', 'Percent below poverty level'; ...
    'unemp', 'Percent unemployment'; 'pcincome', 'Per capita income ($)'; ...
    'totalinc', 'Total personal income ($ millions)'};
logged = {'area', 'pop', 'density', 'totalinc'};
X = T{:, vars(:, 1)'};
[r, p] = corr(X, T.crm1000);
[r_log, p_log] = corr(log10(X), T.crm1000);
isLog = ismember(vars(:, 1), logged);
r_log(~isLog) = NaN;
p_log(~isLog) = NaN;
Table2 = table(vars(:, 2), r, p, r_log, p_log, 'VariableNames', {'Variable', 'r', 'p', 'r_log', 'p_log'})
r_density_without_Kings = corr(T.density(~kings), T.crm1000(~kings))

%% Figure 2
labels = {'Land area (square miles)', 'Total population (millions)', 'Population density (per square mile)', ...
    'Percent of population aged 18-34', 'Percent of population aged 65+', ...
    {'Number of active physicians', 'per 1,000 population'}, {'Number of hospital beds', 'per 1,000 population'}, ...
    'Percent high school graduates', 'Percent bachelor''s degrees', 'Percent below poverty level', ...
    'Percent unemployment', 'Per capita income ($1,000s)', 'Total personal income ($ billions)'};
scale = containers.Map({'pop', 'pcincome', 'totalinc'}, {1e-6, 1e-3, 1e-3});   % to the units in the labels
decades = {[10 1000 100000], {'10', '1,000', '100,000'}};
logTicks = containers.Map(logged, ...
    {decades, {[0.1 1 10], {'0.1', '1', '10'}}, decades, {[1 10 100 1000], {'1', '10', '100', '1,000'}}});
blue = [39 116 174]/255;
grey = [0.35 0.35 0.35];
axStyle = {'Box', 'off', 'TickDir', 'out', 'FontName', 'Arial', 'FontSize', 10, ...
    'XColor', [0.2 0.2 0.2], 'YColor', [0.2 0.2 0.2], 'LineWidth', 0.8};

f = figure('Color', 'w', 'Units', 'pixels', 'Position', [40 40 1500 900]);
if exist('theme', 'file'), theme(f, 'light'); end
tl = tiledlayout(f, 3, 5, 'TileSpacing', 'compact', 'Padding', 'compact');
for k = 1:14
    ax = nexttile(tl);
    hold(ax, 'on');
    if k <= 13
        x = T.(vars{k, 1});
        if isKey(scale, vars{k, 1}), x = x*scale(vars{k, 1}); end
        scatter(ax, x, T.crm1000, 8, grey, 'filled', 'MarkerFaceAlpha', 0.6);
        if isLog(k)
            b = polyfit(log10(x), T.crm1000, 1);
            g = linspace(min(log10(x)), max(log10(x)), 50);
            plot(ax, 10.^g, polyval(b, g), '-', 'Color', blue, 'LineWidth', 1.5);
            tk = logTicks(vars{k, 1});
            set(ax, 'XScale', 'log', 'XTick', tk{1}, 'XTickLabel', tk{2}, 'XLim', tk{1}([1 end]));
            xlabel(ax, {labels{k}, '(log scale)'});
        else
            b = polyfit(x, T.crm1000, 1);
            g = linspace(min(x), max(x), 50);
            plot(ax, g, polyval(b, g), '-', 'Color', blue, 'LineWidth', 1.5);
            xlabel(ax, labels{k});
        end
    else
        swarmchart(ax, T.region, T.crm1000, 8, grey, 'filled', 'XJitterWidth', 0.5, 'MarkerFaceAlpha', 0.6);
        m = accumarray(T.region, T.crm1000, [], @mean);   % mean crime rate in each region
        for j = 1:4, plot(ax, [j-0.3 j+0.3], [m(j) m(j)], 'k-', 'LineWidth', 2); end
        set(ax, 'XTick', 1:4, 'XTickLabel', {'NE', 'NC', 'S', 'W'});
        xlim(ax, [0.4 4.6]);
        xlabel(ax, 'Geographic region');
    end
    ylim(ax, [0 300]);
    if mod(k, 5) == 1, ylabel(ax, {'Number of crimes', 'per 1,000 population'}); end
    set(ax, axStyle{:});
end
