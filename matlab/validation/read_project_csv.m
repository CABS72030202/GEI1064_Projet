% read_project_csv.m - Reads a numeric CSV with a header line; text columns become NaN
function S = read_project_csv(f)
    fid = fopen(f, 'r'); hdr = strsplit(strtrim(fgetl(fid)), ','); fclose(fid);
    raw = textscan(fileread(f), repmat('%s', 1, numel(hdr)), 'Delimiter', ',', 'HeaderLines', 1);
    for c = 1:numel(hdr)
        S.(matlab.lang.makeValidName(hdr{c})) = str2double(raw{c});
    end
end
