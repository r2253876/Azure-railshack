import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch

BLUE="#1F4E79"; LBLUE="#DCE9F5"; GREEN="#E6F2E6"; DGREEN="#2E6B30"; ORANGE="#FCE9D6"; DOR="#A3541A"; GREY="#F2F2F2"; DGREY="#555555"; RED="#F9E0E0"; DRED="#9C2A2A"

def box(ax,x,y,w,h,text,fc=LBLUE,ec=BLUE,fs=8.5,bold=False,ls="-"):
    ax.add_patch(FancyBboxPatch((x,y),w,h,boxstyle="round,pad=0.02,rounding_size=0.15",fc=fc,ec=ec,lw=1.2,ls=ls))
    ax.text(x+w/2,y+h/2,text,ha="center",va="center",fontsize=fs,fontweight="bold" if bold else "normal",color="#111",wrap=True)
def zone(ax,x,y,w,h,label,fc="#FFFFFF",ec=DGREY,ls="--"):
    ax.add_patch(FancyBboxPatch((x,y),w,h,boxstyle="round,pad=0.02,rounding_size=0.2",fc=fc,ec=ec,lw=1,ls=ls))
    ax.text(x+0.12,y+h-0.12,label,ha="left",va="top",fontsize=8,color=ec,fontweight="bold")
def arrow(ax,x1,y1,x2,y2,label="",color=BLUE,style="-|>",ls="-",fs=7.5,off=(0,0.12)):
    ax.add_patch(FancyArrowPatch((x1,y1),(x2,y2),arrowstyle=style,mutation_scale=11,color=color,lw=1.3,ls=ls))
    if label: ax.text((x1+x2)/2+off[0],(y1+y2)/2+off[1],label,fontsize=fs,ha="center",color=color)
def canvas(w,h):
    fig,ax=plt.subplots(figsize=(w,h),dpi=200); ax.set_xlim(0,w*1.0); ax.set_ylim(0,h*1.0); ax.axis("off"); return fig,ax

# ---------- 1. DEV ----------
fig,ax=canvas(10,6.2)
box(ax,0.2,4.9,1.6,0.8,"You / testers\n(office IP only)",fc=GREY,ec=DGREY)
zone(ax,2.3,0.25,7.5,5.8,"Azure · Central India · rg-railshack-dev-cin · VNet 10.10.0.0/16",fc="#FBFDFF",ec=BLUE)
zone(ax,2.5,1.75,4.6,3.95,"AKS  (Free tier · Cilium · Istio add-on · Workload Identity)",fc="#FFFFFF",ec=BLUE)
box(ax,2.7,4.55,1.9,0.7,"Istio external\ningress gateway",fc=ORANGE,ec=DOR)
box(ax,4.9,4.55,2.0,0.7,"frontend → api-gateway",fc=LBLUE)
box(ax,2.7,2.75,4.2,1.45,"48 more microservices (namespace railshack)\nevery pod: app + Envoy sidecar · mTLS STRICT\nIstio AuthorizationPolicy per service · NetworkPolicy default-deny\nmostly on Spot nodes (cheap) + 1 system node",fc=LBLUE,fs=7.6)
box(ax,2.7,1.95,2.0,0.55,"Argo CD (GitOps)",fc=GREEN,ec=DGREEN)
box(ax,4.9,1.95,2.0,0.55,"OTel collector",fc=GREEN,ec=DGREEN)
zone(ax,7.35,1.75,2.3,3.95,"Private endpoints / subnets",fc="#FFFFFF",ec=DGREY)
box(ax,7.5,4.55,2.0,0.7,"PostgreSQL Flexible\nB1ms · TLS",fc=LBLUE)
box(ax,7.5,3.55,2.0,0.7,"Azure Managed Redis\nB0 · TLS :10000",fc=LBLUE)
box(ax,7.5,2.55,2.0,0.7,"Key Vault (secrets,\nread by CSI driver)",fc=RED,ec=DRED,fs=7.8)
box(ax,7.5,1.9,2.0,0.5,"ACR Basic (images)",fc=GREY,ec=DGREY,fs=7.5)
box(ax,2.5,0.45,2.2,0.9,"Log Analytics · App Insights\nManaged Prometheus · alerts",fc=GREEN,ec=DGREEN,fs=7.4)
box(ax,4.9,0.45,2.0,0.9,"NAT gateway\n(fixed outbound IP)",fc=GREY,ec=DGREY,fs=7.6)
box(ax,7.1,0.45,2.5,0.9,"FinOps: budget, anomaly alert\nnight/weekend stop · Policy",fc=ORANGE,ec=DOR,fs=7.4)
box(ax,0.2,2.0,1.6,0.9,"GitHub\n(code + gitops/)",fc=GREY,ec=DGREY)
arrow(ax,1.8,5.1,2.7,4.9,"HTTP via\nNSG allow-list",off=(-0.45,-0.45))
arrow(ax,4.6,4.9,4.9,4.9)
arrow(ax,5.9,4.55,5.9,4.2)
arrow(ax,6.9,3.6,7.5,3.9,"",color=DRED)
arrow(ax,6.9,3.9,7.5,4.85,"",color=DRED)
arrow(ax,6.9,3.0,7.5,2.9,"",color=DRED)
ax.text(7.2,2.3,"",fontsize=7)
arrow(ax,2.7,2.25,1.8,2.45,"pulls",color=DGREEN,off=(0,0.1))
fig.savefig("dev-architecture.png",bbox_inches="tight"); plt.close(fig)

# ---------- 2. PROD + DR ----------
fig,ax=canvas(10,6.6)
box(ax,0.2,5.6,1.5,0.7,"Users\n(internet)",fc=GREY,ec=DGREY)
zone(ax,1.9,0.2,5.5,6.25,"Central India (primary) · prod · 3 availability zones",fc="#FBFDFF",ec=BLUE)
box(ax,2.1,5.25,2.4,0.7,"App Gateway WAF_v2\nOWASP + bot + DDoS IP",fc=RED,ec=DRED,fs=7.6)
box(ax,4.8,5.25,2.4,0.7,"Hub: Azure Firewall\n(all egress inspected)",fc=RED,ec=DRED,fs=7.6)
zone(ax,2.1,2.35,5.1,2.75,"",fc="#FFFFFF",ec=BLUE)
box(ax,2.3,4.3,2.1,0.65,"Istio internal\ngateway",fc=ORANGE,ec=DOR)
box(ax,4.6,4.3,2.4,0.65,"50 services × 3 replicas\nHPA · PDB · mTLS",fc=LBLUE,fs=7.6)
box(ax,2.3,2.55,4.7,1.5,"Private AKS (Standard tier, uptime SLA)\nDefender for Containers · Azure Policy (Deny)\nArgo CD (manual sync) · Key Vault CSI\nWorkload Identity · NetworkPolicies · VPA",fc=GREEN,ec=DGREEN,fs=7.6)
box(ax,5.6,1.25,1.6,0.9,"PostgreSQL\nD4ds_v5\nzone-redundant HA",fc=LBLUE,fs=7.2)
box(ax,3.85,1.25,1.6,0.9,"Managed Redis\nB5 · HA",fc=LBLUE,fs=7.4)
box(ax,2.1,1.25,1.6,0.9,"Key Vault Premium\n(HSM keys)",fc=RED,ec=DRED,fs=7.4)
box(ax,2.1,0.35,5.1,0.7,"ACR Premium (private, geo-replicated to South India)\nlogs kept 90 days · 10% of traces sampled",fc=GREY,ec=DGREY,fs=7.4)
zone(ax,7.6,0.2,2.3,6.25,"South India (DR)\npilot light",fc="#FFF8F2",ec=DOR)
box(ax,7.75,4.6,2.0,0.9,"Small AKS\n(apps pool = 0 nodes\nuntil failover)",fc=ORANGE,ec=DOR,fs=7.4)
box(ax,7.75,3.3,2.0,1.0,"PostgreSQL from\ngeo-backups or\nread replica",fc=ORANGE,ec=DOR,fs=7.4)
box(ax,7.75,2.2,2.0,0.8,"Key Vault + VNet\n(always on)",fc=ORANGE,ec=DOR,fs=7.4)
box(ax,7.75,1.1,2.0,0.8,"Redis + WAF\ncreated at failover",fc=ORANGE,ec=DOR,ls="--",fs=7.4)
arrow(ax,1.7,5.9,2.1,5.65)
arrow(ax,3.3,5.25,3.3,4.95)
arrow(ax,4.4,4.62,4.6,4.62)
arrow(ax,7.2,1.75,7.75,3.5,"",color=DOR,ls="--")
fig.savefig("prod-dr-architecture.png",bbox_inches="tight"); plt.close(fig)

# ---------- 3. DELIVERY ----------
fig,ax=canvas(10,4.6)
ax.text(0.2,4.35,"Application changes (every day)",fontsize=9,fontweight="bold",color=BLUE)
steps=[("Developer\nbranch + PR",GREY,DGREY),("PR checks:\ntests, Helm,\nCodeQL, Gitleaks",LBLUE,BLUE),("Merge to main",GREY,DGREY),("CI: build,\nscan, sign,\npush to ACR",LBLUE,BLUE),("CI commits\nnew tag to\ngitops/envs/dev",GREEN,DGREEN),("Argo CD in AKS\npulls + deploys",GREEN,DGREEN),("Smoke test\nthrough gateway",ORANGE,DOR)]
x=0.2
for i,(t,fc,ec) in enumerate(steps):
    box(ax,x,2.9,1.25,1.15,t,fc=fc,ec=ec,fs=7.1)
    if i<len(steps)-1: arrow(ax,x+1.25,3.47,x+1.42,3.47)
    x+=1.42
ax.text(0.2,2.35,"Infrastructure changes (Terraform)",fontsize=9,fontweight="bold",color=BLUE)
steps=[("Edit infra/\n+ pull request",GREY,DGREY),("fmt · validate\ntflint · Checkov",LBLUE,BLUE),("plan dev + prod\nInfracost cost\ncomment on PR",ORANGE,DOR),("Review +\nmerge",GREY,DGREY),("Approve in\n'dev' environment",RED,DRED),("terraform apply\n(dev only)",LBLUE,BLUE),("PR with new\nGitOps values",GREEN,DGREEN)]
x=0.2
for i,(t,fc,ec) in enumerate(steps):
    box(ax,x,0.85,1.25,1.15,t,fc=fc,ec=ec,fs=7.1)
    if i<len(steps)-1: arrow(ax,x+1.25,1.42,x+1.42,1.42)
    x+=1.42
ax.text(0.2,0.35,"Production: Promote workflow verifies signatures, opens a PR for gitops/envs/prod (approval required). Prod infra = plan only (dry run).",fontsize=7.6,color=DGREY)
fig.savefig("delivery-flow.png",bbox_inches="tight"); plt.close(fig)
print("ok")
