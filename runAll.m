% Get a list of all .dat files in the current folder (unique records)
datFiles = dir('*.dat');  % Assuming all records have .dat files

% Iterate through each record and run QRS_detection
for i = 1:length(datFiles)
    % Extract the record name (without extension)
    [~, recordBaseName, ~] = fileparts(datFiles(i).name);
    
    % Display progress
    fprintf('Processing record: %s\n', recordBaseName);
    
    % Run the QRS_detection function for the current record
    try
        QRS_detection(recordBaseName);
    catch ME
        % If an error occurs, display it and continue
        fprintf('Error processing record %s: %s\n', recordBaseName, ME.message);
    end
end

fprintf('All records processed.\n');
