/*=====================================================================
  SAS QMM & Visual Analytics Testing Workshop - Demo programs
  Platform : SAS 9.4 (DI Studio user-written code / SAS Enterprise
             Guide / SAS Studio), SAS LASR Analytic Server, VA 7.5
  Sections : 00 synthetic data with planted defects
             02 %recon reconciliation macro
             03 data-quality monitoring table
             04 LASR validation & aggregation checks
             08 export reconciliation
  Adapt    : library paths, LASR host/port/tag, file locations
=====================================================================*/

%let root   = /workshop/qmm;          /* <-- adapt */
%let nrows  = 50000;                  /* 50000 functional, 10000000 perf */
%let run_id = %sysfunc(datetime(), b8601dt15.);

options fullstimer mprint;
libname src  "&root/source";
libname mart "&root/mart";
libname ctl  "&root/control";

/*---------------------------------------------------------------------
  00  Synthetic source data with planted defects
---------------------------------------------------------------------*/
data src.organisations;
   length org_id $4 org_name $20 region $10 rls_group $20;
   input org_id $ org_name $ region $ rls_group $;
   datalines;
O001 North_Hospital North VA_ORG_NORTH
O002 South_Clinic   South VA_ORG_SOUTH
O003 East_Centre    East  VA_ORG_EAST
O004 West_Unit      West  VA_ORG_WEST
;
run;

data src.categories;
   length cat_cd $3 cat_desc $20;
   input cat_cd $ cat_desc $;
   datalines;
A01 Consultation
B02 Procedure
C03 Medication
D04 Imaging
;
run;

data src.transactions(drop=i r);
   length trx_id 8 org_id $4 cat_cd $3 status $1;
   format trx_date date9. amount comma12.2;
   call streaminit(2026);
   do i = 1 to &nrows;
      trx_id   = i;
      r        = rand('uniform');
      org_id   = cats('O00', ceil(rand('uniform')*4));
      cat_cd   = choosec(ceil(rand('uniform')*4),'A01','B02','C03','D04');
      trx_date = intnx('month','01JAN2026'd, floor(rand('uniform')*6), 'b')
                 + floor(rand('uniform')*28);
      amount   = round(rand('lognormal', 4, 0.8), 0.01);
      status   = ifc(r < 0.03, 'C', 'A');           /* 3% cancelled */
      output;
   end;
   /* --- planted data defects --- */
   trx_id=5;          org_id='O001'; cat_cd='A01'; trx_date='15MAR2026'd; amount=120; status='A'; output; /* duplicate key   */
   trx_id=&nrows+1;   org_id='O999'; cat_cd='A01'; trx_date='15MAR2026'd; amount=80;  status='A'; output; /* unknown org     */
   trx_id=&nrows+2;   org_id='O002'; cat_cd='Z99'; trx_date='15MAR2026'd; amount=50;  status='A'; output; /* invalid category*/
   trx_id=&nrows+3;   org_id='O003'; cat_cd='B02'; trx_date='15MAR2026'd; amount=-25; status='A'; output; /* negative amount */
   trx_id=&nrows+4;   org_id=' ';    cat_cd='C03'; trx_date='31MAR2026'd; amount=60;  status='A'; output; /* missing org     */
run;

/* Boundary rows for display-rule testing (rate per org vs 95% target) */
data src.org_rates;
   length org_id $4;
   input org_id $ completion_rate;
   format completion_rate percent8.2;
   datalines;
O001 0.9499
O002 0.9500
O003 0.9501
O004 .
;
run;

/*---------------------------------------------------------------------
  Reference "ETL": validate -> reject -> mart (what the DI job does)
---------------------------------------------------------------------*/
proc sort data=src.transactions out=work.trx_sorted;
   by trx_id;
run;

data mart.fact_trx(drop=_dup)
     mart.reject_trx(keep=trx_id org_id cat_cd amount reject_reason);
   if _n_=1 then do;
      declare hash o(dataset:'src.organisations'); o.defineKey('org_id'); o.defineDone();
      declare hash c(dataset:'src.categories');    c.defineKey('cat_cd'); c.defineDone();
   end;
   set work.trx_sorted;
   by trx_id;
   length reject_reason $30;
   _dup = not first.trx_id;
   if      missing(org_id)      then reject_reason='MISSING_ORG';
   else if o.find() ne 0        then reject_reason='UNKNOWN_ORG';
   else if c.find() ne 0        then reject_reason='INVALID_CATEGORY';
   else if amount < 0           then reject_reason='NEGATIVE_AMOUNT';
   else if _dup                 then reject_reason='DUPLICATE_KEY';
   if missing(reject_reason) then do;
      run_id  = "&run_id";
      load_dttm = datetime(); format load_dttm datetime20.;
      output mart.fact_trx;
   end;
   else output mart.reject_trx;
run;

/*---------------------------------------------------------------------
  02  %recon - generic reconciliation macro (source vs target)
      Writes one record per check to CTL.RECON_CONTROL
---------------------------------------------------------------------*/
%macro recon(src=, tgt=, rej=, key=, measure=, by=, tol=0.01,
             stage=, run_id=&run_id);
   %local rejrows rejsum;
   %let rejrows=0; %let rejsum=0;

   proc sql noprint;
      create table work._s as
      select count(*) as rows, count(distinct &key) as keys,
             sum(&measure) as total from &src;
      create table work._t as
      select count(*) as rows, count(distinct &key) as keys,
             sum(&measure) as total, nmiss(&key) as miss_key from &tgt;
      %if %length(&rej) %then %do;
         select count(*), coalesce(sum(&measure),0)
           into :rejrows trimmed, :rejsum trimmed from &rej;
      %end;
   quit;

   data work._chk;
      length run_id $20 stage $30 check_name $30 status $4;
      merge work._s(rename=(rows=s_rows keys=s_keys total=s_total))
            work._t(rename=(rows=t_rows keys=t_keys total=t_total));
      run_id="&run_id"; stage="&stage"; check_dttm=datetime();
      format check_dttm datetime20.;

      check_name='ROW_BALANCE';
      expected=s_rows; actual=t_rows+&rejrows; difference=actual-expected;
      status=ifc(difference=0,'PASS','FAIL'); output;

      check_name='UNIQUE_KEY';
      expected=t_rows; actual=t_keys; difference=actual-expected;
      status=ifc(difference=0,'PASS','FAIL'); output;

      check_name='MISSING_KEY';
      expected=0; actual=miss_key; difference=actual;
      status=ifc(difference=0,'PASS','FAIL'); output;

      check_name='MEASURE_BALANCE';
      expected=s_total; actual=t_total+&rejsum; difference=round(actual-expected,0.0001);
      status=ifc(abs(difference)<=&tol,'PASS','FAIL'); output;
      keep run_id stage check_name expected actual difference status check_dttm;
   run;

   proc append base=ctl.recon_control data=work._chk force; run;

   /* Locate differences by group */
   %if %length(&by) %then %do;
      proc summary data=&src nway; class &by; var &measure;
         output out=work._sby(drop=_type_ rename=(_freq_=rows)) sum=total; run;
      proc summary data=&tgt nway; class &by; var &measure;
         output out=work._tby(drop=_type_ rename=(_freq_=rows)) sum=total; run;
      title "Recon &stage by &by : &src vs &tgt";
      proc compare base=work._sby compare=work._tby criterion=&tol listall;
         id &by;
      run;
      title;
   %end;

   title "Recon &stage - run &run_id";
   proc print data=work._chk noobs; run;
   title;
%mend recon;

/* Demo D2: source -> mart (expect PASS with rejects accounted for) */
%recon(src=src.transactions, tgt=mart.fact_trx, rej=mart.reject_trx,
       key=trx_id, measure=amount, by=org_id, stage=SOURCE_TO_MART);

/*---------------------------------------------------------------------
  03  Data-quality monitoring table (30 days of simulated history)
---------------------------------------------------------------------*/
data ctl.dq_history;
   length rule_id $8 dimension $15 owner $20;
   format run_date date9. pass_rate percent8.2;
   call streaminit(7);
   do run_date = today()-29 to today();
      do rule_id='DQ01','DQ02','DQ03','DQ04';
         select(rule_id);
            when('DQ01') do; dimension='Completeness'; owner='Finance data owner'; end;
            when('DQ02') do; dimension='Validity';     owner='Finance data owner'; end;
            when('DQ03') do; dimension='Uniqueness';   owner='ETL lead';           end;
            otherwise    do; dimension='Timeliness';   owner='Platform admin';     end;
         end;
         threshold = 0.995;
         pass_rate = min(1, 0.997 + rand('normal',0,0.001));
         if rule_id='DQ03' and run_date=today()-6 then pass_rate=0.981; /* planted breach */
         status = ifc(pass_rate>=threshold,'GREEN', ifc(pass_rate>=0.98,'AMBER','RED'));
         output;
      end;
   end;
run;

title "DQ breaches in last 30 days";
proc print data=ctl.dq_history noobs;
   where status ne 'GREEN';
run;
title;

/*---------------------------------------------------------------------
  04  LASR validation & aggregation checks
      Requires the mart table loaded to LASR (DI Studio LASR loader
      or autoload). Host / port / tag from SAS Management Console.
---------------------------------------------------------------------*/
%let lasr_host = lasr.example.com;   /* <-- adapt */
%let lasr_port = 10011;              /* <-- adapt */
%let lasr_tag  = VAPUBLIC;           /* <-- adapt */

libname lasrlib sasiola host="&lasr_host" port=&lasr_port tag="&lasr_tag";

/* 1. Right table? size, columns, load time */
proc imstat;
   table lasrlib.fact_trx;
   tableinfo;
   columninfo;
quit;

/* 2-3. Complete and in balance? same macro, next layer */
%recon(src=mart.fact_trx, tgt=lasrlib.fact_trx,
       key=trx_id, measure=amount, by=org_id, stage=MART_TO_LASR);

/* Aggregation checks: reproduce VA objects with explicit context   */
/* KPI-01: distinct transactions, March 2026, active only           */
proc sql;
   title "KPI-01 expected value (compare with VA KPI tile)";
   select count(*)               as row_count,
          count(distinct trx_id) as distinct_trx,
          sum(amount)            as total_amount format=comma14.2
   from lasrlib.fact_trx
   where status='A' and trx_date between '01MAR2026'd and '31MAR2026'd;
quit;

/* Bar chart by category + crosstab totals by region */
proc sql;
   create table work.exp_by_region_cat as
   select o.region, f.cat_cd, count(*) as n, sum(f.amount) as amount
   from mart.fact_trx f join src.organisations o on f.org_id=o.org_id
   where f.status='A'
   group by o.region, f.cat_cd;
quit;
proc means data=work.exp_by_region_cat sum maxdec=2;
   class region cat_cd; types () region cat_cd; var n amount;
   title "Expected crosstab subtotals and grand total";
run;

/* Average-of-averages pitfall */
proc sql;
   title "Weighted average vs average of org averages";
   select sum(amount)/count(*) as weighted_avg format=10.2
   from mart.fact_trx where status='A';
   select mean(avg_amt) as avg_of_avgs format=10.2
   from (select org_id, mean(amount) as avg_amt
         from mart.fact_trx where status='A' group by org_id);
quit;
title;

/*---------------------------------------------------------------------
  08  Export reconciliation: VA Excel export vs expected
      Save the export from VA as &root/exports/TC042_userB.xlsx
---------------------------------------------------------------------*/
proc import datafile="&root/exports/TC042_userB.xlsx"
     out=work.va_export dbms=xlsx replace;
   getnames=yes;
run;

proc contents data=work.va_export varnum;
   title "Exported columns - check for restricted columns";
run;

proc sql;
   create table work.expected_userB as
   select f.cat_cd, sum(f.amount) as amount
   from mart.fact_trx f join src.organisations o on f.org_id=o.org_id
   where o.rls_group='VA_ORG_SOUTH' and f.status='A'
   group by f.cat_cd order by f.cat_cd;
quit;

proc sort data=work.va_export; by cat_cd; run;   /* adapt to exported column names */
proc compare base=work.expected_userB compare=work.va_export
             criterion=0.01 listall;
   id cat_cd;
   title "TC-042 export for User B vs expected (South only)";
run;
title;
