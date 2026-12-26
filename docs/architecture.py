# Regenerate with: pip install diagrams && python architecture.py (requires Graphviz)
from diagrams import Cluster, Diagram, Edge
from diagrams.gcp.compute import ComputeEngine
from diagrams.gcp.devtools import ContainerRegistry
from diagrams.gcp.network import NAT, LoadBalancing
from diagrams.gcp.operations import Monitoring
from diagrams.onprem.client import Users

with Diagram("", filename="architecture", show=False, direction="LR",
             graph_attr={"pad": "0.3", "nodesep": "0.8", "ranksep": "1.4", "bgcolor": "white"}):
    users = Users("Users")
    lb = LoadBalancing("Global HTTP\nLoad Balancer")
    with Cluster("VPC - private subnet (europe-north2)"):
        with Cluster("Regional MIG (autoscaling, 2 zones)"):
            vms = [ComputeEngine("VM - zone a"), ComputeEngine("VM - zone b")]
    nat = NAT("Cloud NAT\n(outbound only)")
    registry = ContainerRegistry("Artifact Registry")
    monitoring = Monitoring("Cloud Monitoring")

    users >> Edge(label="HTTP :80") >> lb
    lb >> Edge(label=":9090") >> vms
    vms >> Edge(style="dashed") >> nat
    vms >> Edge(style="dashed") >> registry
    monitoring >> Edge(style="dotted", label="uptime check") >> lb
