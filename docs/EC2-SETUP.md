# EC2 Setup

## 1. Launch the instance

Recommended settings:

```text
Name: excelcloud-nexus
AMI: Ubuntu Server 24.04 LTS
Architecture: x86_64
Instance type: t3.large
Root volume: 30–50 GB gp3
Public IPv4: Enabled
```

## 2. Security group

Initial inbound rules:

| Port | Source | Purpose |
|---|---|---|
| 22 | Your public IP/32 | SSH |
| 8081 | Your public IP/32 | Nexus setup |

For a temporary GitHub-hosted runner demo, port 8081 may need broader access. Prefer HTTPS through a reverse proxy or load balancer rather than leaving 8081 publicly open.

## 3. Connect

```bash
chmod 400 ~/Downloads/your-key.pem

ssh -i ~/Downloads/your-key.pem   ubuntu@YOUR_EC2_PUBLIC_IP
```

## 4. Clone and install

```bash
sudo apt-get update
sudo apt-get install -y git

git clone https://github.com/YOUR-GITHUB-USERNAME/nexus-ec2-native.git
cd nexus-ec2-native

chmod +x scripts/*.sh
sudo ./scripts/install-nexus.sh
```

## 5. Elastic IP

Allocate and associate an Elastic IP so the Nexus public address does not change after stopping and starting the instance.
