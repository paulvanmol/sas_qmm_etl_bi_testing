/*Use git_clone() function to clone a repository and create the target directory*/
data _null_;
rc=git_clone("https://github.com/paulvanmol/sas_qmm_etl_bi_testing.git","d:\workshop\sas_qmm_etl_bi_testing"); 
run; 
