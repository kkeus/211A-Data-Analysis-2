%% 211A Data Analysis 2 - Master Script
% kkeus

%% Data Set Up

% import csv of crime data
T = readtable("cdi_data-2.csv"); 

% CHANGE VARIABLE NAME TO MATCH ASSIGNMENT
T.crm1000 = T.crimes./T.pop*1000;

