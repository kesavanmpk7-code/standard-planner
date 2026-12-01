async function initAuth(){
 const {data}=await db.auth.getSession();
 if(data.session) await loadUser(data.session.user); else showLogin();
 db.auth.onAuthStateChange(async(_e,s)=>{if(s) await loadUser(s.user);});
}
async function loadUser(user){
 currentUser=user;
 const {data,error}=await db.from("profiles").select("*, organizations(*)").eq("id",user.id).single();
 if(error||!data?.organization_id){showLogin();el("loginMsg").textContent="Your account is not assigned to an organization. Contact the organization administrator.";return}
 currentProfile=data;
 el("loginView").classList.add("hidden");el("appView").classList.remove("hidden");
 el("userBadge").textContent=`${data.full_name||user.email} | ${data.organizations?.name||"No Organization"} | ${data.role}`;
 document.querySelectorAll(".manager").forEach(x=>x.classList.toggle("hidden",!["master","organization_admin","manager"].includes(data.role)));
 document.querySelectorAll(".orgadmin").forEach(x=>x.classList.toggle("hidden",!["master","organization_admin"].includes(data.role)));
 loadPage("dashboard");
}
function showLogin(){el("loginView").classList.remove("hidden");el("appView").classList.add("hidden")}
async function login(){
 const company=el("loginCompany").value.trim(),loginId=el("loginId").value.trim(),password=el("loginPassword").value;
 if(!company||!loginId||!password){el("loginMsg").textContent="Company login name, User ID and password are required.";return}
 const normalizedCompany=company.toLowerCase().replace(/\s+/g,"-");
 const {data:org,error:orgErr}=await db.from("organizations").select("id,name,login_name,active").eq("login_name",normalizedCompany).eq("active",true).maybeSingle();
 if(orgErr||!org){el("loginMsg").textContent="Company not found or inactive.";return}
 const {data:emailData,error:emailErr}=await db.rpc("resolve_login_email",{p_company_login_name:normalizedCompany,p_login_id:loginId});
 if(emailErr||!emailData){el("loginMsg").textContent="Invalid User ID for this company.";return}
 const {data,error}=await db.auth.signInWithPassword({email:emailData,password});
 if(error){el("loginMsg").textContent=error.message;return}
 const {data:p}=await db.from("profiles").select("organization_id,active").eq("id",data.user.id).single();
 if(!p?.active||p.organization_id!==org.id){await db.auth.signOut();el("loginMsg").textContent="This user does not belong to the selected company.";return}
 await loadUser(data.user);
}
async function logout(){await db.auth.signOut();showLogin()}
