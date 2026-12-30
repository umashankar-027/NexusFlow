declare
  l_active number; l_total number; l_ok number; l_failed number; l_pct number;
begin
  select active_flows,total_runs,successful_runs,failed_runs,success_pct
    into l_active,l_total,l_ok,l_failed,l_pct from nxf_summary;
  return to_clob('<section aria-label="Integration control center"><header class="nx-overview"><div><div class="nx-eyebrow">NEXUSFLOW / OPERATIONS</div><h2>Integration command center</h2><p>Orchestrate test flows, inspect payloads and monitor execution health.</p></div><span class="nx-pill"><i class="nx-dot"></i> Workspace connected</span></header><div class="nx-kpis">') ||
    '<article class="nx-kpi active"><span class="nx-kpi-label">Active flows</span><strong class="nx-kpi-value">'||to_char(l_active)||'</strong><small>Integration catalog</small></article>
    '<article class="nx-kpi rate"><span class="nx-kpi-label">Total executions</span><strong class="nx-kpi-value">'||to_char(l_total)||'</strong><small>Recorded test runs</small></article>
    '<article class="nx-kpi success"><span class="nx-kpi-label">Successful</span><strong class="nx-kpi-value">'||to_char(l_ok)||'</strong><small>Success rate: '||case when l_pct is null then 'N/A' else to_char(l_pct,'FM990D0')||'%' end||'</small></article>
    '<article class="nx-kpi fail"><span class="nx-kpi-label">Failed</span><strong class="nx-kpi-value">'||to_char(l_failed)||'</strong><small>Inspect execution monitor</small></article></div></section>';
end;