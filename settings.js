async function renderSettings(){
 el("settings").innerHTML=`<h2>Master Settings</h2><div class="card"><h3>Security principle</h3><p>Do not place service_role keys, master passwords or database secrets in GitHub Pages code.</p><p>Use Supabase Auth + PostgreSQL Row Level Security for real multi-user access control.</p></div>`;
}
