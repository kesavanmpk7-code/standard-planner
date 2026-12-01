async function renderReports(){
 const {data}=await db.from("activities").select("status,priority,progress,target_completion");
 const rows=data||[];const count=s=>rows.filter(x=>x.status===s).length;
 el("reports").innerHTML=`<h2>Reports</h2><div class="grid"><div class="card"><div class="muted">Total</div><div class="kpi">${rows.length}</div></div><div class="card"><div class="muted">In Progress</div><div class="kpi">${count("In Progress")}</div></div><div class="card"><div class="muted">Completed/Awaiting Review</div><div class="kpi">${count("Completed – Awaiting Review")}</div></div><div class="card"><div class="muted">Closed/Approved</div><div class="kpi">${count("Closed/Approved")}</div></div></div>`;
}
