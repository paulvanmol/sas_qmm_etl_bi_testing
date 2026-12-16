/* ============================================================
   DEMO 03 - Data Quality Framework
   Module 2: ETL Testing
   Workshop: SAS QMM ETL & BI Testing Workshop
   Platform: SAS 9.4
   ============================================================ */

options fullstimer;

/* ============================================================
   STEP 1 - SETUP
   ============================================================ */

data WORK.DQ_TEST_CARS;
    set SASHELP.CARS;

    /* Completeness */
    if _n_ = 1 then Make = '';

    /* Accuracy */
    if _n_ = 2 then MSRP = -999;
    if _n_ = 3 then MSRP = 9999999;

    /* Validity */
    if _n_ = 4 then Cylinders = 99;

    /* Uniqueness */
    if _n_ in (5,6) then do;
        Make = 'DQTEST';
        Model = 'DuplicateCar';
    end;

    /* Invalid MPG */
    if _n_ = 7 then MPG_City = 999;

    /* Consistency */
    if _n_ = 8 then Invoice = MSRP * 1.5;
run;


/* ============================================================
   STEP 2 - CREATE AUDIT TABLES
   ============================================================ */

proc sql;
    create table WORK.DQ_AUDIT_LOG
    (
        run_id char(20),
        table_name char(50),
        column_name char(50),
        dq_dimension char(20),
        rule_name char(100),
        total_rows num,
        fail_count num,
        pass_rate_pct num,
        threshold_pct num,
        status char(4),
        run_datetime num format=datetime20.
    );

    create table WORK.DQ_EXCEPTIONS
    (
        run_id char(20),
        table_name char(50),
        row_id num,
        column_name char(50),
        dq_dimension char(20),
        rule_name char(100),
        actual_value char(200),
        run_datetime num format=datetime20.
    );
quit;

/* Compact execution identifier */
%let run_id=DQ_%sysfunc(putn(%sysfunc(datetime()),hex16.));


/* ============================================================
   STEP 3 - COMMON AUDIT MACRO
   ============================================================ */

%macro dq_audit(
    tbl=,
    col=,
    dimension=,
    rule=,
    total=,
    fails=,
    threshold=
);

    %local pass_rate status;

    %if %sysevalf(&total > 0) %then %do;
        %let pass_rate=%sysevalf(
            ((&total - &fails) / &total) * 100
        );
    %end;
    %else %do;
        %let pass_rate=0;
    %end;

    %let status=FAIL;

    %if %sysevalf(&total > 0) %then %do;
        %if %sysevalf(&pass_rate >= &threshold) %then %do;
            %let status=PASS;
        %end;
    %end;

  /* Create one audit record */

data WORK._DQ_AUDIT_ROW;

    length
        run_id       $20
        table_name   $50
        column_name  $50
        dq_dimension $20
        rule_name    $100
        status       $4
    ;

    format run_datetime datetime20.;

    run_id       = "&run_id";
    table_name   = "&tbl";
    column_name  = "&col";
    dq_dimension = "&dimension";
    rule_name    = "&rule";

    total_rows    = &total;
    fail_count    = &fails;
    pass_rate_pct = &pass_rate;
    threshold_pct = &threshold;

    status = "&status";

    run_datetime = datetime();

    output;

run;


/* Append to central audit log */

proc append
    base=WORK.DQ_AUDIT_LOG
    data=WORK._DQ_AUDIT_ROW;
run;

    %put NOTE: DQ [&dimension] &col - Fails=&fails;
    %put NOTE: Pass rate=&pass_rate percent - Status=&status;

%mend dq_audit;


/* ============================================================
   STEP 4 - COMPLETENESS
   ============================================================ */

%macro dq_completeness(
    lib=WORK,
    tbl=DQ_TEST_CARS,
    col=Make,
    threshold=100
);

    %local total fails;

    proc sql noprint;
        select count(*),
               coalesce(sum(missing(&col)),0)
        into :total trimmed,
             :fails trimmed
        from &lib..&tbl;
    quit;

    %dq_audit(
        tbl=&tbl,
        col=&col,
        dimension=Completeness,
        rule=NOT MISSING &col,
        total=&total,
        fails=&fails,
        threshold=&threshold
    );

%mend dq_completeness;


/* ============================================================
   STEP 5 - ACCURACY RANGE
   ============================================================ */

%macro dq_accuracy_range(
    lib=WORK,
    tbl=DQ_TEST_CARS,
    col=MSRP,
    min_val=1,
    max_val=500000,
    threshold=99
);

    %local total fails;

    proc sql noprint;
        select count(*),
               coalesce(sum(
                   case
                       when missing(&col)
                         or &col < &min_val
                         or &col > &max_val
                       then 1
                       else 0
                   end
               ),0)
        into :total trimmed,
             :fails trimmed
        from &lib..&tbl;
    quit;

    %dq_audit(
        tbl=&tbl,
        col=&col,
        dimension=Accuracy,
        rule=&col between &min_val and &max_val,
        total=&total,
        fails=&fails,
        threshold=&threshold
    );

%mend dq_accuracy_range;


/* ============================================================
   STEP 6 - VALIDITY DOMAIN
   ============================================================ */

%macro dq_validity_domain(
    lib=WORK,
    tbl=DQ_TEST_CARS,
    col=Cylinders,
    domain=%str(3,4,5,6,8,10,12),
    threshold=99
);

    %local total fails;

    proc sql noprint;
        select count(*),
               coalesce(sum(
                   case
                       when missing(&col)
                         or &col not in (&domain)
                       then 1
                       else 0
                   end
               ),0)
        into :total trimmed,
             :fails trimmed
        from &lib..&tbl;
    quit;

    /*
       Do not pass the comma-separated domain to another
       macro as an unquoted parameter.
    */

    %dq_audit(
        tbl=&tbl,
        col=&col,
        dimension=Validity,
        rule=Allowed domain for &col,
        total=&total,
        fails=&fails,
        threshold=&threshold
    );

%mend dq_validity_domain;


/* ============================================================
   STEP 7 - UNIQUENESS
   ============================================================ */

%macro dq_uniqueness(
    lib=WORK,
    tbl=DQ_TEST_CARS,
    keys=Make Model,
    threshold=100
);

    %local total fails key_list;

    %let key_list=%sysfunc(compbl(&keys));
    %let key_list=%sysfunc(tranwrd(
        %superq(key_list),
        %str( ),
        %str(,)
    ));

    proc sql noprint;

        select count(*)
        into :total trimmed
        from &lib..&tbl;

        /*
           Count excess duplicate records.
           A group of 3 records contributes 2 failures.
        */

        select coalesce(sum(cnt - 1),0)
        into :fails trimmed
        from
        (
            select count(*) as cnt
            from &lib..&tbl
            group by &key_list
            having calculated cnt > 1
        );

    quit;

    %dq_audit(
        tbl=&tbl,
        col=&keys,
        dimension=Uniqueness,
        rule=Unique composite key,
        total=&total,
        fails=&fails,
        threshold=&threshold
    );

%mend dq_uniqueness;


/* ============================================================
   STEP 8 - CONSISTENCY
   ============================================================ */

%macro dq_consistency(
    lib=WORK,
    tbl=DQ_TEST_CARS,
    rule=%str(Invoice <= MSRP),
    rule_name=Invoice not greater than MSRP,
    threshold=100
);

    %local total fails;

    proc sql noprint;

        select count(*),
               coalesce(sum(
                   case
                       when missing(Invoice)
                         or missing(MSRP)
                         or not (&rule)
                       then 1
                       else 0
                   end
               ),0)
        into :total trimmed,
             :fails trimmed
        from &lib..&tbl;

    quit;

    %dq_audit(
        tbl=&tbl,
        col=Invoice vs MSRP,
        dimension=Consistency,
        rule=&rule_name,
        total=&total,
        fails=&fails,
        threshold=&threshold
    );

%mend dq_consistency;


/* ============================================================
   STEP 9 - RUN ALL CHECKS
   ============================================================ */

%put NOTE: === RUNNING DATA QUALITY FRAMEWORK ===;

%dq_completeness(
    col=Make,
    threshold=100
);

%dq_completeness(
    col=Model,
    threshold=100
);

%dq_completeness(
    col=Origin,
    threshold=100
);

%dq_accuracy_range(
    col=MSRP,
    min_val=1,
    max_val=500000,
    threshold=99
);

%dq_accuracy_range(
    col=MPG_City,
    min_val=5,
    max_val=150,
    threshold=99
);

%dq_accuracy_range(
    col=Cylinders,
    min_val=2,
    max_val=16,
    threshold=99
);

%dq_validity_domain(
    col=Cylinders,
    domain=%str(3,4,5,6,8,10,12),
    threshold=99
);

%dq_validity_domain(
    col=Origin,
    domain=%str('Asia','Europe','USA'),
    threshold=100
);

%dq_uniqueness(
    keys=Make Model,
    threshold=100
);

%dq_consistency(
    rule=%str(Invoice <= MSRP),
    rule_name=Invoice not greater than MSRP,
    threshold=100
);


/* ============================================================
   STEP 10 - AUDIT REPORT
   ============================================================ */

title "Data Quality Audit Log - Run ID: &run_id";

proc print data=WORK.DQ_AUDIT_LOG noobs;
    var table_name
        column_name
        dq_dimension
        rule_name
        total_rows
        fail_count
        pass_rate_pct
        threshold_pct
        status;

    format pass_rate_pct threshold_pct 8.2;
run;

title;


/* ============================================================
   STEP 11 - PASS/FAIL SUMMARY
   ============================================================ */

title "DQ Summary - Pass/Fail Count";

proc sql;
    select status,
           count(*) as checks,
           sum(fail_count) as total_failures
    from WORK.DQ_AUDIT_LOG
    group by status;
quit;

title;

%put NOTE: === DEMO 03 COMPLETE ===;