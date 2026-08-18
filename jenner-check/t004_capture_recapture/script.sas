** jenner-check note: the original script builds id_source from a Stats NZ IDI ODBC
** connection (dsn=IDI_Sandpit_srvprd) joining two secure sandpit tables that only exist
** inside that environment. Below we substitute a small, entirely fictional id_source
** with the same shape (age band, ethnicity flags, sex, ID-population flag, and six
** administrative source-capture indicators) so the capture-recapture PROC GENMOD model
** further down -- copied unmodified from the source file -- runs end to end. This
** bundle uses the source file's second ("simpler") model, which only crosses 6 binary
** sources (2**6 = 64 cells) rather than the first model's 10 sources x 3 age bands
** (3072 cells), because this account tier's DATA step output is capped at 100 rows and
** 3072 would be truncated;

data id_source;
	length snz_sex_gender_code $ 1;
	input snz_uid apc_age_in_years_nbr apc_ethnicity_grp1_nbr apc_ethnicity_grp2_nbr
		apc_ethnicity_grp3_nbr apc_ethnicity_grp4_nbr snz_sex_gender_code $ idd_id
		source_ORS source_PUB source_PRIMHD source_MHINC source_INCP source_SOC;
	datalines;
1 1 0 1 0 0 1 1 0 0 1 0 0 0
2 3 1 0 0 0 1 1 0 0 0 0 0 1
3 3 0 0 0 0 1 1 0 0 0 0 1 0
4 3 1 0 0 0 2 1 1 0 0 0 0 0
5 2 1 0 0 0 2 1 1 0 0 0 1 0
6 2 0 0 0 0 2 1 0 1 0 0 1 0
7 2 0 0 0 0 2 1 0 0 1 1 0 0
8 3 1 0 0 0 2 1 1 0 1 0 1 1
9 1 0 0 0 0 2 1 1 0 1 0 1 0
10 1 1 0 0 0 2 1 0 1 0 0 0 0
11 3 0 0 0 0 1 1 1 1 0 0 0 0
12 3 1 0 0 0 1 1 0 1 0 0 0 0
13 3 0 1 0 0 2 1 1 1 1 0 0 0
14 3 1 0 0 0 1 1 1 0 0 1 0 0
15 2 0 0 0 0 1 1 0 0 0 1 1 1
16 2 0 0 0 0 2 1 1 0 0 0 0 0
17 2 1 0 0 0 1 1 0 1 0 1 1 1
18 3 0 0 0 0 1 1 1 0 0 0 0 1
19 2 1 0 0 0 2 1 1 0 0 0 0 0
20 1 0 1 0 0 1 1 1 0 1 1 0 1
21 3 0 0 0 0 2 1 0 0 1 1 1 0
22 3 0 0 0 0 2 1 0 0 1 0 1 0
23 1 0 0 0 0 1 1 1 0 0 1 1 0
24 1 0 1 0 0 1 1 0 1 1 0 0 1
25 1 1 0 0 0 1 1 1 1 0 1 0 1
26 3 1 0 0 0 2 1 0 1 0 0 1 0
27 3 1 0 0 0 1 1 1 0 1 1 0 0
28 1 1 0 0 0 2 1 1 1 0 0 1 0
29 3 0 0 0 0 1 1 0 0 0 0 1 0
30 2 1 0 0 0 1 1 1 0 0 1 0 0
31 3 1 0 0 0 1 1 1 0 0 0 0 0
32 1 0 0 0 0 2 1 1 1 1 0 1 1
33 1 1 0 0 0 2 1 0 1 0 0 1 1
34 1 1 0 0 0 2 1 0 0 1 0 0 0
35 1 1 0 0 0 2 1 0 1 0 1 0 1
36 2 0 0 0 0 2 1 1 0 0 0 1 1
37 1 0 0 0 0 2 1 0 0 0 0 1 0
38 2 1 0 0 0 2 1 1 0 1 0 1 0
39 2 0 1 0 0 2 1 0 1 1 1 0 0
40 3 1 0 0 0 1 1 0 0 0 0 0 1
;
run;

proc freq data=id_source;
	tables apc_age_in_years_nbr*(source_ORS source_PUB source_PRIMHD source_MHINC source_INCP source_SOC)/nopercent nocol norow;
	where idd_id=1;
run;

** Main sources are ORS, PUB, PRIMHD, MHINC, INCP, and SOC;

** Now try a simpler model without some of the smaller sources;
proc summary data=id_source nway;
	class source_ORS	source_PUB	source_PRIMHD	source_MHINC	source_INCP	source_SOC;
	output out=id_source_N(rename=(_freq_=N));
run;

data frame;
	do source_ORS=0 to 1;
		do source_PUB=0 to 1;
			do source_PRIMHD=0 to 1;
							do source_MHINC=0 to 1;
								do source_INCP=0 to 1;
									do source_SOC=0 to 1;
											output;
									end;
								end;
							end;
			end;
		end;
	end;
run;

data id_source_N;
	set id_source_N;
	if sum(of source:)>0;
run;

data analysis_data(drop=_type_);
	merge frame id_source_N;
	by source_ORS	source_PUB	source_PRIMHD	source_MHINC	source_INCP	source_SOC;
	if _N_ ne 1 and N=. then N=0;
run;

proc genmod data=analysis_data;
model n=source_ORS	source_PUB	source_PRIMHD	source_MHINC	source_INCP	source_SOC	/dist=poisson obstats;
output out=llmodel2 predicted=predicted;
run;

** jenner-check addition: print the fitted model's predicted cell counts (in place of
** the original workflow, which continues on to sum the predicted count for the
** all-sources-absent cell as the population size estimate);
proc print data=llmodel2(obs=15);
	var source_ORS source_PUB source_PRIMHD source_MHINC source_INCP source_SOC n predicted;
run;
