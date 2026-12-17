classdef vcarddata2addresslabelsTest < matlab.unittest.TestCase
    % Tests for vlt.office.vcarddata2addresslabels

    properties
        tempDir
    end

    methods (TestMethodSetup)
        function createTempDir(testCase)
            testCase.tempDir = tempname;
            mkdir(testCase.tempDir);
        end
    end

    methods (TestMethodTeardown)
        function removeTempDir(testCase)
            if exist(testCase.tempDir, 'dir')
                rmdir(testCase.tempDir, 's');
            end
        end
    end

    methods (Test)
        function testVCardEscapesAreRemoved(testCase)
            % Apple Contacts escapes commas as '\,' and line breaks as '\n'
            % inside an address. Labels should show plain text.
            vcfFile = fullfile(testCase.tempDir, 'labels.vcf');
            vcfContent = {
                'BEGIN:VCARD'
                'VERSION:3.0'
                'N:Doe;John;;;'
                'FN:John Doe'
                'X-PHONETIC-ORG:Doe Family'
                'item1.ADR;type=HOME;type=pref:;;425 Main Street\, Unit 1002;Evanston;IL;60201;USA'
                'END:VCARD'
                'BEGIN:VCARD'
                'VERSION:3.0'
                'N:Roe;Jane;;;'
                'FN:Jane Roe'
                'X-PHONETIC-ORG:Jane Roe'
                'ADR;type=HOME:;;6800 Georgia Ave NW\nApt 629;Washington;DC;20012;USA'
                'END:VCARD'
                'BEGIN:VCARD'
                'VERSION:3.0'
                'N:Moe;Pat;;;'
                'FN:Pat Moe'
                'X-PHONETIC-ORG:Pat Moe'
                'ADR;type=HOME:;;800 Indiana St\\, Apt 485;San Francisco;CA;94107;USA'
                'END:VCARD'
                'BEGIN:VCARD'
                'VERSION:3.0'
                'N:Poe;Sam;;;'
                'FN:Sam Poe'
                'ADR;type=HOME:;;1 Elm St;Boston;MA;02101;USA'
                'END:VCARD'
            };
            fid = fopen(vcfFile, 'w');
            for i = 1:numel(vcfContent)
                fprintf(fid, '%s\r\n', vcfContent{i});
            end
            fclose(fid);

            v = vlt.file.vcard2mat(vcfFile);
            labels = vlt.office.vcarddata2addresslabels(v);

            % the last card has no X-PHONETIC-ORG field, so it gets no label
            testCase.verifyEqual(numel(labels), 3, 'Should make three labels.');

            testCase.verifyEqual(labels{1}, {'Doe Family'; '425 Main Street, Unit 1002'; ...
                'Evanston IL 60201'; 'USA'}, 'Escaped comma should become a plain comma.');
            testCase.verifyEqual(labels{2}, {'Jane Roe'; '6800 Georgia Ave NW, Apt 629'; ...
                'Washington DC 20012'; 'USA'}, 'Escaped line break should become a comma.');
            testCase.verifyEqual(labels{3}, {'Pat Moe'; '800 Indiana St, Apt 485'; ...
                'San Francisco CA 94107'; 'USA'}, 'Doubled backslash should also become a plain comma.');
        end
    end
end
