# Kubernetes on EKS

Applies to [examples/11-eks](../examples/11-eks) and the `eks` module.

## First steps

```sh
make apply EX=11-eks      # about 15 minutes
cd examples/11-eks
$(terraform output -raw configure_kubectl)
kubectl get nodes
kubectl apply -f k8s/app.yaml
kubectl rollout status deployment/web
kubectl port-forward service/web 8080:80    # open http://localhost:8080
```

## Who can do what

Three separate kinds of permission are easy to mix up:

| Question | Set with |
| --- | --- |
| Which networks reach the API? | `public_access_cidrs` |
| Which people and roles may use kubectl? | `admin_principal_arns` |
| What may a pod do in AWS? | `pod_roles` |

To give someone less than full access, add an `aws_eks_access_entry` and associate
`AmazonEKSViewPolicy` or `AmazonEKSEditPolicy`, optionally limited to namespaces.

## Publishing an app

Port forwarding is for trying things out. For real traffic, install the
[AWS Load Balancer Controller](https://docs.aws.amazon.com/eks/latest/userguide/aws-load-balancer-controller.html),
which creates load balancers from `Ingress` objects. The example's subnets already
have the tags it looks for. Two settings to know:

- Give it its IAM policy through `pod_roles`.
- Pass `region` and `vpcId` in its Helm values. It normally asks the node's
  metadata service, which this module blocks for pods.

## Storage

The EBS driver is installed, but you choose the storage class:

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: gp3
  annotations:
    storageclass.kubernetes.io/is-default-class: "true"
provisioner: ebs.csi.aws.com
parameters:
  type: gp3
  encrypted: "true"
volumeBindingMode: WaitForFirstConsumer
```

## Upgrading

1. Read the Kubernetes release notes and check **Upgrade insights** in the EKS
   console for APIs your workloads use that will be removed.
2. Raise `kubernetes_version` by one minor version and apply. Terraform upgrades
   the control plane, then the add-ons, then replaces the nodes gradually.
3. Update your own `kubectl` to within one minor version of the cluster.

There is no way back to an older version, so try it on a test cluster first.

Versions get about 14 months of standard support. After that, this module lets AWS
upgrade the cluster automatically, so plan upgrades before the
[end date](https://docs.aws.amazon.com/eks/latest/userguide/kubernetes-versions.html).

## Destroying

Delete what Kubernetes created in AWS **first**. Terraform doesn't know about those
load balancers and disks: they would block the deletion of the VPC, or stay behind
and keep costing money.

```sh
kubectl delete ingress --all --all-namespaces
kubectl get service --all-namespaces | grep LoadBalancer   # delete each one
kubectl delete pvc --all --all-namespaces                  # deletes the data too
make destroy EX=11-eks                                     # from the repository root
```

With only the sample app installed, `make destroy` is enough.

## Problems

**`kubectl` times out**
Your public IP changed. Apply again to allow the new one, or set `allowed_cidrs`.

**`You must be logged in to the server` or `Unauthorized`**
You are signed in as someone not listed in `admin_principal_arns`. Compare with
`aws sts get-caller-identity`.

**Pod is `Pending`**
`kubectl describe pod NAME` gives the reason, usually that no node has room. A
t4g.medium runs at most 17 pods, including the system ones.

**`exec format error` in the pod's logs**
The image is x86 only and the default nodes are arm64. Build for both, or set
`instance_types = ["t3.medium"]`.

**Pod gets `Unable to locate credentials`**
Check that namespace and service account match `pod_roles` exactly, then restart
the pod: credentials are only injected when it starts.
