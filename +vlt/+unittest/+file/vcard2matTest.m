classdef vcard2matTest < matlab.unittest.TestCase
    % Tests for vlt.file.vcard2mat

    properties
        tempDir
        vcfFile
        unicodeVcfFile
    end

    methods (TestMethodSetup)
        function createTempVcfFile(testCase)
            % Create a temporary directory and a VCF file for testing
            testCase.tempDir = tempname;
            mkdir(testCase.tempDir);
            testCase.vcfFile = fullfile(testCase.tempDir, 'test.vcf');

            vcfContent = {
                'BEGIN:VCARD'
                'VERSION:3.0'
                'N:Doe;John;;;'
                'FN:John Doe'
                'ORG:ACME Inc.'
                'TITLE:CEO'
                'TEL;TYPE=WORK,VOICE:(123) 456-7890'
                'EMAIL;TYPE=PREF,INTERNET:john.doe@acme.com'
                'END:VCARD'
                'BEGIN:VCARD'
                'VERSION:3.0'
                'N:Smith;Jane;;;'
                'FN:Jane Smith'
                'NOTE:This is a note that continues'
                '  on the next line.'
                'END:VCARD'
            };

            fid = fopen(testCase.vcfFile, 'w');
            for i = 1:numel(vcfContent)
                fprintf(fid, '%s\r\n', vcfContent{i});
            end
            fclose(fid);

            % Locate the unicode test file
            currentFile = mfilename('fullpath');
            [testDir, ~, ~] = fileparts(currentFile);
            testCase.unicodeVcfFile = fullfile(testDir, 'unicode_test.vcf');
        end
    end

    methods (TestMethodTeardown)
        function removeTempVcfFile(testCase)
            % Clean up the temporary directory and file
            if exist(testCase.tempDir, 'dir')
                rmdir(testCase.tempDir, 's');
            end
        end
    end

    methods (Test)
        function testBasicVCardParsing(testCase)
            % Test basic parsing of a VCF file with two entries

            v = vlt.file.vcard2mat(testCase.vcfFile);

            % Verify the number of cards parsed
            testCase.verifyEqual(numel(v), 2, 'Should parse two vCards.');

            % --- Verify the first vCard (John Doe) ---
            v_john = v{1};

            % Check simple fields - note the quirky char array quoting behavior
            testCase.verifyEqual(v_john.VERSION, 3.0, 'VERSION field is incorrect for John.');
            testCase.verifyEqual(v_john.N, 'Doe;John;;;', 'N field is incorrect for John.');
            testCase.verifyEqual(v_john.FN, 'John Doe', 'FN field is incorrect for John.');
            testCase.verifyEqual(v_john.ORG, 'ACME Inc.', 'ORG field is incorrect for John.');
            testCase.verifyEqual(v_john.TITLE, 'CEO', 'TITLE field is incorrect for John.');

            % Check complex fields (with parameters)
            testCase.verifyTrue(isfield(v_john, 'TEL'), 'TEL field should exist for John.');
            testCase.verifyTrue(iscell(v_john.TEL), 'TEL field should be a cell array.');
            testCase.verifyEqual(numel(v_john.TEL), 1, 'TEL cell array should have one element.');
            tel_struct = v_john.TEL{1};
            testCase.verifyEqual(tel_struct.TYPE, {'WORK,VOICE'}, 'TEL TYPE parameter is incorrect.');
            testCase.verifyEqual(tel_struct.data, '(123) 456-7890', 'TEL data is incorrect.');

            testCase.verifyTrue(isfield(v_john, 'EMAIL'), 'EMAIL field should exist for John.');
            email_struct = v_john.EMAIL{1};
            testCase.verifyEqual(email_struct.TYPE, {'PREF,INTERNET'}, 'EMAIL TYPE parameter is incorrect.');
            testCase.verifyEqual(email_struct.data, 'john.doe@acme.com', 'EMAIL data is incorrect.');

            % --- Verify the second vCard (Jane Smith) ---
            v_jane = v{2};

            testCase.verifyEqual(v_jane.VERSION, 3.0, 'VERSION field is incorrect for Jane.');
            testCase.verifyEqual(v_jane.N, 'Smith;Jane;;;', 'N field is incorrect for Jane.');
            testCase.verifyEqual(v_jane.FN, 'Jane Smith', 'FN field is incorrect for Jane.');

            % Check multi-line field
            expectedNote = 'This is a note that continues on the next line.';
            testCase.verifyEqual(v_jane.NOTE, expectedNote, 'Multi-line NOTE field was not parsed correctly.');
        end

        function testValuesAreNotEvaluated(testCase)
            % Values that happen to be valid MATLAB code must be stored as text.
            % Apple Contacts exports company cards with an empty name, 'N:;;;;',
            % which previously caused an "Invalid expression" error.
            vcfFile = fullfile(testCase.tempDir, 'company.vcf');
            vcfContent = {
                'BEGIN:VCARD'
                'VERSION:3.0'
                'N:;;;;'
                'FN:A&L Plumbing'
                'ORG:A&L Plumbing;'
                'NOTE:close all'
                'BDAY:1980-05-12'
                'X-ABShowAs:COMPANY'
                'END:VCARD'
            };
            fid = fopen(vcfFile, 'w');
            for i = 1:numel(vcfContent)
                fprintf(fid, '%s\r\n', vcfContent{i});
            end
            fclose(fid);

            v = vlt.file.vcard2mat(vcfFile);

            testCase.verifyEqual(numel(v), 1, 'Should parse one vCard.');
            testCase.verifyEqual(v{1}.VERSION, 3.0, 'VERSION should be numeric.');
            testCase.verifyEqual(v{1}.N, ';;;;', 'Empty N field should be kept as text.');
            testCase.verifyEqual(v{1}.FN, 'A&L Plumbing', 'FN field is incorrect.');
            testCase.verifyEqual(v{1}.NOTE, 'close all', 'NOTE should be kept as text, not run.');
            testCase.verifyEqual(v{1}.BDAY, '1980-05-12', 'BDAY should be kept as text.');
        end

        function testAccentedLettersAreKept(testCase)
            % Accented letters should be kept; only invisible formatting
            % characters (here the left-to-right mark U+200E) are removed.
            vcfFile = fullfile(testCase.tempDir, 'accents.vcf');
            accentedName = ['Sj' char(246) 'str' char(246) 'm/Watt Family'];
            vcfContent = {
                'BEGIN:VCARD'
                'VERSION:3.0'
                ['N:Sj' char(246) 'str' char(246) 'm;Ren' char(233) ';;;']
                ['X-PHONETIC-ORG:' accentedName char(8206)]
                ['ADR;type=HOME:;;12 Rue de l''' char(201) 'glise;Montr' char(233) 'al;QC;H2X 1Y4;Canada']
                'END:VCARD'
            };
            fid = fopen(vcfFile, 'w', 'n', 'UTF-8');
            for i = 1:numel(vcfContent)
                fprintf(fid, '%s\r\n', vcfContent{i});
            end
            fclose(fid);

            v = vlt.file.vcard2mat(vcfFile);

            testCase.verifyEqual(numel(v), 1, 'Should parse one vCard.');
            testCase.verifyEqual(v{1}.N, ['Sj' char(246) 'str' char(246) 'm;Ren' char(233) ';;;'], ...
                'Accented letters in N should be kept.');
            testCase.verifyEqual(v{1}.X_PHONETIC_ORG, accentedName, ...
                'Accented letters should be kept and the left-to-right mark removed.');
            testCase.verifyEqual(v{1}.ADR{1}.data, ...
                [';;12 Rue de l''' char(201) 'glise;Montr' char(233) 'al;QC;H2X 1Y4;Canada'], ...
                'Accented letters in an address should be kept.');
        end

        function testNonExistentFile(testCase)
            % Test that the function errors gracefully for a non-existent file
            nonExistentFile = fullfile(testCase.tempDir, 'no_such_file.vcf');
            testCase.verifyError(@() vlt.file.vcard2mat(nonExistentFile), ...
                '', 'Should error when the VCF file does not exist.');
        end

        function testUnicodeParsing(testCase)
            % Test parsing of a VCF file with Unicode characters
            % This ensures that unicode characters are stripped and do not cause errors

            if ~exist(testCase.unicodeVcfFile, 'file')
                warning('Unicode test file not found at %s. Skipping test.', testCase.unicodeVcfFile);
                return;
            end

            v = vlt.file.vcard2mat(testCase.unicodeVcfFile);

            % The file contains one vCard
            testCase.verifyEqual(numel(v), 1, 'Should parse one vCard.');

            v_gump = v{1};

            % Verify the NOTE field which contained unicode characters
            % The unicode char \u200E should have been stripped

            % Note: The function returns char arrays
            noteStr = v_gump.NOTE;

            % Verify it is a char array
            testCase.verifyTrue(ischar(noteStr), 'NOTE field should be a char array.');

            % Verify it contains the expected text
            testCase.verifyTrue(contains(noteStr, 'This contains unicode formatting char'), 'Note content mismatch.');
            testCase.verifyFalse(any(noteStr == char(8206)), 'The left-to-right mark should be removed.');
        end
    end
end
