-- NexusFlow | Integration Studio. Oracle APEX learning workspace.
-- Run once in a fresh personal workspace. No production or personal data.
create table nxf_flows (
  flow_code varchar2(24) primary key,
  flow_name varchar2(100) not null,
  adapter_type varchar2(30) not null,
  description varchar2(500) not null,
  example_payload varchar2(4000),
  enabled char(1) default 'Y' not null check (enabled in ('Y','N'))
);

create table nxf_runs (
  run_id number generated always as identity primary key,
  flow_code varchar2(24) not null references nxf_flows(flow_code),
  request_payload varchar2(4000),
  response_payload clob,
  run_status varchar2(12) default 'PENDING' not null
    check (run_status in ('PENDING','SUCCESS','FAILED')),
  step_trace varchar2(1000),
  error_message varchar2(500),
  started_at timestamp with time zone default systimestamp not null,
  finished_at timestamp with time zone
);

create index nxf_runs_flow_idx on nxf_runs(flow_code,started_at);

insert into nxf_flows values ('ORDER_DISCOUNT','Order Discount','JSON / REST pattern','Validate amount and apply 5%, 10% or 20% discount. Local PL/SQL logic, REST-style JSON input.','{"orderId":"DEMO-001","amount":12000}','Y');
insert into nxf_flows values ('SOAP_BONUS','Bonus XML Transformation','SOAP XML pattern','Parse known SOAP envelope and calculate 20% bonus; return a SOAP XML response. Local PL/SQL, not a remote SOAP service.','<soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/"><soap:Body><CalculateBonus><EmployeeId>DEMO-EMP</EmployeeId><Salary>25000</Salary></CalculateBonus></soap:Body></soap:Envelope>','Y');
insert into nxf_flows values ('XML_CLAIM','XML to JSON Mapping','XML / JSON','Normalize a sample reimbursement claim XML into structured JSON.','<Claim><ClaimId>DEMO-CLAIM-01</ClaimId><Category>Travel</Category><Amount>1250</Amount></Claim>','Y');
insert into nxf_flows values ('WEATHER_REST','Live REST Feed','HTTPS REST','Fetch current weather from fixed Open-Meteo public endpoint for Chennai. No API key or private payload. No fallback to invented readings.','{}','Y');
commit;

create or replace package nxf_engine as
  procedure execute_flow(
    p_flow_code in varchar2,
    p_payload in varchar2,
    p_response out clob,
    p_status out varchar2,
    p_trace out varchar2,
    p_error out varchar2);
end nxf_engine;
/

create or replace package body nxf_engine as
  procedure execute_flow(
    p_flow_code in varchar2,
    p_payload in varchar2,
    p_response out clob,
    p_status out varchar2,
    p_trace out varchar2,
    p_error out varchar2) is
    l_enabled char(1);
    l_amount number;
    l_rate number;
    l_id varchar2(60);
    l_category varchar2(100);
    l_json json_object_t;
    l_xml xmltype;
    l_http clob;
  begin
    p_response := null;
    p_error := null;
    p_status := 'PENDING';
    p_trace := 'Received test payload';
    select enabled into l_enabled from nxf_flows where flow_code = p_flow_code;
    if l_enabled <> 'Y' then raise_application_error(-20001,'Flow is disabled'); end if;
    if p_payload is null or length(p_payload) > 4000 then
      raise_application_error(-20002,'Provide a non-sensitive test payload (max 4000 characters)');
    end if;
    if p_flow_code = 'ORDER_DISCOUNT' then
      l_json := json_object_t.parse(p_payload);
      l_json.on_error(1);
      l_id := l_json.get_string('orderId');
      l_amount := l_json.get_number('amount');
      if l_id is null or not regexp_like(l_id,'^DEMO-[A-Za-z0-9-]{1,40}$') or l_amount is null or l_amount <= 0 or l_amount > 10000000 then
        raise_application_error(-20003,'Use a DEMO order ID and a positive sample amount');
      end if;
      p_trace := p_trace || ' > Validated JSON > Applied rules';
      l_rate := case when l_amount >= 10000 then 20 when l_amount >= 5000 then 10 else 5 end;
      select json_object('orderId' value l_id, 'amount' value l_amount,
        'discountPercent' value l_rate, 'discount' value round(l_amount*l_rate/100,2),
        'netAmount' value round(l_amount*(1-l_rate/100),2) returning clob)
      into p_response from dual;
    elsif p_flow_code = 'SOAP_BONUS' or p_flow_code = 'XML_CLAIM' then
      -- Only simple known XML schemas, no DTD, processing instructions or external entities.
      if instr(p_payload,'<!') > 0 or instr(p_payload,'<?') > 0 then
        raise_application_error(-20004,'DTD and processing instructions are not allowed');
      end if;
      l_xml := xmltype(p_payload);
      if p_flow_code = 'SOAP_BONUS' then
        select x.employee_id,x.salary into l_id,l_amount
        from xmltable('/*[local-name()="Envelope"]/*[local-name()="Body"]/*[local-name()="CalculateBonus"]'
          passing l_xml columns employee_id varchar2(60) path 'EmployeeId/text()',
          salary number path 'Salary/text()') x;
        if l_id is null or not regexp_like(l_id,'^DEMO-[A-Za-z0-9-]{1,40}$') or l_amount is null or l_amount <= 0 or l_amount > 10000000 then
          raise_application_error(-20005,'Use a DEMO employee ID and positive illustrative salary');
        end if;
        p_trace := p_trace || ' > Parsed SOAP Body > Calculated bonus';
        select xmlserialize(document
          xmlelement("soap:Envelope", xmlattributes('http://schemas.xmlsoap.org/soap/envelope/' as "xmlns:soap"),
          xmlelement("soap:Body", xmlelement("CalculateBonusResponse",
            xmlelement("EmployeeId",l_id),xmlelement("Bonus",round(l_amount*.2,2))))) as clob)
          into p_response from dual;
      else
        select x.claim_id,x.category,x.amount into l_id,l_category,l_amount
        from xmltable('/Claim' passing l_xml columns claim_id varchar2(60) path 'ClaimId/text()',
          category varchar2(100) path 'Category/text()', amount number path 'Amount/text()') x;
        if l_id is null or not regexp_like(l_id,'^DEMO-[A-Za-z0-9-]{1,40}$') or l_category not in ('Travel','Accommodation','Meals','Other') or l_category is null or l_amount is null or l_amount <= 0 or l_amount > 10000000 then
          raise_application_error(-20006,'Use a DEMO claim ID, known category and positive amount');
        end if;
        p_trace := p_trace || ' > Parsed XML > Validated mapping';
        select json_object('claimId' value l_id,'category' value l_category,
          'amount' value l_amount,'currency' value 'INR' returning clob) into p_response from dual;
      end if;
    elsif p_flow_code = 'WEATHER_REST' then
      if trim(p_payload) <> '{}' then raise_application_error(-20007,'Use {} for the fixed public REST feed'); end if;
      p_trace := p_trace || ' > Called HTTPS public endpoint';
      l_http := apex_web_service.make_rest_request(
        p_url => 'https://api.open-meteo.com/v1/forecast?latitude=13.08&longitude=80.27&current=temperature_2m,wind_speed_10m&timezone=Asia%2FKolkata',
        p_http_method => 'GET', p_transfer_timeout => 15);
      if apex_web_service.g_status_code <> 200 then
        raise_application_error(-20008,'REST endpoint returned HTTP '||apex_web_service.g_status_code);
      end if;
      l_json := json_object_t.parse(l_http);
      if not l_json.has('current') then raise_application_error(-20009,'REST payload does not include current data'); end if;
      p_response := l_http;
      p_trace := p_trace || ' > Validated JSON response';
    else
      raise_application_error(-20010,'Unknown workflow');
    end if;
    p_status := 'SUCCESS';
    p_trace := p_trace || ' > Completed';
  exception when others then
    p_status := 'FAILED';
    p_response := null;
    p_error := substr(case when sqlcode between -20999 and -20000 then sqlerrm else 'Execution failed: '||sqlcode end,1,500);
    p_trace := substr(nvl(p_trace,'Execution')||' > Failed',1,1000);
  end execute_flow;
end nxf_engine;
/

create or replace trigger nxf_runs_bi
before insert on nxf_runs for each row
begin
  :new.started_at := systimestamp;
  nxf_engine.execute_flow(:new.flow_code,:new.request_payload,:new.response_payload,
    :new.run_status,:new.step_trace,:new.error_message);
  :new.finished_at := systimestamp;
end;
/

create or replace view nxf_run_monitor as
select r.run_id, f.flow_name, f.adapter_type, r.run_status, r.started_at, r.finished_at,
       r.step_trace, r.error_message, r.response_payload
from nxf_runs r join nxf_flows f on f.flow_code=r.flow_code;

create or replace view nxf_summary as
select (select count(*) from nxf_flows where enabled='Y') as active_flows,
       a.total_runs, a.successful_runs, a.failed_runs,
       round(100*a.successful_runs/nullif(a.total_runs,0),1) as success_pct
from (select count(*) as total_runs,
             count(case when run_status='SUCCESS' then 1 end) as successful_runs,
             count(case when run_status='FAILED' then 1 end) as failed_runs
      from nxf_runs) a;

create or replace view nxf_flow_summary as
select f.flow_name, f.adapter_type, count(r.run_id) as executions,
 count(case when r.run_status='SUCCESS' then 1 end) as successful_runs,
 count(case when r.run_status='FAILED' then 1 end) as failed_runs
from nxf_flows f left join nxf_runs r on r.flow_code=f.flow_code
group by f.flow_name, f.adapter_type;
