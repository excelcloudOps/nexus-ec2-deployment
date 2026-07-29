# Nexus Repository on AWS EC2 — Native Installation

This repository installs **Sonatype Nexus Repository Community Edition directly on an Ubuntu EC2 instance**, without Docker.

## What is included

```text
.
├── scripts/
│   ├── install-nexus.sh
│   ├── verify-nexus.sh
│   └── uninstall-nexus.sh
├── docs/
│   ├── EC2-SETUP.md
│   ├── NEXUS-CONFIGURATION.md
│   └── TROUBLESHOOTING.md
├── .github/workflows/
│   └── shell-check.yml
└── README.md
```

## Recommended EC2 configuration

| Setting | Recommended value |
|---|---|
| AMI | Ubuntu Server 24.04 LTS |
| Architecture | x86_64 |
| Instance type | `t3.large` |
| Storage | 30–50 GB gp3 |
| SSH | Port 22 from your IP only |
| Nexus | Port 8081 from your IP during setup |

## Quick start

### 1. Clone the repository

```bash
git clone https://github.com/YOUR-GITHUB-USERNAME/nexus-ec2-native.git
cd nexus-ec2-native
```

### 2. Run the installer

```bash
chmod +x scripts/*.sh
sudo ./scripts/install-nexus.sh
```

### 3. Get the initial password

```bash
sudo cat /opt/sonatype-work/nexus3/admin.password
```

### 4. Open Nexus

```text
http://YOUR-EC2-PUBLIC-IP:8081
```

Login:

```text
Username: admin
Password: value from admin.password
```

During the setup wizard:

1. Change the administrator password.
2. Disable anonymous access.
3. Complete initial setup.

## Installation locations

```text
Application symlink:
  /opt/sonatype/nexus

Versioned application:
  /opt/sonatype/nexus-<version>

Persistent data:
  /opt/sonatype-work/nexus3

Logs:
  /opt/sonatype-work/nexus3/log

Systemd service:
  /etc/systemd/system/nexus.service

Run this after script complete
sudo chown -R nexus:nexus /opt/sonatype
sudo chown -R nexus:nexus /opt/sonatype-work
```

## Service commands

```bash
sudo systemctl status nexus
sudo systemctl restart nexus
sudo systemctl stop nexus
sudo systemctl start nexus
sudo journalctl -u nexus -f
```

## Verify the installation

```bash
sudo ./scripts/verify-nexus.sh
```

## Create the Raw hosted repository

Inside Nexus:

```text
Settings
→ Repositories
→ Create repository
→ raw (hosted)
```

Use:

```text
Name: raw-releases
Deployment policy: Disable redeploy
Strict content type validation: Enabled
```

## Create a GitHub Actions publisher

Create a role with:

```text
nx-repository-view-raw-raw-releases-browse
nx-repository-view-raw-raw-releases-read
nx-repository-view-raw-raw-releases-add
```

Create a user:

```text
github-actions-publisher
```

Assign the new role to that user. Do not use the `admin` account in CI/CD.

## GitHub Actions secrets for application repositories

```text
NEXUS_URL=http://YOUR-EC2-PUBLIC-IP:8081
NEXUS_USERNAME=github-actions-publisher
NEXUS_PASSWORD=<publisher-password>
```

For production, place Nexus behind HTTPS and use a stable DNS name.

## Uninstall

Preserve repository data:

```bash
sudo ./scripts/uninstall-nexus.sh
```

Delete the application and all Nexus data:

```bash
sudo DELETE_DATA=true ./scripts/uninstall-nexus.sh
```

## Important security notes

- Keep SSH restricted to your IP.
- Disable anonymous Nexus access.
- Use a dedicated CI/CD user with minimum privileges.
- Do not expose the Nexus administrator account to GitHub Actions.
- Use an Elastic IP or DNS name.
- Move from HTTP port 8081 to HTTPS before production use.
