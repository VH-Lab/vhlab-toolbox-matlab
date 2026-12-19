function addresslabels2pdf(labels, options)
% ADDRESSLABELS2PDF - print address labels to a set of PDFs following a template
%
% vlt.office.addresslabels2pdf(LABELS, ...)
%
% This prints address labels LABELS to many pieces of figure 'paper'.
% It follows the template described below. LABELS{i}{:} is a cell
% array that contains each line of text for each label.
%
% One PDF is written per sheet, named Label_Page00001.pdf, Label_Page00002.pdf, ...
% Print the PDFs at "Actual size" (100%), not "Fit to page" or any other
% scaling option, or the labels will be shifted. The function issues a
% warning with this reminder after it writes the PDFs.
%
% This function accepts name/value pairs that modify its default behavior.
% All distances are in inches, measured from the top-left corner of the sheet.
%
% Parameter (default)         | Description
% -------------------------------------------------------------------------
% first_label_X (1.5)         | The location of the center of the first label in X
% first_label_Y (1.0)         | The location of the center of the first label in Y
% dX (2.75)                   | Offset between columns (center-to-center)
% dY (1)                      | Offset between rows (center-to-center)
% ncolumns (3)                | Number of columns per sheet
% nrows (10)                  | Number of rows per sheet
%                             |   (These are for Avery Labels 5160/8160:
%                             |    0.5" top margin, 0.1875" left margin,
%                             |    2.625" x 1" labels, 0.125" column gap)
% fontsize (12)               | Fontsize to use
% pageWidth (8.5)             | Width of the sheet
% pageHeight (11)             | Height of the sheet
%
% Example:
%    vlt.office.addresslabels2pdf({{'Name','1 Main St','Town MA 01234','USA'}}, ...
%        'first_label_Y', 1.05);
%
% See also: vlt.office.vcarddata2addresslabels

arguments
	labels cell
	options.first_label_X (1,1) double = 1.5
	options.first_label_Y (1,1) double = 1.0
	options.dX (1,1) double = 2.75
	options.dY (1,1) double = 1
	options.ncolumns (1,1) double {mustBeInteger, mustBePositive} = 3
	options.nrows (1,1) double {mustBeInteger, mustBePositive} = 10
	options.fontsize (1,1) double {mustBePositive} = 12
	options.pageWidth (1,1) double {mustBePositive} = 8.5
	options.pageHeight (1,1) double {mustBePositive} = 11
end

labelsPerPage = options.nrows*options.ncolumns;
f = [];
figurecount = 0;

for i=1:numel(labels)
	if mod(i-1,labelsPerPage)==0 % need new figure
		if ~isempty(f)
			savePage(f);
		end
		figurecount = figurecount + 1;
		[f,ax] = newPage(figurecount, options);
	end

	pos = i-(figurecount-1)*labelsPerPage;

	% number down first
	pos_y = 1 + mod(pos-1,options.nrows);
	pos_x = ceil(pos/options.nrows);

	labelLines = labels{i};
	if ~isempty(labelLines)
		labelLines{1} = strip(labelLines{1},char(39));
	end
	text(ax, options.first_label_X+(pos_x-1)*options.dX, ...
		options.first_label_Y+(pos_y-1)*options.dY,  ...
		labelLines, ...
		'fontsize',options.fontsize,...
		'fontunits','points',...
		'interpreter','none',...
		'horizontalalignment','center',...
		'verticalalignment','middle');
end

if ~isempty(f)
	savePage(f);
end

if figurecount>0
	warning('vlt:office:addresslabels2pdf:printScale', ...
		['Wrote %d label sheet(s): Label_Page00001.pdf to Label_Page%0.5d.pdf.\n' ...
		'When printing, set the scale to Actual size / 100%%. Do NOT use ' ...
		'"Fit to page", "Scale to fit", "Shrink oversized pages" or any other ' ...
		'scaling option, or the labels will not line up with the sheet.'], ...
		figurecount, figurecount);
end

end % addresslabels2pdf

function [f,ax] = newPage(figurecount, options)
% NEWPAGE - make a figure whose printed page maps data units to inches
%
% The axes fill the whole figure (normalized units), and the figure is
% printed onto a page of exactly pageWidth x pageHeight inches. Because
% the mapping does not depend on the on-screen size of the figure (which
% the operating system may clamp to fit the screen), data coordinate
% (x,y) prints exactly x inches from the left and y inches from the top.
	f = figure('tag',['Label_Page' sprintf('%0.5d',figurecount)], ...
		'color','w', 'InvertHardcopy','off');
	set(f,'PaperUnits','inches', ...
		'PaperSize',[options.pageWidth options.pageHeight], ...
		'PaperPositionMode','manual', ...
		'PaperPosition',[0 0 options.pageWidth options.pageHeight]);
	ax = axes('parent',f,'units','normalized','position',[0 0 1 1], ...
		'ydir','reverse','visible','off', ...
		'xlim',[0 options.pageWidth],'ylim',[0 options.pageHeight], ...
		'xlimmode','manual','ylimmode','manual');
	hold(ax,'on');
end % newPage

function savePage(f)
% SAVEPAGE - write the figure to a PDF named after its tag
	saveas(f,[get(f,'tag') '.pdf']);
end % savePage
