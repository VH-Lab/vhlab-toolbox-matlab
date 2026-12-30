classdef test_oridir_vectorindexes < matlab.unittest.TestCase
    % The vector orientation preference must be the orientation the cell prefers,
    % in degrees, and not the angle of the doubled-angle vector it is computed from.
    % Each expectation here is the known preference of a synthetic cell.

    properties (TestParameter)
        preferredDirection = {0, 10, 45, 90, 135, 170, 181, 225, 300};
        preferredOrientation = {0, 10, 45, 90, 135, 170};
    end

    methods (Test)

        function testDirectionStimuli(testCase, preferredDirection)
            r = vlt.unittest.neuro.vision.oridir.index.test_oridir_vectorindexes.tunedCell(0:22.5:337.5, preferredDirection, 360);
            vi = vlt.neuro.vision.oridir.index.oridir_vectorindexes(r);
            testCase.verifyOrientation(vi.ot_pref, preferredDirection);
            % this cell has one preferred direction, so the two vector measures must agree
            testCase.verifyOrientation(vi.ot_pref, vi.dir_pref);
        end

        function testOrientationOnlyStimuli(testCase, preferredOrientation)
            r = vlt.unittest.neuro.vision.oridir.index.test_oridir_vectorindexes.tunedCell(0:22.5:157.5, preferredOrientation, 180);
            vi = vlt.neuro.vision.oridir.index.oridir_vectorindexes(r);
            testCase.verifyOrientation(vi.ot_pref, preferredOrientation);
        end
    end

    methods
        function verifyOrientation(testCase, actual, expected)
            % compare around the circle: 179.9 and 0.1 degrees are 0.2 degrees apart
            testCase.verifyGreaterThanOrEqual(actual, 0);
            testCase.verifyLessThan(actual, 180);
            difference = mod(actual - expected + 90, 180) - 90;
            testCase.verifyEqual(difference, 0, 'AbsTol', 1);
        end
    end

    methods (Static)
        function r = tunedCell(angles, preferred, period)
            % a cell tuned to PREFERRED, 5 trials per angle with small fixed variation
            d = mod(angles - preferred + period/2, period) - period/2;
            m = 1 + 10 * exp(-d.^2 / (2 * 25^2));
            trials = m + 0.1 * sin((1:5)' * (1:numel(angles)));
            r.curve = [angles; mean(trials, 1); std(trials, 0, 1); std(trials, 0, 1) / sqrt(5)];
            r.ind = num2cell(trials, 1);
        end
    end
end
