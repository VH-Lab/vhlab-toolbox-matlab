function v = vcarddata2addresslabels(vcarddata, options)
% VCARD2LABELS - convert a VCARD file to a structure of label content
%
% V = VCARD2LABELS(VCARDDATA, ...)
%
% Identifies entries of the VCARDDATA (from vlt.file.vcard2mat) that have the
% field VFLAG. Then, an address is constructed and saved in the cell array
% of strings V. Each line of the address is a cell entry in the 2nd dimension
% of V (for example, V{i}{2} is the 2nd line of the ith address.
%
% This function also accepts name/value pairs that modify the default behavior
% (names are not case-sensitive):
% Parameter (Default)      | Description
% --------------------------------------------------------------------------
% VFLAG ('X-PHONETIC-ORG') | If this field is present, then the card should
%                          |    be included in addresses.
% ADDRESSTITLELINE         | The content of the first line of the address
%  ('X-PHONETIC-ORG')      |
% ADDRESS ('ADR')          | The field to use to grab the address. If this
%                          |    string ends the name of the field, it will be
%                          |    used.
% ADDRESS_TYPE ('HOME')    | The type of address to use
% 
%
% Example:
%    v = vlt.file.vcard2mat(fname);
%    vout = vlt.office.vcarddata2addresslabels(v);
%    vlt.office.addresslabels2pdf(vout)
%


arguments
	vcarddata cell
	options.VFLAG (1,:) char = 'X-PHONETIC-ORG'
	options.ADDRESSTITLELINE (1,:) char = 'X-PHONETIC-ORG'
	options.ADDRESS (1,:) char = 'ADR'
	options.ADDRESS_TYPE (1,:) char = 'HOME'
end

VFLAG = options.VFLAG;
ADDRESSTITLELINE = options.ADDRESSTITLELINE;
ADDRESS = options.ADDRESS;
ADDRESS_TYPE = options.ADDRESS_TYPE;

v = {};

for i=1:numel(vcarddata),
	v_here = {};
	if isfield(vcarddata{i},matlab.lang.makeValidName(VFLAG)),
		% include it
		v_here{1} = getfield(vcarddata{i},matlab.lang.makeValidName(ADDRESSTITLELINE));
		if ischar(v_here{1}),
			v_here{1} = vcardUnescape(v_here{1});
		end;
		foundaddress = 0;
		fn = fieldnames(vcarddata{i});
		for j=1:numel(fn),
			if endsWith(fn{j},ADDRESS),
				addrfield = getfield(vcarddata{i},fn{j});
				if iscell(addrfield) % also has to be a cell
					for k=1:numel(addrfield),
						if isfield(addrfield{k},'type'),
							if any(strcmp(ADDRESS_TYPE, addrfield{k}.type)),
								% split on ';' but not on an escaped '\;', then undo vCard escapes
								addlines = regexp(addrfield{k}.data,'(?<!\\);','split')';
								addlines = cellfun(@vcardUnescape, addlines, 'UniformOutput', false);
								nonemptylines = [];
								for l=1:numel(addlines),
									if ~isempty(addlines{l}),
										nonemptylines(end+1)=l;
									end;
								end;
								addlines = addlines(nonemptylines);
								% combine lines 3-N-1
								addlines = {addlines{1}; char(join(addlines(2:end-1),' ')); addlines{end}};
								v_here = cat(1,v_here,addlines);
								foundaddress = 1;
								break;
							end
						end;
					end
				end
				if ~foundaddress,
				end
			end
		end
		if foundaddress,
			v{end+1} = v_here;
		else,
			warning(['Address error for following card:']);
			vcarddata{i},
		end;
	end
end


function out = vcardUnescape(s)
% VCARDUNESCAPE - undo vCard text escapes so a value can be printed
%
% OUT = VCARDUNESCAPE(S)
%
% Converts the vCard escapes '\,' and '\;' to the plain characters, and an
% escaped line break '\n' to ', ' so that each address part stays on one
% label line. A run of backslashes counts as one escape ('\\,' gives ',').

out = '';
i = 1;
while i <= numel(s),
	if s(i)=='\',
		% skip the whole run of backslashes, then handle the escaped character
		j = i;
		while j<=numel(s) && s(j)=='\',
			j = j + 1;
		end;
		if j<=numel(s),
			nextChar = s(j);
			if nextChar=='n' || nextChar=='N',
				out = [out ', '];
			else,
				out = [out nextChar];
			end;
		end;
		i = j + 1;
	else,
		out = [out s(i)];
		i = i + 1;
	end;
end;
