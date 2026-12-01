async function renderOwn(){
 el("own").innerHTML=`<h2>My Own Activities</h2><div class="card">
 <button class="primary" onclick="newOwnActivity()">+ New Activity</button>
 </div><div id="ownList"></div>`;
 const {data,error}=await db.from("activities").select("*").eq("created_by",currentUser.id).eq("assigned_to",currentUser.id).order("created_at",{ascending:false});
 if(error){el("ownList").innerHTML=`<div class="card">${esc(error.message)}</div>`;return}
 el("ownList").innerHTML=activityTable(data||[]);
}
async function newOwnActivity(){
 const ps=await projectsForSelect();
 el("own").innerHTML=`<h2>New Own Activity</h2>${activityForm(projectOptions(ps),"own")}`;
}
function activityForm(projectOpts,mode,usersHtml=""){
 return `<div class="card"><div class="formgrid">
 <div class="field"><label>Activity Title*</label><input id="f_title"></div>
 <div class="field"><label>Project</label><select id="f_project">${projectOpts}</select></div>
 <div class="field full"><label>Description</label><textarea id="f_desc"></textarea></div>
 <div class="field"><label>Department</label><input id="f_dept"></div>
 <div class="field"><label>Priority</label><select id="f_priority"><option>Critical</option><option>High</option><option selected>Medium</option><option>Low</option></select></div>
 <div class="field"><label>Planned Start</label><input id="f_start" type="datetime-local"></div>
 <div class="field"><label>Target Completion*</label><input id="f_target" type="datetime-local"></div>
 <div class="field"><label>Planned Hours</label><input id="f_hours" type="number" min="0" step=".25"></div>
 <div class="field"><label>Dependencies</label><input id="f_dep"></div>
 <div class="field full"><label>Instructions / Remarks</label><textarea id="f_rem"></textarea></div>
 ${usersHtml}</div><br><button class="primary" onclick="saveActivity('${mode}')">Save Activity</button></div>`;
}
async function saveActivity(mode){
 const title=el("f_title").value.trim(),target=el("f_target").value;
 if(!title||!target){toast("Title and target completion are required");return}
 const assignedTo=mode==="assign"?el("f_assigned").value:currentUser.id;
 const {data,error}=await db.from("activities").insert({
  organization_id:currentProfile.organization_id,title,description:el("f_desc").value,activity_type:mode==="assign"?"Assign to Others":"Own",
  project_id:el("f_project").value||null,department:el("f_dept").value,assigned_by:currentUser.id,
  assigned_to:assignedTo,planned_start:el("f_start").value||null,target_completion:target,
  priority:el("f_priority").value,planned_hours:Number(el("f_hours").value||0),
  dependencies:el("f_dep").value,instructions:el("f_rem").value,status:"Not Started"
 }).select().single();
 if(error){toast(error.message);return}
 await logHistory(data.id,"Created/Assigned","","",`Activity created by ${currentProfile.full_name}`);
 toast("Activity saved");loadPage(mode==="assign"?"assign":"own");
}
function activityTable(rows){
 return `<div class="card tablewrap"><table><thead><tr><th>ID</th><th>Title</th><th>Priority</th><th>Target</th><th>Status</th><th>Action</th></tr></thead><tbody>${rows.map(r=>`<tr><td>${esc(r.activity_id)}</td><td>${esc(r.title)}</td><td>${statusBadge(r.priority)}</td><td>${fmtDate(r.target_completion)}</td><td>${statusBadge(r.status)}</td><td><button onclick="openUpdate('${r.id}')">Update</button></td></tr>`).join("")}</tbody></table></div>`;
}
