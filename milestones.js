async function renderMilestones(){
 const {data}=await db.from("milestones").select("*").order("target_date");
 el("milestones").innerHTML=`<h2>Milestones</h2><div class="card"><button class="primary" onclick="addMilestone()">+ Milestone</button></div><div class="card"><table><tr><th>Name</th><th>Project</th><th>Target</th><th>Status</th></tr>${(data||[]).map(x=>`<tr><td>${esc(x.name)}</td><td>${esc(x.project_id)}</td><td>${fmtDate(x.target_date)}</td><td>${statusBadge(x.status)}</td></tr>`).join("")}</table></div>`;
}
async function addMilestone(){const n=prompt("Milestone name");if(!n)return;const d=prompt("Target date YYYY-MM-DD");if(!d)return;const {error}=await db.from("milestones").insert({name:n,target_date:d,created_by:currentUser.id});if(error)toast(error.message);else renderMilestones()}
