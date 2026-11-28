1. Control plane vs nodes, and cost

Correct answer:

Control plane (managed by Azure, hidden from you): the API server, etcd (the cluster database), scheduler, controller manager and cloud controller manager. You can't SSH to it or see its VMs.
On your nodes (you own and pay for these): the kubelet, the container runtime, your pods, and add-ons such as CoreDNS, metrics-server, the Cilium agent and the monitoring agent. These run as pods on your VMs.
What you pay for: the node VMs and their disks, the load balancer and public IPs, ACR, and Log Analytics ingestion. On the Free tier the control plane costs nothing, but it has no uptime SLA. The Standard tier adds an hourly per-cluster fee and an SLA (check current pricing).

Your answer: VMs are right as the thing you pay for. But Azure CNI isn't a control plane component. It's the network plugin, which runs on the nodes.

2. Why pods landed on the user pool

Correct answer: the system node pool has a taint, CriticalAddonsOnly=true:NoSchedule, which Terraform set through only_critical_addons_enabled = true. A taint repels any pod that doesn't explicitly tolerate it. Your web pods have no toleration, so the scheduler could only place them on the user pool.

Pulling the image from ACR has nothing to do with it, because both pools can pull from ACR. The system pool also isn't generated when you deploy. Terraform created it as default_node_pool, and AKS requires one.

To run something on the system pool, add a toleration to the pod spec, and optionally pin it with a node selector:
    spec:
      tolerations:
        - key: CriticalAddonsOnly
          operator: Exists
      nodeSelector:
        agentpool: system
The alternative is to remove only_critical_addons_enabled in Terraform, which removes the taint for everything.

Verify it on your cluster:
kubectl describe node (kubectl get nodes -l agentpool=system -o name) | Select-String "Taints"

3. Deployment → ReplicaSet → Pod, and rollout undo

Correct answer:

A Pod runs your container.
A ReplicaSet keeps N identical pods running from one pod template. If a pod dies, it creates a replacement.
A Deployment manages ReplicaSets. When you change the pod template (for example the image), it creates a new ReplicaSet, scales it up, and scales the old one down. That's a rolling update.
rollout undo reverts the Deployment's pod template to the previous revision. In practice, it scales the previous ReplicaSet (the nginx 1.28 one) back up and scales the bad one (doesnotexist) down to zero. It restores what runs, not how many.

Your answer: "a rollback of the Deployment" is right. Increasing or decreasing the pod count is what kubectl scale does, which is a different operation.

Verify it:
kubectl -n lab get rs
kubectl -n lab rollout history deploy/web
Watch the READY counts on each ReplicaSet move between runs of rollout undo.

4. How nodes authenticate to ACR without a password

Correct answer: AKS gives the nodes a kubelet managed identity in Entra ID. Terraform granted that identity the AcrPull role on the ACR (azurerm_role_assignment.kubelet_acr_pull). When a node pulls an image, the kubelet gets a token for that identity from Azure's instance metadata service and presents it to ACR. There is no password, admin user or pull secret.

Your answer: Azure RBAC is right. Adding "the kubelet identity gets AcrPull" makes it complete.

5. ClusterIP vs LoadBalancer

Correct answer:

ClusterIP is an internal, virtual IP that is only reachable from inside the cluster. It's the default Service type, and it has nothing to do with a load balancer.
LoadBalancer builds on top of that. It also gets a ClusterIP, but AKS additionally asks Azure to provision external access: a public IP as a frontend on the cluster's Standard Load Balancer, plus load-balancing rules and health probes that point at the nodes. These live in the MC_... node resource group.

Your answer: the Azure-creates-an-external-IP part is right. The ClusterIP definition is wrong: it isn't the IP of the load balancer. It's a separate, internal-only address.

Verify it:
kubectl -n lab get svc
az aks show -g $RG -n $AKS --query nodeResourceGroup -o tsv
Run the first command with web (ClusterIP) and with web-lb (which also shows an EXTERNAL-IP) to compare.

6. CNI Overlay vs classic Azure CNI

Correct answer: the difference is where pod IPs come from.

Classic Azure CNI: every pod gets a real IP from your VNet subnet. Each node reserves IPs up front for its maximum number of pods, so a subnet must be sized for roughly nodes × (max pods + 1). Large clusters run out of IPs quickly. In return, pods are directly routable on the VNet.
Azure CNI Overlay (what you built): only the nodes take IPs from the VNet subnet. Pods get IPs from a separate private range (your pod_cidr = 192.168.0.0/16), with each node given a slice of it. Pod traffic leaving the cluster is translated to the node's IP. The VNet subnet stays small and IP exhaustion mostly disappears. The trade-off is that pods aren't directly addressable from outside the cluster, so you reach them through Services and ingress.

Verify it on your cluster:
kubectl get nodes -o wide                 # INTERNAL-IP: 10.10.1.x (VNet subnet)
kubectl -n lab get pods -o wide           # pod IPs: 192.168.x.x (overlay range)