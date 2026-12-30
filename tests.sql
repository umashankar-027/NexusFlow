-- Functional test cases (do not run until schema compiles; no personal/production data).
insert into nxf_runs(flow_code,request_payload) select flow_code,example_payload from nxf_flows where flow_code='ORDER_DISCOUNT';
insert into nxf_runs(flow_code,request_payload) select flow_code,example_payload from nxf_flows where flow_code='SOAP_BONUS';
insert into nxf_runs(flow_code,request_payload) select flow_code,example_payload from nxf_flows where flow_code='XML_CLAIM';
insert into nxf_runs(flow_code,request_payload) values ('ORDER_DISCOUNT','{"orderId":"DEMO-002","amount":-100}');
commit;
select run_id,flow_name,run_status,step_trace,error_message,response_payload from nxf_run_monitor order by run_id;
select * from nxf_summary;
-- Expected: 3 successes, 1 failed validation. Weather REST is a separate opt-in live request.
