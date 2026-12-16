/* ============================================================
   SASUNIT — PRODUCTION-RECOMMENDED OPEN-SOURCE TESTING FRAMEWORK
   ==============================================================

   SASUnit is the production-recommended open-source unit-testing
   framework for SAS 9.  It provides a full test runner, HTML
   reports, and native JUnit XML output — no custom XML generation
   required.

   Where to get it:
     https://github.com/HMS-Analytical-Software/SASUnit
     License: GNU General Public License (GPL)

   About this demo:
     This file implements a lightweight custom harness (%assert_init,
     %assert, %assert_finish) that mimics SASUnit JUnit XML output.
     It is suitable for workshops where SASUnit is not installed.
     For production use, replace the custom macros with their SASUnit
     equivalents (see the SASUNIT QUICK-START section at the bottom).

   SASUnit organises tests as:
     Test Suite -> Test Scenario -> Test Case

   SASUnit generates junit.xml natively — no custom XML DATA step
   code is needed.

   Recommended Jenkins visualisation:
     Install the Blue Ocean plugin for a graphical pipeline and
     test-result view that maps directly to SASUnit's output.

   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */

/* ============================================================
   Demo 09 — SAS Unit Test Harness
   %assert macro framework with JUnit XML output
   SAS 9.4 | QMM Workshop Module 10
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */

/* ============================================================
   1. Macro definitions
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */
%macro assert_init(
    suite_name=SAS_Unit_Tests,
    output_dir=D:\Workshop\sas_qmm_etl_bi_testing\test_results\unit
);

    %global _ASSERT_SUITE_NAME_
            _ASSERT_OUTPUT_DIR_
            _ASSERT_PASS_COUNT_
            _ASSERT_FAIL_COUNT_
            _ASSERT_START_TIME_;

    %let _ASSERT_SUITE_NAME_=&suite_name;
    %let _ASSERT_OUTPUT_DIR_=&output_dir;
    %let _ASSERT_PASS_COUNT_=0;
    %let _ASSERT_FAIL_COUNT_=0;
    %let _ASSERT_START_TIME_=%sysfunc(datetime());

    /* Create directory if its parent already exists */
    options dlcreatedir;

    libname _outdir "&output_dir";
    libname _outdir clear;

    /* Initialize test results */

    data WORK._ASSERT_RESULTS;
        length test_name $200
               message $1000
               status $4;

        stop;
    run;

    %put NOTE: Assertion framework initialized.;
    %put NOTE: Suite: &suite_name;
    %put NOTE: Output: &output_dir;

%mend assert_init;


/* ------------------------------------------------------------ */
/* Helper: XML-escape a string stored in a macro variable       */
/* Returns the escaped value via macro variable _XML_ESC_OUT_   */
/* ------------------------------------------------------------ */
%macro _xml_escape(inval);
    /* Work inside a data step to leverage tranwrd */
    %global _XML_ESC_OUT_;
    data _null_;
        length _v $32767;
        _v = symget('_XML_ESC_WORK_');
        /* Order matters: escape & first */
        _v = tranwrd(_v, '&',  '&amp;');
        _v = tranwrd(_v, '<',  '&lt;');
        _v = tranwrd(_v, '>',  '&gt;');
        _v = tranwrd(_v, '"',  '&quot;');
        call symputx('_XML_ESC_OUT_', _v, 'G');
    run;
%mend _xml_escape;


%macro assert(
    test_name=,
    condition=,
    message=
);

    %local _result_;

    /* Evaluate the assertion */

    %let _result_=%sysevalf(&condition,boolean);

    %if &_result_=1 %then %do;

        %let _ASSERT_PASS_COUNT_=
            %eval(&_ASSERT_PASS_COUNT_+1);

    %end;
    %else %do;

        %let _ASSERT_FAIL_COUNT_=
            %eval(&_ASSERT_FAIL_COUNT_+1);

    %end;

    /* Store result in a SAS dataset */

    data WORK._ASSERT_ROW;

        length test_name $200
               message $1000
               status $4;

        test_name = symget('test_name');
        message   = symget('message');

        if &_result_=1 then status='PASS';
        else status='FAIL';

        output;

    run;

    proc append
        base=WORK._ASSERT_RESULTS
        data=WORK._ASSERT_ROW;
    run;

    %if &_result_=1 %then %do;
        %put NOTE: TEST PASS: &test_name;
    %end;
    %else %do;
        %put ERROR: TEST FAIL: &test_name;
        %put ERROR: &message;
    %end;

%mend assert;

%macro assert_finish;

    %local _total_tests_
           _elapsed_time_
           _outfile_;

    %let _total_tests_=
        %eval(&_ASSERT_PASS_COUNT_+&_ASSERT_FAIL_COUNT_);

    %let _elapsed_time_=
        %sysevalf(
            %sysfunc(datetime())-&_ASSERT_START_TIME_
        );

    %let _outfile_=&_ASSERT_OUTPUT_DIR_.\test_results.xml;

    /* Write XML header */

    data _null_;

        file "&_outfile_"
            encoding='utf-8'
            lrecl=32767;

        length suite_name $1000
               line $32767;

        suite_name=symget('_ASSERT_SUITE_NAME_');

        suite_name=tranwrd(suite_name,'&','&amp;');
        suite_name=tranwrd(suite_name,'<','&lt;');
        suite_name=tranwrd(suite_name,'>','&gt;');
        suite_name=tranwrd(suite_name,'"','&quot;');

        put '<?xml version="1.0" encoding="UTF-8"?>';

        line=cats(
            '<testsuite name="',
            trim(suite_name),
            '" tests="',
            "&_total_tests_",
            '" failures="',
            "&_ASSERT_FAIL_COUNT_",
            '" errors="0" time="',
            "&_elapsed_time_",
            '">'
        );

        put line;

    run;

    /* Write individual test cases */

    data _null_;

        set WORK._ASSERT_RESULTS;

        file "&_outfile_"
            mod
            encoding='utf-8'
            lrecl=32767;

        length xml_name $2000
               xml_message $6000
               line $16000;

        xml_name=strip(test_name);
        xml_message=strip(message);

        /* XML escaping */

        xml_name=tranwrd(xml_name,'&','&amp;');
        xml_name=tranwrd(xml_name,'<','&lt;');
        xml_name=tranwrd(xml_name,'>','&gt;');
        xml_name=tranwrd(xml_name,'"','&quot;');
        xml_name=tranwrd(xml_name,"'",'&apos;');

        xml_message=tranwrd(xml_message,'&','&amp;');
        xml_message=tranwrd(xml_message,'<','&lt;');
        xml_message=tranwrd(xml_message,'>','&gt;');
        xml_message=tranwrd(xml_message,'"','&quot;');
        xml_message=tranwrd(xml_message,"'",'&apos;');

        if status='PASS' then do;

            line=cats(
                '<testcase name="',
                trim(xml_name),
                '" time="0"/>'
            );

            put line;

        end;
        else do;

            line=cats(
                '<testcase name="',
                trim(xml_name),
                '" time="0">'
            );

            put line;

            line=cats(
                '<failure message="',
                trim(xml_message),
                '"/>'
            );

            put line;

            put '</testcase>';

        end;

    run;

    /* Close XML */

    data _null_;

        file "&_outfile_"
            mod
            encoding='utf-8';

        put '</testsuite>';

    run;

    /* Summary */

    %put NOTE: ========================================;
    %put NOTE: UNIT TEST SUMMARY;
    %put NOTE: Suite: &_ASSERT_SUITE_NAME_;
    %put NOTE: Total: &_total_tests_;
    %put NOTE: Passed: &_ASSERT_PASS_COUNT_;
    %put NOTE: Failed: &_ASSERT_FAIL_COUNT_;
    %put NOTE: XML: &_outfile_;
    %put NOTE: ========================================;

%mend assert_finish;


/* ============================================================
   2. Run test suite
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */

%assert_init(suite_name=SASHELP_CARS_Tests, output_dir=D:\Workshop\sas_qmm_etl_bi_testing\test_results\unit);


/* ------------------------------------------------------------ */
/* Test 1 — Row count positive                                  */
/* Assert that SASHELP.CARS has more than 0 rows                */
/* ------------------------------------------------------------ */
proc sql noprint;
    select count(*) into :_t1_rowcount_ trimmed
    from sashelp.cars;
quit;

%assert(
    test_name = Row count positive,
    condition = &_t1_rowcount_ > 0,
    message   = SASHELP.CARS has 0 rows — dataset may be empty or missing
);


/* ------------------------------------------------------------ */
/* Test 2 — No null MAKE                                        */
/* Assert that no rows have a missing value for Make            */
/* ------------------------------------------------------------ */
proc sql noprint;
    select count(*) into :_t2_null_make_ trimmed
    from sashelp.cars
    where Make is null or Make = '';
quit;

%assert(
    test_name = No null MAKE,
    condition = &_t2_null_make_ = 0,
    message   = One or more rows in SASHELP.CARS have a missing Make value
);


/* ------------------------------------------------------------ */
/* Test 3 — MSRP positive                                       */
/* Assert that the minimum MSRP across all rows is > 0          */
/* ------------------------------------------------------------ */
proc sql noprint;
    select min(MSRP) into :_t3_min_msrp_ trimmed
    from sashelp.cars;
quit;

%assert(
    test_name = MSRP positive,
    condition = &_t3_min_msrp_ > 0,
    message   = Minimum MSRP is 0 or negative — data integrity issue detected
);


/* ------------------------------------------------------------ */
/* Test 4 — Known make present                                  */
/* Assert that at least one row has Make = 'Toyota'             */
/* ------------------------------------------------------------ */
proc sql noprint;
    select count(*) into :_t4_toyota_count_ trimmed
    from sashelp.cars
    where Make = 'Toyota';
quit;

%assert(
    test_name = Known make present (Toyota),
    condition = &_t4_toyota_count_ > 0,
    message   = No rows found with Make = Toyota in SASHELP.CARS
);


/* ------------------------------------------------------------ */
/* Test 5 — MPG range valid                                     */
/* Assert that max MPG_City < 200 (sanity check)                */
/* ------------------------------------------------------------ */
proc sql noprint;
    select max(MPG_City) into :_t5_max_mpg_ trimmed
    from sashelp.cars;
quit;

%assert(
    test_name = MPG City range valid,
    condition = &_t5_max_mpg_ < 200,
    message   = Maximum MPG_City is 200 or above — possible data corruption
);


/* ------------------------------------------------------------ */
/* Scenario 6 — Range boundary checks                          */
/* SASUnit equivalent: %assertXxx macros inside a %scenario    */
/* block in your SASUnit test scenario program.                 */
/* ------------------------------------------------------------ */

/* Test 6a — Minimum MSRP > 0                                  */
/* SASUnit equiv: %assertEquals(actual=&_t6a_min_msrp_,        */
/*                expected=>0, ...)                             */
proc sql noprint;
    select min(MSRP) into :_t6a_min_msrp_ trimmed
    from sashelp.cars;
quit;

%assert(
    test_name = Minimum MSRP greater than zero,
    condition = &_t6a_min_msrp_ > 0,
    message   = Minimum MSRP is 0 or negative in SASHELP.CARS — range boundary check failed
);


/* Test 6b — Maximum Cylinders <= 16                            */
/* SASUnit equiv: %assertEquals(actual=&_t6b_max_cyl_,         */
/*                expected=<=16, ...)                           */
proc sql noprint;
    select max(Cylinders) into :_t6b_max_cyl_ trimmed
    from sashelp.cars;
quit;

%assert(
    test_name = Maximum Cylinders at most 16,
    condition = &_t6b_max_cyl_ <= 16,
    message   = Maximum Cylinders exceeds 16 in SASHELP.CARS — implausible value detected
);


/* ------------------------------------------------------------ */
/* Finalise: write XML and print summary                        */
/* ------------------------------------------------------------ */
%assert_finish;


/* ============================================================
   SASUNIT QUICK-START (for production use)
   ============================================================

   Installation convention:
     SASUnit is typically installed at C:\SASUnit\ on a Windows
     SAS server.  Ensure the SASUnit\sas directory is on the
     SAS SASAUTOS path before running any SASUnit test program.

   SASUnit runner invocation (SAS batch, Windows):
     "D:\Program Files\SASHome\SASFoundation\9.4\sas.exe"  ^
         -sysin "C:\SASUnit\sas\sasunit\runner.sas"         ^
         -log   "C:\SASUnit\logs\runner.log"                ^
         -nosplash -nologo -icon

   Macro mapping — custom harness to SASUnit equivalents:

     Custom macro          SASUnit equivalent
     -------------------------------------------------------
     %assert_init(...)  -> %initSASUnit(...)
     %assert(...)       -> %assertXxx(...)   (e.g. %assertEquals,
                                               %assertLogMsg, etc.)
     %assert_finish     -> SASUnit runner handles teardown/XML/HTML
                           output automatically; no explicit call
                           required in the test program itself.

   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */
