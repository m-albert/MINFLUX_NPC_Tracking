function A = load_from_csv(filename)
%LOADFIRSTFIVECSV Load first five columns of a CSV file as an Nx5 double array.
%
%   A = loadFirstFiveCsv(filename)
%
%   Expected CSV columns:
%   tid,tim,x,y,z,efo,cfr,eco,dcr,dwell,fluo,fbg,iid

    opts = detectImportOptions(filename, 'FileType', 'text');

    % Keep only the first five columns: tid, tim, x, y, z
    opts.SelectedVariableNames = opts.VariableNames(1:5);

    % Read as table, then convert to double array
    T = readtable(filename, opts);
    A = double(table2array(T));
end