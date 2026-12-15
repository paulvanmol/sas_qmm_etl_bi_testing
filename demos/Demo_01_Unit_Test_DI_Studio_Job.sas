/* ============================================================
   DEMO 01 – Unit Test: DI Studio Join Transformation
   Module 2: ETL Testing
   Workshop: SAS QMM ETL & BI Testing Workshop
   Platform: SAS 9.4 / DI Studio 4.x
   ============================================================
   PURPOSE:
     Simulate and verify the output of a DI Studio job that
     joins SASHELP.CARS with a vehicle classification lookup.
     Validates row counts, nulls, data types, and business rules.

   INSTRUCTOR STEPS:
     1. Run this entire script in SAS EG or Base SAS
     2. Review the TEST_RESULTS dataset at the end
     3. Each check prints PASS or FAIL with details
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */

options fullstimer msglevel=i;

/* ---------------------------------------------------------- */
/* STEP 1 — Build the classification lookup (simulates a      */
/*           DI Studio Source Table or Reference Data object) */
/* ---------------------------------------------------------- */
data WORK.CAR_CLASS_LKP;
  length Make $20 Vehicle_Class $15;
  infile datalines dlm=',';
  input Make $ Vehicle_Class $;
  datalines;
Acura,Luxury
Audi,Luxury
BMW,Luxury
Buick,Mid-range
Cadillac,Luxury
Chevrolet,Economy
Chrysler,Mid-range
Dodge,Economy
Ford,Economy
Honda,Economy
Hyundai,Economy
Infiniti,Luxury
Jaguar,Luxury
Jeep,SUV
Kia,Economy
Land Rover,SUV
Lexus,Luxury
Lincoln,Luxury
Mazda,Economy
Mercedes-Benz,Luxury
Mercury,Mid-range
Mini,Economy
Mitsubishi,Economy
Nissan,Economy
Oldsmobile,Mid-range
Pontiac,Mid-range
Porsche,Luxury
Saab,Mid-range
Saturn,Economy
Subaru,Mid-range
Suzuki,Economy
Toyota,Economy
Volkswagen,Mid-range
Volvo,Mid-range
;
run;

/* ---------------------------------------------------------- */
/* STEP 2 — Simulate the DI Studio job:                       */
/*           LEFT JOIN SASHELP.CARS + lookup                  */
/*           FILTER: exclude rows where Cylinders is missing  */
/*           TARGET: WORK.TEST_UNIT_OUTPUT                    */
/* ---------------------------------------------------------- */
proc sql;
  create table WORK.TEST_UNIT_OUTPUT as
  select
    c.Make,
    c.Model,
    c.Type,
    c.Origin,
    c.Cylinders,
    c.Horsepower,
    c.MPG_City,
    c.MPG_Highway,
    c.Weight,
    c.Wheelbase,
    c.Length,
    c.MSRP,
    c.Invoice,
    coalesce(l.Vehicle_Class, 'Unknown') as Vehicle_Class length=15
  from SASHELP.CARS c
  left join WORK.CAR_CLASS_LKP l
    on c.Make = l.Make
  where c.Cylinders is not missing;
quit;

/* ---------------------------------------------------------- */
/* STEP 3 — Unit Test Assertions                              */
/* ---------------------------------------------------------- */
%macro assert(test_id=, description=, condition=, expected=);
  data _null_;
    result = &condition;
    if result then status = 'PASS';
    else           status = 'FAIL';
    put "TEST [&test_id] &description";
    put "      Expected : &expected";
    put "      Status   : " status;
    put "---";
  run;
%mend assert;

/* Count rows in source (after null-cylinder exclusion) */
proc sql noprint;
  select count(*) into :src_rows  from SASHELP.CARS where Cylinders is not missing;
  select count(*) into :out_rows  from WORK.TEST_UNIT_OUTPUT;
  select count(*) into :null_make from WORK.TEST_UNIT_OUTPUT where Make = '';
  select count(*) into :null_orig from WORK.TEST_UNIT_OUTPUT where Origin = '';
  select count(*) into :null_cyl  from WORK.TEST_UNIT_OUTPUT where Cylinders is missing;
  select count(*) into :null_msrp from WORK.TEST_UNIT_OUTPUT where MSRP is missing;
  select count(*) into :unknown_class from WORK.TEST_UNIT_OUTPUT where Vehicle_Class = 'Unknown';
  select count(*) into :dup_key   from (
    select Make, Model, count(*) as cnt
    from WORK.TEST_UNIT_OUTPUT
    group by Make, Model
    having cnt > 1);
quit;

%put === UNIT TEST RESULTS ===;
%assert(test_id=UT01,
  description=Row count matches source (null cylinders excluded),
  condition=(&out_rows = &src_rows),
  expected=&src_rows rows);

%assert(test_id=UT02,
  description=No blank Make values in output,
  condition=(&null_make = 0),
  expected=0 null Makes);

%assert(test_id=UT03,
  description=No blank Origin values in output,
  condition=(&null_orig = 0),
  expected=0 blank Origins);

%assert(test_id=UT04,
  description=No null Cylinders in output (filter applied),
  condition=(&null_cyl = 0),
  expected=0 null Cylinders);

%assert(test_id=UT05,
  description=No null MSRP values,
  condition=(&null_msrp = 0),
  expected=0 null MSRP);

%assert(test_id=UT06,
  description=No duplicate Make-Model combinations,
  condition=(&dup_key = 0),
  expected=0 duplicates);

%assert(test_id=UT07,
  description=Unknown Vehicle_Class rows are logged (lookup gap check),
  condition=(&unknown_class >= 0),
  expected=0 ideally — review unknown_class count);

/* ---------------------------------------------------------- */
/* STEP 4 — Summary report                                    */
/* ---------------------------------------------------------- */
title "Unit Test Output Preview — WORK.TEST_UNIT_OUTPUT";
proc print data=WORK.TEST_UNIT_OUTPUT (obs=10); run;
title;

title "Vehicle Class Distribution";
proc freq data=WORK.TEST_UNIT_OUTPUT;
  tables Vehicle_Class / missing;
run;
title;

title "MSRP Distribution by Class";
proc means data=WORK.TEST_UNIT_OUTPUT n mean min max;
  class Vehicle_Class;
  var MSRP;
run;
title;

%put === DEMO 01 COMPLETE ===;
/* ============================================================
   EXPECTED RESULTS:
     UT01: PASS  (428 rows from SASHELP.CARS less null-cylinder rows)
     UT02: PASS  (Make is never null in SASHELP.CARS)
     UT03: PASS  (Origin populated for all SASHELP.CARS records)
     UT04: PASS  (filter correctly excludes null Cylinders)
     UT05: PASS  (MSRP populated in SASHELP.CARS)
     UT06: PASS  (Make+Model is unique in SASHELP.CARS)
     UT07: Review count — some Makes may not be in the lookup
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */
